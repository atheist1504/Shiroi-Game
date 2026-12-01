extends SceneTree

# Tách icon giao diện từ ảnh chủ dự án cung cấp (assets/ui/source/) ra assets/ui/.
# Chạy: Godot --headless --path . -s tools/make_ui_icons.gd
#
# - gacha_star.png: ngôi sao bạc trong vòng tròn đỏ trên nền đen. Giữ ngôi sao,
#   bỏ vòng đỏ và nền: chỉ lấy các điểm sáng ít màu.
# - icon_*_src: icon pixel art (ảnh AI chủ dự án gửi). Ảnh nào có nền ô caro vẽ sẵn
#   (không trong suốt thật) thì xóa nền bằng cách loang từ mép ảnh qua các điểm
#   sáng ít màu; viền tối của icon chặn vệt loang. Sau đó cắt sát hình, thu về 64 px.

const SRC_DIR := "res://assets/ui/source/"
const OUT_DIR := "res://assets/ui/"
const ICON_MAX := 64
const ICONS := {
	"icon_bag": "icon_bag_src.png",
	"icon_quest": "icon_quest_src.png",
	"icon_build": "icon_build_src.png",
	"icon_party": "icon_party_src.png",
	"icon_map": "icon_map_src.webp",
}

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_make_star()
	for key in ICONS:
		_make_icon(key, ICONS[key])
	quit()

func _make_icon(key: String, file: String) -> void:
	var img := Image.load_from_file(ProjectSettings.globalize_path(SRC_DIR + file))
	img.convert(Image.FORMAT_RGBA8)
	if img.get_pixel(1, 1).a > 0.5:
		_clear_fake_checker(img)
	var rect := _opaque_rect(img)
	var cut := img.get_region(rect)
	var k := float(ICON_MAX) / maxf(rect.size.x, rect.size.y)
	cut.resize(maxi(1, roundi(rect.size.x * k)), maxi(1, roundi(rect.size.y * k)), Image.INTERPOLATE_LANCZOS)
	cut.save_png(ProjectSettings.globalize_path(OUT_DIR + key + ".png"))
	print("%s: %s -> %s" % [key, rect.size, cut.get_size()])

# Nền ô caro trắng/xám (và vệt mờ) nối với mép ảnh thành trong suốt.
func _clear_fake_checker(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var stack: Array[int] = []
	for x in w:
		stack.append(x)
		stack.append((h - 1) * w + x)
	for y in h:
		stack.append(y * w)
		stack.append(y * w + w - 1)
	while not stack.is_empty():
		var j: int = stack.pop_back()
		if seen[j] == 1:
			continue
		var x := j % w
		var y := j / w
		var c := img.get_pixel(x, y)
		if c.s > 0.12 or c.v < 0.62:
			continue
		seen[j] = 1
		img.set_pixel(x, y, Color(0, 0, 0, 0))
		if x > 0: stack.append(j - 1)
		if x < w - 1: stack.append(j + 1)
		if y > 0: stack.append(j - w)
		if y < h - 1: stack.append(j + w)

func _opaque_rect(img: Image) -> Rect2i:
	var lo := Vector2i(img.get_width(), img.get_height())
	var hi := Vector2i(-1, -1)
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.5:
				lo = Vector2i(mini(lo.x, x), mini(lo.y, y))
				hi = Vector2i(maxi(hi.x, x), maxi(hi.y, y))
	return Rect2i(lo, hi - lo + Vector2i.ONE)

func _make_star() -> void:
	var img := Image.load_from_file(ProjectSettings.globalize_path(SRC_DIR + "gacha_star.png"))
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	# Khung lấy theo nét sáng rõ (bỏ vài điểm mờ lạc ở mép ảnh), nới 2 điểm cho viền mềm.
	var lo := Vector2i(w, h)
	var hi := Vector2i(-1, -1)
	for y in h:
		for x in w:
			var c := img.get_pixel(x, y)
			if c.v > 0.45 and c.s < 0.35:
				lo = Vector2i(mini(lo.x, x), mini(lo.y, y))
				hi = Vector2i(maxi(hi.x, x), maxi(hi.y, y))
	lo = (lo - Vector2i(2, 2)).max(Vector2i.ZERO)
	hi = (hi + Vector2i(2, 2)).min(Vector2i(w - 1, h - 1))
	var size := hi - lo + Vector2i.ONE
	var out := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var c := img.get_pixel(x, y)
			if c.v > 0.12 and c.s < 0.35:
				# Nền đen: điểm tối ở mép ngôi sao thành trong mờ để viền mềm.
				c.a = clampf((c.v - 0.08) / 0.35, 0.0, 1.0)
				out.set_pixel(x - lo.x, y - lo.y, c)
	out.save_png(ProjectSettings.globalize_path(OUT_DIR + "icon_summon.png"))
	print("icon_summon: %s" % size)
