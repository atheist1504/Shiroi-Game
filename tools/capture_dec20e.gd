extends SceneTree

# Chụp ảnh kiểm tra bằng mắt (2026-12-20, vòng 4): câu đố trụ đá (chưa giải, có chữ hướng dẫn;
# đã giải, rương mở). Chạy có cửa sổ:
#   Godot --path . --script tools/capture_dec20e.gd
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
	var puzzle: Node2D = scene.get_node("SwitchPuzzle")
	player.global_position = puzzle.global_position + Vector2(0, 40)
	await _wait(30)
	await _shot("cau_do_tru_da.png")
	player.global_position = puzzle.get_pillar_position(0) + Vector2(0, 6)
	puzzle.press_pillar(0)
	await _wait(20)
	await _shot("cau_do_tru_da_bam.png")
	puzzle.press_pillar(2)
	await _wait(20)
	await _shot("cau_do_tru_da_giai.png")
	quit(0)
