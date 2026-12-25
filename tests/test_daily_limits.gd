extends SceneTree

# (2026-12-26) Giới hạn mỗi ngày chống lạm phát (docs/KINH_TE.md): bán đồ 300 vàng, 3 Bình kinh nghiệm,
# 3 trận đột kích có Tinh Vẫn; nhiệm vụ phụ không cho Tinh Vẫn; quái đứng đúng loại cỏ.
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
	scene.get_node("Player").process_mode = Node.PROCESS_MODE_DISABLED
	var base: Node = root.get_node("BaseManager")
	var wallet: Node = root.get_node("WalletManager")
	var inventory: Node = root.get_node("InventoryManager")
	var world: Node = root.get_node("WorldState")
	var quests: Node = root.get_node("QuestManager")

	# Bán đồ.
	inventory.load_from_dict({"slots": []})
	wallet.load_from_dict({"gold": 0, "tinh_van": 0})
	inventory.add_item(&"iron_ore", 60)
	_check(base.sell_shop_item(&"iron_ore", 40) and int(wallet.get_gold()) == 240 and base.get_daily_left("sell_gold") == 60, "Bán 240 vàng, còn bán được 60")
	_check(not base.sell_shop_item(&"iron_ore", 11) and int(wallet.get_gold()) == 240 and inventory.get_item_count(&"iron_ore") == 20, "Bán quá mức thì từ chối, không mất đồ")
	_check(base.sell_shop_item(&"iron_ore", 10) and not base.sell_shop_item(&"iron_ore", 1) and int(wallet.get_gold()) == 300, "Đủ 300 vàng thì thôi")
	_check(world.load_from_dict(JSON.parse_string(JSON.stringify(world.to_dict()))) != false and base.get_daily_left("sell_gold") == 0, "Lưu rồi tải không làm hồi giới hạn")
	base.shop_day_offset = 1
	_check(base.get_daily_left("sell_gold") == 300 and base.sell_shop_item(&"iron_ore", 1), "Sang ngày mới bán lại được")

	# Bình kinh nghiệm: chung Cửa hàng và thương nhân.
	_check(base.get_daily_left("exp_potion") == 3, "Mỗi ngày mua được 3 bình")
	var merchant: Node = get_first_node_in_group("wandering_merchant")
	_check(merchant.get_left(&"exp_potion") == 2, "Thương nhân vẫn chỉ có 2 cái mỗi món")
	base.use_daily("exp_potion", 2)
	_check(merchant.get_left(&"exp_potion") == 1 and base.get_daily_left("sell_gold") == 294, "Mua 2 bình ở Cửa hàng thì thương nhân chỉ bán thêm 1; hai giới hạn đếm riêng")

	# Đột kích.
	var raid: Node = scene.get_node("BaseRaid")
	raid.set_process(false)
	wallet.load_from_dict({"gold": 0, "tinh_van": 0})
	for i in 5:
		raid.call("_finish_raid", 0.0)
	_check(int(wallet.get_tinh_van()) == 45, "Thắng 5 trận chỉ 3 trận đầu có Tinh Vẫn (45)")
	base.shop_day_offset = 2
	raid.call("_finish_raid", 0.0)
	_check(int(wallet.get_tinh_van()) == 60, "Sang ngày mới lại có thưởng")

	# Nhiệm vụ phụ có Tinh Vẫn, việc vặt 5 mỗi việc; bảng ghi đúng thứ nhận được.
	var wrong: Array = []
	for id in quests.get_all_quest_ids():
		var def: Dictionary = quests.get_quest_definition(id)
		var rewards: Dictionary = def["rewards"]
		var ledger: Array = rewards["ledger"]
		if def["quest_type"] == "chore" and int(rewards.get("tinh_van", 0)) != 5 or def["quest_type"] == "side" and not rewards.has("tinh_van"):
			wrong.append(id)
		for pair in [["gold", "%d vàng"], ["xp", "%d KN"], ["tinh_van", "%d Tinh Vẫn"]]:
			if int(rewards.get(pair[0], 0)) > 0 and not ledger.has(pair[1] % int(rewards[pair[0]])):
				wrong.append("%s thiếu %s" % [id, pair[0]])
		if rewards.get("items", {}).has("exp_potion") and not ledger.has("%d Bình kinh nghiệm" % int(rewards["items"]["exp_potion"])):
			wrong.append("%s thiếu bình" % id)
	_check(wrong.is_empty(), "Nhiệm vụ phụ có Tinh Vẫn, việc vặt cho 5, bảng thưởng ghi đúng %s" % str(wrong))

	# Quái đứng đúng chỗ.
	var blend: TileMapLayer = scene.find_child("Blend", true, false)
	var terrain: Node = blend.get_parent()
	var misplaced: Array = []
	var count := {}
	for enemy in get_nodes_in_group("enemies"):
		var spot: Vector2 = enemy.global_position
		var ground: int = terrain.get_ground_at(spot)
		var in_flowers := false
		var cell: Vector2i = blend.local_to_map(blend.to_local(spot))
		for x in range(-2, 3):
			for y in range(-2, 3):
				in_flowers = in_flowers or blend.get_cell_atlas_coords(cell + Vector2i(x, y)).y == 11
		var id: StringName = enemy.enemy_id
		count[id] = int(count.get(id, 0)) + 1
		var fits := true
		match id:
			&"slime": fits = (ground == terrain.Ground.GRASS and not in_flowers) or ground == terrain.Ground.RUIN
			&"wolf": fits = ground == terrain.Ground.FOREST
			&"spore_shroom": fits = in_flowers
		if not fits:
			misplaced.append("%s %s" % [enemy.name, spot])
	_check(misplaced.is_empty(), "Slime ở cỏ nhạt, sói ở cỏ đậm, nấm ở đồng hoa %s" % str(misplaced))
	var inside_camp: Array = []
	for enemy in get_nodes_in_group("enemies"):
		if enemy.global_position.distance_to(base.CAMP_CENTER) <= base.CAMP_RADIUS_MAX:
			inside_camp.append(enemy.name)
	_check(inside_camp.is_empty(), "Không quái nào đứng trong vùng Trại mở rộng hết cỡ %s" % str(inside_camp))
	_check(count.get(&"spore_shroom", 0) == 8 and count.get(&"wolf", 0) == 16, "8 nấm bào tử, 16 sói (3 bầy mới): %s" % str(count))
	print("Daily limit checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: ", description)
	else:
		print("FAIL: ", description)
