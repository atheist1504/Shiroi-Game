extends SceneTree

# (2026-11-19) Hồi Năng lượng mặc định, vỏ sò trên bãi biển, bình mana; bờ biển cát, bờ sông hồ cỏ rậm,
# cột mốc cuối đường mòn (docs/BAN_DO.md, docs/KINH_TE.md).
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
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
	var player: Node2D = scene.get_node("Player")
	var skill: Node = player.get_node("SkillComponent")
	var inventory := root.get_node("InventoryManager")
	var crafting := root.get_node("CraftingManager")

	# Hồi Năng lượng mặc định, đồ mặc sau này cộng thêm.
	_check(is_equal_approx(skill.get_energy_regen_rate(), 0.5), "Mặc định hồi 0,5 Năng lượng mỗi giây")
	skill.set("current_energy", 0.0)
	skill.call("_process", 10.0)
	_check(is_equal_approx(float(skill.get("current_energy")), 5.0), "10 giây hồi 5 Năng lượng")
	skill.set("energy_regen_bonus", 1.0)
	_check(is_equal_approx(skill.get_energy_regen_rate(), 1.0), "Phần tăng hồi (đồ mặc) +100% thì hồi gấp đôi")
	skill.set("energy_regen_bonus", 0.0)
	skill.set("current_energy", 99.9)
	skill.call("_process", 10.0)
	_check(is_equal_approx(float(skill.get("current_energy")), 100.0), "Không hồi quá tối đa")

	# Vỏ sò trên bãi cát giáp biển.
	var terrain := scene.get_node("Environment/Terrain")
	var ground := terrain.get_node("Ground") as TileMapLayer
	var shells := terrain.get_node_or_null("ShellPickups")
	_check(shells != null and shells.get_child_count() >= 10, "Bãi biển có vỏ sò nhặt được")
	var all_on_sand := true
	for shell in shells.get_children():
		var cell := ground.local_to_map(ground.to_local((shell as Node2D).global_position))
		all_on_sand = all_on_sand and ground.get_cell_atlas_coords(cell).y == 7 and shell.get("resource_id") == &"seashell"
	_check(all_on_sand, "Vỏ sò nằm trên cát, cho vật phẩm Vỏ sò")
	var shell_node: Node = shells.get_child(0)
	var before := int(inventory.get_item_count(&"seashell"))
	shell_node.call("_try_gather")
	_check(int(inventory.get_item_count(&"seashell")) == before + 1 and bool(shell_node.get("is_harvested")), "Nhặt vỏ sò được 1 Vỏ sò")

	# Bình mana: 2 vỏ sò + 1 thảo dược.
	_check(inventory.get_item_def(&"mana_potion") != null and inventory.get_item_def(&"seashell") != null, "Có vật phẩm Vỏ sò và Bình mana")
	inventory.add_item(&"seashell", 5)
	inventory.add_item(&"herb", 3)
	var shells_before := int(inventory.get_item_count(&"seashell"))
	_check(bool(crafting.call("craft", &"mana_potion", 1)) and int(inventory.get_item_count(&"mana_potion")) == 1 and int(inventory.get_item_count(&"seashell")) == shells_before - 2, "Chế bình mana từ 2 vỏ sò + 1 thảo dược")
	skill.set("energy_regen_base", 0.0)
	skill.set("current_energy", 30.0)
	_check(bool(inventory.use_item(&"mana_potion")) and is_equal_approx(float(skill.get("current_energy")), 70.0), "Uống bình mana hồi 40 Năng lượng")
	inventory.add_item(&"mana_potion", 1)
	skill.set("current_energy", 100.0)
	_check(not bool(inventory.use_item(&"mana_potion")) and int(inventory.get_item_count(&"mana_potion")) == 1, "Năng lượng đầy thì không uống, không mất bình")

	# Bờ nước: biển có viền cát (hàng 11), sông, hồ có bờ cỏ rậm (hàng 28).
	var obstacles := terrain.get_node("Obstacles") as TileMapLayer
	var sea_rows := 0
	var bank_rows := 0
	for cell in obstacles.get_used_cells():
		var row := obstacles.get_cell_atlas_coords(cell).y
		if row == 11:
			sea_rows += 1
		elif row == 28:
			bank_rows += 1
	_check(sea_rows > 0 and bank_rows > 0, "Có cả nước biển và nước ngọt")
	# (2026-11-21) Nước ngoài đất liền là biển, kể cả trong khung Rừng Nguyệt Ảnh cũ;
	# hồ tây nam và sông giữa rừng là nước ngọt.
	var row_at := func(c: Vector2i) -> int: return obstacles.get_cell_atlas_coords(c).y
	_check(row_at.call(Vector2i(23, 67)) == 28 and row_at.call(Vector2i(81, 26)) == 28, "Hồ tây nam và sông giữa rừng là nước ngọt (bờ cỏ rậm)")
	_check(row_at.call(Vector2i(100, 100)) == 11 and row_at.call(Vector2i(-70, 70)) == 11 and row_at.call(Vector2i(20, 92)) == 11, "Biển phía nam, phía tây và chỗ giáp khung cũ đều là biển")

	# Cột mốc cuối 2 đường mòn vào rừng.
	var deco := terrain.get_node("Decoration") as TileMapLayer
	_check(deco.get_cell_atlas_coords(Vector2i(40, 70)) == Vector2i(4, 25) and deco.get_cell_atlas_coords(Vector2i(85, 80)) == Vector2i(4, 25), "Cuối đường mòn vào rừng có cột mốc")

	print("Mana checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: " + description)
	else:
		printerr("FAIL: " + description)
