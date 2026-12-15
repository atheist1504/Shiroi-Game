extends Node2D

# (2026-12-01) Cầu Giọt Dược: cầu phép đánh tay của Tiểu Mộng không trúng quái thì nằm lại.
# Ai đang ra sân đi qua thì nhặt: hồi heal_ratio × máu tối đa, cộng energy Năng lượng (cung mệnh 1).
# Hết life_time thì tan. Không vào save. Chi tiết docs/KY_NANG.md mục "Bị động".

const PICK_RADIUS: float = 16.0

var heal_ratio: float = 0.05
var energy: float = 0.0
var life_time: float = 8.0
var color: Color = Color(0.3, 0.6, 1.0)

var _age: float = 0.0

func _ready() -> void:
	z_index = 4
	add_to_group("heal_orbs")
	add_to_group("no_save")

func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= life_time:
		queue_free()
		return
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player and player.global_position.distance_to(global_position) <= PICK_RADIUS:
		try_pick(player)
	queue_redraw()

# Nhặt: đầy máu và không có Năng lượng để cộng thì để cầu nằm đó.
func try_pick(player: Node) -> bool:
	if is_queued_for_deletion() or bool(player.get("is_dead")):
		return false
	var healed := bool(player.call("heal", float(player.get("max_health")) * heal_ratio))
	var skill := player.get_node_or_null("SkillComponent")
	if energy > 0.0 and skill:
		skill.call("add_energy", energy)
	elif not healed:
		return false
	queue_free()
	return true

func _draw() -> void:
	# Sắp tan thì nhấp nháy.
	var fade := 1.0 if life_time - _age > 2.0 else 0.5 + 0.5 * sin(_age * 16.0)
	var glow := 1.0 + 0.12 * sin(_age * 5.0)
	draw_circle(Vector2.ZERO, 7.0 * glow, Color(color.r, color.g, color.b, 0.3 * fade))
	draw_circle(Vector2.ZERO, 4.0, Color(color.lightened(0.45), fade))
