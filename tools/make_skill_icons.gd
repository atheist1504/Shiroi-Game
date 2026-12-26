extends SceneTree

# Vẽ icon kỹ năng pixel 16×16 cho ô tròn trên HUD, mỗi kiểu hình "fx" trong SKILL_KITS
# (party_manager.gd) một icon, giống hình hiệu ứng trong game. Thêm viền tối 1 điểm quanh hình.
# Chạy: Godot --headless --path . -s tools/make_skill_icons.gd  (rồi --import)
# Ra: assets/ui/skills/<fx>.png

const OUT_DIR := "res://assets/ui/skills/"
const S := 16
const OUTLINE := Color8(28, 18, 20)

var img: Image

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	for fx in ["crescent", "orb", "arrow", "arrows", "fire", "firewave", "water", "cyclone", "quake", "smash", "shield", "wall", "luu_anh", "dash", "flurry", "sword_heart", "seal", "hymn", "sanctuary", "buff"]:
		img = Image.create(S, S, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		call("_" + fx)
		_outline()
		img.save_png(ProjectSettings.globalize_path(OUT_DIR + fx + ".png"))
	print("Đã vẽ 20 icon kỹ năng")
	quit()

# --- Hình ---

# Phong Nhận: lưỡi gió hình trăng khuyết.
func _crescent() -> void:
	for y in S:
		for x in S:
			var outer := _d(x, y, 7.5, 7.5) <= 6.2
			var cut := _d(x, y, 5.0, 6.5) <= 5.2
			if outer and not cut:
				_p(x, y, Color8(150, 240, 225) if _d(x, y, 7.5, 7.5) > 5.0 else Color8(70, 190, 180))

# Thủy Cầu: cầu nước, đốm sáng, giọt văng.
func _orb() -> void:
	_disc(7.5, 8.0, 4.8, Color8(60, 130, 220))
	_disc(7.0, 7.5, 3.4, Color8(90, 170, 240))
	_p(5, 5, Color8(220, 240, 255)); _p(6, 5, Color8(220, 240, 255)); _p(5, 6, Color8(220, 240, 255))
	_p(13, 3, Color8(90, 170, 240)); _p(2, 13, Color8(90, 170, 240)); _p(13, 13, Color8(60, 130, 220))

# Tên Gió Tỏa: mũi tên chéo.
func _arrow() -> void:
	_line(3, 12, 11, 4, Color8(170, 120, 70))
	for p in [Vector2i(12, 3), Vector2i(11, 3), Vector2i(10, 3), Vector2i(12, 4), Vector2i(12, 5), Vector2i(11, 4)]:
		_p(p.x, p.y, Color8(210, 215, 220))
	for p in [Vector2i(2, 12), Vector2i(2, 11), Vector2i(3, 13), Vector2i(4, 13), Vector2i(1, 12)]:
		_p(p.x, p.y, Color8(140, 230, 200))

# Mưa Tên: ba mũi tên cắm xuống.
func _arrows() -> void:
	for x in [3, 8, 12]:
		var top := 2 if x == 8 else 4
		_line(x, top, x, top + 7, Color8(170, 120, 70))
		_p(x, top + 8, Color8(210, 215, 220)); _p(x - 1, top + 7, Color8(210, 215, 220)); _p(x + 1, top + 7, Color8(210, 215, 220))
		_p(x - 1, top, Color8(140, 230, 200)); _p(x + 1, top, Color8(140, 230, 200))

# Búa Nung: ngọn lửa.
func _fire() -> void:
	_flame(7.5, 10.0, 4.6, 2, Color8(220, 70, 40))
	_flame(7.5, 11.0, 2.8, 5, Color8(250, 170, 50))
	_disc(7.5, 12.0, 1.2, Color8(255, 240, 150))

# Lò Rèn Bùng Cháy: sóng lửa nhiều ngọn trên mặt đất.
func _firewave() -> void:
	for cx in [3.5, 8.0, 12.5]:
		var tip := 3 if cx == 8.0 else 6
		_flame(cx, 11.5, 2.6, tip, Color8(220, 70, 40))
		_flame(cx, 12.0, 1.4, tip + 3, Color8(250, 170, 50))
	_line(0, 14, 15, 14, Color8(120, 70, 40))

# Suối Dược: giọt nước với dấu cộng hồi máu.
func _water() -> void:
	_flame(7.5, 9.5, 5.0, 1, Color8(60, 140, 220))
	_disc(7.5, 9.5, 3.6, Color8(90, 175, 240))
	for i in range(-2, 3):
		_p(7 + i, 9, Color8(120, 240, 140)); _p(8 + i, 9, Color8(120, 240, 140))
		_p(7, 9 + i, Color8(120, 240, 140)); _p(8, 9 + i, Color8(120, 240, 140))

# Bão Phong: lốc xoáy, trên rộng dưới hẹp.
func _cyclone() -> void:
	var rows := [[2, 6, 0], [4, 5, 1], [6, 4, 0], [8, 3, 1], [10, 2, 2], [12, 1, 1]]
	for r in rows:
		var y: int = r[0]
		var half: int = r[1]
		var shift: int = r[2]
		_line(8 - half + shift, y, 7 + half + shift, y, Color8(170, 235, 225))
		_line(8 - half + shift + 1, y + 1, 7 + half + shift - 1, y + 1, Color8(90, 190, 180))

# Địa Chấn: mặt đất nứt, đá văng.
func _quake() -> void:
	for y in range(9, 15):
		_line(1, y, 14, y, Color8(140, 95, 55) if y < 11 else Color8(110, 72, 42))
	for p in [Vector2i(7, 9), Vector2i(8, 10), Vector2i(7, 11), Vector2i(8, 12), Vector2i(9, 13), Vector2i(8, 14), Vector2i(6, 12), Vector2i(5, 13)]:
		_p(p.x, p.y, OUTLINE)
	_disc(3.5, 5.0, 1.5, Color8(150, 140, 130)); _disc(11.5, 3.5, 1.5, Color8(150, 140, 130)); _p(8, 6, Color8(150, 140, 130))

# Búa Nghiêm Túc: búa tạ.
func _smash() -> void:
	_line(3, 13, 9, 7, Color8(150, 100, 55))
	_line(4, 13, 10, 7, Color8(120, 80, 45))
	for y in range(2, 9):
		for x in range(8, 14):
			if (x + y) >= 12 and (x + y) <= 19 and abs((x - y) - 6) <= 3:
				_p(x, y, Color8(170, 170, 180) if x - y < 6 else Color8(120, 120, 135))

# Khiên Đá: khiên đá đầu bằng, đáy nhọn, sống giữa sáng.
func _shield() -> void:
	for y in range(2, 15):
		var half := 5 if y <= 9 else 5 - (y - 9)
		if half > 0:
			_line(8 - half, y, 7 + half, y, Color8(135, 130, 120))
	for y in range(3, 13):
		_line(7, y, 8, y, Color8(190, 185, 170))
	_line(3, 2, 12, 2, Color8(175, 170, 158))

# Thành Trì: tường đá ba khối xếp chồng.
func _wall() -> void:
	for b in [Rect2i(1, 9, 6, 5), Rect2i(9, 9, 6, 5), Rect2i(5, 3, 6, 5)]:
		for y in range(b.position.y, b.end.y):
			_line(b.position.x, y, b.end.x - 1, y, Color8(160, 150, 135) if y == b.position.y else Color8(118, 108, 98))

# Lưu Ảnh (kỹ năng vùng Q, 2026-12-21): bóng người xanh trăng, quầng hồi máu xanh lục.
func _luu_anh() -> void:
	for y in S:
		for x in S:
			var d := _d(x, y, 7.5, 9.0)
			if d <= 7.0 and d > 5.6:
				_p(x, y, Color8(110, 230, 170))
	_disc(7.5, 4.5, 2.2, Color8(200, 225, 255))
	for y in range(7, 13):
		var half := 2 if y < 11 else 3
		_line(8 - half, y, 7 + half, y, Color8(150, 185, 240))
	_line(7, 8, 8, 8, Color8(220, 240, 255))

# --- Bút vẽ ---

# --- Hai nhân vật đặc biệt (2026-12-26) ---

const STEEL := Color8(225, 238, 255)
const ICE := Color8(110, 165, 235)
const HOLY := Color8(255, 220, 120)
const HOLY_LIGHT := Color8(255, 248, 215)

# Lướt Kiếm: lưỡi kiếm lao, vệt phía sau.
func _dash() -> void:
	for i in 3:
		_line(1, 5 + i * 3, 5 + i, 5 + i * 3, ICE)
	_line(5, 11, 13, 3, STEEL); _line(6, 11, 13, 4, STEEL); _line(4, 10, 7, 13, Color8(190, 150, 80))

# Kiếm Vũ: ba vệt chém quanh tâm.
func _flurry() -> void:
	for y in S:
		for x in S:
			var d := _d(x, y, 7.5, 7.5)
			var a := fposmod(atan2(y - 7.5, x - 7.5), TAU / 3.0)
			if d > 4.2 and d < 6.8 and a > 0.45:
				_p(x, y, STEEL if d > 5.4 else ICE)
	_disc(7.5, 7.5, 1.6, STEEL)

# Kiếm Tâm: kiếm dựng đứng trong hào quang.
func _sword_heart() -> void:
	_disc(7.5, 7.5, 6.3, ICE.darkened(0.45)); _disc(7.5, 7.5, 5.2, ICE.darkened(0.2))
	for x in [7, 8]: _line(x, 2, x, 10, STEEL)
	_line(5, 10, 10, 10, Color8(230, 190, 100)); _line(7, 11, 7, 13, Color8(150, 105, 60)); _line(8, 11, 8, 13, Color8(150, 105, 60))

# Vòng ấn sáng: icon Thánh Ca (chiêu R của Lạc Nhi).
func _seal() -> void:
	_disc(7.5, 7.5, 6.3, HOLY); _disc(7.5, 7.5, 5.0, HOLY.darkened(0.55))
	# Hình thoi lồng nhau như vòng ấn trong game (chủ dự án bỏ hình thánh giá, 2026-12-27).
	for y in S:
		for x in S:
			var d := absf(x - 7.5) + absf(y - 7.5)
			if d <= 5.0 and (d >= 4.0 or d <= 2.0):
				_p(x, y, HOLY_LIGHT)

# Nốt nhạc và tia sáng (icon Thánh Ca cũ, không còn dùng từ 2026-12-27).
func _hymn() -> void:
	_disc(5.0, 11.5, 2.2, HOLY); _disc(11.0, 10.0, 2.2, HOLY)
	_line(7, 11, 7, 3, HOLY_LIGHT); _line(13, 10, 13, 2, HOLY_LIGHT); _line(7, 3, 13, 2, HOLY_LIGHT); _line(7, 4, 13, 3, HOLY_LIGHT)
	_p(2, 4, HOLY_LIGHT); _p(3, 7, HOLY); _p(10, 5, HOLY)

# Buff: mũi tên sáng lớn hướng lên, hai mũi nhỏ hai bên (icon Thánh Vực, chiêu Q của Lạc Nhi).
func _buff() -> void:
	for y in range(2, 7):
		_line(7 - (y - 2), y, 8 + (y - 2), y, HOLY_LIGHT)
	for y in range(7, 13):
		_line(6, y, 9, y, HOLY_LIGHT if y < 10 else HOLY)
	for x in [2, 12]:
		_p(x, 9, HOLY); _p(x + 1, 9, HOLY)
		_line(x - 1, 10, x + 2, 10, HOLY)
		_p(x, 11, HOLY); _p(x + 1, 11, HOLY); _p(x, 12, HOLY.darkened(0.3)); _p(x + 1, 12, HOLY.darkened(0.3))

# Cột sáng trên vòng sáng dưới đất: icon Ấn Thánh Quang (chiêu E của Lạc Nhi).
func _sanctuary() -> void:
	for y in S:
		for x in S:
			var d := Vector2((x - 7.5) / 6.6, (y - 11.0) / 3.2).length()
			if d <= 1.0:
				_p(x, y, HOLY if d > 0.68 else HOLY.darkened(0.45))
	_line(7, 2, 7, 10, HOLY_LIGHT); _line(8, 3, 8, 11, HOLY_LIGHT); _line(4, 5, 4, 9, HOLY); _line(11, 5, 11, 9, HOLY)

func _p(x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < S and y < S:
		img.set_pixel(x, y, c)

func _d(x: int, y: int, cx: float, cy: float) -> float:
	return Vector2(x - cx, y - cy).length()

func _disc(cx: float, cy: float, r: float, c: Color) -> void:
	for y in S:
		for x in S:
			if _d(x, y, cx, cy) <= r:
				_p(x, y, c)

# Ngọn lửa/giọt: đáy tròn bán kính r, thu nhọn lên đỉnh ở hàng tip.
func _flame(cx: float, cy: float, r: float, tip: int, c: Color) -> void:
	_disc(cx, cy, r, c)
	for y in range(tip, int(cy)):
		var t := float(y - tip) / maxf(cy - tip, 1.0)
		var half := r * t
		for x in S:
			if absf(x - cx) <= half:
				_p(x, y, c)

func _line(x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	var dx := absi(x1 - x0)
	var dy := -absi(y1 - y0)
	var sx := 1 if x0 < x1 else -1
	var sy := 1 if y0 < y1 else -1
	var err := dx + dy
	while true:
		_p(x0, y0, c)
		if x0 == x1 and y0 == y1:
			break
		var e2 := 2 * err
		if e2 >= dy:
			err += dy
			x0 += sx
		if e2 <= dx:
			err += dx
			y0 += sy

# Viền tối 1 điểm quanh mọi điểm có màu (4 hướng), như sprite pixel của game.
func _outline() -> void:
	var src := img.duplicate() as Image
	for y in S:
		for x in S:
			if src.get_pixel(x, y).a > 0.0:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = Vector2i(x, y) + d
				if n.x >= 0 and n.y >= 0 and n.x < S and n.y < S and src.get_pixel(n.x, n.y).a > 0.0 and src.get_pixel(n.x, n.y) != OUTLINE:
					img.set_pixel(x, y, OUTLINE)
					break
