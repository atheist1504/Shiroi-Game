extends SceneTree

# Âm thanh (2026-12-20): tiếng tổng hợp bằng code, AudioManager phát theo sự kiện, nhạc nền theo chỗ đứng.

var _passed := 0
var _total := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	await physics_frame
	var audio := root.get_node_or_null("AudioManager")
	_check(audio != null, "Có AudioManager (autoload)")
	for id in audio.SFX_IDS + audio.MUSIC_IDS:
		_check(audio.has_sfx(id), "Nạp được âm thanh %s" % str(id))

	var bus := root.get_node("EventBus")
	_check(_plays(audio, func() -> void: bus.item_collected.emit(&"wood", 1), &"pickup"), "Nhặt đồ kêu pickup")
	_check(_plays(audio, func() -> void: bus.enemy_defeated.emit(&"slime", &""), &"enemy_die"), "Hạ quái kêu enemy_die")
	_check(_plays(audio, func() -> void: bus.building_placed.emit(&"x", &"fence", &"hope_valley_base"), &"build"), "Xây kêu build")
	_check(_plays(audio, func() -> void: bus.quest_completed.emit(&"q"), &"quest_done"), "Xong nhiệm vụ kêu quest_done")
	_check(_plays(audio, func() -> void: bus.gacha_pulled.emit(1), &"gacha"), "Gacha kêu gacha")
	_check(_plays(audio, func() -> void: root.get_node("PartyManager").level_up.emit(&"shiroi", 2), &"level_up"), "Lên cấp kêu level_up")

	# Nút bấm bất kỳ (tạo sau khi game chạy) cũng kêu.
	var button := Button.new()
	scene.add_child(button)
	_check(_plays(audio, func() -> void: button.pressed.emit(), &"ui_click"), "Bấm nút kêu ui_click")

	# Chém, bị đánh, quái trúng đòn.
	var player: Node2D = scene.get_node("Player")
	_check(_plays(audio, func() -> void: player.call("_perform_attack"), &"swing"), "Chém kêu swing")
	_check(_plays(audio, func() -> void: player.call("take_damage", 1.0), &"hurt"), "Bị đánh kêu hurt")
	var enemy: Node = null
	for node in get_nodes_in_group("enemies"):
		if node.has_method("take_damage") and not node.is_in_group("training_targets"):
			enemy = node
			break
	if enemy:
		_check(_plays(audio, func() -> void: enemy.call("take_damage", 1.0), &"hit"), "Quái trúng đòn kêu hit")

	# Cùng một tiếng phát dồn trong một khung thì bỏ bớt.
	audio.played_log.clear()
	audio.set("_last_played", {})
	for i in 5:
		audio.play_sfx(&"hit")
	_check(audio.played_log.count(&"hit") == 1, "Tiếng phát dồn dập được gộp")

	# Nhạc nền theo chỗ đứng.
	var base_manager := root.get_node("BaseManager")
	player.global_position = base_manager.CAMP_CENTER
	_check(audio.pick_music() == &"music_camp", "Trong Trại chọn nhạc Trại")
	player.global_position = base_manager.CAMP_CENTER + Vector2(2000, 0)
	_check(audio.pick_music() == &"music_explore", "Ra ngoài chọn nhạc khám phá")
	audio.set("_music_check_left", 0.0)
	await process_frame
	_check(audio.current_music == &"music_explore", "Đổi sang nhạc khám phá khi ra ngoài")
	_finish()

func _plays(audio: Node, action: Callable, id: StringName) -> bool:
	audio.played_log.clear()
	audio.set("_last_played", {})
	action.call()
	return audio.played_log.has(id)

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
