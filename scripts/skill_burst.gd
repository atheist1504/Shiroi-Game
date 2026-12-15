extends Node2D

# (2026-12-01) Hình đòn đánh quanh mình (kiểu slam), Suối Dược, đường Búa Nghiêm Túc; tự tan sau life giây.
# style: "fire" vung búa lửa (Búa Nung), "firewave" sóng lửa rộng (Lò Rèn Bùng Cháy), "water" (Suối Dược),
# "quake" nứt đất (Địa Chấn), "smash" (Búa Nghiêm Túc), "wall" vòng đá trồi lên (Thành Trì).

const LIFE: float = 0.45
# Suối Dược và sóng lửa rộng hiện lâu hơn một chút.
const STYLE_LIFE := {"water": 0.8, "firewave": 0.55, "smash": 0.6}
var life: float = LIFE

var radius: float = 64.0
var color: Color = Color.WHITE
var style: String = "fire"
# Kiểu "smash" (Búa Nghiêm Túc): dải dài length theo hướng +X (node được xoay), radius là nửa bề rộng,
# power 0..1 là mức gồng (dải sáng và nứt nhiều hơn).
var length: float = 220.0
var power: float = 0.0

var _t: float = 0.0

func _ready() -> void:
	z_index = 3
	life = float(STYLE_LIFE.get(style, LIFE))

func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
		return
	queue_redraw()

func _hash(i: int) -> float:
	return fposmod(sin(float(i) * 12.9898) * 43758.5453, 1.0)

func _draw() -> void:
	var k := _t / life # 0 → 1
	var fade := 1.0 - k
	match style:
		"fire":
			var r := radius * (0.3 + 0.7 * k)
			draw_circle(Vector2.ZERO, r, Color(1.0, 0.35, 0.1, 0.18 * fade))
			for i in 16:
				var dir := Vector2.RIGHT.rotated(i * TAU / 16.0)
				var side := dir.orthogonal()
				var h := 10.0 + 6.0 * _hash(i)
				var base := dir * r
				draw_colored_polygon(PackedVector2Array([base - side * 5.0, base + dir * h, base + side * 5.0]), Color(1.0, 0.5, 0.15, 0.9 * fade))
				draw_colored_polygon(PackedVector2Array([base - side * 2.5, base + dir * h * 0.6, base + side * 2.5]), Color(1.0, 0.9, 0.4, fade))
			draw_arc(Vector2.ZERO, r, 0, TAU, 40, Color(1.0, 0.75, 0.3, fade), 2.0)
		"quake":
			draw_circle(Vector2.ZERO, radius, Color(color.r, color.g, color.b, 0.15 * fade))
			for i in 8:
				var angle := i * TAU / 8.0 + _hash(i) * 0.4
				var p := Vector2.ZERO
				var length := radius * minf(1.0, k * 2.0)
				for s in 4:
					var next := Vector2.RIGHT.rotated(angle + (_hash(i * 7 + s) - 0.5) * 0.6) * length * (s + 1) / 4.0
					draw_line(p, next, Color(0.25, 0.17, 0.1, fade), 2.0)
					p = next
			for i in 10:
				var dir := Vector2.RIGHT.rotated(_hash(i + 40) * TAU)
				var chunk := dir * radius * (0.3 + 0.7 * k) - Vector2(0, 14.0 * sin(k * PI))
				draw_rect(Rect2(chunk - Vector2(2.5, 2.5), Vector2(5, 5)), Color(0.6, 0.5, 0.38, fade))
		"firewave":
			# Sóng lửa lan rộng: vòng lửa dày chạy từ tâm ra mép, nền cháy đỏ.
			var r := radius * k
			draw_circle(Vector2.ZERO, r, Color(0.9, 0.25, 0.05, 0.25 * fade))
			for ring in 2:
				var rr := r - ring * 14.0
				if rr <= 0.0:
					continue
				for i in 28:
					var dir := Vector2.RIGHT.rotated(i * TAU / 28.0 + ring * 0.11)
					var h := (12.0 + 8.0 * _hash(i + ring * 30)) * (1.0 - ring * 0.4)
					var side := dir.orthogonal()
					var base := dir * rr
					draw_colored_polygon(PackedVector2Array([base - side * 6.0, base + dir * h, base + side * 6.0]), Color(1.0, 0.42, 0.1, 0.9 * fade))
					draw_colored_polygon(PackedVector2Array([base - side * 3.0, base + dir * h * 0.55, base + side * 3.0]), Color(1.0, 0.9, 0.4, fade))
			draw_circle(Vector2.ZERO, 16.0 * fade, Color(1.0, 0.8, 0.4, 0.8 * fade))
		"water":
			# Suối Dược: suối nước tỏa quanh người dùng, dấu cộng xanh bay lên.
			draw_circle(Vector2.ZERO, radius * (0.4 + 0.6 * k), Color(color.r, color.g, color.b, 0.25 * fade))
			for ring in 3:
				var t := clampf(k * 1.5 - ring * 0.25, 0.0, 1.0)
				draw_arc(Vector2.ZERO, radius * t, 0, TAU, 32, Color(0.85, 0.95, 1.0, 0.8 * (1.0 - t)), 2.0)
			for i in 8:
				var p := Vector2.RIGHT.rotated(i * TAU / 8.0) * radius * 0.6 - Vector2(0, 30.0 * k)
				var c := Color(0.45, 1.0, 0.55, fade)
				draw_line(p + Vector2(-4, 0), p + Vector2(4, 0), c, 2.5)
				draw_line(p + Vector2(0, -4), p + Vector2(0, 4), c, 2.5)
		"smash":
			# Búa Nghiêm Túc: dải đất vỡ chạy dọc đường, đá văng hai bên; gồng càng lâu càng sáng và dày.
			var reach := length * minf(1.0, k * 2.5)
			var half := radius * (0.7 + 0.3 * power)
			draw_rect(Rect2(0, -half, reach, half * 2.0), Color(1.0, 0.75 - 0.4 * power, 0.3, (0.25 + 0.3 * power) * fade))
			var p := Vector2.ZERO
			for s in 10:
				var x := reach * (s + 1) / 10.0
				var next := Vector2(x, (_hash(s) - 0.5) * half)
				draw_line(p, next, Color(0.25, 0.17, 0.1, fade), 2.0 + 2.0 * power)
				p = next
			for i in 12:
				var x := reach * _hash(i + 50)
				var side := 1.0 if i % 2 == 0 else -1.0
				var chunk := Vector2(x, side * (half + 10.0 * k)) - Vector2(0, 10.0 * sin(k * PI))
				draw_rect(Rect2(chunk - Vector2(3, 3), Vector2(6, 6)), Color(0.6, 0.5, 0.38, fade))
		_:
			# Vòng đá trồi lên rồi lún xuống.
			var rise := sin(k * PI)
			draw_arc(Vector2.ZERO, radius, 0, TAU, 40, Color(color.r, color.g, color.b, 0.8 * fade), 2.0)
			for i in 14:
				var dir := Vector2.RIGHT.rotated(i * TAU / 14.0)
				var base := dir * radius * 0.85
				var h := (10.0 + 6.0 * _hash(i)) * rise
				draw_rect(Rect2(base + Vector2(-5, -h), Vector2(10, h + 2)), Color(0.55, 0.47, 0.36, 0.95))
				draw_rect(Rect2(base + Vector2(-5, -h), Vector2(10, 2.5)), Color(0.75, 0.66, 0.52, 0.95))
