extends SceneTree

# (2026-12-27) Đêm Kuro khó hơn (scripts/kuro_night.gd): bầy quái săn, quái mạnh hơn, đột kích giữa đêm,
# không ngủ qua được, thưởng khi trụ tới sáng.
var _passed := 0
var _total := 0
var world: Node
var clock: Node
var day_night: Node

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await _frames(3)
	var title := scene.get_node_or_null("TitleMenu")
	if title:
		title.queue_free()
	paused = false
	scene.get_node("FirstNight").call("skip_night")
	await _frames(5)
	if scene.get_node("NarrativeUI").visible:
		scene.get_node("NarrativeUI").call("finish")
	paused = false
	world = root.get_node("WorldState")
	clock = root.get_node("WorldClock")
	day_night = scene.get_node("DayNight")
	var kuro: Node = scene.get_node("KuroNight")
	var raids: Node = scene.get_node("BaseRaid")
	var rest: Node = scene.get_node("CampRest") if scene.has_node("CampRest") else get_first_node_in_group("camp_rest")
	var base := root.get_node("BaseManager")
	var wallet := root.get_node("WalletManager")
	var player: Node2D = scene.get_node("Player")
	player.set("max_health", 100000.0)
	player.set("current_health", 100000.0)
	base.unlock_base_for_debug()
	player.global_position = base.CAMP_CENTER
	var house := _add(scene, base, &"house", base.CAMP_CENTER + Vector2(-90, 0))
	raids.set_process(false)

	_set_day(6, 0.7)
	await _frames(3)
	kuro.set("_next_pack", 0.0)
	await _frames(3)
	_check(kuro.get_pack().is_empty(), "Đêm thường không có bầy săn")
	_check(not raids.is_tide() and raids.get_raider_count_for_wave(3) < 10, "Đêm thường không có thú triều")
	_set_day(7, 0.3)
	await _frames(3)
	_check(world.get_flag(kuro.STATE_FLAG)["warned"], "Sáng ngày 7 có lời nhắc chuẩn bị Trại")
	_check(rest._get_options() == ["night"], "Ngày 7 chỉ nghỉ được tới tối, không ngủ qua đêm Kuro")

	_set_day(7, day_night.NIGHT_AT + 0.001)
	await _frames(3)
	_check(rest.get_block_reason().contains("Kuro"), "Trong đêm Kuro không nghỉ được")
	var wait: float = raids.get_seconds_until_raid()
	_check(wait > 35.0 and wait <= 45.0, "Thú triều tới sớm trong đêm (còn %.0f giây)" % wait)
	_check(raids.is_tide() and raids.get_raider_count_for_wave(1) == 20, "Đợt trong đêm Kuro là thú triều 20 con")
	var outside := true
	kuro.set("_next_pack", 999.0)
	for i in 6:
		kuro.spawn_pack()
	var pack: Array = kuro.get_pack().duplicate()
	for enemy in pack:
		outside = outside and enemy.global_position.distance_to(player.global_position) > 110.0 and enemy.global_position.distance_to(base.CAMP_CENTER) > base.get_camp_radius()
	_check(pack.size() == kuro.MAX_ALIVE, "Gọi liên tục cũng không quá %d con" % kuro.MAX_ALIVE)
	_check(outside, "Bầy hiện ngoài quầng sáng và ngoài Trại")
	_check(pack.all(func(e: Node) -> bool: return e.is_in_group("no_save") and not e.is_in_group("raiders") and e.gel_drop_chance == 0.0 and e.drop_item_chance == 0.0), "Quái săn không rơi đồ, không lưu, không tính vào đợt đột kích")

	var hunter: Node2D = pack[0]
	var before: float = hunter.current_health
	hunter.take_damage(13.0)
	_check(is_equal_approx(before - hunter.current_health, 10.0), "Quái trâu hơn 30%: đòn 13 còn trừ 10")

	# Nấp sau công trình: quái bị chặn thì phá công trình (đứng trong nhà thì quái cắn tới luôn).
	for enemy in pack:
		enemy.free()
	hunter = (load("res://slime.tscn") as PackedScene).instantiate()
	hunter.set("raid_mode", true)
	hunter.set("hunter", true)
	hunter.set("aggro_range", 600.0)
	hunter.add_to_group("no_save")
	scene.add_child(hunter)
	kuro.get_pack().append(hunter)
	player.global_position = house.global_position + Vector2(0, -90)
	hunter.global_position = house.global_position + Vector2(0, 60)
	var house_health: float = house.current_health
	for i in 240:
		await physics_frame
	_check(house.current_health < house_health, "Người nấp sau công trình thì quái phá công trình")
	hunter.set_physics_process(false)
	# Đợt đột kích tới đúng giờ, đủ số quái; hạ hết thì xong đợt.
	var expected: int = raids.get_raider_count_for_wave(raids.get_wave() + 1)
	world.set_flag(raids.FLAG_NEXT_AT, float(clock.get_time()))
	raids.set_process(true)
	await _frames(3)
	_check(raids.is_raid_active() and raids.get_alive_raider_count() == expected and expected == 20, "Thú triều kéo tới %d con" % expected)
	var kinds := {}
	var sides := {}
	for raider in get_nodes_in_group("raiders"):
		kinds[raider.enemy_id] = true
		var away: Vector2 = raider.global_position - base.CAMP_CENTER
		sides[int(posmod(int(rad_to_deg(away.angle())), 360) / 90)] = true
	_check(kinds.size() == 4 and kinds.has(&"wolf") and kinds.has(&"night_bat") and kinds.has(&"spore_shroom"), "Thú triều có slime, sói, dơi đêm, nấm phun")
	_check(sides.size() == 4, "Thú triều tới từ cả bốn phía")
	# Lưu giữa thú triều rồi tải: vẫn đủ con, đúng loài.
	var saver := root.get_node("SaveManager")
	var wolves: int = get_nodes_in_group("raiders").filter(func(e: Node) -> bool: return e.enemy_id == &"wolf").size()
	var saved: bool = saver.save_game(97)
	for raider in get_nodes_in_group("raiders"):
		raider.free()
	await create_timer(0.6, true, false, true).timeout # lưu và tải phải cách nhau 0,4 giây
	var loaded: bool = saver.load_game(97)
	await _frames(3)
	paused = false
	var after: Array = get_nodes_in_group("raiders")
	_check(saved and loaded and after.size() == 20 and after.filter(func(e: Node) -> bool: return e.variant == &"wolf" and e.max_health == 80.0).size() == wolves, "Lưu, tải giữa thú triều: còn đủ con, đúng loài")
	# Hạ hết thì trời sáng luôn, thưởng đúng một lần.
	var gold: int = wallet.get_gold()
	var world_time: float = clock.get_time()
	for raider in get_nodes_in_group("raiders"):
		raider.take_damage(100000.0)
	var gems: int = wallet.get_tinh_van() # sau khi hạ: thân thiết tăng bậc cũng cho Tinh Vẫn
	await _frames(5)
	_check(not raids.is_raid_active() and day_night.get_day_number() == 7 and day_night.get_phase() >= day_night.DAWN_AT, "Hạ hết thú triều thì trời sáng luôn")
	_check(float(clock.get_time()) - world_time < 5.0, "Đồng hồ thế giới không nhảy theo")
	_check(kuro.get_pack().is_empty(), "Trời sáng thì bầy săn tan")
	_check(wallet.get_gold() == gold + 150 and wallet.get_tinh_van() == gems + 30 + raids.WIN_REWARD_TINH_VAN, "Trụ tới sáng: +150 vàng, +30 Tinh Vẫn, một lần")
	_check(day_night.get_enemy_damage_multiplier() == 1.0, "Sáng ra quái hết mạnh thêm")

	# Gục trong đêm thì không có thưởng.
	_set_day(14, 0.75)
	await _frames(3)
	kuro.spawn_pack()
	player.player_died.emit()
	await _frames(2)
	_check(kuro.get_pack().is_empty() and world.get_flag(kuro.STATE_FLAG)["failed"], "Cả đội gục thì bầy tan, ghi là không trụ được")
	gold = wallet.get_gold()
	_set_day(14, day_night.DAWN_AT + 0.001)
	await _frames(5)
	_check(wallet.get_gold() == gold, "Gục trong đêm thì sáng ra không có thưởng")

	# Đợt thường xong trong đêm Kuro, trước khi đặt lịch thú triều, thì chưa sáng.
	_set_day(21, day_night.NIGHT_AT + 0.01)
	world.set_flag(raids.FLAG_ACTIVE, true)
	raids.set_process(false)
	await _frames(3)
	root.get_node("EventBus").raid_repelled.emit(1)
	_check(day_night.is_kuro_night(), "Đợt thường kéo dài từ chiều xong thì chưa sáng")
	world.set_flag(raids.FLAG_ACTIVE, false)
	# Không hạ hết thì tới sáng thú triều tự rút.
	await _frames(2)
	raids.start_raid()
	raids.set_process(true)
	await _frames(3)
	_check(raids.is_raid_active() and day_night.is_kuro_night(), "Còn thú triều thì vẫn là đêm")
	_set_day(21, day_night.DAWN_AT + 0.001)
	await _frames(5)
	_check(get_nodes_in_group("raiders").is_empty() and not raids.is_raid_active(), "Tới sáng thì thú triều còn sót rút đi")
	# Chưa có công trình: không có thú triều, đêm còn 2 phút.
	for building in get_nodes_in_group("placed_buildings"):
		building.free()
	_set_day(28, day_night.NIGHT_AT + 100.0 / 720.0)
	await _frames(3)
	_check(day_night.is_kuro_night(), "Chưa có công trình: 100 giây vẫn là đêm")
	_set_day(28, day_night.NIGHT_AT + 121.0 / 720.0)
	await _frames(3)
	_check(not day_night.is_kuro_night() and day_night.get_day_number() == 28, "Chưa có công trình: quá 2 phút thì sáng")
	print("%d/%d PASS" % [_passed, _total])
	quit(0 if _passed == _total else 1)

func _add(scene: Node, base: Node, type_id: StringName, at: Vector2) -> BaseBuilding:
	var building := (load("res://scenes/base_building.tscn") as PackedScene).instantiate() as BaseBuilding
	building.configure(base.get_definition(type_id), &"kuro_house", base.BASE_ID, Vector2i((at / 16.0).floor()), false)
	scene.add_child(building)
	return building

func _set_day(day: int, phase: float) -> void:
	world.set_flag(day_night.CYCLE_FLAG, float(clock.get_time()) - (float(day - 1) + phase) * day_night.DAY_LENGTH)

func _frames(count: int) -> void:
	for i in count:
		await process_frame

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: " + description)
	else:
		printerr("FAIL: " + description)
