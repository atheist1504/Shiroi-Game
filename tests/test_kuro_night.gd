extends SceneTree

# (2026-12-21) Đêm Kuro: đêm của mỗi ngày thứ 7 rừng tối hẳn, quầng sáng nhỏ lại, nhãn "Đêm Kuro",
# bóng người không hiện, người giữ đèn nhắc kiêng vào rừng.
var _passed := 0
var _total := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	await physics_frame
	scene.get_node("FirstNight").call("skip_night")
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
	scene.get_node("BaseRaid").process_mode = Node.PROCESS_MODE_DISABLED
	var player: Node2D = scene.get_node("Player")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	var world_state := root.get_node("WorldState")
	var clock := root.get_node("WorldClock")
	var day_night: Node = scene.get_node("DayNight")
	var moon: Node2D = scene.get_node("MoonForest")
	var narrative: CanvasLayer = scene.get_node("NarrativeUI")
	await _frames(5)

	_set_day(world_state, clock, day_night, 6, 0.7)
	await _frames(3)
	_check(day_night.get_day_number() == 6 and day_night.is_night() and not day_night.is_kuro_night(), "Đêm ngày 6 là đêm thường")
	_check(day_night.days_until_kuro() == 1, "Còn 1 ngày tới đêm Kuro")
	_check(moon.get_ghost("sweeper").visible, "Đêm thường có bóng người")
	var normal_scale: float = (day_night.get("_light") as PointLight2D).texture_scale
	var normal_color: Color = day_night.get_sky_color()

	_set_day(world_state, clock, day_night, 7, 0.3)
	await _frames(3)
	_check(day_night.is_kuro_day() and not day_night.is_kuro_night() and day_night.get_period_name() == "Sáng", "Ban ngày ngày 7 vẫn là Sáng")
	root.get_node("QuestManager").get("_quest_status")[&"moon_02_keeper"] = 4
	moon.talk_to_keeper()
	_check(str(narrative.get("_pages")[0]["text"]).contains("Đêm nay là đêm Kuro"), "Ngày có đêm Kuro: người giữ đèn nhắc đừng vào rừng")
	narrative.call("finish")
	await _frames(3)

	_set_day(world_state, clock, day_night, 7, 0.7)
	await _frames(3)
	_check(day_night.is_kuro_night() and day_night.get_period_name() == "Đêm Kuro", "Đêm ngày 7 là đêm Kuro")
	_check(str((day_night.get("_label") as Label).text).contains("Đêm Kuro"), "Nhãn ghi Đêm Kuro")
	var kuro_color: Color = day_night.get_sky_color()
	_check(kuro_color.v < normal_color.v, "Trời đêm Kuro tối hơn đêm thường")
	var light := day_night.get("_light") as PointLight2D
	_check(light != null and light.texture_scale < normal_scale, "Quầng sáng quanh nhân vật nhỏ lại")
	_check(not moon.get_ghost("sweeper").visible and not moon.get_ghost("child").visible, "Đêm Kuro không có bóng người")
	_check(not moon.observe_ghost("sweeper"), "Đêm Kuro không quan sát được bóng")
	_check(day_night.get_enemy_damage_multiplier() == 1.5 and day_night.get_enemy_toughness() == 1.3, "Quái đêm Kuro đánh gấp rưỡi ban ngày, trâu hơn 30%")

	_set_day(world_state, clock, day_night, 14, 0.7)
	await _frames(3)
	_check(day_night.is_kuro_night(), "Đêm ngày 14 cũng là đêm Kuro")
	_set_day(world_state, clock, day_night, 8, 0.7)
	await _frames(3)
	_check(not day_night.is_kuro_night() and moon.get_ghost("sweeper").visible, "Đêm ngày 8 bóng người quay lại")
	_finish()

func _set_day(world_state: Node, clock: Node, day_night: Node, day: int, phase: float) -> void:
	world_state.set_flag(day_night.CYCLE_FLAG, float(clock.get_time()) - (float(day - 1) + phase) * day_night.DAY_LENGTH)

func _frames(count: int) -> void:
	for i in count:
		await process_frame

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: ", description)
	else:
		print("FAIL: ", description)

func _finish() -> void:
	print("Kuro night checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)
