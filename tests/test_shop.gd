extends SceneTree

# Cửa hàng (docs/KINH_TE.md): xây trong Trại, F mở bảng mua, mua bằng vàng,
# thiếu vàng hoặc túi đầy thì không mua; lưu/tải giữ công trình.
const TEST_SLOT := 89

var _passed := 0
var _total := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	await physics_frame
	await physics_frame
	var base_manager := root.get_node("BaseManager")
	var inventory := root.get_node("InventoryManager")
	var wallet := root.get_node("WalletManager")
	var save_manager := root.get_node("SaveManager")
	var player: Node2D = scene.get_node("Player")
	scene.get_node("BaseRaid").process_mode = Node.PROCESS_MODE_DISABLED
	var center: Vector2 = base_manager.CAMP_CENTER
	for enemy in get_nodes_in_group("enemies"):
		if (enemy as Node2D).global_position.distance_to(center) < 400.0:
			enemy.free()

	_check(base_manager.get_definition(&"shop") != null, "Có định nghĩa công trình Cửa hàng")
	_check(base_manager.get("_building_buttons").has(&"shop"), "Cửa hàng có trong danh sách xây")

	# Xây Cửa hàng trong Trại, trừ nguyên liệu.
	base_manager.unlock_base_for_debug()
	inventory.add_item(&"wooden_plank", 6)
	inventory.add_item(&"processed_stone", 4)
	player.global_position = center + Vector2(60, 0)
	base_manager._enter_build_mode()
	var placed: bool = base_manager.place_building(&"shop", Vector2i(((center + Vector2(-110, -60)) / 16.0).floor()))
	base_manager._exit_build_mode()
	_check(placed and inventory.get_item_count(&"wooden_plank") == 0 and inventory.get_item_count(&"processed_stone") == 0, "Xây Cửa hàng tốn 6 Ván gỗ, 4 Đá chế biến")
	var shop := _find_shop()
	_check(shop != null, "Cửa hàng xuất hiện trong Trại")

	# Đứng cạnh: hiện chữ nhắc, F mở bảng.
	player.global_position = shop.global_position + Vector2(0, shop.get_footprint().y * 0.5 + 10)
	await _frames(3)
	_check(shop.is_upgrade_prompt_visible(), "Đứng cạnh Cửa hàng hiện chữ [F] Mở cửa hàng")
	var panel: CanvasLayer = base_manager.get("_shop_panel")
	_press_f()
	await _frames(3)
	_check(panel.visible and paused, "F cạnh Cửa hàng mở bảng, game tạm dừng")
	# Lưới ô có tab theo loại: Nguyên liệu (Ván gỗ, Đá chế biến) và Tiêu hao (Bình hồi phục nhỏ).
	var tabs := panel.find_child("Tabs", true, false)
	_check(tabs != null and tabs.get_child_count() == 2, "Có 2 tab loại vật phẩm")
	var material_tab := panel.find_child("Tab_%d" % ItemDefinition.Category.MATERIAL, true, false) as Button
	var consumable_tab := panel.find_child("Tab_%d" % ItemDefinition.Category.CONSUMABLE, true, false) as Button
	_check(material_tab != null and consumable_tab != null and material_tab.text == "Nguyên liệu" and consumable_tab.text == "Tiêu hao", "Tab Nguyên liệu và Tiêu hao")
	material_tab.pressed.emit()
	await _frames(1)
	_check(panel.find_child("Item_wooden_plank", true, false) != null and panel.find_child("Item_processed_stone", true, false) != null and panel.find_child("Item_small_health_potion", true, false) == null, "Tab Nguyên liệu chỉ có Ván gỗ, Đá chế biến")
	_check((panel.find_child("ItemGrid", true, false) as GridContainer).get_child_count() == 15, "Lưới đủ 15 ô (ô thừa để trống)")
	(panel.find_child("Tab_%d" % ItemDefinition.Category.CONSUMABLE, true, false) as Button).pressed.emit()
	await _frames(1)
	_check(panel.find_child("Item_small_health_potion", true, false) != null and panel.find_child("Item_wooden_plank", true, false) == null, "Tab Tiêu hao có Bình hồi phục nhỏ")
	(panel.find_child("Item_small_health_potion", true, false) as Button).pressed.emit()
	await _frames(1)
	var buy := panel.find_child("BuyButton", true, false) as Button
	_check(str((panel.find_child("DetailName", true, false) as Label).text) == "Bình hồi phục nhỏ", "Bấm ô thì cột phải hiện chi tiết món")
	_check(buy.disabled, "Không có vàng thì nút mua bị khóa")

	# Thiếu vàng: không mua được.
	_check(not base_manager.buy_shop_item(&"small_health_potion") and inventory.get_item_count(&"small_health_potion") == 0, "Thiếu vàng không mua được")

	# Đủ vàng: mua bằng nút, trừ đúng giá.
	wallet.add_gold(100)
	panel.call("refresh")
	await _frames(1)
	var potions_before := int(inventory.get_item_count(&"small_health_potion"))
	buy.pressed.emit()
	await _frames(2)
	_check(int(wallet.get_gold()) == 70 and inventory.get_item_count(&"small_health_potion") == potions_before + 1, "Mua Bình hồi phục nhỏ: -30 vàng, +1 bình")
	panel.call("select_category", ItemDefinition.Category.MATERIAL)
	panel.call("select_item", &"wooden_plank")
	buy.pressed.emit()
	await _frames(2)
	_check(int(wallet.get_gold()) == 50 and inventory.get_item_count(&"wooden_plank") == 1, "Mua Ván gỗ: -20 vàng")
	panel.call("select_item", &"processed_stone")
	buy.pressed.emit()
	await _frames(2)
	_check(int(wallet.get_gold()) == 25 and inventory.get_item_count(&"processed_stone") == 1, "Mua Đá chế biến: -25 vàng")
	panel.call("select_category", ItemDefinition.Category.CONSUMABLE)
	panel.call("select_item", &"small_health_potion")
	_check(buy.disabled, "Còn 25 vàng thì nút mua bình (30) bị khóa")
	_check(not base_manager.buy_shop_item(&"wood"), "Món không bán thì không mua được")
	# Nhập số lượng: tổng giá nhân theo số lượng, mua đúng số đó.
	wallet.add_gold(75)
	var spin := panel.find_child("AmountSpin", true, false) as SpinBox
	panel.call("select_category", ItemDefinition.Category.MATERIAL)
	panel.call("select_item", &"wooden_plank")
	spin.value = 4
	await _frames(1)
	_check(str((panel.find_child("TotalLabel", true, false) as Label).text) == "Tổng: 80 vàng" and not buy.disabled, "Số lượng 4: tổng Ván gỗ 80 vàng")
	spin.value = 6
	_check(buy.disabled, "Số lượng 6 (120 vàng) quá số vàng thì nút khóa")
	spin.value = 4
	var planks_before := int(inventory.get_item_count(&"wooden_plank"))
	buy.pressed.emit()
	await _frames(2)
	_check(int(wallet.get_gold()) == 20 and inventory.get_item_count(&"wooden_plank") == planks_before + 4, "Mua 4 Ván gỗ: -80 vàng, +4")
	spin.value = 1
	_press_f()
	await _frames(3)
	_check(not panel.visible and not paused, "F lần nữa đóng bảng, game chạy tiếp")

	# Túi đầy: không mua, không mất vàng.
	# Bỏ chồng Ván gỗ đang có để túi không còn chỗ cộng dồn.
	inventory.remove_item(&"wooden_plank", inventory.get_item_count(&"wooden_plank"))
	var filler := 0
	while inventory.can_add_item(&"stone", 1) and filler < 200:
		inventory.add_item(&"stone", 99)
		filler += 1
	wallet.add_gold(100)
	var gold_full := int(wallet.get_gold())
	_check(not inventory.can_add_item(&"wooden_plank", 1) and not base_manager.buy_shop_item(&"wooden_plank") and int(wallet.get_gold()) == gold_full, "Túi đầy thì không mua, không mất vàng")
	inventory.remove_item(&"stone", inventory.get_item_count(&"stone"))

	# Lưu rồi tải: Cửa hàng vẫn còn.
	player.global_position = center + Vector2(0, 120)
	save_manager.set("is_busy", false)
	save_manager.set("_last_op_tick", 0)
	_check(bool(save_manager.save_game(TEST_SLOT)), "Lưu game")
	save_manager.set("is_busy", false)
	save_manager.set("_last_op_tick", 0)
	_check(bool(save_manager.load_game(TEST_SLOT)), "Tải game")
	await _frames(2)
	_check(_find_shop() != null, "Tải lại vẫn còn Cửa hàng")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(str(save_manager.call("get_save_path", TEST_SLOT))))
	print("Shop checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)

func _find_shop() -> BaseBuilding:
	for node in get_nodes_in_group("placed_buildings"):
		if node.building_type_id == &"shop" and not node.is_queued_for_deletion():
			return node
	return null

func _press_f() -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_F
		event.keycode = KEY_F
		event.pressed = pressed
		Input.parse_input_event(event)

func _frames(count: int) -> void:
	for i in count:
		await process_frame

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: " + description)
	else:
		printerr("FAIL: " + description)
