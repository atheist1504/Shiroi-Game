extends Node2D

# (2026-12-21) Vệt chém kiếm có chuyển động: đầu vệt quét từ một mép cung sang mép kia; mỗi nhát đổi chiều.
# (2026-12-22) Vệt dày đều, quét xong để lại trọn cung rồi mờ đi.
# Cỡ theo nhân vật đã thu nhỏ còn 70% (bán kính 34 = tầm đánh).
# (2026-12-22) Chủ dự án chọn lại bản quét cung này (thay bản vòng cung mảnh), bỏ chấm lóe và 3 tia ở mũi
# (làm đầu vệt giống móc lưỡi hái). Dải tô từng ô hai tam giác để cung hẹp không bị chia tam giác sai.

@export var arc_radius: float = 34.0
@export var arc_angle_deg: float = 110.0
@export var duration: float = 0.2

var timer: float = 0.0
var active: bool = false
var _flip: bool = false

const SEGMENTS := 18

func _ready() -> void:
	visible = false
	z_index = 4

func play(target_angle: float) -> void:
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
	# (2026-12-22, chủ dự án chọn A) Đuôi đứng yên ở mép bắt đầu: quét xong thấy trọn cung rồi mới mờ.
	var tail := -half
	if head - tail < 0.01:
		return
	var fade := 1.0 - clampf((p - 0.6) / 0.4, 0.0, 1.0)

	# Dải cung dày đều suốt chiều dài (trước dày dần về đầu, giống lưỡi hái); mép ngoài trắng, trong xanh nhạt.
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in SEGMENTS + 1:
		var t := float(i) / SEGMENTS
		var a := lerpf(tail, head, t)
		var thick := arc_radius * 0.28
		var dir := Vector2.from_angle(a)
		outer.append(dir * arc_radius)
		inner.append(dir * (arc_radius - thick))
	var fill := Color(0.45, 0.82, 1.0, 0.45 * fade)
	var colors := PackedColorArray([fill, fill, fill])
	for i in SEGMENTS:
		draw_primitive(PackedVector2Array([outer[i], outer[i + 1], inner[i + 1]]), colors, PackedVector2Array())
		draw_primitive(PackedVector2Array([outer[i], inner[i + 1], inner[i]]), colors, PackedVector2Array())
	# Lõi sáng sát mép ngoài.
	var core := PackedVector2Array()
	for i in SEGMENTS + 1:
		var t := float(i) / SEGMENTS
		var a := lerpf(tail, head, t)
		core.append(Vector2.from_angle(a) * (arc_radius - arc_radius * 0.07))
	draw_polyline(core, Color(0.85, 0.97, 1.0, 0.9 * fade), 2.0)
	draw_polyline(outer, Color(1, 1, 1, fade), 1.0)

