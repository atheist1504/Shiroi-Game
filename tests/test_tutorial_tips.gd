extends SceneTree

# Gợi ý hướng dẫn lần đầu (2026-12-20).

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
	var tips: Node = scene.get_node_or_null("TutorialTips")
	_check(tips != null, "Có nút TutorialTips trong main.tscn")
	var world_state := root.get_node("WorldState")
	var base_manager := root.get_node("BaseManager")
	var night: Node = scene.get_node("FirstNight")
	night.call("skip_night")
	world_state.set_flag(tips.SEEN_FLAG, [])
	tips.set("_queue", [] as Array[String])
	tips.set("_showing", "")

	# Mở Trại: hiện gợi ý Trại.
	base_manager.unlock_base_for_debug()
	tips.set("_check_left", 0.0)
	await _frames(3)
	_check(tips.is_seen("camp"), "Mở Trại thì có gợi ý Trại")
	_check(tips.get("_panel").visible and str(tips.get("_text").text).begins_with("Trại đã mở"), "Khung gợi ý hiện chữ")

	# Vào chế độ xây: xếp hàng sau gợi ý đang hiện.
	base_manager.build_mode_changed.emit(true)
	_check(tips.is_seen("build_mode") and tips.get("_queue").has("build_mode"), "Vào chế độ xây thì gợi ý xây xếp hàng")
	var next_tip: String = tips.get("_queue")[0]
	tips.set("_show_left", 0.0)
	await _frames(2)
	_check(tips.get_showing() == next_tip and next_tip != "camp", "Hết giờ thì hiện gợi ý đầu hàng")

	# Không hiện lại gợi ý đã xem, kể cả sau khi tải.
	_check(not tips.request_tip("camp"), "Gợi ý đã xem không hiện lại")
	var saved: Dictionary = world_state.to_dict()
	world_state.set_flag(tips.SEEN_FLAG, [])
	world_state.load_from_dict(saved)
	_check(tips.is_seen("camp") and tips.is_seen("build_mode"), "Tải save vẫn nhớ gợi ý đã xem")
	_check(not tips.request_tip("khong_co"), "Mã lạ thì bỏ qua")

	# Lên cấp và đủ Tinh Vẫn.
	root.get_node("PartyManager").level_up.emit(&"shiroi", 2)
	_check(tips.is_seen("level_up"), "Lên cấp có gợi ý bảng Nhân vật")
	root.get_node("WalletManager").add_tinh_van(20)
	tips.set("_check_left", 0.0)
	await _frames(2)
	_check(tips.is_seen("gacha"), "Đủ Tinh Vẫn có gợi ý Triệu hồi")
	_check(not tips.get("_panel").get_global_rect().size.x > 640.0, "Khung gợi ý vừa màn hình")
	# (2026-12-21) Gợi ý cho Lưu Ảnh, Sổ Sự Thật, bị làm chậm.
	world_state.set_flag(&"skill_luu_anh", true)
	var statuses: Dictionary = root.get_node("QuestManager").get("_quest_status")
	statuses[&"sys_00_first_night"] = 4
	var player := current_scene.get_node("Player")
	player.set("slow_left", 2.0)
	tips.set("_check_left", 0.0)
	await _frames(2)
	_check(tips.is_seen("luu_anh") and tips.is_seen("truth_book") and tips.is_seen("slowed"), "Có gợi ý Lưu Ảnh, Sổ Sự Thật, bị làm chậm")
	_finish()

func _frames(count: int) -> void:
	for _i in count:
		await process_frame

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
