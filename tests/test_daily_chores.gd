extends SceneTree

# (2026-12-19) Việc vặt hằng ngày: mở khi có Trại, thưởng vàng, nộp đồ bị trừ, làm mới khi sang ngày.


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
	var qm := root.get_node("QuestManager")
	var bus := root.get_node("EventBus")
	var wallet := root.get_node("WalletManager")
	var inventory := root.get_node("InventoryManager")
	var base_manager := root.get_node("BaseManager")
	qm.set_process(false)

	var statuses: Dictionary = qm.get("_quest_status")
	var progress: Dictionary = qm.get("_quest_progress")
	var chores: Array = qm.get_all_quest_ids().filter(func(id): return qm.is_daily(id))
	var valid: bool = chores.all(func(id):
		var def: Dictionary = qm.get_quest_definition(id)
		return def["quest_type"] == "chore" and def["requires"] == &"sys_01_arrival" and int(def["rewards"].get("gold", 0)) in range(40, 71) and int(def["rewards"].get("tinh_van", 0)) == 0)
	_check(chores.size() == 10 and valid, "10 việc vặt, mở khi có Trại, thưởng 40-70 vàng, không có Tinh Vẫn")
	_check(qm.get_open_dailies().is_empty() and qm.refresh_daily() == 0, "Chưa có Trại thì việc vặt còn khóa")
	inventory.load_from_dict({"slots": []})
	for item in [&"herb", &"stone", &"iron_ore", &"seashell", &"mat_hoa"]:
		inventory.add_item(item, 20)
	qm.call("_unlock_followups", &"sys_01_arrival")
	_check(qm.get_open_dailies().size() == 4, "Có Trại thì mở đúng 4 việc")
	_check(qm.get_open_dailies().all(func(id): return int(statuses[id]) == 2), "Đồ có sẵn trong túi không tính cho việc vặt")

	# Bốc theo ngày: 60 ngày, luôn 4 việc, nhiều nhất 1 việc đánh quái, việc nào cũng có lúc ra.
	var seen: Dictionary = {}
	var bad_days := 0
	var gold_min := 999
	var gold_max := 0
	for i in 60:
		base_manager.set("shop_day_offset", int(base_manager.get("shop_day_offset")) + 1)
		qm.refresh_daily()
		var today: Array = qm.get_open_dailies()
		var gold := 0
		for id in today:
			seen[id] = true
			gold += int(qm.get_quest_definition(id)["rewards"]["gold"])
		gold_min = mini(gold_min, gold)
		gold_max = maxi(gold_max, gold)
		if today.size() != 4 or today.filter(func(id): return qm.call("_is_fight", id)).size() > 1:
			bad_days += 1
	_check(bad_days == 0, "60 ngày liền: mỗi ngày 4 việc, nhiều nhất 1 việc đánh quái")
	_check(seen.size() == 10, "Cả 10 việc đều có lúc được bốc")
	_check(gold_min >= 160 and gold_max <= 230, "Mỗi ngày được %d-%d vàng" % [gold_min, gold_max])
	var first_pick: Array = qm.get_open_dailies()
	qm.call("_roll_daily")
	_check(qm.get_open_dailies() == first_pick and qm.refresh_daily() == 0, "Cùng ngày bốc ra như nhau, không làm mới thêm")

	# Đếm và trả việc.
	wallet.load_from_dict({"gold": 0, "tinh_van": 0})
	for id in chores:
		statuses[id] = 2
		for key in progress[id]:
			progress[id][key] = 0
	for i in 3:
		bus.enemy_defeated.emit(&"wolf", &"south_lands")
	bus.enemy_defeated.emit(&"slime", &"forest_clearing")
	_check(qm.get_objective_progress(&"chore_daily_wolf", &"defeat_wolf") == 3 and int(statuses[&"chore_daily_wolf"]) == 2, "Đếm đúng loài (sói 3/4)")
	bus.enemy_defeated.emit(&"wolf", &"east_lands")
	_check(qm.complete_quest(&"chore_daily_wolf") and int(wallet.get_gold()) == 70 and not qm.complete_quest(&"chore_daily_wolf"), "Đủ 4 con thì trả, nhận 70 vàng một lần")
	var gold_node: Node = get_nodes_in_group("resource_nodes").filter(func(node): return node.get("resource_id") == &"gold_ore")[0]
	gold_node.call("set_harvested", true, true)
	_check(qm.get_objective_progress(&"chore_daily_gold", &"mine_gold") == mini(3, int(gold_node.yield_amount)), "Đào quặng vàng (vào thẳng ví) vẫn tính cho nhiệm vụ")
	wallet.load_from_dict({"gold": 90, "tinh_van": 0})

	# Nộp gỗ.
	inventory.load_from_dict({"slots": []})
	var journal: Node = current_scene.get_node("QuestJournal")
	journal.set_journal_visible(true)
	journal.call("_select_quest", &"chore_daily_wood")
	var button: Button = journal.get("action_btn")
	inventory.add_item(&"wood", 9)
	_check(qm.get_objective_progress(&"chore_daily_wood", &"deliver_wood") == 9 and button.visible and button.disabled and button.text == "Nộp 15 Gỗ", "Túi có 9 gỗ: đếm 9/15, nút Nộp 15 Gỗ hiện mờ")
	inventory.add_item(&"wood", 11)
	root.get_node("EventBus").item_collected.emit(&"wood", 20)
	_check( qm.get_quest_status(&"chore_daily_wood") == 3, "Túi đủ gỗ thì nộp được")
	_check(not button.disabled and button.text == "Nộp 15 Gỗ" and inventory.get_item_count(&"wood") == 20, "Đủ gỗ thì nút sáng, gỗ chưa bị trừ")
	inventory.remove_item(&"wood", 10)
	_check(qm.get_quest_status(&"chore_daily_wood") == 2 and qm.get_objective_progress(&"chore_daily_wood", &"deliver_wood") == 10 and button.disabled, "Dùng bớt gỗ thì số đếm giảm, nút mờ lại")
	_check(not qm.complete_quest(&"chore_daily_wood") and inventory.get_item_count(&"wood") == 10, "Túi còn 10 gỗ thì chưa nộp được, không mất gỗ")
	inventory.add_item(&"wood", 7)
	button.pressed.emit()
	_check(qm.get_quest_status(&"chore_daily_wood") == 4 and inventory.get_item_count(&"wood") == 2 and int(wallet.get_gold()) == 140, "Nộp đủ thì trừ 15 gỗ, nhận 50 vàng")

	journal.set_journal_visible(false)

	# Việc làm dở giữ sang ngày mới và chiếm một chỗ.
	for id in chores:
		statuses[id] = 2 if id in first_pick else 0
		for key in progress[id]:
			progress[id][key] = 0
	statuses[&"chore_daily_shroom"] = 2
	progress[&"chore_daily_shroom"][&"defeat_shroom"] = 2
	base_manager.set("shop_day_offset", int(base_manager.get("shop_day_offset")) + 1)
	_check(qm.refresh_daily() == 3 and qm.get_open_dailies().size() == 4, "Sang ngày mới: việc làm dở chiếm 1 chỗ, mở thêm 3 việc")
	_check(int(statuses[&"chore_daily_shroom"]) == 2 and qm.get_objective_progress(&"chore_daily_shroom", &"defeat_shroom") == 2, "Việc đang làm dở giữ tiến độ")
	_check(qm.get_open_dailies().filter(func(id): return qm.call("_is_fight", id)).size() == 1, "Đang có việc đánh quái thì không bốc thêm")

	# Nhật ký chỉ đếm 4 việc của hôm nay.
	journal.set_journal_visible(true)
	journal.call("_refresh_quest_list")
	_check(str(journal.get("_category_buttons")[&"chore"].text).contains("0/4"), "Ô Vặt đếm trên 4 việc")
	for id in qm.get_open_dailies():
		statuses[id] = 4
	_check(journal.call("_is_category_done", &"chore"), "Xong 4 việc thì mục Vặt báo đã xong hết")
	journal.set_journal_visible(false)

	# Lưu/tải.
	for id in qm.get_open_dailies():
		statuses[id] = 2
	var open_now: Array = qm.get_open_dailies()
	var snapshot: Dictionary = qm.to_dict()
	_check(str(snapshot.get("daily_day", "")) == qm.get_today(), "Save có ngày làm mới")
	_check(qm.load_from_dict(JSON.parse_string(JSON.stringify(snapshot))) and qm.get_open_dailies() == open_now, "Tải lại giữ đúng 4 việc")
	var old_save := snapshot.duplicate(true)
	for id in chores:
		old_save["quest_status"].erase(str(id))
		old_save["quest_progress"].erase(str(id))
	for id in ["chore_daily_slime", "chore_daily_moss", "chore_daily_rock", "chore_daily_wood"]:
		old_save["quest_status"][id] = 2
		old_save["quest_progress"][id] = {}
	old_save["quest_status"]["chore_daily_slime"] = 4
	old_save["quest_status"]["sys_01_arrival"] = 4
	_check(qm.load_from_dict(old_save) and qm.get_open_dailies().size() == 4 and qm.get_quest_status(&"chore_daily_slime") == 4, "Save cũ (có 2 việc đã bỏ): bốc đủ 4, việc đã xong hôm nay giữ nguyên")
	old_save["quest_status"]["sys_01_arrival"] = 2
	for id in ["chore_daily_slime", "chore_daily_moss", "chore_daily_rock", "chore_daily_wood"]:
		old_save["quest_status"][id] = 0
	_check(qm.load_from_dict(old_save) and qm.get_open_dailies().is_empty(), "Save cũ chưa có Trại: việc vặt còn khóa")
	_finish()

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: ", description)
	else:
		print("FAIL: ", description)

func _finish() -> void:
	print("Daily chore checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)
