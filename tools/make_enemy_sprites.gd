extends SceneTree

# Vẽ hình quái bằng code (pixel art), không cần họa sĩ. Chạy từ thư mục dự án:
#   Godot --headless --path . --script res://tools/make_enemy_sprites.gd
#   Godot --headless --path . --import      (để Godot nhập ảnh mới)
# Mỗi loài một ảnh trong assets/enemies/: 5 khung xếp ngang, cùng cỡ.
#   khung 0-3: đi/đứng (lặp), khung 4: tư thế ra đòn (gồng, chồm cắn, dậm đất).
# Hình quay mặt sang phải; game lật ngang khi quái nhìn sang trái.
# Cỡ khung chọn sao cho hình trong game gần đúng cỡ cũ (tỉ lệ ~1), xem slime.gd.
# Muốn thay bằng hình vẽ tay/AI: giữ đúng bố cục 5 khung ngang là game tự dùng.

const OUT_DIR := "res://assets/enemies/"
const FRAMES := 5

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_save(_slime_sheet(16, 14, _pal_slime(), &""), "slime.png")
	_save(_slime_sheet(18, 16, _pal_moss(), &"moss"), "slime_moss.png")
	_save(_slime_sheet(19, 17, _pal_rock(), &"rock"), "slime_rock.png")
	_save(_slime_sheet(28, 25, _pal_moss_elite(), &"moss_elite"), "slime_moss_elite.png")
	_save(_slime_sheet(30, 28, _pal_rock_elite(), &"rock_elite"), "slime_rock_elite.png")
	_save(_slime_sheet(58, 52, _pal_king(), &"king"), "slime_boss.png")
	_save(_slime_sheet(28, 25, _pal_guardian(), &""), "altar_guardian.png") # (2026-12-21) quái canh giữ đài đá
	# (2026-12-21) Ba loài mới: Nấm phun, Dơi đêm, Nhím đá.
	_save(_sheet_of(16, 18, _draw_shroom), "spore_shroom.png")
	_save(_sheet_of(22, 16, _draw_bat), "night_bat.png")
	_save(_sheet_of(22, 16, _draw_hog), "rock_hog.png")
	_hog_lord = true # Nhím Đá Chúa: cùng dáng, thân sẫm, gai vàng, mắt đỏ
	_save(_sheet_of(22, 16, _draw_hog), "hog_lord.png")
	_hog_lord = false
	_save(_wolf_sheet(31, 22, _pal_wolf(), false), "wolf.png")
	_save(_wolf_sheet(46, 33, _pal_alpha(), true), "wolf_alpha.png")
	# (2026-12-25) Sói tuyết và Sói Tuyết Đầu Đàn: cùng dáng, lông trắng xanh, viền đậm để nổi trên nền tuyết.
	_save(_wolf_sheet(31, 22, _pal_snow_wolf(), false), "wolf_snow.png")
	_save(_wolf_sheet(46, 33, _pal_snow_alpha(), true), "wolf_snow_alpha.png")
	print("make_enemy_sprites: xong")
	quit()

func _save(img: Image, file: String) -> void:
	var err := img.save_png(ProjectSettings.globalize_path(OUT_DIR + file))
	print("  ", file, " ", img.get_width(), "x", img.get_height(), " err=", err)

# --- Bảng màu: [viền, tối, giữa, sáng, điểm sáng, mắt, phụ1, phụ2, phụ3] ---

func _pal_slime() -> Dictionary:
	return {"line": Color("1d4a2a"), "dark": Color("2f8a3e"), "mid": Color("4fc25a"), "light": Color("8fe57a"),
		"shine": Color("e9ffd9"), "eye": Color("15261a")}

func _pal_moss() -> Dictionary:
	return {"line": Color("173f3a"), "dark": Color("2c7a6c"), "mid": Color("47a893"), "light": Color("7fd1b4"),
		"shine": Color("dcfff1"), "eye": Color("10221f"),
		"moss_d": Color("2f5e22"), "moss": Color("4e8f2e"), "moss_l": Color("8cc44a"), "petal": Color("f2e27a")}

func _pal_moss_elite() -> Dictionary:
	var p := _pal_moss()
	p["line"] = Color("0f2d29"); p["dark"] = Color("1f5c51"); p["mid"] = Color("2f8070"); p["light"] = Color("5aae95")
	p["eye"] = Color("ffe04a"); p["glow"] = true; p["petal"] = Color("f07aa8")
	return p

func _pal_rock() -> Dictionary:
	return {"line": Color("2c2a28"), "dark": Color("6b6660"), "mid": Color("948e86"), "light": Color("bdb7ad"),
		"shine": Color("eeeae2"), "eye": Color("1b1a19"), "crack": Color("4a4641"), "pebble": Color("7d756b")}

func _pal_rock_elite() -> Dictionary:
	var p := _pal_rock()
	p["line"] = Color("1f1d1b"); p["dark"] = Color("4f4a45"); p["mid"] = Color("726b64"); p["light"] = Color("9a938a")
	p["eye"] = Color("ff9a2e"); p["glow"] = true
	p["gem_d"] = Color("b4561c"); p["gem"] = Color("f09a3a"); p["gem_l"] = Color("ffe0a0")
	return p

# Quái canh giữ đài đá đón trăng: thân xanh trăng nhạt, mắt sáng.
func _pal_guardian() -> Dictionary:
	return {"line": Color("1c2540"), "dark": Color("4a5d94"), "mid": Color("7f95cf"), "light": Color("b9c8f0"),
		"shine": Color("f2f6ff"), "eye": Color("9ff4ff")}

func _pal_king() -> Dictionary:
	return {"line": Color("3a1442"), "dark": Color("7d2f8a"), "mid": Color("b052bf"), "light": Color("d98ae0"),
		"shine": Color("fbe6ff"), "eye": Color("1e0a22"),
		"gold_d": Color("8a5a12"), "gold": Color("e0a92a"), "gold_l": Color("ffe58a"), "ruby": Color("e0303e")}

func _pal_wolf() -> Dictionary:
	return {"line": Color("1f2026"), "back": Color("4f525c"), "fur": Color("7a7e8a"), "belly": Color("b4b7bf"),
		"nose": Color("15161a"), "eye": Color("f2d34a"), "mouth": Color("8a1f28"), "teeth": Color("f4f1e6")}

func _pal_alpha() -> Dictionary:
	return {"line": Color("14141c"), "back": Color("2e2f42"), "fur": Color("4c4e68"), "belly": Color("8a8ca6"),
		"nose": Color("0c0c10"), "eye": Color("ff4a3a"), "mouth": Color("8a1f28"), "teeth": Color("f4f1e6"),
		"mane": Color("1f2030"), "scar": Color("b07a7a")}

func _pal_snow_wolf() -> Dictionary:
	return {"line": Color("20334f"), "back": Color("8fb0cf"), "fur": Color("c9dcec"), "belly": Color("f4f9ff"),
		"nose": Color("16202e"), "eye": Color("2f9be8"), "mouth": Color("8a1f28"), "teeth": Color("ffffff")}

func _pal_snow_alpha() -> Dictionary:
	return {"line": Color("14233d"), "back": Color("5f86b3"), "fur": Color("a9c6e2"), "belly": Color("eaf4ff"),
		"nose": Color("0c1420"), "eye": Color("36e0ff"), "mouth": Color("8a1f28"), "teeth": Color("ffffff"),
		"mane": Color("3f618f"), "scar": Color("7a5a78")}

# --- Tiện ích ---

func _new_sheet(w: int, h: int) -> Image:
	return Image.create(w * FRAMES, h, false, Image.FORMAT_RGBA8)

func _put(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)

func _solid(img: Image, x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height() and img.get_pixel(x, y).a > 0.5

# Viền 1 điểm ảnh quanh hình (chỉ trong khung, không tràn sang khung bên).
func _outline(frame: Image, c: Color) -> void:
	var w := frame.get_width()
	var h := frame.get_height()
	var marks: Array[Vector2i] = []
	for y in h:
		for x in w:
			if _solid(frame, x, y):
				continue
			if _solid(frame, x + 1, y) or _solid(frame, x - 1, y) or _solid(frame, x, y + 1) or _solid(frame, x, y - 1):
				marks.append(Vector2i(x, y))
	for p in marks:
		frame.set_pixelv(p, c)

func _shadow(frame: Image, cx: float, y: int, rx: float) -> void:
	var col := Color(0, 0, 0, 0.28)
	for x in range(int(cx - rx), int(cx + rx) + 1):
		var t := absf((x + 0.5 - cx) / rx)
		if t <= 1.0 and not _solid(frame, x, y):
			_put(frame, x, y, col)
		if t <= 0.7 and not _solid(frame, x, y - 1) and y - 1 >= 0 and frame.get_pixel(x, y - 1).a == 0.0:
			_put(frame, x, y - 1, Color(0, 0, 0, 0.18))

# --- Slime ---

func _slime_sheet(w: int, h: int, pal: Dictionary, kind: StringName) -> Image:
	var sheet := _new_sheet(w, h)
	# Nhịp nhún: [giãn ngang, giãn dọc, nhấc lên]
	var beats := [[1.0, 1.0, 0], [1.08, 0.9, 0], [0.97, 1.04, 1], [0.92, 1.08, 2], [1.22, 0.7, 0]]
	for f in FRAMES:
		var frame := Image.create(w, h, false, Image.FORMAT_RGBA8)
		var b: Array = beats[f]
		_draw_slime(frame, w, h, pal, kind, b[0], b[1], int(b[2]) * maxi(1, h / 14), f == 4)
		sheet.blit_rect(frame, Rect2i(0, 0, w, h), Vector2i(f * w, 0))
	return sheet

func _draw_slime(img: Image, w: int, h: int, pal: Dictionary, kind: StringName, sx: float, sy: float, lift: int, attack: bool) -> void:
	var extra_top := 0.0
	if kind == &"king":
		extra_top = 0.24 # chừa chỗ vương miện
	elif kind == &"rock_elite":
		extra_top = 0.14
	var bottom := float(h) - 2.0 - lift
	# Cỡ lớn nhất (khung gồng giãn ngang 1,22; khung nhún cao 1,08 + nhấc) vẫn nằm trong khung.
	var rx := (w * 0.5 - 1.5) / 1.22 * sx
	var max_lift := 2 * maxi(1, h / 14)
	var dome := (h - 3.0 - max_lift) * (1.0 - extra_top) * sy / 1.08
	var ry := dome / 1.8
	var cx := w * 0.5
	var cy := bottom - ry * 0.8
	# Thân: elip cắt phẳng đáy, đổ bóng sáng từ trên trái.
	for y in h:
		for x in w:
			var nx := (x + 0.5 - cx) / rx
			var ny := (y + 0.5 - cy) / ry
			if nx * nx + ny * ny > 1.0 or y + 0.5 > bottom:
				continue
			var lightv := -nx * 0.45 - ny * 0.75
			var edge := nx * nx + ny * ny
			var c: Color = pal["mid"]
			if lightv > 0.55 and edge < 0.75:
				c = pal["light"]
			elif lightv < -0.25 or edge > 0.82 or y + 0.5 > bottom - 1.5:
				c = pal["dark"]
			img.set_pixel(x, y, c)
	# Điểm sáng bóng.
	var hx := int(cx - rx * 0.45)
	var hy := int(cy - ry * 0.55)
	for p in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]:
		if _solid(img, hx + p.x, hy + p.y):
			img.set_pixel(hx + p.x, hy + p.y, pal["shine"])
	if w >= 28:
		for p in [Vector2i(2, 0), Vector2i(0, 2), Vector2i(1, 1)]:
			if _solid(img, hx + p.x, hy + p.y):
				img.set_pixel(hx + p.x, hy + p.y, pal["shine"])
	# Trang trí theo loài, vẽ trước mắt.
	match kind:
		&"moss", &"moss_elite":
			_moss_cap(img, cx, cy, rx, ry, pal, kind == &"moss_elite")
		&"rock", &"rock_elite":
			_rock_plates(img, cx, cy, rx, ry, pal)
	# Mắt nhìn sang phải.
	var eye_h := maxi(2, int(round(ry * 0.32)))
	var eye_w := maxi(1, int(round(rx * 0.14)))
	var ey := int(cy + ry * 0.0)
	var ex1 := int(cx + rx * 0.12)
	var ex2 := int(cx + rx * 0.52)
	if attack:
		eye_h = maxi(1, eye_h - 1) # nheo mắt khi gồng
	for e in [ex1, ex2]:
		for dy in eye_h:
			for dx in eye_w:
				if _solid(img, e + dx, ey + dy):
					img.set_pixel(e + dx, ey + dy, pal["eye"])
		if pal.get("glow", false):
			_put(img, e, ey, Color.WHITE)
		elif eye_h >= 2 and w >= 18:
			_put(img, e, ey, pal["shine"])
	# Miệng: chấm nhỏ, há ra khi ra đòn.
	var my := ey + eye_h + maxi(1, int(ry * 0.1))
	var mx := int((ex1 + ex2) * 0.5)
	if attack:
		for dx in range(-1, 2):
			_put(img, mx + dx, my, pal["eye"])
			if w >= 28:
				_put(img, mx + dx, my + 1, Color("8a1f28"))
	elif w >= 18:
		_put(img, mx, my, pal["eye"])
	_outline(img, pal["line"])
	if kind == &"rock_elite":
		_crystals(img, cx, cy, ry, pal)
	if kind == &"king":
		_crown(img, cx, cy - ry, rx, pal)
	_shadow(img, cx, h - 1, rx * 0.85)

func _moss_cap(img: Image, cx: float, cy: float, rx: float, ry: float, pal: Dictionary, elite: bool) -> void:
	# Lớp rêu phủ nửa trên, mép dưới lởm chởm.
	var seed_vals := [0, 1, 0, 2, 1, 0, 1, 2, 0, 1, 1, 0]
	for y in img.get_height():
		for x in img.get_width():
			if not _solid(img, x, y):
				continue
			var ny := (y + 0.5 - cy) / ry
			var jag: int = seed_vals[x % seed_vals.size()]
			if ny < -0.45 + jag * 0.09:
				var c: Color = pal["moss"]
				if ny < -0.82 or (x + y) % 5 == 0:
					c = pal["moss_l"]
				elif (x * 3 + y) % 7 == 0:
					c = pal["moss_d"]
				img.set_pixel(x, y, c)
	# Mầm lá (thường) hoặc hoa (tinh anh) trên đỉnh.
	var tx := int(cx - rx * 0.1)
	var ty := int(cy - ry) - 1
	_put(img, tx, ty, pal["moss_d"])
	_put(img, tx, ty - 1, pal["moss_d"])
	_put(img, tx + 1, ty - 2, pal["moss_l"])
	_put(img, tx - 1, ty - 2, pal["moss"])
	if elite:
		for p in [Vector2i(0, -3), Vector2i(-1, -4), Vector2i(1, -4), Vector2i(0, -5)]:
			_put(img, tx + p.x, ty + p.y, pal["petal"])
		_put(img, tx, ty - 4, Color("fff2a0"))
		# thêm cụm hoa nhỏ bên hông
		var fx := int(cx + rx * 0.55)
		var fy := int(cy - ry * 0.55)
		_put(img, fx, fy, pal["petal"])
		_put(img, fx + 1, fy, Color("fff2a0"))

func _rock_plates(img: Image, cx: float, cy: float, rx: float, ry: float, pal: Dictionary) -> void:
	# Vết nứt chia thân thành các mảng đá, thêm đốm sỏi.
	for y in img.get_height():
		for x in img.get_width():
			if not _solid(img, x, y):
				continue
			var nx := (x + 0.5 - cx) / rx
			var ny := (y + 0.5 - cy) / ry
			var crack1 := absf(ny - (nx * 0.6 - 0.35)) < 0.07 and nx < 0.35
			var crack2 := absf(nx - (-0.25 + ny * 0.3)) < 0.06 and ny < -0.2
			var crack3 := absf(ny - (0.15 - nx * 0.4)) < 0.06 and nx > 0.55
			if crack1 or crack2 or crack3:
				img.set_pixel(x, y, pal["crack"])
			elif (x * 7 + y * 13) % 23 == 0:
				img.set_pixel(x, y, pal["pebble"])

func _crystals(img: Image, cx: float, cy: float, ry: float, pal: Dictionary) -> void:
	# Ba mũi tinh thể hổ phách nhô trên lưng.
	var tops := [[-0.3, 0.55], [0.05, 0.8], [0.35, 0.5]]
	var base_y := int(cy - ry * 0.82)
	for t in tops:
		var x0 := int(cx + float(t[0]) * ry)
		var height := int(ry * float(t[1]))
		for i in height:
			var half := int(round((1.0 - float(i) / height) * 1.6))
			for dx in range(-half, half + 1):
				var c: Color = pal["gem"]
				if dx < 0:
					c = pal["gem_l"]
				elif dx == half and half > 0:
					c = pal["gem_d"]
				_put(img, x0 + dx, base_y - i, c)
		_put(img, x0, base_y - height, pal["gem_l"])

func _crown(img: Image, cx: float, top: float, rx: float, pal: Dictionary) -> void:
	var cw := int(rx * 0.9)
	var x0 := int(cx - cw * 0.5)
	var band_y := int(top) + 1
	var band_h := 4
	# Vành
	for y in range(band_y - band_h, band_y + 1):
		for x in range(x0, x0 + cw):
			var c: Color = pal["gold"]
			if y == band_y - band_h:
				c = pal["gold_l"]
			elif y == band_y:
				c = pal["gold_d"]
			_put(img, x, y, c)
	# Răng vương miện
	var spikes := 5
	for s in spikes:
		var sx := x0 + int((s + 0.5) * cw / spikes)
		var sh := 5 if s % 2 == 0 else 3
		for i in sh:
			_put(img, sx, band_y - band_h - 1 - i, pal["gold"])
			if i < sh - 2:
				_put(img, sx - 1, band_y - band_h - 1 - i, pal["gold_l"])
				_put(img, sx + 1, band_y - band_h - 1 - i, pal["gold_d"])
		_put(img, sx, band_y - band_h - 1 - sh, pal["gold_l"])
	# Ngọc
	var gx := int(cx)
	for p in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(1, -1)]:
		_put(img, gx + p.x - 1, band_y - 2 + p.y, pal["ruby"])
	_put(img, gx - 1, band_y - 3, Color("ffb0b0"))
	# viền vương miện
	var marks: Array[Vector2i] = []
	for y in range(0, band_y + 2):
		for x in range(x0 - 2, x0 + cw + 2):
			if _solid(img, x, y):
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				var q: Vector2i = Vector2i(x, y) + d
				if _solid(img, q.x, q.y) and img.get_pixelv(q) in [pal["gold"], pal["gold_l"], pal["gold_d"]]:
					marks.append(Vector2i(x, y))
					break
	for m in marks:
		_put(img, m.x, m.y, pal["line"])

# --- Loài mới 2026-12-21 (nhìn ngang, quay phải) ---

func _sheet_of(w: int, h: int, painter: Callable) -> Image:
	var sheet := _new_sheet(w, h)
	for f in FRAMES:
		var frame := Image.create(w, h, false, Image.FORMAT_RGBA8)
		painter.call(frame, w, h, f)
		sheet.blit_rect(frame, Rect2i(0, 0, w, h), Vector2i(f * w, 0))
	return sheet

# Nấm phun: thân trắng ngà có mắt, mũ tím đốm sáng; nhún mũ, khung 4 mũ bẹt và phụt bào tử.
func _draw_shroom(img: Image, w: int, h: int, f: int) -> void:
	var line := Color("2a1838")
	var cap_d := Color("5e3478"); var cap := Color("8a52a8"); var cap_l := Color("b98bd4"); var spot := Color("f0e6ff")
	var stem := Color("e8dcc0"); var stem_d := Color("bfae8c")
	var attack := f == 4
	var lift: int = [0, 1, 0, -1, 0][f]
	var cx := w / 2.0
	var cap_cy := 7.0 + lift + (1.0 if attack else 0.0)
	var cap_ry := 3.0 if attack else 4.5
	var cap_rx := 8.0 if attack else 7.0
	for y in h:
		for x in w:
			var px := x + 0.5
			var py := y + 0.5
			if px > cx - 3.5 and px < cx + 3.5 and py > cap_cy and py < h - 2:
				_put(img, x, y, stem if px < cx + 1.5 else stem_d)
			if _in_ellipse(px, py, cx, cap_cy, cap_rx, cap_ry) and py <= cap_cy + 1.0:
				var c := cap
				if py < cap_cy - cap_ry * 0.4:
					c = cap_l
				elif px > cx + cap_rx * 0.5:
					c = cap_d
				_put(img, x, y, c)
	for s in [Vector2(cx - 3, cap_cy - 2), Vector2(cx + 2, cap_cy - 3), Vector2(cx + 4, cap_cy - 1)]:
		_put(img, int(s.x), int(s.y), spot)
	var eye_y := int(cap_cy + 3)
	_put(img, int(cx), eye_y, line); _put(img, int(cx + 2), eye_y, line)
	if attack:
		for p in [Vector2i(int(cx + 5), int(cap_cy) - 3), Vector2i(int(cx + 7), int(cap_cy) - 4), Vector2i(int(cx + 6), int(cap_cy) - 6)]:
			_put(img, p.x, p.y, Color("b4e07a"))
	_outline(img, line)
	_shadow(img, cx, h - 1, 5.0)

# Dơi đêm: thân tím than, tai nhọn, cánh vỗ lên xuống; khung 4 cánh khép, há miệng có nanh.
func _draw_bat(img: Image, w: int, h: int, f: int) -> void:
	var line := Color("140f1e")
	var body := Color("3b3050"); var body_l := Color("5d4f7a"); var wing := Color("2a2238"); var wing_l := Color("4a3d63")
	var eye := Color("ff5a5a")
	var attack := f == 4
	var flap: int = [-4, -1, 3, -1, 1][f]
	var cx := w / 2.0
	var cy := 7.0
	for y in h:
		for x in w:
			var p := Vector2(x + 0.5, y + 0.5)
			# Cánh: hai tam giác từ vai ra đầu cánh, đầu cánh lên xuống theo nhịp vỗ.
			var tip_l := Vector2(1.5, cy + flap)
			var tip_r := Vector2(w - 1.5, cy + flap)
			if attack:
				tip_l = Vector2(cx - 5, cy + 4); tip_r = Vector2(cx + 5, cy + 4)
			if _in_tri(p, Vector2(cx - 2, cy - 1), Vector2(cx - 2, cy + 2), tip_l) or _in_tri(p, Vector2(cx + 2, cy - 1), Vector2(cx + 2, cy + 2), tip_r):
				_put(img, x, y, wing_l if p.y < cy else wing)
			if _in_ellipse(p.x, p.y, cx, cy + 0.5, 3.0, 3.5):
				_put(img, x, y, body_l if p.x < cx else body)
	# Tai.
	_put(img, int(cx - 2), int(cy - 4), body); _put(img, int(cx + 1), int(cy - 4), body)
	_put(img, int(cx - 1), int(cy - 1), eye); _put(img, int(cx + 1), int(cy - 1), eye)
	if attack:
		_put(img, int(cx), int(cy + 2), Color("f4f0ff"))
	_outline(img, line)
	# Bóng dưới đất, cách thân (đang bay).
	_shadow(img, cx, h - 1, 3.0)

var _hog_lord: bool = false

# Nhím đá: thân nâu xám, lưng gai đá, mõm bên phải, chân nhỏ; khung 4 cuộn tròn thành quả cầu gai.
func _draw_hog(img: Image, w: int, h: int, f: int) -> void:
	var line := Color("221a14")
	var body := Color("8a6e55"); var body_d := Color("5e4a38"); var spike := Color("9c9890"); var spike_l := Color("cfcac0")
	var snout := Color("d9b08c"); var eye := Color("140d0a")
	if _hog_lord:
		body = Color("5c4a3e"); body_d = Color("3a2e26"); spike = Color("c8962e"); spike_l = Color("f2cf6a")
		snout = Color("b08868"); eye = Color("ff4a2a")
	var cx := w / 2.0
	if f == 4:
		var cy := h / 2.0
		for y in h:
			for x in w:
				var p := Vector2(x + 0.5, y + 0.5)
				var d := p.distance_to(Vector2(cx, cy))
				if d <= 5.5:
					_put(img, x, y, body if p.y > cy else body_d)
				elif d <= 7.0:
					var ang := atan2(p.y - cy, p.x - cx)
					if int(round(ang / (TAU / 10.0))) % 2 == 0:
						_put(img, x, y, spike_l if p.y < cy else spike)
		_outline(img, line)
		_shadow(img, cx, h - 1, 5.0)
		return
	var step: int = [0, 1, 0, -1][f]
	var cy := 9.0
	for y in h:
		for x in w:
			var p := Vector2(x + 0.5, y + 0.5)
			if _in_ellipse(p.x, p.y, cx - 1, cy, 7.0, 4.0):
				_put(img, x, y, body if p.y > cy - 1 else body_d)
			# Gai đá dọc lưng.
			for i in 5:
				var bx := cx - 6 + i * 2.6
				if _in_tri(p, Vector2(bx - 1.5, cy - 2), Vector2(bx + 1.5, cy - 2), Vector2(bx - 0.5, cy - 6.5)):
					_put(img, x, y, spike_l if i % 2 == 0 else spike)
			if _in_ellipse(p.x, p.y, cx + 6.5, cy + 0.5, 2.5, 2.0):
				_put(img, x, y, snout)
	_put(img, int(cx + 5), int(cy - 1), eye)
	_put(img, int(cx + 8), int(cy + 1), line)
	for lx in [cx - 5 + step, cx + 2 - step]:
		_put(img, int(lx), int(cy + 4), body_d); _put(img, int(lx), int(cy + 5), body_d)
	_outline(img, line)
	_shadow(img, cx, h - 1, 6.0)

# --- Sói (nhìn ngang) ---

func _wolf_sheet(w: int, h: int, pal: Dictionary, alpha: bool) -> Image:
	var sheet := _new_sheet(w, h)
	for f in FRAMES:
		var frame := Image.create(w, h, false, Image.FORMAT_RGBA8)
		_draw_wolf(frame, w, h, pal, alpha, f)
		sheet.blit_rect(frame, Rect2i(0, 0, w, h), Vector2i(f * w, 0))
	return sheet

func _in_ellipse(x: float, y: float, cx: float, cy: float, rx: float, ry: float) -> bool:
	var nx := (x - cx) / rx
	var ny := (y - cy) / ry
	return nx * nx + ny * ny <= 1.0

func _in_tri(p: Vector2, a: Vector2, b: Vector2, c: Vector2) -> bool:
	var d1 := (p - b).cross(a - b)
	var d2 := (p - c).cross(b - c)
	var d3 := (p - a).cross(c - a)
	var neg := d1 < 0 or d2 < 0 or d3 < 0
	var pos := d1 > 0 or d2 > 0 or d3 > 0
	return not (neg and pos)

func _draw_wolf(img: Image, w: int, h: int, pal: Dictionary, alpha: bool, f: int) -> void:
	var attack := f == 4
	var W := float(w)
	var H := float(h)
	var bob := 0.0
	if f == 1 or f == 3:
		bob = -H * 0.03
	var lower := H * 0.06 if attack else 0.0 # cúi thấp khi chồm
	# Vị trí (theo tỉ lệ khung)
	var body_c := Vector2(W * 0.46, H * 0.55 + bob + lower)
	var body_r := Vector2(W * 0.28, H * 0.2)
	var head_c := Vector2(W * 0.77, H * 0.4 + bob + lower * 1.8)
	var head_r := W * 0.115
	var foot_y := H - 2.0
	# Bước chân: độ lệch ngang chân trước/sau theo khung
	var swing: Array = [[0.05, -0.05], [0.0, 0.0], [-0.05, 0.05], [0.0, 0.0], [0.08, -0.08]][f]
	var lift: Array = [[0, 1], [0, 0], [1, 0], [0, 0], [0, 0]][f]
	var legs := [
		[W * 0.30 + W * float(swing[1]), int(lift[1])], # sau xa
		[W * 0.36 - W * float(swing[1]), int(lift[0])], # sau gần
		[W * 0.58 + W * float(swing[0]), int(lift[0])], # trước xa
		[W * 0.64 - W * float(swing[0]), int(lift[1])], # trước gần
	]
	var leg_w := maxf(2.0, W * 0.055)
	for yi in h:
		for xi in w:
			var p := Vector2(xi + 0.5, yi + 0.5)
			var c := Color(0, 0, 0, 0)
			# đuôi: dải cong lên phía sau
			var tail_t := (body_c.x - body_r.x * 0.8 - p.x) / (W * 0.2)
			if tail_t >= 0.0 and tail_t <= 1.0:
				var tail_y := body_c.y - body_r.y * 0.55 + tail_t * H * 0.05 + tail_t * tail_t * H * 0.12
				var thick := H * (0.05 + 0.06 * sin(PI * minf(tail_t * 1.2, 1.0))) + (0.5 if alpha else 0.0)
				if absf(p.y - tail_y) <= thick:
					c = pal["fur"] if p.y > tail_y else pal["back"]
					if tail_t > 0.8:
						c = pal["belly"]
			# chân
			for i in legs.size():
				var lx: float = legs[i][0]
				var top := body_c.y + body_r.y * 0.2
				var bottom := foot_y - float(legs[i][1])
				if p.x >= lx - leg_w * 0.5 and p.x <= lx + leg_w * 0.5 and p.y >= top and p.y <= bottom:
					var far := i % 2 == 0
					c = pal["back"] if far else pal["fur"]
					if p.y > bottom - 1.0:
						c = pal["line"].lightened(0.15)
			# thân
			if _in_ellipse(p.x, p.y, body_c.x, body_c.y, body_r.x, body_r.y):
				var v := (p.y - body_c.y) / body_r.y
				c = pal["fur"]
				if v < -0.35:
					c = pal["back"]
				elif v > 0.4:
					c = pal["belly"]
			# ngực, cổ nối đầu
			if _in_ellipse(p.x, p.y, W * 0.66, (body_c.y + head_c.y) * 0.5 + H * 0.04, W * 0.11, H * 0.17):
				c = pal["belly"] if p.x > W * 0.66 and p.y > head_c.y + head_r * 0.6 else pal["fur"]
			# bờm của sói đầu đàn
			if alpha and _in_ellipse(p.x, p.y, W * 0.63, head_c.y + H * 0.06, W * 0.13, H * 0.2):
				var spike := int(p.y) % 3 == 0
				if p.y < head_c.y + H * 0.14 or spike:
					c = pal["mane"]
			# đầu
			if _in_ellipse(p.x, p.y, head_c.x, head_c.y, head_r * 1.05, head_r * 0.95):
				c = pal["fur"]
				if p.y < head_c.y - head_r * 0.4:
					c = pal["back"]
			# mõm
			var snout_top := head_c.y - head_r * 0.05
			var snout_end := head_c.x + head_r * 2.0
			if p.x > head_c.x and p.x < snout_end and p.y > snout_top and p.y < head_c.y + head_r * 0.75:
				var open := attack and p.y > head_c.y + head_r * 0.25 and p.y < head_c.y + head_r * 0.55 and p.x > head_c.x + head_r * 0.7
				if open:
					c = pal["mouth"]
				else:
					c = pal["belly"] if p.y > head_c.y + head_r * 0.4 else pal["fur"]
			if attack and p.x > head_c.x + head_r * 0.6 and p.x < snout_end and p.y >= head_c.y + head_r * 0.55 and p.y < head_c.y + head_r * 1.05:
				c = pal["belly"] # hàm dưới hạ xuống
			# tai
			var ear_base := head_c.y - head_r * 0.6
			var ear_tip := head_c.y - head_r * 1.9
			if _in_tri(p, Vector2(head_c.x - head_r * 0.7, ear_base), Vector2(head_c.x - head_r * 0.05, ear_base), Vector2(head_c.x - head_r * 0.55, ear_tip)):
				c = pal["back"]
			if _in_tri(p, Vector2(head_c.x - head_r * 0.1, ear_base), Vector2(head_c.x + head_r * 0.6, ear_base), Vector2(head_c.x + head_r * 0.15, ear_tip + 1.0)):
				c = pal["back"]
			if c.a > 0.0:
				img.set_pixel(xi, yi, c)
	# mũi, mắt, răng
	var snout_end_i := int(head_c.x + head_r * 2.0) - 1
	var nose_y := int(head_c.y - head_r * 0.05) + 1
	_put(img, snout_end_i, nose_y, pal["nose"])
	if w > 40:
		_put(img, snout_end_i, nose_y + 1, pal["nose"])
	var eye_x := int(head_c.x + head_r * 0.35)
	var eye_y := int(head_c.y - head_r * 0.25)
	_put(img, eye_x, eye_y, pal["eye"])
	if w > 40:
		_put(img, eye_x + 1, eye_y, pal["eye"])
		_put(img, eye_x - 1, eye_y - 1, pal["line"]) # mày nhíu
		_put(img, eye_x, eye_y - 1, pal["line"])
		# vết sẹo chéo qua mắt
		for i in 4:
			_put(img, eye_x - 1 + i, eye_y - 2 + i, pal["scar"])
		_put(img, eye_x, eye_y, pal["eye"])
	if attack:
		var ty := int(head_c.y + head_r * 0.25)
		for x in range(int(head_c.x + head_r * 0.9), snout_end_i, 2):
			_put(img, x, ty, pal["teeth"])
			_put(img, x, ty + int(head_r * 0.35), pal["teeth"])
	_outline(img, pal["line"])
	_shadow(img, W * 0.48, h - 1, W * 0.3)
