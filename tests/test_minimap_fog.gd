extends SceneTree

# (2026-12-19) Bản đồ nhỏ che chỗ chưa đi, cùng lưới với bản đồ M.
var _passed := 0
var _total := 0

func _initialize() -> void:
	call_deferred("_run")

func _alpha_at(minimap: Node, fog: TextureRect, world_position: Vector2) -> float:
	var chunk: Vector2i = minimap.call("_chunk_of", world_position)
	return (fog.texture as Texture2D).get_image().get_pixel(chunk.x, chunk.y).a

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	await physics_frame
	var minimap: Node = scene.get_node("Minimap")
	var world_state := root.get_node("WorldState")
	var player: Node2D = scene.get_node("Player")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	world_state.set_flag(minimap.REVEAL_FLAG, [])
	player.global_position = Vector2(944, 640)
	minimap.call("_process", 0.0)
	var fog: TextureRect = minimap.get("_minimap_fog")
	_check(fog != null and fog.texture != null and fog.material is ShaderMaterial, "Bản đồ nhỏ có lớp che, cắt tròn như ảnh bản đồ")
	minimap.reveal_around(player.global_position)
	minimap.call("_process", 0.0)
	_check(is_equal_approx(_alpha_at(minimap, fog, player.global_position), 0.0), "Chỗ đang đứng không bị che")
	var far := Vector2(2300, 1200)
	_check(_alpha_at(minimap, fog, far) > 0.5, "Chỗ chưa đi bị che")
	minimap.reveal_around(far)
	minimap.call("_process", 0.0)
	_check(is_equal_approx(_alpha_at(minimap, fog, far), 0.0), "Đi tới thì lớp che cập nhật")
	_check(fog.position.distance_to(minimap.world_to_minimap(Vector2(scene.get_node("Environment/Terrain").PLAY_FRAME_ORIGIN * 16))) < 0.5, "Lớp che trượt theo người chơi cùng ảnh bản đồ")
	world_state.set_flag(minimap.REVEAL_FLAG, [])
	minimap.call("_process", 0.0)
	_check(_alpha_at(minimap, fog, far) > 0.5, "Nạp save có ít chỗ đã đi thì che lại")
	_finish()

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: ", description)
	else:
		print("FAIL: ", description)

func _finish() -> void:
	print("Minimap fog checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)
