extends Node2D

class_name Cyclone

signal tick_hit(enemy: Node2D, damage: float)
signal cyclone_finished

@export var duration: float = 2.0
@export var pull_radius: float = 96.0
@export var damage_radius: float = 64.0
@export var damage_per_tick: float = 15.0
@export var total_ticks: int = 4
@export var pull_speed: float = 145.0
# (2026-12-01) false: vùng sát thương không hút, không khống chế (R của nhân vật gacha).
var pull_enabled: bool = true
# Hình vẽ: "cyclone" lốc (Bão Phong), "fire" lò lửa, "water" suối dược, "arrows" mưa tên, "rocks" đá rơi.
var style: String = "cyclone"

var tint: Color = Color(0.25, 0.95, 0.82)
var elapsed_time: float = 0.0
var tick_interval: float = 0.5 # 2.0 / 4 = 0.5s
var next_tick_time: float = 0.25
var current_tick_count: int = 0

var current_rotation: float = 0.0
var is_active: bool = true

# Lưu trữ danh sách quái vật đang chịu ảnh hưởng để dọn dẹp trạng thái khi lốc kết thúc
var affected_enemies: Array[Node2D] = []

func _ready() -> void:
	tick_interval = duration / float(total_ticks)
	next_tick_time = tick_interval * 0.5

func _physics_process(delta: float) -> void:
	if not is_active:
		return

	elapsed_time += delta
	current_rotation += delta * 8.0 # Góc quay xoáy nhanh phong cách bão gió

	# 1. Xử lý lực hút và hiệu ứng khống chế / làm chậm liên tục
	if pull_enabled:
		_process_pull_and_effects(delta)

	# 2. Xử lý các đợt gây sát thương theo tick (4 đợt)
	if current_tick_count < total_ticks and elapsed_time >= next_tick_time:
		_process_damage_tick()
		current_tick_count += 1
		next_tick_time += tick_interval

	queue_redraw()

	# 3. Kết thúc vòng đời lốc xoáy sau 2 giây
	if elapsed_time >= duration:
		_finish_cyclone()

# Xử lý hút quái thường và làm chậm boss
func _process_pull_and_effects(_delta: float) -> void:
	var enemies := get_tree().get_nodes_in_group("enemies")
	var space_state := get_world_2d().direct_space_state

	for node in enemies:
		if not is_instance_valid(node) or not (node is Node2D):
			continue
		var enemy: Node2D = node as Node2D
		if enemy.get("is_dead") == true:
			continue

		var dist := global_position.distance_to(enemy.global_position)
		if dist <= pull_radius:
			# Kiểm tra xem có bị tường ngăn cản không (Không tác động xuyên tường)
			if _is_blocked_by_wall(space_state, enemy.global_position):
				continue

			if not (enemy in affected_enemies):
				affected_enemies.append(enemy)

			# Tìm StatusEffectComponent trên quái
			var status_comp: StatusEffectComponent = enemy.get_node_or_null("StatusEffectComponent")
			if not status_comp:
				# Quái chưa có component thì tìm theo kiểu thuộc tính
				continue

			var is_boss: bool = status_comp.is_boss or enemy.is_in_group("boss")

			if is_boss:
				# Hiệu ứng với Boss:
				# - Miễn nhiễm hút và khống chế cứng
				# - Giảm 35% tốc độ di chuyển
				# - Boss vẫn di chuyển và tấn công bình thường
				status_comp.apply_slow(0.35, 0.25)
			else:
				# Hiệu ứng với Quái thường:
				# - Bị khống chế cứng (không thể tự di chuyển, tấn công hoặc dùng chiêu)
				status_comp.apply_hard_cc(0.2)

				# - Bị hút dần vào tâm lốc xoáy bằng va chạm vật lý (không dịch chuyển, không kéo xuyên tường)
				var to_center := (global_position - enemy.global_position).normalized()
				var current_pull := Vector2.ZERO
				if dist > 8.0:
					current_pull = to_center * clampf(pull_speed * (dist / 50.0), 75.0, pull_speed)
				else:
					current_pull = to_center * (dist * 6.0)
				status_comp.apply_pull(current_pull)

# Gây sát thương mỗi đợt (4 đợt, mỗi đợt 15 dmg)
func _process_damage_tick() -> void:
	var enemies := get_tree().get_nodes_in_group("enemies")
	var space_state := get_world_2d().direct_space_state

	# Danh sách bảo đảm mỗi mục tiêu chỉ nhận tối đa một hit mỗi đợt
	var hit_this_tick: Array[Node2D] = []

	for node in enemies:
		if not is_instance_valid(node) or not (node is Node2D):
			continue
		var enemy: Node2D = node as Node2D
		if enemy in hit_this_tick or enemy.get("is_dead") == true:
			continue

		var dist := global_position.distance_to(enemy.global_position)
		if dist <= damage_radius:
			# Kiểm tra tường ngăn cách
			if _is_blocked_by_wall(space_state, enemy.global_position):
				continue

			hit_this_tick.append(enemy)

			if enemy.has_method("take_damage"):
				# Sát thương lốc xoáy: truyền Vector2.ZERO để không đẩy văng quái ra khỏi tâm lốc!
				enemy.take_damage(damage_per_tick, Vector2.ZERO)
				tick_hit.emit(enemy, damage_per_tick)

# Kiểm tra đường ngắm tia Raycast xem có chạm vào tường (Layer 1) không
func _is_blocked_by_wall(space_state: PhysicsDirectSpaceState2D, target_pos: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(global_position, target_pos)
	query.collision_mask = 1 # Layer 1 là tường và vật cản
	query.exclude = [self]
	var result := space_state.intersect_ray(query)
	return not result.is_empty()

# Kết thúc lốc xoáy an toàn
func _finish_cyclone() -> void:
	if not is_active:
		return
	is_active = false
	set_physics_process(false)

	# Giải phóng và khôi phục trạng thái cho tất cả quái vật bị ảnh hưởng
	for enemy in affected_enemies:
		if is_instance_valid(enemy):
			var status_comp: StatusEffectComponent = enemy.get_node_or_null("StatusEffectComponent")
			if status_comp:
				status_comp.remove_hard_cc()
				status_comp.remove_slow()

	cyclone_finished.emit()

	# Hiệu ứng nổ gió tan biến mượt mà
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.25)
	tween.finished.connect(queue_free)

func _draw() -> void:
	# (2026-12-21) Lúc thả chiêu vùng bung ra trong 0,25 giây (ease-out) thay vì hiện ngay.
	var g := 1.0 - pow(1.0 - clampf(elapsed_time / 0.25, 0.0, 1.0), 3.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(g, g))
	match style:
		"fire":
			_draw_fire()
			return
		"water":
			_draw_water()
			return
		"arrows":
			_draw_arrow_rain()
			return
		"rocks":
			_draw_rockfall()
			return
	_draw_storm()

# Bão Phong: vòng hút nét đứt xoay ngược chiều, vùng sát thương, nhiều lớp nhánh gió cuộn (dày ở gốc,
# mảnh ở ngọn), lá/bụi bị cuốn xoắn ốc vào tâm, mắt bão nhấp nháy.
func _draw_storm() -> void:
	var u := damage_radius / 64.0
	var color_blade := tint.lerp(Color.WHITE, 0.8)
	# 1. Vòng hút: 16 đoạn nét đứt quay ngược chiều lốc.
	for i in 16:
		var a0 := -current_rotation * 0.25 + i * TAU / 16.0
		draw_arc(Vector2.ZERO, pull_radius, a0, a0 + TAU / 32.0, 4, Color(tint.r, tint.g, tint.b, 0.35), 1.0)
	# 2. Vùng sát thương: nền nhạt, viền, gợn sóng lan vào tâm.
	draw_circle(Vector2.ZERO, damage_radius, Color(tint.r, tint.g, tint.b, 0.1))
	draw_arc(Vector2.ZERO, damage_radius, 0, TAU, 36, Color(tint.r, tint.g, tint.b, 0.45), 1.5)
	var ripple := 1.0 - fposmod(elapsed_time * 1.6, 1.0)
	draw_arc(Vector2.ZERO, damage_radius * ripple, 0, TAU, 28, Color(tint.r, tint.g, tint.b, 0.3 * (1.0 - ripple)), 1.0)
	# 3. Nhánh gió: 2 lớp (lớp trong quay nhanh hơn), mỗi nhánh xoắn và thuôn dần.
	for layer in 2:
		var arm_len := damage_radius * (1.12 - layer * 0.4)
		var spin := current_rotation * (1.0 + layer * 0.6)
		var arms := 4 + layer
		for i in arms:
			var base_angle := spin + float(i) * TAU / float(arms) + layer * 0.4
			var prev := Vector2.ZERO
			for s in range(1, 11):
				var t := float(s) / 10.0
				var angle := base_angle + t * 1.7
				var pt := Vector2(cos(angle), sin(angle)) * t * arm_len
				var alpha := (1.0 - t * 0.6) * (0.85 - layer * 0.25)
				draw_line(prev, pt, Color(color_blade.r, color_blade.g, color_blade.b, alpha), maxf(0.6, (2.6 - t * 1.8) * u * 1.3 - layer * 0.4))
				prev = pt
	# 4. Lá và bụi cuốn xoắn vào tâm (bán kính giảm dần, góc tăng dần, vòng lặp theo thời gian).
	for i in 10:
		var cyc := fposmod(elapsed_time * 0.9 + _hash(i, 9.0), 1.0)
		var r := pull_radius * (1.0 - cyc)
		var angle := _hash(i, 10.0) * TAU + cyc * 5.0 + current_rotation * 0.3
		var p := Vector2(cos(angle), sin(angle)) * r
		var leaf := Color(0.45, 0.75, 0.35, 0.9 * minf(1.0, cyc * 4.0) * (1.0 - cyc * 0.5)) if i % 3 == 0 else Color(color_blade.r, color_blade.g, color_blade.b, 0.7 * (1.0 - cyc))
		draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), leaf)
	# 5. Mắt bão.
	var pulse := 1.0 + 0.15 * sin(elapsed_time * 14.0)
	draw_circle(Vector2.ZERO, 5.0 * u * pulse, Color(0.95, 1.0, 1.0, 0.6))
	draw_circle(Vector2.ZERO, 2.5 * u + 0.5, Color.WHITE)

# --- (2026-12-01) Hình riêng cho vùng R của nhân vật gacha. Tọa độ giả ngẫu nhiên cố định theo chỉ số. ---

func _hash(i: int, salt: float) -> float:
	return fposmod(sin(float(i) * 12.9898 + salt * 78.233) * 43758.5453, 1.0)

func _spot(i: int) -> Vector2:
	var angle := _hash(i, 1.0) * TAU
	return Vector2(cos(angle), sin(angle)) * sqrt(_hash(i, 2.0)) * damage_radius * 0.9

# Lò Rèn Bùng Cháy: nền than đỏ, ngọn lửa bập bùng, tàn lửa bay lên.
func _draw_fire() -> void:
	draw_circle(Vector2.ZERO, damage_radius, Color(0.35, 0.08, 0.02, 0.35))
	draw_arc(Vector2.ZERO, damage_radius, 0, TAU, 32, Color(tint.r, tint.g, tint.b, 0.8), 2.0)
	for i in 14:
		var base := _spot(i)
		var height := 7.0 + 5.5 * absf(sin(elapsed_time * 9.0 + i))
		var w := 3.0 + _hash(i, 3.0) * 2.0
		draw_colored_polygon(PackedVector2Array([base + Vector2(-w, 0), base + Vector2(0, -height), base + Vector2(w, 0)]), Color(1.0, 0.45, 0.12, 0.85))
		draw_colored_polygon(PackedVector2Array([base + Vector2(-w * 0.5, 0), base + Vector2(0, -height * 0.55), base + Vector2(w * 0.5, 0)]), Color(1.0, 0.88, 0.35, 0.95))
	for i in 10:
		var rise := fposmod(elapsed_time * 28.0 + _hash(i, 4.0) * 28.0, 28.0)
		draw_circle(_spot(i + 20) - Vector2(0, rise), 1.5, Color(1.0, 0.7, 0.3, 1.0 - rise / 28.0))

# Suối Dược: mặt nước, gợn sóng lan, dấu cộng xanh bay lên (hồi máu).
func _draw_water() -> void:
	draw_circle(Vector2.ZERO, damage_radius, Color(tint.r, tint.g, tint.b, 0.22))
	draw_arc(Vector2.ZERO, damage_radius, 0, TAU, 36, Color(tint.r, tint.g, tint.b, 0.8), 2.0)
	for k in 3:
		var t := fposmod(elapsed_time * 0.7 + k / 3.0, 1.0)
		draw_arc(Vector2.ZERO, damage_radius * t, 0, TAU, 32, Color(0.85, 0.95, 1.0, 0.6 * (1.0 - t)), 1.5)
	for i in 8:
		var rise := fposmod(elapsed_time * 20.0 + _hash(i, 5.0) * 25.0, 25.0)
		var p := _spot(i) - Vector2(0, rise)
		var c := Color(0.45, 1.0, 0.55, 1.0 - rise / 25.0)
		draw_line(p + Vector2(-3, 0), p + Vector2(3, 0), c, 2.0)
		draw_line(p + Vector2(0, -3), p + Vector2(0, 3), c, 2.0)

# Mưa Tên: vòng ngắm trên đất, mũi tên cắm xuống liên tục.
func _draw_arrow_rain() -> void:
	draw_circle(Vector2.ZERO, damage_radius, Color(tint.r, tint.g, tint.b, 0.1))
	draw_arc(Vector2.ZERO, damage_radius, 0, TAU, 32, Color(tint.r, tint.g, tint.b, 0.7), 1.5)
	for i in 12:
		var cycle := 0.45
		var t := fposmod(elapsed_time + _hash(i, 6.0) * cycle, cycle) / cycle
		var target := _spot(i)
		if t < 0.7:
			var tip := target - Vector2(0, 35.0 * (1.0 - t / 0.7))
			draw_line(tip - Vector2(0, 10), tip, Color(0.62, 0.45, 0.25), 1.5)
			draw_colored_polygon(PackedVector2Array([tip + Vector2(0, 4), tip + Vector2(-2.5, -1), tip + Vector2(2.5, -1)]), Color(0.88, 0.9, 0.95))
		else:
			draw_line(target - Vector2(0, 6), target, Color(0.62, 0.45, 0.25), 1.5)
			draw_arc(target, 5.0 * (t - 0.7) / 0.3 + 1.0, 0, TAU, 10, Color(tint.r, tint.g, tint.b, 0.7), 1.0)

# Lở Đá: bóng tối trên đất, đá rơi xuống rồi vỡ bụi.
func _draw_rockfall() -> void:
	draw_circle(Vector2.ZERO, damage_radius, Color(0.25, 0.18, 0.1, 0.3))
	draw_arc(Vector2.ZERO, damage_radius, 0, TAU, 32, Color(tint.r, tint.g, tint.b, 0.8), 2.0)
	for i in 7:
		var cycle := 0.5
		var t := fposmod(elapsed_time + _hash(i, 7.0) * cycle, cycle) / cycle
		var target := _spot(i)
		var size := 3.5 + _hash(i, 8.0) * 3.0
		if t < 0.75:
			var k := t / 0.75
			draw_circle(target, size * k, Color(0, 0, 0, 0.25))
			var c := target - Vector2(0, 42.0 * (1.0 - k))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-size, 0), c + Vector2(-size * 0.5, -size), c + Vector2(size * 0.6, -size * 0.8), c + Vector2(size, size * 0.2), c + Vector2(0, size * 0.8)]), Color(0.55, 0.45, 0.35))
		else:
			var d := (t - 0.75) / 0.25
			for j in 4:
				var dir := Vector2.RIGHT.rotated(j * TAU / 4.0 + 0.6)
				draw_circle(target + dir * 6.0 * d, 2.0 * (1.0 - d) + 0.5, Color(0.7, 0.6, 0.45, 1.0 - d))
