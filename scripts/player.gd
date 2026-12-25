extends CharacterBody2D

signal health_changed(current: float, maximum: float)
signal stamina_changed(current: float, maximum: float)
signal player_died

# Tốc độ di chuyển cơ bản và chạy nhanh
@export_group("Di chuyển")
@export var walk_speed: float = 110.0 # (2026-11-17) giảm từ 130 / 230 theo yêu cầu, đi khắp bản đồ quá nhanh
@export var run_speed: float = 195.0
@export var acceleration: float = 1200.0
@export var friction: float = 1200.0

# Cơ chế Né tránh (Dodge / Dash)
@export_group("Né tránh")
@export var dodge_speed: float = 320.0
@export var dodge_duration: float = 0.22
@export var dodge_cooldown: float = 0.7
@export var dodge_stamina_cost: float = 25.0

# (2026-11-24) Chuột phải: nhấn nhanh (nhả trước SPRINT_HOLD_DELAY) là lướt né, giữ là chạy.
const SPRINT_HOLD_DELAY: float = 0.25
# (2026-12-21) Nhấn lướt được nhớ trong DODGE_BUFFER giây: bấm hơi sớm lúc lướt còn hồi thì vẫn lướt khi hồi xong.
const DODGE_BUFFER: float = 0.2

# (2026-11-24) Nhảy (Space): đứng ở mép vách, quay mặt ra vách thì nhảy xuống tầng thấp hơn
# (lên tầng cao phải đi đèo); đứng sát suối hẹp 1 ô thì nhảy qua; chỗ khác chỉ bật tại chỗ.
@export_group("Nhảy")
@export var jump_duration: float = 0.32
@export var jump_height: float = 10.0
const JUMP_PROBE_CELLS: float = 3.5

# Cơ chế Thể lực (Stamina)
@export_group("Thể lực")
@export var max_stamina: float = 100.0
@export var sprint_stamina_cost: float = 12.0 # 12 điểm / giây
@export var stamina_regen_rate: float = 18.0    # 18 điểm / giây
const STAMINA_REGEN_BASE: float = 18.0
@export var stamina_regen_delay: float = 0.8   # 0.8 giây trễ trước khi hồi phục

# Cơ chế Chiến đấu (Combat & HP)
@export_group("Chiến đấu")
@export var max_health: float = 100.0
@export var attack_range: float = 34.0
@export var attack_arc_deg: float = 90.0
@export var attack_damage: float = 20.0
@export var attack_cooldown: float = 0.45

# (2026-12-01) Kiểu đánh thường theo loại vũ khí của người đang ra sân (docs/KINH_TE.md).
# scale nhân với attack_damage; hồi chiêu tính bằng giây.
const WEAPON_STYLES: Dictionary = {
	&"sword": {"cooldown": 0.45, "scale": 1.0},
	&"hammer": {"cooldown": 0.9, "scale": 1.8, "radius": 28.0, "reach": 15.0, "knockback": 260.0},
	&"bow": {"cooldown": 0.6, "scale": 0.8, "range": 220.0, "speed": 360.0},
	&"magic": {"cooldown": 0.8, "scale": 1.0, "range": 200.0, "speed": 170.0, "radius": 17.0},
	# (2026-12-01) Thương (Lính canh): đâm thẳng theo hướng chuột, trúng mọi quái trong dải dài 56 rộng 13 (2026-12-21: dài hơn kiếm ~1,5 lần, hồi 0,5 giây).
	&"spear": {"cooldown": 0.5, "scale": 1.2, "length": 56.0, "width": 13.0, "knockback": 120.0},
}
const HAMMER_COLOR := Color(0.95, 0.8, 0.5)
var weapon_type: StringName = &"sword"
var element_color: Color = Color(0.25, 0.95, 0.82)
var element: StringName = &"wind"

var current_health: float = 100.0
var stamina: float = 100.0
var stamina_regen_timer: float = 0.0

var is_dodging: bool = false
var dodge_timer: float = 0.0
var dodge_cooldown_timer: float = 0.0
var dodge_direction: Vector2 = Vector2.DOWN
const ATTACK_SFX := {&"hammer": &"swing_hammer", &"spear": &"swing_spear", &"bow": &"shoot_bow", &"magic": &"shoot_magic"} # kiếm: swing
const SKILL_DASH_SECONDS: float = 0.15
var _skill_dash_speed: float = 0.0 # > 0: đang lao bằng chiêu (Lướt Kiếm), không phải lướt né
var last_move_direction: Vector2 = Vector2.DOWN

var is_jumping: bool = false
var _sprint_hold: float = 0.0
var _rmb_down: bool = false
var _dodge_buffer: float = 0.0
var _jump_tween: Tween = null
var _jump_over_cliff: bool = false

var attack_cooldown_timer: float = 0.0
var is_dead: bool = false
var _damage_flash_tween: Tween = null

@onready var sprite_2d: Sprite2D = $Sprite2D
@onready var slash_effect: Node2D = get_node_or_null("SlashEffect")
const HIT_FLASH := preload("res://scripts/hit_flash.gd")
@onready var anim_ctrl: Node = get_node_or_null("AnimationController")
@onready var skill_comp: Node = get_node_or_null("SkillComponent")

var attack_anim_timer: float = 0.0
# (2026-12-21) Hướng đòn đánh gần nhất, cho hình vũ khí trên tay (held_weapon.gd).
var last_attack_dir: Vector2 = Vector2.RIGHT
var _default_sheet: Texture2D = null

func _ready() -> void:
	add_to_group("player")
	_setup_fallback_input_actions()

	if sprite_2d:
		sprite_2d.flip_h = false

	current_health = max_health
	stamina = max_stamina
	var held := Node2D.new()
	held.set_script(preload("res://scripts/held_weapon.gd"))
	add_child(held)

	health_changed.emit(current_health, max_health)
	stamina_changed.emit(stamina, max_stamina)

	var party := get_node_or_null("/root/PartyManager")
	if party:
		if skill_comp:
			skill_comp.skill_used.connect(Callable(party, "notify_combat_action").unbind(1))
			skill_comp.skill_used.connect(Callable(party, "notify_skill_used").unbind(1))
			skill_comp.skill_hit.connect(Callable(party, "notify_combat_action").unbind(3))
		party.call("bind_player", self)

func _unhandled_input(event: InputEvent) -> void:
	for slot in 3:
		if event.is_action_pressed("party_slot_%d" % (slot + 1)):
			get_viewport().set_input_as_handled()
			_request_party_switch(slot)
			return

func _request_party_switch(slot: int) -> void:
	var party := get_node_or_null("/root/PartyManager")
	if not party or is_dead or _is_ui_modal_open():
		return
	var result: Dictionary = party.call("try_switch", slot)
	if not str(result["reason"]).is_empty() and skill_comp:
		skill_comp.skill_feedback.emit(result["reason"])

# Nạp chỉ số của thành viên tổ đội vừa ra sân vào thân nhân vật duy nhất.
func apply_party_member(profile: Dictionary, health: float) -> void:
	max_health = float(profile["max_health"])
	attack_damage = float(profile["attack_damage"])
	weapon_type = StringName(profile.get("weapon_type", &"sword"))
	if not WEAPON_STYLES.has(weapon_type):
		weapon_type = &"sword"
	# Cây kỹ năng nhân vật chính: đánh nhanh hơn, thể lực hồi nhanh hơn (người khác 0).
	attack_cooldown = float(WEAPON_STYLES[weapon_type]["cooldown"]) * (1.0 - float(profile.get("attack_speed", 0.0)))
	stamina_regen_rate = STAMINA_REGEN_BASE * (1.0 + float(profile.get("stamina_regen", 0.0)))
	var party := get_node_or_null("/root/PartyManager")
	if party and party.ELEMENTS.has(profile.get("element", &"")):
		element_color = party.ELEMENTS[profile["element"]]["color"]
		element = StringName(profile["element"])
	current_health = clampf(health, 0.0, max_health)
	if sprite_2d:
		if _default_sheet == null:
			_default_sheet = sprite_2d.texture
		# Nhân vật có hình riêng (cùng bố cục 4x4) thì dùng hình đó, không nhuộm màu.
		var sheet_path := str(profile.get("sprite_sheet", ""))
		var own_sheet: Texture2D = load(sheet_path) as Texture2D if not sheet_path.is_empty() else null
		sprite_2d.texture = own_sheet if own_sheet else _default_sheet
		# Sheet 8 hướng cao gấp đôi sheet 4 hướng (4 cột x 8 hàng khung 160x170).
		sprite_2d.frame = 0
		sprite_2d.vframes = 8 if sprite_2d.texture.get_height() > sprite_2d.texture.get_width() * 1.5 else 4
		# self_modulate không đụng modulate mà animation và hiệu ứng trúng đòn đang dùng.
		var character_color: Color = profile["color"]
		sprite_2d.self_modulate = Color.WHITE if own_sheet else character_color.lerp(Color.WHITE, 0.35)
	health_changed.emit(current_health, max_health)

func _physics_process(delta: float) -> void:
	if slow_left > 0.0:
		slow_left = maxf(0.0, slow_left - delta)
	if is_dead:
		velocity = Vector2.ZERO
		move_and_slide()
		return
	if _is_storage_interaction_open():
		velocity = Vector2.ZERO
		move_and_slide()
		return

	# Cập nhật thời gian hồi chiêu né và tấn công
	if dodge_cooldown_timer > 0.0:
		dodge_cooldown_timer -= delta
	if attack_cooldown_timer > 0.0:
		attack_cooldown_timer -= delta
	if attack_anim_timer > 0.0:
		attack_anim_timer -= delta
		if attack_anim_timer <= 0.0 and anim_ctrl:
			anim_ctrl.end_attack()

	var input_direction := _get_input_direction()
	if input_direction != Vector2.ZERO:
		last_move_direction = input_direction

	# Kiểm tra tấn công bằng kiếm (Chuột trái) - Chặn khi đang mở bảng UI
	if not _is_ui_modal_open() and _is_attack_triggered() and attack_cooldown_timer <= 0.0 and not is_dodging:
		_perform_attack()

	# Chuột phải: nhấn nhanh là lướt né, giữ là chạy (2026-11-24; trước đây Space là lướt).
	_update_right_mouse(delta)
	if not _is_ui_modal_open() and _is_dodge_triggered() and not is_jumping:
		_start_dodge(input_direction)
	# Space: nhảy (xuống tầng thấp ở mép vách, hoặc bật tại chỗ).
	if not _is_ui_modal_open() and Input.is_action_just_pressed("jump") and not is_dodging:
		_start_jump(input_direction)

	var stamina_consumed := false

	if is_jumping and _jump_over_cliff:
		# Đang bay qua vách: vị trí do tween điều khiển, không va chạm.
		velocity = Vector2.ZERO
	elif is_dodging:
		# Đang thực hiện hành động né: di chuyển nhanh và miễn sát thương
		dodge_timer -= delta
		velocity = dodge_direction * (_skill_dash_speed if _skill_dash_speed > 0.0 else dodge_speed)

		# move_and_slide giữ đúng va chạm vật lý, không xuyên tường/vật cản
		move_and_slide()

		if dodge_timer <= 0.0:
			_end_dodge()
	else:
		# Di chuyển thông thường (Đi bộ / Chạy)
		var wants_to_sprint := _is_sprint_active() and input_direction != Vector2.ZERO
		var can_sprint := wants_to_sprint and stamina > 0.0

		var target_speed := walk_speed
		if can_sprint:
			target_speed = run_speed
			stamina = maxf(0.0, stamina - sprint_stamina_cost * delta)
			stamina_regen_timer = stamina_regen_delay
			stamina_consumed = true
			stamina_changed.emit(stamina, max_stamina)

		# (2026-12-01) Đang gồng R (Búa Nghiêm Túc) thì đi chậm.
		if skill_comp and skill_comp.has_method("get_move_speed_multiplier"):
			target_speed *= float(skill_comp.call("get_move_speed_multiplier"))
		if slow_left > 0.0:
			target_speed *= slow_multiplier
		# (2026-12-20) Bão làm chậm bước chân (weather.gd).
		var weather := get_tree().get_first_node_in_group("weather")
		if weather:
			target_speed *= float(weather.call("get_move_speed_multiplier"))
		if input_direction != Vector2.ZERO:
			var target_velocity := input_direction * target_speed
			velocity = velocity.move_toward(target_velocity, acceleration * delta)
		else:
			velocity = velocity.move_toward(Vector2.ZERO, friction * delta)

		move_and_slide()

		# Cập nhật animation di chuyển (Idle / Walk / Run) 4 hướng
		if anim_ctrl:
			anim_ctrl.update_movement_animation(velocity, can_sprint, input_direction)

	# Xử lý hồi phục thể lực nếu không tiêu hao
	if not stamina_consumed and not is_dodging:
		if stamina_regen_timer > 0.0:
			stamina_regen_timer -= delta
		elif stamina < max_stamina:
			stamina = minf(max_stamina, stamina + stamina_regen_rate * _fed_multiplier() * delta)
			stamina_changed.emit(stamina, max_stamina)
	# (2026-12-20) No bụng (Bánh mật hoa, InventoryManager.fed_time_left): tự hồi máu từ từ.
	if not is_dead and current_health < max_health and _fed_multiplier() > 1.0:
		current_health = minf(max_health, current_health + INVENTORY_SCRIPT_FOOD.FED_HEALTH_REGEN * delta)
		health_changed.emit(current_health, max_health)

const INVENTORY_SCRIPT_FOOD := preload("res://scripts/inventory_manager.gd")

func _fed_multiplier() -> float:
	var inventory := get_node_or_null("/root/InventoryManager")
	if inventory and inventory.has_method("fed_time_left") and float(inventory.call("fed_time_left")) > 0.0:
		return INVENTORY_SCRIPT_FOOD.FED_STAMINA_REGEN
	return 1.0

# Thực hiện đòn chém theo hướng con trỏ chuột
func _perform_attack() -> void:
	attack_cooldown_timer = attack_cooldown * (skill_comp.get_attack_cooldown_multiplier() if skill_comp else 1.0)
	var audio := get_node_or_null("/root/AudioManager")
	if audio:
		audio.play_sfx(ATTACK_SFX.get(weapon_type, &"swing"))

	var mouse_pos := get_global_mouse_position()
	var attack_dir := (mouse_pos - global_position).normalized()
	if attack_dir == Vector2.ZERO:
		attack_dir = last_move_direction

	var attack_angle := attack_dir.angle()
	last_attack_dir = attack_dir

	# Kích hoạt animation tấn công 4 hướng
	attack_anim_timer = 0.2
	if anim_ctrl:
		anim_ctrl.play_attack(attack_dir)

	var style: Dictionary = WEAPON_STYLES[weapon_type]
	var hit_damage: float = attack_damage * float(style["scale"]) * (skill_comp.get_outgoing_multiplier() if skill_comp else 1.0)
	match weapon_type:
		&"hammer":
			_hammer_attack(attack_dir, hit_damage, style)
			return
		&"spear":
			_spear_attack(attack_dir, hit_damage, style)
			return
		&"bow", &"magic":
			_shoot_projectile(attack_dir, hit_damage, style)
			return

	# Kích hoạt hiệu ứng quét kiếm
	if slash_effect and slash_effect.has_method("play"):
		slash_effect.play(attack_angle)
	if skill_comp:
		skill_comp.on_sword_swing(attack_dir)

	# Kiểm tra hình học hitbox: góc quét 90 độ, phạm vi 34px
	var half_arc_rad: float = deg_to_rad(attack_arc_deg / 2.0)
	_chop_trees(attack_dir, func(offset: Vector2) -> bool:
		return offset.length() <= attack_range + 10.0 and absf(attack_dir.angle_to(offset)) <= half_arc_rad)
	var enemies: Array[Node] = get_tree().get_nodes_in_group("enemies")

	# Danh sách bảo đảm mỗi mục tiêu chỉ nhận sát thương đúng 1 lần trong mỗi đòn
	var damaged_targets: Array[Node2D] = []

	for node in enemies:
		if not is_instance_valid(node) or not (node is Node2D):
			continue
		var enemy: Node2D = node as Node2D
		if enemy in damaged_targets or enemy.get("is_dead"):
			continue

		var dist: float = global_position.distance_to(enemy.global_position)
		# Bổ sung dung sai kích thước hitbox của quái (~10px, quái đã thu nhỏ)
		if dist <= (attack_range + 10.0):
			var to_enemy: Vector2 = (enemy.global_position - global_position).normalized()
			var angle_diff: float = absf(attack_dir.angle_to(to_enemy))

			if angle_diff <= half_arc_rad:
				damaged_targets.append(enemy)
				if enemy.has_method("take_damage"):
					enemy.take_damage(hit_damage, attack_dir)
					_spawn_hit_flash(enemy.global_position - to_enemy * 4.0, attack_dir)
					# Nạp +5 năng lượng nguyên tố khi chém trúng quái
					if skill_comp and skill_comp.has_method("on_sword_hit"):
						skill_comp.on_sword_hit(enemy)

# (2026-12-25) Đòn cận chiến trúng cây trang trí thì chặt cây (decor_trees.gd). in_reach nhận vị trí gốc cây so với người chém.
func _chop_trees(attack_dir: Vector2, in_reach: Callable) -> void:
	var decor_trees := get_tree().get_first_node_in_group("decor_trees")
	if decor_trees:
		for at: Vector2 in decor_trees.chop_near(global_position, attack_dir, in_reach):
			_spawn_hit_flash(at - (at - global_position).normalized() * 4.0, attack_dir)

# (2026-12-22) Lóe nhỏ ở chỗ kiếm chém trúng (hit_flash.gd), hơi lệch về phía người chém.
func _spawn_hit_flash(at: Vector2, attack_dir: Vector2) -> void:
	var flash: Node2D = HIT_FLASH.new()
	flash.set("direction", attack_dir)
	var parent := get_tree().current_scene if get_tree().current_scene else get_parent()
	parent.add_child(flash)
	flash.global_position = at

# Búa: đập vòng tròn trước mặt, trúng mọi quái trong vòng, đẩy lùi, rung màn hình nhẹ.
func _hammer_attack(attack_dir: Vector2, hit_damage: float, style: Dictionary) -> void:
	var center := global_position + attack_dir * float(style["reach"])
	var radius := float(style["radius"])
	_chop_trees(attack_dir, func(offset: Vector2) -> bool:
		return (global_position + offset).distance_to(center) <= radius + 10.0)
	for node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(node) or not (node is Node2D) or node.get("is_dead"):
			continue
		var enemy := node as Node2D
		if enemy.global_position.distance_to(center) > radius + 10.0:
			continue
		if enemy.has_method("take_damage"):
			var push := (enemy.global_position - center).normalized()
			if push == Vector2.ZERO:
				push = attack_dir
			enemy.take_damage(hit_damage, push)
			if "knockback_velocity" in enemy and not enemy.get("is_dead"):
				enemy.set("knockback_velocity", push * float(style["knockback"]))
			if skill_comp and skill_comp.has_method("on_sword_hit"):
				skill_comp.on_sword_hit(enemy)
	# (2026-12-21) Bỏ vòng sáng lớn và rung màn hình; khi đầu búa trên tay chạm đất (~0,13 giây sau,
	# theo động tác held_weapon) thì hiện cú chạm nhỏ: lóe, vết nứt ngắn, bụi.
	var impact_at := global_position + attack_dir * 12.0
	get_tree().create_timer(0.13).timeout.connect(func() -> void:
		var burst: Node2D = preload("res://scripts/skill_burst.gd").new()
		burst.set("style", "impact")
		burst.set("radius", 12.0)
		burst.set("color", HAMMER_COLOR)
		var parent := get_tree().current_scene if get_tree().current_scene else get_parent()
		parent.add_child(burst)
		burst.global_position = impact_at)

# (2026-12-01) Thương: đâm thẳng, trúng mọi quái trong dải trước mặt (không xuyên tường), đẩy lùi nhẹ.
func _spear_attack(attack_dir: Vector2, hit_damage: float, style: Dictionary) -> void:
	var length := float(style["length"])
	var query := PhysicsRayQueryParameters2D.create(global_position, global_position + attack_dir * length)
	query.collision_mask = 1
	var wall := get_world_2d().direct_space_state.intersect_ray(query)
	if not wall.is_empty():
		length = global_position.distance_to(wall["position"])
	var half_width := float(style["width"]) / 2.0 + 8.0 # cộng thêm thân quái
	_chop_trees(attack_dir, func(offset: Vector2) -> bool:
		var along := offset.dot(attack_dir)
		return along >= 0.0 and along <= length + 8.0 and absf(offset.cross(attack_dir)) <= half_width)
	for node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(node) or not (node is Node2D) or node.get("is_dead"):
			continue
		var enemy := node as Node2D
		var offset := enemy.global_position - global_position
		var along := offset.dot(attack_dir)
		if along < 0.0 or along > length + 8.0 or absf(offset.cross(attack_dir)) > half_width:
			continue
		if enemy.has_method("take_damage"):
			enemy.take_damage(hit_damage, attack_dir)
			if "knockback_velocity" in enemy and not enemy.get("is_dead"):
				enemy.set("knockback_velocity", attack_dir * float(style["knockback"]))
			if skill_comp and skill_comp.has_method("on_sword_hit"):
				skill_comp.on_sword_hit(enemy)
	# (2026-12-21) Vệt đâm: mũi nhọn phóng ra rất nhanh, lõi sáng, đầu mũi lóe; rồi co lại và mờ đi.
	var thrust := Node2D.new()
	thrust.z_index = 5
	thrust.rotation = attack_dir.angle()
	var trail := Polygon2D.new()
	trail.polygon = PackedVector2Array([Vector2(6, -3), Vector2(length, 0), Vector2(6, 3)])
	trail.color = Color(0.95, 0.88, 0.7, 0.55)
	thrust.add_child(trail)
	var core := Polygon2D.new()
	core.polygon = PackedVector2Array([Vector2(8, -1), Vector2(length, 0), Vector2(8, 1)])
	core.color = Color(1, 1, 0.95, 1)
	thrust.add_child(core)
	var tip := Polygon2D.new()
	tip.polygon = PackedVector2Array([Vector2(length - 3, 0), Vector2(length, -3), Vector2(length + 3, 0), Vector2(length, 3)])
	tip.color = Color(1, 1, 1, 1)
	thrust.add_child(tip)
	thrust.scale = Vector2(0.25, 1.0)
	add_child(thrust)
	var tween := thrust.create_tween()
	tween.tween_property(thrust, "scale:x", 1.0, 0.06).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(thrust, "scale:y", 0.3, 0.14)
	tween.parallel().tween_property(thrust, "modulate:a", 0.0, 0.14)
	tween.finished.connect(thrust.queue_free)

# Cung và gậy phép: bắn đạn theo hướng chuột.
func _shoot_projectile(attack_dir: Vector2, hit_damage: float, style: Dictionary) -> void:
	var shot: Node2D = preload("res://scripts/weapon_projectile.gd").new()
	shot.set("direction", attack_dir)
	shot.set("speed", float(style["speed"]))
	shot.set("max_distance", float(style["range"]))
	shot.set("damage", hit_damage)
	shot.set("explode_radius", float(style.get("radius", 0.0)) if weapon_type == &"magic" else 0.0)
	shot.set("color", element_color)
	if weapon_type == &"magic":
		shot.set("element", element)
	var party := get_node_or_null("/root/PartyManager")
	if weapon_type == &"magic" and party and party.has_method("get_orb_drop"):
		shot.set("rest_orb", party.call("get_orb_drop"))
	if skill_comp and skill_comp.has_method("on_sword_hit"):
		shot.set("on_hit", Callable(skill_comp, "on_sword_hit"))
	var parent := get_tree().current_scene if get_tree().current_scene else get_parent()
	parent.add_child(shot)
	shot.global_position = global_position + attack_dir * 8.0

func _shake_camera(strength: float, duration: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if not camera:
		return
	var tween := camera.create_tween()
	var steps := 4
	for i in steps:
		var fade := 1.0 - float(i) / steps
		tween.tween_property(camera, "offset", Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength * fade, duration / (steps + 1))
	tween.tween_property(camera, "offset", Vector2.ZERO, duration / (steps + 1))

# Hồi phục lượng máu (Bước 18 - Consumables)
func heal(amount: float) -> bool:
	if is_dead:
		return false
	if current_health >= max_health:
		return false

	DamageNumber.spawn(self, minf(amount, max_health - current_health), "heal")
	current_health = minf(max_health, current_health + amount)
	health_changed.emit(current_health, max_health)

	# Hiệu ứng hồi phục xanh lá nhẹ
	if sprite_2d:
		sprite_2d.modulate = Color(0.4, 1.0, 0.4, 1.0)
		var tween := create_tween()
		tween.tween_property(sprite_2d, "modulate", Color.WHITE, 0.2)

	return true

# Nhận sát thương từ quái vật
# (2026-12-21) Bị làm chậm (bào tử của Nấm phun, slime.gd): nhân tốc độ đi/chạy trong một lúc.
var slow_left: float = 0.0
var slow_multiplier: float = 1.0

func apply_slow(multiplier: float, seconds: float) -> void:
	if is_dead or is_dodging:
		return
	slow_multiplier = minf(slow_multiplier, multiplier) if slow_left > 0.0 else multiplier
	slow_left = maxf(slow_left, seconds)

func take_damage(amount: float) -> void:
	# Yêu cầu 4: Trong thời gian né, người chơi miễn sát thương hoàn toàn
	if is_dead or is_dodging:
		return

	var skill := get_node_or_null("SkillComponent")
	if skill and skill.has_method("get_damage_taken_multiplier"):
		amount *= float(skill.call("get_damage_taken_multiplier"))
	DamageNumber.spawn(self, minf(amount, current_health), "player")
	current_health = maxf(0.0, current_health - amount)
	var audio := get_node_or_null("/root/AudioManager")
	if audio:
		audio.play_sfx(&"hurt")
	health_changed.emit(current_health, max_health)

	if current_health <= 0.0:
		var party := get_node_or_null("/root/PartyManager")
		if party and bool(party.call("handle_active_fallen")):
			return
		_die()
	else:
		_play_damage_flash()

# Chơi lại sau khi cả đội gục: hồi sinh ngay trong thế giới hiện tại, căn cứ giữ nguyên.
func respawn_at(world_position: Vector2) -> void:
	is_dead = false
	is_dodging = false
	velocity = Vector2.ZERO
	global_position = world_position
	reset_physics_interpolation()
	stamina = max_stamina
	stamina_changed.emit(stamina, max_stamina)
	clear_death_visuals()
	var party := get_node_or_null("/root/PartyManager")
	if party:
		party.call("bind_player", self)
	else:
		current_health = max_health
		health_changed.emit(current_health, max_health)
	var camera := get_node_or_null("Camera2D") as Camera2D
	if camera:
		camera.reset_smoothing()

func clear_death_visuals() -> void:
	if is_instance_valid(_damage_flash_tween) and _damage_flash_tween.is_running():
		_damage_flash_tween.kill()
	if sprite_2d:
		sprite_2d.modulate = Color.WHITE
	if anim_ctrl:
		anim_ctrl.set("is_locked", false)
		anim_ctrl.call("_play_anim", "idle_" + str(anim_ctrl.call("get_anim_facing")))

func _play_damage_flash() -> void:
	if not sprite_2d:
		return
	if is_instance_valid(_damage_flash_tween) and _damage_flash_tween.is_running():
		_damage_flash_tween.kill()
	var alpha := sprite_2d.modulate.a
	sprite_2d.modulate = Color(1.0, 0.35, 0.35, alpha)
	_damage_flash_tween = create_tween()
	_damage_flash_tween.tween_property(sprite_2d, "modulate", Color(1.0, 1.0, 1.0, alpha), 0.12)

func _die() -> void:
	is_dead = true
	if is_instance_valid(_damage_flash_tween) and _damage_flash_tween.is_running():
		_damage_flash_tween.kill()
	player_died.emit()
	if anim_ctrl:
		anim_ctrl.play_die()
	elif sprite_2d:
		var tween := create_tween()
		tween.tween_property(sprite_2d, "modulate:a", 0.4, 0.3)

# Bắt đầu trạng thái né tránh
func _start_dodge(input_direction: Vector2) -> void:
	if is_dodging or dodge_cooldown_timer > 0.0:
		return
	if stamina < dodge_stamina_cost:
		return

	# Tiêu hao thể lực
	stamina = maxf(0.0, stamina - dodge_stamina_cost)
	stamina_regen_timer = stamina_regen_delay
	stamina_changed.emit(stamina, max_stamina)

	# Xác định hướng né: ưu tiên hướng đang nhấn, nếu đứng yên dùng hướng cuối
	if input_direction != Vector2.ZERO:
		dodge_direction = input_direction
	else:
		dodge_direction = last_move_direction

	if dodge_direction == Vector2.ZERO:
		dodge_direction = Vector2.DOWN

	dodge_direction = dodge_direction.normalized()

	is_dodging = true
	dodge_timer = dodge_duration
	dodge_cooldown_timer = dodge_cooldown
	var audio := get_node_or_null("/root/AudioManager")
	if audio:
		audio.play_sfx(&"dodge")

	# Kích hoạt animation né 4 hướng
	if anim_ctrl:
		anim_ctrl.play_dodge(dodge_direction)
	elif sprite_2d:
		sprite_2d.modulate.a = 0.55

# (2026-12-26) Lao bằng chiêu: miễn sát thương như né nhưng không tốn thể lực, không đụng hồi chiêu né.
func skill_dash(direction: Vector2, distance: float) -> bool:
	if is_dead or is_jumping:
		return false
	is_dodging = true
	dodge_direction = direction.normalized()
	dodge_timer = SKILL_DASH_SECONDS
	_skill_dash_speed = distance / SKILL_DASH_SECONDS
	if anim_ctrl:
		anim_ctrl.play_dodge(dodge_direction)
	return true

# Kết thúc trạng thái né tránh
func _end_dodge() -> void:
	is_dodging = false
	if _skill_dash_speed > 0.0:
		velocity = Vector2.ZERO # không trượt tiếp sau cú lao
	_skill_dash_speed = 0.0
	if anim_ctrl:
		anim_ctrl.end_dodge()
	elif sprite_2d and not is_dead:
		sprite_2d.modulate.a = 1.0

# Kiểm tra người chơi có bấm nút né không: nhấn nhanh chuột phải (hoặc hành động "dodge").
# (2026-12-21) Cú nhấn được nhớ DODGE_BUFFER giây; đang hồi lướt thì chờ, thiếu thể lực thì báo rồi bỏ.
func _is_dodge_triggered() -> bool:
	if Input.is_action_just_pressed("dodge"):
		_dodge_buffer = DODGE_BUFFER
	if _dodge_buffer <= 0.0 or is_dodging or dodge_cooldown_timer > 0.0:
		return false
	_dodge_buffer = 0.0
	if stamina < dodge_stamina_cost:
		if skill_comp:
			skill_comp.skill_feedback.emit("Không đủ thể lực để lướt!")
		return false
	return true

# (2026-12-21) Bắt sự kiện nhấn/nhả chuột phải (hành động sprint) để cú nhấn ngắn hơn một khung hình
# (bấm touchpad) không bị lọt; _update_right_mouse vẫn dò trạng thái nút để dự phòng.
func _input(event: InputEvent) -> void:
	if not event.is_action("sprint") or (event is InputEventKey and event.is_echo()):
		return
	if event.is_pressed():
		if not _is_ui_modal_open() and not is_dead:
			_rmb_down = true
			_sprint_hold = 0.0
	elif _rmb_down:
		_release_right_mouse()

# Nhả trước SPRINT_HOLD_DELAY thì tính là một lần nhấn (lướt), giữ lâu hơn là chạy.
func _release_right_mouse() -> void:
	if _sprint_hold < SPRINT_HOLD_DELAY:
		_dodge_buffer = DODGE_BUFFER
	_rmb_down = false
	_sprint_hold = 0.0

# Đếm thời gian giữ chuột phải.
func _update_right_mouse(delta: float) -> void:
	_dodge_buffer = maxf(0.0, _dodge_buffer - delta)
	var pressed_now := Input.is_action_pressed("sprint") or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if _is_ui_modal_open():
		_rmb_down = false
		_sprint_hold = 0.0
		return
	if pressed_now and not _rmb_down:
		_rmb_down = true
		_sprint_hold = 0.0
	if not _rmb_down:
		return
	if pressed_now:
		_sprint_hold += delta
	else:
		_release_right_mouse()

# ---------------------------------------------------------------- nhảy (2026-11-24)

func _get_terrain() -> Node:
	var scene := get_tree().current_scene
	return scene.get_node_or_null("Environment/Terrain") if scene else null

# Bắt đầu nhảy. Quay mặt ra vách (theo hướng đang đi, hoặc hướng cuối) mà bên kia là tầng thấp
# hơn thì bay qua vách xuống đó; không thì bật lên tại chỗ.
func _start_jump(input_direction: Vector2) -> void:
	if is_jumping or is_dead:
		return
	var dir := input_direction if input_direction != Vector2.ZERO else last_move_direction
	var landing: Variant = find_jump_landing(global_position, dir)
	is_jumping = true
	_jump_over_cliff = landing != null
	if _jump_tween and _jump_tween.is_valid():
		_jump_tween.kill()
	_jump_tween = create_tween()
	_jump_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var duration := jump_duration * (1.4 if _jump_over_cliff else 1.0)
	if _jump_over_cliff:
		set_collision_mask_value(1, false)
		_jump_tween.tween_property(self, "global_position", landing, duration)
	else:
		_jump_tween.tween_interval(duration)
	if sprite_2d:
		var arc := create_tween()
		arc.tween_property(sprite_2d, "offset:y", -jump_height * (1.5 if _jump_over_cliff else 1.0), duration * 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		arc.tween_property(sprite_2d, "offset:y", 0.0, duration * 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_jump_tween.tween_callback(_end_jump)

func _end_jump() -> void:
	is_jumping = false
	if _jump_over_cliff:
		set_collision_mask_value(1, true)
		reset_physics_interpolation()
	_jump_over_cliff = false
	if sprite_2d:
		sprite_2d.offset.y = 0.0

# Chỗ đáp khi nhảy từ from theo hướng dir (làm tròn về 4 hướng): phải gặp vách (CLIFF) ngay
# trước mặt, bên kia vách là đất đi được, tầng thấp hơn chỗ đang đứng. Không có thì trả null.
func find_jump_landing(from: Vector2, dir: Vector2) -> Variant:
	var terrain := _get_terrain()
	if terrain == null or not terrain.has_method("get_tier_at") or dir == Vector2.ZERO:
		return null
	var step := Vector2(signf(dir.x), 0.0) if absf(dir.x) >= absf(dir.y) else Vector2(0.0, signf(dir.y))
	var tile := float(terrain.TILE_SIZE)
	var start_tier: int = terrain.get_tier_at(from)
	var cliff := false
	var water_cells := {}
	var d := 4.0
	while d <= JUMP_PROBE_CELLS * tile:
		var p := from + step * d
		var g: int = terrain.get_terrain_at(p)
		if g == terrain.Ground.CLIFF:
			cliff = true
		elif g == terrain.Ground.WATER:
			# (2026-11-24) Suối hẹp 1 ô nhảy qua được; rộng hơn thì không.
			water_cells[Vector2i((p / tile).floor())] = true
			if water_cells.size() > 1:
				return null
		elif g < 0 or g in terrain.SOLID_GROUNDS:
			return null
		elif cliff or not water_cells.is_empty():
			# Qua hết vật cản: đáp vào giữa ô kế tiếp để thân không chạm vách/nước.
			var cell := Vector2i((p / tile).floor())
			var landing := (Vector2(cell) + Vector2(0.5, 0.5)) * tile + step * tile * 0.25
			var landing_ground: int = terrain.get_terrain_at(landing)
			if landing_ground in terrain.SOLID_GROUNDS or landing_ground < 0:
				return null
			if terrain.is_locked_at(landing) and not terrain.world_open:
				return null
			var landing_tier: int = terrain.get_tier_at(landing)
			# Qua vách chỉ xuống tầng thấp hơn; qua suối thì không lên tầng cao hơn.
			if (cliff and landing_tier >= start_tier) or landing_tier > start_tier:
				return null
			return landing
		elif d > tile * 1.25:
			return null # trước mặt không có vách hay suối
		d += 4.0
	return null

# Kiểm tra người chơi có bấm tấn công không (Chuột trái)
func _is_attack_triggered() -> bool:
	if _is_ui_modal_open():
		return false
	# Bấm chuột lên nút giao diện (vd. cột nút cạnh bản đồ nhỏ) thì không chém.
	# Chỉ xét nút: nền thế giới (FloorBackground) cũng là Control nhận chuột.
	if get_viewport().gui_get_hovered_control() is BaseButton:
		return false
	return Input.is_action_just_pressed("attack")

# Lấy hướng di chuyển chuẩn hóa 8 hướng từ WASD hoặc phím mũi tên
func _get_input_direction() -> Vector2:
	var dir := Vector2.ZERO

	# (2026-12-20) Chỉ theo InputMap: phím đi đổi được trong Cài đặt (pause_menu.gd); mũi tên luôn giữ.
	if Input.is_action_pressed("move_right"):
		dir.x += 1.0
	if Input.is_action_pressed("move_left"):
		dir.x -= 1.0
	if Input.is_action_pressed("move_down"):
		dir.y += 1.0
	if Input.is_action_pressed("move_up"):
		dir.y -= 1.0

	return dir.normalized()

# Kiểm tra trạng thái giữ Chuột phải để tăng tốc chạy nhanh (đã gỡ bỏ Shift hoàn toàn)
func _is_sprint_active() -> bool:
	if _is_ui_modal_open():
		return false
	# (2026-11-24) Chỉ tính là chạy khi đã giữ quá SPRINT_HOLD_DELAY (nhấn nhanh là lướt).
	return _sprint_hold >= SPRINT_HOLD_DELAY

# Kiểm tra xem có bảng giao diện toàn màn hình nào đang mở không (chặn thao tác chiến đấu xuyên UI)
func _is_ui_modal_open() -> bool:
	var base_manager = get_node_or_null("/root/BaseManager")
	if base_manager and base_manager.get("is_build_mode") == true:
		return true
	if base_manager and base_manager.get("is_storage_interaction_open") == true:
		return true
	var root := get_tree().current_scene
	if not root:
		return false
	var journal = root.get_node_or_null("QuestJournal")
	if journal and journal.visible:
		return true
	var debug_p = root.get_node_or_null("DebugPanel")
	if debug_p and debug_p.visible:
		return true
	var pause_m = root.get_node_or_null("PauseMenu")
	if pause_m and pause_m.visible:
		return true
	var inv_ui = root.get_node_or_null("InventoryUI")
	if inv_ui and inv_ui.visible:
		return true
	return false

func _is_storage_interaction_open() -> bool:
	var base_manager := get_node_or_null("/root/BaseManager")
	return base_manager != null and base_manager.get("is_storage_interaction_open") == true

# Tự động khởi tạo Action nếu trong Project Settings chưa có
func _setup_fallback_input_actions() -> void:
	_ensure_action_with_key("move_left", [KEY_A, KEY_LEFT])
	_ensure_action_with_key("move_right", [KEY_D, KEY_RIGHT])
	_ensure_action_with_key("move_up", [KEY_W, KEY_UP])
	_ensure_action_with_key("move_down", [KEY_S, KEY_DOWN])
	_ensure_action_with_mouse_button("sprint", MOUSE_BUTTON_RIGHT)
	# (2026-11-24) Space là nhảy; lướt né chuyển sang nhấn nhanh chuột phải ("dodge" không gán phím).
	_ensure_action_with_key("jump", [KEY_SPACE])
	if not InputMap.has_action("dodge"):
		InputMap.add_action("dodge")
	_ensure_action_with_mouse_button("attack", MOUSE_BUTTON_LEFT)
	_ensure_action_with_key("skill_e", [KEY_E])
	_ensure_action_with_key("skill_r", [KEY_R])
	_ensure_action_with_key("interact", [KEY_F])
	_ensure_action_with_key("toggle_journal", [KEY_J])
	_ensure_action_with_key("toggle_inventory", [KEY_B])
	_ensure_action_with_key("toggle_debug", [KEY_F3])
	_ensure_action_with_key("quick_save", [KEY_F5])
	_ensure_action_with_key("quick_load", [KEY_F9])
	_ensure_action_with_key("pause_game", [KEY_ESCAPE])

func _ensure_action_with_key(action_name: StringName, keycodes: Array) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
		for keycode in keycodes:
			var event := InputEventKey.new()
			event.physical_keycode = keycode
			InputMap.action_add_event(action_name, event)

func _ensure_action_with_mouse_button(action_name: StringName, button_idx: MouseButton) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
		var event := InputEventMouseButton.new()
		event.button_index = button_idx
		InputMap.action_add_event(action_name, event)
