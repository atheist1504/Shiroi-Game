extends CanvasLayer

# Bản đồ nhỏ hình tròn góc trên phải: chỉ hiện địa hình quanh người chơi (khoảng
# 48 ô bề ngang, rộng hơn màn hình một chút), người chơi luôn ở giữa, bản đồ trượt
# theo. Ảnh lấy mỗi ô tile một điểm ảnh, màu từ chính ảnh tile đã vẽ (lớp
# Obstacles đè lên Ground), nên vẽ lại bản đồ trong editor thì tự đổi theo.
# Phím M mở bản đồ thế giới phủ màn hình (dùng chung ảnh, thấy toàn bộ), có
# tên các vùng đã khám phá; vùng chưa tới ghi "???". Mở thì thế giới tạm dừng.

const DISPLAY_SIZE := Vector2(96, 96)
const DISPLAY_POSITION := Vector2(533, 8)
const PLAYER_DOT_SIZE: float = 4.0
# Mỗi ô tile chiếm bao nhiêu điểm ảnh trên bản đồ nhỏ.
const MINIMAP_PIXELS_PER_CELL: float = 2.0
const WORLD_MAP_SIZE := Vector2(576, 324)
const WORLD_MAP_POSITION := Vector2(32, 28)
const WORLD_DOT_SIZE: float = 6.0
# Bản đồ M mở theo chỗ đã đi: chia vùng chơi thành mảng REVEAL_CHUNK x REVEAL_CHUNK ô,
# mảng nào có tâm trong REVEAL_RADIUS quanh người chơi thì mở. Lưu trong WorldState
# (cờ REVEAL_FLAG, mảng số thứ tự mảng) nên có trong save.
const REVEAL_CHUNK: int = 4
const REVEAL_RADIUS: float = 360.0
const REVEAL_FLAG: StringName = &"map_revealed"
const REVEAL_INTERVAL: float = 0.25
const UNREVEALED_COLOR := Color(0.05, 0.05, 0.09)
# Đường mòn, cầu trên bản đồ (hàng tile ROW_TRAIL, ROW_BRIDGE của lớp Blend).
const BLEND_ROW_TRAIL: int = 9
const BLEND_ROW_BRIDGE: int = 4
# (2026-12-25) Cỏ cao, đồng hoa (lớp Blend) lấy màu của ô; ô đồng hoa có bông (lớp Decoration) thì điểm màu hoa.
const BLEND_ROW_TALL: int = 10
const BLEND_ROW_MEADOW: int = 11
const DECO_ROW: int = 23
const FLOWER_COLORS: Array[Color] = [Color(0.86, 0.93, 1.0), Color(0.90, 0.30, 0.30), Color(1.0, 0.85, 0.30), Color(0.68, 0.48, 0.90)]
const TRAIL_COLOR := Color(0.72, 0.5, 0.28)
const BRIDGE_COLOR := Color(0.55, 0.36, 0.2)
# Dịch chuyển nhanh chỉ có ở Trại (đống lửa).
const CAMP_TELEPORT_POSITION := Vector2(944, 640)
# (2026-12-19) Điểm dịch chuyển ngoài Trại: đi tới gần (WAYPOINT_FIND_RADIUS) một lần thì mở,
# sau đó bấm ◆ trên bản đồ M để tới. Đã mở lưu trong cờ WAYPOINT_FLAG (mảng mã).
const WAYPOINTS: Array[Dictionary] = [
	{"id": "west_lake", "name": "Bờ biển tây nam", "position": Vector2(-240, 1428)},
	{"id": "east_lands", "name": "Vùng phía đông", "position": Vector2(2748, 532)},
]
const WAYPOINT_FLAG: StringName = &"waypoints_found"
const WAYPOINT_FIND_RADIUS: float = 56.0
const WAYPOINT_ARRIVE_OFFSET := Vector2(0, 20)
var _waypoint_nodes: Dictionary = {} # mã -> cột đá
var _chest_count_label: Label = null
var _puzzle_count_label: Label = null

var _terrain: Node
var _player: Node2D
var _map_rect: TextureRect
var _player_dot: ColorRect
var _tile_colors: Dictionary = {}
var _world_layer: CanvasLayer
var _world_rect: TextureRect
var _world_dot: ColorRect
var _world_labels: Control
var _paused_before_open: bool = false
var _revealed: Dictionary = {} # số thứ tự mảng -> true
var _revealed_source: Variant = null # mảng trong WorldState mà _revealed đang theo
var _reveal_timer: float = 0.0
# (2026-12-19) Lớp che chỗ chưa đi trên bản đồ nhỏ (cùng lưới với bản đồ M).
var _minimap_fog: TextureRect
var _minimap_fog_source: Variant = null
var _minimap_fog_count: int = -1
var _minimap_fog_open: int = 0

func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	_terrain = get_parent().get_node_or_null("Environment/Terrain")
	_player = get_parent().get_node_or_null("Player") as Node2D
	_spawn_waypoint_stones.call_deferred()
	_build_ui()
	_build_world_map()
	rebuild_map_texture()

# Dựng lại ảnh bản đồ (gọi lại khi bấm F3 "Mở thế giới" để hiện / che vùng chưa mở).
func rebuild_map_texture() -> void:
	if not _terrain:
		return
	# Bản đồ nhỏ và bản đồ M dùng chung một ảnh (lục địa dưới mây + rừng),
	# nên phần rừng lẫn phần viền ngoài rừng trên hai bản đồ giống hệt nhau.
	var world_texture := ImageTexture.create_from_image(build_world_image(build_map_image()))
	_world_rect.texture = world_texture
	_map_rect.texture = world_texture
	_map_rect.size = Vector2(_terrain.WORLD_CELLS) * MINIMAP_PIXELS_PER_CELL
	(_map_rect.material as ShaderMaterial).set_shader_parameter("rect_size", _map_rect.size)

# Đang mở thế giới bằng nút F3 (chỉ để kiểm thử): bản đồ hiện hết, không che.
func _world_open() -> bool:
	return _terrain != null and bool(_terrain.get("world_open"))

# (2026-12-25) Núi băng phía bắc đã mở: hết mây, nhưng vẫn phải đi tới mới hiện như vùng chơi cũ.
func _north_open() -> bool:
	return _terrain != null and bool(_terrain.get("north_open"))

const FOG_COLOR := Color(0.02, 0.02, 0.04)

# Ảnh bản đồ M: lục địa (assets/maps/continent.png), vùng đang chơi thay bằng
# bản đồ thật, phần còn lại phủ mây đen (vẫn lờ mờ thấy hình núi, hồ).
func build_world_image(map_image: Image) -> Image:
	var scale: int = _terrain.CONTINENT_PIXELS_PER_CELL
	var size: Vector2i = _terrain.WORLD_CELLS * scale
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.fill(FOG_COLOR)
	var texture := load(_terrain.CONTINENT_IMAGE) as Texture2D
	if texture:
		var continent := texture.get_image()
		if continent.is_compressed():
			continent.decompress()
		continent.convert(Image.FORMAT_RGBA8)
		image.blit_rect(continent, Rect2i(Vector2i.ZERO, size), Vector2i.ZERO)
	var region := Rect2i((_terrain.REGION_OFFSET + _terrain.MAP_ORIGIN) * scale, _terrain.MAP_CELLS * scale)
	var noise := FastNoiseLite.new()
	noise.seed = 31
	noise.frequency = 0.03
	noise.fractal_octaves = 3
	for y in size.y:
		for x in size.x:
			var p := Vector2i(x, y)
			if region.has_point(p):
				var tile_px := map_image.get_pixelv((p - region.position) / scale)
				if tile_px.a > 0.5:
					image.set_pixelv(p, tile_px)
					continue
			if _world_open() or _north_open():
				continue
			# Khoảng cách (điểm ảnh lục địa) ra ngoài mép vùng chơi.
			var world_pos: Vector2 = (Vector2(p) / scale - Vector2(_terrain.REGION_OFFSET)) * _terrain.TILE_SIZE
			var dist: float = maxf(-_terrain.play_distance(world_pos) / float(_terrain.TILE_SIZE), 0.0) * scale
			var n := noise.get_noise_2d(x, y) * 0.5 + 0.5
			var amount := clampf(0.8 + n * 0.17, 0.0, 0.97) * smoothstep(0.0, 3.0, dist + n * 2.0)
			var cloud := FOG_COLOR.lerp(Color(0.16, 0.15, 0.21), n * 0.6)
			image.set_pixelv(p, image.get_pixelv(p).lerp(cloud, amount))
	return image

# Ảnh bản đồ: mỗi ô tile một điểm ảnh.
func build_map_image() -> Image:
	var cells: Vector2i = _terrain.MAP_CELLS
	var image := Image.create(cells.x, cells.y, false, Image.FORMAT_RGBA8)
	# Ô trống hoặc ô ngoài vùng chơi (tile trong suốt) để trong suốt: dưới là nền mây.
	image.fill(Color(0, 0, 0, 0))
	for layer_name in ["Ground", "Obstacles"]:
		var tile_layer := _terrain.get_node_or_null(layer_name) as TileMapLayer
		if not tile_layer:
			continue
		for cell in tile_layer.get_used_cells():
			var pixel: Vector2i = cell - _terrain.MAP_ORIGIN
			if pixel.x < 0 or pixel.y < 0 or pixel.x >= cells.x or pixel.y >= cells.y:
				continue
			image.set_pixelv(pixel, _tile_color(tile_layer, cell))
	# (2026-12-08) Đường mòn và cầu (lớp Blend, hàng tile theo tools/gen_world_art.gd) vẽ đè màu riêng.
	var blend := _terrain.get_node_or_null("Blend") as TileMapLayer
	var deco := _terrain.get_node_or_null("Decoration") as TileMapLayer
	if blend:
		for cell in blend.get_used_cells():
			var row := blend.get_cell_atlas_coords(cell).y
			var color := Color()
			match row:
				BLEND_ROW_TRAIL: color = TRAIL_COLOR
				BLEND_ROW_BRIDGE: color = BRIDGE_COLOR
				BLEND_ROW_TALL: color = _tile_color(blend, cell)
				BLEND_ROW_MEADOW:
					color = _tile_color(blend, cell)
					var flower := deco.get_cell_atlas_coords(cell) if deco else Vector2i(-1, -1)
					if flower.y == DECO_ROW and flower.x < FLOWER_COLORS.size():
						color = color.lerp(FLOWER_COLORS[flower.x], 0.6)
				_: continue
			var pixel: Vector2i = cell - _terrain.MAP_ORIGIN
			if pixel.x >= 0 and pixel.y >= 0 and pixel.x < cells.x and pixel.y < cells.y:
				image.set_pixelv(pixel, color)
	# (2026-11-24) Ô chưa mở (lớp Locked) để trong suốt: bản đồ M hiện ảnh lục địa dưới mây
	# như trước, không lộ địa hình chi tiết của vùng chưa mở.
	var locked := _terrain.get_node_or_null("Locked") as TileMapLayer
	if locked and not _world_open() and not _north_open():
		for cell in locked.get_used_cells():
			var pixel: Vector2i = cell - _terrain.MAP_ORIGIN
			if pixel.x >= 0 and pixel.y >= 0 and pixel.x < cells.x and pixel.y < cells.y:
				image.set_pixelv(pixel, Color(0, 0, 0, 0))
	return image

func _tile_color(tile_layer: TileMapLayer, cell: Vector2i) -> Color:
	var source_id := tile_layer.get_cell_source_id(cell)
	var coords := tile_layer.get_cell_atlas_coords(cell)
	var key := Vector3i(source_id, coords.x, coords.y)
	if _tile_colors.has(key):
		return _tile_colors[key]
	var color := Color(0, 0, 0, 0)
	var source := tile_layer.tile_set.get_source(source_id) as TileSetAtlasSource
	if source and source.texture:
		var region := source.get_tile_texture_region(coords)
		var tile_image := source.texture.get_image()
		if tile_image:
			if tile_image.is_compressed():
				tile_image.decompress()
			# Màu trung bình của cả ô (tile chi tiết, lấy một điểm dễ trúng hoa, đá).
			var sum := Color(0, 0, 0, 0)
			var count := 0
			for y in region.size.y:
				for x in region.size.x:
					var c := tile_image.get_pixelv(region.position + Vector2i(x, y))
					if c.a > 0.5:
						sum += c
						count += 1
			# Tile trong suốt (ô ngoài vùng chơi) giữ trong suốt.
			if count > 0:
				color = sum / count
				color.a = 1.0
	_tile_colors[key] = color
	return color

func _process(delta: float) -> void:
	if not _player or not _terrain:
		return
	if not get_tree().paused:
		_reveal_timer -= delta
		if _reveal_timer <= 0.0:
			_reveal_timer = REVEAL_INTERVAL
			reveal_around(_player.global_position)
			check_waypoints()
	# Trượt ảnh bản đồ để người chơi nằm giữa khung.
	# Ảnh là cả lục địa; góc trên trái của nó lệch REGION_OFFSET ô so với vùng chơi.
	_map_rect.position = world_to_minimap(-Vector2(_terrain.REGION_OFFSET * _terrain.TILE_SIZE))
	_player_dot.position = DISPLAY_SIZE * 0.5 - Vector2.ONE * PLAYER_DOT_SIZE * 0.5
	# Mặt nạ tròn đi theo khung, không theo ảnh đang trượt.
	(_map_rect.material as ShaderMaterial).set_shader_parameter("circle_center", DISPLAY_SIZE * 0.5 - _map_rect.position)
	_update_minimap_fog()
	_quest_marks.queue_redraw()

# (2026-12-25) Chỗ cần tới của nhiệm vụ đang theo dõi: chấm (đúng điểm) hoặc vòng tròn (vùng cần tìm).
# Ở ngoài tầm bản đồ nhỏ thì mũi tên ở mép chỉ hướng tới chỗ gần nhất.
const QUEST_MARK_COLOR := Color(1.0, 0.42, 0.3)
var _quest_marks: Control

func _draw_quest_marks() -> void:
	var center := DISPLAY_SIZE * 0.5
	var reach := DISPLAY_SIZE.x * 0.5 - 2.0
	var nearest := Vector2.ZERO
	var nearest_gap := INF
	for place in get_node("/root/QuestManager").get_tracked_places():
		var offset: Vector2 = world_to_minimap(place["position"]) - center
		var radius: float = place["radius"] / float(_terrain.TILE_SIZE) * MINIMAP_PIXELS_PER_CELL
		var gap := offset.length() - radius - reach
		if gap < nearest_gap:
			nearest_gap = gap
			nearest = offset
		if gap > 0.0:
			continue
		if radius <= 0.0:
			_quest_marks.draw_circle(center + offset, 4.0, Color(0, 0, 0, 0.9))
			_quest_marks.draw_circle(center + offset, 3.0, QUEST_MARK_COLOR)
			continue
		var ring := PackedVector2Array()
		for i in 49:
			ring.append(center + (offset + Vector2.from_angle(TAU * i / 48.0) * radius).limit_length(reach))
		_quest_marks.draw_polyline(ring, QUEST_MARK_COLOR, 1.5)
	if nearest_gap > 0.0 and nearest_gap < INF:
		var way := nearest.normalized()
		var side := way.orthogonal() * 5.0
		var tip := center + way * (reach + 3.0)
		_quest_marks.draw_colored_polygon(PackedVector2Array([tip + way * 2.0, tip - way * 10.0 + side * 1.4, tip - way * 10.0 - side * 1.4]), Color(0, 0, 0, 0.9))
		_quest_marks.draw_colored_polygon(PackedVector2Array([tip, tip - way * 8.0 + side, tip - way * 8.0 - side]), QUEST_MARK_COLOR)

func _add_quest_markers() -> void:
	for place in get_node("/root/QuestManager").get_tracked_places():
		var radius: float = maxf(5.0, place["radius"] / float(_terrain.TILE_SIZE) / _terrain.WORLD_CELLS.x * WORLD_MAP_SIZE.x)
		var marker := Control.new()
		marker.name = "QuestMark"
		marker.size = Vector2.ONE * radius * 2.0
		marker.position = world_to_world_map(place["position"]) - marker.size * 0.5
		marker.tooltip_text = place["text"]
		marker.mouse_filter = Control.MOUSE_FILTER_PASS
		var is_area: bool = place["radius"] > 0.0
		marker.draw.connect(func() -> void:
			marker.draw_circle(marker.size * 0.5, radius, Color(QUEST_MARK_COLOR, 0.2 if is_area else 1.0))
			marker.draw_arc(marker.size * 0.5, radius, 0.0, TAU, 48, QUEST_MARK_COLOR if is_area else Color(0, 0, 0, 0.9), 1.5))
		_world_labels.add_child(marker, true)

func _open_state() -> int:
	return int(_world_open()) + 2 * int(_north_open())

func _update_minimap_fog() -> void:
	if not _minimap_fog:
		return
	_sync_revealed()
	var world_state := get_node_or_null("/root/WorldState")
	var source: Variant = world_state.get_flag(REVEAL_FLAG, null) if world_state else null
	if not is_same(source, _minimap_fog_source) or _revealed.size() != _minimap_fog_count or _open_state() != _minimap_fog_open:
		_minimap_fog_source = source
		_minimap_fog_count = _revealed.size()
		_minimap_fog_open = _open_state()
		_minimap_fog.texture = ImageTexture.create_from_image(build_fog_image())
	var origin: Vector2 = Vector2((_terrain.PLAY_FRAME_ORIGIN + Vector2i(0, _chunk_top() * REVEAL_CHUNK)) * _terrain.TILE_SIZE)
	_minimap_fog.position = world_to_minimap(origin)
	_minimap_fog.size = Vector2(_chunk_columns(), _chunk_rows() - _chunk_top()) * REVEAL_CHUNK * MINIMAP_PIXELS_PER_CELL
	var mask := _minimap_fog.material as ShaderMaterial
	mask.set_shader_parameter("rect_size", _minimap_fog.size)
	mask.set_shader_parameter("circle_center", DISPLAY_SIZE * 0.5 - _minimap_fog.position)

# Đổi tọa độ thế giới sang tọa độ trong khung bản đồ nhỏ (người chơi ở giữa).
func world_to_minimap(world_position: Vector2) -> Vector2:
	var center := _player.global_position if _player else Vector2.ZERO
	return DISPLAY_SIZE * 0.5 + (world_position - center) / float(_terrain.TILE_SIZE) * MINIMAP_PIXELS_PER_CELL

const CIRCLE_MASK_SHADER := """
shader_type canvas_item;
// Chỉ vẽ phần ảnh nằm trong vòng tròn của khung bản đồ nhỏ.
uniform vec2 rect_size;
uniform vec2 circle_center;
uniform float radius;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (distance(UV * rect_size, circle_center) > radius) {
		c.a = 0.0;
	}
	COLOR = c;
}
"""

func _build_ui() -> void:
	# Khung tròn: nền tối, viền sáng (vẽ trong _draw_frame).
	var frame := Control.new()
	frame.name = "MinimapFrame"
	frame.position = DISPLAY_POSITION - Vector2(3, 3)
	frame.size = DISPLAY_SIZE + Vector2(6, 6)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.draw.connect(func() -> void:
		var c := frame.size * 0.5
		var r := DISPLAY_SIZE.x * 0.5
		frame.draw_circle(c, r + 2.0, Color(0.03, 0.04, 0.08, 0.9))
	)
	add_child(frame)
	var holder := Control.new()
	holder.position = Vector2(3, 3)
	holder.size = DISPLAY_SIZE
	holder.clip_contents = true
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(holder)
	var ring := Control.new()
	ring.name = "Ring"
	ring.size = frame.size
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.draw.connect(func() -> void:
		# Viền tối + đồng như khung pixel HUD (fantasy_frame.gd), không khử răng cưa.
		ring.draw_arc(ring.size * 0.5, DISPLAY_SIZE.x * 0.5 + 1.0, 0.0, TAU, 64, Color8(40, 22, 16), 4.0, false)
		ring.draw_arc(ring.size * 0.5, DISPLAY_SIZE.x * 0.5 + 1.0, 0.0, TAU, 64, Color8(122, 74, 42), 2.0, false)
	)
	_map_rect = TextureRect.new()
	var mask := ShaderMaterial.new()
	mask.shader = Shader.new()
	mask.shader.code = CIRCLE_MASK_SHADER
	mask.set_shader_parameter("radius", DISPLAY_SIZE.x * 0.5)
	_map_rect.material = mask
	if _terrain:
		_map_rect.size = Vector2(_terrain.MAP_CELLS) * MINIMAP_PIXELS_PER_CELL
	_map_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_map_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_map_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_map_rect)
	_minimap_fog = TextureRect.new()
	_minimap_fog.name = "MinimapFog"
	var fog_mask := ShaderMaterial.new()
	fog_mask.shader = mask.shader
	fog_mask.set_shader_parameter("radius", DISPLAY_SIZE.x * 0.5)
	_minimap_fog.material = fog_mask
	_minimap_fog.stretch_mode = TextureRect.STRETCH_SCALE
	_minimap_fog.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_minimap_fog.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_minimap_fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_minimap_fog)
	_player_dot = ColorRect.new()
	_player_dot.size = Vector2.ONE * PLAYER_DOT_SIZE
	_player_dot.color = Color(1.0, 0.95, 0.4)
	_player_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_player_dot)
	frame.add_child(ring)
	_quest_marks = Control.new()
	_quest_marks.name = "QuestMarks"
	_quest_marks.position = holder.position
	_quest_marks.size = DISPLAY_SIZE
	_quest_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quest_marks.draw.connect(_draw_quest_marks)
	frame.add_child(_quest_marks)
	mask.set_shader_parameter("rect_size", _map_rect.size)

# --- Bản đồ thế giới (phím M) ---

func is_world_map_open() -> bool:
	return _world_layer != null and _world_layer.visible

func _unhandled_input(event: InputEvent) -> void:
	# Ô nhập chữ nhận phím trước, nên gõ chữ M khi đặt tên không mở bản đồ.
	# Đang tạm dừng (menu, túi đồ, màn chữ) thì không mở.
	if not is_world_map_open() and _is_key(event, KEY_M) and not get_tree().paused:
		set_world_map_open(true)
		get_viewport().set_input_as_handled()

func _input(event: InputEvent) -> void:
	# Khi đang mở thì bản đồ nhận M/Esc trước menu tạm dừng.
	if not is_world_map_open():
		return
	var click := event as InputEventMouseButton
	if click and click.pressed and is_instance_valid(_teleport_button) and not _teleport_button.get_global_rect().has_point(click.position):
		_hide_teleport_button()
	if _is_key(event, KEY_M) or _is_key(event, KEY_ESCAPE):
		set_world_map_open(false)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey or event is InputEventJoypadButton:
		# (2026-11-17) Đang xem bản đồ thì không phím nào khác chạy (túi đồ, gacha, nhiệm vụ...).
		# Chuột vẫn đi qua để bấm nút dịch chuyển trên bản đồ; nền bản đồ chặn chuột phía sau.
		get_viewport().set_input_as_handled()

func _is_key(event: InputEvent, keycode: Key) -> bool:
	var key := event as InputEventKey
	return key != null and key.pressed and not key.echo and key.physical_keycode == keycode

func set_world_map_open(open: bool) -> void:
	if open == is_world_map_open():
		return
	if open:
		_paused_before_open = get_tree().paused
		_refresh_world_map()
		get_tree().paused = true
	else:
		get_tree().paused = _paused_before_open
	_world_layer.visible = open

# Tọa độ thế giới sang tọa độ trong khung bản đồ thế giới.
# Tọa độ thế giới sang tọa độ trên bản đồ M (cả lục địa, vùng đang chơi lệch REGION_OFFSET).
func world_to_world_map(world_position: Vector2) -> Vector2:
	var cell := world_position / float(_terrain.TILE_SIZE) + Vector2(_terrain.REGION_OFFSET)
	return cell / Vector2(_terrain.WORLD_CELLS) * WORLD_MAP_SIZE

# Khung vùng đang chơi trên bản đồ M.
func get_region_rect_on_world_map() -> Rect2:
	# (2026-11-24) Khung bản đồ giờ là cả lục địa; vùng chơi nằm trong khung PLAY_FRAME.
	var origin := Vector2(_terrain.PLAY_FRAME_ORIGIN * _terrain.TILE_SIZE)
	var top_left := world_to_world_map(origin)
	var bottom_right := world_to_world_map(origin + Vector2(_terrain.PLAY_FRAME_CELLS * _terrain.TILE_SIZE))
	return Rect2(top_left, bottom_right - top_left)

func _refresh_world_map() -> void:
	if not _terrain:
		return
	if _player:
		_world_dot.position = world_to_world_map(_player.global_position) - Vector2.ONE * WORLD_DOT_SIZE * 0.5
	for child in _world_labels.get_children():
		_world_labels.remove_child(child)
		child.queue_free()
	# Phần vùng chơi chưa đi tới phủ tối; thêm trước để chữ nằm trên.
	_add_reveal_fog()
	var zones := get_parent().get_node_or_null("Environment/Zones")
	if not zones:
		return
	var world_state := get_node_or_null("/root/WorldState")
	# Tên vùng lớn đặt ở chỗ Rừng Nguyệt Ảnh cũ.
	var forest_rect := Rect2(world_to_world_map(Vector2.ZERO), world_to_world_map(Vector2(2560, 1440)) - world_to_world_map(Vector2.ZERO))
	var region_label := Label.new()
	region_label.name = "RegionName"
	region_label.text = str(_terrain.REGION_NAME).to_upper()
	region_label.add_theme_font_size_override("font_size", 12)
	region_label.add_theme_color_override("font_color", Color(0.75, 0.95, 1.0))
	region_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	region_label.add_theme_constant_override("outline_size", 5)
	region_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	region_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	region_label.size = Vector2(forest_rect.size.x, 18)
	region_label.position = forest_rect.position - Vector2(0, 20)
	_world_labels.add_child(region_label)
	for zone in zones.get_children():
		if not "zone_title" in zone or zone.zone_title == "":
			continue
		var known: bool = world_state == null or zone.region_id == StringName() or world_state.is_region_discovered(zone.region_id)
		var label := Label.new()
		label.name = "Zone_" + zone.name
		label.text = zone.zone_title if known else "???"
		label.add_theme_font_size_override("font_size", 8)
		label.add_theme_color_override("font_color", zone.zone_color.lerp(Color.WHITE, 0.6) if known else Color(0.7, 0.7, 0.75))
		label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		label.add_theme_constant_override("outline_size", 4)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.size = Vector2(110, 12)
		var center: Vector2 = world_to_world_map(zone.position + zone.zone_size * 0.5)
		label.position = center - label.size * 0.5
		_world_labels.add_child(label)
	_add_quest_markers()
	_add_camp_marker()
	_add_waypoint_markers()
	_add_chest_markers()
	_add_puzzle_markers()

# --- Mở bản đồ theo chỗ đã đi ---

# (2026-11-24) Lưới chỗ đã đi tính theo khung cũ PLAY_FRAME (chứa cả vùng chơi), không theo
# khung bản đồ cả lục địa, để chỉ số trong save cũ vẫn đúng chỗ.
func _chunk_columns() -> int:
	return ceili(float(_terrain.PLAY_FRAME_CELLS.x) / REVEAL_CHUNK)

# (2026-12-25) Núi băng mở thì lưới kéo thêm lên tới mép trên bản đồ: hàng âm, nên chỉ số cũ trong save không đổi.
func _chunk_top() -> int:
	return -ceili(float(_terrain.PLAY_FRAME_ORIGIN.y - _terrain.MAP_ORIGIN.y) / REVEAL_CHUNK) if _north_open() else 0

func _chunk_rows() -> int:
	return ceili(float(_terrain.PLAY_FRAME_CELLS.y) / REVEAL_CHUNK)

func _chunk_of(world_position: Vector2) -> Vector2i:
	var cell: Vector2i = Vector2i((world_position / float(_terrain.TILE_SIZE)).floor()) - _terrain.PLAY_FRAME_ORIGIN
	return Vector2i(floori(float(cell.x) / REVEAL_CHUNK), floori(float(cell.y) / REVEAL_CHUNK))

func _chunk_center(chunk: Vector2i) -> Vector2:
	return (Vector2(chunk * REVEAL_CHUNK + _terrain.PLAY_FRAME_ORIGIN) + Vector2.ONE * REVEAL_CHUNK * 0.5) * float(_terrain.TILE_SIZE)

# Đồng bộ với WorldState (tải save thì mảng trong WorldState đổi, đọc lại).
func _sync_revealed() -> void:
	var world_state := get_node_or_null("/root/WorldState")
	var source: Variant = world_state.get_flag(REVEAL_FLAG, null) if world_state else null
	if is_same(source, _revealed_source):
		return
	_revealed_source = source
	_revealed.clear()
	if source is Array:
		for index in source:
			_revealed[int(index)] = true

func reveal_around(world_position: Vector2) -> void:
	_sync_revealed()
	var center := _chunk_of(world_position)
	var reach := ceili(REVEAL_RADIUS / float(REVEAL_CHUNK * _terrain.TILE_SIZE))
	var columns := _chunk_columns()
	var added := false
	for y in range(center.y - reach, center.y + reach + 1):
		for x in range(center.x - reach, center.x + reach + 1):
			if x < 0 or y < _chunk_top() or x >= columns or y >= _chunk_rows():
				continue
			var index := y * columns + x
			if _revealed.has(index) or _chunk_center(Vector2i(x, y)).distance_to(world_position) > REVEAL_RADIUS:
				continue
			_revealed[index] = true
			added = true
	if added:
		var world_state := get_node_or_null("/root/WorldState")
		if world_state:
			var saved: Array = _revealed.keys()
			world_state.set_flag(REVEAL_FLAG, saved)
			_revealed_source = world_state.get_flag(REVEAL_FLAG, null)

func is_revealed(world_position: Vector2) -> bool:
	_sync_revealed()
	var chunk := _chunk_of(world_position)
	return _revealed.has(chunk.y * _chunk_columns() + chunk.x)

# Ảnh che theo lưới chỗ đã đi: mỗi mảng một điểm ảnh, chưa đi thì tối.
func build_fog_image() -> Image:
	_sync_revealed()
	var columns := _chunk_columns()
	var rows := _chunk_rows()
	var top := _chunk_top()
	var fog := Image.create(columns, rows - top, false, Image.FORMAT_RGBA8)
	for y in range(top, rows):
		for x in columns:
			# Ngoài vùng chơi (phía bắc đường ranh, mép khung) ảnh lục địa đã có mây: không che thêm,
			# nếu không sẽ tối hai lần và lộ đường cắt ở mép khung.
			var outside: bool = not _north_open() and _terrain.play_distance(_chunk_center(Vector2i(x, y))) < -REVEAL_CHUNK * _terrain.TILE_SIZE
			var open := outside or _world_open() or _revealed.has(y * columns + x)
			fog.set_pixel(x, y - top, Color(UNREVEALED_COLOR, 0.0 if open else 0.9))
	return fog

func _add_reveal_fog() -> void:
	var columns := _chunk_columns()
	var rows := _chunk_rows()
	var fog := build_fog_image()
	var rect := TextureRect.new()
	rect.name = "RevealFog"
	rect.texture = ImageTexture.create_from_image(fog)
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var origin: Vector2 = Vector2((_terrain.PLAY_FRAME_ORIGIN + Vector2i(0, _chunk_top() * REVEAL_CHUNK)) * _terrain.TILE_SIZE)
	var end: Vector2 = origin + Vector2(columns, rows - _chunk_top()) * REVEAL_CHUNK * _terrain.TILE_SIZE
	rect.position = world_to_world_map(origin)
	rect.size = world_to_world_map(end) - rect.position
	_world_labels.add_child(rect)

# --- Dịch chuyển nhanh về Trại ---

func _add_camp_marker() -> void:
	var marker := Button.new()
	marker.name = "CampTeleport"
	marker.text = "◆"
	marker.flat = true
	marker.add_theme_font_size_override("font_size", 10)
	marker.add_theme_color_override("font_color", Color(0.4, 1.0, 0.9))
	marker.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 0.6))
	marker.size = Vector2(14, 14)
	marker.position = world_to_world_map(CAMP_TELEPORT_POSITION) - marker.size * 0.5
	marker.tooltip_text = "Trại"
	marker.pressed.connect(_ask_teleport.bind(marker, "Trại", CAMP_TELEPORT_POSITION))
	_world_labels.add_child(marker)

func _spawn_waypoint_stones() -> void:
	var stone_script := preload("res://scripts/waypoint_stone.gd")
	for waypoint in WAYPOINTS:
		var stone := Node2D.new()
		stone.set_script(stone_script)
		stone.name = "Waypoint_" + str(waypoint["id"])
		stone.position = waypoint["position"]
		stone.y_sort_enabled = true
		get_parent().add_child(stone)
		_waypoint_nodes[waypoint["id"]] = stone
	_sync_waypoint_stones()

func is_waypoint_found(waypoint_id: String) -> bool:
	var world_state := get_node_or_null("/root/WorldState")
	if not world_state:
		return false
	var found: Variant = world_state.get_flag(WAYPOINT_FLAG, [])
	return found is Array and (found as Array).has(waypoint_id)

func _sync_waypoint_stones() -> void:
	for waypoint_id in _waypoint_nodes:
		var stone: Node2D = _waypoint_nodes[waypoint_id]
		if is_instance_valid(stone):
			stone.set("found", is_waypoint_found(waypoint_id))

# Gọi đều đặn: người chơi tới gần cột đá chưa mở thì mở.
func check_waypoints() -> void:
	if not _player:
		return
	var world_state := get_node_or_null("/root/WorldState")
	if not world_state:
		return
	for waypoint in WAYPOINTS:
		var waypoint_id: String = waypoint["id"]
		if is_waypoint_found(waypoint_id) or _player.global_position.distance_to(waypoint["position"]) > WAYPOINT_FIND_RADIUS:
			continue
		var found: Array = (world_state.get_flag(WAYPOINT_FLAG, []) as Array).duplicate() if world_state.get_flag(WAYPOINT_FLAG, []) is Array else []
		found.append(waypoint_id)
		world_state.set_flag(WAYPOINT_FLAG, found)
		var notifications := get_node_or_null("/root/NotificationManager")
		if notifications:
			notifications.show_success("Mở điểm dịch chuyển: %s (M để dùng)." % waypoint["name"])
	_sync_waypoint_stones()

func _add_waypoint_markers() -> void:
	for waypoint in WAYPOINTS:
		if not is_waypoint_found(waypoint["id"]):
			continue
		var marker := Button.new()
		marker.name = "Waypoint_" + str(waypoint["id"])
		marker.text = "◆"
		marker.flat = true
		marker.add_theme_font_size_override("font_size", 10)
		marker.add_theme_color_override("font_color", Color(0.55, 0.8, 1.0))
		marker.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 0.6))
		marker.size = Vector2(14, 14)
		marker.position = world_to_world_map(waypoint["position"]) - marker.size * 0.5
		marker.tooltip_text = waypoint["name"]
		var target: Vector2 = waypoint["position"] + WAYPOINT_ARRIVE_OFFSET
		marker.pressed.connect(_ask_teleport.bind(marker, waypoint["name"], target))
		_world_labels.add_child(marker)

# (2026-12-20) Rương ẩn trên bản đồ M (giả định của Claude): chỉ đánh dấu rương đã thấy, để không lộ
# chỗ giấu; chưa mở màu vàng, đã mở màu xám. Dòng đếm "Rương ẩn: n/6" cạnh tiêu đề.
const CHEST_MARK_CLOSED := Color(1.0, 0.82, 0.3)
const CHEST_MARK_OPENED := Color(0.5, 0.5, 0.52)

func _add_chest_markers() -> void:
	var chests := get_tree().get_first_node_in_group("treasure_chests")
	if not chests:
		if _chest_count_label:
			_chest_count_label.visible = false
		return
	for data in chests.CHESTS:
		var chest_id: String = data["id"]
		if not bool(chests.call("is_seen", chest_id)):
			continue
		var opened := bool(chests.call("is_opened", chest_id))
		var marker := Panel.new()
		marker.name = "Chest_" + chest_id
		var box := StyleBoxFlat.new()
		box.bg_color = CHEST_MARK_OPENED if opened else CHEST_MARK_CLOSED
		box.border_color = Color(0, 0, 0, 0.9)
		box.set_border_width_all(1)
		marker.add_theme_stylebox_override("panel", box)
		marker.size = Vector2(6, 6)
		marker.mouse_filter = Control.MOUSE_FILTER_PASS
		marker.tooltip_text = "Rương ẩn (đã mở)" if opened else "Rương ẩn (chưa mở)"
		marker.set_meta("opened", opened)
		marker.position = world_to_world_map(chests.call("get_chest_position", chest_id)) - marker.size * 0.5
		_world_labels.add_child(marker)
	if _chest_count_label:
		_chest_count_label.visible = true
		_chest_count_label.text = "Rương ẩn: %d/%d" % [int(chests.call("opened_count")), chests.CHESTS.size()]

# (2026-12-20) Câu đố (switch_puzzle.gd, rock_puzzle.gd, nhóm "map_puzzles"): đánh dấu câu đã thấy,
# tròn xanh ngọc chưa giải, xám đã giải; dòng "Câu đố: n/tổng" cạnh dòng đếm rương.
const PUZZLE_MARK_OPEN := Color(0.45, 0.95, 1.0)
const PUZZLE_MARK_SOLVED := Color(0.5, 0.5, 0.52)

func _add_puzzle_markers() -> void:
	var puzzles := get_tree().get_nodes_in_group("map_puzzles")
	if puzzles.is_empty():
		if _puzzle_count_label:
			_puzzle_count_label.visible = false
		return
	var solved_count := 0
	for puzzle in puzzles:
		var solved := bool(puzzle.call("is_solved"))
		if solved:
			solved_count += 1
		if not bool(puzzle.call("is_seen")):
			continue
		var marker := Panel.new()
		marker.name = "Puzzle_" + str(puzzle.call("get_puzzle_id"))
		var box := StyleBoxFlat.new()
		box.bg_color = PUZZLE_MARK_SOLVED if solved else PUZZLE_MARK_OPEN
		box.border_color = Color(0, 0, 0, 0.9)
		box.set_border_width_all(1)
		box.set_corner_radius_all(4)
		marker.add_theme_stylebox_override("panel", box)
		marker.size = Vector2(7, 7)
		marker.mouse_filter = Control.MOUSE_FILTER_PASS
		marker.tooltip_text = "%s (%s)" % [str(puzzle.call("get_map_name")), "đã giải" if solved else "chưa giải"]
		marker.set_meta("solved", solved)
		marker.position = world_to_world_map(puzzle.call("get_map_position")) - marker.size * 0.5
		_world_labels.add_child(marker)
	if _puzzle_count_label:
		_puzzle_count_label.visible = true
		_puzzle_count_label.text = "Câu đố: %d/%d" % [solved_count, puzzles.size()]

# (2026-12-25) Bấm ◆ chỉ hiện nút "Dịch chuyển tới ..." cạnh nó, bấm nút mới đi; bấm chỗ khác thì nút ẩn (_input).
var _teleport_button: Button = null

func _ask_teleport(marker: Button, place_name: String, target: Vector2) -> void:
	_hide_teleport_button()
	_teleport_button = Button.new()
	_teleport_button.name = "TeleportConfirm"
	_teleport_button.text = "Dịch chuyển tới " + place_name
	_teleport_button.focus_mode = Control.FOCUS_NONE
	_teleport_button.add_theme_font_size_override("font_size", 9)
	_teleport_button.pressed.connect(teleport_to.bind(target))
	_world_labels.add_child(_teleport_button)
	_teleport_button.size = _teleport_button.get_combined_minimum_size()
	var at := marker.position + Vector2((marker.size.x - _teleport_button.size.x) * 0.5, marker.size.y + 2.0)
	_teleport_button.position = at.clamp(Vector2(2, 2), WORLD_MAP_SIZE - _teleport_button.size - Vector2(2, 2))

func _hide_teleport_button() -> void:
	if is_instance_valid(_teleport_button):
		_teleport_button.queue_free()
	_teleport_button = null

func teleport_to_camp() -> bool:
	return teleport_to(CAMP_TELEPORT_POSITION)

func teleport_to(target: Vector2) -> bool:
	if not _player or bool(_player.get("is_dead")) or _paused_before_open:
		return false
	var tower := get_tree().get_first_node_in_group("challenge_tower")
	if tower and tower.is_running():
		get_node("/root/NotificationManager").show_warning("Đang trong Tháp Thử Thách, bấm Bỏ cuộc để ra.")
		return false
	var night := get_parent().get_node_or_null("FirstNight")
	if night and (bool(night.call("is_night_active")) or bool(night.call("is_practicing"))):
		var notifications := get_node_or_null("/root/NotificationManager")
		if notifications:
			notifications.show_warning("Chưa dịch chuyển được trong đêm đầu.")
		return false
	_player.global_position = target
	_player.reset_physics_interpolation()
	var camera := _player.get_node_or_null("Camera2D") as Camera2D
	if camera:
		camera.reset_smoothing()
	set_world_map_open(false)
	return true

func _build_world_map() -> void:
	_world_layer = CanvasLayer.new()
	_world_layer.name = "WorldMap"
	# (2026-11-17) Trên HUD, thông báo (120) và nền kín để không thấy giao diện chơi phía sau.
	_world_layer.layer = 125
	_world_layer.visible = false
	add_child(_world_layer)
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.02, 0.03, 0.06, 1.0)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_world_layer.add_child(backdrop)
	var title := Label.new()
	title.text = "BẢN ĐỒ THẾ GIỚI"
	title.position = Vector2(WORLD_MAP_POSITION.x, 7)
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", Color(0.45, 0.95, 0.85))
	_world_layer.add_child(title)
	var close_button := Button.new()
	close_button.text = "✕"
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.add_theme_font_size_override("font_size", 8)
	close_button.size = Vector2(20, 18)
	close_button.position = Vector2(WORLD_MAP_POSITION.x + WORLD_MAP_SIZE.x + 3, 5) # ngoài khung bản đồ
	close_button.pressed.connect(set_world_map_open.bind(false))
	_world_layer.add_child(close_button)
	_chest_count_label = Label.new()
	_chest_count_label.name = "ChestCount"
	_chest_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_chest_count_label.size = Vector2(160, 16)
	_chest_count_label.position = Vector2(WORLD_MAP_POSITION.x + (WORLD_MAP_SIZE.x - _chest_count_label.size.x) * 0.5, 9)
	_chest_count_label.add_theme_font_size_override("font_size", 10)
	_chest_count_label.add_theme_color_override("font_color", CHEST_MARK_CLOSED)
	_world_layer.add_child(_chest_count_label)
	_puzzle_count_label = Label.new()
	_puzzle_count_label.name = "PuzzleCount"
	_puzzle_count_label.size = Vector2(120, 16)
	_puzzle_count_label.position = Vector2(_chest_count_label.position.x + _chest_count_label.size.x, 9)
	_puzzle_count_label.add_theme_font_size_override("font_size", 10)
	_puzzle_count_label.add_theme_color_override("font_color", PUZZLE_MARK_OPEN)
	_world_layer.add_child(_puzzle_count_label)
	var frame := Panel.new()
	frame.position = WORLD_MAP_POSITION - Vector2(2, 2)
	frame.size = WORLD_MAP_SIZE + Vector2(4, 4)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 1)
	style.border_color = Color(0.45, 0.95, 0.85, 0.7)
	style.set_border_width_all(2)
	frame.add_theme_stylebox_override("panel", style)
	_world_layer.add_child(frame)
	var holder := Control.new()
	holder.position = WORLD_MAP_POSITION
	holder.size = WORLD_MAP_SIZE
	holder.clip_contents = true
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world_layer.add_child(holder)
	_world_rect = TextureRect.new()
	_world_rect.size = WORLD_MAP_SIZE
	_world_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_world_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_world_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_world_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_world_rect)
	_world_labels = Control.new()
	_world_labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_world_labels)
	_world_dot = ColorRect.new()
	_world_dot.size = Vector2.ONE * WORLD_DOT_SIZE
	_world_dot.color = Color(1.0, 0.95, 0.4)
	_world_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_world_dot)
