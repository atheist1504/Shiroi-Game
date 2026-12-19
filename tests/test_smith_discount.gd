extends SceneTree

# (2026-12-19) Thợ rèn đang làm ở căn cứ: vũ khí tốn ít quặng sắt hơn 20% (làm tròn lên).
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
	var crafting := root.get_node("CraftingManager")
	var inventory := root.get_node("InventoryManager")
	var workers: Node = scene.get_node("WorkerManager")
	workers.set_process(false)
	var sword: CraftingRecipe = crafting.get_recipe(&"weapon_sword_1")
	var hammer3: CraftingRecipe = crafting.get_recipe(&"weapon_hammer_3")
	var bar: CraftingRecipe = crafting.get_recipe(&"gold_bar")

	_check(not crafting.has_smith_discount() and crafting.get_material_cost(sword, &"iron_ore") == 5, "Không có Thợ rèn: Kiếm Thô cần 5 quặng sắt")

	var worker = load("res://scripts/worker_manager.gd").Worker.new()
	worker.character_id = &"gacha_char_01"
	worker.job = &"blacksmith"
	worker.assigned_id = &""
	workers.get("_workers")[&"gacha_char_01"] = worker
	_check(not crafting.has_smith_discount(), "Thợ rèn chưa được giao việc thì chưa giảm")
	worker.assigned_id = &"iron_mine_1"
	_check(crafting.has_smith_discount(), "Thợ rèn đang làm ở căn cứ thì giảm")
	_check(crafting.get_material_cost(sword, &"iron_ore") == 4 and crafting.get_material_cost(sword, &"wood") == 3, "Kiếm Thô: 5 → 4 quặng sắt, gỗ giữ 3")
	_check(crafting.get_material_cost(hammer3, &"iron_ore") == 23, "Búa Tinh Luyện: 28 → 23 quặng sắt (làm tròn lên)")
	_check(crafting.get_material_cost(bar, &"gold_ore") == 3, "Luyện Vàng khối không giảm")

	inventory.load_from_dict({"slots": []})
	inventory.add_item(&"iron_ore", 4)
	inventory.add_item(&"wood", 3)
	_check(crafting.can_craft(&"weapon_sword_1"), "Đủ 4 quặng là chế được khi có Thợ rèn")
	_check(crafting.craft(&"weapon_sword_1") and inventory.get_item_count(&"iron_ore") == 0 and inventory.get_item_count(&"weapon_sword_1") == 1, "Chế xong chỉ trừ 4 quặng")

	worker.assigned_id = &""
	inventory.add_item(&"iron_ore", 4)
	inventory.add_item(&"wood", 3)
	_check(not crafting.can_craft(&"weapon_sword_1"), "Thợ rèn nghỉ thì cần lại đủ 5 quặng")
	workers.get("_workers").erase(&"gacha_char_01")
	_finish()

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: ", description)
	else:
		print("FAIL: ", description)

func _finish() -> void:
	print("Smith discount checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)
