extends Node

# Autoload CraftingManager - Quản lý Chế tạo & Chế biến Nguyên liệu (Bước 18)
signal crafting_completed(recipe_id: StringName, amount: int)
signal recipe_list_changed

# Danh mục công thức đã đăng ký: { StringName recipe_id: CraftingRecipe }
var _recipes: Dictionary = {}

# Khóa chống spam click liên tục gây lỗi race condition / nhân đôi vật phẩm
var _is_crafting: bool = false
const INVENTORY_SCRIPT := preload("res://scripts/inventory_manager.gd")

# Nguyên liệu vũ khí theo bậc 1/2/3 (docs/KINH_TE.md).
const WEAPON_RECIPES: Dictionary = {
	&"sword": [{&"iron_ore": 5, &"wood": 3}, {&"iron_ore": 12, &"wooden_plank": 5}, {&"iron_ore": 20, &"wind_crystal": 2}],
	&"hammer": [{&"iron_ore": 8, &"wood": 4}, {&"iron_ore": 18, &"wooden_plank": 6}, {&"iron_ore": 28, &"wind_crystal": 2}],
	&"bow": [{&"wood": 8, &"iron_ore": 2}, {&"wooden_plank": 10, &"iron_ore": 5}, {&"wooden_plank": 15, &"iron_ore": 8, &"wind_crystal": 2}],
	&"magic": [{&"wood": 6, &"herb": 3}, {&"wooden_plank": 8, &"herb": 6, &"wind_crystal": 1}, {&"wooden_plank": 12, &"wind_crystal": 3, &"gold_bar": 2}],
	&"spear": [{&"iron_ore": 4, &"wood": 6}, {&"iron_ore": 10, &"wooden_plank": 8}, {&"iron_ore": 18, &"wooden_plank": 4, &"wind_crystal": 2}],
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_init_default_recipes()

# Khởi tạo 5 công thức thử nghiệm chuẩn theo yêu cầu Bước 18
func _init_default_recipes() -> void:
	_recipes.clear()

	# 1. wooden_plank: 3 wood -> 2 wooden_plank
	register_recipe(CraftingRecipe.new(
		&"wooden_plank",
		"Ván gỗ x2",
		"Xẻ 3 súc gỗ thô thành 2 tấm ván gỗ nhẵn mịn phục vụ gia cố và xây cất.",
		{ &"wood": 3 },
		&"wooden_plank",
		2,
		"workbench"
	))

	# 2. processed_stone: 3 stone -> 2 processed_stone
	register_recipe(CraftingRecipe.new(
		&"processed_stone",
		"Đá chế biến x2",
		"Đẽo gọt 3 khối đá thô thành 2 khối đá gạch vuông vắn chịu lực tốt.",
		{ &"stone": 3 },
		&"processed_stone",
		2,
		"workbench"
	))

	# 3. small_health_potion: 3 herb + 1 slime_gel -> 1 small_health_potion
	register_recipe(CraftingRecipe.new(
		&"small_health_potion",
		"Bình hồi phục nhỏ",
		"Dược dịch pha chế từ 3 thảo dược và 1 gel slime, hồi 30 HP khi sử dụng.",
		{ &"herb": 3, &"slime_gel": 1 },
		&"small_health_potion",
		1,
		"workbench"
	))

	# (2026-11-19) mana_potion: 2 seashell + 1 herb -> 1 mana_potion (hồi 40 Năng lượng)
	register_recipe(CraftingRecipe.new(
		&"mana_potion",
		"Bình mana",
		"Pha 2 vỏ sò với 1 thảo dược thành bình mana, hồi 40 Năng lượng khi uống.",
		{ &"seashell": 2, &"herb": 1 },
		&"mana_potion",
		1,
		"workbench"
	))

	# (2026-12-20) Bình hồi phục lớn: dùng Nấm phát sáng hái ban đêm (giả định của Claude).
	register_recipe(CraftingRecipe.new(
		&"large_health_potion",
		"Bình hồi phục lớn",
		"Pha 2 nấm phát sáng, 2 thảo dược và 1 gel slime thành bình hồi %d HP." % INVENTORY_SCRIPT.LARGE_POTION_HEAL,
		{ &"glow_mushroom": 2, &"herb": 2, &"slime_gel": 1 },
		&"large_health_potion",
		1,
		"workbench"
	))

	# (2026-12-20) Bánh mật hoa: món ăn cho người chơi, công thức đầu tiên dùng Mật hoa (giả định của Claude).
	register_recipe(CraftingRecipe.new(
		&"honey_cake",
		"Bánh mật hoa",
		"Nướng 2 mật hoa với 1 thảo dược thành bánh. Ăn vào no bụng %d giây: hồi thể lực nhanh hơn, tự hồi máu." % int(INVENTORY_SCRIPT.FOOD_SECONDS),
		{ &"mat_hoa": 2, &"herb": 1 },
		&"honey_cake",
		1,
		"workbench"
	))

	# 4. wind_essence: 2 wind_crystal + 3 slime_gel -> 1 wind_essence
	register_recipe(CraftingRecipe.new(
		&"wind_essence",
		"Tinh hoa Phong",
		"Hòa quyện năng lượng của 2 tinh thể phong cùng 3 gel slime làm chất dẫn dung môi.",
		{ &"wind_crystal": 2, &"slime_gel": 3 },
		&"wind_essence",
		1,
		"workbench"
	))

	# 5. basic_building_kit: 2 wooden_plank + 2 processed_stone -> 1 basic_building_kit
	register_recipe(CraftingRecipe.new(
		&"basic_building_kit",
		"Bộ dựng cơ bản",
		"Kết hợp 2 ván gỗ và 2 đá chế biến tạo thành bộ dụng cụ và vật liệu tiền chế.",
		{ &"wooden_plank": 2, &"processed_stone": 2 },
		&"basic_building_kit",
		1,
		"workbench"
	))

	# (2026-12-01) Vàng khối và 12 vũ khí (docs/KINH_TE.md).
	register_recipe(CraftingRecipe.new(
		&"gold_bar",
		"Vàng khối",
		"Luyện 3 quặng vàng thành 1 khối vàng dùng rèn vũ khí bậc cao.",
		{ &"gold_ore": 3 },
		&"gold_bar",
		1,
		"workbench"
	))
	var inv_mgr := get_node_or_null("/root/InventoryManager")
	for weapon_type in WEAPON_RECIPES:
		var tiers: Array = WEAPON_RECIPES[weapon_type]
		for tier in range(1, 4):
			var weapon_id: StringName = INVENTORY_SCRIPT.weapon_item_id(weapon_type, tier)
			var weapon_def = inv_mgr.get_item_def(weapon_id) if inv_mgr else null
			var weapon_name: String = weapon_def.name if weapon_def else str(weapon_id)
			register_recipe(CraftingRecipe.new(
				weapon_id,
				weapon_name,
				"Rèn %s (+%d sát thương)." % [weapon_name, int(INVENTORY_SCRIPT.WEAPON_TIER_BONUS[tier - 1])],
				tiers[tier - 1],
				weapon_id,
				1,
				"workbench"
			))

	recipe_list_changed.emit()

# Đăng ký công thức mới vào hệ thống (có kiểm tra dữ liệu hợp lệ)
func register_recipe(recipe: CraftingRecipe) -> bool:
	if not recipe or not recipe.is_valid():
		push_error("CraftingManager.register_recipe: Công thức không hợp lệ!")
		return false
	if _recipes.has(recipe.id):
		push_warning("CraftingManager.register_recipe: Ghi đè công thức ID '%s'." % recipe.id)

	_recipes[recipe.id] = recipe
	return true

# Lấy công thức theo ID
func get_recipe(recipe_id: StringName) -> CraftingRecipe:
	if _recipes.has(recipe_id):
		return _recipes[recipe_id] as CraftingRecipe
	return null

# Lấy toàn bộ danh sách công thức
func get_all_recipes() -> Array[CraftingRecipe]:
	var list: Array[CraftingRecipe] = []
	for recipe in _recipes.values():
		list.append(recipe as CraftingRecipe)
	return list

# Lấy danh sách công thức phù hợp với loại bàn chế tạo
func get_recipes_for_station(station_type: String) -> Array[CraftingRecipe]:
	var list: Array[CraftingRecipe] = []
	for recipe in _recipes.values():
		var r: CraftingRecipe = recipe as CraftingRecipe
		if r.station_type == station_type or station_type == "" or station_type == "all":
			list.append(r)
	return list

# Kiểm tra điều kiện chế tạo chi tiết: trả về Dictionary {"can_craft": bool, "reason": String}
# (2026-12-19) Có Thợ rèn đang làm ở căn cứ thì vũ khí tốn ít quặng sắt hơn 20% (làm tròn lên).
const SMITH_ORE_DISCOUNT: float = 0.2
const SMITH_DISCOUNT_ITEMS: Array[StringName] = [&"iron_ore"]

func has_smith_discount() -> bool:
	var scene := get_tree().current_scene
	var workers: Node = scene.get_node_or_null("WorkerManager") if scene else null
	return workers != null and workers.has_method("has_assigned_job") and bool(workers.call("has_assigned_job", &"blacksmith"))

# Số nguyên liệu thật cần cho một lần chế (sau giảm giá).
func get_material_cost(recipe: CraftingRecipe, mat_id: Variant) -> int:
	var base := int(recipe.materials[mat_id])
	if StringName(mat_id) in SMITH_DISCOUNT_ITEMS and not INVENTORY_SCRIPT.get_weapon_info(recipe.output_item_id).is_empty() and has_smith_discount():
		return ceili(base * (1.0 - SMITH_ORE_DISCOUNT))
	return base

# (2026-12-21) Vũ khí bậc 3 (Tinh Luyện) chỉ rèn được sau nhiệm vụ phụ "Lửa Rèn Tinh Luyện"
# (side_refined_forge, thưởng cờ TIER3_FLAG). Vũ khí đã có và hàng mua ở cửa hàng không bị khóa.
const TIER3_FLAG: StringName = &"weapon_tier3_unlocked"
const TIER3_LOCK_REASON := "Khóa: xong nhiệm vụ \"Lửa Rèn Tinh Luyện\""

func get_lock_reason(recipe_id: StringName) -> String:
	var recipe: CraftingRecipe = get_recipe(recipe_id)
	if not recipe:
		return ""
	var info: Dictionary = INVENTORY_SCRIPT.get_weapon_info(recipe.output_item_id)
	if info.is_empty() or int(info.get("tier", 1)) < 3:
		return ""
	var world_state := get_node_or_null("/root/WorldState")
	if world_state and world_state.get_flag(TIER3_FLAG, false) == true:
		return ""
	return TIER3_LOCK_REASON

# (2026-12-26) Nguyên liệu dùng được: túi, cộng Kho khi đang ở trong Trại (BaseManager.count_available).
func count_material(item_id: StringName) -> int:
	return int(get_node("/root/BaseManager").call("count_available", item_id))

# Làm được nhiều nhất mấy lần; vũ khí làm từng cái.
func max_craftable(recipe_id: StringName) -> int:
	var recipe := get_recipe(recipe_id)
	if not recipe:
		return 0
	var most := 99
	if not INVENTORY_SCRIPT.get_weapon_info(recipe.output_item_id).is_empty():
		most = 1
	for mat_id in recipe.materials:
		most = mini(most, count_material(StringName(mat_id)) / maxi(get_material_cost(recipe, mat_id), 1))
	while most > 0 and not can_craft(recipe_id, most):
		most -= 1
	return most

func check_craft(recipe_id: StringName, amount: int = 1) -> Dictionary:
	if amount <= 0:
		return {"can_craft": false, "reason": "Số lượng chế tạo phải lớn hơn 0!"}

	var recipe: CraftingRecipe = get_recipe(recipe_id)
	if not recipe:
		return {"can_craft": false, "reason": "Công thức chế tạo không tồn tại!"}
	var lock_reason := get_lock_reason(recipe_id)
	if not lock_reason.is_empty():
		return {"can_craft": false, "reason": lock_reason}

	var inv_mgr = get_node_or_null("/root/InventoryManager")
	if not inv_mgr:
		return {"can_craft": false, "reason": "Không tìm thấy InventoryManager!"}

	# 1. Kiểm tra đủ nguyên liệu
	for mat_id in recipe.materials.keys():
		var req_amt: int = get_material_cost(recipe, mat_id) * amount
		if count_material(StringName(mat_id)) < req_amt:
			return {"can_craft": false, "reason": "Không đủ nguyên liệu"}

	# 2. Tính toán chính xác sức chứa sau khi nguyên liệu bị tiêu hao (Virtual Space Simulation)
	var sim_slots: Array[Dictionary] = inv_mgr.get_all_slots()

	# Trừ ảo nguyên liệu khỏi sim_slots
	for mat_id in recipe.materials.keys():
		var to_remove: int = get_material_cost(recipe, mat_id) * amount
		for i in range(sim_slots.size() - 1, -1, -1):
			var slot = sim_slots[i]
			if slot["item_id"] == StringName(mat_id):
				var take: int = mini(to_remove, int(slot["amount"]))
				slot["amount"] -= take
				to_remove -= take
				if slot["amount"] <= 0:
					slot["item_id"] = StringName()
					slot["amount"] = 0
				if to_remove <= 0:
					break

	# Thêm ảo sản phẩm đầu ra vào sim_slots đã giải phóng nguyên liệu
	var out_id: StringName = recipe.output_item_id
	var out_total: int = recipe.output_amount * amount
	var out_def = inv_mgr.get_item_def(out_id)
	var max_s: int = out_def.max_stack if out_def else 99

	var remaining_out: int = out_total
	# Thử điền vào ô cùng loại chưa đầy
	for slot in sim_slots:
		if slot["item_id"] == out_id and slot["amount"] < max_s:
			var can_take: int = max_s - int(slot["amount"])
			var to_add: int = mini(remaining_out, can_take)
			slot["amount"] += to_add
			remaining_out -= to_add
			if remaining_out <= 0:
				break

	# Điền tiếp vào các ô trống (kể cả ô vừa được giải phóng do tiêu hao nguyên liệu)
	if remaining_out > 0:
		for slot in sim_slots:
			if slot["item_id"] == StringName():
				slot["item_id"] = out_id
				var to_add: int = mini(remaining_out, max_s)
				slot["amount"] = to_add
				remaining_out -= to_add
				if remaining_out <= 0:
					break

	if remaining_out > 0:
		return {"can_craft": false, "reason": "Túi đồ không đủ chỗ"}

	return {"can_craft": true, "reason": ""}

# API kiểm tra nhanh can_craft
func can_craft(recipe_id: StringName, amount: int = 1) -> bool:
	return check_craft(recipe_id, amount)["can_craft"]

# Thực hiện giao dịch chế tạo nguyên tử (Atomic Crafting Transaction)
# Đảm bảo trừ nguyên liệu và cấp vật phẩm đầu ra cùng lúc; rollback toàn bộ nếu có bất kỳ lỗi nào.
func craft(recipe_id: StringName, amount: int = 1) -> bool:
	if _is_crafting:
		return false

	var check = check_craft(recipe_id, amount)
	if not check["can_craft"]:
		var notif_mgr = get_node_or_null("/root/NotificationManager")
		if notif_mgr:
			notif_mgr.show_warning(check["reason"])
		return false

	var recipe: CraftingRecipe = get_recipe(recipe_id)
	var inv_mgr = get_node_or_null("/root/InventoryManager")
	if not recipe or not inv_mgr:
		return false

	_is_crafting = true

	# Lưu snapshot túi đồ phòng khi cần rollback
	var rollback_snapshot: Dictionary = inv_mgr.to_dict()

	# 1. Trừ nguyên liệu
	var deduct_success: bool = true
	var from_storage: Dictionary = {} # phần thiếu trong túi, lấy từ Kho sau khi chắc chắn chế được
	for mat_id in recipe.materials.keys():
		var req_amt: int = get_material_cost(recipe, mat_id) * amount
		var from_bag: int = mini(req_amt, inv_mgr.get_item_count(StringName(mat_id)))
		if from_bag < req_amt:
			from_storage[StringName(mat_id)] = req_amt - from_bag
		if from_bag > 0 and not inv_mgr.remove_item(StringName(mat_id), from_bag):
			deduct_success = false
			break

	if not deduct_success:
		# Rollback ngay
		inv_mgr.load_from_dict(rollback_snapshot)
		_is_crafting = false
		var notif_mgr = get_node_or_null("/root/NotificationManager")
		if notif_mgr:
			notif_mgr.show_warning("Không đủ nguyên liệu")
		return false

	# 2. Thêm vật phẩm đầu ra
	var out_total: int = recipe.output_amount * amount
	var excess: int = inv_mgr.add_item(recipe.output_item_id, out_total)

	if excess > 0:
		# Lỗi không lường trước: không nhét đủ đầu ra -> Rollback toàn bộ giao dịch!
		inv_mgr.load_from_dict(rollback_snapshot)
		_is_crafting = false
		var notif_mgr = get_node_or_null("/root/NotificationManager")
		if notif_mgr:
			notif_mgr.show_warning("Túi đồ không đủ chỗ")
		return false

	for mat_id in from_storage:
		get_node("/root/BaseManager").call("take_from_storages", mat_id, from_storage[mat_id])
	_is_crafting = false

	# 3. Phát tín hiệu thành công
	crafting_completed.emit(recipe_id, amount)
	get_node("/root/EventBus").player_activity.emit(StringName("craft_" + str(recipe.output_item_id)), out_total)

	# Thông báo thành công
	var out_def = inv_mgr.get_item_def(recipe.output_item_id)
	var out_name: String = out_def.name if out_def else str(recipe.output_item_id)
	var notif_mgr = get_node_or_null("/root/NotificationManager")
	if notif_mgr:
		notif_mgr.show_success("Chế tạo thành công: %s x%d" % [out_name, out_total])

	return true
