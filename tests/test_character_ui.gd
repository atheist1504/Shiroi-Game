extends SceneTree

# (2026-12-01) Bảng Nhân vật: 3 tab, nâng cấp bằng Bình kinh nghiệm, vũ khí, cung mệnh; thưởng nhiệm vụ.
const HERO := &"protagonist"
const WATER := &"gacha_char_02" # Tiểu Mộng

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
	var gacha: Node = root.get_node("GachaManager")
	var quests: Node = root.get_node("QuestManager")
	var ui: Node = scene.get_node("CharacterUI")
	inventory.load_from_dict({})
	# Không có quái gần, nếu không sẽ bị khóa đổi vũ khí vì đang chiến đấu.
	for node in get_nodes_in_group("enemies"):
		node.global_position = Vector2(-5000, -5000)

	# Thưởng nhiệm vụ.
	var def: Dictionary = quests.get_quest_definition(&"side_forest_traces")
	_check(int(def["rewards"].get("items", {}).get("exp_potion", 0)) == 1, "Nhiệm vụ có thưởng Bình kinh nghiệm")
	quests._quest_status[&"side_forest_traces"] = quests.QuestStatus.READY_TO_COMPLETE
	_check(quests.complete_quest(&"side_forest_traces") and inventory.get_item_count(&"exp_potion") == 1, "Hoàn thành nhiệm vụ nhận 1 Bình kinh nghiệm")

	# Mở bảng, tab Nhân vật.
	inventory.load_from_dict({})
	ui.call("open", HERO, 0)
	await process_frame
	_check(ui.call("is_open") and paused, "Mở bảng Nhân vật và tạm dừng game")
	_check(ui.get("_art").texture != null, "Ở giữa có ảnh toàn thân")
	var level_button := _find(ui, "LevelUpButton") as Button
	_check(level_button != null and level_button.disabled, "Không có bình thì nút Nâng cấp mờ")
	inventory.add_item(&"exp_potion", 2)
	await process_frame
	await process_frame
	level_button = _find(ui, "LevelUpButton") as Button
	_check(level_button != null and not level_button.disabled, "Có bình thì bấm được Nâng cấp")
	var level_before: int = party.get_level(HERO)
	var xp_before: int = party.get_xp(HERO)
	level_button.pressed.emit()
	var total_xp_after: int = party.get_xp(HERO) + (party.xp_to_next(level_before) if party.get_level(HERO) > level_before else 0)
	_check(inventory.get_item_count(&"exp_potion") == 1 and total_xp_after == xp_before + inventory.EXP_POTION_XP, "Nâng cấp dùng 1 bình, +50 KN")
	var expected_level := level_before + (1 if xp_before + inventory.EXP_POTION_XP >= party.xp_to_next(level_before) else 0)
	_check(party.get_level(HERO) == expected_level, "Đủ KN thì lên cấp")

	# Danh sách nhân vật bên phải.
	gacha.debug_unlock_all()
	await process_frame
	await process_frame
	var roster: Node = ui.get("_roster")
	_check(roster.get_child_count() == 1 + gacha.get_all_characters().size(), "Cột phải có nhân vật chính và mọi nhân vật đã có")
	(roster.get_child(2) as Button).pressed.emit()
	_check(ui.get("_character_id") == WATER and ui.get("_art").texture == load("res://assets/characters/tieu_mong/tieu_mong_character.png"), "Bấm ảnh đầu đổi sang Tiểu Mộng, hiện ảnh toàn thân riêng")

	# Tab Vũ khí.
	ui.call("select_tab", 1)
	_check(_find(ui, "ChangeWeaponButton") != null and _find(ui, "UnequipButton") == null, "Tab Vũ khí: chưa cầm thì chỉ có nút Đổi")
	inventory.add_item(&"weapon_magic_1", 1)
	party.equip_weapon(WATER, &"weapon_magic_1")
	await process_frame
	await process_frame
	_check(_find(ui, "UnequipButton") != null, "Cầm gậy phép thì có nút Tháo")
	(_find(ui, "UnequipButton") as Button).pressed.emit()
	_check(party.get_weapon(WATER) == &"" and inventory.get_item_count(&"weapon_magic_1") == 1, "Tháo vũ khí từ bảng Nhân vật")

	# Tab Cung mệnh.
	ui.call("select_tab", 2)
	await process_frame
	_check(_find(ui, "Node0") != null and _find(ui, "Node4") != null and _find(ui, "Node5") == null, "Có 5 nút cung mệnh")
	_check(_find(ui, "ActivateButton") == null and _find(ui, "StatusBar") != null, "Chưa có bản trùng thì không kích hoạt được")
	gacha._roster[WATER]["souls"] = 1
	gacha.roster_changed.emit()
	await process_frame
	await process_frame
	var activate := _find(ui, "ActivateButton") as Button
	_check(activate != null, "Có bản trùng thì hiện nút Kích hoạt")
	var attack_before: float = float(party.get_profile(WATER)["attack_damage"])
	activate.pressed.emit()
	_check(gacha.get_rank(WATER) == 1 and gacha.get_souls(WATER) == 0 and ui.get("_node_index") == 1, "Kích hoạt cung mệnh 1, chuyển sang nút 2")
	_check(float(party.get_profile(WATER)["attack_damage"]) > attack_before, "Cung mệnh tăng tấn công")
	ui.call("select_node", 3)
	await process_frame
	_check(_find(ui, "ActivateButton") == null, "Nút chưa tới lượt không kích hoạt được")
	ui.call("select_character", HERO)
	await process_frame
	_check(_find(ui, "Node0") == null, "Nhân vật chính không có cung mệnh")

	ui.call("close")
	_check(not ui.call("is_open") and not paused, "Đóng bảng, game chạy tiếp")

	# Bấm thẻ ở bảng Tổ đội mở bảng Nhân vật.
	var party_ui: Node = scene.get_node("PartyUI")
	party_ui.call("set_party_visible", true)
	await process_frame
	var cards: Node = party_ui.get("_party_list")
	(cards.get_child(0) as Button).pressed.emit()
	await process_frame
	_check(ui.call("is_open") and not party_ui.call("is_open") and ui.get("_character_id") == HERO, "Bấm thẻ ở Tổ đội mở bảng Nhân vật đúng người")
	ui.call("close")

	print("Character UI checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)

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
