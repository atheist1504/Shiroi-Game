extends SceneTree

# (2026-12-21) Sổ Sự Thật trong bảng nhiệm vụ (J): mục mở khi xong nhiệm vụ đi kèm, cột phải liệt kê mảnh
# đã có và câu hỏi còn bỏ ngỏ, có thông báo khi thêm mảnh.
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
	var quests := root.get_node("QuestManager")
	var journal: CanvasLayer = scene.get_node("QuestJournal")
	await _frames(5)

	var entries: Array = journal.load_truth_entries()
	_check(entries.size() == 7, "Đọc 7 mục từ data/story/truth_book.json")
	var all_quests_exist := true
	for entry in entries:
		all_quests_exist = all_quests_exist and not quests.get_quest_definition(StringName(str(entry["after_quest"]))).is_empty()
	_check(all_quests_exist, "Mục nào cũng gắn với một nhiệm vụ có thật")

	var statuses: Dictionary = quests.get("_quest_status")
	for id in statuses.keys():
		statuses[id] = 0
	_check(journal.get_unlocked_truths().is_empty(), "Chưa xong nhiệm vụ nào: sổ trống")

	journal.call("set_journal_visible", true)
	await _frames(2)
	var button: Button = journal.find_child("TruthBookBtn", true, false)
	_check(button != null and button.text.contains("0 mảnh"), "Bảng nhiệm vụ có nút Sổ Sự Thật (0 mảnh)")
	button.emit_signal("pressed")
	await _frames(2)
	_check(str(journal.get("detail_desc").text) == "Chưa có mảnh nào." and not journal.get("action_btn").visible, "Sổ trống ghi chưa có mảnh, ẩn nút nhận/trả")

	statuses[&"sys_00_first_night"] = 4
	statuses[&"moon_02_keeper"] = 4
	statuses[&"moon_03_shadows"] = 4
	quests.emit_signal("quest_status_changed", &"moon_03_shadows", 4)
	await _frames(2)
	_check(journal.get_unlocked_truths().size() == 3, "Xong 3 nhiệm vụ có mục: 3 mảnh")
	var desc := str(journal.get("detail_desc").text)
	_check(desc.contains("thị trấn cũ") and desc.contains("đêm Kuro") and desc.contains("dang dở"), "Cột phải liệt kê đúng 3 mảnh")
	_check(not desc.contains("Shiroi Arika"), "Mảnh chưa mở không hiện")
	var question_texts: Array[String] = []
	for child in journal.get("detail_objectives_box").get_children():
		if child is Label and not child.is_queued_for_deletion():
			question_texts.append(child.text)
	_check(question_texts.size() == 3 and question_texts[2].contains("Kuro là gì"), "Có 2 câu hỏi bỏ ngỏ (mục không có câu hỏi thì bỏ qua)")
	_check(button.text.contains("3 mảnh"), "Nút ghi số mảnh")
	var box: Node = journal.get("detail_title").get_parent()
	_check(not (box.get_node("ObjTitle") as Label).visible and not (box.get_node("RewardTitle") as Label).visible, "Sổ ẩn tiêu đề Mục tiêu/Phần thưởng")

	# Chọn một nhiệm vụ thì cột phải về chi tiết nhiệm vụ.
	journal.call("_select_quest", &"moon_02_keeper")
	_check(str(journal.get("detail_title").text).contains("Người Giữ Đèn"), "Chọn nhiệm vụ thì về chi tiết nhiệm vụ")
	_check((box.get_node("ObjTitle") as Label).visible, "Về chi tiết nhiệm vụ thì hiện lại tiêu đề Mục tiêu")
	journal.call("set_journal_visible", false)

	# Xong nhiệm vụ có mục: báo thêm mảnh.
	var recent: Dictionary = root.get_node("NotificationManager").get("_recent_messages")
	recent.erase("Sổ Sự Thật: thêm một mảnh (J).")
	journal.call("_on_quest_completed_truth", &"chore_daily_wood")
	_check(not recent.has("Sổ Sự Thật: thêm một mảnh (J)."), "Nhiệm vụ không có mục thì không báo")
	journal.call("_on_quest_completed_truth", &"moon_05_moment")
	_check(recent.has("Sổ Sự Thật: thêm một mảnh (J)."), "Xong nhiệm vụ có mục: báo thêm một mảnh")
	_finish()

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
	print("Truth book checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)
