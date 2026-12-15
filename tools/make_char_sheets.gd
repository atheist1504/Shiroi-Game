extends SceneTree

# Cắt ảnh nhân vật 8 hướng (AI vẽ, nền đen, lưới 4 cột x 8 hàng) thành sheet
# dùng trong game: khung 160x170 như sheet 4 hướng cũ, nền trong suốt, chân
# mọi khung nằm cùng một đường, có bóng elip vẽ sẵn dưới chân.
# Hàng trong sheet ra: xuống, lên, trái, phải, xuống-trái, xuống-phải, lên-trái,
# lên-phải. 4 hàng đầu trùng bố cục sheet cũ nên animation cũ vẫn chạy.
# Chạy: Godot --headless --path . --script res://tools/make_char_sheets.gd

const FW := 160
const FH := 170
const BASE := 158 # hàng điểm ảnh của đế giày trong khung
const BG_T := 34
# Độ nhấc (điểm ảnh) chân trái, chân phải theo từng khung khi tách chân.
const LEG_LIFT := [[4, 0], [0, 0], [0, 4], [0, 0]] # điểm có kênh màu lớn nhất dưới mức này, nối ra mép ảnh = nền

const SHEETS := [
	{
		"src": "res://assets/characters/source/shiroi_8dir.webp",
		"dst": "res://assets/player/shiroi_walk_sheet_8dir.png",
		"strip_shadow": true, # ảnh gốc có bóng sẵn, xóa để vẽ bóng chung
		# hàng đích -> hàng ảnh gốc
		"rows": [0, 1, 2, 3, 5, 4, 7, 6],
		# hàng đích -> hàng đích lật ngang. Ảnh gốc hướng trái có bàn chân gần
		# người xem đứng yên cả 4 khung (nhìn như hụt bước), nên lấy hướng phải lật lại.
		"mirror": {2: 3},
		# Hàng lên trong ảnh gốc chỉ vẽ một ống chân (hai chân khép sau tóc):
		# tách thành hai chân, mỗi khung nhấc một bên để thấy bước.
		"split_legs": [1],
	},
	{
		"src": "res://assets/characters/source/tieu_mong_8dir.webp",
		"dst": "res://assets/characters/tieu_mong/tieu_mong_walk_sheet_8dir.png",
		"strip_shadow": false,
		# Bản vẽ lại 2026-11-24 đã xếp hàng chéo đúng thứ tự trong game.
		"rows": [0, 1, 2, 3, 4, 5, 6, 7],
	},
]

func _init() -> void:
	for cfg in SHEETS:
		_make(cfg)
	quit()

func _make(cfg: Dictionary) -> void:
	var img := Image.load_from_file(ProjectSettings.globalize_path(cfg["src"]))
	img.convert(Image.FORMAT_RGBA8)
	_clear_background(img)
	# Tâm 4 cột hình (ảnh gốc có lề, không chia đều theo bề ngang).
	var cols := _col_centers(img)
	if cols.size() != 4:
		push_error("%s: tìm được %d cột, cần 4" % [cfg["src"], cols.size()])
		return
	# Hàng trong ảnh gốc cách nhau không đều: tìm 8 dải hàng ngăn bởi dòng trống.
	var bands := _bands(img)
	if bands.size() != 8:
		push_error("%s: tìm được %d hàng, cần 8" % [cfg["src"], bands.size()])
		return
	# Khung bao từng hình trong ô lưới.
	var boxes := []
	for r in 8:
		for c in 4:
			var x0 := 0 if c == 0 else int((cols[c - 1] + cols[c]) / 2.0)
			var x1 := img.get_width() if c == 3 else int((cols[c] + cols[c + 1]) / 2.0)
			var cell := Rect2i(x0, bands[r].x, x1 - x0, bands[r].y - bands[r].x)
			if cfg["strip_shadow"]:
				_strip_shadow(img, cell)
			boxes.append(_bbox(img, cell))
	# Một tỉ lệ chung cho cả sheet để nhân vật không to nhỏ giữa các khung.
	var scale := 1.0
	for i in boxes.size():
		var b: Rect2i = boxes[i]
		var cx: float = cols[i % 4]
		var half := maxf(cx - b.position.x, b.end.x - cx)
		scale = minf(scale, minf((FW / 2.0 - 2.0) / half, (BASE - 4.0) / b.size.y))
	var out := Image.create(FW * 4, FH * 8, false, Image.FORMAT_RGBA8)
	var rows: Array = cfg["rows"]
	for dr in 8:
		# Cả hàng dùng chung một đường đáy (điểm thấp nhất của hàng), mỗi khung giữ
		# độ cao như ảnh gốc. Canh từng khung theo điểm thấp nhất của chính nó thì
		# khung giơ chân/ruy băng thấp hơn sẽ đẩy cả người lên xuống (nhân vật nảy).
		var row_bottom := 0
		for c in 4:
			row_bottom = maxi(row_bottom, (boxes[rows[dr] * 4 + c] as Rect2i).end.y)
		for c in 4:
			var i: int = rows[dr] * 4 + c
			var b: Rect2i = boxes[i]
			var part := img.get_region(b)
			if scale < 1.0:
				part.resize(maxi(1, roundi(b.size.x * scale)), maxi(1, roundi(b.size.y * scale)), Image.INTERPOLATE_CUBIC)
			var frame := Image.create(FW, FH, false, Image.FORMAT_RGBA8)
			_draw_shadow(frame)
			var cx: float = cols[c]
			var x := roundi(FW / 2.0 + (b.position.x - cx) * scale)
			var y := BASE - roundi((row_bottom - b.position.y) * scale)
			frame.blend_rect(part, Rect2i(Vector2i.ZERO, part.get_size()), Vector2i(x, y))
			out.blit_rect(frame, Rect2i(0, 0, FW, FH), Vector2i(c * FW, dr * FH))
	for dr in cfg.get("split_legs", []):
		for c in 4:
			var frame := out.get_region(Rect2i(c * FW, int(dr) * FH, FW, FH))
			_split_legs(frame, LEG_LIFT[c])
			out.blit_rect(frame, Rect2i(0, 0, FW, FH), Vector2i(c * FW, int(dr) * FH))
	var mirror: Dictionary = cfg.get("mirror", {})
	for dr in mirror:
		for c in 4:
			var frame := out.get_region(Rect2i(c * FW, int(mirror[dr]) * FH, FW, FH))
			frame.flip_x()
			out.blit_rect(frame, Rect2i(0, 0, FW, FH), Vector2i(c * FW, int(dr) * FH))
	out.save_png(ProjectSettings.globalize_path(cfg["dst"]))
	print("%s -> %s (tỉ lệ %.3f)" % [cfg["src"], cfg["dst"], scale])

# Các dải dòng có hình (x = dòng đầu, y = dòng sau dòng cuối), bỏ dải quá thấp.
func _bands(img: Image) -> Array:
	var out := []
	var start := -1
	for y in img.get_height() + 1:
		var filled := false
		if y < img.get_height():
			for x in img.get_width():
				if img.get_pixel(x, y).a > 0.0:
					filled = true
					break
		if filled and start < 0:
			start = y
		elif not filled and start >= 0:
			if y - start > 40:
				out.append(Vector2i(start, y))
			start = -1
	return out

# Loang từ mép ảnh qua các điểm gần đen, xóa thành trong suốt.
func _clear_background(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var stack := PackedInt32Array()
	for x in w:
		stack.append(x)
		stack.append((h - 1) * w + x)
	for y in h:
		stack.append(y * w)
		stack.append(y * w + w - 1)
	while not stack.is_empty():
		var p: int = stack[stack.size() - 1]
		stack.resize(stack.size() - 1)
		if seen[p]:
			continue
		seen[p] = 1
		var x := p % w
		var y := p / w
		var col := img.get_pixel(x, y)
		if maxf(col.r, maxf(col.g, col.b)) * 255.0 >= BG_T:
			continue
		img.set_pixel(x, y, Color(0, 0, 0, 0))
		if x > 0: stack.append(p - 1)
		if x < w - 1: stack.append(p + 1)
		if y > 0: stack.append(p - w)
		if y < h - 1: stack.append(p + w)
	# Điểm đen kịt còn sót (kẽ chân, lỗ trong tóc) cũng là nền.
	for y in h:
		for x in w:
			var col := img.get_pixel(x, y)
			if col.a > 0.0 and maxf(col.r, maxf(col.g, col.b)) * 255.0 < 14.0:
				img.set_pixel(x, y, Color(0, 0, 0, 0))

# Bóng gốc: điểm xám ít màu ở phần dưới hình, chạm vào nền. Loang xóa từ nền.
func _strip_shadow(img: Image, cell: Rect2i) -> void:
	var b := _bbox(img, cell)
	if b.size == Vector2i.ZERO:
		return
	var top := b.end.y - 26
	for _pass in 6:
		var removed := 0
		for y in range(b.end.y - 1, top, -1):
			# Sát đáy là viền bóng: xóa cả điểm xám ngả lam. Cao hơn thì chỉ xóa xám
			# trung tính, vì chân xa (hướng chéo) tối ngả lam cũng lọt tiêu chí bóng.
			var rim := y >= b.end.y - 10
			for x in range(b.position.x, b.end.x):
				var col := img.get_pixel(x, y)
				if col.a == 0.0 or not _is_shadow(col, rim):
					continue
				if _touches_clear(img, x, y, cell):
					img.set_pixel(x, y, Color(0, 0, 0, 0))
					removed += 1
		if removed == 0:
			break

func _is_shadow(col: Color, rim: bool) -> bool:
	var hi := maxf(col.r, maxf(col.g, col.b))
	var lo := minf(col.r, minf(col.g, col.b))
	if hi >= 0.47 or hi - lo >= 0.13:
		return false
	return rim or col.b - maxf(col.r, col.g) < 0.05

func _touches_clear(img: Image, x: int, y: int, cell: Rect2i) -> bool:
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var q: Vector2i = Vector2i(x, y) + d
		if not cell.has_point(q) or img.get_pixelv(q).a == 0.0:
			return true
	return false

func _bbox(img: Image, cell: Rect2i) -> Rect2i:
	var x0 := cell.end.x
	var y0 := cell.end.y
	var x1 := -1
	var y1 := -1
	for y in range(cell.position.y, cell.end.y):
		for x in range(cell.position.x, cell.end.x):
			if img.get_pixel(x, y).a > 0.0:
				x0 = mini(x0, x)
				y0 = mini(y0, y)
				x1 = maxi(x1, x)
				y1 = maxi(y1, y)
	if x1 < 0:
		return Rect2i()
	return Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1)

# Tách ống chân duy nhất ở giữa khung thành hai chân: lấy dải chân (da + giày,
# từ đỉnh vùng da tới đáy), xóa khỏi khung, ép hẹp lại rồi vẽ hai bản cạnh nhau,
# nhấc theo `lift`. Tóc/váy phía trên đỉnh da vẽ đè lên để che phần chân bị nhấc.
func _split_legs(frame: Image, lift: Array) -> void:
	var kl := FW
	var kr := -1
	var ky := FH
	for y in range(BASE - 50, BASE + 1):
		for x in range(FW / 2 - 20, FW / 2 + 20):
			var p := frame.get_pixel(x, y)
			if p.a > 0.9 and p.r > p.b + 0.02:
				kl = mini(kl, x)
				kr = maxi(kr, x)
				ky = mini(ky, y)
	if kr < 0:
		return
	var x0 := kl - 4
	var x1 := kr + 5
	var leg := frame.get_region(Rect2i(x0, ky, x1 - x0, FH - ky))
	var layer := Image.create(FW, FH, false, Image.FORMAT_RGBA8)
	_draw_shadow(layer)
	for y in range(ky, FH):
		for x in range(x0, x1):
			frame.set_pixel(x, y, layer.get_pixel(x, y))
	var w := maxi(4, roundi(leg.get_width() * 0.68))
	leg.resize(w, leg.get_height(), Image.INTERPOLATE_NEAREST)
	var mid := (x0 + x1) / 2.0
	for side in 2:
		var lx := roundi(mid + (-1 if side == 0 else 1) * w * 0.5 - w / 2.0)
		layer.blend_rect(leg, Rect2i(Vector2i.ZERO, leg.get_size()), Vector2i(lx, ky - int(lift[side])))
	for y in FH:
		for x in FW:
			var p := frame.get_pixel(x, y)
			# Sát đất (dưới đầu đuôi tóc) chỉ còn vệt bóng gốc sót: bỏ.
			if p.a > 0.5 and (y <= ky or ((x < x0 or x >= x1) and y < BASE - 9)):
				layer.set_pixel(x, y, p)
	frame.blit_rect(layer, Rect2i(0, 0, FW, FH), Vector2i.ZERO)

# Bóng elip mờ dần ra mép, tâm ở đường chân.
func _draw_shadow(frame: Image) -> void:
	var c := Vector2(FW / 2.0, BASE - 2.0)
	var r := Vector2(30.0, 8.0)
	for y in range(int(c.y - r.y), int(c.y + r.y) + 1):
		for x in range(int(c.x - r.x), int(c.x + r.x) + 1):
			var d := Vector2((x + 0.5 - c.x) / r.x, (y + 0.5 - c.y) / r.y).length()
			if d <= 1.0:
				var a := 0.38 * clampf((1.0 - d) / 0.35, 0.0, 1.0)
				frame.set_pixel(x, y, Color(0.08, 0.06, 0.14, a))

# Tâm các dải cột có hình trên cả ảnh; khe hẹp hơn 12 điểm coi như liền.
func _col_centers(img: Image) -> Array:
	var runs := []
	var start := -1
	var last := -100
	for x in img.get_width():
		var filled := false
		for y in img.get_height():
			if img.get_pixel(x, y).a > 0.0:
				filled = true
				break
		if filled:
			if start < 0:
				start = x
			elif x - last > 12:
				runs.append(Vector2i(start, last + 1))
				start = x
			last = x
	if start >= 0:
		runs.append(Vector2i(start, last + 1))
	var out := []
	for r in runs:
		if r.y - r.x > 40:
			out.append((r.x + r.y) / 2.0)
	return out
