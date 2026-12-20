extends SceneTree

# Chụp ảnh kiểm tra bằng mắt (2026-12-20, vòng 6–7): bảng chế tạo có nút "Đặt thợ làm" và dòng hàng đợi;
# bảng Nhân vật có dòng Thân thiết.
# Chạy có cửa sổ:  Godot --path . --script tools/capture_dec20k.gd
# Không lưu game; Dược sư giả lập chỉ thêm vào bộ nhớ.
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
	var raid := scene.get_node_or_null("BaseRaid")
	if raid:
		raid.process_mode = Node.PROCESS_MODE_DISABLED
	await _wait(30)

	var inventory := root.get_node("InventoryManager")
	inventory.add_item(&"herb", 7)
	inventory.add_item(&"slime_gel", 3)
	inventory.add_item(&"iron_ore", 3)
	inventory.add_item(&"wood", 5)
	var ui: CanvasLayer = scene.get_node("CraftingUI")
	# Chưa có thợ: nút khóa, dòng báo lý do.
	ui.call("open_station", "workbench")
	ui.call("_select_recipe", &"weapon_sword_1")
	await _wait(5)
	await _shot("che_tao_chua_co_tho.png")
	ui.call("set_crafting_visible", false)
	await _wait(3)

	var workers: Node = scene.get_node("WorkerManager")
	var worker = load("res://scripts/worker_manager.gd").Worker.new()
	worker.character_id = &"gacha_char_02"
	worker.job = &"alchemist"
	worker.assigned_id = &"herb_garden_1"
	workers.get("_workers")[&"gacha_char_02"] = worker
	workers.place_order(&"small_health_potion")
	workers.call("_tick_orders", 18.0)
	ui.call("open_station", "workbench")
	ui.call("_select_recipe", &"small_health_potion")
	await _wait(5)
	await _shot("che_tao_dat_tho.png")
	ui.call("set_crafting_visible", false)
	await _wait(3)

	# (vòng 7) Bảng Nhân vật có dòng Thân thiết.
	root.get_node("GachaManager").debug_unlock_all()
	var party := root.get_node("PartyManager")
	party.add_member(&"gacha_char_02")
	party.add_bond(&"gacha_char_02", 1900.0)
	var character_ui := scene.get_node("CharacterUI")
	character_ui.call("open", &"gacha_char_02", 0)
	await _wait(8)
	await _shot("nhan_vat_than_thiet.png")
	quit(0)
