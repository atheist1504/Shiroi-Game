extends SceneTree

# Đo hiệu năng cho báo cáo (2026-12-25), khoảng một phút. Tắt đồng bộ dọc, bỏ giới hạn khung hình.
# Mỗi cảnh đo 2 lần, mỗi lần 5 giây. Không lưu game.
#   Godot --path . --script tools/measure_performance.gd
const SECONDS := 5.0
const RUNS := 2
const SLIME := preload("res://slime.tscn")

func _initialize() -> void:
	call_deferred("_run")

func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout

func _run() -> void:
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var start := Time.get_ticks_usec()
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	print("KET_QUA tai_canh_ms=%.0f" % ((Time.get_ticks_usec() - start) / 1000.0))
	print("KET_QUA may=%s | %s | debug=%s | cua_so=%s" % [OS.get_processor_name(), RenderingServer.get_video_adapter_name(), OS.is_debug_build(), root.size])
	var title := scene.get_node("TitleMenu")
	if title.visible:
		title.call("_close", &"new")
	paused = false
	scene.get_node("FirstNight").call("skip_night")
	var raid := scene.get_node("BaseRaid")
	raid.process_mode = Node.PROCESS_MODE_DISABLED
	await _wait(0.5)
	if scene.get_node("NarrativeUI").visible:
		scene.get_node("NarrativeUI").call("finish")
	var player: Node2D = scene.get_node("Player")
	var base := root.get_node("BaseManager")
	var center: Vector2 = base.CAMP_CENTER
	root.get_node("WorldState").set_flag(&"base_unlocked_hope_valley_base", true)
	player.global_position = center
	await _wait(2.0)
	await _measure("trai_trong")

	var types: Array = [&"storage", &"watchtower", &"lumber_camp", &"stone_quarry", &"house", &"herb_garden"]
	for i in 24:
		var building := base.BUILDING_SCENE.instantiate() as BaseBuilding
		var offset := Vector2(-150 + (i % 6) * 60, -110 + floori(i / 6.0) * 65)
		building.configure(base.get_definition(types[i % types.size()]), StringName("perf_%d" % i), base.BASE_ID, Vector2i(((center + offset) / 16.0).floor()), false)
		building.hired = 1
		scene.add_child(building)
	await _wait(2.0)
	await _measure("trai_24_cong_trinh")

	var navigation := scene.get_node("NPCManager")
	var area := Rect2(center, Vector2(32, 32))
	print("KET_QUA luoi_ca_ban_do_ms=%s" % _time_calls(func() -> void: navigation.refresh_navigation(), 10))
	print("KET_QUA luoi_cuc_bo_ms=%s" % _time_calls(func() -> void: navigation.refresh_navigation_area(area), 100))

	# 20 quái đột kích đuổi vào Trại.
	for i in 20:
		var mob := SLIME.instantiate() as CharacterBody2D
		scene.add_child(mob)
		mob.global_position = center + Vector2.RIGHT.rotated(TAU * i / 20.0) * 230.0
		mob.call("enable_raid_mode")
	player.set("max_health", 1000000.0)
	player.set("current_health", 1000000.0)
	await _wait(1.0)
	await _measure("dot_kich_20_quai")
	quit(0)

func _time_calls(call: Callable, count: int) -> String:
	var times: Array[float] = []
	for i in count:
		var t := Time.get_ticks_usec()
		call.call()
		times.append((Time.get_ticks_usec() - t) / 1000.0)
	times.sort()
	return "trung_vi %.2f, nho %.2f, lon %.2f, n=%d" % [times[count / 2], times[0], times[-1], count]

func _measure(label: String) -> void:
	for run in RUNS:
		var frames: Array[float] = []
		var last := Time.get_ticks_usec()
		var begin := last
		while last - begin < SECONDS * 1000000.0:
			await process_frame
			var now := Time.get_ticks_usec()
			frames.append((now - last) / 1000.0)
			last = now
		var mean_fps := frames.size() * 1000000.0 / (last - begin)
		frames.sort()
		var p99: float = frames[int(frames.size() * 0.99)]
		print("KET_QUA %s lan=%d fps_tb=%.0f khung_p99_ms=%.2f khung_lon_nhat_ms=%.2f ram_tinh_mb=%.0f vram_mb=%.0f quai=%d" % [label, run + 1, mean_fps, p99, frames[-1],
			OS.get_static_memory_usage() / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, get_nodes_in_group("enemies").size()])
