extends Node2D

# (2026-12-21) Rương thưởng của câu đố (đẩy đá, trụ đá, bếp lửa, phiến đá). Chủ dự án: rương không hiện
# trước khi giải; giải xong rương mới hiện lên để người chơi tự mở.
# - Ẩn tới khi mã puzzle_id có trong cờ `puzzles_solved`. Câu đố gọi reveal() lúc vừa giải: rương bật lên
#   kèm cột sáng. Tải save đã giải thì rương hiện sẵn, không chạy hiệu ứng.
# - Đứng sát (OPEN_RADIUS) bấm F: nhận vàng, Tinh Vẫn, vật phẩm một lần; đã mở ghi cờ mảng OPENED_FLAG.
# Không đổi cấu trúc save (chỉ thêm cờ WorldState). Giả định: save giải câu đố trước bản này đã nhận thưởng
# lúc giải, nay sẽ thấy rương chưa mở và nhận thêm một lần.

const SOLVED_FLAG: StringName = &"puzzles_solved"
const OPENED_FLAG: StringName = &"puzzle_chests_opened"
const OPEN_RADIUS: float = 24.0
const APPEAR_TIME: float = 0.6
const PICKUP_SCENE: PackedScene = preload("res://scenes/pickup_item.tscn")

var puzzle_id: String = ""
var reward_gold: int = 0
var reward_tinh_van: int = 0
var reward_items: Dictionary = {}

var _appear: float = 1.0 # 0 → 1 khi vừa hiện
var _t: float = 0.0
var _prompt: Label = null

func _ready() -> void:
	add_to_group("puzzle_chests")
	z_index = 1
	_prompt = Label.new()
	_prompt.text = "[F] Mở rương"
	_prompt.position = Vector2(-40, -30)
	_prompt.size = Vector2(80, 12)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_font_size_override("font_size", 7)
	_prompt.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55))
	_prompt.visible = false
	add_child(_prompt)
	visible = is_solved()

func _flag_has(flag: StringName) -> bool:
	var world_state := get_node_or_null("/root/WorldState")
	var value: Variant = world_state.get_flag(flag, []) if world_state else []
	return value is Array and (value as Array).has(puzzle_id)

func is_solved() -> bool:
	return _flag_has(SOLVED_FLAG)

func is_opened() -> bool:
	return _flag_has(OPENED_FLAG)

# Câu đố vừa giải: rương bật lên.
func reveal() -> void:
	visible = true
	_appear = 0.0
	queue_redraw()

func _player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D

func is_player_near() -> bool:
	var player := _player()
	return visible and player != null and player.global_position.distance_to(global_position) <= OPEN_RADIUS

func _process(delta: float) -> void:
	var solved := is_solved()
	if visible != solved:
		visible = solved # tải save thì cờ đổi
		_appear = 1.0
	if not visible:
		return
	_t = fmod(_t + delta * 3.0, TAU)
	if _appear < 1.0:
		_appear = minf(1.0, _appear + delta / APPEAR_TIME)
	if not is_opened() or _appear < 1.0:
		queue_redraw()
	_prompt.visible = not is_opened() and is_player_near() and not get_tree().paused

# Mở rương: thưởng một lần. Trả true nếu mở được.
func open() -> bool:
	if not is_solved() or is_opened():
		return false
	var world_state := get_node_or_null("/root/WorldState")
	if not world_state:
		return false
	var opened: Array = (world_state.get_flag(OPENED_FLAG, []) as Array).duplicate() if world_state.get_flag(OPENED_FLAG, []) is Array else []
	opened.append(puzzle_id)
	world_state.set_flag(OPENED_FLAG, opened)
	var parts: Array[String] = []
	var wallet := get_node_or_null("/root/WalletManager")
	if wallet:
		if reward_gold > 0:
			wallet.add_gold(reward_gold)
			parts.append("%d vàng" % reward_gold)
		if reward_tinh_van > 0:
			wallet.add_tinh_van(reward_tinh_van)
			parts.append("%d Tinh Vẫn" % reward_tinh_van)
	var inventory := get_node_or_null("/root/InventoryManager")
	if inventory:
		for item_id: StringName in reward_items:
			var amount := int(reward_items[item_id])
			var left := int(inventory.add_item(item_id, amount))
			if left > 0:
				var pickup := PICKUP_SCENE.instantiate() as Node2D
				pickup.set("item_id", item_id)
				pickup.set("amount", left)
				get_parent().add_child(pickup)
				pickup.global_position = global_position + Vector2(randf_range(-10.0, 10.0), 16.0)
			var item_def = inventory.get_item_def(item_id)
			parts.append("%d %s" % [amount, str(item_def.name) if item_def else str(item_id)])
	_prompt.visible = false
	queue_redraw()
	var audio := get_node_or_null("/root/AudioManager")
	if audio:
		audio.play_sfx(&"quest_done")
	var notifications := get_node_or_null("/root/NotificationManager")
	if notifications:
		notifications.show_success("Mở rương: %s." % ", ".join(PackedStringArray(parts)))
	return true

func _unhandled_input(event: InputEvent) -> void:
	if not (event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_F)):
		return
	if get_tree().paused or is_opened() or not is_player_near():
		return
	var player := _player()
	if bool(player.get("is_dead")):
		return
	if open():
		get_viewport().set_input_as_handled()

func _draw() -> void:
	if is_opened():
		draw_rect(Rect2(-7, -6, 14, 8), Color(0.42, 0.26, 0.12))
		draw_rect(Rect2(-7, -11, 14, 4), Color(0.3, 0.18, 0.08))
		draw_rect(Rect2(-6, -6, 12, 2), Color(0.1, 0.07, 0.04))
		return
	# Vừa hiện: cột sáng mờ dần, rương bật từ nhỏ lên (hơi nảy).
	if _appear < 1.0:
		var beam := 1.0 - _appear
		draw_rect(Rect2(-6, -60, 12, 62), Color(1.0, 0.92, 0.55, 0.35 * beam))
		draw_circle(Vector2(0, -2), 14.0 * (0.5 + _appear), Color(1.0, 0.9, 0.5, 0.3 * beam))
	var s := 1.0
	if _appear < 1.0:
		s = 1.0 + sin(_appear * PI) * 0.25 - (1.0 - _appear) * 0.6
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
	draw_rect(Rect2(-7, -6, 14, 8), Color(0.55, 0.34, 0.15))
	draw_rect(Rect2(-7, -9, 14, 4), Color(0.66, 0.42, 0.2))
	draw_rect(Rect2(-7, -6, 14, 1), Color(0.85, 0.68, 0.25))
	draw_rect(Rect2(-1, -7, 2, 3), Color(0.95, 0.8, 0.3))
	draw_rect(Rect2(-7, -9, 14, 11), Color(0.2, 0.12, 0.05), false, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var a := 0.5 + 0.5 * sin(_t)
	draw_circle(Vector2(5, -12), 1.2, Color(1.0, 0.95, 0.6, a))
	draw_circle(Vector2(-4, -14), 0.9, Color(1.0, 0.95, 0.6, 1.0 - a))
