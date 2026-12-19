extends Node2D

# (2026-12-19) Cột đá dịch chuyển nhanh ngoài thế giới. Vẽ bằng code: chân đá xám, viên đá thoi
# trên đỉnh tắt khi chưa tìm thấy, sáng xanh khi đã tìm thấy. Minimap tạo và bật/tắt.
var found: bool = false:
	set(value):
		found = value
		queue_redraw()
var _pulse: float = 0.0

func _process(delta: float) -> void:
	if found:
		_pulse = fmod(_pulse + delta * 2.0, TAU)
		queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-6, -4, 12, 6), Color(0.32, 0.31, 0.33))
	draw_rect(Rect2(-4, -14, 8, 11), Color(0.45, 0.44, 0.47))
	draw_rect(Rect2(-4, -14, 8, 2), Color(0.58, 0.57, 0.6))
	var glow := Color(0.4, 1.0, 0.9) if found else Color(0.35, 0.4, 0.45)
	if found:
		glow.a = 0.75 + 0.25 * sin(_pulse)
		draw_circle(Vector2(0, -20), 7.0, Color(0.4, 1.0, 0.9, 0.15))
	var tip := PackedVector2Array([Vector2(0, -26), Vector2(4, -20), Vector2(0, -15), Vector2(-4, -20)])
	draw_colored_polygon(tip, glow)
