extends SceneTree

# (2026-12-25) Lưới ô ở chế độ xây: chỉ hiện khi xây, khớp ô nền công trình đang cầm, báo đúng chỗ đặt được.
var _checks := 0
var _passed := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	await physics_frame
	paused = false
	var base: Node = root.get_node("BaseManager")
	var grid: Node2D = null
	for child in scene.get_node("Environment/HopeValleyBasePlot").get_children():
		if child.get_script() == load("res://scripts/build_grid.gd"):
			grid = child
	scene.get_node("Player").process_mode = Node.PROCESS_MODE_DISABLED
	await process_frame
	_check(grid != null and not grid.visible, "Ngoài chế độ xây thì không có lưới")
	base.unlock_base_for_debug()
	base.call("_enter_build_mode")
	await process_frame
	_check(grid.visible and base.get_held_placement().is_empty(), "Vào chế độ xây thì hiện lưới, chưa cầm công trình nào")
	_check(not base.get("_build_status_panel").visible, "Chưa chọn công trình thì không hiện ô chữ nhắc")
	base.select_building(&"house")
	await process_frame
	_check(base.get("_build_status_panel").visible, "Chọn công trình rồi thì hiện cách đặt")
	base.set_process(false)
	var preview: Node2D = base.get("_preview")
	preview.global_position = Vector2(1000, 700)
	var held: Dictionary = base.get_held_placement()
	_check(held["bounds"].size == preview.get_footprint() and held["bounds"].get_center() == Vector2(1000, 700), "Ô tô đúng bằng ô nền công trình đang cầm")
	_check(not held.has("zone"), "Công trình thường dùng lưới trong vòng Trại")
	preview.set_preview_valid(false)
	_check(base.get_held_placement()["valid"] == false, "Chỗ không đặt được thì ô báo đỏ")
	base.select_building(&"lumber_camp")
	held = base.get_held_placement()
	_check(held.has("zone") and held["zone"].size.x > 0.0, "Trạm dùng lưới trong khu của nó")
	await process_frame
	base.set_process(true)
	base.call("_exit_build_mode")
	await process_frame
	_check(not grid.visible, "Thoát chế độ xây thì lưới tắt")
	print("Build grid checks: %d/%d passed" % [_passed, _checks])
	quit(0 if _passed == _checks else 1)

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if condition:
		_passed += 1
		print("PASS: " + label)
	else:
		printerr("FAIL: " + label)
