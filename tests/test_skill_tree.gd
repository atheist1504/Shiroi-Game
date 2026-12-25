extends SceneTree

# (2026-12-19) Cây kỹ năng nhân vật chính (docs/KY_NANG.md): 3 nhánh × 5 nút, mua bằng Tinh Vẫn,
# mở theo thứ tự và theo cấp; nút cộng chỉ số và đổi E/R; tẩy điểm tốn vàng, hoàn Tinh Vẫn; lưu/tải.
const HERO := &"protagonist"
const SMITH := &"gacha_char_01"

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
	var wallet: Node = root.get_node("WalletManager")
	var gacha: Node = root.get_node("GachaManager")
	var player: Node2D = scene.get_node("Player")
	var skill: Node = player.get_node("SkillComponent")
	for node in get_nodes_in_group("enemies"):
		node.global_position = Vector2(-5000, -5000)
	_spend_all(wallet)

	_check(party.SKILL_TREE.size() == 3 and party.SKILL_TREE.all(func(b): return b["nodes"].size() == 5), "Cây có 3 nhánh, mỗi nhánh 5 nút")
	_check(party.get_tree_spent() == 0 and is_equal_approx(float(party.get_profile(HERO)["attack_damage"]), 20.0), "Ban đầu chưa mở nút nào, sát thương 20")

	# Điều kiện mở: theo thứ tự, đủ Tinh Vẫn, đủ cấp.
	_check(party.unlock_tree_node("blade_2").contains("Lưỡi Bén"), "Chưa mở bậc 1 thì không mở được bậc 2")
	_check(party.unlock_tree_node("blade_1").contains("Tinh Vẫn") and not party.is_tree_node_unlocked("blade_1"), "Thiếu Tinh Vẫn thì không mở")
	wallet.add_tinh_van(300)
	_check(party.unlock_tree_node("blade_1") == "" and int(wallet.get_tinh_van()) == 295, "Mở Lưỡi Bén tốn 5 Tinh Vẫn")
	_check(is_equal_approx(float(player.get("attack_damage")), 22.0), "Lưỡi Bén: sát thương nhân vật chính 20 -> 22")
	_check(party.unlock_tree_node("blade_2").contains("cấp 4"), "Bậc 2 cần nhân vật chính cấp 4")

	# (2026-12-26) Điểm kỹ năng: 6 điểm theo cấp, 4 điểm từ nhiệm vụ, mỗi nút 1 điểm.
	var quests: Node = root.get_node("QuestManager")
	var statuses: Dictionary = quests.get("_quest_status")
	var by_level: Array = []
	for level in [1, 3, 4, 8, 12, 16, 20]:
		party.get("_levels")[HERO] = {"level": level, "xp": 0}
		by_level.append(party.get_tree_points_total())
	_check(by_level == [1, 1, 2, 3, 4, 5, 6], "Điểm theo cấp 1/3/4/8/12/16/20: %s" % str(by_level))
	party.get("_levels")[HERO] = {"level": 1, "xp": 0}
	_check(party.get_tree_points_left() == 0 and party.unlock_tree_node("wind_1").contains("Hết điểm") and int(wallet.get_tinh_van()) == 295, "Hết điểm thì không mở được, không mất Tinh Vẫn")
	_check(party.get_tree_point_hint().contains("cấp 4") and party.get_tree_point_hint().contains("Thanh Trừng Slime"), "Chỉ chỗ kiếm điểm: " + party.get_tree_point_hint())
	statuses[&"chore_daily_slime"] = 4
	_check(party.get_tree_points_total() == 1, "Việc vặt không cho điểm")
	var granted: Array = []
	for quest_id in [&"main_clear_slimes", &"sys_06_archive", &"moon_05_moment", &"side_snow_alpha"]:
		statuses[quest_id] = 4
		granted.append(party.get_tree_points_total())
		if not quests.get_quest_definition(quest_id)["rewards"]["ledger"].has("1 điểm kỹ năng"):
			granted.append(quest_id)
	_check(granted == [2, 3, 4, 5], "Bốn nhiệm vụ, mỗi cái thêm 1 điểm và ghi ở phần thưởng %s" % str(granted))

	# Lên cấp 20: đủ 10 điểm, mở được 10 nút rồi dừng.
	party.get("_levels")[HERO] = {"level": 20, "xp": 0}
	_check(party.get_tree_points_total() == 10 and party.get_tree_point_hint().contains("đủ điểm"), "Tối đa 10 điểm")
	for branch in party.SKILL_TREE:
		for node in branch["nodes"]:
			party.unlock_tree_node(node["id"])
	_check(party.get("_tree_nodes").size() == 10 and party.get_tree_points_left() == 0 and party.unlock_tree_node("guard_1").contains("Hết điểm"), "10 điểm mở trọn 2 nhánh, nhánh thứ ba còn khóa")
	var capped: Dictionary = party.to_dict()

	# Bật hết 15 nút (như save trước khi có giới hạn) để kiểm hiệu ứng.
	for node in party.SKILL_TREE[2]["nodes"]:
		wallet.spend_tinh_van(party.get_tree_node_cost(node["id"]))
		party.get("_tree_nodes")[node["id"]] = true
	party.call("_on_tree_changed")
	_check(party.get_tree_spent() == 240 and int(wallet.get_tinh_van()) == 60, "15 nút tốn 240 Tinh Vẫn")
	var level_mult: float = party.level_multiplier(HERO)
	var profile: Dictionary = party.get_profile(HERO)
	_check(is_equal_approx(float(profile["attack_damage"]), 20.0 * level_mult * 1.25), "Sát thương +25%% (Lưỡi Bén I + II)")
	_check(is_equal_approx(float(profile["max_health"]), 100.0 * level_mult * 1.35), "Máu tối đa +35%% (Da Dày I + II)")
	_check(is_equal_approx(float(player.get("attack_cooldown")), float(player.WEAPON_STYLES[&"sword"]["cooldown"]) * 0.85), "Nhịp Kiếm: đánh thường nhanh hơn 15%%")
	_check(is_equal_approx(float(player.get("stamina_regen_rate")), 22.5), "Bền Bỉ: thể lực hồi 18 -> 22,5")
	_check(is_equal_approx(float(skill.get("energy_regen_bonus")), 0.5) and is_equal_approx(float(skill.get("sword_energy_bonus")), 3.0), "Gió Lành +50%% hồi Năng lượng, Hấp Linh +3 Năng lượng mỗi đòn chém")
	var e_spec: Dictionary = skill.get("e_spec")
	var r_spec: Dictionary = skill.get("r_spec")
	_check(str(e_spec["kind"]) == "fan" and int(e_spec["count"]) == 2 and is_equal_approx(float(skill.get("e_cooldown")), 4.0), "Song Phong Nhận 2 lưỡi, hồi chiêu E 5 -> 4 giây")
	_check(int(skill.get("r_ticks")) == 6 and is_equal_approx(float(skill.get("r_energy_cost")), 80.0) and is_equal_approx(float(skill.get("r_damage_radius")), 56.25), "Cuồng Phong 6 đợt, tốn 80; Bão Lớn bán kính 45 -> 56")
	_check(is_equal_approx(float(skill.get("e_damage")), 30.0 * float(profile["attack_damage"]) / 20.0 * 1.2), "Gió Mạnh: sát thương E +20%%")
	_check(is_equal_approx(float(skill.call("get_damage_taken_multiplier")), 0.81), "Vững Chân: nhận 90%% của phần còn lại sau phòng ngự 10%%")
	# Phong Thuẫn: dùng E có khiên giảm thêm 30%.
	skill.set("e_cooldown_timer", 0.0)
	var blades_before := _count_blades()
	_check(bool(skill.call("try_cast_e")), "Dùng được Phong Nhận")
	await process_frame
	_check(_count_blades() - blades_before == 2, "Phong Nhận phóng 2 lưỡi")
	_check(float(skill.get("shield_timer")) > 0.0 and is_equal_approx(float(skill.call("get_damage_taken_multiplier")), 0.567), "Phong Thuẫn: có khiên, nhận 0,9 × 0,9 × 0,7 sát thương")
	skill.set("shield_timer", 0.0)

	# Nhân vật triệu hồi không nhận hiệu ứng cây.
	gacha.debug_unlock_all()
	party.add_member(SMITH)
	party.set("_switch_cooldown", 0.0)
	var switched: Dictionary = party.try_switch(1)
	_check(bool(switched["ok"]) and is_equal_approx(float(skill.call("get_damage_taken_multiplier")), 0.9) and is_equal_approx(float(skill.get("energy_regen_bonus")), 0.0), "Người khác ra sân không nhận hiệu ứng cây")
	party.set("_switch_cooldown", 0.0)
	party.try_switch(0)

	# Lưu/tải tổ đội giữ các nút đã mở; save cũ không có cây vẫn hợp lệ.
	var snapshot: Dictionary = party.to_dict()
	_check((snapshot["skill_tree"] as Array).size() == 15, "Save ghi 15 nút đã mở")
	var old_snapshot := snapshot.duplicate(true)
	old_snapshot.erase("skill_tree")
	_check(party.is_valid_snapshot(old_snapshot), "Save cũ không có cây vẫn hợp lệ")
	var bad := snapshot.duplicate(true)
	bad["skill_tree"] = ["khong_co"]
	_check(not party.is_valid_snapshot(bad), "Nút không tồn tại thì save bị từ chối")
	party.load_from_dict(old_snapshot)
	_check(party.get_tree_spent() == 0, "Tải save cũ: chưa mở nút nào")
	party.load_from_dict(snapshot)
	_check(party.get_tree_spent() == 240 and str(skill.get("e_spec")["kind"]) == "fan", "Tải lại: đủ 15 nút, E vẫn 2 lưỡi")

	# Tẩy điểm: 100 vàng, hoàn 240 Tinh Vẫn.
	_spend_gold(wallet)
	_check(party.reset_skill_tree().contains("vàng") and party.get_tree_spent() == 240, "Thiếu vàng thì không tẩy được")
	wallet.add_gold(100)
	_check(party.reset_skill_tree() == "" and party.get_tree_spent() == 0 and int(wallet.get_gold()) == 0 and int(wallet.get_tinh_van()) == 300, "Tẩy điểm trừ 100 vàng, hoàn lại 240 Tinh Vẫn")
	_check(is_equal_approx(float(player.get("attack_damage")), 20.0 * level_mult) and str(skill.get("e_spec")["kind"]) == "blade" and float(player.get("current_health")) <= float(player.get("max_health")), "Sau tẩy: chỉ số và E về như cũ, máu không vượt tối đa")

	# Bảng C, tab Cây kỹ năng: chọn nút, bấm Mở khóa.
	var ui: Node = scene.get_node("CharacterUI")
	ui.open(HERO, 4)
	await process_frame
	var tree_button := ui.find_child("Tree_wind_1", true, false) as Button
	_check(tree_button != null, "Tab Cây kỹ năng có nút Gió Lành")
	if tree_button:
		tree_button.pressed.emit()
	await process_frame
	var unlock := ui.find_child("TreeUnlockButton", true, false) as Button
	_check(unlock != null, "Chọn Gió Lành hiện nút Mở khóa")
	if unlock:
		unlock.pressed.emit()
	await process_frame
	_check(party.is_tree_node_unlocked("wind_1") and int(wallet.get_tinh_van()) == 295, "Bấm Mở khóa trong bảng mở Gió Lành")
	_check(ui.find_child("StatusBar", true, false) != null, "Nút đã mở hiện dòng Đã mở")
	# (2026-12-26) Tên ô canh giữa dưới ô ở mọi bậc.
	await process_frame
	var crooked: Array = []
	for branch in party.SKILL_TREE:
		for node in branch["nodes"]:
			var cell: Control = ui.find_child("Tree_" + node["id"], true, false)
			var name_label: Control = ui.find_child("TreeName_" + node["id"], true, false)
			if not cell or not name_label or absf(cell.get_global_rect().get_center().x - name_label.get_global_rect().get_center().x) > 1.0:
				crooked.append(node["id"])
	_check(crooked.is_empty(), "Tên 15 ô canh giữa dưới ô %s" % str(crooked))
	ui.select_character(SMITH)
	await process_frame
	_check(ui.find_child("Tree_blade_1", true, false) == null, "Nhân vật triệu hồi không có cây kỹ năng")
	ui.close()

	# Save cũ mở quá số điểm: tẩy miễn phí, trả đủ Tinh Vẫn; save trong giới hạn giữ nguyên.
	var gold_before := int(wallet.get_gold())
	party.load_from_dict(capped)
	await process_frame
	_check(party.get("_tree_nodes").size() == 10, "Save mở đúng 10 nút giữ nguyên")
	var van_before := int(wallet.get_tinh_van())
	party.load_from_dict(snapshot)
	await process_frame
	_check(party.get("_tree_nodes").is_empty() and int(wallet.get_tinh_van()) == van_before + 240 and int(wallet.get_gold()) == gold_before, "Save cũ 15 nút: tẩy miễn phí, trả 240 Tinh Vẫn, không mất vàng")
	_check(party.get_tree_points_left() == 10, "Tẩy xong còn đủ 10 điểm để chọn lại")

	print("Skill tree checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)

func _count_blades() -> int:
	var count := 0
	for node in current_scene.find_children("*", "WindBlade", true, false):
		if not node.is_queued_for_deletion():
			count += 1
	return count

func _spend_all(wallet: Node) -> void:
	var tinh_van := int(wallet.get_tinh_van())
	if tinh_van > 0:
		wallet.spend_tinh_van(tinh_van)
	_spend_gold(wallet)

func _spend_gold(wallet: Node) -> void:
	var gold := int(wallet.get_gold())
	if gold > 0:
		wallet.spend_gold(gold)

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: " + description)
	else:
		printerr("FAIL: " + description)
