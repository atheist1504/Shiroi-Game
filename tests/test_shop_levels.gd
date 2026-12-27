extends SceneTree

# Cửa hàng theo cấp: nâng trong bảng cửa hàng, cấp cao bán thêm vũ khí, thêm món giảm giá, giảm sâu hơn.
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
	var player: Node2D = scene.get_node("Player")
	scene.get_node("BaseRaid").process_mode = Node.PROCESS_MODE_DISABLED
	var center: Vector2 = base_manager.CAMP_CENTER
	for enemy in get_nodes_in_group("enemies"):
		if (enemy as Node2D).global_position.distance_to(center) < 400.0:
			enemy.free()

	_check(base_manager.get_shop_level() == 1 and base_manager.get_main_shop() == null, "Chưa xây Cửa hàng: cấp 1, không có cửa hàng chính")
	var stock_lv1: Dictionary = _stock(base_manager)
	_check(base_manager.get_shop_shelf().size() == 16 and base_manager.get_shop_deals().size() == 3, "Cấp 1: kệ 16 món, 3 món giảm giá")

	base_manager.unlock_base_for_debug()
	inventory.add_item(&"wooden_plank", 6)
	inventory.add_item(&"processed_stone", 4)
	player.global_position = center + Vector2(60, 0)
	base_manager._enter_build_mode()
	base_manager.place_building(&"shop", Vector2i(((center + Vector2(-110, -60)) / 16.0).floor()))
	base_manager._exit_build_mode()
	var shop: BaseBuilding = base_manager.get_main_shop()
	_check(shop != null and shop.is_upgradable() and shop.level == 1, "Cửa hàng nâng cấp được")
	_check(_stock(base_manager) == stock_lv1, "Xây xong (cấp 1) hàng không đổi")

	# Nâng từ bảng cửa hàng.
	var panel: CanvasLayer = base_manager.get("_shop_panel")
	panel.call("open")
	await process_frame
	var button: Button = panel.get("_upgrade_button")
	_check(button.visible and not button.disabled and button.text == "Cấp 1 → 2", "Bảng cửa hàng có nút nâng cấp")
	wallet.load_from_dict({"gold": 1000, "tinh_van": 0})
	inventory.load_from_dict({"slots": []})
	inventory.add_item(&"wooden_plank", 20)
	inventory.add_item(&"processed_stone", 20)
	inventory.add_item(&"basic_building_kit", 2)
	button.pressed.emit()
	_check(shop.level == 2 and int(wallet.get_gold()) == 900, "Bấm nâng lên cấp 2, trừ 100 vàng")
	var stock_lv2: Dictionary = _stock(base_manager)
	_check(base_manager.get_shop_shelf().size() == 21 and base_manager.get_shop_deals().size() == 4, "Cấp 2: kệ 21 món, 4 món giảm giá")
	var discounted := 0
	var max_discount := 0
	for item_id in stock_lv2:
		if int(stock_lv2[item_id]) > 0:
			discounted += 1
			max_discount = maxi(max_discount, int(stock_lv2[item_id]))
	_check(discounted == 4 and max_discount <= 50 and max_discount >= 15, "Cấp 2 có món giảm giá, giảm sâu hơn (15–45%)")
	_check(stock_lv2.has(&"weapon_sword_2") and not stock_lv2.has(&"weapon_sword_3"), "Cấp 2 bán vũ khí bậc 2, chưa có bậc 3")
	button.pressed.emit()
	_check(shop.level == 3 and button.disabled and button.text.contains("tối đa"), "Lên cấp 3 thì nút báo tối đa")
	_check(base_manager.get_shop_shelf().size() == 26 and base_manager.get_shop_deals().size() == 5, "Cấp 3: kệ 26 món, 5 món giảm giá")
	var gold_bar_seen := false
	for offset in 60:
		base_manager.shop_day_offset = offset
		gold_bar_seen = gold_bar_seen or base_manager.get_shop_deals().has(&"gold_bar")
	_check(_stock(base_manager).has(&"weapon_sword_3") and gold_bar_seen, "Cấp 3 bán vũ khí bậc 3, có ngày giảm giá Vàng khối")
	base_manager.shop_day_offset = 0
	var stock_lv3: Dictionary = _stock(base_manager)
	var item: StringName = base_manager.get_shop_deals().keys()[0]
	_check(base_manager.get_shop_buy_price(item, true) == maxi(1, int(round(int(base_manager.SHOP_PRICES[item]) * (100 - int(stock_lv3[item])) / 100.0))), "Giá mua ở tab Giảm giá theo mức giảm")
	panel.call("close")
	_finish()

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: ", description)
	else:
		print("FAIL: ", description)

func _finish() -> void:
	print("Shop level checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)

# Mọi món có bán hôm nay và mức giảm ở tab Giảm giá.
func _stock(base: Node) -> Dictionary:
	var stock := {}
	for item_id in base.get_shop_shelf():
		stock[item_id] = 0
	stock.merge(base.get_shop_deals(), true)
	return stock
