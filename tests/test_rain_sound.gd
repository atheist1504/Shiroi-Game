extends SceneTree

# Tiếng mưa (2026-12-20, docs/AM_THANH.md, giả định của Claude): tools/make_sfx.gd sinh rain.wav; AudioManager
# lặp tiếng mưa khi bão (weather.gd is_storm), mờ dần vào tới -12 dB, tạnh thì mờ dần rồi dừng.

var _passed := 0
var _total := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	await process_frame
	await physics_frame
	var audio := root.get_node("AudioManager")
	var world_state := root.get_node("WorldState")
	var clock := root.get_node("WorldClock")
	var day_night: Node = scene.get_node("DayNight")
	var weather: Node = scene.get_node("Weather")
	_check(audio.has_sfx(&"rain"), "Nạp được tiếng mưa")
	var stream := load("res://assets/audio/rain.wav") as AudioStreamWAV
	_check(stream != null and stream.get_length() > 1.5, "rain.wav dài hơn 1,5 giây (%.2f)" % (stream.get_length() if stream else 0.0))
	var rain_player: AudioStreamPlayer = audio.get("_rain_player")
	_check(rain_player != null and (rain_player.stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD, "Tiếng mưa phát lặp")

	scene.get_node("FirstNight").call("skip_night") # qua đêm đầu thì chu kỳ ngày đêm mới chạy
	day_night.set("_check_left", 0.0)
	for i in 3:
		await process_frame
	# Tìm một ngày có bão rồi đặt giờ vào giữa cơn bão / ngoài cơn bão.
	var day := 1
	while not weather.happens_on(day) and day < 200:
		day += 1
	_check(weather.happens_on(day), "Tìm được ngày có bão (ngày %d)" % day)
	var length: float = day_night.DAY_LENGTH
	var storm_phase: float = weather.START_PHASE + 0.5 * weather.STORM_LENGTH / length
	world_state.set_flag(day_night.CYCLE_FLAG, float(clock.get_time()) - (day - 1 + storm_phase) * length)
	_check(weather.is_storm(), "Đang bão")
	audio.set("_music_check_left", 0.0)
	audio.call("_process", 0.016)
	_check(bool(audio.get("rain_on")) and rain_player.playing, "Bão: tiếng mưa bắt đầu phát")
	await create_timer(2.3).timeout
	_check(rain_player.volume_db > -20.0, "Mờ dần lên gần -12 dB (%.1f dB)" % rain_player.volume_db)

	world_state.set_flag(day_night.CYCLE_FLAG, float(clock.get_time()) - (day - 1 + 0.1) * length)
	_check(not weather.is_storm(), "Hết bão (buổi sáng sớm)")
	audio.set("_music_check_left", 0.0)
	audio.call("_process", 0.016)
	_check(not bool(audio.get("rain_on")), "Tạnh: tắt tiếng mưa")
	await create_timer(2.3).timeout
	_check(not rain_player.playing, "Mờ dần rồi dừng hẳn")
	_finish()

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: " + description)
	else:
		printerr("FAIL: " + description)

func _finish() -> void:
	print("%d/%d PASS" % [_passed, _total])
	quit(0 if _passed == _total else 1)
