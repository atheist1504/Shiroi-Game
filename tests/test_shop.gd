extends SceneTree

# Cửa hàng (docs/KINH_TE.md): xây trong Trại, F mở bảng; hàng đổi theo ngày, giảm giá ngẫu nhiên;
# mua bằng vàng (thiếu vàng hoặc túi đầy thì không mua), bán lại nửa giá; lưu/tải giữ công trình.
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
	_check(base_manager.is_player_near_building(shop) and shop.find_children("*", "Label", true, false).is_empty(), "Đứng cạnh Cửa hàng: trong tầm F, không có chữ nổi")
	var panel: CanvasLayer = base_manager.get("_shop_panel")
	_press_f()
	await _frames(3)
	_check(panel.visible and paused, "F cạnh Cửa hàng mở bảng, game tạm dừng")
	# Hàng theo ngày: 6 món từ SHOP_POOL, 1–2 món giảm 10–40%; cùng ngày cùng hàng, khác ngày đổi hàng.
	var stock: Dictionary = base_manager.get_shop_stock()
	var discounted := 0
	var stock_ok := stock.size() == 6
	for item_id in stock:
		stock_ok = stock_ok and base_manager.SHOP_POOL.has(item_id)
		var d := int(stock[item_id])
		if d > 0:
			discounted += 1
			stock_ok = stock_ok and d % 10 == 0 and d >= 10 and d <= 40
	_check(stock_ok and discounted >= 1 and discounted <= 2, "Hàng hôm nay: 6 món trong danh sách, 1–2 món giảm 10–40%%: %s" % str(stock))
	_check(base_manager.get_shop_stock() == stock, "Gọi lại cùng ngày ra cùng hàng")
	var changed := false
	for offset in range(1, 6):
		base_manager.shop_day_offset = offset
		changed = changed or base_manager.get_shop_stock().keys() != stock.keys()
	_check(changed, "Sang ngày khác thì đổi hàng")
	# Chọn một ngày có món X (không giảm, xếp chồng được) và món Y đang giảm để kiểm thử.
	var x := &""
	var y := &""
	for offset in 200:
		base_manager.shop_day_offset = offset
		stock = base_manager.get_shop_stock()
		x = &""
		y = &""
		for item_id in stock:
			var def = inventory.get_item_def(item_id)
			if int(stock[item_id]) == 0 and def.max_stack > 1 and x == &"":
				x = item_id
			elif int(stock[item_id]) > 0 and def.max_stack > 1 and y == &"":
				y = item_id
		if x != &"" and y != &"" and inventory.get_item_def(x).category != inventory.get_item_def(y).category:
			break
	_check(x != &"" and y != &"", "Tìm được ngày có món thường %s và món giảm giá %s" % [x, y])
	panel.call("refresh")
	await _frames(1)
	var x_def = inventory.get_item_def(x)
	var x_price := int(base_manager.SHOP_PRICES[x])
	var y_price := int(round(int(base_manager.SHOP_PRICES[y]) * (100 - int(stock[y])) / 100.0))
	var categories := {}
	for item_id in stock:
		categories[inventory.get_item_def(item_id).category] = true
	var tabs := panel.find_child("Tabs", true, false)
	_check(tabs != null and tabs.get_child_count() == categories.size(), "Mỗi loại có hàng một tab (%d)" % categories.size())
	panel.call("select_category", int(x_def.category))
	await _frames(1)
	_check(panel.find_child("Item_%s" % x, true, false) != null and panel.find_child("Item_%s" % y, true, false) == null, "Tab của %s chỉ có món cùng loại" % x)
	_check((panel.find_child("ItemGrid", true, false) as GridContainer).get_child_count() >= 15, "Lưới ít nhất 15 ô (ô thừa để trống)")
	(panel.find_child("Item_%s" % x, true, false) as Button).pressed.emit()
	await _frames(1)
	var buy := panel.find_child("BuyButton", true, false) as Button
	_check(str((panel.find_child("DetailName", true, false) as Label).text) == x_def.name, "Bấm ô thì cột phải hiện chi tiết món")
	_check(buy.disabled, "Không có vàng thì nút mua bị khóa")
	_check(not base_manager.buy_shop_item(x) and inventory.get_item_count(x) == 0, "Thiếu vàng không mua được")

	# Đủ vàng: mua bằng nút, trừ đúng giá; món giảm giá trừ giá đã giảm.
	wallet.add_gold(x_price + y_price)
	panel.call("refresh")
	await _frames(1)
	buy.pressed.emit()
	await _frames(2)
	_check(int(wallet.get_gold()) == y_price and inventory.get_item_count(x) == 1, "Mua %s: -%d vàng (giá gốc)" % [x, x_price])
	panel.call("select_category", int(inventory.get_item_def(y).category))
	panel.call("select_item", y)
	await _frames(1)
	var y_slot := panel.find_child("Item_%s" % y, true, false)
	_check(y_slot.find_child("Discount", true, false) != null and str((y_slot.find_child("Discount", true, false) as Label).text) == "-%d%%" % int(stock[y]), "Ô món giảm giá có nhãn -%d%%" % int(stock[y]))
	_check(str((panel.find_child("TotalLabel", true, false) as Label).text) == "Tổng: %d vàng" % y_price, "Món giảm giá hiện giá đã giảm %d" % y_price)
	var y_before := int(inventory.get_item_count(y))
	buy.pressed.emit()
	await _frames(2)
	_check(int(wallet.get_gold()) == 0 and inventory.get_item_count(y) == y_before + 1, "Mua %s giảm giá: -%d vàng" % [y, y_price])
	var not_stocked := &""
	for item_id in base_manager.SHOP_POOL:
		if not stock.has(item_id):
			not_stocked = item_id
			break
	wallet.add_gold(1000)
	_check(not base_manager.buy_shop_item(not_stocked), "Món không có trên kệ hôm nay thì không mua được")
	wallet.spend_gold(int(wallet.get_gold()))
	# Nhập số lượng: tổng giá nhân theo số lượng, mua đúng số đó.
	wallet.add_gold(x_price * 4)
	var spin := panel.find_child("AmountSpin", true, false) as SpinBox
	panel.call("select_category", int(x_def.category))
	panel.call("select_item", x)
	spin.value = 4
	await _frames(1)
	_check(str((panel.find_child("TotalLabel", true, false) as Label).text) == "Tổng: %d vàng" % (x_price * 4) and not buy.disabled, "Số lượng 4: tổng %d vàng" % (x_price * 4))
	spin.value = 5
	_check(buy.disabled, "Số lượng 5 quá số vàng thì nút khóa")
	spin.value = 4
	buy.pressed.emit()
	await _frames(2)
	_check(int(wallet.get_gold()) == 0 and inventory.get_item_count(x) == 5, "Mua 4 %s: có 5" % x)

	# Bán: chế độ Bán liệt kê món trong túi, nhận 50% giá gốc, không bán quá số đang có.
	(panel.find_child("ModeSell", true, false) as Button).pressed.emit()
	await _frames(1)
	panel.call("select_category", int(x_def.category))
	panel.call("select_item", x)
	await _frames(1)
	var sell_price := int(base_manager.SHOP_PRICES[x]) * 50 / 100
	_check(buy.text == "Bán" and int(spin.max_value) == 5, "Chế độ Bán: nút Bán, số lượng tối đa bằng số đang có (5)")
	spin.value = 2
	await _frames(1)
	_check(str((panel.find_child("TotalLabel", true, false) as Label).text) == "Nhận: %d vàng" % (sell_price * 2), "Bán 2 %s nhận %d vàng" % [x, sell_price * 2])
	buy.pressed.emit()
	await _frames(2)
	_check(int(wallet.get_gold()) == sell_price * 2 and inventory.get_item_count(x) == 3, "Bán 2 %s: +%d vàng, còn 3" % [x, sell_price * 2])
	_check(not base_manager.sell_shop_item(x, 4) and inventory.get_item_count(x) == 3, "Không bán quá số đang có")
	_check(not base_manager.can_sell_shop_item(&"khong_co_mon_nay"), "Món không có giá thì không bán được")
	spin.value = 3
	buy.pressed.emit()
	await _frames(2)
	_check(inventory.get_item_count(x) == 0 and panel.find_child("Item_%s" % x, true, false) == null, "Bán hết thì ô %s biến mất khỏi lưới bán" % x)
	(panel.find_child("ModeBuy", true, false) as Button).pressed.emit()
	await _frames(1)
	_check(buy.text == "Mua", "Về chế độ Mua")
	spin.value = 1
	_press_f()
	await _frames(3)
	_check(not panel.visible and not paused, "F lần nữa đóng bảng, game chạy tiếp")

	# Túi đầy: không mua, không mất vàng.
	# Bỏ chồng món X đang có để túi không còn chỗ cộng dồn.
	inventory.remove_item(x, inventory.get_item_count(x))
	var filler_id := &"wood" if x == &"stone" else &"stone"
	var filler := 0
	while inventory.can_add_item(filler_id, 1) and filler < 200:
		inventory.add_item(filler_id, 99)
		filler += 1
	wallet.add_gold(1000)
	var gold_full := int(wallet.get_gold())
	_check(not inventory.can_add_item(x, 1) and not base_manager.buy_shop_item(x) and int(wallet.get_gold()) == gold_full, "Túi đầy thì không mua, không mất vàng")
	inventory.remove_item(filler_id, inventory.get_item_count(filler_id))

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
