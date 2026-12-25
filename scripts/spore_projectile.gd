extends Node2D

# (2026-12-21) Viên bào tử của Nấm phun (slime.gd, biến thể spore_shroom): bay chậm theo một hướng,
# trúng người chơi thì gây sát thương và làm chậm. Đang lướt né thì xuyên qua (player tự miễn).
# Không va tường (bào tử bay lơ lửng), hết tầm thì tan.

const HIT_RADIUS: float = 10.0

var direction: Vector2 = Vector2.RIGHT
var speed: float = 110.0
var damage: float = 8.0
var slow_multiplier: float = 0.6
var slow_seconds: float = 2.0
var life: float = 1.8
# (2026-12-21) Mảnh đá văng của Slime đá tinh anh dùng chung: kind "shard" vẽ mảnh đá xám, không làm chậm.
var kind: String = "spore"
var _t: float = 0.0

func _ready() -> void:
	add_to_group("no_save")
	z_index = 3

func _physics_process(delta: float) -> void:
	_t += delta
	life -= delta
	position += direction * speed * delta
	queue_redraw()
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player and not bool(player.get("is_dead")) and global_position.distance_to(player.global_position + Vector2(0, -6)) <= HIT_RADIUS:
		var dodging := bool(player.get("is_dodging"))
		if not dodging:
			player.call("take_damage", damage)
			if slow_seconds > 0.0 and player.has_method("apply_slow"):
				player.call("apply_slow", slow_multiplier, slow_seconds)
			queue_free()
			return
	if life <= 0.0:
		queue_free()

func _draw() -> void:
	var fade := clampf(life / 0.3, 0.0, 1.0)
	if kind == "shard":
		var r := _t * 9.0
		var pts := PackedVector2Array()
		for i in 4:
			pts.append(Vector2.from_angle(r + TAU * i / 4.0) * (2.8 if i % 2 == 0 else 1.8))
		draw_colored_polygon(pts, Color(0.62, 0.58, 0.52, fade))
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.2, 0.17, 0.14, fade), 1.0)
		return
	if kind == "ice":
		# (2026-12-25) Mảnh băng của Sói Tuyết Đầu Đàn: gai nhọn xanh nhạt chĩa theo hướng bay.
		var side := direction.orthogonal()
		var spike := PackedVector2Array([direction * 6.0, side * 2.2, -direction * 4.0, -side * 2.2])
		draw_colored_polygon(spike, Color(0.72, 0.92, 1.0, fade))
		draw_polyline(spike + PackedVector2Array([spike[0]]), Color(0.2, 0.42, 0.65, fade), 1.0)
		return
	draw_circle(Vector2.ZERO, 5.0, Color(0.55, 0.85, 0.35, 0.25 * fade))
	draw_circle(Vector2.ZERO, 3.0, Color(0.75, 0.95, 0.45, 0.85 * fade))
	for i in 3:
		var a := _t * 4.0 + TAU * i / 3.0
		draw_circle(Vector2.from_angle(a) * 4.0, 1.0, Color(0.9, 0.8, 1.0, 0.8 * fade))
