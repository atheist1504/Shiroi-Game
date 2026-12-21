extends CanvasLayer

# (2026-12-21) Cảnh báo sắp gục: máu người ra sân dưới THRESHOLD thì mép màn hình phủ đỏ nhấp nháy
# (càng ít máu càng đậm, nhịp nhanh dần). Chỉ đọc máu của Player, không đổi gì. Ẩn khi chết hoặc đầy lại.

const THRESHOLD: float = 0.25
const EDGE: float = 70.0

var strength: float = 0.0 # 0..1, để kiểm thử
var _t: float = 0.0
var _overlay: Control

func _ready() -> void:
	layer = 1 # cùng lớp HUD (UI) nhưng đứng trước UI trong main.tscn nên vẽ dưới HUD
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)

func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player")
	var target := 0.0
	if player and not bool(player.get("is_dead")):
		var ratio := float(player.get("current_health")) / maxf(1.0, float(player.get("max_health")))
		if ratio < THRESHOLD:
			target = 1.0 - ratio / THRESHOLD * 0.6
	strength = move_toward(strength, target, delta * 2.0)
	_t += delta * (2.0 + 3.0 * strength)
	_overlay.visible = strength > 0.01
	if _overlay.visible:
		_overlay.queue_redraw()

func _draw_overlay() -> void:
	var size := _overlay.size
	var pulse := 0.55 + 0.45 * (0.5 + 0.5 * sin(_t))
	var steps := 10
	for i in steps:
		var k := float(i) / steps
		var a := 0.15 * strength * pulse * (1.0 - k)
		var inset := EDGE * k
		var c := Color(0.85, 0.04, 0.04, a)
		_overlay.draw_rect(Rect2(0, inset, inset + EDGE / steps, size.y - inset * 2), c) # trái
		_overlay.draw_rect(Rect2(size.x - inset - EDGE / steps, inset, inset + EDGE / steps, size.y - inset * 2), c) # phải
		_overlay.draw_rect(Rect2(0, 0, size.x, inset + EDGE / steps), c) # trên
		_overlay.draw_rect(Rect2(0, size.y - inset - EDGE / steps, size.x, inset + EDGE / steps), c) # dưới
