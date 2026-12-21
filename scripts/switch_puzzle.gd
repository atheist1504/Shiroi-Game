extends Node2D

# (2026-12-20) Câu đố trụ đá (mảng 6, khám phá). Giả định của Claude: vị trí, luật, thưởng.
# - 4 trụ đá xếp hàng cạnh một rương bị phong ấn. Đứng sát trụ bấm F: trụ đó và trụ hai bên đổi sáng/tối.
# - Thắp sáng cả 4 trụ thì rương thưởng hiện ra (2026-12-21: rương ẩn tới khi giải, người chơi bấm F mở,
#   puzzle_chest.gd). Nhiều câu đố cùng loại: chỉnh puzzle_id, origin, start_state, thưởng bằng thuộc tính.
# - Đã giải lưu trong cờ WorldState SOLVED_FLAG (mảng mã câu đố), không đổi cấu trúc save. Trạng thái trụ
#   đang dở không lưu: tải game hoặc rời xa (RESET_RADIUS) thì trụ về trạng thái đầu.
# Vị trí được dời về ô đi được gần nhất của lưới đường (NPCManager) khi bắt đầu.

const SOLVED_FLAG: StringName = &"puzzles_solved"
const MAP_NAME: String = "Câu đố trụ đá"
const PUZZLE_ID: String = "pillar_row"
const ORIGIN: Vector2 = Vector2(1960, 408) # cỏ trống phía tây Mỏ Vàng (dò bằng get_ground_at)
const PILLAR_COUNT: int = 4
const PILLAR_SPACING: float = 26.0
const START_STATE: Array[bool] = [false, true, false, false]
const PRESS_RADIUS: float = 20.0
const HINT_RADIUS: float = 80.0
const RESET_RADIUS: float = 260.0
const REWARD_GOLD: int = 120
const REWARD_TINH_VAN: int = 10
const REWARD_ITEMS: Dictionary = {&"wind_crystal": 2, &"large_health_potion": 1}
const PUZZLE_CHEST := preload("res://scripts/puzzle_chest.gd")

@export var puzzle_id: String = PUZZLE_ID
@export var map_name: String = MAP_NAME
@export var origin: Vector2 = ORIGIN
@export var start_state: Array[bool] = START_STATE
@export var reward_gold: int = REWARD_GOLD
@export var reward_tinh_van: int = REWARD_TINH_VAN
@export var reward_items: Dictionary = REWARD_ITEMS

class Pillar extends Node2D:
	var lit: bool = false
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t = fmod(_t + delta * 2.5, TAU)
		if lit:
			queue_redraw()

	func _draw() -> void:
		if lit:
			var glow := 0.25 + 0.1 * sin(_t)
			draw_circle(Vector2(0, -12), 10.0, Color(0.45, 0.95, 1.0, glow))
		draw_rect(Rect2(-5, -16, 10, 18), Color(0.48, 0.48, 0.52))
		draw_rect(Rect2(-6, 0, 12, 3), Color(0.36, 0.36, 0.4))
		draw_rect(Rect2(-5, -16, 10, 2), Color(0.66, 0.66, 0.7))
		var gem := Color(0.5, 1.0, 1.0) if lit else Color(0.18, 0.22, 0.26)
		draw_rect(Rect2(-2, -11, 4, 4), gem)
		draw_rect(Rect2(-6, -16, 12, 19), Color(0.18, 0.18, 0.2), false, 1.0)

var _pillars: Array[Pillar] = []
var _chest: Node2D = null
var _prompt: Label = null
var _snapped: bool = false

func _ready() -> void:
	add_to_group("switch_puzzles")
	add_to_group("map_puzzles")
	_spawn.call_deferred()

func _spawn() -> void:
	global_position = origin
	for i in PILLAR_COUNT:
		var pillar := Pillar.new()
		pillar.name = "Pillar%d" % i
		pillar.position = Vector2((i - (PILLAR_COUNT - 1) * 0.5) * PILLAR_SPACING, 0)
		add_child(pillar)
		_pillars.append(pillar)
	_chest = PUZZLE_CHEST.new()
	_chest.name = "Chest"
	_chest.set("puzzle_id", puzzle_id)
	_chest.set("reward_gold", reward_gold)
	_chest.set("reward_tinh_van", reward_tinh_van)
	_chest.set("reward_items", reward_items)
	_chest.position = Vector2(0, -34)
	add_child(_chest)
	_prompt = Label.new()
	_prompt.add_theme_font_size_override("font_size", 7)
	_prompt.add_theme_color_override("font_color", Color(0.6, 1.0, 1.0))
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt.size = Vector2(150, 12)
	_prompt.z_index = 10
	_prompt.visible = false
	add_child(_prompt)
	reset_pillars()
	sync_solved()

func is_solved() -> bool:
	var world_state := get_node_or_null("/root/WorldState")
	var solved: Variant = world_state.get_flag(SOLVED_FLAG, []) if world_state else []
	return solved is Array and (solved as Array).has(puzzle_id)

func get_chest() -> Node2D:
	return _chest

func get_lit_states() -> Array[bool]:
	var states: Array[bool] = []
	for pillar in _pillars:
		states.append(pillar.lit)
	return states

func get_pillar_position(index: int) -> Vector2:
	return _pillars[index].global_position if index >= 0 and index < _pillars.size() else Vector2.INF

func reset_pillars() -> void:
	var solved := is_solved()
	for i in _pillars.size():
		_pillars[i].lit = true if solved else start_state[i]
		_pillars[i].queue_redraw()

# Tải save thì cờ đổi: trụ theo cờ (rương tự theo cờ).
var _was_solved: bool = false
func sync_solved() -> void:
	_was_solved = is_solved()
	reset_pillars()

# Bấm trụ thứ index: đổi nó và hai trụ cạnh. Trả true nếu bấm được (chưa giải).
func press_pillar(index: int) -> bool:
	if is_solved() or index < 0 or index >= _pillars.size():
		return false
	for i in [index - 1, index, index + 1]:
		if i >= 0 and i < _pillars.size():
			_pillars[i].lit = not _pillars[i].lit
			_pillars[i].queue_redraw()
	var audio := get_node_or_null("/root/AudioManager")
	if audio:
		audio.play_sfx(&"ui_click")
	var all_lit := true
	for pillar in _pillars:
		all_lit = all_lit and pillar.lit
	if all_lit:
		_solve()
	return true

func _solve() -> void:
	var world_state := get_node_or_null("/root/WorldState")
	if not world_state or is_solved():
		return
	var solved: Array = (world_state.get_flag(SOLVED_FLAG, []) as Array).duplicate() if world_state.get_flag(SOLVED_FLAG, []) is Array else []
	solved.append(puzzle_id)
	world_state.set_flag(SOLVED_FLAG, solved)
	_was_solved = true
	if _chest:
		_chest.call("reveal")
	var audio := get_node_or_null("/root/AudioManager")
	if audio:
		audio.play_sfx(&"quest_done")
	var notifications := get_node_or_null("/root/NotificationManager")
	if notifications:
		notifications.show_success("Thắp sáng cả 4 trụ. Một chiếc rương hiện ra!")

func _player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D

# Lưới đường dựng xong sau khi cảnh chạy: dời cả cụm về ô đi được gần nhất.
func _snap_to_walkable() -> void:
	var navigation := get_parent().get_node_or_null("NPCManager") if get_parent() else null
	if not navigation or not navigation.has_method("has_world_navigation") or not bool(navigation.call("has_world_navigation")):
		return
	_snapped = true
	var walkable: Vector2 = navigation.call("find_walkable_near", origin)
	if is_finite(walkable.x):
		global_position = walkable

func _nearest_pillar(player: Node2D) -> int:
	var best := -1
	var best_distance := PRESS_RADIUS
	for i in _pillars.size():
		var distance := _pillars[i].global_position.distance_to(player.global_position)
		if distance <= best_distance:
			best = i
			best_distance = distance
	return best

func _process(_delta: float) -> void:
	if not _snapped and not _pillars.is_empty():
		_snap_to_walkable()
	if _was_solved != is_solved():
		sync_solved() # tải save thì cờ đổi
	var player := _player()
	if not player or not _prompt:
		return
	var distance := global_position.distance_to(player.global_position)
	if distance > RESET_RADIUS and not is_solved():
		# Rời xa thì trụ về trạng thái đầu, lần sau giải lại từ đầu.
		var states := get_lit_states()
		for i in states.size():
			if states[i] != start_state[i]:
				reset_pillars()
				break
	if distance <= HINT_RADIUS:
		_mark_seen()
	if is_solved() or distance > HINT_RADIUS:
		_prompt.visible = false
		return
	var target := _nearest_pillar(player)
	_prompt.visible = true
	if target >= 0:
		_prompt.text = "[F] Xoay trụ đá"
		_prompt.position = _pillars[target].position + Vector2(-75, -32)
	else:
		_prompt.text = "Thắp sáng cả 4 trụ. Bấm một trụ thì nó và hai trụ cạnh đổi sáng/tối."
		_prompt.position = Vector2(-75, 10)

func _unhandled_input(event: InputEvent) -> void:
	if not (event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_F)):
		return
	if get_tree().paused or is_solved():
		return
	var player := _player()
	if not player or bool(player.get("is_dead")):
		return
	var target := _nearest_pillar(player)
	if target >= 0 and press_pillar(target):
		get_viewport().set_input_as_handled()

# (2026-12-20) Bản đồ M (minimap.gd): câu đố đã thấy (tới trong HINT_RADIUS) hoặc đã giải thì có dấu.
const SEEN_FLAG: StringName = &"puzzles_seen"

func is_seen() -> bool:
	if is_solved():
		return true
	var world_state := get_node_or_null("/root/WorldState")
	var seen: Variant = world_state.get_flag(SEEN_FLAG, []) if world_state else []
	return seen is Array and (seen as Array).has(puzzle_id)

func _mark_seen() -> void:
	var world_state := get_node_or_null("/root/WorldState")
	if not world_state or is_seen():
		return
	var seen: Array = (world_state.get_flag(SEEN_FLAG, []) as Array).duplicate() if world_state.get_flag(SEEN_FLAG, []) is Array else []
	seen.append(puzzle_id)
	world_state.set_flag(SEEN_FLAG, seen)

# (2026-12-21) Hướng dẫn hiện trong Thư viện chiến thuật (tactics_library.gd).
func get_guide() -> String:
	return "Đứng sát trụ bấm F: trụ đó và hai trụ bên cạnh đổi sáng/tối. Thắp sáng cả 4 trụ để rương hiện ra. Mẹo: trụ ở mép chỉ đổi 2 trụ; đi xa thì các trụ về như lúc đầu."

func get_puzzle_id() -> String:
	return puzzle_id

func get_map_name() -> String:
	return map_name

func get_map_position() -> Vector2:
	return global_position
