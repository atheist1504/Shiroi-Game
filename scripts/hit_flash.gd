extends Node2D

# (2026-12-22) Lóe nhỏ ở chỗ kiếm chém trúng quái (chủ dự án muốn thêm chút hiệu ứng cho đòn chém):
# ngôi sao 4 cánh trắng xanh vụt to rồi co lại, vòng mỏng lan ra, xong tự xóa. Hướng chém làm cánh dọc
# theo đường chém dài hơn.

const LIFE: float = 0.18

var color: Color = Color(0.75, 0.95, 1.0)
var direction: Vector2 = Vector2.RIGHT
var _t: float = 0.0

func _ready() -> void:
	z_index = 5
	rotation = direction.angle()

func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var k := clampf(_t / LIFE, 0.0, 1.0)
	var pop := sin(minf(k * 2.0, 1.0) * PI * 0.5) * (1.0 - k * 0.7) # vụt to rồi co lại
	var alpha := 1.0 - k
	var long := 9.0 * pop
	var short := 5.0 * pop
	var w := 1.6 * pop + 0.4
	var star := PackedVector2Array([
		Vector2(long, 0), Vector2(w, w), Vector2(0, short), Vector2(-w, w),
		Vector2(-long, 0), Vector2(-w, -w), Vector2(0, -short), Vector2(w, -w),
	])
	draw_colored_polygon(star, Color(color, 0.85 * alpha))
	draw_circle(Vector2.ZERO, 2.0 * pop, Color(1, 1, 1, alpha))
	draw_arc(Vector2.ZERO, 4.0 + 8.0 * k, 0, TAU, 20, Color(color, 0.6 * alpha), 1.0)
