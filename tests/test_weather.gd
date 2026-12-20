extends SceneTree

# Bão (2026-12-20): ngày có bão quay theo số ngày, bão từ 30% ngày kéo dài 150 giây giờ game,
# mưa + mép tối, người chơi chậm x0,85; tính từ giờ game nên tải save giữa bão vẫn đúng.

var _passed := 0
var _total := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await _frames(3)
	var weather: Node2D = scene.get_node_or_null("Weather")
	_check(weather != null, "Có nút Weather trong main.tscn")
	var clock := root.get_node("WorldClock")
	var world_state := root.get_node("WorldState")
	var day_night: Node = scene.get_node("DayNight")
	var player: CharacterBody2D = scene.get_node("Player")
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
	scene.get_node("BaseRaid").process_mode = Node.PROCESS_MODE_DISABLED

	# Tỉ lệ ngày có bão quanh 25%, cùng ngày luôn cùng kết quả.
	var storm_days: Array[int] = []
	for day in range(1, 201):
		if weather.happens_on(day):
			storm_days.append(day)
	_check(storm_days.size() >= 30 and storm_days.size() <= 70, "Khoảng 25%% số ngày có bão (%d/200)" % storm_days.size())
	_check(weather.happens_on(storm_days[0]) and weather.happens_on(storm_days[0]), "Cùng một ngày luôn cùng kết quả")
	var calm_day := 1
	while weather.happens_on(calm_day):
		calm_day += 1

	# Qua đêm đầu: chu kỳ chạy. Đi tới buổi trưa một ngày không bão.
	scene.get_node("FirstNight").call("skip_night")
	day_night.set("_check_left", 0.0)
	await _frames(3)
	var length: float = day_night.DAY_LENGTH
	_goto(clock, day_night, calm_day, 0.35)
	await _frames(3)
	_check(not weather.is_storm() and not weather.visible, "Ngày không bão: trời quang")
	_check(is_equal_approx(weather.get_move_speed_multiplier(), 1.0), "Không bão: tốc độ thường")
	var calm_speed := await _walk_speed(player)

	# Ngày có bão: trước 30% chưa có, 30% thì nổi bão.
	var storm_day: int = storm_days.filter(func(d: int) -> bool: return d > calm_day)[0]
	_goto(clock, day_night, storm_day, 0.25)
	await _frames(3)
	_check(not weather.is_storm(), "Ngày bão, trước giờ nổi bão thì chưa có")
	_goto(clock, day_night, storm_day, 0.32)
	await _frames(3)
	_check(weather.is_storm() and weather.visible and weather.get_node("StormDim").visible, "Tới giờ thì nổi bão: có mưa và mép tối")
	_check(is_equal_approx(weather.get_move_speed_multiplier(), 0.85), "Trong bão: hệ số tốc độ 0,85")
	_check(absf(weather.time_left() - (0.3 * length + 150.0 - 0.32 * length)) < 1.0, "Thời gian còn lại đúng")

	# Người chơi đi bộ thật chậm hơn trong bão (so với tốc độ đo ở ngày quang).
	var storm_speed := await _walk_speed(player)
	_check(calm_speed > 100.0 and absf(storm_speed / calm_speed - 0.85) < 0.03, "Đi bộ trong bão chậm còn 85%% (%.1f / %.1f)" % [storm_speed, calm_speed])

	# Lưu/tải giữa bão: bão vẫn còn (tính từ giờ game).
	var saved_clock: Dictionary = clock.to_dict()
	var saved_world: Dictionary = world_state.to_dict()
	clock.advance(length * 0.4)
	_check(not weather.is_storm(), "Chạy xa khỏi giờ bão thì hết bão")
	clock.load_from_dict(saved_clock)
	world_state.load_from_dict(saved_world)
	_check(weather.is_storm(), "Tải lại giữa bão thì bão vẫn còn")

	# Bão tan sau 150 giây, trước chiều tối.
	await _frames(2)
	clock.advance(weather.time_left() + 1.0)
	await _frames(3)
	_check(not weather.is_storm() and not weather.visible and day_night.get_period_name() == "Sáng", "Bão tan sau 150 giây, vẫn còn buổi sáng")
	_finish()

# Đặt đồng hồ tới phần `phase` của ngày `day` (theo mốc chu kỳ trong cờ).
func _goto(clock: Node, day_night: Node, day: int, phase: float) -> void:
	var start := float(root.get_node("WorldState").get_flag(day_night.CYCLE_FLAG, 0.0))
	var target := start + (day - 1 + phase) * float(day_night.DAY_LENGTH)
	clock.advance(target - float(clock.get_time()))

func _walk_speed(player: CharacterBody2D) -> float:
	Input.action_press("move_right")
	for i in 40:
		await physics_frame
	var speed := player.velocity.length()
	Input.action_release("move_right")
	for i in 20:
		await physics_frame
	return speed

func _frames(count: int) -> void:
	for _i in count:
		await process_frame

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: " + description)
	else:
		printerr("FAIL: " + description)

func _finish() -> void:
	print("%d/%d PASS" % [_passed, _total])
	quit(0 if _passed == _total else 1)
