extends SceneTree

# Nhiệm vụ đọc từ data/quests/quests.json (docs/NHIEM_VU.md, mục "Sửa nhiệm vụ").
var _passed := 0
var _total := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var qm_script: Script = load("res://scripts/quest_manager.gd")
	var defs: Dictionary = qm_script.load_definitions("res://data/quests/quests.json")
	_check(defs.size() == 30, "File dữ liệu có 30 nhiệm vụ (10 + 10 việc vặt hằng ngày + 5 Nguyệt Ảnh + Lửa Rèn + 2 mỏ + 2 núi băng)")
	_check(defs.keys()[0] == &"main_clear_slimes" and defs.has(&"sys_06_archive"), "Giữ đúng mã và thứ tự")
	var types_ok := true
	var chain_ok := true
	for quest_id in defs:
		var quest: Dictionary = defs[quest_id]
		types_ok = types_ok and quest["id"] is StringName and quest_id is StringName
		for obj in quest["objectives"]:
			types_ok = types_ok and obj["id"] is StringName and obj["target_id"] is StringName and obj["required_amount"] is int
		var requires: StringName = quest.get("requires", &"")
		chain_ok = chain_ok and (requires == &"" or defs.has(requires))
	_check(types_ok, "Mã đọc ra là StringName, số lượng là số nguyên")
	_check(chain_ok, "Nhiệm vụ nào cũng mở sau một nhiệm vụ có thật")
	var survey: Dictionary = defs[&"sys_04_survey"]["objectives"][0]
	_check(survey["stage_tinh_van"].has(1) and int(survey["stage_tinh_van"][1]) == 10, "Thưởng theo mốc đọc đúng khóa số")
	_check(defs[&"sys_05_defend"]["rewards"]["unlock_regions"][0] is StringName and defs[&"sys_01_arrival"]["rewards"]["flags"].has(&"base_unlocked_hope_valley_base"), "Khu mở khóa và cờ thưởng đọc đúng kiểu")

	# Sửa file dữ liệu là đổi nhiệm vụ, không cần sửa code.
	var edited: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/quests/quests.json"))
	edited["quests"][0]["title"] = "Tên đã sửa"
	edited["quests"][0]["objectives"][0]["required_amount"] = 5
	edited["quests"].append({"id": "test_new_quest", "title": "Mới", "quest_type": "side", "auto_available": true,
		"objectives": [{"id": "kill", "type": "defeat_enemy", "target_id": "wolf", "required_amount": 2}], "rewards": {"xp": 7}})
	# Một nhiệm vụ sai (loại mục tiêu không có) bị bỏ qua, nhiệm vụ khác vẫn đọc được.
	edited["quests"].append({"id": "test_bad_quest", "objectives": [{"id": "x", "type": "fly"}]})
	var path := "user://test_quests_edit.json"
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(edited))
	file.close()
	var edited_defs: Dictionary = qm_script.load_definitions(path)
	_check(edited_defs[&"main_clear_slimes"]["title"] == "Tên đã sửa" and edited_defs[&"main_clear_slimes"]["objectives"][0]["required_amount"] == 5, "Sửa tên và số lượng trong file thì nhiệm vụ đổi theo")
	_check(edited_defs.has(&"test_new_quest") and int(edited_defs[&"test_new_quest"]["rewards"]["xp"]) == 7, "Thêm nhiệm vụ mới chỉ bằng file dữ liệu")
	_check(not edited_defs.has(&"test_bad_quest") and edited_defs.size() == 31, "Nhiệm vụ sai bị bỏ qua, các nhiệm vụ khác vẫn còn")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_check(qm_script.load_definitions("user://khong_co.json").is_empty(), "Thiếu file thì không có nhiệm vụ, không làm sập game")

	# QuestManager trong game đọc từ file.
	var quests: Node = root.get_node("QuestManager")
	_check(quests.get_all_quest_ids().size() == 30 and str(quests.get_quest_definition(&"sys_02_build")["title"]) == "[Hệ Thống] Dựng Căn Cứ", "QuestManager dùng dữ liệu từ file")

	print("Quest data checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: " + description)
	else:
		printerr("FAIL: " + description)
