extends Node

# BaseRaidManager - Các đợt quái tấn công căn cứ theo đồng hồ thế giới.
# Trạng thái nằm trong WorldState và quái đột kích được SaveManager lưu như enemy runtime.

const SLIME_SCENE: PackedScene = preload("res://slime.tscn")
const FIRST_RAID_DELAY: float = 300.0
const RAID_INTERVAL: float = 240.0
const BASE_RAIDERS: int = 2
const MAX_RAIDERS: int = 6
const WIN_REWARD_TINH_VAN: int = 15
const SPAWN_POINTS: Array[Vector2] = [Vector2(520, 560), Vector2(1040, 400), Vector2(520, 640), Vector2(1180, 400)]
const FLAG_NEXT_AT: StringName = &"base_raid_next_at"
const FLAG_WAVE: StringName = &"base_raid_wave"
const FLAG_ACTIVE: StringName = &"base_raid_active"
const FLAG_WARNED_AT: StringName = &"base_raid_warned_at"

# (2026-12-19) Áp lực theo quy mô: điểm căn cứ = tổng cấp các công trình.
# Vượt SCORE_FREE thì mỗi điểm thêm máu/sát thương, rút ngắn nhịp; mỗi SCORE_PER_RAIDER điểm thêm 1 quái.
const SCORE_FREE: int = 4
const SCORE_PER_RAIDER: int = 4
const MAX_RAIDERS_SCALED: int = 9
const POWER_PER_SCORE: float = 0.08
const MAX_POWER: float = 2.5
const INTERVAL_CUT_PER_SCORE: float = 8.0
const MIN_RAID_INTERVAL: float = 150.0
const WARN_BEFORE: float = 30.0
const BASE_RAIDER_HP: float = 60.0
const BASE_RAIDER_DAMAGE: float = 10.0

func _process(_delta: float) -> void:
	var now := _now()
	if is_raid_active():
		if get_alive_raider_count() == 0:
			_finish_raid(now)
		return
	# Căn cứ chưa có công trình thì chưa có gì để tấn công.
	if get_tree().get_nodes_in_group("placed_buildings").is_empty():
		return
	var next_at := float(_world().get_flag(FLAG_NEXT_AT, -1.0))
	if next_at < 0.0:
		_world().set_flag(FLAG_NEXT_AT, now + FIRST_RAID_DELAY)
	elif now >= next_at:
		start_raid()
	elif now >= next_at - WARN_BEFORE and float(_world().get_flag(FLAG_WARNED_AT, -1.0)) != next_at:
		_world().set_flag(FLAG_WARNED_AT, next_at)
		var audio := get_node_or_null("/root/AudioManager")
		if audio:
			audio.play_sfx(&"raid_warning")
		_notifications().show_warning("Quái đang kéo về căn cứ! Khoảng %d giây nữa, dự kiến %d con." % [ceili(next_at - now), get_raider_count_for_wave(get_wave() + 1)])

# Tổng cấp các công trình đã xây (công trình cấp 1 tính 1 điểm).
func get_base_score() -> int:
	var score := 0
	for building in get_tree().get_nodes_in_group("placed_buildings"):
		if is_instance_valid(building):
			score += maxi(1, int(building.get("level")) if building.get("level") != null else 1)
	return score

func _extra_score() -> int:
	return maxi(0, get_base_score() - SCORE_FREE)

func get_raider_count_for_wave(wave: int) -> int:
	var base_count := mini(BASE_RAIDERS + wave - 1, MAX_RAIDERS)
	return mini(base_count + _extra_score() / SCORE_PER_RAIDER, MAX_RAIDERS_SCALED)

# Hệ số máu và sát thương của quái đột kích.
func get_raider_power() -> float:
	return minf(1.0 + POWER_PER_SCORE * _extra_score(), MAX_POWER)

func get_raid_interval() -> float:
	return maxf(RAID_INTERVAL - INTERVAL_CUT_PER_SCORE * _extra_score(), MIN_RAID_INTERVAL)

# Giây còn lại tới đợt sau; -1 nếu chưa có lịch hoặc đang có đợt.
func get_seconds_until_raid() -> float:
	if is_raid_active():
		return -1.0
	var next_at := float(_world().get_flag(FLAG_NEXT_AT, -1.0))
	if next_at < 0.0:
		return -1.0
	return maxf(0.0, next_at - _now())

func is_raid_active() -> bool:
	return _world().get_flag(FLAG_ACTIVE, false) == true

func get_wave() -> int:
	return int(_world().get_flag(FLAG_WAVE, 0))

func get_alive_raider_count() -> int:
	var count := 0
	for raider in get_tree().get_nodes_in_group("raiders"):
		if is_instance_valid(raider) and not bool(raider.get("is_dead")):
			count += 1
	return count

func start_raid() -> bool:
	if is_raid_active():
		return false
	var scene := get_tree().current_scene
	if not scene:
		return false
	var wave := get_wave() + 1
	var raider_count := get_raider_count_for_wave(wave)
	var power := get_raider_power()
	for index in raider_count:
		var raider := SLIME_SCENE.instantiate() as Node2D
		raider.name = "Raider_%d_%d" % [wave, index]
		raider.call("assign_persistent_spawn_id", StringName("raid_%d_%d" % [wave, index]))
		raider.set("max_health", BASE_RAIDER_HP * power)
		raider.set("attack_damage", BASE_RAIDER_DAMAGE * power)
		raider.global_position = SPAWN_POINTS[index % SPAWN_POINTS.size()] + Vector2(0, 24 * (index / SPAWN_POINTS.size()))
		scene.add_child(raider)
		raider.call("enable_raid_mode")
	_world().set_flag(FLAG_WAVE, wave)
	_world().set_flag(FLAG_ACTIVE, true)
	if power > 1.0:
		_notifications().show_warning("Đợt %d: %d quái tấn công căn cứ (mạnh x%.1f)!" % [wave, raider_count, power])
	else:
		_notifications().show_warning("Đợt %d: quái đang tấn công căn cứ!" % wave)
	return true

func _finish_raid(now: float) -> void:
	_world().set_flag(FLAG_ACTIVE, false)
	_world().set_flag(FLAG_NEXT_AT, now + get_raid_interval())
	for building in get_tree().get_nodes_in_group("placed_buildings"):
		building.call("repair_full")
	# (2026-12-26) Chỉ vài trận đầu trong ngày có Tinh Vẫn (BaseManager.DAILY_LIMITS).
	var base := get_node("/root/BaseManager")
	if int(base.get_daily_left("raid_reward")) > 0:
		base.use_daily("raid_reward", 1)
		get_node("/root/WalletManager").add_tinh_van(WIN_REWARD_TINH_VAN)
		_notifications().show_success("Đã đẩy lùi đợt %d! +%d Tinh Vẫn, công trình được sửa. Hôm nay còn %d trận có thưởng." % [get_wave(), WIN_REWARD_TINH_VAN, int(base.get_daily_left("raid_reward"))])
	else:
		_notifications().show_success("Đã đẩy lùi đợt %d! Công trình được sửa. Hôm nay đã nhận đủ Tinh Vẫn." % get_wave())
	get_node("/root/EventBus").raid_repelled.emit(get_wave())

func _now() -> float:
	return float(get_node("/root/WorldClock").get_time())

func _world() -> Node:
	return get_node("/root/WorldState")

func _notifications() -> Node:
	return get_node("/root/NotificationManager")
