extends SceneTree

# Chụp ảnh kiểm tra bằng mắt (2026-12-20, vòng 4): bảng Xây dựng 15 ô, 2 bếp (một nguội,
# một đang nấu: lửa, khói). Chạy có cửa sổ:
#   Godot --path . --script tools/capture_dec20i.gd
func _initialize() -> void:
	call_deferred("_run")

func _shot(name: String) -> void:
	await process_frame
	await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://docs/screenshots/" + name))

func _wait(n: int) -> void:
	for i in n:
		await process_frame

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await _wait(10)
	var title := scene.get_node_or_null("TitleMenu")
	if title and title.visible:
		title.call("_close", &"new")
	paused = false
	scene.get_node("FirstNight").call("skip_night")
	var player: Node2D = scene.get_node("Player")
	var raid := scene.get_node_or_null("BaseRaid")
	if raid:
		raid.process_mode = Node.PROCESS_MODE_DISABLED
	await _wait(30)
	var base_manager := root.get_node("BaseManager")
	var inventory := root.get_node("InventoryManager")
	base_manager.unlock_base_for_debug()
	inventory.add_item(&"wooden_plank", 20)
	inventory.add_item(&"processed_stone", 20)
	var center: Vector2 = base_manager.CAMP_CENTER
	player.global_position = center + Vector2(0, 40)

	inventory.add_item(&"wood", 20)
	inventory.add_item(&"stone", 20)
	inventory.add_item(&"herb", 5)
	base_manager._enter_build_mode()
	await _wait(10)
	await _shot("xay_dung_15_o.png")
	var row := Vector2i(((center + Vector2(-40, 90)) / 16.0).floor())
	base_manager.place_building(&"kitchen", row)
	base_manager._exit_build_mode()
	var kitchen: Node2D = null
	for node in get_nodes_in_group("placed_buildings"):
		if node.get("building_type_id") == &"kitchen":
			kitchen = node
	player.global_position = kitchen.global_position + Vector2(0, 26)
	await _wait(30)
	await _shot("bep_nguoi.png")
	base_manager.cook_meal()
	await _wait(40)
	await _shot("bep_nau.png")
	quit(0)
