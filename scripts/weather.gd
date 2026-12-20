extends Node2D

# (2026-12-20) Bão (mảng 6, sự kiện ngẫu nhiên "bão" trong lớp 7). Giả định của Claude, số liệu chưa hỏi:
# - Mỗi ngày của chu kỳ ngày đêm có STORM_CHANCE nổi bão (quay theo số ngày), từ START_PHASE của ngày,
#   kéo dài STORM_LENGTH giây giờ game (luôn xong trước chiều tối). Tính hoàn toàn từ giờ game và số ngày
#   nên không cần lưu gì: tải save giữa bão thì bão vẫn đúng chỗ.
# - Trong bão: mưa xiên và gió phủ màn hình, mép màn tối dần (tầm nhìn còn khoảng VIEW_RADIUS quanh
#   nhân vật), người chơi đi/chạy chậm còn PLAYER_SPEED_MULT. Bắt đầu và tan đều có thông báo.

const STORM_CHANCE: float = 0.25
const START_PHASE: float = 0.3
const STORM_LENGTH: float = 150.0
const PLAYER_SPEED_MULT: float = 0.85
const MONSTER_SPEED_MULT: float = 0.85 # (2026-12-20) quái cũng đi chậm trong bão (slime.gd)
const VIEW_RADIUS: float = 150.0
const DROP_COUNT: int = 170
const COVER_SIZE := Vector2(1400, 800) # đủ phủ màn ở mức zoom nhỏ nhất
const WIND := Vector2(-0.35, 1.0)
# (2026-12-20, giả định của Claude, docs/CAN_CU.md) Bão hư hại nhẹ công trình: cứ STORM_DAMAGE_INTERVAL giây giờ
# game của cơn bão, mọi công trình đã xây mất STORM_DAMAGE_RATIO máu tối đa, nhưng không xuống dưới
# STORM_DAMAGE_FLOOR máu tối đa (bão không phá sập). Mốc tính từ giờ game nên tải save giữa bão không trừ lại.
const STORM_DAMAGE_INTERVAL: float = 30.0
const STORM_DAMAGE_RATIO: float = 0.02
const STORM_DAMAGE_FLOOR: float = 0.5

var _was_active: bool = false
var _drops: PackedVector2Array = PackedVector2Array()
var _rng := RandomNumberGenerator.new()
var _dim: Sprite2D = null
var _damage_ticks_done: int = -1

func _ready() -> void:
	add_to_group("weather")
	z_index = 90
	_rng.seed = 2026
	for i in DROP_COUNT:
		_drops.append(Vector2(_rng.randf_range(-COVER_SIZE.x, COVER_SIZE.x) * 0.5, _rng.randf_range(-COVER_SIZE.y, COVER_SIZE.y) * 0.5))
	_dim = Sprite2D.new()
	_dim.name = "StormDim"
	_dim.texture = _make_dim_texture()
	_dim.scale = Vector2.ONE * COVER_SIZE.x / 256.0 # vuông để vùng sáng tròn đều
	_dim.visible = false
	add_child(_dim)
	visible = false

func _day_night() -> Node:
	return get_tree().get_first_node_in_group("day_night")

func _now() -> float:
	var clock := get_node_or_null("/root/WorldClock")
	return float(clock.call("get_time")) if clock else 0.0

func happens_on(day: int) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("storm_%d" % day)
	return rng.randf() < STORM_CHANCE

# Giây giờ game còn lại của cơn bão đang diễn ra; 0 nếu không có bão.
func time_left() -> float:
	var day_night := _day_night()
	if not day_night or not bool(day_night.call("is_active")):
		return 0.0
	if not happens_on(int(day_night.call("get_day_number"))):
		return 0.0
	var into_day := float(day_night.call("get_phase")) * float(day_night.get("DAY_LENGTH"))
	var start := START_PHASE * float(day_night.get("DAY_LENGTH"))
	if into_day < start or into_day >= start + STORM_LENGTH:
		return 0.0
	return start + STORM_LENGTH - into_day

# Số mốc hư hại đã qua trong cơn bão đang diễn ra (0 lúc bão vừa nổi).
func _storm_tick() -> int:
	return int(floor((STORM_LENGTH - time_left()) / STORM_DAMAGE_INTERVAL))

# Trừ máu nhẹ mọi công trình đã xây, giữ tối thiểu STORM_DAMAGE_FLOOR. Trả số công trình bị trừ.
func damage_buildings() -> int:
	var count := 0
	for node in get_tree().get_nodes_in_group("placed_buildings"):
		var building := node as BaseBuilding
		if not building or building.is_preview or building.is_queued_for_deletion():
			continue
		var floor_health := building.max_health * STORM_DAMAGE_FLOOR
		var amount := minf(building.max_health * STORM_DAMAGE_RATIO, building.current_health - floor_health)
		if amount <= 0.0:
			continue
		building.take_damage(amount)
		count += 1
	if count > 0 and _damage_ticks_done == 1:
		var notifications := get_node_or_null("/root/NotificationManager")
		if notifications:
			notifications.show_warning("Mưa gió làm hư hại nhẹ công trình trong Trại. Sửa bằng F khi tạnh.")
	return count

func is_storm() -> bool:
	return time_left() > 0.0

# Người chơi đọc mỗi khung vật lý (player.gd).
func get_move_speed_multiplier() -> float:
	return PLAYER_SPEED_MULT if is_storm() else 1.0

# Quái đọc mỗi khung vật lý (slime.gd).
func get_monster_speed_multiplier() -> float:
	return MONSTER_SPEED_MULT if is_storm() else 1.0

func _process(delta: float) -> void:
	var active := is_storm()
	if active != _was_active:
		_was_active = active
		_damage_ticks_done = _storm_tick() if active else -1
		var notifications := get_node_or_null("/root/NotificationManager")
		if notifications:
			if active:
				notifications.show_warning("Bão nổi lên: mưa gió làm chậm bước chân, tầm nhìn hẹp lại.")
			else:
				notifications.show_info("Bão đã tan.")
	visible = active
	_dim.visible = active
	if not active:
		return
	var tick := _storm_tick()
	if tick > _damage_ticks_done:
		_damage_ticks_done = tick
		damage_buildings()
	var camera := get_viewport().get_camera_2d()
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if camera:
		global_position = camera.get_screen_center_position()
	elif player:
		global_position = player.global_position
	# Vùng tối lấy tâm ở người chơi (camera có thể lệch khi rung màn).
	_dim.global_position = player.global_position if player else global_position
	var fall := WIND.normalized() * 520.0 * delta
	for i in _drops.size():
		var drop := _drops[i] + fall
		if drop.y > COVER_SIZE.y * 0.5:
			drop.y -= COVER_SIZE.y
		if drop.x < -COVER_SIZE.x * 0.5:
			drop.x += COVER_SIZE.x
		_drops[i] = drop
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-COVER_SIZE * 0.5, COVER_SIZE), Color(0.3, 0.36, 0.44, 0.28))
	var streak := WIND.normalized() * 12.0
	for drop in _drops:
		draw_line(drop, drop + streak, Color(0.8, 0.88, 0.98, 0.7), 1.0)

# Vòng tối: trong suốt ở giữa (VIEW_RADIUS), tối dần ra mép.
func _make_dim_texture() -> Texture2D:
	var gradient := Gradient.new()
	var clear_until := VIEW_RADIUS / (COVER_SIZE.x * 0.5)
	gradient.set_color(0, Color(0.08, 0.1, 0.14, 0.0))
	gradient.set_color(1, Color(0.08, 0.1, 0.14, 0.85))
	gradient.add_point(clear_until, Color(0.08, 0.1, 0.14, 0.0))
	gradient.add_point(minf(0.95, clear_until + 110.0 / (COVER_SIZE.x * 0.5)), Color(0.08, 0.1, 0.14, 0.8))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 256
	texture.height = 256
	return texture
