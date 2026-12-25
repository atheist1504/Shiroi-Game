extends Node2D

# (2026-12-20) Nấm phát sáng chỉ hiện ban đêm (mảng 6, "một số thứ chỉ hiện ban đêm").
# Giả định của Claude (vị trí, số lượng, giá chưa hỏi chủ dự án; không dính lore):
# - SPOTS chỗ mọc ngoài Trại trên nền cỏ/rừng, cách nước, cầu ít nhất 2 ô, không sát điểm tài nguyên,
#   dời về ô đi được gần nhất khi lưới đường dựng xong.
# - Chỉ khi DayNight.is_night(): nấm hiện kèm quầng sáng nhỏ; đứng sát (PICK_RADIUS) bấm F hái
#   PICK_AMOUNT Nấm phát sáng. Ban ngày ẩn hẳn, không hái được.
# - Mỗi chỗ hái một lần mỗi đêm: cờ WorldState PICKED_FLAG = {mã chỗ: số ngày đã hái}, không đổi
#   cấu trúc save. Đêm của ngày sau thì mọc lại.

const PICKED_FLAG: StringName = &"mushrooms_picked"
const PICK_RADIUS: float = 28.0
const PICK_AMOUNT: int = 2
const SPOTS: Array[Dictionary] = [
	{"id": "forest_a", "position": Vector2(1530, 240)},
	{"id": "forest_b", "position": Vector2(1560, 120)},
	{"id": "forest_c", "position": Vector2(1200, 380)},
	{"id": "forest_d", "position": Vector2(1700, 300)},
	{"id": "west_a", "position": Vector2(800, 420)},
	{"id": "west_b", "position": Vector2(600, 250)},
	{"id": "ruins_a", "position": Vector2(1900, 600)},
	{"id": "east_a", "position": Vector2(2280, 440)},
]

class Mushroom extends Node2D:
	var spot_id: String = ""
	var _t: float = 0.0
	var _light: PointLight2D = null

	func set_glow(on: bool) -> void:
		visible = on
		if on and not is_instance_valid(_light):
			_light = PointLight2D.new()
			_light.texture = _glow_texture()
			_light.texture_scale = 0.35
			_light.color = Color(0.4, 1.0, 0.9)
			_light.energy = 0.8
			add_child(_light)
		elif not on and is_instance_valid(_light):
			_light.queue_free()
			_light = null

	func has_glow() -> bool:
		return is_instance_valid(_light)

	func _process(delta: float) -> void:
		if not visible:
			return
		_t = fmod(_t + delta * 2.0, TAU)
		if is_instance_valid(_light):
			_light.energy = 0.7 + 0.15 * sin(_t)
		queue_redraw()

	func _draw() -> void:
		# Ba cây nấm nhỏ: chân ngà, mũ xanh ngọc sáng.
		for offset: Vector2 in [Vector2(-4, 0), Vector2(2, 1), Vector2(5, -2)]:
			draw_rect(Rect2(offset + Vector2(-0.5, -4), Vector2(1.5, 4)), Color(0.92, 0.9, 0.78))
			draw_circle(offset + Vector2(0.25, -4.5), 2.2, Color(0.35, 0.95, 0.85))
			draw_circle(offset + Vector2(-0.5, -5.2), 0.6, Color(0.9, 1.0, 0.95))

	static func _glow_texture() -> Texture2D:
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
		return texture

var _spots: Dictionary = {} # id -> Mushroom
var _prompt: Label = null
var _snapped: bool = false

func _ready() -> void:
	add_to_group("night_mushrooms")
	_spawn.call_deferred()

func _spawn() -> void:
	for data in SPOTS:
		var mushroom := Mushroom.new()
		mushroom.spot_id = data["id"]
		mushroom.name = "Mushroom_" + str(data["id"])
		mushroom.position = data["position"]
		mushroom.visible = false
		add_child(mushroom)
		_spots[data["id"]] = mushroom
	_prompt = Label.new()
	_prompt.add_theme_font_size_override("font_size", 7)
	_prompt.add_theme_color_override("font_color", Color(0.6, 1.0, 0.9))
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.size = Vector2(140, 12)
	_prompt.z_index = 10
	_prompt.visible = false
	add_child(_prompt)

func get_spot(spot_id: String) -> Node2D:
	return _spots.get(spot_id)

func _day_night() -> Node:
	return get_parent().get_node_or_null("DayNight") if get_parent() else null

func is_night() -> bool:
	var day_night := _day_night()
	return day_night != null and bool(day_night.call("is_night"))

func _current_day() -> int:
	var day_night := _day_night()
	return int(day_night.call("get_day_number")) if day_night else 1

func _picked() -> Dictionary:
	var world_state := get_node_or_null("/root/WorldState")
	var value: Variant = world_state.get_flag(PICKED_FLAG, {}) if world_state else {}
	return value if value is Dictionary else {}

# Chỗ này còn nấm để hái đêm nay không.
func is_available(spot_id: String) -> bool:
	if not is_night() or not _spots.has(spot_id):
		return false
	return int(_picked().get(spot_id, 0)) != _current_day()

func available_count() -> int:
	var count := 0
	for spot_id in _spots:
		if is_available(spot_id):
			count += 1
	return count

func _player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D

func _snap_to_walkable() -> void:
	var navigation := get_parent().get_node_or_null("NPCManager") if get_parent() else null
	if not navigation or not navigation.has_method("has_world_navigation") or not bool(navigation.call("has_world_navigation")):
		return
	_snapped = true
	for data in SPOTS:
		var mushroom: Node2D = _spots.get(data["id"])
		var walkable: Vector2 = navigation.call("find_walkable_near", data["position"])
		if mushroom and is_finite(walkable.x):
			mushroom.global_position = walkable

func _process(_delta: float) -> void:
	if not _snapped and not _spots.is_empty():
		_snap_to_walkable()
	if not _prompt:
		return
	for mushroom: Mushroom in _spots.values():
		var on := is_available(mushroom.spot_id)
		if mushroom.visible != on or mushroom.has_glow() != on:
			mushroom.set_glow(on)
	var player := _player()
	var target := _nearest_available(player) if player else null
	_prompt.visible = target != null
	if target:
		_prompt.text = "[F] Hái Nấm phát sáng"
		_prompt.global_position = target.global_position + Vector2(-70, -22)

func _nearest_available(player: Node2D) -> Mushroom:
	var best: Mushroom = null
	var best_distance := PICK_RADIUS
	for mushroom: Mushroom in _spots.values():
		if not is_available(mushroom.spot_id):
			continue
		var distance := mushroom.global_position.distance_to(player.global_position)
		if distance <= best_distance:
			best = mushroom
			best_distance = distance
	return best

func _unhandled_input(event: InputEvent) -> void:
	if not (event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_F)):
		return
	if get_tree().paused:
		return
	var player := _player()
	if not player or bool(player.get("is_dead")):
		return
	var target := _nearest_available(player)
	if target and pick(target.spot_id):
		get_viewport().set_input_as_handled()

# Hái nấm ở một chỗ: vào túi (túi đầy thì không hái), ghi cờ. Trả false nếu không hái được.
func pick(spot_id: String) -> bool:
	if not is_available(spot_id):
		return false
	var inventory := get_node_or_null("/root/InventoryManager")
	var world_state := get_node_or_null("/root/WorldState")
	if not inventory or not world_state:
		return false
	var left := int(inventory.add_item(&"glow_mushroom", PICK_AMOUNT))
	var notifications := get_node_or_null("/root/NotificationManager")
	if left >= PICK_AMOUNT:
		if notifications:
			notifications.show_warning("Túi đầy, không hái được nấm.")
		return false
	var picked := _picked().duplicate()
	picked[spot_id] = _current_day()
	world_state.set_flag(PICKED_FLAG, picked)
	if _spots.has(spot_id):
		(_spots[spot_id] as Mushroom).set_glow(false)
	var event_bus := get_node_or_null("/root/EventBus")
	if event_bus:
		event_bus.item_collected.emit(&"glow_mushroom", PICK_AMOUNT - left) # tiếng nhặt + nhiệm vụ thu thập
		event_bus.player_activity.emit(&"gather_glow_mushroom", PICK_AMOUNT - left)
	if notifications:
		notifications.show_success("Hái %d Nấm phát sáng." % (PICK_AMOUNT - left))
	return true
