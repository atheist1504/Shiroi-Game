extends SceneTree
# (2026-12-26) Phòng ngự và hồi mana riêng, vòng đặc biệt, bộ chiêu Sương Ly và Lạc Nhi, cảnh tung chiêu R.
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
	_check(gacha.special_art_ready, "Đủ ảnh đi bộ của Sương Ly và Lạc Nhi")
	gacha.special_art_ready = false
	_check(gacha.get_special_lock_reason() == "Sắp ra mắt." and not gacha.pull(1, true)["ok"] and gacha.get_all_characters().size() == 5, "Chưa có hình thì Sắp ra mắt, không quay được")
	_check(gacha.claim_special_gift() == 0, "Sắp ra mắt thì chưa tặng")
	gacha.special_art_ready = true
	_check(gacha.get_special_lock_reason().contains("Thủ Lĩnh Slime") and gacha.claim_special_gift() == 0, "Có hình nhưng chưa hạ boss thì còn khóa")
	world.mark_unique_boss_defeated(gacha.SPECIAL_BOSS)
	_check(gacha.claim_special_gift() == 150 and gacha.claim_special_gift() == 0 and wallet.get_tinh_van() == 150, "Mở vòng tặng 150 Tinh Vẫn một lần")
	_check(gacha.pull(10, true)["ok"] and wallet.get_tinh_van() == 0, "Mỗi lượt đặc biệt 15 Tinh Vẫn")
	_check(not gacha.set_target(WARRIOR) and gacha.set_target(PRIEST, true) and not gacha.set_target(&"gacha_char_01", true), "Mục tiêu hai vòng tách riêng")
	gacha.set("_special_pity", 39)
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
	_check(ui._character_banner.visible and ui._character_banner.get_shown_id() == PRIEST, "Banner hiện nhân vật đang chọn làm mục tiêu")
	gacha.set_target(&"", true)
	ui._refresh()
	ui._character_banner._process(6.1)
	_check(ui._character_banner.get_shown_id() == WARRIOR, "Chưa chọn mục tiêu thì banner đổi luân phiên")
	gacha.set_target(PRIEST, true)
	ui.show_banner(false)
	_check(not ui._character_banner.visible, "Vòng thường không có banner")
	ui.set_gacha_visible(false)

	# (2026-12-27) Hệ Băng, Ánh sáng: cặp nguyên tố nào cũng có phối hợp.
	var elements: Array = _party.ELEMENTS.keys()
	var all_pairs := true
	for i in elements.size():
		for j in range(i + 1, elements.size()):
			all_pairs = all_pairs and _party.COMBOS.has(_party._combo_key(elements[i], elements[j]))
	_check(all_pairs and elements.size() == 6 and _party.COMBOS.size() == 15, "6 nguyên tố, đủ 15 cặp phối hợp")
	_check(gacha.get_character(WARRIOR)["element"] == &"ice" and gacha.get_character(PRIEST)["element"] == &"light", "Sương Ly hệ Băng, Lạc Nhi hệ Ánh sáng")

	# Sương Ly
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
	_check(_near(_status.get_speed_multiplier(), 0.7) and _status.get("ice_timer") > 1.5, "Lướt Kiếm làm chậm 30% vì băng")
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
	_check(_status.get("is_hard_cc") and _status.get("cc_timer") < 1.5 and _status.get("frozen_timer") == 0.0, "Nhát cuối Kiếm Vũ choáng 1,5 giây, chưa đóng băng")
	_check(_near(hp - _hp(), 96.0 * attack / 20.0), "Kiếm Vũ 4 × 14 + 40 (%.1f)" % (hp - _hp()))
	_put(Vector2(0, 30))
	_status.apply_wet(8.0)
	_skill.set("current_energy", 100.0)
	_skill.set("r_cooldown_timer", 0.0)
	_skill.try_cast_r()
	await create_timer(1.0).timeout
	_check(_status.get("cc_timer") > 2.0 and _status.get("frozen_timer") > 2.0 and _status.get("wet_timer") == 0.0, "Quái dính ấn nước thì Kiếm Vũ đóng băng 3 giây, dùng hết ấn")
	_status.remove_hard_cc()
	_skill._apply_status(_slime, _party.get_skill_kit(&"gacha_char_02")["e"])
	_check(_status.get("wet_timer") > 7.0, "Thủy Cầu để lại ấn nước")
	_status.remove_slow()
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

	# Lạc Nhi
	_switch(PRIEST)
	_check(_party.get_active_id() == PRIEST and _skill.get_stacks() == 0, "Đổi sang Lạc Nhi")
	attack = _party.get_profile(PRIEST)["attack_damage"]
	_skill.set("e_cooldown_timer", 0.0)
	var aim := (_player.get_global_mouse_position() - _player.global_position).limit_length(180.0)
	_put(aim + Vector2(0, 50) if aim.y < 0.0 else aim - Vector2(0, 50)) # cách chuột 50 vẫn được chỉ định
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
	_check(_skill.try_cast_r() and _near(hero_state["hp"], 76.5) and _near(hero_state["energy"], 21.0) and _near(_skill.get("current_energy"), 0.0), "Thánh Ca hồi 25% máu, đồng đội khác +20 Năng lượng, Lạc Nhi không")
	_check(_near(_status.get_damage_taken_multiplier(), 1.15) and _near(_status.get_damage_dealt_multiplier(), 0.85), "Quái nhận thêm 15% và đánh yếu đi 15%")
	var domain: Node2D = get_first_node_in_group("light_domains")
	_check(domain != null and _near(domain.get("radius"), 140.0) and _near(domain.get("duration"), 10.0), "Thánh Ca mở lãnh địa bán kính 140 trong 10 giây")
	gacha.get("_roster")[PRIEST]["rank"] = 3
	_check(_near(_skill._constellation("domain_time"), 4.0), "Cung mệnh 3: lãnh địa dài thêm 4 giây")
	gacha.get("_roster")[PRIEST]["rank"] = 0
	_status.set("debuff_timer", 0.0)
	_put(Vector2(0, 130))
	domain.pulse()
	_check(_near(_status.get_damage_taken_multiplier(), 1.15), "Quái bước vào lãnh địa sau vẫn dính")
	_status.set("debuff_timer", 0.0)
	_put(Vector2(0, 160))
	domain.pulse()
	_check(_near(_status.get_damage_taken_multiplier(), 1.0), "Ngoài lãnh địa thì không")
	domain.set("duration", 0.0)
	_put(Vector2(0, 60))
	_status.apply_holy(0.15, 0.15, 8.0)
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
	_check(_skill.try_cast_q() and get_nodes_in_group("holy_fields").size() == 1, "Thánh Vực bắt đầu hồi")
	_switch(HERO)
	_player.set("current_health", 50.0)
	_skill.set("current_energy", 0.0)
	var field: Node2D = get_first_node_in_group("holy_fields")
	_check(field.pulse() and _near(_player.get("current_health"), 52.0) and _near(_skill.get("current_energy"), 1.5), "Đổi người vẫn được Thánh Vực hồi 2% máu, 1,5 Năng lượng")
	_player.global_position += Vector2(100, 0)
	_check(field.pulse() and _near(_player.get("current_health"), 54.0), "Đi chỗ khác vẫn hồi, không cần đứng trong vòng")
	field.free()

	# Ô Q hiện cả khi không ra sân (đang điều khiển nhân vật chính).
	var party_ui := scene.get_node("PartyUI")
	party_ui.call("_refresh_hud")
	var q_shown := []
	for line in (party_ui.get("_hud_rows") as Node).get_children():
		q_shown.append((line.get_meta("parts")["q"]["root"] as Control).visible)
	_check(_party.get_active_id() == HERO and q_shown.count(true) == 2 and not q_shown[0], "Hai người chờ vẫn hiện ô Q, nhân vật chính chưa có Lưu Ảnh thì không")
	_check(not (party_ui.get("_hud_rows").get_child(2).get_meta("parts")["q"]["cd"] as Label).text.is_empty(), "Ô Q của người chờ hiện số giây hồi")

	# Banner hiện trọn hình dù khung cao hay thấp.
	var banner: Control = load("res://scripts/character_banner.gd").new()
	scene.add_child(banner)
	banner.setup(gacha.get_special_characters(), _party.ELEMENTS)
	var whole := true
	for area in [Vector2(320, 177), Vector2(315, 208), Vector2(400, 100)]:
		banner.size = area
		var page: Control = banner.get("_pages")[0]
		whole = whole and absf(page.size.aspect() - 1360.0 / 704.0) < 0.03 and Rect2(Vector2.ZERO, area).encloses(Rect2(page.position, page.size))
	_check(whole, "Banner hiện trọn hình đúng tỉ lệ")
	banner.free()

	# Cảnh quay trúng: Sương Ly và Lạc Nhi đều có bốn ảnh, chiếu nối nhau khi trúng cả hai.
	var gacha_ui := scene.get_node("GachaUI")
	gacha_ui.visible = true
	gacha_ui.get("_reveal_queue").append({"character_id": WARRIOR, "is_new": true})
	gacha_ui.get("_reveal_queue").append({"character_id": WARRIOR, "is_new": false})
	gacha_ui.get("_reveal_queue").append({"character_id": PRIEST, "is_new": true})
	gacha_ui.call("_show_next_reveal")
	var pull_scene: Control = gacha_ui.get("_reveal")
	_check(gacha.get_character(WARRIOR)["scenes"].size() == 4 and not pull_scene.is_final(), "Trúng Sương Ly lần đầu: chiếu cảnh từ đầu")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(300, 200)
	var seen: Array[int] = [int(pull_scene.get("_shot"))]
	for i in 3:
		pull_scene.set("_age", 0.5)
		pull_scene._gui_input(click)
		pull_scene._gui_input(click) # bấm đúp không được lướt hai ảnh
		seen.append(int(pull_scene.get("_shot")))
	_check(seen == [0, 1, 2, 3] and gacha_ui.get("_reveal") == pull_scene, "Mỗi lần bấm sang đúng một ảnh kế tiếp %s" % [seen])
	pull_scene.close()
	await process_frame
	await process_frame
	pull_scene = gacha_ui.get("_reveal")
	_check(int(pull_scene.get("_shot")) == 0, "Trúng lại cũng chiếu từ ảnh đầu")
	for i in 4:
		pull_scene.close()
	await process_frame
	await process_frame
	pull_scene = gacha_ui.get("_reveal")
	_check(gacha.get_character(PRIEST)["scenes"].size() == 4 and pull_scene.has_method("is_final") and int(pull_scene.get("_shot")) == 0, "Trúng Lạc Nhi: chiếu bốn ảnh cảnh của Lạc Nhi từ đầu")
	_check(pull_scene.get("_info").get_node("CharacterName").text == "Lạc Nhi" and str(pull_scene.get("_shots")[3].resource_path).contains("gacha_special_02"), "Ảnh cuối hiện đúng tên và hình Lạc Nhi")
	for i in 4:
		pull_scene.close()
	await process_frame
	await process_frame
	_check(gacha_ui.get("_reveal") == null, "Xem hết cảnh thì đóng lại")
	gacha_ui.visible = false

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
	_check(paused, "Cảnh tung chiêu kéo dài hơn 0,8 giây")
	await create_timer(0.6, true).timeout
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
