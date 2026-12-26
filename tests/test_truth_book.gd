extends SceneTree

# (2026-12-21) Sổ Sự Thật trong bảng nhiệm vụ (J): mục mở khi xong nhiệm vụ đi kèm, cột phải là bảng
# manh mối xếp theo bí ẩn, bấm ô thì đọc; có thông báo khi thêm manh mối.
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
	_check(entries.size() == 8, "Đọc 8 mục từ data/story/truth_book.json")
	var all_quests_exist := true
	for entry in entries:
		all_quests_exist = all_quests_exist and not quests.get_quest_definition(StringName(str(entry["after_quest"]))).is_empty()
	_check(all_quests_exist, "Mục nào cũng gắn với một nhiệm vụ có thật")
	var mystery_ids: Array = journal.load_mysteries().map(func(m: Dictionary) -> String: return m["id"])
	var bad: Array = []
	for entry in entries:
		var owners: Array = entry.get("mysteries", [])
		if owners.is_empty() or not owners.all(func(id: String) -> bool: return id in mystery_ids) or str(entry.get("title", "")).is_empty() or (not entry.has("flag") and str(entry.get("hint", "")).is_empty()):
			bad.append(entry["id"])
	_check(mystery_ids.size() == 3 and bad.is_empty(), "Manh mối nào cũng có tên, bí ẩn, chỗ tìm %s" % str(bad))

	var statuses: Dictionary = quests.get("_quest_status")
	for id in statuses.keys():
		statuses[id] = 0
	_check(journal.get_unlocked_truths().is_empty(), "Chưa xong nhiệm vụ nào: sổ trống")

	journal.call("set_journal_visible", true)
	await _frames(2)
	var button: Button = journal.find_child("TruthBookBtn", true, false)
	_check(button != null and button.text.contains("0 manh mối"), "Bảng nhiệm vụ có nút Sổ Sự Thật (0 manh mối)")
	button.emit_signal("pressed")
	var rows: Node = journal.get("_truth_board").get_node("Scroll/Rows")
	await _frames(2)
	_check(str(journal.get("detail_status").text) == "Chưa có manh mối nào." and rows.get_child_count() == 0 and not journal.get("action_btn").visible, "Sổ trống ghi chưa có mảnh, ẩn nút nhận/trả")

	statuses[&"sys_00_first_night"] = 3 # làm xong, chưa nhận thưởng cũng có manh mối
	statuses[&"moon_02_keeper"] = 4
	statuses[&"moon_03_shadows"] = 4
	quests.emit_signal("quest_status_changed", &"moon_03_shadows", 4)
	await _frames(2)
	_check(journal.get_unlocked_truths().size() == 3, "Xong 3 nhiệm vụ có mục: 3 mảnh")
	_check(_row_names(rows) == ["Mystery_old_town", "Mystery_moon_forest", "Mystery_kuro"], "Ba bí ẩn, mỗi bí ẩn một hàng")
	_check(_cells(rows, "old_town") == ["● Trại không người", "???"], "Ô chưa có thì ghi ???, ô mới có chấm")
	_check(_cells(rows, "moon_forest").size() == 4 and _cells(rows, "kuro") == ["● Đêm kiêng vào rừng", "???"], "Một manh mối nằm ở hai bí ẩn; chưa chọn tiễn bóng thì không có ô")
	_check(_clue_text(journal).contains("Bấm vào một ô"), "Chưa chọn ô thì chưa hiện nội dung")
	_check(button.text.contains("3 manh mối\n● 3 mới"), "Nút ghi số manh mối và số chưa đọc")
	rows.get_node("Mystery_kuro/Clues/Clue_kuro_night").pressed.emit()
	_check(_clue_text(journal).contains("Người giữ đèn dặn: \"Rừng thì đêm nào cũng vào được. Trừ đêm Kuro.\"") and _clue_text(journal).contains("Còn bỏ ngỏ: Kuro là gì?"), "Bấm ô thì hiện manh mối và câu hỏi bỏ ngỏ")
	_check(_cells(rows, "kuro")[0] == "Đêm kiêng vào rừng" and button.text.contains("● 2 mới"), "Đọc rồi thì hết chấm")
	rows.get_node("Mystery_old_town/Clues/Clue_land_name").pressed.emit()
	_check(_clue_text(journal).contains("Chỗ tìm: Có tín hiệu") and not _clue_text(journal).contains("Shiroi Arika") and button.text.contains("● 2 mới"), "Ô ??? chỉ hiện chỗ tìm, không lộ nội dung")
	var world := root.get_node("WorldState")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(world.to_dict()))
	world.set_flag(&"truths_read", [])
	world.load_from_dict(saved)
	_check(journal.call("_count_new_truths") == 2, "Tải save vẫn nhớ ô đã đọc")
	statuses[&"moon_02_keeper"] = 0
	journal.show_truth_book()
	_check(_row_names(rows) == ["Mystery_old_town", "Mystery_moon_forest"], "Bí ẩn chưa có manh mối nào thì ẩn cả hàng")
	statuses[&"moon_02_keeper"] = 4
	journal.show_truth_book()
	var box: Node = journal.get("detail_title").get_parent()
	_check(not (box.get_node("ObjTitle") as Label).visible and not (box.get_node("RewardTitle") as Label).visible, "Sổ ẩn tiêu đề Mục tiêu/Phần thưởng")

	# (2026-12-26) Đủ cả 8 mảnh: bảng không tràn màn hình, cuộn xuống đọc được hết.
	var few := statuses.duplicate()
	for id in statuses.keys():
		statuses[id] = 4
	root.get_node("WorldState").set_flag(&"moon_ghost_choice", "release")
	journal.call("open_category", &"truth")
	await _frames(3)
	var panel: Control = journal.get_node("PanelContainer")
	var scroll := journal.find_child("DetailScroll", true, false) as ScrollContainer
	_check(journal.get_unlocked_truths().size() == 8 and panel.position.y >= 0.0 and panel.position.y + panel.size.y <= 360.0, "Đủ 8 mảnh: bảng vẫn vừa màn hình")
	_check(_cells(rows, "moon_forest").size() == 5 and _row_title(rows, "moon_forest") == "Rừng Nguyệt Ảnh  5/5  ★ Đủ", "Đủ manh mối thì hàng sáng lên, có ô tiễn các bóng")
	_check(scroll.get_v_scroll_bar().max_value <= scroll.size.y, "Đủ 8 manh mối vẫn không phải cuộn")
	root.get_node("WorldState").set_flag(&"moon_ghost_choice", "")
	for id in few:
		statuses[id] = few[id]
	quests.emit_signal("quest_status_changed", &"moon_03_shadows", 4)
	await _frames(2)

	# Chọn một nhiệm vụ thì cột phải về chi tiết nhiệm vụ.
	journal.call("_select_quest", &"moon_02_keeper")
	_check(str(journal.get("detail_title").text).contains("Người Giữ Đèn"), "Chọn nhiệm vụ thì về chi tiết nhiệm vụ")
	_check(not journal.get("_truth_board").visible and journal.get("detail_desc").visible, "Chọn nhiệm vụ thì ẩn bảng manh mối")
	_check((box.get_node("ObjTitle") as Label).visible, "Về chi tiết nhiệm vụ thì hiện lại tiêu đề Mục tiêu")
	journal.call("set_journal_visible", false)

	# Xong nhiệm vụ có mục: báo thêm mảnh.
	var recent: Dictionary = root.get_node("NotificationManager").get("_recent_messages")
	recent.erase("Sổ Sự Thật: thêm một manh mối.")
	journal.call("_on_quest_ready_truth", &"chore_daily_wood")
	_check(not recent.has("Sổ Sự Thật: thêm một manh mối."), "Nhiệm vụ không có mục thì không báo")
	journal.call("_on_quest_ready_truth", &"moon_05_moment")
	_check(recent.has("Sổ Sự Thật: thêm một manh mối."), "Xong nhiệm vụ có mục: báo thêm một mảnh")
	_finish()

func _row_names(rows: Node) -> Array:
	return rows.get_children().map(func(row: Node) -> String: return str(row.name))

func _row_title(rows: Node, mystery: String) -> String:
	return rows.get_node("Mystery_" + mystery).get_child(0).text

func _cells(rows: Node, mystery: String) -> Array:
	return rows.get_node("Mystery_%s/Clues" % mystery).get_children().map(func(cell: Button) -> String: return cell.text)

func _clue_text(journal: Node) -> String:
	return "\n".join(journal.get("_truth_board").get_node("Clue").get_children().map(func(label: Label) -> String: return label.text))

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
