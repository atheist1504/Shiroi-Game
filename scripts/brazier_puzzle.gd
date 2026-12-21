extends Node2D

# (2026-12-21) Câu đố bếp lửa (mảng 6, khám phá). Giả định của Claude: vị trí, luật, thưởng.
# - 3 bếp lửa đặt thành tam giác quanh một rương bị phong ấn. Đứng sát bếp bấm F để thắp.
# - Bếp đầu tiên được thắp bắt đầu đếm TIME_LIMIT giây; hết giờ mà chưa đủ 3 bếp thì mọi bếp tắt.
# - Thắp đủ 3 bếp trong thời gian: phong ấn mở, nhận thưởng một lần. Cờ chung `puzzles_solved`
#   (mã PUZZLE_ID), không đổi cấu trúc save. Thắp dở không lưu.

const SOLVED_FLAG: StringName = &"puzzles_solved"
const SEEN_FLAG: StringName = &"puzzles_seen"
const MAP_NAME: String = "Câu đố bếp lửa"
const PUZZLE_ID: String = "brazier_race"
const ORIGIN: Vector2 = Vector2(2816, 848) # bãi cỏ trống phía đông Mỏ Vàng, không có tán cây (dò get_ground_at và lớp Canopy)
const BRAZIER_OFFSETS: Array[Vector2] = [Vector2(-70, 30), Vector2(70, 30), Vector2(0, -44)]
const TIME_LIMIT: float = 12.0
const LIGHT_RADIUS: float = 20.0
const HINT_RADIUS: float = 110.0
const REWARD_GOLD: int = 150
const REWARD_TINH_VAN: int = 10
const REWARD_ITEMS: Dictionary = {&"iron_ore": 6, &"large_health_potion": 1}
const PICKUP_SCENE: PackedScene = preload("res://scenes/pickup_item.tscn")

class Brazier extends Node2D:
	var lit: bool = false
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		if lit:
			queue_redraw()

	func _draw() -> void:
		if lit:
			draw_circle(Vector2(0, -10), 14.0, Color(1.0, 0.6, 0.2, 0.18 + 0.05 * sin(_t * 9.0)))
			var flick := 1.0 + 0.15 * sin(_t * 13.0)
			draw_colored_polygon(PackedVector2Array([Vector2(-5, -6), Vector2(0, -6 - 12 * flick), Vector2(5, -6)]), Color(1.0, 0.55, 0.15))
			draw_colored_polygon(PackedVector2Array([Vector2(-2.5, -6), Vector2(0, -6 - 7 * flick), Vector2(2.5, -6)]), Color(1.0, 0.92, 0.5))
		# Chậu sắt trên ba chân.
		draw_line(Vector2(-5, 0), Vector2(-3, -5), Color(0.25, 0.22, 0.2), 1.5)
		draw_line(Vector2(5, 0), Vector2(3, -5), Color(0.25, 0.22, 0.2), 1.5)
		draw_rect(Rect2(-7, -8, 14, 4), Color(0.32, 0.3, 0.3))
		draw_rect(Rect2(-7, -8, 14, 1), Color(0.5, 0.48, 0.46))
		if not lit:
			draw_rect(Rect2(-4, -9, 8, 2), Color(0.2, 0.18, 0.16)) # than nguội

class SealedChest extends Node2D:
	var opened: bool = false

	func _draw() -> void:
		if opened:
			draw_rect(Rect2(-7, -6, 14, 8), Color(0.42, 0.26, 0.12))
			draw_rect(Rect2(-7, -11, 14, 4), Color(0.3, 0.18, 0.08))
			draw_rect(Rect2(-6, -6, 12, 2), Color(0.1, 0.07, 0.04))
			return
		draw_rect(Rect2(-7, -6, 14, 8), Color(0.55, 0.34, 0.15))
		draw_rect(Rect2(-7, -9, 14, 4), Color(0.66, 0.42, 0.2))
		draw_rect(Rect2(-7, -9, 14, 11), Color(0.2, 0.12, 0.05), false, 1.0)
		draw_line(Vector2(-8, -10), Vector2(8, 3), Color(0.85, 0.45, 0.2), 2.0)
		draw_line(Vector2(8, -10), Vector2(-8, 3), Color(0.85, 0.45, 0.2), 2.0)

var _braziers: Array[Brazier] = []
var _chest: SealedChest = null
var _prompt: Label = null
var _time_left: float = 0.0
var _snapped: bool = false

func _ready() -> void:
	add_to_group("map_puzzles")
	_spawn.call_deferred()

func _spawn() -> void:
	global_position = ORIGIN
	for i in BRAZIER_OFFSETS.size():
		var brazier := Brazier.new()
		brazier.name = "Brazier%d" % i
		brazier.position = BRAZIER_OFFSETS[i]
		add_child(brazier)
		_braziers.append(brazier)
	_chest = SealedChest.new()
	_chest.name = "SealedChest"
	add_child(_chest)
	_prompt = Label.new()
	_prompt.add_theme_font_size_override("font_size", 7)
	_prompt.add_theme_color_override("font_color", Color(1.0, 0.8, 0.5))
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt.size = Vector2(160, 12)
	_prompt.z_index = 10
	_prompt.visible = false
	add_child(_prompt)
	sync_solved()

func is_solved() -> bool:
	var world_state := get_node_or_null("/root/WorldState")
	var solved: Variant = world_state.get_flag(SOLVED_FLAG, []) if world_state else []
	return solved is Array and (solved as Array).has(PUZZLE_ID)

func get_lit_count() -> int:
	var count := 0
	for brazier in _braziers:
		count += 1 if brazier.lit else 0
	return count

func get_time_left() -> float:
	return _time_left

func get_brazier_position(index: int) -> Vector2:
	return _braziers[index].global_position if index >= 0 and index < _braziers.size() else Vector2.INF

func sync_solved() -> void:
	var solved := is_solved()
	if _chest:
		_chest.opened = solved
		_chest.queue_redraw()
	for brazier in _braziers:
		brazier.lit = solved
		brazier.queue_redraw()
	_time_left = 0.0

func reset_braziers() -> void:
	if is_solved():
		return
	for brazier in _braziers:
		brazier.lit = false
		brazier.queue_redraw()
	_time_left = 0.0

# Thắp bếp thứ index. Trả true nếu thắp được (chưa giải, bếp chưa cháy).
func light_brazier(index: int) -> bool:
	if is_solved() or index < 0 or index >= _braziers.size() or _braziers[index].lit:
		return false
	if get_lit_count() == 0:
		_time_left = TIME_LIMIT
	_braziers[index].lit = true
	_braziers[index].queue_redraw()
	var audio := get_node_or_null("/root/AudioManager")
	if audio:
		audio.play_sfx(&"ui_click")
	if get_lit_count() == _braziers.size():
		_solve()
	return true

func _solve() -> void:
	var world_state := get_node_or_null("/root/WorldState")
	if not world_state or is_solved():
		return
	var solved: Array = (world_state.get_flag(SOLVED_FLAG, []) as Array).duplicate() if world_state.get_flag(SOLVED_FLAG, []) is Array else []
	solved.append(PUZZLE_ID)
	world_state.set_flag(SOLVED_FLAG, solved)
	_time_left = 0.0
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
				var pickup := PICKUP_SCENE.instantiate() as Node2D
				pickup.set("item_id", item_id)
				pickup.set("amount", left)
				get_parent().add_child(pickup)
				pickup.global_position = _chest.global_position + Vector2(randf_range(-12.0, 12.0), 14.0)
			var item_def = inventory.get_item_def(item_id)
			parts.append("%d %s" % [amount, str(item_def.name) if item_def else str(item_id)])
	if _chest:
		_chest.opened = true
		_chest.queue_redraw()
	var audio := get_node_or_null("/root/AudioManager")
	if audio:
		audio.play_sfx(&"quest_done")
	var notifications := get_node_or_null("/root/NotificationManager")
	if notifications:
		notifications.show_success("Ba bếp lửa cùng cháy, phong ấn mở: %s." % ", ".join(PackedStringArray(parts)))

func _player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D

func _snap_to_walkable() -> void:
	var navigation := get_parent().get_node_or_null("NPCManager") if get_parent() else null
	if not navigation or not navigation.has_method("has_world_navigation") or not bool(navigation.call("has_world_navigation")):
		return
	_snapped = true
	var walkable: Vector2 = navigation.call("find_walkable_near", ORIGIN)
	if is_finite(walkable.x):
		global_position = walkable

func _nearest_brazier(player: Node2D) -> int:
	var best := -1
	var best_distance := LIGHT_RADIUS
	for i in _braziers.size():
		var distance := _braziers[i].global_position.distance_to(player.global_position)
		if distance <= best_distance:
			best = i
			best_distance = distance
	return best

func _process(delta: float) -> void:
	if not _snapped and not _braziers.is_empty():
		_snap_to_walkable()
	if _chest and _chest.opened != is_solved():
		sync_solved() # tải save thì cờ đổi
	if _time_left > 0.0 and not is_solved():
		_time_left -= delta
		if _time_left <= 0.0:
			reset_braziers()
			var notifications := get_node_or_null("/root/NotificationManager")
			if notifications:
				notifications.show_warning("Hết giờ, các bếp lửa tắt.")
	var player := _player()
	if not player or not _prompt:
		return
	var distance := global_position.distance_to(player.global_position)
	if distance <= HINT_RADIUS:
		_mark_seen()
	if is_solved() or distance > HINT_RADIUS:
		_prompt.visible = false
		return
	var target := _nearest_brazier(player)
	_prompt.visible = true
	if target >= 0 and not _braziers[target].lit:
		_prompt.text = "[F] Thắp bếp lửa"
		_prompt.position = _braziers[target].position + Vector2(-80, -34)
	elif _time_left > 0.0:
		_prompt.text = "Còn %d giây — %d/3 bếp" % [ceili(_time_left), get_lit_count()]
		_prompt.position = Vector2(-80, 16)
	else:
		_prompt.text = "Thắp cả 3 bếp lửa trong %d giây kể từ bếp đầu tiên." % int(TIME_LIMIT)
		_prompt.position = Vector2(-80, 16)

func _unhandled_input(event: InputEvent) -> void:
	if not (event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_F)):
		return
	if get_tree().paused or is_solved():
		return
	var player := _player()
	if not player or bool(player.get("is_dead")):
		return
	var target := _nearest_brazier(player)
	if target >= 0 and light_brazier(target):
		get_viewport().set_input_as_handled()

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
	return global_position
