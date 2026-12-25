extends Node

# (2026-12-26, chủ dự án) Đất quanh công trình: ô nền và 1 ô xung quanh thành đất, các mảng gần nhau và đường
# mòn kề bên tự nối. Đổi ô ở lớp Blend (tile đường mòn, 16 khung theo hướng nối) và gỡ hoa cỏ ở lớp Decoration;
# ô cũ được nhớ lại nên dời hoặc phá thì cỏ hiện như trước. Không lưu trong save, dựng lại từ vị trí công trình.
const ROW_TRAIL: int = 9
const ROW_BRIDGE: int = 4
const EDGE_ROWS: Array[int] = [7, 8, 10, 11] # viền cỏ, cỏ cao, đồng hoa: khung cũng theo hướng nối
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

var _terrain: Node2D
var _blend: TileMapLayer
var _deco: TileMapLayer
var _saved: Dictionary = {} # [lớp, ô] -> [source, atlas, alt] trước khi đổi

func _ready() -> void:
	_terrain = get_node_or_null("../../Terrain") as Node2D
	if not _terrain:
		return
	_blend = _terrain.get_node("Blend")
	_deco = _terrain.get_node("Decoration")
	var manager := get_node("/root/BaseManager")
	manager.buildings_changed.connect(refresh)
	refresh()

func refresh() -> void:
	for key in _saved:
		var old: Array = _saved[key]
		(key[0] as TileMapLayer).set_cell(key[1], old[0], old[1], old[2])
	_saved.clear()
	var dirt := {}
	for node in get_tree().get_nodes_in_group("placed_buildings"):
		var building := node as BaseBuilding
		if not building or building.is_queued_for_deletion() or not building.visible:
			continue
		var rect := building.get_cell_rect().grow(1)
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				var cell := Vector2i(x, y)
				if _can_be_dirt(cell):
					dirt[cell] = true
	var around := {}
	for cell in dirt:
		if _is_grass(cell):
			_change(_blend, cell, Vector2i(0, ROW_TRAIL))
		elif _row(cell) != ROW_TRAIL:
			_change(_blend, cell, Vector2i(-1, -1)) # nền vốn là đất, đá: chỉ bỏ viền cỏ
		_change(_deco, cell, Vector2i(-1, -1))
		around[cell] = true
		for side in SIDES:
			around[cell + side] = true
	for cell in around:
		var row := _row(cell)
		if row == ROW_TRAIL:
			var mask := 0
			for i in 4:
				if _joins(cell + SIDES[i]):
					mask |= 1 << i
			_change(_blend, cell, Vector2i(mask, ROW_TRAIL))
		elif row in EDGE_ROWS:
			var mask := _blend.get_cell_atlas_coords(cell).x
			for i in 4:
				if dirt.has(cell + SIDES[i]):
					mask &= ~(1 << i)
			_change(_blend, cell, Vector2i(mask, row) if mask > 0 or row >= 10 else Vector2i(-1, -1))

func is_dirt(cell: Vector2i) -> bool:
	return _row(cell) == ROW_TRAIL

func _row(cell: Vector2i) -> int:
	return _blend.get_cell_atlas_coords(cell).y

func _ground(cell: Vector2i) -> int:
	return _terrain.get_ground_at(Vector2(cell) * 16.0 + Vector2(8, 8))

func _is_grass(cell: Vector2i) -> bool:
	return _ground(cell) in [_terrain.Ground.GRASS, _terrain.Ground.FOREST]

func _can_be_dirt(cell: Vector2i) -> bool:
	return _row(cell) != ROW_BRIDGE and (_is_grass(cell) or _is_bare(cell))

func _is_bare(cell: Vector2i) -> bool:
	return _ground(cell) in [_terrain.Ground.DIRT, _terrain.Ground.STONE, _terrain.Ground.RUST, _terrain.Ground.GOLD, _terrain.Ground.RUIN]

func _joins(cell: Vector2i) -> bool:
	return _row(cell) in [ROW_TRAIL, ROW_BRIDGE] or _is_bare(cell)

func _change(layer: TileMapLayer, cell: Vector2i, atlas: Vector2i) -> void:
	var key := [layer, cell]
	var source := layer.get_cell_source_id(cell)
	if not _saved.has(key):
		_saved[key] = [source, layer.get_cell_atlas_coords(cell), layer.get_cell_alternative_tile(cell)]
	if atlas.x < 0:
		if source >= 0:
			layer.erase_cell(cell)
	elif source < 0 or layer.get_cell_atlas_coords(cell) != atlas:
		layer.set_cell(cell, 0, atlas)
