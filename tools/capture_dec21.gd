extends SceneTree

# Chụp ảnh kiểm tra bằng mắt (2026-12-21): chuỗi Rừng Nguyệt Ảnh — người giữ đèn (ngày), bóng người (đêm),
# đài đá có quái canh giữ, nghi thức. Chạy có cửa sổ:  Godot --path . --script tools/capture_dec21.gd
# Thêm `-- kuro` để chụp đêm thường và đêm Kuro, `-- truth` để chụp Sổ Sự Thật, `-- forge` để chụp vũ khí Tinh Luyện bị khóa, `-- mobs` để chụp 3 loài quái mới, `-- weapon` để chụp vũ khí trên tay, `-- levels` để chụp công trình cấp 1-3. Không lưu game.
func _initialize() -> void:
	call_deferred("_run")

func _shot(name: String) -> void:
	await process_frame
	await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://docs/screenshots/" + name))

func _wait_until_state(node: Node, state: int, max_frames: int) -> void:
	for i in max_frames:
		if int(node.get("current_state")) == state:
			return
		await process_frame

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
	var raid := scene.get_node_or_null("BaseRaid")
	if raid:
		raid.process_mode = Node.PROCESS_MODE_DISABLED
	await _wait(30)
	var narrative := scene.get_node("NarrativeUI")
	if narrative.visible:
		narrative.call("finish")
	var player: Node2D = scene.get_node("Player")
	var moon: Node2D = scene.get_node("MoonForest")
	var world_state := root.get_node("WorldState")
	var clock := root.get_node("WorldClock")
	var day_night: Node = scene.get_node("DayNight")
	var quests := root.get_node("QuestManager")

	if OS.get_cmdline_user_args().has("truth"):
		var statuses: Dictionary = quests.get("_quest_status")
		for id in [&"sys_00_first_night", &"moon_01_light", &"moon_02_keeper", &"moon_03_shadows", &"moon_04_altar"]:
			statuses[id] = 4
		var journal := scene.get_node("QuestJournal")
		journal.call("set_journal_visible", true)
		await _wait(5)
		journal.call("show_truth_book")
		await _wait(10)
		await _shot("so_su_that.png")
		quit(0)
		return
	if OS.get_cmdline_user_args().has("forge"):
		var inventory := root.get_node("InventoryManager")
		inventory.add_item(&"iron_ore", 30)
		inventory.add_item(&"wind_crystal", 3)
		var ui: CanvasLayer = scene.get_node("CraftingUI")
		ui.call("open_station", "workbench")
		ui.call("_select_recipe", &"weapon_sword_3")
		await _wait(15)
		await _shot("che_tao_tinh_luyen_khoa.png")
		quit(0)
		return
	if OS.get_cmdline_user_args().has("choice"):
		var choice_pages: Array[Dictionary] = [scene.get_node("MoonForest").CHOICE_PAGE]
		scene.get_node("NarrativeUI").call("play", choice_pages)
		await _wait(10)
		await _shot("nguyet_anh_lua_chon.png")
		quit(0)
		return
	if OS.get_cmdline_user_args().has("levels"):
		var base_manager := root.get_node("BaseManager")
		var inventory := root.get_node("InventoryManager")
		for item in [&"wood", &"stone", &"wooden_plank", &"processed_stone", &"iron_ore", &"gold_ore", &"basic_building_kit"]:
			inventory.add_item(item, 99)
		base_manager.unlock_base_for_debug()
		base_manager.set("is_build_mode", true)
		var row := 0
		for type_id in [&"watchtower", &"storage", &"fence", &"herb_garden"]:
			for lv in [1, 2, 3]:
				var want := Vector2i(54 + lv * 4, 30 + row * 5)
				var grid := want
				for d in 10:
					if str(base_manager._get_placement_block_reason(type_id, want + Vector2i(d, 0))).is_empty():
						grid = want + Vector2i(d, 0)
						break
				var ok: bool = base_manager.place_building(type_id, grid)
				if ok:
					var placed: Node = get_nodes_in_group("placed_buildings").back()
					placed.call("set_level", lv)
			row += 1
		base_manager.set("is_build_mode", false)
		player.global_position = Vector2(62 * 16, 46 * 16)
		var camera := player.get_node("Camera2D") as Camera2D
		camera.zoom = Vector2(1.5, 1.5)
		await _wait(30)
		await _shot("cong_trinh_theo_cap.png")
		player.global_position = Vector2(62 * 16, 34 * 16)
		await _wait(30)
		await _shot("cong_trinh_theo_cap_thap_kho.png")
		quit(0)
		return
	if OS.get_cmdline_user_args().has("weapon"):
		var party := root.get_node("PartyManager")
		var weapons: Dictionary = party.get("_weapons")
		var active: StringName = party.call("get_active_id")
		var camera := player.get_node("Camera2D") as Camera2D
		camera.zoom = Vector2(6, 6)
		for t in [[&"weapon_sword_3", "kiem"], [&"weapon_hammer_2", "bua"], [&"weapon_spear_1", "thuong"], [&"weapon_bow_2", "cung"], [&"weapon_magic_3", "gay"]]:
			weapons[active] = t[0]
			player.set("last_move_direction", Vector2.RIGHT)
			await _wait(6)
			await _shot("vu_khi_%s_cam.png" % t[1])
			player.set("last_attack_dir", Vector2(1, -0.3).normalized())
			player.set("attack_anim_timer", 0.1)
			player.set_physics_process(false)
			await _wait(2)
			await _shot("vu_khi_%s_danh.png" % t[1])
			player.set_physics_process(true)
			player.set("attack_anim_timer", 0.0)
		quit(0)
		return
	if OS.get_cmdline_user_args().has("mobs"):
		player.set("max_health", 9999.0)
		player.set("current_health", 9999.0)
		var shroom: Node2D = scene.get_node("ForestShroom3")
		player.global_position = shroom.global_position + Vector2(110, 10)
		await _wait(150)
		await _shot("quai_nam_phun.png")
		var hog: Node2D = scene.get_node("MineHog1")
		player.global_position = hog.global_position + Vector2(110, 0)
		await _wait_until_state(hog, 2, 300)
		await _wait(20)
		await _shot("quai_nhim_da.png")
		var lord: Node2D = scene.get_node("MineBossHogLord")
		player.global_position = lord.global_position + Vector2(-120, 20)
		await _wait_until_state(lord, 2, 300)
		await _wait(25)
		await _shot("boss_nhim_da_chua.png")
		world_state.set_flag(day_night.CYCLE_FLAG, float(clock.get_time()) - 0.66 * day_night.DAY_LENGTH)
		var bat: Node2D = scene.get_node("NightBat1")
		player.global_position = bat.global_position + Vector2(90, 20)
		await _wait(50)
		await _shot("quai_doi_dem.png")
		quit(0)
		return
	if OS.get_cmdline_user_args().has("kuro"):
		player.global_position = moon.get_ghost("sweeper").global_position + Vector2(26, 12)
		world_state.set_flag(day_night.CYCLE_FLAG, float(clock.get_time()) - 5.66 * day_night.DAY_LENGTH)
		await _wait(60)
		await _shot("dem_thuong_ngay6.png")
		world_state.set_flag(day_night.CYCLE_FLAG, float(clock.get_time()) - 6.66 * day_night.DAY_LENGTH)
		await _wait(60)
		await _shot("dem_kuro.png")
		quit(0)
		return
	world_state.set_flag(day_night.CYCLE_FLAG, float(clock.get_time()) - 0.1 * day_night.DAY_LENGTH)
	player.global_position = moon.get_keeper().global_position + Vector2(30, 10)
	await _wait(40)
	await _shot("nguyet_anh_giu_den.png")

	world_state.set_flag(day_night.CYCLE_FLAG, float(clock.get_time()) - 0.66 * day_night.DAY_LENGTH)
	for ghost_id in ["sweeper", "merchant", "child", "student"]:
		player.global_position = moon.get_ghost(ghost_id).global_position + Vector2(26, 12)
		await _wait(40)
		await _shot("nguyet_anh_bong_%s.png" % ghost_id)

	quests.call("_unlock_followups", &"sys_02_build")
	for id in [&"moon_01_light", &"moon_02_keeper", &"moon_03_shadows"]:
		quests.get("_quest_status")[id] = 4
	quests.get("_quest_status")[&"moon_04_altar"] = 2
	player.global_position = moon.get_altar().global_position + Vector2(0, 90)
	await _wait(60)
	await _shot("nguyet_anh_dai_da.png")
	player.global_position = moon.get_altar().global_position + Vector2(150, 40)
	await _wait(150)
	await _shot("nguyet_anh_dai_da_canh_giu.png")
	var guardian: Node2D = moon.get_guardian()
	if guardian:
		guardian.call("_die")
	await _wait(10)
	await _shot("nguyet_anh_nghi_thuc_chu.png")
	narrative.call("finish")
	await _wait(30)
	await _shot("nguyet_anh_nghi_thuc.png")
	player.set("current_health", 30.0)
	moon.call("use_luu_anh")
	await _wait(40)
	await _shot("hud_o_q_luu_anh.png")
	quit(0)
