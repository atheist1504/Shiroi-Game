extends SceneTree

# (2026-12-21) Số sát thương bay lên (scripts/damage_number.gd): quái trúng đòn, người chơi mất máu, hồi máu.
var _passed := 0
var _total := 0
const SLIME_SCENE := preload("res://slime.tscn")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	scene.get_node("FirstNight").call("skip_night")
	scene.get_node("BaseRaid").process_mode = Node.PROCESS_MODE_DISABLED
	var player: CharacterBody2D = scene.get_node("Player")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	await _frames(5)
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED

	var mob := SLIME_SCENE.instantiate() as CharacterBody2D
	mob.add_to_group("no_save")
	mob.set("respawn_seconds", 0.0)
	mob.position = Vector2(944, 640)
	scene.add_child(mob)
	await _frames(2)
	mob.process_mode = Node.PROCESS_MODE_DISABLED
	mob.call("take_damage", 12.4)
	var last := _numbers(scene)
	_check(last.size() == 1 and last[0].text == "12" and last[0].kind == "enemy", "Quái trúng 12 thì hiện số 12 màu trắng")
	mob.call("take_damage", 80.0)
	last = _numbers(scene)
	var hp_before_big := float(mob.get("max_health")) - 12.4
	_check(last.size() == 2 and last[1].text == str(roundi(minf(80.0, hp_before_big))) and last[1].kind == ("big" if minf(80.0, hp_before_big) >= 50.0 else "enemy"), "Đòn lớn hiện số vàng, không vượt máu còn lại")
	_check(last[1].z_index >= 50 and last[1].get_parent() == scene, "Số gắn vào cảnh, vẽ trên quái")
	# (2026-12-21) Quái chết thì có chùm giọt văng (death_burst.gd), tự biến mất.
	mob.call("take_damage", 99999.0)
	var bursts := scene.get_children().filter(func(n): return n is DeathBurst)
	_check(bursts.size() == 1 and (bursts[0] as DeathBurst).get("_drops").size() >= 10, "Quái chết có chùm giọt văng")

	player.set("is_dodging", false)
	player.set("current_health", 50.0)
	player.call("take_damage", 7.0)
	last = _numbers(scene)
	_check(last.back().kind == "player" and last.back().text == "6", "Người chơi mất máu: số đỏ (7 trừ phòng ngự 10%)")
	player.call("heal", 30.0)
	last = _numbers(scene)
	var max_hp := float(player.get("max_health"))
	_check(last.back().kind == "heal" and last.back().text == "+%d" % roundi(minf(30.0, max_hp - 43.0)), "Hồi máu: số xanh có dấu +")
	var count := last.size()
	player.set("is_dodging", true)
	player.call("take_damage", 9.0)
	_check(_numbers(scene).size() == count, "Đang lướt né thì không hiện số")
	player.set("is_dodging", false)
	await create_timer(1.0).timeout
	await _frames(2)
	_check(_numbers(scene).is_empty(), "Số tự biến mất sau chưa tới 1 giây")
	_check(scene.get_children().filter(func(n): return n is DeathBurst).is_empty(), "Chùm giọt văng tự biến mất")
	_finish()

func _numbers(scene: Node) -> Array:
	var out: Array = []
	for child in scene.get_children():
		if child is DamageNumber and not child.is_queued_for_deletion():
			out.append(child)
	return out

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
	print("Damage number checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)
