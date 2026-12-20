extends SceneTree

# Bão ảnh hưởng thế giới (2026-12-20, docs/BAN_DO.md): trong bão người làm ở trạm khai thác trú mưa
# như ban đêm (trạm chỉ tự sinh theo cấp, kho đầy thì chờ tạnh mới chở), quái đi chậm còn 85%.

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
	await physics_frame
	var npc_manager: Node = scene.get_node("NPCManager")
	var workers: Node = scene.get_node("WorkerManager")
	var base_manager := root.get_node("BaseManager")
	var inventory := root.get_node("InventoryManager")
	var world_state := root.get_node("WorldState")
	var clock := root.get_node("WorldClock")
	var day_night: Node = scene.get_node("DayNight")
	var weather: Node = scene.get_node("Weather")
	var player: Node2D = scene.get_node("Player")
	player.global_position = Vector2(300, 300)
	player.process_mode = Node.PROCESS_MODE_DISABLED
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
		node.global_position = Vector2(100, 100)
	npc_manager.set_process(false)
	workers.set_process(false)
	scene.get_node("BaseRaid").process_mode = Node.PROCESS_MODE_DISABLED
	scene.get_node("FirstNight").call("skip_night")

	base_manager.unlock_base_for_debug()
	inventory.add_item(&"wooden_plank", 30)
	inventory.add_item(&"processed_stone", 15)
	base_manager.set("is_build_mode", true)
	var camp_area := Rect2(base_manager.CAMP_CENTER - Vector2(150, 150), Vector2(300, 300))
	_check(base_manager.place_building(&"storage", _find_free_grid_in(base_manager, &"storage", camp_area)), "Xây Kho chứa")
	_check(base_manager.place_building(&"herb_garden", _find_free_grid_in(base_manager, &"herb_garden", camp_area)), "Xây Dược viên")
	base_manager.set("is_build_mode", false)
	await physics_frame
	await physics_frame
	npc_manager.call("refresh_navigation")
	var garden: BaseBuilding = null
	for node in get_nodes_in_group("placed_buildings"):
		if node.building_type_id == &"herb_garden":
			garden = node
	garden.set_physics_process(false)
	garden.hired = 2

	var storm_day := 1
	while not weather.happens_on(storm_day):
		storm_day += 1
	var calm_day := 1
	while weather.happens_on(calm_day):
		calm_day += 1

	# Ngày quang, buổi sáng: người làm làm việc, quái đi tốc độ thường.
	_set_day_phase(world_state, clock, day_night, calm_day, 0.35)
	_check(not weather.is_storm() and not garden.is_resting(), "Ngày quang: người làm không nghỉ")
	_check(is_equal_approx(weather.get_monster_speed_multiplier(), 1.0), "Ngày quang: quái tốc độ thường")
	var calm_speed := await _raider_speed(scene, garden)

	# Ngày bão, giữa bão: trú mưa.
	_set_day_phase(world_state, clock, day_night, storm_day, 0.35)
	_check(weather.is_storm() and not day_night.is_night(), "Đang bão, ban ngày")
	_check(garden.is_resting(), "Trong bão người làm ở trạm trú mưa")
	_check(is_equal_approx(garden.get_production_rate(), float(garden.level) / garden.STATION_SECONDS_PER_UNIT), "Trong bão trạm chỉ tự sinh theo cấp")
	garden.stock = {&"herb": garden.get_station_capacity()}
	garden._update_station(0.016)
	_check(garden.get_porter() == null and not garden.is_hauling(), "Trong bão kho trạm đầy thì không ai đi chở")
	_check(str(garden.station_status).begins_with("Bão"), "Trạm báo trú bão (%s)" % garden.station_status)
	_check(is_equal_approx(weather.get_monster_speed_multiplier(), 0.85), "Trong bão: hệ số tốc độ quái 0,85")
	var storm_speed := await _raider_speed(scene, garden)
	_check(calm_speed > 10.0 and absf(storm_speed / calm_speed - 0.85) < 0.03, "Quái đi trong bão chậm còn 85%% (%.1f / %.1f)" % [storm_speed, calm_speed])

	# Đêm (không bão) vẫn báo nghỉ đêm như cũ.
	_set_day_phase(world_state, clock, day_night, storm_day, 0.7)
	_check(not weather.is_storm() and garden.is_resting(), "Đêm sau bão: vẫn nghỉ đêm")
	garden._update_station(0.016)
	_check(str(garden.station_status).begins_with("Đêm"), "Ban đêm báo nghỉ đêm")

	# Bão tan (cùng ngày, sau 150 giây): làm lại, người chở xuất phát.
	_set_day_phase(world_state, clock, day_night, storm_day, 0.55)
	_check(not weather.is_storm() and not garden.is_resting(), "Bão tan, trời sáng: người làm dậy")
	garden._update_station(0.016)
	_check(garden.get_porter() != null, "Tạnh rồi người chở hàng đi giao")
	_finish()

# Đặt mốc chu kỳ sao cho giờ hiện tại là phần `phase` của ngày `day` (không lùi đồng hồ).
func _set_day_phase(world_state: Node, clock: Node, day_night: Node, day: int, phase: float) -> void:
	world_state.set_flag(day_night.CYCLE_FLAG, float(clock.get_time()) - (day - 1 + phase) * day_night.DAY_LENGTH)

# Một quái đột kích đi về phía trạm từ xa; đo tốc độ sau vài khung vật lý.
func _raider_speed(scene: Node, target: Node2D) -> float:
	var raider := (load("res://slime.tscn") as PackedScene).instantiate() as CharacterBody2D
	scene.add_child(raider)
	raider.global_position = target.global_position + Vector2(-260, 0)
	raider.enable_raid_mode()
	raider.set("_raid_target", target)
	for i in 4:
		await physics_frame
	var speed := raider.velocity.length()
	raider.queue_free()
	return speed

func _find_free_grid_in(base_manager: Node, type_id: StringName, area: Rect2) -> Vector2i:
	var start := Vector2i((area.position / 16.0).ceil())
	var size := Vector2i((area.size / 16.0).floor())
	for y in range(0, size.y, 2):
		for x in range(0, size.x, 2):
			var grid := start + Vector2i(x, y)
			if str(base_manager._get_placement_block_reason(type_id, grid)).is_empty():
				return grid
	return start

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
