extends SceneTree

# Lớp 3: cấp độ nhân vật (docs/KY_NANG.md).
const TEST_SLOT := 94
const HERO := &"protagonist"
const FIRE := &"gacha_char_01"

var _passed := 0
var _total := 0
var _level_ups: Array = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	await physics_frame
	var party: Node = root.get_node("PartyManager")
	var gacha: Node = root.get_node("GachaManager")
	var quests: Node = root.get_node("QuestManager")
	var bus: Node = root.get_node("EventBus")
	var save_manager: Node = root.get_node("SaveManager")
	var player: Node2D = scene.get_node("Player")
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
	party.level_up.connect(func(id: StringName, level: int) -> void: _level_ups.append([id, level]))

	# Mặc định.
	_check(party.get_level(HERO) == 1 and party.get_xp(HERO) == 0, "Nhân vật chính bắt đầu cấp 1, 0 KN")
	_check(is_equal_approx(float(player.get("max_health")), 100.0), "Cấp 1 máu tối đa 100")
	_check(party.xp_to_next(1) == 30 and party.xp_to_next(19) == 570 and party.xp_to_next(20) == 0, "KN cần: 30×cấp, cấp 20 thì 0")

	# Chia KN trong đội.
	gacha.debug_unlock_all()
	party.add_member(FIRE)
	var fire_hp_lv1: float = float(party.get_profile(FIRE)["max_health"])
	party.grant_xp(10)
	_check(party.get_xp(HERO) == 10 and party.get_xp(FIRE) == 5, "Người ra sân nhận đủ KN, người khác nhận một nửa")

	# Lên cấp.
	player.set("current_health", 40.0)
	party.grant_xp(20)
	_check(party.get_level(HERO) == 2 and party.get_xp(HERO) == 0, "Đủ 30 KN thì lên cấp 2, KN dư về 0")
	_check(is_equal_approx(float(player.get("max_health")), 108.0) and is_equal_approx(float(player.get("attack_damage")), 21.6), "Cấp 2: máu và sát thương +8%")
	_check(is_equal_approx(float(player.get("current_health")), 108.0), "Lên cấp hồi đầy máu")
	_check(_level_ups.size() == 1 and _level_ups[0] == [HERO, 2], "Phát tín hiệu level_up")
	_check(party.get_level(FIRE) == 1 and party.get_xp(FIRE) == 15, "Người trong đội chưa đủ KN thì chưa lên cấp")

	# Nhiều cấp một lúc: cấp 2 cần 60, cấp 3 cần 90.
	party.grant_xp(160)
	_check(party.get_level(HERO) == 4 and party.get_xp(HERO) == 10, "KN lớn lên nhiều cấp một lúc, giữ phần dư")

	# Nguồn KN qua EventBus.
	var before: int = party.get_xp(HERO)
	bus.enemy_defeated.emit(&"wolf_alpha", &"forest_clearing")
	_check(party.get_xp(HERO) == before + 60, "Hạ Sói Đầu Đàn được 60 KN")
	before = party.get_xp(HERO)
	bus.enemy_defeated.emit(&"unknown_enemy", &"forest_clearing")
	_check(party.get_xp(HERO) == before + 10, "Quái không có trong bảng được 10 KN")
	before = party.get_xp(HERO)
	bus.building_placed.emit(&"test_building", &"house", &"hope_valley_base")
	_check(party.get_xp(HERO) == before + 15, "Xây công trình được 15 KN")

	# Nhiệm vụ.
	_check(int(quests.get_quest_definition(&"main_clear_slimes")["rewards"]["xp"]) == 50, "Thanh Trừng Slime thưởng 50 KN")
	before = party.get_xp(HERO)
	var before_level: int = party.get_level(HERO)
	quests.get("_quest_status")[&"sys_03_summon"] = quests.QuestStatus.READY_TO_COMPLETE
	quests.complete_quest(&"sys_03_summon")
	_check(party.get_level(HERO) > before_level or party.get_xp(HERO) == before + 20, "Hoàn thành nhiệm vụ Hệ thống được 20 KN")

	# Khai thác.
	var resource := (load("res://scenes/resource_node.tscn") as PackedScene).instantiate()
	resource.set("node_id", &"levels_test_tree")
	resource.set("resource_id", &"wood")
	resource.set("yield_amount", 1)
	resource.position = player.global_position + Vector2(400, 0)
	scene.get_node("ResourceNodes").add_child(resource)
	await process_frame
	before = party.get_xp(HERO)
	before_level = party.get_level(HERO)
	resource.call("_try_gather")
	_check(bool(resource.get("is_harvested")) and (party.get_level(HERO) > before_level or party.get_xp(HERO) == before + 2), "Tự khai thác được 2 KN")
	before = party.get_xp(HERO)
	resource.call("set_harvested", false, false)
	resource.call("set_harvested", true, false)
	_check(party.get_xp(HERO) == before, "Khai thác không qua người chơi (tải save, NPC) không cho KN")

	# Lưu, tải.
	var snapshot: Dictionary = party.to_dict()
	var saved_level: int = party.get_level(HERO)
	var saved_xp: int = party.get_xp(HERO)
	party.grant_xp(10000)
	_check(party.get_level(HERO) == 20 and party.get_xp(HERO) == 0, "Tối đa cấp 20")
	_check(is_equal_approx(float(player.get("max_health")), 252.0), "Cấp 20: máu ×2,52")
	party.grant_xp(100)
	_check(party.get_level(HERO) == 20 and party.get_xp(HERO) == 0, "Cấp 20 không nhận thêm KN")
	_check(party.load_from_dict(snapshot) and party.get_level(HERO) == saved_level and party.get_xp(HERO) == saved_xp, "Tải lại đúng cấp và KN")
	_check(is_equal_approx(float(player.get("max_health")), 100.0 * party.level_multiplier(HERO)), "Tải lại thì máu tối đa theo cấp")
	var old_save := snapshot.duplicate(true)
	old_save.erase("levels")
	_check(party.load_from_dict(old_save) and party.get_level(HERO) == 1 and party.get_level(FIRE) == 1, "Save cũ không có cấp thì mọi người cấp 1")
	var bad := snapshot.duplicate(true)
	bad["levels"] = {"protagonist": {"level": 0, "xp": 0}}
	_check(not party.is_valid_snapshot(bad), "Cấp nhỏ hơn 1 bị từ chối")
	_check(party.load_from_dict(snapshot), "Nạp lại snapshot để thử lưu ra file")
	save_manager.set("is_busy", false)
	save_manager.set("_last_op_tick", 0)
	var saved := bool(save_manager.call("save_game", TEST_SLOT))
	party.grant_xp(1000)
	save_manager.set("is_busy", false)
	save_manager.set("_last_op_tick", 0)
	var loaded := bool(save_manager.call("load_game", TEST_SLOT))
	_check(saved and loaded and party.get_level(HERO) == saved_level and party.get_xp(HERO) == saved_xp, "Lưu/tải ra file giữ cấp và KN")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(str(save_manager.call("get_save_path", TEST_SLOT))))

	# Giao diện.
	var party_ui: Node = scene.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n.has_method("_level_text")).front()
	party_ui.call("_refresh_hud")
	var hud_text := ""
	for label in party_ui.find_children("*", "Label", true, false):
		hud_text += (label as Label).text + "\n"
	_check(hud_text.contains("Cấp %d" % saved_level), "Dòng tổ đội ghi cấp")
	_check(str(party_ui.call("_level_text", HERO)) == "Cấp %d (%d/%d KN)" % [saved_level, saved_xp, party.xp_to_next(saved_level)], "Bảng tổ đội ghi KN hiện có / KN cần")

	print("Level checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: " + description)
	else:
		printerr("FAIL: " + description)
