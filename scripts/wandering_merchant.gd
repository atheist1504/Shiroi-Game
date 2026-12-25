extends Node2D

# WanderingMerchant (2026-12-20): thương nhân lang thang (lớp 7, sự kiện ngẫu nhiên). Số liệu do Claude đặt.
# - Mỗi ngày của chu kỳ ngày đêm (day_night.gd) có VISIT_CHANCE ghé Trại, đứng cạnh đống lửa
#   từ sáng tới hết chiều tối, đêm thì rời đi. Có ghé hay không gieo ngẫu nhiên theo số ngày,
#   nên cùng một ngày luôn ra cùng kết quả (không cần lưu).
# - Bán STOCK_COUNT món hiếm không có trên kệ Cửa hàng, mỗi món tối đa STOCK_LIMIT cái,
#   giá = giá gốc Cửa hàng x PRICE_MARKUP. Đã mua trong ngày lưu ở cờ WorldState BOUGHT_FLAG.
# - Cần đã mở Trại. Đứng gần bấm F mở bảng mua; F/Esc hoặc đi xa thì đóng.

const BOUGHT_FLAG: StringName = &"merchant_bought"
const VISIT_CHANCE: float = 0.5
const STOCK_COUNT: int = 3
const STOCK_LIMIT: int = 2
const PRICE_MARKUP: float = 1.2
const INTERACT_RADIUS: float = 36.0
const SPOT_OFFSET := Vector2(56, 36) # so với đống lửa Trại
# (2026-12-21) Ngày không ghé Trại thì có FIELD_CHANCE đứng ở một chỗ ngoài bản đồ (gieo theo ngày như ghé Trại).
# Không báo, không hiện trên bản đồ: người chơi tự tình cờ gặp. Chỗ đứng: cạnh đường ở các vùng mở sớm
# (rừng, mỏ đá, mỏ sắt, mỏ vàng, bãi cỏ tây bắc Trại); khi đặt thì dời về ô đi được gần nhất.
const FIELD_CHANCE: float = 0.3
const FIELD_SPOTS: Array[Vector2] = [Vector2(1440, 200), Vector2(2100, 200), Vector2(1400, 560), Vector2(2000, 470), Vector2(520, 460)]
const POOL: Array[StringName] = [
	&"wind_essence", &"mat_hoa", &"tinh_ngan", &"truong_sinh_thao", &"exp_potion", &"mana_potion",
	&"weapon_sword_2", &"weapon_hammer_2", &"weapon_bow_2", &"weapon_magic_2", &"weapon_spear_2",
]

var _prompt: Label = null
var _panel: PanelContainer = null
var _rows: VBoxContainer = null
var _gold_label: Label = null
var _check_left: float = 0.0
var _placed: bool = false

func _ready() -> void:
	add_to_group("wandering_merchant")
	add_to_group("esc_panels") # pause_menu.gd nhường Esc khi bảng mua đang mở
	visible = false
	_prompt = Label.new()
	_prompt.text = "[F] Thương nhân lang thang"
	_prompt.position = Vector2(-60, -30)
	_prompt.size = Vector2(120, 12)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_font_size_override("font_size", 7)
	_prompt.add_theme_color_override("font_color", Color(1.0, 0.9, 0.4))
	_prompt.visible = false
	add_child(_prompt)
	_build_panel()

func _day_night() -> Node:
	return get_tree().get_first_node_in_group("day_night")

func get_day() -> int:
	var day_night := _day_night()
	return int(day_night.call("get_day_number")) if day_night else 1

# Hôm nay có ghé không (chưa xét giờ).
func visits_today() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("merchant_%d" % get_day())
	return rng.randf() < VISIT_CHANCE

# Hôm nay đứng ngoài bản đồ (chỉ khi không ghé Trại). Trả chỉ số FIELD_SPOTS, -1 là không.
func field_spot_today() -> int:
	if visits_today():
		return -1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("merchant_field_%d" % get_day())
	if rng.randf() >= FIELD_CHANCE:
		return -1
	return rng.randi_range(0, FIELD_SPOTS.size() - 1)

# Đang có mặt (ở Trại hoặc ngoài bản đồ): chu kỳ ngày chạy, đã mở Trại, hôm nay có ghé, chưa tới đêm.
func is_present() -> bool:
	var day_night := _day_night()
	if not day_night or not bool(day_night.call("is_active")):
		return false
	var base := get_node_or_null("/root/BaseManager")
	if not base or not bool(base.call("is_base_unlocked")):
		return false
	return (visits_today() or field_spot_today() >= 0) and float(day_night.call("get_phase")) < float(day_night.NIGHT_AT)

func get_stock() -> Array[StringName]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("merchant_stock_%d" % get_day())
	var pool := POOL.duplicate()
	var stock: Array[StringName] = []
	while stock.size() < STOCK_COUNT and not pool.is_empty():
		stock.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return stock

func get_price(item_id: StringName) -> int:
	var base := get_node_or_null("/root/BaseManager")
	var base_price := int(base.SHOP_PRICES.get(item_id, 50)) if base else 50
	return ceili(base_price * PRICE_MARKUP)

func get_bought(item_id: StringName) -> int:
	var world_state := get_node_or_null("/root/WorldState")
	var data: Variant = world_state.get_flag(BOUGHT_FLAG, {}) if world_state else {}
	if not data is Dictionary or int(data.get("day", -1)) != get_day():
		return 0
	return int((data.get("items", {}) as Dictionary).get(str(item_id), 0))

func get_left(item_id: StringName) -> int:
	var left := STOCK_LIMIT - get_bought(item_id)
	if item_id == &"exp_potion": # giới hạn ngày, chung với Cửa hàng
		left = mini(left, int(get_node("/root/BaseManager").get_daily_left("exp_potion")))
	return left

func buy(item_id: StringName) -> bool:
	var notifications := get_node_or_null("/root/NotificationManager")
	if not is_present() or not get_stock().has(item_id) or get_left(item_id) <= 0:
		return false
	var wallet := get_node_or_null("/root/WalletManager")
	var inventory := get_node_or_null("/root/InventoryManager")
	var price := get_price(item_id)
	if not wallet or not inventory or int(wallet.call("get_gold")) < price:
		if notifications:
			notifications.show_warning("Không đủ vàng: cần %d." % price)
		return false
	if int(inventory.call("add_item", item_id, 1)) > 0:
		if notifications:
			notifications.show_warning("Túi đầy.")
		return false
	wallet.call("spend_gold", price)
	if item_id == &"exp_potion":
		get_node("/root/BaseManager").use_daily("exp_potion", 1)
	var world_state := get_node("/root/WorldState")
	var data: Dictionary = {"day": get_day(), "items": {}}
	var saved: Variant = world_state.get_flag(BOUGHT_FLAG, {})
	if saved is Dictionary and int(saved.get("day", -1)) == get_day():
		data["items"] = (saved.get("items", {}) as Dictionary).duplicate()
	data["items"][str(item_id)] = int(data["items"].get(str(item_id), 0)) + 1
	world_state.set_flag(BOUGHT_FLAG, data)
	if notifications:
		var def = inventory.call("get_item_def", item_id)
		notifications.show_success("Mua %s (-%d vàng)." % [str(def.name) if def else str(item_id), price])
	_refresh_panel()
	return true

func _player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D

func _place() -> void:
	var field := field_spot_today()
	var spot: Vector2 = FIELD_SPOTS[field] if field >= 0 else Vector2(944, 640) + SPOT_OFFSET
	var navigation := get_parent().get_node_or_null("NPCManager") if get_parent() else null
	if navigation and bool(navigation.call("has_world_navigation")):
		var walkable: Vector2 = navigation.call("find_walkable_near", spot)
		if is_finite(walkable.x):
			spot = walkable
		_placed = true
	global_position = spot

func _process(delta: float) -> void:
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = 0.5
		var present := is_present()
		if present and not visible:
			_place()
			var notifications := get_node_or_null("/root/NotificationManager")
			if notifications and visits_today():
				notifications.show_info("Một thương nhân lang thang ghé Trại hôm nay.")
		elif present and not _placed:
			_place()
		visible = present
		if not present:
			close_panel()
	var player := _player()
	var near := visible and player != null and player.global_position.distance_to(global_position) <= INTERACT_RADIUS
	_prompt.visible = near and not is_panel_open()
	if is_panel_open() and not near:
		close_panel()

func _unhandled_input(event: InputEvent) -> void:
	if not visible or get_tree().paused:
		return
	var is_f: bool = event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_F)
	var is_esc: bool = event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_ESCAPE
	if is_panel_open() and (is_f or is_esc):
		close_panel()
		get_viewport().set_input_as_handled()
		return
	var player := _player()
	if is_f and player and player.global_position.distance_to(global_position) <= INTERACT_RADIUS:
		open_panel()
		get_viewport().set_input_as_handled()

func is_panel_open() -> bool:
	return _panel != null and _panel.visible

func open_panel() -> void:
	_refresh_panel()
	_panel.visible = true

func close_panel() -> void:
	if _panel:
		_panel.visible = false

func _build_panel() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_panel = PanelContainer.new()
	_panel.position = Vector2(240, 96) # bên phải cột thông báo góc trái
	_panel.custom_minimum_size = Vector2(230, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color8(44, 28, 24, 245)
	style.border_color = Color8(122, 74, 42)
	style.set_border_width_all(2)
	style.set_content_margin_all(6)
	_panel.add_theme_stylebox_override("panel", style)
	layer.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	_panel.add_child(box)
	var title := Label.new()
	title.text = "Thương nhân lang thang"
	title.add_theme_font_size_override("font_size", 9)
	title.add_theme_color_override("font_color", Color(0.95, 0.8, 0.45))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var header := HBoxContainer.new()
	box.add_child(header)
	header.add_child(title)
	var close_button := Button.new()
	close_button.text = "✕"
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.add_theme_font_size_override("font_size", 8)
	close_button.pressed.connect(close_panel)
	header.add_child(close_button)
	_gold_label = Label.new()
	_gold_label.add_theme_font_size_override("font_size", 7)
	_gold_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.35))
	box.add_child(_gold_label)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 3)
	box.add_child(_rows)
	var hint := Label.new()
	hint.text = "Hàng hiếm, chỉ hôm nay."
	hint.add_theme_font_size_override("font_size", 7)
	hint.add_theme_color_override("font_color", Color(0.75, 0.7, 0.62))
	box.add_child(hint)
	_panel.visible = false

func _refresh_panel() -> void:
	if not _rows:
		return
	for child in _rows.get_children():
		child.queue_free()
	var wallet := get_node_or_null("/root/WalletManager")
	_gold_label.text = "Vàng: %d" % (int(wallet.call("get_gold")) if wallet else 0)
	var inventory := get_node_or_null("/root/InventoryManager")
	var gold := int(wallet.call("get_gold")) if wallet else 0
	# (2026-12-21) Mỗi dòng: hình vật phẩm, tên, giá (đỏ nếu thiếu vàng), số còn lại, nút Mua.
	for item_id in get_stock():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		var def = inventory.call("get_item_def", item_id) if inventory else null
		var icon := TextureRect.new()
		icon.texture = def.icon if def else null
		icon.custom_minimum_size = Vector2(14, 14)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		row.add_child(icon)
		var name_label := Label.new()
		name_label.text = str(def.name) if def else str(item_id)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.add_theme_font_size_override("font_size", 8)
		name_label.add_theme_color_override("font_color", Color(0.96, 0.92, 0.84))
		row.add_child(name_label)
		var price_label := Label.new()
		var price := get_price(item_id)
		price_label.text = "%d vàng" % price
		price_label.add_theme_font_size_override("font_size", 7)
		price_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.35) if gold >= price else Color(1.0, 0.5, 0.45))
		row.add_child(price_label)
		var left_label := Label.new()
		left_label.text = "còn %d" % get_left(item_id)
		left_label.custom_minimum_size = Vector2(26, 0)
		left_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		left_label.add_theme_font_size_override("font_size", 7)
		left_label.add_theme_color_override("font_color", Color(0.7, 0.65, 0.58))
		row.add_child(left_label)
		var button := Button.new()
		button.name = "Buy_" + str(item_id)
		button.text = "Mua" if get_left(item_id) > 0 else "Hết"
		button.custom_minimum_size = Vector2(30, 0)
		button.add_theme_font_size_override("font_size", 7)
		button.disabled = get_left(item_id) <= 0
		button.pressed.connect(buy.bind(item_id))
		row.add_child(button)
		_rows.add_child(row)

func _draw() -> void:
	# Người buôn áo choàng tím, gùi hàng lớn sau lưng, gậy chống.
	draw_rect(Rect2(-9, -14, 8, 12), Color(0.45, 0.3, 0.16))
	draw_rect(Rect2(-9, -14, 8, 2), Color(0.6, 0.42, 0.22))
	draw_rect(Rect2(-4, -12, 9, 10), Color(0.42, 0.25, 0.5))
	draw_rect(Rect2(-3, -17, 7, 5), Color("e9c49b"))
	draw_rect(Rect2(-4, -19, 9, 3), Color(0.3, 0.18, 0.36))
	draw_rect(Rect2(-3, -2, 3, 3), Color("514a68"))
	draw_rect(Rect2(1, -2, 3, 3), Color("514a68"))
	draw_line(Vector2(7, -16), Vector2(7, 1), Color(0.5, 0.36, 0.2), 1.0)
