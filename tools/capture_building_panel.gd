extends SceneTree

# Chụp Trại không còn chữ nổi, bảng công trình, tab Công trình của Thư viện (2026-12-22). Chạy có cửa sổ:
# Godot --path . --script tools/capture_building_panel.gd . Không lưu game.
func _initialize() -> void:
	call_deferred("_run")

func _wait(n: int) -> void:
	for i in n:
		await process_frame

func _shot(name: String) -> void:
	await _wait(8)
	root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://docs/screenshots/" + name))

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
	scene.get_node("BaseRaid").process_mode = Node.PROCESS_MODE_DISABLED
	await _wait(30)
	if scene.get_node("NarrativeUI").visible:
		scene.get_node("NarrativeUI").call("finish")
	var base := root.get_node("BaseManager")
	base.unlock_base_for_debug()
	var center: Vector2 = base.CAMP_CENTER
	scene.get_node("Player").global_position = center + Vector2(-60, 50)
	var spots := {&"watchtower": Vector2(-110, 40), &"herb_garden": Vector2(-150, -50), &"house": Vector2(90, -50), &"storage": Vector2(100, 60)}
	var made := {}
	for type_id in spots:
		var building := base.BUILDING_SCENE.instantiate() as BaseBuilding
		building.configure(base.get_definition(type_id), StringName("cap_" + str(type_id)), base.BASE_ID, Vector2i(((center + spots[type_id]) / 16.0).floor()), false)
		scene.add_child(building)
		made[type_id] = building
	made[&"watchtower"].hired = 3
	root.get_node("InventoryManager").add_item(&"wooden_plank", 4)
	root.get_node("InventoryManager").add_item(&"processed_stone", 5)
	await _wait(200)
	await _shot("trai_khong_chu.png")
	made[&"watchtower"].take_damage(90.0)
	base.open_building_panel(made[&"watchtower"])
	await _shot("bang_cong_trinh.png")
	base.get("_building_panel").close()
	var library := scene.get_node("TacticsLibrary")
	library.set_open(true)
	library.show_tab(&"buildings")
	await _shot("thu_vien_cong_trinh.png")
	quit(0)
