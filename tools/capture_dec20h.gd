extends SceneTree

# Chụp ảnh kiểm tra bằng mắt (2026-12-20, vòng 4): bảng Xây dựng 14 ô, 3 ruộng (trống, đang lớn,
# chín) cạnh nhau. Chạy có cửa sổ:
#   Godot --path . --script tools/capture_dec20h.gd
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
	inventory.add_item(&"herb", 5)
	base_manager._enter_build_mode()
	await _wait(10)
	await _shot("xay_dung_14_o.png")
	var row := Vector2i(((center + Vector2(-60, 90)) / 16.0).floor())
	for i in 3:
		base_manager.place_building(&"farm", row + Vector2i(i * 3, 0))
	base_manager._exit_build_mode()
	var farms: Array = []
	for node in get_nodes_in_group("placed_buildings"):
		if node.get("building_type_id") == &"farm":
			farms.append(node)
	farms.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
	var clock := root.get_node("WorldClock")
	base_manager.use_farm(farms[2])
	clock.advance(110.0)
	base_manager.use_farm(farms[1])
	clock.advance(75.0)
	for farm in farms:
		farm.queue_redraw()
	player.global_position = farms[1].global_position + Vector2(0, 22)
	await _wait(30)
	await _shot("ruong.png")
	quit(0)
