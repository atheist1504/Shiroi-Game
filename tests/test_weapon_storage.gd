extends SceneTree

# (2026-12-01) Kho vũ khí trong bảng Nhân vật (C) và thương của Lính canh.
const HERO := &"protagonist"
const GUARD := &"gacha_char_05" # Lính canh, thương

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
	var player: Node2D = scene.get_node("Player")
	var ui: Node = scene.get_node("CharacterUI")
	inventory.load_from_dict({})
	gacha.debug_unlock_all()

	# Thương.
	_check(inventory.WEAPON_TYPE_NAMES.get(&"spear") == "Thương" and inventory.get_item_def(&"weapon_spear_1").name == "Thương Thô", "Có loại vũ khí Thương (Thương Thô / Tốt / Tinh Luyện)")
	_check(crafting.get_recipe(&"weapon_spear_1").materials == {&"iron_ore": 4, &"wood": 6}, "Thương Thô chế từ 4 quặng sắt + 6 gỗ")
	_check(party.get_profile(GUARD)["weapon_type"] == &"spear", "Lính canh cầm thương")
	inventory.add_item(&"weapon_sword_1", 1)
	_check(party.equip_weapon(GUARD, &"weapon_sword_1") != "", "Lính canh không cầm được kiếm nữa")
	inventory.add_item(&"weapon_spear_1", 1)
	_check(party.equip_weapon(GUARD, &"weapon_spear_1") == "" and party.get_weapon(GUARD) == &"weapon_spear_1", "Lính canh trang bị Thương Thô")
	party.unequip_weapon(GUARD)

	# Đâm thương: trúng quái trong dải thẳng, không trúng quái lệch sang bên.
	var slime: Node2D = scene.get_node("Slime1")
	for node in get_nodes_in_group("enemies"):
		if node != slime:
			node.global_position = Vector2(-5000, -5000)
	slime.set("max_health", 100000.0)
	slime.set("current_health", 100000.0)
	var style: Dictionary = player.WEAPON_STYLES[&"spear"]
	var dir := Vector2.RIGHT
	for candidate in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
		var query := PhysicsRayQueryParameters2D.create(player.global_position, player.global_position + candidate * 90.0)
		query.collision_mask = 1
		if player.get_world_2d().direct_space_state.intersect_ray(query).is_empty():
			dir = candidate
			break
	slime.global_position = player.global_position + dir * 50.0
	var hp := float(slime.get("current_health"))
	player.call("_spear_attack", dir, 12.0, style)
	_check(is_equal_approx(hp - float(slime.get("current_health")), 12.0), "Đâm thương trúng quái cách 50 phía trước")
	slime.global_position = player.global_position + dir * 50.0 + dir.orthogonal() * 21.0
	hp = float(slime.get("current_health"))
	player.call("_spear_attack", dir, 12.0, style)
	_check(is_equal_approx(hp - float(slime.get("current_health")), 0.0), "Quái lệch 21 sang bên không trúng")
	slime.global_position = player.global_position + dir * 80.0
	hp = float(slime.get("current_health"))
	player.call("_spear_attack", dir, 12.0, style)
	_check(is_equal_approx(hp - float(slime.get("current_health")), 0.0), "Quái ngoài tầm 56 không trúng")
	_check(is_equal_approx(float(style["scale"]), 1.2) and is_equal_approx(float(style["cooldown"]), 0.5), "Thương x1,2 sát thương, hồi 0,5 giây")

	# (2026-12-22) Kiếm chém trúng quái thì có lóe nhỏ ở chỗ trúng (hit_flash.gd).
	var old_weapon: StringName = player.get("weapon_type")
	player.set("weapon_type", &"sword")
	var sword_dir: Vector2 = (player.get_global_mouse_position() - player.global_position).normalized()
	if sword_dir == Vector2.ZERO:
		sword_dir = player.get("last_move_direction")
	slime.global_position = player.global_position + sword_dir * 20.0
	hp = float(slime.get("current_health"))
	player.call("_perform_attack")
	var flashes := current_scene.get_children().filter(func(n: Node) -> bool: return n.get_script() == preload("res://scripts/hit_flash.gd"))
	_check(float(slime.get("current_health")) < hp and flashes.size() == 1, "Kiếm chém trúng: có 1 lóe ở chỗ trúng")
	player.set("weapon_type", old_weapon)

	# Save cũ Lính canh cầm kiếm: kiếm trả về túi.
	var snapshot: Dictionary = party.to_dict()
	snapshot["weapons"] = {str(GUARD): "weapon_sword_2"}
	var swords_before: int = inventory.get_item_count(&"weapon_sword_2")
	_check(party.load_from_dict(snapshot) and party.get_weapon(GUARD) == &"", "Nạp save cũ: Lính canh không còn cầm kiếm")
	await process_frame
	_check(inventory.get_item_count(&"weapon_sword_2") == swords_before + 1, "Kiếm của save cũ được cất vào túi đồ")

	# Kho vũ khí (đưa quái ra xa để không bị khóa vì đang chiến đấu).
	slime.global_position = Vector2(-5000, -5000)
	_check(party.combat_lock_reason().is_empty(), "Không có quái trong 200 thì được đổi")
	inventory.load_from_dict({})
	inventory.add_item(&"weapon_spear_1", 1)
	inventory.add_item(&"weapon_spear_2", 1)
	inventory.add_item(&"weapon_sword_1", 1)
	ui.call("open", GUARD, 1)
	await process_frame
	(_find(ui, "ChangeWeaponButton") as Button).pressed.emit()
	await process_frame
	_check(_find(ui, "WeaponStorage") != null, "Bấm Đổi vũ khí mở kho vũ khí")
	_check(_find(ui, "WeaponCell_*_weapon_spear_2") != null and _find(ui, "WeaponCell_*_weapon_spear_1") != null and _find(ui, "WeaponCell_*_weapon_sword_1") == null, "Kho chỉ có thương trong túi, không có kiếm")
	_check((_find(ui, "PickedWeaponName") as Label).text == "Thương Tốt", "Mặc định chọn vũ khí bậc cao nhất")
	(_find(ui, "WeaponCell_*_weapon_spear_1") as Button).pressed.emit()
	await process_frame
	_check((_find(ui, "PickedWeaponName") as Label).text == "Thương Thô", "Bấm ô thì cột trái hiện chi tiết vũ khí đó")
	(_find(ui, "EquipPickedButton") as Button).pressed.emit()
	await process_frame
	await process_frame
	_check(party.get_weapon(GUARD) == &"weapon_spear_1" and _find(ui, "WeaponStorage") == null and _find(ui, "ChangeWeaponButton") != null, "Trang bị xong quay về tab Vũ khí")
	(_find(ui, "ChangeWeaponButton") as Button).pressed.emit()
	await process_frame
	_check(_find(ui, "WeaponCell_equipped") != null and (_find(ui, "EquipPickedButton") as Button).disabled, "Vũ khí đang cầm đứng đầu kho, nút Trang bị mờ")
	(_find(ui, "WeaponCell_*_weapon_spear_2") as Button).pressed.emit()
	await process_frame
	(_find(ui, "EquipPickedButton") as Button).pressed.emit()
	await process_frame
	await process_frame
	_check(party.get_weapon(GUARD) == &"weapon_spear_2" and inventory.get_item_count(&"weapon_spear_1") == 1, "Đổi sang Thương Tốt, Thương Thô trả về túi")
	(_find(ui, "ChangeWeaponButton") as Button).pressed.emit()
	await process_frame
	(_find(ui, "StorageBackButton") as Button).pressed.emit()
	await process_frame
	_check(_find(ui, "WeaponStorage") == null and party.get_weapon(GUARD) == &"weapon_spear_2", "Quay lại thì đóng kho, không đổi gì")
	inventory.add_item(&"weapon_spear_1", 1)
	inventory.add_item(&"weapon_spear_2", 1)
	(_find(ui, "ChangeWeaponButton") as Button).pressed.emit()
	await process_frame
	_check(_count(ui, "WeaponCell_*_weapon_spear_1") == 2 and _count(ui, "WeaponCell_*_weapon_spear_2") == 1 and _find(ui, "WeaponCell_equipped") != null, "Mỗi cây trong túi một ô, kể cả cây trùng với cây đang cầm")
	(_find(ui, "StorageBackButton") as Button).pressed.emit()
	await process_frame
	ui.call("select_character", HERO)
	await process_frame
	(_find(ui, "ChangeWeaponButton") as Button).pressed.emit()
	await process_frame
	var cells := 0
	for node in ui.find_children("WeaponCell_*", "", true, false):
		if not node.is_queued_for_deletion():
			cells += 1
	_check(cells == 1 and _find(ui, "WeaponCell_*_weapon_sword_1") != null, "Nhân vật chính chỉ thấy kiếm trong kho")
	ui.call("select_tab", 0)
	await process_frame
	_check(_find(ui, "WeaponStorage") == null, "Đổi tab thì đóng kho")
	ui.call("close")

	# Đang chiến đấu (quái trong 200): không đổi vũ khí, không thêm/bỏ người; vẫn đổi người ra sân được.
	slime.global_position = player.global_position + Vector2(150, 0)
	_check(not party.combat_lock_reason().is_empty(), "Quái cách 150 thì coi là đang chiến đấu")
	ui.call("open", GUARD, 1)
	await process_frame
	var weapon_before: StringName = party.get_weapon(GUARD)
	(_find(ui, "ChangeWeaponButton") as Button).pressed.emit()
	await process_frame
	_check(_find(ui, "WeaponStorage") == null, "Đang chiến đấu thì bấm Đổi vũ khí không mở kho")
	(_find(ui, "UnequipButton") as Button).pressed.emit()
	await process_frame
	_check(party.get_weapon(GUARD) == weapon_before, "Đang chiến đấu thì không tháo được vũ khí")
	ui.call("close")
	var party_ui: Node = scene.get_node("PartyUI")
	_check(bool(party_ui.call("_combat_locked")), "Bảng Tổ đội cũng bị khóa đổi đội hình")
	party.add_member(GUARD)
	party.set("_switch_cooldown", 0.0)
	_check(party.try_switch(party.get_party().find(GUARD))["ok"], "Vẫn đổi người ra sân bằng 1/2/3 khi đang chiến đấu")
	slime.global_position = player.global_position + Vector2(260, 0)
	_check(party.combat_lock_reason().is_empty(), "Quái ngoài 200 thì hết khóa")

	# Đang mở bảng C thì phím tắt không mở bảng khác.
	var inventory_ui: Node = scene.get_node("InventoryUI")
	var journal: Node = scene.get_node("QuestJournal")
	ui.call("open", HERO, 0)
	await process_frame
	for key in [KEY_B, KEY_J, KEY_P, KEY_H, KEY_T, KEY_M, KEY_G]:
		_press(key)
		await process_frame
	_check(ui.call("is_open") and not inventory_ui.visible and not journal.visible and not party_ui.call("is_open"), "Đang mở bảng Nhân vật thì B/J/P/H/T/M/G không mở bảng khác")
	_press(KEY_ESCAPE)
	await process_frame
	_check(not ui.call("is_open") and not paused, "Esc đóng bảng Nhân vật")
	_press(KEY_B)
	await process_frame
	_check(inventory_ui.visible, "Đối chứng: không mở bảng C thì B vẫn mở túi đồ")
	inventory_ui.call("set_inventory_visible", false)

	print("Weapon storage checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)

func _press(keycode: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = keycode
		event.keycode = keycode
		event.pressed = pressed
		root.push_input(event)

func _count(ui: Node, node_name: String) -> int:
	var count := 0
	for node in ui.find_children(node_name, "", true, false):
		if not node.is_queued_for_deletion():
			count += 1
	return count

func _find(ui: Node, node_name: String) -> Node:
	for node in ui.find_children(node_name, "", true, false):
		if not node.is_queued_for_deletion():
			return node
	return null

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: " + description)
	else:
		printerr("FAIL: " + description)
