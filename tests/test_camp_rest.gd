extends SceneTree

# (2026-12-26) Nghỉ ở đống lửa Trại: nhảy tới tối/sáng, bị đánh thức khi sắp có đợt quái, chặn khi nguy hiểm.
var _passed := 0
var _total := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 5:
		await process_frame
	var world := root.get_node("WorldState")
	var clock := root.get_node("WorldClock")
	var base := root.get_node("BaseManager")
	var rest: Node2D = scene.get_node("CampRest")
	var day_night: Node = scene.get_node("DayNight")
	var narrative: Node = scene.get_node("NarrativeUI")
	var raids: Node = scene.get_node("BaseRaid")
	var player: Node2D = scene.get_node("Player")
	raids.process_mode = Node.PROCESS_MODE_DISABLED
	player.process_mode = Node.PROCESS_MODE_DISABLED
	for enemy in get_nodes_in_group("enemies"):
		enemy.process_mode = Node.PROCESS_MODE_DISABLED
		if enemy.global_position.distance_to(base.CAMP_CENTER) < 400.0:
			enemy.global_position += Vector2(0, 3000)
	player.global_position = base.CAMP_CENTER + Vector2(0, 30)
	_check(not rest.is_available(), "Chưa qua đêm đầu, chưa có Trại: không có chữ nghỉ")

	root.get_node("QuestManager").get("_quest_status")[&"sys_00_first_night"] = 4
	base.unlock_base_for_debug()
	_set_day(world, clock, day_night, 2, 0.2)
	await process_frame
	await process_frame
	_check(day_night.is_active() and base.is_base_unlocked(), "Đã có Trại, chu kỳ ngày đêm chạy")
	scene.get_node("WanderingMerchant").visible = false
	_check(rest.is_available() and rest.get_block_reason() == "", "Đứng cạnh đống lửa thì nghỉ được")
	rest.call("_process", 0.0)
	_check(rest.get("_prompt").text == "[F] Nghỉ ở đống lửa", "Có chữ [F] Nghỉ ở đống lửa")

	# --- Bấm F, chọn, màn hình tối rồi sáng ---
	var press := InputEventKey.new()
	press.physical_keycode = KEY_F
	press.pressed = true
	rest.call("_unhandled_input", press)
	_check(narrative.is_choosing() and narrative.get("_pages")[0]["choices"] == ["Nghỉ tới tối", "Nghỉ tới sáng", "Thôi"], "Bấm F hiện ba lựa chọn")
	narrative.choose(2)
	await process_frame
	_check(not narrative.visible and not rest.is_resting and not paused and not day_night.is_night(), "Chọn Thôi thì không có gì đổi")
	rest.open_choices()
	narrative.choose(0)
	await create_timer(1.4).timeout
	_check(day_night.is_night() and day_night.get_day_number() == 2 and day_night.get_phase() < day_night.NIGHT_AT + 0.01, "Nghỉ tới tối: tới đúng đầu đêm cùng ngày")
	_check(not narrative.visible and not paused and not rest.is_resting and not rest.get("_fade").visible, "Nghỉ xong màn hình sáng lại, chơi tiếp được")
	rest.open_choices()
	_check(narrative.get("_pages")[0]["choices"] == ["Nghỉ tới sáng", "Thôi"], "Ban đêm chỉ còn nghỉ tới sáng")
	narrative.choose(1)
	_check(not narrative.visible, "Chọn Thôi thì màn chữ đóng")
	await process_frame
	_check(rest.rest_until("morning") and day_night.get_day_number() == 3 and day_night.get_phase() < 0.01, "Nghỉ tới sáng: sang đầu ngày sau")

	# --- Giới hạn hai lượt, tính theo thời gian chơi thật ---
	_check(rest.get_turns_left() == 0 and rest.get_block_reason().begins_with("Đã nghỉ đủ 2 lượt"), "Nghỉ hai lần (tới tối, tới sáng) là hết lượt dù đã sang ngày mới: %s" % rest.get_block_reason())
	var saved: Dictionary = JSON.parse_string(JSON.stringify(world.to_dict()))
	world.set_flag(rest.STATE_FLAG, {})
	world.load_from_dict(saved)
	_check(rest.get_turns_left() == 0, "Tải save vẫn nhớ đã hết lượt")
	clock.advance(700.0)
	_check(rest.get_turns_left() == 0, "Chơi chưa đủ một ngày thì chưa hồi lượt")
	clock.advance(30.0)
	_check(rest.get_turns_left() == 2, "Chơi thật đủ 12 phút thì hồi lượt")

	# --- Đêm Kuro báo trước ---
	_set_day(world, clock, day_night, 7, 0.2)
	rest.open_choices()
	_check(str(narrative.get("_pages")[0]["text"]).contains("Đêm nay là đêm Kuro"), "Ngày có đêm Kuro thì báo trước")
	narrative.choose(2)
	await process_frame

	# --- Đợt quái đánh Trại ---
	_set_day(world, clock, day_night, 8, 0.2)
	world.set_flag(raids.FLAG_NEXT_AT, float(clock.get_time()) + 100.0)
	_check(not rest.rest_until("night") and absf(raids.get_seconds_until_raid() - raids.WARN_BEFORE) < 1.0 and not day_night.is_night(), "Sắp có đợt quái thì bị đánh thức trước 30 giây")
	_check(rest.get_turns_left() == 1, "Bị đánh thức: mất một lượt đã chọn")
	world.set_flag(raids.FLAG_NEXT_AT, float(clock.get_time()) + 100.0)
	rest.rest_until("night")
	_check(rest.get_turns_left() == 1, "Nghỉ tiếp tới mốc cũ thì không mất thêm lượt")
	world.set_flag(raids.FLAG_NEXT_AT, -1.0)
	_check(rest.rest_until("night") and day_night.is_night() and rest.get_turns_left() == 1, "Đánh xong nghỉ tiếp thì tới được tối")
	rest.rest_until("morning")
	_check(rest.get_turns_left() == 0, "Lượt thứ hai: tới sáng")
	world.set_flag(raids.FLAG_NEXT_AT, float(clock.get_time()) + 20.0)
	_check(rest.get_block_reason().begins_with("Quái sắp kéo tới"), "Sắp bị tấn công thì chưa nghỉ được")
	world.set_flag(raids.FLAG_ACTIVE, true)
	_check(rest.get_block_reason().begins_with("Trại đang bị tấn công"), "Đang bị tấn công thì chưa nghỉ được")
	world.set_flag(raids.FLAG_ACTIVE, false)
	world.set_flag(raids.FLAG_NEXT_AT, -1.0)
	var enemy: Node2D = get_nodes_in_group("enemies")[0]
	enemy.global_position = base.CAMP_CENTER + Vector2(120, 0)
	_check(rest.get_block_reason().begins_with("Có quái ở gần"), "Có quái ở gần thì chưa nghỉ được")
	rest.call("_unhandled_input", press)
	_check(not narrative.visible, "Bị chặn thì bấm F không mở bảng")
	player.global_position = base.CAMP_CENTER + Vector2(0, 120)
	_check(not rest.is_available(), "Đi xa đống lửa thì hết chữ")
	print("Camp rest checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)

func _set_day(world: Node, clock: Node, day_night: Node, day: int, phase: float) -> void:
	world.set_flag(day_night.CYCLE_FLAG, float(clock.get_time()) - (day - 1 + phase) * day_night.DAY_LENGTH)

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: " + description)
	else:
		printerr("FAIL: " + description)
