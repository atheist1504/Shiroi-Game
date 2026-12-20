extends SceneTree

# Chụp ảnh kiểm tra bằng mắt (2026-12-20, vòng 4): bảng Xây dựng 13 ô, cổng đóng (quái đứng ngoài)
# và cổng mở (người chơi đứng ở cổng). Chạy có cửa sổ:
#   Godot --path . --script tools/capture_dec20d.gd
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

	base_manager._enter_build_mode()
	await _wait(10)
	await _shot("xay_dung_13_o.png")
	# Tường đá - tường đá - cổng - tường đá - tường đá.
	var row := Vector2i(((center + Vector2(-40, 110)) / 16.0).floor())
	var types := [&"stone_wall", &"stone_wall", &"gate", &"stone_wall", &"stone_wall"]
	for i in types.size():
		base_manager.place_building(types[i], row + Vector2i(i * 2, 0))
	base_manager._exit_build_mode()
	var gate: Node2D = null
	for node in get_nodes_in_group("placed_buildings"):
		if node.get("building_type_id") == &"gate":
			gate = node
	# Một slime đứng ngoài cổng (phía dưới), bị chặn.
	var slime := (load("res://slime.tscn") as PackedScene).instantiate() as Node2D
	scene.add_child(slime)
	slime.global_position = gate.global_position + Vector2(0, 22)
	slime.process_mode = Node.PROCESS_MODE_DISABLED
	player.global_position = gate.global_position + Vector2(0, -60)
	await _wait(20)
	await _shot("cong_dong.png")
	player.global_position = gate.global_position + Vector2(0, -4)
	await _wait(20)
	await _shot("cong_mo.png")
	quit(0)
