extends Node2D

# (2026-12-01) Hình Khiên Đá: lục giác đá bao quanh người dùng, gắn làm con của Player.
# Tan khi SkillComponent hết khiên (hết giờ hoặc đổi người).

var skill: Node = null
var color: Color = Color(0.8, 0.62, 0.32)

var _t: float = 0.0

func _ready() -> void:
	z_index = 2

func _process(delta: float) -> void:
	_t += delta
	if not is_instance_valid(skill) or float(skill.get("shield_timer")) <= 0.0:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var remaining := float(skill.get("shield_timer")) if is_instance_valid(skill) else 0.0
	# Còn dưới 1 giây thì nhấp nháy báo sắp hết.
	var alpha := 1.0 if remaining > 1.0 else 0.4 + 0.6 * absf(sin(_t * 14.0))
	var pop := 1.0 + 0.35 * maxf(0.0, 1.0 - _t / 0.18) # bật ra lúc dựng khiên
	var r := (14.0 + 1.0 * sin(_t * 4.0)) * pop
	var points := PackedVector2Array()
	for i in 6:
		points.append(Vector2.RIGHT.rotated(i * TAU / 6.0 + PI / 6.0) * r + Vector2(0, -6))
	draw_colored_polygon(points, Color(color.r, color.g, color.b, 0.18 * alpha))
	points.append(points[0])
	draw_polyline(points, Color(color.lightened(0.3), 0.9 * alpha), 2.0)
	for i in 6:
		draw_circle(points[i], 2.0, Color(0.6, 0.5, 0.38, alpha))
