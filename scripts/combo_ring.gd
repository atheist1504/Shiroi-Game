extends Node2D

# Vòng xung kích ngắn: phối hợp nguyên tố, búa đập, cầu phép nổ.
# (2026-12-21) Vẽ có chuyển động: lóe sáng ở tâm, sóng lan ra chậm dần (ease-out) mỏng dần,
# vòng thứ hai trễ nhịp, bụi sáng văng ra theo tia.

const LIFE := 0.4

var radius: float = 67.0
var color: Color = Color.WHITE

var _t: float = 0.0

func _ready() -> void:
	z_index = 10

func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	queue_redraw()

static func _ease_out(x: float) -> float:
	var c := clampf(x, 0.0, 1.0)
	return 1.0 - (1.0 - c) * (1.0 - c) * (1.0 - c)

func _hash(i: int) -> float:
	return fposmod(sin(float(i) * 12.9898) * 43758.5453, 1.0)

func _draw() -> void:
	var k := _t / LIFE
	var fade := 1.0 - k
	var r := radius * _ease_out(k * 1.3)
	# Nền nhạt và lóe sáng ở tâm (tắt nhanh).
	draw_circle(Vector2.ZERO, r, Color(color.r, color.g, color.b, 0.16 * fade))
	var flash := clampf(1.0 - k * 4.0, 0.0, 1.0)
	if flash > 0.0:
		draw_circle(Vector2.ZERO, radius * 0.35 * (0.6 + 0.4 * k * 4.0), Color(1, 1, 1, 0.7 * flash))
	# Sóng chính: dày lúc đầu, mảnh dần.
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(color.lightened(0.35), fade), 1.0 + 3.0 * fade)
	# Sóng phụ trễ nhịp.
	var r2 := radius * _ease_out(k * 1.3 - 0.25) * 0.85
	if r2 > 1.0:
		draw_arc(Vector2.ZERO, r2, 0.0, TAU, 32, Color(color.r, color.g, color.b, 0.6 * fade), 1.0)
	# Bụi sáng văng ra.
	for i in 10:
		var dir := Vector2.RIGHT.rotated(i * TAU / 10.0 + _hash(i) * 0.5)
		var d := radius * (0.3 + 0.85 * _ease_out(k * 1.1)) * (0.8 + 0.3 * _hash(i + 20))
		draw_rect(Rect2(dir * d - Vector2(1, 1), Vector2(2, 2)), Color(color.lightened(0.5), fade))
