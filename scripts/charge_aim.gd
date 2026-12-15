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
	draw_rect(Rect2(0, -half, length, half * 2.0), Color(color.r, color.g, color.b, 0.12))
	draw_rect(Rect2(0, -half, length * ratio, half * 2.0), Color(1.0, 0.85 - 0.45 * ratio, 0.3, 0.25 + 0.2 * ratio))
	var edge := Color(1, 1, 1, 0.5 + 0.5 * absf(sin(_t * 12.0))) if full else Color(color.r, color.g, color.b, 0.8)
	draw_rect(Rect2(0, -half, length, half * 2.0), edge, false, 1.5)
	# Vạch chia 1s / 2s / 3s.
	for i in range(1, 3):
		draw_line(Vector2(length * i / 3.0, -half), Vector2(length * i / 3.0, half), Color(1, 1, 1, 0.3), 1.0)
