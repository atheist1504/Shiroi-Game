extends Area2D

# ResourceNode - Điểm thu thập tài nguyên (Cây, Tảng đá, Hòn đá nhỏ, Bụi thảo dược) (Bước 17)
@export var node_id: StringName = &"tree_01"
@export var node_type: String = "tree" # "tree", "stump", "rock", "pebble", "shell", "iron", "gold", "herb"
@export var resource_id: StringName = &"wood"
@export var yield_amount: int = 3
@export var respawn_seconds: float = 0.0 # 0 = dùng mặc định theo loại tài nguyên

const DEFAULT_RESPAWN_SECONDS: Dictionary = {&"wood": 60.0, &"stone": 90.0, &"herb": 45.0, &"iron_ore": 120.0, &"gold_ore": 180.0, &"seashell": 90.0, &"mat_hoa": 60.0, &"tinh_ngan": 240.0, &"truong_sinh_thao": 180.0}
const FALLBACK_RESPAWN_SECONDS: float = 60.0
# (2026-12-20) Khai thác quá mức thì cạn dần (giả định của Claude, mảng 7):
# mỗi lần khai thác (người chơi hoặc NPC) +1 "độ cạn", tự giảm 1 mỗi STRAIN_DECAY_SECONDS giờ game.
# Độ cạn vượt STRAIN_FREE thì thời gian mọc lại nhân thêm STRAIN_STEP mỗi bậc, tối đa STRAIN_MAX_FACTOR.
# Lưu trong cờ WorldState "strain_<node_id>" = [độ cạn, giờ game lúc ghi], không đổi cấu trúc save.
const STRAIN_FREE: float = 2.0
const STRAIN_STEP: float = 0.5
const STRAIN_MAX_FACTOR: float = 4.0
const STRAIN_DECAY_SECONDS: float = 300.0

@onready var prompt_label: Label = $PromptLabel
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var player_inside: bool = false
var is_harvested: bool = false
var _reserved_by_npc: StringName = &""
var _fade_tween: Tween = null

func _process(_delta: float) -> void:
	var clock := get_node_or_null("/root/WorldClock")
	if not clock:
		return
	var respawn_at := _get_respawn_at()
	if respawn_at >= 0.0 and float(clock.call("get_time")) >= respawn_at:
		if _is_in_camp():
			_stop_respawn() # Trại đã nở tới đây trong lúc chờ: không mọc lại nữa
		else:
			set_harvested(false, false)

# Tài nguyên trong vòng Trại khai thác xong là hết, không hồi sinh.
func _is_in_camp() -> bool:
	var base := get_node_or_null("/root/BaseManager")
	return base != null and bool(base.call("is_in_camp", global_position))

func _stop_respawn() -> void:
	var world_state = get_node_or_null("/root/WorldState")
	if world_state:
		world_state.set_flag(_respawn_flag_id(), -1.0)
	set_process(false)

func _ready() -> void:
	set_process(false)
	collision_layer = 0
	collision_mask = 2 # Player layer
	add_to_group("resource_nodes")

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if prompt_label:
		prompt_label.visible = false
		prompt_label.text = _get_prompt_text()
		if node_type in ["tree", "pine"]:
			prompt_label.position.y -= 16.0 # cây cao, đẩy chữ lên trên tán

	# Kiểm tra xem tài nguyên này đã từng thu thập trước đó chưa (từ WorldState)
	var world_state = get_node_or_null("/root/WorldState")
	if world_state and world_state.has_method("get_flag"):
		if world_state.get_flag(StringName("harvested_" + str(node_id))) == true:
			set_harvested(true, false)

func _unhandled_input(event: InputEvent) -> void:
	if not player_inside or is_harvested:
		return

	# Nhấn F để thu thập tài nguyên
	if event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F):
		_try_gather()
		get_viewport().set_input_as_handled()

func _try_gather() -> void:
	if is_harvested:
		return
	var inv_mgr = get_node_or_null("/root/InventoryManager")
	if not inv_mgr:
		return

	if resource_id != &"gold_ore" and not inv_mgr.can_add_item(resource_id, yield_amount):
		var notif_mgr = get_node_or_null("/root/NotificationManager")
		if notif_mgr:
			notif_mgr.show_warning("Túi đồ đã đầy! Không thể thu thập thêm.")
		return

	# Thu thập thành công
	add_strain()
	set_harvested(true, true)
	var party = get_node_or_null("/root/PartyManager")
	if party:
		party.grant_xp(party.HARVEST_XP)

func set_harvested(harvested: bool, notify: bool = false) -> void:
	# Chỗ đã bị công trình xây lên thì không bao giờ mọc lại (kể cả khi tải save).
	if not harvested and is_cleared():
		return
	is_harvested = harvested
	if is_harvested:
		if prompt_label:
			prompt_label.visible = false
		if collision_shape:
			collision_shape.set_deferred("disabled", true)

		if notify and resource_id == &"gold_ore":
			var base = get_node("/root/BaseManager")
			var earned: int = base.earn_ore_gold(yield_amount)
			var gold_notice = get_node_or_null("/root/NotificationManager")
			if gold_notice and earned > 0:
				gold_notice.show_success("+%d vàng" % earned)
			elif gold_notice:
				gold_notice.show_warning("Hôm nay đã nhận đủ %d vàng từ quặng." % base.DAILY_LIMITS["ore_gold"])
			var gold_bus = get_node_or_null("/root/EventBus")
			if gold_bus: # quặng vàng vào thẳng ví, nhưng vẫn tính cho nhiệm vụ đào quặng
				gold_bus.item_collected.emit(resource_id, yield_amount)
		elif notify:
			var inv_mgr = get_node_or_null("/root/InventoryManager")
			if inv_mgr:
				inv_mgr.add_item(resource_id, yield_amount)

			var event_bus = get_node_or_null("/root/EventBus")
			if event_bus:
				event_bus.item_collected.emit(resource_id, yield_amount)

			var notif_mgr = get_node_or_null("/root/NotificationManager")
			if notif_mgr:
				notif_mgr.show_item_pickup(resource_id, yield_amount)

		var activity_bus := get_node_or_null("/root/EventBus")
		if notify and activity_bus:
			activity_bus.player_activity.emit(StringName("mine_" + str(resource_id)), yield_amount)

		# Lưu cờ vào WorldState
		var world_state = get_node_or_null("/root/WorldState")
		if world_state and world_state.has_method("set_flag"):
			world_state.set_flag(StringName("harvested_" + str(node_id)), true)

		_schedule_respawn_if_needed()

		# Hiệu ứng mờ dần khi biến mất
		_kill_fade()
		_fade_tween = create_tween()
		_fade_tween.tween_property(self, "modulate:a", 0.0, 0.25)
		_fade_tween.tween_callback(func(): visible = false)
	else:
		_kill_fade()
		visible = true
		modulate.a = 1.0
		if collision_shape:
			collision_shape.set_deferred("disabled", false)
		_clear_harvest_flags()
		set_process(false)
		if player_inside and prompt_label:
			prompt_label.text = _get_prompt_text()
			prompt_label.visible = true
	_reserved_by_npc = &""

func get_respawn_duration() -> float:
	if respawn_seconds > 0.0:
		return respawn_seconds
	return float(DEFAULT_RESPAWN_SECONDS.get(resource_id, FALLBACK_RESPAWN_SECONDS))

func _strain_flag_id() -> StringName:
	return StringName("strain_" + str(node_id))

func _now() -> float:
	var clock := get_node_or_null("/root/WorldClock")
	return float(clock.call("get_time")) if clock else 0.0

# Độ cạn hiện tại (đã trừ phần tự hồi theo thời gian).
func get_strain() -> float:
	var world_state = get_node_or_null("/root/WorldState")
	if not world_state:
		return 0.0
	var data: Variant = world_state.get_flag(_strain_flag_id(), null)
	if not (data is Array) or (data as Array).size() < 2:
		return 0.0
	var elapsed: float = maxf(0.0, _now() - float(data[1]))
	return maxf(0.0, float(data[0]) - elapsed / STRAIN_DECAY_SECONDS)

func add_strain() -> void:
	var world_state = get_node_or_null("/root/WorldState")
	if world_state:
		world_state.set_flag(_strain_flag_id(), [get_strain() + 1.0, _now()])

func get_strain_factor() -> float:
	return clampf(1.0 + STRAIN_STEP * (get_strain() - STRAIN_FREE), 1.0, STRAIN_MAX_FACTOR)

func is_strained() -> bool:
	return get_strain_factor() > 1.0

# Mốc hồi sinh nằm trong WorldState nên được lưu cùng save; F9 không đặt lại giờ.
func _get_respawn_at() -> float:
	var world_state = get_node_or_null("/root/WorldState")
	if not world_state:
		return -1.0
	return float(world_state.get_flag(_respawn_flag_id(), -1.0))

func _cleared_flag_id() -> StringName:
	return StringName("cleared_" + str(node_id))

func is_cleared() -> bool:
	var world_state = get_node_or_null("/root/WorldState")
	return world_state != null and world_state.get_flag(_cleared_flag_id(), false) == true

# Công trình xây lên chỗ tài nguyên đã khai thác: dọn đất, tài nguyên mất hẳn.
func clear_for_building() -> void:
	var world_state = get_node_or_null("/root/WorldState")
	if world_state:
		world_state.set_flag(_cleared_flag_id(), true)
		world_state.set_flag(_respawn_flag_id(), -1.0)
	if not is_harvested:
		set_harvested(true, false)
	set_process(false)
	_kill_fade()
	visible = false

func _schedule_respawn_if_needed() -> void:
	if is_cleared() or _is_in_camp():
		_stop_respawn()
		return
	var clock := get_node_or_null("/root/WorldClock")
	var world_state = get_node_or_null("/root/WorldState")
	if not clock or not world_state:
		return
	if _get_respawn_at() < 0.0:
		world_state.set_flag(_respawn_flag_id(), float(clock.call("get_time")) + get_respawn_duration() * get_strain_factor())
	set_process(true)

func _clear_harvest_flags() -> void:
	var world_state = get_node_or_null("/root/WorldState")
	if not world_state:
		return
	var harvested_flag := StringName("harvested_" + str(node_id))
	if world_state.get_flag(harvested_flag) == true:
		world_state.set_flag(harvested_flag, false)
	if _get_respawn_at() >= 0.0:
		world_state.set_flag(_respawn_flag_id(), -1.0)

func _respawn_flag_id() -> StringName:
	return StringName("respawn_at_" + str(node_id))

func _kill_fade() -> void:
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = null

func is_available_for_npc(npc_id: StringName) -> bool:
	return not is_harvested and (_reserved_by_npc == StringName() or _reserved_by_npc == npc_id)

func reserve_for_npc(npc_id: StringName) -> bool:
	if npc_id == StringName() or not is_available_for_npc(npc_id):
		return false
	_reserved_by_npc = npc_id
	return true

func release_npc_reservation(npc_id: StringName) -> void:
	if _reserved_by_npc == npc_id:
		_reserved_by_npc = &""

func harvest_for_npc(npc_id: StringName) -> int:
	if npc_id == StringName() or _reserved_by_npc != npc_id or is_harvested or yield_amount <= 0:
		return 0
	# NPC harvesting marks the world node depleted without player inventory/reward events.
	add_strain()
	set_harvested(true, false)
	return yield_amount

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and not is_harvested:
		player_inside = true
		if prompt_label:
			prompt_label.text = _get_prompt_text()
			prompt_label.visible = true

func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_inside = false
		if prompt_label:
			prompt_label.visible = false

func _get_prompt_text() -> String:
	var item_name: String = str(resource_id)
	var inv_mgr = get_node_or_null("/root/InventoryManager")
	if inv_mgr:
		var def = inv_mgr.get_item_def(resource_id)
		if def:
			item_name = def.name
	var text := "[F] Thu thập %s (x%d)" % [item_name, yield_amount]
	if is_strained():
		text += " - đang cạn"
	return text

# Hình lấy từ bộ tile pixel của bản đồ (tools/gen_world_art.gd) cho hợp với cây, đá trang trí.
const ART: Texture2D = preload("res://assets/tiles/terrain_tiles.png")
# Cây, quặng là hình AI đã dán vào terrain_tiles.png (tools/ai_art.gd).
const ART_TREE := Rect2(0, 18 * 16, 48, 48) # cây tán xanh bạc to 3x3 ô (cột 0)
const ART_PEBBLE := Rect2(160, 22 * 16, 16, 16) # hòn đá nhỏ nhặt được
const ART_SHELL := Rect2(176, 22 * 16, 16, 16) # vỏ sò trên bãi cát (2026-11-19)
const ART_STUMP := Rect2(192, 22 * 16, 16, 16) # gốc cây nhặt được 1 gỗ (2026-11-17)
const ART_ROCK := Rect2(0, 21 * 16, 32, 32) # cụm đá mỏ 2x2 ô
const ART_IRON := Rect2(32, 21 * 16, 32, 32) # cụm quặng sắt 2x2 ô
const ART_GOLD := Rect2(64, 21 * 16, 32, 32) # cụm quặng vàng 2x2 ô
const ART_HERB: Texture2D = preload("res://assets/art_ai/herb_bush.png") # bụi thảo dược quả xanh
# (2026-11-24) Thông chặt được (cây nhỏ 2x2 hàng 19 cột 8), bụi hoa cho Mật hoa (hàng 21 cột 8),
# cụm Tinh ngân (hàng 21 cột 6), bụi Trường sinh thảo (hàng 22 cột 13).
const ART_PINE := Rect2(128, 19 * 16, 32, 32)
const ART_NECTAR := Rect2(128, 21 * 16, 32, 32)
const ART_SILVER := Rect2(96, 21 * 16, 32, 32)
const ART_SNOW_HERB := Rect2(208, 22 * 16, 16, 16)

# (2026-12-19) Cụm quặng và bụi hoa vẽ 20px thay vì 32px cho hợp cỡ nhân vật.
const CLUSTER_RECT := Rect2(-10, -14, 20, 20)
const HERB_SCALE: float = 0.65

func _draw() -> void:
	match node_type:
		"tree":
			draw_texture_rect_region(ART, Rect2(-24, -42, 48, 48), ART_TREE)
		"rock":
			draw_texture_rect_region(ART, CLUSTER_RECT, ART_ROCK)
		"shell":
			draw_texture_rect_region(ART, Rect2(-8, -10, 16, 16), ART_SHELL)
		"pebble":
			draw_texture_rect_region(ART, Rect2(-8, -10, 16, 16), ART_PEBBLE)
		"stump":
			draw_texture_rect_region(ART, Rect2(-8, -10, 16, 16), ART_STUMP)
		"iron":
			draw_texture_rect_region(ART, CLUSTER_RECT, ART_IRON)
		"gold":
			draw_texture_rect_region(ART, CLUSTER_RECT, ART_GOLD)
		"pine":
			draw_texture_rect_region(ART, Rect2(-16, -26, 32, 32), ART_PINE)
		"nectar":
			draw_texture_rect_region(ART, CLUSTER_RECT, ART_NECTAR)
		"silver":
			draw_texture_rect_region(ART, CLUSTER_RECT, ART_SILVER)
		"snow_herb":
			draw_texture_rect_region(ART, Rect2(-8, -10, 16, 16), ART_SNOW_HERB)
		"herb":
			var herb_size := ART_HERB.get_size() * HERB_SCALE
			draw_texture_rect(ART_HERB, Rect2(-herb_size.x * 0.5, 6 - herb_size.y, herb_size.x, herb_size.y), false)
