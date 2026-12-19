extends SceneTree

# Đột kích tăng theo quy mô căn cứ (tổng cấp công trình) và báo trước 30 giây.
var _passed := 0
var _total := 0

func _initialize() -> void:
	call_deferred("_run")

func _make_building(level: int) -> Node2D:
	var gs := GDScript.new()
	gs.source_code = "extends Node2D\nvar level := 1\nfunc repair_full():\n\tpass\nfunc take_damage(_a):\n\tpass\n"
	gs.reload()
	var node := Node2D.new()
	node.set_script(gs)
	node.set("level", level)
	node.add_to_group("placed_buildings")
	node.global_position = Vector2(700, 500)
	return node

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	await physics_frame
	var raid: Node = scene.get_node("BaseRaid")
	var flags := root.get_node("WorldState")
	var clock := root.get_node("WorldClock")
	var notifications := root.get_node("NotificationManager")
	scene.get_node("Player").process_mode = Node.PROCESS_MODE_DISABLED
	raid.set_process(false)
	for node in get_nodes_in_group("placed_buildings"):
		node.remove_from_group("placed_buildings")

	var holder := Node2D.new()
	scene.add_child(holder)
	holder.add_child(_make_building(1))
	_check(raid.get_base_score() == 1, "Một công trình cấp 1 tính 1 điểm")
	_check(raid.get_raider_count_for_wave(1) == 2 and raid.get_raider_count_for_wave(2) == 3, "Căn cứ nhỏ: số quái như cũ (2, 3)")
	_check(is_equal_approx(raid.get_raider_power(), 1.0) and is_equal_approx(raid.get_raid_interval(), 240.0), "Căn cứ nhỏ: máu và nhịp như cũ")

	for i in 4:
		holder.add_child(_make_building(3))
	# Điểm 13: dư 9 điểm.
	_check(raid.get_base_score() == 13, "Tổng cấp công trình là 13")
	_check(raid.get_raider_count_for_wave(1) == 4, "Dư 9 điểm thì đợt 1 thêm 2 quái (4)")
	_check(is_equal_approx(raid.get_raider_power(), 1.72), "Dư 9 điểm thì quái mạnh x1,72")
	_check(is_equal_approx(raid.get_raid_interval(), 168.0), "Dư 9 điểm thì nhịp đột kích còn 168 giây")

	# Báo trước.
	var now := float(clock.get_time())
	flags.set_flag(raid.FLAG_NEXT_AT, now + 60.0)
	raid.call("_process", 0.0)
	_check(float(flags.get_flag(raid.FLAG_WARNED_AT, -1.0)) != now + 60.0, "Còn 60 giây thì chưa báo")
	clock.advance(35.0)
	raid.call("_process", 0.0)
	_check(is_equal_approx(float(flags.get_flag(raid.FLAG_WARNED_AT, -1.0)), now + 60.0), "Còn dưới 30 giây thì báo trước")
	_check(not raid.is_raid_active(), "Báo trước chưa phải đợt quái")
	_check(raid.get_seconds_until_raid() > 0.0 and raid.get_seconds_until_raid() <= 30.0, "Đếm ngược tới đợt sau đúng")

	# Đợt quái mạnh hơn.
	clock.advance(30.0)
	raid.call("_process", 0.0)
	var raiders := get_nodes_in_group("raiders")
	_check(raid.is_raid_active() and raiders.size() == 4, "Tới giờ thì có 4 quái đột kích")
	var first: Node = raiders[0]
	first.process_mode = Node.PROCESS_MODE_DISABLED
	_check(is_equal_approx(float(first.get("max_health")), 60.0 * 1.72) and is_equal_approx(float(first.get("current_health")), 60.0 * 1.72), "Quái đột kích đầy máu theo hệ số")
	_check(is_equal_approx(float(first.get("attack_damage")), 10.0 * 1.72), "Sát thương quái đột kích theo hệ số")

	# Lưu/tải giữ máu tối đa của quái đột kích.
	first.set("current_health", 90.0)
	var row: Dictionary = first.call("get_persistence_data", scene)
	var copy := (load("res://slime.tscn") as PackedScene).instantiate()
	copy.process_mode = Node.PROCESS_MODE_DISABLED
	holder.add_child(copy)
	copy.call("restore_persistence_data", row)
	_check(is_equal_approx(float(copy.get("max_health")), 60.0 * 1.72) and is_equal_approx(float(copy.get("current_health")), 90.0), "Khôi phục giữ máu tối đa và máu hiện tại trên 60")
	var old_row := row.duplicate()
	old_row.erase("max_hp")
	old_row.erase("attack_damage")
	var copy_old := (load("res://slime.tscn") as PackedScene).instantiate()
	copy_old.process_mode = Node.PROCESS_MODE_DISABLED
	holder.add_child(copy_old)
	copy_old.call("restore_persistence_data", old_row)
	_check(is_equal_approx(float(copy_old.get("max_health")), 60.0) and is_equal_approx(float(copy_old.get("current_health")), 60.0), "Save cũ không có máu tối đa vẫn nạp được")
	copy.queue_free()
	copy_old.queue_free()

	# Hết quái: nhịp sau ngắn hơn.
	for raider in get_nodes_in_group("raiders"):
		raider.process_mode = Node.PROCESS_MODE_INHERIT
		raider.call("take_damage", 99999.0, Vector2.ZERO)
	var end_time := float(clock.get_time())
	raid.call("_process", 0.0)
	_check(not raid.is_raid_active(), "Hết quái thì kết thúc đợt")
	_check(is_equal_approx(float(flags.get_flag(raid.FLAG_NEXT_AT, -1.0)), end_time + 168.0), "Đợt sau hẹn theo nhịp rút ngắn")

	# Trần.
	for i in 10:
		holder.add_child(_make_building(3))
	_check(raid.get_raider_count_for_wave(5) == 9, "Số quái không vượt 9")
	_check(is_equal_approx(raid.get_raider_power(), 2.5) and is_equal_approx(raid.get_raid_interval(), 150.0), "Hệ số tối đa x2,5, nhịp tối thiểu 150 giây")
	_finish()

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: ", description)
	else:
		print("FAIL: ", description)

func _finish() -> void:
	print("Raid pressure checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)
