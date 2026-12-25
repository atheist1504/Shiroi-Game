extends SceneTree

# (2026-12-25) Thành tựu: dữ liệu, đếm việc thật trong game, mốc, thưởng một lần, mục ẩn, save cũ và ô trong bảng J.
var _passed := 0
var _total := 0
var _ach: Node

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 5:
		await process_frame
	_ach = scene.get_node("Achievements")
	_ach.set_process(false) # test tự gọi refresh()
	var world := root.get_node("WorldState")
	var bus := root.get_node("EventBus")
	var wallet := root.get_node("WalletManager")
	var inventory := root.get_node("InventoryManager")
	var base := root.get_node("BaseManager")
	world.set_flag(&"achievements", {})

	# --- Dữ liệu khớp danh sách đã duyệt ---
	var entries: Array = _ach.get_entries()
	var ids := {}
	var tinh_van := 0
	var hidden := 0
	var shape_ok := true
	for entry in entries:
		ids[entry["id"]] = true
		hidden += int(bool(entry.get("hidden", false)))
		shape_ok = shape_ok and entry["tiers"].size() == entry["rewards"].size()
		for i in range(1, entry["tiers"].size()):
			shape_ok = shape_ok and int(entry["tiers"][i]) > int(entry["tiers"][i - 1])
		for reward in entry["rewards"]:
			tinh_van += int(reward["tinh_van"])
			shape_ok = shape_ok and reward.size() == 1 and int(reward["tinh_van"]) >= 5 and int(reward["tinh_van"]) <= 10
	_check(entries.size() == 37 and ids.size() == 37, "Có 37 thành tựu, mã không trùng")
	_check(int(_ach.get_summary()["total"]) == 65 and hidden == 5, "65 mốc, 5 mục ẩn")
	_check(tinh_van == 464, "Tổng thưởng 464 Tinh Vẫn")
	_check(shape_ok, "Mốc tăng dần, thưởng 5-10 Tinh Vẫn")

	# --- Săn quái ---
	bus.enemy_defeated.emit(&"slime", &"")
	_check(_reached("hunt_slime") == 1 and _count("hunt_total") == 1, "Hạ slime: đạt mốc loài và cộng tổng")
	bus.enemy_defeated.emit(&"wolf_gray", &"")
	_check(_count("hunt_total") == 2, "Sói chỉ cộng vào tổng")
	for id in ["slime_moss", "slime_rock", "spore_shroom", "night_bat", "rock_hog", "slime_moss_elite", "slime_rock_elite", "slime_boss", "hog_lord", "altar_guardian"]:
		bus.enemy_defeated.emit(StringName(id), &"")
		_check(_reached("hunt_" + id) == 1, "Hạ %s: đạt thành tựu riêng" % id)

	# --- Đào thật qua resource_node ---
	for spec in [[&"stone", "mine_stone"], [&"iron_ore", "mine_iron"], [&"gold_ore", "mine_gold"], [&"herb", "herb_total"]]:
		var rock := _resource(spec[0])
		var before := _count(spec[1])
		rock.set_harvested(true, true)
		_check(_count(spec[1]) == before + int(rock.yield_amount), "Tự đào/hái %s: cộng đúng số lượng" % spec[0])
	_check(_reached("mine_first") == 1, "Đào quặng: đạt Nhát Cuốc Đầu Tiên")
	var stone_before := _count("mine_stone")
	_resource(&"stone").set_harvested(true, false)
	inventory.add_item(&"stone", 5)
	_check(_count("mine_stone") == stone_before, "Dọn chỗ xây hoặc nhận đá từ kho không tính là tự đào")

	# --- Nhặt đồ rơi, đồ tự vứt ---
	var herb_before := _count("herb_total")
	var drop := _pickup(scene, false)
	drop.call("_try_pickup", false)
	_check(_count("herb_total") == herb_before + 2, "Nhặt Thảo dược rơi: có tính")
	_pickup(scene, true).call("_try_pickup", false)
	_check(_count("herb_total") == herb_before + 2, "Nhặt lại đồ tự vứt: không tính")

	# --- Ruộng, nấm, mua bán, rèn, phối hợp ---
	bus.player_activity.emit(&"farm", 4)
	_check(_reached("herb_farm") == 1 and _count("herb_total") == herb_before + 6, "Thu Ruộng: đạt Mùa Đầu Tiên, cộng Thảo dược")
	bus.player_activity.emit(&"gather_glow_mushroom", 2)
	_check(_reached("herb_mushroom") == 1, "Hái 2 Nấm phát sáng: mốc 1")
	wallet.add_gold(5000)
	inventory.add_item(&"wood", 5)
	_check(base.sell_shop_item(&"wood", 1), "Bán 1 gỗ")
	_ach.refresh()
	_check(_reached("base_trade") == 0, "Mới bán thôi thì chưa đạt Chuyến Hàng Đầu")
	_check(base.buy_shop_item(base.get_shop_stock().keys()[0], 1), "Mua 1 món")
	_ach.refresh()
	_check(_reached("base_trade") == 1, "Bán và mua: đạt Chuyến Hàng Đầu")
	var crafting := root.get_node("CraftingManager")
	var recipe: CraftingRecipe = crafting.get_recipe(&"weapon_sword_1")
	for id in recipe.materials:
		inventory.add_item(StringName(id), int(recipe.materials[id]))
	_check(crafting.craft(&"weapon_sword_1", 1), "Rèn kiếm bậc 1")
	_check(_reached("hero_weapon") == 1 and _reached("hero_weapon_3") == 0, "Rèn bậc 1: chỉ đạt Tiếng Búa Đầu Tiên")
	bus.player_activity.emit(&"craft_weapon_bow_3", 1)
	_check(_reached("hero_weapon_3") == 1, "Rèn bậc 3: đạt Lửa Tinh Luyện")
	root.get_node("PartyManager").combo_triggered.emit("Thử", 1)
	_check(_reached("hero_combo") == 1, "Phối hợp nguyên tố: đạt Hai Nguyên Tố")

	# --- Tính lại từ save cũ ---
	for region in _ach.REGIONS:
		world.discover_region(region)
	world.discover_region(&"ancient_archive")
	world.set_flag(&"chests_opened", ["a", "b", "c", "d", "e", "f", "g", "h"])
	world.set_flag(&"puzzles_solved", ["a"])
	world.set_flag(&"base_raid_wave", 5)
	world.set_flag(&"base_raid_active", true)
	world.set_flag(&"moon_ghost_choice", "release")
	root.get_node("PartyManager").get("_levels")[root.get_node("PartyManager").PROTAGONIST_ID] = {"level": 10, "xp": 0}
	root.get_node("GachaManager").get("_roster")[&"gacha_char_01"] = {"rank": 0, "souls": 0}
	var house := _building(scene, base, &"house", 3)
	var well := _building(scene, base, &"well", 1)
	var mine := _building(scene, base, &"iron_mine", 3)
	mine.hired = 1
	_ach.refresh()
	_check(_reached("explore_regions") == 3 and _reached("explore_archive") == 1, "Tính lại khu đã tới và bản ghi cổ")
	_check(_reached("explore_chests") == 2 and _reached("explore_puzzles") == 1, "Tính lại rương và câu đố")
	_check(_reached("base_raids") == 1, "Đợt đang đánh chưa tính là đẩy lùi")
	_check(_reached("hero_choice") == 1 and _reached("hero_level") == 2 and _reached("hero_owned") == 1, "Tính lại lựa chọn, cấp và nhân vật")
	_check(_reached("base_house") == 1 and _reached("base_house_level") == 2, "Tính Nhà ở và cấp")
	_check(_reached("base_stations") == 1 and _reached("base_hire") == 1 and _reached("base_max_level") == 1, "Tính trạm, người thuê, công trình cấp 3")
	var types_before := _count("base_types")
	well.free()
	_ach.refresh()
	_check(types_before >= 3 and _count("base_types") == types_before, "Phá công trình không mất tiến độ")
	house.free()
	mine.free()

	# --- Nhận thưởng một lần ---
	var tinh_van_before := int(wallet.get_tinh_van())
	var claimed: Dictionary = _ach.claim("hunt_slime")
	_check(int(claimed.get("tinh_van", 0)) == 5 and int(wallet.get_tinh_van()) == tinh_van_before + 5, "Nhận Lần Đầu: Slime được 5 Tinh Vẫn")
	_check(_ach.claim("hunt_slime").is_empty() and int(wallet.get_tinh_van()) == tinh_van_before + 5, "Nhận lần hai không được gì")
	_check(_ach.claim("mine_stone").is_empty(), "Chưa đạt mốc thì không nhận được")

	# --- Ô trong bảng nhiệm vụ ---
	var journal: Node = scene.get_node("QuestJournal")
	journal.set_journal_visible(true)
	await process_frame
	var button: Button = journal.find_child("AchievementBtn", true, false)
	_check(button != null and button.text.contains("/65") and button.text.contains("chờ nhận"), "Bảng J có ô Thành tựu ghi số mốc và số chờ nhận")
	button.pressed.emit()
	await process_frame
	var scroll: Control = journal.find_child("AchievementScroll", true, false)
	_check(scroll.is_visible_in_tree() and not journal.detail_desc.visible, "Bấm ô thì cột phải hiện danh sách thành tựu")
	_check(scroll.find_children("Row_*", "", true, false).size() == 37, "Danh sách có đủ 37 dòng")
	_check(_row_text(scroll, "explore_archive").contains("Tiếng Vọng"), "Mục ẩn đã đạt thì hiện tên")
	var pending := 0
	for entry in _ach.get_entries():
		pending += int(entry["pending"].get("tinh_van", 0))
	tinh_van_before = int(wallet.get_tinh_van())
	journal.call("_on_action_btn_pressed")
	_check(int(wallet.get_tinh_van()) == tinh_van_before + pending and int(_ach.get_summary()["claimable"]) == 0, "Nhận tất cả: đủ thưởng, không còn mục chờ")
	_check(not journal.action_btn.visible, "Hết thưởng thì ẩn nút nhận tất cả")
	journal.call("_select_quest", &"side_forest_traces")
	_check(not scroll.visible and journal.detail_desc.visible and journal.detail_objectives_box.visible, "Chọn nhiệm vụ thì về chi tiết nhiệm vụ")
	journal.show_achievements()
	journal.show_truth_book()
	_check(not scroll.visible and journal.get("_truth_board").visible, "Mở Sổ Sự Thật thì ẩn danh sách thành tựu")

	# --- Lưu và tải (qua JSON như file save) ---
	var saved: Dictionary = JSON.parse_string(JSON.stringify(world.to_dict()))
	world.set_flag(&"achievements", {})
	journal.show_achievements()
	_check(_row_text(scroll, "hunt_hog_lord").contains("???") and not _row_text(scroll, "hunt_hog_lord").contains("Đá Cũng Vỡ"), "Mục ẩn chưa đạt thì giấu tên")
	_check(_row_text(scroll, "hunt_hog_lord").contains("Hạ Nhím Đá Chúa") and _row_text(scroll, "hunt_hog_lord").contains("10 Tinh Vẫn"), "Mục ẩn vẫn hiện cách làm và thưởng")
	journal.set_journal_visible(false)
	world.load_from_dict(saved)
	_check(_reached("hunt_slime") == 1 and _count("hunt_total") == 12, "Tải save: giữ số đếm và mốc")
	_check(_ach.claim("").is_empty(), "Tải save: mốc đã nhận không nhận lại được")

	print("Achievement checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)

func _entry(id: String) -> Dictionary:
	for entry in _ach.get_entries():
		if entry["id"] == id:
			return entry
	return {}

func _count(id: String) -> int:
	return int(_entry(id).get("count", -1))

func _reached(id: String) -> int:
	return int(_entry(id).get("reached", -1))

func _resource(id: StringName) -> Node:
	for node in get_nodes_in_group("resource_nodes"):
		if node.resource_id == id and not node.is_harvested:
			return node
	return null

func _pickup(scene: Node, dropped: bool) -> Node:
	var pickup: Node2D = load("res://scenes/pickup_item.tscn").instantiate()
	pickup.set("item_id", &"herb")
	pickup.set("amount", 2)
	if dropped:
		pickup.set_meta("dropped", true)
	scene.add_child(pickup)
	return pickup

func _building(scene: Node, base: Node, type: StringName, level: int) -> BaseBuilding:
	var building: BaseBuilding = base.BUILDING_SCENE.instantiate()
	building.configure(base.get_definition(type), StringName("ach_" + str(type)), base.BASE_ID, Vector2i(10, 10), false)
	building.level = level
	scene.add_child(building)
	return building

func _row_text(scroll: Node, id: String) -> String:
	var row := scroll.find_child("Row_" + id, true, false)
	var out := ""
	for label in row.find_children("*", "Label", true, false):
		out += label.text + "\n"
	return out

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: " + description)
	else:
		printerr("FAIL: " + description)
