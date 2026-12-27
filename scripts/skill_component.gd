extends Node

class_name SkillComponent

signal skill_used(skill_name: String)
signal skill_hit(skill_name: String, target: Node2D, damage: float)
signal energy_changed(current: float, maximum: float)
signal cooldown_changed(skill_name: String, remaining: float, total: float)
signal skill_feedback(message: String)
signal kit_changed(e_name: String, r_name: String, e_damage_value: float)

@export_group("Năng lượng nguyên tố")
@export var max_energy: float = 100.0
@export var current_energy: float = 0.0
@export var sword_energy_gain: float = 5.0
@export var e_energy_gain: float = 10.0
# (2026-11-19) Tự hồi Năng lượng (mana) chậm theo thời gian: 0,5/giây (đầy 100 sau 200 giây).
# energy_regen_bonus để đồ mặc sau này cộng thêm theo phần trăm (0,5 = +50%).
@export var energy_regen_base: float = 0.5
var energy_regen_bonus: float = 0.0

func get_energy_regen_rate() -> float:
	return energy_regen_base * (1.0 + energy_regen_bonus) * member_mana_regen

# Giá trị mặc định là bộ của nhân vật chính khi chưa có tổ đội áp bộ kỹ năng.
@export_group("Kỹ năng E - Phong Nhận")
@export var e_damage: float = 30.0
@export var e_cooldown: float = 5.0
@export var e_range: float = 240.0
@export var e_speed: float = 320.0
@export var wind_blade_scene: PackedScene = preload("res://scenes/wind_blade.tscn")

@export_group("Kỹ năng R - Bão Phong")
@export var r_damage_per_tick: float = 15.0
@export var r_ticks: int = 4
@export var r_duration: float = 2.0
@export var r_pull_radius: float = 67.0
@export var r_damage_radius: float = 45.0
@export var r_energy_cost: float = 100.0
@export var r_cooldown: float = 15.0
@export var r_max_cast_range: float = 180.0
@export var cyclone_scene: PackedScene = preload("res://scenes/cyclone.tscn")

const SKILL_BURST := preload("res://scripts/skill_burst.gd")
const SHIELD_AURA := preload("res://scripts/shield_aura.gd")
const BURN_EFFECT := preload("res://scripts/burn_effect.gd")
const HAMMER_STRIKE := preload("res://scripts/hammer_strike.gd")
const HOLY_FIELD := preload("res://scripts/holy_field.gd")
const LIGHT_DOMAIN := preload("res://scripts/light_domain.gd")
const SEAL_AIM_RADIUS: float = 60.0 # Ấn Thánh Quang bắt quái cách chuột tối đa chừng này
const CUTIN := preload("res://scripts/skill_cutin.gd")
const COMBO_RING := preload("res://scripts/combo_ring.gd")
# (2026-12-26) Tiếng chiêu E và Q theo kiểu; bắn (blade, fan) dùng skill_blade.
const SKILL_SFX := {"dash": &"skill_dash", "slam": &"skill_slam", "shield": &"skill_shield", "heal": &"skill_heal", "holy_seal": &"skill_light", "sword_heart": &"skill_light", "sanctuary": &"skill_heal"}
const FLURRY_STEP: float = 0.13 # giây giữa hai nhát Kiếm Vũ
const WAVE_RANGE: float = 130.0 # sóng kiếm của Kiếm Tâm
const FAN_SPREAD: float = 0.26 # góc giữa hai lưỡi liền nhau của kiểu fan (radian)

const LEFTOVER_SCRIPTS := [preload("res://scripts/cyclone.gd"), preload("res://scripts/wind_blade.gd"), preload("res://scripts/weapon_projectile.gd"), preload("res://scripts/spore_projectile.gd")]

var e_cooldown_timer: float = 0.0
var r_cooldown_timer: float = 0.0

var player_body: CharacterBody2D = null

# (2026-12-01) Bộ kỹ năng riêng của thành viên đang ra sân (PartyManager.SKILL_KITS).
var e_skill_name: String = "Phong Nhận"
var r_skill_name: String = "Bão Phong"
var skill_tint: Color = Color(0.25, 0.95, 0.82)
var e_spec: Dictionary = {}
var r_spec: Dictionary = {}
# Khiên (kiểu shield): còn bao lâu và giảm bao nhiêu phần sát thương nhận.
var shield_timer: float = 0.0
var shield_reduction: float = 0.0
# Gồng R (kiểu charge_line): đang giữ R và đã gồng bao lâu.
var is_charging: bool = false
var charge_elapsed: float = 0.0
var _damage_scale: float = 1.0
# Cây kỹ năng nhân vật chính (PartyManager.SKILL_TREE): giảm sát thương nhận cố định, Năng lượng thêm khi chém trúng.
var passive_reduction: float = 0.0
var sword_energy_bonus: float = 0.0
var _charge_aim: Node2D = null
# (2026-12-26) Chỉ số riêng từng nhân vật và chiêu Q của hai nhân vật đặc biệt.
var member_defense: float = 0.0
var member_mana_regen: float = 1.0
var q_spec: Dictionary = {}
var passive: Dictionary = {}
var q_cooldown_timer: float = 0.0
var stacks: int = 0 # tầng Kiếm Ý
var heart_timer: float = 0.0 # Kiếm Tâm còn bao lâu
var _stack_timer: float = 0.0
var _stack_frame: int = -1
var _bless_timer: float = 0.0
var _flurry_tween: Tween = null

func _ready() -> void:
	if get_parent() is CharacterBody2D:
		player_body = get_parent() as CharacterBody2D

	e_spec = {"kind": "blade", "name": e_skill_name, "damage": e_damage, "cooldown": e_cooldown, "range": e_range}
	r_spec = {"kind": "cyclone", "name": r_skill_name, "damage": r_damage_per_tick, "ticks": r_ticks, "radius": r_damage_radius, "pull": true, "cost": r_energy_cost, "cooldown": r_cooldown}

	_setup_fallback_input_actions()

	# Phát tín hiệu ban đầu
	energy_changed.emit(current_energy, max_energy)
	cooldown_changed.emit("E", 0.0, e_cooldown)
	cooldown_changed.emit("R", 0.0, r_cooldown)

# kit = {"e": spec, "r": spec, "tint": Color, "damage_scale": float}; spec theo PartyManager.SKILL_KITS.
func apply_member_kit(kit: Dictionary, energy: float, e_remaining: float, r_remaining: float, q_remaining: float = 0.0) -> void:
	q_spec = kit.get("q", {})
	passive = kit.get("passive", {})
	q_cooldown_timer = q_remaining
	member_defense = float(kit.get("defense", 0.0))
	member_mana_regen = float(kit.get("mana_regen", 1.0))
	e_spec = kit["e"]
	r_spec = kit["r"]
	var scale := float(kit["damage_scale"])
	_damage_scale = scale
	cancel_charge()
	e_skill_name = str(e_spec["name"])
	r_skill_name = str(r_spec["name"])
	skill_tint = kit["tint"]
	e_damage = float(e_spec["damage"]) * scale
	e_cooldown = float(e_spec["cooldown"])
	e_range = float(e_spec.get("range", e_range))
	r_damage_per_tick = float(r_spec["damage"]) * scale
	r_cooldown = float(r_spec["cooldown"])
	r_energy_cost = float(r_spec["cost"])
	r_ticks = int(r_spec.get("ticks", r_ticks))
	r_damage_radius = float(r_spec.get("radius", r_damage_radius))
	r_pull_radius = r_damage_radius * 1.5 if bool(r_spec.get("pull", false)) else r_damage_radius
	shield_timer = 0.0
	energy_regen_bonus = float(kit.get("energy_regen_bonus", 0.0))
	sword_energy_bonus = float(kit.get("sword_energy_bonus", 0.0))
	passive_reduction = float(kit.get("damage_reduction", 0.0))
	current_energy = clampf(energy, 0.0, max_energy)
	e_cooldown_timer = e_remaining
	r_cooldown_timer = r_remaining
	energy_changed.emit(current_energy, max_energy)
	cooldown_changed.emit("E", e_cooldown_timer, e_cooldown)
	cooldown_changed.emit("R", r_cooldown_timer, r_cooldown)
	kit_changed.emit(e_skill_name, r_skill_name, e_damage)

# Player.take_damage nhân sát thương nhận với hệ số này.
func get_damage_taken_multiplier() -> float:
	var party := get_node_or_null("/root/PartyManager")
	var multiplier := (1.0 - passive_reduction) * (1.0 - member_defense) * (1.0 - (float(party.call("get_team_guard")) if party else 0.0))
	if shield_timer > 0.0:
		multiplier *= 1.0 - shield_reduction
	return multiplier

# --- Kiếm Ý, Kiếm Tâm, buff cả đội (2026-12-26) ---

func get_stacks() -> int:
	if not passive.has("stack_max"):
		return 0
	return int(passive["stack_max"]) if heart_timer > 0.0 else stacks

# Hệ số nhân mọi sát thương gây ra: tầng Kiếm Ý và buff tấn công của Thánh Ca.
func get_outgoing_multiplier() -> float:
	var party := get_node_or_null("/root/PartyManager")
	return (1.0 + get_stacks() * float(passive.get("stack_damage", 0.0))) * (1.0 + (float(party.call("get_team_attack_bonus")) if party else 0.0))

func get_attack_cooldown_multiplier() -> float:
	return 1.0 - float(q_spec.get("haste", 0.0)) if heart_timer > 0.0 and passive.has("stack_max") else 1.0

# Mỗi nhát chém khi đang Kiếm Tâm phóng thêm sóng kiếm (không cho Năng lượng).
func on_sword_swing(direction: Vector2) -> void:
	if heart_timer <= 0.0 or not passive.has("stack_max") or not wind_blade_scene or not player_body:
		return
	var wave := wind_blade_scene.instantiate() as WindBlade
	wave.speed = e_speed
	wave.max_range = WAVE_RANGE
	wave.damage = float(q_spec["damage"]) * _damage_scale * get_outgoing_multiplier()
	wave.tint = skill_tint
	wave.style = "crescent"
	_effect_parent().add_child(wave)
	wave.setup(player_body.global_position, direction)

func _on_basic_hit(enemy: Node2D) -> void:
	if passive.has("stack_max"):
		# Một nhát trúng nhiều quái chỉ thêm 1 tầng.
		if _stack_frame != Engine.get_physics_frames():
			_stack_frame = Engine.get_physics_frames()
			stacks = mini(stacks + 1, int(passive["stack_max"]))
		_stack_timer = float(passive["stack_time"])
	if passive.has("bless_heal") and _bless_timer <= 0.0 and is_instance_valid(enemy):
		var status := enemy.get_node_or_null("StatusEffectComponent") as StatusEffectComponent
		if status and status.holy_timer > 0.0:
			_bless_timer = 1.0
			get_node("/root/PartyManager").call("bless_weakest", float(passive["bless_heal"]), float(passive["bless_energy"]))

func _sfx(id: StringName) -> void:
	var audio := get_node_or_null("/root/AudioManager")
	if audio:
		audio.play_sfx(id)

func _constellation(key: String) -> float:
	var party := get_node_or_null("/root/PartyManager")
	return float(party.call("constellation_bonus", party.call("get_active_id"), key)) if party else 0.0

# --- Chiêu Q của nhân vật đặc biệt ---

func try_cast_q() -> bool:
	if q_spec.is_empty() or not player_body:
		return false
	if q_cooldown_timer > 0.0:
		skill_feedback.emit("%s đang hồi chiêu (%.1fs)!" % [q_spec["name"], q_cooldown_timer])
		return false
	match str(q_spec["kind"]):
		"sword_heart":
			heart_timer = float(q_spec["duration"])
			_spawn_burst(34.0, "frost")
		"sanctuary":
			var field: Node2D = HOLY_FIELD.new()
			for key in ["duration", "heal", "energy"]:
				field.set(key, q_spec[key])
			_add_ground_effect(field)
			# Hiệu ứng buff bám theo người dùng.
			var aura: Node2D = SKILL_BURST.new()
			aura.set("radius", 22.0)
			aura.set("style", "buff")
			player_body.add_child(aura)
	q_cooldown_timer = float(q_spec["cooldown"])
	cooldown_changed.emit("Q", q_cooldown_timer, q_cooldown_timer)
	skill_used.emit("Q")
	_sfx(SKILL_SFX.get(str(q_spec["kind"]), &"skill_blade"))
	return true

# Lướt Kiếm: chém mọi quái trên đường lao (dừng ở tường).
func _cast_dash() -> bool:
	var direction := _cast_direction()
	var origin := player_body.global_position
	var length := _line_length(origin, direction, float(e_spec["range"]))
	if not bool(player_body.call("skill_dash", direction, length)):
		return false
	var damage := e_damage * get_outgoing_multiplier()
	if passive.has("stack_max") and get_stacks() >= int(passive["stack_max"]):
		damage *= 1.0 + float(e_spec["full_bonus"])
		if heart_timer <= 0.0:
			stacks = 0
	var killed := false
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Node2D
		if not enemy or enemy.get("is_dead") == true or not enemy.has_method("take_damage"):
			continue
		var offset := enemy.global_position - origin
		var along := offset.dot(direction)
		if along < -8.0 or along > length + 12.0 or absf(offset.cross(direction)) > 20.0:
			continue
		enemy.call("take_damage", damage, direction)
		_on_e_hit_enemy(enemy, damage, e_spec)
		killed = killed or enemy.get("is_dead") == true
	if killed and _constellation("dash_reset") > 0.0:
		_e_next_cooldown = _constellation("dash_reset")
	var steps := maxi(int(length / 18.0), 1)
	for i in steps + 1:
		_spawn_burst_at(origin + direction * length * i / steps, 11.0, "frost")
	var streak := Line2D.new()
	streak.points = PackedVector2Array([origin, origin + direction * length])
	streak.width = 9.0
	streak.width_curve = Curve.new()
	streak.width_curve.add_point(Vector2(0, 0))
	streak.width_curve.add_point(Vector2(0.8, 1))
	streak.width_curve.add_point(Vector2(1, 0))
	streak.default_color = Color(skill_tint.lightened(0.55), 0.9)
	streak.z_index = 6
	_effect_parent().add_child(streak)
	var tween := streak.create_tween()
	tween.tween_property(streak, "modulate:a", 0.0, 0.3)
	tween.tween_callback(streak.queue_free)
	return true

var _e_next_cooldown: float = -1.0

# Kiếm Vũ: các nhát theo nhịp quanh người đang đứng, nhát cuối mạnh và đẩy lùi.
func _cast_flurry() -> void:
	var ticks := int(r_spec["ticks"]) + int(_constellation("flurry_ticks"))
	var spec := r_spec
	var damage := r_damage_per_tick * get_outgoing_multiplier()
	var final_damage := float(r_spec["final_damage"]) * _damage_scale * get_outgoing_multiplier()
	var tween := create_tween()
	_flurry_tween = tween
	for i in ticks + 1:
		tween.tween_callback(func() -> void:
			if not player_body or player_body.get("is_dead") == true:
				return
			var last := i == ticks
			var at := player_body.global_position
			var hit_spec := spec
			if last:
				hit_spec = spec.duplicate()
				hit_spec["ice"] = true
				hit_spec["stun"] = spec["final_stun"]
				hit_spec["wet_freeze"] = spec["final_wet_stun"] # chỉ nhát cuối dùng ấn nước
				_spawn_burst_at(at, float(spec["radius"]), "frost")
			_hit_area(at, float(spec["radius"]), final_damage if last else damage, hit_spec, "R", last)
			var slash := player_body.get_node_or_null("SlashEffect")
			if slash and slash.has_method("play"):
				slash.call("play", TAU * i * 0.38)
			_spawn_ring(at, float(spec["radius"]) * (1.0 if last else 0.7)))
		tween.tween_interval(FLURRY_STEP)

func _spawn_ring(at: Vector2, radius: float) -> void:
	var ring: Node2D = COMBO_RING.new()
	ring.set("radius", radius)
	ring.set("color", skill_tint)
	_effect_parent().add_child(ring)
	ring.global_position = at

# Ấn Thánh Quang: chỉ định con quái gần chuột nhất trong tầm; không có thì nổ tại chỗ chuột.
func _cast_holy_seal() -> void:
	var offset := player_body.get_global_mouse_position() - player_body.global_position
	var at := player_body.global_position + offset.limit_length(r_max_cast_range)
	var best := SEAL_AIM_RADIUS
	var aim := at
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Node2D
		if not enemy or enemy.get("is_dead") == true or player_body.global_position.distance_to(enemy.global_position) > r_max_cast_range or _is_wall_between(player_body.global_position, enemy.global_position):
			continue
		var gap := aim.distance_to(enemy.global_position)
		if gap < best:
			best = gap
			at = enemy.global_position
	var radius := float(e_spec["radius"]) + _constellation("seal_radius")
	_hit_area(at, radius, e_damage * get_outgoing_multiplier(), e_spec, "E", false)
	_spawn_burst_at(at, radius, "holy")

# Thánh Ca: hồi máu, buff, thêm Năng lượng cho đồng đội khác; quái trong vòng dính ấn.
func _cast_hymn() -> void:
	var party := get_node("/root/PartyManager")
	_hit_area(player_body.global_position, float(r_spec["radius"]), r_damage_per_tick * get_outgoing_multiplier(), r_spec, "R", false)
	party.call("heal_party", float(r_spec["heal"]))
	party.call("restore_party_energy", float(r_spec["team_energy"]), true)
	var guard := _constellation("hymn_guard")
	party.call("set_team_buff", float(r_spec["buff_attack"]), guard, float(r_spec["buff_time"]))
	if guard > 0.0:
		player_body.set("slow_left", 0.0)
	var domain: Node2D = LIGHT_DOMAIN.new()
	for key in ["radius", "duration", "vulnerable", "weaken"]:
		domain.set(key, r_spec[key])
	domain.set("duration", float(r_spec["duration"]) + _constellation("domain_time"))
	_add_ground_effect(domain)

# Đánh mọi quái trong vòng tròn, không xuyên tường; trả về số quái trúng.
func _hit_area(origin: Vector2, radius: float, damage: float, spec: Dictionary, slot: String, knockback: bool) -> int:
	var hit_count := 0
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Node2D
		if not enemy or not is_instance_valid(enemy) or enemy.get("is_dead") == true:
			continue
		if origin.distance_to(enemy.global_position) > radius or _is_wall_between(origin, enemy.global_position):
			continue
		if not enemy.has_method("take_damage"):
			continue
		var push := (enemy.global_position - origin).normalized() if knockback else Vector2.ZERO
		enemy.call("take_damage", damage, push)
		hit_count += 1
		if slot == "E":
			_on_e_hit_enemy(enemy, damage, spec)
		else:
			_on_r_tick_hit(enemy, damage, spec)
	return hit_count

# Player nhân tốc độ đi với hệ số này (đang gồng R thì đi chậm 50%).
func get_move_speed_multiplier() -> float:
	return 0.5 if is_charging else 1.0

func _process(delta: float) -> void:
	var e_prev := e_cooldown_timer
	var r_prev := r_cooldown_timer
	if current_energy < max_energy and get_energy_regen_rate() > 0.0:
		add_energy(get_energy_regen_rate() * delta)
	shield_timer = maxf(0.0, shield_timer - delta)
	q_cooldown_timer = maxf(0.0, q_cooldown_timer - delta)
	heart_timer = maxf(0.0, heart_timer - delta)
	_bless_timer = maxf(0.0, _bless_timer - delta)
	if _stack_timer > 0.0:
		_stack_timer -= delta
		if _stack_timer <= 0.0:
			stacks = 0
	if is_charging:
		if player_body and player_body.get("is_dead") == true:
			cancel_charge()
		else:
			charge_elapsed = minf(charge_elapsed + delta, float(r_spec.get("charge_time", 3.0)))

	if e_cooldown_timer > 0.0:
		e_cooldown_timer = maxf(0.0, e_cooldown_timer - delta)
		if e_prev > 0.0 and e_cooldown_timer <= 0.0:
			cooldown_changed.emit("E", 0.0, e_cooldown)

	if r_cooldown_timer > 0.0:
		r_cooldown_timer = maxf(0.0, r_cooldown_timer - delta)
		if r_prev > 0.0 and r_cooldown_timer <= 0.0:
			cooldown_changed.emit("R", 0.0, r_cooldown)

func _unhandled_input(event: InputEvent) -> void:
	# Thả R khi đang gồng: đánh ra; nếu lúc đó game đang dừng (mở bảng) thì hủy gồng.
	if is_charging and event.is_action_released("skill_r"):
		if get_tree().paused:
			cancel_charge()
		else:
			release_charge()
		return
	if get_tree().paused:
		return

	if player_body and player_body.get("is_dead") == true:
		return
	var base_manager := get_node_or_null("/root/BaseManager")
	if base_manager and base_manager.get("is_storage_interaction_open") == true:
		return
	# (2026-12-22) Chế độ xây (G): phím R dùng để xoay công trình, không thi triển kỹ năng.
	if base_manager and base_manager.get("is_build_mode") == true:
		return

	# Không thi triển kỹ năng khi đang mở giao diện modal.
	var root := get_tree().current_scene
	if root:
		var journal = root.get_node_or_null("QuestJournal")
		if journal and journal.visible:
			return
		var debug_p = root.get_node_or_null("DebugPanel")
		if debug_p and debug_p.visible:
			return
		var pause_m = root.get_node_or_null("PauseMenu")
		if pause_m and pause_m.visible:
			return
		var inv_ui = root.get_node_or_null("InventoryUI")
		if inv_ui and inv_ui.visible:
			return

	# (2026-12-20) Chỉ theo InputMap: phím E/R đổi được trong bảng Cài đặt (pause_menu.gd).
	if event.is_action_pressed("skill_e"):
		try_cast_e()
	elif event.is_action_pressed("skill_r"):
		cast_r_with_cutin()
	elif event.is_action_pressed("skill_q") and not q_spec.is_empty():
		try_cast_q()
		get_viewport().set_input_as_handled()

func _cast_direction() -> Vector2:
	if not player_body:
		return Vector2.RIGHT
	var cast_dir := (player_body.get_global_mouse_position() - player_body.global_position).normalized()
	return cast_dir if cast_dir != Vector2.ZERO else Vector2.RIGHT

# Thi triển kỹ năng E theo kiểu của bộ đang dùng.
func try_cast_e() -> bool:
	if e_cooldown_timer > 0.0:
		skill_feedback.emit("%s đang hồi chiêu (%.1fs)!" % [e_skill_name, e_cooldown_timer])
		return false

	match str(e_spec.get("kind", "blade")):
		"blade":
			if not _spawn_blade(_cast_direction()):
				return false
		"fan":
			var count := int(e_spec.get("count", 3))
			var center := _cast_direction()
			for i in count:
				_spawn_blade(center.rotated((float(i) - float(count - 1) / 2.0) * FAN_SPREAD))
		"slam":
			_slam(e_spec, e_damage, "E")
		"dash":
			if not _cast_dash():
				return false
		"holy_seal":
			_cast_holy_seal()
		"shield":
			shield_reduction = float(e_spec.get("reduction", 0.5))
			shield_timer = float(e_spec.get("duration", 4.0))
			add_energy(e_energy_gain)
			_spawn_shield_aura()
			skill_feedback.emit("%s: giảm %d%% sát thương nhận trong %ds" % [e_skill_name, roundi(shield_reduction * 100.0), roundi(shield_timer)])

	# Phong Thuẫn (cây kỹ năng): E kèm khiên gió ngắn.
	if e_spec.has("self_shield"):
		shield_reduction = float(e_spec["self_shield"])
		shield_timer = float(e_spec.get("self_shield_time", 2.0))
		_spawn_shield_aura()
	e_cooldown_timer = _e_next_cooldown if _e_next_cooldown >= 0.0 else e_cooldown
	_e_next_cooldown = -1.0
	cooldown_changed.emit("E", e_cooldown_timer, e_cooldown)
	skill_used.emit("E")
	_sfx(SKILL_SFX.get(str(e_spec.get("kind", "blade")), &"skill_blade"))
	return true

func _spawn_blade(cast_dir: Vector2) -> bool:
	if not wind_blade_scene:
		return false
	var blade := wind_blade_scene.instantiate() as WindBlade
	blade.speed = e_speed
	blade.max_range = e_range
	blade.damage = e_damage * get_outgoing_multiplier()
	blade.tint = skill_tint
	blade.style = str(e_spec.get("fx", "crescent"))
	blade.hit_enemy.connect(_on_e_hit_enemy.bind(e_spec))

	# Thêm vào Scene Tree trước khi setup vị trí
	_effect_parent().add_child(blade)
	blade.setup(player_body.global_position if player_body else Vector2.ZERO, cast_dir)
	return true

# Phản hồi khi E trúng đích: +10 năng lượng nguyên tố, áp làm chậm/choáng của kỹ năng.
func _on_e_hit_enemy(enemy: Node2D, dmg: float, spec: Dictionary) -> void:
	_apply_status(enemy, spec)
	add_energy(e_energy_gain)
	skill_hit.emit("E", enemy, dmg)

# (2026-12-26) Bấm R: dùng được thì chạy cảnh tung chiêu rồi mới tung ra; không dùng được thì chỉ báo lý do.
func cast_r_with_cutin() -> void:
	if not CUTIN.enabled or is_charging or r_cooldown_timer > 0.0 or current_energy < r_energy_cost:
		try_cast_r()
		return
	var party := get_node("/root/PartyManager")
	var character_id: StringName = party.get_active_id()
	var art: Texture2D = null
	if character_id == party.PROTAGONIST_ID:
		art = preload("res://assets/player/shiroi_character.png")
	elif not str(party.get_profile(character_id).get("art", "")).is_empty():
		art = load(str(party.get_profile(character_id)["art"])) as Texture2D
	_sfx(&"r_charge")
	CUTIN.play(_effect_parent(), art, r_skill_name, skill_tint, func() -> void:
		# Nhả R trong lúc xem cảnh thì chiêu gồng đánh ra ngay ở mức thấp nhất.
		if try_cast_r() and is_charging and not Input.is_action_pressed("skill_r"):
			release_charge())

# Thi triển kỹ năng R theo kiểu của bộ đang dùng.
func try_cast_r() -> bool:
	if r_cooldown_timer > 0.0:
		skill_feedback.emit("%s đang hồi chiêu (%.1fs)!" % [r_skill_name, r_cooldown_timer])
		return false

	if current_energy < r_energy_cost:
		skill_feedback.emit("Chưa đủ Năng lượng nguyên tố (%d / %d)!" % [roundi(current_energy), roundi(r_energy_cost)])
		return false

	match str(r_spec.get("kind", "cyclone")):
		"charge_line":
			# Chỉ bắt đầu gồng; thả R (release_charge) mới đánh và tốn Năng lượng.
			if is_charging:
				return false
			is_charging = true
			charge_elapsed = 0.0
			_spawn_charge_aim()
			return true
		"slam":
			_slam(r_spec, r_damage_per_tick, "R")
		"flurry":
			_cast_flurry()
		"hymn":
			_finish_r()
			_cast_hymn()
			return true
		"heal":
			_finish_r()
			_cast_heal()
			return true
		_:
			if not _spawn_cyclone():
				return false

	_finish_r()
	return true

# Tiêu hao năng lượng và bắt đầu hồi chiêu chỉ khi thi triển thành công.
func _finish_r() -> void:
	current_energy -= r_energy_cost
	energy_changed.emit(current_energy, max_energy)
	r_cooldown_timer = r_cooldown
	cooldown_changed.emit("R", r_cooldown, r_cooldown)
	skill_used.emit("R")
	_sfx(StringName("r_" + str(player_body.get("element"))))

# Suối Dược: hồi máu ngay cả đội (cả người không ra sân); cung mệnh "heal_energy" hồi thêm Năng lượng.
func _cast_heal() -> void:
	var party := get_node_or_null("/root/PartyManager")
	var ratio := float(r_spec.get("heal", 0.3))
	if party and party.has_method("heal_party"):
		party.call("heal_party", ratio)
		var energy := float(party.call("constellation_bonus", party.call("get_active_id"), "heal_energy"))
		if energy > 0.0:
			party.call("restore_party_energy", energy)
	elif player_body and player_body.has_method("heal"):
		player_body.call("heal", float(player_body.get("max_health")) * ratio)
	_spawn_burst(float(r_spec.get("radius", 40.0)), str(r_spec.get("fx", "water")))

# --- Gồng R (kiểu charge_line, Búa Nghiêm Túc) ---

# Sát thương nếu thả ngay bây giờ: từ "damage" (thả ngay) tăng đều tới "max_damage" khi gồng đủ "charge_time".
func get_charge_damage() -> float:
	var ratio := clampf(charge_elapsed / float(r_spec.get("charge_time", 3.0)), 0.0, 1.0)
	return lerpf(float(r_spec["damage"]), float(r_spec.get("max_damage", r_spec["damage"])), ratio) * _damage_scale * get_outgoing_multiplier()

func cancel_charge() -> void:
	is_charging = false
	charge_elapsed = 0.0
	if is_instance_valid(_charge_aim):
		_charge_aim.queue_free()
	_charge_aim = null

# Thả R: đánh mọi quái trong dải thẳng về phía chuột (dừng ở tường); trả về số quái trúng.
func release_charge() -> int:
	if not is_charging:
		return 0
	var damage := get_charge_damage()
	var ratio := clampf(charge_elapsed / float(r_spec.get("charge_time", 3.0)), 0.0, 1.0)
	cancel_charge()
	if not player_body:
		return 0
	var origin := player_body.global_position
	var direction := _cast_direction()
	var length := _line_length(origin, direction)
	var half_width := float(r_spec.get("width", 40.0)) / 2.0
	# (2026-12-21) Thêm vòng nhỏ quanh người (circle_radius); quái trong cả vòng lẫn dải chỉ trúng một lần.
	var circle := float(r_spec.get("circle_radius", 0.0))
	var hit_count := 0
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Node2D
		if not enemy or not is_instance_valid(enemy) or enemy.get("is_dead") == true or not enemy.has_method("take_damage"):
			continue
		var offset := enemy.global_position - origin
		var along := offset.dot(direction)
		var in_line := along >= 0.0 and along <= length and absf(offset.cross(direction)) <= half_width
		var in_circle := offset.length() <= circle and not _is_wall_between(origin, enemy.global_position)
		if not in_line and not in_circle:
			continue
		var push := offset.normalized() if in_circle and not in_line and offset != Vector2.ZERO else direction
		enemy.call("take_damage", damage, push)
		hit_count += 1
		_on_r_tick_hit(enemy, damage, r_spec)
	var show_smash := func() -> void:
		var burst: Node2D = SKILL_BURST.new()
		burst.set("style", str(r_spec.get("fx", "smash")))
		burst.set("color", skill_tint)
		burst.set("radius", half_width)
		burst.set("length", length)
		burst.set("power", ratio)
		_effect_parent().add_child(burst)
		burst.global_position = origin
		burst.rotation = direction.angle()
		if circle > 0.0:
			_spawn_burst_at(origin, circle, "quake")
	if bool(r_spec.get("hammer_fx", false)):
		_spawn_hammer(origin + direction * 14.0, direction, true, show_smash)
	else:
		show_smash.call()
	_finish_r()
	return hit_count

func _line_length(origin: Vector2, direction: Vector2, longest: float = -1.0) -> float:
	var length := longest if longest > 0.0 else float(r_spec.get("length", 220.0))
	var query := PhysicsRayQueryParameters2D.create(origin, origin + direction * length)
	query.collision_mask = 1
	var wall := player_body.get_world_2d().direct_space_state.intersect_ray(query)
	return origin.distance_to(wall["position"]) if not wall.is_empty() else length

# Hình ngắm khi gồng: dải về phía chuột, sáng dần theo mức gồng (gắn vào Player).
func _spawn_charge_aim() -> void:
	if not player_body:
		return
	_charge_aim = (load("res://scripts/charge_aim.gd") as GDScript).new()
	_charge_aim.name = "ChargeAim"
	_charge_aim.set("skill", self)
	_charge_aim.set("color", skill_tint)
	player_body.add_child(_charge_aim)

func _spawn_cyclone() -> bool:
	if not cyclone_scene:
		return false
	var player_pos: Vector2 = player_body.global_position if player_body else Vector2.ZERO
	var mouse_pos: Vector2 = player_body.get_global_mouse_position() if player_body else Vector2.ZERO

	# Giới hạn phạm vi thi triển tối đa 180 px từ vị trí người chơi
	var target_offset := mouse_pos - player_pos
	if target_offset.length() > r_max_cast_range:
		target_offset = target_offset.normalized() * r_max_cast_range

	var cyclone := cyclone_scene.instantiate() as Cyclone
	cyclone.duration = r_duration
	cyclone.pull_radius = r_pull_radius
	cyclone.damage_radius = r_damage_radius
	cyclone.damage_per_tick = r_damage_per_tick * get_outgoing_multiplier()
	cyclone.total_ticks = r_ticks
	cyclone.pull_enabled = bool(r_spec.get("pull", false))
	cyclone.tint = skill_tint
	cyclone.style = str(r_spec.get("fx", "cyclone"))
	cyclone.tick_hit.connect(_on_r_tick_hit.bind(r_spec))

	_effect_parent().add_child(cyclone)
	cyclone.global_position = player_pos + target_offset
	return true

func _on_r_tick_hit(enemy: Node2D, dmg: float, spec: Dictionary) -> void:
	_apply_status(enemy, spec)
	skill_hit.emit("R", enemy, dmg)

# Đòn vòng quanh người dùng: sát thương, đẩy lùi, áp làm chậm/choáng; không xuyên tường.
func _slam(spec: Dictionary, damage: float, slot: String) -> int:
	if not player_body:
		return 0
	var radius := float(spec.get("radius", 45.0))
	var origin := player_body.global_position
	var hit_count := _hit_area(origin, radius, damage * get_outgoing_multiplier(), spec, slot, bool(spec.get("knockback", true)))
	if bool(spec.get("hammer_fx", false)):
		# Búa lớn gõ xuống trước mặt; đất nứt khi búa chạm (sát thương đã tính ngay).
		var fx := str(spec.get("fx", "fire"))
		_spawn_hammer(origin + _cast_direction() * 14.0, _cast_direction(), false, func() -> void: _spawn_burst_at(origin, radius, fx))
	else:
		_spawn_burst(radius, str(spec.get("fx", "fire")))
	return hit_count

func _apply_status(enemy: Node2D, spec: Dictionary) -> void:
	if not is_instance_valid(enemy):
		return
	if spec.has("burn_dps") and enemy.get("is_dead") != true:
		BURN_EFFECT.apply_to(enemy, float(spec["burn_dps"]) * _damage_scale, float(spec.get("burn_time", 4.0)))
	var status := enemy.get_node_or_null("StatusEffectComponent") as StatusEffectComponent
	if not status:
		return
	if spec.has("holy"):
		status.apply_holy(float(spec.get("vulnerable", 0.0)), float(spec.get("weaken", 0.0)), float(spec["slow_time"]))
	if spec.has("wet"):
		status.apply_wet(StatusEffectComponent.WET_TIME)
	var stun := float(spec.get("stun", 0.0))
	var frozen := spec.has("wet_freeze") and status.wet_timer > 0.0
	if frozen:
		stun = float(spec["wet_freeze"])
		status.wet_timer = 0.0
	if spec.has("ice"):
		status.apply_ice(stun if stun > 0.0 else float(spec.get("slow_time", 1.0)), frozen)
	if spec.has("slow"):
		status.apply_slow(float(spec["slow"]) * (0.5 if spec.has("holy") and status.is_boss else 1.0), float(spec.get("slow_time", 1.0)))
	if stun > 0.0:
		status.apply_hard_cc(stun)

func _is_wall_between(from: Vector2, target: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(from, target)
	query.collision_mask = 1
	return not player_body.get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func _spawn_burst(radius: float, style: String) -> void:
	if not player_body:
		return
	_spawn_burst_at(player_body.global_position, radius, style)

func _spawn_burst_at(at: Vector2, radius: float, style: String) -> void:
	var burst: Node2D = SKILL_BURST.new()
	burst.set("radius", radius)
	burst.set("color", skill_tint)
	burst.set("style", style)
	_effect_parent().add_child(burst)
	burst.global_position = at

# (2026-12-21) Búa lớn gõ xuống ở at (nhân vật hệ đất); on_strike chạy đúng lúc búa chạm đất.
func _spawn_hammer(at: Vector2, direction: Vector2, raised: bool, on_strike: Callable) -> void:
	var hammer: Node2D = HAMMER_STRIKE.new()
	hammer.set("color", skill_tint)
	hammer.set("flip", direction.x < 0.0)
	hammer.set("start_raised", raised)
	hammer.connect("struck", on_strike)
	_effect_parent().add_child(hammer)
	hammer.global_position = at

# Khiên đi theo người dùng nên gắn làm con của Player; dựng lại khiên thì bỏ hình cũ.
func _spawn_shield_aura() -> void:
	if not player_body:
		return
	var old := player_body.get_node_or_null("ShieldAura")
	if old:
		old.name = "ShieldAuraOld"
		old.queue_free()
	var aura: Node2D = SHIELD_AURA.new()
	aura.name = "ShieldAura"
	aura.set("skill", self)
	aura.set("color", skill_tint)
	player_body.add_child(aura)

# (2026-12-27) Bỏ mọi chiêu còn tác dụng (vào, ra Tháp Thử Thách): khiên, Kiếm Ý, Kiếm Tâm, chiêu đang múa hay gồng,
# vùng và đạn còn trên sân, làm chậm trên người.
func clear_effects() -> void:
	cancel_charge()
	shield_timer = 0.0
	heart_timer = 0.0
	stacks = 0
	_stack_timer = 0.0
	if _flurry_tween and _flurry_tween.is_valid():
		_flurry_tween.kill()
	if player_body:
		player_body.set("slow_left", 0.0)
	for group in ["holy_fields", "light_domains", "heal_orbs"]:
		for node in get_tree().get_nodes_in_group(group):
			node.queue_free()
	for node in _effect_parent().get_children():
		if node.get_script() in LEFTOVER_SCRIPTS:
			node.queue_free()

# Vòng sáng nằm trên mặt đất, dưới chân người và quái: xếp ngay sau nút Environment (z_index âm thì chìm dưới nền).
func _add_ground_effect(effect: Node2D) -> void:
	var parent := _effect_parent()
	parent.add_child(effect)
	effect.global_position = player_body.global_position
	var ground := parent.get_node_or_null("Environment")
	if ground:
		parent.move_child(effect, ground.get_index() + 1)

func _effect_parent() -> Node:
	var root := get_tree().current_scene
	return root if root else get_parent()

# Thêm năng lượng nguyên tố khi đánh trúng mục tiêu (kiếm hoặc kỹ năng)
func add_energy(amount: float) -> void:
	if amount <= 0.0:
		return
	var old_val := current_energy
	current_energy = clampf(current_energy + amount, 0.0, max_energy)
	if current_energy != old_val:
		energy_changed.emit(current_energy, max_energy)

# Đòn chém kiếm trúng đích: +5 năng lượng mỗi mục tiêu
func on_sword_hit(enemy: Node2D) -> void:
	add_energy(sword_energy_gain + sword_energy_bonus)
	_on_basic_hit(enemy)
	skill_hit.emit("Sword", enemy, 20.0)

# Cấu hình dự phòng nếu Project Settings chưa có Action
func _setup_fallback_input_actions() -> void:
	if not InputMap.has_action("skill_e"):
		InputMap.add_action("skill_e")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_E
		InputMap.action_add_event("skill_e", ev)

	if not InputMap.has_action("skill_r"):
		InputMap.add_action("skill_r")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_R
		InputMap.action_add_event("skill_r", ev)
