extends Node2D

# (2026-12-26) Nghỉ ở đống lửa Trại: đứng cạnh bấm F, chọn nghỉ tới tối hoặc tới sáng, đồng hồ thế giới nhảy tới đó.
# Cây, quặng, ruộng tính theo đồng hồ nên lớn như đã chờ; trạm khai thác tính theo khung hình nên không làm ra thêm.
# Để không cày mỏ bằng cách nghỉ liên tục (chủ dự án): MAX_TURNS lượt trong mỗi ngày (12 phút) chơi thật. Giờ nghỉ
# không làm hồi lượt. Bị quái đánh thức thì nghỉ tiếp tới đúng mốc cũ không mất thêm lượt.
# Sắp có đợt quái thì bị đánh thức đúng lúc báo động. Chọn bằng màn chữ có sẵn (narrative_ui.gd).

const RADIUS: float = 44.0
const ENEMY_RADIUS: float = 150.0
const CHOICE_ID: String = "camp_rest"
const FADE_SECONDS: float = 0.5
const MAX_TURNS: int = 2
# {"used": [mốc giờ chơi thật của từng lượt], "rested": tổng giây đã nghỉ, "goal": giờ còn được nghỉ tiếp tới (-1 là không)}
const STATE_FLAG: StringName = &"camp_rest"

var _prompt: Label = null
var _fade: ColorRect = null
var _options: Array[String] = [] # "night" / "morning" theo thứ tự nút; nút cuối là Thôi
var is_resting: bool = false

func _ready() -> void:
	add_to_group("camp_rest")
	global_position = get_node("/root/BaseManager").CAMP_CENTER
	_prompt = Label.new()
	_prompt.position = Vector2(-100, -44)
	_prompt.size = Vector2(200, 12)
	_prompt.z_index = 10
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_font_size_override("font_size", 7)
	_prompt.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_prompt.add_theme_constant_override("outline_size", 3)
	_prompt.visible = false
	add_child(_prompt)
	var layer := CanvasLayer.new()
	layer.layer = 105 # dưới màn chữ (110)
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.visible = false
	layer.add_child(_fade)
	_connect_narrative.call_deferred()

func _connect_narrative() -> void:
	var narrative := _sibling("NarrativeUI")
	if narrative:
		narrative.choice_made.connect(_on_choice_made)

func _sibling(node_name: String) -> Node:
	return get_parent().get_node_or_null(node_name)

func _day_night() -> Node:
	return get_tree().get_first_node_in_group("day_night")

# Đang đứng cạnh đống lửa, và không có vật khác ở gần cũng dùng phím F.
func is_available() -> bool:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var day_night := _day_night()
	var base := get_node("/root/BaseManager")
	if not player or bool(player.get("is_dead")) or is_resting or get_tree().paused:
		return false
	if not day_night or not day_night.is_active() or not base.is_base_unlocked() or base.is_build_mode:
		return false
	if player.global_position.distance_to(global_position) > RADIUS:
		return false
	var merchant := get_tree().get_first_node_in_group("wandering_merchant") as Node2D
	if merchant and merchant.visible and merchant.global_position.distance_to(player.global_position) <= merchant.INTERACT_RADIUS:
		return false
	return not base._has_existing_interaction_target() and not base._get_nearest_storage(player) and not base._get_nearest_usable(player)

func _state() -> Dictionary:
	var saved: Variant = get_node("/root/WorldState").get_flag(STATE_FLAG, {})
	var state := {"used": [], "rested": 0.0, "goal": -1.0}
	if saved is Dictionary:
		state.merge(saved.duplicate(true), true)
	return state

func _now() -> float:
	return float(get_node("/root/WorldClock").get_time())

# Các lượt đã dùng mà chưa hồi (mốc giờ chơi thật, cũ nhất trước).
func _recent_turns(state: Dictionary) -> Array:
	var played: float = _now() - float(state["rested"])
	return (state["used"] as Array).filter(func(at: float) -> bool: return at > played - _day_night().DAY_LENGTH)

func get_turns_left() -> int:
	return MAX_TURNS - _recent_turns(_state()).size()

func _seconds_until(until: String) -> float:
	var day_night := _day_night()
	return ((day_night.NIGHT_AT if until == "night" else 1.0) - day_night.get_phase()) * day_night.DAY_LENGTH + 0.5

# Nghỉ tiếp lượt bị đánh thức: mốc muốn tới không xa hơn mốc cũ.
func _is_resuming(until: String) -> bool:
	return _now() + _seconds_until(until) <= float(_state()["goal"]) + 1.0

func _can_rest_until(until: String) -> bool:
	return get_turns_left() > 0 or _is_resuming(until)

# Lý do chưa nghỉ được; trống là nghỉ được.
func get_block_reason() -> String:
	if _day_night().is_kuro_night():
		return "Đêm Kuro, không ngủ được"
	var raids := _sibling("BaseRaid")
	if raids and raids.is_raid_active():
		return "Trại đang bị tấn công, chưa nghỉ được"
	if raids and raids.get_seconds_until_raid() >= 0.0 and raids.get_seconds_until_raid() <= raids.WARN_BEFORE:
		return "Quái sắp kéo tới, chưa nghỉ được"
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not bool(enemy.get("is_dead")) and (enemy as Node2D).global_position.distance_to(global_position) <= ENEMY_RADIUS:
			return "Có quái ở gần, chưa nghỉ được"
	if _get_options().is_empty():
		var state := _state()
		var wait: float = float(_recent_turns(state)[0]) + _day_night().DAY_LENGTH - (_now() - float(state["rested"]))
		return "Đã nghỉ đủ %d lượt, khoảng %d phút nữa nghỉ tiếp được" % [MAX_TURNS, ceili(wait / 60.0)]
	return ""

func _get_options() -> Array[String]:
	var options: Array[String] = []
	if _day_night().get_phase() < _day_night().NIGHT_AT and _can_rest_until("night"):
		options.append("night")
	# (2026-12-27) Đêm Kuro không ngủ qua được: ngày đó chỉ nghỉ tới tối.
	if not (_day_night().is_kuro_day() and _day_night().get_phase() < _day_night().NIGHT_AT) and _can_rest_until("morning"):
		options.append("morning")
	return options

func _process(_delta: float) -> void:
	_prompt.visible = is_available()
	if _prompt.visible:
		var reason := get_block_reason()
		_prompt.text = reason if reason != "" else "[F] Nghỉ ở đống lửa"
		_prompt.add_theme_color_override("font_color", Color(0.78, 0.78, 0.82) if reason != "" else Color(1.0, 0.9, 0.4))

func _unhandled_input(event: InputEvent) -> void:
	if not (event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_F)):
		return
	if is_available() and get_block_reason() == "":
		open_choices()
		get_viewport().set_input_as_handled()

func open_choices() -> void:
	var day_night := _day_night()
	var text: String = "Ngày %d • %s. Nghỉ ở đống lửa tới lúc nào?" % [day_night.get_day_number(), day_night.get_period_name()]
	if day_night.is_kuro_day() and not day_night.is_night() and day_night.get_phase() < day_night.NIGHT_AT:
		text += "\nĐêm nay là đêm Kuro: quái săn suốt đêm, không ngủ qua được."
	text += "\nCòn %d lượt nghỉ." % get_turns_left()
	var choices: Array[String] = []
	_options = _get_options()
	for option in _options:
		choices.append(("Nghỉ tới tối" if option == "night" else "Nghỉ tới sáng") + (" (nghỉ tiếp)" if _is_resuming(option) else ""))
	choices.append("Thôi")
	var pages: Array[Dictionary] = [{"text": text, "choices": choices, "choice_id": CHOICE_ID}]
	_sibling("NarrativeUI").play(pages)

func _on_choice_made(choice_id: String, index: int) -> void:
	if choice_id != CHOICE_ID:
		return
	_sibling("NarrativeUI").finish() # trang lựa chọn không tự đóng
	if index < _options.size():
		_rest_with_fade(_options[index])

func _rest_with_fade(until: String) -> void:
	is_resting = true
	get_tree().paused = true
	_fade.visible = true
	var tween := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(_fade, "color:a", 1.0, FADE_SECONDS)
	tween.tween_callback(rest_until.bind(until))
	tween.tween_property(_fade, "color:a", 0.0, FADE_SECONDS)
	await tween.finished
	_fade.visible = false
	get_tree().paused = false
	is_resting = false

# Nhảy đồng hồ tới đầu đêm hoặc đầu ngày sau. Trả về false nếu bị đánh thức giữa chừng.
func rest_until(until: String) -> bool:
	var seconds := _seconds_until(until)
	var state := _state()
	state["used"] = _recent_turns(state)
	if not _is_resuming(until):
		state["used"].append(_now() - float(state["rested"]))
		state["goal"] = _now() + seconds
	var raids := _sibling("BaseRaid")
	var woken := false
	if raids and raids.get_seconds_until_raid() >= 0.0:
		var safe: float = maxf(0.0, raids.get_seconds_until_raid() - raids.WARN_BEFORE)
		woken = safe < seconds
		seconds = minf(seconds, safe)
	if not woken:
		state["goal"] = -1.0
	state["rested"] = float(state["rested"]) + seconds
	get_node("/root/WorldState").set_flag(STATE_FLAG, state)
	get_node("/root/WorldClock").advance(seconds)
	var notifications := get_node("/root/NotificationManager")
	if woken:
		notifications.show_warning("Bị đánh thức: quái sắp kéo về Trại.")
	else:
		notifications.show_success("Đã nghỉ tới %s." % ("tối" if until == "night" else "sáng"))
	return not woken
