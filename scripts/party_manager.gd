extends Node

# PartyManager - Tổ đội tối đa 3 người, mỗi lúc một người trên sân.
# Giữ một thân Player duy nhất và nạp chỉ số, máu, năng lượng, hồi chiêu của
# thành viên đang ra sân. Thành viên khác nằm trong _states theo từng nhân vật.

signal party_changed
signal combo_triggered(combo_name: String, hit_count: int)
signal followup_triggered(hit_count: int)
signal level_up(character_id: StringName, level: int)

const SCHEMA_VERSION: int = 1
const MAX_PARTY_SIZE: int = 3
const PROTAGONIST_ID: StringName = &"protagonist"
const INVENTORY_SCRIPT := preload("res://scripts/inventory_manager.gd")
const BASE_ATTACK: float = 20.0
const SWITCH_COOLDOWN: float = 1.5
# Thể lực riêng từng người (2026-12-08): tối đa như Player.max_stamina, người không ra sân hồi
# theo tốc độ hồi của Player (stamina_regen_rate).
const MAX_STAMINA: float = 100.0
const STAMINA_REGEN_OFF_FIELD: float = 18.0
const COMBO_WINDOW: float = 4.0
const COMBO_COOLDOWN: float = 6.0
const COMBO_RADIUS: float = 67.0
# (2026-12-20, giả định của Claude, docs/KY_NANG.md) Đòn nối khi đổi người: người trên sân dùng E/R rồi đổi
# người trong FOLLOWUP_WINDOW giây thì người vào sân chém quanh mình (FOLLOWUP_RADIUS), sát thương
# FOLLOWUP_DAMAGE_RATIO × tấn công của người vào, không xuyên tường; hồi FOLLOWUP_COOLDOWN. Không phụ thuộc nguyên tố.
const FOLLOWUP_WINDOW: float = 2.0
const FOLLOWUP_COOLDOWN: float = 5.0
const FOLLOWUP_RADIUS: float = 50.0
const FOLLOWUP_DAMAGE_RATIO: float = 1.5
# (2026-12-01) Có quái còn sống trong bán kính này quanh người chơi thì coi là đang chiến đấu:
# không thêm/bỏ người khỏi đội và không đổi vũ khí (vẫn đổi người ra sân bằng 1/2/3).
const COMBAT_LOCK_RADIUS: float = 200.0
const REVIVE_SECONDS: float = 30.0
const REVIVE_HEALTH_RATIO: float = 0.3

# Cấp độ (docs/KY_NANG.md): mỗi người cấp riêng, người ra sân nhận đủ KN, người khác nhận một nửa.
const MAX_LEVEL: int = 20
const XP_PER_LEVEL: int = 30 # từ cấp L lên L+1 cần XP_PER_LEVEL * L
const LEVEL_STAT_BONUS: float = 0.08 # mỗi cấp trên 1 cộng 8% máu và sát thương
const BENCH_XP_SHARE: float = 0.5
const ENEMY_XP: Dictionary = {&"slime": 10, &"wolf": 15, &"wolf_alpha": 60, &"slime_boss": 100,
	&"slime_moss": 15, &"slime_rock": 20, &"slime_moss_elite": 80, &"slime_rock_elite": 100, &"altar_guardian": 120,
	&"spore_shroom": 15, &"night_bat": 12, &"rock_hog": 25, &"hog_lord": 200,
	&"wolf_snow": 35, &"wolf_snow_alpha": 300}
const DEFAULT_ENEMY_XP: int = 10
const HARVEST_XP: int = 2
const BUILD_XP: int = 15

# Tên người chơi đặt khi vào game mới, lưu trong cờ thế giới.
const FLAG_PLAYER_NAME: StringName = &"player_name"
const PLAYER_NAME_MAX_LENGTH: int = 16

const PROTAGONIST_PROFILE: Dictionary = {
	"id": PROTAGONIST_ID, "name": "Nhân vật chính", "job_name": "", "element": &"wind", "weapon_type": &"sword",
	"max_health": 100.0, "attack_damage": 20.0, "color": Color(1.0, 1.0, 1.0),
	# (2026-12-26) defense: phần sát thương nhận được giảm; mana_regen: hệ số tự hồi Năng lượng. Không tăng theo cấp.
	"defense": 0.10, "mana_regen": 1.0
}

# Dữ liệu tạm: phối hợp sẽ được thay khi có thiết kế chính thức.
const ELEMENTS: Dictionary = {
	&"wind": {"name": "Gió", "color": Color(0.25, 0.95, 0.82)},
	&"fire": {"name": "Lửa", "color": Color(1.0, 0.45, 0.2)},
	&"water": {"name": "Nước", "color": Color(0.3, 0.6, 1.0)},
	&"earth": {"name": "Đất", "color": Color(0.8, 0.62, 0.32)},
	# (2026-12-27, chủ dự án) Sương Ly hệ Băng, Lạc Nhi hệ Ánh sáng.
	&"ice": {"name": "Băng", "color": Color(0.6, 0.88, 1.0)},
	&"light": {"name": "Ánh sáng", "color": Color(1.0, 0.88, 0.5)}
}

# (2026-12-01) Bộ kỹ năng E/R riêng từng nhân vật, docs/KY_NANG.md mục "Kỹ năng riêng".
# "damage" là sát thương ở 20 tấn công (nhân theo tấn công thật); với R kiểu cyclone/heal là mỗi đợt.
# Kiểu E: blade (lưỡi bay), fan (nhiều lưỡi tỏa quạt), slam (vòng quanh mình), shield (giảm sát thương nhận).
# Kiểu R: cyclone (vùng nhiều đợt, "pull" thì hút quái), slam, heal (hồi máu cả đội ngay), charge_line (giữ R gồng, thả đánh đường thẳng).
# Khóa thêm: "knockback": false (slam không đẩy lùi), "burn_dps"/"burn_time" (thiêu đốt, burn_effect.gd).
# "fx" là kiểu hình vẽ: đạn E (wind_blade.gd), vùng R (cyclone.gd), đòn quanh mình (skill_burst.gd), khiên (shield_aura.gd).
const SKILL_KITS: Dictionary = {
	&"protagonist": {
		"e": {"kind": "blade", "name": "Phong Nhận", "fx": "crescent", "desc": "Phóng lưỡi gió bay thẳng theo chuột, xuyên qua quái.", "damage": 30.0, "cooldown": 5.0, "range": 240.0},
		"r": {"kind": "cyclone", "name": "Bão Phong", "fx": "cyclone", "desc": "Tạo lốc xoáy hút quái thường vào tâm, gây sát thương 4 đợt.", "damage": 15.0, "ticks": 4, "radius": 45.0, "pull": true, "cost": 100.0, "cooldown": 15.0}
	},
	&"gacha_char_01": {
		"e": {"kind": "slam", "name": "Búa Nung", "fx": "fire", "desc": "Vung búa nung đỏ quanh mình, quái trúng bị thiêu đốt 6 sát thương mỗi giây trong 4 giây.", "damage": 24.0, "cooldown": 6.0, "radius": 50.0, "knockback": false, "burn_dps": 6.0, "burn_time": 4.0},
		"r": {"kind": "slam", "name": "Lò Rèn Bùng Cháy", "fx": "firewave", "desc": "Nện búa xuống đất, sóng lửa lan rộng quanh mình, một đòn sát thương lớn.", "damage": 70.0, "radius": 91.0, "cost": 100.0, "cooldown": 15.0}
	},
	&"gacha_char_02": {
		"e": {"kind": "blade", "name": "Thủy Cầu", "fx": "orb", "desc": "Bắn cầu nước theo chuột, làm chậm quái trúng 40% trong 2 giây và để lại ấn nước 8 giây.", "damage": 26.0, "cooldown": 5.0, "range": 240.0, "slow": 0.4, "slow_time": 2.0, "wet": true},
		"r": {"kind": "heal", "name": "Suối Dược", "fx": "water", "desc": "Hồi ngay 30% máu tối đa cho mọi đồng đội chưa gục, kể cả người không ra sân.", "damage": 0.0, "radius": 40.0, "heal": 0.3, "cost": 100.0, "cooldown": 18.0},
		# Bị động: cầu phép đánh tay không trúng quái thì nằm lại; ai đang ra sân đi qua nhặt được.
		"passive": {"name": "Giọt Dược", "desc": "Cầu phép đánh tay không trúng quái thì nằm lại cuối đường 8 giây (tối đa 5 cầu). Người đang ra sân đi qua nhặt, hồi 5% máu tối đa.", "orb_heal": 0.05, "orb_time": 8.0, "orb_max": 5},
		# Hiệu ứng riêng thêm vào nút cung mệnh (khóa = số thứ tự nút), ngoài +10% chỉ số sẵn có.
		"constellations": {
			1: {"name": "Dược Linh", "desc": "Nhặt cầu Giọt Dược hồi thêm 5 Năng lượng.", "orb_energy": 5.0},
			2: {"name": "Mạch Suối", "desc": "Suối Dược hồi thêm 20 Năng lượng cho mọi đồng đội chưa gục.", "heal_energy": 20.0}
		}
	},
	&"gacha_char_03": {
		"e": {"kind": "fan", "name": "Tên Gió Tỏa", "fx": "arrow", "desc": "Bắn 3 mũi tên gió tỏa hình quạt theo chuột.", "damage": 20.0, "cooldown": 5.0, "range": 260.0, "count": 3},
		"r": {"kind": "cyclone", "name": "Mưa Tên", "fx": "arrows", "desc": "Tên rơi xuống một vùng, 8 đợt sát thương nhỏ.", "damage": 9.0, "ticks": 8, "radius": 56.0, "cost": 100.0, "cooldown": 15.0}
	},
	&"gacha_char_04": {
		"e": {"kind": "slam", "name": "Địa Chấn", "fx": "quake", "desc": "Đập đất quanh mình, gây sát thương và choáng quái 1 giây.", "damage": 24.0, "cooldown": 7.0, "radius": 45.0, "stun": 1.0, "hammer_fx": true},
		# Giữ R để gồng (tối đa charge_time giây, đi chậm 50%), thả ra đánh theo đường thẳng về phía chuột.
		"r": {"kind": "charge_line", "name": "Búa Nghiêm Túc", "fx": "smash", "desc": "Giữ R để gồng (đi chậm), thả ra nện búa: trúng quái quanh mình và trên đường thẳng trước mặt. Gồng càng lâu càng mạnh: 40 đến 120 sát thương khi gồng đủ 3 giây.", "damage": 40.0, "max_damage": 120.0, "charge_time": 3.0, "length": 220.0, "width": 28.0, "circle_radius": 30.0, "hammer_fx": true, "cost": 100.0, "cooldown": 16.0}
	},
	&"gacha_char_05": {
		"e": {"kind": "shield", "name": "Khiên Đá", "fx": "shield", "desc": "Dựng khiên đá: giảm 50% sát thương nhận trong 4 giây, nhận 10 Năng lượng.", "damage": 0.0, "cooldown": 10.0, "reduction": 0.5, "duration": 4.0},
		"r": {"kind": "slam", "name": "Thành Trì", "fx": "wall", "desc": "Sóng đá rộng quanh mình, đẩy lùi và choáng quái 1,5 giây.", "damage": 40.0, "radius": 67.0, "stun": 1.5, "cost": 100.0, "cooldown": 15.0}
	},
	# (2026-12-26) Hai nhân vật vòng đặc biệt, có thêm chiêu Q (không tốn Năng lượng). Tên chiêu là tạm.
	&"gacha_special_01": {
		"e": {"kind": "dash", "name": "Lướt Kiếm", "fx": "dash", "desc": "Lao theo hướng chuột, chém mọi quái trên đường và làm chậm 30% trong 2 giây, không bị thương khi lao. Đủ 5 tầng Kiếm Ý thì dùng hết tầng để thêm 50% sát thương.", "damage": 34.0, "cooldown": 6.0, "range": 90.0, "full_bonus": 0.5, "ice": true, "slow": 0.3, "slow_time": 2.0},
		"r": {"kind": "flurry", "name": "Kiếm Vũ", "fx": "flurry", "desc": "Múa kiếm quanh mình: 4 nhát liên tiếp rồi một nhát cuối mạnh, đẩy lùi và choáng 1,5 giây. Quái dính ấn nước thì bị đóng băng 3 giây.", "damage": 14.0, "ticks": 4, "final_damage": 40.0, "final_stun": 1.5, "final_wet_stun": 3.0, "radius": 60.0, "cost": 100.0, "cooldown": 15.0},
		"q": {"kind": "sword_heart", "name": "Kiếm Tâm", "fx": "sword_heart", "desc": "8 giây luôn đủ 5 tầng Kiếm Ý, chém nhanh hơn 30%, mỗi nhát phóng thêm sóng kiếm băng.", "damage": 12.0, "duration": 8.0, "haste": 0.3, "cooldown": 30.0},
		"passive": {"name": "Kiếm Ý", "desc": "Mỗi lần chém thường trúng quái thêm 1 tầng (tối đa 5), mỗi tầng +4% sát thương. 6 giây không trúng thì mất hết.", "stack_max": 5, "stack_damage": 0.04, "stack_time": 6.0},
		"constellations": {
			1: {"name": "Lướt Không Dừng", "desc": "Lướt Kiếm hạ được quái thì hồi chiêu chỉ còn 1 giây.", "dash_reset": 1.0},
			2: {"name": "Vũ Khúc Dài", "desc": "Kiếm Vũ thêm 2 nhát.", "flurry_ticks": 2.0}
		}
	},
	&"gacha_special_02": {
		"e": {"kind": "holy_seal", "name": "Ấn Thánh Quang", "fx": "sanctuary", "desc": "Chỉ định quái gần chuột nhất (không có thì chỗ chuột), ấn sáng nổ gây sát thương, làm chậm quái 20% trong 3 giây.", "damage": 26.0, "cooldown": 6.0, "radius": 50.0, "slow": 0.2, "slow_time": 3.0, "holy": true},
		"r": {"kind": "hymn", "name": "Thánh Ca", "fx": "seal", "desc": "Cả đội hồi 25% máu, +20% tấn công 10 giây, đồng đội khác +20 Năng lượng. Mở lãnh địa ánh sáng quanh mình trong 10 giây: quái ở trong nhận thêm 15% sát thương và đánh yếu đi 15%.", "damage": 20.0, "radius": 140.0, "duration": 10.0, "heal": 0.25, "buff_attack": 0.2, "buff_time": 10.0, "team_energy": 20.0, "holy": true, "vulnerable": 0.15, "weaken": 0.15, "slow_time": 8.0, "knockback": false, "cost": 100.0, "cooldown": 18.0},
		"q": {"kind": "sanctuary", "name": "Thánh Vực", "fx": "buff", "desc": "Trong 8 giây, người ra sân hồi 2% máu và 1,5 Năng lượng mỗi giây, đổi người vẫn còn.", "damage": 0.0, "duration": 8.0, "heal": 0.02, "energy": 1.5, "cooldown": 30.0},
		"passive": {"name": "Ân Phước", "desc": "Đánh thường trúng quái đang dính ấn của Lạc Nhi: đồng đội ít máu nhất hồi 1,5% máu, đồng đội ít Năng lượng nhất +1. Nhiều nhất mỗi giây một lần.", "bless_heal": 0.015, "bless_energy": 1.0},
		"constellations": {
			1: {"name": "Ấn Rộng", "desc": "Ấn Thánh Quang rộng thêm 30%.", "seal_radius": 15.0},
			2: {"name": "Khúc Hộ Thân", "desc": "Thánh Ca xóa hiệu ứng xấu trên người ra sân và giảm 10% sát thương nhận trong lúc còn tác dụng.", "hymn_guard": 0.1},
			3: {"name": "Lãnh Địa Dài Lâu", "desc": "Lãnh địa của Thánh Ca kéo dài thêm 4 giây.", "domain_time": 4.0}
		}
	}
}

# (2026-12-19) Cây kỹ năng nhân vật chính, docs/KY_NANG.md mục "Cây kỹ năng nhân vật chính".
# 3 nhánh × 5 nút, mở theo thứ tự trong nhánh; nút bậc i tốn TREE_COSTS[i] Tinh Vẫn và cần cấp TREE_LEVELS[i].
# Khóa hiệu ứng (cộng dồn): attack, health (tỉ lệ cộng thêm), attack_speed (giảm thời gian chờ đánh tay),
# sword_energy, energy_regen, e_cooldown (giây bớt đi), r_radius, skill_damage, stamina_regen, damage_reduction,
# e_count (số lưỡi Phong Nhận), r_ticks (đợt Bão Phong thêm), r_cost (Năng lượng R bớt đi), e_shield / e_shield_time.
const TREE_COSTS: Array[int] = [5, 10, 15, 20, 30]
const TREE_LEVELS: Array[int] = [1, 4, 8, 12, 16]
const TREE_RESET_GOLD: int = 100
# (2026-12-26) Mỗi nút tốn thêm 1 điểm kỹ năng: 6 điểm theo cấp, 4 điểm từ nhiệm vụ có "skill_points" trong quests.json.
const TREE_POINT_LEVELS: Array[int] = [1, 4, 8, 12, 16, 20]
const SKILL_TREE: Array[Dictionary] = [
	{"id": "blade", "name": "Kiếm", "nodes": [
		{"id": "blade_1", "name": "Lưỡi Bén", "desc": "+10% sát thương.", "effects": {"attack": 0.10}},
		{"id": "blade_2", "name": "Nhịp Kiếm", "desc": "Đánh thường nhanh hơn 15%.", "effects": {"attack_speed": 0.15}},
		{"id": "blade_3", "name": "Hấp Linh", "desc": "Mỗi đòn đánh thường trúng nhận thêm 3 Năng lượng.", "effects": {"sword_energy": 3.0}},
		{"id": "blade_4", "name": "Lưỡi Bén II", "desc": "+15% sát thương.", "effects": {"attack": 0.15}},
		{"id": "blade_5", "name": "Song Phong Nhận", "desc": "Phong Nhận phóng 2 lưỡi gió tỏa ra.", "effects": {"e_count": 2}},
	]},
	{"id": "wind", "name": "Phong", "nodes": [
		{"id": "wind_1", "name": "Gió Lành", "desc": "Năng lượng tự hồi nhanh hơn 50%.", "effects": {"energy_regen": 0.5}},
		{"id": "wind_2", "name": "Gió Nhanh", "desc": "Hồi chiêu Phong Nhận giảm 1 giây.", "effects": {"e_cooldown": 1.0}},
		{"id": "wind_3", "name": "Bão Lớn", "desc": "Bão Phong rộng thêm 25%.", "effects": {"r_radius": 0.25}},
		{"id": "wind_4", "name": "Gió Mạnh", "desc": "Sát thương kỹ năng E và R +20%.", "effects": {"skill_damage": 0.20}},
		{"id": "wind_5", "name": "Cuồng Phong", "desc": "Bão Phong đánh 6 đợt thay vì 4 và chỉ tốn 80 Năng lượng.", "effects": {"r_ticks": 2, "r_cost": 20.0}},
	]},
	{"id": "guard", "name": "Sinh tồn", "nodes": [
		{"id": "guard_1", "name": "Da Dày", "desc": "+15% máu tối đa.", "effects": {"health": 0.15}},
		{"id": "guard_2", "name": "Bền Bỉ", "desc": "Thể lực hồi nhanh hơn 25%.", "effects": {"stamina_regen": 0.25}},
		{"id": "guard_3", "name": "Vững Chân", "desc": "Giảm 10% sát thương nhận.", "effects": {"damage_reduction": 0.10}},
		{"id": "guard_4", "name": "Da Dày II", "desc": "+20% máu tối đa.", "effects": {"health": 0.20}},
		{"id": "guard_5", "name": "Phong Thuẫn", "desc": "Dùng Phong Nhận thì được khiên gió giảm 30% sát thương nhận trong 2 giây.", "effects": {"e_shield": 0.3, "e_shield_time": 2.0}},
	]},
]

# Khóa là hai nguyên tố đã sắp xếp theo bảng chữ cái.
const COMBOS: Dictionary = {
	"fire+wind": {"name": "Hỏa Phong", "damage": 60.0},
	"water+wind": {"name": "Sương Phong", "damage": 30.0, "slow": 0.5, "slow_time": 3.0},
	"earth+wind": {"name": "Sa Bạo", "damage": 30.0, "stun": 1.5},
	"fire+water": {"name": "Hơi Bỏng", "damage": 45.0, "slow": 0.35, "slow_time": 2.0},
	"earth+fire": {"name": "Dung Nham", "damage": 50.0, "stun": 0.8},
	"earth+water": {"name": "Bùn Lầy", "damage": 20.0, "slow": 0.7, "slow_time": 4.0},
	"ice+wind": {"name": "Bão Tuyết", "damage": 35.0, "slow": 0.5, "slow_time": 3.0},
	"fire+ice": {"name": "Tan Chảy", "damage": 60.0},
	"ice+water": {"name": "Đóng Băng", "damage": 25.0, "stun": 1.5},
	"earth+ice": {"name": "Băng Vỡ", "damage": 40.0, "stun": 0.8},
	"light+wind": {"name": "Quang Phong", "damage": 45.0, "slow": 0.3, "slow_time": 2.0},
	"fire+light": {"name": "Liệt Dương", "damage": 60.0},
	"light+water": {"name": "Cầu Vồng", "damage": 35.0, "slow": 0.4, "slow_time": 2.5},
	"earth+light": {"name": "Thánh Thạch", "damage": 35.0, "stun": 1.0},
	"ice+light": {"name": "Cực Quang", "damage": 40.0, "slow": 0.5, "slow_time": 2.0}
}

var _party: Array[StringName] = [PROTAGONIST_ID]
var _active_index: int = 0
var _states: Dictionary = {} # character_id -> {hp, energy, e_cd, r_cd, revive}
var _switch_cooldown: float = 0.0
var _combo_cooldown: float = 0.0
var _combat_window: float = 0.0
var _followup_window: float = 0.0
var _followup_cooldown: float = 0.0
var _wiped: bool = false
# (2026-12-26) Buff cả đội của Thánh Ca, đổi người vẫn còn.
var _buff_left: float = 0.0
var _buff_attack: float = 0.0
var _buff_guard: float = 0.0
var _player: Node = null
var _levels: Dictionary = {} # character_id -> {"level": int, "xp": int}; thiếu thì cấp 1
var _weapons: Dictionary = {} # character_id -> mã vũ khí đang cầm; thiếu thì tay không
var _tree_nodes: Dictionary = {} # mã nút cây kỹ năng nhân vật chính đã mở -> true
var _refine: Dictionary = {} # character_id -> mức rèn ô vũ khí (0..REFINE_MAX)
# (2026-12-20) Độ thân thiết (giả định của Claude, xem docs/NHAN_VAT.md): nhân vật triệu hồi đang trong đội tích
# giây giờ game (WorldClock); đủ mốc BOND_THRESHOLDS thì lên cấp, mỗi cấp thưởng BOND_REWARD_TINH_VAN Tinh Vẫn.
const BOND_THRESHOLDS: Array[float] = [600.0, 1800.0, 3600.0, 6000.0, 9000.0]
const BOND_REWARD_TINH_VAN: int = 5
const BOND_MAX_STEP: float = 5.0 # giây giờ game tối đa cộng mỗi khung (tải save, tua giờ không cộng vọt)
var _bond: Dictionary = {} # character_id -> giây giờ game đã đi cùng đội
var _bond_clock: float = -1.0

# (2026-12-19) Rèn vũ khí: mức rèn gắn với ô vũ khí của nhân vật (đổi vũ khí vẫn giữ),
# chỉ có tác dụng khi đang cầm vũ khí. Mức tối đa theo cấp nhân vật: mỗi 4 cấp mở 1 mức.
const REFINE_MAX: int = 5
const REFINE_LEVELS_PER_STEP: int = 4
const REFINE_DAMAGE_PER_STEP: float = 2.0
const REFINE_GOLD_PER_STEP: int = 40
const REFINE_IRON_PER_STEP: int = 3
const REFINE_GOLD_BAR_FROM: int = 4 # mức 4, 5 cần thêm 1 vàng khối

func _ready() -> void:
	_gacha().roster_changed.connect(_on_roster_changed)
	var event_bus := get_node_or_null("/root/EventBus")
	if event_bus:
		event_bus.enemy_defeated.connect(func(enemy_id: StringName, _region_id: StringName) -> void:
			grant_xp(int(ENEMY_XP.get(enemy_id, DEFAULT_ENEMY_XP))))
		event_bus.building_placed.connect(func(_instance_id: StringName, _type_id: StringName, _base_id: StringName) -> void:
			grant_xp(BUILD_XP))

func _process(delta: float) -> void:
	_tick_bond()
	_switch_cooldown = maxf(0.0, _switch_cooldown - delta)
	_combo_cooldown = maxf(0.0, _combo_cooldown - delta)
	_combat_window = maxf(0.0, _combat_window - delta)
	_followup_window = maxf(0.0, _followup_window - delta)
	_followup_cooldown = maxf(0.0, _followup_cooldown - delta)
	_buff_left = maxf(0.0, _buff_left - delta)
	if _wiped:
		return
	var active_id := get_active_id()
	var revived := false
	for character_id in _states:
		var state: Dictionary = _states[character_id]
		if character_id != active_id:
			state["e_cd"] = maxf(0.0, float(state["e_cd"]) - delta)
			state["r_cd"] = maxf(0.0, float(state["r_cd"]) - delta)
			state["q_cd"] = maxf(0.0, float(state["q_cd"]) - delta)
			# (2026-12-08) Thể lực riêng từng người: người không ra sân hồi như khi đứng nghỉ.
			state["stamina"] = minf(MAX_STAMINA, float(state["stamina"]) + STAMINA_REGEN_OFF_FIELD * delta)
		if float(state["revive"]) > 0.0:
			state["revive"] = float(state["revive"]) - delta
			if float(state["revive"]) <= 0.0:
				state["revive"] = 0.0
				state["hp"] = float(get_profile(character_id)["max_health"]) * REVIVE_HEALTH_RATIO
				revived = true
	if revived:
		party_changed.emit()

# --- Độ thân thiết ---

func _tick_bond() -> void:
	var clock := get_node_or_null("/root/WorldClock")
	if not clock:
		return
	var now := float(clock.call("get_time"))
	if _bond_clock < 0.0 or now < _bond_clock:
		_bond_clock = now
		return
	var step := minf(now - _bond_clock, BOND_MAX_STEP)
	_bond_clock = now
	if step > 0.0:
		for character_id in _party:
			if character_id != PROTAGONIST_ID:
				add_bond(character_id, step)

func add_bond(character_id: StringName, seconds: float) -> void:
	if character_id == PROTAGONIST_ID or seconds <= 0.0:
		return
	var before := get_bond_level(character_id)
	_bond[character_id] = minf(float(_bond.get(character_id, 0.0)) + seconds, BOND_THRESHOLDS[BOND_THRESHOLDS.size() - 1])
	var after := get_bond_level(character_id)
	if after > before:
		var wallet := get_node_or_null("/root/WalletManager")
		if wallet:
			wallet.add_tinh_van(BOND_REWARD_TINH_VAN * (after - before))
		var notifications := get_node_or_null("/root/NotificationManager")
		if notifications:
			var member_name := str(get_profile(character_id).get("name", character_id))
			notifications.show_success("Thân thiết với %s lên cấp %d: +%d Tinh Vẫn" % [member_name, after, BOND_REWARD_TINH_VAN * (after - before)])

func get_bond_seconds(character_id: StringName) -> float:
	return float(_bond.get(character_id, 0.0))

func get_bond_level(character_id: StringName) -> int:
	var seconds := get_bond_seconds(character_id)
	var level := 0
	for threshold in BOND_THRESHOLDS:
		if seconds >= threshold:
			level += 1
	return level

# Tiến độ cho bảng Nhân vật: "x/y phút" tới mốc sau, hoặc "tối đa".
func get_bond_text(character_id: StringName) -> String:
	var level := get_bond_level(character_id)
	if level >= BOND_THRESHOLDS.size():
		return "tối đa"
	return "%d/%d phút" % [int(get_bond_seconds(character_id) / 60.0), int(BOND_THRESHOLDS[level] / 60.0)]

func get_party() -> Array[StringName]:
	return _party.duplicate()

func get_active_slot() -> int:
	return _active_index

func get_active_id() -> StringName:
	return _party[_active_index]

func get_profile(character_id: StringName) -> Dictionary:
	var profile: Dictionary
	if character_id == PROTAGONIST_ID:
		profile = PROTAGONIST_PROFILE.duplicate()
		profile["name"] = get_player_name()
		profile["max_health"] = float(PROTAGONIST_PROFILE["max_health"]) * level_multiplier(character_id) * (1.0 + tree_bonus("health"))
		profile["attack_damage"] = float(PROTAGONIST_PROFILE["attack_damage"]) * level_multiplier(character_id) * (1.0 + tree_bonus("attack"))
		profile["attack_speed"] = tree_bonus("attack_speed")
		profile["stamina_regen"] = tree_bonus("stamina_regen")
	else:
		var character: Dictionary = _gacha().get_character(character_id)
		if character.is_empty():
			return {}
		profile = character.duplicate()
		var multiplier: float = _gacha().get_combat_multiplier(character_id) * level_multiplier(character_id)
		profile["max_health"] = float(character["max_health"]) * multiplier
		profile["attack_damage"] = float(character["attack_damage"]) * multiplier
	# Vũ khí cộng thẳng vào sát thương (cả đánh thường lẫn kỹ năng E/R).
	profile["weapon_type"] = StringName(profile.get("weapon_type", &"sword"))
	var weapon_id := get_weapon(character_id)
	profile["weapon_id"] = weapon_id
	if weapon_id != &"":
		profile["attack_damage"] = float(profile["attack_damage"]) + float(INVENTORY_SCRIPT.get_weapon_info(weapon_id)["bonus"]) + get_refine_bonus(character_id)
	profile["weapon_refine"] = get_refine(character_id)
	return profile

# --- Rèn vũ khí ---

func get_refine(character_id: StringName) -> int:
	return int(_refine.get(character_id, 0))

# Sát thương cộng thêm từ mức rèn; tay không thì 0.
func get_refine_bonus(character_id: StringName) -> float:
	if get_weapon(character_id) == &"":
		return 0.0
	return REFINE_DAMAGE_PER_STEP * get_refine(character_id)

func get_refine_cap(character_id: StringName) -> int:
	return mini(REFINE_MAX, get_level(character_id) / REFINE_LEVELS_PER_STEP)

# Giá để lên mức step (1..REFINE_MAX): {"gold": int, "items": {item_id: số}}.
func get_refine_cost(step: int) -> Dictionary:
	var items := {&"iron_ore": REFINE_IRON_PER_STEP * step}
	if step >= REFINE_GOLD_BAR_FROM:
		items[&"gold_bar"] = 1
	return {"gold": REFINE_GOLD_PER_STEP * step, "items": items}

# Lý do chưa rèn được; rỗng là rèn được.
func refine_block_reason(character_id: StringName) -> String:
	if get_profile(character_id).is_empty():
		return "Không có nhân vật này."
	if get_weapon(character_id) == &"":
		return "Cần cầm vũ khí mới rèn được."
	var next_step := get_refine(character_id) + 1
	if next_step > REFINE_MAX:
		return "Vũ khí đã rèn tối đa."
	if next_step > get_refine_cap(character_id):
		return "Cần cấp %d để rèn lên +%d." % [next_step * REFINE_LEVELS_PER_STEP, next_step]
	var cost := get_refine_cost(next_step)
	var wallet := get_node("/root/WalletManager")
	if int(wallet.get_gold()) < int(cost["gold"]):
		return "Thiếu vàng (cần %d)." % int(cost["gold"])
	var inventory := _inventory()
	for item_id in cost["items"]:
		if inventory.get_item_count(item_id) < int(cost["items"][item_id]):
			return "Thiếu %s (cần %d)." % [inventory.get_item_def(item_id).name, int(cost["items"][item_id])]
	return ""

func refine_weapon(character_id: StringName) -> String:
	var reason := refine_block_reason(character_id)
	if reason != "":
		return reason
	var next_step := get_refine(character_id) + 1
	var cost := get_refine_cost(next_step)
	get_node("/root/WalletManager").spend_gold(int(cost["gold"]))
	for item_id in cost["items"]:
		_inventory().remove_item(item_id, int(cost["items"][item_id]))
	_refine[character_id] = next_step
	_apply_active_to_player()
	party_changed.emit()
	return ""

# --- Vũ khí (docs/KINH_TE.md) ---

func get_weapon(character_id: StringName) -> StringName:
	return StringName(_weapons.get(character_id, &""))

# Lý do không được đổi đội hình / vũ khí lúc này; rỗng là được đổi.
func combat_lock_reason() -> String:
	var player := _find_player() as Node2D
	if not player:
		return ""
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Node2D
		if enemy and is_instance_valid(enemy) and enemy.get("is_dead") != true and enemy.global_position.distance_to(player.global_position) <= COMBAT_LOCK_RADIUS:
			return "Đang chiến đấu (có quái gần), không đổi được đội hình hay vũ khí."
	return ""

# Vũ khí đúng loại của nhân vật đang nằm trong túi đồ, bậc thấp trước.
func get_equippable_weapons(character_id: StringName) -> Array[StringName]:
	var result: Array[StringName] = []
	var profile := get_profile(character_id)
	if profile.is_empty():
		return result
	for tier in range(1, 4):
		var weapon_id: StringName = INVENTORY_SCRIPT.weapon_item_id(profile["weapon_type"], tier)
		if _inventory().get_item_count(weapon_id) > 0:
			result.append(weapon_id)
	return result

# Lấy vũ khí trong túi đồ trao cho nhân vật; vũ khí cũ trả về túi. Trả về lý do lỗi, rỗng là thành công.
func equip_weapon(character_id: StringName, weapon_id: StringName) -> String:
	var inventory := _inventory()
	var profile := get_profile(character_id)
	var info: Dictionary = INVENTORY_SCRIPT.get_weapon_info(weapon_id)
	if profile.is_empty() or info.is_empty():
		return "Không phải vũ khí."
	if info["type"] != profile["weapon_type"]:
		return "%s chỉ dùng được %s." % [profile["name"], str(INVENTORY_SCRIPT.WEAPON_TYPE_NAMES[profile["weapon_type"]]).to_lower()]
	if get_weapon(character_id) == weapon_id:
		return ""
	if not inventory.remove_item(weapon_id, 1):
		return "Không có vũ khí này trong túi đồ."
	var old_weapon := get_weapon(character_id)
	# Vũ khí mới vừa rời túi nên luôn còn chỗ cho vũ khí cũ; vẫn hoàn lại nếu lỡ không cất được.
	if old_weapon != &"" and inventory.add_item(old_weapon, 1) > 0:
		inventory.add_item(weapon_id, 1)
		return "Túi đồ đầy, không cất được vũ khí cũ."
	_set_weapon(character_id, weapon_id)
	return ""

func unequip_weapon(character_id: StringName) -> String:
	var old_weapon := get_weapon(character_id)
	if old_weapon == &"":
		return ""
	if _inventory().add_item(old_weapon, 1) > 0:
		return "Túi đồ đầy, không tháo được vũ khí."
	_set_weapon(character_id, &"")
	return ""

func _return_weapon_to_bag(weapon_id: StringName) -> void:
	if _inventory().add_item(weapon_id, 1) == 0:
		_send_feedback("%s không còn hợp loại vũ khí, đã cất vào túi đồ." % _inventory().get_item_def(weapon_id).name)

func _set_weapon(character_id: StringName, weapon_id: StringName) -> void:
	_sync_active_from_player()
	if weapon_id == &"":
		_weapons.erase(character_id)
	else:
		_weapons[character_id] = weapon_id
	_apply_active_to_player()
	party_changed.emit()

# --- Cấp độ ---

func get_level(character_id: StringName) -> int:
	return int(_levels.get(character_id, {}).get("level", 1))

func get_xp(character_id: StringName) -> int:
	return int(_levels.get(character_id, {}).get("xp", 0))

# KN cần để lên cấp kế tiếp; 0 khi đã cấp tối đa.
func xp_to_next(level: int) -> int:
	return 0 if level >= MAX_LEVEL else XP_PER_LEVEL * level

func level_multiplier(character_id: StringName) -> float:
	return 1.0 + LEVEL_STAT_BONUS * (get_level(character_id) - 1)

# Chia KN cho tổ đội: người ra sân nhận đủ, người khác nhận BENCH_XP_SHARE.
func grant_xp(amount: int) -> void:
	if amount <= 0:
		return
	var active_id := get_active_id()
	for character_id in _party.duplicate():
		_add_xp(character_id, amount if character_id == active_id else int(amount * BENCH_XP_SHARE))

# (2026-12-01) Dùng một bình kinh nghiệm cho một nhân vật (bảng Nhân vật). Trả về lý do lỗi, rỗng là thành công.
# amount: dùng nhiều bình một lúc (2026-12-26), không quá số cần để đạt cấp tối đa.
func max_exp_potions(character_id: StringName) -> int:
	var need := -get_xp(character_id)
	for level in range(get_level(character_id), MAX_LEVEL):
		need += xp_to_next(level)
	return mini(ceili(maxf(need, 0) / float(INVENTORY_SCRIPT.EXP_POTION_XP)), _inventory().get_item_count(&"exp_potion"))

func use_exp_potion(character_id: StringName, amount: int = 1) -> String:
	if get_profile(character_id).is_empty():
		return "Không có nhân vật này."
	if get_level(character_id) >= MAX_LEVEL:
		return "Đã đạt cấp tối đa."
	amount = clampi(amount, 1, maxi(max_exp_potions(character_id), 1))
	if not _inventory().remove_item(&"exp_potion", amount):
		return "Không có Bình kinh nghiệm (nhận khi hoàn thành nhiệm vụ)."
	_add_xp(character_id, INVENTORY_SCRIPT.EXP_POTION_XP * amount)
	party_changed.emit()
	return ""

func _add_xp(character_id: StringName, amount: int) -> void:
	var level := get_level(character_id)
	if amount <= 0 or level >= MAX_LEVEL:
		return
	var old_level := level
	var xp := get_xp(character_id) + amount
	var gained := false
	while level < MAX_LEVEL and xp >= xp_to_next(level):
		xp -= xp_to_next(level)
		level += 1
		gained = true
	if level >= MAX_LEVEL:
		xp = 0
	if not gained:
		_levels[character_id] = {"level": level, "xp": xp}
		return
	var is_active := character_id == get_active_id()
	if is_active:
		_sync_active_from_player()
	_levels[character_id] = {"level": level, "xp": xp}
	# Lên cấp hồi đầy máu, trừ người đang gục.
	var state := _get_state(character_id)
	var player := _find_player()
	var active_dead := is_active and player != null and bool(player.get("is_dead"))
	if float(state["revive"]) <= 0.0 and not active_dead:
		state["hp"] = float(get_profile(character_id)["max_health"])
	if is_active:
		_apply_active_to_player()
	level_up.emit(character_id, level)
	party_changed.emit()
	var notifier := get_node_or_null("/root/NotificationManager")
	if notifier:
		var points := 0
		if character_id == PROTAGONIST_ID:
			points = TREE_POINT_LEVELS.filter(func(needed: int): return needed > old_level and needed <= level).size()
		notifier.show_success("%s lên cấp %d!" % [get_profile(character_id)["name"], level] + (" +%d điểm kỹ năng (C)." % points if points > 0 else ""))

func get_player_name() -> String:
	var player_name := str(_world_state().get_flag(FLAG_PLAYER_NAME, ""))
	return player_name if not player_name.is_empty() else str(PROTAGONIST_PROFILE["name"])

func has_player_name() -> bool:
	return not str(_world_state().get_flag(FLAG_PLAYER_NAME, "")).is_empty()

# Bỏ khoảng trắng thừa, cắt còn tối đa PLAYER_NAME_MAX_LENGTH ký tự; tên rỗng thì từ chối.
func set_player_name(player_name: String) -> bool:
	var clean := " ".join(player_name.strip_edges().split(" ", false)).left(PLAYER_NAME_MAX_LENGTH).strip_edges()
	if clean.is_empty():
		return false
	_world_state().set_flag(FLAG_PLAYER_NAME, clean)
	party_changed.emit()
	return true

# --- Kỹ năng riêng (docs/KY_NANG.md) ---

# --- Cây kỹ năng nhân vật chính ---

func _find_tree_node(node_id: String) -> Dictionary:
	for branch in SKILL_TREE:
		var nodes: Array = branch["nodes"]
		for tier in nodes.size():
			if nodes[tier]["id"] == node_id:
				return {"node": nodes[tier], "tier": tier, "branch": branch}
	return {}

func is_tree_node_unlocked(node_id: String) -> bool:
	return _tree_nodes.has(node_id)

func get_tree_node_cost(node_id: String) -> int:
	var found := _find_tree_node(node_id)
	return TREE_COSTS[found["tier"]] if not found.is_empty() else 0

func get_tree_node_level(node_id: String) -> int:
	var found := _find_tree_node(node_id)
	return TREE_LEVELS[found["tier"]] if not found.is_empty() else 0

# Tổng hiệu ứng `key` của các nút đã mở.
func tree_bonus(key: String) -> float:
	var total := 0.0
	for node_id in _tree_nodes:
		var found := _find_tree_node(node_id)
		if not found.is_empty():
			total += float(found["node"]["effects"].get(key, 0.0))
	return total

# Điểm tính lại từ cấp và nhiệm vụ đã xong nên không cần lưu vào save.
func get_tree_points_total() -> int:
	var level := get_level(PROTAGONIST_ID)
	var total := TREE_POINT_LEVELS.filter(func(needed: int): return level >= needed).size()
	var quests := get_node("/root/QuestManager")
	for quest_id in quests.get_all_quest_ids():
		if quests.get_quest_status(quest_id) == quests.QuestStatus.COMPLETED:
			total += _quest_skill_points(quest_id)
	return total

func get_tree_points_left() -> int:
	return maxi(get_tree_points_total() - _tree_nodes.size(), 0)

func _quest_skill_points(quest_id: StringName) -> int:
	return int(get_node("/root/QuestManager").get_quest_definition(quest_id).get("rewards", {}).get("skill_points", 0))

# Chỗ kiếm điểm tiếp theo. Nhiệm vụ còn khóa thì không nêu tên.
func get_tree_point_hint() -> String:
	var ways: Array[String] = []
	for needed in TREE_POINT_LEVELS:
		if get_level(PROTAGONIST_ID) < needed:
			ways.append("lên cấp %d" % needed)
			break
	var quests := get_node("/root/QuestManager")
	var open_title := ""
	var quests_left := false
	for quest_id in quests.get_all_quest_ids():
		var status: int = quests.get_quest_status(quest_id)
		if _quest_skill_points(quest_id) == 0 or status == quests.QuestStatus.COMPLETED:
			continue
		quests_left = true
		if status != quests.QuestStatus.LOCKED and open_title.is_empty():
			open_title = str(quests.get_quest_definition(quest_id)["title"]).get_slice("] ", 1)
	if quests_left:
		ways.append("xong nhiệm vụ " + open_title if not open_title.is_empty() else "làm tiếp các chuỗi nhiệm vụ")
	return "Đã có đủ điểm kỹ năng." if ways.is_empty() else "Thêm điểm: %s." % " hoặc ".join(ways)

# Save trước khi có giới hạn mở quá số điểm: tẩy miễn phí, trả đủ Tinh Vẫn.
func _refund_extra_nodes() -> void:
	if _tree_nodes.size() <= get_tree_points_total():
		return
	get_node("/root/WalletManager").call("add_tinh_van", get_tree_spent())
	_tree_nodes.clear()
	_on_tree_changed()
	var notifier := get_node_or_null("/root/NotificationManager")
	if notifier:
		notifier.show_info("Cây kỹ năng nay có giới hạn điểm: đã tẩy miễn phí, trả đủ Tinh Vẫn. Bấm C để chọn lại.")

# Lý do chưa mở được nút; rỗng nếu mở được (chưa tính Tinh Vẫn).
func tree_unlock_block_reason(node_id: String) -> String:
	var found := _find_tree_node(node_id)
	if found.is_empty():
		return "Không có nút này."
	if is_tree_node_unlocked(node_id):
		return "Đã mở."
	var tier: int = found["tier"]
	if tier > 0 and not is_tree_node_unlocked(found["branch"]["nodes"][tier - 1]["id"]):
		return "Cần mở %s trước." % found["branch"]["nodes"][tier - 1]["name"]
	if get_level(PROTAGONIST_ID) < TREE_LEVELS[tier]:
		return "Cần nhân vật chính cấp %d." % TREE_LEVELS[tier]
	if get_tree_points_left() <= 0:
		return "Hết điểm kỹ năng."
	return ""

# Mở một nút, trừ Tinh Vẫn. Trả về lý do thất bại, rỗng nếu thành công.
func unlock_tree_node(node_id: String) -> String:
	var reason := tree_unlock_block_reason(node_id)
	if not reason.is_empty():
		return reason
	var cost := get_tree_node_cost(node_id)
	if not bool(get_node("/root/WalletManager").call("spend_tinh_van", cost)):
		return "Cần %d Tinh Vẫn." % cost
	_tree_nodes[node_id] = true
	_on_tree_changed()
	return ""

func get_tree_spent() -> int:
	var total := 0
	for node_id in _tree_nodes:
		total += get_tree_node_cost(node_id)
	return total

# Tẩy điểm: trả TREE_RESET_GOLD vàng, hoàn toàn bộ Tinh Vẫn đã tiêu.
func reset_skill_tree() -> String:
	if _tree_nodes.is_empty():
		return "Chưa mở nút nào."
	var wallet := get_node("/root/WalletManager")
	if not bool(wallet.call("spend_gold", TREE_RESET_GOLD)):
		return "Cần %d vàng để tẩy điểm." % TREE_RESET_GOLD
	wallet.call("add_tinh_van", get_tree_spent())
	_tree_nodes.clear()
	_on_tree_changed()
	return ""

func _on_tree_changed() -> void:
	_sync_active_from_player()
	# Máu hiện tại không vượt máu tối đa mới (khi tẩy điểm mất nút cộng máu).
	var state := _get_state(PROTAGONIST_ID)
	state["hp"] = minf(float(state["hp"]), float(get_profile(PROTAGONIST_ID)["max_health"]))
	_apply_active_to_player()
	party_changed.emit()

# Bộ E/R của nhân vật chính sau khi áp các nút đổi kỹ năng.
func _protagonist_kit() -> Dictionary:
	var e: Dictionary = SKILL_KITS[PROTAGONIST_ID]["e"].duplicate()
	var r: Dictionary = SKILL_KITS[PROTAGONIST_ID]["r"].duplicate()
	e["cooldown"] = float(e["cooldown"]) - tree_bonus("e_cooldown")
	var e_count := int(tree_bonus("e_count"))
	if e_count > 1:
		e["kind"] = "fan"
		e["count"] = e_count
	if tree_bonus("e_shield") > 0.0:
		e["self_shield"] = tree_bonus("e_shield")
		e["self_shield_time"] = tree_bonus("e_shield_time")
	r["radius"] = float(r["radius"]) * (1.0 + tree_bonus("r_radius"))
	r["ticks"] = int(r["ticks"]) + int(tree_bonus("r_ticks"))
	r["cost"] = float(r["cost"]) - tree_bonus("r_cost")
	return {"e": e, "r": r}

func get_skill_kit(character_id: StringName) -> Dictionary:
	if character_id == PROTAGONIST_ID:
		return _protagonist_kit()
	return SKILL_KITS.get(character_id, SKILL_KITS[PROTAGONIST_ID])

# Cầu nằm lại khi đánh tay của người đang ra sân (bị động có "orb_heal"); rỗng nếu không có.
# Trả về {heal, time, max, energy}; energy từ các nút cung mệnh đã mở.
func get_orb_drop() -> Dictionary:
	var character_id := get_active_id()
	var kit := get_skill_kit(character_id)
	var passive: Dictionary = kit.get("passive", {})
	if not passive.has("orb_heal"):
		return {}
	var energy := constellation_bonus(character_id, "orb_energy")
	return {"heal": float(passive["orb_heal"]), "time": float(passive["orb_time"]), "max": int(passive["orb_max"]), "energy": energy}

# Tổng giá trị khóa `key` của các nút cung mệnh riêng đã mở (SKILL_KITS "constellations").
func constellation_bonus(character_id: StringName, key: String) -> float:
	if character_id == PROTAGONIST_ID:
		return 0.0
	var rank: int = _gacha().get_rank(character_id)
	var total := 0.0
	var constellations: Dictionary = get_skill_kit(character_id).get("constellations", {})
	for node in constellations:
		if int(node) <= rank:
			total += float(constellations[node].get(key, 0.0))
	return total

# Cộng Năng lượng cho mọi người chưa gục trong đội (người không ra sân lưu trong trạng thái riêng).
func restore_party_energy(amount: float, skip_active: bool = false) -> void:
	var player := _find_player()
	for character_id in _party:
		if skip_active and character_id == get_active_id():
			continue
		if is_fallen(character_id) and not (player and character_id == get_active_id()):
			continue
		if player and character_id == get_active_id():
			var skill := player.get_node_or_null("SkillComponent")
			if skill:
				skill.call("add_energy", amount)
			continue
		var state := _get_state(character_id)
		state["energy"] = minf(100.0, float(state["energy"]) + amount)
	party_changed.emit()

# Thánh Ca: cả đội tăng tấn công (và giảm sát thương nhận) trong seconds giây; dùng lại thì làm mới.
func set_team_buff(attack: float, guard: float, seconds: float) -> void:
	_buff_attack = attack
	_buff_guard = guard
	_buff_left = seconds
	party_changed.emit()

func get_team_attack_bonus() -> float:
	return _buff_attack if _buff_left > 0.0 else 0.0

func get_team_guard() -> float:
	return _buff_guard if _buff_left > 0.0 else 0.0

# Ân Phước: hồi cho người ít máu nhất và người ít Năng lượng nhất trong đội (tính theo phần trăm, bỏ người gục).
func bless_weakest(heal_ratio: float, energy: float) -> void:
	var player := _find_player()
	var low_health: StringName = &""
	var low_energy: StringName = &""
	var health_best := 1.0
	var energy_best := 100.0
	for character_id in _party:
		var status := get_member_status(character_id)
		if float(status["hp"]) <= 0.0:
			continue
		var ratio := float(status["hp"]) / float(status["max_hp"])
		if ratio < health_best:
			health_best = ratio
			low_health = character_id
		if float(status["energy"]) < energy_best:
			energy_best = float(status["energy"])
			low_energy = character_id
	if low_health != &"":
		var max_health := float(get_profile(low_health)["max_health"])
		if player and low_health == get_active_id():
			player.call("heal", max_health * heal_ratio)
		else:
			var state := _get_state(low_health)
			state["hp"] = minf(max_health, float(state["hp"]) + max_health * heal_ratio)
	if low_energy != &"":
		if player and low_energy == get_active_id():
			player.get_node("SkillComponent").call("add_energy", energy)
		else:
			var state := _get_state(low_energy)
			state["energy"] = minf(100.0, float(state["energy"]) + energy)

# Hồi ratio × máu tối đa cho người chưa gục trong đội; trả về số người được hồi.
func heal_party(ratio: float) -> int:
	var healed := 0
	var player := _find_player()
	for character_id in _party:
		var max_health := float(get_profile(character_id)["max_health"])
		if player and character_id == get_active_id():
			if bool(player.call("heal", max_health * ratio)):
				healed += 1
			continue
		var state := _get_state(character_id)
		if float(state["hp"]) <= 0.0 or float(state["hp"]) >= max_health:
			continue
		state["hp"] = minf(max_health, float(state["hp"]) + max_health * ratio)
		healed += 1
	if healed > 0:
		party_changed.emit()
	return healed

func _world_state() -> Node:
	return get_node("/root/WorldState")

func is_fallen(character_id: StringName) -> bool:
	return float(_get_state(character_id)["hp"]) <= 0.0

# Trả về máu, năng lượng, hồi chiêu E/R để UI hiển thị; người trên sân đọc trực tiếp từ Player.
func get_member_status(character_id: StringName) -> Dictionary:
	var state := _get_state(character_id)
	var health := float(state["hp"])
	var energy := float(state["energy"])
	var e_cd := float(state["e_cd"])
	var r_cd := float(state["r_cd"])
	var q_cd := float(state["q_cd"])
	var stamina := float(state["stamina"])
	var player := _find_player()
	if player and character_id == get_active_id():
		health = float(player.get("current_health"))
		stamina = float(player.get("stamina"))
		var skill := player.get_node_or_null("SkillComponent")
		if skill:
			energy = float(skill.get("current_energy"))
			e_cd = float(skill.get("e_cooldown_timer"))
			r_cd = float(skill.get("r_cooldown_timer"))
			q_cd = float(skill.get("q_cooldown_timer"))
	return {"hp": health, "max_hp": float(get_profile(character_id)["max_health"]), "revive": float(state["revive"]), "energy": energy, "e_cd": e_cd, "r_cd": r_cd, "q_cd": q_cd, "stamina": stamina, "max_stamina": MAX_STAMINA}

func add_member(character_id: StringName) -> bool:
	if character_id == PROTAGONIST_ID or character_id in _party or _party.size() >= MAX_PARTY_SIZE:
		return false
	if not _gacha().is_owned(character_id):
		return false
	_party.append(character_id)
	party_changed.emit()
	return true

func remove_member(character_id: StringName) -> bool:
	if character_id == PROTAGONIST_ID or not character_id in _party:
		return false
	var was_active := character_id == get_active_id()
	if was_active:
		_sync_active_from_player()
		if _first_alive_slot(character_id) < 0:
			return false
	var keep_id := get_active_id()
	if was_active:
		keep_id = _party[_first_alive_slot(character_id)]
	_party.erase(character_id)
	_active_index = _party.find(keep_id)
	if was_active:
		_apply_active_to_player()
	party_changed.emit()
	return true

func try_switch(slot: int) -> Dictionary:
	if slot < 0 or slot >= _party.size():
		return _switch_failure("Ô đội hình này đang trống.")
	if slot == _active_index:
		return _switch_failure("")
	if _switch_cooldown > 0.0:
		return _switch_failure("Chưa đổi người được (%.1fs)." % _switch_cooldown)
	var player := _find_player()
	if not player or bool(player.get("is_dead")) or bool(player.get("is_dodging")):
		return _switch_failure("")
	var target_id := _party[slot]
	if is_fallen(target_id):
		return _switch_failure("%s đã gục, hồi lại sau %ds." % [get_profile(target_id)["name"], ceili(float(_get_state(target_id)["revive"]))])
	var previous_element: StringName = get_profile(get_active_id())["element"]
	_sync_active_from_player()
	_active_index = slot
	_switch_cooldown = SWITCH_COOLDOWN
	_apply_active_to_player()
	_apply_stamina_to_player()
	var combo_name := _try_trigger_combo(previous_element, player as Node2D)
	var followup := _try_trigger_followup(player as Node2D)
	party_changed.emit()
	return {"ok": true, "reason": "", "combo": combo_name, "followup": followup}

# Gọi khi người trên sân dùng kỹ năng hoặc đánh trúng, mở cửa sổ phối hợp.
func notify_combat_action() -> void:
	_combat_window = COMBO_WINDOW

# Gọi khi người trên sân dùng E/R: mở cửa sổ đòn nối khi đổi người.
func notify_skill_used() -> void:
	_followup_window = FOLLOWUP_WINDOW

func _try_trigger_followup(player: Node2D) -> bool:
	if _followup_window <= 0.0 or _followup_cooldown > 0.0:
		return false
	_followup_window = 0.0
	_followup_cooldown = FOLLOWUP_COOLDOWN
	var profile := get_profile(get_active_id())
	var damage: float = FOLLOWUP_DAMAGE_RATIO * float(profile["attack_damage"])
	var hit_count := 0
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Node2D
		if not enemy or bool(enemy.get("is_dead")):
			continue
		if player.global_position.distance_to(enemy.global_position) > FOLLOWUP_RADIUS or _is_wall_between(player, enemy.global_position):
			continue
		if enemy.has_method("take_damage"):
			enemy.call("take_damage", damage, (enemy.global_position - player.global_position).normalized())
			hit_count += 1
	var ring: Node2D = preload("res://scripts/combo_ring.gd").new()
	ring.set("radius", FOLLOWUP_RADIUS)
	ring.set("color", Color(1.0, 0.95, 0.75, 1.0))
	var parent := get_tree().current_scene if get_tree().current_scene else player.get_parent()
	parent.add_child(ring)
	ring.global_position = player.global_position
	_send_feedback("Đòn nối!")
	followup_triggered.emit(hit_count)
	return true

# Người trên sân hết máu: đổi người còn sống. Trả về false nếu cả đội đã gục.
func handle_active_fallen() -> bool:
	_sync_active_from_player()
	var state := _get_state(get_active_id())
	state["hp"] = 0.0
	state["revive"] = REVIVE_SECONDS
	var next_slot := _first_alive_slot(get_active_id())
	if next_slot < 0:
		_wiped = true
		party_changed.emit()
		return false
	var fallen_name: String = get_profile(get_active_id())["name"]
	_active_index = next_slot
	_apply_active_to_player()
	_apply_stamina_to_player()
	_send_feedback("%s đã gục!" % fallen_name)
	party_changed.emit()
	return true

# Player mới vào scene. Sau khi cả đội gục và chơi lại, mọi người hồi đầy máu.
func bind_player(player: Node) -> void:
	_player = player
	if _wiped:
		_wiped = false
		_states.clear()
		_buff_left = 0.0
	_apply_active_to_player()
	party_changed.emit()

# Tháp Thử Thách: cả đội đầy máu và thể lực, hết gục, hết chờ chiêu, hết hiệu ứng chiêu cũ; giữ Năng lượng.
func refresh_party() -> void:
	_sync_active_from_player()
	for character_id in _party:
		var state := _get_state(character_id)
		state["hp"] = float(get_profile(character_id)["max_health"])
		state["stamina"] = MAX_STAMINA
		state["energy"] = 100.0
		for key in ["revive", "e_cd", "r_cd", "q_cd"]:
			state[key] = 0.0
	_wiped = false
	_buff_left = 0.0
	get_tree().call_group("moon_forest", "reset_cooldown") # Lưu Ảnh tính giờ chờ ở đó
	var player := _find_player()
	var skill := player.get_node_or_null("SkillComponent") if player else null
	if skill:
		skill.call("clear_effects")
	_apply_active_to_player()
	_apply_stamina_to_player()
	party_changed.emit()

func to_dict() -> Dictionary:
	_sync_active_from_player()
	var party_ids: Array = []
	for character_id in _party:
		party_ids.append(str(character_id))
	var states: Dictionary = {}
	for character_id in _states:
		var state: Dictionary = _states[character_id]
		states[str(character_id)] = {"hp": state["hp"], "energy": state["energy"], "stamina": state["stamina"], "revive": state["revive"]}
	var levels: Dictionary = {}
	for character_id in _levels:
		levels[str(character_id)] = _levels[character_id].duplicate()
	var weapons: Dictionary = {}
	for character_id in _weapons:
		weapons[str(character_id)] = str(_weapons[character_id])
	var refine: Dictionary = {}
	for character_id in _refine:
		refine[str(character_id)] = int(_refine[character_id])
	var tree_nodes: Array = []
	for node_id in _tree_nodes:
		tree_nodes.append(str(node_id))
	var bond: Dictionary = {}
	for character_id in _bond:
		bond[str(character_id)] = float(_bond[character_id])
	return {"schema_version": SCHEMA_VERSION, "party": party_ids, "active_index": _active_index, "states": states, "levels": levels, "weapons": weapons, "skill_tree": tree_nodes, "refine": refine, "bond": bond}

static func is_valid_snapshot(data: Variant) -> bool:
	if not data is Dictionary or int(data.get("schema_version", 0)) > SCHEMA_VERSION:
		return false
	var party: Variant = data.get("party", [str(PROTAGONIST_ID)])
	if not party is Array or party.is_empty() or party.size() > MAX_PARTY_SIZE or str(party[0]) != str(PROTAGONIST_ID):
		return false
	var seen: Dictionary = {}
	for character_id in party:
		if seen.has(str(character_id)):
			return false
		seen[str(character_id)] = true
	var active_index := int(data.get("active_index", 0))
	if active_index < 0 or active_index >= party.size():
		return false
	var states: Variant = data.get("states", {})
	if not states is Dictionary:
		return false
	for state in states.values():
		if not state is Dictionary:
			return false
		if float(state.get("hp", 0.0)) < 0.0 or float(state.get("energy", 0.0)) < 0.0 or float(state.get("revive", 0.0)) < 0.0:
			return false
	var levels: Variant = data.get("levels", {})
	if not levels is Dictionary:
		return false
	for entry in levels.values():
		if not entry is Dictionary or int(entry.get("level", 1)) < 1 or int(entry.get("xp", 0)) < 0:
			return false
	var weapons: Variant = data.get("weapons", {})
	if not weapons is Dictionary:
		return false
	for weapon_id in weapons.values():
		if not weapon_id is String or INVENTORY_SCRIPT.get_weapon_info(StringName(weapon_id)).is_empty():
			return false
	var tree_nodes: Variant = data.get("skill_tree", [])
	if not tree_nodes is Array:
		return false
	for node_id in tree_nodes:
		if not node_id is String or not _is_tree_node_id(node_id):
			return false
	var bond: Variant = data.get("bond", {})
	if not bond is Dictionary:
		return false
	for seconds in bond.values():
		if not (seconds is float or seconds is int) or not is_finite(float(seconds)) or float(seconds) < 0.0:
			return false
	return true

static func _is_tree_node_id(node_id: String) -> bool:
	for branch in SKILL_TREE:
		for node in branch["nodes"]:
			if node["id"] == node_id:
				return true
	return false

# Save cũ không có dữ liệu tổ đội sẽ trở về đội chỉ có nhân vật chính.
func load_from_dict(data: Dictionary) -> bool:
	if not is_valid_snapshot(data):
		return false
	var saved_party: Array = data.get("party", [str(PROTAGONIST_ID)])
	var saved_active_id := StringName(str(saved_party[int(data.get("active_index", 0))]))
	# Nạp cấp trước máu, vì máu được kẹp theo máu tối đa của cấp. Save cũ không có cấp thì mọi người cấp 1.
	_levels.clear()
	var saved_levels: Dictionary = data.get("levels", {})
	for raw_id in saved_levels:
		var level := mini(int(saved_levels[raw_id].get("level", 1)), MAX_LEVEL)
		var xp := 0 if level >= MAX_LEVEL else mini(int(saved_levels[raw_id].get("xp", 0)), xp_to_next(level) - 1)
		_levels[StringName(str(raw_id))] = {"level": level, "xp": xp}
	# Cây kỹ năng cũng đổi máu tối đa nên nạp trước máu. Save cũ không có thì chưa mở nút nào.
	_tree_nodes.clear()
	for node_id in data.get("skill_tree", []):
		_tree_nodes[str(node_id)] = true
	_refund_extra_nodes.call_deferred() # nhiệm vụ và ví nạp sau
	# Nạp vũ khí trước máu vì cũng đổi chỉ số. Save cũ không có vũ khí thì mọi người tay không;
	# vũ khí sai loại với nhân vật (vd. Lính canh đổi kiếm sang thương 2026-12-01) được trả về túi
	# sau khi túi đồ nạp xong (túi nạp sau tổ đội nên phải chờ tới khung hình sau).
	# Save cũ không có mức rèn thì mọi người 0.
	_refine.clear()
	var saved_refine: Variant = data.get("refine", {})
	if saved_refine is Dictionary:
		for raw_id in saved_refine:
			var step := clampi(int(saved_refine[raw_id]), 0, REFINE_MAX)
			if step > 0:
				_refine[StringName(str(raw_id))] = step
	# Save cũ không có độ thân thiết thì mọi người 0.
	_bond.clear()
	_bond_clock = -1.0
	var saved_bond: Dictionary = data.get("bond", {})
	for raw_id in saved_bond:
		if StringName(str(raw_id)) != PROTAGONIST_ID:
			_bond[StringName(str(raw_id))] = minf(float(saved_bond[raw_id]), BOND_THRESHOLDS[BOND_THRESHOLDS.size() - 1])
	_weapons.clear()
	var saved_weapons: Dictionary = data.get("weapons", {})
	for raw_id in saved_weapons:
		var character_id := StringName(str(raw_id))
		var weapon_id := StringName(str(saved_weapons[raw_id]))
		var profile := get_profile(character_id)
		if profile.is_empty():
			continue
		if INVENTORY_SCRIPT.get_weapon_info(weapon_id)["type"] == profile["weapon_type"]:
			_weapons[character_id] = weapon_id
		else:
			_return_weapon_to_bag.call_deferred(weapon_id)
	_party.clear()
	for raw_id in saved_party:
		var character_id := StringName(str(raw_id))
		if character_id == PROTAGONIST_ID or _gacha().is_owned(character_id):
			_party.append(character_id)
	_states.clear()
	var saved_states: Dictionary = data.get("states", {})
	for raw_id in saved_states:
		var character_id := StringName(str(raw_id))
		if get_profile(character_id).is_empty():
			continue
		var saved: Dictionary = saved_states[raw_id]
		var state := _get_state(character_id)
		state["hp"] = minf(float(saved.get("hp", state["hp"])), float(get_profile(character_id)["max_health"]))
		state["energy"] = float(saved.get("energy", 0.0))
		state["stamina"] = clampf(float(saved.get("stamina", MAX_STAMINA)), 0.0, MAX_STAMINA)
		state["revive"] = float(saved.get("revive", 0.0))
		if float(state["hp"]) <= 0.0 and float(state["revive"]) <= 0.0:
			state["revive"] = REVIVE_SECONDS
	_switch_cooldown = 0.0
	_combo_cooldown = 0.0
	_combat_window = 0.0
	_followup_window = 0.0
	_followup_cooldown = 0.0
	_wiped = false
	_active_index = maxi(_party.find(saved_active_id), 0)
	if is_fallen(get_active_id()):
		var alive_slot := _first_alive_slot(get_active_id())
		if alive_slot >= 0:
			_active_index = alive_slot
		else:
			var state := _get_state(get_active_id())
			state["hp"] = float(get_profile(get_active_id())["max_health"]) * REVIVE_HEALTH_RATIO
			state["revive"] = 0.0
	_apply_active_to_player()
	party_changed.emit()
	return true

func _inventory() -> Node:
	return get_node("/root/InventoryManager")

func _gacha() -> Node:
	return get_node("/root/GachaManager")

func _find_player() -> Node:
	if is_instance_valid(_player) and _player.is_inside_tree():
		return _player
	return get_tree().get_first_node_in_group("player")

func _get_state(character_id: StringName) -> Dictionary:
	if not _states.has(character_id):
		_states[character_id] = {"hp": float(get_profile(character_id)["max_health"]), "energy": 0.0, "e_cd": 0.0, "r_cd": 0.0, "q_cd": 0.0, "stamina": MAX_STAMINA, "revive": 0.0}
	return _states[character_id]

func _first_alive_slot(excluded_id: StringName) -> int:
	for slot in _party.size():
		if _party[slot] != excluded_id and not is_fallen(_party[slot]):
			return slot
	return -1

func _switch_failure(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason, "combo": "", "followup": false}

func _sync_active_from_player() -> void:
	var player := _find_player()
	if not player:
		return
	var state := _get_state(get_active_id())
	var health := float(player.get("current_health"))
	if health > 0.0:
		state["revive"] = 0.0
		_wiped = false
	state["hp"] = health
	var skill := player.get_node_or_null("SkillComponent")
	if skill:
		state["energy"] = float(skill.get("current_energy"))
		state["e_cd"] = float(skill.get("e_cooldown_timer"))
		state["r_cd"] = float(skill.get("r_cooldown_timer"))
		state["q_cd"] = float(skill.get("q_cooldown_timer"))
	state["stamina"] = float(player.get("stamina"))

# Đổi người: Player nhận thể lực đã lưu của người vào sân. Chỉ gọi khi đổi người, không gọi lúc
# tải game (Player tự nạp thể lực của mình từ save).
func _apply_stamina_to_player() -> void:
	var player := _find_player()
	if not player:
		return
	player.set("stamina", float(_get_state(get_active_id())["stamina"]))
	if player.has_signal("stamina_changed"):
		player.emit_signal("stamina_changed", float(player.get("stamina")), float(player.get("max_stamina")))

func _apply_active_to_player() -> void:
	var player := _find_player()
	if not player or not player.has_method("apply_party_member"):
		return
	var character_id := get_active_id()
	var profile := get_profile(character_id)
	var state := _get_state(character_id)
	player.call("apply_party_member", profile, float(state["hp"]))
	var skill := player.get_node_or_null("SkillComponent")
	if skill:
		var element: Dictionary = ELEMENTS[profile["element"]]
		var own_kit := get_skill_kit(character_id)
		var kit := {"e": own_kit["e"], "r": own_kit["r"], "tint": element["color"], "damage_scale": float(profile["attack_damage"]) / BASE_ATTACK,
			"q": own_kit.get("q", {}), "passive": own_kit.get("passive", {}), "defense": float(profile.get("defense", 0.0)), "mana_regen": float(profile.get("mana_regen", 1.0))}
		if character_id == PROTAGONIST_ID:
			kit["damage_scale"] = float(kit["damage_scale"]) * (1.0 + tree_bonus("skill_damage"))
			kit["energy_regen_bonus"] = tree_bonus("energy_regen")
			kit["sword_energy_bonus"] = tree_bonus("sword_energy")
			kit["damage_reduction"] = tree_bonus("damage_reduction")
		skill.call("apply_member_kit", kit, float(state["energy"]), float(state["e_cd"]), float(state["r_cd"]), float(state["q_cd"]))

func _on_roster_changed() -> void:
	# Tăng bậc làm đổi chỉ số của người đang trên sân.
	_sync_active_from_player()
	_apply_active_to_player()
	party_changed.emit()

func _combo_key(first: StringName, second: StringName) -> String:
	var names := [str(first), str(second)]
	names.sort()
	return "%s+%s" % names

func _try_trigger_combo(previous_element: StringName, player: Node2D) -> String:
	var profile := get_profile(get_active_id())
	var new_element: StringName = profile["element"]
	if _combat_window <= 0.0 or _combo_cooldown > 0.0 or previous_element == new_element:
		return ""
	var combo: Dictionary = COMBOS[_combo_key(previous_element, new_element)]
	_combat_window = 0.0
	_combo_cooldown = COMBO_COOLDOWN
	var damage: float = float(combo["damage"]) * float(profile["attack_damage"]) / BASE_ATTACK
	var hit_count := 0
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Node2D
		if not enemy or bool(enemy.get("is_dead")):
			continue
		if player.global_position.distance_to(enemy.global_position) > COMBO_RADIUS or _is_wall_between(player, enemy.global_position):
			continue
		var status := enemy.get_node_or_null("StatusEffectComponent") as StatusEffectComponent
		if status and combo.has("slow"):
			status.apply_slow(float(combo["slow"]), float(combo["slow_time"]))
		if status and &"water" in [previous_element, new_element]:
			status.apply_wet(StatusEffectComponent.WET_TIME)
		if status and combo.has("stun"):
			status.apply_hard_cc(float(combo["stun"]))
		if enemy.has_method("take_damage"):
			enemy.call("take_damage", damage, (enemy.global_position - player.global_position).normalized())
			hit_count += 1
	_spawn_combo_ring(player, ELEMENTS[new_element]["color"])
	_send_feedback("Phối hợp: %s!" % combo["name"])
	combo_triggered.emit(combo["name"], hit_count)
	return combo["name"]

func _is_wall_between(player: Node2D, target: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(player.global_position, target)
	query.collision_mask = 1
	return not player.get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func _spawn_combo_ring(player: Node2D, color: Color) -> void:
	var ring: Node2D = preload("res://scripts/combo_ring.gd").new()
	ring.set("radius", COMBO_RADIUS)
	ring.set("color", color)
	var parent := get_tree().current_scene if get_tree().current_scene else player.get_parent()
	parent.add_child(ring)
	ring.global_position = player.global_position

func _send_feedback(message: String) -> void:
	var player := _find_player()
	var skill := player.get_node_or_null("SkillComponent") if player else null
	if skill:
		skill.skill_feedback.emit(message)
