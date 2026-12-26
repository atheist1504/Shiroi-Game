extends Node2D

# (2026-12-01) Hình đòn đánh quanh mình (kiểu slam), Suối Dược, đường Búa Nghiêm Túc; tự tan sau life giây.
# style: "fire" vung búa lửa (Búa Nung), "firewave" sóng lửa rộng (Lò Rèn Bùng Cháy), "water" (Suối Dược),
# "quake" nứt đất (Địa Chấn), "smash" (Búa Nghiêm Túc), "wall" vòng đá trồi lên (Thành Trì).
# "frost" tinh thể băng mọc ra (Sương Ly), "holy" cột sáng và vòng ấn, "buff" mũi tên sáng bay lên quanh người (Lạc Nhi), 2026-12-27.
# (2026-12-21) Làm lại chuyển động: lan ra chậm dần (ease-out), sóng xung kích trắng lúc đầu, lóe sáng ở tâm,
# hạt văng có trọng lực. Cỡ chi tiết (ngọn lửa, mảnh đá…) nhân theo u = bán kính / bán kính gốc,
# nên thu nhỏ bán kính thì cả hình nhỏ theo.

const LIFE: float = 0.5
const STYLE_LIFE := {"water": 0.85, "firewave": 0.65, "smash": 0.65, "wall": 0.7, "impact": 0.32, "frost": 0.6, "holy": 0.75, "buff": 1.2}
var life: float = LIFE

var radius: float = 45.0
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

static func _ease_out(x: float) -> float:
	var c := clampf(x, 0.0, 1.0)
	return 1.0 - (1.0 - c) * (1.0 - c) * (1.0 - c)

# Sóng xung kích trắng mảnh chạy nhanh ra mép trong 35% đầu.
func _shockwave(k: float, r_max: float, tint: Color) -> void:
	var s := k / 0.35
	if s >= 1.0:
		return
	draw_arc(Vector2.ZERO, r_max * _ease_out(s), 0, TAU, 40, Color(tint.r, tint.g, tint.b, 0.9 * (1.0 - s)), 1.0 + 2.0 * (1.0 - s))

func _flash(k: float, r: float, tint: Color) -> void:
	var s := clampf(1.0 - k * 5.0, 0.0, 1.0)
	if s > 0.0:
		draw_circle(Vector2.ZERO, r, Color(tint.r, tint.g, tint.b, 0.8 * s))

func _draw() -> void:
	var k := _t / life # 0 → 1
	var fade := 1.0 - k
	match style:
		"fire":
			_draw_fire(k, fade, 72.0)
		"quake":
			_draw_quake(k, fade)
		"firewave":
			_draw_firewave(k, fade)
		"water":
			_draw_water(k, fade)
		"smash":
			_draw_smash(k, fade)
		"impact":
			_draw_impact(k, fade)
		"frost":
			_draw_frost(k, fade)
		"holy":
			_draw_holy(k, fade)
		"buff":
			_draw_buff(k, fade)
		_:
			_draw_wall(k, fade)

# Búa Nung: vòng lửa bung ra, ngọn lửa liếm theo mép rồi tàn, tàn lửa bay lên.
func _draw_fire(k: float, fade: float, base: float) -> void:
	var u := radius / base
	var r := radius * (0.25 + 0.75 * _ease_out(k * 1.4))
	_flash(k, 12.0 * u, Color(1.0, 0.95, 0.7))
	draw_circle(Vector2.ZERO, r, Color(1.0, 0.35, 0.1, 0.2 * fade))
	_shockwave(k, radius, Color(1.0, 0.9, 0.6))
	for i in 16:
		var dir := Vector2.RIGHT.rotated(i * TAU / 16.0 + k * 0.6)
		var side := dir.orthogonal()
		var flick := 0.75 + 0.25 * sin(_t * 30.0 + i * 1.7)
		var h := (10.0 + 6.0 * _hash(i)) * u * flick * (1.0 - k * 0.6)
		var b := dir * r
		draw_colored_polygon(PackedVector2Array([b - side * 4.0 * u, b + dir * h, b + side * 4.0 * u]), Color(1.0, 0.45, 0.12, 0.9 * fade))
		draw_colored_polygon(PackedVector2Array([b - side * 2.0 * u, b + dir * h * 0.6, b + side * 2.0 * u]), Color(1.0, 0.9, 0.4, fade))
	draw_arc(Vector2.ZERO, r, 0, TAU, 40, Color(1.0, 0.75, 0.3, fade), 1.5)
	for i in 8:
		var p := Vector2.RIGHT.rotated(_hash(i + 60) * TAU) * r * _hash(i + 70) - Vector2(0, 22.0 * u * k)
		draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), Color(1.0, 0.7, 0.3, fade))

# Địa Chấn: đất rung, khe nứt chạy ra theo nhịp, đá văng lên rồi rơi (trọng lực).
func _draw_quake(k: float, fade: float) -> void:
	var u := radius / 64.0
	draw_circle(Vector2.ZERO, radius * _ease_out(k * 2.0), Color(color.r, color.g, color.b, 0.14 * fade))
	_shockwave(k, radius, Color(1.0, 0.95, 0.85))
	for i in 8:
		var angle := i * TAU / 8.0 + _hash(i) * 0.4
		var p := Vector2.ZERO
		var reach := radius * _ease_out(k * 2.2)
		for s in 4:
			var next := Vector2.RIGHT.rotated(angle + (_hash(i * 7 + s) - 0.5) * 0.6) * reach * (s + 1) / 4.0
			draw_line(p, next, Color(0.22, 0.15, 0.09, fade), 2.0 - s * 0.3)
			p = next
	for i in 12:
		var dir := Vector2.RIGHT.rotated(_hash(i + 40) * TAU)
		var d := radius * (0.25 + 0.75 * _ease_out(k * 1.2)) * (0.6 + 0.4 * _hash(i + 50))
		# Bay lên rồi rơi: parabol theo k.
		var lift := 18.0 * u * (4.0 * k * (1.0 - k)) * (0.6 + 0.6 * _hash(i + 30))
		var sz := (3.0 + 2.0 * _hash(i + 10)) * u + 1.0
		var c := dir * d - Vector2(0, lift)
		draw_circle(dir * d, sz * 0.6, Color(0, 0, 0, 0.2 * fade))
		draw_rect(Rect2(c - Vector2(sz, sz) / 2.0, Vector2(sz, sz)), Color(0.62, 0.52, 0.4, fade))
	# Bụi cuộn ở mép.
	for i in 10:
		var dir := Vector2.RIGHT.rotated(i * TAU / 10.0)
		draw_circle(dir * radius * _ease_out(k * 1.5), 4.0 * u * (0.5 + k), Color(0.7, 0.62, 0.5, 0.35 * fade))

# Lò Rèn Bùng Cháy: lóe trắng, sóng lửa dày chạy ra mép (chậm dần), nền cháy đỏ, khói đen tan.
func _draw_firewave(k: float, fade: float) -> void:
	var u := radius / 130.0
	var r := radius * _ease_out(k * 1.2)
	_flash(k, 24.0 * u + 6.0, Color(1.0, 0.95, 0.75))
	draw_circle(Vector2.ZERO, r, Color(0.9, 0.25, 0.05, 0.25 * fade))
	_shockwave(k, radius * 1.05, Color(1.0, 0.92, 0.7))
	for ring in 2:
		var rr := r - ring * 14.0 * u
		if rr <= 0.0:
			continue
		for i in 28:
			var dir := Vector2.RIGHT.rotated(i * TAU / 28.0 + ring * 0.11)
			var flick := 0.75 + 0.25 * sin(_t * 26.0 + i * 2.3 + ring)
			var h := (12.0 + 8.0 * _hash(i + ring * 30)) * (1.0 - ring * 0.4) * u * flick
			var side := dir.orthogonal()
			var b := dir * rr
			draw_colored_polygon(PackedVector2Array([b - side * 5.0 * u, b + dir * h, b + side * 5.0 * u]), Color(1.0, 0.42, 0.1, 0.9 * fade))
			draw_colored_polygon(PackedVector2Array([b - side * 2.5 * u, b + dir * h * 0.55, b + side * 2.5 * u]), Color(1.0, 0.9, 0.4, fade))
	for i in 6:
		var p := Vector2.RIGHT.rotated(_hash(i + 80) * TAU) * r * 0.5 - Vector2(0, 26.0 * u * k)
		draw_circle(p, (3.0 + 5.0 * k) * u, Color(0.15, 0.1, 0.08, 0.35 * fade))

# Suối Dược: giọt nước rơi xuống tâm, gợn sóng lan ra, dấu cộng xanh bay lên lắc lư.
func _draw_water(k: float, fade: float) -> void:
	draw_circle(Vector2.ZERO, radius * (0.3 + 0.7 * _ease_out(k * 1.5)), Color(color.r, color.g, color.b, 0.22 * fade))
	if k < 0.15:
		var drop_y := -30.0 * (1.0 - k / 0.15)
		draw_circle(Vector2(0, drop_y), 3.0, Color(0.85, 0.95, 1.0, 0.9))
	for ring in 3:
		var t := clampf((k - 0.12) * 1.6 - ring * 0.22, 0.0, 1.0)
		if t > 0.0:
			draw_arc(Vector2.ZERO, radius * _ease_out(t), 0, TAU, 32, Color(0.85, 0.95, 1.0, 0.8 * (1.0 - t)), 1.5)
	for i in 8:
		var start := Vector2.RIGHT.rotated(i * TAU / 8.0 + 0.2) * radius * (0.35 + 0.3 * _hash(i))
		var rise := 26.0 * _ease_out(k * 1.2 - _hash(i + 5) * 0.2)
		var p := start - Vector2(-sin(_t * 8.0 + i) * 2.0, rise)
		var c := Color(0.45, 1.0, 0.55, fade)
		draw_line(p + Vector2(-3, 0), p + Vector2(3, 0), c, 2.0)
		draw_line(p + Vector2(0, -3), p + Vector2(0, 3), c, 2.0)

# Búa Nghiêm Túc: đầu búa nện ở cuối đường gây lóe, dải đất vỡ chạy dọc, đá văng hai bên có trọng lực.
func _draw_smash(k: float, fade: float) -> void:
	var u := radius / 20.0
	var reach := length * _ease_out(k * 2.5)
	var half := radius * (0.7 + 0.3 * power)
	draw_rect(Rect2(0, -half, reach, half * 2.0), Color(1.0, 0.75 - 0.4 * power, 0.3, (0.25 + 0.3 * power) * fade))
	# Mép sáng đi đầu dải.
	if k < 0.4:
		draw_line(Vector2(reach, -half), Vector2(reach, half), Color(1, 0.95, 0.8, 1.0 - k / 0.4), 2.0)
	var p := Vector2.ZERO
	for s in 10:
		var x := reach * (s + 1) / 10.0
		var next := Vector2(x, (_hash(s) - 0.5) * half)
		draw_line(p, next, Color(0.22, 0.15, 0.09, fade), (1.5 + 2.0 * power) * u)
		p = next
	for i in 12:
		var x := reach * _hash(i + 50)
		var side := 1.0 if i % 2 == 0 else -1.0
		var lift := 14.0 * u * 4.0 * k * (1.0 - k)
		var chunk := Vector2(x, side * (half + 8.0 * u * k)) - Vector2(0, lift)
		var sz := 4.0 * u
		draw_rect(Rect2(chunk - Vector2(sz, sz) / 2.0, Vector2(sz, sz)), Color(0.62, 0.52, 0.4, fade))
	# Bụi ở chỗ búa vừa chạm.
	for i in 5:
		var d := Vector2(reach - 4.0, (_hash(i + 90) - 0.5) * half * 2.0)
		draw_circle(d, (3.0 + 4.0 * k) * u * 0.7, Color(0.75, 0.66, 0.52, 0.35 * fade))

# Thành Trì: sóng xung kích, rồi vòng cột đá trồi lên lần lượt (lệch nhịp) và lún xuống.
func _draw_wall(k: float, fade: float) -> void:
	var u := radius / 96.0
	_shockwave(k, radius * 1.1, Color(1.0, 0.95, 0.85))
	draw_arc(Vector2.ZERO, radius, 0, TAU, 40, Color(color.r, color.g, color.b, 0.8 * fade), 2.0)
	for i in 14:
		var dir := Vector2.RIGHT.rotated(i * TAU / 14.0)
		var b := dir * radius * 0.85
		var local := clampf(k * 1.3 - float(i) / 14.0 * 0.3, 0.0, 1.0)
		var rise := sin(local * PI)
		var w := 9.0 * u + 2.0
		var h := (12.0 + 7.0 * _hash(i)) * u * 1.3 * rise
		if h < 0.5:
			continue
		draw_rect(Rect2(b + Vector2(-w / 2.0, 1), Vector2(w, 2)), Color(0, 0, 0, 0.25))
		draw_rect(Rect2(b + Vector2(-w / 2.0, -h), Vector2(w, h + 2)), Color(0.55, 0.47, 0.36, 0.95))
		draw_rect(Rect2(b + Vector2(-w / 2.0, -h), Vector2(w, 2.0)), Color(0.78, 0.69, 0.55, 0.95))
		draw_rect(Rect2(b + Vector2(w / 2.0 - 2.0, -h), Vector2(2.0, h + 2)), Color(0.42, 0.35, 0.27, 0.95))

# (2026-12-21) Cú chạm nhỏ của đòn búa thường: lóe trắng, 5 vết nứt ngắn, bụi phồng ra hai bên, sỏi nảy lên.
func _draw_impact(k: float, fade: float) -> void:
	_flash(k * 0.8, radius * 0.45, Color(1, 0.97, 0.85))
	for i in 5:
		var angle := i * TAU / 5.0 + _hash(i) * 0.7
		var reach := radius * (0.6 + 0.4 * _hash(i + 3)) * _ease_out(k * 3.0)
		var mid := Vector2.from_angle(angle + 0.25) * reach * 0.5
		draw_line(Vector2.ZERO, mid, Color(0.22, 0.15, 0.09, fade), 1.5)
		draw_line(mid, Vector2.from_angle(angle) * reach, Color(0.22, 0.15, 0.09, fade), 1.0)
	for i in 6:
		var dir := Vector2(cos(i * TAU / 6.0 + 0.3), sin(i * TAU / 6.0 + 0.3) * 0.5)
		var d := radius * (0.4 + 0.8 * _ease_out(k * 1.5))
		draw_circle(dir * d - Vector2(0, 3.0 * k), 2.0 + 2.5 * k, Color(0.78, 0.7, 0.56, 0.45 * fade))
	for i in 4:
		var dir := Vector2.from_angle(_hash(i + 11) * TAU)
		var lift := 7.0 * 4.0 * k * (1.0 - k)
		draw_rect(Rect2(dir * radius * 0.8 * k - Vector2(0, lift) - Vector2(1, 1), Vector2(2, 2)), Color(0.62, 0.52, 0.4, fade))

# Băng: sương lan ra, tinh thể băng mọc lên theo hai vòng, hoa tuyết sáu cánh ở tâm, bụi tuyết bay.
func _draw_frost(k: float, fade: float) -> void:
	var u := clampf(radius / 60.0, 0.45, 1.2)
	draw_circle(Vector2.ZERO, radius * _ease_out(k * 1.8), Color(0.6, 0.88, 1.0, 0.2 * fade))
	_shockwave(k, radius, Color(0.92, 0.98, 1.0))
	var big := radius > 20.0
	if big:
		for i in 6:
			var dir := Vector2.from_angle(TAU * i / 6.0 + 0.26)
			var reach := radius * 0.62 * _ease_out(k * 2.2)
			var c := Color(0.9, 0.98, 1.0, 0.85 * fade)
			draw_line(Vector2.ZERO, dir * reach, c, 1.5)
			for side in [-0.8, 0.8]:
				draw_line(dir * reach * 0.6, dir * reach * 0.6 + dir.rotated(side) * reach * 0.3, c, 1.0)
	var count := 14 if big else 3
	for i in count:
		var angle := TAU * i / count + _hash(i) * 0.35
		var at := Vector2.from_angle(angle) * radius * (0.88 if i % 2 == 0 else 0.6)
		var grow := _ease_out(clampf(k * 3.2 - 0.5 * _hash(i + 9), 0.0, 1.0))
		var h := (15.0 + 9.0 * _hash(i + 20)) * u * grow
		if h < 2.0:
			continue
		var w := (3.2 + 1.6 * _hash(i + 30)) * u
		var lean := at.x / maxf(radius, 1.0) * 6.0 * u
		var tip := at + Vector2(lean, -h)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-w, 0), at + Vector2(-w * 0.8 + lean * 0.6, -h * 0.65), tip, at + Vector2(0, 1.5 * u)]), Color(0.86, 0.97, 1.0, fade))
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, 1.5 * u), tip, at + Vector2(w * 0.8 + lean * 0.6, -h * 0.65), at + Vector2(w, 0)]), Color(0.44, 0.7, 0.94, fade))
	for i in (12 if big else 3):
		var p := Vector2.from_angle(_hash(i + 50) * TAU) * radius * (0.3 + 0.8 * _ease_out(k) * _hash(i + 60)) - Vector2(0, 14.0 * k)
		draw_rect(Rect2(p - Vector2(0.75, 0.75), Vector2(1.5, 1.5)), Color(1, 1, 1, fade))

# Ánh sáng: cột sáng rọi xuống tâm, vòng ấn hai lớp có tia, hai hình vuông lồng nhau, đốm vàng bay lên.
func _draw_holy(k: float, fade: float) -> void:
	var r := radius * _ease_out(k * 2.2)
	draw_circle(Vector2.ZERO, r, Color(1.0, 0.88, 0.5, 0.2 * fade))
	_shockwave(k, radius, Color(1.0, 0.98, 0.86))
	draw_arc(Vector2.ZERO, r, 0, TAU, 48, Color(1.0, 0.86, 0.45, 0.95 * fade), 2.0)
	draw_arc(Vector2.ZERO, r * 0.78, 0, TAU, 40, Color(1.0, 0.95, 0.75, 0.7 * fade), 1.0)
	for i in 12:
		var dir := Vector2.from_angle(TAU * i / 12.0 + k * 0.5)
		draw_line(dir * r * 0.78, dir * r * (0.92 if i % 3 else 1.1), Color(1.0, 0.95, 0.75, 0.85 * fade), 1.0 if i % 3 else 2.0)
	var beam := clampf(1.0 - k * 1.3, 0.0, 1.0)
	for layer in [[0.3, 0.16], [0.17, 0.26], [0.07, 0.6]]:
		var w: float = radius * float(layer[0]) * (0.5 + 0.5 * beam)
		var clear := Color(1.0, 0.95, 0.7, 0.0)
		var solid := Color(1.0, 0.95, 0.7, float(layer[1]) * beam)
		draw_polygon(PackedVector2Array([Vector2(-w * 0.7, -110), Vector2(w * 0.7, -110), Vector2(w, 0), Vector2(-w, 0)]), PackedColorArray([clear, clear, solid, solid]))
	# Hai hình vuông lồng nhau quay ngược chiều trong vòng ấn.
	for turn in 2:
		var points := PackedVector2Array()
		for i in 5:
			points.append(Vector2.from_angle(TAU * i / 4.0 + (k * 0.8 if turn == 0 else PI / 4.0 - k * 0.8)) * r * 0.6)
		draw_polyline(points, Color(1.0, 0.98, 0.85, 0.85 * fade), 1.5)
	for i in 14:
		var p := Vector2.from_angle(_hash(i) * TAU) * radius * _hash(i + 15) - Vector2(0, 34.0 * k * (0.5 + _hash(i + 25)))
		draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), Color(1.0, 0.93, 0.6, fade))

# Buff: vòng sáng nhỏ dưới chân, mũi tên vàng bay lên quanh người.
func _draw_buff(k: float, fade: float) -> void:
	for ring in 2:
		var s := fposmod(k * 2.0 + ring * 0.5, 1.0)
		draw_set_transform(Vector2(0, 8 - 26.0 * s), 0.0, Vector2(1.0, 0.4))
		draw_arc(Vector2.ZERO, radius * (0.75 + 0.25 * s), 0, TAU, 28, Color(1.0, 0.92, 0.6, 0.8 * (1.0 - s) * fade), 2.0)
	draw_set_transform(Vector2.ZERO)
	for i in 6:
		var s := clampf(k * 1.5 - _hash(i + 3) * 0.4, 0.0, 1.0)
		if s <= 0.0 or s >= 1.0:
			continue
		var at := Vector2(-radius + radius * 2.0 * (i + 0.5) / 6.0, 10.0 - 34.0 * _ease_out(s))
		var c := Color(1.0, 0.9, 0.5, sin(s * PI))
		for j in 2:
			var y := at.y + j * 4.0
			draw_polyline(PackedVector2Array([Vector2(at.x - 3, y + 3), Vector2(at.x, y), Vector2(at.x + 3, y + 3)]), c, 1.5)
