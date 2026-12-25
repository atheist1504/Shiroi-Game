extends Node2D

# (2026-12-26) Thánh Vực (chiêu Q của Mục sư): vòng sáng nằm lại một chỗ, đổi người vẫn còn.
# Người đang ra sân đứng trong vòng thì mỗi giây hồi heal phần máu tối đa và energy Năng lượng.

var radius: float = 70.0
var duration: float = 8.0
var heal: float = 0.02
var energy: float = 1.5
var color: Color = Color(1.0, 0.9, 0.55)

var _t: float = 0.0
var _tick: float = 0.0

func _ready() -> void:
	z_index = -1
	for other in get_tree().get_nodes_in_group("holy_fields"):
		other.queue_free()
	add_to_group("holy_fields")

func _process(delta: float) -> void:
	_t += delta
	_tick += delta
	if _tick >= 1.0:
		_tick -= 1.0
		pulse()
	if _t >= duration:
		queue_free()
	queue_redraw()

func pulse() -> bool:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if not player or bool(player.get("is_dead")) or global_position.distance_to(player.global_position) > radius:
		return false
	player.call("heal", float(player.get("max_health")) * heal)
	var skill := player.get_node_or_null("SkillComponent")
	if skill:
		skill.call("add_energy", energy)
	return true

func _draw() -> void:
	var fade := clampf(minf(_t / 0.3, (duration - _t) / 0.6), 0.0, 1.0)
	draw_circle(Vector2.ZERO, radius, Color(color, 0.13 * fade))
	draw_arc(Vector2.ZERO, radius, 0, TAU, 64, Color(color, 0.8 * fade), 1.5)
	draw_arc(Vector2.ZERO, radius * 0.7, 0, TAU, 48, Color(color, 0.35 * fade), 1.0)
	for i in 8:
		var angle := TAU * i / 8.0 + _t * 0.4
		var up := fposmod(_t * 14.0 + i * 5.0, 22.0)
		draw_circle(Vector2.from_angle(angle) * radius * 0.85 - Vector2(0, up), 1.4, Color(color.lightened(0.5), fade * (1.0 - up / 22.0)))
