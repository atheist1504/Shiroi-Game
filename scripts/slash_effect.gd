extends Node2D

# (2026-12-21) Vệt chém kiếm có chuyển động: đầu vệt quét từ một mép cung sang mép kia (dày, sáng),
# đuôi mảnh dần và đuổi theo sau; mỗi nhát đổi chiều quét; tia sáng nhỏ bắn ra ở đầu vệt.
# Cỡ theo nhân vật đã thu nhỏ còn 70% (bán kính 34 = tầm đánh).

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
	var tail := -half + 2.0 * half * _ease_out(p * 1.6 - 0.45)
	if head - tail < 0.01:
		return
	var fade := 1.0 - clampf((p - 0.55) / 0.45, 0.0, 1.0)

	# (2026-12-21) Vệt cong mảnh như trăng lưỡi liềm: dày nhất ở giữa, thuôn đều về hai đầu
	# (trước dày dần về đầu, có chấm lóe ở mũi nên trông như lưỡi hái).
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in SEGMENTS + 1:
		var t := float(i) / SEGMENTS
		var a := lerpf(tail, head, t)
		var thick := arc_radius * 0.26 * sin(t * PI)
		var dir := Vector2.from_angle(a)
		outer.append(dir * arc_radius)
		inner.append(dir * (arc_radius - thick))
	# Tô từng ô nhỏ (hai tam giác) để dải cong hẹp không bị chia tam giác sai.
	var fill := Color(0.5, 0.85, 1.0, 0.5 * fade)
	for i in SEGMENTS:
		var colors := PackedColorArray([fill, fill, fill])
		draw_primitive(PackedVector2Array([outer[i], outer[i + 1], inner[i + 1]]), colors, PackedVector2Array())
		draw_primitive(PackedVector2Array([outer[i], inner[i + 1], inner[i]]), colors, PackedVector2Array())
	draw_polyline(outer, Color(0.92, 0.98, 1.0, 0.95 * fade), 1.2)
	# Vệt mờ đuổi sau, thấp hơn một chút.
	var ghost := PackedVector2Array()
	var ghost_tail := -half + 2.0 * half * _ease_out(p * 1.6 - 0.7)
	for i in SEGMENTS + 1:
		var t := float(i) / SEGMENTS
		ghost.append(Vector2.from_angle(lerpf(ghost_tail, tail + (head - tail) * 0.6, t)) * arc_radius * 0.82)
	draw_polyline(ghost, Color(0.6, 0.88, 1.0, 0.35 * fade), 1.0)
