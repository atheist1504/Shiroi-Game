extends CharacterBody2D

signal health_changed(current: float, maximum: float)
signal died

enum State {
	IDLE,
	CHASE,
	WINDUP,    # Báo hiệu trước khi cắn (Telegraph)
	LUNGE,     # Phóng tới cắn
	RECOVERY,  # Khựng lại sau khi cắn
	SLAM       # (2026-12-19) Tinh anh gồng dậm đất, vòng đỏ báo trước vùng trúng
}

@export_group("Thuộc tính quái vật")
@export var enemy_id: StringName = &"slime"
@export var region_id: StringName = &"forest_clearing"
@export var persistent_id: StringName = &""
@export var is_runtime_spawn: bool = false
# (2026-12-19) Loài quái theo vùng, dùng chung thân slime; rỗng là slime thường. Xem VARIANTS.
@export var variant: StringName = &""
# (2026-12-19) Quái đặt sẵn trên bản đồ hồi sinh tại chỗ cũ sau chừng này giây giờ game,
# khi người chơi ở xa. 0 là không hồi. Quái sinh lúc chạy (đêm đầu, đột kích) không hồi.
@export var respawn_seconds: float = 300.0
# (2026-12-21) > 0: không rời chỗ đứng quá bán kính này (người chơi ra ngoài thì quay về).
@export var leash_radius: float = 0.0
const RESPAWN_MIN_PLAYER_DISTANCE: float = 320.0
@export var max_health: float = 60.0
@export var move_speed: float = 65.0
@export var aggro_range: float = 160.0
@export var attack_range: float = 38.0      # Khoảng cách bắt đầu chuẩn bị cắn
@export var stop_distance: float = 28.0     # Khoảng cách dừng để không đè vào người chơi
@export var attack_damage: float = 10.0
@export var attack_cooldown: float = 1.2
@export var windup_time: float = 0.32       # Thời gian cảnh báo để người chơi kịp né
@export var lunge_speed: float = 170.0      # Tốc độ chồm tới khi cắn
@export var hit_radius: float = 40.0        # Bán kính trúng đòn khi chồm cắn
@export var recovery_time: float = 0.3      # Thời gian khựng lại sau đòn
@export var knockback_decay: float = 600.0

@export_group("Chiến lợi phẩm (Loot)")
@export var gel_drop_chance: float = 0.70
@export var crystal_drop_chance: float = 0.10
# Đồ rơi riêng của loài; đặt thì thay cho gel và tinh thể.
@export var drop_item_id: StringName = &""
@export var drop_item_chance: float = 0.0
@export var drop_item_amount: int = 1
@export var pickup_scene: PackedScene = preload("res://scenes/pickup_item.tscn")

var current_health: float = 60.0
var attack_timer: float = 0.0
var state_timer: float = 0.0
var current_state: State = State.IDLE

var knockback_velocity: Vector2 = Vector2.ZERO
var attack_target_dir: Vector2 = Vector2.ZERO
var is_dead: bool = false
var dead_at: float = -1.0 # giờ game lúc chết; -1 là đang sống
var _home_position: Vector2 = Vector2.ZERO

# Màu và cỡ thân có thể đổi để dùng lại cho loài khác (sói đêm đầu).
var COLOR_NORMAL := Color(0.25, 0.85, 0.35, 1.0)
const COLOR_WINDUP := Color(1.0, 0.5, 0.15, 1.0)
var SCALE_NORMAL := Vector2(0.13, 0.105) # thu nhỏ 2026-12-19 (trước 0.22, 0.18)

# Loài quái vùng đất mới (bờ biển tây nam, phía đông). "size" nhân cỡ thân và khung va chạm.
# Bản tinh anh (elite) to, trâu, chắc chắn rơi nguyên liệu hiếm.
const VARIANTS: Dictionary = {
	&"moss": {"enemy_id": &"slime_moss", "color": Color(0.3, 0.72, 0.62), "size": 1.1, "hp": 90.0, "damage": 12.0, "speed": 55.0,
		"drop": &"herb", "chance": 0.6, "amount": 1},
	&"rock": {"enemy_id": &"slime_rock", "color": Color(0.62, 0.6, 0.56), "size": 1.15, "hp": 140.0, "damage": 16.0, "speed": 42.0,
		"drop": &"iron_ore", "chance": 0.5, "amount": 1},
	&"moss_elite": {"title": "Slime Rêu Tinh Anh", "enemy_id": &"slime_moss_elite", "color": Color(0.16, 0.5, 0.42), "size": 1.7, "hp": 360.0, "damage": 20.0, "speed": 50.0,
		"drop": &"wind_crystal", "chance": 1.0, "amount": 2,
		"slam": {"radius": 64.0, "damage_mult": 1.3, "windup": 1.0, "cooldown": 7.0, "range": 70.0},
		# (2026-12-21) Đòn thứ hai: gồng rồi phun một vòng bào tử ra mọi phía, trúng thì chậm.
		"ring": {"kind": "spore", "count": 8, "cooldown": 9.0, "range": 140.0, "windup": 0.8, "damage_mult": 0.6}},
	&"rock_elite": {"title": "Slime Đá Tinh Anh", "enemy_id": &"slime_rock_elite", "color": Color(0.45, 0.42, 0.4), "size": 1.8, "hp": 520.0, "damage": 26.0, "speed": 38.0,
		"drop": &"gold_bar", "chance": 1.0, "amount": 1,
		"slam": {"radius": 56.0, "damage_mult": 1.6, "windup": 0.9, "cooldown": 6.0, "range": 64.0},
		# (2026-12-21) Đòn thứ hai: dậm xong thì 6 mảnh đá văng ra xung quanh (né ra xa vòng đỏ chưa chắc an toàn).
		"shards_after_slam": {"count": 6, "damage_mult": 0.5, "speed": 140.0}},
	# (2026-12-21) Quái canh giữ đài đá đón trăng (moon_forest.gd): màu trăng nhạt, không rời đài.
	&"altar_guardian": {"title": "Kẻ Canh Đài Đá", "enemy_id": &"altar_guardian", "color": Color(0.62, 0.7, 0.92), "size": 1.6, "hp": 320.0, "damage": 18.0, "speed": 52.0,
		"drop": &"glow_mushroom", "chance": 1.0, "amount": 3,
		"slam": {"radius": 60.0, "damage_mult": 1.4, "windup": 1.0, "cooldown": 7.0, "range": 66.0}},
	# (2026-12-21) Ba loài mới cho đa dạng (docs/QUAI_BOSS.md), mỗi loài một kiểu đánh ("behavior"):
	# - spitter: Nấm phun, giữ khoảng cách, gồng rồi phun bào tử bay chậm, trúng thì làm chậm.
	# - bat: Dơi đêm, chỉ có ban đêm (ban ngày ẩn, không bị đánh), lượn chữ chi khi bay tới rồi cắn.
	# - charger: Nhím đá, gồng có vạch báo hướng rồi lăn thẳng; đâm tường thì choáng lâu.
	&"spore_shroom": {"enemy_id": &"spore_shroom", "color": Color(0.7, 0.5, 0.85), "size": 1.0, "hp": 70.0, "damage": 8.0, "speed": 24.0,
		"drop": &"herb", "chance": 0.5, "amount": 1, "behavior": "spitter", "windup": 0.6, "cooldown": 2.6},
	&"night_bat": {"enemy_id": &"night_bat", "color": Color(0.45, 0.4, 0.6), "size": 0.9, "hp": 40.0, "damage": 9.0, "speed": 95.0,
		"drop": &"glow_mushroom", "chance": 0.25, "amount": 1, "behavior": "bat", "night_only": true, "windup": 0.22, "cooldown": 1.0},
	&"rock_hog": {"enemy_id": &"rock_hog", "color": Color(0.6, 0.5, 0.4), "size": 1.2, "hp": 170.0, "damage": 22.0, "speed": 40.0,
		"drop": &"stone", "chance": 0.7, "amount": 2, "behavior": "charger", "windup": 0.8, "cooldown": 3.0},
	# (2026-12-21) Boss vùng mỏ: Nhím Đá Chúa. Đòn đặc trưng: lăn liên tiếp "charges" lần, mỗi lần ngắm lại
	# (gồng ngắn "rewindup"); tới gần thì dậm đất. Hồi sinh lâu, chắc chắn rơi Vàng khối.
	&"hog_lord": {"title": "Nhím Đá Chúa", "enemy_id": &"hog_lord", "color": Color(0.5, 0.42, 0.36), "size": 2.0, "hp": 900.0, "damage": 30.0, "speed": 36.0,
		"drop": &"gold_bar", "chance": 1.0, "amount": 2, "behavior": "charger", "windup": 1.0, "cooldown": 5.0,
		"charges": 3, "rewindup": 0.45, "respawn": 1200.0, "boss": true,
		"slam": {"radius": 70.0, "damage_mult": 1.3, "windup": 1.0, "cooldown": 8.0, "range": 60.0}},
	# (2026-12-25) Sói: "body" là cỡ khung va chạm khi hình to hơn thân nhiều.
	# Sói thường ở bản đồ quen (cùng hình bầy sói đêm đầu), sói tuyết rải trên núi băng, đầu đàn giữ đỉnh núi.
	&"wolf": {"enemy_id": &"wolf", "color": Color(0.48, 0.48, 0.54), "size": 1.85, "body": 1.2, "hp": 80.0, "damage": 12.0, "speed": 72.0,
		"drop": &"wolf_fang", "chance": 0.6, "amount": 1},
	&"wolf_snow": {"enemy_id": &"wolf_snow", "color": Color(0.85, 0.92, 1.0), "size": 1.85, "body": 1.2, "hp": 190.0, "damage": 24.0, "speed": 80.0,
		"drop": &"wolf_fang", "chance": 0.8, "amount": 2},
	&"wolf_snow_alpha": {"title": "Sói Tuyết Đầu Đàn", "enemy_id": &"wolf_snow_alpha", "color": Color(0.75, 0.87, 1.0), "size": 2.77, "body": 1.8, "hp": 1300.0, "damage": 34.0, "speed": 62.0,
		"drop": &"tinh_ngan", "chance": 1.0, "amount": 3, "behavior": "charger", "windup": 0.8, "cooldown": 4.5,
		"charges": 2, "rewindup": 0.5, "respawn": 1200.0, "boss": true,
		"slam": {"radius": 64.0, "damage_mult": 1.2, "windup": 0.9, "cooldown": 8.0, "range": 56.0},
		"ring": {"kind": "ice", "count": 10, "cooldown": 9.0, "range": 150.0, "windup": 0.8, "damage_mult": 0.5}},
}

const SPORE_SCRIPT := preload("res://scripts/spore_projectile.gd")
const SPIT_RANGE: float = 150.0
const SPIT_KEEP_AWAY: float = 70.0
const CHARGE_RANGE: float = 150.0
const CHARGE_SPEED: float = 250.0
const CHARGE_SECONDS: float = 0.6
const CHARGE_HIT_RADIUS: float = 18.0
const CHARGE_STUN_SECONDS: float = 1.4
const TELEGRAPH_COLOR := Color(0.95, 0.3, 0.15)
# (2026-12-26) Quái Tháp Thử Thách: không rơi đồ, không báo hạ quái (kinh nghiệm, nhiệm vụ, thành tựu), chết là biến mất.
var trial: bool = false
var _behavior: String = ""
var _night_only: bool = false
var _hidden_by_day: bool = false
var _charge_velocity: Vector2 = Vector2.ZERO
var _charge_hit: bool = false
var _bat_time: float = 0.0
var _body_size: float = 1.0
var display_title: String = ""
var _ring: Dictionary = {}
var _ring_timer: float = 0.0
var _ring_windup: float = 0.0 # > 0: đang gồng phun vòng
var _shards: Dictionary = {}
var _charges_per_attack: int = 1
var _charges_left: int = 0
var _rewindup: float = 0.45

# (2026-12-19) Hình pixel từng loài (tools/make_enemy_sprites.gd): assets/enemies/<enemy_id>.png,
# 5 khung ngang: 0-3 đi/đứng, 4 ra đòn. Không có ảnh riêng thì dùng ảnh slime.
const SPRITE_DIR := "res://assets/enemies/"
const SPRITE_FRAMES := 5
const OLD_ICON_PX := 128.0 # SCALE_NORMAL cũ tính theo icon 128px, đổi sang cỡ khung mới
var _has_sheet: bool = false
var _anim_time: float = 0.0
# Mức co giãn khi gồng/cắn; khung 4 đã vẽ tư thế ra đòn nên chỉ co giãn nhẹ thêm.
var _squash_k: float = 1.0

func _setup_sheet() -> void:
	if not sprite_2d:
		return
	var path := SPRITE_DIR + str(enemy_id) + ".png"
	if not ResourceLoader.exists(path):
		path = SPRITE_DIR + "slime.png"
	var tex := load(path) as Texture2D
	if not tex:
		return
	sprite_2d.texture = tex
	sprite_2d.hframes = SPRITE_FRAMES
	sprite_2d.frame = 0
	var frame_w := float(tex.get_width()) / SPRITE_FRAMES
	SCALE_NORMAL = Vector2.ONE * (SCALE_NORMAL.x * OLD_ICON_PX / frame_w)
	COLOR_NORMAL = Color.WHITE
	_squash_k = 0.25 if str(enemy_id).begins_with("wolf") else 0.4
	_has_sheet = true

func _squash(ratio: Vector2) -> Vector2:
	return SCALE_NORMAL * Vector2.ONE.lerp(ratio, _squash_k)

func _update_anim(delta: float) -> void:
	if not _has_sheet:
		return
	if current_state == State.WINDUP or current_state == State.LUNGE or current_state == State.SLAM:
		sprite_2d.frame = 4
		return
	var moving := velocity.length() > 8.0
	_anim_time += delta * (8.0 if moving else 3.5)
	sprite_2d.frame = int(_anim_time) % 4

# Đòn dậm đất của tinh anh; rỗng là không có.
var _slam: Dictionary = {}
var _slam_timer: float = 0.0
var _slam_flash: float = 0.0
const SLAM_FIRST_DELAY: float = 2.0
const SLAM_COLOR := Color(0.95, 0.25, 0.15)

func _apply_variant() -> void:
	if variant == StringName() or not VARIANTS.has(variant):
		return
	var info: Dictionary = VARIANTS[variant]
	enemy_id = info["enemy_id"]
	max_health = info["hp"]
	attack_damage = info["damage"]
	move_speed = info["speed"]
	drop_item_id = info["drop"]
	drop_item_chance = info["chance"]
	drop_item_amount = info["amount"]
	_slam = info.get("slam", {})
	_behavior = str(info.get("behavior", ""))
	_ring = info.get("ring", {})
	_ring_timer = 3.0
	_shards = info.get("shards_after_slam", {})
	# (2026-12-21) Có "title" (tinh anh, boss) thì hiện thanh máu lớn khi giao chiến (boss_bar.gd); "boss" như Thủ Lĩnh Slime.
	display_title = str(info.get("title", ""))
	if not display_title.is_empty():
		add_to_group("boss_bar")
	if bool(info.get("boss", false)):
		add_to_group("boss")
	_night_only = bool(info.get("night_only", false)) and not trial
	windup_time = float(info.get("windup", windup_time))
	_charges_per_attack = int(info.get("charges", 1))
	_rewindup = float(info.get("rewindup", 0.45))
	if info.has("respawn"):
		respawn_seconds = float(info["respawn"])
	attack_cooldown = float(info.get("cooldown", attack_cooldown))
	_slam_timer = SLAM_FIRST_DELAY
	COLOR_NORMAL = info["color"]
	var size: float = info["size"]
	var body: float = info.get("body", size)
	_body_size = body
	SCALE_NORMAL = SCALE_NORMAL * size
	var col := get_node_or_null("CollisionShape2D") as Node2D
	if col:
		col.scale = Vector2(body, body)
	if health_bar:
		health_bar.position.y -= 6.0 * (size - 1.0)

@onready var sprite_2d: Sprite2D = $Sprite2D
@onready var health_bar: ProgressBar = $HealthBar
@onready var status_effect: StatusEffectComponent = get_node_or_null("StatusEffectComponent")

var player_ref: Node2D = null

# Quái đột kích: không thấy người chơi thì đi phá công trình gần nhất.
const RAID_BUILDING_DAMAGE: float = 5.0
const RAID_ATTACK_RANGE: float = 22.0
const RAID_RETARGET_SECONDS: float = 0.5
var raid_mode: bool = false
# (2026-12-27) Quái săn đêm Kuro (kuro_night.gd): đuổi người chơi từ xa, bị công trình nào chắn thì phá công trình đó.
var hunter: bool = false
var _raid_target: Node2D = null
var _raid_retarget_timer: float = 0.0

# (2026-12-20) Đàn quái di cư (monster_migration.gd): đi theo các điểm này khi không đuổi người chơi.
var migrate_path: PackedVector2Array = PackedVector2Array()

func is_migrating() -> bool:
	return not migrate_path.is_empty()

func _process_migrate() -> Vector2:
	while not migrate_path.is_empty() and global_position.distance_to(migrate_path[0]) < 8.0:
		migrate_path.remove_at(0)
	if migrate_path.is_empty():
		return Vector2.ZERO
	var direction := (migrate_path[0] - global_position).normalized()
	if sprite_2d and direction.x != 0.0:
		sprite_2d.flip_h = direction.x < 0.0
	return direction * move_speed * 0.6

func enable_raid_mode() -> void:
	raid_mode = true
	add_to_group("raiders")

func _ready() -> void:
	add_to_group("enemies")
	# Công trình (BaseBuilding.GATE_COLLISION_LAYER, lớp 5) chỉ chặn quái.
	set_collision_mask_value(5, true)
	if persistent_id == StringName():
		persistent_id = StringName("%s:%s" % [str(region_id), str(get_path())])
	_apply_variant()
	_setup_sheet()
	_home_position = global_position
	current_health = max_health
	if sprite_2d:
		sprite_2d.modulate = COLOR_NORMAL
		sprite_2d.scale = SCALE_NORMAL

	if health_bar:
		health_bar.max_value = max_health
		health_bar.value = current_health
		health_bar.visible = false

	player_ref = get_tree().get_first_node_in_group("player")
	if not player_ref:
		player_ref = get_parent().get_node_or_null("Player")

func _physics_process(delta: float) -> void:
	if is_dead:
		_try_respawn()
		return
	if _night_only and _update_night_only():
		return
	_update_anim(delta)

	# Hồi chiêu đòn đánh
	if attack_timer > 0.0:
		attack_timer -= delta
	if not _ring.is_empty():
		_ring_timer = maxf(0.0, _ring_timer - delta)
		if _ring_windup > 0.0:
			_ring_windup -= delta
			queue_redraw()
			if _ring_windup <= 0.0:
				_fire_ring()
				_enter_recovery()
	if not _slam.is_empty():
		_slam_timer = maxf(0.0, _slam_timer - delta)
		if _slam_flash > 0.0:
			_slam_flash = maxf(0.0, _slam_flash - delta)
			queue_redraw()

	# Giảm dần lực đẩy lùi
	knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, knockback_decay * delta)

	# Kiểm tra hiệu ứng khống chế cứng (Bão Phong R)
	if status_effect and not status_effect.can_act():
		if current_state == State.WINDUP or current_state == State.LUNGE:
			current_state = State.CHASE
			if sprite_2d:
				sprite_2d.modulate = COLOR_NORMAL
				sprite_2d.scale = SCALE_NORMAL

		# Triệt tiêu lực đẩy lùi để lực hút lốc xoáy chiếm ưu thế hoàn toàn
		knockback_velocity = Vector2.ZERO

		# Khi bị khống chế cứng: Không thể tự di chuyển hoặc tấn công, bị hút dồn thẳng vào tâm lốc
		velocity = status_effect.get_pull_velocity()
		move_and_slide()
		return

	# Tìm người chơi nếu chưa có
	if not is_instance_valid(player_ref):
		player_ref = get_tree().get_first_node_in_group("player")
		if not player_ref:
			player_ref = get_parent().get_node_or_null("Player")

	var target_vel: Vector2 = Vector2.ZERO

	match current_state:
		State.IDLE, State.CHASE:
			target_vel = _process_chase()

		State.WINDUP:
			# Đang gồng cảnh báo cắn: đứng yên tuyệt đối, không đẩy vào người chơi
			target_vel = Vector2.ZERO
			state_timer -= delta
			if _behavior == "charger":
				queue_redraw()
			if state_timer <= 0.0:
				match _behavior:
					"spitter":
						_spit()
						_enter_recovery()
					"charger":
						_start_charge()
					_:
						_execute_lunge()

		State.LUNGE:
			# Đang trong tích tắc phóng tới cắn (Nhím đá: đang lăn)
			target_vel = _charge_velocity if _behavior == "charger" else Vector2.ZERO
			state_timer -= delta
			var chain_done := true
			if state_timer <= 0.0 and _behavior == "charger":
				chain_done = _chain_next_charge()
			if state_timer <= 0.0 and chain_done:
				_enter_recovery()

		State.SLAM:
			# Gồng dậm đất: đứng yên, không bị ngắt đòn
			target_vel = Vector2.ZERO
			state_timer -= delta
			queue_redraw()
			if state_timer <= 0.0:
				_execute_slam()
				_enter_recovery()

		State.RECOVERY:
			# Khựng lại sau đòn cắn
			target_vel = Vector2.ZERO
			state_timer -= delta
			if state_timer <= 0.0:
				current_state = State.CHASE
				if sprite_2d:
					sprite_2d.modulate = COLOR_NORMAL
					sprite_2d.scale = SCALE_NORMAL

	# (2026-12-20) Bão (weather.gd) làm quái chậm như người chơi.
	var weather := get_tree().get_first_node_in_group("weather")
	if weather:
		target_vel *= float(weather.call("get_monster_speed_multiplier"))
	var pull := status_effect.get_pull_velocity() if status_effect else Vector2.ZERO
	velocity = target_vel + knockback_velocity + pull
	move_and_slide()
	if _behavior == "charger" and current_state == State.LUNGE:
		_update_charge()
	if raid_mode:
		_check_fence_block()

# Xử lý trạng thái đuổi theo người chơi
func _process_chase() -> Vector2:
	if hunter and is_instance_valid(_raid_target) and is_instance_valid(player_ref) and _distance_to_building(_raid_target) <= RAID_ATTACK_RANGE and global_position.distance_to(player_ref.global_position) > attack_range:
		return _process_raid()
	if raid_mode and (not is_instance_valid(player_ref) or player_ref.get("is_dead") or global_position.distance_to(player_ref.global_position) > aggro_range):
		return _process_raid()
	if not is_instance_valid(player_ref) or player_ref.get("is_dead"):
		current_state = State.IDLE
		return _process_migrate()

	var dist_to_player: float = global_position.distance_to(player_ref.global_position)
	var dir_to_player: Vector2 = (player_ref.global_position - global_position).normalized()

	if leash_radius > 0.0 and player_ref.global_position.distance_to(_home_position) > leash_radius:
		current_state = State.IDLE
		var to_home := _home_position - global_position
		return to_home.normalized() * move_speed if to_home.length() > 6.0 else Vector2.ZERO
	if dist_to_player <= aggro_range:
		current_state = State.CHASE

		# Lật sprite theo hướng người chơi
		if sprite_2d and dir_to_player.x != 0.0:
			sprite_2d.flip_h = (dir_to_player.x < 0.0)

		if _behavior == "spitter":
			return _chase_spitter(dist_to_player, dir_to_player)
		var charge_min := float(_slam["range"]) if not _slam.is_empty() else attack_range
		if _behavior == "charger" and dist_to_player <= CHARGE_RANGE and dist_to_player > charge_min and attack_timer <= 0.0:
			_charges_left = _charges_per_attack
			_start_windup(dir_to_player)
			return Vector2.ZERO
		if _behavior == "bat" and dist_to_player > attack_range:
			_bat_time += get_physics_process_delta_time()
			var side := Vector2(-dir_to_player.y, dir_to_player.x) * sin(_bat_time * 6.0) * 0.7
			return (dir_to_player + side) * move_speed

		# Tinh anh có đòn vòng: người chơi trong tầm mà chưa sát bên thì gồng phun vòng.
		if not _ring.is_empty() and _ring_timer <= 0.0 and dist_to_player <= float(_ring["range"]) and dist_to_player > float(_slam.get("range", 0.0)):
			_start_ring()
			return Vector2.ZERO

		# Tinh anh: tới gần thì dậm đất (ưu tiên hơn cắn)
		if not _slam.is_empty() and _slam_timer <= 0.0 and dist_to_player <= float(_slam["range"]):
			start_slam()
			return Vector2.ZERO

		# Nếu đủ điều kiện tấn công -> Bắt đầu giai đoạn báo hiệu (Wind-up)
		if dist_to_player <= attack_range and attack_timer <= 0.0:
			_start_windup(dir_to_player)
			return Vector2.ZERO

		# Di chuyển nếu chưa tới khoảng cách dừng (tránh đè dính người chơi)
		if dist_to_player > stop_distance:
			var effective_speed: float = move_speed
			if status_effect:
				effective_speed *= status_effect.get_speed_multiplier()
			return dir_to_player * effective_speed
		else:
			return Vector2.ZERO
	else:
		current_state = State.IDLE
		return _process_migrate()

# --- Kiểu đánh của các loài mới (2026-12-21) ---

# Nấm phun: quá gần thì lùi, trong tầm thì gồng phun, xa thì nhích tới.
func _chase_spitter(dist: float, dir: Vector2) -> Vector2:
	if dist < SPIT_KEEP_AWAY:
		return -dir * move_speed
	if dist <= SPIT_RANGE and attack_timer <= 0.0:
		_start_windup(dir)
		return Vector2.ZERO
	return dir * move_speed if dist > SPIT_RANGE * 0.85 else Vector2.ZERO

func _spit() -> void:
	_sfx(&"spit")
	var spore := Node2D.new()
	spore.set_script(SPORE_SCRIPT)
	var aim := attack_target_dir
	if is_instance_valid(player_ref):
		aim = (player_ref.global_position + Vector2(0, -6) - global_position).normalized()
	spore.set("direction", aim)
	spore.set("damage", attack_damage * _night_damage_mult())
	spore.position = global_position + aim * 8.0
	get_parent().add_child(spore)

func _start_charge() -> void:
	_sfx(&"roll")
	current_state = State.LUNGE
	state_timer = CHARGE_SECONDS
	_charge_velocity = attack_target_dir * CHARGE_SPEED
	_charge_hit = false
	queue_redraw()

# Đang lăn: trúng người chơi một lần; đâm tường thì dừng và choáng lâu hơn.
func _update_charge() -> void:
	if not _charge_hit and is_instance_valid(player_ref) and player_ref.has_method("take_damage") and not player_ref.get("is_dead"):
		if global_position.distance_to(player_ref.global_position) <= CHARGE_HIT_RADIUS * maxf(1.0, _body_size * 0.8):
			_charge_hit = true
			player_ref.take_damage(attack_damage * _night_damage_mult())
	if get_slide_collision_count() > 0 and get_real_velocity().length() < CHARGE_SPEED * 0.3:
		_charge_velocity = Vector2.ZERO
		_charges_left = 0
		_enter_recovery()
		state_timer = CHARGE_STUN_SECONDS

# Nhím Đá Chúa: còn lượt lăn thì gồng ngắn, ngắm lại người chơi rồi lăn tiếp. Trả true khi hết lượt.
func _start_ring() -> void:
	_sfx(&"windup")
	_ring_timer = float(_ring["cooldown"])
	_ring_windup = float(_ring["windup"])
	current_state = State.WINDUP
	state_timer = 999.0 # vòng tự kết thúc theo _ring_windup
	if sprite_2d:
		sprite_2d.modulate = COLOR_WINDUP
		var tween := create_tween()
		tween.tween_property(sprite_2d, "scale", _squash(Vector2(0.85, 1.25)), _ring_windup)
	queue_redraw()

func is_ring_windup() -> bool:
	return _ring_windup > 0.0

func _fire_ring() -> void:
	_sfx(&"spit")
	_ring_windup = 0.0
	_fire_projectiles(str(_ring["kind"]), int(_ring["count"]), attack_damage * float(_ring["damage_mult"]), 100.0, 2.0)

# Bắn count viên ra đều mọi phía (viên đầu lệch ngẫu nhiên để không lặp y hệt).
func _fire_projectiles(kind: String, count: int, damage: float, speed: float, slow_seconds: float) -> void:
	var offset := randf() * TAU
	for i in count:
		var dir := Vector2.from_angle(offset + TAU * i / float(count))
		var shot := Node2D.new()
		shot.set_script(SPORE_SCRIPT)
		shot.set("direction", dir)
		shot.set("speed", speed)
		shot.set("damage", damage * _night_damage_mult())
		shot.set("kind", kind)
		shot.set("slow_seconds", slow_seconds)
		shot.set("life", 1.6)
		shot.position = global_position + dir * 12.0
		get_parent().add_child(shot)

func _chain_next_charge() -> bool:
	_charges_left -= 1
	if _charges_left <= 0 or not is_instance_valid(player_ref) or player_ref.get("is_dead"):
		_charges_left = 0
		return true
	_charge_velocity = Vector2.ZERO
	var dir := (player_ref.global_position - global_position).normalized()
	current_state = State.WINDUP
	state_timer = _rewindup
	attack_target_dir = dir if dir != Vector2.ZERO else attack_target_dir
	queue_redraw()
	return false

func get_charges_left() -> int:
	return _charges_left

func is_charging() -> bool:
	return _behavior == "charger" and current_state == State.LUNGE

# Dơi đêm: ban ngày ẩn hẳn (không va chạm, không nằm trong nhóm enemies). Trả true khi đang ẩn.
func _update_night_only() -> bool:
	var day_night := get_tree().get_first_node_in_group("day_night")
	var night: bool = day_night != null and bool(day_night.call("is_night"))
	if night == not _hidden_by_day:
		return _hidden_by_day
	_hidden_by_day = not night
	visible = night
	var col := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col:
		col.set_deferred("disabled", not night)
	if night:
		add_to_group("enemies")
	else:
		remove_from_group("enemies")
		current_state = State.IDLE
		global_position = _home_position
		current_health = max_health
		if health_bar:
			health_bar.value = current_health
			health_bar.visible = false
	return _hidden_by_day

func is_hidden_by_day() -> bool:
	return _hidden_by_day

func _process_raid() -> Vector2:
	_raid_retarget_timer -= get_physics_process_delta_time()
	# Đang phá hàng rào chặn đường thì phá tới khi rào sập.
	var breaking_fence: bool = is_instance_valid(_raid_target) and _raid_target.get("building_type_id") in BaseBuilding.BARRIER_TYPES
	if not is_instance_valid(_raid_target) or (_raid_retarget_timer <= 0.0 and not breaking_fence):
		_raid_retarget_timer = RAID_RETARGET_SECONDS
		_raid_target = _find_nearest_building()
	if not is_instance_valid(_raid_target):
		current_state = State.IDLE
		return Vector2.ZERO
	current_state = State.CHASE
	if _distance_to_building(_raid_target) <= RAID_ATTACK_RANGE:
		if attack_timer <= 0.0:
			attack_timer = attack_cooldown
			_raid_target.call("take_damage", RAID_BUILDING_DAMAGE)
		return Vector2.ZERO
	var direction := (_raid_target.global_position - global_position).normalized()
	if sprite_2d and direction.x != 0.0:
		sprite_2d.flip_h = direction.x < 0.0
	var effective_speed: float = move_speed
	if status_effect:
		effective_speed *= status_effect.get_speed_multiplier()
	return direction * effective_speed

func _find_nearest_building() -> Node2D:
	var best: Node2D = null
	var best_distance := INF
	for candidate in get_tree().get_nodes_in_group("placed_buildings"):
		var building := candidate as Node2D
		# Hàng rào, tường đá không phải mục tiêu; quái chỉ phá khi bị chặn đường.
		if building and not (building.get("building_type_id") in BaseBuilding.BARRIER_TYPES) and _distance_to_building(building) < best_distance:
			best = building
			best_distance = _distance_to_building(building)
	return best

func _distance_to_building(building: Node2D) -> float:
	var half: Vector2 = (building.call("get_footprint") as Vector2) * 0.5
	return global_position.distance_to(global_position.clamp(building.global_position - half, building.global_position + half))

func start_slam() -> void:
	_sfx(&"windup")
	current_state = State.SLAM
	state_timer = float(_slam["windup"])
	_slam_timer = float(_slam["cooldown"])
	if sprite_2d:
		sprite_2d.modulate = COLOR_WINDUP
		var tween := create_tween()
		tween.tween_property(sprite_2d, "scale", _squash(Vector2(1.2, 0.7)), state_timer)
	queue_redraw()

# Trúng mọi thứ trong vòng tròn quanh mình lúc dậm; người chơi đang lướt né thì miễn (I-frame trong player).
func _execute_slam() -> void:
	_sfx(&"slam")
	_slam_flash = 0.25
	if not _shards.is_empty():
		_fire_projectiles("shard", int(_shards["count"]), attack_damage * float(_shards["damage_mult"]), float(_shards["speed"]), 0.0)
	queue_redraw()
	if is_instance_valid(player_ref) and player_ref.has_method("take_damage") and not player_ref.get("is_dead"):
		if global_position.distance_to(player_ref.global_position) <= float(_slam["radius"]):
			player_ref.take_damage(attack_damage * float(_slam["damage_mult"]) * _night_damage_mult())

func _draw() -> void:
	if _ring_windup > 0.0 and not is_dead:
		# Báo trước đòn vòng: các tia xanh ngắn toả ra, dài dần.
		var progress := 1.0 - clampf(_ring_windup / float(_ring["windup"]), 0.0, 1.0)
		for i in int(_ring["count"]):
			var dir := Vector2.from_angle(TAU * i / float(_ring["count"]))
			draw_line(dir * 10.0, dir * (10.0 + 22.0 * progress), Color(0.6, 0.85, 1.0, 0.8) if str(_ring["kind"]) == "ice" else Color(0.6, 0.9, 0.35, 0.7), 2.0)
	if _behavior == "charger" and current_state == State.WINDUP and _ring_windup <= 0.0 and not is_dead:
		# Vạch báo hướng lăn: dài dần theo thời gian gồng.
		var full := _rewindup if _charges_left < _charges_per_attack and _charges_left > 0 else windup_time
		var progress := 1.0 - clampf(state_timer / full, 0.0, 1.0)
		var end := attack_target_dir * CHARGE_SPEED * CHARGE_SECONDS
		draw_line(Vector2.ZERO, end, Color(TELEGRAPH_COLOR, 0.25), 10.0)
		draw_line(Vector2.ZERO, end * progress, Color(TELEGRAPH_COLOR, 0.6), 10.0)
		return
	if _slam.is_empty():
		return
	var radius := float(_slam["radius"])
	if current_state == State.SLAM and not is_dead:
		# Vòng báo trước: viền đỏ cố định, phần tô lớn dần tới lúc dậm.
		var progress := 1.0 - clampf(state_timer / float(_slam["windup"]), 0.0, 1.0)
		draw_circle(Vector2.ZERO, radius, Color(SLAM_COLOR, 0.12))
		draw_circle(Vector2.ZERO, radius * progress, Color(SLAM_COLOR, 0.22))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(SLAM_COLOR, 0.85), 1.5)
	elif _slam_flash > 0.0:
		draw_arc(Vector2.ZERO, radius * (1.0 - _slam_flash), 0.0, TAU, 48, Color(1, 0.9, 0.6, _slam_flash * 3.0), 2.0)
		# (2026-12-19) Vết nứt toả ra và mảnh đá văng lúc dậm.
		var t := 1.0 - _slam_flash / 0.25
		var crack := Color(0.22, 0.16, 0.12, 0.8 * (1.0 - t))
		var chip := Color(0.55, 0.5, 0.45, 1.0 - t)
		for i in 8:
			var a := TAU * i / 8.0 + 0.3 * (i % 2)
			var dir := Vector2.from_angle(a)
			var bend := dir.rotated(0.35 if i % 2 == 0 else -0.35)
			var p1 := dir * radius * 0.25
			var p2 := p1 + dir * radius * 0.3
			var p3 := p2 + bend * radius * 0.25
			draw_polyline(PackedVector2Array([p1, p2, p3]), crack, 1.0)
			var c := dir.rotated(0.4) * radius * (0.3 + 0.6 * t) + Vector2(0, -10.0 * sin(PI * t))
			draw_rect(Rect2(c - Vector2(1, 1), Vector2(2, 2)), chip)

# Giai đoạn 1: Báo hiệu trước đòn đánh (Wind-up / Telegraph)
func _start_windup(target_dir: Vector2) -> void:
	if _behavior == "charger":
		_sfx(&"windup")
	current_state = State.WINDUP
	state_timer = windup_time
	attack_target_dir = target_dir

	# Hiệu ứng báo hiệu rõ ràng: Slime co dẹp người xuống và chuyển sang màu cam đỏ
	if sprite_2d:
		sprite_2d.modulate = COLOR_WINDUP
		var tween := create_tween()
		tween.tween_property(sprite_2d, "scale", _squash(Vector2(1.27, 0.61)), windup_time)

# Giai đoạn 2: Phóng tới chồm cắn (Lunge)
func _execute_lunge() -> void:
	current_state = State.LUNGE
	state_timer = 0.15 # Thời gian phóng

	# Tạo lực phóng chồm tới theo hướng đã nhắm
	knockback_velocity = attack_target_dir * lunge_speed

	# Kéo dãn cơ thể khi phóng
	if sprite_2d:
		var tween := create_tween()
		tween.tween_property(sprite_2d, "scale", _squash(Vector2(0.82, 1.33)), 0.08)

	# Kiểm tra cự ly tại thời điểm cắn
	if is_instance_valid(player_ref):
		var current_dist: float = global_position.distance_to(player_ref.global_position)
		if current_dist <= hit_radius:
			# Nếu người chơi không né hoặc né trượt -> Nhận sát thương
			# Nếu người chơi đang trong thời gian né (Space) -> player.take_damage sẽ tự miễn sát thương (I-frame)
			if player_ref.has_method("take_damage"):
				player_ref.take_damage(attack_damage * _night_damage_mult())
		# Nếu current_dist > hit_radius -> Người chơi đã né ra xa -> Slime cắn trúng không khí!

# Giai đoạn 3: Khựng lại sau đòn cắn (Recovery)
func _enter_recovery() -> void:
	current_state = State.RECOVERY
	state_timer = recovery_time
	attack_timer = attack_cooldown

	if sprite_2d:
		var tween := create_tween()
		tween.tween_property(sprite_2d, "scale", SCALE_NORMAL, 0.15)
		tween.tween_property(sprite_2d, "modulate", COLOR_NORMAL, 0.15)

# Nhận sát thương từ người chơi
# (2026-12-20) Ban đêm quái gây sát thương mạnh hơn (day_night.gd).
func _night_damage_mult() -> float:
	var day_night := get_tree().get_first_node_in_group("day_night")
	var status := get_node_or_null("StatusEffectComponent")
	return (float(day_night.call("get_enemy_damage_multiplier")) if day_night and not trial else 1.0) * (float(status.call("get_damage_dealt_multiplier")) if status else 1.0)

# (2026-12-21) Tiếng đòn: chỉ kêu khi quái ở gần người chơi (trong màn hình), tránh ồn từ xa.
func _sfx(id: StringName) -> void:
	if not is_instance_valid(player_ref) or global_position.distance_to(player_ref.global_position) > 320.0:
		return
	var audio := get_node_or_null("/root/AudioManager")
	if audio:
		# Boss sắp ra chiêu lớn thì gầm trầm thay cho tiếng gồng thường.
		audio.play_sfx(&"boss_roar" if id == &"windup" and is_in_group("boss") else id)

func take_damage(amount: float, hit_dir: Vector2 = Vector2.ZERO) -> void:
	if is_dead:
		return

	var status := get_node_or_null("StatusEffectComponent")
	if status:
		amount *= float(status.call("get_damage_taken_multiplier"))
	var day_night := get_tree().get_first_node_in_group("day_night")
	if day_night and not trial:
		amount /= float(day_night.call("get_enemy_toughness"))
	DamageNumber.spawn(self, minf(amount, current_health), "enemy")
	current_health = maxf(0.0, current_health - amount)
	health_changed.emit(current_health, max_health)
	var audio := get_node_or_null("/root/AudioManager")
	if audio:
		audio.play_sfx(&"hit")

	# Cập nhật thanh máu trên đầu
	if health_bar:
		health_bar.visible = true
		health_bar.value = current_health

	# Đẩy lùi khi trúng kiếm
	if hit_dir != Vector2.ZERO:
		knockback_velocity = hit_dir * 130.0

	# Bị ngắt đòn nếu đang gồng (stagger)
	if current_state == State.WINDUP:
		current_state = State.RECOVERY
		state_timer = 0.2
		attack_timer = 0.6
		if sprite_2d:
			sprite_2d.scale = SCALE_NORMAL
			sprite_2d.modulate = COLOR_NORMAL

	# Hiệu ứng chớp đỏ khi trúng đòn
	if sprite_2d:
		sprite_2d.modulate = Color(1.0, 0.35, 0.35, 1.0)
		var tween := create_tween()
		tween.tween_property(sprite_2d, "modulate", COLOR_NORMAL, 0.12)

	if current_health <= 0.0:
		_die()

func assign_persistent_spawn_id(id: StringName) -> bool:
	if id == StringName():
		push_warning("Slime cần persistent_id hợp lệ trước khi được thêm vào world.")
		return false
	persistent_id = id
	is_runtime_spawn = true
	return true

func get_persistence_data(scene_root: Node) -> Dictionary:
	return {
		"persistent_id": str(persistent_id),
		"region_id": str(region_id),
		"enemy_type_id": str(enemy_id),
		"variant": str(variant),
		"scene_path": scene_file_path,
		"parent_path": str(scene_root.get_path_to(get_parent())),
		"node_name": str(name),
		"runtime_spawn": is_runtime_spawn,
		"position_x": global_position.x,
		"position_y": global_position.y,
		"home_x": _home_position.x,
		"home_y": _home_position.y,
		"current_hp": current_health,
		"is_alive": not is_dead,
		"raid_mode": raid_mode,
		"max_hp": max_health,
		"dead_at": dead_at,
		"attack_damage": attack_damage
	}

func restore_persistence_data(data: Dictionary) -> void:
	if bool(data.get("raid_mode", false)):
		enable_raid_mode()
	# Quái đột kích có máu/sát thương tăng theo quy mô căn cứ; save cũ không có thì giữ mặc định.
	if data.has("max_hp"):
		max_health = maxf(1.0, float(data["max_hp"]))
	if data.has("attack_damage"):
		attack_damage = float(data["attack_damage"])
	current_health = clampf(float(data.get("current_hp", max_health)), 0.0, max_health)
	is_dead = not bool(data.get("is_alive", true)) or current_health <= 0.0
	# Save cũ không có giờ chết thì tính từ lúc nạp.
	dead_at = float(data.get("dead_at", -1.0)) if is_dead else -1.0
	if is_dead and dead_at < 0.0:
		dead_at = _clock_now()
	# (2026-12-27) Quái đặt sẵn đã được dời chỗ so với lúc lưu (save cũ) thì đứng ở chỗ mới.
	var saved_home := Vector2(float(data.get("home_x", INF)), float(data.get("home_y", INF)))
	if is_runtime_spawn or raid_mode or saved_home.is_equal_approx(_home_position):
		global_position = Vector2(float(data.get("position_x", global_position.x)), float(data.get("position_y", global_position.y)))
	else:
		global_position = _home_position
	current_state = State.IDLE
	state_timer = 0.0
	attack_timer = 0.0
	velocity = Vector2.ZERO
	knockback_velocity = Vector2.ZERO
	if health_bar:
		health_bar.max_value = max_health
		health_bar.value = current_health
		health_bar.visible = not is_dead and current_health < max_health
	var col := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col:
		col.set_deferred("disabled", is_dead)
	visible = not is_dead
	if sprite_2d and not is_dead:
		sprite_2d.modulate = COLOR_NORMAL
		sprite_2d.scale = SCALE_NORMAL

func can_respawn() -> bool:
	return respawn_seconds > 0.0 and not raid_mode and not is_runtime_spawn

func _clock_now() -> float:
	var clock := get_node_or_null("/root/WorldClock")
	return float(clock.get_time()) if clock else 0.0

func _try_respawn() -> void:
	if not can_respawn() or dead_at < 0.0 or _clock_now() - dead_at < respawn_seconds:
		return
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player and player.global_position.distance_to(_home_position) < RESPAWN_MIN_PLAYER_DISTANCE:
		return
	respawn()

# Hồi sinh đầy máu tại chỗ đặt ban đầu.
func respawn() -> void:
	_hidden_by_day = false # Dơi đêm: xét lại ngày/đêm ở khung sau
	is_dead = false
	dead_at = -1.0
	_slam_timer = SLAM_FIRST_DELAY
	queue_redraw()
	current_health = max_health
	global_position = _home_position
	current_state = State.IDLE
	state_timer = 0.0
	attack_timer = 0.0
	velocity = Vector2.ZERO
	knockback_velocity = Vector2.ZERO
	visible = true
	var col := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col:
		col.set_deferred("disabled", false)
	if sprite_2d:
		sprite_2d.modulate = COLOR_NORMAL
		sprite_2d.scale = SCALE_NORMAL
	if health_bar:
		health_bar.max_value = max_health
		health_bar.value = current_health
		health_bar.visible = false

func _die() -> void:
	if is_dead:
		return
	is_dead = true
	_ring_windup = 0.0
	dead_at = _clock_now()
	queue_redraw()
	died.emit()

	# Phát sự kiện hạ gục quái qua EventBus (đúng 1 lần)
	var event_bus = get_node_or_null("/root/EventBus")
	if trial:
		var trial_audio := get_node_or_null("/root/AudioManager")
		if trial_audio:
			trial_audio.play_sfx(&"enemy_die")
	elif event_bus and event_bus.has_signal("enemy_defeated"):
		event_bus.enemy_defeated.emit(enemy_id, region_id)

	# Rơi chiến lợi phẩm thử nghiệm xuống mặt đất (thủ công nhặt bằng phím F)
	if not trial:
		_spawn_loot()
	# (2026-12-21) Giọt văng màu thân quái; boss chết thì rung màn hình nhẹ.
	var burst_color := Color(0.35, 0.8, 0.4) # slime thường
	if VARIANTS.has(variant):
		burst_color = VARIANTS[variant]["color"]
	elif str(enemy_id).begins_with("wolf"):
		burst_color = Color(0.5, 0.5, 0.56)
	DeathBurst.spawn(self, burst_color, _body_size)
	if is_in_group("boss") and is_instance_valid(player_ref) and player_ref.has_method("_shake_camera"):
		player_ref.call("_shake_camera", 5.0, 0.35)

	if status_effect:
		status_effect.remove_hard_cc()
		status_effect.remove_slow()
	if health_bar:
		health_bar.visible = false

	var col := get_node_or_null("CollisionShape2D")
	if col:
		col.set_deferred("disabled", true)

	if sprite_2d:
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(sprite_2d, "scale", SCALE_NORMAL * Vector2(1.27, 0.11), 0.2)
		tween.tween_property(sprite_2d, "modulate:a", 0.0, 0.22)
		tween.finished.connect(_on_death_animation_finished)
	else:
		_on_death_animation_finished()

func _on_death_animation_finished() -> void:
	visible = false
	# Quái đột kích không cần giữ lại sau khi chết, tránh save phình theo số đợt.
	if raid_mode or trial:
		queue_free()

func _spawn_loot() -> void:
	if not pickup_scene:
		return

	var scene_root: Node = get_tree().current_scene
	if not scene_root:
		scene_root = get_parent()
	if not scene_root:
		return

	if drop_item_id != StringName():
		if randf() < drop_item_chance:
			var drop: Node2D = pickup_scene.instantiate() as Node2D
			drop.set("item_id", drop_item_id)
			drop.set("amount", drop_item_amount)
			drop.global_position = global_position + Vector2(randf_range(-8.0, 8.0), randf_range(-8.0, 8.0))
			scene_root.call_deferred("add_child", drop)
		return

	# Tỷ lệ rơi Gel Slime (70%)
	if randf() < gel_drop_chance:
		var p1: Node2D = pickup_scene.instantiate() as Node2D
		if p1:
			p1.set("item_id", &"slime_gel")
			p1.set("amount", 1 if randf() < 0.65 else 2)
			var offset := Vector2(randf_range(-10.0, 10.0), randf_range(-10.0, 10.0))
			p1.global_position = global_position + offset
			scene_root.call_deferred("add_child", p1)

	# Tỷ lệ rơi Tinh thể Phong (10%)
	if randf() < crystal_drop_chance:
		var p2: Node2D = pickup_scene.instantiate() as Node2D
		if p2:
			p2.set("item_id", &"wind_crystal")
			p2.set("amount", 1)
			var offset := Vector2(randf_range(-12.0, 12.0), randf_range(-12.0, 12.0))
			p2.global_position = global_position + offset
			scene_root.call_deferred("add_child", p2)


# Bị hàng rào chặn khi đang đi phá căn cứ thì quay sang phá rào.
func _check_fence_block() -> void:
	for i in get_slide_collision_count():
		var collider := get_slide_collision(i).get_collider() as Node2D
		if collider and collider.is_in_group("placed_buildings") and (hunter or collider.get("building_type_id") in BaseBuilding.BARRIER_TYPES):
			_raid_target = collider
			return
