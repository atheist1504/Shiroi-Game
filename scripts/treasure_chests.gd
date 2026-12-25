extends Node2D

# (2026-12-20) Rương ẩn ngoài thế giới (mảng 6, khám phá). Số liệu và vị trí do Claude đặt.
# - Rương ẩn trong cỏ: chỉ hiện khi người chơi tới gần (SHOW_RADIUS); ở xa hơn một chút thì lấp lánh nhẹ.
# - Đứng sát (OPEN_RADIUS) bấm F để mở, nhận vàng, nguyên liệu, có rương thêm Tinh Vẫn.
# - Đã mở lưu trong cờ WorldState CHEST_FLAG (mảng mã), nên không đổi cấu trúc save.
# Vị trí được dời về ô đi được gần nhất của lưới đường (NPCManager) khi bắt đầu.

const CHEST_FLAG: StringName = &"chests_opened"
# (2026-12-20) Rương đã thấy (tới trong SHOW_RADIUS) để bản đồ M đánh dấu; cờ mảng mã, không đổi cấu trúc save.
const SEEN_FLAG: StringName = &"chests_seen"
const SHOW_RADIUS: float = 90.0
const SPARKLE_RADIUS: float = 180.0
const OPEN_RADIUS: float = 28.0
const CHESTS: Array[Dictionary] = [
	{"id": "forest_roots", "position": Vector2(1480, 170), "gold": 60, "items": {"wood": 8, "herb": 4}, "tinh_van": 0},
	{"id": "stone_ledge", "position": Vector2(2140, 150), "gold": 80, "items": {"stone": 10, "processed_stone": 2}, "tinh_van": 0},
	{"id": "iron_hollow", "position": Vector2(1440, 520), "gold": 90, "items": {"iron_ore": 6}, "tinh_van": 5},
	{"id": "ruins_altar", "position": Vector2(1768, 872), "gold": 120, "items": {"small_health_potion": 2, "basic_building_kit": 1}, "tinh_van": 10},
	{"id": "west_shore", "position": Vector2(-120, 1340), "gold": 150, "items": {"wooden_plank": 6, "small_health_potion": 2}, "tinh_van": 10},
	{"id": "east_hills", "position": Vector2(2620, 660), "gold": 150, "items": {"iron_ore": 6, "gold_ore": 3}, "tinh_van": 10},
	# (2026-12-21) Chủ dự án: thêm rương ẩn rải khắp bản đồ ở vị trí cố định (Claude chọn chỗ trống).
	{"id": "northwest_meadow", "position": Vector2(244, 212), "gold": 70, "items": {"herb": 5, "small_health_potion": 1}, "tinh_van": 5},
	{"id": "south_field", "position": Vector2(1000, 1300), "gold": 90, "items": {"wooden_plank": 4, "stone": 6}, "tinh_van": 5},
	{"id": "forest_north", "position": Vector2(1720, 76), "gold": 100, "items": {"wood": 8, "glow_mushroom": 2}, "tinh_van": 5},
	# (2026-12-25) Rương ven biển và núi băng, để có lý do đi tới rìa bản đồ. "north": nằm ngoài lưới đường của dân làng.
	{"id": "shore_west", "position": Vector2(-56, 792), "gold": 100, "items": {"seashell": 4, "small_health_potion": 1}, "tinh_van": 5},
	{"id": "shore_southwest", "position": Vector2(648, 1528), "gold": 110, "items": {"seashell": 4, "herb": 5}, "tinh_van": 5},
	{"id": "shore_south", "position": Vector2(1144, 1464), "gold": 110, "items": {"seashell": 4, "iron_ore": 4}, "tinh_van": 5},
	{"id": "shore_ruins", "position": Vector2(2056, 1496), "gold": 130, "items": {"seashell": 5, "small_health_potion": 2}, "tinh_van": 8},
	{"id": "shore_east", "position": Vector2(3336, 1000), "gold": 150, "items": {"seashell": 5, "gold_ore": 4}, "tinh_van": 10},
	{"id": "shore_southeast", "position": Vector2(3192, 1480), "gold": 150, "items": {"seashell": 6, "large_health_potion": 1}, "tinh_van": 10},
	{"id": "north_river", "position": Vector2(168, -296), "gold": 160, "items": {"wolf_fang": 3, "small_health_potion": 2}, "tinh_van": 10, "north": true},
	{"id": "north_west_ridge", "position": Vector2(56, -648), "gold": 180, "items": {"iron_ore": 10, "large_health_potion": 1}, "tinh_van": 10, "north": true},
	{"id": "north_summit", "position": Vector2(1224, -776), "gold": 300, "items": {"tinh_ngan": 2, "gold_bar": 1}, "tinh_van": 20, "north": true},
	{"id": "north_east_summit", "position": Vector2(3128, -712), "gold": 250, "items": {"tinh_ngan": 1, "truong_sinh_thao": 2}, "tinh_van": 15, "north": true},
	{"id": "north_east_ridge", "position": Vector2(2936, -296), "gold": 180, "items": {"gold_ore": 6, "large_health_potion": 1}, "tinh_van": 10, "north": true},
]

class Chest extends Node2D:
	var chest_id: String = ""
	var opened: bool = false
	var near: float = INF # khoảng cách tới người chơi, để vẽ hiện/ẩn
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t = fmod(_t + delta * 3.0, TAU)
		queue_redraw()

	func _draw() -> void:
		if opened:
			# Rương mở, nắp lật sau, không còn lấp lánh.
			draw_rect(Rect2(-7, -6, 14, 8), Color(0.42, 0.26, 0.12))
			draw_rect(Rect2(-7, -11, 14, 4), Color(0.3, 0.18, 0.08))
			draw_rect(Rect2(-6, -6, 12, 2), Color(0.1, 0.07, 0.04))
			return
		if near <= SHOW_RADIUS:
			draw_rect(Rect2(-7, -6, 14, 8), Color(0.55, 0.34, 0.15))
			draw_rect(Rect2(-7, -9, 14, 4), Color(0.66, 0.42, 0.2))
			draw_rect(Rect2(-7, -6, 14, 1), Color(0.85, 0.68, 0.25))
			draw_rect(Rect2(-1, -7, 2, 3), Color(0.95, 0.8, 0.3))
			draw_rect(Rect2(-7, -9, 14, 11), Color(0.2, 0.12, 0.05), false, 1.0)
		if near <= SPARKLE_RADIUS:
			var a := 0.5 + 0.5 * sin(_t)
			draw_circle(Vector2(5, -12), 1.2, Color(1.0, 0.95, 0.6, a))
			draw_circle(Vector2(-4, -14), 0.9, Color(1.0, 0.95, 0.6, 1.0 - a))

var _chests: Dictionary = {} # id -> Chest
var _prompt: Label = null
var _snapped: bool = false

func _ready() -> void:
	add_to_group("treasure_chests")
	_spawn.call_deferred()

func _spawn() -> void:
	for data in CHESTS:
		var chest := Chest.new()
		chest.chest_id = data["id"]
		chest.name = "Chest_" + str(data["id"])
		chest.position = data["position"]
		add_child(chest)
		_chests[data["id"]] = chest
	_prompt = Label.new()
	_prompt.add_theme_font_size_override("font_size", 7)
	_prompt.add_theme_color_override("font_color", Color(1.0, 0.9, 0.4))
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.size = Vector2(120, 12)
	_prompt.z_index = 10
	_prompt.visible = false
	add_child(_prompt)
	sync_opened()

func get_chest(chest_id: String) -> Node2D:
	return _chests.get(chest_id)

func is_opened(chest_id: String) -> bool:
	var world_state := get_node_or_null("/root/WorldState")
	var opened: Variant = world_state.get_flag(CHEST_FLAG, []) if world_state else []
	return opened is Array and (opened as Array).has(chest_id)

func is_seen(chest_id: String) -> bool:
	if is_opened(chest_id):
		return true
	var world_state := get_node_or_null("/root/WorldState")
	var seen: Variant = world_state.get_flag(SEEN_FLAG, []) if world_state else []
	return seen is Array and (seen as Array).has(chest_id)

func _mark_seen(chest_id: String) -> void:
	var world_state := get_node_or_null("/root/WorldState")
	if not world_state or is_seen(chest_id):
		return
	var seen: Array = (world_state.get_flag(SEEN_FLAG, []) as Array).duplicate() if world_state.get_flag(SEEN_FLAG, []) is Array else []
	seen.append(chest_id)
	world_state.set_flag(SEEN_FLAG, seen)

# Vị trí rương trong thế giới (sau khi dời về ô đi được), dùng cho bản đồ M.
func get_chest_position(chest_id: String) -> Vector2:
	var chest := get_chest(chest_id)
	if chest:
		return chest.global_position
	for data in CHESTS:
		if data["id"] == chest_id:
			return data["position"]
	return Vector2.INF

func opened_count() -> int:
	var count := 0
	for data in CHESTS:
		if is_opened(data["id"]):
			count += 1
	return count

# Tải save thì cờ đổi: vẽ lại đúng rương đã mở.
func sync_opened() -> void:
	for chest_id in _chests:
		(_chests[chest_id] as Chest).opened = is_opened(chest_id)

func _player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D

# Lưới đường (NPCManager) dựng xong sau khi cảnh chạy: lúc đó mới dời rương về ô đi được gần nhất.
func _snap_to_walkable() -> void:
	var navigation := get_parent().get_node_or_null("NPCManager") if get_parent() else null
	if not navigation or not navigation.has_method("has_world_navigation") or not bool(navigation.call("has_world_navigation")):
		return
	_snapped = true
	for data in CHESTS:
		if data.has("north"):
			continue
		var chest: Node2D = _chests.get(data["id"])
		var walkable: Vector2 = navigation.call("find_walkable_near", data["position"])
		if chest and is_finite(walkable.x):
			chest.global_position = walkable

func _process(_delta: float) -> void:
	if not _snapped and not _chests.is_empty():
		_snap_to_walkable()
	var player := _player()
	if not player or not _prompt:
		return
	var target := _nearest_closed(player)
	for chest: Chest in _chests.values():
		chest.near = chest.global_position.distance_to(player.global_position)
		chest.opened = is_opened(chest.chest_id)
		if chest.near <= SHOW_RADIUS:
			_mark_seen(chest.chest_id)
	_prompt.visible = target != null
	if target:
		_prompt.text = "[F] Mở rương"
		_prompt.global_position = target.global_position + Vector2(-60, -26)

func _nearest_closed(player: Node2D) -> Chest:
	var best: Chest = null
	var best_distance := OPEN_RADIUS
	for chest: Chest in _chests.values():
		if is_opened(chest.chest_id):
			continue
		var distance := chest.global_position.distance_to(player.global_position)
		if distance <= best_distance:
			best = chest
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
	var target := _nearest_closed(player)
	if target and open_chest(target.chest_id):
		get_viewport().set_input_as_handled()

const PICKUP_SCENE: PackedScene = preload("res://scenes/pickup_item.tscn")

func _drop_beside(chest_id: String, item_id: StringName, amount: int) -> void:
	var pickup := PICKUP_SCENE.instantiate() as Node2D
	pickup.set("item_id", item_id)
	pickup.set("amount", amount)
	var chest := get_chest(chest_id)
	var origin: Vector2 = chest.global_position if chest else global_position
	get_parent().add_child(pickup)
	pickup.global_position = origin + Vector2(randf_range(-12.0, 12.0), randf_range(10.0, 16.0))

# Mở rương: phát thưởng, ghi cờ. Trả false nếu đã mở hoặc không có.
func open_chest(chest_id: String) -> bool:
	if is_opened(chest_id):
		return false
	var data: Dictionary = {}
	for entry in CHESTS:
		if entry["id"] == chest_id:
			data = entry
	if data.is_empty():
		return false
	var world_state := get_node_or_null("/root/WorldState")
	if not world_state:
		return false
	var opened: Array = (world_state.get_flag(CHEST_FLAG, []) as Array).duplicate() if world_state.get_flag(CHEST_FLAG, []) is Array else []
	opened.append(chest_id)
	world_state.set_flag(CHEST_FLAG, opened)
	var parts: Array[String] = []
	var wallet := get_node_or_null("/root/WalletManager")
	if wallet and int(data["gold"]) > 0:
		wallet.add_gold(int(data["gold"]))
		parts.append("%d vàng" % int(data["gold"]))
	if wallet and int(data["tinh_van"]) > 0:
		wallet.add_tinh_van(int(data["tinh_van"]))
		parts.append("%d Tinh Vẫn" % int(data["tinh_van"]))
	var inventory := get_node_or_null("/root/InventoryManager")
	if inventory:
		for item_key in data["items"]:
			var item_id := StringName(item_key)
			var amount := int(data["items"][item_key])
			var left := int(inventory.add_item(item_id, amount))
			if left > 0:
				_drop_beside(chest_id, item_id, left) # túi đầy: phần dư rơi cạnh rương
			var item_def = inventory.get_item_def(item_id)
			parts.append("%d %s" % [amount, str(item_def.name) if item_def else str(item_id)])
	if _chests.has(chest_id):
		(_chests[chest_id] as Chest).opened = true
	var audio := get_node_or_null("/root/AudioManager")
	if audio:
		audio.play_sfx(&"quest_done")
	var notifications := get_node_or_null("/root/NotificationManager")
	if notifications:
		notifications.show_success("Mở rương ẩn (%d/%d): %s." % [opened_count(), CHESTS.size(), ", ".join(PackedStringArray(parts))])
	return true
