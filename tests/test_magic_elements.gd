extends SceneTree

# (2026-12-19) Cầu phép nổ gây hiệu ứng theo nguyên tố người bắn.
var _passed := 0
var _total := 0
var _scene: Node

func _initialize() -> void:
	call_deferred("_run")

func _slime(at: Vector2) -> Node2D:
	var slime := (load("res://slime.tscn") as PackedScene).instantiate() as Node2D
	slime.set("max_health", 1000.0)
	_scene.add_child(slime)
	slime.global_position = at
	slime.process_mode = Node.PROCESS_MODE_DISABLED
	return slime

func _blast(element: StringName, at: Vector2, target: Node2D) -> void:
	var shot: Node2D = preload("res://scripts/weapon_projectile.gd").new()
	shot.set("damage", 10.0)
	shot.set("explode_radius", 24.0)
	shot.set("element", element)
	shot.set("direction", Vector2.RIGHT)
	_scene.add_child(shot)
	shot.global_position = at
	shot.call("_hit", target)

func _run() -> void:
	_scene = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(_scene)
	current_scene = _scene
	await process_frame
	await physics_frame
	_scene.get_node("Player").process_mode = Node.PROCESS_MODE_DISABLED
	for enemy in get_nodes_in_group("enemies"):
		enemy.process_mode = Node.PROCESS_MODE_DISABLED
		(enemy as Node2D).global_position = Vector2(-9000, -9000)
	var spot := Vector2(400, 400)

	var a := _slime(spot)
	_blast(&"water", spot, a)
	var status: Node = a.get_node("StatusEffectComponent")
	_check(bool(status.get("is_slowed")) and is_equal_approx(float(status.get("slow_percent")), 0.35), "Nước: làm chậm 35%")
	_check(is_equal_approx(float(a.get("current_health")), 990.0), "Nước: sát thương thường")
	a.queue_free()

	var b := _slime(spot + Vector2(200, 0))
	_blast(&"earth", spot + Vector2(200, 0), b)
	_check(bool(b.get_node("StatusEffectComponent").get("is_hard_cc")), "Đất: choáng")
	b.queue_free()

	var c := _slime(spot + Vector2(400, 0))
	_blast(&"wind", spot + Vector2(390, 0), c)
	var pull: Vector2 = c.get_node("StatusEffectComponent").get("pull_velocity")
	_check(pull.x > 100.0, "Gió: hất văng ra khỏi tâm nổ")
	c.queue_free()

	var d := _slime(spot + Vector2(600, 0))
	_blast(&"fire", spot + Vector2(600, 0), d)
	_check(is_equal_approx(float(d.get("current_health")), 987.0), "Lửa: thêm 30% sát thương (13)")
	d.queue_free()

	var e := _slime(spot + Vector2(800, 0))
	_blast(&"", spot + Vector2(800, 0), e)
	var e_status: Node = e.get_node("StatusEffectComponent")
	_check(is_equal_approx(float(e.get("current_health")), 990.0) and not bool(e_status.get("is_slowed")) and not bool(e_status.get("is_hard_cc")), "Không nguyên tố: chỉ sát thương")
	e.queue_free()

	var f := _slime(spot + Vector2(1000, 0))
	_blast(&"ice", spot + Vector2(1000, 0), f)
	_check(is_equal_approx(float(f.get_node("StatusEffectComponent").get("slow_percent")), 0.5), "Băng: làm chậm 50%")
	f.queue_free()
	var g := _slime(spot + Vector2(1200, 0))
	_blast(&"light", spot + Vector2(1200, 0), g)
	_check(is_equal_approx(float(g.get("current_health")), 988.5) and is_equal_approx(float(g.get_node("StatusEffectComponent").get("slow_percent")), 0.15), "Ánh sáng: thêm 15% sát thương, chậm 15%")
	g.queue_free()

	# Người chơi cầm gậy phép bắn cầu mang nguyên tố của mình.
	var player: Node2D = _scene.get_node("Player")
	player.set("weapon_type", &"magic")
	player.set("element", &"water")
	player.call("_shoot_projectile", Vector2.RIGHT, 5.0, {"speed": 100.0, "range": 100.0, "radius": 24.0})
	var shot_element: StringName = &""
	for child in _scene.get_children():
		if child.get_script() == preload("res://scripts/weapon_projectile.gd"):
			shot_element = child.get("element")
	_check(shot_element == &"water", "Cầu phép của người chơi mang nguyên tố người bắn")
	_finish()

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: ", description)
	else:
		print("FAIL: ", description)

func _finish() -> void:
	print("Magic element checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)
