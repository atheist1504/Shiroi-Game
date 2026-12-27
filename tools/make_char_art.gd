extends SceneTree

# Tách ảnh toàn thân nhân vật (AI vẽ, nền trắng) thành ảnh nền trong suốt dùng
# ở bảng Tổ đội, kèm ảnh đầu vuông 128x128 làm ảnh đại diện.
# Giữ cả hoa, ngôi sao trang trí quanh nhân vật, chỉ bỏ vụn nền.
# Chạy: Godot --headless --path . --script res://tools/make_char_art.gd

const BG_T := 236 # điểm có kênh màu nhỏ nhất trên mức này, nối ra mép ảnh = nền
const PORTRAIT := 128
const MIN_PART := 60 # mảng rời nhỏ hơn số điểm này là vụn nền

const ARTS := [
	{
		"src": "res://assets/characters/source/tieu_mong_full.webp",
		"art": "res://assets/characters/tieu_mong/tieu_mong_character.png",
		"portrait": "res://assets/characters/tieu_mong/tieu_mong_portrait.png",
		# Ô vuông ảnh đầu trong ảnh gốc (x, y, cạnh), chọn bằng mắt.
		"head": Rect2i(270, 150, 590, 590),
		# Điểm nằm trong khoảng nền trắng bị viền bao kín (trong hào quang, khe giữa
		# tóc và tay): loang từ mép ảnh không tới được nên chỉ ra bằng tay.
		"holes": [Vector2i(566, 143), Vector2i(289, 633), Vector2i(872, 728)],
	},
	# (2026-12-27) Hai nhân vật vòng đặc biệt, ảnh do chủ dự án đưa.
	{
		"src": "res://assets/characters/source/gacha_special_01_full.jpg",
		"art": "res://assets/characters/gacha_special_01/gacha_special_01_character.png",
		"portrait": "res://assets/characters/gacha_special_01/gacha_special_01_portrait.png",
		"head": Rect2i(290, 10, 620, 620),
		"holes": [Vector2i(205, 695), Vector2i(658, 1108)],
	},
	{
		"src": "res://assets/characters/source/gacha_special_02_full.jpg",
		"art": "res://assets/characters/gacha_special_02/gacha_special_02_character.png",
		"portrait": "res://assets/characters/gacha_special_02/gacha_special_02_portrait.png",
		"head": Rect2i(330, 140, 560, 560),
		"holes": [Vector2i(319, 505), Vector2i(351, 678), Vector2i(934, 624), Vector2i(1053, 831), Vector2i(230, 826), Vector2i(298, 871), Vector2i(857, 892), Vector2i(310, 909), Vector2i(295, 977), Vector2i(623, 1145)],
	},
	# (2026-12-27) Thợ rèn, ảnh do chủ dự án đưa. Lòng trắng mắt cũng là vùng trắng kín, để nguyên.
	{
		"src": "res://assets/characters/source/gacha_char_01_full.webp",
		"art": "res://assets/characters/gacha_char_01/gacha_char_01_character.png",
		"portrait": "res://assets/characters/gacha_char_01/gacha_char_01_portrait.png",
		"head": Rect2i(285, 55, 440, 440),
		"holes": [Vector2i(689, 352), Vector2i(668, 377), Vector2i(409, 505), Vector2i(600, 580), Vector2i(509, 785)],
	},
]

func _init() -> void:
	for cfg in ARTS:
		_make(cfg)
	quit()

func _make(cfg: Dictionary) -> void:
	var img := Image.load_from_file(ProjectSettings.globalize_path(cfg["src"]))
	img.convert(Image.FORMAT_RGBA8)
	_clear_background(img, cfg["holes"])
	_drop_specks(img)
	var head: Rect2i = cfg["head"]
	var portrait := img.get_region(head)
	portrait.resize(PORTRAIT, PORTRAIT, Image.INTERPOLATE_LANCZOS)
	portrait.save_png(ProjectSettings.globalize_path(cfg["portrait"]))
	var used := img.get_used_rect()
	var art := img.get_region(used.grow(4).intersection(Rect2i(Vector2i.ZERO, img.get_size())))
	art.save_png(ProjectSettings.globalize_path(cfg["art"]))
	print("%s -> %s %s, %s" % [cfg["src"], cfg["art"], art.get_size(), cfg["portrait"]])

# Loang từ mép ảnh và các điểm `holes` qua các điểm gần trắng, xóa thành trong suốt.
func _clear_background(img: Image, holes: Array) -> void:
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
	for hole in holes:
		stack.append(hole.y * w + hole.x)
	while not stack.is_empty():
		var p: int = stack[stack.size() - 1]
		stack.resize(stack.size() - 1)
		if seen[p]:
			continue
		seen[p] = 1
		var x := p % w
		var y := p / w
		var col := img.get_pixel(x, y)
		if minf(col.r, minf(col.g, col.b)) * 255.0 < BG_T:
			continue
		img.set_pixel(x, y, Color(0, 0, 0, 0))
		if x > 0: stack.append(p - 1)
		if x < w - 1: stack.append(p + 1)
		if y > 0: stack.append(p - w)
		if y < h - 1: stack.append(p + w)

# Bỏ các mảng điểm rời quá nhỏ (vụn nền sót lại); hoa, ngôi sao trang trí giữ nguyên.
func _drop_specks(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var label := PackedInt32Array()
	label.resize(w * h)
	var sizes := [0]
	for start in w * h:
		if label[start] != 0 or img.get_pixel(start % w, start / w).a == 0.0:
			continue
		var id := sizes.size()
		var count := 0
		var stack := PackedInt32Array([start])
		label[start] = id
		while not stack.is_empty():
			var p: int = stack[stack.size() - 1]
			stack.resize(stack.size() - 1)
			count += 1
			var x := p % w
			var y := p / w
			for q in [p - 1 if x > 0 else -1, p + 1 if x < w - 1 else -1, p - w if y > 0 else -1, p + w if y < h - 1 else -1]:
				if q >= 0 and label[q] == 0 and img.get_pixel(q % w, q / w).a > 0.0:
					label[q] = id
					stack.append(q)
		sizes.append(count)
	for p in w * h:
		if label[p] != 0 and sizes[label[p]] < MIN_PART:
			img.set_pixel(p % w, p / w, Color(0, 0, 0, 0))
