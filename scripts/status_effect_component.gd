extends Node2D

class_name StatusEffectComponent

signal cc_state_changed(is_cc: bool)
signal slow_state_changed(is_slowed: bool, multiplier: float)

@export var is_boss: bool = false

# Trạng thái khống chế cứng (Stun / Vortex CC)
var is_hard_cc: bool = false
var cc_timer: float = 0.0

# Vận tốc hút từ lốc xoáy
var pull_velocity: Vector2 = Vector2.ZERO
var pull_decay_rate: float = 600.0

# Trạng thái làm chậm
var is_slowed: bool = false
var slow_timer: float = 0.0
var slow_percent: float = 0.0 # Giá trị từ 0.0 đến 1.0 (ví dụ 0.35 = chậm 35%)

# (2026-12-26) Ấn của Lạc Nhi: nhận thêm sát thương (vulnerable), đánh yếu đi (weaken). Boss chỉ chịu một nửa.
var holy_timer: float = 0.0
var debuff_timer: float = 0.0
var vulnerable: float = 0.0
var weaken: float = 0.0
# (2026-12-27) Đang dính băng: chỉ đổi hình vẽ (tinh thể băng), làm chậm/choáng vẫn do hai trạng thái trên.
var ice_timer: float = 0.0
var frozen_timer: float = 0.0 # khối băng phủ quanh người
# Ấn nước: do chiêu và phép hệ Nước, phối hợp có Nước để lại; Kiếm Vũ của Sương Ly dùng ấn để đóng băng.
const WET_TIME := 8.0
var wet_timer: float = 0.0

func apply_ice(seconds: float, frozen: bool = false) -> void:
	ice_timer = maxf(ice_timer, seconds)
	if frozen:
		frozen_timer = maxf(frozen_timer, seconds)

func apply_wet(seconds: float) -> void:
	wet_timer = maxf(wet_timer, seconds)

func apply_holy(extra_taken: float, less_dealt: float, seconds: float) -> void:
	holy_timer = maxf(holy_timer, seconds)
	if extra_taken > 0.0 or less_dealt > 0.0:
		var share := 0.5 if is_boss else 1.0
		vulnerable = extra_taken * share
		weaken = less_dealt * share
		debuff_timer = maxf(debuff_timer, seconds)

func get_damage_taken_multiplier() -> float:
	return 1.0 + vulnerable if debuff_timer > 0.0 else 1.0

func get_damage_dealt_multiplier() -> float:
	return 1.0 - weaken if debuff_timer > 0.0 else 1.0

# Tham chiếu tới chủ thể
var owner_body: CharacterBody2D = null

func _ready() -> void:
	if get_parent() is CharacterBody2D:
		owner_body = get_parent() as CharacterBody2D

func _physics_process(delta: float) -> void:
	holy_timer = maxf(0.0, holy_timer - delta)
	debuff_timer = maxf(0.0, debuff_timer - delta)
	ice_timer = maxf(0.0, ice_timer - delta)
	frozen_timer = maxf(0.0, frozen_timer - delta)
	wet_timer = maxf(0.0, wet_timer - delta)
	# Cập nhật thời gian khống chế cứng
	if is_hard_cc:
		cc_timer -= delta
		if cc_timer <= 0.0:
			remove_hard_cc()

	# Cập nhật thời gian làm chậm
	if is_slowed:
		slow_timer -= delta
		if slow_timer <= 0.0:
			remove_slow()

	# Giảm dần vận tốc hút khi rời khỏi vùng gió
	if pull_velocity != Vector2.ZERO:
		pull_velocity = pull_velocity.move_toward(Vector2.ZERO, pull_decay_rate * delta)

	queue_redraw()

# Kiểm tra xem chủ thể có được phép hành động (di chuyển, tấn công, dùng chiêu) không
func can_act() -> bool:
	if is_boss:
		return true # Boss luôn được phép hành động và tấn công
	return not is_hard_cc

# Áp dụng khống chế cứng
func apply_hard_cc(duration: float) -> void:
	if is_boss:
		return # Boss miễn nhiễm hoàn toàn với khống chế cứng

	var was_cc := is_hard_cc
	is_hard_cc = true
	cc_timer = maxf(cc_timer, duration)

	if not was_cc:
		cc_state_changed.emit(true)

# Hủy khống chế cứng
func remove_hard_cc() -> void:
	if not is_hard_cc:
		return
	is_hard_cc = false
	cc_timer = 0.0
	cc_state_changed.emit(false)

# Áp dụng lực hút từ lốc xoáy (bảo đảm di chuyển bằng va chạm vật lý, không kéo xuyên tường)
func apply_pull(pull_vec: Vector2) -> void:
	if is_boss:
		return # Boss miễn nhiễm với lực hút
	pull_velocity = pull_vec

# Lấy vận tốc hút hiện tại để CharacterBody2D cộng vào velocity
func get_pull_velocity() -> Vector2:
	if is_boss:
		return Vector2.ZERO
	return pull_velocity

# Áp dụng làm chậm (không cộng dồn vô hạn)
func apply_slow(percent: float, duration: float) -> void:
	# percent tối đa 0.9 (giảm 90%), mặc định boss là 0.35 (35%)
	slow_percent = clampf(maxf(slow_percent, percent), 0.0, 0.9)
	slow_timer = maxf(slow_timer, duration)

	if not is_slowed:
		is_slowed = true
		slow_state_changed.emit(true, get_speed_multiplier())

# Hủy làm chậm và khôi phục tốc độ chính xác
func remove_slow() -> void:
	if not is_slowed:
		return
	is_slowed = false
	slow_timer = 0.0
	slow_percent = 0.0
	slow_state_changed.emit(false, 1.0)

# Hệ số tốc độ di chuyển hiện tại
func get_speed_multiplier() -> float:
	if is_slowed:
		return maxf(0.1, 1.0 - slow_percent)
	return 1.0

# Hiển thị hiệu ứng đồ họa nhẹ dạng pixel art quanh đầu quái
func _draw() -> void:
	if holy_timer > 0.0:
		var spin := Time.get_ticks_msec() / 400.0
		for i in 3:
			draw_circle(Vector2(0, 5) + Vector2(cos(spin + TAU * i / 3.0) * 10.0, sin(spin + TAU * i / 3.0) * 4.0), 1.3, Color(1.0, 0.9, 0.5, 0.9))
	if wet_timer > 0.0:
		var sway := Time.get_ticks_msec() / 500.0
		for i in 3:
			var at := Vector2(-7.0 + i * 7.0, -21.0 - 1.5 * sin(sway + i * 2.0))
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -4), at + Vector2(2, 0), at + Vector2(0, 2), at + Vector2(-2, 0)]), Color(0.35, 0.68, 1.0, 0.95))
			draw_rect(Rect2(at + Vector2(-1, -1), Vector2(1, 1)), Color(0.9, 0.97, 1.0))
	if ice_timer > 0.0 and (is_hard_cc or is_slowed):
		_draw_ice(is_hard_cc and frozen_timer > 0.0)
	if is_hard_cc and frozen_timer <= 0.0:
		# Vòng xoáy gió nhỏ trên đầu khi bị khống chế
		var center := Vector2(0, -22)
		var t := Time.get_ticks_msec() / 150.0
		var r := 7.0
		var p1 := center + Vector2(cos(t), sin(t) * 0.4) * r
		var p2 := center + Vector2(cos(t + PI), sin(t + PI) * 0.4) * r
		draw_circle(p1, 2.0, Color(0.4, 0.95, 0.85, 0.85))
		draw_circle(p2, 1.8, Color(0.85, 1.0, 0.95, 0.85))
	elif is_slowed and ice_timer <= 0.0:
		# Hiệu ứng làm chậm: vệt gió cyan dưới chân
		var foot_y := 6.0
		var t := Time.get_ticks_msec() / 200.0
		var offset_x := sin(t) * 4.0
		draw_line(Vector2(-8 + offset_x, foot_y), Vector2(8 + offset_x, foot_y), Color(0.3, 0.9, 0.8, 0.6), 1.5)

# Chậm vì băng: mảnh băng quanh chân. Đóng băng: thêm khối băng trong phủ quanh người.
func _draw_ice(frozen: bool) -> void:
	var fade := clampf(ice_timer / 0.3, 0.0, 1.0)
	if frozen:
		var block := PackedVector2Array([Vector2(-12, 8), Vector2(-14, -6), Vector2(-6, -17), Vector2(5, -18), Vector2(13, -8), Vector2(12, 8)])
		draw_colored_polygon(block, Color(0.6, 0.88, 1.0, 0.4 * fade))
		block.append(block[0])
		draw_polyline(block, Color(0.88, 0.97, 1.0, 0.9 * fade), 1.0)
		draw_line(Vector2(-8, -5), Vector2(-3, -12), Color(1, 1, 1, 0.8 * fade), 1.5)
	for i in 5:
		var x := -10.0 + i * 5.0
		var h := 5.0 + 3.0 * float((i * 2) % 3)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 2, 8), Vector2(x + signf(x) * 1.5, 8 - h), Vector2(x + 2, 8)]), Color(0.72, 0.92, 1.0, 0.9 * fade))
