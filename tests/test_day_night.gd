extends SceneTree

# Chu kỳ ngày đêm (2026-12-20).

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
	var day_night: Node = scene.get_node_or_null("DayNight")
	_check(day_night != null, "Có nút DayNight trong main.tscn")
	var clock := root.get_node("WorldClock")
	var world_state := root.get_node("WorldState")
	var night: Node = scene.get_node("FirstNight")

	# Đêm đầu chưa xong: chu kỳ chưa chạy.
	world_state.set_flag(day_night.CYCLE_FLAG, null)
	await _frames(3)
	if not bool(night.call("is_night_done")):
		_check(not day_night.is_active() and not day_night.is_night(), "Chưa qua đêm đầu thì chưa có chu kỳ")

	# Qua đêm đầu: bắt đầu buổi sáng ngày 1.
	night.call("skip_night")
	day_night.set("_check_left", 0.0)
	await _frames(3)
	_check(day_night.is_active(), "Qua đêm đầu thì chu kỳ chạy")
	_check(day_night.get_day_number() == 1 and day_night.get_period_name() == "Sáng", "Bắt đầu Ngày 1, buổi sáng")
	_check(day_night.get("_label").visible and str(day_night.get("_label").text) == "Ngày 1 • Sáng", "Nhãn ghi Ngày 1 • Sáng")
	_check(is_instance_valid(day_night.get("_modulate")) and (day_night.get("_modulate") as CanvasModulate).color.v >= 1.0, "Ban ngày phủ nắng sáng hơn gốc")
	_check(is_equal_approx(day_night.get_enemy_damage_multiplier(), 1.0), "Ban ngày quái gây sát thương thường")

	# Sang chiều tối rồi đêm.
	_check(is_equal_approx((day_night.NIGHT_AT - day_night.DUSK_AT) * day_night.DAY_LENGTH, 15.0) and is_equal_approx((1.0 - day_night.DAWN_AT) * day_night.DAY_LENGTH, 15.0), "Chiều tối, rạng đông mỗi buổi 15 giây")
	clock.advance(day_night.DAY_LENGTH * 0.665)
	await _frames(3)
	_check(day_night.get_period_name() == "Chiều tối" and is_instance_valid(day_night.get("_modulate")), "Chiều tối: trời ngả màu")
	clock.advance(day_night.DAY_LENGTH * 0.035)
	await _frames(3)
	_check(day_night.is_night() and day_night.get_period_name() == "Đêm", "Tới đêm")
	var modulate: CanvasModulate = day_night.get("_modulate")
	_check(is_instance_valid(modulate) and modulate.color.is_equal_approx(day_night.NIGHT_COLOR), "Đêm phủ màu tối")
	_check(day_night.has_night_light(), "Đêm có quầng sáng quanh nhân vật")
	_check(is_equal_approx(day_night.get_enemy_damage_multiplier(), 1.25), "Đêm quái gây sát thương x1.25")
	var slime: Node = null
	for node in get_nodes_in_group("enemies"):
		if node.has_method("_night_damage_mult"):
			slime = node
			break
	if slime:
		_check(is_equal_approx(float(slime.call("_night_damage_mult")), 1.25), "Quái đọc hệ số đêm")

	# Rạng đông rồi sang ngày 2.
	clock.advance(day_night.DAY_LENGTH * 0.285)
	await _frames(3)
	_check(day_night.get_period_name() == "Rạng đông" and not day_night.is_night(), "Rạng đông thì hết đêm")
	clock.advance(day_night.DAY_LENGTH * 0.025)
	await _frames(3)
	_check(day_night.get_day_number() == 2 and day_night.get_period_name() == "Sáng", "Sang Ngày 2, buổi sáng")
	var morning: Color = day_night.get_sky_color()
	_check(morning.r >= 1.0 and morning.g >= 1.0 and not day_night.has_night_light(), "Sáng ra thì trời nắng (sáng hơn gốc), hết quầng sáng")

	# Lưu/tải: mốc nằm trong cờ WorldState và đồng hồ.
	var saved_world: Dictionary = world_state.to_dict()
	var saved_clock: Dictionary = clock.to_dict()
	clock.advance(day_night.DAY_LENGTH * 0.7)
	_check(day_night.is_night(), "Chạy tiếp tới đêm")
	world_state.load_from_dict(saved_world)
	clock.load_from_dict(saved_clock)
	_check(day_night.get_day_number() == 2 and not day_night.is_night(), "Tải lại về đúng Ngày 2 buổi sáng")
	# (2026-12-21) Chiều tối: nửa đầu vẫn giữ màu chiều ấm, chưa tối như đêm.
	clock.advance(day_night.DAY_LENGTH * (0.665 - day_night.get_phase()))
	await _frames(2)
	var dusk: Color = day_night.get_sky_color()
	_check(dusk.get_luminance() > 0.95 and day_night.get_period_name() == "Chiều tối", "Giữa chiều tối vẫn sáng ấm, chưa tối")
	# (2026-12-27) Trời còn sáng thì quầng sáng không cộng thêm gây chói; đêm vẫn đủ sáng quanh người.
	var glare := false
	for i in 160:
		clock.advance(day_night.DAY_LENGTH * ((0.65 + i * 0.001 if i < 80 else 0.92 + (i - 80) * 0.001) - day_night.get_phase()))
		await process_frame
		await process_frame
		var light := day_night.get("_light") as PointLight2D
		var lit: float = day_night.get_sky_color().get_luminance() + (light.energy * 0.7 if is_instance_valid(light) and not light.is_queued_for_deletion() else 0.0)
		glare = glare or lit > 1.15 or lit < 0.7
	_check(not glare, "Từ chiều tối tới sáng: chỗ nhân vật không chói, không tối quá")
	_check((scene.get_node("Player").get("sprite_2d") as Sprite2D).light_mask == 2, "Đèn của nấm, bóng người không hắt lên nhân vật")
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
