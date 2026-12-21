extends Node2D

# (2026-12-21) Câu đố phiến đá (mảng 6, khám phá; chủ dự án muốn Tàn Tích có thêm câu đố nhận rương).
# Giả định của Claude: luật, vị trí, thưởng.
# - 4 phiến đá khắc 1..4 chấm nằm lộn xộn trên nền phế tích. Bước lên lần lượt theo số chấm tăng dần:
#   phiến đúng sáng lên; bước sai thì mọi phiến tắt, làm lại từ đầu.
# - Đủ 4 phiến: rương thưởng hiện ra giữa các phiến, người chơi bấm F mở (puzzle_chest.gd).
# - Đã giải lưu trong cờ chung `puzzles_solved` (mã puzzle_id). Bước dở không lưu; rời xa thì tắt hết.

const SOLVED_FLAG: StringName = &"puzzles_solved"
const SEEN_FLAG: StringName = &"puzzles_seen"
const PUZZLE_CHEST := preload("res://scripts/puzzle_chest.gd")
const STEP_RADIUS: float = 8.0
const HINT_RADIUS: float = 100.0
const RESET_RADIUS: float = 260.0

@export var puzzle_id: String = "ruins_slabs"
@export var map_name: String = "Câu đố phiến đá"
@export var origin: Vector2 = Vector2(2010, 950) # nền phế tích phía đông nam Tàn Tích (dò get_ground_at)
# Vị trí phiến theo thứ tự cần bước (phiến i khắc i+1 chấm), so với origin.
@export var slab_offsets: Array[Vector2] = [Vector2(84, 28), Vector2(76, 84), Vector2(16, 20), Vector2(24, 80)]
@export var chest_offset: Vector2 = Vector2(50, 54)
@export var reward_gold: int = 160
@export var reward_tinh_van: int = 15
@export var reward_items: Dictionary = {&"basic_building_kit": 1, &"large_health_potion": 1}

class Slab extends Node2D:
	var pips: int = 1
	var lit: bool = false

	func _draw() -> void:
		draw_rect(Rect2(-8, -8, 16, 16), Color(0.5, 0.47, 0.42))
		draw_rect(Rect2(-8, -8, 16, 2), Color(0.64, 0.6, 0.54))
		draw_rect(Rect2(-8, -8, 16, 16), Color(0.25, 0.23, 0.2), false, 1.0)
		if lit:
			draw_rect(Rect2(-7, -7, 14, 14), Color(0.55, 0.95, 1.0, 0.35))
		var dot := Color(0.6, 1.0, 1.0) if lit else Color(0.22, 0.2, 0.18)
		var layouts: Array = [[Vector2.ZERO], [Vector2(-3, -3), Vector2(3, 3)], [Vector2(-4, -4), Vector2.ZERO, Vector2(4, 4)], [Vector2(-3, -3), Vector2(3, -3), Vector2(-3, 3), Vector2(3, 3)]]
		for spot: Vector2 in layouts[clampi(pips - 1, 0, 3)]:
			draw_rect(Rect2(spot - Vector2(1, 1), Vector2(2, 2)), dot)

var _slabs: Array[Slab] = []
var _chest: Node2D = null
var _prompt: Label = null
var _progress: int = 0 # số phiến đã bước đúng
var _standing: int = -1 # phiến đang đứng trên (để chỉ tính lúc bước vào)
var _was_solved: bool = false

func _ready() -> void:
	add_to_group("map_puzzles")
	add_to_group("slab_puzzles")
	_spawn.call_deferred()

func _spawn() -> void:
	global_position = origin
	for i in slab_offsets.size():
		var slab := Slab.new()
		slab.name = "Slab%d" % i
		slab.pips = i + 1
		slab.position = slab_offsets[i]
		add_child(slab)
		_slabs.append(slab)
	_chest = PUZZLE_CHEST.new()
	_chest.name = "Chest"
	_chest.set("puzzle_id", puzzle_id)
	_chest.set("reward_gold", reward_gold)
	_chest.set("reward_tinh_van", reward_tinh_van)
	_chest.set("reward_items", reward_items)
	_chest.position = chest_offset
	add_child(_chest)
	_prompt = Label.new()
	_prompt.add_theme_font_size_override("font_size", 7)
	_prompt.add_theme_color_override("font_color", Color(0.6, 1.0, 1.0))
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt.size = Vector2(160, 12)
	_prompt.position = Vector2(chest_offset.x - 80, 104)
	_prompt.z_index = 10
	_prompt.visible = false
	add_child(_prompt)
	sync_solved()

func is_solved() -> bool:
	var world_state := get_node_or_null("/root/WorldState")
	var solved: Variant = world_state.get_flag(SOLVED_FLAG, []) if world_state else []
	return solved is Array and (solved as Array).has(puzzle_id)

func get_chest() -> Node2D:
	return _chest

func get_progress() -> int:
	return _progress

func get_slab_position(index: int) -> Vector2:
	return _slabs[index].global_position if index >= 0 and index < _slabs.size() else Vector2.INF

func sync_solved() -> void:
	_was_solved = is_solved()
	_progress = _slabs.size() if _was_solved else 0
	_refresh()

func reset_slabs() -> void:
	if is_solved():
		return
	_progress = 0
	_refresh()

func _refresh() -> void:
	for i in _slabs.size():
		_slabs[i].lit = i < _progress
		_slabs[i].queue_redraw()

# Bước lên phiến thứ index (theo thứ tự cần bước). Trả true nếu bước đúng.
func step_on(index: int) -> bool:
	if is_solved() or index < 0 or index >= _slabs.size():
		return false
	if index < _progress:
		return false # phiến đã sáng: đứng lại không tính
	var audio := get_node_or_null("/root/AudioManager")
	if index != _progress:
		var was := _progress
		reset_slabs()
		if was > 0:
			var notifications := get_node_or_null("/root/NotificationManager")
			if notifications:
				notifications.show_warning("Sai thứ tự, các phiến đá tắt.")
		return false
	_progress += 1
	_refresh()
	if audio:
		audio.play_sfx(&"ui_click")
	if _progress == _slabs.size():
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
		notifications.show_success("Bốn phiến đá cùng sáng. Một chiếc rương hiện ra!")

func _player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D

func _slab_under(player_position: Vector2) -> int:
	for i in _slabs.size():
		if _slabs[i].global_position.distance_to(player_position) <= STEP_RADIUS:
			return i
	return -1

func _center() -> Vector2:
	return global_position + chest_offset

func _process(_delta: float) -> void:
	if _slabs.is_empty():
		return
	if _was_solved != is_solved():
		sync_solved() # tải save thì cờ đổi
	var player := _player()
	if not player or not _prompt:
		return
	var distance := _center().distance_to(player.global_position)
	if distance > RESET_RADIUS and _progress > 0 and not is_solved():
		reset_slabs()
	if distance <= HINT_RADIUS:
		_mark_seen()
	var under := _slab_under(player.global_position)
	if under != _standing:
		_standing = under
		if under >= 0 and not get_tree().paused:
			step_on(under)
	_prompt.visible = not is_solved() and distance <= HINT_RADIUS
	_prompt.text = "Bước lên các phiến đá theo số chấm, từ ít tới nhiều."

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
	return "Bước lên các phiến đá theo số chấm tăng dần, 1 tới 4. Sai thứ tự thì mọi phiến tắt, làm lại từ phiến 1 chấm."

func get_puzzle_id() -> String:
	return puzzle_id

func get_map_name() -> String:
	return map_name

func get_map_position() -> Vector2:
	return _center()
