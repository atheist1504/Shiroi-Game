extends SceneTree

# (2026-12-21) Cảnh báo sắp gục (scripts/low_health_warning.gd).
var _passed := 0
var _total := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	scene.get_node("FirstNight").call("skip_night")
	scene.get_node("BaseRaid").process_mode = Node.PROCESS_MODE_DISABLED
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
	var player: Node = scene.get_node("Player")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	var warn: Node = scene.get_node_or_null("LowHealthWarning")
	_check(warn != null, "Có nút LowHealthWarning")
	await create_timer(0.3).timeout
	_check(float(warn.get("strength")) < 0.01, "Đầy máu: không cảnh báo")
	player.set("current_health", float(player.get("max_health")) * 0.1)
	await create_timer(0.8).timeout
	_check(float(warn.get("strength")) > 0.5, "Máu 10%: cảnh báo hiện")
	player.set("current_health", float(player.get("max_health")) * 0.6)
	await create_timer(0.8).timeout
	_check(float(warn.get("strength")) < 0.01, "Hồi máu: cảnh báo tắt")
	print("Low health warning checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: ", description)
	else:
		print("FAIL: ", description)
