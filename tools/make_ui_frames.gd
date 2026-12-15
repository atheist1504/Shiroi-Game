extends SceneTree

# Vẽ khung giao diện pixel kiểu gỗ nâu phẳng cho HUD (2026-12-08, theo kiểu chủ dự án chọn).
# Chạy: Godot --headless --path . -s tools/make_ui_frames.gd  (rồi --import)
# Vẽ từng điểm ảnh ở đúng độ phân giải game (640×360), không khử răng cưa, không vát sáng tối.
# Màu nâu lấy theo tông đất/đường mòn của bản đồ.
# - frame_panel.png 16×16 (viền 4): viền tối góc khuyết, dải gỗ 2 điểm có vân, viền tối trong, nền nâu tối.
# - frame_active.png: như trên, dải gỗ sáng hơn cho ô đang chọn.
# - frame_bar.png 8×8 (viền 2): ống thanh máu/thể lực/năng lượng: viền tối + 1 điểm gỗ.
# - skill_slot.png 26×26: ô kỹ năng tròn (viền tối, vòng gỗ 2 điểm, viền tối trong, nền tối).
# - skill_shade.png 26×26: lớp phủ tối hình tròn khi kỹ năng đang hồi hoặc thiếu năng lượng.

const OUT_DIR := "res://assets/ui/"
const OUTLINE := Color8(40, 22, 16)
const INNER := Color8(62, 34, 22)
const BG := Color8(36, 22, 22, 238)
const WOOD := Color8(122, 74, 42)
const GRAIN := Color8(98, 58, 34)
const WOOD_ACTIVE := Color8(176, 116, 58)
const GRAIN_ACTIVE := Color8(146, 92, 44)

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_save("frame_panel", _panel(WOOD, GRAIN))
	_save("frame_active", _panel(WOOD_ACTIVE, GRAIN_ACTIVE))
	_save("frame_bar", _bar())
	_save("skill_slot", _round(false))
	_save("skill_shade", _round(true))
	quit()

func _save(key: String, img: Image) -> void:
	img.save_png(ProjectSettings.globalize_path(OUT_DIR + key + ".png"))
	print("Đã vẽ ", key)

func _panel(wood: Color, grain: Color) -> Image:
	var size := 16
	var last := size - 1
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(BG)
	for y in size:
		for x in size:
			var ring := mini(mini(x, y), mini(last - x, last - y))
			match ring:
				0: img.set_pixel(x, y, OUTLINE)
				1, 2: img.set_pixel(x, y, wood)
				3: img.set_pixel(x, y, INNER)
	# Vân gỗ: vài vạch ngắn trên dải gỗ, đặt giữa cạnh để kéo giãn 9-slice không bị lặp lộ.
	for p in [Vector2i(6, 1), Vector2i(7, 1), Vector2i(9, 2), Vector2i(1, 7), Vector2i(2, 8), Vector2i(14, 6), Vector2i(13, 9), Vector2i(7, 14), Vector2i(8, 13)]:
		img.set_pixel(p.x, p.y, grain)
	for c in [Vector2i(0, 0), Vector2i(last, 0), Vector2i(0, last), Vector2i(last, last)]:
		img.set_pixel(c.x, c.y, Color(0, 0, 0, 0))
		var dx := 1 if c.x == 0 else -1
		var dy := 1 if c.y == 0 else -1
		img.set_pixel(c.x + dx, c.y + dy, OUTLINE)
	return img

func _bar() -> Image:
	var size := 8
	var last := size - 1
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(BG)
	for y in size:
		for x in size:
			var ring := mini(mini(x, y), mini(last - x, last - y))
			if ring == 0:
				img.set_pixel(x, y, OUTLINE)
			elif ring == 1:
				img.set_pixel(x, y, WOOD)
	for c in [Vector2i(0, 0), Vector2i(last, 0), Vector2i(0, last), Vector2i(last, last)]:
		img.set_pixel(c.x, c.y, Color(0, 0, 0, 0))
	return img

func _round(shade: bool) -> Image:
	var size := 26
	var c := (size - 1) * 0.5
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in size:
		for x in size:
			var d := Vector2(x - c, y - c).length()
			if shade:
				if d <= 9.6:
					img.set_pixel(x, y, Color(0.04, 0.02, 0.02, 0.62))
				continue
			if d > 12.6:
				continue
			elif d > 11.6:
				img.set_pixel(x, y, OUTLINE)
			elif d > 9.6:
				img.set_pixel(x, y, WOOD)
			elif d > 8.6:
				img.set_pixel(x, y, INNER)
			else:
				img.set_pixel(x, y, BG)
	return img
