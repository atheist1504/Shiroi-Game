extends SceneTree

# (2026-12-21) Rà soát bằng mắt: đi một vòng lưới khắp bản đồ (ngày và đêm) rồi mở từng bảng giao diện,
# chụp ảnh vào thư mục truyền sau "--" (mặc định user://audit). Không lưu game.
# Chạy: Godot --path . --script tools/audit_tour.gd -- <thư mục>
var _out := "user://audit"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	call_deferred("_run")

func _shot(file_name: String) -> void:
	await process_frame
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(_out.path_join(file_name))

func _wait(n: int) -> void:
	for i in n:
		await process_frame

func _key(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = true
	Input.parse_input_event(ev)
	await _wait(2)
	var up := ev.duplicate() as InputEventKey
	up.pressed = false
	Input.parse_input_event(up)
	await _wait(8)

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
	var raid := scene.get_node_or_null("BaseRaid")
	if raid:
		raid.process_mode = Node.PROCESS_MODE_DISABLED
	await _wait(30)
	var narrative := scene.get_node("NarrativeUI")
	if narrative.visible:
		narrative.call("finish")
	var player: CharacterBody2D = scene.get_node("Player")
	player.set("max_health", 99999.0)
	player.set("current_health", 99999.0)
	var nav := scene.get_node("NPCManager")
	for i in 600:
		await process_frame
		if bool(nav.call("has_world_navigation")):
			break
	var bounds := Rect2()
	for layer in scene.find_children("*", "TileMapLayer", true, false):
		var tl := layer as TileMapLayer
		var used := tl.get_used_rect()
		if used.size == Vector2i.ZERO:
			continue
		var r := Rect2(tl.to_global(tl.map_to_local(used.position)), Vector2(used.size) * Vector2(tl.tile_set.tile_size))
		bounds = r if bounds.size == Vector2.ZERO else bounds.merge(r)
	print("BOUNDS ", bounds)
	var world_state := root.get_node("WorldState")
	var clock := root.get_node("WorldClock")
	var day_night: Node = scene.get_node("DayNight")
	var cols := 5
	var rows := 4
	for phase in [0.1, 0.8]:
		world_state.set_flag(day_night.CYCLE_FLAG, float(clock.get_time()) - phase * day_night.DAY_LENGTH)
		for y in rows:
			for x in cols:
				var p := bounds.position + bounds.size * Vector2((x + 0.5) / cols, (y + 0.5) / rows)
				var spot: Vector2 = nav.call("find_walkable_near", p)
				var t := 0.0
				while not spot.is_finite() and t < 1.0:
					t += 0.1
					spot = nav.call("find_walkable_near", p.lerp(bounds.get_center(), t))
				if not spot.is_finite():
					continue
				player.global_position = spot
				player.velocity = Vector2.ZERO
				await _wait(25)
				await _shot("%s_%d_%d.png" % ["ngay" if phase < 0.5 else "dem", x, y])
	# Bảng giao diện ở Trại, ban ngày.
	world_state.set_flag(day_night.CYCLE_FLAG, float(clock.get_time()) - 0.1 * day_night.DAY_LENGTH)
	player.global_position = root.get_node("BaseManager").CAMP_CENTER + Vector2(0, 60)
	await _wait(20)
	for pair in [[KEY_B, "tui"], [KEY_J, "nhiem_vu"], [KEY_C, "nhan_vat"], [KEY_P, "to_doi"], [KEY_H, "trieu_hoi"], [KEY_M, "ban_do"], [KEY_ESCAPE, "tam_dung"], [KEY_G, "xay"]]:
		await _key(pair[0])
		await _shot("ui_%s.png" % pair[1])
		await _key(pair[0] if pair[0] != KEY_G else KEY_ESCAPE)
		if paused:
			await _key(KEY_ESCAPE)
		paused = false
	print("AUDIT DONE")
	quit(0)
