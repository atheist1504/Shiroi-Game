extends Node2D

# (2026-12-21) Búa lớn gõ xuống khi nhân vật hệ đất tung kỹ năng (Địa Chấn, Búa Nghiêm Túc).
# Đặt node ở điểm búa chạm đất. Búa giơ lên (ease-out), đập xuống (ease-in, có bóng mờ), nảy nhẹ rồi mờ đi.
# Phát struck đúng lúc đầu búa chạm đất để nơi gọi vẽ vết nứt/bụi khớp nhịp.
# flip = true thì búa đập từ bên phải sang (nhân vật quay trái).

signal struck

const LIFE := 0.42
const T_RAISE := 0.28  # hết giơ
const T_HIT := 0.4     # chạm đất (≈ 0,17 giây)
const HANDLE := 16.0
const GRIP := Color8(92, 60, 36)
const OUTLINE := Color8(28, 18, 20)

var color: Color = Color(0.8, 0.62, 0.32)
var flip: bool = false
# Bắt đầu thẳng từ tư thế giơ cao (khi thả R sau lúc gồng đã giơ búa).
var start_raised: bool = false

var _t: float = 0.0
var _hit_sent: bool = false

func _ready() -> void:
	z_index = 6
	scale = Vector2(-1.0 if flip else 1.0, 1.0)

func _process(delta: float) -> void:
	_t += delta
	var k := _t / LIFE
	if not _hit_sent and k >= T_HIT:
		_hit_sent = true
		struck.emit()
	if _t >= LIFE:
		queue_free()
		return
	queue_redraw()

# Góc cán búa (0 = nằm ngang, đầu búa chạm đất; âm = giơ lên).
func _angle_at(k: float) -> float:
	var rest := deg_to_rad(-35.0)
	var top := deg_to_rad(-120.0)
	if start_raised:
		rest = top
	if k < T_RAISE:
		var s := k / T_RAISE
		return lerpf(rest, top, 1.0 - (1.0 - s) * (1.0 - s))
	if k < T_HIT:
		var s := (k - T_RAISE) / (T_HIT - T_RAISE)
		return lerpf(top, 0.0, s * s * s)
	# Nảy nhẹ sau khi chạm.
	var s := (k - T_HIT) / (1.0 - T_HIT)
	return deg_to_rad(-8.0) * sin(s * PI) * (1.0 - s)

func _draw_hammer(angle: float, alpha: float) -> void:
	var pivot := Vector2(-HANDLE, -3.0)
	draw_set_transform(pivot, angle, Vector2.ONE)
	var metal := color.lerp(Color(0.6, 0.6, 0.65), 0.5)
	var o := Color(OUTLINE, alpha)
	draw_rect(Rect2(-1, -1.5, HANDLE + 1, 3), o)
	draw_rect(Rect2(0, -1, HANDLE, 2), Color(GRIP, alpha))
	# Đầu búa (vuông góc với cán), mặt đập hướng xuống khi cán nằm ngang.
	draw_rect(Rect2(HANDLE - 4.5, -6.5, 9, 13), o)
	draw_rect(Rect2(HANDLE - 4, -6, 8, 12), Color(metal.darkened(0.15), alpha))
	draw_rect(Rect2(HANDLE - 4, -6, 8, 3), Color(metal.lightened(0.3), alpha))
	draw_rect(Rect2(HANDLE + 2, -6, 2, 12), Color(metal.darkened(0.4), alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw() -> void:
	var k := _t / LIFE
	var fade := 1.0 if k < T_HIT + 0.2 else 1.0 - (k - T_HIT - 0.2) / (1.0 - T_HIT - 0.2)
	# Bóng dưới chỗ đập, đậm dần khi búa xuống.
	var near := clampf((k - T_RAISE) / (T_HIT - T_RAISE), 0.0, 1.0)
	draw_circle(Vector2(0, 2), 4.0 + 3.0 * near, Color(0, 0, 0, 0.25 * near * fade))
	# Bóng mờ trong lúc đập xuống.
	if k > T_RAISE and k < T_HIT + 0.05:
		for g in 3:
			var back := clampf(k - 0.035 * (g + 1), 0.0, 1.0)
			_draw_hammer(_angle_at(back), 0.25 - g * 0.07)
	_draw_hammer(_angle_at(k), fade)
	# Lóe trắng lúc chạm.
	var flash := 1.0 - clampf((k - T_HIT) / 0.12, 0.0, 1.0) if k >= T_HIT else 0.0
	if flash > 0.0:
		draw_circle(Vector2(0, 0), 6.0 * (1.5 - flash * 0.5), Color(1, 0.97, 0.85, 0.8 * flash))
