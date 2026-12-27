extends SceneTree

# (2026-12-01) Vũ khí: vật phẩm, công thức, trang bị theo loại, kiểu đánh 4 loại, save/load, nút ở bảng Tổ đội.
const TEST_SLOT := 94
const HERO := &"protagonist"
const FIRE := &"gacha_char_01" # Thợ rèn, búa
const WATER := &"gacha_char_02" # Tiểu Mộng, gậy phép
const WIND := &"gacha_char_03" # Tiều phu, cung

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
	var party: Node = root.get_node("PartyManager")
	var inventory: Node = root.get_node("InventoryManager")
	var crafting: Node = root.get_node("CraftingManager")
	var gacha: Node = root.get_node("GachaManager")
	var save_manager: Node = root.get_node("SaveManager")
	var player: Node2D = scene.get_node("Player")

	# Vật phẩm và công thức.
	var all_items := true
	var all_recipes := true
	for weapon_type in [&"sword", &"hammer", &"bow", &"magic", &"spear"]:
		for tier in range(1, 4):
			var weapon_id: StringName = inventory.weapon_item_id(weapon_type, tier)
			var def = inventory.get_item_def(weapon_id)
			all_items = all_items and def != null and def.category == ItemDefinition.Category.EQUIPMENT and def.max_stack == 1 and def.icon != null
			all_recipes = all_recipes and crafting.get_recipe(weapon_id) != null
	_check(all_items, "Có đủ 15 vũ khí (5 loại) loại Trang bị, mỗi ô 1 cái, có icon")
	_check(all_recipes, "Có công thức cho cả 15 vũ khí")
	_check(inventory.get_item_def(&"gold_bar") != null and crafting.get_recipe(&"gold_bar").materials == {&"gold_ore": 3}, "Vàng khối luyện từ 3 quặng vàng")
	_check(crafting.get_recipe(&"weapon_magic_3").materials.get(&"gold_bar", 0) == 2, "Gậy phép Tinh Luyện cần 2 Vàng khối")
	var info: Dictionary = inventory.get_weapon_info(&"weapon_hammer_2")
	_check(info.get("type") == &"hammer" and info.get("tier") == 2 and is_equal_approx(info.get("bonus", 0.0), 7.0), "Đọc đúng loại, bậc, sát thương cộng thêm")
	_check(inventory.get_weapon_info(&"weapon_axe_1").is_empty() and inventory.get_weapon_info(&"weapon_sword_4").is_empty() and inventory.get_weapon_info(&"wood").is_empty(), "Mã không phải vũ khí thì rỗng")

	# Chế tạo kiếm Thô.
	inventory.load_from_dict({"slots": []})
	inventory.add_item(&"iron_ore", 5)
	inventory.add_item(&"wood", 3)
	_check(crafting.craft(&"weapon_sword_1"), "Chế được Kiếm Thô từ 5 quặng sắt + 3 gỗ")
	_check(inventory.get_item_count(&"weapon_sword_1") == 1 and inventory.get_item_count(&"iron_ore") == 0, "Kiếm vào túi, nguyên liệu bị trừ")

	# Trang bị cho nhân vật chính.
	var base_damage := float(player.get("attack_damage"))
	_check(party.get_profile(HERO)["weapon_type"] == &"sword", "Nhân vật chính dùng kiếm")
	_check(party.get_equippable_weapons(HERO) == [&"weapon_sword_1"], "Danh sách vũ khí đổi được chỉ có kiếm trong túi")
	_check(party.equip_weapon(HERO, &"weapon_sword_1") == "", "Trang bị Kiếm Thô")
	_check(party.get_weapon(HERO) == &"weapon_sword_1" and inventory.get_item_count(&"weapon_sword_1") == 0, "Kiếm rời túi đồ, nằm ở ô vũ khí")
	_check(is_equal_approx(float(player.get("attack_damage")), base_damage + 3.0), "Sát thương người đang ra sân +3")
	inventory.add_item(&"weapon_hammer_1", 1)
	_check(party.equip_weapon(HERO, &"weapon_hammer_1") != "" and party.get_weapon(HERO) == &"weapon_sword_1", "Không cầm được búa khi dùng kiếm")
	inventory.add_item(&"weapon_sword_2", 1)
	_check(party.equip_weapon(HERO, &"weapon_sword_2") == "" and inventory.get_item_count(&"weapon_sword_1") == 1, "Đổi sang Kiếm Tốt, Kiếm Thô trả về túi")
	_check(is_equal_approx(float(player.get("attack_damage")), base_damage + 7.0), "Sát thương theo vũ khí mới +7")
	_check(party.unequip_weapon(HERO) == "" and party.get_weapon(HERO) == &"" and inventory.get_item_count(&"weapon_sword_2") == 1, "Tháo vũ khí trả về túi")
	_check(is_equal_approx(float(player.get("attack_damage")), base_damage), "Tháo rồi sát thương về như cũ")
	_check(party.equip_weapon(HERO, &"weapon_sword_3") != "", "Không trang bị được vũ khí không có trong túi")

	# Nhân vật gacha theo nghề.
	gacha.debug_unlock_all()
	_check(party.get_profile(FIRE)["weapon_type"] == &"hammer" and party.get_profile(WATER)["weapon_type"] == &"magic" and party.get_profile(WIND)["weapon_type"] == &"bow", "Thợ rèn búa, Tiểu Mộng gậy phép, Tiều phu cung")
	_check(party.equip_weapon(FIRE, &"weapon_hammer_1") == "", "Thợ rèn cầm Búa Thô")
	party.add_member(FIRE)
	party.add_member(WATER)
	party.try_switch(1)
	_check(player.get("weapon_type") == &"hammer" and is_equal_approx(float(player.get("attack_cooldown")), 0.9), "Ra sân với búa: hồi đòn 0,9 giây")
	_check(is_equal_approx(float(player.get("attack_damage")), 26.0 + 3.0), "Sát thương Thợ rèn cộng Búa Thô")

	# Kiểu đánh.
	var slime: Node2D = scene.get_node("Slime1")
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
		if node != slime:
			node.global_position = Vector2(-5000, -5000)
	var other: Node2D = null
	for node in get_nodes_in_group("enemies"):
		if node != slime and node.get("current_health") != null and node.has_method("take_damage"):
			other = node
			break
	for target in [slime, other]:
		if target:
			target.set("max_health", 100000.0)
			target.set("current_health", 100000.0)
	var right := Vector2.RIGHT
	slime.global_position = player.global_position + Vector2(30, 0)
	var before := float(slime.get("current_health"))
	player.call("_hammer_attack", right, 10.0 * 1.8, player.WEAPON_STYLES[&"hammer"])
	_check(is_equal_approx(before - float(slime.get("current_health")), 18.0), "Búa trúng quái trước mặt, x1,8 sát thương")
	var hammer_push := Vector2(slime.get("knockback_velocity")).length()
	_check(hammer_push > 0.0 and hammer_push <= 160.0, "Búa chỉ đẩy lùi một chút")
	slime.global_position = player.global_position + Vector2(-60, 0)
	before = float(slime.get("current_health"))
	player.call("_hammer_attack", right, 18.0, player.WEAPON_STYLES[&"hammer"])
	_check(is_equal_approx(before, float(slime.get("current_health"))), "Búa không trúng quái sau lưng")

	slime.global_position = player.global_position + Vector2(120, 0)
	before = float(slime.get("current_health"))
	player.set("weapon_type", &"bow")
	player.call("_shoot_projectile", right, 8.0, player.WEAPON_STYLES[&"bow"])
	for i in 40:
		await physics_frame
	_check(is_equal_approx(before - float(slime.get("current_health")), 8.0), "Mũi tên bay tới trúng quái cách 120")
	slime.global_position = player.global_position + Vector2(300, 0)
	before = float(slime.get("current_health"))
	player.call("_shoot_projectile", right, 8.0, player.WEAPON_STYLES[&"bow"])
	for i in 60:
		await physics_frame
	_check(is_equal_approx(before, float(slime.get("current_health"))), "Mũi tên không bay quá tầm 220")

	if other:
		slime.global_position = player.global_position + Vector2(100, 0)
		other.global_position = player.global_position + Vector2(100, 22)
		var before_a := float(slime.get("current_health"))
		var before_b := float(other.get("current_health"))
		player.set("weapon_type", &"magic")
		player.call("_shoot_projectile", right, 10.0, player.WEAPON_STYLES[&"magic"])
		for i in 60:
			await physics_frame
		# (2026-12-19) Cầu phép Lửa thêm 30% sát thương; nguyên tố khác giữ nguyên.
		var orb_damage := 10.0 * (1.0 + float(preload("res://scripts/weapon_projectile.gd").ELEMENT_EFFECTS.get(player.get("element"), {}).get("bonus", 0.0)))
		_check(is_equal_approx(before_a - float(slime.get("current_health")), orb_damage) and is_equal_approx(before_b - float(other.get("current_health")), orb_damage), "Cầu phép nổ vùng trúng cả 2 quái đứng gần nhau")
	else:
		_check(false, "Cần quái thứ hai để thử nổ vùng")

	# Save/load.
	party.try_switch(0)
	party.equip_weapon(HERO, &"weapon_sword_2")
	_check(await _save(save_manager), "Lưu game có vũ khí")
	party.unequip_weapon(HERO)
	party.unequip_weapon(FIRE)
	_check(await _load(save_manager), "Tải lại game")
	_check(party.get_weapon(HERO) == &"weapon_sword_2" and party.get_weapon(FIRE) == &"weapon_hammer_1", "Vũ khí từng người được khôi phục")
	_check(inventory.get_item_count(&"weapon_sword_2") == 0, "Túi đồ khớp với lúc lưu")
	var snapshot: Dictionary = party.to_dict()
	snapshot.erase("weapons")
	_check(party.load_from_dict(snapshot) and party.get_weapon(HERO) == &"", "Save cũ không có vũ khí thì tay không")
	snapshot["weapons"] = {"protagonist": "weapon_bow_1"}
	_check(party.load_from_dict(snapshot) and party.get_weapon(HERO) == &"", "Vũ khí sai loại trong save bị bỏ qua")
	snapshot["weapons"] = {"protagonist": "wood"}
	_check(not party.is_valid_snapshot(snapshot), "Save có mã vũ khí lạ bị từ chối")

	# Bảng Tổ đội.
	party.load_from_dict(party.to_dict())
	inventory.add_item(&"weapon_sword_1", 1)
	party.equip_weapon(HERO, &"weapon_sword_1")
	var party_ui: Node = scene.get_node("PartyUI")
	party_ui.call("set_party_visible", true)
	await process_frame
	await process_frame
	var buttons: Array[Node] = party_ui.find_children("WeaponButton", "Button", true, false)
	_check(buttons.size() >= 1 and str(buttons[0].text).begins_with("Kiếm Thô"), "Thẻ nhân vật chính hiện Kiếm Thô")
	party_ui.call("set_party_visible", false)

	print("Weapon checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)

func _save(save_manager: Node) -> bool:
	await create_timer(0.45).timeout
	return bool(save_manager.call("save_game", TEST_SLOT))

func _load(save_manager: Node) -> bool:
	await create_timer(0.45).timeout
	return bool(save_manager.call("load_game", TEST_SLOT))

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: " + description)
	else:
		printerr("FAIL: " + description)
