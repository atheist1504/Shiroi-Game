extends Node2D

# (2026-12-20) Câu đố đẩy đá (mảng 6, khám phá). Giả định của Claude: vị trí, bố cục, thưởng.
# - Một khung ô vuông nhỏ (AREA_CELLS) có tảng đá và bàn đạp đá. Đứng sát tảng đá bấm F: đá trượt 1 ô
#   theo hướng từ người chơi tới đá (trục lớn hơn). Đá không ra khỏi khung, không lên ô nước/vách, không
#   đè vật cản. Đẩy đá lên bàn đạp thì rương bên cạnh mở: thưởng một lần.
# - Đã giải lưu trong cờ WorldState chung với câu đố trụ đá (switch_puzzle.gd, SOLVED_FLAG), mã PUZZLE_ID.
#   Vị trí đá đang dở không lưu: tải game hoặc rời xa (RESET_RADIUS) thì đá về chỗ đầu.

const SOLVED_FLAG: StringName = &"puzzles_solved"
const MAP_NAME: String = "Câu đố đẩy đá"
const PUZZLE_ID: String = "rock_plate"
const ORIGIN: Vector2 = Vector2(440, 392) # góc trên trái khung, bãi cỏ trống phía tây bắc Trại (dò bằng get_ground_at)
const CELL: float = 16.0
const AREA_CELLS: Vector2i = Vector2i(7, 5)
const ROCK_START: Vector2i = Vector2i(2, 2)
const PLATE_CELL: Vector2i = Vector2i(4, 1)
const CHEST_CELL: Vector2i = Vector2i(6, 0)
const PUSH_RADIUS: float = 22.0
const HINT_RADIUS: float = 90.0
const RESET_RADIUS: float = 260.0
const REWARD_GOLD: int = 100
const REWARD_TINH_VAN: int = 5
const REWARD_ITEMS: Dictionary = {&"gold_ore": 3, &"small_health_potion": 2}

class Rock extends StaticBody2D:
	func _ready() -> void:
		collision_layer = 1
		collision_mask = 0
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(14, 14)
		shape.shape = rect
		add_child(shape)

	func _draw() -> void:
		draw_rect(Rect2(-7, -5, 14, 12), Color(0.45, 0.44, 0.42))
		draw_rect(Rect2(-6, -8, 12, 4), Color(0.6, 0.59, 0.56))
		draw_line(Vector2(-3, -2), Vector2(1, 3), Color(0.3, 0.3, 0.3), 1.0)
		draw_rect(Rect2(-7, -8, 14, 15), Color(0.2, 0.2, 0.2), false, 1.0)

class Decor extends Node2D:
	var puzzle: Node2D = null

	func _draw() -> void:
		if not puzzle:
			return
		# Khung đá viền mờ cho biết chỗ đẩy được.
		var size := Vector2(AREA_CELLS) * CELL
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.55, 0.5, 0.4, 0.35), false, 1.0)
		var plate := (Vector2(PLATE_CELL) + Vector2(0.5, 0.5)) * CELL
		var pressed: bool = puzzle.call("is_solved")
		draw_rect(Rect2(plate - Vector2(7, 7), Vector2(14, 14)), Color(0.62, 0.55, 0.42) if not pressed else Color(0.45, 0.4, 0.3))
		draw_rect(Rect2(plate - Vector2(5, 5), Vector2(10, 10)), Color(0.95, 0.8, 0.35, 0.9) if not pressed else Color(0.5, 0.9, 0.5, 0.9), false, 1.0)
		var chest := (Vector2(CHEST_CELL) + Vector2(0.5, 0.8)) * CELL
		if pressed:
			draw_rect(Rect2(chest + Vector2(-7, -6), Vector2(14, 8)), Color(0.42, 0.26, 0.12))
			draw_rect(Rect2(chest + Vector2(-7, -11), Vector2(14, 4)), Color(0.3, 0.18, 0.08))
			draw_rect(Rect2(chest + Vector2(-6, -6), Vector2(12, 2)), Color(0.1, 0.07, 0.04))
		else:
			draw_rect(Rect2(chest + Vector2(-7, -6), Vector2(14, 8)), Color(0.55, 0.34, 0.15))
			draw_rect(Rect2(chest + Vector2(-7, -9), Vector2(14, 4)), Color(0.66, 0.42, 0.2))
			draw_rect(Rect2(chest + Vector2(-7, -9), Vector2(14, 11)), Color(0.2, 0.12, 0.05), false, 1.0)
			draw_rect(Rect2(chest + Vector2(-2, -6), Vector2(4, 4)), Color(0.35, 0.37, 0.42)) # khóa đá

var _rock: Rock = null
var _decor: Decor = null
var _rock_cell: Vector2i = ROCK_START
var _prompt: Label = null
var _was_solved: bool = false

func _ready() -> void:
	add_to_group("rock_puzzles")
	add_to_group("map_puzzles")
	_spawn.call_deferred()

func _spawn() -> void:
	global_position = ORIGIN
	_decor = Decor.new()
	_decor.puzzle = self
	add_child(_decor)
	_rock = Rock.new()
	_rock.name = "Rock"
	add_child(_rock)
	_prompt = Label.new()
	_prompt.add_theme_font_size_override("font_size", 7)
	_prompt.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55))
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt.size = Vector2(150, 12)
	_prompt.z_index = 10
	_prompt.visible = false
	add_child(_prompt)
	sync_solved()

func is_solved() -> bool:
	var world_state := get_node_or_null("/root/WorldState")
	var solved: Variant = world_state.get_flag(SOLVED_FLAG, []) if world_state else []
	return solved is Array and (solved as Array).has(PUZZLE_ID)

func get_rock_cell() -> Vector2i:
	return _rock_cell

func cell_to_world(cell: Vector2i) -> Vector2:
	return global_position + (Vector2(cell) + Vector2(0.5, 0.5)) * CELL

func get_rock_position() -> Vector2:
	return _rock.global_position if _rock else Vector2.INF

func _place_rock(cell: Vector2i) -> void:
	_rock_cell = cell
	if _rock:
		_rock.position = (Vector2(cell) + Vector2(0.5, 0.5)) * CELL

# Tải save thì cờ đổi: đá về bàn đạp (đã giải) hoặc chỗ đầu.
func sync_solved() -> void:
	_was_solved = is_solved()
	_place_rock(PLATE_CELL if _was_solved else ROCK_START)
	if _decor:
		_decor.queue_redraw()

func reset_rock() -> void:
	if not is_solved():
		_place_rock(ROCK_START)

func _terrain() -> Node:
	var scene := get_tree().current_scene
	if not scene:
		return null
	for node in scene.find_children("*", "", true, false):
		if node.has_method("get_ground_at"):
			return node
	return null

func can_move_to(cell: Vector2i) -> bool:
	if cell.x < 0 or cell.y < 0 or cell.x >= AREA_CELLS.x or cell.y >= AREA_CELLS.y or cell == CHEST_CELL:
		return false
	var terrain := _terrain()
	if terrain and not (int(terrain.get_ground_at(cell_to_world(cell))) in [0, 1]): # cỏ, rừng
		return false
	var query := PhysicsPointQueryParameters2D.new()
	query.position = cell_to_world(cell)
	query.collision_mask = 1
	if _rock:
		query.exclude = [_rock.get_rid()]
	return get_world_2d().direct_space_state.intersect_point(query, 1).is_empty()

# Đẩy đá 1 ô theo hướng dir. Trả true nếu đá đi được.
func push(dir: Vector2i) -> bool:
	if is_solved() or dir == Vector2i.ZERO:
		return false
	var target := _rock_cell + dir
	if not can_move_to(target):
		var notifications := get_node_or_null("/root/NotificationManager")
		if notifications:
			notifications.show_warning("Tảng đá không nhích được về phía đó.")
		return false
	_place_rock(target)
	var audio := get_node_or_null("/root/AudioManager")
	if audio:
		audio.play_sfx(&"hit")
	if target == PLATE_CELL:
		_solve()
	return true

# Hướng đẩy từ chỗ người chơi đứng: theo trục lệch nhiều hơn.
func push_direction_from(player_position: Vector2) -> Vector2i:
	var offset := get_rock_position() - player_position
	if absf(offset.x) >= absf(offset.y):
		return Vector2i(int(signf(offset.x)), 0)
	return Vector2i(0, int(signf(offset.y)))

func _solve() -> void:
	var world_state := get_node_or_null("/root/WorldState")
	if not world_state or is_solved():
		return
	var solved: Array = (world_state.get_flag(SOLVED_FLAG, []) as Array).duplicate() if world_state.get_flag(SOLVED_FLAG, []) is Array else []
	solved.append(PUZZLE_ID)
	world_state.set_flag(SOLVED_FLAG, solved)
	_was_solved = true
	var parts: Array[String] = []
	var wallet := get_node_or_null("/root/WalletManager")
	if wallet:
		wallet.add_gold(REWARD_GOLD)
		wallet.add_tinh_van(REWARD_TINH_VAN)
		parts.append("%d vàng" % REWARD_GOLD)
		parts.append("%d Tinh Vẫn" % REWARD_TINH_VAN)
	var inventory := get_node_or_null("/root/InventoryManager")
	if inventory:
		for item_id: StringName in REWARD_ITEMS:
			var amount := int(REWARD_ITEMS[item_id])
			var left := int(inventory.add_item(item_id, amount))
			if left > 0:
				_drop_beside(item_id, left)
			var item_def = inventory.get_item_def(item_id)
			parts.append("%d %s" % [amount, str(item_def.name) if item_def else str(item_id)])
	if _decor:
		_decor.queue_redraw()
	var audio := get_node_or_null("/root/AudioManager")
	if audio:
		audio.play_sfx(&"quest_done")
	var notifications := get_node_or_null("/root/NotificationManager")
	if notifications:
		notifications.show_success("Tảng đá đè lên bàn đạp, rương mở khóa: %s." % ", ".join(PackedStringArray(parts)))

const PICKUP_SCENE: PackedScene = preload("res://scenes/pickup_item.tscn")

func _drop_beside(item_id: StringName, amount: int) -> void:
	var pickup := PICKUP_SCENE.instantiate() as Node2D
	pickup.set("item_id", item_id)
	pickup.set("amount", amount)
	get_parent().add_child(pickup)
	pickup.global_position = cell_to_world(CHEST_CELL) + Vector2(randf_range(-10.0, 10.0), 18.0)

func _player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D

func _center() -> Vector2:
	return global_position + Vector2(AREA_CELLS) * CELL * 0.5

func _process(_delta: float) -> void:
	if not _rock:
		return
	if _was_solved != is_solved():
		sync_solved() # tải save thì cờ đổi
	var player := _player()
	if not player or not _prompt:
		return
	var distance := _center().distance_to(player.global_position)
	if distance > RESET_RADIUS and _rock_cell != ROCK_START and not is_solved():
		reset_rock() # rời xa thì đá về chỗ đầu
	if distance <= HINT_RADIUS:
		_mark_seen()
	if is_solved() or distance > HINT_RADIUS:
		_prompt.visible = false
		return
	_prompt.visible = true
	if get_rock_position().distance_to(player.global_position) <= PUSH_RADIUS:
		_prompt.text = "[F] Đẩy tảng đá"
		_prompt.position = _rock.position + Vector2(-75, -24)
	else:
		_prompt.text = "Đẩy tảng đá lên bàn đạp để mở rương. Đứng sát đá, F đẩy đá đi 1 ô."
		_prompt.position = Vector2(Vector2(AREA_CELLS).x * CELL * 0.5 - 75, Vector2(AREA_CELLS).y * CELL + 4)

func _unhandled_input(event: InputEvent) -> void:
	if not (event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_F)):
		return
	if get_tree().paused or is_solved() or not _rock:
		return
	var player := _player()
	if not player or bool(player.get("is_dead")):
		return
	if get_rock_position().distance_to(player.global_position) > PUSH_RADIUS:
		return
	push(push_direction_from(player.global_position))
	get_viewport().set_input_as_handled()

# (2026-12-20) Bản đồ M (minimap.gd): câu đố đã thấy (tới trong HINT_RADIUS) hoặc đã giải thì có dấu.
const SEEN_FLAG: StringName = &"puzzles_seen"

func is_seen() -> bool:
	if is_solved():
		return true
	var world_state := get_node_or_null("/root/WorldState")
	var seen: Variant = world_state.get_flag(SEEN_FLAG, []) if world_state else []
	return seen is Array and (seen as Array).has(PUZZLE_ID)

func _mark_seen() -> void:
	var world_state := get_node_or_null("/root/WorldState")
	if not world_state or is_seen():
		return
	var seen: Array = (world_state.get_flag(SEEN_FLAG, []) as Array).duplicate() if world_state.get_flag(SEEN_FLAG, []) is Array else []
	seen.append(PUZZLE_ID)
	world_state.set_flag(SEEN_FLAG, seen)

func get_puzzle_id() -> String:
	return PUZZLE_ID

func get_map_name() -> String:
	return MAP_NAME

func get_map_position() -> Vector2:
	return _center()
