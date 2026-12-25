extends SceneTree

# (2026-12-19) Điểm dịch chuyển nhanh: đi tới gần thì mở, hiện ◆ trên bản đồ M, bấm để tới.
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
	await process_frame
	var minimap: Node = scene.get_node("Minimap")
	var world_state := root.get_node("WorldState")
	var player: Node2D = scene.get_node("Player")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	for enemy in get_nodes_in_group("enemies"):
		enemy.process_mode = Node.PROCESS_MODE_DISABLED

	var west: Node2D = scene.get_node_or_null("Waypoint_west_lake")
	var east: Node2D = scene.get_node_or_null("Waypoint_east_lands")
	_check(west != null and east != null, "Có 2 cột đá dịch chuyển ngoài thế giới")
	_check(not bool(west.get("found")) and not minimap.is_waypoint_found("west_lake"), "Ban đầu chưa mở")
	minimap.set_world_map_open(true)
	await process_frame
	var labels: Control = minimap.get("_world_labels")
	_check(labels.get_node_or_null("Waypoint_west_lake") == null and labels.get_node_or_null("CampTeleport") != null, "Chưa mở thì bản đồ M chưa có ◆ của điểm đó (◆ Trại vẫn có)")
	minimap.set_world_map_open(false)

	player.global_position = west.global_position + Vector2(100, 0)
	minimap.check_waypoints()
	_check(not minimap.is_waypoint_found("west_lake"), "Còn xa thì chưa mở")
	player.global_position = west.global_position + Vector2(30, 10)
	minimap.check_waypoints()
	_check(minimap.is_waypoint_found("west_lake") and bool(west.get("found")) and not bool(east.get("found")), "Tới gần thì mở, cột đá sáng lên")
	var flag: Variant = world_state.get_flag(minimap.WAYPOINT_FLAG, [])
	_check(flag is Array and (flag as Array) == ["west_lake"], "Lưu trong cờ thế giới")
	minimap.check_waypoints()
	_check((world_state.get_flag(minimap.WAYPOINT_FLAG, []) as Array).size() == 1, "Không ghi trùng")

	# Dịch chuyển từ Trại tới điểm đã mở.
	player.global_position = minimap.CAMP_TELEPORT_POSITION
	minimap.set_world_map_open(true)
	await process_frame
	var marker := labels.get_node_or_null("Waypoint_west_lake") as Button
	_check(marker != null and labels.get_node_or_null("Waypoint_east_lands") == null, "Bản đồ M có ◆ cho điểm đã mở")
	# (2026-12-25) Bấm ◆ chỉ hiện nút xác nhận, bấm nút mới đi.
	var stood := player.global_position
	marker.pressed.emit()
	await process_frame
	var confirm := labels.get_node_or_null("TeleportConfirm") as Button
	_check(confirm != null and confirm.text == "Dịch chuyển tới Bờ biển tây nam" and player.global_position == stood and minimap.is_world_map_open(), "Bấm ◆ hiện nút Dịch chuyển tới, chưa đi")
	_check(Rect2(Vector2.ZERO, minimap.WORLD_MAP_SIZE).encloses(Rect2(confirm.position, confirm.size)), "Nút nằm gọn trong bản đồ")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(4, 4)
	minimap.call("_input", click)
	await process_frame
	_check(labels.get_node_or_null("TeleportConfirm") == null and player.global_position == stood, "Bấm chỗ khác thì nút ẩn")
	(labels.get_node("CampTeleport") as Button).pressed.emit()
	marker.pressed.emit()
	await process_frame
	var buttons := labels.get_children().filter(func(n: Node) -> bool: return str(n.name).begins_with("TeleportConfirm") or (n is Button and n.text.begins_with("Dịch chuyển")))
	_check(buttons.size() == 1 and buttons[0].text.ends_with("tây nam"), "Bấm điểm khác thì chỉ còn một nút")
	player.global_position = minimap.CAMP_TELEPORT_POSITION
	click.position = buttons[0].get_global_rect().get_center()
	minimap.call("_input", click)
	buttons[0].pressed.emit()
	await process_frame
	_check(player.global_position.distance_to(minimap.WAYPOINTS[0]["position"]) < 40.0 and not minimap.is_world_map_open(), "Bấm nút thì dịch chuyển, đóng bản đồ")
	_check(player.global_position.distance_to(west.global_position + minimap.WAYPOINT_ARRIVE_OFFSET) < 0.5 and not minimap.is_world_map_open(), "Bấm ◆ thì tới nơi và đóng bản đồ")
	_check(minimap.teleport_to_camp() and player.global_position == minimap.CAMP_TELEPORT_POSITION, "Dịch chuyển về Trại vẫn chạy")

	# Lưu/tải: cờ thế giới mang theo.
	world_state.set_flag(minimap.WAYPOINT_FLAG, ["west_lake", "east_lands"])
	minimap.check_waypoints()
	_check(bool(east.get("found")), "Nạp cờ có điểm đông thì cột đá đông sáng")
	_finish()

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: ", description)
	else:
		print("FAIL: ", description)

func _finish() -> void:
	print("Waypoint checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)
