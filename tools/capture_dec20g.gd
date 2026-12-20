extends SceneTree

# Chụp ảnh kiểm tra bằng mắt (2026-12-20, vòng 4): bản đồ M có dấu 2 câu đố
# (trụ đá đã thấy, đẩy đá đã giải) và dòng đếm. Chạy có cửa sổ:
#   Godot --path . --script tools/capture_dec20g.gd
func _initialize() -> void:
	call_deferred("_run")

func _shot(name: String) -> void:
	await process_frame
	await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://docs/screenshots/" + name))

func _wait(n: int) -> void:
	for i in n:
		await process_frame

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await _wait(10)
	var title := scene.get_node_or_null("TitleMenu")
	if title and title.visible:
		title.call("_close", &"new")
	paused = false
	scene.get_node("FirstNight").call("skip_night")
	var player: Node2D = scene.get_node("Player")
	var raid := scene.get_node_or_null("BaseRaid")
	if raid:
		raid.process_mode = Node.PROCESS_MODE_DISABLED
	await _wait(30)
	var pillars: Node2D = scene.get_node("SwitchPuzzle")
	var rocks: Node2D = scene.get_node("RockPuzzle")
	player.global_position = pillars.global_position + Vector2(0, 50)
	await _wait(10)
	rocks.push(Vector2i(1, 0))
	rocks.push(Vector2i(1, 0))
	rocks.push(Vector2i(0, -1))
	await _wait(10)
	scene.get_node("Minimap").set_world_map_open(true)
	await _wait(10)
	await _shot("ban_do_cau_do.png")
	quit(0)
