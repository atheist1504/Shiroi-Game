extends SceneTree

# (2026-12-21) Thanh máu boss/tinh anh (scripts/boss_bar.gd): hiện khi giao chiến gần, tên đúng, máu tụt theo, xa/chết thì ẩn.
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
		(node as Node2D).global_position = Vector2(-3000, -3000)
	var bar: CanvasLayer = scene.get_node_or_null("BossBar")
	_check(bar != null, "Có nút BossBar trong main.tscn")
	player.global_position = Vector2(944, 640)

	var lord := _spawn(scene, &"hog_lord", Vector2(1044, 640))
	_check(lord.is_in_group("boss_bar") and lord.is_in_group("boss") and str(lord.get("display_title")) == "Nhím Đá Chúa", "Nhím Đá Chúa thuộc nhóm boss, có tên hiện")
	var normal := _spawn(scene, &"rock_hog", Vector2(964, 640))
	_check(not normal.is_in_group("boss_bar"), "Quái thường không có thanh máu lớn")
	lord.process_mode = Node.PROCESS_MODE_DISABLED
	normal.process_mode = Node.PROCESS_MODE_DISABLED
	await create_timer(0.5).timeout
	_check(bar.get("target") == null, "Boss chưa giao chiến thì chưa hiện thanh")
	lord.call("take_damage", 90.0)
	await create_timer(0.6).timeout
	_check(bar.get("target") == lord and bar.call("is_showing"), "Boss mất máu ở gần: hiện thanh")
	_check(str((bar.get("_name_label") as Label).text) == "Nhím Đá Chúa", "Thanh ghi tên boss")
	_check(is_equal_approx(bar.call("_ratio"), 810.0 / 900.0), "Thanh theo đúng phần máu còn lại")
	_check(float(bar.get("_trail_ratio")) > float(bar.call("_ratio")) - 0.001, "Phần máu vừa mất còn hiện rồi tụt dần")
	player.global_position = Vector2(944 + 400, 640)
	await create_timer(0.5).timeout
	_check(bar.get("target") == null, "Ra xa thì thanh ẩn")
	player.global_position = Vector2(944, 640)
	await create_timer(0.4).timeout
	lord.call("take_damage", 99999.0)
	await create_timer(0.4).timeout
	_check(bar.get("target") == null, "Boss chết thì thanh ẩn")

	var elite := _spawn(scene, &"moss_elite", Vector2(1000, 640))
	elite.process_mode = Node.PROCESS_MODE_DISABLED
	elite.call("take_damage", 10.0)
	await create_timer(0.4).timeout
	_check(bar.get("target") == elite and str((bar.get("_name_label") as Label).text) == "Slime Rêu Tinh Anh", "Tinh anh cũng có thanh máu")
	_finish()

func _spawn(scene: Node, variant: StringName, at: Vector2) -> CharacterBody2D:
	var mob := SLIME_SCENE.instantiate() as CharacterBody2D
	mob.set("variant", variant)
	mob.set("respawn_seconds", 0.0)
	mob.add_to_group("no_save")
	mob.position = at
	scene.add_child(mob)
	return mob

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
	print("Boss bar checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)
