extends Node2D

# (2026-12-26) Thánh Vực (chiêu Q của Lạc Nhi): trong duration giây, người đang ra sân mỗi giây hồi heal phần máu tối đa
# và energy Năng lượng, đổi người vẫn còn. (2026-12-27) Bỏ vòng sáng, không cần đứng một chỗ; hình buff do skill_burst.gd vẽ một lần.

var duration: float = 8.0
var heal: float = 0.02
var energy: float = 1.5

var _t: float = 0.0
var _tick: float = 0.0

func _ready() -> void:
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

func pulse() -> bool:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if not player or bool(player.get("is_dead")):
		return false
	player.call("heal", float(player.get("max_health")) * heal)
	var skill := player.get_node_or_null("SkillComponent")
	if skill:
		skill.call("add_energy", energy)
	return true
