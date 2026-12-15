extends SceneTree

# Sinh hình bản đồ bằng code (không cần họa sĩ), chạy từ thư mục dự án:
#   1) Godot --headless --path . -s tools/gen_world_art.gd -- images
#      Vẽ bộ tile pixel 16x16 (assets/tiles/terrain_tiles.png) và ảnh lục địa
#      (assets/maps/continent.png, 2 điểm ảnh mỗi ô).
#   2) Godot --headless --path . --import       (để Godot nhập ảnh mới)
#   3) Godot --headless --path . -s tools/gen_world_art.gd -- paint
#      Dựng lại tileset (assets/tiles/terrain_tileset.tres) và tô lại
#      scenes/world_map.tscn từ loại nền đang có: giữ nguyên ô nào là cỏ, đất,
#      nước, vách đá... (nên va chạm và các khu không đổi), chỉ thay hình, thêm
#      đường mòn, viền cỏ, bờ nước, hoa đá, cây.
# Muốn đổi bố cục thì sửa loại nền trong editor rồi chạy lại bước 3.
# Bố cục ảnh tile (16 cột):
#   hàng 0-10  nền theo enum Ground, cột 0-7 là biến thể
#   hàng 11    nước, cột = mặt nạ cạnh giáp đất (B=1, Đ=2, N=4, T=8)
#   hàng 12    vách đá, cột = mặt nạ cạnh hở
#   hàng 13    viền cỏ phủ lên nền khác, cột = mặt nạ cạnh giáp cỏ
#   hàng 14    đường mòn, cột = mặt nạ cạnh nối đường mòn
#   hàng 15    vật trang trí nhỏ
#   hàng 16-17 cây 2x2 ô: cột 0 sồi, 2 thông, 4 cây trăng, 6 cây khô
#   hàng 18-20 mảng cỏ cao / đất trống / đồng hoa, cột = mặt nạ nối mảng
#   hàng 21-23 cây to 3x3 ô: cột 0 sồi, 3 sồi sẫm, 6 cây thu, 9 cây hoa hồng, 12 cây trăng
#   hàng 24-25 vật thể: 0 tảng đá 2x2, 2 bụi hoa 2x2, 4 gốc cây, 5 khúc gỗ 2x1,
#              10 cụm đá mỏ 2x2, 12 cụm quặng sắt 2x2, 14 cụm quặng vàng 2x2,
#              7 dương xỉ, 8 đá rêu, 9 cụm nấm
#   hàng 26    gò đất cao (chặn đường), cột = mặt nạ cạnh hở
#   hàng 27    cầu gỗ: cột 0 lối đông-tây, cột 1 lối bắc-nam
#   hàng 28    nước ngọt bờ cỏ rậm, cột = mặt nạ cạnh giáp đất
#   hàng 29    viền rừng (cỏ rậm) phủ lên nền khác, cột = mặt nạ cạnh giáp rừng
# Có ảnh gốc AI ở assets/tiles/source/ thì tools/ai_art.gd đè hình AI lên cây
# (hàng 16, 21: cột 0, 3, 12 là ba biến thể cây tán xanh bạc), vật thể, quặng,
# cột đá, tinh thể, cầu; nền, nước, vách vẫn vẽ bằng code.
# Mọi hình đều là tile trong tileset: sửa ảnh terrain_tiles.png bằng tay hay
# thay ảnh khác cùng bố cục thì bản đồ tự đổi theo.

const T := 16
const COLS := 16
const ROWS := 41
const TILE_PNG := "res://assets/tiles/terrain_tiles.png"
const TILESET_PATH := "res://assets/tiles/terrain_tileset.tres"
const MAP_SCENE := "res://scenes/world_map.tscn"
const CONTINENT_PNG := "res://assets/maps/continent.png"

enum G { GRASS, FOREST, DIRT, STONE, RUST, GOLD, MUD, SAND, RUIN, WATER, CLIFF, VOID, SNOW }
# (2026-11-24) Nền tuyết (núi phía bắc) ở hàng 30, cột 0-7 là biến thể; các nền khác
# nằm ở hàng đúng số loại nền.
const ROW_SNOW := 30
func _ground_row(t: int) -> int:
	return ROW_SNOW if t == G.SNOW else t
const ROW_WATER := 11
const ROW_CLIFF := 12
const ROW_FRINGE := 13
const ROW_TRAIL := 14
const ROW_DECO := 15
const ROW_TREE := 16
enum D { FLOWER_MOON, FLOWER_RED, FLOWER_YELLOW, FLOWER_PURPLE, PEBBLE, ROCK, MUSHROOM, REEDS, PILLAR, CRYSTAL, ORE, LILY, BUSH, TUFT, CHIP, LEAVES }
enum TREE { OAK = 0, PINE = 2, MOON = 4, DEAD = 6 }
const ROW_TALL := 18
const ROW_BARE := 19
const ROW_MEADOW := 20
const ROW_BIGTREE := 21
const ROW_PROPS := 24
const ROW_HIGHLAND := 26
const ROW_BRIDGE := 27
# (2026-11-19) Nước ngọt (sông, hồ): bờ cỏ rậm, không có viền cát và bọt như biển.
const ROW_BANK := 28
# (2026-11-19) Viền chuyển tiếp màu rừng (cỏ rậm), dùng khi ô bên cạnh là rừng.
const ROW_FRINGE_FOREST := 29
# (2026-11-19) Ô lẻ ở hàng 25 (cột 4-9 trống): cột mốc gỗ cuối đường, vỏ sò nhặt được.
const SIGNPOST_TILE := Vector2i(4, 25)
const SHELL_TILE := Vector2i(5, 25)
# (2026-11-21) Sỏi rải trên bãi cát (trang trí, không nhặt được).
const GRAVEL_TILE := Vector2i(6, 25)
# (2026-11-24) Hàng 31-33: cây dừa 2x3 (cột 0, trang trí trên bãi cát), cụm quặng Tinh ngân
# 2x2 (cột 2, núi tuyết), bụi Trường sinh thảo 1x1 (cột 4, núi tuyết). Bụi hoa cho Mật hoa
# dùng hình bụi hoa 2x2 cũ (hàng 24 cột 2).
const PALM_TILE := Vector2i(0, 31)
const SILVER_TILE := Vector2i(2, 31)
const SNOW_HERB_TILE := Vector2i(4, 31)
# Bụi hoa hái ra Mật hoa 2x2 (cột 5, hàng 31-32).
const NECTAR_TILE := Vector2i(5, 31)
# (2026-11-24, sửa) Sườn vách giữa các tầng (dày 2 ô): hàng 34 ô ngoài (giáp tầng thấp), hàng 35
# ô trong; cột = mặt nạ hướng xuống thấp (B=1, Đ=2, N=4, T=8). Ô vẽ trong suốt ở phần mặt trên
# để nền tầng cao (đất đồi, đá, tuyết) lộ ra; mặt đá dựng thấy rõ khi tầng thấp ở phía nam.
# (2026-12-08) Mỗi tầng một bộ (viền cỏ / đá vụn / tuyết): đồi hàng 34-35, đá 37-38, tuyết 39-40,
# xem SLOPE_ROWS.
# (2026-12-07) Bóng vách đổ xuống ô đất dưới mặt vách phía nam (cột 0), đặt ở lớp Decoration.
const ROW_CLIFF_SHADOW := 36
# Cánh đồng hoa cuối đường mòn "chỗ xuất phát" (cột mốc (40, 22)), 12x8 ô, đường dừng ở mép đông.
# (2026-12-08) Nới từ 12x8 (28, 18) ra 17x13, mép đông chạm đường mòn.
const FLOWER_FIELD := Rect2i(25, 15, 17, 13)
# (2026-12-08) Phần đồng hoa vẽ thêm về phía đông (ô), vượt qua đường mòn. Đường mòn vẫn tránh
# FLOWER_FIELD gốc nên không đổi lối đi. Dải đồng hoa dọc đường Trại lên đã bỏ theo yêu cầu.
const FLOWER_FIELD_EAST := 7
# Số bụi Mật hoa (điểm thu thập) trong cánh đồng; các điểm thu thập khác không đặt trong cánh đồng.
const NECTAR_COUNT := 7
# (2026-12-08) Cầu không nối đường mòn (một ô bất kỳ của cầu), chủ dự án bỏ: cầu phía đông hồ
# cạnh Tàn Tích, đường tới Tàn Tích là đủ.
const NO_TRAIL_BRIDGES: Array[Vector2i] = [Vector2i(221, 45)]
# Đường mòn dẫn vào rừng không có địa danh: cuối đường đặt cột mốc.
const SIGNPOST_ENDS: Array[Vector2i] = [Vector2i(40, 70), Vector2i(85, 80), Vector2i(40, 22)]
# (2026-11-24) Cầu đã bỏ (ô theo metadata "bridges"): cầu đông nam Trại.
const REMOVED_BRIDGES: Array[Rect2i] = [Rect2i(73, 51, 3, 4)]
# Nền mà đường mòn nối liền sang (không chừa viền cỏ ở chỗ giáp).
const TRAIL_JOIN_GROUNDS := [G.DIRT, G.STONE, G.RUST, G.GOLD, G.RUIN]
enum BIG { OAK = 0, DARK = 3, AUTUMN = 6, BLOSSOM = 9, MOON = 12 }
enum P { BOULDER = 0, BUSH2 = 2, STUMP = 4, LOG = 5, FERN = 7, MOSSROCK = 8, SHROOMS = 9, ORE_STONE = 10, ORE_IRON = 12, ORE_GOLD = 14 }
const BIG_SHADES := {
	BIG.OAK: [Color(0.11, 0.24, 0.12), Color(0.18, 0.38, 0.17), Color(0.27, 0.52, 0.22), Color(0.38, 0.65, 0.28), Color(0.55, 0.78, 0.38)],
	BIG.DARK: [Color(0.07, 0.20, 0.16), Color(0.12, 0.32, 0.25), Color(0.18, 0.44, 0.32), Color(0.27, 0.56, 0.40), Color(0.40, 0.68, 0.50)],
	BIG.AUTUMN: [Color(0.35, 0.15, 0.06), Color(0.58, 0.28, 0.10), Color(0.78, 0.45, 0.15), Color(0.90, 0.62, 0.22), Color(0.98, 0.80, 0.40)],
	BIG.BLOSSOM: [Color(0.45, 0.20, 0.32), Color(0.72, 0.40, 0.55), Color(0.88, 0.58, 0.72), Color(0.96, 0.75, 0.85), Color(1.0, 0.90, 0.95)],
	BIG.MOON: [Color(0.12, 0.22, 0.32), Color(0.25, 0.42, 0.52), Color(0.40, 0.62, 0.70), Color(0.62, 0.82, 0.86), Color(0.85, 0.96, 0.98)],
}

const AI_ART := preload("res://tools/ai_art.gd")
var _img: Image
# Có ảnh gốc AI thì rừng dùng nhiều biến thể cây tán xanh bạc.
var _ai_art: bool = AI_ART.new().has_sources()
# Gốc khung bản đồ (ô) khi tô: MAP_ORIGIN của world_terrain.gd (âm, vì bản đồ nối ra lục địa).
var _o := Vector2i.ZERO
const OLD_FOREST_CELLS := Vector2i(160, 90)
const TERRAIN_SCRIPT := "res://scripts/world_terrain.gd"
const PLAY_MASK_PNG := "res://assets/maps/play_mask.png"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if "images" in args:
		_make_tiles()
		_make_continent()
		print("Đã vẽ ảnh tile và ảnh lục địa.")
	elif "layout" in args:
		await _layout()
	elif "expand" in args:
		_expand()
	elif "paint" in args:
		await _paint()
	else:
		printerr("Cần tham số: -- images hoặc -- paint")
	quit()

# ---------------------------------------------------------------- tiện ích

func _h(x: int, y: int, s: int) -> float:
	var n: int = x * 374761393 + y * 668265263 + s * 1274126177
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0xFFFF) / 65535.0

func _px(ox: int, oy: int, x: int, y: int, c: Color) -> void:
	if x < 0 or y < 0 or x >= T or y >= T:
		return
	if c.a >= 1.0:
		_img.set_pixel(ox + x, oy + y, c)
	else:
		_img.set_pixel(ox + x, oy + y, _img.get_pixel(ox + x, oy + y).blend(c))

func _pick(colors: Array, r: float) -> Color:
	return colors[mini(int(r * colors.size()), colors.size() - 1)]

# (2026-12-07) Nền sạch hơn: màu chính chiếm ~80%, đốm sáng/tối theo cụm 2x2 điểm ảnh thay vì
# rắc từng điểm (trước đây hạt nhiễu dày làm chìm đường viền vách tầng).
func _fill_noise(ox: int, oy: int, colors: Array, s: int, weights: Array = []) -> void:
	if not weights.is_empty() and colors.size() == 3:
		weights = [0.8, 0.1, 0.1]
	for y in T:
		for x in T:
			var r := _h((ox + x) >> 1, (oy + y) >> 1, s)
			var c: Color = colors[0]
			if weights.is_empty():
				c = _pick(colors, r)
			else:
				var acc := 0.0
				for i in weights.size():
					acc += weights[i]
					if r <= acc:
						c = colors[i]
						break
			_img.set_pixel(ox + x, oy + y, c)

func _cell(col: int, row: int) -> Vector2i:
	return Vector2i(col * T, row * T)

# ---------------------------------------------------------------- tile nền

const GRASS_C := [Color(0.35, 0.57, 0.27), Color(0.32, 0.53, 0.25), Color(0.39, 0.62, 0.29)]
const GRASS_DARK := Color(0.26, 0.45, 0.21)
const GRASS_LIGHT := Color(0.49, 0.71, 0.34)
const FOREST_C := [Color(0.24, 0.40, 0.22), Color(0.21, 0.36, 0.20), Color(0.27, 0.44, 0.24)]
const DIRT_C := [Color(0.55, 0.41, 0.27), Color(0.51, 0.37, 0.25), Color(0.59, 0.45, 0.30)]
const STONE_C := [Color(0.50, 0.50, 0.53), Color(0.46, 0.46, 0.49), Color(0.54, 0.54, 0.57)]
const RUST_C := [Color(0.50, 0.34, 0.26), Color(0.46, 0.31, 0.24), Color(0.54, 0.37, 0.28)]
const GOLD_C := [Color(0.58, 0.51, 0.37), Color(0.54, 0.47, 0.34), Color(0.62, 0.55, 0.40)]
const MUD_C := [Color(0.34, 0.31, 0.21), Color(0.31, 0.28, 0.19), Color(0.37, 0.34, 0.23)]
const SAND_C := [Color(0.86, 0.77, 0.53), Color(0.83, 0.73, 0.50), Color(0.89, 0.80, 0.57)]
const RUIN_C := [Color(0.60, 0.58, 0.63), Color(0.56, 0.54, 0.59), Color(0.64, 0.62, 0.66)]
const WATER_C := [Color(0.20, 0.47, 0.62), Color(0.18, 0.44, 0.59), Color(0.22, 0.50, 0.65)]
const ROCK_C := [Color(0.47, 0.44, 0.41), Color(0.43, 0.40, 0.38), Color(0.51, 0.48, 0.45)]

func _make_tiles() -> void:
	_img = Image.create(COLS * T, ROWS * T, false, Image.FORMAT_RGBA8)
	_img.fill(Color(0, 0, 0, 0))
	for v in 8:
		_grass(_cell(v, G.GRASS), v)
		_forest(_cell(v, G.FOREST), v)
		_dirt(_cell(v, G.DIRT), v)
		_stone(_cell(v, G.STONE), v, STONE_C, Color(0.66, 0.66, 0.70), Color(0.34, 0.34, 0.38), Color(0, 0, 0, 0))
		_stone(_cell(v, G.RUST), v, RUST_C, Color(0.68, 0.45, 0.30), Color(0.33, 0.22, 0.17), Color(0.85, 0.48, 0.22))
		_stone(_cell(v, G.GOLD), v, GOLD_C, Color(0.75, 0.68, 0.52), Color(0.40, 0.35, 0.25), Color(1.0, 0.86, 0.32))
		_mud(_cell(v, G.MUD), v)
		_sand(_cell(v, G.SAND), v)
		_snow(_cell(v, ROW_SNOW), v)
		_ruin(_cell(v, G.RUIN), v)
		_water(_cell(v, G.WATER), 0, v)
		_cliff(_cell(v, G.CLIFF), 0, v)
	for mask in 16:
		_water(_cell(mask, ROW_WATER), mask, mask)
		_cliff(_cell(mask, ROW_CLIFF), mask, mask)
		_fringe(_cell(mask, ROW_FRINGE), mask)
		_trail(_cell(mask, ROW_TRAIL), mask)
		_water(_cell(mask, ROW_BANK), mask, mask, true)
		_fringe(_cell(mask, ROW_FRINGE_FOREST), mask, FOREST_C, Color(0.17, 0.30, 0.16))
		for tier in [1, 2, 3]:
			_slope(_cell(mask, SLOPE_ROWS[tier][0]), mask, true, tier)
			_slope(_cell(mask, SLOPE_ROWS[tier][1]), mask, false, tier)
	_cliff_shadow(_cell(0, ROW_CLIFF_SHADOW))
	_signpost(_cell(SIGNPOST_TILE.x, SIGNPOST_TILE.y))
	_shell(_cell(SHELL_TILE.x, SHELL_TILE.y))
	_gravel(_cell(GRAVEL_TILE.x, GRAVEL_TILE.y))
	_decorations()
	_tree_oak(_cell(TREE.OAK, ROW_TREE), [Color(0.17, 0.33, 0.17), Color(0.25, 0.46, 0.22), Color(0.36, 0.60, 0.28), Color(0.50, 0.73, 0.36)])
	_tree_pine(_cell(TREE.PINE, ROW_TREE))
	_tree_oak(_cell(TREE.MOON, ROW_TREE), [Color(0.20, 0.33, 0.42), Color(0.36, 0.55, 0.62), Color(0.56, 0.78, 0.82), Color(0.82, 0.95, 0.96)])
	_tree_dead(_cell(TREE.DEAD, ROW_TREE))
	for mask in 16:
		_patch(_cell(mask, ROW_TALL), mask, ROW_TALL)
		_patch(_cell(mask, ROW_BARE), mask, ROW_BARE)
		_patch(_cell(mask, ROW_MEADOW), mask, ROW_MEADOW)
		_highland(_cell(mask, ROW_HIGHLAND), mask)
	for kind in BIG_SHADES:
		_big_tree(_cell(kind, ROW_BIGTREE), BIG_SHADES[kind], 50 + kind)
	_props()
	_palm(_cell(PALM_TILE.x, PALM_TILE.y))
	_ore_cluster(_cell(SILVER_TILE.x, SILVER_TILE.y), [Color(0.36, 0.40, 0.50), Color(0.44, 0.48, 0.58), Color(0.52, 0.56, 0.66)], [Color(0.55, 0.70, 0.88), Color(0.80, 0.90, 1.0), Color(1.0, 1.0, 1.0)], 44)
	_snow_herb(_cell(SNOW_HERB_TILE.x, SNOW_HERB_TILE.y))
	_nectar_bush(_cell(NECTAR_TILE.x, NECTAR_TILE.y))
	_bridge(_cell(0, ROW_BRIDGE), true)
	_bridge(_cell(1, ROW_BRIDGE), false)
	# Hình do công cụ AI vẽ (assets/tiles/source/) đè lên cây, vật thể, quặng, cầu.
	var ai = AI_ART.new()
	if ai.has_sources():
		ai.apply_tiles(_img)
		ai.make_sprites()
	_save(_img, TILE_PNG)

func _save(image: Image, path: String) -> void:
	var abs_path := ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(abs_path.get_base_dir())
	image.save_png(abs_path)

func _grass(o: Vector2i, v: int) -> void:
	_fill_noise(o.x, o.y, GRASS_C, 11 + v, [0.55, 0.3, 0.15])
	var count := 7 + v
	for i in count:
		var x := int(_h(i, v, 21) * 16)
		var y := int(_h(i, v, 22) * 15)
		_px(o.x, o.y, x, y + 1, GRASS_DARK)
		_px(o.x, o.y, x, y, GRASS_LIGHT if _h(i, v, 23) > 0.5 else GRASS_DARK)
	if v >= 6:
		# Cỏ ba lá nhỏ.
		var cx := 4 + int(_h(v, 1, 24) * 8)
		var cy := 4 + int(_h(v, 2, 24) * 8)
		for d in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0)]:
			_px(o.x, o.y, cx + d.x, cy + d.y, Color(0.45, 0.68, 0.32))
		_px(o.x, o.y, cx, cy + 1, GRASS_DARK)

func _forest(o: Vector2i, v: int) -> void:
	_fill_noise(o.x, o.y, FOREST_C, 31 + v, [0.5, 0.3, 0.2])
	for i in 1 + v / 2:
		var x := int(_h(i, v, 32) * 16)
		var y := int(_h(i, v, 33) * 16)
		var leaf := [Color(0.42, 0.32, 0.18), Color(0.50, 0.38, 0.20), Color(0.30, 0.48, 0.25), Color(0.18, 0.30, 0.17)]
		_px(o.x, o.y, x, y, _pick(leaf, _h(i, v, 34)))
		if _h(i, v, 35) > 0.6:
			_px(o.x, o.y, x + 1, y, _pick(leaf, _h(i, v, 36)))

func _dirt(o: Vector2i, v: int) -> void:
	_fill_noise(o.x, o.y, DIRT_C, 41 + v, [0.5, 0.3, 0.2])
	for i in v % 3:
		_pebble(o, int(2 + _h(i, v, 42) * 12), int(2 + _h(i, v, 43) * 12), Color(0.62, 0.55, 0.47), Color(0.40, 0.31, 0.22))
	if v >= 5:
		var x := int(3 + _h(v, 0, 44) * 9)
		var y := int(3 + _h(v, 1, 44) * 9)
		for k in 4:
			_px(o.x, o.y, x + k, y + (k % 2), Color(0.40, 0.29, 0.19))

func _pebble(o: Vector2i, x: int, y: int, light: Color, dark: Color) -> void:
	_px(o.x, o.y, x, y, light)
	_px(o.x, o.y, x + 1, y, light.darkened(0.12))
	_px(o.x, o.y, x, y + 1, dark.lightened(0.15))
	_px(o.x, o.y, x + 1, y + 1, dark)

func _stone(o: Vector2i, v: int, base: Array, light: Color, dark: Color, speck: Color) -> void:
	_fill_noise(o.x, o.y, base, 51 + v * 7 + int(light.r * 100), [0.5, 0.3, 0.2])
	# Vài tảng đá: viền sáng góc trên trái, tối góc dưới phải (2026-12-07: thưa hơn, nửa số biến thể trơn).
	for i in (v % 2) + (1 if v >= 6 else 0):
		var cx := 3 + int(_h(i, v, 52 + int(light.g * 50)) * 10)
		var cy := 3 + int(_h(i, v, 53 + int(light.g * 50)) * 10)
		var r := 2 + int(_h(i, v, 54) * 2)
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				if x * x + y * y > r * r:
					continue
				var c: Color = base[2]
				if x + y <= -r + 1:
					c = light
				elif x + y >= r - 1:
					c = dark
				_px(o.x, o.y, cx + x, cy + y, c)
	if speck.a > 0.0:
		for i in 2 + v % 3:
			var x := int(_h(i, v, 55) * 15)
			var y := int(_h(i, v, 56) * 15)
			_px(o.x, o.y, x, y, speck)
			if v % 2 == 0:
				_px(o.x, o.y, x + 1, y, speck.lightened(0.3))

func _mud(o: Vector2i, v: int) -> void:
	_fill_noise(o.x, o.y, MUD_C, 61 + v, [0.5, 0.3, 0.2])
	if v % 2 == 0:
		var cx := 4 + int(_h(v, 0, 62) * 7)
		var cy := 4 + int(_h(v, 1, 62) * 7)
		for y in range(-2, 3):
			for x in range(-3, 4):
				if (x * x) / 9.0 + (y * y) / 4.0 <= 1.0:
					_px(o.x, o.y, cx + x, cy + y, Color(0.22, 0.25, 0.22))
		_px(o.x, o.y, cx - 1, cy - 1, Color(0.45, 0.52, 0.50))
		_px(o.x, o.y, cx, cy - 1, Color(0.38, 0.44, 0.42))
	for i in 3:
		_px(o.x, o.y, int(_h(i, v, 63) * 16), int(_h(i, v, 64) * 16), Color(0.29, 0.36, 0.20))

func _sand(o: Vector2i, v: int) -> void:
	_fill_noise(o.x, o.y, SAND_C, 71 + v, [0.5, 0.3, 0.2])
	# Gợn cát chạy ngang, nối liền giữa các ô.
	for row in [3, 8, 13]:
		for x in T:
			var y: int = row + int(round(sin((x + v * 3) * 0.55) * 1.2))
			_px(o.x, o.y, x, y, Color(0.92, 0.84, 0.62))
			_px(o.x, o.y, x, y + 1, Color(0.76, 0.66, 0.44))
	if v >= 6:
		_pebble(o, 6, 6, Color(0.75, 0.70, 0.62), Color(0.55, 0.48, 0.38))

# Tuyết: trắng ngả xanh, vệt gió sẫm nhẹ, vài chấm đá lộ.
const SNOW_C := [Color(0.90, 0.93, 0.97), Color(0.86, 0.90, 0.95), Color(0.94, 0.96, 0.99)]
func _snow(o: Vector2i, v: int) -> void:
	_fill_noise(o.x, o.y, SNOW_C, 91 + v, [0.5, 0.3, 0.2])
	for i in 3:
		var y := 2 + int(_h(v, i, 92) * 12)
		var x0 := int(_h(v, i, 93) * 8)
		for x in range(x0, mini(x0 + 6, T)):
			_px(o.x, o.y, x, y, Color(0.78, 0.83, 0.90))
	if v >= 6:
		_pebble(o, 7, 9, Color(0.62, 0.62, 0.66), Color(0.40, 0.40, 0.44))

func _ruin(o: Vector2i, v: int) -> void:
	var mortar := Color(0.47, 0.45, 0.50)
	for by in 2:
		for bx in 2:
			var shade := _h(bx + v * 2, by, 81) * 0.08 - 0.04
			for y in 8:
				for x in 8:
					var c: Color = _pick(RUIN_C, _h(o.x + bx * 8 + x, o.y + by * 8 + y, 82))
					c = c.lightened(shade) if shade > 0 else c.darkened(-shade)
					if x == 0 or y == 0:
						c = mortar
					elif x == 1 or y == 1:
						c = c.lightened(0.08)
					_px(o.x, o.y, bx * 8 + x, by * 8 + y, c)
	if v >= 4:
		# Vết nứt.
		var x := 3 + int(_h(v, 0, 83) * 9)
		var y := 2 + int(_h(v, 1, 83) * 4)
		for k in 6:
			_px(o.x, o.y, x + int(_h(k, v, 84) * 2), y + k, mortar)
	if v >= 6:
		for i in 5:
			_px(o.x, o.y, int(_h(i, v, 85) * 16), int(_h(i, v, 86) * 16), Color(0.36, 0.52, 0.30))

func _water(o: Vector2i, mask: int, v: int, bank := false) -> void:
	_fill_noise(o.x, o.y, WATER_C, 91 + v % 4, [0.6, 0.25, 0.15])
	for i in 2:
		var x := int(_h(i, v, 92) * 12)
		var y := 2 + int(_h(i, v, 93) * 12)
		for k in 3:
			_px(o.x, o.y, x + k, y, Color(0.42, 0.68, 0.80))
		_px(o.x, o.y, x + 1, y + 1, Color(0.16, 0.40, 0.55))
	# Biển: mép cát ướt rồi bọt trắng ở cạnh giáp đất.
	# Nước ngọt (bank): mép cỏ rậm sẫm, nước sát bờ tối hơn, không bọt.
	for y in T:
		for x in T:
			var d := 99
			if mask & 1: d = mini(d, y)
			if mask & 2: d = mini(d, T - 1 - x)
			if mask & 4: d = mini(d, T - 1 - y)
			if mask & 8: d = mini(d, x)
			var j := int(_h(o.x + x, o.y + y, 94) * 2)
			if bank:
				if d <= j:
					_px(o.x, o.y, x, y, _pick(FOREST_C, _h(o.x + x, o.y + y, 95)))
				elif d <= 1 + j:
					_px(o.x, o.y, x, y, Color(0.15, 0.33, 0.30))
				elif d <= 3 + j:
					_px(o.x, o.y, x, y, Color(0.17, 0.40, 0.52))
				continue
			if d <= 1 + j - 1:
				_px(o.x, o.y, x, y, Color(0.72, 0.65, 0.46))
			elif d <= 2 + j:
				_px(o.x, o.y, x, y, Color(0.86, 0.93, 0.95))
			elif d <= 4 + j:
				_px(o.x, o.y, x, y, Color(0.30, 0.58, 0.70))

func _cliff(o: Vector2i, mask: int, v: int) -> void:
	_fill_noise(o.x, o.y, ROCK_C, 101 + v % 4, [0.5, 0.3, 0.2])
	for i in 3:
		var x := int(_h(i, v, 102) * 14)
		var y := int(_h(i, v, 103) * 10)
		_px(o.x, o.y, x, y, Color(0.60, 0.57, 0.53))
		_px(o.x, o.y, x + 1, y + 1, Color(0.33, 0.30, 0.28))
	if mask & 4:
		# Mặt vách dựng đứng phía nam: sọc dọc tối, chân vách đổ bóng.
		for y in range(9, T):
			for x in T:
				var c := Color(0.34, 0.31, 0.29) if (x + int(_h(x, v, 104) * 3)) % 4 != 0 else Color(0.27, 0.25, 0.23)
				if y == 9:
					c = Color(0.58, 0.55, 0.50)
				if y >= T - 2:
					c = Color(0.20, 0.19, 0.18)
				_px(o.x, o.y, x, y, c)
	if mask & 1:
		# Mép trên có cỏ phủ.
		for x in T:
			var depth := 1 + int(_h(o.x + x, o.y, 105) * 2)
			for y in depth:
				_px(o.x, o.y, x, y, GRASS_C[0] if y < depth - 1 else GRASS_DARK)
	if mask & 8:
		for y in T:
			_px(o.x, o.y, 0, y, Color(0.25, 0.23, 0.22))
	if mask & 2:
		for y in T:
			_px(o.x, o.y, T - 1, y, Color(0.25, 0.23, 0.22))

# (2026-12-07, vẽ lại) Sườn vách tầng. mask: hướng có đất thấp hơn; outer: ô giáp tầng thấp.
# Tầng thấp ở phía nam: mặt vách dựng cao gần 2 ô (ô trong từ điểm ảnh 2, ô ngoài cả ô), màu
# đá nâu tách khỏi nền, sống đá dọc, mép trên có gờ sáng, tối dần xuống chân, chân vách viền
# tối; bóng đổ xuống ô đất bên dưới là ô riêng ROW_CLIFF_SHADOW. Phía đông/tây: dải mặt đá
# hẹp 5 điểm ảnh sát chỗ rơi; phía bắc: gờ 5 điểm ảnh. Phần còn lại trong suốt để nền tầng cao lộ ra.
# (2026-12-08) Vẽ lại kiểu vách đất (chủ dự án chốt, tham khảo phong cách game RPG top-down):
# mép trên có viền phủ chồm xuống mặt vách (cỏ ở đồi, đá vụn ở tầng đá, tuyết ở tầng tuyết),
# mép viền lởm chởm theo cột; mặt vách nâu đất / xám nâu chia vỉa ngang, lác đác hòn đá nhỏ,
# tối dần xuống chân. Đồi (tầng 1) là gờ thấp 1 ô (chỉ ô ngoài, vách dày 1 ô); tầng đá, tuyết
# cao ~2 ô (ô trong + ô ngoài). Cạnh đông/tây: dải mặt vách 4 điểm ảnh + viền; cạnh bắc: gờ mỏng.
# Hàng ô theo tầng của vách: SLOPE_ROWS[tầng] = [ô ngoài, ô trong].
const SLOPE_ROWS := [[34, 35], [34, 35], [37, 38], [39, 40]]
const SLOPE_FACES := [
	[],
	[Color(0.56, 0.40, 0.25), Color(0.49, 0.34, 0.21), Color(0.62, 0.46, 0.30)],
	[Color(0.52, 0.45, 0.38), Color(0.45, 0.39, 0.33), Color(0.58, 0.51, 0.44)],
	[Color(0.52, 0.47, 0.44), Color(0.45, 0.41, 0.39), Color(0.59, 0.54, 0.51)],
]
const SLOPE_LIPS := [
	[],
	[Color(0.37, 0.60, 0.28), Color(0.33, 0.55, 0.26), Color(0.45, 0.68, 0.32)],
	[Color(0.58, 0.58, 0.61), Color(0.52, 0.52, 0.55), Color(0.66, 0.66, 0.69)],
	[Color(0.90, 0.93, 0.97), Color(0.84, 0.88, 0.94), Color(0.97, 0.98, 1.0)],
]
const SLOPE_DROP := Color(0.16, 0.12, 0.10)

# Màu mặt vách tại (x, fy) (fy: điểm ảnh tính từ mép trên mặt vách): vỉa ngang cao 4 điểm ảnh,
# ranh vỉa lượn sóng theo chu kỳ đúng 1 ô (liền mạch giữa các ô, không lộ đường nối dọc); điểm
# ảnh trên của vỉa sáng, ranh vỉa tối đứt quãng; vài hòn đá 2x2.
func _face_px(face: Array, x: int, fy: int, depth: float, s: int) -> Color:
	var shift := int(round(sin(x * TAU / T) * 0.7 + 0.7))
	var band := (fy + shift) / 4
	var k := (fy + shift) % 4
	var c: Color = _pick(face, _h(band, 0, s + 1))
	if k == 0:
		c = c.lightened(0.10)
	elif k == 3 and _h(x / 3, band, s + 2) < 0.6:
		c = c.darkened(0.25)
	if _h(x >> 1, fy >> 1, s + 3) < 0.07:
		c = face[2].lightened(0.18) if (x + fy) % 2 == 0 else face[1].darkened(0.1)
	return c.darkened(depth * 0.35)

# Màu viền phủ tại (x, y) với chiều dày hang: điểm ảnh cuối viền tối (bóng mép), còn lại theo palette.
func _lip_px(lip: Array, x: int, y: int, hang: int, s: int) -> Color:
	if y == hang - 1:
		return lip[1].darkened(0.3)
	var c: Color = _pick(lip, _h(x, y, s))
	return c.lightened(0.12) if y == 0 else c

func _slope(o: Vector2i, mask: int, outer: bool, tier: int) -> void:
	var face: Array = SLOPE_FACES[tier]
	var lip: Array = SLOPE_LIPS[tier]
	var tall := tier >= 2
	for y in T:
		for x in T:
			var c := Color(0, 0, 0, 0)
			# Viền phủ lởm chởm theo cột: dày 3-5 điểm ảnh.
			var hang := 3 + int(_h(x, mask, 440 + tier) * 3)
			if mask & 4:
				# Mặt vách phía nam.
				if tall and not outer:
					# Ô trong tầng cao: chừa 1 điểm ảnh nền ở trên, rồi viền, rồi mặt vách.
					if y >= 1 and y < 1 + hang:
						c = _lip_px(lip, x, y - 1, hang, 441)
					elif y >= 1 + hang:
						c = _face_px(face, x, y - 1 - hang, (y - 1 - hang) / float(2 * T), 430)
				elif outer:
					if not tall and y < hang:
						c = _lip_px(lip, x, y, hang, 441)
					elif y >= T - 1:
						c = SLOPE_DROP
					else:
						var fy := y - hang if not tall else y + T - 4
						c = _face_px(face, x, fy, fy / float(2 * T if tall else T), 430)
			if outer and c.a == 0.0:
				# Cạnh đông/tây: dải mặt vách 4 điểm ảnh sát chỗ rơi, viền phủ 2-3 điểm ảnh bên trong.
				# Cạnh bắc: gờ 2 điểm ảnh, viền phủ lên trên.
				var side := 99
				if mask & 2: side = mini(side, T - 1 - x)
				if mask & 8: side = mini(side, x)
				var north := y if mask & 1 else 99
				var side_hang := 2 + int(_h(y, mask, 442 + tier) * 2)
				if side == 0 or north == 0:
					c = SLOPE_DROP
				elif side <= 4:
					c = _face_px(face, y, side + 2, 0.15 + (4 - side) * 0.06, 431)
				elif side <= 4 + side_hang:
					c = _lip_px(lip, y, side - 5, side_hang, 443)
				elif north <= 2:
					c = _face_px(face, x, north + 4, 0.3, 432)
				elif north <= 2 + hang:
					c = _lip_px(lip, x, north - 3, hang, 444)
			if outer and mask & 4 and (mask & 2 and x == T - 1 or mask & 8 and x == 0):
				c = SLOPE_DROP
			if c.a > 0.0:
				_px(o.x, o.y, x, y, c)

# Bóng vách đổ xuống ô đất ngay dưới mặt vách phía nam: đậm sát chân vách, nhạt dần trong 7
# điểm ảnh (bán trong suốt, phủ lên nền).
func _cliff_shadow(o: Vector2i) -> void:
	for y in 7:
		for x in T:
			_img.set_pixel(o.x + x, o.y + y, Color(0.05, 0.04, 0.08, 0.5 * (1.0 - y / 7.0)))

# Viền cỏ phủ lên nền khác; palette rừng (cỏ rậm) khi ô bên cạnh là rừng.
func _fringe(o: Vector2i, mask: int, palette: Array = GRASS_C, dark: Color = GRASS_DARK) -> void:
	if mask == 0:
		return
	for y in T:
		for x in T:
			var depth := 99
			if mask & 1: depth = mini(depth, y)
			if mask & 2: depth = mini(depth, T - 1 - x)
			if mask & 4: depth = mini(depth, T - 1 - y)
			if mask & 8: depth = mini(depth, x)
			var reach := 2 + int(_h(o.x + x, o.y + y, 111) * 3)
			if depth < reach:
				_px(o.x, o.y, x, y, _pick(palette, _h(x, y, 112 + mask)))
			elif depth == reach and _h(x, y, 113) > 0.5:
				_px(o.x, o.y, x, y, dark)

func _trail_inside(mask: int, x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= T or y >= T:
		return false
	var mid_x := x >= 2 and x <= 13
	var mid_y := y >= 2 and y <= 13
	if mid_x and mid_y: return true
	if mask & 1 and mid_x and y < 2: return true
	if mask & 4 and mid_x and y > 13: return true
	if mask & 8 and mid_y and x < 2: return true
	if mask & 2 and mid_y and x > 13: return true
	# (2026-11-17) Góc lấp khi hai cạnh kề đều nối, để chỗ đường mòn rộng không lộ chấm cỏ ở góc ô.
	var top := y < 2 and mask & 1
	var bottom := y > 13 and mask & 4
	var left := x < 2 and mask & 8
	var right := x > 13 and mask & 2
	if (top or bottom) and (left or right): return true
	return false

func _trail(o: Vector2i, mask: int) -> void:
	# (2026-11-19) Cùng màu nền đất (DIRT_C) để đường nối vào bãi đất, đầu cầu không lệch màu.
	var path_c := DIRT_C
	for y in T:
		for x in T:
			if not _trail_inside(mask, x, y):
				continue
			# Mép đường (giáp cỏ, không phải chỗ nối sang ô bên) lởm chởm nhẹ.
			var border := false
			for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var n: Vector2i = Vector2i(x, y) + d
				var leaves_tile := n.x < 0 or n.y < 0 or n.x >= T or n.y >= T
				if not leaves_tile and not _trail_inside(mask, n.x, n.y):
					border = true
			if border and _h(o.x + x, o.y + y, 121) > 0.6:
				continue
			_px(o.x, o.y, x, y, _pick(path_c, _h(o.x + x, o.y + y, 122)))
	for i in 3:
		var x := 4 + int(_h(i, mask, 123) * 8)
		var y := 4 + int(_h(i, mask, 124) * 8)
		_px(o.x, o.y, x, y, Color(0.48, 0.38, 0.27))

# Cột mốc gỗ cuối đường mòn: cọc đứng, tấm biển chỉ hướng.
func _signpost(o: Vector2i) -> void:
	var wood := Color(0.50, 0.34, 0.20)
	var wood_dark := Color(0.30, 0.20, 0.12)
	var wood_light := Color(0.66, 0.48, 0.30)
	for y in range(5, 15):
		_px(o.x, o.y, 7, y, wood)
		_px(o.x, o.y, 8, y, wood_dark)
	for x in range(3, 13):
		for y in range(3, 7):
			_px(o.x, o.y, x, y, wood_light if y == 3 else wood)
		_px(o.x, o.y, x, 7, wood_dark)
	_px(o.x, o.y, 13, 4, wood)
	_px(o.x, o.y, 13, 5, wood)
	_px(o.x, o.y, 14, 4, wood_dark)
	for x in [5, 8, 10]:
		_px(o.x, o.y, x, 5, wood_dark)
	for x in range(5, 11):
		_px(o.x, o.y, x, 15, Color(0, 0, 0, 0.25))

# Sỏi trên bãi cát: vài viên nhỏ xám nâu, mặt trên sáng, chân sẫm.
func _gravel(o: Vector2i) -> void:
	var stones := [[2, 9, 3], [6, 11, 3], [10, 8, 2], [11, 12, 3], [6, 5, 2], [12, 4, 1], [2, 4, 1]]
	var tones := [Color(0.56, 0.54, 0.52), Color(0.46, 0.44, 0.43), Color(0.64, 0.61, 0.57)]
	for i in stones.size():
		var st: Array = stones[i]
		var base: Color = tones[i % tones.size()]
		for dx in st[2]:
			_px(o.x, o.y, st[0] + dx, st[1], base.lightened(0.25))
			_px(o.x, o.y, st[0] + dx, st[1] + 1, base)
			_px(o.x, o.y, st[0] + dx, st[1] + 2, Color(0.30, 0.27, 0.24))
		_px(o.x, o.y, st[0] - 1, st[1] + 1, Color(0.30, 0.27, 0.24))
		_px(o.x, o.y, st[0] + st[2], st[1] + 1, Color(0.30, 0.27, 0.24))

# Vỏ sò trên bãi cát (vật nhặt được): hình quạt có gân, chân sẫm.
func _shell(o: Vector2i) -> void:
	var light := Color(0.98, 0.88, 0.80)
	var mid := Color(0.93, 0.72, 0.62)
	var dark := Color(0.68, 0.46, 0.40)
	var center := Vector2(8, 11)
	for y in range(4, 13):
		for x in range(2, 14):
			var d := Vector2(x, y) - center
			if d.y > 0.5 or d.length() > 6.5:
				continue
			var rib := int(round(atan2(d.x, -d.y) / 0.45)) % 2 == 0
			_px(o.x, o.y, x, y, dark if d.length() > 5.6 else (light if rib else mid))
	for x in range(6, 11):
		_px(o.x, o.y, x, 12, dark)
	_px(o.x, o.y, 7, 13, dark)
	_px(o.x, o.y, 8, 13, dark)
	for x in range(4, 13):
		_px(o.x, o.y, x, 14, Color(0, 0, 0, 0.2))

func _decorations() -> void:
	var r := ROW_DECO
	_flower(_cell(D.FLOWER_MOON, r), Color(0.86, 0.93, 1.0), Color(1.0, 0.95, 0.6))
	_flower(_cell(D.FLOWER_RED, r), Color(0.90, 0.30, 0.30), Color(1.0, 0.85, 0.4))
	_flower(_cell(D.FLOWER_YELLOW, r), Color(1.0, 0.85, 0.30), Color(0.85, 0.55, 0.2))
	_flower(_cell(D.FLOWER_PURPLE, r), Color(0.68, 0.48, 0.90), Color(1.0, 0.92, 0.6))
	var o := _cell(D.PEBBLE, r)
	_pebble(o, 5, 9, Color(0.70, 0.68, 0.66), Color(0.42, 0.40, 0.38))
	_pebble(o, 9, 6, Color(0.66, 0.64, 0.62), Color(0.40, 0.38, 0.36))
	o = _cell(D.ROCK, r)
	_blob(o, 8, 9, 5, 4, Color(0.55, 0.53, 0.52), Color(0.72, 0.70, 0.68), Color(0.34, 0.33, 0.33))
	o = _cell(D.MUSHROOM, r)
	for p in [Vector2i(5, 9), Vector2i(10, 11)]:
		_px(o.x, o.y, p.x, p.y + 1, Color(0.92, 0.88, 0.80))
		_px(o.x, o.y, p.x, p.y + 2, Color(0.80, 0.75, 0.68))
		for dx in range(-2, 3):
			_px(o.x, o.y, p.x + dx, p.y, Color(0.80, 0.22, 0.20))
		for dx in range(-1, 2):
			_px(o.x, o.y, p.x + dx, p.y - 1, Color(0.88, 0.30, 0.26))
		_px(o.x, o.y, p.x - 1, p.y, Color(1, 1, 1))
	o = _cell(D.REEDS, r)
	for k in 4:
		var x := 4 + k * 3
		for y in range(5 + k % 2, 15):
			_px(o.x, o.y, x, y, Color(0.42, 0.55, 0.28) if y > 8 else Color(0.50, 0.62, 0.32))
		if k % 2 == 0:
			_px(o.x, o.y, x, 4, Color(0.45, 0.30, 0.18))
			_px(o.x, o.y, x, 5, Color(0.45, 0.30, 0.18))
	o = _cell(D.PILLAR, r)
	for y in range(4, 14):
		for x in range(5, 11):
			var c := Color(0.68, 0.66, 0.70) if x < 7 else Color(0.55, 0.53, 0.58)
			if x == 10: c = Color(0.40, 0.38, 0.43)
			_px(o.x, o.y, x, y, c)
	for x in range(4, 12):
		_px(o.x, o.y, x, 14, Color(0.36, 0.34, 0.38))
	_px(o.x, o.y, 6, 4, Color(0, 0, 0, 0))
	_px(o.x, o.y, 9, 5, Color(0.40, 0.38, 0.43))
	o = _cell(D.CRYSTAL, r)
	for y in range(5, 13):
		var w := 2 if y < 8 else 1
		for x in range(8 - w, 8 + w):
			_px(o.x, o.y, x, y, Color(1.0, 0.85, 0.30) if x < 8 else Color(0.85, 0.62, 0.18))
	_px(o.x, o.y, 7, 6, Color(1, 1, 0.9))
	o = _cell(D.ORE, r)
	_blob(o, 8, 9, 4, 3, Color(0.50, 0.40, 0.36), Color(0.66, 0.56, 0.50), Color(0.32, 0.26, 0.24))
	_px(o.x, o.y, 7, 8, Color(0.88, 0.50, 0.22))
	_px(o.x, o.y, 9, 10, Color(0.88, 0.50, 0.22))
	o = _cell(D.LILY, r)
	_blob(o, 8, 8, 4, 3, Color(0.30, 0.58, 0.30), Color(0.42, 0.70, 0.36), Color(0.20, 0.42, 0.22))
	_px(o.x, o.y, 9, 8, WATER_C[0])
	_px(o.x, o.y, 10, 8, WATER_C[0])
	_px(o.x, o.y, 6, 7, Color(1.0, 0.70, 0.80))
	_px(o.x, o.y, 7, 7, Color(1.0, 0.85, 0.90))
	o = _cell(D.BUSH, r)
	_blob(o, 8, 9, 6, 5, Color(0.22, 0.42, 0.20), Color(0.36, 0.58, 0.28), Color(0.14, 0.28, 0.14))
	_px(o.x, o.y, 6, 7, Color(0.85, 0.30, 0.35))
	_px(o.x, o.y, 10, 9, Color(0.85, 0.30, 0.35))
	o = _cell(D.TUFT, r)
	for k in 5:
		var x := 5 + k * 2
		var hgt := 4 + int(_h(k, 0, 131) * 4)
		for y in range(14 - hgt, 14):
			_px(o.x, o.y, x + (1 if y < 14 - hgt + 2 and k % 2 == 0 else 0), y, GRASS_DARK if y > 11 else GRASS_LIGHT)
	o = _cell(D.CHIP, r)
	for y in range(8, 12):
		for x in range(4, 12 - (y - 8)):
			_px(o.x, o.y, x, y, Color(0.62, 0.60, 0.65) if y < 10 else Color(0.48, 0.46, 0.52))
	o = _cell(D.LEAVES, r)
	for i in 7:
		var lc := [Color(0.80, 0.48, 0.20), Color(0.70, 0.35, 0.18), Color(0.85, 0.65, 0.25)]
		_px(o.x, o.y, 3 + int(_h(i, 0, 132) * 10), 3 + int(_h(i, 1, 132) * 10), _pick(lc, _h(i, 2, 132)))

func _flower(o: Vector2i, petal: Color, center: Color) -> void:
	for p in [Vector2i(5, 6), Vector2i(10, 10), Vector2i(4, 12)]:
		_px(o.x, o.y, p.x, p.y + 1, GRASS_DARK)
		_px(o.x, o.y, p.x, p.y + 2, GRASS_DARK)
		for d in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]:
			_px(o.x, o.y, p.x + d.x, p.y + d.y, petal)
		_px(o.x, o.y, p.x, p.y, center)

func _blob(o: Vector2i, cx: int, cy: int, rx: int, ry: int, mid: Color, light: Color, dark: Color) -> void:
	for y in range(-ry, ry + 1):
		for x in range(-rx, rx + 1):
			var e := float(x * x) / float(rx * rx) + float(y * y) / float(ry * ry)
			if e > 1.0:
				continue
			var c := mid
			if e > 0.75:
				c = dark
			elif x + y < -max(rx, ry) * 0.4:
				c = light
			_px(o.x, o.y, cx + x, cy + y, c)

# ---------------------------------------------------------------- cây 32x32

func _big_px(o: Vector2i, x: int, y: int, c: Color) -> void:
	if x < 0 or y < 0 or x >= 32 or y >= 32:
		return
	var dst := _img.get_pixel(o.x + x, o.y + y)
	_img.set_pixel(o.x + x, o.y + y, c if c.a >= 1.0 else dst.blend(c))

func _shadow(o: Vector2i) -> void:
	for y in range(26, 32):
		for x in range(4, 28):
			var e := pow((x - 16) / 12.0, 2) + pow((y - 29) / 3.0, 2)
			if e <= 1.0:
				_big_px(o, x, y, Color(0, 0, 0, 0.28))

func _trunk(o: Vector2i, top: int) -> void:
	for y in range(top, 30):
		for x in range(14, 18):
			var c := Color(0.42, 0.29, 0.18) if x < 16 else Color(0.32, 0.21, 0.13)
			if x == 14: c = Color(0.50, 0.36, 0.23)
			_big_px(o, x, y, c)
	_big_px(o, 13, 29, Color(0.32, 0.21, 0.13))
	_big_px(o, 18, 29, Color(0.32, 0.21, 0.13))

# shades: viền tối, tối, giữa, sáng
func _tree_oak(o: Vector2i, shades: Array) -> void:
	_shadow(o)
	_trunk(o, 18)
	var blobs := [Vector3(16, 12, 10), Vector3(10, 15, 6), Vector3(22, 15, 6), Vector3(16, 7, 6)]
	for y in 32:
		for x in 32:
			var inside := false
			var edge := false
			for b in blobs:
				var d := Vector2(x - b.x, y - b.y).length()
				if d <= b.z:
					inside = true
				elif d <= b.z + 1.0:
					edge = true
			if inside:
				# Ánh sáng từ trên trái.
				var lit := ((16 - x) + (12 - y)) / 22.0 + (_h(x, y, 141) - 0.5) * 0.35
				var c: Color = shades[1]
				if lit > 0.35:
					c = shades[3]
				elif lit > -0.1:
					c = shades[2]
				if y > 18 and lit < 0.1:
					c = shades[0].lerp(shades[1], 0.5)
				_big_px(o, x, y, c)
			elif edge:
				_big_px(o, x, y, shades[0])

func _tree_pine(o: Vector2i) -> void:
	_shadow(o)
	_trunk(o, 24)
	var dark := Color(0.12, 0.27, 0.18)
	var mid := Color(0.18, 0.38, 0.24)
	var light := Color(0.30, 0.52, 0.32)
	for layer in 3:
		var top := 1 + layer * 7
		var bottom := top + 11
		for y in range(top, bottom):
			var half := int((y - top) * 0.9) + 1 + layer
			for x in range(16 - half, 16 + half + 1):
				var c := mid
				if x == 16 - half or x == 16 + half or y == bottom - 1:
					c = dark
				elif x < 16 - half / 3:
					c = light
				_big_px(o, x, y, c)

func _tree_dead(o: Vector2i) -> void:
	_shadow(o)
	_trunk(o, 10)
	var bark := Color(0.38, 0.32, 0.27)
	var branches := [[Vector2(16, 14), Vector2(8, 6)], [Vector2(16, 12), Vector2(24, 4)], [Vector2(12, 10), Vector2(10, 3)], [Vector2(16, 18), Vector2(25, 13)], [Vector2(20, 8), Vector2(23, 2)]]
	for br in branches:
		var a: Vector2 = br[0]
		var b: Vector2 = br[1]
		for k in 12:
			var p := a.lerp(b, k / 11.0)
			_big_px(o, int(p.x), int(p.y), bark)
			if k < 6:
				_big_px(o, int(p.x) + 1, int(p.y), bark.darkened(0.2))

# ---------------------------------------------------------------- lục địa

const CONT_SIZE := Vector2i(640, 360)
# Rừng Nguyệt Ảnh trong lục địa (điểm ảnh của continent.png): ô (80, 70) x2.
const REGION_PX := Rect2i(160, 140, 320, 180)

func _make_continent() -> void:
	var f := _continent_fields()
	var shape: PackedFloat32Array = f["shape"]
	var height: PackedFloat32Array = f["height"]
	var moist: PackedFloat32Array = f["moist"]
	var still: PackedByteArray = f["water"]
	var w := CONT_SIZE.x
	var hgt := CONT_SIZE.y
	var image := Image.create(w, hgt, false, Image.FORMAT_RGBA8)
	for y in hgt:
		for x in w:
			var i := y * w + x
			var c := _land_color(shape[i], height[i], moist[i], still[i] == 1)
			# Đổ bóng địa hình (ánh sáng từ tây bắc) cho cảm giác nổi.
			if still[i] == 0:
				var j := clampi(y - 1, 0, hgt - 1) * w + clampi(x - 1, 0, w - 1)
				var shade := clampf((height[j] - height[i]) * 10.0, -0.35, 0.35)
				c = c.lightened(shade) if shade > 0 else c.darkened(-shade)
			image.set_pixel(x, y, c)
	for river in f["rivers"]:
		_draw_river(image, Array(river))
	_save(image, CONTINENT_PNG)

# Màu ảnh lục địa theo cùng quy luật dải với bản đồ ô (_band_type).
func _land_color(e: float, h: float, m: float, water: bool) -> Color:
	if water:
		return Color(0.12, 0.33, 0.45) if e < 0.30 else Color(0.18, 0.46, 0.55)
	match _band_type(e, h, m):
		G.SAND: return Color(0.82, 0.75, 0.53)
		G.SNOW: return Color(0.92, 0.94, 0.97)
		G.STONE: return Color(0.56, 0.54, 0.54)
		G.DIRT: return Color(0.55, 0.44, 0.31)
		G.FOREST: return Color(0.20, 0.38, 0.22) if h > BAND_PINE else Color(0.24, 0.42, 0.22)
	return Color(0.48, 0.62, 0.34)

# Loại nền theo dải: cát ven biển, rồi theo độ cao từ sống núi ra, dưới cùng là rừng/cỏ theo độ ẩm.
func _band_type(e: float, h: float, m: float) -> int:
	if e < 0.385:
		# (2026-11-24, sửa) Núi sát biển: bờ đá/sỏi thay cho bãi cát (giữ dải rừng thông, đá).
		return G.STONE if h > BAND_PINE else G.SAND
	if h > BAND_SNOW:
		return G.SNOW
	if h > BAND_ROCK:
		return G.STONE
	# (2026-12-07) Dải đồi giữ cỏ/rừng như tầng thấp; độ cao thể hiện bằng vách, không đổi nền.
	if h > BAND_PINE or m > MOIST_FOREST:
		return G.FOREST
	return G.GRASS

# Hình lục địa (mỗi điểm ảnh của continent.png): chỉ dùng để lấy bờ biển và hồ
# (< 0.355 là nước); độ cao đất liền tính lại theo dãy núi ở _continent_fields.
func _continent_elevation() -> PackedFloat32Array:
	var noise := FastNoiseLite.new()
	noise.seed = 20261113
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_octaves = 5
	noise.frequency = 0.0055
	var warp := FastNoiseLite.new()
	warp.seed = 5
	warp.frequency = 0.01
	warp.fractal_octaves = 3
	var w := CONT_SIZE.x
	var hgt := CONT_SIZE.y
	var elev := PackedFloat32Array()
	elev.resize(w * hgt)
	var region_center := Vector2(REGION_PX.get_center())
	for y in hgt:
		for x in w:
			var nx := float(x) / w
			var ny := float(y) / hgt
			var e := noise.get_noise_2d(x, y) * 0.5 + 0.5
			# Biển bao quanh: hạ dần ra mép.
			var dx := absf(nx - 0.5) * 2.0
			var dy := absf(ny - 0.52) * 2.0
			var edge := maxf(dx * 0.95, dy) + (warp.get_noise_2d(x, y)) * 0.28
			e = e * 0.85 + 0.25 - pow(edge, 3.2) * 0.75
			# Dãy núi tuyết phía bắc và núi phía đông.
			var ridge := 1.0 - absf(warp.get_noise_2d(x * 2.3, y * 2.3))
			e += 0.32 * clampf((0.30 - ny) / 0.22, 0.0, 1.0) * (0.6 + ridge * 0.6)
			e += 0.22 * clampf((nx - 0.78) / 0.12, 0.0, 1.0) * clampf((0.85 - ny) / 0.4, 0.0, 1.0)
			# Rừng Nguyệt Ảnh là đất thấp, bằng phẳng.
			var rd := maxf(absf(x - region_center.x) / (REGION_PX.size.x * 0.5 + 24), absf(y - region_center.y) / (REGION_PX.size.y * 0.5 + 24))
			if rd < 1.0:
				var lowland := 0.48 + (e - 0.5) * 0.25
				e = lerpf(lowland, e, smoothstep(0.55, 1.0, rd))
			elev[y * w + x] = e
	_carve_lake(elev, w, Vector2(95, 250), Vector2(55, 40))
	_carve_lake(elev, w, Vector2(560, 225), Vector2(30, 22))
	_carve_lake(elev, w, Vector2(330, 95), Vector2(26, 14))
	return elev

# ---------------------------------------------------------------- địa hình theo dãy núi
# (2026-11-24) Chủ dự án thấy địa hình cũ (ngưỡng trên nhiễu) phân bố bừa. Quy luật mới:
# - Hình lục địa (bờ biển, hồ) giữ theo _continent_elevation (e < 0.355 là nước).
# - Độ cao đất liền theo khoảng cách tới sống núi vẽ sẵn (RIDGES, điểm ảnh lục địa, đỉnh
#   cao dần/thấp dần theo điểm), cộng dốc nhẹ từ bờ biển vào trong, nhiễu nhỏ.
# - Dải từ sống núi ra biển luôn theo thứ tự: tuyết > đá > đồi đất > rừng thông > rừng/cỏ
#   (theo độ ẩm) > cát ven biển (BAND_*).
# - Độ ẩm theo khoảng cách tới nước (biển, hồ, sông): rừng dày gần nước, cỏ ở chỗ khô.
# - Sông (RIVERS) vẽ sẵn: nguồn ở chân sống núi, theo thung lũng xuống biển hoặc hồ, rộng
#   dần về hạ lưu. Sông cắt qua đất chơi được thì bước -- expand tự đặt cầu (_bridge_rivers).
#   (Thử cho sông tự dò dốc nhưng đồng bằng phẳng nên sông kẹt thành nhiều hồ; bỏ.)
const RIDGES := [
	# Dãy phía bắc dọc bờ bắc.
	{"w": 34.0, "pts": [Vector3(20, 40, 0.85), Vector3(80, 52, 0.8), Vector3(140, 58, 0.7), Vector3(200, 52, 0.8), Vector3(260, 44, 0.95), Vector3(320, 40, 1.0), Vector3(380, 46, 0.95), Vector3(440, 56, 0.8), Vector3(500, 52, 0.85), Vector3(560, 46, 0.95), Vector3(615, 52, 0.85)]},
	# Nhánh phía đông chạy xuống phía nam, thấp dần (thành đồi ở vùng chơi phía đông).
	{"w": 28.0, "pts": [Vector3(545, 60, 0.9), Vector3(528, 115, 0.7), Vector3(515, 170, 0.5), Vector3(512, 215, 0.35)]},
	# Nhánh phía tây, ngắn.
	{"w": 24.0, "pts": [Vector3(105, 58, 0.75), Vector3(112, 110, 0.55), Vector3(108, 160, 0.38)]},
]
# Độ cao sống núi = RIDGE_SCALE * đỉnh * exp(-(d/w)^2) cộng nền; dải theo ngưỡng dưới đây
# (đỉnh 1.0: tuyết ~12 điểm ảnh quanh sống, rồi đá, đồi, rừng thông mỗi dải ~4 ô; đỉnh
# dưới ~0.85 thì không có tuyết).
const RIDGE_SCALE := 0.6
const BAND_SNOW := 0.86
const BAND_ROCK := 0.74
const BAND_HILL := 0.63
const BAND_PINE := 0.52
const MOIST_FOREST := 0.5
# Sông trên lục địa (điểm ảnh continent.png), vẽ sẵn theo quy luật: nguồn ở chân sống núi,
# đi theo thung lũng giữa các nhánh núi, đổ ra biển hoặc hồ. Sông 0 chảy từ hồ trên núi
# vào đúng đầu sông trong Rừng Nguyệt Ảnh (x ≈ 1300 px).
const RIVER_INTO_FOREST := [Vector2(300, 66), Vector2(294, 80), Vector2(312, 96), Vector2(322, 118), Vector2(322, 146)]
# (2026-11-24, sửa) Mỗi sông bắt đầu ở một hồ tuyết tan nhỏ (SOURCE_LAKE_R điểm ảnh) trong
# lòng chảo dưới đỉnh núi, chảy thành suối hẹp 1 ô rồi rộng dần (_draw_river). Nguồn phải
# nằm trong dải đồi trở lên và cách biển ít nhất SOURCE_MIN_COAST, sai thì báo lỗi khi sinh.
const RIVERS := [
	RIVER_INTO_FOREST,
	# (2026-11-24) Bỏ sông phía tây cũ (88, 70)..(92, 222): nằm hẳn trong lạch biển phía tây nên
	# chưa bao giờ hiện thành sông; kiểm tra nguồn mới phát hiện.
	# Sông (a): từ dãy bắc chảy xéo sang trái, xuyên qua hồ phía trên Rừng Nguyệt Ảnh (cắt
	# sông chính ở hồ), vòng qua chân nhánh tây ra vịnh tây.
	[Vector2(408, 70), Vector2(386, 81), Vector2(360, 92), Vector2(330, 95), Vector2(300, 101), Vector2(262, 112), Vector2(222, 124), Vector2(186, 132), Vector2(158, 140), Vector2(136, 156), Vector2(118, 175), Vector2(102, 198), Vector2(94, 214)],
	# Phía đông nhánh đông, xuống hồ đông rồi ra biển phía đông.
	[Vector2(562, 76), Vector2(582, 112), Vector2(588, 160), Vector2(576, 195), Vector2(564, 215), Vector2(590, 228), Vector2(612, 232), Vector2(636, 236)],
]
const SOURCE_LAKE_R := 4.5
const SOURCE_MIN_COAST := 16.0

var _fields: Dictionary = {}
# Độ cao từng ô do bước -- expand ghi (metadata "heights", 0..250 ứng 0..1; 0 trong khung cũ).
var _heights := PackedByteArray()
var _hcells := Vector2i.ZERO
var _tiers := PackedByteArray()

# Tầng của ô theo metadata "tiers" (bước -- paint).
func _cell_tier(c: Vector2i) -> int:
	var rel := c - _o
	if _tiers.is_empty() or rel.x < 0 or rel.y < 0 or rel.x >= _hcells.x or rel.y >= _hcells.y:
		return 0
	return _tiers[rel.y * _hcells.x + rel.x]

func _hgt(c: Vector2i) -> float:
	var rel := c - _o
	if _heights.is_empty() or rel.x < 0 or rel.y < 0 or rel.x >= _hcells.x or rel.y >= _hcells.y:
		return 0.0
	return _heights[rel.y * _hcells.x + rel.x] / 250.0

# Rừng thông: nền rừng ở dải độ cao trên BAND_PINE (ngoài khung Rừng Nguyệt Ảnh cũ).
func _is_pine(c: Vector2i, t: int) -> bool:
	return t == G.FOREST and _hgt(c) > BAND_PINE

func _ridge_height(p: Vector2) -> float:
	var best := 0.0
	for ridge in RIDGES:
		var pts: Array = ridge["pts"]
		var width: float = ridge["w"]
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var ab := Vector2(b.x - a.x, b.y - a.y)
			var t := clampf((p - Vector2(a.x, a.y)).dot(ab) / ab.length_squared(), 0.0, 1.0)
			var d := p.distance_to(Vector2(a.x, a.y) + ab * t)
			var peak := lerpf(a.z, b.z, t)
			best = maxf(best, RIDGE_SCALE * peak * exp(-pow(d / width, 2.0)))
	return best

# Các trường địa hình của lục địa (mỗi điểm ảnh continent.png), tính một lần:
# shape (hình lục địa), height (độ cao đất), moist (độ ẩm), rivers (đường sông), river_mask.
func _continent_fields() -> Dictionary:
	if not _fields.is_empty():
		return _fields
	var w := CONT_SIZE.x
	var hgt := CONT_SIZE.y
	var shape := _continent_elevation()
	var water := PackedByteArray()
	water.resize(w * hgt)
	for i in w * hgt:
		water[i] = 1 if shape[i] < 0.355 else 0
	var coast := _chamfer(water, w, hgt, 1)
	var warp := FastNoiseLite.new()
	warp.seed = 4242
	warp.frequency = 0.02
	warp.fractal_octaves = 3
	var detail := FastNoiseLite.new()
	detail.seed = 4243
	detail.frequency = 0.045
	detail.fractal_octaves = 2
	var region_center := Vector2(REGION_PX.get_center())
	var height := PackedFloat32Array()
	height.resize(w * hgt)
	for y in hgt:
		for x in w:
			var i := y * w + x
			if water[i] == 1:
				height[i] = 0.0
				continue
			var p := Vector2(x, y) + Vector2(warp.get_noise_2d(x, y), warp.get_noise_2d(x + 999, y)) * 10.0
			# Nền cao dần từ bờ biển vào trong 40 điểm ảnh.
			var base := 0.14 + 0.22 * smoothstep(0.0, 40.0, coast[i])
			# Rừng Nguyệt Ảnh là đất thấp, bằng phẳng: bỏ phần núi, giữ độ dốc chung.
			var rd := maxf(absf(x - region_center.x) / (REGION_PX.size.x * 0.5 + 24), absf(y - region_center.y) / (REGION_PX.size.y * 0.5 + 24))
			var hills := smoothstep(0.55, 1.0, rd) if rd < 1.0 else 1.0
			height[i] = base + (_ridge_height(p) + detail.get_noise_2d(x, y) * 0.04) * hills
	# Sông vẽ sẵn (RIVERS).
	var rivers: Array = []
	var mask := Image.create(w, hgt, false, Image.FORMAT_RGBA8)
	for r in RIVERS:
		rivers.append(PackedVector2Array(r))
		_draw_river(mask, r)
	# Nguồn sông: kiểm tra vị trí, đào hồ tuyết tan nhỏ ở nguồn.
	for ri in RIVERS.size():
		var src: Vector2 = RIVERS[ri][0]
		var si := int(src.y) * w + int(src.x)
		if height[si] <= BAND_HILL or coast[si] < SOURCE_MIN_COAST:
			printerr("LỖI: nguồn sông %d ở %s không nằm trong dải đồi trở lên hoặc sát biển (độ cao %.2f, cách biển %.0f)." % [ri, src, height[si], coast[si]])
		for dy in range(-6, 7):
			for dx in range(-6, 7):
				var q := Vector2i(src) + Vector2i(dx, dy)
				if Vector2(dx, dy * 1.3).length() <= SOURCE_LAKE_R and q.x >= 0 and q.y >= 0 and q.x < w and q.y < hgt:
					water[q.y * w + q.x] = 1
	# Nước đứng (biển, hồ, cả hồ nhỏ do sông đọng), chưa tính sông.
	var still_water := water.duplicate()
	# Độ ẩm: gần nước (biển, hồ, sông) thì ẩm.
	for y in hgt:
		for x in w:
			if mask.get_pixel(x, y).a > 0.5:
				water[y * w + x] = 1
	var to_water := _chamfer(water, w, hgt, 1)
	var moist := PackedFloat32Array()
	moist.resize(w * hgt)
	for y in hgt:
		for x in w:
			var i := y * w + x
			moist[i] = clampf(1.0 - to_water[i] / 30.0, 0.0, 1.0) * 0.7 + (detail.get_noise_2d(x + 500, y) * 0.5 + 0.5) * 0.35
	_fields = {"shape": shape, "height": height, "moist": moist, "rivers": rivers, "river_mask": mask, "water": still_water}
	return _fields

func _carve_lake(elev: PackedFloat32Array, w: int, center: Vector2, radius: Vector2) -> void:
	for y in range(int(center.y - radius.y - 8), int(center.y + radius.y + 8)):
		for x in range(int(center.x - radius.x - 8), int(center.x + radius.x + 8)):
			if x < 0 or y < 0 or x >= w or y >= CONT_SIZE.y:
				continue
			var d := pow((x - center.x) / radius.x, 2) + pow((y - center.y) / radius.y, 2)
			d += (_h(x / 6, y / 6, 151) - 0.5) * 0.5
			if d < 1.0:
				elev[y * w + x] = minf(elev[y * w + x], 0.33)

func _draw_river(image: Image, points: Array) -> void:
	# (2026-11-24, sửa) Bề rộng theo quãng đường đã chảy: đầu nguồn là suối 1 điểm ảnh (1 ô),
	# rộng dần tới bán kính ~2,6 điểm ảnh ở hạ lưu. Suối nối liền theo cạnh (không chéo góc).
	var total := 0.0
	for i in points.size() - 1:
		total += (points[i] as Vector2).distance_to(points[i + 1])
	var done := 0.0
	var prev := Vector2i(-1, -1)
	for i in points.size() - 1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var steps := int(a.distance_to(b))
		for k in steps:
			var p := a.lerp(b, float(k) / steps)
			p += Vector2(sin(p.y * 0.2) * 2.0, cos(p.x * 0.2) * 2.0)
			var width := (done + k) / total * 2.6
			var r := int(ceil(width))
			var pc := Vector2i(p)
			var stamps: Array[Vector2i] = [pc]
			if prev.x >= 0 and prev.x != pc.x and prev.y != pc.y:
				stamps.append(Vector2i(pc.x, prev.y))
			prev = pc
			for s in stamps:
				for dy in range(-r, r + 1):
					for dx in range(-r, r + 1):
						var q := s + Vector2i(dx, dy)
						if q.x >= 0 and q.y >= 0 and q.x < CONT_SIZE.x and q.y < CONT_SIZE.y and dx * dx + dy * dy <= width * width:
							image.set_pixelv(q, Color(0.20, 0.50, 0.62))
		done += steps

# ---------------------------------------------------------------- tô bản đồ

func _paint() -> void:
	var packed := load(MAP_SCENE) as PackedScene
	var map_root := packed.instantiate()
	var ground := map_root.get_node("Ground") as TileMapLayer
	var obstacles := map_root.get_node("Obstacles") as TileMapLayer
	var cells: Vector2i = map_root.MAP_CELLS
	_o = map_root.MAP_ORIGIN
	_heights = map_root.get_meta("heights", PackedByteArray())
	_tiers = map_root.get_meta("tiers", PackedByteArray())
	_hcells = cells
	# Đọc loại nền hiện có từ custom data trước khi đổi tileset.
	var types := {}
	var solid := {}
	for x in range(_o.x, _o.x + cells.x):
		for y in range(_o.y, _o.y + cells.y):
			var c := Vector2i(x, y)
			var gd := ground.get_cell_tile_data(c)
			types[c] = int(gd.get_custom_data("ground")) if gd else G.GRASS
			# Ô tuyết do -- expand ghi khi tileset cũ chưa có hàng tuyết: đọc theo hàng.
			if ground.get_cell_atlas_coords(c).y == ROW_SNOW:
				types[c] = G.SNOW
			var od := obstacles.get_cell_tile_data(c)
			# (2026-11-17) Bỏ hết gò đất cao: chủ dự án không muốn đồi trên bản đồ.
			if od and obstacles.get_cell_atlas_coords(c).y != ROW_HIGHLAND:
				solid[c] = int(od.get_custom_data("ground"))
	# (2026-11-24) Ô chưa mở: lớp Locked (VOID ở Obstacles là bản cũ, đổi sang lớp Locked).
	var locked := {}
	var locked_layer := map_root.get_node_or_null("Locked") as TileMapLayer
	if locked_layer:
		for c in locked_layer.get_used_cells():
			locked[c] = true
	for c in solid.keys():
		if solid[c] == G.VOID:
			locked[c] = true
			solid.erase(c)
	var avoid: Array[Vector2i] = await _gameplay_cells()
	_drop_stray_rock_patches(types, solid, locked)
	# (2026-11-24) Bỏ cầu chủ dự án thấy không cần: ô cầu thành nước lại như ô sông bên cạnh.
	var kept: Array = []
	for b in map_root.get_meta("bridges", []):
		var bc: Vector2i = b[0]
		var drop := false
		for r in REMOVED_BRIDGES:
			if (r as Rect2i).has_point(bc):
				drop = true
		if not drop:
			kept.append(b)
			continue
		var side: Vector2i = bc + (Vector2i.UP if b[1] else Vector2i.LEFT)
		while not solid.has(side) and (side - bc).length() < 6:
			side += Vector2i.UP if b[1] else Vector2i.LEFT
		solid[bc] = G.WATER
		types[bc] = types.get(side, G.WATER)
	map_root.set_meta("bridges", kept)
	# (2026-11-17) Cầu rộng thêm 1 hàng: nhân vật cao 24 px, cầu 2 ô thì đứng hàng
	# dưới bị nước bên dưới chặn. Chỉ nới một lần (đánh dấu bằng metadata).
	if not map_root.has_meta("bridges_widened"):
		var bridges: Array = map_root.get_meta("bridges", [])
		var extra: Array = []
		for b in bridges:
			var n: Vector2i = b[0] + (Vector2i.DOWN if b[1] else Vector2i.RIGHT)
			if solid.get(n, -1) == G.WATER:
				solid.erase(n)
				types[n] = G.DIRT
				extra.append([n, b[1]])
		map_root.set_meta("bridges", bridges + extra)
		map_root.set_meta("bridges_widened", true)
	var avoid_set := {}
	for p in avoid:
		avoid_set[p] = true
	_straighten_bridges(types, solid, map_root, avoid_set)
	_connect_lake_to_sea(types, solid, map_root, avoid_set)
	_drop_stray_islands(types, solid, map_root, avoid)
	# Chỉ bo hồ một lần, chạy lại script không ăn mòn thêm.
	if not map_root.has_meta("water_rounded"):
		_round_water(solid, cells)
		map_root.set_meta("water_rounded", true)
	_blend_shore(types, solid, cells)
	# (2026-11-19) Giáp biển là bãi cát; bờ sông, hồ là cỏ rậm (nền rừng).
	var sea := _sea_water(solid, cells)
	_shore_types(types, solid, sea, cells)
	# (2026-11-24, sửa) Gộp mảng nền nhỏ chạy sau cùng: trước đây chạy trước bước đổi nền ven
	# nước nên bước đó cắt ra mảng nhỏ mới (~45 mảng dưới 30 ô).
	_merge_small_ground_patches(types, solid, map_root)
	map_root.remove_meta("highlands_added")
	var tileset := _build_tileset()
	# Chiếm đường dẫn của tileset cũ đang nạp để scene trỏ tới file .tres, không nhúng.
	tileset.take_over_path(TILESET_PATH)
	ResourceSaver.save(tileset, TILESET_PATH)

	var bridge_cells := {}
	for b in map_root.get_meta("bridges", []):
		bridge_cells[b[0]] = true
	var blend := _ensure_layer(map_root, "Blend", ground.get_index() + 1, 0)
	var deco := _ensure_layer(map_root, "Decoration", -1, 0)
	var canopy := _ensure_layer(map_root, "Canopy", -1, 3)
	for layer in [ground, blend, obstacles, deco, canopy]:
		layer.tile_set = tileset
		layer.clear()
		layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var material := _ground_material()
	ground.material = material
	blend.material = material
	# Đường mòn không đi vào vùng chưa mở.
	var trail_block := solid.duplicate()
	for c in locked:
		trail_block[c] = G.VOID
	var trail := _trails(cells, trail_block, types)
	# Đường mòn và nền như khi cầu nào cũng nối đường (trước khi bỏ NO_TRAIL_BRIDGES): chỉ dùng
	# chọn ô xáo cây trong _plan_trees, để bỏ một đoạn đường không xếp lại cây cả bản đồ.
	var legacy_trail := trail.duplicate()
	var legacy_types := types.duplicate()
	_trail_to_bridges(cells, solid, legacy_types, legacy_trail, map_root, bridge_cells, [])
	_widen_trail_at_bridges_2026_12_08(legacy_trail, solid, legacy_types, map_root)
	_settle_trail_ground(legacy_trail, solid, legacy_types)
	_merge_small_ground_patches(legacy_types, solid, map_root)
	_trail_to_bridges(cells, solid, types, trail, map_root, bridge_cells, NO_TRAIL_BRIDGES)
	_widen_trail_at_bridges(trail, solid, types, map_root)
	_straighten_trail_2026_12_15(trail, solid, types)
	_fix_bridge_branches_2026_12_15(trail, solid, types)
	_settle_trail_ground(trail, solid, types)
	# Bước trên có thể để lại mảng cỏ/rừng lẻ nhỏ cạnh đường: gộp lại như bước -- expand.
	_merge_small_ground_patches(types, solid, map_root)
	var patches := _patches(cells, solid, types, trail)
	# (2026-11-24) Cánh đồng hoa có chủ đích ở cuối đường mòn "chỗ xuất phát": mảng đồng hoa
	# mép lượn, không cây; đường mòn dừng ở mép đông (cột mốc (40, 22)). (2026-12-08) Nới 17x13,
	# lan thêm FLOWER_FIELD_EAST ô về phía đông.
	var field := _flower_field(solid, types, trail)
	for c in field:
		patches[c] = ROW_MEADOW
	var keep_clear := _grow_keep_clear(field)
	# Ô loại khỏi danh sách cây trước khi xáo: giữ đúng bố cục đồng hoa trước 2026-12-08 (có
	# dải ven đường, chưa lan đông) để thứ tự xáo không đổi, cây cả bản đồ không bị xếp lại.
	var shuffle_block := _grow_keep_clear(_flower_field_layout_2026_12_08(solid, legacy_types, legacy_trail))
	var green := [G.GRASS, G.FOREST]
	var old_frame := Rect2i(Vector2i.ZERO, OLD_FOREST_CELLS)
	# Ô vách tầng giáp đất tầng thấp (ô ngoài của sườn).
	var slope_outer := {}
	for c in solid:
		if solid[c] != G.CLIFF or old_frame.has_point(c):
			continue
		var ct := _cell_tier(c)
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n: Vector2i = c + d
			if types.has(n) and not solid.has(n) and _cell_tier(n) < ct:
				slope_outer[c] = true
				break
	var planned := _plan_trees(cells, solid, trail, avoid, types, keep_clear, shuffle_block, legacy_trail, legacy_types)
	var trees := {}
	for c in planned:
		trees[c] = true
	var props := {}
	var pine_trees := {}
	var irons := {}
	var golds := {}
	var silvers := {}
	var snow_herbs := {}
	var mountain := {}
	var palms := {}
	var pebbles := {}
	var shells := {}
	var herbs := {}
	var stumps := {}
	var wood_trees := {}
	var rocks := {}
	for x in range(_o.x, _o.x + cells.x):
		for y in range(_o.y, _o.y + cells.y):
			var c := Vector2i(x, y)
			var t: int = types[c]
			var r := _h(x, y, 201)
			var v := int(_h(x, y, 202) * 4) if r < 0.78 else 4 + int(_h(x, y, 203) * 4)
			ground.set_cell(c, 0, Vector2i(v, _ground_row(t)))
			if solid.has(c):
				var kind: int = solid[c]
				var mask := 0
				for i in 4:
					var n: Vector2i = c + [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT][i]
					var inside := _in_map(n, cells)
					if inside and solid.get(n, -1) != kind:
						mask |= 1 << i
				var row := ROW_WATER if kind == G.WATER else ROW_CLIFF
				if kind == G.WATER and not sea.has(c):
					row = ROW_BANK
				if kind == G.VOID:
					obstacles.set_cell(c, 0, Vector2i(2, ROW_BRIDGE))
					continue
				# (2026-11-24, sửa) Vách tầng (ngoài khung cũ) vẽ thành sườn đá 2 ô.
				if kind == G.CLIFF and not old_frame.has_point(c):
					var outer := slope_outer.has(c)
					var ct := _cell_tier(c)
					var sm := _mask(c, func(n): return slope_outer.has(n)) if not outer else _mask(c, func(n): return types.has(n) and not solid.has(n) and _cell_tier(n) < ct)
					# (2026-12-07) Ô trong chỉ vẽ mặt vách khi ô ngoài bên dưới là mặt nam thật (góc
					# lõm: ô ngoài bên dưới là vách cạnh đông/tây thì không, tránh mẩu vách thò ra).
					var below := c + Vector2i.DOWN
					if not outer and sm & 4 and not (types.has(below + Vector2i.DOWN) and not solid.has(below + Vector2i.DOWN) and _cell_tier(below + Vector2i.DOWN) < _cell_tier(below)):
						sm &= ~4
					obstacles.set_cell(c, 0, Vector2i(sm, SLOPE_ROWS[ct][0 if outer else 1]))
					if outer and sm & 4 and not solid.has(c + Vector2i.DOWN):
						# Đặt ở lớp Decoration (lớp riêng làm cập nhật lưới đường NPC chậm ~40 ms);
						# ô bên dưới có đồ trang trí thì đồ trang trí đè lên.
						deco.set_cell(c + Vector2i.DOWN, 0, Vector2i(0, ROW_CLIFF_SHADOW))
					continue
				obstacles.set_cell(c, 0, Vector2i(mask, row))
				# Lá súng chỉ ở sông, hồ, không rải ra biển.
				if kind == G.WATER and mask == 0 and _h(x, y, 204) < 0.04 and not sea.has(c):
					deco.set_cell(c, 0, Vector2i(D.LILY, ROW_DECO))
				continue
			if trail.has(c):
				# (2026-11-24) Đường mòn nối liền sang nền đất (bãi Trại), bãi mỏ, Tàn Tích và cầu,
				# không chừa viền cỏ ở chỗ giáp (trước đây trông như đường bị hở).
				var joins := func(n: Vector2i) -> bool:
					return trail.has(n) or bridge_cells.has(n) or (types.get(n, -1) in TRAIL_JOIN_GROUNDS and not solid.has(n))
				blend.set_cell(c, 0, Vector2i(_mask(c, joins), ROW_TRAIL))
				continue
			if patches.has(c):
				var prow: int = patches[c]
				blend.set_cell(c, 0, Vector2i(_mask(c, func(n): return patches.get(n, -1) == prow), prow))
			elif t == G.FOREST:
				var fm := _mask(c, func(n): return types.get(n, -1) == G.GRASS and not solid.has(n) and not trail.has(n))
				if fm > 0:
					blend.set_cell(c, 0, Vector2i(fm, ROW_FRINGE))
			elif not t in green:
				# (2026-11-19) Viền lấy màu theo ô bên cạnh: giáp rừng thì viền cỏ rậm, giáp cỏ thì cỏ sáng.
				var gm := _mask(c, func(n): return types.get(n, -1) == G.GRASS and not solid.has(n) and not trail.has(n))
				var fm := _mask(c, func(n): return types.get(n, -1) == G.FOREST and not solid.has(n) and not trail.has(n))
				if gm | fm > 0:
					var fringe_row := ROW_FRINGE_FOREST if _bits(fm) > _bits(gm) else ROW_FRINGE
					blend.set_cell(c, 0, Vector2i(gm | fm, fringe_row))
			# (2026-12-08) Đồ trang trí, vật nhặt được cách đường mòn ít nhất 1 ô trống.
			if _near_trail(c, trail, TRAIL_GAP_SMALL):
				continue
			var big_ok := not _near_trail(c, trail, TRAIL_GAP_BIG)
			var item := _pick_deco(t, x, y)
			if item >= 0:
				deco.set_cell(c, 0, Vector2i(item, ROW_DECO))
			elif t == G.SAND and _h(x, y, 381) < 0.09:
				deco.set_cell(c, 0, GRAVEL_TILE)
			# (2026-12-08) Đồng hoa bớt dày: 55% → 25% ô có hoa.
			if field.has(c) and _h(x, y, 391) < 0.25:
				deco.set_cell(c, 0, Vector2i([D.FLOWER_RED, D.FLOWER_YELLOW, D.FLOWER_PURPLE, D.FLOWER_MOON][int(_h(x, y, 392) * 4)], ROW_DECO))
			# Cây đã chọn trước (_plan_trees); vật nhặt được, vật thể tránh tán cây 2 ô.
			if planned.has(c):
				deco.erase_cell(c)
				var coords: Vector2i = planned[c][0]
				var alt: int = planned[c][1]
				# (2026-11-17) Cây tán trơn sẫm (cột 0) chặt được 3 gỗ; trong Trại hay sát mây thì
				# dùng cây cột 3 trang trí thay. (2026-11-24) Thông ở rừng thông: 1/3 chặt được 3 gỗ.
				var choppable := coords == Vector2i(BIG.OAK, ROW_BIGTREE) or (coords == Vector2i(TREE.PINE, ROW_TREE) and _h(x, y, 236) < 0.33)
				if choppable and _pickup_spot_ok(c, solid, trail, avoid, {}, locked):
					if coords.y == ROW_TREE:
						pine_trees[c] = true
					else:
						wood_trees[c] = true
					continue
				if coords == Vector2i(BIG.OAK, ROW_BIGTREE):
					coords = Vector2i(BIG.DARK, ROW_BIGTREE)
				canopy.set_cell(c, 0, coords, alt)
				continue
			# (2026-11-24) Tài nguyên núi: đồi (tảng đá, thỉnh thoảng mạch sắt), đá núi (sắt, ít
			# vàng), tuyết (Tinh ngân, Trường sinh thảo); thưa, đặt sẵn cả trong vùng khóa.
			var mk := _mountain_resource(c, t)
			if mk != "" and big_ok and not _near_any(mountain, c, 4) and _pickup_spot_ok(c, solid, trail, avoid, trees, locked):
				mountain[c] = true
				props[c] = true
				deco.erase_cell(c)
				match mk:
					"rock": rocks[c] = true
					"iron": irons[c] = true
					"gold": golds[c] = true
					"silver": silvers[c] = true
					"snow_herb": snow_herbs[c] = true
				continue
			# (2026-11-24) Cây dừa thưa dọc bãi cát (trang trí), không ở mũi đất hẹp.
			if big_ok and _pick_palm(c, t, solid, sea, trail, avoid, palms, trees):
				palms[c] = true
				deco.erase_cell(c)
				canopy.set_cell(c, 0, PALM_TILE, int(_h(x, y, 237) * (TREE_OFFSETS.size() + 1)))
				continue
			if _pick_pebble(c, t, solid, trail, avoid, pebbles, trees):
				pebbles[c] = true
				deco.erase_cell(c)
				continue
			if _pick_shell(c, t, sea, trail, avoid, shells, trees) and not _near_any(palms, c, 2):
				shells[c] = true
				deco.erase_cell(c)
				continue
			var prop := _pick_prop(c, t, solid, trail, avoid, props)
			if prop.x >= 0 and _near_any(trees, c, 2):
				prop = Vector2i(-1, -1)
			# (2026-11-17) Bụi tối (FERN) thay bằng bụi quả đỏ: thảo dược nhặt được.
			# Gốc cây nhặt được 1 gỗ; tảng đá (BOULDER) đập được 3 đá.
			if prop.x in [P.FERN, P.STUMP, P.BOULDER]:
				if _pickup_spot_ok(c, solid, trail, avoid, trees):
					props[c] = true
					match prop.x:
						P.FERN: herbs[c] = true
						P.STUMP: stumps[c] = true
						P.BOULDER: rocks[c] = true
					deco.erase_cell(c)
			elif prop.x >= 0:
				props[c] = true
				deco.set_cell(c, 0, prop)

	# Cầu gỗ (ghi trong metadata khi dựng bố cục).
	for b in map_root.get_meta("bridges", []):
		var bc: Vector2i = b[0]
		blend.set_cell(bc, 0, Vector2i(0 if b[1] else 1, ROW_BRIDGE))
		deco.erase_cell(bc)
		canopy.erase_cell(bc)

	_thin_crowded_items(deco, trees, palms, props, mountain, rocks, wood_trees, pine_trees, pebbles, shells, herbs, stumps)

	# Cột mốc gỗ ở cuối các đường mòn vào rừng không có địa danh, để đường không cụt.
	for p in SIGNPOST_ENDS:
		if trail.has(p):
			deco.set_cell(p, 0, SIGNPOST_TILE)
			canopy.erase_cell(p)

	# (2026-12-08) Cánh đồng hoa chỉ có bụi Mật hoa: bỏ điểm thu thập khác trong đó.
	for set_in_field in [pebbles, shells, herbs, stumps, wood_trees, rocks]:
		for c in field:
			set_in_field.erase(c)
	_write_pickups(map_root, "StonePickups", pebbles, "pebble", &"stone")
	_write_pickups(map_root, "ShellPickups", shells, "shell", &"seashell")
	_write_pickups(map_root, "HerbPickups", herbs, "herb", &"herb")
	_write_pickups(map_root, "WoodPickups", stumps, "stump", &"wood")
	_write_pickups(map_root, "TreeNodes", wood_trees, "tree", &"wood", 3)
	_write_pickups(map_root, "RockNodes", rocks, "rock", &"stone", 3)
	# (2026-11-24) Thông chặt được, quặng núi, vật phẩm núi tuyết, bụi hoa Mật hoa.
	_write_pickups(map_root, "PineNodes", pine_trees, "pine", &"wood", 3)
	_write_pickups(map_root, "IronNodes", irons, "iron", &"iron_ore", 2)
	_write_pickups(map_root, "GoldNodes", golds, "gold", &"gold_ore", 1)
	_write_pickups(map_root, "SilverNodes", silvers, "silver", &"tinh_ngan", 1)
	_write_pickups(map_root, "SnowHerbPickups", snow_herbs, "snow_herb", &"truong_sinh_thao", 1)
	var nectar := {}
	var field_cells: Array = field.keys()
	field_cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _h(a.x, a.y, 393) < _h(b.x, b.y, 393))
	for c in field_cells:
		if nectar.size() < NECTAR_COUNT and not _near_trail(c, trail, TRAIL_GAP_BIG) and not _near_any(nectar, c, 3) and _pickup_spot_ok(c, solid, trail, avoid, trees):
			nectar[c] = true
			deco.erase_cell(c)
	_write_pickups(map_root, "NectarPickups", nectar, "nectar", &"mat_hoa", 1)

	_write_locked(map_root, ground, locked)

	var fog := map_root.get_node_or_null("FogBorder")
	if not fog:
		fog = Node2D.new()
		fog.name = "FogBorder"
		fog.set_script(load("res://scripts/fog_border.gd"))
		map_root.add_child(fog)
		fog.owner = map_root
	var scene := PackedScene.new()
	scene.pack(map_root)
	ResourceSaver.save(scene, MAP_SCENE)
	print("Đã tô lại bản đồ: %d cây, %d ô đường mòn, %d hòn đá, %d bụi thảo dược, %d gốc cây nhặt được; %d cây chặt được, %d tảng đá đập được." % [trees.size(), trail.size(), pebbles.size(), herbs.size(), stumps.size(), wood_trees.size(), rocks.size()])
	print("Núi: %d thông chặt được, %d sắt, %d vàng, %d Tinh ngân, %d Trường sinh thảo; %d cây dừa; đồng hoa %d ô, %d bụi Mật hoa." % [pine_trees.size(), irons.size(), golds.size(), silvers.size(), snow_herbs.size(), palms.size(), field.size(), nectar.size()])

# (2026-11-17) Nền đá/gỉ sắt/vàng chỉ còn ở 3 bãi mỏ lớn; các bãi nhỏ lạc chỗ (dưới
# 100 ô) đổi thành cỏ/rừng theo cùng nhiễu với phần còn lại của rừng.
func _drop_stray_rock_patches(types: Dictionary, solid: Dictionary, locked: Dictionary = {}) -> void:
	var rocky := [G.STONE, G.RUST, G.GOLD]
	var forest_noise := FastNoiseLite.new()
	forest_noise.seed = 7001
	forest_noise.frequency = 0.05
	var seen := {}
	for c in types.keys():
		# Đá núi ở vùng chưa mở giữ nguyên.
		if seen.has(c) or solid.has(c) or locked.has(c) or not types[c] in rocky:
			continue
		# (2026-11-24) Đá núi, bờ đá ngoài khung Rừng Nguyệt Ảnh cũ giữ nguyên.
		if not Rect2i(Vector2i.ZERO, OLD_FOREST_CELLS).has_point(c):
			continue
		var patch: Array[Vector2i] = [c]
		seen[c] = true
		var i := 0
		while i < patch.size():
			for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var n: Vector2i = patch[i] + d
				if types.has(n) and not seen.has(n) and not solid.has(n) and types[n] in rocky:
					seen[n] = true
					patch.append(n)
			i += 1
		if patch.size() >= 100:
			continue
		for p in patch:
			types[p] = G.FOREST if forest_noise.get_noise_2d(p.x, p.y) > 0.05 else G.GRASS

# (2026-11-17) Ô đất lạc giữa nước (đảo nhỏ dưới 8 ô, mũi đất 1 ô thò ra nước) đổi
# thành nước. Không đụng cầu và chỗ có người/quái/tài nguyên.
func _drop_stray_islands(types: Dictionary, solid: Dictionary, map_root: Node, avoid: Array[Vector2i]) -> void:
	var keep := {}
	for b in map_root.get_meta("bridges", []):
		keep[b[0]] = true
	for p in avoid:
		keep[p] = true
	var dirs := [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
	var seen := {}
	for c in types.keys():
		if seen.has(c) or solid.has(c):
			continue
		var part: Array[Vector2i] = [c]
		seen[c] = true
		var only_water := true
		var i := 0
		while i < part.size():
			for d in dirs:
				var n: Vector2i = part[i] + d
				if not types.has(n):
					only_water = false
				elif solid.has(n):
					if solid[n] != G.WATER:
						only_water = false
				elif not seen.has(n):
					seen[n] = true
					part.append(n)
			i += 1
		if part.size() < 8 and only_water and not part.any(func(p): return keep.has(p)):
			for p in part:
				solid[p] = G.WATER
	# Mũi đất 1 ô: ba mặt là nước. Lặp vài lượt vì bỏ một ô có thể lộ ô kế tiếp.
	for pass_i in 3:
		var tips: Array[Vector2i] = []
		for c in types.keys():
			if solid.has(c) or keep.has(c):
				continue
			var water := 0
			for d in dirs:
				if solid.get(c + d, -1) == G.WATER:
					water += 1
			if water >= 3:
				tips.append(c)
		for c in tips:
			solid[c] = G.WATER

# (2026-12-08) Đường mòn vào cầu thẳng giữa ô trước cầu (chủ dự án yêu cầu): trong BRIDGE_APPROACH
# ô trước mỗi đầu cầu có đường, đường là một dải 1 ô đúng hàng giữa cầu; ô đường lệch trong khung
# đó (rộng bằng cầu + 1 ô mỗi bên) bị bỏ, đầu ngoài của dải nối về đường gần nhất bằng BFS.
# Tên cũ giữ cho bước xáo cây (_widen_trail_at_bridges_2026_12_08).
# (2026-12-08, sau) Chủ dự án muốn giữ bãi đất rộng bằng cầu trước mỗi đầu cầu, đường tới đi vào
# giữa bãi: nối đường xong thì lát lại bãi BRIDGE_APPROACH ô × bề rộng cầu như bản 2026-11-17.
const BRIDGE_APPROACH := 4
func _widen_trail_at_bridges(trail: Dictionary, solid: Dictionary, types: Dictionary, map_root: Node) -> void:
	var green := [G.GRASS, G.FOREST]
	var bridge_cells := {}
	for b in map_root.get_meta("bridges", []):
		bridge_cells[b[0]] = true
	for g in _bridge_groups(map_root):
		var ew: bool = g["ew"]
		var b0: int = g["b0"]
		var b1: int = g["b1"]
		var bm: int = (b0 + b1) / 2
		for side in [[int(g["a0"]) - 1, -1], [int(g["a1"]) + 1, 1]]:
			var near: int = side[0]
			var dir: int = side[1]
			var zone := {}
			for k in BRIDGE_APPROACH:
				for b in range(b0 - 1, b1 + 2):
					zone[_from_ab(near + dir * k, b, ew)] = true
			var touched := false
			for c in zone:
				if trail.has(c):
					touched = true
			if not touched:
				continue
			for c in zone:
				trail.erase(c)
			# Dải thẳng giữa cầu, dừng ở ô không phải đất cỏ/rừng.
			var tip := Vector2i(-99999, -99999)
			for k in BRIDGE_APPROACH:
				var c := _from_ab(near + dir * k, bm, ew)
				if not types.has(c) or solid.has(c) or not types[c] in green:
					break
				trail[c] = true
				tip = c
			if tip.x == -99999:
				continue
			# Nối đầu ngoài dải về ô đường gần nhất ngoài khung (BFS 4 hướng trên đất cỏ/rừng).
			var parent := {tip: tip}
			var queue: Array[Vector2i] = [tip]
			var found := Vector2i(-99999, -99999)
			var i := 0
			while i < queue.size() and i < 4000:
				var c: Vector2i = queue[i]
				i += 1
				if c != tip and trail.has(c) and not zone.has(c):
					found = c
					break
				for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					var n: Vector2i = c + d
					if parent.has(n) or (zone.has(n) and not trail.has(n)) or bridge_cells.has(n) or not types.has(n) or solid.has(n) or not types[n] in green:
						continue
					parent[n] = c
					queue.append(n)
			if found.x != -99999:
				var p: Vector2i = parent[found]
				while p != tip:
					trail[p] = true
					p = parent[p]
			# Lát bãi sau khi nối, để đường tìm được rời bãi đúng ô giữa cạnh ngoài.
			_pave_bridge_pad(trail, solid, types, near, dir, b0, b1, ew)

# (2026-12-15) Theo ảnh chủ dự án: đường dọc bờ đông cầu (80..82, 37..39) chạy ở cột 83 rồi lệch sang
# cột 84 ở hàng 51, đầu trên hở 1 ô (hàng 40) với bãi đầu cầu. Cho đi thẳng cột 84 từ dưới lên tới bãi.
const STRAIGHT_TRAIL_COL := 84
const STRAIGHT_TRAIL_OLD_COL := 83
const STRAIGHT_TRAIL_ROWS := Vector2i(40, 51) # từ hàng sát bãi tới hàng đường cũ lệch sang

func _straighten_trail_2026_12_15(trail: Dictionary, solid: Dictionary, types: Dictionary) -> void:
	for y in range(STRAIGHT_TRAIL_ROWS.x, STRAIGHT_TRAIL_ROWS.y + 1):
		var c := Vector2i(STRAIGHT_TRAIL_COL, y)
		if types.has(c) and not solid.has(c):
			trail[c] = true
		if y > STRAIGHT_TRAIL_ROWS.x:
			trail.erase(Vector2i(STRAIGHT_TRAIL_OLD_COL, y))

# (2026-12-15) Rà các cầu còn lại theo yêu cầu chủ dự án: nhánh đường rẽ khỏi bãi đầu cầu
# bị vòng chữ U (đi quá ngã rồi quay lại) hoặc cụt cách bãi 1 ô. Mỗi chỗ: lát ô nối thẳng,
# bỏ khúc vòng thừa. [ô thêm, ô bỏ]
const BRIDGE_BRANCH_FIXES := [
	# Cầu (79..81, 12..14), bờ tây: nhánh cụt (75..77, 16..18) cạnh đường cột 74.
	[[], [Vector2i(77, 16), Vector2i(75, 17), Vector2i(76, 17), Vector2i(77, 17), Vector2i(75, 18)]],
	# Cầu (50..52, 60..62), bờ nam: nhánh hàng 65 nối thẳng vào bãi, bỏ vòng qua hàng 67.
	[[Vector2i(49, 65)], [Vector2i(48, 66), Vector2i(48, 67), Vector2i(49, 67), Vector2i(50, 67), Vector2i(51, 67)]],
	# Cầu (60..62, -19..-16), bờ bắc: nhánh hàng -21 nối thẳng vào bãi, bỏ vòng qua hàng -24.
	[[Vector2i(59, -21)], [Vector2i(58, -22), Vector2i(58, -23), Vector2i(58, -24), Vector2i(59, -24), Vector2i(60, -24), Vector2i(61, -24)]],
	# Cầu (-4..-2, 0..3), bờ nam: nhánh hàng 6 nối thẳng vào bãi, bỏ vòng qua hàng 8.
	[[Vector2i(-1, 6)], [Vector2i(0, 7), Vector2i(0, 8), Vector2i(-1, 8), Vector2i(-2, 8), Vector2i(-3, 8)]],
]

func _fix_bridge_branches_2026_12_15(trail: Dictionary, solid: Dictionary, types: Dictionary) -> void:
	for fix in BRIDGE_BRANCH_FIXES:
		for c in fix[0]:
			if types.has(c) and not solid.has(c):
				trail[c] = true
		for c in fix[1]:
			trail.erase(c)

# Bãi đất trước đầu cầu: BRIDGE_APPROACH ô tính từ cầu, rộng đúng bề ngang cầu, chỉ trên cỏ/rừng.
func _pave_bridge_pad(trail: Dictionary, solid: Dictionary, types: Dictionary, near: int, dir: int, b0: int, b1: int, ew: bool) -> void:
	for k in BRIDGE_APPROACH:
		for b in range(b0, b1 + 1):
			var c := _from_ab(near + dir * k, b, ew)
			if types.has(c) and not solid.has(c) and types[c] in [G.GRASS, G.FOREST]:
				trail[c] = true

# (2026-11-17) Đường mòn tới cầu nở rộng bằng cầu (3 ô) trong 4 ô cuối, để khớp với cầu.
# Bỏ 2026-12-08; chỉ còn dùng dựng lại đường cũ cho bước xáo cây.
func _widen_trail_at_bridges_2026_12_08(trail: Dictionary, solid: Dictionary, types: Dictionary, map_root: Node) -> void:
	for g in _bridge_groups(map_root):
		var ew: bool = g["ew"]
		var a0: int = g["a0"]
		var a1: int = g["a1"]
		var b0: int = g["b0"]
		var b1: int = g["b1"]
		for side in [[a0 - 4, a0 - 1], [a1 + 1, a1 + 4]]:
			var touched := false
			for a in range(side[0] - 1, side[1] + 2):
				for b in range(b0 - 1, b1 + 2):
					if trail.has(_from_ab(a, b, ew)):
						touched = true
			if not touched:
				continue
			for a in range(side[0], side[1] + 1):
				for b in range(b0, b1 + 1):
					var c := _from_ab(a, b, ew)
					if types.has(c) and not solid.has(c) and types[c] in [G.GRASS, G.FOREST]:
						trail[c] = true

var _land_noise: FastNoiseLite

# Đổi một ô nước/cầu thành đất liền (cỏ hoặc rừng theo cùng nhiễu với rừng).
func _set_land(c: Vector2i, types: Dictionary, solid: Dictionary) -> void:
	if not _land_noise:
		_land_noise = FastNoiseLite.new()
		_land_noise.seed = 7001
		_land_noise.frequency = 0.05
	solid.erase(c)
	types[c] = G.FOREST if _land_noise.get_noise_2d(c.x, c.y) > 0.05 else G.GRASS

# Tọa độ theo cầu: a = hướng đi qua cầu (ngang sông), b = hướng sông chảy.
func _from_ab(a: int, b: int, ew: bool) -> Vector2i:
	return Vector2i(a, b) if ew else Vector2i(b, a)

# Gom ô cầu (metadata "bridges") thành từng cây cầu: [{cells, ew, a0, a1, b0, b1}].
func _bridge_groups(map_root: Node) -> Array:
	var left := {}
	for b in map_root.get_meta("bridges", []):
		left[b[0]] = b[1]
	var groups: Array = []
	while not left.is_empty():
		var start: Vector2i = left.keys()[0]
		var ew: bool = left[start]
		var cells: Array[Vector2i] = [start]
		left.erase(start)
		var i := 0
		while i < cells.size():
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					var n: Vector2i = cells[i] + Vector2i(dx, dy)
					if left.has(n) and left[n] == ew:
						left.erase(n)
						cells.append(n)
			i += 1
		var rows := {}
		for c in cells:
			var ab: Vector2i = c if ew else Vector2i(c.y, c.x)
			if not rows.has(ab.y):
				rows[ab.y] = []
			rows[ab.y].append(ab.x)
		var keys := rows.keys()
		keys.sort()
		var mid: Array = rows[keys[keys.size() / 2]]
		groups.append({"cells": cells, "ew": ew, "a0": mid.min(), "a1": mid.max(), "b0": keys[0], "b1": keys[keys.size() - 1]})
	return groups

# (2026-11-17) Chỗ có cầu, sông chảy thẳng vuông góc với cầu: trong khoảng 3 ô trước và sau
# cầu, sông là một dải thẳng đúng bề rộng cầu; nước lệch sang hai bên thành đất. Cầu thành
# hình chữ nhật. Hai đầu dải nối vào khúc sông uốn phía ngoài. Chạy lại nhiều lần cho cùng kết quả.
const BRIDGE_STRAIGHT := 3
const BRIDGE_SIDE := 5
func _straighten_bridges(types: Dictionary, solid: Dictionary, map_root: Node, avoid_set: Dictionary) -> void:
	var new_meta: Array = []
	for g in _bridge_groups(map_root):
		var ew: bool = g["ew"]
		var a0: int = g["a0"]
		var a1: int = g["a1"]
		var b0: int = g["b0"]
		var b1: int = g["b1"]
		for c in g["cells"]:
			var ab: Vector2i = c if ew else Vector2i(c.y, c.x)
			if ab.x < a0 or ab.x > a1:
				_set_land(c, types, solid)
		for b in range(b0 - BRIDGE_STRAIGHT, b1 + BRIDGE_STRAIGHT + 1):
			for a in range(a0 - BRIDGE_SIDE, a1 + BRIDGE_SIDE + 1):
				var c := _from_ab(a, b, ew)
				if not types.has(c) or avoid_set.has(c):
					continue
				var in_band := a >= a0 and a <= a1
				if b >= b0 and b <= b1:
					if in_band:
						solid.erase(c)
						types[c] = G.DIRT
						new_meta.append([c, ew])
					elif solid.get(c, -1) == G.WATER:
						_set_land(c, types, solid)
				elif in_band:
					solid[c] = G.WATER
				elif solid.get(c, -1) == G.WATER:
					_set_land(c, types, solid)
		# Cầu ở khúc sông rẽ: nhánh sông đổ vào từ bên hông (ngoài vùng nắn) vẫn giữ, nối thẳng
		# vuông góc vào dải sông thay vì bị xóa.
		for side in [[a0 - BRIDGE_SIDE - 1, a0 - 1, -1], [a1 + BRIDGE_SIDE + 1, a1 + 1, 1]]:
			for b in range(b0 - BRIDGE_STRAIGHT, b1 + BRIDGE_STRAIGHT + 1):
				if b >= b0 and b <= b1:
					continue
				if solid.get(_from_ab(side[0], b, ew), -1) != G.WATER:
					continue
				for a in range(mini(side[0], side[1]), maxi(side[0], side[1]) + 1):
					var c := _from_ab(a, b, ew)
					if types.has(c) and not avoid_set.has(c):
						solid[c] = G.WATER
		# Nối hai đầu dải thẳng với khúc sông phía ngoài (nối ngang tới ô nước gần nhất).
		for b in [b0 - BRIDGE_STRAIGHT - 1, b1 + BRIDGE_STRAIGHT + 1]:
			var band_wet := false
			var best_a := 999999
			for a in range(a0 - BRIDGE_SIDE - 4, a1 + BRIDGE_SIDE + 5):
				if solid.get(_from_ab(a, b, ew), -1) != G.WATER:
					continue
				if a >= a0 and a <= a1:
					band_wet = true
				elif absi(a - (a0 + a1) / 2) < absi(best_a - (a0 + a1) / 2):
					best_a = a
			if band_wet or best_a == 999999:
				continue
			var lo := mini(a0, best_a)
			var hi := maxi(a1, best_a)
			for a in range(lo, hi + 1):
				var c := _from_ab(a, b, ew)
				if types.has(c) and not avoid_set.has(c):
					solid[c] = G.WATER
	map_root.set_meta("bridges", new_meta)

# (2026-11-17) Hồ phía tây nam phải thông ra biển: đào kênh rộng 2 ô từ hồ tới chỗ biển gần nhất.
func _connect_lake_to_sea(types: Dictionary, solid: Dictionary, map_root: Node, avoid_set: Dictionary) -> void:
	var water := {}
	for c in solid:
		if solid[c] == G.WATER:
			water[c] = true
	var lake_cell := Vector2i((LAKE_CENTER / T).floor())
	if not water.has(lake_cell):
		return
	var lake := _flood(lake_cell, water)
	var sea_cell := Vector2i(100, 100)
	if lake.has(sea_cell) or not water.has(sea_cell):
		return
	var sea := _flood(sea_cell, water)
	var best := INF
	var pa := Vector2i.ZERO
	var pb := Vector2i.ZERO
	for a in lake:
		for b in sea:
			var d := Vector2(a).distance_squared_to(Vector2(b))
			if d < best:
				best = d
				pa = a
				pb = b
	var steps := maxi(absi(pb.x - pa.x), absi(pb.y - pa.y))
	for i in steps + 1:
		var p := Vector2i((Vector2(pa).lerp(Vector2(pb), float(i) / maxf(steps, 1))).round())
		for d in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i(1, 1)]:
			var c: Vector2i = p + d
			if types.has(c) and not avoid_set.has(c) and solid.get(c, -1) != G.VOID:
				solid[c] = G.WATER

func _flood(start: Vector2i, cells_set: Dictionary) -> Dictionary:
	var out := {start: true}
	var q: Array[Vector2i] = [start]
	var i := 0
	while i < q.size():
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n: Vector2i = q[i] + d
			if cells_set.has(n) and not out.has(n):
				out[n] = true
				q.append(n)
		i += 1
	return out

# (2026-11-17) Mảng nền nhỏ lẻ (cỏ giữa rừng, rừng giữa cỏ/cát, đất lẻ...) dưới 30 ô đổi theo
# nền bao quanh nhiều nhất, để nền thành dải liền. Không đụng nền Trại, bãi mỏ, Tàn Tích.
const SMALL_PATCH := 30
func _merge_small_ground_patches(types: Dictionary, solid: Dictionary, map_root: Node) -> void:
	var on_bridge := {}
	for b in map_root.get_meta("bridges", []):
		on_bridge[b[0]] = true
	var mergeable := [G.GRASS, G.FOREST, G.SAND, G.DIRT, G.MUD, G.SNOW, G.STONE]
	var old_frame := Rect2i(Vector2i.ZERO, OLD_FOREST_CELLS)
	for pass_i in 3:
		var seen := {}
		for c in types.keys():
			if seen.has(c) or solid.has(c) or not types[c] in mergeable:
				continue
			# Bãi mỏ (nền đá trong khung Rừng Nguyệt Ảnh cũ) không gộp.
			if types[c] == G.STONE and old_frame.has_point(c):
				continue
			var t: int = types[c]
			var part: Array[Vector2i] = [c]
			seen[c] = true
			var around := {}
			var i := 0
			while i < part.size():
				for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					var n: Vector2i = part[i] + d
					if not types.has(n) or solid.has(n):
						continue
					if types[n] == t:
						if not seen.has(n):
							seen[n] = true
							part.append(n)
					else:
						around[types[n]] = around.get(types[n], 0) + 1
				i += 1
			if part.size() >= SMALL_PATCH or around.is_empty():
				continue
			# Đất của Trại và cầu là nền thật, không gộp.
			if t == G.DIRT and part.any(func(p): return Vector2(p).distance_to(CAMP_CELL) < 24.0 or on_bridge.has(p)):
				continue
			if part.any(func(p): return on_bridge.has(p)):
				continue
			var best_t := -1
			var best_n := -1
			# Gộp vào nền bao quanh nhiều nhất, kể cả nền Tàn Tích, bãi mỏ (ô cỏ lạc giữa Tàn Tích).
			for k in around:
				if around[k] > best_n and k != G.CLIFF and k != G.WATER and k != G.VOID:
					best_n = around[k]
					best_t = k
			if best_t < 0:
				continue
			for p in part:
				types[p] = best_t

func _near_any(cells_set: Dictionary, c: Vector2i, r: int) -> bool:
	for dx in range(-r, r + 1):
		for dy in range(-r, r + 1):
			if cells_set.has(c + Vector2i(dx, dy)):
				return true
	return false

# Hòn đá nhỏ nhặt được (2026-11-17): rải trên cỏ và đất trống, tránh Trại, đường mòn,
# vật cản, cây và chỗ có người/quái/tài nguyên.
const PEBBLE_CAMP_CLEAR := 24.0 # ô; Trại rộng tối đa 352 px = 22 ô
func _pick_pebble(c: Vector2i, t: int, solid: Dictionary, trail: Dictionary, avoid: Array[Vector2i], pebbles: Dictionary, trees: Dictionary) -> bool:
	if not t in [G.GRASS, G.DIRT] or _h(c.x, c.y, 361) >= 0.012:
		return false
	if _near_any(pebbles, c, 4):
		return false
	return _pickup_spot_ok(c, solid, trail, avoid, trees)

# (2026-11-19) Vỏ sò nhặt được: chỉ trên bãi cát giáp biển, thưa, tránh cây, đường, Trại.
func _pick_shell(c: Vector2i, t: int, sea: Dictionary, trail: Dictionary, avoid: Array[Vector2i], shells: Dictionary, trees: Dictionary) -> bool:
	if t != G.SAND or _h(c.x, c.y, 371) >= 0.06 or _near_any(shells, c, 3):
		return false
	if not _near_any(sea, c, 4) or _near_any(trees, c, 2) or _near_any(trail, c, 1) or _edge_value(c) > 0.8:
		return false
	if Vector2(c).distance_to(CAMP_CELL) < PEBBLE_CAMP_CLEAR:
		return false
	for p in avoid:
		if absi(p.x - c.x) <= 2 and absi(p.y - c.y) <= 2:
			return false
	return true

func _bits(mask: int) -> int:
	return (mask & 1) + (mask >> 1 & 1) + (mask >> 2 & 1) + (mask >> 3 & 1)

# (2026-11-21) Nước biển: mọi nước ngoài đất liền là biển, sông/hồ chỉ ở sâu trong đất liền.
# "Lõi" là ô nước mà cả khối (2R+1)x(2R+1) quanh nó đều là nước (hoặc ngoài khung); biển là lõi
# nối với mép khung (hoặc gần SEA_SEED) cộng R ô quanh lõi đó. Sông, kênh hẹp không có lõi nên
# biển không loang vào; hồ rộng có lõi nhưng không nối lõi biển nên vẫn là hồ. Vịnh hẹp nhỏ
# (dưới SEA_INLET ô) dính biển cũng là biển. Không còn dựa vào khung Rừng Nguyệt Ảnh cũ.
const SEA_SEED := Vector2i(100, 100)
const SEA_CORE_R := 3
const SEA_INLET := 40
const ESTUARY := 6
func _sea_water(solid: Dictionary, cells: Vector2i) -> Dictionary:
	var rect := Rect2i(_o, cells)
	var core := {}
	for c in solid:
		if solid[c] != G.WATER:
			continue
		var ok := true
		for dx in range(-SEA_CORE_R, SEA_CORE_R + 1):
			for dy in range(-SEA_CORE_R, SEA_CORE_R + 1):
				var n: Vector2i = c + Vector2i(dx, dy)
				# Ô mây (VOID) sát mép khung tính như ngoài khung.
				if rect.has_point(n) and not solid.get(n, -1) in [G.WATER, G.VOID]:
					ok = false
		if ok:
			core[c] = true
	# Lõi biển: lõi sát mép khung, cộng lõi gần SEA_SEED nhất.
	var seeds: Array[Vector2i] = []
	var best := INF
	var near_seed := Vector2i.ZERO
	for c in core:
		if _border(c, cells) <= SEA_CORE_R:
			seeds.append(c)
		var d := Vector2(c).distance_squared_to(Vector2(SEA_SEED))
		if d < best:
			best = d
			near_seed = c
	if not core.is_empty():
		seeds.append(near_seed)
	var sea_core := {}
	for s in seeds:
		if not sea_core.has(s):
			sea_core.merge(_flood(s, core))
	var sea := {}
	for c in sea_core:
		for dx in range(-SEA_CORE_R, SEA_CORE_R + 1):
			for dy in range(-SEA_CORE_R, SEA_CORE_R + 1):
				var n: Vector2i = c + Vector2i(dx, dy)
				if rect.has_point(n):
					sea[n] = true
	# Vịnh hẹp nhỏ dính biển thành biển; mảng nước lớn còn lại là sông, hồ.
	var rest := {}
	for c in solid:
		if solid[c] == G.WATER and not sea.has(c):
			rest[c] = true
	var seen := {}
	for c in rest:
		if seen.has(c):
			continue
		var part := _flood(c, rest)
		seen.merge(part)
		if part.size() >= SEA_INLET:
			continue
		for p in part:
			if _near_any(sea, p, 1):
				sea.merge(part)
				break
	# (2026-11-24, sửa) Cửa sông tính là biển: nước ngọt trong ESTUARY bước (theo dòng nước) từ
	# biển thành biển, để bờ đổi từ bãi cát có bọt sang bờ cỏ ở đoạn sông hẹp phía trong
	# thay vì đổi đột ngột ngay chỗ sông chạm biển.
	var front: Array = sea.keys()
	for step in ESTUARY:
		var next: Array = []
		for c in front:
			for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var n: Vector2i = c + d
				if rest.has(n) and not sea.has(n):
					sea[n] = true
					next.append(n)
		front = next
	return sea

# (2026-12-07) Chủ dự án thấy nhiều vật sát nhau: vật cách vật ưu tiên hơn dưới ITEM_GAP ô
# (tính cả hai trục) thì bỏ. Ưu tiên giữ: cây, dừa, tài nguyên khai thác (không bao giờ bỏ) >
# vật nhặt được (gốc cây, thảo dược, hòn đá, vỏ sò) > vật thể trang trí (khúc gỗ, nấm...) > đồ
# vụn trên nền (sỏi, đá nhỏ, mảnh vụn).
const ITEM_GAP := 2
func _thin_crowded_items(deco: TileMapLayer, trees: Dictionary, palms: Dictionary, props: Dictionary, mountain: Dictionary, rocks: Dictionary, wood_trees: Dictionary, pine_trees: Dictionary, pebbles: Dictionary, shells: Dictionary, herbs: Dictionary, stumps: Dictionary) -> void:
	var kept := {}
	for group in [trees, palms, mountain, rocks, wood_trees, pine_trees]:
		kept.merge(group)
	var before := 0
	var removed := 0
	var sorted := func(d: Dictionary) -> Array:
		var a := d.keys()
		a.sort()
		return a
	# Vật nhặt được.
	for group in [stumps, herbs, pebbles, shells]:
		for c in sorted.call(group):
			before += 1
			if _near_any(kept, c, ITEM_GAP):
				group.erase(c)
				props.erase(c)
				removed += 1
			else:
				kept[c] = true
	# Vật thể trang trí còn lại (vẽ ở lớp Decoration).
	for c in sorted.call(props):
		if kept.has(c):
			continue
		before += 1
		if _near_any(kept, c, ITEM_GAP):
			props.erase(c)
			deco.erase_cell(c)
			removed += 1
		else:
			kept[c] = true
	# Đồ vụn trên nền.
	var small := [Vector2i(D.PEBBLE, ROW_DECO), Vector2i(D.ROCK, ROW_DECO), Vector2i(D.CHIP, ROW_DECO), GRAVEL_TILE]
	var cells_small := deco.get_used_cells().filter(func(c): return deco.get_cell_atlas_coords(c) in small)
	cells_small.sort()
	for c in cells_small:
		before += 1
		if _near_any(kept, c, ITEM_GAP):
			deco.erase_cell(c)
			removed += 1
		else:
			kept[c] = true
	print("Bỏ vật sát nhau: %d / %d." % [removed, before])

# Có ô đồi trở lên (độ cao > BAND_HILL) trong bán kính r ô: núi sát biển, bờ là đá/sỏi.
const ROCKY_COAST_R := 7
func _near_high(c: Vector2i, r: int) -> bool:
	for dx in range(-r, r + 1, 2):
		for dy in range(-r, r + 1, 2):
			if _hgt(c + Vector2i(dx, dy)) > BAND_HILL:
				return true
	return false

# Đất gần biển thành cát; đất trong 2 ô quanh sông, hồ thành cỏ rậm (rừng).
# Không đụng bãi mỏ, Tàn Tích và Trại.
# (2026-12-07) Bãi cát rộng SAND_REACH_MIN..MAX ô theo nhiễu, đo khoảng cách tròn: trước đây cố
# định 3 ô theo ô vuông 7x7 nên mép cát giáp rừng chạy thành đường thẳng dài.
const SAND_REACH_MIN := 2.5
const SAND_REACH_MAX := 7.5
func _shore_types(types: Dictionary, solid: Dictionary, sea: Dictionary, cells: Vector2i) -> void:
	var protected := [G.STONE, G.RUST, G.GOLD, G.RUIN]
	var reach_noise := FastNoiseLite.new()
	reach_noise.seed = 8123
	reach_noise.frequency = 0.14
	var r_max := ceili(SAND_REACH_MAX)
	var changes := {}
	for c in types:
		if solid.has(c) or types[c] in protected or Vector2(c).distance_to(CAMP_CELL) < 24.0:
			continue
		var near_sea := false
		var near_fresh := false
		var reach := lerpf(SAND_REACH_MIN, SAND_REACH_MAX, reach_noise.get_noise_2d(c.x, c.y) * 0.5 + 0.5)
		for dx in range(-r_max, r_max + 1):
			for dy in range(-r_max, r_max + 1):
				var n: Vector2i = c + Vector2i(dx, dy)
				if solid.get(n, -1) != G.WATER:
					continue
				if sea.has(n) and Vector2(dx, dy).length() <= reach:
					near_sea = true
				elif not sea.has(n) and maxi(absi(dx), absi(dy)) <= 2:
					near_fresh = true
		# (2026-11-24, sửa) Bờ theo dải độ cao: đất cao giáp biển là bờ đá/sỏi, không phải cát;
		# bờ sông, hồ trên núi (đồi, đá, tuyết, rừng thông) giữ nền của dải, chỉ đất thấp mới cỏ rậm.
		var hc := _hgt(c)
		var rocky_coast: bool = (near_sea or types[c] == G.SAND) and _near_high(c, ROCKY_COAST_R)
		if rocky_coast:
			changes[c] = G.STONE
		elif near_sea:
			changes[c] = G.SAND
		elif near_fresh and hc <= BAND_PINE:
			changes[c] = G.FOREST
		elif types[c] == G.SAND:
			# Cát ngoài tầm biển (dải cát theo độ cao, ranh khung Rừng Nguyệt Ảnh cũ) thành nền
			# xanh chiếm nhiều nhất quanh 7x7 ô (để nối vào mảng bên cạnh, không thành dải cỏ
			# mỏng bị bước gộp mảng nhỏ trả về cát).
			changes[c] = _green_around(types, solid, c)
	for c in changes:
		types[c] = changes[c]

func _green_around(types: Dictionary, solid: Dictionary, c: Vector2i) -> int:
	var forest := 0
	var grass := 0
	for dx in range(-3, 4):
		for dy in range(-3, 4):
			var n := c + Vector2i(dx, dy)
			if solid.has(n):
				continue
			match types.get(n, -1):
				G.FOREST: forest += 1
				G.GRASS: grass += 1
	return G.FOREST if forest > grass else G.GRASS

# Chỗ đặt vật nhặt được: ngoài Trại (tài nguyên trong Trại không hồi), xa mép mây,
# không sát cây, vật cản, đường mòn, và chỗ có người/quái/tài nguyên.
# (2026-11-24) locked: nếu có, cho đặt sẵn sâu trong vùng khóa (lớp Locked chặn tới khi mở vùng),
# vẫn tránh dải sát mép mây ở cả hai phía.
func _pickup_spot_ok(c: Vector2i, solid: Dictionary, trail: Dictionary, avoid: Array[Vector2i], trees: Dictionary, locked: Dictionary = {}) -> bool:
	var ev := _edge_value(c)
	var deep_locked := locked.has(c) and ev > LOCKED_PICKUP_EDGE
	if Vector2(c).distance_to(CAMP_CELL) < PEBBLE_CAMP_CLEAR or (ev > 0.8 and not deep_locked):
		return false
	if _near_any(trees, c, 2) or _near_any(solid, c, 1) or _near_any(trail, c, 1):
		return false
	for p in avoid:
		if absi(p.x - c.x) <= 2 and absi(p.y - c.y) <= 2:
			return false
	return true

const LOCKED_PICKUP_EDGE := 1.2

# Loại tài nguyên núi ở ô (chỉ ngoài khung Rừng Nguyệt Ảnh cũ), "" nếu không có.
func _mountain_resource(c: Vector2i, t: int) -> String:
	if Rect2i(Vector2i.ZERO, OLD_FOREST_CELLS).has_point(c):
		return ""
	var r := _h(c.x, c.y, 621)
	var hc := _hgt(c)
	match t:
		G.DIRT, G.GRASS, G.FOREST:
			if hc > BAND_HILL and hc <= BAND_ROCK:
				if r < 0.008: return "rock"
				if r < 0.011: return "iron"
		G.STONE:
			if hc > BAND_ROCK:
				if r < 0.008: return "iron"
				if r < 0.0105: return "gold"
		G.SNOW:
			if r < 0.025: return "silver"
			if r < 0.09: return "snow_herb"
	return ""

# Cây dừa: trên cát giáp biển, thưa (cách nhau ≥ 6 ô), không ở mũi đất hẹp (quanh 7x7 ô phải
# có đủ đất), tránh đường mòn, cây, chỗ có người/quái/tài nguyên.
func _pick_palm(c: Vector2i, t: int, solid: Dictionary, sea: Dictionary, trail: Dictionary, avoid: Array[Vector2i], palms: Dictionary, trees: Dictionary) -> bool:
	if t != G.SAND or _h(c.x, c.y, 631) >= 0.035 or _near_any(palms, c, 6):
		return false
	if not _near_any(sea, c, 3) or _near_any(solid, c, 1) or _near_any(trail, c, 2) or _near_any(trees, c, 3):
		return false
	# Không mọc ở bờ biển dưới chân núi (phía bắc lạnh).
	if _near_high(c, 14):
		return false
	var land := 0
	for dx in range(-3, 4):
		for dy in range(-3, 4):
			if not solid.has(c + Vector2i(dx, dy)):
				land += 1
	if land < 30:
		return false
	for p in avoid:
		if absi(p.x - c.x) <= 2 and absi(p.y - c.y) <= 2:
			return false
	return true

# Cánh đồng hoa: hình bầu dục mép lượn trong FLOWER_FIELD, chỉ trên đất (không nước, đường).
func _flower_field(solid: Dictionary, types: Dictionary, trail: Dictionary) -> Dictionary:
	var out := {}
	var area := FLOWER_FIELD.grow_individual(0, 0, FLOWER_FIELD_EAST, 0)
	var center := Vector2(area.get_center())
	var radius := Vector2(area.size) * 0.5
	for x in range(area.position.x - 1, area.end.x + 1):
		for y in range(area.position.y - 1, area.end.y + 1):
			var c := Vector2i(x, y)
			var d := ((Vector2(c) + Vector2(0.5, 0.5) - center) / radius).length() + (_h(x, y, 641) - 0.5) * 0.25
			if d < 1.0 and types.has(c) and not solid.has(c) and not trail.has(c) and types[c] in [G.GRASS, G.FOREST]:
				out[c] = true
	return out

# (2026-12-08) Khoảng cách tối thiểu (ô, theo 8 hướng) tới đường mòn: vật nhỏ 1 ô (chừa 1 ô trống),
# cây/tảng đá/quặng 2x2 và cây dừa tán to 2 ô (gốc cách đường 3 ô, tán không chạm ô sát đường).
const TRAIL_GAP_SMALL := 1
const TRAIL_GAP_BIG := 2
func _near_trail(c: Vector2i, trail: Dictionary, r: int) -> bool:
	for dx in range(-r, r + 1):
		for dy in range(-r, r + 1):
			if trail.has(c + Vector2i(dx, dy)):
				return true
	return false

# Vùng không trồng cây quanh đồng hoa.
func _grow_keep_clear(field: Dictionary) -> Dictionary:
	var out := {}
	for c in field:
		for dx in range(-2, 3):
			for dy in range(-1, 3):
				out[c + Vector2i(dx, dy)] = true
	return out

# Bố cục đồng hoa trước khi sửa 2026-12-08 (bầu dục FLOWER_FIELD + dải hai bên đường Trại lên).
# Chỉ dùng giữ thứ tự xáo cây trong _plan_trees, không vẽ ra bản đồ.
func _flower_field_layout_2026_12_08(solid: Dictionary, types: Dictionary, trail: Dictionary) -> Dictionary:
	var out := {}
	var center := Vector2(FLOWER_FIELD.get_center())
	var radius := Vector2(FLOWER_FIELD.size) * 0.5
	for x in range(FLOWER_FIELD.position.x - 1, FLOWER_FIELD.end.x + 1):
		for y in range(FLOWER_FIELD.position.y - 1, FLOWER_FIELD.end.y + 1):
			var c := Vector2i(x, y)
			var d := ((Vector2(c) + Vector2(0.5, 0.5) - center) / radius).length() + (_h(x, y, 641) - 0.5) * 0.25
			if d < 1.0 and types.has(c) and not solid.has(c) and not trail.has(c) and types[c] in [G.GRASS, G.FOREST]:
				out[c] = true
	for t in trail:
		if not Rect2i(36, 19, 21, 20).has_point(t):
			continue
		for dx in range(-3, 4):
			for dy in range(-3, 4):
				var c: Vector2i = t + Vector2i(dx, dy)
				var reach := 2.0 + _h(c.x / 2, c.y / 2, 642) * 1.5
				if Vector2(dx, dy).length() <= reach and types.has(c) and not solid.has(c) and not trail.has(c) and types[c] in [G.GRASS, G.FOREST]:
					out[c] = true
	return out

# Ghi vật nhặt được (hòn đá, bụi thảo dược) thành điểm tài nguyên (resource_node.tscn)
# dưới một node của world_map.tscn. node_id theo ô nên save giữ đúng cái đã nhặt.
func _write_pickups(map_root: Node, holder_name: String, cells_set: Dictionary, kind: String, resource: StringName, amount := 1) -> void:
	var old := map_root.get_node_or_null(holder_name)
	if old:
		map_root.remove_child(old)
		old.free()
	var holder := Node2D.new()
	holder.name = holder_name
	map_root.add_child(holder)
	holder.owner = map_root
	var res_scene := load("res://scenes/resource_node.tscn") as PackedScene
	var keys := cells_set.keys()
	keys.sort()
	for c in keys:
		var node := res_scene.instantiate()
		node.name = "%s_%d_%d" % [kind.capitalize(), c.x, c.y]
		node.position = Vector2(c) * T + Vector2(8, 10)
		node.set("node_id", StringName("%s_%d_%d" % [kind, c.x, c.y]))
		node.set("node_type", kind)
		node.set("resource_id", resource)
		node.set("yield_amount", amount)
		holder.add_child(node)
		node.owner = map_root

func _in_map(c: Vector2i, cells: Vector2i) -> bool:
	return Rect2i(_o, cells).has_point(c)

# Khoảng cách (ô) tới mép khung bản đồ.
func _border(c: Vector2i, cells: Vector2i) -> int:
	var rel := c - _o
	return mini(mini(rel.x, cells.x - 1 - rel.x), mini(rel.y, cells.y - 1 - rel.y))

# Gần mép vùng chơi thì rừng dày: bản đồ cũ dùng hình bầu dục, bản đồ mở rộng dùng mặt nạ.
func _edge_value(c: Vector2i) -> float:
	if _o == Vector2i.ZERO:
		return _shape_value(c)
	return load(TERRAIN_SCRIPT).play_shape_value(Vector2(c) * T + Vector2(8, 8))

func _mask(c: Vector2i, test: Callable) -> int:
	var mask := 0
	var dirs := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
	for i in 4:
		if test.call(c + dirs[i]):
			mask |= 1 << i
	return mask

# (2026-11-24) Lớp Locked: ô chưa mở, tile VOID trong suốt có va chạm (lớp 1), đè lên
# địa hình thật. Đặt ngay sau Obstacles.
func _write_locked(map_root: Node, ground: TileMapLayer, locked: Dictionary) -> void:
	var obstacles := map_root.get_node("Obstacles") as TileMapLayer
	var layer := _ensure_layer(map_root, "Locked", obstacles.get_index() + 1, 0)
	layer.tile_set = ground.tile_set
	layer.clear()
	for c in locked:
		layer.set_cell(c, 0, Vector2i(2, ROW_BRIDGE))

func _ensure_layer(map_root: Node, layer_name: String, index: int, z: int) -> TileMapLayer:
	var layer := map_root.get_node_or_null(layer_name) as TileMapLayer
	if not layer:
		layer = TileMapLayer.new()
		layer.name = layer_name
		map_root.add_child(layer)
		layer.owner = map_root
	if index >= 0:
		map_root.move_child(layer, index)
	layer.z_index = z
	return layer

func _build_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(T, T)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(0, "ground")
	ts.set_custom_data_layer_type(0, TYPE_INT)
	var src := TileSetAtlasSource.new()
	src.resource_name = "Tile Shiroi (tools/gen_world_art.gd)"
	src.texture = load(TILE_PNG)
	src.texture_region_size = Vector2i(T, T)
	ts.add_source(src, 0)
	var full := PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)])
	for row in range(0, 11):
		for col in 8:
			_tile(src, Vector2i(col, row), row, row == G.WATER or row == G.CLIFF, full)
	for col in 8:
		_tile(src, Vector2i(col, ROW_SNOW), G.SNOW, false, full)
	for col in 16:
		_tile(src, Vector2i(col, ROW_WATER), G.WATER, true, full)
		_tile(src, Vector2i(col, ROW_CLIFF), G.CLIFF, true, full)
		_tile(src, Vector2i(col, ROW_FRINGE), -1, false, full)
		_tile(src, Vector2i(col, ROW_TRAIL), -1, false, full)
		_tile(src, Vector2i(col, ROW_DECO), -1, false, full)
		_tile(src, Vector2i(col, ROW_BANK), G.WATER, true, full)
		_tile(src, Vector2i(col, ROW_FRINGE_FOREST), -1, false, full)
		for row in [34, 35, 37, 38, 39, 40]:
			_tile(src, Vector2i(col, row), G.CLIFF, true, full)
	_tile(src, Vector2i(0, ROW_CLIFF_SHADOW), -1, false, full)
	for col in [TREE.OAK, TREE.PINE, TREE.MOON, TREE.DEAD]:
		var coords := Vector2i(col, ROW_TREE)
		src.create_tile(coords, Vector2i(2, 2))
		var td := src.get_tile_data(coords, 0)
		td.set_custom_data("ground", -1)
		# Gốc cây nằm ở mép dưới ô được đặt.
		td.texture_origin = Vector2i(0, 8)
		_tree_offsets(src, coords, Vector2i(0, 8))
	for col in 16:
		_tile(src, Vector2i(col, ROW_TALL), -1, false, full)
		_tile(src, Vector2i(col, ROW_BARE), -1, false, full)
		_tile(src, Vector2i(col, ROW_MEADOW), -1, false, full)
		_tile(src, Vector2i(col, ROW_HIGHLAND), G.CLIFF, true, full)
	for kind in BIG_SHADES:
		_big_tile(src, Vector2i(kind, ROW_BIGTREE), Vector2i(3, 3), Vector2i(0, 16))
		_tree_offsets(src, Vector2i(kind, ROW_BIGTREE), Vector2i(0, 16))
	_big_tile(src, PALM_TILE, Vector2i(2, 3), Vector2i(0, 16))
	_tree_offsets(src, PALM_TILE, Vector2i(0, 16))
	_big_tile(src, Vector2i(P.BOULDER, ROW_PROPS), Vector2i(2, 2), Vector2i(0, 8))
	_big_tile(src, Vector2i(P.BUSH2, ROW_PROPS), Vector2i(2, 2), Vector2i(0, 8))
	_big_tile(src, Vector2i(P.LOG, ROW_PROPS), Vector2i(2, 1), Vector2i(0, 0))
	_tile(src, Vector2i(0, ROW_BRIDGE), -1, false, full)
	_tile(src, Vector2i(1, ROW_BRIDGE), -1, false, full)
	# Ô ngoài vùng chơi: trong suốt, chặn đường (mây đen che bên trên).
	_tile(src, Vector2i(2, ROW_BRIDGE), G.VOID, true, full)
	for col in [P.STUMP, P.FERN, P.MOSSROCK, P.SHROOMS]:
		_tile(src, Vector2i(col, ROW_PROPS), -1, false, full)
	_tile(src, SIGNPOST_TILE, -1, false, full)
	_tile(src, SHELL_TILE, -1, false, full)
	_tile(src, GRAVEL_TILE, -1, false, full)
	return ts

# Ô thay thế 1..4 của cây: cùng hình, lệch vài điểm ảnh (TREE_OFFSETS) để cây không thẳng hàng.
func _tree_offsets(src: TileSetAtlasSource, coords: Vector2i, origin: Vector2i) -> void:
	for off in TREE_OFFSETS:
		var alt := src.create_alternative_tile(coords)
		var td := src.get_tile_data(coords, alt)
		td.set_custom_data("ground", -1)
		td.texture_origin = origin + off

func _big_tile(src: TileSetAtlasSource, coords: Vector2i, size: Vector2i, origin: Vector2i) -> void:
	src.create_tile(coords, size)
	var td := src.get_tile_data(coords, 0)
	td.set_custom_data("ground", -1)
	td.texture_origin = origin

func _tile(src: TileSetAtlasSource, coords: Vector2i, ground_type: int, blocks: bool, shape: PackedVector2Array) -> void:
	src.create_tile(coords)
	var td := src.get_tile_data(coords, 0)
	td.set_custom_data("ground", ground_type)
	if blocks:
		td.add_collision_polygon(0)
		td.set_collision_polygon_points(0, 0, shape)

# Ô có người, quái, tài nguyên, công trình... để không đặt cây che lên.
func _gameplay_cells() -> Array[Vector2i]:
	var main := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	var result: Array[Vector2i] = []
	var terrain := main.get_node("Environment/Terrain")
	for node in main.find_children("*", "Node2D", true, false):
		var n := node as Node2D
		if terrain.is_ancestor_of(n) or n == terrain or n.name in ["Walls", "Zones", "Environment"] or n.get_parent().name in ["Walls", "Zones"]:
			continue
		result.append(Vector2i((n.global_position / float(T)).floor()))
	main.queue_free()
	await process_frame
	return result

func _trails(cells: Vector2i, solid: Dictionary, types: Dictionary) -> Dictionary:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(_o, cells)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for c in solid:
		grid.set_point_solid(c, true)
	for x in range(_o.x, _o.x + cells.x):
		for y in range(_o.y, _o.y + cells.y):
			grid.set_point_weight_scale(Vector2i(x, y), 1.0 + _h(x / 3, y / 3, 211) * 2.5)
	# Trại nối ra các khu; sông chỉ qua được ở cầu nên đường mòn tự đi qua cầu.
	var hub := Vector2i(56, 37)
	var routes := [
		[hub, Vector2i(95, 12)],    # Khu Rừng
		[hub, Vector2i(40, 70)],    # rừng phía tây nam, qua cầu
		[hub, Vector2i(85, 80)],    # rừng phía nam, qua cầu
		[hub, Vector2i(100, 33)],   # Mỏ Sắt
		[Vector2i(100, 33), Vector2i(137, 31)],  # Mỏ Vàng
		[Vector2i(95, 12), Vector2i(135, 10)],   # Mỏ Đá
		# (2026-11-24) Tới tận nền Tàn Tích qua khe cổng (trước dừng giữa rừng ở (133, 43)).
		[Vector2i(100, 33), Vector2i(133, 51)],  # Cổng Tàn Tích
		[hub, Vector2i(40, 22)],    # chỗ người chơi xuất phát
	]
	var trail := {}
	for route in routes:
		for i in route.size() - 1:
			var from: Vector2i = route[i]
			var to: Vector2i = route[i + 1]
			if grid.is_point_solid(from) or grid.is_point_solid(to):
				continue
			for p in grid.get_id_path(from, to):
				for d in [Vector2i.ZERO]:
					var q: Vector2i = p + d
					if types.has(q) and not solid.has(q) and types[q] in [G.GRASS, G.FOREST]:
						trail[q] = true
	# (2026-11-24) Đường cắt ngang góc bãi mỏ để lại mẩu lẻ 1-2 ô (trông như đường nối chéo,
	# hở góc): bỏ các mẩu đó.
	var seen := {}
	for c in trail.keys():
		if seen.has(c):
			continue
		var part := _flood(c, trail)
		seen.merge(part)
		if part.size() <= 2:
			for p in part:
				trail.erase(p)
	return trail

# (2026-12-08) Cầu nào cũng có đường mòn đi qua (chủ dự án yêu cầu): xét cầu từ gần Trại ra xa,
# mỗi đầu cầu chưa có đường gần thì tìm ô đường mòn gần nhất (BFS, không đi qua cầu) rồi nối bằng
# A* có trọng số nhiễu như _trails (được đi qua cầu khác). Cầu vừa nối thành mạng đường cho cầu
# sau; vùng chỉ ra được qua chính cầu đó thì kéo đoạn đường ngắn vào đất. Khác 8 tuyến cố định,
# đường tới cầu được đi vào vùng chưa mở (cầu ở đó vẫn cần đường khi mở ra). Đầu cầu không tới được
# đường nào (đất bị nhốt) thì bỏ qua.
func _trail_to_bridges(cells: Vector2i, solid: Dictionary, types: Dictionary, trail: Dictionary, map_root: Node, bridge_cells: Dictionary, skip_bridges: Array[Vector2i]) -> void:
	var region := Rect2i(_o, cells)
	var grid := AStarGrid2D.new()
	grid.region = region
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for c in solid:
		if region.has_point(c):
			grid.set_point_solid(c, true)
	for x in range(_o.x, _o.x + cells.x):
		for y in range(_o.y, _o.y + cells.y):
			grid.set_point_weight_scale(Vector2i(x, y), 1.0 + _h(x / 3, y / 3, 211) * 2.5)
	# Không cắt ngang cánh đồng hoa (đường mòn cũ dừng ở mép đông của nó).
	var field_block := FLOWER_FIELD.grow(1)
	for x in range(field_block.position.x, field_block.end.x):
		for y in range(field_block.position.y, field_block.end.y):
			if region.has_point(Vector2i(x, y)) and not trail.has(Vector2i(x, y)):
				grid.set_point_solid(Vector2i(x, y), true)
	var hub := Vector2i(56, 37)
	var groups := _bridge_groups(map_root)
	groups.sort_custom(func(p, q): return (p["cells"][0] - hub).length_squared() < (q["cells"][0] - hub).length_squared())
	var dirs := [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
	var added := 0
	var linked := 0
	var stubs := 0
	for g in groups:
		if (g["cells"] as Array).any(func(c): return skip_bridges.has(c)):
			continue
		var ew: bool = g["ew"]
		var bm: int = (int(g["b0"]) + int(g["b1"])) / 2
		var own_bridge := {}
		for c in g["cells"]:
			grid.set_point_solid(c, true)
			own_bridge[c] = true
		var own := {}
		for end in [[int(g["a0"]) - 1, -1], [int(g["a1"]) + 1, 1]]:
			var start := _from_ab(end[0], bm, ew)
			var tries := 0
			while tries < 3 and (not types.has(start) or solid.has(start) or bridge_cells.has(start)):
				start = _from_ab(end[0] + end[1] * (tries + 1), bm, ew)
				tries += 1
			if not region.has_point(start) or not types.has(start) or solid.has(start) or bridge_cells.has(start):
				continue
			var near := false
			for dx in range(-2, 3):
				for dy in range(-2, 3):
					if trail.has(start + Vector2i(dx, dy)):
						near = true
			if near:
				continue
			# BFS tới ô đường mòn gần nhất (không tính đường vừa đắp cho đầu kia của chính cầu này).
			var seen := {start: true}
			var queue: Array[Vector2i] = [start]
			var target := Vector2i(-99999, -99999)
			var i := 0
			while i < queue.size():
				var c: Vector2i = queue[i]
				i += 1
				if trail.has(c) and not own.has(c):
					target = c
					break
				for d in dirs:
					var n: Vector2i = c + d
					# Được đi qua cầu khác (ô cầu chính cầu này đã chặn bằng own_bridge).
					if seen.has(n) or not region.has_point(n) or not types.has(n) or solid.has(n) or own_bridge.has(n) or (field_block.has_point(n) and not trail.has(n)):
						continue
					seen[n] = true
					queue.append(n)
			if target.x == -99999:
				# Vùng đất chỉ ra được qua chính cầu này: kéo đường thẳng vào đất liền tối đa 10 ô.
				var step: Vector2i = _from_ab(int(end[1]), 0, ew)
				var p := start
				for k in 10:
					if not types.has(p) or solid.has(p) or bridge_cells.has(p) or not types[p] in [G.GRASS, G.FOREST]:
						break
					trail[p] = true
					added += 1
					p += step
				stubs += 1
				continue
			for p in grid.get_id_path(start, target):
				if types.has(p) and not solid.has(p) and not bridge_cells.has(p) and types[p] in [G.GRASS, G.FOREST] and not trail.has(p):
					trail[p] = true
					own[p] = true
					added += 1
			linked += 1
		for c in g["cells"]:
			grid.set_point_solid(c, false)
	print("Đường mòn tới cầu: nối ", linked, " đầu cầu, ", stubs, " đầu kéo đoạn ngắn, thêm ", added, " ô (", groups.size(), " cầu)")

func _pick_deco(t: int, x: int, y: int) -> int:
	var r := _h(x, y, 221)
	var k := _h(x, y, 222)
	match t:
		G.GRASS:
			# (2026-12-08) Chủ dự án thấy đốm hoa "+" như lấp lánh: hoa trên cỏ 3,5% → 1,5% ô, bớt hoa trắng.
			if r < 0.015: return [D.FLOWER_MOON, D.FLOWER_RED, D.FLOWER_YELLOW, D.FLOWER_PURPLE][int(k * 4)]
			if r < 0.035: return -1
			if r < 0.065: return D.TUFT
			# (2026-11-17) Không rải đá trang trí trên cỏ, đất: hòn đá nhỏ ở đó đều nhặt được.
			# Bỏ cả bụi xanh nhỏ (D.BUSH) theo yêu cầu chủ dự án.
		G.FOREST:
			if r < 0.03: return D.MUSHROOM
			if r < 0.07: return D.LEAVES
			if r < 0.08: return D.FLOWER_MOON
		G.STONE:
			if r < 0.05: return D.ROCK
			if r < 0.08: return D.PEBBLE
		G.RUST:
			if r < 0.05: return D.ORE
			if r < 0.07: return D.PEBBLE
		G.GOLD:
			# (2026-11-17) Bỏ tinh thể xanh (D.CRYSTAL).
			if r < 0.03: return D.ROCK
		G.MUD:
			if r < 0.07: return D.REEDS
			if r < 0.09: return D.MUSHROOM
		G.SAND:
			# (2026-11-21) Bãi cát không cây: sỏi (GRAVEL_TILE, chọn ở _paint) và ít đá nhỏ.
			if r < 0.03: return D.PEBBLE
			if r < 0.045: return D.ROCK
		G.RUIN:
			if r < 0.03: return D.PILLAR
			if r < 0.07: return D.CHIP
	return -1

# (2026-11-24, sửa) Cây không mọc đều như lưới: chọn chỗ ứng viên theo mật độ (cụm cây
# theo nhiễu, thưa dần ra mép cụm), xét theo thứ tự ngẫu nhiên, mỗi cây cách cây khác
# 3-5 ô (giữa cụm 3 ô, mép cụm xa hơn); trộn cây to 3x3 với cây nhỏ 2x2 (hàng 16), lệch
# vài điểm ảnh (ô thay thế có texture_origin khác). Tán vẫn không che nhau (cách nhau ≥ 3 ô).
# Trả về {ô: [tọa độ atlas, ô thay thế]}.
const TREE_OFFSETS: Array[Vector2i] = [Vector2i(3, 1), Vector2i(-3, 2), Vector2i(2, -2), Vector2i(-2, -1)]
func _plan_trees(cells: Vector2i, solid: Dictionary, trail: Dictionary, avoid: Array[Vector2i], types: Dictionary, keep_clear: Dictionary, shuffle_block: Dictionary, legacy_trail: Dictionary, legacy_types: Dictionary) -> Dictionary:
	var candidates: Array[Vector2i] = []
	for x in range(_o.x, _o.x + cells.x):
		for y in range(_o.y, _o.y + cells.y):
			var c := Vector2i(x, y)
			if solid.has(c) or legacy_trail.has(c) or shuffle_block.has(c):
				continue
			if _pick_tree(c, legacy_types[c], cells, solid, legacy_trail, avoid, {}, legacy_types) >= 0:
				candidates.append(c)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261124
	for i in range(candidates.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := candidates[i]
		candidates[i] = candidates[j]
		candidates[j] = tmp
	var planned := {}
	for c in candidates:
		# Danh sách xáo theo bố cục cũ; ô nay là đường, sát đồng hoa hoặc không hợp cây thì bỏ.
		if keep_clear.has(c) or _near_trail(c, trail, TRAIL_GAP_BIG) or _pick_tree(c, types[c], cells, solid, trail, avoid, {}, types) < 0:
			continue
		var g := _grove_strength(c)
		var spacing := 3 + int(_h(c.x, c.y, 233) * 3.0 * (1.0 - g))
		if _near_any(planned, c, spacing - 1):
			continue
		var t: int = types[c]
		var kind := _pick_tree(c, t, cells, solid, trail, avoid, {}, types)
		var coords := _tree_coords(kind, c.x, c.y)
		var k := _h(c.x, c.y, 234)
		if kind == TREE.DEAD:
			pass
		elif _is_pine(c, t):
			coords = Vector2i(TREE.PINE, ROW_TREE)
		elif k < 0.35:
			coords = Vector2i(TREE.MOON, ROW_TREE)
		var alt := int(_h(c.x, c.y, 235) * (TREE_OFFSETS.size() + 1))
		planned[c] = [coords, alt]
	# (2026-12-07) Chủ dự án bỏ cây tán xám nhỏ (TREE.MOON): xóa sau khi xếp chỗ để các cây
	# khác giữ nguyên vị trí (rừng thưa đi, không thay cây khác vào).
	for c in planned.keys():
		if planned[c][0] == Vector2i(TREE.MOON, ROW_TREE):
			planned.erase(c)
	return planned

func _grove_strength(c: Vector2i) -> float:
	if not _grove_noise:
		_grove(c)
	return smoothstep(-0.25, 0.45, _grove_noise.get_noise_2d(c.x, c.y))

func _pick_tree(c: Vector2i, t: int, cells: Vector2i, solid: Dictionary, trail: Dictionary, avoid: Array[Vector2i], trees: Dictionary, types_ref: Dictionary) -> int:
	var border := _border(c, cells)
	var chance := 0.0
	# Rừng dày ở dải sát mép mây; sâu trong vùng chưa mở thì mật độ thường (2026-11-24).
	var ev := _edge_value(c)
	var near_edge := ev > 0.62 and ev < 1.4
	match t:
		G.GRASS: chance = 0.32 if near_edge else 0.012
		G.FOREST: chance = 0.3 if near_edge else 0.2
		G.MUD: chance = 0.03
		G.RUIN: chance = 0.01
	if t != G.MUD and t != G.RUIN:
		chance *= 0.25 + 2.4 * _grove_strength(c)
	if _h(c.x, c.y, 231) >= chance:
		return -1
	# Chừa đường mòn, vật cản, cây khác, nền đất căn cứ và chỗ có người/quái/tài nguyên.
	for dx in range(-2, 3):
		for dy in range(-2, 3): # tán 3x3: cây cách nhau 3 ô mới không che nhau
			var n := c + Vector2i(dx, dy)
			if absi(dx) <= 1 and (solid.has(n) or trail.has(n)):
				return -1
			# (2026-11-21) Tán cây không phủ lên bãi cát.
			if absi(dx) <= 1 and absi(dy) <= 1 and types_ref.get(n, -1) == G.SAND:
				return -1
			if trees.has(n) or (types_ref.get(n, -1) == G.DIRT):
				return -1
	for p in avoid:
		if absi(p.x - c.x) <= 3 and absi(p.y - c.y) <= 3:
			return -1
	var k := _h(c.x, c.y, 232)
	match t:
		G.MUD, G.RUIN:
			return TREE.DEAD
		G.FOREST:
			return TREE.MOON if k < 0.3 else (TREE.PINE if k < 0.6 else TREE.OAK)
	return TREE.MOON if k < 0.2 else (TREE.OAK if k < 0.75 else TREE.PINE)

# Bo góc và làm lởm chởm mép hồ chữ nhật: chỉ bớt nước ở mép, không thêm vật cản.
func _round_water(solid: Dictionary, cells: Vector2i) -> void:
	var dirs := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
	for pass_index in 2:
		var remove: Array[Vector2i] = []
		for c in solid:
			if solid[c] != G.WATER:
				continue
			var land: Array[int] = []
			for i in 4:
				var n: Vector2i = c + dirs[i]
				var inside := _in_map(n, cells)
				if inside and solid.get(n, -1) != G.WATER:
					land.append(i)
			var corner := land.size() == 2 and (land[1] - land[0]) % 2 == 1
			if land.size() >= 3 or corner or (pass_index == 0 and land.size() == 1 and _h(c.x, c.y, 241) < 0.3):
				remove.append(c)
		for c in remove:
			solid.erase(c)

# Ô đất sát hồ còn mang loại nền cũ dưới nước (thường là cỏ) thì lấy theo đa
# số ô xung quanh, để không có viền cỏ lạc giữa đầm bùn hay bãi cát.
func _blend_shore(types: Dictionary, solid: Dictionary, cells: Vector2i) -> void:
	for _pass in 3:
		_blend_shore_once(types, solid, cells)

func _blend_shore_once(types: Dictionary, solid: Dictionary, cells: Vector2i) -> void:
	for x in range(_o.x, _o.x + cells.x):
		for y in range(_o.y, _o.y + cells.y):
			var c := Vector2i(x, y)
			if solid.has(c):
				continue
			var counts := {}
			var near_water := false
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					var n := c + Vector2i(dx, dy)
					if n == c or not types.has(n):
						continue
					if solid.get(n, -1) == G.WATER:
						near_water = true
					elif not solid.has(n):
						counts[types[n]] = counts.get(types[n], 0) + 1
			if not near_water:
				continue
			for t in counts:
				if t != types[c] and counts[t] >= 3 and counts[t] > counts.get(types[c], 0):
					types[c] = t
					break

# ================================================================ bộ hình v2
# Địa hình không còn một màu: mảng cỏ cao, đất trống, đồng hoa (lớp Blend),
# gò đất cao có vách (lớp Obstacles), cây to 3x3, tảng đá, bụi, gốc, khúc gỗ.

func _put(o: Vector2i, w: int, h: int, x: int, y: int, c: Color) -> void:
	if x < 0 or y < 0 or x >= w or y >= h:
		return
	var dst := _img.get_pixel(o.x + x, o.y + y)
	_img.set_pixel(o.x + x, o.y + y, c if c.a >= 1.0 else dst.blend(c))

# Hình mảng nối liền với ô bên cạnh theo mặt nạ; góc cũng lấp khi hai cạnh kề đều nối.
func _patch_shape(mask: int, x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= T or y >= T:
		return false
	var lo := 2
	var hi := 13
	var in_x := x >= lo and x <= hi
	var in_y := y >= lo and y <= hi
	if in_x and in_y: return true
	var n := y < lo
	var s := y > hi
	var w := x < lo
	var e := x > hi
	if n and in_x: return mask & 1 != 0
	if s and in_x: return mask & 4 != 0
	if w and in_y: return mask & 8 != 0
	if e and in_y: return mask & 2 != 0
	if n and e: return mask & 1 != 0 and mask & 2 != 0
	if s and e: return mask & 4 != 0 and mask & 2 != 0
	if s and w: return mask & 4 != 0 and mask & 8 != 0
	if n and w: return mask & 1 != 0 and mask & 8 != 0
	return false

func _patch(o: Vector2i, mask: int, kind: int) -> void:
	for y in T:
		for x in T:
			if not _patch_shape(mask, x, y):
				continue
			var border := false
			for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var q: Vector2i = Vector2i(x, y) + d
				var leaves := q.x < 0 or q.y < 0 or q.x >= T or q.y >= T
				if not leaves and not _patch_shape(mask, q.x, q.y):
					border = true
			var r := _h(o.x + x, o.y + y, 301 + kind)
			if border and r > 0.5:
				continue
			var c := Color.WHITE
			match kind:
				ROW_TALL:
					c = [Color(0.29, 0.50, 0.23), Color(0.31, 0.53, 0.24), Color(0.27, 0.48, 0.22)][mini(int(r * 3), 2)]
					# Lá cỏ cao: sọc dọc, đầu lá sáng.
					var blade := (x + int(_h(x, 0, 302) * 3)) % 4 == 0 and _h(x, y, 304) > 0.35
					if blade:
						c = Color(0.40, 0.63, 0.29) if y % 5 == 0 else Color(0.23, 0.42, 0.19)
				ROW_BARE:
					c = [Color(0.56, 0.44, 0.30), Color(0.52, 0.40, 0.27), Color(0.60, 0.48, 0.33)][mini(int(r * 3), 2)]
					if r > 0.93:
						c = GRASS_C[0]
					elif r < 0.05:
						c = Color(0.66, 0.62, 0.56)
				ROW_MEADOW:
					c = [Color(0.40, 0.64, 0.31), Color(0.44, 0.68, 0.33), Color(0.37, 0.60, 0.29)][mini(int(r * 3), 2)]
					if r > 0.95:
						c = [Color(0.88, 0.94, 1.0), Color(0.72, 0.55, 0.92), Color(1.0, 0.88, 0.40), Color(1.0, 0.70, 0.78)][mini(int(_h(x, y, 303) * 4), 3)]
			_px(o.x, o.y, x, y, c)

# Gò đất cao: mặt trên phủ cỏ, cạnh nam là vách đá dựng, các cạnh khác có mép đá.
func _highland(o: Vector2i, mask: int) -> void:
	for y in T:
		for x in T:
			var c: Color = _pick([Color(0.40, 0.63, 0.30), Color(0.37, 0.59, 0.28), Color(0.44, 0.67, 0.33)], _h(o.x + x, o.y + y, 311))
			if _h(o.x + x, o.y + y, 312) > 0.92:
				c = GRASS_DARK
			_px(o.x, o.y, x, y, c)
	if mask & 1:
		for x in T:
			_px(o.x, o.y, x, 0, Color(0.62, 0.60, 0.55))
			if _h(x, mask, 313) > 0.4:
				_px(o.x, o.y, x, 1, Color(0.50, 0.48, 0.44))
	for side in [8, 2]:
		if mask & side:
			for y in T:
				var x := 0 if side == 8 else T - 1
				_px(o.x, o.y, x, y, Color(0.42, 0.40, 0.37))
				_px(o.x, o.y, x + (1 if side == 8 else -1), y, Color(0.55, 0.53, 0.49))
	if mask & 4:
		for y in range(7, T):
			for x in T:
				var stripe := (x + int(_h(x, 7, 314) * 3)) % 5 == 0
				var c := Color(0.45, 0.42, 0.38) if not stripe else Color(0.33, 0.31, 0.28)
				if y == 7:
					c = Color(0.66, 0.63, 0.57)
				elif y >= T - 2:
					c = Color(0.22, 0.21, 0.19)
				elif y > 11 and not stripe:
					c = Color(0.39, 0.37, 0.34)
				_px(o.x, o.y, x, y, c)
		# Cỏ rủ xuống mép vách.
		for x in T:
			if _h(x, 9, 315) > 0.55:
				_px(o.x, o.y, x, 7, GRASS_C[2])
				if _h(x, 10, 315) > 0.6:
					_px(o.x, o.y, x, 8, GRASS_DARK)

# Tán lá nhiều chùm (kiểu RPG): mỗi chùm sáng trên trái, tối dưới phải,
# ranh chùm tối, viền ngoài đậm nhất. shades: viền, tối, giữa, sáng, rất sáng.
func _crown(o: Vector2i, w: int, h: int, center: Vector2, radius: Vector2, shades: Array, count: int, s: int) -> void:
	var blobs: Array[Vector3] = []
	for i in count:
		var a := _h(i, s, 321) * TAU
		var d := sqrt(_h(i, s, 322))
		var p := center + Vector2(cos(a) * radius.x, sin(a) * radius.y) * d * 0.78
		blobs.append(Vector3(p.x, p.y, 4.0 + _h(i, s, 323) * 3.0))
	blobs.append(Vector3(center.x, center.y - radius.y * 0.35, 6.0))
	# Chùm thấp hơn vẽ đè lên chùm cao hơn.
	blobs.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y < b.y)
	for y in h:
		for x in w:
			var top := -1
			for i in blobs.size():
				var b := blobs[i]
				if Vector2(x - b.x, y - b.y).length() <= b.z:
					top = i
			if top < 0:
				for b in blobs:
					if Vector2(x - b.x, y - b.y).length() <= b.z + 1.0:
						_put(o, w, h, x, y, shades[0])
						break
				continue
			var bt := blobs[top]
			var rel := Vector2(x - bt.x, y - bt.y) / bt.z
			var lit := -(rel.x + rel.y) * 0.7 - (float(y) - center.y) / radius.y * 0.45 + (_h(x, y, 324 + s) - 0.5) * 0.25
			var c: Color = shades[2]
			if rel.length() > 0.86:
				c = shades[1]
			elif lit > 0.75:
				c = shades[4]
			elif lit > 0.25:
				c = shades[3]
			elif lit < -0.45:
				c = shades[1]
			_put(o, w, h, x, y, c)

func _ellipse_shadow(o: Vector2i, w: int, h: int, center: Vector2, radius: Vector2, alpha: float) -> void:
	for y in h:
		for x in w:
			if pow((x - center.x) / radius.x, 2) + pow((y - center.y) / radius.y, 2) <= 1.0:
				_put(o, w, h, x, y, Color(0, 0, 0, alpha))

func _big_tree(o: Vector2i, shades: Array, s: int) -> void:
	var w := 48
	var h := 48
	_ellipse_shadow(o, w, h, Vector2(26, 44), Vector2(17, 4), 0.3)
	# Thân và rễ.
	for y in range(28, 46):
		var half := 3 + (2 if y > 42 else 0) + (1 if y > 44 else 0)
		for x in range(24 - half, 24 + half):
			var c := Color(0.40, 0.27, 0.16)
			if x < 24 - half + 2:
				c = Color(0.50, 0.35, 0.21)
			elif x >= 24 + half - 2:
				c = Color(0.27, 0.17, 0.10)
			if (y + x) % 7 == 0:
				c = c.darkened(0.15)
			_put(o, w, h, x, y, c)
	_crown(o, w, h, Vector2(24, 19), Vector2(19, 15), shades, 30, s)

func _props() -> void:
	# Tảng đá rêu 2x2.
	var o := _cell(P.BOULDER, ROW_PROPS)
	_ellipse_shadow(o, 32, 32, Vector2(17, 27), Vector2(14, 4), 0.3)
	for y in 32:
		for x in 32:
			var e := pow((x - 16) / 13.0, 2) + pow((y - 19) / 10.0, 2)
			if e > 1.0:
				continue
			var facet := int((x + y * 0.5) / 6.0) % 3
			var c: Color = [Color(0.56, 0.55, 0.53), Color(0.50, 0.49, 0.48), Color(0.61, 0.60, 0.58)][facet]
			if e > 0.8:
				c = Color(0.30, 0.30, 0.31)
			elif x + y < 26:
				c = c.lightened(0.15)
			elif x + y > 44:
				c = c.darkened(0.2)
			if y < 15 and _h(x / 2, y / 2, 331) > 0.55:
				c = Color(0.36, 0.56, 0.28) if _h(x, y, 332) > 0.3 else Color(0.28, 0.46, 0.22)
			_put(o, 32, 32, x, y, c)
	# Bụi cây 2x2 có hoa.
	o = _cell(P.BUSH2, ROW_PROPS)
	_ellipse_shadow(o, 32, 32, Vector2(17, 27), Vector2(13, 4), 0.3)
	_crown(o, 32, 32, Vector2(16, 19), Vector2(12, 8), [Color(0.10, 0.25, 0.11), Color(0.17, 0.38, 0.17), Color(0.25, 0.50, 0.22), Color(0.35, 0.62, 0.28), Color(0.50, 0.75, 0.36)], 12, 7)
	for i in 6:
		var p := Vector2i(8 + int(_h(i, 0, 333) * 16), 13 + int(_h(i, 1, 333) * 10))
		_put(o, 32, 32, p.x, p.y, Color(1.0, 0.85, 0.9))
		_put(o, 32, 32, p.x + 1, p.y, Color(0.95, 0.6, 0.7))
	# Gốc cây.
	o = _cell(P.STUMP, ROW_PROPS)
	_ellipse_shadow(o, 16, 16, Vector2(8, 13), Vector2(7, 2), 0.3)
	for y in range(5, 14):
		for x in range(3, 13):
			var top := pow((x - 7.5) / 5.0, 2) + pow((y - 6.0) / 2.2, 2) <= 1.0
			var body := y >= 6 and x >= 3 and x <= 12
			if top:
				var ring := int(Vector2(x - 7.5, (y - 6.0) * 2.2).length()) % 2 == 0
				_put(o, 16, 16, x, y, Color(0.80, 0.64, 0.42) if ring else Color(0.70, 0.54, 0.34))
			elif body:
				_put(o, 16, 16, x, y, Color(0.42, 0.28, 0.17) if x > 4 else Color(0.52, 0.36, 0.22))
	# Khúc gỗ nằm 2x1.
	o = _cell(P.LOG, ROW_PROPS)
	for y in range(5, 14):
		for x in range(4, 30):
			var c := Color(0.45, 0.30, 0.18)
			if y == 5 or y == 13:
				c = Color(0.28, 0.18, 0.11)
			elif y < 8:
				c = Color(0.56, 0.39, 0.24)
			if (x * 3 + y) % 11 == 0:
				c = c.darkened(0.2)
			_put(o, 32, 16, x, y, c)
	for y in range(5, 14):
		for x in range(2, 8):
			if pow((x - 5) / 3.0, 2) + pow((y - 9) / 4.5, 2) <= 1.0:
				var ring := int(Vector2((x - 5) * 1.5, y - 9).length()) % 2 == 0
				_put(o, 32, 16, x, y, Color(0.80, 0.64, 0.42) if ring else Color(0.66, 0.50, 0.32))
	for x in range(10, 24, 5):
		_put(o, 32, 16, x, 6, Color(0.36, 0.56, 0.28))
		_put(o, 32, 16, x + 1, 6, Color(0.30, 0.50, 0.24))
	# Dương xỉ.
	o = _cell(P.FERN, ROW_PROPS)
	for k in 5:
		var a := -PI * 0.9 + k * PI * 0.2
		for t in 7:
			var p := Vector2(8, 13) + Vector2(cos(a), sin(a)) * t
			_put(o, 16, 16, int(p.x), int(p.y), Color(0.30, 0.56, 0.26) if t < 5 else Color(0.45, 0.70, 0.34))
	# Đá rêu nhỏ.
	o = _cell(P.MOSSROCK, ROW_PROPS)
	_blob(o, 8, 10, 5, 4, Color(0.52, 0.51, 0.50), Color(0.66, 0.65, 0.63), Color(0.32, 0.32, 0.33))
	for x in range(5, 10):
		_px(o.x, o.y, x, 7, Color(0.36, 0.58, 0.28))
	# Cụm đá mỏ 2x2: đá nhiều mặt cắt, quặng lộ thành tinh thể khối (đá xám bạc, sắt cam, vàng).
	_ore_cluster(_cell(P.ORE_STONE, ROW_PROPS), [Color(0.44, 0.47, 0.54), Color(0.52, 0.55, 0.62), Color(0.60, 0.63, 0.70)], [Color(0.62, 0.68, 0.78), Color(0.86, 0.90, 0.96), Color(1.0, 1.0, 1.0)], 41)
	_ore_cluster(_cell(P.ORE_IRON, ROW_PROPS), [Color(0.25, 0.27, 0.32), Color(0.31, 0.33, 0.39), Color(0.38, 0.40, 0.46)], [Color(0.70, 0.32, 0.10), Color(0.95, 0.56, 0.18), Color(1.0, 0.80, 0.45)], 42)
	_ore_cluster(_cell(P.ORE_GOLD, ROW_PROPS), [Color(0.40, 0.34, 0.28), Color(0.48, 0.41, 0.33), Color(0.56, 0.48, 0.38)], [Color(0.72, 0.52, 0.10), Color(1.0, 0.82, 0.25), Color(1.0, 0.96, 0.62)], 43)
	# Cụm nấm nâu.
	o = _cell(P.SHROOMS, ROW_PROPS)
	for p in [Vector2i(5, 10), Vector2i(9, 12), Vector2i(11, 9)]:
		_px(o.x, o.y, p.x, p.y + 1, Color(0.90, 0.86, 0.78))
		for dx in range(-1, 2):
			_px(o.x, o.y, p.x + dx, p.y, Color(0.62, 0.42, 0.26))
		_px(o.x, o.y, p.x, p.y - 1, Color(0.70, 0.50, 0.32))

# (2026-11-24) Cây dừa 32x48 (2x3 ô): thân cong có đốt, tán lá xẻ rủ xuống, vài quả dưới tán.
func _palm(o: Vector2i) -> void:
	var w := 32
	var h := 48
	_ellipse_shadow(o, w, h, Vector2(15, 45), Vector2(9, 2.5), 0.3)
	var top := Vector2(19, 15)
	var base := Vector2(14, 46)
	for k in 32:
		var t := k / 31.0
		var p := base.lerp(top, t) + Vector2(sin(t * PI) * 3.0, 0)
		for dx in range(-2, 2):
			var c := Color(0.55, 0.40, 0.25) if dx < 0 else Color(0.42, 0.30, 0.19)
			if dx == -2:
				c = Color(0.64, 0.50, 0.33)
			if int(p.y) % 4 == 0:
				c = c.darkened(0.25)
			_put(o, w, h, int(p.x) + dx, int(p.y), c)
	var leaf_dark := Color(0.14, 0.36, 0.17)
	var leaf := Color(0.24, 0.52, 0.22)
	var leaf_light := Color(0.42, 0.68, 0.30)
	for f in 7:
		var a := -PI + f * (PI / 6.0) + (_h(f, 0, 401) - 0.5) * 0.3
		var length := 11.0 + _h(f, 1, 401) * 4.0
		for s in int(length):
			var t := s / length
			var p := top + Vector2(cos(a), sin(a) * 0.6) * s + Vector2(0, t * t * 7.0)
			_put(o, w, h, int(p.x), int(p.y), leaf if t < 0.7 else leaf_dark)
			_put(o, w, h, int(p.x), int(p.y) - 1, leaf_light if t < 0.5 else leaf)
			if s % 2 == 0 and t > 0.2:
				_put(o, w, h, int(p.x), int(p.y) + 1, leaf_dark)
				_put(o, w, h, int(p.x), int(p.y) + 2, leaf_dark if t > 0.6 else leaf)
	for p in [Vector2i(17, 17), Vector2i(20, 18), Vector2i(18, 19)]:
		_put(o, w, h, p.x, p.y, Color(0.40, 0.27, 0.13))
		_put(o, w, h, p.x + 1, p.y, Color(0.30, 0.20, 0.10))
		_put(o, w, h, p.x, p.y - 1, Color(0.55, 0.40, 0.20))

# (2026-11-24) Bụi hoa 32x32 cho Mật hoa: bụi lá xanh sáng, nhiều hoa hồng, vàng, tím.
func _nectar_bush(o: Vector2i) -> void:
	_ellipse_shadow(o, 32, 32, Vector2(16, 27), Vector2(12, 3.5), 0.3)
	_crown(o, 32, 32, Vector2(16, 19), Vector2(12, 8), [Color(0.10, 0.28, 0.12), Color(0.20, 0.44, 0.18), Color(0.30, 0.58, 0.24), Color(0.42, 0.70, 0.30), Color(0.58, 0.82, 0.40)], 12, 9)
	var petals := [Color(1.0, 0.55, 0.70), Color(1.0, 0.86, 0.30), Color(0.78, 0.55, 0.95), Color(1.0, 0.95, 0.95)]
	for i in 11:
		var p := Vector2i(7 + int(_h(i, 0, 411) * 18), 12 + int(_h(i, 1, 411) * 12))
		var col: Color = petals[i % petals.size()]
		for d in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]:
			_put(o, 32, 32, p.x + d.x, p.y + d.y, col)
		_put(o, 32, 32, p.x, p.y, Color(1.0, 0.95, 0.55))

# (2026-11-24) Bụi Trường sinh thảo trên tuyết: lá xanh ngả bạc, hoa trắng xanh phát sáng nhẹ.
func _snow_herb(o: Vector2i) -> void:
	_ellipse_shadow(o, 16, 16, Vector2(8, 14), Vector2(6, 1.5), 0.25)
	for k in 6:
		var a := -PI * 0.92 + k * PI * 0.17
		for t in 7:
			var p := Vector2(8, 14) + Vector2(cos(a), sin(a)) * t
			_put(o, 16, 16, int(p.x), int(p.y), Color(0.30, 0.55, 0.50) if t < 4 else Color(0.55, 0.78, 0.74))
	for p in [Vector2i(5, 6), Vector2i(10, 5), Vector2i(8, 3)]:
		for d in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]:
			_put(o, 16, 16, p.x + d.x, p.y + d.y, Color(0.82, 0.92, 1.0))
		_put(o, 16, 16, p.x, p.y, Color(0.55, 0.85, 1.0))

# Một cụm đá 32x32: các khối đá chia mặt theo điểm hạt (mỗi mặt một sắc, khe giữa các mặt
# tối), viền đậm, sáng phía trên trái; rải tinh thể quặng khối vuông có mặt sáng, mặt tối.
func _ore_cluster(o: Vector2i, rock: Array, ore: Array, s: int) -> void:
	var outline := Color(0.12, 0.12, 0.15)
	var seeds: Array[Vector2] = []
	for i in 10:
		seeds.append(Vector2(5 + _h(i, 1, s) * 22, 8 + _h(i, 2, s) * 18))
	var inside := func(x: int, y: int) -> bool:
		if x < 0 or y < 0 or x >= 32 or y >= 32:
			return false
		var mound := pow((x - 15.5) / 13.5, 2) + pow((y - 18.5) / 10.5, 2) <= 1.0
		var pebble := pow((x - 26.5) / 3.5, 2) + pow((y - 27.0) / 2.5, 2) <= 1.0
		return mound or pebble
	var facet_of := func(x: int, y: int) -> int:
		var best := 0
		var best_d := INF
		for i in seeds.size():
			var d := Vector2(x, y).distance_squared_to(seeds[i])
			if d < best_d:
				best_d = d
				best = i
		return best
	_ellipse_shadow(o, 32, 32, Vector2(16, 28), Vector2(14, 3.5), 0.35)
	for y in 32:
		for x in 32:
			if not inside.call(x, y):
				continue
			if not inside.call(x - 1, y) or not inside.call(x + 1, y) or not inside.call(x, y - 1) or not inside.call(x, y + 1):
				_put(o, 32, 32, x, y, outline)
				continue
			var f: int = facet_of.call(x, y)
			if facet_of.call(x + 1, y) != f or facet_of.call(x, y + 1) != f:
				_put(o, 32, 32, x, y, Color(rock[0]).darkened(0.35))
				continue
			var c: Color = rock[int(_h(f, 3, s) * 3)]
			# Mặt trên của khối sáng hơn, chân khối tối hơn.
			if y < seeds[f].y - 2:
				c = c.lightened(0.12)
			elif y > seeds[f].y + 3:
				c = c.darkened(0.12)
			_put(o, 32, 32, x, y, c)
	for i in 9:
		var size := 2 + int(_h(i, 4, s) * 3)
		var p := Vector2i(5 + int(_h(i, 5, s) * 20), 9 + int(_h(i, 6, s) * 15))
		if i == 8:
			p = Vector2i(25, 26)
			size = 2
		for dy in size:
			for dx in size:
				if not inside.call(p.x + dx, p.y + dy):
					continue
				var c: Color = ore[1]
				if dx == 0 or dy == 0:
					c = ore[2]
				elif dx == size - 1 or dy == size - 1:
					c = ore[0]
				_put(o, 32, 32, p.x + dx, p.y + dy, c)

const GROUND_SHADER := """
shader_type canvas_item;
// Đổi sắc theo mảng lớn trong không gian thế giới: nền không còn một màu.
uniform sampler2D variation : repeat_enable, filter_linear;
varying vec2 world_pos;
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float big = texture(variation, world_pos / 1100.0).r;
	float mid = texture(variation, world_pos / 330.0 + vec2(0.37, 0.71)).r;
	c.rgb *= mix(0.97, 1.13, big * 0.7 + mid * 0.3);
	c.rgb = mix(c.rgb, c.rgb * vec3(1.06, 1.04, 0.9), smoothstep(0.6, 0.85, mid) * 0.4);
	COLOR = c;
}
"""

func _ground_material() -> ShaderMaterial:
	var noise := FastNoiseLite.new()
	noise.seed = 404
	noise.frequency = 0.02
	noise.fractal_octaves = 3
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.noise = noise
	var shader := Shader.new()
	shader.code = GROUND_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("variation", tex)
	return mat

# Gò đất cao ở vùng rìa, xa người/quái/tài nguyên và đường mòn: chỉ trên cỏ, rừng.
var _grove_noise: FastNoiseLite

# Cây mọc thành cụm: hệ số mật độ theo nhiễu tần số thấp.
func _grove(c: Vector2i) -> float:
	if not _grove_noise:
		_grove_noise = FastNoiseLite.new()
		_grove_noise.seed = 1234
		_grove_noise.frequency = 0.07
	var n := _grove_noise.get_noise_2d(c.x, c.y)
	return 2.6 if n > 0.2 else (1.0 if n > -0.1 else 0.3)

# Loại cây nhỏ (TREE.*) sang ô atlas: phần lớn dùng cây to 3x3.
func _tree_coords(kind: int, x: int, y: int) -> Vector2i:
	# Rừng Nguyệt Ảnh chỉ một loại cây: cây trăng tán xanh bạc; cây khô ở Tàn Tích.
	if kind == TREE.DEAD:
		return Vector2i(TREE.DEAD, ROW_TREE)
	if _ai_art:
		# Hình AI có ba biến thể cây tán xanh bạc ở cột 12, 0, 3 (xem tools/ai_art.gd).
		# (2026-11-17) Bỏ biến thể cột 12 theo yêu cầu chủ dự án, rừng chỉ dùng cột 0 và 3.
		var k := _h(x, y, 77)
		return Vector2i(BIG.OAK if k < 0.25 else BIG.DARK, ROW_BIGTREE)
	return Vector2i(BIG.MOON, ROW_BIGTREE)

# Mảng cỏ cao, đất trống, đồng hoa trên cỏ/rừng/bùn (không đổi loại nền).
# (2026-12-08) Đường mòn chỉ phủ giữa ô, hai bên lộ nền của chính ô đường. Ranh cỏ–rừng chạy dọc
# đường thì lộ thành sọc cỏ sáng (hoặc tối) mỏng sát mép đường. Ô đường và các ô cỏ/rừng sát nó
# lấy chung loại nền chiếm đa số trong 5x5 quanh ô đường, đẩy ranh ra xa đường ít nhất một ô.
func _settle_trail_ground(trail: Dictionary, solid: Dictionary, types: Dictionary) -> void:
	var green := [G.GRASS, G.FOREST]
	var pick := {}
	for c in trail:
		if not types.get(c, -1) in green:
			continue
		var grass := 0
		var forest := 0
		for dx in range(-2, 3):
			for dy in range(-2, 3):
				var n: Vector2i = c + Vector2i(dx, dy)
				if trail.has(n) or solid.has(n):
					continue
				match types.get(n, -1):
					G.GRASS: grass += 1
					G.FOREST: forest += 1
		pick[c] = G.GRASS if grass > forest else G.FOREST
	# Ô sát đường theo phiếu của các ô đường quanh nó (chỗ chuyển cỏ↔rừng khỏi bị xen lẫn).
	var votes := {}
	for c in pick:
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				var n: Vector2i = c + Vector2i(dx, dy)
				if trail.has(n) or solid.has(n) or not types.get(n, -1) in green:
					continue
				if not votes.has(n):
					votes[n] = 0
				votes[n] += 1 if pick[c] == G.GRASS else -1
	for n in votes:
		if votes[n] != 0:
			types[n] = G.GRASS if votes[n] > 0 else G.FOREST
	# Ô đường theo đa số ô sát nó, để mép đường không lộ nền khác màu.
	for c in pick:
		var s := 0
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				var n: Vector2i = c + Vector2i(dx, dy)
				if trail.has(n) or solid.has(n):
					continue
				match types.get(n, -1):
					G.GRASS: s += 1
					G.FOREST: s -= 1
		types[c] = G.GRASS if s > 0 else (G.FOREST if s < 0 else pick[c])

func _patches(cells: Vector2i, solid: Dictionary, types: Dictionary, trail: Dictionary) -> Dictionary:
	var a := FastNoiseLite.new()
	a.seed = 501
	a.frequency = 0.06
	var b := FastNoiseLite.new()
	b.seed = 502
	b.frequency = 0.07
	var m := FastNoiseLite.new()
	m.seed = 503
	m.frequency = 0.06
	var result := {}
	for x in range(_o.x, _o.x + cells.x):
		for y in range(_o.y, _o.y + cells.y):
			var c := Vector2i(x, y)
			if solid.has(c) or trail.has(c):
				continue
			var t: int = types[c]
			match t:
				G.GRASS:
					if a.get_noise_2d(x, y) > 0.33:
						result[c] = ROW_TALL
					elif b.get_noise_2d(x, y) > 0.48:
						result[c] = ROW_BARE
					# (2026-12-08) Ngưỡng 0,45 -> 0,36: mảng đồng hoa ngẫu nhiên to hơn.
					elif m.get_noise_2d(x, y) > 0.36:
						result[c] = ROW_MEADOW
				G.FOREST:
					if a.get_noise_2d(x, y) > 0.38:
						result[c] = ROW_TALL
				G.MUD:
					if a.get_noise_2d(x, y) > 0.35:
						result[c] = ROW_TALL
	# (2026-11-17) Bỏ mảng nhỏ dưới 24 ô (trước chỉ bỏ ô lẻ) để mảng thành dải liền, không lấm tấm.
	var by_kind := {}
	for k in result:
		if not by_kind.has(result[k]):
			by_kind[result[k]] = {}
		by_kind[result[k]][k] = true
	var seen := {}
	for c in result.keys():
		if seen.has(c) or not result.has(c):
			continue
		var part := _flood(c, by_kind[result[c]])
		for p in part:
			seen[p] = true
		if part.size() < 24:
			for p in part:
				result.erase(p)
	return result

# Vật thể lớn: tảng đá, bụi hoa, gốc cây, khúc gỗ, dương xỉ, đá rêu, nấm.
func _pick_prop(c: Vector2i, t: int, solid: Dictionary, trail: Dictionary, avoid: Array[Vector2i], props: Dictionary) -> Vector2i:
	var r := _h(c.x, c.y, 351)
	var k := _h(c.x, c.y, 352)
	var item := -1
	match t:
		# (2026-11-17) Bỏ bụi hoa 2x2; hòn đá nhỏ (MOSSROCK) giờ là điểm nhặt đá (_pick_pebble).
		# (2026-11-17) Gốc cây bớt một nửa, gốc còn lại nhặt được 1 gỗ (WoodPickups).
		G.GRASS:
			if r < 0.003: item = P.BOULDER
			elif r < 0.006: pass
			elif r < 0.008: item = P.STUMP
			elif r < 0.010: pass
			elif r < 0.013: item = P.LOG
		G.FOREST:
			if r < 0.008: item = P.STUMP
			elif r < 0.02: pass
			elif r < 0.026: item = P.LOG
			elif r < 0.05: item = P.FERN
			elif r < 0.06: item = P.SHROOMS
			elif r < 0.063: item = P.BOULDER
		G.MUD:
			if r < 0.01: item = P.LOG
			elif r < 0.02: item = P.SHROOMS
		G.RUIN:
			if r < 0.006: item = P.BOULDER
	if item < 0:
		return Vector2i(-1, -1)
	var big := item in [P.BOULDER, P.LOG]
	for dx in range(-2, 3):
		for dy in range(-2, 2):
			var n := c + Vector2i(dx, dy)
			if props.has(n):
				return Vector2i(-1, -1)
			if big and absi(dx) <= 1 and absi(dy) <= 1 and (solid.has(n) or trail.has(n)):
				return Vector2i(-1, -1)
	# Mọi vật thể tránh chỗ có người/quái/tài nguyên đặt sẵn (tán cây đặt sẵn che xuống).
	for p in avoid:
		if absi(p.x - c.x) <= 2 and absi(p.y - c.y) <= 2:
			return Vector2i(-1, -1)
	return Vector2i(item, ROW_PROPS)

# ================================================================ bố cục rừng
# Bước "-- layout": dựng lại loại nền của Rừng Nguyệt Ảnh từ đầu (ghi vào lớp
# Ground/Obstacles), sau đó chạy "-- paint" để tô. Không xếp ô: mọi khu là mảng
# tự nhiên theo nhiễu. Giữ vị trí Trại, tài nguyên, quái, cổng như trong main.tscn.

# Tâm Trại (đống lửa) theo BaseManager.CAMP_CENTER.
const CAMP_CELL := Vector2(59.0, 37.5)
# Sông: từ mép bắc xuống phía đông Trại rồi uốn về tây nam đổ vào hồ (tọa độ px).
const RIVER_POINTS := [Vector2(1300, -20), Vector2(1310, 180), Vector2(1290, 420), Vector2(1305, 640), Vector2(1260, 790), Vector2(1140, 880), Vector2(960, 960), Vector2(780, 1000), Vector2(600, 1040), Vector2(470, 1070)]
# Cầu: [điểm px, true = lối đi đông-tây (sông chảy dọc)].
const RIVER_OUT_POINTS := [Vector2(300, 1110), Vector2(200, 1150), Vector2(80, 1190), Vector2(-40, 1230)]
# Hình vùng chơi: siêu elip bậc 4, giống world_terrain.gd (PLAY_RADIUS_CELLS).
const PLAY_CENTER_PX := Vector2(1280, 720)
const PLAY_RADIUS_PX := Vector2(76 * 16, 42 * 16)

func _shape_value(c: Vector2i) -> float:
	var rel := (Vector2(c) * T + Vector2(8, 8) - PLAY_CENTER_PX) / PLAY_RADIUS_PX
	return pow(absf(rel.x), 4.0) + pow(absf(rel.y), 4.0)

# (2026-11-24) Bỏ cầu (1180, 860) theo yêu cầu chủ dự án.
const BRIDGES := [[Vector2(1300, 200), true], [Vector2(1300, 600), true], [Vector2(800, 1000), false]]
const LAKE_CENTER := Vector2(380, 1080)
const LAKE_RADIUS := Vector2(150, 100)
# Vòng vách quanh Tàn Tích, khe ở đúng cổng RuinsGate (2128, 736), rộng 96.
const RUINS_CENTER := Vector2(2120, 1060)
const RUINS_RADIUS := Vector2(392, 316)
const RUINS_WALL := 40.0
const GATE_X := Vector2(2080, 2176)

func _layout() -> void:
	var packed := load(MAP_SCENE) as PackedScene
	var map_root := packed.instantiate()
	var ground := map_root.get_node("Ground") as TileMapLayer
	var obstacles := map_root.get_node("Obstacles") as TileMapLayer
	# Bố cục chỉ dựng phần Rừng Nguyệt Ảnh cũ (160x90 ô); sau đó chạy -- expand để nối ra lục địa.
	var cells: Vector2i = OLD_FOREST_CELLS
	_o = Vector2i.ZERO
	var avoid: Array[Vector2i] = await _gameplay_cells()
	var noise := FastNoiseLite.new()
	noise.seed = 7001
	noise.frequency = 0.05
	var wobble := FastNoiseLite.new()
	wobble.seed = 7002
	wobble.frequency = 0.15
	var types := {}
	var solid := {}
	for x in range(_o.x, _o.x + cells.x):
		for y in range(_o.y, _o.y + cells.y):
			var c := Vector2i(x, y)
			var px := Vector2(x, y) * T + Vector2(8, 8)
			var n := noise.get_noise_2d(x, y)
			var w := wobble.get_noise_2d(x, y)
			var border := _border(Vector2i(x, y), cells)
			var t := G.GRASS
			# Rừng: mảng lớn theo nhiễu, dày ở rìa, khu Rừng phía bắc luôn là rừng.
			if n > 0.05 or border < 5 + int(w * 3):
				t = G.FOREST
			if _in_patch(px, Vector2(1610, 200), Vector2(330, 170), w):
				t = G.FOREST
			# Chỗ xuất phát và Trại là trảng cỏ.
			if _in_patch(px, Vector2(640, 330), Vector2(230, 170), w):
				t = G.GRASS
			if _in_patch(px, CAMP_CELL * T, Vector2(330, 330), w):
				t = G.GRASS
			if _in_patch(px, CAMP_CELL * T, Vector2(170, 150), w * 0.6):
				t = G.DIRT
			# Bãi đá lộ quặng.
			if _in_patch(px, Vector2(2240, 195), Vector2(300, 150), w):
				t = G.STONE
			if _in_patch(px, Vector2(1620, 545), Vector2(260, 120), w):
				t = G.RUST
			if _in_patch(px, Vector2(2250, 555), Vector2(230, 110), w):
				t = G.GOLD
			for p in [Vector2(980, 900), Vector2(1300, 860), Vector2(1500, 1100)]:
				if _in_patch(px, p, Vector2(56, 44), w):
					t = G.STONE
			for p in [Vector2(1120, 1240), Vector2(1520, 1320)]:
				if _in_patch(px, p, Vector2(56, 44), w):
					t = G.GOLD
			# Tàn Tích: nền đá cổ trong vòng vách.
			var rd := ((px - RUINS_CENTER) / RUINS_RADIUS).length()
			if rd < 0.82 + w * 0.08:
				t = G.RUIN
			elif rd < 1.0:
				t = G.FOREST
			types[c] = t
			# Vòng vách, chừa khe ở cổng.
			var wall_inner := 1.0 - RUINS_WALL / RUINS_RADIUS.y
			if rd <= 1.0 and rd >= wall_inner and not (px.x > GATE_X.x and px.x < GATE_X.y and px.y < RUINS_CENTER.y):
				solid[c] = G.CLIFF
			# Hồ.
			if _in_patch(px, LAKE_CENTER, LAKE_RADIUS, w):
				solid[c] = G.WATER
				types[c] = G.GRASS
			# Sông.
			var meander := Vector2(sin(px.y / 95.0) * 30.0 + sin(px.y / 37.0) * 6.0, cos(px.x / 120.0) * 18.0)
			if _near_polyline(px + meander, RIVER_POINTS) < 22.0 + w * 6.0:
				solid[c] = G.WATER
			# Nhánh từ hồ chảy ra mép tây nam, nối với sông trên lục địa.
			if _near_polyline(px + meander * 0.5, RIVER_OUT_POINTS) < 18.0 + w * 5.0:
				solid[c] = G.WATER
			# Ngoài hình bầu dục bo tròn: ô chặn trong suốt dưới mây.
			if _shape_value(c) > 1.0:
				solid[c] = G.VOID
				types[c] = G.FOREST
	# Cầu: bỏ nước ở chỗ cầu, ghi lại để bước tô vẽ ván cầu.
	var bridges: Array = []
	for b in BRIDGES:
		var p: Vector2 = b[0]
		var east_west: bool = b[1]
		var base := Vector2i((p / T).floor())
		for k in range(-6, 7):
			for side in 2:
				var c := base + (Vector2i(k, side) if east_west else Vector2i(side, k))
				if solid.get(c, -1) == G.WATER:
					solid.erase(c)
					types[c] = G.DIRT
					bridges.append([c, east_west])
	# Báo chỗ có người/quái/tài nguyên bị nước hay vách đè lên.
	for p in avoid:
		if solid.has(p):
			print("CẢNH BÁO: vật thể ở ô %s nằm trên %s" % [p, "nước" if solid[p] == G.WATER else "vách"])
	ground.clear()
	obstacles.clear()
	for c in types:
		ground.set_cell(c, 0, Vector2i(0, types[c]))
	for c in solid:
		var kind_tile := Vector2i(0, ROW_WATER) if solid[c] == G.WATER else (Vector2i(2, ROW_BRIDGE) if solid[c] == G.VOID else Vector2i(0, ROW_CLIFF))
		obstacles.set_cell(c, 0, kind_tile)
	map_root.set_meta("bridges", bridges)
	map_root.set_meta("water_rounded", true)
	map_root.remove_meta("highlands_added")
	var scene := PackedScene.new()
	scene.pack(map_root)
	ResourceSaver.save(scene, MAP_SCENE)
	print("Đã dựng bố cục mới: %d ô nước/vách, %d ô cầu." % [solid.size(), bridges.size()])

# ---------------------------------------------------------------- nối bản đồ ra lục địa

# Mép phía bắc vùng chơi (chủ dự án vẽ trên bản đồ M, 2026-11-15), tính theo ô lục địa.
# Phía nam đường này tới bờ biển là vùng chơi; phía bắc là mây.
const NORTH_EDGE := [
	Vector2(0, 145), Vector2(7, 139), Vector2(22, 125), Vector2(41, 119), Vector2(63, 117), Vector2(73, 119),
	Vector2(82, 114), Vector2(88, 101), Vector2(96, 91), Vector2(107, 86), Vector2(116, 78), Vector2(128, 85),
	Vector2(139, 87), Vector2(156, 88), Vector2(164, 78), Vector2(177, 71), Vector2(190, 65), Vector2(204, 62),
	Vector2(213, 64), Vector2(225, 72), Vector2(238, 81), Vector2(255, 90), Vector2(274, 95), Vector2(289, 100),
	Vector2(300, 101), Vector2(317, 110), Vector2(320, 112),
]

# Độ cao trung bình của một ô lục địa (2x2 điểm ảnh).
func _cell_elevation(elev: PackedFloat32Array, wc: Vector2i) -> float:
	var e := 0.0
	for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		var p: Vector2i = (wc * 2 + d).clamp(Vector2i.ZERO, CONT_SIZE - Vector2i.ONE)
		e += elev[p.y * CONT_SIZE.x + p.x] * 0.25
	return e

func _north_edge_y(x: float) -> float:
	for i in NORTH_EDGE.size() - 1:
		var a: Vector2 = NORTH_EDGE[i]
		var b: Vector2 = NORTH_EDGE[i + 1]
		if x <= b.x:
			return lerpf(a.y, b.y, clampf((x - a.x) / maxf(b.x - a.x, 0.001), 0.0, 1.0))
	return NORTH_EDGE[NORTH_EDGE.size() - 1].y

# Mở rộng vùng chơi ra lục địa: giữ nguyên Rừng Nguyệt Ảnh (ô 0..160 x 0..90, trừ
# ô ngoài hình bầu dục cũ), phần còn lại lấy địa hình theo độ cao/độ ẩm của ảnh lục địa
# (biển, cát, cỏ, rừng, đất cao, núi đá chặn đường, sông). Ghi ảnh mặt nạ vùng chơi.
# Chạy xong thì chạy --import rồi -- paint để tô lại.
func _expand() -> void:
	var packed := load(MAP_SCENE) as PackedScene
	var map_root := packed.instantiate()
	var ground := map_root.get_node("Ground") as TileMapLayer
	var obstacles := map_root.get_node("Obstacles") as TileMapLayer
	var cells: Vector2i = map_root.MAP_CELLS
	_o = map_root.MAP_ORIGIN
	var region: Vector2i = map_root.REGION_OFFSET
	var old_rect := Rect2i(Vector2i.ZERO, OLD_FOREST_CELLS)
	var old_types := {}
	var old_solid := {}
	var old_tiles := {}
	for c in ground.get_used_cells():
		if old_rect.has_point(c):
			old_types[c] = int(ground.get_cell_tile_data(c).get_custom_data("ground"))
	for c in obstacles.get_used_cells():
		if old_rect.has_point(c):
			old_solid[c] = int(obstacles.get_cell_tile_data(c).get_custom_data("ground"))
			old_tiles[c] = obstacles.get_cell_atlas_coords(c)
	# (2026-11-24) Ô khóa cũ trong khung Rừng Nguyệt Ảnh (lớp Locked, hoặc VOID ở lớp
	# Obstacles trước khi có lớp Locked) tính lại theo lục địa như trước.
	var old_locked_layer := map_root.get_node_or_null("Locked") as TileMapLayer
	if old_locked_layer:
		for c in old_locked_layer.get_used_cells():
			if old_rect.has_point(c):
				old_solid[c] = G.VOID
	var f := _continent_fields()
	var shape: PackedFloat32Array = f["shape"]
	var height: PackedFloat32Array = f["height"]
	var moist: PackedFloat32Array = f["moist"]
	var still: PackedByteArray = f["water"]
	var river_mask: Image = f["river_mask"]
	var wobble := FastNoiseLite.new()
	wobble.seed = 9101
	wobble.frequency = 0.08
	# Cùng nhiễu rừng/cỏ với bố cục Rừng Nguyệt Ảnh (_layout) để chỗ nối liền mạch.
	var forest_noise := FastNoiseLite.new()
	forest_noise.seed = 7001
	forest_noise.frequency = 0.05
	var types := {}
	var solid := {}
	var locked := {}
	var heights := {}
	var kept := 0
	for x in range(_o.x, _o.x + cells.x):
		for y in range(_o.y, _o.y + cells.y):
			var c := Vector2i(x, y)
			if old_types.has(c) and old_solid.get(c, -1) != G.VOID:
				types[c] = old_types[c]
				if old_solid.has(c):
					solid[c] = old_solid[c]
				# Bố cục cũ làm rừng dày dọc mép khung 160x90; bỏ dải đó để không lộ đường thẳng.
				var old_border := mini(mini(x, OLD_FOREST_CELLS.x - 1 - x), mini(y, OLD_FOREST_CELLS.y - 1 - y))
				# (2026-11-15) Cát và vách sót dọc mép khung cũ cũng bỏ, để không thành dải lạc giữa đất liền.
				var near_ruins := ((Vector2(c) * T + Vector2(8, 8) - RUINS_CENTER) / RUINS_RADIUS).length() <= 1.1
				if old_border < 6 and solid.get(c, -1) == G.CLIFF and not near_ruins:
					solid.erase(c)
				# (2026-11-24) Cả đất cao sót dọc mép khung (ngoài khung giờ là rừng theo dãy núi, nên
				# dải đất bị cắt thẳng ở mép khung lộ ra).
				if old_border < 12 and not solid.has(c) and old_types[c] in [G.SAND, G.DIRT]:
					types[c] = G.FOREST if forest_noise.get_noise_2d(x, y) > 0.05 else G.GRASS
				if old_border < 8 and not solid.has(c) and old_types[c] in [G.GRASS, G.FOREST]:
					types[c] = G.FOREST if forest_noise.get_noise_2d(x, y) > 0.05 else G.GRASS
				# (2026-11-24, sửa) Trong vòng vách Tàn Tích là nền đá cổ tới sát tường (trước có
				# dải rừng mỏng giữa nền và tường, bị gộp ô thành nhiều mẩu rừng vụn).
				if not solid.has(c) and ((Vector2(c) * T + Vector2(8, 8) - RUINS_CENTER) / RUINS_RADIUS).length() <= 1.0:
					types[c] = G.RUIN
				kept += 1
				continue
			# Vòng vách Tàn Tích từng bị hình bầu dục cũ cắt (phần đó là mây): đắp lại vách
			# để vẫn chỉ vào được qua cổng.
			var cell_px := Vector2(c) * T + Vector2(8, 8)
			var ruins_rd := ((cell_px - RUINS_CENTER) / RUINS_RADIUS).length()
			if old_types.has(c) and ruins_rd <= 1.0:
				types[c] = G.RUIN
				if ruins_rd >= 1.0 - RUINS_WALL / RUINS_RADIUS.y:
					solid[c] = G.CLIFF
				continue
			var wc := c + region
			# Phía bắc đường ranh: khóa dưới mây. Phía nam mở hết tới mép khung (cả biển sâu); chỉ chừa 3 ô sát mép khung cho mây che mép.
			# (2026-11-24) Ô khóa vẫn có địa hình thật (lớp Locked chặn đường), để sau này mở vùng chỉ cần bỏ khóa.
			var is_locked := _border(c, cells) < 3 or wc.y < _north_edge_y(wc.x) + wobble.get_noise_2d(x, y) * 3.0
			if is_locked:
				locked[c] = true
			# (2026-11-24) Địa hình theo dãy núi (_continent_fields, _band_type): trung bình 2x2
			# điểm ảnh lục địa của ô; sông lấy từ mặt nạ sông (trước đây so màu ảnh nên không khớp).
			var px := wc * 2
			var e := 0.0
			var hh := 0.0
			var m := 0.0
			var wet := 0
			var river := false
			for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				var p: Vector2i = (px + d).clamp(Vector2i.ZERO, CONT_SIZE - Vector2i.ONE)
				var i := p.y * CONT_SIZE.x + p.x
				e += shape[i] * 0.25
				hh += height[i] * 0.25
				m += moist[i] * 0.25
				wet += still[i]
				if river_mask.get_pixelv(p).a > 0.5:
					river = true
			types[c] = _band_type(e, hh, m)
			heights[c] = hh
			# (2026-11-15) Lục địa không có vách; cát chỉ ven nước.
			if river or wet >= 2:
				solid[c] = G.WATER
	_bridge_rivers(map_root, types, solid, locked, f["rivers"], region, old_rect)
	_tier_cliffs(types, solid, heights, map_root, old_rect)
	_report_reachable(types, solid, locked)
	_save_play_mask(types, locked, cells)
	# Độ cao từng ô (0 trong khung Rừng Nguyệt Ảnh cũ) cho bước -- paint (bờ nước theo độ cao,
	# rừng thông, tài nguyên núi) và cho game (tầng địa hình, nhảy xuống vách).
	var hbytes := PackedByteArray()
	hbytes.resize(cells.x * cells.y)
	# Tầng tính từ độ cao chưa làm tròn (làm tròn về byte có thể lệch tầng ở đúng ranh).
	var tbytes := PackedByteArray()
	tbytes.resize(cells.x * cells.y)
	for c in heights:
		var rel: Vector2i = c - _o
		hbytes[rel.y * cells.x + rel.x] = clampi(int(heights[c] * 250.0), 0, 255)
		tbytes[rel.y * cells.x + rel.x] = _tier(heights[c])
	map_root.set_meta("heights", hbytes)
	map_root.set_meta("tiers", tbytes)
	ground.clear()
	obstacles.clear()
	for c in types:
		ground.set_cell(c, 0, Vector2i(0, _ground_row(types[c])))
	for c in solid:
		if old_tiles.has(c) and old_solid.get(c, -1) != G.VOID:
			obstacles.set_cell(c, 0, old_tiles[c])
		else:
			var kind_tile := Vector2i(0, ROW_WATER) if solid[c] == G.WATER else Vector2i(0, ROW_CLIFF)
			obstacles.set_cell(c, 0, kind_tile)
	_write_locked(map_root, ground, locked)
	var scene := PackedScene.new()
	scene.pack(map_root)
	ResourceSaver.save(scene, MAP_SCENE)
	print("Đã nối bản đồ ra lục địa: %d ô, giữ %d ô Rừng Nguyệt Ảnh cũ." % [types.size(), kept])

# (2026-11-24, sửa) Cầu trên sông tự sinh (ngoài khung Rừng Nguyệt Ảnh cũ, cả vùng khóa):
# - bắt buộc ở nơi sông chia cắt đất (đất bên kia sông không đi tới được từ Trại);
# - sông dài thêm cầu khoảng mỗi BRIDGE_EVERY..+BRIDGE_EVERY_JITTER ô dọc dòng chảy;
# - không đặt ở cửa sông (BRIDGE_MOUTH_SKIP ô cuối) và nguồn sông, không chỗ nước rộng.
# Cầu rộng 3 ô, vuông góc dòng chảy, ghi vào metadata "bridges" như cầu cũ (bước -- paint tô,
# nắn sông thẳng ở chỗ cầu); "river_bridges" để chạy lại -- expand thì thay chứ không cộng dồn.
const BRIDGE_MAX_SPAN := 6
const BRIDGE_EVERY := 60
const BRIDGE_EVERY_JITTER := 20
const BRIDGE_MOUTH_SKIP := 6
const BRIDGE_SOURCE_SKIP := 6
const BRIDGE_MIN_LEN := 5
const BRIDGE_WIDE_GAP := 8
func _bridge_rivers(map_root: Node, types: Dictionary, solid: Dictionary, locked: Dictionary, rivers: Array, region: Vector2i, old_rect: Rect2i) -> void:
	var old_made: Array = map_root.get_meta("river_bridges", [])
	var bridges: Array = []
	# Cầu vẽ tay đều trong khung Rừng Nguyệt Ảnh cũ; cầu ngoài khung là cầu tự sinh (kể cả ô
	# bước -- paint nắn thêm), dựng lại từ đầu.
	for b in map_root.get_meta("bridges", []):
		if not old_made.has(b[0]) and old_rect.has_point(b[0]):
			bridges.append(b)
	var made: Array = []
	# Đường sông theo ô (lấy mẫu từng điểm ảnh giữa các điểm gãy).
	var paths: Array = []
	for ri in rivers.size():
		var cells_path: Array[Vector2i] = []
		var pts: PackedVector2Array = rivers[ri]
		for k in pts.size() - 1:
			var steps := int(pts[k].distance_to(pts[k + 1]))
			for s in steps:
				var c := Vector2i(pts[k].lerp(pts[k + 1], float(s) / steps) / 2.0) - region
				if cells_path.is_empty() or cells_path[-1] != c:
					cells_path.append(c)
		paths.append(cells_path)
	# Cửa sông: điểm cuối cùng của đường sông còn sát đất (sau đó là biển/hồ mở).
	var mouth_of: Array[int] = []
	for path in paths:
		var m: int = path.size() - 1
		while m > 0 and not _near_land(solid, types, path[m], 3):
			m -= 1
		mouth_of.append(m)
	# Chỗ nước rộng dọc đường sông (hồ, biển: quanh 9x9 ô nhiều nước).
	var wide_of: Array = []
	for path in paths:
		var wide := {}
		for i in path.size():
			var wet := 0
			for dx in range(-4, 5):
				for dy in range(-4, 5):
					if solid.get(path[i] + Vector2i(dx, dy), -1) == G.WATER:
						wet += 1
			if wet > 30:
				wide[i] = true
		wide_of.append(wide)
	# gap: số ô dọc dòng phải cách nước rộng (cầu định kỳ BRIDGE_WIDE_GAP; cầu bắt buộc 0 để đoạn
	# sông ngắn giữa hồ và biển vẫn bắc được). Cả hai đều cách cửa sông BRIDGE_MOUTH_SKIP ô.
	var usable := func(ri: int, i: int, gap: int) -> bool:
		var path: Array[Vector2i] = paths[ri]
		if i < BRIDGE_SOURCE_SKIP or i >= mouth_of[ri] - BRIDGE_MOUTH_SKIP or old_rect.has_point(path[i]) or not _near_any_water(solid, path[i]):
			return false
		# Không bắc ở cửa sông, chỗ sông vào/ra hồ (trong BRIDGE_WIDE_GAP ô dọc dòng tới nước rộng).
		for k in range(i - gap, i + gap + 1):
			if wide_of[ri].has(k):
				return false
		return true
	# Cầu định kỳ dọc sông dài.
	for ri in paths.size():
		var path: Array[Vector2i] = paths[ri]
		var next_gap := BRIDGE_EVERY + int(_h(ri, 0, 611) * BRIDGE_EVERY_JITTER)
		var run := 0
		for i in path.size():
			run += 1
			if run < next_gap or not usable.call(ri, i, BRIDGE_WIDE_GAP):
				continue
			if _place_bridge(path, i, types, solid, bridges, made):
				run = 0
				next_gap = BRIDGE_EVERY + int(_h(ri, i, 611) * BRIDGE_EVERY_JITTER)
	# Cầu bắt buộc: còn mảng đất (từ 30 ô) bị sông cắt khỏi phần đất nối với Trại thì bắc cầu ở
	# chỗ sông ngăn giữa hai bên, lặp tới khi hết.
	# Xét hai lượt: đất chơi được (ngoài vùng khóa: vùng khóa ngăn như tường) rồi cả lục địa.
	var attempt := 0
	while attempt < 80:
		var play_only := attempt < 40
		attempt += 1
		var land := {}
		for c in types:
			if not solid.has(c) and not (play_only and locked.has(c)):
				land[c] = true
		var reach := _flood(Vector2i(CAMP_CELL), land)
		var placed := false
		for ri in paths.size():
			var path: Array[Vector2i] = paths[ri]
			var found: Array = [] # [điểm, ô bên kia sông]
			for i in path.size():
				if not usable.call(ri, i, 0):
					continue
				var sides := _river_banks(path, i, solid)
				if sides.is_empty():
					continue
				var a: Vector2i = sides[0]
				var b: Vector2i = sides[1]
				if reach.has(a) == reach.has(b) or not land.has(a) or not land.has(b):
					continue
				found.append([i, b if reach.has(a) else a])
			if found.is_empty() or _flood(found[0][1], land).size() < 30:
				continue
			# Thử từ giữa đoạn sông ngăn cách ra hai đầu.
			var mid := found.size() / 2
			var order: Array[int] = []
			for k in found.size():
				order.append(k)
			order.sort_custom(func(p: int, q: int) -> bool: return absi(p - mid) < absi(q - mid))
			for k in order:
				if _place_bridge(path, found[k][0], types, solid, bridges, made):
					placed = true
					break
			if placed:
				break
		if not placed:
			if not play_only:
				break
			attempt = 40
	map_root.set_meta("bridges", bridges)
	map_root.set_meta("river_bridges", made)
	var at: Array = []
	for k in range(0, made.size(), 3):
		at.append(made[k])
	print("Cầu trên sông tự sinh: %d ô, ở %s." % [made.size(), at])

# Hai ô đất hai bên sông ở điểm i (đi ngang dòng chảy tới ô đầu tiên không phải nước).
func _river_banks(path: Array[Vector2i], i: int, solid: Dictionary) -> Array:
	var flow := path[mini(i + 2, path.size() - 1)] - path[maxi(i - 2, 0)]
	var across := Vector2i.RIGHT if absi(flow.y) >= absi(flow.x) else Vector2i.DOWN
	# Đường giữa sông có lượn ±1 ô: lấy ô nước gần nhất.
	var center := path[i]
	if solid.get(center, -1) != G.WATER:
		var found := false
		for r in range(1, 3):
			for d in [across * r, -across * r, Vector2i(across.y, across.x) * r, -Vector2i(across.y, across.x) * r]:
				if not found and solid.get(center + d, -1) == G.WATER:
					center += d
					found = true
		if not found:
			return []
	var out: Array = []
	for dir in [-1, 1]:
		var q := center
		var n := 0
		while solid.get(q, -1) == G.WATER and n < 12:
			q += across * dir
			n += 1
		if solid.has(q) or n >= 12:
			return []
		out.append(q)
	return out

# Bắc một cầu 3 ô ngang sông ở điểm i; trả false nếu nước quá rộng (cửa sông, hồ).
func _place_bridge(path: Array[Vector2i], i: int, types: Dictionary, solid: Dictionary, bridges: Array, made: Array) -> bool:
	var a := path[maxi(i - 2, 0)]
	var b := path[mini(i + 2, path.size() - 1)]
	var flow := b - a
	var ew := absi(flow.y) >= absi(flow.x) # sông chảy dọc thì cầu đi đông-tây
	var across := Vector2i.RIGHT if ew else Vector2i.DOWN
	var along := Vector2i.DOWN if ew else Vector2i.RIGHT
	var center := path[i]
	for d in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if solid.get(center + d, -1) == G.WATER:
			center += d
			break
	if solid.get(center, -1) != G.WATER:
		return false
	# Khoảng nước của 3 hàng cầu (tính theo bước ngang sông từ center).
	var lo := 0
	var hi := 0
	for k in range(-1, 2):
		var row := center + along * k
		for dir in [-1, 1]:
			var n := 0 if dir == 1 else -1
			while solid.get(row + across * n, -1) == G.WATER and absi(n) < 12:
				n += dir
			# Hai đầu cầu phải là đất.
			var q := row + across * n
			if not types.has(q) or solid.has(q):
				return false
			if dir == 1:
				hi = maxi(hi, n - 1)
			else:
				lo = mini(lo, n + 1)
	if hi - lo + 1 > BRIDGE_MAX_SPAN:
		return false
	# (2026-11-24, sửa) Cầu dài tối thiểu BRIDGE_MIN_LEN ô (suối hẹp thì cầu gác lên bờ hai
	# bên); bước -- paint nắn sông ở chỗ cầu rộng đúng bằng cầu nên khúc đó rộng ra.
	while hi - lo + 1 < BRIDGE_MIN_LEN:
		if (hi - lo) % 2 == 0:
			hi += 1
		else:
			lo -= 1
	for k in range(-1, 2):
		for n in [lo - 1, hi + 1]:
			var q: Vector2i = center + along * k + across * n
			if not types.has(q) or solid.has(q):
				return false
		for n in range(lo, hi + 1):
			if solid.get(center + along * k + across * n, -1) not in [-1, G.WATER]:
				return false
	for k in range(-1, 2):
		for n in range(lo, hi + 1):
			var q: Vector2i = center + along * k + across * n
			solid.erase(q)
			types[q] = G.DIRT
			bridges.append([q, ew])
			made.append(q)
	return true

# (2026-11-24) Tầng địa hình theo độ cao: 0 thấp (rừng, cỏ, rừng thông), 1 đồi, 2 đá núi, 3 tuyết.
func _tier(h: float) -> int:
	if h > BAND_SNOW:
		return 3
	if h > BAND_ROCK:
		return 2
	if h > BAND_HILL:
		return 1
	return 0

# (2026-11-24) Vách giữa các tầng (chủ dự án chốt "vách chặn có đèo"): ô tầng cao giáp ô đất
# tầng thấp hơn thành vách (CLIFF). Đèo là chỗ hở trên vách theo nhiễu tần số thấp (đoạn hở
# vài ô, cách nhau khoảng vài chục ô); sau đó mảng đất nào còn bị vách nhốt (không tới được
# từ Trại, kể cả qua vùng khóa) thì mở thêm đèo 3 ô ở chỗ giáp. Khung Rừng Nguyệt Ảnh cũ phẳng,
# không có vách; không đặt vách sát cầu.
const PASS_NOISE_CUT := 0.42
const CLIFF_THICK := 2
const TIER_BLOCK := 4
# Nền khi một ô đổi tầng (làm mượt / vuông hóa): tầng thấp và đồi giữ cỏ/rừng sẵn có (đất
# khác thành rừng), núi đá, đỉnh tuyết; cát giữ nguyên.
func _tier_ground(t: int, tier: int) -> int:
	if t == G.SAND:
		return t
	if tier <= 1:
		return t if t in [G.GRASS, G.FOREST] else G.FOREST
	return G.STONE if tier == 2 else G.SNOW
func _tier_cliffs(types: Dictionary, solid: Dictionary, heights: Dictionary, map_root: Node, old_rect: Rect2i) -> void:
	var pass_noise := FastNoiseLite.new()
	pass_noise.seed = 9311
	pass_noise.frequency = 0.045
	var near_bridge := {}
	for b in map_root.get_meta("bridges", []):
		for dx in range(-4, 5):
			for dy in range(-4, 5):
				near_bridge[(b[0] as Vector2i) + Vector2i(dx, dy)] = true
	# (2026-11-24, sửa) Làm mượt độ cao trên đất (2 lượt trung bình 5x5) để ranh tầng uốn theo
	# đường đồng mức, không lởm chởm bậc thang từng ô; ô đổi tầng thì đổi nền theo tầng mới.
	for pass_i in 2:
		var smooth := {}
		for c in heights:
			if solid.has(c) or old_rect.has_point(c):
				continue
			var sum := 0.0
			var n := 0
			for dx in range(-2, 3):
				for dy in range(-2, 3):
					var q: Vector2i = c + Vector2i(dx, dy)
					if heights.has(q) and not solid.has(q):
						sum += heights[q]
						n += 1
			smooth[c] = sum / n
		for c in smooth:
			var before := _tier(heights[c])
			heights[c] = smooth[c]
			var after := _tier(heights[c])
			if after != before:
				types[c] = _tier_ground(types[c], after)
	# (2026-12-07) Ranh tầng vuông vức: tầng lấy theo khối TIER_BLOCK x TIER_BLOCK ô (độ cao trung
	# bình của ô đất trong khối), nên vách chạy thành đoạn thẳng dài và bẻ góc vuông thay vì
	# răng cưa từng ô. Độ cao từng ô kẹp vào dải của tầng khối (vẫn giữ biến thiên trong dải).
	var block_sum := {}
	var block_n := {}
	for c in heights:
		if solid.has(c) or old_rect.has_point(c):
			continue
		var b := Vector2i(floori(c.x / float(TIER_BLOCK)), floori(c.y / float(TIER_BLOCK)))
		block_sum[b] = block_sum.get(b, 0.0) + heights[c]
		block_n[b] = block_n.get(b, 0) + 1
	var band_lo := [-INF, BAND_HILL, BAND_ROCK, BAND_SNOW]
	var band_hi := [BAND_HILL, BAND_ROCK, BAND_SNOW, INF]
	for c in heights.keys():
		if solid.has(c) or old_rect.has_point(c):
			continue
		var b := Vector2i(floori(c.x / float(TIER_BLOCK)), floori(c.y / float(TIER_BLOCK)))
		var bt := _tier(block_sum[b] / block_n[b])
		var before := _tier(heights[c])
		if bt == before:
			continue
		heights[c] = clampf(heights[c], band_lo[bt] + 0.002, band_hi[bt] - 0.002)
		types[c] = _tier_ground(types[c], bt)
	var tier_of := func(c: Vector2i) -> int:
		return _tier(heights.get(c, 0.0))
	# Vách là dải dày CLIFF_THICK ô ở phía tầng cao, tính từ ô đất tầng thấp giáp nó.
	var cliffs := {}
	var front: Array[Vector2i] = []
	var owner_tier := {}
	for c in heights:
		if solid.has(c) or old_rect.has_point(c) or near_bridge.has(c):
			continue
		var t: int = tier_of.call(c)
		if t == 0:
			continue
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n: Vector2i = c + d
			if types.has(n) and not solid.has(n) and tier_of.call(n) < t:
				cliffs[c] = true
				front.append(c)
				owner_tier[c] = tier_of.call(n)
				break
	for layer in CLIFF_THICK - 1:
		var next: Array[Vector2i] = []
		for c in front:
			for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var n: Vector2i = c + d
				if cliffs.has(n) or solid.has(n) or old_rect.has_point(n) or near_bridge.has(n) or not heights.has(n):
					continue
				# (2026-12-08) Đồi là gờ thấp dày 1 ô: không đắp lớp vách thứ hai lên ô tầng đồi.
				if tier_of.call(n) > owner_tier[c] and tier_of.call(n) >= 2:
					cliffs[n] = true
					owner_tier[n] = owner_tier[c]
					next.append(n)
		front = next
	var opened := 0
	for c in cliffs.keys():
		if pass_noise.get_noise_2d(c.x, c.y) > PASS_NOISE_CUT:
			cliffs.erase(c)
			opened += 1
	for c in cliffs:
		solid[c] = G.CLIFF
	# Mở đèo cho mảng đất bị vách nhốt.
	var extra := 0
	for attempt in 300:
		var land := {}
		for c in types:
			if not solid.has(c):
				land[c] = true
		var reach := _flood(Vector2i(CAMP_CELL), land)
		var fixed := false
		var seen := {}
		for c in land:
			if reach.has(c) or seen.has(c):
				continue
			var part := _flood(c, land)
			seen.merge(part)
			if part.size() < 30:
				continue
			# Vách (dày 1-3 ô) ngăn giữa mảng này và phần đã tới được: mở đèo rộng 3 ô.
			var door: Array[Vector2i] = []
			for p in part:
				for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					var wall: Array[Vector2i] = []
					var q: Vector2i = p + d
					while solid.get(q, -1) == G.CLIFF and wall.size() < 3:
						wall.append(q)
						q += d
					if not wall.is_empty() and reach.has(q):
						door = wall
						break
				if not door.is_empty():
					break
			if door.is_empty():
				continue
			for w in door:
				for k in range(-1, 2):
					for dd in [Vector2i(k, 0), Vector2i(0, k)]:
						if solid.get(w + dd, -1) == G.CLIFF:
							solid.erase(w + dd)
			extra += 1
			fixed = true
		if not fixed:
			break
	print("Vách tầng: %d ô, đèo tự nhiên %d ô, mở thêm %d đèo cho chỗ bị nhốt." % [cliffs.size(), opened, extra])

func _near_land(solid: Dictionary, types: Dictionary, c: Vector2i, r: int) -> bool:
	for dx in range(-r, r + 1):
		for dy in range(-r, r + 1):
			var n := c + Vector2i(dx, dy)
			if types.has(n) and not solid.has(n):
				return true
	return false

func _near_any_water(solid: Dictionary, c: Vector2i) -> bool:
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			if solid.get(c + Vector2i(dx, dy), -1) == G.WATER:
				return true
	return false

# Báo số ô đất chơi được không đi tới được từ Trại (sông, hồ chặn mất).
func _report_reachable(types: Dictionary, solid: Dictionary, locked: Dictionary) -> void:
	var open := {}
	for c in types:
		if not solid.has(c) and not locked.has(c):
			open[c] = true
	var start := Vector2i(CAMP_CELL)
	var reach := _flood(start, open) if open.has(start) else {}
	var lost := open.size() - reach.size()
	print("Đất chơi được: %d ô, không tới được từ Trại: %d ô." % [open.size(), lost])
	# Liệt kê các mảng bị cô lập (để sửa cầu/đèo).
	var seen := {}
	for c in open:
		if reach.has(c) or seen.has(c):
			continue
		var part := _flood(c, open)
		seen.merge(part)
		var box := Rect2i(c, Vector2i.ONE)
		for p in part:
			box = box.expand(p)
		print("  mảng cô lập %d ô, khung %s" % [part.size(), box])

# Ảnh mặt nạ vùng chơi: mỗi ô một điểm ảnh, khoảng cách có dấu tới mép (xem world_terrain.gd).
func _save_play_mask(types: Dictionary, locked: Dictionary, cells: Vector2i) -> void:
	var w := cells.x
	var h := cells.y
	var inside := PackedByteArray()
	inside.resize(w * h)
	for x in w:
		for y in h:
			var c := Vector2i(x, y) + _o
			inside[y * w + x] = 0 if locked.has(c) or not types.has(c) else 1
	var to_out := _chamfer(inside, w, h, 0)
	var to_in := _chamfer(inside, w, h, 1)
	var image := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var range_cells: float = load(TERRAIN_SCRIPT).PLAY_MASK_RANGE
	for x in w:
		for y in h:
			var i := y * w + x
			var signed := to_out[i] - to_in[i]
			var v := clampf((signed + range_cells) / (2.0 * range_cells), 0.0, 1.0)
			image.set_pixel(x, y, Color(v, v, v, 1.0))
	_save(image, PLAY_MASK_PNG)

# Khoảng cách (ô) từ mỗi ô tới ô gần nhất có inside == target (chamfer 2 lượt).
func _chamfer(inside: PackedByteArray, w: int, h: int, target: int) -> PackedFloat32Array:
	var d := PackedFloat32Array()
	d.resize(w * h)
	for i in w * h:
		d[i] = 0.0 if inside[i] == target else 1e9
	var forward := [[-1, 0, 1.0], [0, -1, 1.0], [-1, -1, 1.414], [1, -1, 1.414]]
	for y in h:
		for x in w:
			for k in forward:
				var nx: int = x + k[0]
				var ny: int = y + k[1]
				if nx >= 0 and ny >= 0 and nx < w and ny < h:
					d[y * w + x] = minf(d[y * w + x], d[ny * w + nx] + k[2])
	for y in range(h - 1, -1, -1):
		for x in range(w - 1, -1, -1):
			for k in forward:
				var nx: int = x - k[0]
				var ny: int = y - k[1]
				if nx >= 0 and ny >= 0 and nx < w and ny < h:
					d[y * w + x] = minf(d[y * w + x], d[ny * w + nx] + k[2])
	return d

# Ô nằm trong mảng hình bầu dục có mép lượn theo nhiễu.
func _in_patch(px: Vector2, center: Vector2, radius: Vector2, w: float) -> bool:
	return ((px - center) / radius).length() < 1.0 + w * 0.22

func _near_polyline(p: Vector2, points: Array) -> float:
	var best := INF
	for i in points.size() - 1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		best = minf(best, p.distance_to(a + (b - a) * t))
	return best

func _bridge(o: Vector2i, east_west: bool) -> void:
	for y in T:
		for x in T:
			var along := x if east_west else y
			var across := y if east_west else x
			var c := Color(0.55, 0.38, 0.22) if (along / 4) % 2 == 0 else Color(0.50, 0.34, 0.20)
			if along % 4 == 3:
				c = Color(0.33, 0.22, 0.12)
			if across <= 1 or across >= T - 2:
				c = Color(0.38, 0.25, 0.14)
			if across == 0 or across == T - 1:
				c = Color(0.25, 0.16, 0.09)
			_px(o.x, o.y, x, y, c)
