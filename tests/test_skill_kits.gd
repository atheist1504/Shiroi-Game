extends SceneTree

# (2026-12-01) Kỹ năng E/R riêng từng nhân vật (docs/KY_NANG.md mục "Kỹ năng riêng") và tab Kỹ năng ở bảng C.
const HERO := &"protagonist"
const SMITH := &"gacha_char_01" # Búa Nung / Lò Rèn Bùng Cháy
const HEALER := &"gacha_char_02" # Tiểu Mộng: Thủy Cầu / Suối Dược
const ARCHER := &"gacha_char_03" # Tên Gió Tỏa / Mưa Tên
const MINER := &"gacha_char_04" # Địa Chấn / Lở Đá
const GUARD := &"gacha_char_05" # Khiên Đá / Thành Trì

var _passed := 0
var _total := 0
var _scene: Node
var _party: Node
var _player: Node2D
var _skill: Node
var _slime: Node2D
var _status: Node

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_scene = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(_scene)
	current_scene = _scene
	await process_frame
	await physics_frame
	_party = root.get_node("PartyManager")
	var gacha: Node = root.get_node("GachaManager")
	_player = _scene.get_node("Player")
	_skill = _player.get_node("SkillComponent")
	_skill.set("energy_regen_base", 0.0)
	gacha.debug_unlock_all()

	_slime = _scene.get_node("Slime1")
	for node in get_nodes_in_group("enemies"):
		if node != _slime:
			node.global_position = Vector2(-5000, -5000)
	_slime.set("max_health", 100000.0)
	_slime.set("current_health", 100000.0)
	_status = _slime.get_node("StatusEffectComponent")

	# Dữ liệu: mỗi nhân vật một bộ riêng.
	var kits: Dictionary = _party.SKILL_KITS
	var e_names := {}
	var r_names := {}
	for character in gacha.get_characters():
		_check(kits.has(character["id"]), "Có bộ kỹ năng cho %s" % character["name"])
	for id in kits:
		e_names[kits[id]["e"]["name"]] = true
		r_names[kits[id]["r"]["name"]] = true
	_check(kits.size() == 8 and e_names.size() == 8 and r_names.size() == 8, "8 bộ kỹ năng, tên E và R không trùng nhau")
	_check(str(_skill.get("e_skill_name")) == "Phong Nhận" and str(_skill.get("r_skill_name")) == "Bão Phong", "Nhân vật chính giữ Phong Nhận / Bão Phong")

	_check(_party.add_member(SMITH) and _party.add_member(HEALER), "Thêm Thợ rèn và Tiểu Mộng vào đội")

	# Nhân vật chính: R lốc xoáy có hút.
	var cyclone := _cast_r()
	_check(cyclone != null and bool(cyclone.get("pull_enabled")), "Bão Phong vẫn hút quái")

	# Thợ rèn: E thiêu đốt không đẩy lùi, R sóng lửa một đòn rộng.
	_switch_to(SMITH)
	_check(str(_skill.get("e_skill_name")) == "Búa Nung" and str(_skill.get("r_skill_name")) == "Lò Rèn Bùng Cháy", "Thợ rèn có bộ riêng")
	_place_slime(40.0)
	_slime.set("knockback_velocity", Vector2.ZERO)
	var hp := _slime_hp()
	_skill.set("current_energy", 0.0)
	_check(_skill.call("try_cast_e") and _slime_hp() < hp and is_equal_approx(float(_skill.get("current_energy")), 10.0), "Búa Nung trúng quái quanh mình, +10 Năng lượng")
	_check(is_equal_approx(hp - _slime_hp(), 24.0 * 26.0 / 20.0), "Búa Nung theo sức tấn công (24 ở 20 tấn công)")
	_check(Vector2(_slime.get("knockback_velocity")) == Vector2.ZERO, "Búa Nung không đẩy lùi")
	var burn := _slime.get_node_or_null("Burn")
	_check(burn != null and is_equal_approx(float(burn.get("dps")), 6.0 * 26.0 / 20.0) and is_equal_approx(float(burn.get("duration")), 4.0), "Búa Nung thiêu đốt 6/giây (theo tấn công) trong 4 giây")
	hp = _slime_hp()
	for _i in 70:
		await physics_frame
	_check(is_equal_approx(hp - _slime_hp(), 2.0 * 6.0 * 26.0 / 20.0 * 0.5), "Thiêu đốt gây sát thương mỗi 0,5 giây (2 lần trong ~1,2 giây)")
	burn = _slime.get_node_or_null("Burn")
	if burn:
		burn.free()
	_place_slime(150.0)
	_skill.set("e_cooldown_timer", 0.0)
	hp = _slime_hp()
	_skill.call("try_cast_e")
	_check(is_equal_approx(_slime_hp(), hp) and _slime.get_node_or_null("Burn") == null, "Búa Nung không trúng quái ngoài bán kính")
	_place_slime(84.0)
	hp = _slime_hp()
	_skill.set("current_energy", 100.0)
	_check(_skill.call("try_cast_r") and is_equal_approx(hp - _slime_hp(), 70.0 * 26.0 / 20.0), "Lò Rèn Bùng Cháy: một đòn 70 (theo tấn công) trúng quái cách 84")
	_place_slime(150.0)
	hp = _slime_hp()
	_skill.set("current_energy", 100.0)
	_skill.set("r_cooldown_timer", 0.0)
	_skill.call("try_cast_r")
	_check(is_equal_approx(hp - _slime_hp(), 0.0), "Lò Rèn Bùng Cháy không trúng ngoài bán kính 130")

	# Tiểu Mộng: E làm chậm, R hồi máu cả đội.
	_switch_to(HEALER)
	_check(str(_skill.get("e_skill_name")) == "Thủy Cầu", "Tiểu Mộng dùng Thủy Cầu")
	_status.call("remove_slow")
	_skill.call("_on_e_hit_enemy", _slime, 10.0, _skill.get("e_spec"))
	_check(bool(_status.get("is_slowed")) and is_equal_approx(float(_status.get("slow_percent")), 0.4), "Thủy Cầu trúng thì làm chậm 40%")
	var healer_max := float(_player.get("max_health"))
	_player.set("current_health", 10.0)
	var smith_state: Dictionary = _party.call("_get_state", SMITH)
	var smith_max := float(_party.get_profile(SMITH)["max_health"])
	smith_state["hp"] = 20.0
	var hero_state: Dictionary = _party.call("_get_state", HERO)
	var hero_hp := float(hero_state["hp"])
	smith_state["energy"] = 10.0
	cyclone = _cast_r()
	_check(is_equal_approx(float(_player.get("current_health")), 10.0 + healer_max * 0.3), "Suối Dược hồi 30% máu người đang ra sân")
	_check(is_equal_approx(float(smith_state["hp"]), 20.0 + smith_max * 0.3), "Suối Dược hồi 30% máu người trong đội không ra sân")
	_check(is_equal_approx(float(hero_state["hp"]), hero_hp), "Người đầy máu không bị đổi")
	_check(cyclone == null, "Suối Dược hồi trực tiếp, không còn đặt vùng nước")
	_check(is_equal_approx(float(smith_state["energy"]), 10.0) and is_equal_approx(float(_skill.get("current_energy")), 0.0), "Chưa có cung mệnh 2 thì không hồi Năng lượng")
	gacha.get("_roster")[HEALER]["rank"] = 2
	_skill.set("current_energy", 100.0)
	_skill.set("r_cooldown_timer", 0.0)
	_skill.call("try_cast_r")
	_check(is_equal_approx(float(smith_state["energy"]), 30.0) and is_equal_approx(float(_skill.get("current_energy")), 20.0), "Cung mệnh 2 Mạch Suối: Suối Dược hồi 20 Năng lượng cho cả đội (Tiểu Mộng nhận sau khi trừ 100)")
	gacha.get("_roster")[HEALER]["rank"] = 0
	smith_state["hp"] = 0.0
	_check(int(_party.call("heal_party", 0.3)) <= 1 and float(smith_state["hp"]) == 0.0, "Người đã gục không được hồi")
	smith_state["hp"] = smith_max

	# Tiều phu: E bắn 3 lưỡi.
	_check(_party.remove_member(SMITH) and _party.add_member(ARCHER), "Đổi Thợ rèn lấy Tiều phu")
	_switch_to(ARCHER)
	var before := _count_blades()
	_check(_skill.call("try_cast_e") and _count_blades() - before == 3, "Tên Gió Tỏa bắn 3 mũi")

	# Thợ mỏ: E choáng.
	_check(_party.remove_member(ARCHER) and _party.add_member(MINER), "Đổi Tiều phu lấy Thợ mỏ")
	_switch_to(MINER)
	_status.call("remove_hard_cc")
	_place_slime(40.0)
	_check(_skill.call("try_cast_e") and bool(_status.get("is_hard_cc")), "Địa Chấn làm choáng quái")

	# Thợ mỏ: R Búa Nghiêm Túc giữ để gồng, thả ra đánh đường thẳng.
	_check(str(_skill.get("r_skill_name")) == "Búa Nghiêm Túc", "Lở Đá đổi thành Búa Nghiêm Túc")
	var miner_scale := float(_party.get_profile(MINER)["attack_damage"]) / 20.0
	var aim: Vector2 = _skill.call("_cast_direction")
	_slime.global_position = _player.global_position + aim * 100.0
	_skill.set("current_energy", 100.0)
	hp = _slime_hp()
	_check(_skill.call("try_cast_r") and bool(_skill.get("is_charging")) and is_equal_approx(float(_skill.get("current_energy")), 100.0), "Nhấn R thì bắt đầu gồng, chưa tốn Năng lượng")
	_check(is_equal_approx(float(_skill.call("get_move_speed_multiplier")), 0.5) and _player.get_node_or_null("ChargeAim") != null, "Đang gồng thì đi chậm 50% và có hình ngắm")
	_check(_slime_hp() == hp, "Đang gồng chưa gây sát thương")
	_skill.set("charge_elapsed", 1.5)
	_check(is_equal_approx(float(_skill.call("get_charge_damage")), 80.0 * miner_scale), "Gồng 1,5 giây: 80 sát thương (theo tấn công)")
	_skill.call("_process", 5.0)
	_check(is_equal_approx(float(_skill.get("charge_elapsed")), 3.0), "Gồng tối đa 3 giây")
	_check(int(_skill.call("release_charge")) == 1 and is_equal_approx(hp - _slime_hp(), 120.0 * miner_scale), "Thả R sau 3 giây: 120 sát thương theo đường thẳng")
	_check(not bool(_skill.get("is_charging")) and is_equal_approx(float(_skill.get("current_energy")), 0.0) and float(_skill.get("r_cooldown_timer")) > 0.0, "Thả R thì tốn 100 Năng lượng và hồi chiêu")
	_skill.set("r_cooldown_timer", 0.0)
	_skill.set("current_energy", 100.0)
	_slime.global_position = _player.global_position + aim * 100.0 + aim.orthogonal() * 60.0
	hp = _slime_hp()
	_skill.call("try_cast_r")
	_check(int(_skill.call("release_charge")) == 0 and _slime_hp() == hp, "Quái lệch khỏi đường (60 > nửa bề rộng 14), ngoài vòng 30 thì không trúng")
	_skill.set("r_cooldown_timer", 0.0)
	_skill.set("current_energy", 100.0)
	_slime.global_position = _player.global_position - aim * 20.0
	hp = _slime_hp()
	_skill.call("try_cast_r")
	_check(int(_skill.call("release_charge")) == 1 and is_equal_approx(hp - _slime_hp(), 40.0 * miner_scale), "Quái sau lưng trong vòng 30 quanh người cũng trúng")
	_skill.set("r_cooldown_timer", 0.0)
	_skill.set("current_energy", 100.0)
	_slime.global_position = _player.global_position + aim * 100.0
	hp = _slime_hp()
	_skill.call("try_cast_r")
	_skill.call("release_charge")
	_check(is_equal_approx(hp - _slime_hp(), 40.0 * miner_scale), "Nhấn nhả ngay: 40 sát thương")
	_skill.set("r_cooldown_timer", 0.0)
	_skill.set("current_energy", 100.0)
	_skill.call("try_cast_r")
	_switch_to(HERO)
	_check(not bool(_skill.get("is_charging")) and is_equal_approx(float(_skill.call("get_move_speed_multiplier")), 1.0), "Đổi người thì hủy gồng")
	_switch_to(MINER)

	# Lính canh: E khiên giảm sát thương, R đập rộng choáng.
	_check(_party.remove_member(MINER) and _party.add_member(GUARD), "Đổi Thợ mỏ lấy Lính canh")
	_switch_to(GUARD)
	_check(str(_skill.get("e_skill_name")) == "Khiên Đá" and str(_skill.get("r_skill_name")) == "Thành Trì", "Lính canh có bộ riêng")
	_player.set("current_health", 100.0)
	_skill.call("try_cast_e")
	_player.take_damage(20.0)
	_check(is_equal_approx(float(_player.get("current_health")), 92.5), "Khiên Đá giảm 50% sát thương nhận")
	_skill.set("shield_timer", 0.0)
	_player.take_damage(20.0)
	_check(is_equal_approx(float(_player.get("current_health")), 77.5), "Hết khiên thì chỉ còn phòng ngự 25%")
	_status.call("remove_hard_cc")
	_place_slime(56.0)
	hp = _slime_hp()
	_skill.set("current_energy", 100.0)
	_check(_skill.call("try_cast_r") and _slime_hp() < hp and bool(_status.get("is_hard_cc")), "Thành Trì trúng quái trong 67 và choáng")
	_check(is_equal_approx(float(_skill.get("current_energy")), 0.0), "Thành Trì tốn 100 Năng lượng")
	_skill.call("try_cast_e")
	_switch_to(HERO)
	_check(is_equal_approx(float(_skill.call("get_damage_taken_multiplier")), 0.9), "Đổi người thì mất khiên")

	# Bị động Giọt Dược của Tiểu Mộng và cung mệnh 1 (Dược Linh).
	_check(_party.call("get_orb_drop").is_empty(), "Nhân vật chính không để lại cầu")
	_switch_to(HEALER)
	gacha.get("_roster")[HEALER]["rank"] = 0
	var drop: Dictionary = _party.call("get_orb_drop")
	_check(is_equal_approx(float(drop.get("heal", 0.0)), 0.05) and is_equal_approx(float(drop["time"]), 8.0) and int(drop["max"]) == 5 and is_equal_approx(float(drop["energy"]), 0.0), "Tiểu Mộng: cầu hồi 5% máu, nằm 8 giây, tối đa 5; chưa có cung mệnh thì không hồi Năng lượng")
	gacha.get("_roster")[HEALER]["rank"] = 1
	drop = _party.call("get_orb_drop")
	_check(is_equal_approx(float(drop["energy"]), 5.0), "Cung mệnh 1: nhặt cầu hồi thêm 5 Năng lượng")
	_slime.global_position = Vector2(-5000, -5000)
	var shot := _fire_orb(drop)
	for _i in 30:
		await physics_frame
	var orbs := get_nodes_in_group("heal_orbs")
	_check(not is_instance_valid(shot) and orbs.size() == 1, "Cầu phép không trúng quái thì tan và để lại một cầu nằm cuối đường")
	var arrow := _fire_orb({})
	for _i in 30:
		await physics_frame
	_check(not is_instance_valid(arrow) and get_nodes_in_group("heal_orbs").size() == 1, "Đạn không có bị động thì tan hẳn ở cuối đường, không đứng lại")
	var orb: Node2D = orbs[0]
	var max_hp := float(_player.get("max_health"))
	_player.set("current_health", 10.0)
	_skill.set("current_energy", 0.0)
	_player.global_position = orb.global_position
	await physics_frame
	await physics_frame
	_check(is_equal_approx(float(_player.get("current_health")), 10.0 + max_hp * 0.05) and is_equal_approx(float(_skill.get("current_energy")), 5.0), "Đi qua cầu thì nhặt: hồi 5% máu và 5 Năng lượng")
	_check(not is_instance_valid(orb) or orb.is_queued_for_deletion(), "Nhặt xong cầu biến mất")
	_switch_to(HERO)
	var full_orb: Node2D = preload("res://scripts/heal_orb.gd").new()
	_scene.add_child(full_orb)
	_player.set("current_health", float(_player.get("max_health")))
	_check(not full_orb.call("try_pick", _player), "Đầy máu, cầu không có Năng lượng thì để nằm đó")
	_player.set("current_health", 50.0)
	_check(full_orb.call("try_pick", _player) and float(_player.get("current_health")) > 50.0, "Người khác đang ra sân cũng nhặt được")
	_switch_to(HEALER)
	for i in 6:
		var extra := _fire_orb(drop)
		extra.global_position = _player.global_position + Vector2(-100 - i * 10, 0)
		extra.call("_leave_orb")
		extra.queue_free()
	_check(get_nodes_in_group("heal_orbs").size() == 5, "Tối đa 5 cầu nằm cùng lúc")
	var short_orb: Node2D = get_nodes_in_group("heal_orbs")[4]
	short_orb.set("life_time", 0.05)
	for _i in 6:
		await physics_frame
	_check(not is_instance_valid(short_orb), "Hết giờ thì cầu tan")
	for node in get_nodes_in_group("heal_orbs"):
		node.queue_free()
	_switch_to(HERO)

	# Mỗi kỹ năng có hình riêng ("fx"), không còn dùng chung lưỡi gió / lốc xoáy.
	_slime.global_position = Vector2(-5000, -5000)
	var fx_seen := {}
	for id in _party.SKILL_KITS:
		if str(id).begins_with("gacha_special"):
			continue # test_special_characters.gd
		var kit: Dictionary = _party.SKILL_KITS[id]
		_skill.call("apply_member_kit", {"e": kit["e"], "r": kit["r"], "tint": Color.WHITE, "damage_scale": 1.0}, 100.0, 0.0, 0.0)
		var before_e := _scene.get_children()
		_skill.call("try_cast_e")
		# Hệ đất: hình đất nứt hiện khi búa lớn gõ xuống (~0,17 giây).
		if bool(kit["e"].get("hammer_fx", false)):
			await create_timer(0.25).timeout
		var e_fx := ""
		for child in _scene.get_children():
			if not child in before_e and child.get("style") != null:
				e_fx = str(child.get("style"))
		if str(kit["e"]["kind"]) == "shield":
			var aura := _player.get_node_or_null("ShieldAura")
			e_fx = "shield" if aura else ""
		var before_r := _scene.get_children()
		_skill.call("try_cast_r")
		if bool(_skill.get("is_charging")):
			_skill.call("release_charge")
		if bool(kit["r"].get("hammer_fx", false)):
			await create_timer(0.25).timeout
		var r_fx := ""
		for child in _scene.get_children():
			if not child in before_r and child.get("style") != null and r_fx == "":
				r_fx = str(child.get("style"))
		_check(e_fx == str(kit["e"]["fx"]) and r_fx == str(kit["r"]["fx"]), "%s / %s có hình riêng (%s / %s)" % [kit["e"]["name"], kit["r"]["name"], e_fx, r_fx])
		fx_seen[e_fx] = true
		fx_seen[r_fx] = true
	_check(fx_seen.size() == 12, "12 kỹ năng, 12 kiểu hình khác nhau")
	_skill.set("shield_timer", 0.0)
	await process_frame
	await process_frame
	_check(_player.get_node_or_null("ShieldAura") == null, "Hết khiên thì hình khiên tan")
	_party.call("_apply_active_to_player")

	# Bảng Nhân vật: tab Kỹ năng.
	var ui: Node = _scene.get_node("CharacterUI")
	ui.call("open", HEALER, 3)
	await process_frame
	var e_label := _find(ui, "SkillE_Name") as Label
	var r_label := _find(ui, "SkillR_Name") as Label
	_check(e_label != null and e_label.text == "Thủy Cầu" and r_label != null and r_label.text == "Suối Dược", "Tab Kỹ năng hiện bộ của Tiểu Mộng")
	var p_label := _find(ui, "SkillP_Name") as Label
	_check(p_label != null and p_label.text.contains("Giọt Dược"), "Tab Kỹ năng hiện bị động Giọt Dược")
	ui.call("select_tab", 2)
	ui.call("select_node", 0)
	await process_frame
	var effect := _find(ui, "ConstellationEffect") as Label
	_check(effect != null and effect.text.contains("Dược Linh"), "Cung mệnh 1 của Tiểu Mộng ghi hiệu ứng riêng")
	ui.call("select_node", 1)
	await process_frame
	effect = _find(ui, "ConstellationEffect") as Label
	_check(effect != null and not effect.text.contains("Dược Linh"), "Cung mệnh 2 chỉ có +10% như cũ")
	ui.call("select_tab", 3)
	ui.call("select_character", HERO)
	await process_frame
	e_label = _find(ui, "SkillE_Name") as Label
	_check(e_label != null and e_label.text == "Phong Nhận", "Đổi nhân vật thì tab Kỹ năng đổi theo")
	ui.call("close")

	print("Skill kit checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)

func _switch_to(character_id: StringName) -> void:
	_party.set("_switch_cooldown", 0.0)
	_party.set("_combat_window", 0.0)
	var slot: int = _party.get_party().find(character_id)
	if _party.get_active_id() != character_id:
		_party.try_switch(slot)
	_skill.set("e_cooldown_timer", 0.0)
	_skill.set("r_cooldown_timer", 0.0)

func _cast_r() -> Node:
	_skill.set("current_energy", 100.0)
	_skill.set("r_cooldown_timer", 0.0)
	var before := _scene.get_children()
	if not _skill.call("try_cast_r"):
		return null
	for child in _scene.get_children():
		if child is Cyclone and not child in before:
			return child
	return null

# Bắn một đạn đánh tay ngắn (như Player._shoot_projectile) theo hướng chuột trái.
func _fire_orb(rest: Dictionary) -> Node2D:
	var shot: Node2D = preload("res://scripts/weapon_projectile.gd").new()
	shot.set("direction", Vector2.LEFT)
	shot.set("speed", 170.0)
	shot.set("max_distance", 30.0)
	shot.set("explode_radius", 24.0)
	shot.set("rest_orb", rest)
	_scene.add_child(shot)
	shot.global_position = _player.global_position + Vector2(-8, 0)
	return shot

func _count_blades() -> int:
	var count := 0
	for child in _scene.get_children():
		if child is WindBlade:
			count += 1
	return count

func _place_slime(distance: float) -> void:
	_slime.global_position = _player.global_position + Vector2(distance, 0)

func _slime_hp() -> float:
	return float(_slime.get("current_health"))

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
