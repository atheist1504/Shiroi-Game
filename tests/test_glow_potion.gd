extends SceneTree

# Bình hồi phục lớn (2026-12-20, docs/KINH_TE.md): công thức ở bàn chế tạo dùng Nấm phát sáng
# (2 nấm + 2 thảo dược + 1 gel slime), hồi 80 HP; Bình hồi phục nhỏ vẫn hồi 30.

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
	var crafting := root.get_node("CraftingManager")
	var inventory := root.get_node("InventoryManager")
	var base_manager := root.get_node("BaseManager")
	var player: Node2D = scene.get_node("Player")
	player.process_mode = Node.PROCESS_MODE_DISABLED

	var recipe = crafting.get_recipe(&"large_health_potion")
	_check(recipe != null and recipe.station_type == "workbench", "Có công thức Bình hồi phục lớn ở bàn chế tạo")
	_check(recipe != null and int(recipe.materials.get(&"glow_mushroom", 0)) == 2 and int(recipe.materials.get(&"herb", 0)) == 2 and int(recipe.materials.get(&"slime_gel", 0)) == 1, "Công thức: 2 Nấm phát sáng + 2 Thảo dược + 1 Gel slime")
	var found := false
	for r in crafting.get_recipes_for_station("workbench"):
		if r.id == &"large_health_potion":
			found = true
	_check(found, "Công thức hiện trong danh sách bàn chế tạo")
	var def = inventory.get_item_def(&"large_health_potion")
	_check(def != null and def.name == "Bình hồi phục lớn" and def.category == ItemDefinition.Category.CONSUMABLE, "Bình hồi phục lớn là vật phẩm tiêu hao")
	_check(def != null and def.icon != null, "Bình hồi phục lớn có icon")

	for item_id in [&"glow_mushroom", &"herb", &"slime_gel", &"large_health_potion", &"small_health_potion"]:
		_set_count(inventory, item_id, 0)
	inventory.add_item(&"glow_mushroom", 1)
	inventory.add_item(&"herb", 2)
	inventory.add_item(&"slime_gel", 1)
	_check(not crafting.can_craft(&"large_health_potion"), "Thiếu nấm thì không chế được")
	inventory.add_item(&"glow_mushroom", 1)
	_check(crafting.craft(&"large_health_potion"), "Đủ nguyên liệu thì chế được")
	_check(inventory.get_item_count(&"large_health_potion") == 1 and inventory.get_item_count(&"glow_mushroom") == 0 and inventory.get_item_count(&"herb") == 0 and inventory.get_item_count(&"slime_gel") == 0, "Chế xong: nhận 1 bình, nguyên liệu bị trừ")

	# Uống: hồi 80 HP, không vượt tối đa.
	var max_hp := float(player.get("max_health"))
	player.set("current_health", maxf(1.0, max_hp - 100.0))
	var before := float(player.get("current_health"))
	_check(inventory.use_item(&"large_health_potion"), "Uống được Bình hồi phục lớn")
	_check(is_equal_approx(float(player.get("current_health")), minf(before + 80.0, max_hp)), "Bình hồi phục lớn hồi 80 HP")
	_check(inventory.get_item_count(&"large_health_potion") == 0, "Uống xong mất 1 bình")
	inventory.add_item(&"small_health_potion", 1)
	player.set("current_health", maxf(1.0, max_hp - 100.0))
	before = float(player.get("current_health"))
	inventory.use_item(&"small_health_potion")
	_check(is_equal_approx(float(player.get("current_health")), before + 30.0), "Bình hồi phục nhỏ vẫn hồi 30 HP")
	inventory.add_item(&"large_health_potion", 1)
	player.set("current_health", max_hp)
	_check(not inventory.use_item(&"large_health_potion") and inventory.get_item_count(&"large_health_potion") == 1, "Máu đầy thì không uống, không mất bình")

	# Bán được ở Cửa hàng (giá gốc 70, bán ra 50%), không bày bán.
	_check(int(base_manager.SHOP_PRICES.get(&"large_health_potion", 0)) == 70, "Giá gốc 70 vàng")
	_check(not (&"large_health_potion" in base_manager.SHOP_POOL), "Không có trên kệ Cửa hàng")
	_finish()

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
