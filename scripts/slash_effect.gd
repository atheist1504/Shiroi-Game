extends Node2D

# (2026-12-21) Vệt chém kiếm có chuyển động: vệt cung mảnh quét từ một mép sang mép kia, mỗi nhát đổi chiều.
# (2026-12-22) Vệt phủ từ chuôi tới mũi kiếm, đậm dưới nhạt dần lên trên;
# giữ vệt mờ đuổi sau; bỏ hạt sáng
# (lóe ở chỗ chém trúng quái nằm ở player.gd).
# Cỡ theo nhân vật đã thu nhỏ còn 70% (bán kính 34 = tầm đánh).

@export var arc_radius: float = 34.0
@export var arc_angle_deg: float = 110.0
@export var duration: float = 0.2

var timer: float = 0.0
var active: bool = false
var _flip: bool = false
var _ice: bool = false # (2026-12-27) đánh thường của người hệ Băng (Sương Ly): đậm hơn, màu băng

const SEGMENTS := 18
const HILT_RATIO := 0.3 # chuôi kiếm cách người 30% bán kính

func _ready() -> void:
	visible = false
	z_index = 4

func play(target_angle: float, ice: bool = false) -> void:
	_ice = ice
	rotation = target_angle
	_flip = not _flip
	scale = Vector2(1.0, -1.0 if _flip else 1.0)
	timer = duration
	active = true
	visible = true
	modulate.a = 1.0
	queue_redraw()

func _process(delta: float) -> void:
	if not active:
		return
	timer -= delta
	if timer <= 0.0:
		active = false
		visible = false
	else:
		queue_redraw()

static func _ease_out(x: float) -> float:
	var c := clampf(x, 0.0, 1.0)
	return 1.0 - (1.0 - c) * (1.0 - c) * (1.0 - c)

func _draw() -> void:
	if not active:
		return
	var p := 1.0 - timer / duration # 0 → 1
	var half := deg_to_rad(arc_angle_deg / 2.0)
	var head := -half + 2.0 * half * _ease_out(p * 1.6)
	var tail := -half + 2.0 * half * _ease_out(p * 1.6 - 0.45)
	if head - tail < 0.01:
		return
	var fade := 1.0 - clampf((p - 0.55) / 0.45, 0.0, 1.0)

	# (2026-12-22) Vệt phủ cả thân kiếm, từ chuôi (gần người) tới mũi, không chỉ ở đầu kiếm; theo chiều quét
	# đậm ở phía dưới (chỗ nhát chém bắt đầu, chủ dự án gọi là chuôi), nhạt dần lên trên (chỗ kiếm đang tới);
	# đuôi dưới cùng vẫn vụt mờ ngắn để khỏi cắt cụt. Theo chiều lưỡi đậm ở chuôi (sát người), nhạt dần ra
	# mũi. Bỏ hạt sáng và viền trắng mép ngoài.
	var hilt := arc_radius * HILT_RATIO
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var low := Color(0.3, 0.66, 1.0, 1.0) if _ice else Color(0.5, 0.85, 1.0, 0.65)
	var high := Color(0.5, 0.86, 1.0, 0.8) if _ice else Color(0.5, 0.85, 1.0, 0.1)
	var fills := PackedColorArray()
	var tips := PackedColorArray()
	for i in SEGMENTS + 1:
		var t := float(i) / SEGMENTS # 0 = đuôi vệt, 1 = đầu vệt
		var dir := Vector2.from_angle(lerpf(tail, head, t))
		outer.append(dir * arc_radius)
		inner.append(dir * hilt)
		var k := minf(t / 0.12, 1.0) * (1.0 - (0.6 if _ice else 0.9) * t)
		fills.append(Color(low, low.a * k * fade))
		tips.append(Color(high, high.a * k * fade))
	# Tô từng ô nhỏ (hai tam giác) để dải cong không bị chia tam giác sai; màu theo từng đỉnh để nhạt dần.
	_band(inner, outer, fills, tips)
	# Vệt mờ đuổi sau (chủ dự án muốn giữ), nằm ngay trên chuôi kiếm, sát người (trước ở 82% bán kính, gần mũi).
	var ghost := PackedVector2Array()
	var ghost_tail := -half + 2.0 * half * _ease_out(p * 1.6 - 0.7)
	for i in SEGMENTS + 1:
		var t := float(i) / SEGMENTS
		ghost.append(Vector2.from_angle(lerpf(ghost_tail, tail + (head - tail) * 0.6, t)) * arc_radius * (HILT_RATIO + 0.12))
	draw_polyline(ghost, Color(0.88, 0.98, 1.0, 0.8 * fade) if _ice else Color(0.6, 0.88, 1.0, 0.35 * fade), 1.0)

# Dải giữa hai đường cung: low (gần người) màu low_c, high (xa người) màu high_c, theo từng điểm.
func _band(low: PackedVector2Array, high: PackedVector2Array, low_c: PackedColorArray, high_c: PackedColorArray) -> void:
	for i in SEGMENTS:
		draw_primitive(PackedVector2Array([high[i], high[i + 1], low[i + 1]]), PackedColorArray([high_c[i], high_c[i + 1], low_c[i + 1]]), PackedVector2Array())
		draw_primitive(PackedVector2Array([high[i], low[i + 1], low[i]]), PackedColorArray([high_c[i], low_c[i + 1], low_c[i]]), PackedVector2Array())
