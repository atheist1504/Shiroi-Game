extends CanvasLayer

# Giao diện Túi đồ (Inventory UI) - Bước 17
@onready var panel_container: PanelContainer = $PanelContainer
@onready var grid_container: GridContainer = $PanelContainer/Margin/HBox/LeftCol/GridContainer
@onready var close_btn: Button = $PanelContainer/Margin/HBox/RightCol/Header/CloseBtn

# Các phần tử hiển thị chi tiết vật phẩm bên phải
@onready var detail_icon: TextureRect = $PanelContainer/Margin/HBox/RightCol/DetailBox/Margin/VBox/HeaderHBox/IconRect
@onready var detail_name: Label = $PanelContainer/Margin/HBox/RightCol/DetailBox/Margin/VBox/HeaderHBox/NameLabel
@onready var detail_category: Label = $PanelContainer/Margin/HBox/RightCol/DetailBox/Margin/VBox/CategoryLabel
@onready var detail_desc: Label = $PanelContainer/Margin/HBox/RightCol/DetailBox/Margin/VBox/DescLabel
@onready var detail_stack: Label = $PanelContainer/Margin/HBox/RightCol/DetailBox/Margin/VBox/StackLabel
@onready var use_btn: Button = $PanelContainer/Margin/HBox/RightCol/DetailBox/Margin/VBox/UseBtn

var _slot_panels: Array[PanelContainer] = []
var _hovered_slot_idx: int = -1 # chỉ để tô sáng ô dưới chuột
var _selected_slot_idx: int = -1
# Vứt đồ (docs/KINH_TE.md): ô số lượng + nút, đồ rơi xuống chân, nhặt lại bằng F.
const PICKUP_SCENE := preload("res://scenes/pickup_item.tscn")
var _drop_row: HBoxContainer
var _drop_spin: SpinBox

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

	if close_btn:
		close_btn.pressed.connect(func(): set_inventory_visible(false))
	if use_btn:
		use_btn.pressed.connect(_on_use_btn_pressed)

	_build_slot_grid()
	_build_drop_row()
	_build_sort_button()
	get_node("/root/NotificationManager").attach_notice(self, close_btn)

	# Lắng nghe thay đổi từ InventoryManager
	var inv_mgr = get_node_or_null("/root/InventoryManager")
	if inv_mgr:
		if inv_mgr.has_signal("inventory_changed"):
			inv_mgr.inventory_changed.connect(_refresh_ui)

func _unhandled_input(event: InputEvent) -> void:
	# Nhấn phím B để mở/đóng túi đồ
	if event.is_action_pressed("toggle_inventory") and (visible or not get_tree().paused): # phím đổi được trong Cài đặt (2026-12-20)
		set_inventory_visible(not visible)
		get_viewport().set_input_as_handled()
		return

	if visible:
		# Nhấn Esc để đóng túi đồ
		if event.is_action_pressed("pause_game") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE):
			set_inventory_visible(false)
			get_viewport().set_input_as_handled()
			return

func set_inventory_visible(is_vis: bool) -> void:
	visible = is_vis
	if visible:
		# Đóng băng thế giới/quái để người chơi không bị tấn công khi đang mở túi đồ
		get_tree().paused = true

		# Đóng nhật ký nhiệm vụ nếu đang mở để tránh đè giao diện
		var root := get_tree().current_scene
		if root:
			var qj = root.get_node_or_null("QuestJournal")
			if qj and qj.visible and qj.has_method("set_journal_visible"):
				qj.set_journal_visible(false)

		_refresh_ui()
		_show_item_details(-1)
	else:
		_check_resume_pause()

func _check_resume_pause() -> void:
	var root := get_tree().current_scene
	if root:
		var pm = root.get_node_or_null("PauseMenu")
		if pm and pm.visible:
			return
		var qj = root.get_node_or_null("QuestJournal")
		if qj and qj.visible:
			return
		var dbg = root.get_node_or_null("DebugPanel")
		if dbg and dbg.visible:
			return
	get_tree().paused = false

func _build_slot_grid() -> void:
	if not grid_container:
		return

	for child in grid_container.get_children():
		child.queue_free()
	_slot_panels.clear()

	for i in range(24):
		var slot_p := PanelContainer.new()
		slot_p.custom_minimum_size = Vector2(58, 58) # (2026-12-25) bảng phủ kín màn

		var style := StyleBoxFlat.new()
		# Ô gỗ nâu góc vuông như khung HUD (fantasy_frame.gd).
		style.bg_color = Color8(44, 28, 24, 242)
		style.set_border_width_all(1)
		style.border_color = Color8(110, 68, 40)
		style.anti_aliasing = false
		style.set_content_margin_all(2)
		slot_p.add_theme_stylebox_override("panel", style)

		# Icon vật phẩm
		var icon_rect := TextureRect.new()
		icon_rect.name = "Icon"
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.custom_minimum_size = Vector2(48, 48)
		icon_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_p.add_child(icon_rect)

		# Số lượng badge góc dưới
		var amt_label := Label.new()
		amt_label.name = "AmountLabel"
		amt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		amt_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		amt_label.add_theme_font_size_override("font_size", 10)
		amt_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.7))
		# (2026-12-21) PanelContainer bỏ qua neo: co số về góc dưới phải, viền tối cho dễ đọc trên icon.
		amt_label.size_flags_horizontal = Control.SIZE_SHRINK_END
		amt_label.size_flags_vertical = Control.SIZE_SHRINK_END
		amt_label.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.05))
		amt_label.add_theme_constant_override("outline_size", 3)
		amt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_p.add_child(amt_label)

		# (2026-12-26, chủ dự án) Bấm mới chọn ô; rê chuột chỉ tô sáng, không đổi món đang chọn.
		var idx := i
		slot_p.mouse_entered.connect(func(): _on_slot_mouse_entered(idx))
		slot_p.mouse_exited.connect(func(): _on_slot_mouse_exited(idx))
		slot_p.gui_input.connect(func(event: InputEvent):
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				_show_item_details(idx))

		grid_container.add_child(slot_p)
		_slot_panels.append(slot_p)

func _on_slot_mouse_entered(idx: int) -> void:
	_hovered_slot_idx = idx
	_paint_slots()

func _on_slot_mouse_exited(idx: int) -> void:
	if _hovered_slot_idx == idx:
		_hovered_slot_idx = -1
	_paint_slots()

# Ô đang chọn viền vàng dày, ô dưới chuột nền sáng hơn.
func _paint_slots() -> void:
	for i in _slot_panels.size():
		var style := _slot_panels[i].get_theme_stylebox("panel") as StyleBoxFlat
		var selected := i == _selected_slot_idx
		style.bg_color = Color8(74, 48, 38) if i == _hovered_slot_idx or selected else Color8(44, 28, 24, 242)
		style.border_color = Color8(240, 196, 92) if selected else Color8(110, 68, 40)
		style.set_border_width_all(2 if selected else 1)

func _refresh_ui() -> void:
	if not visible:
		return

	var inv_mgr = get_node_or_null("/root/InventoryManager")
	if not inv_mgr:
		return

	var slots: Array[Dictionary] = inv_mgr.get_all_slots()

	for i in range(min(_slot_panels.size(), slots.size())):
		var slot_p: PanelContainer = _slot_panels[i]
		var data: Dictionary = slots[i]
		var icon_rect: TextureRect = slot_p.get_node_or_null("Icon") as TextureRect
		var amt_label: Label = slot_p.get_node_or_null("AmountLabel") as Label

		var item_id: StringName = data.get("item_id", StringName())
		var amount: int = int(data.get("amount", 0))

		if item_id != StringName() and amount > 0:
			var def = inv_mgr.get_item_def(item_id)
			if def:
				if icon_rect:
					icon_rect.texture = def.icon
					icon_rect.visible = true
				if amt_label:
					amt_label.text = str(amount) if amount > 1 else ""
					amt_label.visible = true
			else:
				if icon_rect: icon_rect.visible = false
				if amt_label: amt_label.visible = false
		else:
			if icon_rect: icon_rect.visible = false
			if amt_label: amt_label.visible = false

	# Cập nhật chi tiết ô đang chọn nếu có
	if _selected_slot_idx >= 0 and _selected_slot_idx < slots.size():
		_show_item_details(_selected_slot_idx)

func _show_item_details(idx: int) -> void:
	_fill_item_details(idx)
	_paint_slots()

func _fill_item_details(idx: int) -> void:
	if idx < 0:
		_selected_slot_idx = -1
		if detail_name: detail_name.text = "Túi Đồ"
		if detail_category: detail_category.text = "Bấm vào ô để chọn vật phẩm"
		if detail_desc: detail_desc.text = "Sức chứa: 24 ô."
		if detail_stack: detail_stack.text = ""
		if detail_icon: detail_icon.texture = null
		if use_btn: use_btn.visible = false
		if _drop_row: _drop_row.visible = false
		return

	var inv_mgr = get_node_or_null("/root/InventoryManager")
	if not inv_mgr:
		return

	var slot: Dictionary = inv_mgr.get_slot(idx)
	var item_id: StringName = slot.get("item_id", StringName())
	var amount: int = int(slot.get("amount", 0))

	if item_id == StringName() or amount <= 0:
		_selected_slot_idx = -1
		if detail_name: detail_name.text = "(Ô trống)"
		if detail_category: detail_category.text = "Chưa có vật phẩm"
		if detail_desc: detail_desc.text = "Ô túi đồ này đang để trống."
		if detail_stack: detail_stack.text = ""
		if detail_icon: detail_icon.texture = null
		if use_btn: use_btn.visible = false
		if _drop_row: _drop_row.visible = false
		return

	if idx != _selected_slot_idx and _drop_spin:
		_drop_spin.value = 1
	_selected_slot_idx = idx
	var def = inv_mgr.get_item_def(item_id)
	if def:
		if detail_name: detail_name.text = def.name
		if detail_category: detail_category.text = "Loại: " + def.get_category_name()
		if detail_desc: detail_desc.text = def.description
		if detail_stack: detail_stack.text = "Số lượng: %d / %d" % [amount, def.max_stack]
		if detail_icon: detail_icon.texture = def.icon

		# Hiển thị nút "Sử dụng" nếu là vật phẩm tiêu hao (Consumable)
		if use_btn:
			if def.category == ItemDefinition.Category.CONSUMABLE:
				use_btn.visible = true
				use_btn.text = "Sử dụng (%s)" % def.name
			else:
				use_btn.visible = false
		# Đồ nhiệm vụ không vứt được.
		if _drop_row:
			_drop_row.visible = def.category != ItemDefinition.Category.QUEST
			_drop_spin.max_value = amount
	else:
		if use_btn: use_btn.visible = false
		if _drop_row: _drop_row.visible = false

func _on_use_btn_pressed() -> void:
	if _selected_slot_idx < 0:
		return

	var inv_mgr = get_node_or_null("/root/InventoryManager")
	if not inv_mgr:
		return

	var ok: bool = inv_mgr.use_item_at_slot(_selected_slot_idx)
	if ok:
		_refresh_ui()

func _build_drop_row() -> void:
	if not use_btn:
		return
	_drop_row = HBoxContainer.new()
	_drop_row.name = "DropRow"
	_drop_row.add_theme_constant_override("separation", 4)
	_drop_row.visible = false
	use_btn.add_sibling(_drop_row)
	_drop_spin = SpinBox.new()
	_drop_spin.name = "DropSpin"
	_drop_spin.min_value = 1
	_drop_spin.max_value = 1
	_drop_spin.step = 1
	_drop_spin.rounded = true
	_drop_spin.custom_minimum_size = Vector2(56, 24)
	_drop_spin.select_all_on_focus = true
	_drop_spin.update_on_text_changed = true
	_drop_spin.get_line_edit().add_theme_font_size_override("font_size", 10)
	_drop_row.add_child(_drop_spin)
	var all_btn := _small_button("Hết")
	all_btn.name = "DropAllBtn"
	all_btn.pressed.connect(func() -> void: _drop_spin.value = _drop_spin.max_value)
	_drop_row.add_child(all_btn)
	var drop_btn := _small_button("Vứt ra")
	drop_btn.name = "DropBtn"
	drop_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	drop_btn.pressed.connect(func() -> void:
		_drop_spin.get_line_edit().release_focus()
		drop_selected(int(_drop_spin.value)))
	_drop_row.add_child(drop_btn)

func _build_sort_button() -> void:
	var sort_btn := _small_button("Sắp xếp")
	sort_btn.name = "SortBtn"
	sort_btn.pressed.connect(func() -> void:
		_show_item_details(-1) # ô đã chọn có thể thành món khác
		get_node("/root/InventoryManager").sort_items())
	$PanelContainer/Margin/HBox/LeftCol/Header.add_child(sort_btn)

func _small_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0, 24)
	button.add_theme_font_size_override("font_size", 10)
	return button

# Bỏ đồ ở ô đang chọn ra khỏi túi, rơi thành đống đồ dưới chân người chơi (lưu cùng save như đồ rơi khác).
func drop_selected(quantity: int) -> bool:
	var inv_mgr = get_node_or_null("/root/InventoryManager")
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var scene_root := get_tree().current_scene
	if not inv_mgr or not player or not scene_root or _selected_slot_idx < 0:
		return false
	var slot: Dictionary = inv_mgr.get_slot(_selected_slot_idx)
	var item_id: StringName = slot.get("item_id", StringName())
	var def = inv_mgr.get_item_def(item_id)
	if item_id == StringName() or not def or def.category == ItemDefinition.Category.QUEST:
		return false
	quantity = clampi(quantity, 1, int(slot.get("amount", 0)))
	if not inv_mgr.remove_item(item_id, quantity, _selected_slot_idx):
		return false
	var pickup := PICKUP_SCENE.instantiate() as Node2D
	pickup.set("item_id", item_id)
	pickup.set("amount", quantity)
	pickup.set_meta("dropped", true)
	pickup.global_position = player.global_position + Vector2(randf_range(-10.0, 10.0), randf_range(10.0, 16.0))
	scene_root.add_child(pickup)
	var notifications := get_node_or_null("/root/NotificationManager")
	if notifications:
		notifications.call("show_success", "Đã vứt %d %s." % [quantity, def.name])
	_show_item_details(_selected_slot_idx)
	return true
