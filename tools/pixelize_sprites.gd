extends SceneTree

# Làm hình đi bộ nhân vật thành kiểu pixel cho hợp bản đồ (docs/MY_THUAT.md).
# Chạy: Godot --headless --path . -s tools/pixelize_sprites.gd
#
# Hình gốc chi tiết (AI vẽ) giữ ở assets/characters/source/*_hd.png. Mỗi khung 160x170 được:
#   1. gom từng khối BLOCK x BLOCK điểm ảnh thành 1 điểm (màu trung bình phần không trong suốt);
#   2. giảm còn PALETTE_SIZE màu chung cho cả tấm (k-means);
#   3. thêm viền tối 1 khối quanh hình;
#   4. phóng lại xBLOCK không làm mượt, giữ khổ 160x170.
# Game vẽ ở tỉ lệ 1/8 (player.tscn, Sprite2D scale 0.125, lọc nearest). Với BLOCK 4 mỗi khối là
# nửa điểm ảnh bản đồ (1 điểm ảnh cửa sổ 1280x720): vẫn giữ được mặt. BLOCK 8 khớp đúng cỡ
# điểm ảnh bản đồ nhưng mất hết mặt mũi (đã thử 2026-11-19, ảnh docs/screenshots/nhan_vat_pixel_so_sanh.png).

const BLOCK := 4
const FRAME := Vector2i(160, 170)
const PALETTE_SIZE := 20
const COVERAGE_MIN := 0.45
const SHEETS := {
	"res://assets/characters/source/shiroi_walk_sheet_hd.png": "res://assets/player/shiroi_walk_sheet.png",
	"res://assets/characters/source/tieu_mong_walk_sheet_hd.png": "res://assets/characters/tieu_mong/tieu_mong_walk_sheet_160x170.png",
}

func _initialize() -> void:
	for src in SHEETS:
		_process_sheet(src, SHEETS[src])
	quit()

func _process_sheet(src_path: String, out_path: String) -> void:
	var src := Image.load_from_file(ProjectSettings.globalize_path(src_path))
	src.convert(Image.FORMAT_RGBA8)
	var grid := Vector2i(FRAME.x / BLOCK, ceili(float(FRAME.y) / BLOCK))
	var frames := Vector2i(src.get_width() / FRAME.x, src.get_height() / FRAME.y)
	# 1. Gom khối.
	var small := Image.create(grid.x * frames.x, grid.y * frames.y, false, Image.FORMAT_RGBA8)
	small.fill(Color(0, 0, 0, 0))
	var samples: Array[Color] = []
	for fy in frames.y:
		for fx in frames.x:
			for gy in grid.y:
				for gx in grid.x:
					var sum := Color(0, 0, 0, 0)
					var opaque := 0
					var total := 0
					for y in range(gy * BLOCK, mini((gy + 1) * BLOCK, FRAME.y)):
						for x in range(gx * BLOCK, (gx + 1) * BLOCK):
							var c := src.get_pixel(fx * FRAME.x + x, fy * FRAME.y + y)
							total += 1
							if c.a > 0.5:
								opaque += 1
								sum += c
					if total == 0 or float(opaque) / total < COVERAGE_MIN:
						continue
					var avg := sum / float(opaque)
					avg.a = 1.0
					small.set_pixel(fx * grid.x + gx, fy * grid.y + gy, avg)
					samples.append(avg)
	# 2. Giảm màu.
	var palette := _kmeans(samples, PALETTE_SIZE)
	for y in small.get_height():
		for x in small.get_width():
			var c := small.get_pixel(x, y)
			if c.a > 0.5:
				small.set_pixel(x, y, _nearest(palette, c))
	# 3. Viền tối quanh hình (trong từng khung, không tràn sang khung bên).
	var outlined := small.duplicate() as Image
	for y in small.get_height():
		for x in small.get_width():
			if small.get_pixel(x, y).a > 0.5:
				continue
			var darkest := Color(0, 0, 0, 0)
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var n: Vector2i = Vector2i(x, y) + d
				if n.x < 0 or n.y < 0 or n.x >= small.get_width() or n.y >= small.get_height():
					continue
				if n.x / grid.x != x / grid.x or n.y / grid.y != y / grid.y:
					continue
				var nc := small.get_pixel(n.x, n.y)
				if nc.a > 0.5:
					darkest = Color(nc.r * 0.28, nc.g * 0.26, nc.b * 0.34, 1.0)
			if darkest.a > 0.0:
				outlined.set_pixel(x, y, darkest)
	# 4. Phóng lại x8, giữ khổ khung.
	var out := Image.create(src.get_width(), src.get_height(), false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	for fy in frames.y:
		for fx in frames.x:
			for y in FRAME.y:
				for x in FRAME.x:
					var c := outlined.get_pixel(fx * grid.x + x / BLOCK, fy * grid.y + y / BLOCK)
					if c.a > 0.0:
						out.set_pixel(fx * FRAME.x + x, fy * FRAME.y + y, c)
	out.save_png(ProjectSettings.globalize_path(out_path))
	print("%s -> %s (%d khối, %d màu)" % [src_path.get_file(), out_path.get_file(), samples.size(), palette.size()])

func _nearest(palette: Array[Color], c: Color) -> Color:
	var best := palette[0]
	var best_d := INF
	for p in palette:
		var d := (p.r - c.r) ** 2 + (p.g - c.g) ** 2 + (p.b - c.b) ** 2
		if d < best_d:
			best_d = d
			best = p
	return best

# k-means đơn giản, khởi đầu bằng các màu cách đều theo độ sáng để kết quả cố định.
func _kmeans(samples: Array[Color], k: int) -> Array[Color]:
	var sorted := samples.duplicate()
	sorted.sort_custom(func(a: Color, b: Color) -> bool: return a.get_luminance() < b.get_luminance())
	var centers: Array[Color] = []
	for i in k:
		centers.append(sorted[int((i + 0.5) * sorted.size() / k)])
	for _iter in 10:
		var sums: Array[Color] = []
		var counts: Array[int] = []
		for i in k:
			sums.append(Color(0, 0, 0, 0))
			counts.append(0)
		for c in samples:
			var best := 0
			var best_d := INF
			for i in k:
				var p := centers[i]
				var d := (p.r - c.r) ** 2 + (p.g - c.g) ** 2 + (p.b - c.b) ** 2
				if d < best_d:
					best_d = d
					best = i
			sums[best] += c
			counts[best] += 1
		for i in k:
			if counts[i] > 0:
				var m := sums[i] / float(counts[i])
				m.a = 1.0
				centers[i] = m
	return centers
