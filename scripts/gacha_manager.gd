extends Node

# GachaManager - Quay nhân vật 5 sao, bảo hiểm và danh sách nhân vật sở hữu.
# Kết quả mỗi lượt chỉ phụ thuộc seed và số lượt đã quay (đều nằm trong save),
# nên F5 rồi F9 không thể quay lại để đổi kết quả.

signal roster_changed

const SCHEMA_VERSION: int = 1
const COST_PER_PULL: int = 10
const RATE_FIVE_STAR: float = 0.02
const PITY_PULLS: int = 40
const MAX_RANK: int = 5
const RANK_SPEED_BONUS: float = 0.1
const RANK_COMBAT_BONUS: float = 0.1
const GOLD_PER_OVERFLOW_ITEM: int = 5
const LEGACY_SAVE_SEED: String = "shiroi_legacy_save"
# (2026-12-19) docs/GACHA.md. Nhân vật mục tiêu: ra nhân vật thì TARGET_RATE đúng mục tiêu, trượt thì lần sau chắc chắn.
# (2026-12-27, chủ dự án) Vòng đặc biệt: khóa ai thì chắc chắn ra người đó, không trượt.
const TARGET_RATE: float = 0.5
const HISTORY_SIZE: int = 50
# Trùng khi đã đủ Tinh Hồn cho mọi bậc cung mệnh thì đổi thành Tinh Vẫn.
const EXCESS_SOUL_TINH_VAN: int = 25
# Đổi vàng lấy Tinh Vẫn: EXCHANGE_GOLD_PER vàng mỗi Tinh Vẫn, đổi theo gói EXCHANGE_STEP, tối đa EXCHANGE_DAILY_MAX mỗi ngày.
const EXCHANGE_GOLD_PER: int = 20
const EXCHANGE_STEP: int = 10
const EXCHANGE_DAILY_MAX: int = 20

# Tên do chủ dự án chốt (2026-12-27); mã giữ nguyên để save cũ chạy.
const CHARACTERS: Array = [
	{"id": &"gacha_char_01", "name": "Xích Viêm", "job": &"blacksmith", "job_name": "Thợ rèn", "sprite_sheet": "res://assets/characters/gacha_char_01/gacha_char_01_walk_sheet_8dir.png", "portrait": "res://assets/characters/gacha_char_01/gacha_char_01_portrait.png", "art": "res://assets/characters/gacha_char_01/gacha_char_01_character.png", "work_speed": 2.0, "color": Color(0.85, 0.42, 0.25), "element": &"fire", "weapon_type": &"hammer", "max_health": 110.0, "attack_damage": 26.0, "defense": 0.10, "mana_regen": 0.9},
	{"id": &"gacha_char_02", "name": "Tiểu Mộng", "job": &"alchemist", "job_name": "Dược sư", "sprite_sheet": "res://assets/characters/tieu_mong/tieu_mong_walk_sheet_8dir.png", "portrait": "res://assets/characters/tieu_mong/tieu_mong_portrait.png", "art": "res://assets/characters/tieu_mong/tieu_mong_character.png", "work_speed": 2.0, "color": Color(0.35, 0.78, 0.5), "element": &"water", "weapon_type": &"magic", "max_health": 90.0, "attack_damage": 16.0, "defense": 0.05, "mana_regen": 1.3},
	{"id": &"gacha_char_03", "name": "Diệp Nhi", "job": &"lumberjack", "job_name": "Tiều phu", "sprite_sheet": "res://assets/characters/gacha_char_03/gacha_char_03_walk_sheet_8dir.png", "portrait": "res://assets/characters/gacha_char_03/gacha_char_03_portrait.png", "art": "res://assets/characters/gacha_char_03/gacha_char_03_character.png", "work_speed": 2.0, "color": Color(0.62, 0.48, 0.3), "element": &"wind", "weapon_type": &"bow", "max_health": 105.0, "attack_damage": 22.0, "defense": 0.05, "mana_regen": 1.1},
	{"id": &"gacha_char_04", "name": "Lão Thạch", "job": &"miner", "job_name": "Thợ mỏ", "sprite_sheet": "res://assets/characters/gacha_char_04/gacha_char_04_walk_sheet_8dir.png", "portrait": "res://assets/characters/gacha_char_04/gacha_char_04_portrait.png", "art": "res://assets/characters/gacha_char_04/gacha_char_04_character.png", "work_speed": 2.0, "color": Color(0.55, 0.62, 0.75), "element": &"earth", "weapon_type": &"hammer", "max_health": 130.0, "attack_damage": 18.0, "defense": 0.15, "mana_regen": 0.9},
	{"id": &"gacha_char_05", "name": "Hoàng Cái", "job": &"guard", "job_name": "Lính canh", "sprite_sheet": "res://assets/characters/gacha_char_05/gacha_char_05_walk_sheet_8dir.png", "portrait": "res://assets/characters/gacha_char_05/gacha_char_05_portrait.png", "art": "res://assets/characters/gacha_char_05/gacha_char_05_character.png", "work_speed": 2.0, "color": Color(0.8, 0.3, 0.45), "element": &"earth", "weapon_type": &"spear", "max_health": 150.0, "attack_damage": 15.0, "defense": 0.25, "mana_regen": 0.8}
]

# (2026-12-26) Vòng đặc biệt: hai nhân vật chỉ ra ở vòng này, có chiêu Q riêng. Tên, nghề, nguyên tố là tạm.
# Chưa có hình đi bộ ("sprite_sheet") của cả hai thì vòng ghi "Sắp ra mắt" và không quay được: chép hình vào đúng
# đường dẫn dưới đây là vòng tự mở (sau khi hạ Thủ Lĩnh Slime). Bản sau muốn đổi nhân vật thì chỉ đưa khỏi vòng, không xóa dòng.
const SPECIAL_COST: int = 15
const SPECIAL_GIFT_TINH_VAN: int = 150
const SPECIAL_BOSS: StringName = &"slime_king_boss"
const SPECIAL_ART := "res://assets/characters/%s/%s_%s.png"
const SPECIAL_CHARACTERS: Array = [
	{"id": &"gacha_special_01", "name": "Sương Ly", "job": &"guard", "job_name": "Lính canh", "work_speed": 2.0, "color": Color(0.75, 0.86, 1.0), "element": &"ice", "weapon_type": &"sword", "max_health": 115.0, "attack_damage": 28.0, "defense": 0.10, "mana_regen": 1.0},
	{"id": &"gacha_special_02", "name": "Lạc Nhi", "job": &"alchemist", "job_name": "Dược sư", "work_speed": 2.0, "color": Color(1.0, 0.86, 0.5), "element": &"light", "weapon_type": &"magic", "max_health": 95.0, "attack_damage": 14.0, "defense": 0.05, "mana_regen": 1.2},
]

# Trọng số tương đối giữa các phần thưởng của lượt không ra nhân vật.
const LOOT_TABLE: Array = [
	{"weight": 37, "gold": true, "min": 20, "max": 60},
	{"weight": 14, "item_id": &"wood", "min": 3, "max": 6},
	{"weight": 13, "item_id": &"stone", "min": 3, "max": 6},
	{"weight": 13, "item_id": &"herb", "min": 2, "max": 5},
	{"weight": 8, "item_id": &"slime_gel", "min": 1, "max": 3},
	{"weight": 7, "item_id": &"wind_crystal", "min": 1, "max": 2}
]

var _seed: String = ""
var _total_pulls: int = 0
var _pity: int = 0
var _roster: Dictionary = {} # character_id -> {"rank": int, "souls": int}
var _target: StringName = &"" # nhân vật mục tiêu; rỗng = ra ngẫu nhiên như cũ
var _target_guaranteed: bool = false # lần ra nhân vật trước trượt mục tiêu
var _history: Array = [] # kết quả gần nhất (mới nhất ở cuối), tối đa HISTORY_SIZE
var _exchange_day: String = ""
# Vòng đặc biệt đếm bảo hiểm và mục tiêu riêng.
var _special_pity: int = 0
var _special_target: StringName = &""
var _special_gift: bool = false # đã nhận Tinh Vẫn tặng lúc mở vòng
var _specials: Array = [] # SPECIAL_CHARACTERS kèm đường dẫn những hình đã có
var special_art_ready: bool = false # đủ hình của cả hai nhân vật (test đặt tay)
var _exchanged_today: int = 0

func _ready() -> void:
	_seed = str(randi())
	special_art_ready = true
	for data in SPECIAL_CHARACTERS:
		var character: Dictionary = data.duplicate()
		for part in [["sprite_sheet", "walk_sheet_8dir"], ["portrait", "portrait"], ["art", "character"], ["banner", "banner"]]:
			var path: String = SPECIAL_ART % [data["id"], data["id"], part[1]]
			if ResourceLoader.exists(path):
				character[part[0]] = path
		# Ảnh cảnh quay trúng (pull_scene.gd): _scene_1.jpg, _scene_2.jpg, ... Không có thì dùng màn nhân vật thường.
		var scenes: Array[String] = []
		while ResourceLoader.exists("res://assets/characters/%s/%s_scene_%d.jpg" % [data["id"], data["id"], scenes.size() + 1]):
			scenes.append("res://assets/characters/%s/%s_scene_%d.jpg" % [data["id"], data["id"], scenes.size() + 1])
		if scenes.size() >= 3:
			character["scenes"] = scenes
		special_art_ready = special_art_ready and character.has("sprite_sheet")
		_specials.append(character)

func get_characters() -> Array:
	return CHARACTERS

func get_special_characters() -> Array:
	return _specials

# Mọi nhân vật để các bảng liệt kê; hai nhân vật đặc biệt chỉ có mặt khi vòng đã ra mắt hoặc đã sở hữu.
func get_all_characters() -> Array:
	return CHARACTERS + _specials.filter(func(character: Dictionary) -> bool: return special_art_ready or is_owned(character["id"]))

# Lý do chưa quay được vòng đặc biệt; rỗng là quay được.
func get_special_lock_reason() -> String:
	if not special_art_ready:
		return "Sắp ra mắt."
	if not bool(get_node("/root/WorldState").call("is_unique_boss_defeated", SPECIAL_BOSS)):
		return "Hạ Thủ Lĩnh Slime để mở."
	return ""

# Tặng một lần khi vòng quay được (cả người đã hạ boss từ trước). Trả về số Tinh Vẫn vừa tặng.
func claim_special_gift() -> int:
	if _special_gift or get_special_lock_reason() != "":
		return 0
	_special_gift = true
	get_node("/root/WalletManager").call("add_tinh_van", SPECIAL_GIFT_TINH_VAN)
	return SPECIAL_GIFT_TINH_VAN

func get_character(character_id: StringName) -> Dictionary:
	for character in CHARACTERS + _specials:
		if character["id"] == character_id:
			return character
	return {}

func is_owned(character_id: StringName) -> bool:
	return _roster.has(character_id)

func get_rank(character_id: StringName) -> int:
	return int(_roster.get(character_id, {}).get("rank", 0))

func get_souls(character_id: StringName) -> int:
	return int(_roster.get(character_id, {}).get("souls", 0))

func get_pity(special: bool = false) -> int:
	return _special_pity if special else _pity

func get_total_pulls() -> int:
	return _total_pulls

func get_work_speed(character_id: StringName) -> float:
	var character := get_character(character_id)
	if character.is_empty() or not is_owned(character_id):
		return 1.0
	return float(character["work_speed"]) * (1.0 + RANK_SPEED_BONUS * get_rank(character_id))

func get_combat_multiplier(character_id: StringName) -> float:
	return 1.0 + RANK_COMBAT_BONUS * get_rank(character_id)

func get_cost(special: bool = false) -> int:
	return SPECIAL_COST if special else COST_PER_PULL

func get_target(special: bool = false) -> StringName:
	return _special_target if special else _target

func is_target_guaranteed(special: bool = false) -> bool:
	return special or _target_guaranteed

# Đổi mục tiêu giữ nguyên trạng thái "lần sau chắc chắn" (áp cho mục tiêu mới).
func set_target(character_id: StringName, special: bool = false) -> bool:
	if character_id != &"" and not (get_special_characters() if special else CHARACTERS).any(func(character: Dictionary) -> bool: return character["id"] == character_id):
		return false
	if special:
		_special_target = character_id
	else:
		_target = character_id
	roster_changed.emit()
	return true

func get_history() -> Array:
	return _history.duplicate(true)

# Ngày đổi Tinh Vẫn theo lịch máy, dùng chung ngày của Cửa hàng (BaseManager.get_shop_day).
func _today() -> String:
	var base := get_node_or_null("/root/BaseManager")
	return str(base.call("get_shop_day")) if base else Time.get_date_string_from_system()

func get_exchange_left() -> int:
	return EXCHANGE_DAILY_MAX - (_exchanged_today if _exchange_day == _today() else 0)

# Đổi một gói EXCHANGE_STEP Tinh Vẫn. Trả về lý do thất bại, rỗng nếu thành công.
func exchange_gold() -> String:
	if get_exchange_left() < EXCHANGE_STEP:
		return "Hôm nay đã đổi đủ %d Tinh Vẫn." % EXCHANGE_DAILY_MAX
	var wallet := get_node("/root/WalletManager")
	var gold := EXCHANGE_GOLD_PER * EXCHANGE_STEP
	if not bool(wallet.call("spend_gold", gold)):
		return "Cần %d vàng." % gold
	if _exchange_day != _today():
		_exchange_day = _today()
		_exchanged_today = 0
	_exchanged_today += EXCHANGE_STEP
	wallet.call("add_tinh_van", EXCHANGE_STEP)
	return ""

# Chỉ dùng cho nút debug F3 khi kiểm thử và demo tổ đội.
func debug_unlock_all() -> void:
	for character in CHARACTERS + _specials:
		if not is_owned(character["id"]):
			_roster[character["id"]] = {"rank": 0, "souls": 0}
	roster_changed.emit()

# Trả về {"ok": bool, "reason": String, "results": Array}.
func pull(count: int, special: bool = false) -> Dictionary:
	if count != 1 and count != 10:
		return _failure("Số lượt quay không hợp lệ.")
	if special and get_special_lock_reason() != "":
		return _failure(get_special_lock_reason())
	var wallet := get_node_or_null("/root/WalletManager")
	var inventory := get_node_or_null("/root/InventoryManager")
	if not wallet or not inventory:
		return _failure("Thiếu hệ thống ví hoặc túi đồ.")
	if bool(inventory.get("is_debug_testing")):
		return _failure("Túi đồ đang ở chế độ kiểm thử.")
	if not wallet.call("spend_tinh_van", get_cost(special) * count):
		return _failure("Không đủ Tinh Vẫn.")
	var results: Array = []
	for _i in count:
		var result := _resolve_pull(wallet, inventory, special)
		results.append(result)
		_history.append(result.duplicate())
	while _history.size() > HISTORY_SIZE:
		_history.pop_front()
	var event_bus := get_node_or_null("/root/EventBus")
	if event_bus:
		event_bus.gacha_pulled.emit(count)
	return {"ok": true, "reason": "", "results": results}

func rank_up(character_id: StringName) -> bool:
	if not is_owned(character_id) or get_souls(character_id) < 1 or get_rank(character_id) >= MAX_RANK:
		return false
	_roster[character_id]["souls"] = get_souls(character_id) - 1
	_roster[character_id]["rank"] = get_rank(character_id) + 1
	roster_changed.emit()
	return true

func _failure(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason, "results": []}

func _resolve_pull(wallet: Node, inventory: Node, special: bool = false) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	# (2026-12-27) Băm bằng SHA-256: hash() cho hai lượt liền nhau hạt giống gần nhau, làm lượt bảo hiểm trúng mục tiêu 47,6% thay vì 50%.
	rng.seed = ("%s:%d" % [_seed, _total_pulls]).sha256_buffer().decode_s64(0)
	_total_pulls += 1
	var pity := get_pity(special) + 1
	var is_character := pity >= PITY_PULLS or rng.randf() < RATE_FIVE_STAR
	if special:
		_special_pity = 0 if is_character else pity
	else:
		_pity = 0 if is_character else pity
	if is_character:
		return _grant_character(rng, special)
	return _grant_loot(rng, wallet, inventory)

func _grant_character(rng: RandomNumberGenerator, special: bool = false) -> Dictionary:
	var character_id := _pick_character(rng, special)
	var is_new := not is_owned(character_id)
	var result := {"type": "character", "character_id": character_id, "is_new": is_new, "tinh_van": 0}
	if is_new:
		_roster[character_id] = {"rank": 0, "souls": 0}
	elif get_rank(character_id) + get_souls(character_id) >= MAX_RANK:
		# Đã đủ Tinh Hồn cho mọi bậc: đổi thành Tinh Vẫn thay vì cộng Tinh Hồn vô dụng.
		get_node("/root/WalletManager").call("add_tinh_van", EXCESS_SOUL_TINH_VAN)
		result["tinh_van"] = EXCESS_SOUL_TINH_VAN
	else:
		_roster[character_id]["souls"] = get_souls(character_id) + 1
	roster_changed.emit()
	return result

# Có mục tiêu: chắc chắn (vòng đặc biệt, hoặc sau một lần trượt) hoặc TARGET_RATE ra mục tiêu, trượt thì ra một người khác.
func _pick_character(rng: RandomNumberGenerator, special: bool = false) -> StringName:
	var pool: Array = _specials if special else CHARACTERS
	var target := get_target(special)
	if target == &"":
		return pool[rng.randi_range(0, pool.size() - 1)]["id"]
	var hit := is_target_guaranteed(special) or rng.randf() < TARGET_RATE
	if not special:
		_target_guaranteed = not hit
	if hit:
		return target
	var others: Array[StringName] = []
	for character in pool:
		if character["id"] != target:
			others.append(character["id"])
	return others[rng.randi_range(0, others.size() - 1)]

func _grant_loot(rng: RandomNumberGenerator, wallet: Node, inventory: Node) -> Dictionary:
	var entry := _pick_loot_entry(rng)
	var amount := rng.randi_range(int(entry["min"]), int(entry["max"]))
	if entry.get("gold", false):
		wallet.call("add_gold", amount)
		return {"type": "gold", "amount": amount}
	var item_id: StringName = entry["item_id"]
	# Túi đầy thì đổi phần dư thành vàng để không mất phần thưởng.
	var overflow := amount
	if inventory.call("can_add_item", item_id, amount):
		overflow = int(inventory.call("add_item", item_id, amount))
	var converted_gold := overflow * GOLD_PER_OVERFLOW_ITEM
	if converted_gold > 0:
		wallet.call("add_gold", converted_gold)
	return {"type": "item", "item_id": item_id, "amount": amount - overflow, "converted_gold": converted_gold}

func _pick_loot_entry(rng: RandomNumberGenerator) -> Dictionary:
	var total := 0
	for entry in LOOT_TABLE:
		total += int(entry["weight"])
	var roll := rng.randi_range(1, total)
	for entry in LOOT_TABLE:
		roll -= int(entry["weight"])
		if roll <= 0:
			return entry
	return LOOT_TABLE[0]

func to_dict() -> Dictionary:
	var roster_safe: Dictionary = {}
	for character_id in _roster:
		roster_safe[str(character_id)] = _roster[character_id].duplicate()
	var history_safe: Array = []
	for entry in _history:
		var safe: Dictionary = entry.duplicate()
		for key in ["character_id", "item_id"]:
			if safe.has(key):
				safe[key] = str(safe[key])
		history_safe.append(safe)
	return {"schema_version": SCHEMA_VERSION, "seed": _seed, "total_pulls": _total_pulls, "pity": _pity, "roster": roster_safe,
		"target": str(_target), "target_guaranteed": _target_guaranteed, "history": history_safe,
		"special_pity": _special_pity, "special_target": str(_special_target), "special_gift": _special_gift,
		"exchange_day": _exchange_day, "exchanged_today": _exchanged_today}

static func is_valid_snapshot(data: Variant) -> bool:
	if not data is Dictionary or int(data.get("schema_version", 0)) > SCHEMA_VERSION:
		return false
	if int(data.get("total_pulls", 0)) < 0 or int(data.get("pity", 0)) < 0:
		return false
	var roster: Variant = data.get("roster", {})
	if not roster is Dictionary:
		return false
	for entry in roster.values():
		if not entry is Dictionary or int(entry.get("rank", 0)) < 0 or int(entry.get("souls", 0)) < 0:
			return false
	if not data.get("history", []) is Array or int(data.get("exchanged_today", 0)) < 0:
		return false
	for entry in data.get("history", []):
		if not entry is Dictionary or not str(entry.get("type", "")) in ["character", "gold", "item"]:
			return false
	return true

# Save cũ không có dữ liệu gacha dùng seed cố định để F9 vẫn không đổi được kết quả.
func load_from_dict(data: Dictionary) -> bool:
	if not is_valid_snapshot(data):
		return false
	_seed = str(data.get("seed", LEGACY_SAVE_SEED))
	_total_pulls = int(data.get("total_pulls", 0))
	_pity = clampi(int(data.get("pity", 0)), 0, PITY_PULLS - 1)
	_roster.clear()
	var roster: Dictionary = data.get("roster", {})
	for raw_id in roster:
		var character_id := StringName(str(raw_id))
		if not get_character(character_id).is_empty():
			_roster[character_id] = {"rank": mini(int(roster[raw_id].get("rank", 0)), MAX_RANK), "souls": int(roster[raw_id].get("souls", 0))}
	# Save cũ không có các mục dưới: không mục tiêu, lịch sử trống, chưa đổi Tinh Vẫn hôm nay.
	_target = StringName(str(data.get("target", "")))
	if get_character(_target).is_empty():
		_target = &""
	_target_guaranteed = bool(data.get("target_guaranteed", false))
	_special_pity = clampi(int(data.get("special_pity", 0)), 0, PITY_PULLS - 1)
	_special_target = &""
	set_target(StringName(str(data.get("special_target", ""))), true)
	_special_gift = bool(data.get("special_gift", false))
	_history.clear()
	for entry in data.get("history", []):
		var restored: Dictionary = entry.duplicate()
		for key in ["character_id", "item_id"]:
			if restored.has(key):
				restored[key] = StringName(str(restored[key]))
		# JSON đọc số thành số thực; đưa về số nguyên như lúc quay.
		for key in ["amount", "converted_gold", "tinh_van"]:
			if restored.has(key):
				restored[key] = int(restored[key])
		_history.append(restored)
	while _history.size() > HISTORY_SIZE:
		_history.pop_front()
	_exchange_day = str(data.get("exchange_day", ""))
	_exchanged_today = mini(int(data.get("exchanged_today", 0)), EXCHANGE_DAILY_MAX)
	roster_changed.emit()
	return true
