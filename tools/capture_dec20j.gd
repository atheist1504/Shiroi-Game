extends SceneTree

# Chụp ảnh kiểm tra bằng mắt (2026-12-20, vòng 5): bảng Cài đặt có nút đổi phím (thường và đang chờ phím),
# Túi đồ có Bánh mật hoa, HUD ghi "· No" sau khi ăn, trạm khai thác có người lúc nghỉ đêm và lúc trú bão. Chạy có cửa sổ:
#   Godot --path . --script tools/capture_dec20j.gd
# Không lưu game, không đổi phím (chỉ mở trạng thái chờ rồi hủy).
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

	# Bảng Cài đặt.
	var menu: CanvasLayer = scene.get_node("PauseMenu")
	menu.call("pause_game")
	menu.call("open_settings")
	await _wait(5)
	await _shot("cai_dat_doi_phim.png")
	menu.call("start_rebind", &"skill_e")
	await _wait(3)
	await _shot("cai_dat_cho_phim.png")
	menu.set("waiting_action", &"")
	menu.call("resume_game")
	await _wait(5)

	# Túi đồ có Bánh mật hoa.
	var inventory := root.get_node("InventoryManager")
	inventory.add_item(&"honey_cake", 3)
	var inventory_ui := scene.get_node("InventoryUI")
	inventory_ui.call("set_inventory_visible", true)
	await _wait(5)
	await _shot("tui_banh_mat_hoa.png")
	inventory_ui.call("set_inventory_visible", false)
	await _wait(3)
	inventory.use_item(&"honey_cake")
	await _wait(40)
	await _shot("hud_no_bung.png")

	# Trạm khai thác có 2 người: đêm và bão.
	var base_manager := root.get_node("BaseManager")
	base_manager.unlock_base_for_debug()
	inventory.add_item(&"wood", 30)
	inventory.add_item(&"stone", 30)
	inventory.add_item(&"wooden_plank", 20)
	inventory.add_item(&"processed_stone", 20)
	var center: Vector2 = base_manager.CAMP_CENTER
	base_manager._enter_build_mode()
	base_manager.place_building(&"herb_garden", _find_free_grid(base_manager, Rect2(center - Vector2(150, 150), Vector2(300, 300))))
	base_manager._exit_build_mode()
	var garden: Node2D = null
	for node in get_nodes_in_group("placed_buildings"):
		if node.get("building_type_id") == &"herb_garden":
			garden = node
	garden.set("hired", 2)
	player.global_position = garden.global_position + Vector2(0, 40)
	var world_state := root.get_node("WorldState")
	var clock := root.get_node("WorldClock")
	var day_night: Node = scene.get_node("DayNight")
	var weather: Node = scene.get_node("Weather")
	var length: float = day_night.DAY_LENGTH
	var day := 2
	while weather.happens_on(day):
		day += 1
	world_state.set_flag(day_night.CYCLE_FLAG, float(clock.get_time()) - (day - 1 + 0.85) * length)
	day_night.set("_check_left", 0.0)
	await _wait(60)
	await _shot("tram_nghi_dem.png")
	var storm_day := 2
	while not weather.happens_on(storm_day):
		storm_day += 1
	world_state.set_flag(day_night.CYCLE_FLAG, float(clock.get_time()) - (storm_day - 1 + weather.START_PHASE + 0.05) * length)
	day_night.set("_check_left", 0.0)
	await _wait(60)
	await _shot("tram_tru_bao.png")
	quit(0)

func _find_free_grid(base_manager: Node, area: Rect2) -> Vector2i:
	var start := Vector2i((area.position / 16.0).ceil())
	var size := Vector2i((area.size / 16.0).floor())
	for y in range(0, size.y, 2):
		for x in range(0, size.x, 2):
			var grid := start + Vector2i(x, y)
			if str(base_manager._get_placement_block_reason(&"herb_garden", grid)).is_empty():
				return grid
	return start
