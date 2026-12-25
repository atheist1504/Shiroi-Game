extends SceneTree

# Chụp Hình 3.2-3.8 cho báo cáo (2026-12-25), máu và thông báo như khi chơi thật, không dùng chữ (Debug).
# Chạy có cửa sổ: Godot --path . --script tools/capture_report.gd   Không lưu game.
var _scene: Node
var _player: Node2D

func _initialize() -> void:
	call_deferred("_run")

func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout

func _shot(name: String) -> void:
	await process_frame
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://docs/screenshots/" + name))

func _time_of_day(phase: float) -> void:
	var day_night := _scene.get_node("DayNight")
	root.get_node("WorldState").set_flag(day_night.CYCLE_FLAG, float(root.get_node("WorldClock").get_time()) - phase * day_night.DAY_LENGTH)

func _run() -> void:
	root.size = Vector2i(1280, 720)
	_scene = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(_scene)
	current_scene = _scene
	await _wait(0.3)
	var title := _scene.get_node("TitleMenu")
	if title.visible:
		title.call("_close", &"new")
	paused = false
	_scene.get_node("FirstNight").call("skip_night")
	_scene.get_node("BaseRaid").process_mode = Node.PROCESS_MODE_DISABLED
	_scene.get_node("TutorialTips").process_mode = Node.PROCESS_MODE_DISABLED
	await _wait(0.5)
	if _scene.get_node("NarrativeUI").visible:
		_scene.get_node("NarrativeUI").call("finish")
	_player = _scene.get_node("Player")
	var party := root.get_node("PartyManager")
	var base := root.get_node("BaseManager")
	var inventory := root.get_node("InventoryManager")
	party.set_player_name("Shiroi")
	root.get_node("GachaManager").get("_roster")[&"gacha_char_02"] = {"rank": 0, "souls": 0}
	root.get_node("GachaManager").roster_changed.emit()
	party.add_member(&"gacha_char_02")
	root.get_node("WorldState").set_flag(&"base_unlocked_hope_valley_base", true)
	_time_of_day(0.2)
	var center: Vector2 = base.CAMP_CENTER
	for enemy in get_nodes_in_group("enemies"):
		if (enemy as Node2D).global_position.distance_to(center) < 400.0:
			enemy.free()
	_player.global_position = center + Vector2(-30, 60)
	await _wait(9.0)
	await _shot("bc_man_hinh_choi.png")

	for item in [&"wood", &"stone", &"wooden_plank", &"processed_stone"]:
		inventory.add_item(item, 30)
	await _wait(6.0)
	base._enter_build_mode()
	await _wait(0.5)
	await _shot("bc_xay_dung.png")
	base._exit_build_mode()

	var station := base.BUILDING_SCENE.instantiate() as BaseBuilding
	station.configure(base.get_definition(&"lumber_camp"), &"cap_lumber", base.BASE_ID, Vector2i(((center + Vector2(60, 30)) / 16.0).floor()), false)
	_scene.add_child(station)
	station.hired = 2
	station.stock = {&"wood": 12}
	_player.global_position = station.global_position + Vector2(-40, 20)
	root.get_node("WalletManager").add_gold(300)
	await _wait(1.0)
	base.open_staff_panel(station)
	await _wait(0.5)
	await _shot("bc_giao_viec.png")
	base.get("_staff_panel").call("close")

	root.get_node("WalletManager").add_tinh_van(160)
	await _wait(5.0)
	var gacha := _scene.get_node("GachaUI")
	gacha.set_gacha_visible(true)
	await _wait(0.5)
	await _shot("bc_trieu_hoi.png")
	gacha.set_gacha_visible(false)

	_player.global_position = Vector2(1768, 900)
	_time_of_day(0.75)
	await _wait(6.0)
	await _shot("bc_tan_tich_dem.png")

	var moon := _scene.get_node("MoonForest")
	root.get_node("QuestManager").get("_quest_status")[&"moon_04_altar"] = 2
	_player.global_position = moon.get_altar().global_position + Vector2(150, 40)
	await _wait(2.0)
	await _shot("bc_nguyet_anh.png")
	root.get_node("QuestManager").get("_quest_status")[&"moon_04_altar"] = 0

	_time_of_day(0.2)
	_player.call("heal", 1000.0)
	var lord: Node2D = _scene.get_node("MineBossHogLord")
	_player.global_position = lord.global_position + Vector2(-110, 25)
	lord.call("take_damage", 180.0)
	for i in 900:
		if int(lord.get("current_state")) == 2 and i > 60:
			break
		await process_frame
	await _wait(0.35)
	await _shot("bc_boss.png")
	quit(0)
