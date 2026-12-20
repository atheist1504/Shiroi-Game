extends SceneTree

# Bánh mật hoa (2026-12-20, docs/KINH_TE.md, giả định của Claude): bàn chế tạo 2 Mật hoa + 1 Thảo dược;
# ăn thì no bụng 300 giây giờ game: người ra sân hồi thể lực x1,5 và tự hồi 1 máu/giây; ăn lại đặt lại thời gian;
# cờ player_fed_until (lưu/tải giữ).

var _passed := 0
var _total := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	await process_frame
	await physics_frame
	var inventory := root.get_node("InventoryManager")
	var crafting := root.get_node("CraftingManager")
	var world_state := root.get_node("WorldState")
	var clock := root.get_node("WorldClock")
	var base_manager := root.get_node("BaseManager")
	var player: Node2D = scene.get_node("Player")
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
		node.global_position = Vector2(-5000, -5000)
	world_state.set_flag(&"player_fed_until", 0.0)

	var definition = inventory.get_item_def(&"honey_cake")
	_check(definition != null and definition.name == "Bánh mật hoa" and definition.category == ItemDefinition.Category.CONSUMABLE, "Có vật phẩm Bánh mật hoa, dùng được")
	var recipe = crafting.get_recipe(&"honey_cake")
	_check(recipe != null and str(recipe.materials) == str({&"mat_hoa": 2, &"herb": 1}), "Công thức 2 Mật hoa + 1 Thảo dược")
	var on_workbench := false
	for r in crafting.get_recipes_for_station("workbench"):
		if r.id == &"honey_cake":
			on_workbench = true
	_check(on_workbench, "Chế ở bàn chế tạo")
	for item_id in [&"mat_hoa", &"herb", &"honey_cake"]:
		_set_count(inventory, item_id, 0)
	_check(not crafting.can_craft(&"honey_cake"), "Thiếu Mật hoa thì không chế được")
	inventory.add_item(&"mat_hoa", 4)
	inventory.add_item(&"herb", 2)
	_check(crafting.craft(&"honey_cake") and inventory.get_item_count(&"honey_cake") == 1 and inventory.get_item_count(&"mat_hoa") == 2, "Chế được 1 bánh, trừ nguyên liệu")
	_check(int(base_manager.SHOP_PRICES.get(&"honey_cake", 0)) == 60, "Giá gốc 60 vàng")

	# Chưa ăn: hồi thể lực thường, không tự hồi máu.
	_check(inventory.fed_time_left() == 0.0, "Chưa ăn thì không no")
	player.set("stamina_regen_timer", 0.0)
	player.set("stamina", 10.0)
	player.set("current_health", 50.0)
	var regen := float(player.get("stamina_regen_rate"))
	player.call("_physics_process", 1.0)
	var normal_gain := float(player.get("stamina")) - 10.0
	_check(is_equal_approx(normal_gain, regen) and is_equal_approx(float(player.get("current_health")), 50.0), "Chưa no: thể lực +%.0f/giây, máu không tự hồi" % normal_gain)

	_check(inventory.use_item(&"honey_cake") and inventory.get_item_count(&"honey_cake") == 0, "Ăn bánh: mất 1 bánh")
	_check(absf(inventory.fed_time_left() - 300.0) < 1.0, "No bụng 300 giây")
	var party_ui := scene.get_node("PartyUI")
	party_ui.call("_refresh_hud")
	_check(_fed_tag_visible(party_ui), "Thẻ người ra sân trên HUD hiện nhãn \"No\"")
	player.set("stamina_regen_timer", 0.0)
	player.set("stamina", 10.0)
	player.call("_physics_process", 1.0)
	_check(is_equal_approx(float(player.get("stamina")) - 10.0, regen * 1.5), "No: thể lực hồi x1,5")
	_check(is_equal_approx(float(player.get("current_health")), 51.0), "No: tự hồi 1 máu/giây")
	player.set("current_health", float(player.get("max_health")))
	player.call("_physics_process", 1.0)
	_check(is_equal_approx(float(player.get("current_health")), float(player.get("max_health"))), "Đầy máu thì không vượt quá")

	# Lưu/tải giữ giờ no.
	var saved: Dictionary = world_state.to_dict()
	world_state.set_flag(&"player_fed_until", 0.0)
	_check(inventory.fed_time_left() == 0.0, "Xóa cờ thì hết no")
	world_state.load_from_dict(saved)
	_check(inventory.fed_time_left() > 250.0, "Tải lại giữ giờ no")

	# Ăn lại: đặt lại đủ 300 giây, không cộng dồn.
	clock.advance(200.0)
	inventory.add_item(&"honey_cake", 1)
	_check(inventory.use_item(&"honey_cake") and absf(inventory.fed_time_left() - 300.0) < 1.0, "Ăn lại khi đang no: đặt lại 300 giây (không cộng dồn)")
	clock.advance(301.0)
	_check(inventory.fed_time_left() == 0.0, "Hết 300 giây thì hết no")
	party_ui.call("_refresh_hud")
	_check(not _fed_tag_visible(party_ui), "Hết no: HUD ẩn nhãn \"No\"")
	player.set("stamina_regen_timer", 0.0)
	player.set("stamina", 10.0)
	player.set("current_health", 50.0)
	player.call("_physics_process", 1.0)
	_check(is_equal_approx(float(player.get("stamina")) - 10.0, regen) and is_equal_approx(float(player.get("current_health")), 50.0), "Hết no: về như thường")
	_finish()

func _fed_tag_visible(node: Node) -> bool:
	for child in node.find_children("FedTag", "Label", true, false):
		if (child as Label).visible:
			return true
	return false

func _set_count(inventory: Node, item_id: StringName, count: int) -> void:
	var have := int(inventory.get_item_count(item_id))
	if have > count:
		inventory.remove_item(item_id, have - count)
	elif have < count:
		inventory.add_item(item_id, count - have)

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
