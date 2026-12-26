extends Node2D

# (2026-12-27, chủ dự án) Lãnh địa của Thánh Ca (chiêu R của Lạc Nhi): mở rộng từ chỗ đứng ra radius, nằm lại duration giây,
# đổi người vẫn còn. Quái ở trong (cả con bước vào sau) nhận thêm sát thương và đánh yếu đi.
const OPEN_TIME := 0.6
const PULSE_TIME := 0.25
const HOLD_TIME := 0.6 # hiệu ứng còn lại bao lâu sau khi quái ra khỏi vòng

var radius: float = 140.0
var duration: float = 10.0
var vulnerable: float = 0.15
var weaken: float = 0.15
var color: Color = Color(1.0, 0.88, 0.5)

var _t: float = 0.0
var _tick: float = 0.0

func _ready() -> void:
	for other in get_tree().get_nodes_in_group("light_domains"):
		other.queue_free()
	add_to_group("light_domains")

func _process(delta: float) -> void:
	_t += delta
	_tick += delta
	if _tick >= PULSE_TIME:
		_tick = 0.0
		pulse()
	if _t >= duration:
		queue_free()
	queue_redraw()

func pulse() -> void:
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Node2D
		if not enemy or enemy.get("is_dead") == true or global_position.distance_to(enemy.global_position) > radius:
			continue
		var status := enemy.get_node_or_null("StatusEffectComponent") as StatusEffectComponent
		if status:
			status.apply_holy(vulnerable, weaken, HOLD_TIME)

func _diamond(at: Vector2, size: float, c: Color) -> void:
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -size), at + Vector2(size * 0.6, 0), at + Vector2(0, size), at + Vector2(-size * 0.6, 0)]), c)

func _draw() -> void:
	var open := 1.0 - pow(1.0 - clampf(_t / OPEN_TIME, 0.0, 1.0), 3.0)
	var fade := clampf((duration - _t) / 0.8, 0.0, 1.0)
	var r := maxf(radius * open, 1.0)
	var pale := color.lightened(0.55)
	draw_circle(Vector2.ZERO, r, Color(color, 0.13 * fade))
	draw_circle(Vector2.ZERO, r * 0.55, Color(color, 0.07 * fade))
	draw_arc(Vector2.ZERO, r, 0, TAU, 72, Color(color, 0.95 * fade), 2.5)
	draw_arc(Vector2.ZERO, r * 0.93, 0, TAU, 72, Color(pale, 0.5 * fade), 1.0)
	draw_arc(Vector2.ZERO, r * 0.55, 0, TAU, 56, Color(pale, 0.4 * fade), 1.0)
	# Hai hình vuông lồng nhau quay chậm thành sao tám cánh, thoi sáng ở các đỉnh.
	for turn in 2:
		var points := PackedVector2Array()
		for i in 5:
			points.append(Vector2.from_angle(TAU * i / 4.0 + turn * PI / 4.0 + _t * 0.15) * r * 0.93)
		draw_polyline(points, Color(pale, 0.28 * fade), 1.0)
		for i in 4:
			_diamond(points[i], 5.0, Color(pale, 0.9 * fade))
	# Cột sáng mỏng ở mép, sáng tối luân phiên.
	for i in 12:
		var base := Vector2.from_angle(TAU * i / 12.0) * r
		var glow := (0.22 + 0.16 * sin(_t * 2.6 + i * 1.7)) * fade
		var solid := Color(pale, glow)
		var clear := Color(pale, 0.0)
		draw_polygon(PackedVector2Array([base + Vector2(-3, 0), base + Vector2(3, 0), base + Vector2(2, -34), base + Vector2(-2, -34)]), PackedColorArray([solid, solid, clear, clear]))
	# Đốm sáng bay lên khắp lãnh địa.
	for i in 30:
		var at := Vector2.from_angle(i * 2.4) * r * sqrt((i + 0.5) / 30.0)
		var up := fposmod(_t * 16.0 + i * 7.3, 28.0)
		draw_rect(Rect2(at - Vector2(1, up + 1), Vector2(2, 2)), Color(pale, fade * (1.0 - up / 28.0)))
	# Vòng sáng quét ra lúc mở.
	if _t < OPEN_TIME * 1.5:
		draw_arc(Vector2.ZERO, r, 0, TAU, 72, Color(1, 1, 0.92, 1.0 - _t / (OPEN_TIME * 1.5)), 5.0)
