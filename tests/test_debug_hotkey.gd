extends SceneTree

# (2026-12-25) F3 chỉ mở bảng Debug khi chạy từ Godot, không mở được trong bản phát hành.
var _passed := 0
var _total := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	var panel := scene.get_node("DebugPanel")

	_check(panel.hotkey_enabled == OS.is_debug_build(), "Phím F3 bật hay tắt theo loại bản xuất")
	panel.hotkey_enabled = false
	panel._unhandled_input(_f3())
	_check(not panel.visible, "Bản phát hành: bấm F3 không mở bảng Debug")
	panel.hotkey_enabled = true
	panel._unhandled_input(_f3())
	_check(panel.visible, "Bản chạy từ Godot: F3 vẫn mở bảng Debug")
	panel._unhandled_input(_f3())
	_check(not panel.visible, "Bấm F3 lần nữa thì đóng")

	print("RESULT: %d/%d" % [_passed, _total])
	quit(0 if _passed == _total else 1)

func _f3() -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_F3
	event.pressed = true
	return event

func _check(ok: bool, label: String) -> void:
	_total += 1
	if ok:
		_passed += 1
	print("[%s] %s" % ["PASS" if ok else "FAIL", label])
