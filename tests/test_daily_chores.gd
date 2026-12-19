extends SceneTree

# (2026-12-19) Việc vặt hằng ngày: mở sau khi xây Kho, thưởng vàng, nộp đồ bị trừ, làm mới khi sang ngày.
const CHORES := [&"chore_daily_slime", &"chore_daily_moss", &"chore_daily_rock", &"chore_daily_wood"]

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

	var all_daily := true
	for q_id in CHORES:
		var def: Dictionary = qm.get_quest_definition(q_id)
		all_daily = all_daily and qm.is_daily(q_id) and def.get("quest_type") == "chore" and def.get("requires") == &"sys_02_build" and int(def["rewards"].get("gold", 0)) > 0
	_check(all_daily, "Có 4 việc vặt hằng ngày, mở sau khi xây Kho, thưởng vàng")
	_check(qm.get_quest_status(&"chore_daily_rock") == 0, "Chưa xây Kho thì việc vặt còn khóa")
	qm.call("_unlock_followups", &"sys_02_build")
	_check(qm.get_quest_status(&"chore_daily_rock") == 1 and qm.get_quest_status(&"chore_daily_wood") == 1, "Xây Kho xong thì việc vặt có thể nhận")

	# Hạ slime đá.
	wallet.load_from_dict({"gold": 0, "tinh_van": 0})
	_check(qm.activate_quest(&"chore_daily_rock"), "Nhận việc Slime đá")
	for i in 3:
		bus.enemy_defeated.emit(&"slime_rock", &"east_lands")
	bus.enemy_defeated.emit(&"slime", &"forest_clearing")
	_check(qm.get_objective_progress(&"chore_daily_rock", &"defeat_rock") == 3 and qm.get_quest_status(&"chore_daily_rock") == 2, "Đếm đúng loài (3/4)")
	bus.enemy_defeated.emit(&"slime_rock", &"east_lands")
	_check(qm.get_quest_status(&"chore_daily_rock") == 3, "Đủ 4 con thì sẵn sàng trả")
	_check(qm.complete_quest(&"chore_daily_rock") and int(wallet.get_gold()) == 90, "Trả việc nhận 90 vàng")
	_check(not qm.complete_quest(&"chore_daily_rock") and int(wallet.get_gold()) == 90, "Không trả hai lần trong ngày")
	_check(qm.refresh_daily() == 0 and qm.get_quest_status(&"chore_daily_rock") == 4, "Cùng ngày thì không làm mới")

	# Nộp gỗ.
	inventory.load_from_dict({"slots": []})
	inventory.add_item(&"wood", 20)
	_check(qm.activate_quest(&"chore_daily_wood") and qm.get_quest_status(&"chore_daily_wood") == 3, "Nhận việc củi khi có sẵn 20 gỗ thì đủ ngay")
	inventory.remove_item(&"wood", 10)
	_check(not qm.complete_quest(&"chore_daily_wood") and inventory.get_item_count(&"wood") == 10, "Túi còn 10 gỗ thì chưa nộp được, không mất gỗ")
	inventory.add_item(&"wood", 7)
	_check(qm.complete_quest(&"chore_daily_wood") and inventory.get_item_count(&"wood") == 2 and int(wallet.get_gold()) == 140, "Nộp đủ thì trừ 15 gỗ, nhận 50 vàng")

	# Sang ngày mới.
	base_manager.set("shop_day_offset", int(base_manager.get("shop_day_offset")) + 1)
	_check(qm.refresh_daily() == 2, "Sang ngày mới: 2 việc đã trả được mở lại")
	_check(qm.get_quest_status(&"chore_daily_rock") == 1 and qm.get_objective_progress(&"chore_daily_rock", &"defeat_rock") == 0, "Việc mở lại có tiến độ 0")
	_check(qm.get_quest_status(&"chore_daily_slime") == 1, "Việc chưa nhận vẫn giữ có thể nhận")
	qm.activate_quest(&"chore_daily_moss")
	bus.enemy_defeated.emit(&"slime_moss", &"west_lands")
	base_manager.set("shop_day_offset", int(base_manager.get("shop_day_offset")) + 1)
	qm.refresh_daily()
	_check(qm.get_quest_status(&"chore_daily_moss") == 2 and qm.get_objective_progress(&"chore_daily_moss", &"defeat_moss") == 1, "Việc đang làm dở giữ tiến độ qua ngày")

	# Lưu/tải.
	var snapshot: Dictionary = qm.to_dict()
	_check(str(snapshot.get("daily_day", "")) == qm.get_today(), "Save có ngày làm mới")
	_check(qm.load_from_dict(JSON.parse_string(JSON.stringify(snapshot))) and qm.get_quest_status(&"chore_daily_moss") == 2, "Tải lại giữ trạng thái việc vặt")
	var old_save := snapshot.duplicate(true)
	old_save.erase("daily_day")
	for q_id in CHORES:
		old_save["quest_status"].erase(str(q_id))
		old_save["quest_progress"].erase(str(q_id))
	old_save["quest_status"]["sys_02_build"] = 4
	_check(qm.load_from_dict(old_save) and qm.get_quest_status(&"chore_daily_rock") == 1, "Save cũ đã xây Kho: việc vặt mở luôn")
	_check(qm.refresh_daily() == 0, "Save cũ không có ngày: không làm mới ngay lúc nạp")
	old_save["quest_status"]["sys_02_build"] = 2
	_check(qm.load_from_dict(old_save) and qm.get_quest_status(&"chore_daily_rock") == 0, "Save cũ chưa xây Kho: việc vặt còn khóa")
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
