extends SceneTree

# Chụp ảnh kiểm tra bằng mắt (2026-12-20, vòng 3): bảng Xây dựng 12 ô, giếng + tường đá
# trong Trại, nấm phát sáng ban đêm, bão. Chạy có cửa sổ:
#   Godot --path . --script tools/capture_dec20c.gd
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
	inventory.add_item(&"stone", 20)
	inventory.add_item(&"wooden_plank", 10)
	inventory.add_item(&"processed_stone", 10)
	var center: Vector2 = base_manager.CAMP_CENTER
	player.global_position = center + Vector2(0, 40)

	# 1. Bảng Xây dựng (12 ô).
	base_manager._enter_build_mode()
	await _wait(10)
	await _shot("xay_dung_12_o.png")
	# 2. Giếng + 3 đoạn tường đá + 1 rào nối sát.
	var well_grid := Vector2i(((center + Vector2(-70, 50)) / 16.0).floor())
	base_manager.place_building(&"well", well_grid)
	var wall_grid := Vector2i(((center + Vector2(-20, 110)) / 16.0).floor())
	for i in 3:
		base_manager.place_building(&"stone_wall", wall_grid + Vector2i(i * 2, 0))
	base_manager.place_building(&"fence", wall_grid + Vector2i(6, 0))
	base_manager._exit_build_mode()
	player.global_position = base_manager.CAMP_CENTER + Vector2(-60, 90)
	await _wait(20)
	await _shot("gieng_tuong_da.png")

	# 3. Nấm phát sáng ban đêm.
	var day_night: Node = scene.get_node("DayNight")
	day_night.set("_check_left", 0.0)
	await _wait(3)
	root.get_node("WorldClock").advance(day_night.DAY_LENGTH * 0.7)
	var mushrooms: Node = scene.get_node("NightMushrooms")
	player.global_position = mushrooms.get_spot("forest_a").global_position + Vector2(10, 12)
	await _wait(40)
	await _shot("nam_phat_sang.png")

	# 4. Bão: ngày có bão kế tiếp, 35% ngày, đứng ở Trại.
	var weather: Node = scene.get_node("Weather")
	var clock := root.get_node("WorldClock")
	var day: int = int(day_night.get_day_number()) + 1
	while not weather.happens_on(day):
		day += 1
	var cycle_start := float(root.get_node("WorldState").get_flag(day_night.CYCLE_FLAG, 0.0))
	clock.advance(cycle_start + (day - 1 + 0.35) * day_night.DAY_LENGTH - float(clock.get_time()))
	player.global_position = base_manager.CAMP_CENTER + Vector2(-60, 90)
	await _wait(60)
	await _shot("bao.png")
	quit(0)
