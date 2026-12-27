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
# bằng code chồng lên (mầm cây, lửa, khói): đổi luống hoặc chỗ đặt nồi thì sửa _draw_farm_crops, _draw_kitchen_fire.
# (2026-12-25) Cửa hàng, Giếng, Bếp, Ruộng vẽ lại nhìn chéo góc cho cùng góc nhìn với nhà, kho, trạm. Bề ngang không
# hẹp hơn hình cũ (hoặc ô nền) nên vùng va chạm giữ nguyên.

const OUTLINE := Color8(38, 30, 28)
# (2026-12-26) Gỗ và tranh ấm, trầm hơn cho hợp đất nâu và rừng tối của bản đồ.
const WOOD_DARK := Color8(66, 48, 36)
const WOOD := Color8(106, 82, 62)
const WOOD_LIGHT := Color8(140, 112, 84)
const THATCH_DARK := Color8(104, 82, 48)
const THATCH := Color8(150, 122, 74)
const THATCH_LIGHT := Color8(178, 150, 98)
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
	_make("shop_stall", 46, 53, _shop)
	_make("well", 32, 46, _well)
	_make("kitchen", 42, 46, _kitchen)
	_make("farm", 44, 32, _farm)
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
	# (2026-12-26) Rào và tường 1 ô tự nối: 16 khung 16 px xếp ngang theo ô bên cạnh (1 bắc, 2 đông, 4 nam, 8 tây).
	_make("fence_cells", 256, 24, _fence_cells)
	_make("stone_wall_cells", 256, 26, _stone_wall_cells)
	# (2026-12-25) Trại gỗ từng dùng chung hình lán với Kho chứa, ba mỏ gần như một hình (đều có biển "AU").
	# Trại gỗ vẽ mới, nhìn chéo góc như Kho; ba mỏ dựng trên hang đá mine_stone.png (tools/ai_art.gd).
	_make("lumber_camp", 52, 54, _lumber_camp)
	_make("station_stone", 48, 48, _station_stone)
	_make("station_iron", 48, 41, _station_iron)
	_make("station_gold", 48, 41, _station_gold)
	# (2026-12-26) Bối cảnh hoang sơ: Nhà ở lớn dần lều tranh → nhà thân cây → nhà gỗ chân đá; Kho, Tháp canh mái
	# tranh như các công trình khác, phân biệt bằng dáng và đồ đặt bên ngoài. Bề ngang như cũ nên va chạm giữ nguyên.
	_make("house_1", 48, 50, _house_1)
	_make("house_2", 60, 59, _house_2)
	_make("house_3", 64, 64, _house_3)
	_make("shed", 48, 54, _shed)
	_make("watchtower", 32, 72, _watchtower)
	_make("herb_garden", 48, 44, _herb_garden)
	# (2026-12-26) Bàn chế tạo hai giai đoạn: bàn thô sơ, xong nhiệm vụ Lửa Rèn Tinh Luyện thì thêm lò đá và đe.
	_make("workbench", 38, 25, _workbench)
	_make("workbench_forge", 48, 33, _workbench_forge)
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
	var front := Vector2(21, 49)
	var left := Vector2(3, 40)
	var right := Vector2(42, 39)
	_poly(PackedVector2Array([left + Vector2(-2, 1), front + Vector2(0, 3), right + Vector2(3, 1), Vector2(25, 28)]), func(_x, _y): return Color(0, 0, 0, 0.28))
	_poly(PackedVector2Array([left, front, front + Vector2(0, -20), left + Vector2(0, -24)]), func(_x, _y): return CAVE_DARK)
	# Vách ván mặt phải, treo biển hình đồng tiền.
	_poly(PackedVector2Array([front, right, right + Vector2(0, -26), front + Vector2(0, -20)]), func(x, y):
		return WOOD_DARK.darkened(0.25) if x % 4 == 0 else (WOOD_DARK if _noise(x, y) < 0.35 else WOOD.darkened(0.1)))
	_line(front, right, OUTLINE)
	_ellipse(32, 33, 4.5, 4.5, OUTLINE)
	_ellipse(32, 33, 3.5, 3.5, GOLD)
	_ellipse(31.5, 32.5, 2, 2, GOLD_LIGHT)
	_rect(31, 32, 32, 33, GOLD_DARK)
	# Quầy chạy dọc mặt trái.
	for x in range(3, 22):
		var y := 49 - int((21 - x) * 0.5)
		_rect(x, y - 10, x, y, OUTLINE)
		_rect(x, y - 9, x, y - 8, WOOD_LIGHT)
		for k in range(y - 6, y):
			_px(x, k, WOOD_DARK if x % 5 == 0 or _noise(x, k) < 0.2 else WOOD)
	# Hàng bày: thùng gỗ, bao tải, giỏ táo.
	_rect(5, 25, 9, 31, OUTLINE)
	_rect(6, 26, 8, 30, WOOD)
	_rect(6, 28, 8, 28, IRON)
	_rect(10, 28, 14, 34, OUTLINE)
	_rect(11, 29, 13, 33, SACK)
	_px(12, 28, SACK_DARK)
	_rect(15, 34, 20, 37, OUTLINE)
	_rect(16, 35, 19, 36, Color8(150, 118, 76))
	for q in [Vector2i(16, 33), Vector2i(18, 34), Vector2i(19, 33)]:
		_px(q.x, q.y, APPLE)
		_px(q.x, q.y - 1, APPLE_LIGHT)
	_post(3, 18, 41)
	_post(21, 30, 50)
	_post(41, 16, 40)
	_iso_thatch(Vector2(0, 14), Vector2(21, 26), Vector2(45, 13), Vector2(25, 1))
	# Hũ gốm và bao hàng trước vách.
	_rect(31, 42, 36, 50, OUTLINE)
	_rect(32, 43, 35, 49, CLAY)
	_rect(32, 43, 35, 43, CLAY_DARK)
	_px(32, 45, CLAY.lightened(0.2))
	_ellipse(41, 46, 4.5, 4.5, OUTLINE)
	_ellipse(41, 46, 3.5, 3.5, SACK)
	_px(41, 42, SACK_DARK)

func _well() -> void:
	_shadow(41.5, 14.0, 3.5)
	# Hai cột sau của mái nằm sau thành giếng.
	_post(15, 10, 28)
	# Thành giếng đá tròn nhìn chéo: mặt trên là vành elip, thân đá phía trước.
	_ellipse(16, 34, 13, 8, STONE_OUT)
	_rect(3, 34, 28, 41, STONE_OUT)
	_ellipse(16, 41, 13, 4, STONE_OUT)
	for y in range(34, 45):
		for x in range(4, 28):
			var d := (x + 0.5 - 16.0) / 12.0
			if y > 41 + 3.0 * sqrt(maxf(0.0, 1.0 - d * d)):
				continue
			var c := STONE if _noise(x, y) > 0.2 else STONE_DARK
			if (y - 34) % 4 == 3 or (x + (y / 4) * 3) % 6 == 0:
				c = STONE_DARK
			_px(x, y, c.darkened(0.15) if x < 14 else c)
	_ellipse(16, 34, 12, 7, STONE_LIGHT)
	for i in 10:
		var a := TAU * i / 10.0
		_px(int(16 + cos(a) * 10.5), int(34 + sin(a) * 5.8), STONE_DARK)
	_ellipse(16, 34, 9, 4.8, STONE_OUT)
	_ellipse(16, 34.5, 8, 3.8, WATER)
	_ellipse(16, 35.2, 7, 2.6, WATER_DARK)
	_rect(10, 33, 12, 33, WATER_LIGHT)
	_px(20, 35, WATER_LIGHT)
	# Trục quay chéo giữa hai cột, gầu treo.
	_line(Vector2(4, 21), Vector2(27, 25), OUTLINE)
	_line(Vector2(4, 22), Vector2(27, 26), WOOD_LIGHT)
	_line(Vector2(4, 23), Vector2(27, 27), OUTLINE)
	_rect(16, 25, 16, 28, OUTLINE)
	_rect(14, 28, 19, 32, OUTLINE)
	_speckle(15, 29, 18, 31, WOOD, WOOD_DARK, WOOD_LIGHT)
	_rect(15, 30, 18, 30, IRON)
	_post(3, 14, 35)
	_post(27, 14, 39)
	_iso_hip_thatch(Vector2(0, 13), Vector2(16, 20), Vector2(31, 13), Vector2(16, 0))

func _kitchen() -> void:
	var front := Vector2(21, 43)
	var left := Vector2(2, 34)
	var right := Vector2(39, 34)
	var back := Vector2(20, 25)
	_poly(PackedVector2Array([left + Vector2(-2, 1), front + Vector2(0, 3), right + Vector2(3, 1), back]), func(_x, _y): return Color(0, 0, 0, 0.28))
	_poly(PackedVector2Array([left, front, right, back]), func(x, y): return SOIL_DARK if _noise(x, y) < 0.25 else SOIL)
	_post(19, 10, 27)
	# Bệ đá chạy dọc mặt phải, trên bày hũ và thớt.
	for x in range(24, 40):
		var y := 43 - int((x - 21) * 0.5)
		_rect(x, y - 11, x, y, STONE_OUT)
		_rect(x, y - 10, x, y - 8, STONE_LIGHT if _noise(x, y) > 0.2 else STONE)
		for k in range(y - 6, y):
			_px(x, k, STONE_DARK if (k - y) % 3 == 0 or (x + (k / 3) * 3) % 6 == 0 else STONE)
	_rect(33, 22, 37, 28, OUTLINE)
	_rect(34, 23, 36, 27, CLAY)
	_px(34, 24, CLAY.lightened(0.2))
	_rect(27, 28, 31, 31, OUTLINE)
	_rect(28, 29, 30, 30, WOOD_LIGHT)
	# Bếp củi: vòng đá, nồi gang treo trên kiềng.
	for q in [Vector2i(7, 34), Vector2i(8, 37), Vector2i(12, 39), Vector2i(17, 38), Vector2i(18, 35)]:
		_ellipse(q.x, q.y, 2.6, 2.0, STONE_OUT)
		_ellipse(q.x, q.y - 0.3, 1.8, 1.2, STONE)
	_rect(10, 36, 15, 36, WOOD_DARK)
	_rect(6, 24, 6, 35, OUTLINE)
	_rect(18, 26, 18, 36, OUTLINE)
	_line(Vector2(6, 24), Vector2(18, 26), OUTLINE)
	_ellipse(12.5, 31, 5, 4, OUTLINE)
	_ellipse(12.5, 31, 4, 3, IRON)
	_rect(8, 27, 16, 28, OUTLINE)
	_rect(9, 27, 15, 27, IRON_LIGHT)
	_px(10, 30, IRON_LIGHT)
	_post(2, 15, 35)
	_post(20, 22, 44)
	_post(38, 15, 35)
	_iso_hip_thatch(Vector2(0, 14), Vector2(21, 24), Vector2(41, 14), Vector2(21, 0))

func _farm() -> void:
	# Bồn đất hình thoi, bờ ván; ba luống chạy chéo từ trái xuống phải, mầm cây vẽ bằng code nằm trên luống.
	var left := Vector2(1, 13)
	var front := Vector2(22, 25)
	var right := Vector2(43, 13)
	var back := Vector2(22, 1)
	_poly(PackedVector2Array([left + Vector2(-1, -1), front + Vector2(0, 0), right + Vector2(1, -1), right + Vector2(1, 6), front + Vector2(0, 7), left + Vector2(-1, 6)]), func(_x, _y): return OUTLINE)
	for x in range(1, 43):
		var y := int(13 + (x - 1) * 12.0 / 21.0) if x <= 22 else int(25 - (x - 22) * 12.0 / 21.0)
		for k in range(y + 1, y + 5):
			var c := WOOD_DARK if _noise(x, k) < 0.25 else WOOD
			_px(x, k, c.darkened(0.15) if x <= 22 else c)
		_px(x, y + 1, WOOD_LIGHT)
	_poly(PackedVector2Array([left + Vector2(-1, 0), front, right + Vector2(1, 0), back + Vector2(0, -1)]), func(_x, _y): return OUTLINE)
	_poly(PackedVector2Array([left + Vector2(1, 0), front + Vector2(0, -1), right + Vector2(-1, 0), back + Vector2(0, 1)]), func(_x, _y): return WOOD_LIGHT.darkened(0.1))
	_poly(PackedVector2Array([left + Vector2(4, 0), front + Vector2(0, -2.5), right + Vector2(-4, 0), back + Vector2(0, 2.5)]), func(x, y):
		# t: 0 ở bờ trước trái, 1 ở bờ sau phải; mỗi luống một phần ba.
		var t: float = ((x - left.x) / 21.0 - (y - left.y) / 12.0) * 0.5
		var k: float = fposmod(t * 3.0, 1.0)
		if k < 0.2:
			return SOIL_DARK
		if k > 0.55 and k < 0.8:
			return SOIL_LIGHT if _noise(x, y) > 0.2 else SOIL
		return SOIL if _noise(x, y) > 0.18 else SOIL_DARK)
	_rect(21, 25, 22, 31, OUTLINE)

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

func _fence_cells() -> void:
	for mask in 16:
		var ox := mask * 16
		_rect(ox + 5, 21, ox + 10, 22, Color(0, 0, 0, 0.25))
		for side in [[1, 0, 9], [4, 9, 23]]:
			if mask & side[0]:
				_rect(ox + 5, side[1], ox + 10, side[2], OUTLINE)
				_speckle(ox + 6, side[1], ox + 9, side[2], WOOD, WOOD_DARK, WOOD_LIGHT)
				_rect(ox + 8, side[1], ox + 8, side[2], WOOD_DARK)
		for side in [[8, 0, 7], [2, 8, 15]]:
			if mask & side[0]:
				for y in [8, 15]:
					_rect(ox + side[1], y, ox + side[2], y + 2, OUTLINE)
					_speckle(ox + side[1], y + 1, ox + side[2], y + 1, WOOD, WOOD_DARK, WOOD_LIGHT)
		_stake(ox + 7, 2, 21)

func _stone_wall_cells() -> void:
	# (2026-12-27, chủ dự án) Tường mỏng: bề dày 8 px (trước kín cả ô). Mặt trên sáng, mặt trước tối xếp gạch.
	for mask in 16:
		var ox := mask * 16
		var cap: Array[Rect2i] = [Rect2i(4, 8, 8, 5)]
		var face: Array[Rect2i] = [Rect2i(4, 13, 8, 10)]
		if mask & 1:
			cap.append(Rect2i(4, 0, 8, 8))
		if mask & 2:
			cap.append(Rect2i(12, 8, 4, 5))
			face.append(Rect2i(12, 13, 4, 10))
		if mask & 8:
			cap.append(Rect2i(0, 8, 4, 5))
			face.append(Rect2i(0, 13, 4, 10))
		if mask & 4:
			cap.append(Rect2i(4, 13, 8, 13))
		var is_cap := func(p: Vector2i) -> bool: return cap.any(func(r: Rect2i) -> bool: return r.has_point(p))
		var is_wall := func(p: Vector2i) -> bool:
			# Ra ngoài khung ở phía có tường nối thì coi như tường chạy tiếp.
			p = Vector2i(clampi(p.x, 0 if mask & 8 else -1, 15 if mask & 2 else 16), clampi(p.y, 0 if mask & 1 else -1, 25 if mask & 4 else 26))
			return is_cap.call(p) or face.any(func(r: Rect2i) -> bool: return r.has_point(p))
		for y in 26:
			for x in 16:
				var p := Vector2i(x, y)
				if not is_wall.call(p):
					continue
				var edge := false
				for step in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					edge = edge or not is_wall.call(p + step)
				var n := _noise(ox + x, y)
				var color := STONE_OUT
				if not edge and is_cap.call(p):
					color = STONE_LIGHT if n < 0.7 else STONE_HI if n > 0.86 else STONE
				elif not edge:
					var joint := y == 13 or y == 17 or (y < 17 and x % 8 == 5) or (y > 17 and x % 8 == 1)
					color = STONE_DARK if joint else STONE if n < 0.8 else STONE_LIGHT
				_px(ox + x, y, color)
		for x in 16:
			if is_wall.call(Vector2i(x, 22)) and not is_wall.call(Vector2i(x, 23)):
				_px(ox + x, 23, Color(0, 0, 0, 0.25))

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

# --------------------------------------------------------------- trạm khai thác (2026-12-25)

const RUST := Color8(150, 82, 50)
const RUST_LIGHT := Color8(188, 112, 68)
const RUST_DARK := Color8(98, 54, 40)
const GOLD := Color8(182, 138, 54)
const GOLD_LIGHT := Color8(216, 180, 92)
const GOLD_DARK := Color8(140, 100, 42)
const CAVE_DARK := Color8(36, 28, 34)

# --------------------------------------------------------------- nhà, kho, tháp canh, dược viên (2026-12-26)

const SHINGLE := Color8(112, 80, 54)
const MOSS := Color8(86, 100, 48)
const HIDE := Color8(142, 102, 66)
const LAMP := Color8(214, 160, 82)
const LEAF := Color8(92, 148, 74)
const LEAF_DARK := Color8(56, 100, 56)
const LEAF_LIGHT := Color8(140, 190, 98)

# Mặt vách giữa hai chân tường a → b, cao h. kind: "plank" ván dọc, "log" thân cây nằm, "stone" đá.
func _wall(a: Vector2, b: Vector2, h: int, kind: String, shade: float) -> void:
	_poly(PackedVector2Array([a, b, b + Vector2(0, -h), a + Vector2(0, -h)]), func(x: int, y: int) -> Color:
		var foot := a.y + (x - a.x) * (b.y - a.y) / (b.x - a.x)
		var up := int(foot - y)
		var n := _noise(x, y)
		var c := WOOD_LIGHT
		match kind:
			"plank":
				c = WOOD if x % 4 == 0 else (WOOD_LIGHT.lightened(0.08) if x % 4 == 1 else WOOD_LIGHT)
			"log":
				c = [OUTLINE, WOOD_DARK, WOOD, WOOD_LIGHT][up % 4]
				if n < 0.14 and up % 4 > 1:
					c = WOOD
			"stone":
				c = STONE if up % 4 == 0 or (x + (up / 4) * 3) % 7 == 0 else (STONE_HI if n > 0.85 else STONE_LIGHT)
		return c.darkened(shade))
	_line(a, b, OUTLINE)

# Khung gỗ dọc theo vách ở chiều cao up.
func _beam(a: Vector2, b: Vector2, up: int) -> void:
	_line(a + Vector2(0, -up), b + Vector2(0, -up), WOOD_DARK)
	_line(a + Vector2(0, -up - 1), b + Vector2(0, -up - 1), WOOD)

# Ô cửa trên vách a → b: từ phần t0 tới t1 bề ngang, từ cao lo tới hi.
func _hole(a: Vector2, b: Vector2, t0: float, t1: float, lo: int, hi: int, fill: Color) -> void:
	var p := a.lerp(b, t0)
	var q := a.lerp(b, t1)
	_poly(PackedVector2Array([p + Vector2(-1, -lo + 1), q + Vector2(1, -lo + 1), q + Vector2(1, -hi - 1), p + Vector2(-1, -hi - 1)]), func(_x: int, _y: int) -> Color: return OUTLINE)
	_poly(PackedVector2Array([p + Vector2(0, -lo), q + Vector2(0, -lo), q + Vector2(0, -hi), p + Vector2(0, -hi)]), func(x: int, y: int) -> Color: return fill.lightened(0.18) if _noise(x, y) > 0.8 else fill)

# Nhà mái dốc hai bên, đầu hồi ở mặt trái (left → front), sống mái chạy theo mặt phải. Trả về đỉnh đầu hồi.
func _gable(left: Vector2, front: Vector2, right: Vector2, h: int, peak: int, kind: String, roof: String) -> Vector2:
	var tile := THATCH if roof == "thatch" else SHINGLE
	var along := right - front
	var up := Vector2(0, -h)
	var apex := (left + front) / 2.0 + Vector2(0, -h - peak)
	_poly(PackedVector2Array([left + Vector2(-2, 1), front + Vector2(0, 3), right + Vector2(3, 1), left + along]), func(_x: int, _y: int) -> Color: return Color(0, 0, 0, 0.28))
	_wall(left, front, h, kind, 0.10)
	_wall(front, right, h, kind, 0.24)
	_poly(PackedVector2Array([left + up, front + up, apex]), func(x: int, _y: int) -> Color: return (WOOD if x % 4 == 0 else WOOD_LIGHT).darkened(0.12))
	# Mái chìa ra: mặt sau (khuất, chỉ thấy viền), mặt trước.
	var out := along.normalized() * -2.0
	var eave := Vector2(1, 3)
	var ridge := apex + Vector2(0, -2)
	_poly(PackedVector2Array([left + up + Vector2(-2, 1), left + up + Vector2(1, 1), apex + Vector2(1, 1), ridge + out]), func(_x: int, _y: int) -> Color: return tile.darkened(0.45))
	_line(left + up + Vector2(-2, 2) + out * 0.5, ridge + out, OUTLINE)
	_line(left + up + Vector2(-2, 1) + out * 0.5, ridge + out + Vector2(0, -1), tile.darkened(0.2))
	_line(left + up + Vector2(-2, 0) + out * 0.5, ridge + out + Vector2(0, -2), OUTLINE)
	var a := front + up + eave + out
	var b := right + up + eave
	_line(a + Vector2(0, 1), b + Vector2(0, 1), OUTLINE)
	_layers(a, b, ridge + along + Vector2(0, -1), ridge + out + Vector2(0, -1), roof)
	_line(ridge + out, ridge + along, tile.lightened(0.18))
	return apex

func _chimney(x: int, y0: int, y1: int) -> void:
	_rect(x, y0, x + 6, y1, OUTLINE)
	_speckle(x + 1, y0 + 1, x + 5, y1, STONE_LIGHT, STONE, STONE_HI)
	_rect(x + 4, y0 + 1, x + 5, y1, STONE)
	_rect(x + 1, y0 + 1, x + 5, y0 + 1, STONE_DARK)

const DOOR := Color8(122, 82, 54)

# Mái tranh hoặc ván: chạy theo mép dưới a → b, từng lớp chồng nhau, lấm tấm rêu cho hợp rừng quanh Trại.
func _layers(a: Vector2, b: Vector2, c: Vector2, d: Vector2, kind: String) -> void:
	_poly(PackedVector2Array([a, b, c, d]), func(x: int, y: int) -> Color:
		var up := int(a.y + (x - a.x) * (b.y - a.y) / (b.x - a.x) - y + 100.0)
		var n := _noise(x, y * 3)
		var patch := _noise(x / 4, y / 3)
		if kind == "shingle":
			var row := up / 4
			var tone := SHINGLE.darkened(0.3) if up % 4 == 0 or (x + row * 3) % 6 == 0 else (SHINGLE.lightened(0.12) if _noise(x / 5 + row, row) > 0.6 else SHINGLE)
			return MOSS if patch > 0.93 and n > 0.4 else tone
		if up % 7 == 0 or (up % 7 == 1 and n < 0.45):
			return THATCH_DARK
		if patch > 0.93 and n > 0.35:
			return MOSS
		return THATCH_DARK if n < 0.16 else (THATCH_LIGHT if n > 0.8 else THATCH))
	for edge in [[a, b], [b, c], [c, d], [d, a]]:
		_line(edge[0], edge[1], OUTLINE)
	if kind == "thatch":
		_thatch_fringe(a, b)

# Hòn đá thô ở chân vách.
func _rock(x: int, y: int, r: int) -> void:
	_ellipse(x, y, r + 1.0, r * 0.7 + 1.0, STONE_OUT)
	_ellipse(x, y, r, r * 0.7, STONE)
	_px(x - 1, y - 1, STONE_LIGHT)

# Bao tải buộc miệng.
func _sack_at(x: int, y: int) -> void:
	_ellipse(x, y, 4.4, 4.6, OUTLINE)
	_ellipse(x, y, 3.4, 3.6, SACK_DARK)
	_ellipse(x - 0.5, y - 0.5, 2.4, 2.8, SACK)
	_rect(x - 1, y - 6, x + 1, y - 4, OUTLINE)
	_px(x, y - 5, SACK)

# Cấp 1: lều tranh, mái phủ sát đất, đầu cành bắt chéo, cửa da thú.
func _house_1() -> void:
	var left := Vector2(4, 38)
	var front := Vector2(22, 47)
	var right := Vector2(44, 36)
	var apex := Vector2(13, 13)
	var along := right - front
	_poly(PackedVector2Array([left + Vector2(-3, 1), front + Vector2(0, 3), right + Vector2(3, 1), left + along]), func(_x: int, _y: int) -> Color: return Color(0, 0, 0, 0.28))
	# Đầu cành bắt chéo ở hai đầu nóc.
	for top in [apex + along, apex]:
		for k in [-5, 5]:
			_line(top + Vector2(0, 2), top + Vector2(k + 1, -7), OUTLINE)
			_line(top + Vector2(-1, 2), top + Vector2(k, -7), WOOD_LIGHT)
	# Đầu hồi đan cành, cửa da thú vén một góc.
	_poly(PackedVector2Array([left, front, apex]), func(x: int, y: int) -> Color: return WOOD_DARK if (x + y) % 4 == 0 or (x - y + 60) % 5 == 0 else WOOD)
	var door := PackedVector2Array([Vector2(8, 40), Vector2(18, 45), Vector2(13, 22)])
	_poly(door, func(_x: int, _y: int) -> Color: return CAVE_DARK)
	_poly(PackedVector2Array([Vector2(12, 42), Vector2(18, 45), Vector2(13, 22)]), func(x: int, y: int) -> Color: return HIDE.darkened(0.2) if _noise(x, y) < 0.2 else HIDE)
	for k in 3:
		_line(door[k], door[(k + 1) % 3], OUTLINE)
	_line(left, front, OUTLINE)
	# Mép tranh dày bên trái, mái chính bên phải.
	for k in 4:
		_line(left + Vector2(-2 + k, 0), apex + Vector2(-2 + k, 0), OUTLINE if k in [0, 3] else THATCH_DARK)
	_layers(front + Vector2(1, 1), right + Vector2(2, 0), apex + along + Vector2(1, 0), apex, "thatch")
	_line(apex + Vector2(1, 0), apex + along, THATCH_LIGHT)
	_rock(26, 47, 2)
	_rock(32, 45, 1)
	_rock(44, 38, 2)

# Đầu cây gỗ tròn chồng lên nhau ở góc nhà.
func _corner_logs(x: int, y: int, h: int) -> void:
	for up in range(2, h - 1, 4):
		_ellipse(x, y - up, 2.6, 2.6, OUTLINE)
		_ellipse(x, y - up, 1.7, 1.7, WOOD_LIGHT)
		_px(x, y - up, WOOD)

# Cấp 2: nhà thân cây tròn, mái tranh, bậc gỗ trước cửa.
func _house_2() -> void:
	var left := Vector2(4, 42)
	var front := Vector2(26, 54)
	var right := Vector2(56, 39)
	_gable(left, front, right, 18, 12, "log", "thatch")
	for p in [left + Vector2(1, 0), front, right + Vector2(-1, 0)]:
		_corner_logs(int(p.x), int(p.y), 17)
	_hole(left, front, 0.36, 0.64, 0, 12, HIDE)
	_hole(front, right, 0.4, 0.58, 7, 11, CAVE_DARK)
	_line(front.lerp(right, 0.49) + Vector2(0, -11), front.lerp(right, 0.49) + Vector2(0, -7), WOOD_LIGHT)
	_rect(9, 51, 17, 53, OUTLINE)
	_rect(10, 51, 16, 52, WOOD_LIGHT)
	for r in [[34, 52, 2], [40, 49, 1], [55, 41, 2]]:
		_rock(r[0], r[1], r[2])

# Cấp 3: nhà gỗ chân đá thô, mái ván phủ rêu, ống khói đá.
func _house_3() -> void:
	var left := Vector2(3, 47)
	var front := Vector2(28, 60)
	var right := Vector2(60, 44)
	_gable(left, front, right, 24, 11, "log", "shingle")
	_chimney(43, 0, 13)
	_wall(left, front, 8, "stone", 0.16)
	_wall(front, right, 8, "stone", 0.3)
	for side in [[left, front], [front, right]]:
		_beam(side[0], side[1], 8)
	for p in [left + Vector2(1, -8), front + Vector2(0, -8), right + Vector2(-1, -8)]:
		_corner_logs(int(p.x), int(p.y), 15)
	_hole(left, front, 0.36, 0.62, 0, 14, DOOR)
	for t in [0.22, 0.62]:
		_hole(front, right, t, t + 0.15, 12, 17, LAMP)
		_line(front.lerp(right, t + 0.075) + Vector2(0, -17), front.lerp(right, t + 0.075) + Vector2(0, -12), WOOD_DARK)
	for r in [[36, 58, 2], [59, 47, 2]]:
		_rock(r[0], r[1], r[2])

# Kho chứa: vách ván, cửa đôi có nẹp chéo, mái tranh; thùng gỗ và bao tải trước vách.
func _shed() -> void:
	var left := Vector2(4, 39)
	var front := Vector2(23, 49)
	var right := Vector2(44, 38)
	_gable(left, front, right, 20, 11, "plank", "thatch")
	_hole(left, front, 0.18, 0.84, 0, 15, WOOD)
	var a := left.lerp(front, 0.18)
	var b := left.lerp(front, 0.84)
	_line(a + Vector2(0, -1), b + Vector2(0, -14), WOOD_LIGHT)
	_line(a + Vector2(0, -14), b + Vector2(0, -1), WOOD_LIGHT)
	_line(left.lerp(front, 0.51), left.lerp(front, 0.51) + Vector2(0, -15), OUTLINE)
	_rect(35, 36, 43, 46, OUTLINE)
	_rect(36, 37, 42, 39, WOOD_LIGHT.lightened(0.12))
	_rect(36, 41, 42, 45, WOOD_LIGHT)
	_rect(36, 43, 42, 43, WOOD)
	_sack_at(31, 47)

func _watchtower() -> void:
	_poly(PackedVector2Array([Vector2(2, 62), Vector2(16, 71), Vector2(31, 62), Vector2(16, 56)]), func(_x: int, _y: int) -> Color: return Color(0, 0, 0, 0.28))
	_post(15, 34, 60)
	# Giằng chéo giữa các chân.
	for side in [[Vector2(4, 62), Vector2(15, 68)], [Vector2(17, 68), Vector2(28, 62)]]:
		for k in [[-4, -20], [-20, -4]]:
			_line(side[0] + Vector2(0, k[0]), side[1] + Vector2(0, k[1]), OUTLINE)
			_line(side[0] + Vector2(0, k[0] - 1), side[1] + Vector2(0, k[1] - 1), WOOD_LIGHT)
	_post(2, 18, 64)
	_post(28, 18, 64)
	# Sàn canh và lan can ván.
	_poly(PackedVector2Array([Vector2(1, 34), Vector2(16, 42), Vector2(31, 34), Vector2(16, 27)]), func(x: int, _y: int) -> Color: return CAVE_DARK if x % 5 else WOOD_DARK)
	_wall(Vector2(1, 38), Vector2(16, 46), 11, "plank", 0.02)
	_wall(Vector2(16, 46), Vector2(31, 38), 11, "plank", 0.18)
	_line(Vector2(1, 27), Vector2(16, 35), OUTLINE)
	_line(Vector2(16, 35), Vector2(31, 27), OUTLINE)
	_line(Vector2(1, 28), Vector2(16, 36), WOOD_LIGHT.lightened(0.2))
	_line(Vector2(16, 36), Vector2(30, 28), WOOD_LIGHT.lightened(0.1))
	_rect(0, 27, 0, 38, OUTLINE)
	_rect(31, 27, 31, 38, OUTLINE)
	_post(15, 22, 70)
	_iso_hip_thatch(Vector2(0, 18), Vector2(16, 26), Vector2(31, 18), Vector2(16, 0))

# Dược viên: bồn gỗ đất nâu, ba luống cây thuốc có hoa trắng, tím, vàng.
func _herb_garden() -> void:
	var left := Vector2(1, 27)
	var front := Vector2(23, 38)
	var right := Vector2(46, 26)
	var back := Vector2(24, 15)
	_poly(PackedVector2Array([left + Vector2(-1, 5), front + Vector2(0, 5), right + Vector2(1, 5), back]), func(_x: int, _y: int) -> Color: return Color(0, 0, 0, 0.28))
	_wall(left + Vector2(0, 4), front + Vector2(0, 5), 7, "plank", 0.0)
	_wall(front + Vector2(0, 5), right + Vector2(0, 4), 7, "plank", 0.16)
	_poly(PackedVector2Array([left, front, right, back]), func(_x: int, _y: int) -> Color: return WOOD_LIGHT.lightened(0.18))
	for edge in [[left, front], [front, right], [right, back], [back, left]]:
		_line(edge[0], edge[1], OUTLINE)
	_poly(PackedVector2Array([left + Vector2(4, 0), front + Vector2(0, -2), right + Vector2(-4, 0), back + Vector2(0, 2)]), func(x: int, y: int) -> Color: return SOIL_DARK if _noise(x, y) < 0.25 else SOIL)
	var petals := [Color8(240, 240, 226), Color8(190, 140, 220), Color8(240, 206, 96)]
	for row in 3:
		for i in 4:
			# Xếp theo hai trục của bồn, hàng sau vẽ trước.
			var at: Vector2 = back.lerp(left, 0.2 + row * 0.3) + (right - back) * (0.14 + i * 0.24)
			var tall := 7 if row == 0 else 5
			_ellipse(at.x, at.y - tall * 0.5, 4.2, tall * 0.5 + 2.2, LEAF_DARK.darkened(0.35))
			_ellipse(at.x, at.y - tall * 0.5, 3.2, tall * 0.5 + 1.2, LEAF_DARK)
			_ellipse(at.x - 0.5, at.y - tall * 0.5 - 1.0, 2.3, tall * 0.35 + 0.8, LEAF)
			_px(int(at.x) - 2, int(at.y) - tall, LEAF_LIGHT)
			_px(int(at.x), int(at.y) - tall + 2, LEAF_LIGHT)
			var petal: Color = petals[row]
			_rect(int(at.x), int(at.y) - tall - 2, int(at.x) + 1, int(at.y) - tall - 1, petal)
			_px(int(at.x) + 2, int(at.y) - tall + 2, petal)

# Bàn chế tạo kèm lò: lò và đe đứng sau, bàn thô sơ phía trước.
func _workbench_forge() -> void:
	_poly(PackedVector2Array([Vector2(0, 28), Vector2(12, 32), Vector2(47, 32), Vector2(44, 25)]), func(_x: int, _y: int) -> Color: return Color(0, 0, 0, 0.28))
	# Ống khói và lò đá xếp.
	_rect(9, 0, 16, 10, STONE_OUT)
	_speckle(10, 1, 15, 10, STONE, STONE_DARK, STONE_LIGHT)
	_rect(10, 1, 15, 1, CAVE_DARK)
	_rect(10, 5, 15, 5, STONE_DARK)
	_ellipse(12, 19, 12, 12, STONE_OUT)
	_rect(0, 19, 23, 30, STONE_OUT)
	for y in range(8, 30):
		for x in range(1, 23):
			var dx := (x + 0.5 - 12.0) / 11.0
			var dy := (y + 0.5 - 19.0) / 11.0
			if y < 19 and dx * dx + dy * dy > 1.0:
				continue
			var row := y / 4
			var seam := y % 4 == 0 or (x + row * 4) % 8 == 0
			var tone := STONE.darkened(0.14) if seam else (STONE_LIGHT if x < 6 else STONE)
			_px(x, y, tone.darkened(0.16) if x > 17 else tone)
	# Miệng lò: than hồng, lửa.
	_ellipse(11.5, 23, 6.5, 6.5, OUTLINE)
	_rect(5, 23, 17, 30, OUTLINE)
	_ellipse(11.5, 23, 5.2, 5.2, Color8(92, 34, 22))
	_rect(7, 23, 16, 28, Color8(92, 34, 22))
	for flame in [[8, 24], [10, 21], [12, 22], [14, 25]]:
		_rect(flame[0], flame[1], flame[0] + 1, 28, Color8(206, 96, 38))
		_rect(flame[0], flame[1] + 3, flame[0] + 1, 28, Color8(240, 176, 76))
	_rect(6, 28, 17, 29, Color8(150, 58, 30))
	for x in [7, 10, 13, 16]:
		_px(x, 28, Color8(250, 206, 110))
	# Bàn ngắn cạnh lò, trên bàn chỉ có cái đe.
	for x in [28, 42]:
		_rect(x - 1, 25, x + 2, 31, OUTLINE)
		_rect(x, 25, x + 1, 30, WOOD)
		_rect(x, 25, x, 30, WOOD_LIGHT)
	_rect(25, 19, 46, 26, OUTLINE)
	_rect(26, 20, 45, 22, SACK)
	_rect(26, 23, 45, 25, WOOD)
	_rect(26, 25, 45, 25, WOOD_DARK)
	_rect(32, 15, 40, 20, OUTLINE)
	_rect(33, 15, 39, 19, IRON)
	_rect(28, 10, 43, 15, OUTLINE)
	_rect(29, 11, 42, 12, STONE_HI)
	_rect(31, 13, 42, 14, IRON_LIGHT)

# Bàn thô sơ: thân cây xẻ đôi gác trên chân chéo, trên bàn có rìu đá, cuộn dây, hũ đất; cạnh bàn có khúc gỗ, đá mài.
func _workbench() -> void:
	_poly(PackedVector2Array([Vector2(0, 19), Vector2(12, 23), Vector2(37, 21), Vector2(33, 14)]), func(_x: int, _y: int) -> Color: return Color(0, 0, 0, 0.28))
	var ox := 0
	var oy := 2
	var o := Vector2(ox, oy)
	# Chân chéo.
	for x in [7, 26]:
		for k in [[0, 6], [6, 0]]:
			for w in [-1, 2]:
				_line(o + Vector2(x + k[0] + w, 11), o + Vector2(x + k[1] + w, 20), OUTLINE)
			_line(o + Vector2(x + k[0], 11), o + Vector2(x + k[1], 20), WOOD)
			_line(o + Vector2(x + k[0] + 1, 11), o + Vector2(x + k[1] + 1, 20), WOOD_LIGHT)
	# Mặt bàn: nửa thân cây, mặt xẻ sáng, vỏ sẫm bên dưới, đầu cây có vân.
	_rect(ox + 2, oy + 5, ox + 36, oy + 13, OUTLINE)
	for x in range(ox + 3, ox + 36):
		for y in range(oy + 6, oy + 10):
			_px(x, y, SACK_DARK if (y - oy == 8 and _noise(x / 4, y) > 0.35) or _noise(x, y) < 0.1 else SACK)
		for y in range(oy + 10, oy + 13):
			_px(x, y, WOOD_DARK if _noise(x / 2, y) < 0.35 else WOOD)
	_ellipse(ox + 3.5, oy + 9, 3.2, 4.2, OUTLINE)
	_ellipse(ox + 3.5, oy + 9, 2.2, 3.2, SACK)
	_ellipse(ox + 3.5, oy + 9, 1.0, 1.6, WOOD_LIGHT)
	# Rìu đá buộc dây.
	_line(o + Vector2(9, 8), o + Vector2(16, 3), OUTLINE)
	_line(o + Vector2(9, 7), o + Vector2(16, 2), WOOD_LIGHT)
	_rect(ox + 13, oy, ox + 18, oy + 5, OUTLINE)
	_rect(ox + 14, oy + 1, ox + 17, oy + 4, STONE_LIGHT)
	_rect(ox + 17, oy + 1, ox + 17, oy + 4, STONE_HI)
	_rect(ox + 15, oy + 1, ox + 15, oy + 4, SACK_DARK)
	# Cuộn dây thừng.
	_ellipse(ox + 23, oy + 5, 4.2, 3.2, OUTLINE)
	_ellipse(ox + 23, oy + 5, 3.2, 2.2, THATCH_LIGHT)
	_ellipse(ox + 23, oy + 5, 1.4, 0.9, THATCH_DARK)
	# Hũ đất nung bịt vải.
	_ellipse(ox + 31.5, oy + 4.5, 4.4, 4.4, OUTLINE)
	_ellipse(ox + 31.5, oy + 4.5, 3.4, 3.4, CLAY)
	_ellipse(ox + 33, oy + 5, 1.6, 2.6, CLAY_DARK)
	_rect(ox + 29, oy + 3, ox + 29, oy + 5, CLAY.lightened(0.3))
	_rect(ox + 28, oy - 2, ox + 34, oy + 1, OUTLINE)
	_rect(ox + 29, oy - 1, ox + 33, oy, SACK)
	# Khúc gỗ dưới gầm và đá mài.
	_rect(ox + 13, oy + 16, ox + 24, oy + 20, OUTLINE)
	_rect(ox + 14, oy + 17, ox + 23, oy + 17, WOOD_LIGHT)
	_rect(ox + 14, oy + 18, ox + 23, oy + 19, WOOD)
	_ellipse(ox + 14, oy + 18.5, 2.0, 2.4, OUTLINE)
	_ellipse(ox + 14, oy + 18.5, 1.2, 1.6, SACK)
	_rock(ox + 34, oy + 19, 2)

# Tô đa giác lồi; painter(x, y) trả màu từng điểm.
func _poly(points: PackedVector2Array, painter: Callable) -> void:
	for y in H:
		for x in W:
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), points):
				_px(x, y, painter.call(x, y))

func _line(a: Vector2, b: Vector2, c: Color) -> void:
	var steps := int(maxf(absf(b.x - a.x), absf(b.y - a.y)))
	for i in steps + 1:
		var p := a.lerp(b, float(i) / maxf(steps, 1))
		_px(int(p.x), int(p.y), c)

# Mái tranh một dốc, thấp dần về phía trái: a trái, b trước, c phải, d sau.
func _iso_thatch(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> void:
	_poly(PackedVector2Array([a + Vector2(0, 3), b + Vector2(0, 3), c + Vector2(0, 3), c, b, a]), func(_x: int, _y: int) -> Color: return OUTLINE)
	_poly(PackedVector2Array([a, b, c, d]), _thatch_tone)
	for edge in [[a, b], [b, c - Vector2(1, 0)], [c - Vector2(1, 0), d], [d, a]]:
		_line(edge[0], edge[1], OUTLINE)
	_thatch_fringe(a, b)

func _thatch_tone(x: int, y: int) -> Color:
	var n := _noise(x, y * 3)
	if n < 0.2 or fmod(float(x) * 0.6 + float(y) * 0.8, 6.0) < 1.0:
		return THATCH_DARK
	return THATCH_LIGHT if n > 0.8 else THATCH

func _thatch_fringe(a: Vector2, b: Vector2) -> void:
	for x in range(int(a.x) + 1, int(b.x)):
		var y := int(a.y + (x - a.x) * (b.y - a.y) / (b.x - a.x)) + 1
		_px(x, y, THATCH_DARK if x % 3 else OUTLINE)
		_px(x, y + 1, THATCH_DARK if x % 2 else OUTLINE)

# Mái tranh chóp nhìn chéo: thấy mặt trái (tối) và mặt phải (sáng), chụm ở đỉnh top.
func _iso_hip_thatch(a: Vector2, b: Vector2, c: Vector2, top: Vector2) -> void:
	_poly(PackedVector2Array([a, b, top]), func(x: int, y: int) -> Color: return _thatch_tone(x, y).darkened(0.16))
	_poly(PackedVector2Array([b, c, top]), _thatch_tone)
	for edge in [[a, b], [b, c], [c, top], [top, a]]:
		_line(edge[0], edge[1], OUTLINE)
	_line(top + Vector2(0, 1), b, THATCH_DARK.darkened(0.25))
	_thatch_fringe(a, b)
	_thatch_fringe(b, c)

func _log_end(x: int, y: int) -> void:
	_ellipse(x, y, 3.4, 3.4, OUTLINE)
	_ellipse(x, y, 2.5, 2.5, SACK)
	_ellipse(x, y, 1.2, 1.2, WOOD_LIGHT)

# Lán mái tranh trống hai mặt, bên trong xếp đầy gỗ tròn; trước lán có gốc cây cắm rìu.
func _lumber_camp() -> void:
	var front := Vector2(24, 50)
	var left := Vector2(4, 40)
	var right := Vector2(47, 38)
	_poly(PackedVector2Array([left + Vector2(-2, 1), front + Vector2(0, 3), right + Vector2(3, 1), Vector2(27, 27)]), func(_x: int, _y: int) -> Color: return Color(0, 0, 0, 0.28))
	# Khoảng tối trong lán, rồi thân gỗ nằm dọc theo mặt phải.
	_poly(PackedVector2Array([left, front, right, right + Vector2(0, -24), left + Vector2(0, -16)]), func(_x: int, _y: int) -> Color: return CAVE_DARK)
	for row in 3:
		for k in 6:
			var a := front + Vector2(1, -2 - row * 6 - k)
			var c := OUTLINE if k == 5 else (WOOD_LIGHT if k == 4 else (WOOD if k > 1 else WOOD_DARK))
			for x in range(int(a.x), int(right.x)):
				var y := int(a.y - (x - a.x) * 12.0 / 23.0)
				_px(x, y, c.darkened(0.18) if _noise(x, y) < 0.2 and k < 5 else c)
	# Đầu gỗ tròn ở mặt trái.
	for row in 3:
		for i in 3:
			_log_end(21 - i * 5 - (2 if row % 2 == 1 else 0), 46 - row * 6 - int(i * 2.5) - (1 if row % 2 == 1 else 0))
	_post(int(left.x), 22, 41)
	_post(int(front.x), 32, 51)
	_post(int(right.x) - 1, 14, 39)
	_iso_thatch(Vector2(0, 22), Vector2(24, 35), Vector2(52, 14), Vector2(28, 1))
	# Gốc cây và rìu.
	_ellipse(41, 49, 6, 4, OUTLINE)
	_ellipse(41, 48.5, 5, 3, WOOD_DARK)
	_ellipse(41, 47, 5, 2.6, OUTLINE)
	_ellipse(41, 46.8, 4, 1.8, SACK)
	_line(Vector2(42, 45), Vector2(48, 38), OUTLINE)
	_line(Vector2(43, 45), Vector2(49, 38), WOOD_LIGHT)
	_rect(39, 42, 43, 46, OUTLINE)
	_rect(40, 43, 42, 45, IRON_LIGHT)
	_px(40, 45, STONE_HI)

# Chép hang đá mine_stone.png vào hình, lệch xuống dy điểm; bỏ chữ trên biển gỗ.
func _cave(dy: int, tint: Color) -> void:
	var base := Image.load_from_file(ProjectSettings.globalize_path("res://assets/art_ai/mine_stone.png"))
	for y in base.get_height():
		for x in base.get_width():
			var c := base.get_pixel(x, y)
			if c.a > 0.5:
				_px(x, y + dy, Color(c.r * tint.r, c.g * tint.g, c.b * tint.b))
	_rect(20, 17 + dy, 30, 23 + dy, OUTLINE)
	_speckle(21, 18 + dy, 29, 22 + dy, WOOD, WOOD_DARK, WOOD_LIGHT)

func _nugget(x: int, y: int, dark: Color, mid: Color, light: Color) -> void:
	_rect(x - 1, y - 1, x + 2, y + 2, dark)
	_rect(x, y - 1, x + 1, y + 1, mid)
	_rect(x - 1, y, x + 2, y, mid)
	_px(x, y - 1, light)
	_px(x, y, light)

# Khối đá xẻ nhìn chéo: mặt trên sáng, hai mặt bên.
func _block(x: int, y: int, w: int, h: int) -> void:
	_rect(x, y, x + w, y + h, STONE_OUT)
	_speckle(x + 1, y + 1, x + w - 1, y + 2, STONE_HI, STONE_LIGHT, STONE_HI.lightened(0.15))
	_speckle(x + 1, y + 3, x + w - 1, y + h - 1, STONE_LIGHT, STONE, STONE_HI)

# Mỏ đá: vách đá xẻ bậc (không có cửa hang), cần trục gỗ treo khối đá, đá xẻ xếp phía trước.
func _station_stone() -> void:
	_cave(9, Color(1.08, 1.08, 1.04))
	for step in 3:
		var x0 := 11 + step * 3
		var y0 := 34 - step * 7
		_rect(x0, y0, 37 - step * 2, y0 + 8, STONE_OUT)
		_speckle(x0 + 1, y0 + 1, 36 - step * 2, y0 + 2, STONE_HI, STONE_LIGHT, STONE_HI)
		_speckle(x0 + 1, y0 + 3, 36 - step * 2, y0 + 7, STONE, STONE_DARK, STONE_LIGHT)
		for x in range(x0 + 4, 36 - step * 2, 5):
			_rect(x, y0 + 3, x, y0 + 6, STONE_DARK)
	_rect(24, 41, 37, 46, STONE_OUT)
	_speckle(25, 42, 36, 45, STONE, STONE_DARK, STONE_LIGHT)
	_block(3, 39, 10, 7)
	_block(14, 40, 9, 7)
	_block(7, 33, 9, 7)
	# Cần trục.
	_post(38, 6, 46)
	_line(Vector2(39, 7), Vector2(20, 1), OUTLINE)
	_line(Vector2(39, 8), Vector2(20, 2), WOOD_LIGHT)
	_line(Vector2(39, 9), Vector2(20, 3), WOOD)
	_line(Vector2(39, 10), Vector2(20, 4), OUTLINE)
	_line(Vector2(38, 18), Vector2(29, 6), OUTLINE)
	_rect(21, 4, 21, 12, SACK)
	_block(17, 12, 9, 7)

# Mỏ sắt: đá sẫm có vân gỉ đỏ, xe goòng chở quặng trên đường ray.
func _station_iron() -> void:
	_cave(0, Color(0.74, 0.72, 0.78))
	for v in [[Vector2(10, 14), Vector2(17, 8)], [Vector2(24, 3), Vector2(30, 8)], [Vector2(36, 12), Vector2(41, 22)], [Vector2(5, 27), Vector2(10, 22)]]:
		# Vân gãy khúc, chỗ dày chỗ mỏng.
		for i in 10:
			var p: Vector2 = v[0].lerp(v[1], i / 9.0) + Vector2(0, int(_noise(i, int(v[0].x)) * 3.0) - 1)
			_px(int(p.x), int(p.y) + 1, RUST_DARK)
			_px(int(p.x) + 1, int(p.y), RUST)
			_px(int(p.x), int(p.y), RUST_LIGHT if _noise(i, 5) > 0.45 else RUST)
	_line(Vector2(17, 37), Vector2(22, 28), IRON_LIGHT)
	_line(Vector2(32, 37), Vector2(28, 28), IRON_LIGHT)
	_rect(15, 38, 34, 38, IRON_LIGHT)
	_rect(15, 39, 34, 39, OUTLINE)
	for p in [Vector2i(20, 25), Vector2i(24, 24), Vector2i(28, 25), Vector2i(22, 26), Vector2i(26, 26)]:
		_nugget(p.x, p.y, RUST_DARK, RUST, RUST_LIGHT)
	_rect(16, 27, 33, 35, OUTLINE)
	_speckle(17, 28, 32, 34, IRON, OUTLINE, IRON_LIGHT)
	_rect(17, 28, 32, 28, IRON_LIGHT)
	_rect(17, 31, 32, 31, IRON_LIGHT.darkened(0.2))
	for x in [20, 29]:
		_ellipse(x + 0.5, 37, 2.6, 2.6, OUTLINE)
		_ellipse(x + 0.5, 37, 1.3, 1.3, IRON_LIGHT)

# Mỏ vàng: vách lấm quặng vàng, đèn treo cửa hang, đống quặng vàng bên cửa.
func _station_gold() -> void:
	_cave(0, Color(1.04, 0.98, 0.9))
	for p in [Vector2i(12, 12), Vector2i(15, 10), Vector2i(13, 15), Vector2i(29, 6), Vector2i(32, 8), Vector2i(39, 18), Vector2i(41, 21), Vector2i(8, 22)]:
		_nugget(p.x, p.y, GOLD_DARK, GOLD, GOLD_LIGHT)
	_nugget(25, 20, GOLD_DARK, GOLD, GOLD_LIGHT)
	_ellipse(9, 36, 9, 4.5, OUTLINE)
	_ellipse(9, 33, 6, 4.5, OUTLINE)
	_ellipse(9, 36, 8, 3.5, GOLD_DARK)
	_ellipse(9, 33, 5, 3.5, GOLD_DARK)
	for p in [Vector2i(4, 36), Vector2i(8, 37), Vector2i(13, 36), Vector2i(6, 33), Vector2i(10, 33), Vector2i(8, 30)]:
		_nugget(p.x, p.y, GOLD_DARK, GOLD, GOLD_LIGHT)
	_rect(35, 25, 35, 27, OUTLINE)
	_rect(33, 27, 37, 32, OUTLINE)
	_rect(34, 28, 36, 31, GOLD_LIGHT)
	_px(35, 30, Color8(255, 240, 180))
