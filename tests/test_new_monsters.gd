extends SceneTree

# (2026-12-21) Ba loài quái mới (docs/QUAI_BOSS.md): Nấm phun (giữ khoảng cách, phun bào tử làm chậm),
# Dơi đêm (chỉ có ban đêm), Nhím đá (gồng có vạch báo, lăn thẳng, đâm tường thì choáng).
var _passed := 0
var _total := 0
const SLIME_SCENE := preload("res://slime.tscn")
const ARENA := Vector2(944, 640) # cạnh Trại, đất trống

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	await physics_frame
	scene.get_node("FirstNight").call("skip_night")
	scene.get_node("BaseRaid").process_mode = Node.PROCESS_MODE_DISABLED
	var world_state := root.get_node("WorldState")
	var clock := root.get_node("WorldClock")
	var day_night: Node = scene.get_node("DayNight")
	var player: CharacterBody2D = scene.get_node("Player")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	await _frames(5)
	_set_phase(world_state, clock, day_night, 0.1)

	# Các con đặt sẵn trên bản đồ.
	var placed := {"spore_shroom": 0, "night_bat": 0, "rock_hog": 0}
	for node in scene.get_children():
		var id := str(node.get("enemy_id")) if node.get("enemy_id") != null else ""
		if placed.has(id):
			placed[id] += 1
	_check(placed["spore_shroom"] == 8 and placed["night_bat"] == 4 and placed["rock_hog"] == 3, "Bản đồ có 8 Nấm phun, 4 Dơi đêm, 3 Nhím đá")
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
		(node as Node2D).global_position = Vector2(-2000, -2000)

	# --- Nấm phun ---
	var shroom := _spawn(scene, &"spore_shroom", ARENA)
	player.global_position = ARENA + Vector2(120, 0)
	await _physics(3)
	_check(shroom.get("current_state") == 2, "Người chơi trong tầm 150: Nấm phun gồng")
	var hp_before := float(player.get("current_health"))
	await _wait_until(func() -> bool: return float(player.get("current_health")) < hp_before, 3.0)
	_check(float(player.get("current_health")) < hp_before, "Bào tử bay tới trúng người chơi")
	_check(float(player.get("slow_left")) > 0.0 and float(player.get("slow_multiplier")) < 1.0, "Trúng bào tử thì bị làm chậm")
	shroom.set("attack_timer", 5.0)
	player.global_position = ARENA + Vector2(40, 0)
	await _physics(3)
	_check((shroom.get("velocity") as Vector2).x < 0.0, "Người chơi quá gần: Nấm phun lùi ra")
	player.set("is_dodging", true)
	player.set("slow_left", 0.0)
	player.call("apply_slow", 0.5, 2.0)
	_check(float(player.get("slow_left")) == 0.0, "Đang lướt né thì không bị làm chậm")
	player.set("is_dodging", false)
	shroom.queue_free()

	# --- Dơi đêm ---
	var bat := _spawn(scene, &"night_bat", ARENA)
	player.global_position = ARENA + Vector2(400, 0)
	await _physics(3)
	_check(not bat.visible and not bat.is_in_group("enemies") and bool(bat.call("is_hidden_by_day")), "Ban ngày Dơi đêm ẩn, không nằm trong nhóm quái")
	_set_phase(world_state, clock, day_night, 0.7)
	await _physics(3)
	_check(bat.visible and bat.is_in_group("enemies") and not bool(bat.call("is_hidden_by_day")), "Ban đêm Dơi đêm hiện ra")
	player.global_position = ARENA + Vector2(120, 0)
	var ys: Array[float] = []
	for i in 30:
		await physics_frame
		ys.append((bat.get("velocity") as Vector2).y)
	_check(ys.max() > 10.0 and ys.min() < -10.0, "Dơi bay lượn chữ chi khi tới gần")
	bat.call("take_damage", 15.0)
	_set_phase(world_state, clock, day_night, 0.1)
	await _physics(3)
	_check(not bat.visible and is_equal_approx(float(bat.get("current_health")), float(bat.get("max_health"))), "Sáng ra Dơi ẩn đi, máu hồi đầy")
	bat.queue_free()

	# --- Nhím đá ---
	var hog := _spawn(scene, &"rock_hog", ARENA)
	player.global_position = ARENA + Vector2(110, 0)
	player.set("current_health", float(player.get("max_health")))
	await _physics(3)
	_check(hog.get("current_state") == 2, "Người chơi trong tầm 150: Nhím đá gồng")
	_check((hog.get("attack_target_dir") as Vector2).x > 0.9, "Vạch báo hướng về phía người chơi")
	await _wait_until(func() -> bool: return bool(hog.call("is_charging")), 2.0)
	_check(bool(hog.call("is_charging")) and (hog.get("_charge_velocity") as Vector2).x > 150.0, "Hết gồng: lăn thẳng rất nhanh")
	hp_before = float(player.get("current_health"))
	await _wait_until(func() -> bool: return float(player.get("current_health")) < hp_before, 1.0)
	var after_one := float(player.get("current_health"))
	_check(after_one < hp_before, "Lăn trúng người chơi")
	await _wait_until(func() -> bool: return not bool(hog.call("is_charging")), 1.5)
	_check(float(player.get("current_health")) == after_one, "Một lần lăn chỉ trúng một lần")
	hog.queue_free()

	# --- Boss vùng mỏ: Nhím Đá Chúa ---
	var placed_boss: Node = scene.get_node_or_null("MineBossHogLord")
	_check(placed_boss != null and placed_boss.get("enemy_id") == &"hog_lord" and float(placed_boss.get("respawn_seconds")) == 1200.0, "Mỏ Vàng có boss Nhím Đá Chúa, hồi sinh sau 20 phút")
	var lord := _spawn(scene, &"hog_lord", ARENA)
	_check(lord.get("drop_item_id") == &"gold_bar" and float(lord.get("drop_item_chance")) == 1.0, "Boss chắc chắn rơi Vàng khối")
	player.set("max_health", 9999.0)
	player.set("current_health", 9999.0)
	player.global_position = ARENA + Vector2(120, 0)
	await _physics(3)
	_check(lord.get("current_state") == 2 and int(lord.call("get_charges_left")) == 3, "Boss gồng, chuẩn bị 3 lượt lăn")
	var charges_seen := 0
	var was_charging := false
	var aims: Array[Vector2] = []
	for i in 400:
		await physics_frame
		var charging := bool(lord.call("is_charging"))
		if charging and not was_charging:
			charges_seen += 1
			aims.append(lord.get("attack_target_dir"))
			# Người chơi đổi chỗ sau mỗi lần lăn để thấy boss ngắm lại.
			player.global_position = lord.global_position + (Vector2(0, 110) if charges_seen % 2 == 1 else Vector2(110, 0))
		was_charging = charging
		if lord.get("current_state") == 4: # RECOVERY: hết chuỗi
			break
	_check(charges_seen == 3, "Boss lăn liên tiếp 3 lần")
	_check(aims.size() == 3 and absf(aims[1].angle_to(aims[0])) > 0.5, "Mỗi lượt lăn ngắm lại người chơi")
	lord.set("attack_timer", 5.0)
	lord.set("_slam_timer", 0.0)
	lord.set("current_state", 1)
	player.global_position = lord.global_position + Vector2(45, 0)
	await _physics(3)
	_check(lord.get("current_state") == 5, "Người chơi sát bên: boss dậm đất")
	_finish()

func _spawn(scene: Node, variant: StringName, at: Vector2) -> CharacterBody2D:
	var mob := SLIME_SCENE.instantiate() as CharacterBody2D
	mob.set("variant", variant)
	mob.set("respawn_seconds", 0.0)
	mob.add_to_group("no_save")
	mob.position = at
	scene.add_child(mob)
	return mob

func _set_phase(world_state: Node, clock: Node, day_night: Node, phase: float) -> void:
	world_state.set_flag(day_night.CYCLE_FLAG, float(clock.get_time()) - phase * day_night.DAY_LENGTH)

func _wait_until(condition: Callable, seconds: float) -> void:
	var left := seconds
	while left > 0.0 and not condition.call():
		await physics_frame
		left -= 1.0 / 60.0

func _physics(count: int) -> void:
	for i in count:
		await physics_frame

func _frames(count: int) -> void:
	for i in count:
		await process_frame

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: ", description)
	else:
		print("FAIL: ", description)

func _finish() -> void:
	print("New monster checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)
