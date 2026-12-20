extends SceneTree

# Chụp ảnh kiểm tra bằng mắt (2026-12-20, vòng 4): câu đố đẩy đá (chưa giải, có chữ hướng dẫn;
# đẩy 1 ô; đã giải, rương mở). Chạy có cửa sổ:
#   Godot --path . --script tools/capture_dec20f.gd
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
	var puzzle: Node2D = scene.get_node("RockPuzzle")
	player.global_position = puzzle.global_position + Vector2(56, 100)
	await _wait(30)
	await _shot("cau_do_day_da.png")
	player.global_position = puzzle.get_rock_position() + Vector2(-15, 0)
	puzzle.push(Vector2i(1, 0))
	await _wait(20)
	await _shot("cau_do_day_da_bam.png")
	puzzle.push(Vector2i(1, 0))
	player.global_position = puzzle.get_rock_position() + Vector2(0, 16)
	puzzle.push(Vector2i(0, -1))
	await _wait(20)
	await _shot("cau_do_day_da_giai.png")
	quit(0)
