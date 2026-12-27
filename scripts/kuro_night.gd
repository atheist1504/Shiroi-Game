extends Node

# (2026-12-27, chủ dự án duyệt) Đêm Kuro khó hơn đêm thường (docs/BAN_DO.md). Số liệu do Claude đặt.
# - Suốt đêm từng bầy quái hiện ra ngoài quầng sáng rồi săn người chơi; loài lấy theo quái đặt sẵn gần đó.
#   Bị công trình chặn thì phá. Không rơi đồ, không lưu vào save, trời sáng hoặc người chơi gục thì tan.
# - Đầu đêm có thú triều (base_raid_manager.gd): đặt lịch của BaseRaid nên có báo trước 30 giây như thường.
#   Đang có đột kích thì bầy săn tạm ngưng. Hạ hết thú triều thì trời sáng luôn (chủ dự án); chưa có công trình
#   thì không có thú triều, đêm chỉ dài NO_TIDE_NIGHT giây.
# - Trụ tới sáng (cả đội không gục) nhận thưởng một lần mỗi đêm Kuro.
# Sát thương và độ trâu của quái: day_night.gd (KURO_ENEMY_DAMAGE, KURO_ENEMY_TOUGHNESS), slime.gd đọc.

const SLIME_SCENE: PackedScene = preload("res://slime.tscn")
const STATE_FLAG: StringName = &"kuro_night" # {"day", "warned", "started", "raid", "failed", "done"}
const PACK_EVERY: float = 20.0
const FIRST_PACK: float = 6.0
const RETRY_AFTER: float = 2.0 # chưa tìm được chỗ hiện thì thử lại
const PACK_MIN: int = 3
const PACK_MAX: int = 4
const MAX_ALIVE: int = 12
const SPAWN_DISTANCES: Array[float] = [150.0, 190.0, 240.0, 300.0, 360.0] # quầng sáng đêm Kuro rộng 110
const LOST_DISTANCE: float = 560.0
const HUNT_RANGE: float = 600.0
const RAID_AFTER: float = 45.0 # giây, tính từ đầu đêm
const NO_TIDE_NIGHT: float = 120.0
const REWARD_GOLD: int = 150
const REWARD_TINH_VAN: int = 30

var _pack: Array[Node2D] = []
var _next_pack: float = FIRST_PACK
var _spawned: int = 0

func _ready() -> void:
	get_node("/root/EventBus").raid_repelled.connect(_on_raid_repelled)

func _process(delta: float) -> void:
	var day_night := get_tree().get_first_node_in_group("day_night")
	if not day_night or not day_night.is_active() or not day_night.is_kuro_day():
		clear_pack()
		return
	var state := _state(day_night.get_day_number())
	if not day_night.is_kuro_night():
		clear_pack()
		if day_night.get_phase() < day_night.NIGHT_AT:
			if not state["warned"]:
				_save(state, "warned")
				_notifications().show_warning("Tối nay là đêm Kuro. Hãy chuẩn bị Trại trước khi trời tối.")
		elif get_parent().has_node("BaseRaid") and get_parent().get_node("BaseRaid").is_raid_active():
			get_parent().get_node("BaseRaid").end_tide()
		elif state["started"] and not state["failed"] and not state["done"]:
			_save(state, "done")
			_reward()
		return
	var player := _player()
	if not player:
		return
	if not state["started"]:
		_save(state, "started")
		_next_pack = FIRST_PACK
	if not player.player_died.is_connected(_on_player_died):
		player.player_died.connect(_on_player_died)
	if not state["raid"] and _schedule_raid(day_night):
		_save(state, "raid")
	if not state["raid"] and get_tree().get_nodes_in_group("placed_buildings").is_empty() and (day_night.get_phase() - day_night.NIGHT_AT) * day_night.DAY_LENGTH >= NO_TIDE_NIGHT:
		_end_night(day_night)
		return
	_drop_lost(player)
	var raids := get_parent().get_node_or_null("BaseRaid")
	if not raids or not raids.is_raid_active():
		_next_pack -= delta
	if _next_pack <= 0.0:
		_next_pack = PACK_EVERY if not bool(player.get("is_dead")) and not _in_tower() and spawn_pack() else RETRY_AFTER

func _state(day: int) -> Dictionary:
	var saved: Variant = get_node("/root/WorldState").get_flag(STATE_FLAG, null)
	if saved is Dictionary and int(saved.get("day", 0)) == day:
		return saved.duplicate()
	return {"day": day, "warned": false, "started": false, "raid": false, "failed": false, "done": false}

func _save(state: Dictionary, key: String) -> void:
	state[key] = true
	get_node("/root/WorldState").set_flag(STATE_FLAG, state)

func get_pack() -> Array[Node2D]:
	return _pack

# Một bầy hiện ra trong bóng tối quanh người chơi. Trả false nếu đã đủ quái hoặc không có chỗ hợp.
func spawn_pack() -> bool:
	var room := MAX_ALIVE - _alive_count()
	var player := _player()
	if room <= 0 or not player:
		return false
	var spot := _find_spot(player.global_position)
	if not is_finite(spot.x):
		return false
	var kinds := _kinds_near(player.global_position)
	for i in mini(randi_range(PACK_MIN, PACK_MAX), room):
		var at := spot + Vector2.from_angle(TAU * i / PACK_MAX) * 14.0
		var enemy := SLIME_SCENE.instantiate() as Node2D
		_spawned += 1
		enemy.name = "KuroHunter_%d" % _spawned
		enemy.call("assign_persistent_spawn_id", StringName("kuro_%d" % _spawned))
		enemy.set("variant", kinds.pick_random())
		enemy.set("respawn_seconds", 0.0)
		enemy.set("raid_mode", true) # biết phá công trình chắn đường; không vào nhóm "raiders" nên không tính vào đợt đột kích
		enemy.set("hunter", true)
		enemy.set("aggro_range", HUNT_RANGE)
		enemy.add_to_group("no_save")
		enemy.position = at if _is_free(at) else spot
		get_tree().current_scene.add_child(enemy)
		enemy.set("gel_drop_chance", 0.0)
		enemy.set("crystal_drop_chance", 0.0)
		enemy.set("drop_item_chance", 0.0)
		enemy.modulate.a = 0.0
		enemy.create_tween().tween_property(enemy, "modulate:a", 1.0, 0.6)
		_pack.append(enemy)
	return true

func clear_pack() -> void:
	for enemy in _pack:
		if is_instance_valid(enemy) and not bool(enemy.get("is_dead")):
			enemy.process_mode = Node.PROCESS_MODE_DISABLED
			enemy.remove_from_group("enemies")
			var tween := create_tween()
			tween.tween_property(enemy, "modulate:a", 0.0, 0.5)
			tween.tween_callback(enemy.queue_free)
	_pack.clear()

func _alive_count() -> int:
	_pack = _pack.filter(func(enemy: Variant) -> bool: return is_instance_valid(enemy) and not bool(enemy.get("is_dead")))
	return _pack.size()

func _drop_lost(player: Node2D) -> void:
	for enemy in _pack:
		if is_instance_valid(enemy) and enemy.global_position.distance_to(player.global_position) > LOST_DISTANCE:
			enemy.queue_free()

# Ngoài quầng sáng, ngoài Trại, không vướng vật cản và đi thẳng tới người chơi được.
func _find_spot(from: Vector2) -> Vector2:
	var base := get_node("/root/BaseManager")
	var space := (_player() as CollisionObject2D).get_world_2d().direct_space_state
	var turn := randf() * TAU
	for distance in SPAWN_DISTANCES:
		for i in 12:
			var spot := from + Vector2.from_angle(turn + TAU * i / 12.0) * distance
			if base.is_base_unlocked() and spot.distance_to(base.CAMP_CENTER) < float(base.get_camp_radius()) + 24.0:
				continue
			if _is_free(spot) and space.intersect_ray(PhysicsRayQueryParameters2D.create(from, spot, 1)).is_empty():
				return spot
	return Vector2.INF

func _is_free(at: Vector2) -> bool:
	var shape := CircleShape2D.new()
	shape.radius = 9.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, at)
	query.collision_mask = 1 | BaseBuilding.GATE_COLLISION_LAYER
	return (_player() as CollisionObject2D).get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()

# Loài của 3 con quái đặt sẵn gần nhất (bỏ tinh anh, boss).
func _kinds_near(at: Vector2) -> Array[StringName]:
	var placed: Array[Node] = []
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.get("variant") != null and not bool(enemy.get("is_runtime_spawn")) and str(enemy.get("display_title")).is_empty():
			placed.append(enemy)
	placed.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
	var kinds: Array[StringName] = []
	for enemy in placed.slice(0, 3):
		kinds.append(enemy.get("variant"))
	if kinds.is_empty():
		kinds.append(&"")
	return kinds

# Đặt thú triều vào đầu đêm. Đang có đợt khác thì chờ; chưa có công trình thì thôi.
func _schedule_raid(day_night: Node) -> bool:
	var raids := get_parent().get_node_or_null("BaseRaid")
	if not raids or raids.is_raid_active() or get_tree().get_nodes_in_group("placed_buildings").is_empty():
		return false
	var phase: float = day_night.get_phase()
	var warning: float = raids.WARN_BEFORE + 1.0
	var wait := maxf((day_night.NIGHT_AT - phase) * day_night.DAY_LENGTH + RAID_AFTER, warning)
	if wait > (day_night.DAWN_AT - phase) * day_night.DAY_LENGTH:
		return true # sắp sáng, bỏ qua
	get_node("/root/WorldState").set_flag(raids.FLAG_NEXT_AT, float(get_node("/root/WorldClock").get_time()) + wait)
	return true

func _on_raid_repelled(_wave: int) -> void:
	var day_night := get_tree().get_first_node_in_group("day_night")
	# Chưa đặt lịch thú triều nghĩa là đợt vừa xong là đợt thường kéo dài từ chiều.
	if day_night and day_night.is_kuro_night() and _state(day_night.get_day_number())["raid"]:
		_end_night(day_night)

# Trời sáng ngay: chỉ dời mốc ngày đêm, đồng hồ thế giới giữ nguyên nên cây, quặng, thợ không được lợi thêm.
func _end_night(day_night: Node) -> void:
	var world := get_node("/root/WorldState")
	var left: float = (day_night.DAWN_AT - day_night.get_phase()) * day_night.DAY_LENGTH
	world.set_flag(day_night.CYCLE_FLAG, float(world.get_flag(day_night.CYCLE_FLAG)) - left - 0.01)

func _on_player_died() -> void:
	var day_night := get_tree().get_first_node_in_group("day_night")
	if not day_night or not day_night.is_kuro_night() or _in_tower():
		return
	var state := _state(day_night.get_day_number())
	if not state["failed"]:
		_save(state, "failed")
		_notifications().show_warning("Không trụ được đêm Kuro. Lần này không có thưởng.")
	clear_pack()
	_next_pack = PACK_EVERY

func _reward() -> void:
	var wallet := get_node("/root/WalletManager")
	wallet.add_gold(REWARD_GOLD)
	wallet.add_tinh_van(REWARD_TINH_VAN)
	_notifications().show_success("Đã trụ qua đêm Kuro! +%d vàng, +%d Tinh Vẫn." % [REWARD_GOLD, REWARD_TINH_VAN])

func _in_tower() -> bool:
	var tower := get_parent().get_node_or_null("ChallengeTower")
	return tower != null and bool(tower.is_running())

func _player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D

func _notifications() -> Node:
	return get_node("/root/NotificationManager")
