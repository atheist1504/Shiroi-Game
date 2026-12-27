extends Node2D

# (2026-12-21) Chuỗi nhiệm vụ Rừng Nguyệt Ảnh (docs/NHIEM_VU.md, đã duyệt 2026-11-10) và kỹ năng vùng Q "Lưu Ảnh"
# (docs/COT_TRUYEN.md). Lời thoại theo các câu đã duyệt; câu dẫn, vị trí, con số là giả định của Claude.
# - Bóng người (người quét sân, người bán hàng, đứa trẻ, người học phép) chỉ hiện ban đêm, lặp một động tác rồi khựng.
# - Người giữ đèn đứng ven rừng phía tây Trại, lúc nào cũng có.
# - Đài đá đón trăng giữa rừng phía bắc; khi tới nhiệm vụ 4 có quái canh giữ không rời đài (slime biến thể
#   altar_guardian, leash_radius). Hạ nó: bóng người làm nghi thức chữa thương, nhận Lưu Ảnh (cờ SKILL_FLAG).
# - Q: Lưu Ảnh hồi HEAL_RATIO máu và Năng lượng người ra sân, chờ COOLDOWN giây. Dùng trên đài ban đêm ở nhiệm vụ 5 thì đối chiếu.
# - Nhiệm vụ trong chuỗi xong là tự trả (không cần J) rồi hiện màn chữ.
# Không đổi cấu trúc save: tiến độ ở QuestManager, cờ WorldState SKILL_FLAG và SEEN_FLAG; quái canh giữ không lưu.

const QUESTS: Array[StringName] = [&"moon_01_light", &"moon_02_keeper", &"moon_03_shadows", &"moon_04_altar", &"moon_05_moment"]
const SKILL_FLAG: StringName = &"skill_luu_anh"
const SEEN_FLAG: StringName = &"moon_ghosts_seen"
# (2026-12-21) Lựa chọn sau nhiệm vụ 5: "keep" (các bóng ở lại, đêm vẫn gặp) hoặc "release" (tiễn đi:
# bóng tan hẳn, thêm một mảnh Sổ Sự Thật). Chưa chọn thì đứng trên đài ban đêm bấm F để chọn.
const CHOICE_FLAG: StringName = &"moon_ghost_choice"
const CHOICE_ID: String = "moon_ghosts"
const CHOICE_PAGE: Dictionary = {"text": "Các bóng vẫn đứng đó, chờ hết một nhịp không bao giờ hết.",
	"choices": ["Để họ ở lại", "Tiễn họ đi"], "choice_id": CHOICE_ID}
const HEAL_RATIO: float = 0.5 # phần máu và Năng lượng tối đa hồi lại (2026-12-27, chủ dự án)
const COOLDOWN: float = 60.0
const TALK_RADIUS: float = 36.0
const ALTAR_RADIUS: float = 40.0
const GUARDIAN_LEASH: float = 120.0
const SLIME_SCENE: PackedScene = preload("res://slime.tscn")

const ALTAR_POSITION := Vector2(1380, 300)
const KEEPER_POSITION := Vector2(560, 560)
const GHOSTS: Array[Dictionary] = [
	{"id": "sweeper", "position": Vector2(1060, 1000), "pose": "sweep",
		"text": "Bóng một người cầm chổi quét một khoảng sân không còn ở đó. Quét được vài nhát thì khựng lại, rồi bắt đầu lại từ đầu."},
	{"id": "merchant", "position": Vector2(1720, 720), "pose": "give",
		"text": "Bóng một người bán hàng đang đưa tiền thối. Bàn tay dừng giữa chừng, không ai nhận."},
	{"id": "child", "position": Vector2(650, 1090), "pose": "run",
		"text": "Bóng một đứa trẻ đang chạy, một chân còn chưa chạm đất."},
	{"id": "student", "position": Vector2(1300, 1150), "pose": "read",
		"text": "Bóng một người học phép đang đọc dở một câu. Môi còn mở, câu không bao giờ hết."},
]
const WATCH_GHOSTS: Array[String] = ["merchant", "child", "student"]
const GHOST_COLOR := Color(0.8, 0.92, 1.0, 0.75)

# --- Hình vẽ bằng code ---

class Ghost extends Node2D:
	var pose: String = ""
	var _t: float = 0.0
	var _light: PointLight2D = null

	# Ánh sáng không có nguồn: quầng sáng xanh trăng quanh bóng.
	func _ready() -> void:
		_light = PointLight2D.new()
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1, 1, 1, 1))
		gradient.set_color(1, Color(1, 1, 1, 0))
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(1.0, 0.5)
		texture.width = 128
		texture.height = 128
		_light.texture = texture
		_light.texture_scale = 0.45
		_light.color = Color(0.6, 0.8, 1.0)
		_light.energy = 0.9
		_light.position = Vector2(0, -10)
		add_child(_light)

	func _process(delta: float) -> void:
		if visible:
			_t += delta
			queue_redraw()

	# Lặp một động tác trong 2,4 giây rồi khựng 1,6 giây.
	func _phase() -> float:
		var cycle := fmod(_t, 4.0)
		return minf(cycle / 2.4, 1.0)

	func _draw() -> void:
		var c: Color = GHOST_COLOR
		c.a *= 0.85 + 0.15 * sin(_t * 2.0)
		var p := _phase()
		var lean := 0.0
		if pose == "run":
			lean = 2.0
		draw_circle(Vector2(lean, -17), 3.5, c) # đầu
		draw_rect(Rect2(Vector2(-3 + lean * 0.5, -13), Vector2(6, 9)), c) # thân
		var leg := Color(c, c.a * 0.8)
		match pose:
			"sweep":
				var swing := sin(p * TAU * 3.0) * 5.0 if p < 1.0 else 0.0
				draw_line(Vector2(2, -10), Vector2(6 + swing, 2), Color(c, c.a * 0.9), 1.0)
				draw_line(Vector2(5 + swing, 2), Vector2(9 + swing, 3), Color(c, c.a * 0.9), 2.0)
				draw_rect(Rect2(Vector2(-3, -4), Vector2(2, 5)), leg)
				draw_rect(Rect2(Vector2(1, -4), Vector2(2, 5)), leg)
			"give":
				var reach := p * 4.0
				draw_line(Vector2(3, -10), Vector2(6 + reach, -9), c, 1.5)
				draw_circle(Vector2(7 + reach, -9), 1.0, Color(1.0, 0.95, 0.7, c.a))
				draw_rect(Rect2(Vector2(-3, -4), Vector2(2, 5)), leg)
				draw_rect(Rect2(Vector2(1, -4), Vector2(2, 5)), leg)
			"run":
				var stride := p * 3.0
				draw_line(Vector2(0, -4), Vector2(-3 - stride, 1), leg, 2.0)
				draw_line(Vector2(1, -4), Vector2(4 + stride, -1), leg, 2.0)
				draw_line(Vector2(-2, -11), Vector2(-5 - stride, -7), c, 1.5)
			"read":
				draw_rect(Rect2(Vector2(2, -11), Vector2(5, 4)), Color(0.9, 0.95, 1.0, c.a))
				draw_line(Vector2(4.5, -11), Vector2(4.5, -7), Color(c, c.a * 0.6), 1.0)
				draw_rect(Rect2(Vector2(-3, -4), Vector2(2, 5)), leg)
				draw_rect(Rect2(Vector2(1, -4), Vector2(2, 5)), leg)
			"heal":
				var glow := 0.5 + 0.5 * sin(_t * 4.0)
				draw_line(Vector2(-3, -10), Vector2(-7, -6), c, 1.5)
				draw_line(Vector2(3, -10), Vector2(7, -6), c, 1.5)
				draw_circle(Vector2(0, -4), 3.0 + glow * 2.0, Color(0.6, 1.0, 0.85, 0.25 + 0.25 * glow))
				draw_rect(Rect2(Vector2(-3, -4), Vector2(2, 5)), leg)
				draw_rect(Rect2(Vector2(1, -4), Vector2(2, 5)), leg)
			_:
				draw_rect(Rect2(Vector2(-3, -4), Vector2(2, 5)), leg)
				draw_rect(Rect2(Vector2(1, -4), Vector2(2, 5)), leg)

class Keeper extends Node2D:
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		# Cột đèn gỗ, đèn lồng vàng; người giữ đèn áo nâu, mũ trùm.
		draw_rect(Rect2(Vector2(9, -30), Vector2(2, 30)), Color8(92, 60, 36))
		draw_rect(Rect2(Vector2(9, -31), Vector2(8, 2)), Color8(92, 60, 36))
		var flicker := 0.85 + 0.15 * sin(_t * 7.0)
		draw_circle(Vector2(16, -24), 6.0, Color(1.0, 0.8, 0.4, 0.18 * flicker))
		draw_rect(Rect2(Vector2(14, -28), Vector2(4, 5)), Color(1.0, 0.82, 0.45, flicker))
		draw_rect(Rect2(Vector2(-4, -13), Vector2(8, 11)), Color8(110, 74, 48))
		draw_circle(Vector2(0, -16), 3.5, Color8(236, 196, 160))
		draw_rect(Rect2(Vector2(-4, -20), Vector2(8, 3)), Color8(84, 56, 38))
		draw_rect(Rect2(Vector2(-3, -2), Vector2(2, 3)), Color8(60, 40, 28))
		draw_rect(Rect2(Vector2(1, -2), Vector2(2, 3)), Color8(60, 40, 28))

class Altar extends Node2D:
	var night: bool = false
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		# Đài đá tròn hai bậc, vòng khắc hình trăng; đêm thì vòng khắc phát sáng.
		draw_circle(Vector2(0, 2), 26.0, Color8(70, 72, 78))
		draw_circle(Vector2.ZERO, 24.0, Color8(128, 130, 136))
		draw_circle(Vector2.ZERO, 17.0, Color8(150, 152, 158))
		var glyph := Color(0.6, 0.9, 1.0, 0.35 + 0.25 * sin(_t * 1.5)) if night else Color8(104, 106, 112)
		draw_arc(Vector2.ZERO, 12.0, 0.0, TAU, 32, glyph, 1.5)
		draw_circle(Vector2(-2, 0), 6.0, glyph)
		draw_circle(Vector2(1, -1), 5.5, Color8(150, 152, 158))
		for i in 4:
			var angle := i * TAU / 4.0 + PI / 4.0
			draw_rect(Rect2(Vector2(cos(angle), sin(angle)) * 21.0 - Vector2(2, 2), Vector2(4, 4)), Color8(98, 100, 106))

var _ghosts: Dictionary = {} # id -> Ghost
var _keeper: Keeper = null
var _altar: Altar = null
var _prompt: Label = null
var _guardian: Node2D = null
var _ritual_ghost: Ghost = null
var _self_ghosts: Array[Node2D] = []
var _cooldown_left: float = 0.0
var _snapped: bool = false

func _ready() -> void:
	add_to_group("moon_forest")
	if not InputMap.has_action("skill_q"):
		InputMap.add_action("skill_q")
		var key := InputEventKey.new()
		key.physical_keycode = KEY_Q
		InputMap.action_add_event("skill_q", key)
	_build.call_deferred()
	var quests := get_node("/root/QuestManager")
	quests.quest_ready_to_complete.connect(_on_quest_ready)
	_connect_narrative.call_deferred()

func _connect_narrative() -> void:
	var narrative := get_tree().current_scene.get_node_or_null("NarrativeUI") if get_tree().current_scene else null
	if narrative and narrative.has_signal("choice_made") and not narrative.choice_made.is_connected(_on_choice_made):
		narrative.choice_made.connect(_on_choice_made)

func _build() -> void:
	_altar = Altar.new()
	_altar.name = "MoonAltar"
	_altar.position = ALTAR_POSITION
	add_child(_altar)
	_keeper = Keeper.new()
	_keeper.name = "LampKeeper"
	_keeper.position = KEEPER_POSITION
	add_child(_keeper)
	for data in GHOSTS:
		var ghost := Ghost.new()
		ghost.name = "Ghost_" + str(data["id"])
		ghost.pose = data["pose"]
		ghost.position = data["position"]
		ghost.visible = false
		add_child(ghost)
		_ghosts[data["id"]] = ghost
	_prompt = Label.new()
	_prompt.add_theme_font_size_override("font_size", 7)
	_prompt.add_theme_color_override("font_color", Color(0.75, 0.9, 1.0))
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.size = Vector2(160, 12)
	_prompt.z_index = 10
	_prompt.visible = false
	add_child(_prompt)

# --- Trạng thái ---

func _quests() -> Node:
	return get_node("/root/QuestManager")

func _world() -> Node:
	return get_node("/root/WorldState")

func is_quest_active(quest_id: StringName) -> bool:
	return int(_quests().call("get_quest_status", quest_id)) == 2 # QuestStatus.ACTIVE

func is_quest_done(quest_id: StringName) -> bool:
	return int(_quests().call("get_quest_status", quest_id)) == 4 # QuestStatus.COMPLETED

# Đêm có bóng người: đêm thường, không phải đêm Kuro.
func is_night() -> bool:
	var day_night := get_tree().get_first_node_in_group("day_night")
	return day_night != null and bool(day_night.call("is_night")) and not bool(day_night.call("is_kuro_night"))

func _kuro_today() -> bool:
	var day_night := get_tree().get_first_node_in_group("day_night")
	return day_night != null and bool(day_night.call("is_active")) and bool(day_night.call("is_kuro_day"))

func has_skill() -> bool:
	return _world().get_flag(SKILL_FLAG, false) == true

func cooldown_left() -> float:
	return _cooldown_left

func get_ghost(ghost_id: String) -> Node2D:
	return _ghosts.get(ghost_id)

func get_altar() -> Node2D:
	return _altar

func get_keeper() -> Node2D:
	return _keeper

func get_guardian() -> Node2D:
	return _guardian if is_instance_valid(_guardian) and not bool(_guardian.get("is_dead")) else null

func get_ghost_choice() -> String:
	return str(_world().get_flag(CHOICE_FLAG, ""))

func ghosts_released() -> bool:
	return get_ghost_choice() == "release"

func needs_ghost_choice() -> bool:
	return is_quest_done(&"moon_05_moment") and get_ghost_choice() == ""

func _seen() -> Array:
	var value: Variant = _world().get_flag(SEEN_FLAG, [])
	return value if value is Array else []

func _player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D

func _snap_to_walkable() -> void:
	var navigation := get_parent().get_node_or_null("NPCManager") if get_parent() else null
	if not navigation or not bool(navigation.call("has_world_navigation")):
		return
	_snapped = true
	for node: Node2D in [_keeper] + _ghosts.values():
		var walkable: Vector2 = navigation.call("find_walkable_near", node.position)
		if is_finite(walkable.x):
			node.global_position = walkable

func _process(delta: float) -> void:
	if not _altar:
		return
	if not _snapped:
		_snap_to_walkable()
	_cooldown_left = maxf(0.0, _cooldown_left - delta)
	var night := is_night()
	_altar.night = night
	var released := ghosts_released()
	for ghost: Ghost in _ghosts.values():
		ghost.visible = night and not released
	_update_guardian()
	_update_prompt()

# Quái canh giữ đài: có khi đang ở nhiệm vụ 4 (tải save giữa chừng thì tạo lại).
func _update_guardian() -> void:
	if not is_quest_active(&"moon_04_altar") or is_instance_valid(_guardian):
		return
	var scene := get_tree().current_scene
	if not scene:
		return
	_guardian = SLIME_SCENE.instantiate() as Node2D
	_guardian.name = "AltarGuardian"
	_guardian.set("variant", &"altar_guardian")
	_guardian.set("respawn_seconds", 0.0)
	_guardian.set("leash_radius", GUARDIAN_LEASH)
	_guardian.call("assign_persistent_spawn_id", &"altar_guardian")
	_guardian.add_to_group("no_save")
	_guardian.position = ALTAR_POSITION + Vector2(0, 30)
	scene.add_child(_guardian)

func _update_prompt() -> void:
	var player := _player()
	var text := ""
	var lock := ""
	var at := Vector2.ZERO
	if player and not get_tree().paused:
		var target := _nearest_target(player)
		if not target.is_empty():
			at = target["node"].global_position
			match target["kind"]:
				"keeper":
					text = "[F] Nói chuyện với người giữ đèn"
				"ghost":
					text = "[F] Quan sát bóng người"
				"altar":
					text = "[F] Quyết định về các bóng"
			lock = get_lock_text(target)
			if lock != "":
				text = ("Người giữ đèn\n" if target["kind"] == "keeper" else "Bóng người\n") + lock
		elif _altar and _altar.global_position.distance_to(player.global_position) <= ALTAR_RADIUS:
			# (2026-12-21) Đứng gần đài thì luôn có chữ cho biết đài dùng làm gì theo tiến độ chuỗi.
			text = get_altar_hint()
			lock = _quests().call("get_lock_text", &"moon_04_altar")
			at = _altar.global_position
	_prompt.visible = not text.is_empty()
	if _prompt.visible:
		_prompt.text = text
		_prompt.add_theme_color_override("font_color", Color(0.78, 0.78, 0.82) if lock != "" else Color(0.75, 0.9, 1.0))
		_prompt.reset_size()
		_prompt.global_position = at + Vector2(-_prompt.size.x * 0.5, -28 - _prompt.size.y)

# (2026-12-26, chủ dự án) Chưa tới nhiệm vụ cần nó thì không bấm F được, chỉ ghi việc phải làm trước.
func get_lock_text(target: Dictionary) -> String:
	match target["kind"]:
		"keeper":
			return _quests().call("get_lock_text", &"moon_02_keeper")
		"ghost":
			return _quests().call("get_lock_text", &"moon_03_shadows" if target["id"] in WATCH_GHOSTS else &"moon_01_light")
	return ""

# Chữ hiện khi đứng gần Đài đá đón trăng (câu chữ là giả định của Claude, 2026-12-21).
func get_altar_hint() -> String:
	if is_night() and needs_ghost_choice():
		return "[F] Quyết định về các bóng"
	if is_quest_active(&"moon_04_altar"):
		return "Đài đá đón trăng — hạ quái canh giữ"
	if is_quest_active(&"moon_05_moment"):
		return "[Q] Dùng Lưu Ảnh trên đài" if is_night() else "Quay lại ban đêm, dùng Lưu Ảnh (Q) trên đài"
	var lock: String = _quests().call("get_lock_text", &"moon_04_altar")
	return "Đài đá đón trăng" + ("\n" + lock if lock != "" else "")

func _nearest_target(player: Node2D) -> Dictionary:
	if _keeper and _keeper.global_position.distance_to(player.global_position) <= TALK_RADIUS:
		return {"kind": "keeper", "node": _keeper}
	if is_night() and needs_ghost_choice() and _altar and _altar.global_position.distance_to(player.global_position) <= ALTAR_RADIUS:
		return {"kind": "altar", "node": _altar}
	if is_night() and not ghosts_released():
		for ghost_id in _ghosts:
			var ghost: Ghost = _ghosts[ghost_id]
			if ghost.global_position.distance_to(player.global_position) <= TALK_RADIUS:
				return {"kind": "ghost", "node": ghost, "id": ghost_id}
	return {}

# --- Nhập phím ---

func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	var player := _player()
	if not player or bool(player.get("is_dead")):
		return
	if event.is_action_pressed("skill_q"):
		if use_luu_anh():
			get_viewport().set_input_as_handled()
		return
	var is_interact: bool = event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_F)
	if not is_interact:
		return
	var target := _nearest_target(player)
	if target.is_empty() or get_lock_text(target) != "":
		return
	if target["kind"] == "keeper":
		talk_to_keeper()
	elif target["kind"] == "altar":
		var pages: Array[Dictionary] = [CHOICE_PAGE]
		_play(pages)
	else:
		observe_ghost(target["id"])
	get_viewport().set_input_as_handled()

# --- Hành động (gọi được từ test) ---

func talk_to_keeper() -> void:
	if get_lock_text({"kind": "keeper"}) != "":
		return
	var pages: Array[Dictionary] = []
	if _kuro_today() and not is_quest_active(&"moon_02_keeper"):
		pages = [{"text": "Người giữ đèn: \"Đêm nay là đêm Kuro. Đừng vào rừng.\""}]
	elif is_quest_done(&"moon_05_moment") and ghosts_released():
		pages = [{"text": "Người giữ đèn: \"Mấy đêm nay rừng yên quá. Ta vẫn thắp đèn, chẳng để làm gì.\""}]
	elif is_quest_done(&"moon_05_moment"):
		pages = [{"text": "Người giữ đèn: \"Đêm Kuro, trong rừng không có bóng nào. Ta cũng không biết vì sao.\""}]
	elif is_quest_active(&"moon_02_keeper"):
		pages = [
			{"text": "Người giữ đèn: \"Rừng thì đêm nào cũng vào được. Trừ đêm Kuro.\""},
			{"text": "{name}: \"Kuro là gì?\""},
			{"text": "Người giữ đèn: \"Là đêm Kuro. Bà ta đã kiêng, mẹ ta đã kiêng.\""},
			{"text": "Người giữ đèn nhíu mày: \"Mà ngươi cứ nhìn vào khoảng không gật gù làm gì thế?\""},
		]
		_quests().call("report_objective", "story_event", &"lamp_keeper")
	else:
		pages = [{"text": "Người giữ đèn: \"Rừng thì đêm nào cũng vào được. Trừ đêm Kuro.\""}]
	_play(pages)

func observe_ghost(ghost_id: String) -> bool:
	if not is_night() or not _ghosts.has(ghost_id) or ghosts_released() or get_lock_text({"kind": "ghost", "id": ghost_id}) != "":
		return false
	var text := ""
	for data in GHOSTS:
		if data["id"] == ghost_id:
			text = data["text"]
	_play([{"text": text}])
	if ghost_id == "sweeper" and is_quest_active(&"moon_01_light"):
		_quests().call("report_objective", "story_event", &"ghost_sweeper")
	elif ghost_id in WATCH_GHOSTS and is_quest_active(&"moon_03_shadows") and not ghost_id in _seen():
		var seen := _seen().duplicate()
		seen.append(ghost_id)
		_world().set_flag(SEEN_FLAG, seen)
		_quests().call("report_objective", "story_event", &"ghost_watch")
	return true

func reset_cooldown() -> void:
	_cooldown_left = 0.0

# Lưu Ảnh: hồi máu người ra sân; dùng trên đài ban đêm ở nhiệm vụ 5 thì đối chiếu.
func use_luu_anh() -> bool:
	var notifications := get_node_or_null("/root/NotificationManager")
	if not has_skill():
		return false
	# (2026-12-26) Lưu Ảnh là chiêu riêng của nhân vật chính.
	var party := get_node("/root/PartyManager")
	if party.get_active_id() != party.PROTAGONIST_ID:
		var here := _player()
		if notifications and here and is_quest_active(&"moon_05_moment") and is_night() and here.global_position.distance_to(_altar.global_position) <= ALTAR_RADIUS:
			notifications.show_warning("Đổi sang nhân vật chính để dùng Lưu Ảnh.")
		return false
	if _cooldown_left > 0.0:
		if notifications:
			notifications.show_warning("Lưu Ảnh còn %d giây." % ceili(_cooldown_left))
		return true
	var player := _player()
	if not player:
		return false
	_cooldown_left = COOLDOWN
	player.call("heal", float(player.get("max_health")) * HEAL_RATIO)
	var skill := player.get_node_or_null("SkillComponent")
	if skill:
		skill.call("add_energy", float(skill.get("max_energy")) * HEAL_RATIO)
	_spawn_self_ghost(player.global_position, 1.2)
	var audio := get_node_or_null("/root/AudioManager")
	if audio and audio.has_method("play_sfx"):
		audio.play_sfx(&"level_up")
	if is_quest_active(&"moon_05_moment") and is_night() and player.global_position.distance_to(_altar.global_position) <= ALTAR_RADIUS:
		_spawn_self_ghost(_altar.global_position + Vector2(14, -4), 0.0)
		_quests().call("report_objective", "story_event", &"altar_compare")
	elif notifications:
		notifications.show_success("Lưu Ảnh: hồi %d%% máu và Năng lượng." % int(HEAL_RATIO * 100))
	return true

# Bóng của chính người chơi: mờ dần sau fade giây (0 = đứng lại tới sáng).
func _spawn_self_ghost(at: Vector2, fade: float) -> void:
	var ghost := Ghost.new()
	ghost.pose = "heal" if fade > 0.0 else ""
	ghost.global_position = at
	ghost.z_index = 5
	add_child(ghost)
	if fade > 0.0:
		var tween := ghost.create_tween()
		tween.tween_property(ghost, "modulate:a", 0.0, fade)
		tween.tween_callback(ghost.queue_free)
	else:
		_self_ghosts.append(ghost)
		var tween := ghost.create_tween()
		tween.tween_interval(20.0)
		tween.tween_property(ghost, "modulate:a", 0.0, 2.0)
		tween.tween_callback(ghost.queue_free)

# --- Nhiệm vụ trong chuỗi xong thì tự trả và hiện màn chữ ---

func _on_quest_ready(quest_id: StringName) -> void:
	if quest_id in QUESTS:
		_finish_quest.call_deferred(quest_id)

func _finish_quest(quest_id: StringName) -> void:
	if not bool(_quests().call("complete_quest", quest_id)):
		return
	match quest_id:
		&"moon_04_altar":
			_ritual()
		&"moon_05_moment":
			_play([
				{"text": "Bóng của chính {name} hiện ra trên đài, đứng cạnh những cái bóng cũ."},
				{"text": "Người quét sân, người bán hàng, đứa trẻ, người học phép. Tất cả dừng ở cùng một nhịp."},
				{"text": "[HỆ THỐNG]\nThời điểm: không xác định.\nĐã lưu.", "system": true},
				CHOICE_PAGE,
			])

func _on_choice_made(choice_id: String, index: int) -> void:
	if choice_id == CHOICE_ID:
		choose_ghost_fate(index == 0)

# Chọn một lần, không đổi lại được.
func choose_ghost_fate(keep: bool) -> bool:
	if not needs_ghost_choice():
		return false
	_world().set_flag(CHOICE_FLAG, "keep" if keep else "release")
	if keep:
		_play([
			{"text": "{name} bước xuống khỏi đài. Sau lưng, cái chổi lại bắt đầu từ nhát đầu tiên."},
		])
	else:
		_play([
			{"text": "Người quét sân quét nốt nhát cuối. Người bán hàng buông tay, tiền thối đã có người nhận."},
			{"text": "Chân đứa trẻ chạm đất. Người học phép đọc hết câu."},
			{"text": "Rồi từng bóng một tan vào ánh trăng."},
			{"text": "[HỆ THỐNG]\nĐã xóa: 4 bản ghi.", "system": true},
		])
	var notifications := get_node_or_null("/root/NotificationManager")
	if notifications:
		notifications.show_info("Các bóng ở lại Rừng Nguyệt Ảnh." if keep else "Các bóng đã được tiễn đi. Sổ Sự Thật: thêm một manh mối.")
	return true

func _ritual() -> void:
	_ritual_ghost = Ghost.new()
	_ritual_ghost.name = "RitualGhost"
	_ritual_ghost.pose = "heal"
	_ritual_ghost.position = ALTAR_POSITION + Vector2(0, -6)
	_ritual_ghost.z_index = 5
	add_child(_ritual_ghost)
	var tween := _ritual_ghost.create_tween()
	tween.tween_interval(6.0)
	tween.tween_property(_ritual_ghost, "modulate:a", 0.0, 2.0)
	tween.tween_callback(_ritual_ghost.queue_free)
	_play([
		{"text": "Trên đài đá, bóng một người hiện lên."},
		{"text": "Bóng ấy cúi xuống, hai tay áp lên một vết thương không có ở đó, làm lại từng động tác chữa thương."},
		{"text": "[HỆ THỐNG]\nĐã ghi nhận: Lưu Ảnh.", "system": true},
	])
	var notifications := get_node_or_null("/root/NotificationManager")
	if notifications:
		notifications.show_success("%s nhận chiêu Q: Lưu Ảnh, hồi %d%% máu và Năng lượng, chờ %d giây." % [get_node("/root/PartyManager").get_player_name(), int(HEAL_RATIO * 100), int(COOLDOWN)])

func _play(pages: Array[Dictionary]) -> void:
	var narrative := get_tree().current_scene.get_node_or_null("NarrativeUI") if get_tree().current_scene else null
	if narrative and narrative.has_method("play"):
		narrative.call("play", pages)
