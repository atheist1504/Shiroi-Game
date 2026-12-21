extends Area2D

class_name WindBlade

signal hit_enemy(enemy: Node2D, damage: float)

@export var speed: float = 320.0
@export var max_range: float = 240.0
@export var damage: float = 30.0

var tint: Color = Color(0.25, 0.95, 0.82)
var direction: Vector2 = Vector2.RIGHT
var distance_traveled: float = 0.0
var damaged_targets: Array[Node2D] = []
var is_active: bool = true
# (2026-12-01) Hình vẽ: "crescent" lưỡi gió (Phong Nhận), "orb" cầu nước (Thủy Cầu), "arrow" mũi tên gió (Tên Gió Tỏa).
var style: String = "crescent"
var _spin: float = 0.0

# Lưu vị trí trước đó để vẽ vệt gió (wind trail)
var trail_positions: Array[Vector2] = []
const MAX_TRAIL_COUNT := 4
var _CRESCENT := PackedVector2Array([Vector2(14, 0), Vector2(10, -8), Vector2(2, -14), Vector2(-4, -16), Vector2(0, -9),
	Vector2(4, 0), Vector2(0, 9), Vector2(-4, 16), Vector2(2, 14), Vector2(10, 8)])

func _ready() -> void:
	# Thiết lập va chạm: theo dõi Layer 1 (Tường) và Layer 4 (Quái)
	collision_layer = 0
	collision_mask = 1 | 4
	
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)

func setup(spawn_pos: Vector2, target_dir: Vector2) -> void:
	global_position = spawn_pos
	direction = target_dir.normalized()
	rotation = direction.angle()

func _physics_process(delta: float) -> void:
	if not is_active:
		return

	var move_step := speed * delta
	global_position += direction * move_step
	distance_traveled += move_step

	# Lưu điểm đuôi vệt gió
	trail_positions.push_front(global_position)
	if trail_positions.size() > MAX_TRAIL_COUNT:
		trail_positions.pop_back()

	queue_redraw()

	# Đạt giới hạn tầm bắn 240px -> tan biến
	if distance_traveled >= max_range:
		_dissipate()

func _on_body_entered(body: Node2D) -> void:
	if not is_active or body == self:
		return

	# Va chạm tường / vật cản (Layer 1): Dừng lại ngay lập tức, không xuyên tường!
	if body is StaticBody2D or body is TileMapLayer or (body.get("collision_layer") != null and (body.collision_layer & 1) != 0):
		_dissipate()
		return

	# Va chạm quái vật (nhóm enemies hoặc Layer 4)
	if body.is_in_group("enemies") or (body.get("collision_layer") != null and (body.collision_layer & 4) != 0):
		_damage_target(body)

func _on_area_entered(area: Area2D) -> void:
	if not is_active:
		return
	var parent := area.get_parent()
	if parent and parent.is_in_group("enemies"):
		_damage_target(parent as Node2D)

func _damage_target(target: Node2D) -> void:
	if target in damaged_targets or target.get("is_dead") == true:
		return # Mỗi quái chỉ nhận sát thương một lần duy nhất trong một lần phóng

	damaged_targets.append(target)

	if target.has_method("take_damage"):
		target.take_damage(damage, direction)
		hit_enemy.emit(target, damage)

func _dissipate() -> void:
	if not is_active:
		return
	is_active = false
	set_physics_process(false)

	# Hiệu ứng tan biến nhỏ dạng hạt gió
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.08)
	tween.finished.connect(queue_free)

func _draw() -> void:
	# Vẽ lưỡi kiếm gió hình bán nguyệt sắc nét phong cách Pixel Art
	# Màu chủ đạo: Xanh ngọc (Turquoise) và Lõi trắng (White Core)
	var color_outer := Color(tint.r, tint.g, tint.b, 0.9)
	var color_inner := tint.lerp(Color.WHITE, 0.85)
	var color_wind := tint.lerp(Color.WHITE, 0.33)

	# Vẽ vệt đuôi gió phía sau
	for i in range(trail_positions.size()):
		var local_trail_pos := to_local(trail_positions[i])
		var alpha := 1.0 - (float(i) / float(MAX_TRAIL_COUNT))
		draw_circle(local_trail_pos, 2.5 * alpha, Color(color_wind.r, color_wind.g, color_wind.b, alpha * 0.3))

	# (2026-12-21) Hình còn 70% cho hợp nhân vật đã thu nhỏ, phập phồng nhẹ khi bay.
	_spin += 0.35
	var s := 0.7 * (1.0 + 0.06 * sin(_spin * 1.3))
	if style == "crescent":
		# Bóng mờ lưỡi gió nối đuôi phía sau.
		for g in 2:
			var back := -(g + 1) * 7.0
			draw_set_transform(Vector2(back, 0), 0.0, Vector2(s, s) * (0.85 - g * 0.15))
			draw_colored_polygon(_CRESCENT, Color(color_outer.r, color_outer.g, color_outer.b, 0.25 - g * 0.1))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))

	match style:
		"orb":
			_draw_orb(color_inner)
			return
		"arrow":
			_draw_arrow(color_outer, color_inner)
			return

	# Điểm tọa độ lưỡi liềm gió (hướng về phía +X theo góc quay rotation)
	draw_colored_polygon(_CRESCENT, color_outer)

	# Lõi sáng trắng ở giữa lưỡi dao
	var points_inner := PackedVector2Array([
		Vector2(13, 0),
		Vector2(8, -5),
		Vector2(1, -9),
		Vector2(2, 0),
		Vector2(1, 9),
		Vector2(8, 5)
	])
	draw_colored_polygon(points_inner, color_inner)

	# Viền mũi gió phát sáng
	draw_line(Vector2(-2, -15), Vector2(14, 0), color_inner, 1.2)
	draw_line(Vector2(14, 0), Vector2(-2, 15), color_inner, 1.2)

# Cầu nước: khối tròn lắc nhẹ, viền sáng, đốm phản chiếu, giọt nước văng phía sau.
func _draw_orb(color_inner: Color) -> void:
	var wobble := 1.0 + 0.08 * sin(_spin)
	draw_circle(Vector2.ZERO, 11.0 * wobble, Color(tint.r, tint.g, tint.b, 0.25))
	draw_circle(Vector2.ZERO, 8.0, Color(tint.r, tint.g, tint.b, 0.9))
	draw_arc(Vector2.ZERO, 8.0, 0.0, TAU, 20, color_inner, 1.2)
	draw_circle(Vector2(2.5, -3.0), 2.4, Color(1, 1, 1, 0.85))
	for i in 3:
		var drop := Vector2(-12.0 - i * 6.0, sin(_spin + i * 2.0) * 4.0)
		draw_circle(drop, 2.2 - i * 0.5, Color(color_inner.r, color_inner.g, color_inner.b, 0.7 - i * 0.2))

# Mũi tên gió: thân gỗ, đầu nhọn, lông đuôi, hai vệt gió hai bên.
func _draw_arrow(color_outer: Color, color_inner: Color) -> void:
	draw_line(Vector2(-12, 0), Vector2(8, 0), Color(0.62, 0.45, 0.25), 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(14, 0), Vector2(7, -4), Vector2(7, 4)]), Color(0.88, 0.9, 0.95))
	draw_colored_polygon(PackedVector2Array([Vector2(-12, 0), Vector2(-16, -4), Vector2(-9, 0), Vector2(-16, 4)]), color_outer)
	draw_line(Vector2(-18, -6), Vector2(4, -6), Color(color_inner.r, color_inner.g, color_inner.b, 0.45), 1.0)
	draw_line(Vector2(-22, 6), Vector2(0, 6), Color(color_inner.r, color_inner.g, color_inner.b, 0.35), 1.0)
