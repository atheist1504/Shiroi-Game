extends SceneTree

# Thương nhân lang thang (2026-12-20).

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
	var merchant: Node2D = scene.get_node_or_null("WanderingMerchant")
	_check(merchant != null, "Có nút WanderingMerchant trong main.tscn")
	var day_night: Node = scene.get_node("DayNight")
	var clock := root.get_node("WorldClock")
	var wallet := root.get_node("WalletManager")
	var inventory := root.get_node("InventoryManager")
	var base_manager := root.get_node("BaseManager")
	var player: Node2D = scene.get_node("Player")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED

	_check(not merchant.is_present(), "Chưa có chu kỳ ngày thì chưa có thương nhân")
	scene.get_node("FirstNight").call("skip_night")
	base_manager.unlock_base_for_debug()
	day_night.set("_check_left", 0.0)
	await _frames(3)

	# Tìm một ngày có ghé (gieo theo ngày nên luôn như nhau).
	var visits := 0
	var visit_day := -1
	for i in 10:
		if merchant.visits_today():
			visits += 1
			if visit_day < 0:
				visit_day = merchant.get_day()
		clock.advance(day_night.DAY_LENGTH)
	_check(visits >= 2 and visits <= 8, "10 ngày có khoảng một nửa số ngày ghé (%d)" % visits)
	_check(visit_day > 0, "Tìm được ngày có thương nhân")
	# Quay đồng hồ về sáng ngày đó.
	var start := float(root.get_node("WorldState").get_flag(day_night.CYCLE_FLAG, 0.0))
	clock.load_from_dict({"schema_version": 1, "elapsed": start + (visit_day - 1) * day_night.DAY_LENGTH + 10.0})
	_check(merchant.get_day() == visit_day and merchant.is_present(), "Sáng ngày ghé thì có mặt ở Trại")
	merchant.set("_check_left", 0.0)
	await _frames(3)
	_check(merchant.visible and merchant.global_position.distance_to(Vector2(944, 640)) < 120.0, "Đứng cạnh đống lửa Trại")
	var stock: Array = merchant.get_stock()
	_check(stock.size() == 3 and stock == merchant.get_stock(), "Bán 3 món, cùng ngày cùng hàng")
	var not_in_shop := true
	for item_id in stock:
		not_in_shop = not_in_shop and not base_manager.SHOP_POOL.has(item_id) and inventory.get_item_def(item_id) != null
	_check(not_in_shop, "Hàng hiếm, có thật, không có trên kệ Cửa hàng thường")

	# Mở bảng bằng F khi đứng gần, mua tối đa 2 mỗi món.
	player.global_position = merchant.global_position + Vector2(10, 0)
	await _frames(2)
	var event := InputEventKey.new()
	event.physical_keycode = KEY_F
	event.pressed = true
	merchant._unhandled_input(event)
	_check(merchant.is_panel_open(), "Bấm F mở bảng mua")
	var item: StringName = stock[0]
	var price: int = merchant.get_price(item)
	_check(price == ceili(int(base_manager.SHOP_PRICES[item]) * 1.2), "Giá cao hơn Cửa hàng 20%")
	wallet.add_gold(price * 3)
	var gold := int(wallet.get_gold())
	var have := int(inventory.get_item_count(item))
	_check(merchant.buy(item) and merchant.buy(item), "Mua được 2 lần")
	_check(int(inventory.get_item_count(item)) == have + 2 and int(wallet.get_gold()) == gold - price * 2, "Nhận 2 món, trừ đúng vàng")
	_check(not merchant.buy(item) and merchant.get_left(item) == 0, "Món thứ 3 không bán")
	# (2026-12-21) Esc qua đường nhập thật: đóng bảng mua, không bật bảng Tạm dừng.
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	root.push_input(esc)
	await _frames(2)
	_check(not merchant.is_panel_open() and not paused, "Esc đóng bảng mua, không tạm dừng game")
	merchant._unhandled_input(event)

	# Tối thì rời đi.
	clock.advance(day_night.DAY_LENGTH * 0.7)
	merchant.set("_check_left", 0.0)
	await _frames(3)
	_check(not merchant.is_present() and not merchant.visible and not merchant.is_panel_open(), "Đêm thì thương nhân rời đi, đóng bảng")

	# (2026-12-21) Ngày không ghé Trại: thỉnh thoảng đứng ở một chỗ ngoài bản đồ, không trùng ngày ghé Trại.
	var field_day := -1
	var overlap := false
	for day in range(1, 60):
		clock.load_from_dict({"schema_version": 1, "elapsed": start + (day - 1) * day_night.DAY_LENGTH + 10.0})
		var spot: int = merchant.field_spot_today()
		overlap = overlap or (spot >= 0 and merchant.visits_today())
		if spot >= 0 and field_day < 0:
			field_day = day
	_check(field_day > 0 and not overlap, "Có ngày đứng ngoài bản đồ, không trùng ngày ghé Trại")
	clock.load_from_dict({"schema_version": 1, "elapsed": start + (field_day - 1) * day_night.DAY_LENGTH + 10.0})
	merchant.set("_check_left", 0.0)
	await _frames(3)
	var field_spot: Vector2 = merchant.FIELD_SPOTS[merchant.field_spot_today()]
	_check(merchant.visible and merchant.global_position.distance_to(field_spot) < 60.0 and merchant.global_position.distance_to(Vector2(944, 640)) > 200.0, "Đứng ở chỗ ngoài bản đồ, xa Trại")
	_finish()

func _frames(count: int) -> void:
	for _i in count:
		await process_frame

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: " + description)
	else:
		printerr("FAIL: " + description)

func _finish() -> void:
	print("%d/%d PASS" % [_passed, _total])
	quit(0 if _passed == _total else 1)
