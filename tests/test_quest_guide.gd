extends SceneTree

# (2026-12-25) Hướng dẫn nhiệm vụ: Theo dõi (dấu trên bản đồ, dòng nhắc), Gợi ý.
var _passed := 0
var _total := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 3:
		await process_frame
	var quests := root.get_node("QuestManager")
	var world := root.get_node("WorldState")
	var bus := root.get_node("EventBus")
	var journal: Node = scene.get_node("QuestJournal")
	var tracker: Node = scene.get_node("QuestTracker")
	var minimap: Node = scene.get_node("Minimap")
	var player: Node2D = scene.get_node("Player")
	player.process_mode = Node.PROCESS_MODE_DISABLED

	# --- Dữ liệu: nhiệm vụ nào cũng có gợi ý, dấu nằm đúng chỗ có quái / khu ---
	var no_hint: Array = []
	var wrong: Array = []
	for quest_id in quests.get_all_quest_ids():
		var definition: Dictionary = quests.get_quest_definition(quest_id)
		if str(definition.get("hint", "")).length() < 20:
			no_hint.append(quest_id)
		for objective in definition["objectives"]:
			var places: Array = objective.get("places", [])
			if places.is_empty():
				if not objective["type"] in ["gacha_pull", "first_night"]:
					wrong.append("%s thiếu chỗ" % objective["id"])
			elif not _places_fit(scene, objective, places):
				wrong.append(str(objective["id"]))
	_check(no_hint.is_empty(), "Mọi nhiệm vụ có gợi ý %s" % str(no_hint))
	_check(wrong.is_empty(), "Dấu theo dõi trùng với quái, khu, nhân vật thật %s" % str(wrong))

	# --- Chưa theo dõi thì không hiện gì ---
	await process_frame
	_check(quests.get_tracked_quest() == &"" and not tracker.visible and quests.get_tracked_places().is_empty(), "Chưa theo dõi: không có dòng nhắc, không có dấu")

	# --- Nút trong Nhật ký ---
	var statuses: Dictionary = quests.get("_quest_status")
	statuses[&"side_iron_vein"] = 2
	statuses[&"sys_04_survey"] = 2
	journal.set_journal_visible(true)
	journal.call("_select_quest", &"side_iron_vein")
	var track: Button = journal.get("_track_button")
	var hint_label: Label = journal.get("_hint_label")
	_check(track.is_visible_in_tree() and track.text == "Theo dõi", "Có nút Theo dõi")
	_check(hint_label.is_visible_in_tree() and hint_label.text.contains("Qua cầu phía đông"), "Chưa xong thì gợi ý hiện sẵn")
	bus.item_collected.emit(&"iron_ore", 1)
	_check(hint_label.visible, "Tiến độ đổi thì gợi ý vẫn hiện")
	journal.call("_select_quest", &"sys_04_survey")
	_check(hint_label.visible and not hint_label.text.contains("Qua cầu phía đông"), "Sang nhiệm vụ khác thì hiện gợi ý của nhiệm vụ đó")
	statuses[&"sys_04_survey"] = 3
	journal.call("_select_quest", &"sys_04_survey")
	_check(not hint_label.visible, "Xong nhiệm vụ thì ẩn gợi ý")
	statuses[&"sys_04_survey"] = 2
	journal.call("_select_quest", &"side_iron_vein")
	track.pressed.emit()
	_check(quests.get_tracked_quest() == &"side_iron_vein" and track.text == "Bỏ theo dõi", "Bấm Theo dõi")
	var marked := 0
	for button in journal.get_category_list(&"side").get_children():
		if button is Button and button.text.begins_with("» "):
			marked += 1
	_check(marked == 1, "Danh sách đánh dấu nhiệm vụ đang theo dõi")
	for other in [&"truth", &"achievements"]:
		journal.call("open_category", other)
		_check(not journal.get("_guide_row").visible and not hint_label.visible, "Mục %s không có nút hướng dẫn" % other)
	journal.set_journal_visible(false)

	# --- Chữ dài thì xuống dòng, không đẩy rộng cột phải ---
	var before: Dictionary = statuses.duplicate()
	for quest_id in statuses:
		statuses[quest_id] = 2
	journal.set_journal_visible(true)
	var right: Control = journal.get_node("PanelContainer/Margin/VBox/Content/RightCol")
	var widths: Dictionary = {}
	var spilled: Array = []
	for quest_id in statuses:
		journal.call("_select_quest", quest_id)
		await process_frame
		await process_frame
		widths[roundi(right.size.x)] = quest_id
		var scroll: Control = journal.find_child("DetailScroll", true, false)
		var box: Control = journal.get("detail_title").get_parent()
		if box.size.x > scroll.size.x + 0.5 or journal.get_node("PanelContainer").get_global_rect().end.x > 640.0:
			spilled.append(quest_id)
	_check(widths.size() == 1 and spilled.is_empty(), "Cột chi tiết giữ nguyên bề rộng ở mọi nhiệm vụ %s %s" % [str(widths), str(spilled)])
	for quest_id in before:
		statuses[quest_id] = before[quest_id]
	journal.set_journal_visible(false)

	# --- Dòng nhắc và bản đồ ---
	await process_frame
	_check(tracker.visible and tracker.get("_title").text == "Quặng Đỏ: 1/6" and tracker.get("_detail").text == "Có Quặng sắt", "Dòng nhắc: Quặng Đỏ: 1/6")
	_check(quests.get_tracked_places().size() == 1 and _map_marks(minimap) == 1, "Bản đồ M có một dấu")
	quests.set_tracked_quest(&"sys_04_survey")
	bus.region_discovered.emit(&"zone_iron_mine")
	await process_frame
	_check(tracker.get("_title").text == "Khảo Sát Vùng Đất: 1/4" and tracker.get("_detail").text == "Khám phá Khu Rừng", "Nhiều mục tiêu: đếm số đã xong, bỏ chữ [Hệ Thống]")
	_check(_map_marks(minimap) == 3, "Khu đã tới thì bớt dấu")

	# --- Lưu, tải ---
	var saved: Dictionary = world.to_dict()
	quests.set_tracked_quest(&"")
	await process_frame
	_check(not tracker.visible and _map_marks(minimap) == 0, "Bỏ theo dõi thì hết dấu")
	world.load_from_dict(saved)
	_check(quests.get_tracked_quest() == &"sys_04_survey", "Tải save giữ nhiệm vụ đang theo dõi")

	# --- Xong và nhận thưởng ---
	quests.set_tracked_quest(&"side_iron_vein")
	bus.item_collected.emit(&"iron_ore", 5)
	await process_frame
	_check(tracker.get("_detail").text.contains("nhận thưởng") and quests.get_tracked_places().is_empty(), "Làm xong: nhắc nhận thưởng, hết dấu trên bản đồ")
	journal.set_journal_visible(true)
	journal.call("_select_quest", &"side_iron_vein")
	_check(not journal.get("_guide_row").visible and journal.get("action_btn").visible, "Làm xong thì chỉ còn nút Nhận thưởng")
	journal.set_journal_visible(false)
	quests.complete_quest(&"side_iron_vein")
	await process_frame
	_check(not tracker.visible and quests.get_tracked_quest() == &"", "Nhận thưởng xong thì dòng nhắc tự tắt")
	print("Quest guide checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)

func _map_marks(minimap: Node) -> int:
	minimap.set_world_map_open(true)
	var count := 0
	for child in minimap.get("_world_labels").get_children():
		if str(child.name).begins_with("QuestMark"):
			count += 1
	minimap.set_world_map_open(false)
	return count

# Mỗi dấu phải chứa (hoặc trúng) ít nhất một đối tượng thật của mục tiêu.
func _places_fit(scene: Node, objective: Dictionary, places: Array) -> bool:
	var targets: Array[Vector2] = []
	var target: StringName = objective["target_id"]
	var moon: Node = scene.get_node("MoonForest")
	match objective["type"]:
		"defeat_enemy":
			for enemy in get_nodes_in_group("enemies"):
				if enemy.get("enemy_id") == target:
					targets.append(enemy.global_position)
			if target == &"altar_guardian":
				targets.append(moon.ALTAR_POSITION)
		"collect_item":
			for node in get_nodes_in_group("resource_nodes"):
				if node.get("resource_id") == target:
					targets.append(node.global_position)
		"discover_region":
			for zone in scene.get_node("Environment/Zones").get_children():
				if zone.region_id == target:
					return places.all(func(p: Array) -> bool: return Rect2(zone.position, zone.zone_size).has_point(Vector2(p[0], p[1])))
			for node in scene.get_children():
				if node.get("region_id") == target and "prompt_text" in node:
					targets.append(node.position)
		"story_event":
			targets = [moon.KEEPER_POSITION, moon.ALTAR_POSITION]
			for ghost in moon.GHOSTS:
				targets.append(ghost["position"])
		_:
			targets = [Vector2(944, 640)]
	return places.all(func(p: Array) -> bool:
		return targets.any(func(at: Vector2) -> bool: return at.distance_to(Vector2(p[0], p[1])) <= maxf(24.0, float(p[2]))))

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: " + description)
	else:
		printerr("FAIL: " + description)
