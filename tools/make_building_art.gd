extends SceneTree

# (2026-12-22) Vẽ hình pixel cho các công trình trước đây vẽ phẳng bằng code hoặc chưa hợp kiểu: Cửa hàng (sạp
# hàng), Giếng nước, Bếp, Ruộng, Tường đá, Cổng (đóng/mở). Cùng kiểu các hình trong assets/art_ai/ (lều tranh, kho
# gỗ, tháp canh): nhìn chéo từ trên, viền nâu đen, gỗ xám nâu cũ, mái tranh rơm, lốm đốm. Màu đá và nước lấy từ
# terrain_tiles.png (tảng đá, mặt nước) cho hợp bản đồ.
# Chủ dự án: sạp hàng phải kiểu thời xưa (bản mái vải sọc đầu tiên trông hiện đại), nhỏ hơn chút, và các công
# trình đồng bộ kiểu với nhau.
# Chạy: Godot --headless --path . -s tools/make_building_art.gd  → assets/art_ai/*.png
#
# Hình đặt sát đáy ô nền (base_building.gd), nên phần nhô lên trên ô là mái / tường. Ruộng và Bếp còn lớp vẽ
# bằng code chồng lên (mầm cây, lửa, khói) theo tọa độ ô nền: luống ruộng ở y 7/18/28, bếp lửa ở giữa đáy.

const OUTLINE := Color8(38, 30, 28)
const WOOD_DARK := Color8(66, 52, 45)
const WOOD := Color8(104, 86, 74)
const WOOD_LIGHT := Color8(138, 118, 100)
const THATCH_DARK := Color8(118, 96, 64)
const THATCH := Color8(166, 140, 94)
const THATCH_LIGHT := Color8(196, 172, 122)
const STONE_OUT := Color8(40, 44, 40)
const STONE_DARK := Color8(76, 80, 72)
const STONE := Color8(112, 112, 104)
const STONE_LIGHT := Color8(144, 144, 128)
const STONE_HI := Color8(168, 168, 152)
const WATER := Color8(48, 112, 152)
const WATER_DARK := Color8(40, 96, 136)
const WATER_LIGHT := Color8(104, 168, 200)
const SOIL := Color8(92, 62, 42)
const SOIL_DARK := Color8(62, 42, 30)
const SOIL_LIGHT := Color8(118, 82, 56)
const SACK := Color8(170, 152, 120)
const SACK_DARK := Color8(128, 112, 86)
const CLAY := Color8(140, 92, 70)
const CLAY_DARK := Color8(98, 64, 50)
const APPLE := Color8(150, 66, 56)
const APPLE_LIGHT := Color8(184, 96, 78)
const IRON := Color8(52, 52, 56)
const IRON_LIGHT := Color8(92, 92, 98)

var img: Image
var W := 0
var H := 0

func _initialize() -> void:
	_make("shop_stall", 46, 42, _shop)
	_make("well", 32, 42, _well)
	_make("kitchen", 34, 40, _kitchen)
	_make("farm", 32, 32, _farm)
	_make("stone_wall", 32, 26, _stone_wall)
	_make("gate_closed", 32, 30, _gate.bind(false))
	_make("gate_open", 32, 30, _gate.bind(true))
	# (2026-12-22) Xoay dọc (ô nền 1×2 = 16×32): rào, tường, cổng chạy theo chiều bắc - nam. Hàng rào ngang vẽ
	# lại kiểu cọc gỗ có thanh ngang (hình fence.png cũ chỉ là một khúc gỗ nằm).
	_make("fence_h", 32, 22, _fence_h)
	_make("fence_v", 16, 40, _fence_v)
	_make("stone_wall_v", 16, 42, _stone_wall_v)
	_make("gate_closed_v", 16, 42, _gate_v.bind(false))
	_make("gate_open_v", 16, 42, _gate_v.bind(true))
	quit()

func _make(file: String, w: int, h: int, painter: Callable) -> void:
	W = w
	H = h
	img = Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	painter.call()
	img.save_png(ProjectSettings.globalize_path("res://assets/art_ai/%s.png" % file))
	print("%s: %dx%d" % [file, W, H])

# --------------------------------------------------------------- công cụ vẽ

# Số giả ngẫu nhiên cố định theo ô: lốm đốm, lần nào chạy cũng ra một hình.
func _noise(x: int, y: int) -> float:
	return fmod(absf(sin(float(x) * 12.9898 + float(y) * 78.233) * 43758.5453), 1.0)

func _px(x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < W and y < H:
		img.set_pixel(x, y, c)

func _rect(x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			_px(x, y, c)

func _speckle(x0: int, y0: int, x1: int, y1: int, base: Color, dark: Color, light: Color) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var n := _noise(x, y)
			_px(x, y, dark if n < 0.18 else (light if n > 0.86 else base))

func _ellipse(cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
		for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
			var dx := (x + 0.5 - cx) / rx
			var dy := (y + 0.5 - cy) / ry
			if dx * dx + dy * dy <= 1.0:
				_px(x, y, c)

func _shadow(cy: float, rx: float, ry: float) -> void:
	_ellipse(W / 2.0, cy, rx, ry, Color(0, 0, 0, 0.28))

func _post(x: int, y0: int, y1: int) -> void:
	_rect(x - 1, y0, x + 2, y1, OUTLINE)
	_speckle(x, y0, x + 1, y1 - 1, WOOD, WOOD_DARK, WOOD_LIGHT)
	_rect(x, y0, x, y1 - 1, WOOD_LIGHT.darkened(0.1))

# Mái tranh dốc về phía trước: mép sau (y_top, x a0..a1) hẹp, mép trước (y_bot, x b0..b1) rộng, rơm rủ ở mép.
func _thatch(y_top: int, y_bot: int, a0: int, a1: int, b0: int, b1: int) -> void:
	for y in range(y_top + 1, y_bot):
		var t := float(y - y_top) / float(y_bot - y_top)
		var x0 := int(round(lerpf(a0, b0, t)))
		var x1 := int(round(lerpf(a1, b1, t)))
		for x in range(x0, x1 + 1):
			var n := _noise(x, y * 3)
			var c := THATCH
			if n < 0.22 or ((x + y * 2) % 5 == 0 and n < 0.5):
				c = THATCH_DARK
			elif n > 0.8:
				c = THATCH_LIGHT
			if t > 0.78:
				c = c.darkened(0.12)
			_px(x, y, c)
		_px(x0, y, OUTLINE)
		_px(x1, y, OUTLINE)
	_rect(a0, y_top, a1, y_top, OUTLINE)
	_rect(a0, y_top + 1, a1, y_top + 2, THATCH_DARK)
	for x in range(a0 + 2, a1, 6):
		_px(x, y_top + 1, OUTLINE)
		_px(x, y_top + 2, OUTLINE)
	for x in range(b0, b1 + 1):
		var hang := 1 + int(_noise(x, 99) * 3.0)
		for y in range(y_bot, y_bot + hang):
			_px(x, y, THATCH_DARK if (x + y) % 2 == 0 else THATCH)
		_px(x, y_bot + hang, OUTLINE)

# Khối đá xây: mặt trên sáng, mặt trước các viên đá so le có mạch vữa.
func _masonry(x0: int, y0: int, x1: int, y1: int, top_h: int) -> void:
	_rect(x0, y0, x1, y1, STONE_OUT)
	_speckle(x0 + 1, y0 + 1, x1 - 1, y0 + top_h, STONE_LIGHT, STONE, STONE_HI)
	_speckle(x0 + 1, y0 + top_h + 1, x1 - 1, y1 - 1, STONE, STONE_DARK, STONE_LIGHT)
	_rect(x0 + 1, y0 + top_h + 1, x1 - 1, y0 + top_h + 1, STONE_OUT)
	var row := 0
	var y := y0 + top_h + 5
	while y < y1:
		_rect(x0 + 1, y, x1 - 1, y, STONE_DARK)
		var x := x0 + (3 if row % 2 == 0 else 6)
		while x < x1:
			_rect(x, y - 3, x, y - 1, STONE_DARK)
			_px(x + 1, y - 3, STONE_HI)
			x += 7
		row += 1
		y += 4

# --------------------------------------------------------------- công trình

func _shop() -> void:
	_shadow(38.5, 22.0, 3.0)
	_post(9, 7, 24)
	_post(35, 7, 24)
	# Quầy.
	_rect(2, 23, 43, 27, OUTLINE)
	_speckle(3, 24, 42, 25, WOOD_LIGHT, WOOD, WOOD_LIGHT.lightened(0.08))
	_speckle(3, 26, 42, 26, WOOD, WOOD_DARK, WOOD_LIGHT)
	_rect(3, 27, 42, 39, OUTLINE)
	for row in 3:
		var y0 := 28 + row * 4
		_speckle(4, y0, 41, y0 + 2, WOOD, WOOD_DARK, WOOD_LIGHT)
		_rect(4, y0, 41, y0, WOOD_LIGHT.darkened(0.05))
		var joint := 15 + row * 8
		_rect(joint, y0, joint, y0 + 2, WOOD_DARK)
	# Hàng bày: thùng gỗ, bao tải, giỏ táo, hũ gốm.
	_rect(5, 13, 12, 24, OUTLINE)
	_speckle(6, 14, 11, 23, WOOD, WOOD_DARK, WOOD_LIGHT)
	_rect(6, 14, 11, 14, WOOD_LIGHT)
	for y in [17, 21]:
		_rect(6, y, 11, y, IRON)
	_rect(14, 17, 21, 24, OUTLINE)
	_speckle(15, 19, 20, 23, SACK, SACK_DARK, SACK.lightened(0.1))
	_rect(16, 16, 19, 18, OUTLINE)
	_rect(17, 17, 18, 17, SACK_DARK)
	_rect(23, 20, 31, 24, OUTLINE)
	_speckle(24, 22, 30, 23, Color8(150, 118, 76), Color8(110, 86, 56), Color8(176, 146, 98))
	for p in [Vector2i(25, 20), Vector2i(28, 19), Vector2i(30, 20)]:
		_rect(p.x - 1, p.y - 1, p.x + 1, p.y + 1, OUTLINE)
		_rect(p.x - 1, p.y, p.x, p.y, APPLE)
		_px(p.x, p.y - 1, APPLE_LIGHT)
	for j in [Vector2i(35, 18), Vector2i(40, 20)]:
		_rect(j.x - 2, j.y, j.x + 2, 24, OUTLINE)
		_rect(j.x - 1, j.y + 1, j.x + 1, 23, CLAY)
		_rect(j.x - 1, j.y + 1, j.x + 1, j.y + 1, CLAY_DARK)
		_px(j.x - 1, j.y + 3, CLAY.lightened(0.2))
		_rect(j.x - 1, j.y - 1, j.x + 1, j.y - 1, OUTLINE)
	_post(3, 14, 40)
	_post(41, 14, 40)
	_thatch(1, 13, 8, 37, 1, 44)

func _well() -> void:
	_shadow(37.5, 14.0, 3.5)
	# Thành giếng đá tròn nhìn chéo: mặt trên là vành elip, thân đá phía trước.
	_ellipse(16, 30, 13, 9, STONE_OUT)
	_rect(3, 30, 28, 38, STONE_OUT)
	_ellipse(16, 38, 13, 3.5, STONE_OUT)
	for y in range(30, 39):
		for x in range(4, 28):
			var n := _noise(x, y)
			var c := STONE if n > 0.2 else STONE_DARK
			if (y - 30) % 4 == 3 or (x + (y / 4) * 3) % 6 == 0:
				c = STONE_DARK
			_px(x, y, c)
	_ellipse(16, 38, 12, 2.5, STONE)
	_ellipse(16, 30, 12, 8, STONE_LIGHT)
	for i in 10:
		var a := TAU * i / 10.0
		_px(int(16 + cos(a) * 10.5), int(30 + sin(a) * 6.8), STONE_DARK)
	_ellipse(16, 30, 9, 5.5, STONE_OUT)
	_ellipse(16, 30.5, 8, 4.5, WATER)
	_ellipse(16, 31.5, 7, 3, WATER_DARK)
	_rect(12, 28, 14, 28, WATER_LIGHT)
	_px(19, 30, WATER_LIGHT)
	# Hai cột, trục quay, gầu treo.
	_post(3, 12, 32)
	_post(27, 12, 32)
	_rect(4, 15, 28, 16, OUTLINE)
	_rect(5, 15, 27, 15, WOOD_LIGHT)
	_rect(15, 17, 15, 22, OUTLINE)
	_rect(13, 22, 18, 26, OUTLINE)
	_speckle(14, 23, 17, 25, WOOD, WOOD_DARK, WOOD_LIGHT)
	_rect(14, 24, 17, 24, IRON)
	_thatch(1, 11, 7, 25, 0, 31)

func _kitchen() -> void:
	_shadow(36.5, 16.0, 3.0)
	# Nền đất nện dưới mái.
	_ellipse(17, 31, 15, 6, SOIL_DARK)
	_ellipse(17, 31, 14, 5, SOIL)
	# Bếp đá chữ U, nồi gang treo trên kiềng.
	for s in [Vector2i(9, 31), Vector2i(12, 34), Vector2i(17, 35), Vector2i(22, 34), Vector2i(25, 31)]:
		_ellipse(s.x, s.y, 3, 2.2, STONE_OUT)
		_ellipse(s.x, s.y - 0.3, 2.2, 1.5, STONE)
		_px(s.x - 1, s.y - 1, STONE_HI)
	_rect(10, 18, 10, 30, OUTLINE)
	_rect(24, 18, 24, 30, OUTLINE)
	_rect(10, 18, 24, 18, OUTLINE)
	_rect(17, 18, 17, 21, OUTLINE)
	_ellipse(17, 26, 5.5, 4.5, OUTLINE)
	_ellipse(17, 26, 4.5, 3.5, IRON)
	_rect(13, 22, 21, 23, OUTLINE)
	_rect(14, 22, 20, 22, IRON_LIGHT)
	_px(15, 25, IRON_LIGHT)
	# Củi và hũ bên cạnh.
	_rect(26, 33, 32, 35, OUTLINE)
	_rect(27, 34, 31, 34, WOOD_LIGHT)
	_rect(26, 30, 32, 32, OUTLINE)
	_rect(27, 31, 31, 31, WOOD)
	_rect(2, 27, 6, 34, OUTLINE)
	_rect(3, 28, 5, 33, CLAY)
	_px(3, 29, CLAY.lightened(0.2))
	# Mái tranh che một nửa, 4 cột.
	_post(2, 11, 36)
	_post(30, 11, 36)
	_thatch(1, 12, 6, 28, 0, 33)

func _farm() -> void:
	# Ô đất 32×32 khớp ô nền: bờ gỗ thấp, 3 luống (rãnh tối ở y 7, 18, 28 cho mầm cây vẽ bằng code).
	_rect(0, 0, 31, 31, OUTLINE)
	_speckle(1, 1, 30, 30, SOIL, SOIL_DARK, SOIL_LIGHT)
	for y in [7, 18, 28]:
		_rect(2, y - 3, 29, y - 2, SOIL_LIGHT)
		_rect(2, y, 29, y + 1, SOIL_DARK)
		for x in range(3, 29, 4):
			_px(x, y - 3, SOIL_LIGHT.lightened(0.08))
	# Bờ ván và cọc góc.
	for e in [[0, 0, 31, 1], [0, 30, 31, 31]]:
		_speckle(e[0], e[1], e[2], e[3], WOOD, WOOD_DARK, WOOD_LIGHT)
	_rect(0, 0, 31, 0, OUTLINE)
	_rect(0, 31, 31, 31, OUTLINE)
	for x in [0, 30]:
		_rect(x, 0, x + 1, 31, OUTLINE)
		_rect(x, 1, x, 30, WOOD)
	for c in [Vector2i(0, 0), Vector2i(29, 0), Vector2i(0, 29), Vector2i(29, 29)]:
		_rect(c.x, c.y, c.x + 2, c.y + 2, OUTLINE)
		_px(c.x + 1, c.y + 1, WOOD_LIGHT)

func _stone_wall() -> void:
	_rect(0, 24, 31, 25, Color(0, 0, 0, 0.25))
	_masonry(0, 0, 31, 24, 4)
	# Rêu lấm tấm chân tường cho hợp bãi cỏ.
	for x in range(1, 31):
		if _noise(x, 7) > 0.7:
			_px(x, 23, Color8(72, 88, 72))

func _gate(open: bool) -> void:
	_rect(0, 28, 31, 29, Color(0, 0, 0, 0.25))
	# Hai trụ đá hai đầu.
	_masonry(0, 0, 6, 28, 3)
	_masonry(25, 0, 31, 28, 3)
	if open:
		# Cánh gập sát trụ, giữa trống.
		for x in [7, 21]:
			_rect(x, 5, x + 3, 27, OUTLINE)
			_speckle(x + 1, 6, x + 2, 26, WOOD, WOOD_DARK, WOOD_LIGHT)
			_rect(x + 1, 10, x + 2, 10, IRON)
			_rect(x + 1, 21, x + 2, 21, IRON)
		return
	for i in 2:
		var x0 := 7 + i * 9
		var x1 := x0 + 8
		_rect(x0, 5, x1, 27, OUTLINE)
		_speckle(x0 + 1, 6, x1 - 1, 26, WOOD, WOOD_DARK, WOOD_LIGHT)
		for x in range(x0 + 3, x1, 3):
			_rect(x, 6, x, 26, WOOD_DARK)
		# Nẹp chéo và đai sắt.
		for k in 19:
			var y := 7 + k
			var x := x0 + 1 + int(k * 6.0 / 18.0) if i == 0 else x1 - 1 - int(k * 6.0 / 18.0)
			_px(x, y, WOOD_LIGHT)
		_rect(x0 + 1, 9, x1 - 1, 9, IRON)
		_rect(x0 + 1, 22, x1 - 1, 22, IRON)
	_px(15, 16, IRON_LIGHT)
	_px(17, 16, IRON_LIGHT)

# Cọc gỗ đứng nhìn chéo: đầu cọc vát nhọn, thân lốm đốm.
func _stake(x: int, y0: int, y1: int) -> void:
	_rect(x - 1, y0 + 1, x + 2, y1, OUTLINE)
	_px(x, y0, OUTLINE)
	_px(x + 1, y0, OUTLINE)
	_speckle(x, y0 + 1, x + 1, y1 - 1, WOOD, WOOD_DARK, WOOD_LIGHT)
	_px(x, y0 + 1, WOOD_LIGHT)

func _fence_h() -> void:
	_rect(0, 20, 31, 21, Color(0, 0, 0, 0.25))
	for y in [6, 13]:
		_rect(0, y, 31, y + 2, OUTLINE)
		_speckle(0, y + 1, 31, y + 1, WOOD, WOOD_DARK, WOOD_LIGHT)
	for x in [2, 15, 28]:
		_stake(x, 1, 20)

func _fence_v() -> void:
	# Rào chạy dọc: nhìn từ trên thấy hai thanh ngang thành hai sọc dọc nối các cọc.
	_rect(3, 38, 12, 39, Color(0, 0, 0, 0.25))
	for x in [4, 11]:
		_rect(x - 1, 8, x + 1, 36, OUTLINE)
		_speckle(x, 8, x, 36, WOOD, WOOD_DARK, WOOD_LIGHT)
	for y in [2, 16, 30]:
		_rect(5, y + 1, 10, y + 9, OUTLINE)
		_speckle(6, y + 2, 9, y + 8, WOOD, WOOD_DARK, WOOD_LIGHT)
		_rect(6, y + 2, 9, y + 3, WOOD_LIGHT)
		_rect(6, y, 9, y, OUTLINE)

func _stone_wall_v() -> void:
	# Tường chạy dọc: mặt trên dài (đá xếp so le nhìn từ trên), mặt trước ngắn ở đầu dưới.
	_rect(1, 40, 14, 41, Color(0, 0, 0, 0.25))
	_rect(0, 0, 15, 40, STONE_OUT)
	_speckle(1, 1, 14, 30, STONE_LIGHT, STONE, STONE_HI)
	for y in range(5, 30, 5):
		_rect(1, y, 14, y, STONE_DARK)
		var x := 5 if (y / 5) % 2 == 0 else 9
		_rect(x, y - 4, x, y - 1, STONE_DARK)
	_rect(1, 31, 14, 31, STONE_OUT)
	_speckle(1, 32, 14, 39, STONE, STONE_DARK, STONE_LIGHT)
	_rect(1, 35, 14, 35, STONE_DARK)
	_rect(7, 32, 7, 34, STONE_DARK)
	_rect(4, 36, 4, 39, STONE_DARK)
	_rect(11, 36, 11, 39, STONE_DARK)
	for y in range(2, 30):
		if _noise(3, y) > 0.8:
			_px(1, y, Color8(72, 88, 72))

func _gate_v(open: bool) -> void:
	_rect(1, 40, 14, 41, Color(0, 0, 0, 0.25))
	# Trụ đá ở hai đầu (bắc, nam).
	for y0 in [0, 28]:
		_rect(1, y0, 14, y0 + 13, STONE_OUT)
		_speckle(2, y0 + 1, 13, y0 + 5, STONE_LIGHT, STONE, STONE_HI)
		_rect(2, y0 + 6, 13, y0 + 6, STONE_OUT)
		_speckle(2, y0 + 7, 13, y0 + 12, STONE, STONE_DARK, STONE_LIGHT)
		_rect(2, y0 + 9, 13, y0 + 9, STONE_DARK)
	# Cánh gỗ nhìn nghiêng từ trên: dải ván dọc ở giữa, đai sắt.
	if open:
		for y in [14, 22]:
			_rect(4, y, 11, y + 5, OUTLINE)
			_speckle(5, y + 1, 10, y + 4, WOOD, WOOD_DARK, WOOD_LIGHT)
		return
	_rect(4, 13, 11, 28, OUTLINE)
	_speckle(5, 14, 10, 27, WOOD, WOOD_DARK, WOOD_LIGHT)
	_rect(5, 14, 5, 27, WOOD_LIGHT)
	_rect(5, 20, 10, 21, OUTLINE)
	for y in [16, 25]:
		_rect(5, y, 10, y, IRON)
