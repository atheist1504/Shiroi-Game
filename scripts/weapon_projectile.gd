extends Node2D

# (2026-12-01) Đạn của vũ khí: mũi tên (cung) bay thẳng, trúng quái đầu tiên;
# cầu phép (gậy phép) bay chậm, trúng quái thì nổ vùng. Gặp tường thì dừng.
const ENEMY_HIT_RADIUS: float = 9.0
const ENEMY_SIZE_TOLERANCE: float = 10.0

var direction: Vector2 = Vector2.RIGHT
var speed: float = 360.0
var max_distance: float = 220.0
var damage: float = 0.0
var explode_radius: float = 0.0 # 0 là mũi tên
var color: Color = Color.WHITE
# (2026-12-19) Nguyên tố của cầu phép: nổ thì gây thêm hiệu ứng (bảng ELEMENT_EFFECTS). Rỗng là không.
var element: StringName = &""
const ELEMENT_EFFECTS: Dictionary = {
	&"water": {"slow": 0.35, "slow_time": 2.0},       # Nước: làm chậm 35% trong 2 giây
	&"earth": {"stun": 0.4},                          # Đất: choáng 0,4 giây
	&"wind": {"push": 160.0},                         # Gió: hất văng ra khỏi tâm nổ
	&"fire": {"bonus": 0.3},                          # Lửa: thêm 30% sát thương
	&"ice": {"slow": 0.5, "slow_time": 1.5},         # Băng: làm chậm 50% trong 1,5 giây
	&"light": {"bonus": 0.15, "slow": 0.15, "slow_time": 1.5}, # Ánh sáng: lóa mắt, thêm 15% sát thương và chậm 15%
}
var on_hit: Callable # gọi với từng quái trúng đòn
# (2026-12-01) Có dữ liệu thì không trúng quái sẽ để lại cầu Giọt Dược (PartyManager.get_orb_drop).
var rest_orb: Dictionary = {}

var _travelled: float = 0.0
var _pulse: float = 0.0

func _ready() -> void:
	z_index = 5
	rotation = direction.angle()

func _physics_process(delta: float) -> void:
	_pulse += delta
	var step := direction * minf(speed * delta, max_distance - _travelled)
	var from := global_position
	var to := from + step
	var query := PhysicsRayQueryParameters2D.create(from, to)
	query.collision_mask = 1
	var wall := get_world_2d().direct_space_state.intersect_ray(query)
	if not wall.is_empty():
		to = wall["position"]
	var enemy := _first_enemy_on(from, to)
	if enemy:
		global_position = enemy.global_position if explode_radius > 0.0 else to
		_hit(enemy)
		return
	global_position = to
	_travelled += from.distance_to(to)
	# Trừ hao sai số số thực, nếu không đạn có thể đứng mãi ở cuối đường.
	if not wall.is_empty() or _travelled >= max_distance - 0.01:
		_leave_orb()
		queue_free()
		return
	queue_redraw()

func _leave_orb() -> void:
	if rest_orb.is_empty():
		return
	var existing := get_tree().get_nodes_in_group("heal_orbs")
	# Quá số cầu tối đa thì cầu cũ nhất tan trước.
	for i in maxi(0, existing.size() - int(rest_orb["max"]) + 1):
		existing[i].remove_from_group("heal_orbs")
		existing[i].queue_free()
	var orb: Node2D = preload("res://scripts/heal_orb.gd").new()
	orb.set("heal_ratio", float(rest_orb["heal"]))
	orb.set("life_time", float(rest_orb["time"]))
	orb.set("energy", float(rest_orb["energy"]))
	orb.set("color", color)
	get_parent().add_child(orb)
	orb.global_position = global_position

func _first_enemy_on(from: Vector2, to: Vector2) -> Node2D:
	var best: Node2D = null
	var best_dist := INF
	for node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(node) or not (node is Node2D) or node.get("is_dead") == true:
			continue
		var enemy := node as Node2D
		var closest := Geometry2D.get_closest_point_to_segment(enemy.global_position, from, to)
		if closest.distance_to(enemy.global_position) <= ENEMY_HIT_RADIUS:
			var along := from.distance_to(closest)
			if along < best_dist:
				best_dist = along
				best = enemy
	return best

func _hit(enemy: Node2D) -> void:
	if explode_radius <= 0.0:
		_damage(enemy)
	else:
		for node in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(node) and node is Node2D and node.get("is_dead") != true \
					and (node as Node2D).global_position.distance_to(global_position) <= explode_radius + ENEMY_SIZE_TOLERANCE:
				_damage(node as Node2D)
				_apply_element(node as Node2D)
		var ring: Node2D = preload("res://scripts/combo_ring.gd").new()
		ring.set("radius", explode_radius)
		ring.set("color", color)
		get_parent().add_child(ring)
		ring.global_position = global_position
	queue_free()

func _apply_element(enemy: Node2D) -> void:
	if not ELEMENT_EFFECTS.has(element) or not is_instance_valid(enemy) or enemy.get("is_dead") == true:
		return
	var effect: Dictionary = ELEMENT_EFFECTS[element]
	var status := enemy.get_node_or_null("StatusEffectComponent")
	if status and effect.has("slow"):
		status.call("apply_slow", float(effect["slow"]), float(effect["slow_time"]))
	if status and element == &"water":
		status.call("apply_wet", StatusEffectComponent.WET_TIME)
	if status and effect.has("stun"):
		status.call("apply_hard_cc", float(effect["stun"]))
	if status and effect.has("push"):
		var away := enemy.global_position - global_position
		status.call("apply_pull", (away.normalized() if away.length() > 0.5 else direction) * float(effect["push"]))

func _damage(enemy: Node2D) -> void:
	if enemy.has_method("take_damage"):
		var bonus := float(ELEMENT_EFFECTS.get(element, {}).get("bonus", 0.0)) if explode_radius > 0.0 else 0.0
		enemy.call("take_damage", damage * (1.0 + bonus), direction)
		if on_hit.is_valid():
			on_hit.call(enemy)

func _draw() -> void:
	if explode_radius <= 0.0:
		draw_line(Vector2(-6, 0), Vector2(4, 0), Color(0.55, 0.38, 0.2, 1), 2.0)
		draw_line(Vector2(4, 0), Vector2(0, -2), Color(0.85, 0.85, 0.9, 1), 1.0)
		draw_line(Vector2(4, 0), Vector2(0, 2), Color(0.85, 0.85, 0.9, 1), 1.0)
	else:
		var glow := 1.0 + 0.15 * sin(_pulse * 18.0)
		draw_circle(Vector2.ZERO, 6.0 * glow, Color(color.r, color.g, color.b, 0.3))
		draw_circle(Vector2.ZERO, 3.5, color.lightened(0.4))
