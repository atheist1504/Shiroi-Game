extends SceneTree

# (2026-12-21) Nhiệm vụ mở khóa vũ khí: rèn bậc 3 (Tinh Luyện) cần xong "Lửa Rèn Tinh Luyện"
# (hạ Slime Rêu Tinh Anh và Slime Đá Tinh Anh). Bậc 1, 2 không khóa; đơn đặt thợ cũng theo khóa.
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
	var quests := root.get_node("QuestManager")
	var crafting := root.get_node("CraftingManager")
	var inventory := root.get_node("InventoryManager")
	var world_state := root.get_node("WorldState")
	var workers := scene.get_node("WorkerManager")
	await _frames(5)
	world_state.set_flag(crafting.TIER3_FLAG, false)

	var def: Dictionary = quests.get_quest_definition(&"side_refined_forge")
	_check(not def.is_empty() and def["requires"] == &"sys_01_arrival" and str(def["quest_type"]) == "side", "Có nhiệm vụ phụ Lửa Rèn Tinh Luyện, mở khi có Trại")

	for item in [[&"iron_ore", 60], [&"wood", 20], [&"wooden_plank", 20], [&"wind_crystal", 6]]:
		inventory.add_item(item[0], item[1])
	_check(crafting.check_craft(&"weapon_sword_1")["can_craft"] and crafting.check_craft(&"weapon_sword_2")["can_craft"], "Kiếm bậc 1, 2 rèn được ngay")
	var locked: Dictionary = crafting.check_craft(&"weapon_sword_3")
	_check(not locked["can_craft"] and str(locked["reason"]).contains("Lửa Rèn Tinh Luyện"), "Kiếm Tinh Luyện bị khóa, lý do ghi tên nhiệm vụ")
	_check(not crafting.craft(&"weapon_sword_3") and inventory.get_item_count(&"weapon_sword_3") == 0, "Bấm rèn khi khóa thì không ra vũ khí")
	_check(str(workers.check_order(&"weapon_sword_3")["reason"]).contains("Lửa Rèn Tinh Luyện"), "Đặt thợ làm vũ khí Tinh Luyện cũng bị khóa")
	_check(crafting.get_lock_reason(&"small_health_potion").is_empty(), "Món khác không bị khóa")

	var station := scene.get_node("CraftingStation")
	await _frames(2)
	_check(station.get_art() == station.ART_BENCH, "Chưa xong Lửa Rèn: bàn chế tạo thô sơ")
	var statuses: Dictionary = quests.get("_quest_status")
	statuses[&"side_refined_forge"] = 2
	quests.report_objective("defeat_enemy", &"slime_moss_elite")
	_check(quests.get_quest_status(&"side_refined_forge") == 2, "Mới hạ một con: chưa xong")
	quests.report_objective("defeat_enemy", &"slime_rock_elite")
	_check(quests.get_quest_status(&"side_refined_forge") == 3, "Hạ đủ hai con: chờ trả")
	_check(quests.complete_quest(&"side_refined_forge") and world_state.get_flag(crafting.TIER3_FLAG, false) == true, "Trả nhiệm vụ: nhận cờ mở khóa")
	await _frames(2)
	_check(station.get_art() == station.ART_FORGE, "Xong Lửa Rèn: bàn chế tạo thêm lò")
	_check(crafting.check_craft(&"weapon_sword_3")["can_craft"] and crafting.craft(&"weapon_sword_3") and inventory.get_item_count(&"weapon_sword_3") == 1, "Mở khóa xong thì rèn được Kiếm Tinh Luyện")
	_finish()

func _frames(count: int) -> void:
	for i in count:
		await process_frame

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: ", description)
	else:
		print("FAIL: ", description)

func _finish() -> void:
	print("Weapon unlock checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)
