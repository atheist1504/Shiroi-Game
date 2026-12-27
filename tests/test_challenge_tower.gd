extends SceneTree
# (2026-12-26) Tháp Thử Thách: mở khóa, vào tầng, sao và thưởng, thua / hết giờ / bỏ cuộc, chặn lưu, quái không cho gì.
var _pass := 0
var _total := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, text: String) -> void:
	_total += 1
	if ok: _pass += 1
	print(("PASS: " if ok else "FAIL: ") + text)

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	await physics_frame
	paused = false
	var tower: Node2D = scene.get_node("ChallengeTower")
	var panel: CanvasLayer = tower.get_node("TowerPanel")
	var result: CanvasLayer = tower.get_node("TowerResult")
	var player: Node2D = scene.get_node("Player")
	var wallet := root.get_node("WalletManager")
	var world := root.get_node("WorldState")
	var party := root.get_node("PartyManager")
	var bus := root.get_node("EventBus")
	var save := root.get_node("SaveManager")
	var terrain := scene.get_node("Environment/Terrain")
	wallet.load_from_dict({"gold": 0, "tinh_van": 0})
	_check(not terrain.get_terrain_at(tower.position) in terrain.SOLID_GROUNDS and not terrain.is_locked_at(tower.position), "Cổng đứng trên đất đi được")
	_check(not tower.is_unlocked() and not tower.start_floor(0), "Chưa hạ Thủ Lĩnh Slime thì chưa vào được")
	world.mark_unique_boss_defeated(&"slime_king_boss")
	_check(tower.is_floor_open(0) and not tower.is_floor_open(1) and not tower.start_floor(1), "Chỉ tầng 1 mở")
	player.global_position = tower.position + Vector2(0, 20)
	await process_frame
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F
	key.pressed = true
	root.push_input(key)
	await process_frame
	_check(panel.visible and paused, "Bấm F ở cổng mở bảng chọn tầng")
	var defeated := [0]
	bus.enemy_defeated.connect(func(_a: StringName, _b: StringName) -> void: defeated[0] += 1)
	player.set("current_health", 5.0)
	panel._enter.pressed.emit()
	await physics_frame
	await physics_frame
	_check(tower.is_running() and not paused and tower.enemies_left() == 5 and player.get("current_health") == player.get("max_health"), "Vào tầng 1: 5 slime, đội đầy máu")
	_check(player.global_position.distance_to(tower.ARENA_CENTER + tower.START_OFFSET) < 5.0, "Đứng trong sân")
	_check(not save.save_game(9) and not save.has_save_file(9), "Trong tầng không lưu được")
	_check(not scene.get_node("Minimap").teleport_to_camp(), "Trong tầng không dịch chuyển được")
	for i in 60: await physics_frame
	var inside := true
	for enemy in tower._enemies:
		inside = inside and Rect2(tower.ARENA_CENTER - tower.ARENA_SIZE / 2.0, tower.ARENA_SIZE).has_point(enemy.global_position) and enemy.global_position.x < tower.ARENA_CENTER.x + 236.0
	_check(inside and tower._enemies[0].global_position.x < tower.ARENA_CENTER.x + 80.0, "Quái đuổi theo người chơi, không ra khỏi sân")
	player.global_position = tower.ARENA_CENTER + Vector2(-270, 0)
	player.call("skill_dash", Vector2.LEFT, 90.0)
	for i in 20: await physics_frame
	_check(player.global_position.x > tower.ARENA_CENTER.x - 281.0, "Lao vào tường không lọt ra ngoài")
	var pickups := _pickups(scene)
	tower.time_used = 30.0
	for enemy in tower._enemies.duplicate(): enemy.take_damage(99999.0)
	await process_frame
	await process_frame
	_check(tower.cleared and not result.visible and tower.get_stars(0) == 7 and wallet.get_tinh_van() == 30, "Qua tầng nhanh, không ai gục: 3 sao, 30 Tinh Vẫn")
	_check(defeated[0] == 0 and _pickups(scene) == pickups, "Quái tháp không rơi đồ, không tính hạ quái")
	var dying := false
	for i in 40:
		await process_frame
		dying = dying or result.visible
	_check(not dying or tower._clear_left <= 0.0, "Quái chết xong mới hiện bảng chọn")
	while not result.visible: await process_frame
	_check(paused and tower._enemies.all(func(e) -> bool: return not is_instance_valid(e) or not e.visible) and result.find_child("NextButton", true, false).visible, "Bảng chọn: ngưng thời gian, có Thoát và Qua tầng sau")
	result.find_child("NextButton", true, false).pressed.emit()
	await process_frame
	_check(tower.current_floor == 1 and not tower.cleared and not paused and tower.enemies_left() == 7, "Qua tầng sau: vào thẳng tầng 2")
	tower.finish(true)
	tower._clear_left = 0.0
	await process_frame
	await process_frame
	result.find_child("LeaveButton", true, false).pressed.emit()
	await process_frame
	_check(not tower.is_running() and not paused and player.global_position.distance_to(tower.position) < 30.0, "Thoát: về trước cổng")
	world.set_flag(tower.STARS_FLAG, "7000000000")
	wallet.load_from_dict({"gold": 0, "tinh_van": 30})

	# Chơi lại không thưởng nữa; chậm và có người gục thì còn 1 sao.
	tower.start_floor(0)
	for enemy in tower._enemies.duplicate(): enemy.take_damage(99999.0)
	await process_frame
	await process_frame
	_check(tower.get_stars(0) == 7 and wallet.get_tinh_van() == 30, "Chơi lại không thưởng lần hai")
	tower.leave()
	tower.start_floor(1)
	tower.time_used = 120.0
	tower.someone_fell = true
	for enemy in tower._enemies.duplicate(): enemy.take_damage(99999.0)
	await process_frame
	await process_frame
	_check(tower.star_count(1) == 1 and wallet.get_tinh_van() == 40, "Chậm và có người gục: 1 sao, 10 Tinh Vẫn")
	tower.leave()
	tower.start_floor(1)
	for enemy in tower._enemies.duplicate(): enemy.take_damage(99999.0)
	await process_frame
	await process_frame
	_check(tower.get_stars(1) == 7 and wallet.get_tinh_van() == 60, "Chơi lại lấy nốt 2 sao còn thiếu")
	tower.leave()

	# Thua, hết giờ, bỏ cuộc.
	tower.start_floor(2)
	await physics_frame
	player.take_damage(99999.0)
	await process_frame
	await process_frame
	_check(not tower.is_running() and not player.get("is_dead") and player.get("current_health") == player.get("max_health") and not scene.get_node("UI/GameOverPanel").visible, "Cả đội gục: về cổng, hồi đầy máu, không hiện bảng thua")
	_check(panel.visible and tower.get_stars(2) == 0 and panel._result.text.contains("gục"), "Thua không được sao")
	panel.close()
	tower.start_floor(2)
	tower.time_used = 180.0
	await process_frame
	await process_frame
	_check(not tower.is_running() and panel._result.text.contains("Hết giờ"), "Hết 3 phút thì ra")
	panel.close()
	tower.start_floor(2)
	tower._hud.find_child("QuitButton", true, false).pressed.emit()
	await process_frame
	_check(not tower.is_running() and tower.enemies_left() == 0 and wallet.get_tinh_van() == 60, "Bỏ cuộc thì ra, không thưởng")
	panel.close()

	# Hạ từng con: phải hết sạch mới qua, kể cả khi xác con trước đã bị xóa.
	var one_by_one := true
	player.process_mode = Node.PROCESS_MODE_DISABLED
	for i in tower.FLOORS.size():
		world.set_flag(tower.STARS_FLAG, "7777777777")
		tower.start_floor(i)
		await physics_frame
		var alive: Array = tower._enemies.duplicate()
		while alive.size() > 1:
			var target: Node = alive.pop_back()
			target.take_damage(99999.0)
			target.free()
			await process_frame
			await process_frame
			one_by_one = one_by_one and not tower.cleared and tower.enemies_left() == alive.size()
		alive[0].take_damage(99999.0)
		await process_frame
		await process_frame
		one_by_one = one_by_one and tower.cleared
		tower.leave()
	_check(one_by_one, "Cả 10 tầng: còn quái thì chưa qua, hạ con cuối mới qua")
	player.process_mode = Node.PROCESS_MODE_INHERIT
	world.set_flag(tower.STARS_FLAG, "7700000000")

	# Qua tầng khi chiêu còn tác dụng: vào tầng mới hết chiêu cũ, cả đội đầy máu và thể lực.
	var gacha := root.get_node("GachaManager")
	var old_party: Array = party.get_party().duplicate()
	for id in [&"gacha_special_01", &"gacha_special_02"]:
		gacha.get("_roster")[id] = {"rank": 0, "souls": 0}
		party.add_member(id)
	var skill := player.get_node("SkillComponent")
	var moon: Node = scene.get_node("MoonForest")
	var clean := true
	var full := true
	var ready := true
	for slot in 3:
		tower.start_floor(0)
		await physics_frame
		party.set("_active_index", slot)
		party._apply_active_to_player()
		skill.current_energy = 100.0
		skill.try_cast_e()
		skill.try_cast_r()
		skill.try_cast_q()
		skill.stacks = 5
		skill.set("_stack_timer", 6.0)
		party.set_team_buff(0.2, 0.1, 10.0)
		player.set("slow_left", 5.0)
		player.set("current_health", 9.0)
		player.set("stamina", 9.0)
		for id in party.get_party():
			if id != party.get_active_id():
				party._get_state(id)["hp"] = 9.0
				party._get_state(id)["stamina"] = 9.0
				party._get_state(id)["energy"] = 3.0
				party._get_state(id)["e_cd"] = 5.0
				party._get_state(id)["r_cd"] = 9.0
				party._get_state(id)["q_cd"] = 20.0
		await process_frame
		moon.set("_cooldown_left", 50.0)
		tower.finish(true)
		tower.next_floor()
		await process_frame
		clean = clean and skill.stacks == 0 and skill.heart_timer == 0.0 and skill.shield_timer == 0.0 and not skill.is_charging and party.get_team_attack_bonus() == 0.0 and player.get("slow_left") == 0.0
		for group in ["holy_fields", "light_domains", "heal_orbs"]:
			clean = clean and get_nodes_in_group(group).is_empty()
		for node in scene.get_children():
			clean = clean and not node.get_script() in skill.LEFTOVER_SCRIPTS
		for id in party.get_party():
			var status: Dictionary = party.get_member_status(id)
			full = full and status["hp"] == status["max_hp"] and status["stamina"] >= 99.0 and status["energy"] >= 100.0
			ready = ready and status["e_cd"] == 0.0 and status["r_cd"] == 0.0 and status["q_cd"] == 0.0
		ready = ready and moon.cooldown_left() == 0.0
		tower.finish(false, "")
		panel.close()
	_check(clean, "Vào tầng mới: hết chiêu, buff, khiên, vùng của tầng trước")
	_check(full, "Vào tầng mới: cả ba người đầy máu, Năng lượng, thể lực")
	_check(ready, "Vào tầng mới: E, R, Q của cả đội hết thời gian chờ")
	party.set("_active_index", 0)
	party.get("_party").assign(old_party)
	party.refresh_party()
	world.set_flag(tower.STARS_FLAG, "7700000000")
	wallet.load_from_dict({"gold": 0, "tinh_van": 60})

	# Mọi tầng: đúng số quái, đánh hết thì qua. Tổng thưởng 300.
	var right := true
	for i in range(2, 10):
		right = right and tower.start_floor(i)
		var count := 0
		for group in tower.FLOORS[i]: count += group[2]
		await physics_frame
		await physics_frame
		right = right and tower.enemies_left() == count and tower._enemies.all(func(e: Node) -> bool: return e.visible and e.is_in_group("enemies"))
		for enemy in tower._enemies.duplicate(): enemy.take_damage(99999.0)
		await process_frame
		await process_frame
		right = right and tower.get_stars(i) == 7
		tower.leave()
	_check(right, "Tầng 3 đến 10 đúng số quái và qua được, dơi đêm có cả ban ngày")
	_check(tower.total_stars() == 30 and wallet.get_tinh_van() == 300, "Đủ 30 sao là 300 Tinh Vẫn")
	_check(defeated[0] == 0, "Cả tháp không tính hạ quái")
	var data: Dictionary = JSON.parse_string(JSON.stringify(world.to_dict()))
	world.load_from_dict(data)
	_check(tower.total_stars() == 30, "Save giữ số sao")
	print("Tower checks: %d/%d passed" % [_pass, _total])
	quit(0 if _pass == _total else 1)

func _pickups(scene: Node) -> int:
	return scene.get_children().filter(func(n: Node) -> bool: return n.get("item_id") != null and n.get("amount") != null).size()
