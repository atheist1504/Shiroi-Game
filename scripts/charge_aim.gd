extends Node2D

# (2026-12-01) Hình ngắm khi gồng Búa Nghiêm Túc: dải thẳng về phía chuột, phần sáng dài dần theo mức gồng,
# gồng đủ thì viền nhấp nháy. Gắn làm con của Player; SkillComponent xóa khi thả hoặc hủy gồng.

var skill: Node = null
var color: Color = Color(0.8, 0.62, 0.32)

var _t: float = 0.0

func _ready() -> void:
	z_index = 4

func _process(delta: float) -> void:
	_t += delta
	if not is_instance_valid(skill) or not bool(skill.get("is_charging")):
		queue_free()
		return
	var parent := get_parent() as Node2D
	var aim := parent.get_global_mouse_position() - parent.global_position
	rotation = aim.angle() if aim != Vector2.ZERO else 0.0
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(skill):
		return
	var spec: Dictionary = skill.get("r_spec")
	var length := float(spec.get("length", 220.0))
	var half := float(spec.get("width", 40.0)) / 2.0
	var ratio := clampf(float(skill.get("charge_elapsed")) / float(spec.get("charge_time", 3.0)), 0.0, 1.0)
	var full := ratio >= 1.0
	var edge := Color(1, 1, 1, 0.5 + 0.5 * absf(sin(_t * 12.0))) if full else Color(color.r, color.g, color.b, 0.8)
	# (2026-12-22) Vùng trúng = dải thẳng nối liền vòng quanh người ("circle_radius") thành một hình, không chồng
	# lên nhau. Vòng sáng ngay từ đầu, phần sáng trên dải dài dần theo mức gồng (khớp vạch chia 1s/2s).
	var circle_radius := float(spec.get("circle_radius", 0.0))
	var shape := _rect_poly(0.0, length, half)
	if circle_radius > 0.0:
		var circle := PackedVector2Array()
		# 128 điểm để viền tròn trơn, không thấy cạnh (48 điểm trông góc cạnh khi phóng to).
		for i in 128:
			circle.append(Vector2.from_angle(TAU * i / 128.0) * circle_radius)
		var merged := Geometry2D.merge_polygons(circle, shape)
		if merged.size() == 1:
			shape = merged[0]
	draw_colored_polygon(shape, Color(color.r, color.g, color.b, 0.12))
	var lit := Geometry2D.intersect_polygons(shape, _rect_poly(-circle_radius - 1.0, maxf(length * ratio, circle_radius), circle_radius + half))
	for part in lit:
		draw_colored_polygon(part, Color(1.0, 0.85 - 0.45 * ratio, 0.3, 0.25 + 0.2 * ratio))
	var outline := shape.duplicate()
	outline.append(shape[0])
	draw_polyline(outline, edge, 1.5)
	# Viền tròn vẽ đủ vòng (cả đoạn nằm trong dải) cho vòng quanh người không bị đứt nét; phần tô vẫn không chồng.
	if circle_radius > 0.0:
		draw_arc(Vector2.ZERO, circle_radius, 0.0, TAU, 128, edge, 1.5)
	# Vạch chia 1s / 2s / 3s.
	for i in range(1, 3):
		draw_line(Vector2(length * i / 3.0, -half), Vector2(length * i / 3.0, half), Color(1, 1, 1, 0.3), 1.0)
	# (2026-12-21) Búa giơ cao trên đầu (nhân vật hệ đất), rung mạnh dần theo mức gồng; không xoay theo hướng ngắm.
	if bool(spec.get("hammer_fx", false)):
		var side := -1.0 if cos(rotation) < 0.0 else 1.0
		var shake := Vector2(sin(_t * 47.0), cos(_t * 53.0)) * 0.9 * ratio
		var hand := Vector2(-side * 3.0, -6.0) + shake
		var tilt := deg_to_rad(-100.0) + side * deg_to_rad(-15.0) * (1.0 - ratio)
		var dir := Vector2.from_angle(tilt)
		dir.x *= side
		draw_set_transform(Vector2.ZERO, -rotation, Vector2.ONE)
		var head := hand + dir * 14.0
		var metal := color.lerp(Color(0.6, 0.6, 0.65), 0.5)
		draw_line(hand, head, Color8(28, 18, 20), 3.0)
		draw_line(hand, head, Color8(92, 60, 36), 2.0)
		var across := dir.orthogonal()
		var pts := PackedVector2Array([head - across * 6.0 - dir * 4.0, head + across * 6.0 - dir * 4.0, head + across * 6.0 + dir * 4.0, head - across * 6.0 + dir * 4.0])
		draw_colored_polygon(pts, metal.darkened(0.15))
		pts.append(pts[0])
		draw_polyline(pts, Color8(28, 18, 20), 1.0)
		if full:
			draw_circle(head, 9.0, Color(1, 0.95, 0.7, 0.25 + 0.2 * absf(sin(_t * 12.0))))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _rect_poly(x0: float, x1: float, half: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0, -half), Vector2(x1, -half), Vector2(x1, half), Vector2(x0, half)])
