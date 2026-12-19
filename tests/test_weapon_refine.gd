extends SceneTree

# (2026-12-19) Rèn vũ khí: mức rèn theo ô vũ khí, giới hạn theo cấp, tốn vàng + quặng, lưu/tải.
const HERO := &"protagonist"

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
	var wallet: Node = root.get_node("WalletManager")
	scene.get_node("Player").process_mode = Node.PROCESS_MODE_DISABLED
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
		node.global_position = Vector2(-5000, -5000)

	inventory.load_from_dict({"slots": []})
	var levels: Dictionary = party.get("_levels")
	levels[HERO] = {"level": 1, "xp": 0}
	_check(party.get_refine(HERO) == 0, "Ban đầu chưa rèn")
	_check(party.refine_block_reason(HERO) == "Cần cầm vũ khí mới rèn được.", "Tay không thì không rèn được")

	inventory.add_item(&"weapon_sword_1", 1)
	_check(party.equip_weapon(HERO, &"weapon_sword_1") == "", "Cầm Kiếm Thô")
	var base_damage := float(party.get_profile(HERO)["attack_damage"])
	_check(party.refine_block_reason(HERO).begins_with("Cần cấp 4"), "Cấp 1 chưa rèn được (cần cấp 4)")

	levels[HERO] = {"level": 8, "xp": 0}
	_check(party.get_refine_cap(HERO) == 2, "Cấp 8 rèn tối đa +2")
	var base_damage_lv8 := float(party.get_profile(HERO)["attack_damage"])
	wallet.load_from_dict({"gold": 0, "tinh_van": 0})
	_check(party.refine_block_reason(HERO).begins_with("Thiếu vàng"), "Thiếu vàng thì báo")
	wallet.add_gold(1000)
	_check(party.refine_block_reason(HERO).begins_with("Thiếu Quặng sắt"), "Thiếu quặng thì báo")
	inventory.add_item(&"iron_ore", 20)
	var cost1: Dictionary = party.get_refine_cost(1)
	_check(int(cost1["gold"]) == 40 and int(cost1["items"][&"iron_ore"]) == 3 and not cost1["items"].has(&"gold_bar"), "Giá +1: 40 vàng, 3 quặng sắt")
	_check(party.refine_weapon(HERO) == "", "Rèn lên +1")
	_check(party.get_refine(HERO) == 1 and int(wallet.get_gold()) == 960 and inventory.get_item_count(&"iron_ore") == 17, "Trừ đúng 40 vàng và 3 quặng sắt")
	_check(is_equal_approx(float(party.get_profile(HERO)["attack_damage"]), base_damage_lv8 + 2.0), "+1 thì cộng 2 sát thương")
	_check(party.refine_weapon(HERO) == "" and party.get_refine(HERO) == 2, "Rèn lên +2")
	_check(party.refine_block_reason(HERO).begins_with("Cần cấp 12"), "Cấp 8 không rèn quá +2")
	_check(base_damage > 0.0, "Đọc được sát thương gốc")

	var cost4: Dictionary = party.get_refine_cost(4)
	_check(int(cost4["items"].get(&"gold_bar", 0)) == 1 and int(cost4["gold"]) == 160, "Giá +4 cần thêm 1 Vàng khối, 160 vàng")

	# Tháo vũ khí: mức rèn giữ nhưng không cộng.
	var with_weapon := float(party.get_profile(HERO)["attack_damage"])
	_check(party.unequip_weapon(HERO) == "", "Tháo vũ khí")
	_check(party.get_refine(HERO) == 2 and is_equal_approx(party.get_refine_bonus(HERO), 0.0), "Tay không: giữ mức rèn, không cộng sát thương")
	_check(party.equip_weapon(HERO, &"weapon_sword_1") == "" and is_equal_approx(float(party.get_profile(HERO)["attack_damage"]), with_weapon), "Cầm lại thì mức rèn có tác dụng lại")

	# Lưu/tải.
	var snapshot: Dictionary = party.to_dict()
	_check(int(snapshot.get("refine", {}).get(str(HERO), 0)) == 2, "Save có mức rèn")
	party.set("_refine", {})
	_check(party.load_from_dict(snapshot) and party.get_refine(HERO) == 2, "Tải lại đúng mức rèn")
	var old_save := snapshot.duplicate(true)
	old_save.erase("refine")
	_check(party.load_from_dict(old_save) and party.get_refine(HERO) == 0, "Save cũ không có mức rèn thì 0")
	var bad := snapshot.duplicate(true)
	bad["refine"] = {str(HERO): 99}
	_check(party.load_from_dict(bad) and party.get_refine(HERO) == 5, "Mức rèn vượt trần bị kẹp về 5")

	# Giao diện: menu vũ khí có dòng rèn.
	var party_ui: Node = scene.find_child("PartyUI", true, false)
	if party_ui:
		var text: String = party_ui.call("_refine_menu_text", HERO)
		_check(text.begins_with("Rèn vũ khí: đã tối đa"), "Menu hiện đã rèn tối đa")
		party.set("_refine", {})
		text = party_ui.call("_refine_menu_text", HERO)
		_check(text.contains("Rèn lên +1") and text.contains("40 vàng"), "Menu hiện giá rèn +1")
	else:
		_check(false, "Tìm thấy PartyUI")
	_finish()

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: ", description)
	else:
		print("FAIL: ", description)

func _finish() -> void:
	print("Weapon refine checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)
