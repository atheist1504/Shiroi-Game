extends Node

# (2026-12-25, chủ dự án) Cây trang trí (lớp Canopy của bản đồ, không có chữ [F]) chém được:
# 3 nhát mới đổ, đổ 2 cây được 1 gỗ. Cây có [F] là resource_node.gd, không liên quan.
# Cây đang chặt đổi từ ô bản đồ sang Sprite2D để rung; đổ rồi thì mọc lại sau REGROW_SECONDS giờ game.
# Chỉ cờ cây lẻ nằm trong save; tải lại màn thì cây đứng đủ như cũ.
const CHOPS_TO_FELL: int = 3
const TREES_PER_WOOD: int = 2
const REGROW_SECONDS: float = 60.0
const SEARCH_CELLS: int = 5 # tầm xa nhất là thương, 64 px
const FELLED_FLAG: StringName = &"trees_felled_odd"

var _canopy: TileMapLayer
var _cut: Dictionary = {} # ô -> {coords, alt, chops, sprite, regrow_at}

func _ready() -> void:
	add_to_group("decor_trees")
	_canopy = get_node("../Environment/Terrain/Canopy")

func _process(_delta: float) -> void:
	for cell in _cut.keys():
		var regrow_at: float = _cut[cell]["regrow_at"]
		# Tải save cũ hơn thì giờ game lùi lại: cho mọc luôn.
		if regrow_at >= 0.0 and (_now() >= regrow_at or regrow_at - _now() > REGROW_SECONDS):
			_canopy.set_cell(cell, 0, _cut[cell]["coords"], _cut[cell]["alt"])
			_cut.erase(cell)

# Chặt một nhát mọi cây có gốc thỏa in_reach(vị trí gốc - origin). Trả về vị trí các gốc trúng.
func chop_near(origin: Vector2, direction: Vector2, in_reach: Callable) -> Array[Vector2]:
	var hits: Array[Vector2] = []
	var center := _canopy.local_to_map(_canopy.to_local(origin))
	for x in range(-SEARCH_CELLS, SEARCH_CELLS + 1):
		for y in range(-SEARCH_CELLS, SEARCH_CELLS + 1):
			var cell := center + Vector2i(x, y)
			var at := base_of(cell)
			if has_tree(cell) and in_reach.call(at - origin):
				hits.append(at)
				_chop(cell, direction)
	return hits

func has_tree(cell: Vector2i) -> bool:
	if _cut.has(cell):
		return _cut[cell]["regrow_at"] < 0.0
	return _canopy.get_cell_source_id(cell) >= 0

# Gốc cây nằm ở mép dưới ô.
func base_of(cell: Vector2i) -> Vector2:
	return _canopy.to_global(_canopy.map_to_local(cell) + Vector2(0, 6))

func _chop(cell: Vector2i, direction: Vector2) -> void:
	if not _cut.has(cell):
		_cut[cell] = _to_sprite(cell)
	var tree: Dictionary = _cut[cell]
	tree["chops"] += 1
	var audio := get_node_or_null("/root/AudioManager")
	if audio:
		audio.play_sfx(&"hit")
	var sprite: Sprite2D = tree["sprite"]
	var side := 1.0 if direction.x >= 0.0 else -1.0
	var tween := sprite.create_tween()
	if tree["chops"] < CHOPS_TO_FELL or not _give_wood():
		tree["chops"] = mini(tree["chops"], CHOPS_TO_FELL - 1)
		tween.tween_property(sprite, "skew", 0.1 * side, 0.05)
		tween.tween_property(sprite, "skew", 0.0, 0.2)
		return
	tree["regrow_at"] = _now() + REGROW_SECONDS
	tween.tween_property(sprite, "rotation", 1.3 * side, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(sprite, "modulate:a", 0.0, 0.2).set_delay(0.35)
	tween.tween_callback(sprite.queue_free)

# Cây lẻ thì chỉ ghi nhớ, cây chẵn được 1 gỗ. Trả về false khi túi đầy (cây chưa đổ).
func _give_wood() -> bool:
	var world := get_node("/root/WorldState")
	var felled := int(world.get_flag(FELLED_FLAG, 0)) + 1
	var notices := get_node("/root/NotificationManager")
	if felled < TREES_PER_WOOD:
		world.set_flag(FELLED_FLAG, felled)
		notices.show_info("Đốn thêm 1 cây nữa được 1 Gỗ")
		return true
	var inventory := get_node("/root/InventoryManager")
	if not inventory.can_add_item(&"wood", 1):
		notices.show_warning("Túi đồ đã đầy! Không thể thu thập thêm.")
		return false
	world.set_flag(FELLED_FLAG, 0)
	inventory.add_item(&"wood", 1)
	get_node("/root/EventBus").item_collected.emit(&"wood", 1)
	notices.show_item_pickup(&"wood", 1)
	return true

# Dựng lại đúng hình và chỗ của ô, tâm xoay ở gốc cây.
func _to_sprite(cell: Vector2i) -> Dictionary:
	var coords := _canopy.get_cell_atlas_coords(cell)
	var alt := _canopy.get_cell_alternative_tile(cell)
	var source: TileSetAtlasSource = _canopy.tile_set.get_source(_canopy.get_cell_source_id(cell))
	var region := source.get_tile_texture_region(coords)
	var origin := _canopy.get_cell_tile_data(cell).texture_origin
	var sprite := Sprite2D.new()
	sprite.texture = source.texture
	sprite.region_enabled = true
	sprite.region_rect = region
	sprite.centered = false
	sprite.position = _canopy.map_to_local(cell) + Vector2(0, 6)
	sprite.offset = Vector2(-region.size / 2 - origin) - Vector2(0, 6)
	_canopy.add_child(sprite)
	_canopy.erase_cell(cell)
	return {"coords": coords, "alt": alt, "chops": 0, "sprite": sprite, "regrow_at": -1.0}

func _now() -> float:
	return float(get_node("/root/WorldClock").get_time())
