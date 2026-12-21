extends CanvasLayer

# (2026-12-21) Thanh máu boss/tinh anh ở giữa phía trên màn hình (giả định của Claude, xem docs/GIAO_DIEN.md).
# Hiện khi một quái nhóm "boss_bar" còn sống, ở trong RANGE quanh người chơi và đã mất máu hoặc đang đuổi;
# xa ra hoặc chết thì mờ đi. Phần máu vừa mất hiện màu sáng rồi tụt dần theo. Chỉ đọc trạng thái quái.

const RANGE: float = 260.0
const CHECK_SECONDS: float = 0.2
const WIDTH: float = 220.0
const FILL := Color(0.86, 0.22, 0.2)
const TRAIL := Color(1.0, 0.85, 0.55)

var target: Node2D = null
var _check_left: float = 0.0
var _trail_ratio: float = 1.0
var _root: Control
var _name_label: Label
var _bar: Control

func _ready() -> void:
	layer = 14
	add_to_group("boss_bar_ui")
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_root.position = Vector2(-WIDTH * 0.5, 8)
	_root.size = Vector2(WIDTH, 26)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.modulate.a = 0.0
	add_child(_root)
	_name_label = Label.new()
	_name_label.size = Vector2(WIDTH, 12)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.add_theme_font_size_override("font_size", 8)
	_name_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.7))
	_name_label.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.05))
	_name_label.add_theme_constant_override("outline_size", 3)
	_root.add_child(_name_label)
	_bar = Control.new()
	_bar.position = Vector2(0, 13)
	_bar.size = Vector2(WIDTH, 8)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(_draw_bar)
	_root.add_child(_bar)

func is_showing() -> bool:
	return is_instance_valid(target) and _root.modulate.a > 0.5

func _ratio() -> float:
	if not is_instance_valid(target):
		return 0.0
	return clampf(float(target.get("current_health")) / maxf(1.0, float(target.get("max_health"))), 0.0, 1.0)

func _process(delta: float) -> void:
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_SECONDS
		_pick_target()
	var show := is_instance_valid(target)
	_root.modulate.a = move_toward(_root.modulate.a, 1.0 if show else 0.0, delta * 4.0)
	var ratio := _ratio()
	_trail_ratio = ratio if _trail_ratio < ratio else move_toward(_trail_ratio, ratio, delta * 0.35)
	_bar.queue_redraw()

func _pick_target() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if not player:
		target = null
		return
	var best: Node2D = null
	var best_distance := RANGE
	for node in get_tree().get_nodes_in_group("boss_bar"):
		var enemy := node as Node2D
		if not enemy or not enemy.is_inside_tree() or bool(enemy.get("is_dead")) or not enemy.visible:
			continue
		var state: Variant = enemy.get("current_state") # Thủ Lĩnh Slime không có biến này
		var engaged := float(enemy.get("current_health")) < float(enemy.get("max_health")) or (state != null and int(state) >= 1)
		var distance := enemy.global_position.distance_to(player.global_position)
		if engaged and distance < best_distance:
			best = enemy
			best_distance = distance
	if best != target:
		target = best
		if target:
			_trail_ratio = _ratio()
			_name_label.text = str(target.get("display_title"))

func _draw_bar() -> void:
	var r := Rect2(Vector2.ZERO, _bar.size)
	_bar.draw_rect(r.grow(1), Color(0.08, 0.05, 0.05, 0.9))
	_bar.draw_rect(r, Color(0.2, 0.12, 0.1))
	_bar.draw_rect(Rect2(r.position, Vector2(r.size.x * _trail_ratio, r.size.y)), TRAIL)
	_bar.draw_rect(Rect2(r.position, Vector2(r.size.x * _ratio(), r.size.y)), FILL)
	_bar.draw_rect(Rect2(r.position, Vector2(r.size.x * _ratio(), 2)), FILL.lightened(0.35))
	_bar.draw_rect(r.grow(1), Color(0.75, 0.55, 0.3), false, 1.0)
