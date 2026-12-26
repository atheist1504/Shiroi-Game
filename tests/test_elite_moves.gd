extends SceneTree

# (2026-12-21) Đòn thứ hai của hai tinh anh (docs/QUAI_BOSS.md):
# Slime rêu tinh anh gồng rồi phun vòng 8 bào tử; Slime đá tinh anh dậm xong văng 6 mảnh đá.
var _passed := 0
var _total := 0
const SLIME_SCENE := preload("res://slime.tscn")
const ARENA := Vector2(944, 640)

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
	var player: CharacterBody2D = scene.get_node("Player")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	await _frames(5)
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
		(node as Node2D).global_position = Vector2(-2000, -2000)
	player.set("max_health", 9999.0)
	player.set("current_health", 9999.0)

	# --- Slime rêu tinh anh: vòng bào tử ---
	player.global_position = ARENA + Vector2(-600, 0) # đứng xa để quái chưa đánh trước khi vào bài thử
	var moss := _spawn(scene, &"moss_elite", ARENA)
	await _physics(2)
	moss.set("_ring_timer", 0.0)
	player.global_position = ARENA + Vector2(110, 0)
	await _physics(3)
	_check(bool(moss.call("is_ring_windup")) and moss.get("current_state") == 2, "Người chơi ở tầm trung: rêu tinh anh gồng phun vòng")
	await _wait_until(func() -> bool: return not bool(moss.call("is_ring_windup")), 2.0)
	var spores := _shots(scene, "spore")
	_check(spores.size() == 8, "Phun ra 8 viên bào tử")
	var log: Array = root.get_node("AudioManager").get("played_log")
	_check(log.has(&"windup") and log.has(&"spit"), "Có tiếng gồng và tiếng phun")
	var dirs_ok := true
	for i in spores.size():
		for j in range(i + 1, spores.size()):
			var a: Vector2 = spores[i].get("direction")
			var b: Vector2 = spores[j].get("direction")
			if absf(a.angle_to(b)) < 0.5:
				dirs_ok = false
	_check(dirs_ok, "Các viên toả đều ra mọi phía")
	_check(moss.get("current_state") == 4, "Phun xong thì khựng lại")
	_check(float(moss.get("_ring_timer")) > 8.0, "Đòn vòng có thời gian hồi")
	for shot in spores:
		shot.queue_free()
	moss.set("_ring_timer", 0.0)
	moss.set("current_state", 1)
	await _physics(2)
	if not bool(moss.call("is_ring_windup")):
		await _wait_until(func() -> bool: return bool(moss.call("is_ring_windup")), 2.0)
	moss.call("take_damage", 9999.0) if moss.has_method("take_damage") else moss.call("_die")
	await _physics(2)
	_check(not bool(moss.call("is_ring_windup")) and _shots(scene, "spore").is_empty(), "Chết khi đang gồng thì không phun")
	moss.queue_free()

	# --- Slime đá tinh anh: mảnh đá sau khi dậm ---
	var rock := _spawn(scene, &"rock_elite", ARENA)
	await _physics(2)
	rock.set("_slam_timer", 0.0)
	player.global_position = ARENA + Vector2(40, 0)
	await _wait_until(func() -> bool: return not _shots(scene, "shard").is_empty(), 3.0)
	var shards := _shots(scene, "shard")
	_check(shards.size() == 6, "Dậm đất xong văng 6 mảnh đá")
	_check((root.get_node("AudioManager").get("played_log") as Array).has(&"slam"), "Có tiếng dậm đất")
	_check(shards.size() > 0 and float(shards[0].get("slow_seconds")) == 0.0, "Mảnh đá không làm chậm")
	var before := float(player.get("current_health"))
	player.global_position = rock.global_position + (shards[0].get("direction") as Vector2) * 40.0 if shards.size() > 0 else player.global_position
	await _physics(30)
	_check(float(player.get("current_health")) < before, "Mảnh đá trúng thì mất máu")
	rock.queue_free()
	_finish()

func _shots(scene: Node, kind: String) -> Array[Node]:
	var out: Array[Node] = []
	for child in scene.get_children():
		if child.get_script() == preload("res://scripts/spore_projectile.gd") and str(child.get("kind")) == kind and not child.is_queued_for_deletion():
			out.append(child)
	return out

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
	print("Elite move checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)
