extends SceneTree

# Nền banner hai nhân vật vòng đặc biệt (2026-12-27), 340x176, kiến trúc phương Tây do chủ dự án chọn, màu trầm theo game:
# cung điện dưới trăng (Sương Ly) và trong nhà thờ (Lạc Nhi), phóng 4 lần rồi ghép ảnh toàn thân bên phải. Tên và khung do
# scripts/character_banner.gd đặt lên trên.
# Chạy: Godot --headless --path . --script res://tools/make_banner_art.gd

const W := 340
const H := 176
var _img: Image
var _rng := RandomNumberGenerator.new()

func _init() -> void:
	_make(&"gacha_special_01", _night)
	_make(&"gacha_special_02", _church)
	quit()

func _make(id: StringName, painter: Callable) -> void:
	_img = Image.create(W, H, false, Image.FORMAT_RGBA8)
	_rng.seed = 11
	painter.call()
	_img.resize(W * 4, H * 4, Image.INTERPOLATE_NEAREST)
	var art := Image.load_from_file(ProjectSettings.globalize_path("res://assets/characters/%s/%s_character.png" % [id, id]))
	# Bóng tím có sẵn dưới chân đổi thành bóng tối cho hợp nền cỏ.
	for y in range(int(art.get_height() * 0.9), art.get_height()):
		for x in art.get_width():
			var c := art.get_pixel(x, y)
			if c.a > 0.0 and c.b > 0.75 and c.r < 0.8 and c.b - c.r > 0.1 and absf(c.r - c.g) < 0.08:
				art.set_pixel(x, y, Color(0.04, 0.05, 0.08, 0.5))
	# Gọt viền sáng còn sót ở mép khi tách nền.
	for _pass in 2:
		var before := art.duplicate() as Image
		for y in range(1, art.get_height() - 1):
			for x in range(1, art.get_width() - 1):
				var c := before.get_pixel(x, y)
				if c.a > 0.0 and minf(c.r, minf(c.g, c.b)) > 0.55:
					for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
						if before.get_pixel(x + d.x, y + d.y).a == 0.0:
							art.set_pixel(x, y, Color(0, 0, 0, 0))
							break
	art.resize(art.get_width() * 664 / art.get_height(), 664, Image.INTERPOLATE_LANCZOS)
	_img.blend_rect(art, Rect2i(Vector2i.ZERO, art.get_size()), Vector2i(W * 4 - 30 - art.get_width(), 30))
	var path := "res://assets/characters/%s/%s_banner.png" % [id, id]
	_img.save_png(ProjectSettings.globalize_path(path))
	print(path)

func _px(x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < W and y < H:
		_img.set_pixel(x, y, _img.get_pixel(x, y).blend(c))

func _rect(x: int, y: int, w: int, h: int, c: Color) -> void:
	for j in h:
		for i in w:
			_px(x + i, y + j, c)

func _disc(cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	for y in range(int(cy - ry), int(cy + ry) + 1):
		for x in range(int(cx - rx), int(cx + rx) + 1):
			if pow((x - cx) / rx, 2) + pow((y - cy) / ry, 2) <= 1.0:
				_px(x, y, c)

# Trời chuyển màu theo bậc, chấm đan xen ở chỗ giáp bậc.
func _sky(colors: Array, bottom: int) -> void:
	for y in bottom:
		var k := float(y) / bottom * (colors.size() - 1) * 4.0
		for x in W:
			var step := floorf(k) + (1.0 if fposmod(k, 1.0) > 0.6 and (x + y) % 2 == 0 else 0.0)
			var t := minf(step / 4.0, colors.size() - 1.001)
			_px(x, y, (colors[int(t)] as Color).lerp(colors[int(t) + 1], fposmod(t, 1.0)))

func _hills(base: float, height: float, freq: float, seed: float, c: Color, rim: Color) -> void:
	for x in W:
		var top := int(base - height * (0.5 + 0.3 * sin(x * freq + seed) + 0.2 * sin(x * freq * 2.7 + seed * 2.0)))
		_rect(x, top, 1, H - top, c)
		_px(x, top, rim)

func _blade(x: int, y: int, h: int, lean: int, c: Color) -> void:
	for j in h:
		var dx := int(lean * pow(float(j) / h, 2))
		_rect(x + dx, y - j, 2 if j < h / 2 else 1, 1, c)

# Hoa trắng năm cánh nhìn nghiêng, nhị vàng.
func _flower(x: int, y: int, r: float, shade: Color, petal: Color) -> void:
	for ring in [[r * 0.62 + 1.0, shade.darkened(0.45)], [r * 0.62, petal]]:
		for k in 5:
			var a := TAU * k / 5.0 - PI / 2.0
			_disc(x + cos(a) * r * 0.75, y + sin(a) * r * 0.62, ring[0], ring[0] * 0.85, ring[1])
	for k in 5:
		var a := TAU * k / 5.0 - PI / 2.0 + 0.35
		_px(x + roundi(cos(a) * r * 0.8), y + roundi(sin(a) * r * 0.7), shade)
	_disc(x, y, maxf(r * 0.3, 1.0), maxf(r * 0.3, 1.0), Color8(226, 184, 92))

func _bush(x: int, y: int, count: int, spread: int, leaf: Color, leaf_light: Color, shade: Color, petal: Color) -> void:
	for i in count * 5:
		_blade(x + _rng.randi_range(-spread, spread), y + 8, _rng.randi_range(12, 24), _rng.randi_range(-7, 7), leaf if i % 3 else leaf_light)
	for i in count:
		_flower(x + _rng.randi_range(-spread, spread), y - _rng.randi_range(0, 13), _rng.randf_range(3.0, 5.0), shade, petal)

func _spark(x: int, y: int, r: int, c: Color) -> void:
	for k in range(-r, r + 1):
		_px(x + k, y, Color(c, 1.0 - absf(k) / (r + 1.0)))
		_px(x, y + k, Color(c, 1.0 - absf(k) / (r + 1.0)))

# Khối đá có đường mạch, sáng trái tối phải.
func _stones(x0: int, y0: int, w: int, h: int, c: Color) -> void:
	for y in h:
		for x in w:
			var k := float(x) / w
			var tone := c.lightened(0.12) if k < 0.2 else (c.darkened(0.22) if k > 0.72 else c)
			if y % 9 == 8 or (x + (y / 9) * 7) % 15 == 14:
				tone = tone.darkened(0.16)
			_px(x0 + x, y0 + y, tone)

# Cửa sổ vòm nhọn: có nằm trong vòm rộng w, đỉnh ở y0, vai ở y0 + rise không.
func _in_arch(x: float, y: float, cx: float, y0: float, half: float, rise: float, y1: float) -> bool:
	if y < y0 or y > y1:
		return false
	if y >= y0 + rise:
		return absf(x - cx) <= half
	var t := (y - y0) / rise
	return absf(x - cx) <= half * sqrt(1.0 - pow(1.0 - t, 1.7))

func _arch(cx: int, y0: int, half: int, rise: int, y1: int, c: Color) -> void:
	for y in range(y0, y1 + 1):
		for x in range(cx - half - 1, cx + half + 2):
			if _in_arch(x, y, cx, y0, half, rise, y1):
				_px(x, y, c)

# Tháp cung điện: thân, cửa sổ sáng đèn, gờ, mái nhọn có cờ.
func _tower(cx: int, base: int, w: int, h: int, roof: int, wall: Color, tile: Color, lit: Color) -> void:
	var x0 := cx - w / 2
	_stones(x0, base - h, w, h, wall)
	_rect(x0 - 2, base - h - 2, w + 4, 3, wall.lightened(0.2))
	_rect(x0 - 2, base - h + 1, w + 4, 1, wall.darkened(0.4))
	for j in roof:
		var half := int((w / 2.0 + 2.0) * pow(float(j) / roof, 1.15))
		for x in range(cx - half, cx + half + 1):
			_px(x, base - h - 2 - roof + j, tile.lightened(0.18) if x < cx - half / 3 else (tile.darkened(0.25) if x > cx + half / 2 else tile))
	_rect(cx, base - h - roof - 7, 1, 6, Color8(196, 164, 96))
	var y := base - h + 7
	while y < base - 9:
		for x in ([cx] if w < 14 else [cx - w / 4, cx + w / 4]):
			_disc(x, y + 2, 4, 5, Color(lit, 0.10))
			_arch(x, y - 1, 1, 2, y + 5, lit)
		y += 14

func _balustrade(y: int, x0: int, x1: int, c: Color) -> void:
	_rect(x0, y, x1 - x0, 3, c.lightened(0.2))
	_rect(x0, y + 3, x1 - x0, 1, c.darkened(0.4))
	_rect(x0, y + 15, x1 - x0, 3, c)
	_rect(x0, y + 18, x1 - x0, 1, c.darkened(0.45))
	for x in range(x0 + 2, x1 - 3, 7):
		_rect(x, y + 4, 3, 11, c)
		_rect(x, y + 4, 1, 11, c.lightened(0.15))
		_rect(x - 1, y + 8, 5, 4, c)
		_px(x - 1, y + 8, c.lightened(0.2))
	for x in range(x0, x1, 56):
		_stones(x, y - 3, 9, 22, c)
		_rect(x - 1, y - 5, 11, 3, c.lightened(0.25))

func _tiles(y0: int, c: Color, vx: int) -> void:
	for y in range(y0, H):
		for x in W:
			var depth := float(y - y0) / (H - y0)
			var row := int(sqrt(depth) * 5.0)
			var col := floori((x - vx) / (16.0 + 30.0 * depth))
			var tone := c.lightened(0.07) if (row + col) % 2 == 0 else c.darkened(0.08)
			_px(x, y, tone.darkened(0.25 * (1.0 - depth)))

func _night() -> void:
	_sky([Color8(8, 10, 26), Color8(20, 20, 48), Color8(46, 38, 78), Color8(78, 66, 112)], 140)
	for i in 90:
		_px(_rng.randi_range(0, W), _rng.randi_range(0, 85), Color(0.85, 0.88, 1.0, _rng.randf_range(0.25, 0.9)))
	for p in [[14, 16], [160, 10], [318, 30]]:
		_spark(p[0], p[1], 2, Color(0.9, 0.92, 1.0))
	for k in 10:
		_disc(202, 42, 30 + k * 3, 30 + k * 3, Color(0.72, 0.76, 1.0, 0.025))
	_disc(202, 42, 27, 27, Color8(206, 210, 234))
	_disc(199, 39, 24, 24, Color8(228, 230, 246))
	for m in [[188, 32, 5], [206, 24, 3], [196, 52, 6], [184, 46, 3]]:
		_disc(m[0], m[1], m[2], m[2] * 0.8, Color8(196, 200, 226))
	for m in [[20, 44, 26], [262, 26, 36], [310, 62, 30]]:
		_disc(m[0], m[1], m[2], 3, Color(0.42, 0.38, 0.62, 0.5))
		_disc(m[0] + 8, m[1] - 3, m[2] * 0.55, 3, Color(0.5, 0.46, 0.7, 0.5))
	_hills(118, 26, 0.031, 1.0, Color8(44, 40, 74), Color8(66, 60, 102))
	# Cung điện: cánh hai bên, sảnh giữa, các tháp cao thấp.
	var wall := Color8(92, 88, 128)
	var tile := Color8(50, 52, 98)
	var lit := Color8(248, 206, 120)
	for t in [[18, 9, 44, 18], [166, 9, 44, 18], [66, 10, 68, 22], [118, 10, 68, 22]]:
		_tower(t[0], 134, t[1], t[2], t[3], wall.darkened(0.22), tile.darkened(0.2), lit.darkened(0.12))
	_stones(8, 104, 168, 32, wall.darkened(0.1))
	for x in range(8, 176, 6):
		_rect(x, 101, 4, 3, wall)
	for t in [[34, 14, 50, 22], [150, 14, 50, 22], [92, 22, 72, 30]]:
		_tower(t[0], 136, t[1], t[2], t[3], wall, tile, lit)
	for x in [50, 62, 74, 110, 122, 134]:
		_disc(x, 118, 6, 8, Color(lit, 0.08))
		_arch(x, 111, 3, 4, 125, wall.lightened(0.2))
		_arch(x, 112, 2, 3, 124, lit)
	_arch(92, 112, 8, 8, 136, wall.lightened(0.25))
	_arch(92, 114, 6, 7, 136, lit.darkened(0.1))
	_arch(92, 118, 3, 5, 136, Color8(255, 236, 180))
	# Hàng cây cắt tỉa, sân thượng lát đá, lan can.
	for x in range(-4, W, 13):
		_disc(x + _rng.randi_range(-2, 2), 138, 9, 7, Color8(22, 34, 48))
		_disc(x - 2, 135, 5, 3, Color8(32, 50, 62))
	_rect(0, 138, W, 10, Color8(18, 28, 42))
	_balustrade(136, -4, W, Color8(92, 88, 124))
	_tiles(155, Color8(74, 72, 108), 170)
	_disc(262, 166, 64, 8, Color(0.6, 0.66, 0.95, 0.14))
	for p in [[8, 172, 5, 16], [58, 178, 3, 16], [118, 179, 3, 16], [334, 172, 4, 12]]:
		_bush(p[0], p[1], p[2], p[3], Color8(22, 48, 44), Color8(46, 84, 74), Color8(170, 176, 218), Color8(232, 234, 250))
	for i in 12:
		var x := _rng.randi_range(6, 330)
		var y := _rng.randi_range(60, 160)
		_rect(x, y, 3, 1, Color8(226, 228, 248))
		_rect(x + 1, y + 1, 2, 1, Color8(168, 172, 214))

func _church() -> void:
	var stone := Color8(104, 90, 88)
	# Tường hậu.
	for y in 150:
		for x in W:
			var tone := stone.darkened(0.34)
			if y % 11 == 10 or (x + (y / 11) * 9) % 19 == 18:
				tone = tone.darkened(0.14)
			_px(x, y, tone)
	# Ba cửa kính màu: giữa cao, hai bên thấp.
	var glass := [Color8(64, 96, 164), Color8(104, 148, 200), Color8(206, 164, 84), Color8(150, 76, 72), Color8(92, 132, 116), Color8(232, 204, 136)]
	for win in [[92, 8, 29, 34, 112], [24, 26, 15, 22, 108], [160, 26, 15, 22, 108], [228, 26, 15, 22, 108], [300, 26, 15, 22, 108]]:
		_arch(win[0], win[1] - 4, win[2] + 4, win[3] + 2, win[4] + 3, stone.lightened(0.16))
		_arch(win[0], win[1] - 1, win[2] + 1, win[3], win[4] + 1, Color8(38, 30, 34))
		for y in range(win[1], win[4] + 1):
			for x in range(win[0] - win[2], win[0] + win[2] + 1):
				if not _in_arch(x, y, win[0], win[1], win[2], win[3], win[4]):
					continue
				var dx := absi(x - win[0])
				# Chì chia ô thoi, thanh dọc.
				if (dx + y) % 9 == 0 or posmod(y - dx, 9) == 0 or (win[2] > 20 and dx in [14, 15]):
					_px(x, y, Color8(48, 40, 48))
					continue
				var pane := absi(int((dx + y) / 9) * 7 + floori((y - dx) / 9.0) * 3)
				var light := 1.0 - absf(y - 48.0) / 120.0
				var c: Color = glass[pane % 6] if pane % 5 < 3 else glass[pane % 2]
				_px(x, y, c.lerp(Color8(255, 238, 190), 0.30 * light))
	# Thập tự sáng ở cửa giữa.
	for g in [[9, 0.10], [6, 0.16]]:
		_rect(92 - g[0], 24 - g[0], g[0] * 2 + 1, 52 + g[0] * 2, Color(1.0, 0.92, 0.66, g[1]))
		_rect(76 - g[0], 40 - g[0], 33 + g[0] * 2, g[0] * 2 + 1, Color(1.0, 0.92, 0.66, g[1]))
	_rect(90, 24, 5, 52, Color8(196, 150, 76))
	_rect(77, 38, 31, 5, Color8(196, 150, 76))
	_rect(91, 25, 3, 50, Color8(255, 240, 196))
	_rect(78, 39, 29, 3, Color8(255, 240, 196))
	# Cột đá có bệ và đầu cột, vòm nối giữa các cột.
	for cx in [-2, 58, 126, 194, 264, 338]:
		_stones(cx - 6, 0, 12, 142, stone)
		_rect(cx - 9, 20, 18, 4, stone.lightened(0.2))
		_rect(cx - 8, 24, 16, 2, stone.darkened(0.35))
		_rect(cx - 9, 134, 18, 4, stone.lightened(0.16))
		_rect(cx - 10, 138, 20, 8, stone.darkened(0.1))
	# Cờ xanh treo cột.
	for cx in [58, 126]:
		for y in range(30, 78):
			var cut := maxi(0, y - 70)
			for x in range(cx - 7 + cut, cx + 8 - cut):
				_px(x, y, Color8(190, 150, 80) if x < cx - 5 + cut or x > cx + 5 - cut or y < 32 else Color8(46, 62, 118))
		_rect(cx, 40, 1, 17, Color8(226, 190, 112))
		_rect(cx - 3, 45, 7, 1, Color8(226, 190, 112))
	# Tia nắng qua cửa kính.
	for ray in [[62, 26], [98, 20], [150, 22], [218, 26]]:
		for y in range(20, 160):
			_rect(ray[0] + int((y - 20) * 0.55), y, ray[1], 1, Color(1.0, 0.9, 0.62, 0.065))
	_tiles(146, Color8(122, 100, 88), 170)
	_disc(262, 166, 66, 9, Color(1.0, 0.88, 0.56, 0.2))
	_disc(262, 166, 58, 7, Color(1.0, 0.88, 0.56, 0.12))
	# Giá nến ba ngọn cạnh cột.
	_rect(176, 118, 3, 36, Color8(38, 28, 24))
	_rect(177, 118, 1, 36, Color8(190, 150, 80))
	_rect(171, 153, 13, 3, Color8(38, 28, 24))
	_rect(168, 118, 19, 3, Color8(38, 28, 24))
	_rect(169, 119, 17, 1, Color8(190, 150, 80))
	for candle in [[168, 9], [176, 13], [184, 9]]:
		for k in 4:
			_disc(candle[0] + 1, 113 - candle[1], 4 + k * 3, 4 + k * 3, Color(1.0, 0.82, 0.42, 0.07))
		_rect(candle[0] - 1, 118 - candle[1], 5, candle[1], Color8(38, 28, 24))
		_rect(candle[0], 119 - candle[1], 3, candle[1] - 1, Color8(236, 222, 190))
		_rect(candle[0], 113 - candle[1], 2, 4, Color8(250, 190, 90))
		_px(candle[0], 112 - candle[1], Color8(255, 236, 170))
	for p in [[6, 174, 4, 12], [104, 179, 3, 18], [168, 179, 2, 12], [334, 172, 4, 12]]:
		_bush(p[0], p[1], p[2], p[3], Color8(58, 72, 32), Color8(104, 116, 52), Color8(214, 190, 150), Color8(250, 242, 222))
	for i in 34:
		_px(_rng.randi_range(20, 320), _rng.randi_range(40, 160), Color(1.0, 0.94, 0.66, 0.75))
