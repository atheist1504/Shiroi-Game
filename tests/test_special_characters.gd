extends SceneTree
# (2026-12-26) Phòng ngự và hồi mana riêng, vòng đặc biệt, bộ chiêu Nữ Chiến Binh và Mục Sư, cảnh tung chiêu R.
const WARRIOR := &"gacha_special_01"
const PRIEST := &"gacha_special_02"
const HERO := &"protagonist"
var _pass := 0
var _total := 0
var _party: Node
var _player: Node2D
var _skill: Node
var _slime: Node2D
var _status: Node

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, text: String) -> void:
	_total += 1
	if ok: _pass += 1
	print(("PASS: " if ok else "FAIL: ") + text)

func _near(a: float, b: float) -> bool:
	return absf(a - b) < 0.05

func _switch(id: StringName) -> void:
	_party.set("_switch_cooldown", 0.0)
	_party.set("_followup_window", 0.0)
	_party.set("_combat_window", 0.0)
	_player.set("is_dodging", false)
	_party.try_switch(_party.get_party().find(id))

func _hp() -> float:
	return float(_slime.get("current_health"))

func _put(offset: Vector2) -> void:
	_slime.global_position = _player.global_position + offset
	_slime.set("current_health", 100000.0)
	_slime.set("is_dead", false)

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	await physics_frame
	paused = false
	var gacha := root.get_node("GachaManager")
	var wallet := root.get_node("WalletManager")
	var world := root.get_node("WorldState")
	_party = root.get_node("PartyManager")
	_player = scene.get_node("Player")
	_skill = _player.get_node("SkillComponent")
	_slime = scene.get_node("Slime1")
	_status = _slime.get_node("StatusEffectComponent")
	for node in get_nodes_in_group("enemies"):
		node.set_physics_process(false)
		if node != _slime: node.global_position = Vector2(-5000, -5000)
	_slime.set("max_health", 100000.0)

	# Chỉ số
	var expected := {HERO: [0.1, 1.0], &"gacha_char_01": [0.1, 0.9], &"gacha_char_02": [0.05, 1.3], &"gacha_char_03": [0.05, 1.1], &"gacha_char_04": [0.15, 0.9], &"gacha_char_05": [0.25, 0.8], WARRIOR: [0.1, 1.0], PRIEST: [0.05, 1.2]}
	var right := true
	for id in expected:
		var profile: Dictionary = _party.get_profile(id)
		right = right and _near(profile["defense"], expected[id][0]) and _near(profile["mana_regen"], expected[id][1])
	_check(right, "Tám nhân vật đúng phòng ngự và hồi mana")
	_player.set("current_health", 100.0)
	_player.take_damage(20.0)
	_check(_near(_player.get("current_health"), 82.0), "Nhân vật chính giảm 10% sát thương nhận")
	_skill.set("energy_regen_base", 0.0)

	# Vòng đặc biệt
	wallet.load_from_dict({"gold": 0, "tinh_van": 0})
	_check(gacha.get_special_lock_reason() == "Sắp ra mắt." and not gacha.pull(1, true)["ok"] and gacha.get_all_characters().size() == 5, "Chưa có hình thì Sắp ra mắt, không quay được")
	_check(gacha.claim_special_gift() == 0, "Sắp ra mắt thì chưa tặng")
	gacha.special_art_ready = true
	_check(gacha.get_special_lock_reason().contains("Thủ Lĩnh Slime") and gacha.claim_special_gift() == 0, "Có hình nhưng chưa hạ boss thì còn khóa")
	world.mark_unique_boss_defeated(gacha.SPECIAL_BOSS)
	_check(gacha.claim_special_gift() == 150 and gacha.claim_special_gift() == 0 and wallet.get_tinh_van() == 150, "Mở vòng tặng 150 Tinh Vẫn một lần")
	_check(gacha.pull(10, true)["ok"] and wallet.get_tinh_van() == 0, "Mỗi lượt đặc biệt 15 Tinh Vẫn")
	_check(not gacha.set_target(WARRIOR) and gacha.set_target(PRIEST, true) and not gacha.set_target(&"gacha_char_01", true), "Mục tiêu hai vòng tách riêng")
	gacha.set("_special_pity", 39)
	gacha.set("_special_guaranteed", true)
	gacha.set("_pity", 7)
	wallet.add_tinh_van(1000)
	var got: Dictionary = gacha.pull(1, true)["results"][0]
	_check(got["type"] == "character" and got["character_id"] == PRIEST and gacha.get_pity(true) == 0 and gacha.get_pity() == 7, "Lượt 40 chắc chắn ra, đếm riêng với vòng thường")
	var normal := true
	for i in 30:
		wallet.add_tinh_van(100)
		for entry in gacha.pull(10)["results"]:
			normal = normal and not str(entry.get("character_id", "")).begins_with("gacha_special")
	_check(normal, "Vòng thường không ra nhân vật đặc biệt (300 lượt)")
	gacha.set("_special_pity", 12)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(gacha.to_dict()))
	gacha.load_from_dict(saved)
	_check(gacha.get_pity(true) == 12 and gacha.get_target(true) == PRIEST and gacha.is_owned(PRIEST) and gacha.claim_special_gift() == 0, "Save giữ bảo hiểm, mục tiêu, nhân vật và lần tặng")
	var ui := scene.get_node("GachaUI")
	ui.set_gacha_visible(true)
	ui.show_banner(true)
	_check(ui._roster_list.get_child_count() == 2 and not ui._pull_ten_button.disabled, "Bảng Triệu hồi có vòng đặc biệt với hai nhân vật")
	ui.set_gacha_visible(false)

	# Nữ Chiến Binh
	gacha.get("_roster")[WARRIOR] = {"rank": 0, "souls": 0}
	for id in _party.get_party().slice(1): _party.remove_member(id)
	_party.add_member(WARRIOR)
	_party.add_member(PRIEST)
	_player.global_position = Vector2(944, 650)
	await physics_frame
	_switch(WARRIOR)
	var attack: float = _party.get_profile(WARRIOR)["attack_damage"]
	var forward: Vector2 = _skill._cast_direction()
	_put(forward * 20.0)
	var hp := _hp()
	_player._perform_attack()
	_check(_near(hp - _hp(), attack) and _skill.get_stacks() == 1, "Chém trúng thêm 1 tầng Kiếm Ý")
	for i in 6:
		await physics_frame
		_put(forward * 20.0)
		_player._perform_attack()
	_check(_skill.get_stacks() == 5 and _near(_skill.get_outgoing_multiplier(), 1.2), "Tối đa 5 tầng, +20% sát thương")
	_put(forward * 60.0)
	hp = _hp()
	var from := _player.global_position
	_check(_skill.try_cast_e() and _near(hp - _hp(), 34.0 * attack / 20.0 * 1.2 * 1.5) and _skill.get_stacks() == 0, "Lướt Kiếm đủ 5 tầng thì +50% và dùng hết tầng")
	var health: float = _player.get("current_health")
	_player.take_damage(30.0)
	_check(_near(_player.get("current_health"), health), "Đang lao không bị thương")
	for i in 20: await physics_frame
	var moved := from.distance_to(_player.global_position)
	_check(moved > 60.0 and moved < 110.0 and not _player.get("is_dodging"), "Lao khoảng 90 (%.0f)" % moved)
	_put(Vector2(0, 30))
	hp = _hp()
	_skill.set("current_energy", 100.0)
	_check(_skill.try_cast_r(), "Dùng Kiếm Vũ")
	await create_timer(1.0).timeout
	_check(_near(hp - _hp(), 96.0 * attack / 20.0), "Kiếm Vũ 4 × 14 + 40 (%.1f)" % (hp - _hp()))
	_check(_skill.try_cast_q() and not _skill.try_cast_q() and _skill.get_stacks() == 5 and _near(_skill.get("q_cooldown_timer"), 30.0) and _near(_skill.get_attack_cooldown_multiplier(), 0.7), "Kiếm Tâm: đủ tầng, chém nhanh hơn 30%, chờ 30 giây")
	_skill.set("e_cooldown_timer", 0.0)
	_skill.try_cast_e()
	_check(_skill.get_stacks() == 5, "Đang Kiếm Tâm thì Lướt Kiếm không mất tầng")
	for i in 20: await physics_frame
	forward = _skill._cast_direction()
	_put(forward * 90.0)
	hp = _hp()
	_player._perform_attack()
	for i in 50: await physics_frame
	_check(_near(hp - _hp(), 12.0 * attack / 20.0 * 1.2), "Kiếm Tâm phóng sóng kiếm trúng quái ở xa (%.1f)" % (hp - _hp()))
	_skill.set("heart_timer", 0.0)
	gacha.get("_roster")[WARRIOR]["rank"] = 2
	_put(forward * 40.0)
	_slime.set("current_health", 1.0)
	_skill.set("e_cooldown_timer", 0.0)
	_slime.set("current_health", 1.0)
	var dummy := Node2D.new() # quái giả: chết ngay, để không đụng quái thật của thế giới
	dummy.set_script(load("res://tests/dummy_enemy.gd"))
	scene.add_child(dummy)
	dummy.add_to_group("enemies")
	dummy.global_position = _player.global_position + forward * 40.0
	_slime.global_position = Vector2(-5000, -5000)
	_skill.try_cast_e()
	_check(dummy.get("is_dead") and _near(_skill.get("e_cooldown_timer"), 1.0), "Cung mệnh 1: hạ quái thì Lướt Kiếm chỉ chờ 1 giây")
	dummy.free()
	for i in 20: await physics_frame

	# Mục Sư
	_switch(PRIEST)
	_check(_party.get_active_id() == PRIEST and _skill.get_stacks() == 0, "Đổi sang Mục Sư")
	attack = _party.get_profile(PRIEST)["attack_damage"]
	_skill.set("e_cooldown_timer", 0.0)
	var aim := (_player.get_global_mouse_position() - _player.global_position).limit_length(180.0)
	_put(aim)
	hp = _hp()
	_skill.try_cast_e()
	_check(_near(hp - _hp(), 26.0 * attack / 20.0) and _near(_status.get_speed_multiplier(), 0.8) and _status.get("holy_timer") > 2.5, "Ấn Thánh Quang: sát thương, chậm 20%, dính ấn")
	var hero_state: Dictionary = _party._get_state(HERO)
	hero_state["hp"] = 50.0
	hero_state["energy"] = 0.0
	_skill.set("current_energy", 50.0)
	_party._get_state(WARRIOR)["energy"] = 60.0
	_skill.on_sword_hit(_slime)
	_skill.on_sword_hit(_slime)
	_check(_near(hero_state["hp"], 51.5) and _near(hero_state["energy"], 1.0), "Ân Phước hồi người yếu nhất, mỗi giây một lần")
	_put(Vector2(0, 60))
	_skill.set("current_energy", 100.0)
	hp = _hp()
	_check(_skill.try_cast_r() and _near(hero_state["hp"], 76.5) and _near(hero_state["energy"], 21.0) and _near(_skill.get("current_energy"), 0.0), "Thánh Ca hồi 25% máu, đồng đội khác +20 Năng lượng, Mục Sư không")
	_check(_near(_status.get_damage_taken_multiplier(), 1.15) and _near(_status.get_damage_dealt_multiplier(), 0.85), "Quái nhận thêm 15% và đánh yếu đi 15%")
	hp = _hp()
	_slime.take_damage(100.0)
	_check(_near(hp - _hp(), 115.0), "Quái dính Thánh Ca nhận 115% sát thương")
	_switch(HERO)
	_check(_near(_skill.get_outgoing_multiplier(), 1.2), "Đổi người vẫn còn +20% tấn công")
	_check(not _skill.try_cast_q(), "Nhân vật chính không dùng chiêu Q của người khác")
	_status.set("is_boss", true)
	_status.apply_holy(0.15, 0.15, 8.0)
	_check(_near(_status.get_damage_taken_multiplier(), 1.075), "Boss chỉ chịu một nửa hiệu ứng")
	_status.set("is_boss", false)
	_switch(PRIEST)
	_check(_skill.try_cast_q() and get_nodes_in_group("holy_fields").size() == 1, "Thánh Vực dựng vòng sáng")
	_switch(HERO)
	_player.set("current_health", 50.0)
	_skill.set("current_energy", 0.0)
	var field: Node2D = get_first_node_in_group("holy_fields")
	_check(field.pulse() and _near(_player.get("current_health"), 52.0) and _near(_skill.get("current_energy"), 1.5), "Đổi người vẫn được Thánh Vực hồi 2% máu, 1,5 Năng lượng")
	_player.global_position += Vector2(100, 0)
	_check(not field.pulse(), "Ra khỏi vòng thì không hồi")
	field.free()

	# Lưu Ảnh chỉ của nhân vật chính
	var moon := get_first_node_in_group("moon_forest")
	world.set_flag(&"skill_luu_anh", true)
	_switch(PRIEST)
	_check(not moon.use_luu_anh(), "Người khác ra sân thì không dùng được Lưu Ảnh")
	_switch(HERO)
	_check(moon.use_luu_anh(), "Nhân vật chính dùng được Lưu Ảnh")

	# Cảnh tung chiêu
	var cutin := load("res://scripts/skill_cutin.gd")
	cutin.enabled = true
	_skill.set("r_cooldown_timer", 0.0)
	_skill.set("current_energy", 10.0)
	_skill.cast_r_with_cutin()
	_check(scene.get_node_or_null("SkillCutin") == null, "Thiếu Năng lượng thì không hiện cảnh")
	_skill.set("current_energy", 100.0)
	_skill.cast_r_with_cutin()
	_check(paused and scene.get_node_or_null("SkillCutin") != null and _near(_skill.get("current_energy"), 100.0), "Dùng R thì game dừng, chiêu chưa tung")
	await create_timer(0.8, true).timeout
	_check(not paused and _near(_skill.get("current_energy"), 0.0) and scene.get_node_or_null("SkillCutin") == null, "Hết cảnh thì chiêu tung ra")
	_skill.set("r_cooldown_timer", 0.0)
	_skill.set("current_energy", 100.0)
	_skill.cast_r_with_cutin()
	var key := InputEventKey.new()
	key.physical_keycode = KEY_J
	key.pressed = true
	root.push_input(key)
	await process_frame
	_check(not paused and _near(_skill.get("current_energy"), 0.0) and not scene.get_node("QuestJournal").visible, "Bấm phím thì bỏ qua cảnh, không mở bảng")
	cutin.enabled = false
	_skill.set("r_cooldown_timer", 0.0)
	_skill.set("current_energy", 100.0)
	_skill.cast_r_with_cutin()
	_check(not paused and _near(_skill.get("current_energy"), 0.0), "Tắt cảnh thì chiêu tung ngay")
	cutin.enabled = true
	print("Special checks: %d/%d passed" % [_pass, _total])
	quit(0 if _pass == _total else 1)
