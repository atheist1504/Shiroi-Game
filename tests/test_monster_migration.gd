extends SceneTree

# (2026-12-26) Chờ theo giây chứ không đếm khung: sự kiện kiểm mỗi 0,5 giây, máy nhanh thì 40 khung chưa tới.
# Đàn quái di cư (2026-12-20): xảy ra theo ngày, đàn đi theo tuyến, hạ cả đàn có thưởng, không lưu vào save.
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
	await physics_frame
	var migration: Node = scene.get_node_or_null("MonsterMigration")
	_check(migration != null, "Có nút MonsterMigration trong main.tscn")
	var world_state := root.get_node("WorldState")
	var clock := root.get_node("WorldClock")
	var wallet := root.get_node("WalletManager")
	var day_night: Node = scene.get_node("DayNight")
	var player: Node2D = scene.get_node("Player")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.global_position = Vector2(944, 640)
	scene.get_node("FirstNight").call("skip_night")
	var raid := scene.get_node_or_null("BaseRaid")
	if raid:
		raid.process_mode = Node.PROCESS_MODE_DISABLED

	# Xác suất theo ngày: cố định, khoảng 40% trong 200 ngày.
	var count := 0
	for day in range(1, 201):
		if migration.happens_on(day):
			count += 1
	_check(count > 60 and count < 100, "Khoảng 40%% số ngày có đàn di cư (%d/200)" % count)
	_check(migration.happens_on(7) == migration.happens_on(7) and migration.route_for(7) == migration.route_for(7), "Cùng ngày thì cùng kết quả, cùng tuyến")

	# Tìm một ngày có di cư; đặt giờ tới sáng sớm ngày đó (trước giờ bắt đầu) rồi qua giờ bắt đầu.
	var day := 1
	while not migration.happens_on(day):
		day += 1
	world_state.set_flag(migration.MIGRATION_FLAG, day - 1)
	world_state.set_flag(day_night.CYCLE_FLAG, float(clock.get_time()) - (day - 1 + 0.1) * day_night.DAY_LENGTH)
	await create_timer(0.7).timeout
	_check(not migration.is_active(), "Trước giờ bắt đầu thì chưa có đàn")
	clock.advance(day_night.DAY_LENGTH * 0.15)
	await create_timer(0.7).timeout
	_check(migration.is_active() and migration.get_pack().size() == migration.PACK_SIZE, "Tới giờ thì đàn %d slime xuất hiện" % migration.PACK_SIZE)
	_check(int(world_state.get_flag(migration.MIGRATION_FLAG, 0)) == day, "Ghi cờ ngày đã di cư")
	var pack: Array = migration.get_pack().duplicate()
	var member: Node2D = pack[0]
	_check(member.is_in_group("no_save") and bool(member.call("is_migrating")), "Quái di cư không lưu và đang đi theo tuyến")

	# Đàn di chuyển dần về cuối tuyến.
	var start_pos := member.global_position
	await _physics(90)
	_check(member.global_position.distance_to(start_pos) > 20.0, "Đàn đi được quãng đường (%.0f px)" % member.global_position.distance_to(start_pos))

	# Lưu không chứa quái di cư.
	var states: Dictionary = root.get_node("SaveManager")._collect_enemy_states()
	var saved_text := JSON.stringify(states)
	_check(bool(states.get("ok", false)) and not saved_text.contains("migrant_"), "Dữ liệu lưu quái không có quái di cư")

	# Hạ cả đàn: thưởng vàng.
	var gold := int(wallet.get_gold())
	for slime in pack:
		slime.call("_die")
	_check(int(wallet.get_gold()) == gold + migration.PACK_BONUS_GOLD, "Hạ cả đàn thưởng %d vàng" % migration.PACK_BONUS_GOLD)
	# (2026-12-20) Chờ theo điều kiện: sự kiện kiểm mỗi 0,5 giây và chờ hết hình chết; 60 khung có máy chạy chưa tới.
	for _i in 30:
		if not migration.is_active():
			break
		await create_timer(0.1).timeout
	_check(not migration.is_active(), "Đàn chết hết thì sự kiện kết thúc")

	# Không lặp lại trong cùng ngày.
	await create_timer(0.7).timeout
	_check(not migration.is_active(), "Cùng ngày không có đàn thứ hai")

	# Đàn sống quá giờ, người chơi ở xa: biến mất.
	_check(migration.start_migration(migration.ROUTES[0]), "Gọi trực tiếp tạo đàn mới")
	player.global_position = Vector2(-2000, -2000)
	clock.advance(migration.LIFETIME + 1.0)
	await create_timer(0.7).timeout
	_check(not migration.is_active(), "Quá giờ và người chơi ở xa thì đàn biến mất")
	_finish()

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _physics(n: int) -> void:
	for i in n:
		await physics_frame

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: " + description)
	else:
		printerr("FAIL: " + description)

func _finish() -> void:
	print("%d/%d PASS" % [_passed, _total])
	quit(0 if _passed == _total else 1)
