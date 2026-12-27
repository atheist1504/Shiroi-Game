extends SceneTree

# (2026-12-27) Esc mở bảng Hệ thống, Cài đặt có Về màn hình chính và Thoát game (docs/GIAO_DIEN.md); bảng Cài đặt (toàn màn hình, âm lượng,
# phím tắt), Esc trong Cài đặt quay về Hệ thống, lưu cài đặt ra user://settings.cfg, về màn hình chính bấm 2 lần.

var _passed := 0
var _total := 0
var _backup: PackedByteArray = PackedByteArray()
var _had_settings := false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	# Giữ nguyên file cài đặt thật của máy.
	_had_settings = FileAccess.file_exists("user://settings.cfg")
	if _had_settings:
		_backup = FileAccess.get_file_as_bytes("user://settings.cfg")
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	await physics_frame
	var menu: CanvasLayer = scene.get_node("PauseMenu")

	_press(KEY_ESCAPE)
	await _frames(2)
	var system: CanvasLayer = scene.get_node("UI").get("system_menu")
	_check(system.visible and not menu.visible and paused, "Esc mở bảng Hệ thống, game dừng")
	_press(KEY_ESCAPE)
	await _frames(2)
	_check(not system.visible and not menu.visible and not paused, "Esc lần nữa đóng bảng, chơi tiếp")
	_press(KEY_ESCAPE)
	await _frames(2)

	# Cài đặt.
	system.call("choose", 11)
	await _frames(1)
	var settings: Control = menu.get("settings_panel")
	_check(settings.visible and not menu.get_node("PanelContainer").visible, "Chọn Cài đặt trong bảng Hệ thống: hiện bảng Cài đặt")
	_check(settings.find_child("FullscreenCheck", true, false) != null and settings.find_child("Controls", true, false).get_child_count() == 15, "Bảng Cài đặt có nút toàn màn hình và 15 phím cố định (thêm Q, Esc, H Thư viện 2026-12-21)")
	var slider := settings.find_child("VolumeSlider", true, false) as HSlider
	slider.value = 40
	await _frames(1)
	var bus := AudioServer.get_bus_index("Master")
	_check(is_equal_approx(float(menu.get("master_volume")), 0.4) and is_equal_approx(AudioServer.get_bus_volume_db(bus), linear_to_db(0.4)), "Kéo âm lượng 40%%: bus Master giảm theo")
	slider.value = 0
	await _frames(1)
	_check(AudioServer.is_bus_mute(bus), "Âm lượng 0%%: tắt tiếng")
	slider.value = 70
	await _frames(1)
	_check(FileAccess.file_exists("user://settings.cfg"), "Đổi âm lượng thì ghi user://settings.cfg")
	menu.call("set_master_volume", 1.0)
	menu.call("load_settings")
	_check(is_equal_approx(float(menu.get("master_volume")), 0.7) and is_equal_approx(slider.value, 70.0), "Đọc lại file: âm lượng 70%%")

	_press(KEY_ESCAPE)
	await _frames(2)
	_check(system.visible and not settings.visible and not menu.visible and paused, "Esc trong Cài đặt quay về bảng Hệ thống, game vẫn dừng")

	# Về màn hình chính, Thoát game phải bấm hai lần.
	system.call("choose", 11)
	await _frames(1)
	var title_btn := settings.find_child("TitleBtn", true, false) as Button
	var quit_btn := settings.find_child("QuitBtn", true, false) as Button
	_check(title_btn != null and quit_btn != null and quit_btn.text == "Thoát game" and quit_btn.is_visible_in_tree(), "Cài đặt có nút Về màn hình chính và Thoát game")
	title_btn.pressed.emit()
	_check(title_btn.text.contains("lần nữa") and settings.visible, "Bấm lần đầu chỉ hỏi xác nhận")
	quit_btn.pressed.emit()
	await _frames(2)
	_check(quit_btn.text.contains("lần nữa") and title_btn.text == "Về màn hình chính" and settings.visible, "Bấm Thoát game lần đầu chỉ hỏi, nút kia trở lại như cũ")
	(settings.find_child("BackButton", true, false) as Button).pressed.emit()
	await _frames(2)
	_check(system.visible and not menu.visible and paused, "Nút Quay lại cũng về bảng Hệ thống")
	system.call("choose", 11)
	_check(quit_btn.text == "Thoát game", "Mở lại Cài đặt: nút Thoát game trở lại như cũ")
	menu.call("resume_game")
	_check(not paused, "Đóng hết thì game chạy tiếp")

	# Trả lại file cài đặt như trước khi chạy test.
	if _had_settings:
		var file := FileAccess.open("user://settings.cfg", FileAccess.WRITE)
		file.store_buffer(_backup)
		file.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://settings.cfg"))
	print("Pause settings checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)

func _press(keycode: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = keycode
		event.keycode = keycode
		event.pressed = pressed
		Input.parse_input_event(event)

func _frames(count: int) -> void:
	for i in count:
		await process_frame

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: " + description)
	else:
		printerr("FAIL: " + description)
