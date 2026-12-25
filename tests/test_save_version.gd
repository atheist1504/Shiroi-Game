extends SceneTree

# (2026-12-26) Số phiên bản và bảo vệ save: bản cũ không mở, không lưu đè save của bản mới hơn.

var _passed := 0
var _total := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 4:
		await process_frame
	var sm := root.get_node("SaveManager")
	_check(sm.game_version() == "1.0", "Bản game là 1.0")
	_check(str(scene.find_child("VersionLabel", true, false).text) == "Bản 1.0", "Màn hình chính ghi Bản 1.0")
	_check(sm.is_newer_version("1.10", "1.9") and sm.is_newer_version("2.0", "1.10") and sm.is_newer_version("1.0.1", "1.0"), "So theo từng phần số")
	_check(not sm.is_newer_version("1.0.0", "1.0") and not sm.is_newer_version("", "1.0") and not sm.is_newer_version("1.9", "1.10"), "Cùng bản, bản cũ, save chưa ghi số: không phải mới hơn")

	var path: String = sm.get_save_path()
	_check(sm.save_game(), "Lưu bình thường")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	_check(data["game_version"] == "1.0", "Save kèm số bản")
	await _wait()
	_check(sm.load_game(), "Save cùng bản mở được")

	data["game_version"] = "2.0"
	_write(path, data)
	var before := FileAccess.get_file_as_string(path)
	var messages: Array[String] = []
	sm.load_completed.connect(func(_s, _ok, message): messages.append(message))
	sm.save_completed.connect(func(_s, _ok, message): messages.append(message))
	await _wait()
	_check(not sm.load_game() and messages[-1].contains("Save này của bản 2.0"), "Save bản 2.0: không mở, báo cập nhật")
	await _wait()
	_check(not sm.save_game() and messages[-1].contains("Không lưu đè"), "Save bản 2.0: không lưu đè")
	await _wait()
	_check(not sm.quick_save() and FileAccess.get_file_as_string(path) == before, "F5 cũng không đè, file còn nguyên")

	data.erase("game_version")
	_write(path, data)
	await _wait()
	_check(sm.load_game(), "Save cũ chưa ghi số vẫn mở được")
	await _wait()
	_check(sm.save_game(), "Save cũ lưu tiếp được")
	print("%d/%d PASS" % [_passed, _total])
	quit(0 if _passed == _total else 1)

func _wait() -> void:
	var until := Time.get_ticks_msec() + 450
	while Time.get_ticks_msec() < until:
		await process_frame

func _write(path: String, data: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: " + description)
	else:
		print("FAIL: " + description)
