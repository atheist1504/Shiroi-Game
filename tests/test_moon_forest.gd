extends SceneTree

# (2026-12-21) Chuỗi Rừng Nguyệt Ảnh (docs/NHIEM_VU.md): bóng người chỉ hiện ban đêm, người giữ đèn, ba cái bóng,
# quái canh giữ không rời đài đá, nghi thức nhận Lưu Ảnh (Q hồi máu, chờ 60 giây), đối chiếu trên đài.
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
	await physics_frame
	var first_night := scene.get_node_or_null("FirstNight")
	if first_night:
		first_night.call("skip_night")
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
		node.global_position = Vector2(100, 100)
	scene.get_node("BaseRaid").process_mode = Node.PROCESS_MODE_DISABLED
	var player: Node2D = scene.get_node("Player")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	var quests := root.get_node("QuestManager")
	var world_state := root.get_node("WorldState")
	var clock := root.get_node("WorldClock")
	var day_night: Node = scene.get_node("DayNight")
	var narrative: CanvasLayer = scene.get_node("NarrativeUI")
	var moon: Node2D = scene.get_node("MoonForest")
	await _frames(5)

	_check(quests.get_quest_status(&"moon_01_light") == 0, "Chưa có Trại: chuỗi Nguyệt Ảnh còn khóa")
	# (2026-12-26) Chưa tới nhiệm vụ thì không bấm F được, chỉ ghi việc phải làm trước.
	var statuses: Dictionary = quests.get("_quest_status")
	var first_night_status: int = statuses[&"sys_00_first_night"]
	statuses[&"sys_00_first_night"] = 4
	statuses[&"sys_01_arrival"] = 3
	_check(moon.get_lock_text({"kind": "keeper"}) == "Cần nhận thưởng nhiệm vụ: Người Đến Sau", "Quên nhận thưởng thì nhắc nhận thưởng")
	statuses[&"sys_01_arrival"] = 0
	statuses[&"sys_00_first_night"] = first_night_status
	quests.call("_unlock_followups", &"sys_01_arrival")
	var hero: Node2D = scene.get_node("Player")
	var stood := hero.global_position
	hero.global_position = moon.get_keeper().global_position + Vector2(10, 0)
	await _frames(2)
	_check(moon.get("_prompt").text == "Người giữ đèn\nCần làm nhiệm vụ: Ánh Sáng Không Có Nguồn", "Người giữ đèn: ghi nhiệm vụ cần làm, không có [F]")
	var press := InputEventKey.new()
	press.physical_keycode = KEY_F
	press.pressed = true
	moon.call("_unhandled_input", press)
	moon.talk_to_keeper()
	_check(not narrative.visible, "Bấm F chưa nói chuyện được")
	_check(moon.get_altar_hint() == "Đài đá đón trăng\nCần làm nhiệm vụ: Ánh Sáng Không Có Nguồn", "Đài đá cũng ghi nhiệm vụ cần làm")
	hero.global_position = stood
	_check(quests.get_quest_status(&"moon_01_light") == 2, "Có Trại: nhiệm vụ 1 tự nhận")

	_set_phase(world_state, clock, day_night, 0.1)
	await _frames(3)
	_check(not moon.get_ghost("sweeper").visible and not moon.observe_ghost("sweeper"), "Ban ngày không có bóng người, không quan sát được")
	_check(moon.get_keeper() != null and moon.get_altar() != null, "Có người giữ đèn và đài đá")

	_set_phase(world_state, clock, day_night, 0.65)
	await _frames(3)
	_check(moon.get_ghost("sweeper").visible and moon.get_ghost("child").visible, "Ban đêm bóng người hiện ra")
	_check(not moon.observe_ghost("child") and moon.get_lock_text({"kind": "ghost", "id": "child"}).begins_with("Cần làm nhiệm vụ") and moon.get_lock_text({"kind": "ghost", "id": "sweeper"}) == "", "Chỉ xem được bóng của nhiệm vụ đang làm")
	_check(moon.observe_ghost("sweeper") and narrative.visible, "Quan sát người quét sân: hiện màn chữ")
	await _close(narrative)
	_check(quests.get_quest_status(&"moon_01_light") == 4 and quests.get_quest_status(&"moon_02_keeper") == 2, "Nhiệm vụ 1 tự trả, nhiệm vụ 2 mở")

	moon.talk_to_keeper()
	_check(narrative.visible and narrative.get("_pages").size() == 4, "Người giữ đèn nói 4 câu")
	await _close(narrative)
	_check(quests.get_quest_status(&"moon_02_keeper") == 4 and quests.get_quest_status(&"moon_03_shadows") == 2, "Nhiệm vụ 2 xong, nhiệm vụ 3 mở")

	moon.observe_ghost("merchant")
	await _close(narrative)
	moon.observe_ghost("merchant")
	await _close(narrative)
	_check(int(quests.get("_quest_progress")[&"moon_03_shadows"]["watch_three"]) == 1, "Xem một bóng hai lần chỉ tính một")
	moon.observe_ghost("child")
	await _close(narrative)
	moon.observe_ghost("student")
	await _close(narrative)
	_check(quests.get_quest_status(&"moon_03_shadows") == 4 and quests.get_quest_status(&"moon_04_altar") == 2, "Đủ ba bóng: nhiệm vụ 3 xong, nhiệm vụ 4 mở")
	_check(moon.get_altar_hint().contains("hạ quái canh giữ"), "Nhiệm vụ 4: chữ ở đài nhắc hạ quái canh giữ")

	await _frames(3)
	var guardian: Node2D = moon.get_guardian()
	_check(guardian != null and guardian.get("enemy_id") == &"altar_guardian" and guardian.is_in_group("no_save"), "Quái canh giữ xuất hiện ở đài đá, không lưu vào save")
	_check(guardian != null and guardian.global_position.distance_to(moon.get_altar().global_position) < 60.0, "Quái canh giữ đứng sát đài")
	# Người chơi ra xa ngoài bán kính giữ chỗ: quái quay về đài chứ không đuổi theo.
	guardian.set("player_ref", player)
	var home: Vector2 = guardian.get("_home_position")
	guardian.global_position = home + Vector2(60, 0)
	player.global_position = home + Vector2(400, 0)
	var velocity: Vector2 = guardian.call("_process_chase")
	_check(velocity.x < 0.0, "Người chơi ra xa: quái canh giữ quay về đài")
	player.global_position = home + Vector2(100, 0)
	velocity = guardian.call("_process_chase")
	_check(velocity.x > 0.0, "Người chơi gần đài: quái đuổi")

	guardian.call("_die")
	await _frames(3)
	_check(narrative.visible and str(narrative.get("_pages")[2]["text"]).contains("Lưu Ảnh"), "Hạ quái canh giữ: nghi thức, Hệ thống ghi nhận Lưu Ảnh")
	await _close(narrative)
	_check(moon.has_skill() and quests.get_quest_status(&"moon_04_altar") == 4 and quests.get_quest_status(&"moon_05_moment") == 2, "Nhận Lưu Ảnh, nhiệm vụ 5 mở")
	_check(moon.get_altar_hint().contains("Lưu Ảnh"), "Nhiệm vụ 5: chữ ở đài nhắc dùng Lưu Ảnh")
	_check(scene.get_node("MoonForest").get_node_or_null("RitualGhost") != null, "Bóng người chữa thương hiện trên đài")
	await _frames(3)
	_check(moon.get_guardian() == null, "Nhiệm vụ 4 xong thì không tạo lại quái canh giữ")

	scene.get_node("PartyUI").call("_refresh_hud")
	var q_slot: Dictionary = _q_slot(scene)
	_check(not q_slot.is_empty() and (q_slot["root"] as Control).visible and str((q_slot["key"] as Label).text) == "Q", "HUD hiện ô Q ở thẻ người ra sân")
	# Q: Lưu Ảnh hồi máu, có thời gian chờ.
	player.global_position = home + Vector2(300, 0)
	player.set("current_health", 20.0)
	var max_hp := float(player.get("max_health"))
	var skill := player.get_node("SkillComponent")
	skill.current_energy = 10.0
	_check(moon.use_luu_anh() and is_equal_approx(float(player.get("current_health")), 20.0 + max_hp * moon.HEAL_RATIO), "Q hồi 50% máu")
	_check(is_equal_approx(moon.HEAL_RATIO, 0.5) and is_equal_approx(skill.current_energy, 60.0), "Q hồi 50% Năng lượng")
	_check(is_equal_approx(moon.cooldown_left(), moon.COOLDOWN), "Lưu Ảnh chờ 60 giây")
	var hp := float(player.get("current_health"))
	moon.use_luu_anh()
	_check(is_equal_approx(float(player.get("current_health")), hp), "Đang chờ thì không hồi thêm")
	_check(quests.get_quest_status(&"moon_05_moment") == 2, "Dùng xa đài thì chưa đối chiếu")
	scene.get_node("PartyUI").call("_refresh_hud")
	_check(str((q_slot["cd"] as Label).text) == "60" or str((q_slot["cd"] as Label).text) == "59", "Ô Q ghi số giây chờ")

	moon.set("_cooldown_left", 0.0)
	player.global_position = moon.get_altar().global_position
	moon.use_luu_anh()
	await _frames(3)
	_check(narrative.visible and str(narrative.get("_pages")[2]["text"]).contains("Thời điểm: không xác định"), "Dùng Lưu Ảnh trên đài ban đêm: đối chiếu")
	await _close(narrative)
	_check(quests.get_quest_status(&"moon_05_moment") == 4, "Nhiệm vụ 5 xong")
	moon.talk_to_keeper()
	_check(str(narrative.get("_pages")[0]["text"]).contains("Đêm Kuro, trong rừng không có bóng nào"), "Người giữ đèn nói câu mới sau chuỗi")
	await _close(narrative)

	# (2026-12-21) Lựa chọn: để các bóng ở lại hay tiễn đi.
	_check(moon.needs_ghost_choice(), "Bỏ qua trang chọn thì vẫn còn phải chọn")
	_check(moon._nearest_target(player).get("kind") == "altar", "Đứng trên đài ban đêm: [F] quyết định về các bóng")
	narrative.call("play", [moon.CHOICE_PAGE] as Array[Dictionary])
	await _frames(2)
	narrative.call("advance")
	_check(narrative.call("is_choosing"), "Trang chọn không bỏ qua bằng Space")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_1
	key.pressed = true
	narrative.call("_unhandled_input", key)
	await _frames(2)
	_check(moon.get_ghost_choice() == "keep", "Bấm 1: để các bóng ở lại")
	await _close(narrative)
	moon.call("_process", 0.0)
	_check((moon.get_ghost("child") as Node2D).visible and moon.observe_ghost("child"), "Ở lại: đêm vẫn thấy và quan sát được bóng")
	await _close(narrative)
	_check(not moon.choose_ghost_fate(false), "Đã chọn thì không đổi được")
	var truths_before: int = scene.get_node("QuestJournal").get_unlocked_truths().size()

	world_state.set_flag(moon.CHOICE_FLAG, "")
	narrative.call("play", [moon.CHOICE_PAGE] as Array[Dictionary])
	await _frames(2)
	narrative.call("choose", 1)
	await _frames(2)
	_check(moon.ghosts_released() and str(narrative.get("_pages")[3]["text"]).contains("Đã xóa"), "Chọn tiễn đi: các bóng làm nốt việc rồi tan")
	await _close(narrative)
	moon.call("_process", 0.0)
	_check(not (moon.get_ghost("child") as Node2D).visible and not moon.observe_ghost("child"), "Tiễn đi: đêm không còn bóng")
	_check(scene.get_node("QuestJournal").get_unlocked_truths().size() == truths_before + 1, "Tiễn đi: Sổ Sự Thật thêm một mảnh")
	moon.talk_to_keeper()
	_check(str(narrative.get("_pages")[0]["text"]).contains("rừng yên quá"), "Người giữ đèn nhận ra rừng khác đi")
	await _close(narrative)

	world_state.set_flag(moon.SKILL_FLAG, false)
	moon.set("_cooldown_left", 0.0)
	_check(not moon.use_luu_anh(), "Chưa có Lưu Ảnh thì Q không làm gì")
	scene.get_node("PartyUI").call("_refresh_hud")
	_check(not (q_slot["root"] as Control).visible, "Chưa có Lưu Ảnh thì không có ô Q")
	_finish()

# Ô Q trên thẻ người ra sân (party_ui.gd).
func _q_slot(scene: Node) -> Dictionary:
	var rows: Node = scene.get_node("PartyUI").get("_hud_rows")
	var active: int = root.get_node("PartyManager").get_active_slot()
	for line in rows.get_children():
		if line.has_meta("parts") and line.get_index() == active:
			return line.get_meta("parts")["q"]
	return {}

func _close(narrative: CanvasLayer) -> void:
	if narrative.visible:
		narrative.call("finish")
	await _frames(3)

func _set_phase(world_state: Node, clock: Node, day_night: Node, phase: float) -> void:
	world_state.set_flag(day_night.CYCLE_FLAG, float(clock.get_time()) - phase * day_night.DAY_LENGTH)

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
	print("Moon forest checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)
