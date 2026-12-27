extends SceneTree

# Bảng nhiệm vụ chia ba ô: Chính tuyến, Phụ, Vặt.
var _passed := 0
var _total := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	var journal: Node = scene.get_node("QuestJournal")
	var quests := root.get_node("QuestManager")
	journal.set_journal_visible(true)
	await process_frame

	# (2026-12-25) Nhiệm vụ khóa thì ẩn, chỉ hiện việc đang làm và chờ nhận thưởng.
	var locked_hidden := true
	for id in quests.get_all_quest_ids():
		var visible_row := false
		for category in [&"main", &"side", &"chore"]:
			visible_row = visible_row or _has_text(journal.get_category_list(category), str(quests.get_quest_definition(id)["title"]))
		locked_hidden = locked_hidden and visible_row == (int(quests.get_quest_status(id)) == 2)
	_check(locked_hidden, "Game mới: chỉ hiện nhiệm vụ đang làm, nhiệm vụ khóa ẩn hết")
	journal.call("open_category", &"chore")
	_check(_has_text(journal.get_category_list(&"chore"), "Chưa có nhiệm vụ") and str(journal.get("detail_desc").text).begins_with("Chưa có nhiệm vụ"), "Mục chưa mở việc nào thì ghi Chưa có nhiệm vụ")
	for id in quests.get("_quest_status"):
		quests.get("_quest_status")[id] = 2
	journal.call("_refresh_quest_list")

	var main_list: VBoxContainer = journal.get_category_list(&"main")
	var side_list: VBoxContainer = journal.get_category_list(&"side")
	var chore_list: VBoxContainer = journal.get_category_list(&"chore")
	_check(main_list != null and side_list != null and chore_list != null, "Có đủ ba ô Chính, Phụ, Vặt")
	_check(_has_text(main_list, "Sống Sót Đến Sáng") and _has_text(main_list, "Thanh Trừng Slime"), "Nhiệm vụ Hệ thống và nhiệm vụ chính nằm ô Chính")
	_check(_has_text(side_list, "Quặng Đỏ") and not _has_text(side_list, "Hệ Thống"), "Nhiệm vụ phụ nằm ô Phụ")
	_check(_has_text(chore_list, "Củi cho Trại") and not _has_text(chore_list, "Hệ Thống"), "Việc vặt hằng ngày nằm ô Vặt")
	var shown := 0
	for list in [main_list, side_list, chore_list]:
		for child in list.get_children():
			if child is Button:
				shown += 1
	_check(shown == quests.get_all_quest_ids().size(), "Mỗi nhiệm vụ hiện đúng một lần")

	# (2026-12-25) Có là làm được luôn, xong thì nhận thưởng, nhận xong thì rời bảng.
	_check(int(quests.get_quest_status(&"main_clear_slimes")) == 2, "Nhiệm vụ mở là làm được, không cần nhận")
	for i in 3:
		root.get_node("EventBus").enemy_defeated.emit(&"slime", &"forest_clearing")
	journal.call("_select_quest", &"main_clear_slimes")
	var action: Button = journal.get("action_btn")
	_check(action.visible and action.text == "Nhận thưởng", "Làm xong thì có nút Nhận thưởng")
	action.pressed.emit()
	_check(int(quests.get_quest_status(&"main_clear_slimes")) == 4 and not _has_text(main_list, "Thanh Trừng Slime"), "Nhận thưởng xong thì nhiệm vụ rời danh sách")
	_check(journal.get("selected_quest_id") != &"main_clear_slimes" and journal.get("selected_quest_id") != &"", "Tự chuyển sang nhiệm vụ kế")
	shown -= 1
	var statuses: Dictionary = quests.get("_quest_status")
	for id in [&"side_refined_forge", &"side_iron_vein", &"side_gold_lord", &"side_snow_path", &"side_snow_alpha"]:
		statuses[id] = 4
	journal.call("_refresh_quest_list")
	journal.call("open_category", &"side")
	_check(_has_text(side_list, "Đã xong hết") and str(journal.get("detail_desc").text).contains("Đã xong hết") and not action.visible, "Mục đã xong hết thì báo, không còn dòng nào")
	_check(not _has_text(journal, "Đang làm") and not _has_text(journal, "Đang thực hiện"), "Không ghi Đang làm ở từng nhiệm vụ")
	for id in [&"side_refined_forge", &"side_iron_vein", &"side_gold_lord", &"side_snow_path", &"side_snow_alpha"]:
		statuses[id] = 2

	# Save cũ còn nhiệm vụ chưa nhận: thành đang làm và tính việc đã làm.
	var saved: Dictionary = quests.to_dict()
	saved["quest_status"]["side_snow_path"] = 1
	saved["quest_status"]["side_forest_traces"] = 2 # nhiệm vụ đã bỏ (2026-12-27), save cũ vẫn tải được
	root.get_node("WorldState").discover_region(&"zone_snow_mountain")
	quests.load_from_dict(saved)
	await process_frame
	_check(not quests.get_all_quest_ids().has(&"side_forest_traces"), "Save cũ: nhiệm vụ đã bỏ thì bỏ qua")
	_check(int(quests.get_quest_status(&"side_snow_path")) == 3, "Save cũ: nhiệm vụ chưa nhận mà việc đã làm thì chờ nhận thưởng")

	journal.call("_select_quest", &"sys_00_first_night")
	_check(str(journal.get("detail_type").text).contains("Chính tuyến"), "Chi tiết ghi loại Chính tuyến")
	journal.call("_select_quest", &"side_iron_vein")
	_check(str(journal.get("detail_type").text).contains("Phụ"), "Chi tiết ghi loại Phụ")

	journal.call("_refresh_quest_list")
	await process_frame
	_check(_count_buttons(main_list) + _count_buttons(side_list) + _count_buttons(chore_list) == shown, "Làm mới không nhân đôi danh sách")
	journal.set_journal_visible(false)
	_finish()

func _has_text(list: Node, text: String) -> bool:
	for child in list.get_children():
		if (child is Button or child is Label) and str(child.text).contains(text):
			return true
	return false

func _count_buttons(list: Node) -> int:
	var count := 0
	for child in list.get_children():
		if child is Button:
			count += 1
	return count

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: " + description)
	else:
		printerr("FAIL: " + description)

func _finish() -> void:
	print("Quest journal checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)
