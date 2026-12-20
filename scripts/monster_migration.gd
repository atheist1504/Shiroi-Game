extends Node

# (2026-12-20) Đàn quái di cư (mảng 1 + 6, sự kiện ngẫu nhiên). Số liệu, tuyến đường do Claude đặt.
# - Mỗi ngày của chu kỳ ngày đêm có MIGRATION_CHANCE xảy ra (quay theo số ngày nên tải save không đổi),
#   bắt đầu ở START_PHASE của ngày, trên một trong ROUTES (chọn theo ngày).
# - PACK_SIZE slime xuất hiện ở đầu tuyến, đi chậm theo lưới đường tới cuối tuyến; người chơi tới gần thì
#   chúng đánh như quái thường, đi xa thì đi tiếp. Tới nơi hoặc quá LIFETIME giây giờ game thì biến mất
#   (chỉ khi người chơi ở xa). Hạ hết cả đàn thưởng thêm PACK_BONUS_GOLD vàng.
# - Quái di cư không lưu vào save (nhóm "no_save"); cờ MIGRATION_FLAG ghi ngày đã xảy ra để không lặp lại.

const MIGRATION_FLAG: StringName = &"migration_day"
const MIGRATION_CHANCE: float = 0.4
const START_PHASE: float = 0.2
const PACK_SIZE: int = 4
const LIFETIME: float = 240.0
const DESPAWN_PLAYER_DISTANCE: float = 320.0
const PACK_BONUS_GOLD: int = 40
const SLIME_SCENE: PackedScene = preload("res://slime.tscn")
const ROUTES: Array[Dictionary] = [
	{"name": "Khu Rừng", "from": Vector2(1360, 160), "to": Vector2(1880, 300)},
	{"name": "Mỏ Sắt", "from": Vector2(1360, 600), "to": Vector2(1880, 520)},
	{"name": "Mỏ Vàng", "from": Vector2(1990, 460), "to": Vector2(2440, 640)},
]

var _pack: Array[Node2D] = []
var _killed: int = 0
var _started_at: float = -1.0
var _route: Dictionary = {}
var _check_left: float = 0.0

func _ready() -> void:
	add_to_group("monster_migration")

func _day_night() -> Node:
	return get_tree().get_first_node_in_group("day_night")

func _now() -> float:
	var clock := get_node_or_null("/root/WorldClock")
	return float(clock.call("get_time")) if clock else 0.0

func get_day() -> int:
	var day_night := _day_night()
	return int(day_night.call("get_day_number")) if day_night else 1

func happens_on(day: int) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("migration_%d" % day)
	return rng.randf() < MIGRATION_CHANCE

func route_for(day: int) -> Dictionary:
	return ROUTES[posmod(hash("migration_route_%d" % day), ROUTES.size())]

func is_active() -> bool:
	return not _pack.is_empty()

func get_pack() -> Array[Node2D]:
	return _pack

func _process(delta: float) -> void:
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = 0.5
	if is_active():
		_update_pack()
		return
	var day_night := _day_night()
	if not day_night or not bool(day_night.call("is_active")):
		return
	var day := get_day()
	var world_state := get_node_or_null("/root/WorldState")
	if not world_state or int(world_state.get_flag(MIGRATION_FLAG, 0)) >= day:
		return
	if float(day_night.call("get_phase")) < START_PHASE:
		return
	world_state.set_flag(MIGRATION_FLAG, day) # đã xét ngày này, có xảy ra hay không
	if happens_on(day):
		start_migration(route_for(day))

# Bắt đầu một đàn trên tuyến cho trước. Trả false nếu đang có đàn.
func start_migration(route: Dictionary) -> bool:
	if is_active():
		return false
	var scene := get_tree().current_scene if get_tree().current_scene else get_parent()
	var navigation := scene.get_node_or_null("NPCManager")
	var start: Vector2 = route["from"]
	var finish: Vector2 = route["to"]
	if navigation and navigation.has_method("find_walkable_near"):
		var snapped_start: Vector2 = navigation.call("find_walkable_near", start)
		var snapped_finish: Vector2 = navigation.call("find_walkable_near", finish)
		if is_finite(snapped_start.x):
			start = snapped_start
		if is_finite(snapped_finish.x):
			finish = snapped_finish
	var path := PackedVector2Array()
	if navigation and navigation.has_method("get_world_path"):
		path = navigation.call("get_world_path", start, finish)
	if path.is_empty():
		path = PackedVector2Array([finish])
	_route = route
	_killed = 0
	_started_at = _now()
	var stamp := int(_started_at)
	for index in PACK_SIZE:
		var slime := SLIME_SCENE.instantiate() as Node2D
		slime.name = "Migrant_%d_%d" % [stamp, index]
		slime.call("assign_persistent_spawn_id", StringName("migrant_%d_%d" % [stamp, index]))
		slime.set("respawn_seconds", 0.0)
		slime.add_to_group("no_save")
		slime.add_to_group("migrants")
		scene.add_child(slime)
		# Mỗi con đi lệch một chút theo hàng sau con đầu đàn để không chen nhau đứng kẹt.
		var offset := Vector2((index % 2) * 20 - 10, (index / 2) * 20 - 10)
		slime.global_position = start + offset
		var own_path := PackedVector2Array()
		for point in path:
			own_path.append(point + offset)
		slime.set("migrate_path", own_path)
		slime.connect("died", _on_member_died)
		_pack.append(slime)
	var notifications := get_node_or_null("/root/NotificationManager")
	if notifications:
		notifications.show_warning("Một đàn slime đang di cư qua %s." % route["name"])
	return true

func _on_member_died() -> void:
	_killed += 1
	if _killed >= PACK_SIZE:
		var wallet := get_node_or_null("/root/WalletManager")
		if wallet:
			wallet.add_gold(PACK_BONUS_GOLD)
		var notifications := get_node_or_null("/root/NotificationManager")
		if notifications:
			notifications.show_success("Hạ cả đàn di cư! +%d vàng." % PACK_BONUS_GOLD)

func _player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D

func _update_pack() -> void:
	var player := _player()
	var expired := _now() - _started_at >= LIFETIME
	for slime in _pack.duplicate():
		if not is_instance_valid(slime):
			_pack.erase(slime)
			continue
		if bool(slime.get("is_dead")):
			if not slime.visible: # hết hình chết thì dọn
				_pack.erase(slime)
				slime.queue_free()
			continue
		var far := player == null or player.global_position.distance_to(slime.global_position) > DESPAWN_PLAYER_DISTANCE
		var arrived := not bool(slime.call("is_migrating"))
		if far and (arrived or expired):
			_pack.erase(slime)
			slime.queue_free()
