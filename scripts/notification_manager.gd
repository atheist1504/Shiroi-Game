extends Node

# Autoload NotificationManager - Hệ thống Thông báo Toàn cục (Bước 17)
enum Type {
	SUCCESS,  # Xanh ngọc / lục: Thành công, nhặt đồ, hoàn thành
	INFO,     # Lam / Cyan: Thông tin, khám phá
	WARNING,  # Vàng cam: Cảnh báo, túi đầy
	ERROR     # Đỏ hồng: Thất bại, lỗi
}

const MAX_TOASTS: int = 3
const TOAST_DURATION: float = 3.0
const TOAST_TEXT_WIDTH: float = 140.0 # (2026-12-27) ô ôm sát chữ, chữ dài hơn thì xuống dòng
const ANTI_SPAM_WINDOW_MS: int = 800
const REGION_NAMES: Dictionary = {
	&"hope_valley_area": "Trại", &"zone_forest": "Khu Rừng", &"zone_stone_mine": "Mỏ Đá",
	&"zone_iron_mine": "Mỏ Sắt", &"zone_gold_mine": "Mỏ Vàng", &"zone_swamp": "Đầm Lầy", &"zone_dunes": "Đồi Cát",
	&"zone_ruins": "Tàn Tích", &"ruins": "Tàn Tích", &"ancient_archive": "Bản ghi cổ",
	&"north_mountains": "Núi tuyết phía bắc", &"zone_snow_mountain": "Núi Tuyết"
}

var _canvas_layer: CanvasLayer = null
var _vbox: VBoxContainer = null
# (2026-12-08) Cột nhặt đồ riêng, ngay dưới thông báo chung: mỗi vật phẩm một dòng, nhảy lần lượt.
const PICKUP_MAX_LINES: int = 8
const PICKUP_LINE_DURATION: float = 2.5
const PICKUP_STAGGER: float = 0.12
var _pickup_vbox: VBoxContainer = null
var _pickup_queue: Array = [] # [[item_id, amount], ...]
var _pickup_cooldown: float = 0.0
var _toast_tweens: Dictionary = {}

# Lịch sử chống spam: {"hash": last_tick_ms}
var _recent_messages: Dictionary = {}

signal notified(text: String)
var _column: VBoxContainer = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_create_ui()
	_connect_game_signals()

func _create_ui() -> void:
	_canvas_layer = CanvasLayer.new()
	# Dưới mọi bảng mở bằng phím (lớp 90 trở lên) để không đè lên bảng; vẫn trên HUD, bản đồ nhỏ, màn đêm đầu.
	_canvas_layer.layer = 85
	_canvas_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_canvas_layer)

	# (2026-11-17) Bên trái, trên thẻ tổ đội; trước đây ở bên phải dưới bản đồ nhỏ, đè lên khung
	# nhiệm vụ Hệ thống. (2026-12-08) Khung trạng thái chuyển xuống góc dưới phải nên cột lên cao,
	# chừa 40 điểm cho dòng tiêu đề của các bảng phủ màn hình.
	var column := VBoxContainer.new()
	column.offset_left = 8.0
	column.offset_top = 40.0
	column.offset_right = 168.0
	column.offset_bottom = 190.0
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 3)
	_canvas_layer.add_child(column)
	_column = column
	_follow_build_mode.call_deferred()

	_vbox = VBoxContainer.new()
	_vbox.process_mode = Node.PROCESS_MODE_ALWAYS
	_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vbox.add_theme_constant_override("separation", 2)
	column.add_child(_vbox)

	_pickup_vbox = VBoxContainer.new()
	_pickup_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pickup_vbox.add_theme_constant_override("separation", 1)
	column.add_child(_pickup_vbox)

# (2026-12-25) Bảng xây dựng (G) nằm bên trái, nên khi mở thì cột thông báo dời sang phải bảng.
func _follow_build_mode() -> void:
	var base := get_node_or_null("/root/BaseManager")
	if base:
		base.build_mode_changed.connect(func(active: bool) -> void:
			_column.position.x = 192.0 if active else 8.0)

func _connect_game_signals() -> void:
	# Lắng nghe các sự kiện từ EventBus
	var event_bus = get_node_or_null("/root/EventBus")
	if event_bus:
		if event_bus.has_signal("region_discovered"):
			event_bus.region_discovered.connect(func(r_id: StringName):
				show_info("Khám phá vùng đất: %s" % str(REGION_NAMES.get(r_id, r_id)))
			)
		if event_bus.has_signal("region_unlocked"):
			event_bus.region_unlocked.connect(func(r_id: StringName):
				show_success("Mở khóa khu vực mới: %s" % str(REGION_NAMES.get(r_id, r_id)))
			)
		if event_bus.has_signal("quest_completed"):
			event_bus.quest_completed.connect(func(q_id: StringName):
				show_success("Hoàn thành nhiệm vụ: %s!" % str(get_node("/root/QuestManager").get_quest_definition(q_id).get("title", q_id)))
			)

	# Lắng nghe QuestManager
	var quest_mgr = get_node_or_null("/root/QuestManager")
	if quest_mgr and quest_mgr.has_signal("quest_notification"):
		quest_mgr.quest_notification.connect(func(msg: String):
			show_info(msg)
		)

	# Lắng nghe SaveManager
	var save_mgr = get_node_or_null("/root/SaveManager")
	if save_mgr:
		if save_mgr.has_signal("save_completed"):
			save_mgr.save_completed.connect(func(_slot: int, ok: bool, msg: String):
				if ok:
					show_success(msg)
				else:
					show_error(msg)
			)
		if save_mgr.has_signal("load_completed"):
			save_mgr.load_completed.connect(func(_slot: int, ok: bool, msg: String):
				if ok:
					show_success(msg)
				else:
					show_error(msg)
			)

# Hiển thị thông báo nhặt vật phẩm: xếp hàng, mỗi món một dòng ở cột nhặt đồ.
func show_item_pickup(item_id: StringName, amount: int) -> void:
	_pickup_queue.append([item_id, amount])

func _process(delta: float) -> void:
	_pickup_cooldown -= delta
	if _pickup_queue.is_empty() or _pickup_cooldown > 0.0:
		return
	_pickup_cooldown = PICKUP_STAGGER
	var entry: Array = _pickup_queue.pop_front()
	_add_pickup_line(entry[0], int(entry[1]))

func _add_pickup_line(item_id: StringName, amount: int) -> void:
	var alive: Array[Control] = []
	for child in _pickup_vbox.get_children():
		if child is Control and not child.is_queued_for_deletion():
			alive.append(child as Control)
	while alive.size() >= PICKUP_MAX_LINES:
		_remove_toast(alive.pop_front())

	var color := Color(0.92, 0.92, 0.92)
	var icon: Texture2D = null
	var inv_mgr = get_node_or_null("/root/InventoryManager")
	if inv_mgr and inv_mgr.has_method("get_item_def"):
		var def = inv_mgr.get_item_def(item_id)
		if def:
			color = def.get_type_color()
			icon = def.icon

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.04, 0.06, 0.8)
	style.border_width_left = 2
	style.border_color = color
	style.content_margin_left = 5
	style.content_margin_right = 6
	style.content_margin_top = 0
	style.content_margin_bottom = 0
	panel.add_theme_stylebox_override("panel", style)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 3)
	panel.add_child(row)
	if icon:
		var tex := TextureRect.new()
		tex.texture = icon
		tex.custom_minimum_size = Vector2(8, 8)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(tex)
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = "+ %s x%d" % [_item_name(item_id), amount]
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", 7)
	row.add_child(label)
	_pickup_vbox.add_child(panel)

	# Hiện lên rồi mờ dần.
	panel.modulate.a = 0.0
	var tween := create_tween()
	var toast_instance_id := panel.get_instance_id()
	_toast_tweens[toast_instance_id] = tween
	tween.tween_property(panel, "modulate:a", 1.0, 0.1)
	tween.tween_interval(PICKUP_LINE_DURATION)
	tween.tween_property(panel, "modulate:a", 0.0, 0.3)
	tween.tween_callback(_finish_toast.bind(toast_instance_id))

func _item_name(item_id: StringName) -> String:
	var inv_mgr = get_node_or_null("/root/InventoryManager")
	if inv_mgr and inv_mgr.has_method("get_item_def"):
		var def = inv_mgr.get_item_def(item_id)
		if def:
			return def.name
	return str(item_id)

func show_success(text: String) -> void:
	show_notification(text, Type.SUCCESS)

func show_info(text: String) -> void:
	show_notification(text, Type.INFO)

func show_warning(text: String) -> void:
	show_notification(text, Type.WARNING)

func show_error(text: String) -> void:
	show_notification(text, Type.ERROR)

# (2026-12-25) Bảng phủ kín màn che mất cột thông báo, nên hiện dòng mới nhất cạnh nút đóng của bảng.
func attach_notice(panel: CanvasLayer, close_button: Button) -> void:
	var label := Label.new()
	label.name = "NoticeLabel"
	label.add_theme_font_size_override("font_size", 9)
	label.add_theme_color_override("font_color", Color(0.85, 1.0, 0.9))
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	close_button.add_sibling(label)
	close_button.get_parent().move_child(label, close_button.get_index())
	var timer := Timer.new()
	timer.one_shot = true
	timer.wait_time = TOAST_DURATION
	timer.timeout.connect(func() -> void: label.text = "")
	panel.add_child(timer)
	notified.connect(func(text: String) -> void:
		if panel.visible:
			label.text = text
			timer.start())
	panel.visibility_changed.connect(func() -> void: label.text = "")

# Hiển thị thông báo toàn cục với hàng đợi và chống spam
func show_notification(text: String, type: Type = Type.INFO) -> void:
	if text.strip_edges().is_empty():
		return

	# Chống spam thông báo trùng lặp trong thời gian ngắn
	var now := Time.get_ticks_msec()
	if _recent_messages.has(text):
		if now - int(_recent_messages[text]) < ANTI_SPAM_WINDOW_MS:
			return
	_recent_messages[text] = now
	notified.emit(text)

	# Dọn các toast cũ cùng tween của chúng trước khi vượt giới hạn.
	# Chỉ đếm toast còn sống: queue_free chưa gỡ node khỏi cây ngay trong khung hình này,
	# nên đếm get_child_count() sẽ xoá nhầm cả các toast vừa tạo.
	var alive: Array[Control] = []
	for child in _vbox.get_children():
		if child is Control and not child.is_queued_for_deletion():
			alive.append(child as Control)
	while alive.size() >= MAX_TOASTS:
		_remove_toast(alive.pop_front())

	# Tạo Toast PanelContainer
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Khung pixel chung của HUD; loại thông báo phân biệt bằng màu chữ và ký hiệu đầu dòng.
	var style: StyleBox = preload("res://scripts/fantasy_frame.gd").new()
	style.set_content_margin_all(3)

	var text_color: Color = Color.WHITE
	var icon_prefix: String = "ℹ "

	match type:
		Type.SUCCESS:
			text_color = Color(0.85, 1.0, 0.9)
			icon_prefix = "✓ "
		Type.INFO:
			text_color = Color(0.85, 0.95, 1.0)
			icon_prefix = "✦ "
		Type.WARNING:
			text_color = Color(1.0, 0.95, 0.8)
			icon_prefix = "⚠ "
		Type.ERROR:
			text_color = Color(1.0, 0.85, 0.85)
			icon_prefix = "✕ "

	panel.add_theme_stylebox_override("panel", style)

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 3)
	margin.add_theme_constant_override("margin_top", 0)
	margin.add_theme_constant_override("margin_right", 3)
	margin.add_theme_constant_override("margin_bottom", 0)
	panel.add_child(margin)

	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = icon_prefix + text
	label.add_theme_color_override("font_color", text_color)
	label.add_theme_font_size_override("font_size", 7)
	label.add_theme_constant_override("line_spacing", 0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	margin.add_child(label)

	_vbox.add_child(panel)
	if label.get_minimum_size().x > TOAST_TEXT_WIDTH:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = TOAST_TEXT_WIDTH

	# Hiệu ứng mờ dần và trượt mượt mà
	panel.modulate.a = 0.0
	var tween := create_tween()
	var toast_instance_id := panel.get_instance_id()
	_toast_tweens[toast_instance_id] = tween
	tween.set_parallel(false)
	tween.tween_property(panel, "modulate:a", 1.0, 0.15)
	tween.tween_interval(TOAST_DURATION)
	tween.tween_property(panel, "modulate:a", 0.0, 0.3)
	tween.tween_callback(_finish_toast.bind(toast_instance_id))

func _remove_toast(panel: Control) -> void:
	var toast_instance_id := panel.get_instance_id()
	var tween := _toast_tweens.get(toast_instance_id) as Tween
	if tween and tween.is_valid():
		tween.kill()
	_toast_tweens.erase(toast_instance_id)
	panel.queue_free()

func _finish_toast(toast_instance_id: int) -> void:
	_toast_tweens.erase(toast_instance_id)
	var toast := instance_from_id(toast_instance_id)
	if is_instance_valid(toast) and toast is Node:
		(toast as Node).queue_free()
