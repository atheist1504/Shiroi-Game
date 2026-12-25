extends CanvasLayer

# Bảng Cửa hàng (docs/KINH_TE.md): mở bằng F cạnh công trình Cửa hàng.
# Kiểu menu cửa hàng: chế độ Mua / Bán, tab theo loại vật phẩm, lưới ô (icon + giá), bấm ô thì
# cột phải hiện chi tiết, ô số lượng, tổng giá và nút Mua/Bán. Hàng mua đổi theo ngày (lịch máy),
# 1–2 món giảm giá; bán lại mọi món có giá (trừ đồ nhiệm vụ) lấy một nửa giá gốc.

const FANTASY_FRAME := preload("res://scripts/fantasy_frame.gd")
const PAUSE_MENU := preload("res://scripts/pause_menu.gd")
const BACKDROP := Color(FANTASY_FRAME.UI_BACKDROP, 1.0)
const ACCENT := FANTASY_FRAME.UI_ACCENT
const TEXT := FANTASY_FRAME.UI_TEXT
const MUTED := FANTASY_FRAME.UI_MUTED
const GRID_COLUMNS := 7
const GRID_ROWS := 4
const SLOT_SIZE := Vector2(55, 55) # (2026-12-26) bảng kín màn
const SLOT_BG := Color8(44, 28, 24, 242)
const SLOT_BORDER := Color8(110, 68, 40)
const SLOT_SELECTED := Color8(232, 190, 96)
const SALE_COLOR := Color(0.5, 0.95, 0.5)
const SHORT_COLOR := Color(0.85, 0.45, 0.4)

var _gold_label: Label
var _upgrade_button: Button
var _mode_buy: Button
var _mode_sell: Button
var _hint: Label
var _selling := false
var _tabs: HBoxContainer
var _grid: GridContainer
var _detail_icon: TextureRect
var _detail_name: Label
var _detail_info: Label
var _detail_desc: Label
var _total_label: Label
var _amount_spin: SpinBox
var _buy_button: Button
var _category: int = -1
var _selected: StringName = &""

func _ready() -> void:
	layer = 94
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()

func is_open() -> bool:
	return visible

func open() -> void:
	visible = true
	_selling = false
	_category = -1
	_selected = &""
	_amount_spin.value = 1
	get_tree().paused = true
	refresh()

func close() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false

# Esc hoặc F đóng bảng; phím khác bị chặn (trừ toàn màn hình) để không mở bảng chồng lên.
func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or PAUSE_MENU.is_fullscreen_key(event):
		return
	var key := event as InputEventKey
	# Đang gõ số lượng: để ô nhập nhận phím, Esc thì thôi gõ.
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit:
		if key.pressed and key.physical_keycode == KEY_ESCAPE:
			focus.release_focus()
			get_viewport().set_input_as_handled()
		return
	if key.pressed and not key.echo and key.physical_keycode in [KEY_ESCAPE, KEY_F]:
		close()
	get_viewport().set_input_as_handled()

func set_selling(selling: bool) -> void:
	_selling = selling
	_category = -1
	_selected = &""
	_amount_spin.value = 1
	refresh()

# Chọn tab loại vật phẩm (ItemDefinition.Category) và ô đang xem; dùng cho nút và kiểm thử.
func select_category(category: int) -> void:
	_category = category
	_selected = &""
	refresh()

func select_item(item_id: StringName) -> void:
	_selected = item_id
	_amount_spin.value = 1
	refresh()

# Món đang bày: hàng hôm nay khi mua, món bán được trong túi (mỗi loại một ô) khi bán.
func _listed_items() -> Array[StringName]:
	var base := get_node("/root/BaseManager")
	var result: Array[StringName] = []
	if not _selling:
		for item_id in base.call("get_shop_stock"):
			result.append(StringName(item_id))
		return result
	for slot in get_node("/root/InventoryManager").call("get_all_slots"):
		var item_id := StringName(slot["item_id"])
		if item_id != &"" and not result.has(item_id) and bool(base.call("can_sell_shop_item", item_id)):
			result.append(item_id)
	return result

func _categories() -> Array[int]:
	var inventory := get_node("/root/InventoryManager")
	var result: Array[int] = []
	for item_id in _listed_items():
		var def = inventory.call("get_item_def", item_id)
		if def and not result.has(int(def.category)):
			result.append(int(def.category))
	result.sort()
	return result

func _items_in(category: int) -> Array[StringName]:
	var inventory := get_node("/root/InventoryManager")
	var result: Array[StringName] = []
	for item_id in _listed_items():
		var def = inventory.call("get_item_def", item_id)
		if def and int(def.category) == category:
			result.append(item_id)
	return result

func _unit_price(item_id: StringName) -> int:
	var base := get_node("/root/BaseManager")
	return int(base.call("get_shop_sell_price" if _selling else "get_shop_buy_price", item_id))

func refresh() -> void:
	if not visible:
		return
	var base := get_node("/root/BaseManager")
	var wallet := get_node("/root/WalletManager")
	var inventory := get_node("/root/InventoryManager")
	_refresh_upgrade_button(base)
	var gold := int(wallet.call("get_gold"))
	_gold_label.text = "Vàng: %d" % gold
	_mode_buy.button_pressed = not _selling
	_mode_sell.button_pressed = _selling
	if _selling:
		_hint.text = "Bán được %d%% giá gốc. Hôm nay còn bán được %d vàng." % [int(base.SHOP_SELL_PERCENT), int(base.get_daily_left("sell_gold"))]
	else:
		var day := str(base.call("get_shop_day")).split("-")
		_hint.text = "Hàng ngày %s/%s, sang ngày mới (theo lịch máy) sẽ đổi." % [day[2], day[1]]
	var stock: Dictionary = {} if _selling else base.call("get_shop_stock")
	var categories := _categories()
	if not categories.has(_category):
		_category = categories[0] if not categories.is_empty() else -1
	var items := _items_in(_category)
	if not items.has(_selected):
		_selected = items[0] if not items.is_empty() else &""

	# Tab loại vật phẩm.
	for child in _tabs.get_children():
		_tabs.remove_child(child)
		child.queue_free()
	for category in categories:
		var tab := _button(_category_name(category))
		tab.name = "Tab_%d" % category
		tab.toggle_mode = true
		tab.button_pressed = category == _category
		var captured_category := category
		tab.pressed.connect(func() -> void: select_category(captured_category))
		_tabs.add_child(tab)

	# Lưới ô: icon + giá, ô đang chọn viền vàng; ô thừa để trống cho đủ khung.
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	for item_id in items:
		var def = inventory.call("get_item_def", item_id)
		var price := _unit_price(item_id)
		var discount := int(stock.get(item_id, 0))
		var slot := Button.new()
		slot.name = "Item_%s" % str(item_id)
		slot.custom_minimum_size = SLOT_SIZE
		slot.focus_mode = Control.FOCUS_NONE
		slot.tooltip_text = "%s • %d vàng" % [def.name, price]
		if _selling:
			slot.tooltip_text += " • có %d" % int(inventory.call("get_item_count", item_id))
		var selected := item_id == _selected
		for state in ["normal", "hover", "pressed"]:
			slot.add_theme_stylebox_override(state, _slot_style(selected, state == "hover"))
		var icon := TextureRect.new()
		icon.texture = def.icon
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon.offset_left = 6
		icon.offset_right = -6
		icon.offset_top = 3
		icon.offset_bottom = -14
		slot.add_child(icon)
		var price_color := ACCENT
		if not _selling and gold < price:
			price_color = SHORT_COLOR
		elif discount > 0:
			price_color = SALE_COLOR
		var price_label := _label(str(price), 9, price_color)
		price_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		price_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		price_label.offset_top = -14
		slot.add_child(price_label)
		if discount > 0:
			var badge := _label("-%d%%" % discount, 9, SALE_COLOR)
			badge.name = "Discount"
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			badge.position = Vector2(2, 0)
			slot.add_child(badge)
		elif _selling:
			var count := _label(str(int(inventory.call("get_item_count", item_id))), 9, TEXT)
			count.mouse_filter = Control.MOUSE_FILTER_IGNORE
			count.position = Vector2(2, 0)
			slot.add_child(count)
		var captured_id: StringName = item_id
		slot.pressed.connect(func() -> void: select_item(captured_id))
		_grid.add_child(slot)
	var rows := maxi(GRID_ROWS, ceili(items.size() / float(GRID_COLUMNS)))
	for i in range(items.size(), GRID_COLUMNS * rows):
		var empty := Panel.new()
		empty.custom_minimum_size = SLOT_SIZE
		empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
		empty.add_theme_stylebox_override("panel", _slot_style(false, false))
		_grid.add_child(empty)

	# Cột chi tiết món đang chọn.
	var has_item := _selected != &""
	_amount_spin.editable = has_item
	if not has_item:
		_detail_icon.texture = null
		_detail_name.text = "Túi không có món bán được" if _selling else "Chọn một món"
		_detail_info.text = ""
		_detail_desc.text = ""
		_total_label.text = ""
		_buy_button.disabled = true
		return
	var item_def = inventory.call("get_item_def", _selected)
	var unit := _unit_price(_selected)
	var owned := int(inventory.call("get_item_count", _selected))
	var limit := 99
	if _selling:
		limit = mini(owned, int(base.get_daily_left("sell_gold")) / unit)
	elif _selected == &"exp_potion":
		limit = int(base.get_daily_left("exp_potion"))
	_amount_spin.max_value = maxi(limit, 1)
	var quantity := int(_amount_spin.value)
	_detail_icon.texture = item_def.icon
	_detail_name.text = item_def.name
	var price_text := "Giá %d vàng" % unit
	if _selling:
		price_text = "Giá bán %d vàng" % unit
	elif int(stock.get(_selected, 0)) > 0:
		price_text = "Giá %d vàng (gốc %d, giảm %d%%)" % [unit, int(base.SHOP_PRICES[_selected]), int(stock[_selected])]
	_detail_info.text = "%s • %s • Đang có %d" % [item_def.get_category_name(), price_text, owned]
	_detail_desc.text = item_def.description
	if _selected == &"exp_potion" and not _selling:
		_detail_desc.text += "\nHôm nay còn mua được %d bình." % limit
	_total_label.text = ("Nhận: %d vàng" if _selling else "Tổng: %d vàng") % (unit * quantity)
	var ok := limit >= quantity and (_selling or gold >= unit * quantity)
	_total_label.add_theme_color_override("font_color", ACCENT if ok else SHORT_COLOR)
	_buy_button.text = "Bán" if _selling else "Mua"
	_buy_button.disabled = not ok

func _refresh_upgrade_button(base: Node) -> void:
	if not _upgrade_button:
		return
	var shop: Node = base.call("get_main_shop")
	if shop == null:
		_upgrade_button.visible = false
		return
	_upgrade_button.visible = true
	var level := int(shop.get("level"))
	if level >= BaseBuilding.MAX_LEVEL:
		_upgrade_button.text = "Cấp %d (tối đa)" % level
		_upgrade_button.disabled = true
		_upgrade_button.tooltip_text = ""
		return
	_upgrade_button.disabled = false
	_upgrade_button.text = "Cấp %d → %d" % [level, level + 1]
	_upgrade_button.tooltip_text = "Nâng Cửa hàng: %s. Cấp cao bày thêm 2 món, thêm 1 món giảm giá, giảm sâu hơn 5%%." % str(base.call("format_upgrade_cost", base.call("get_upgrade_cost", shop)))

func _on_upgrade_pressed() -> void:
	var base := get_node("/root/BaseManager")
	var shop: Node = base.call("get_main_shop")
	if shop and bool(base.call("upgrade_building", shop)):
		_selected = StringName()
	refresh()

# Nút "Hết": bán hết số đang có (trong giới hạn vàng của ngày), hoặc mua nhiều nhất theo vàng và chỗ trống trong túi.
func max_amount() -> int:
	var amount := int(_amount_spin.max_value)
	if not _selling and _selected != &"":
		amount = mini(amount, int(get_node("/root/WalletManager").call("get_gold")) / maxi(_unit_price(_selected), 1))
		while amount > 1 and not bool(get_node("/root/InventoryManager").call("can_add_item", _selected, amount)):
			amount -= 1
	return maxi(amount, 1)

func _on_buy_pressed() -> void:
	if _selected == &"":
		return
	_amount_spin.get_line_edit().release_focus()
	var base := get_node("/root/BaseManager")
	if _selling:
		base.call("sell_shop_item", _selected, int(_amount_spin.value))
		_amount_spin.value = 1
	else:
		base.call("buy_shop_item", _selected, int(_amount_spin.value))
	refresh()

func _category_name(category: int) -> String:
	match category:
		ItemDefinition.Category.MATERIAL:
			return "Nguyên liệu"
		ItemDefinition.Category.CONSUMABLE:
			return "Tiêu hao"
		ItemDefinition.Category.EQUIPMENT:
			return "Trang bị"
		ItemDefinition.Category.QUEST:
			return "Nhiệm vụ"
	return "Khác"

func _slot_style(selected: bool, hover: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = SLOT_BG.lightened(0.08) if hover else SLOT_BG
	style.set_border_width_all(2 if selected else 1)
	style.border_color = SLOT_SELECTED if selected else SLOT_BORDER
	style.anti_aliasing = false
	return style

func _build() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = BACKDROP
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var panel := PanelContainer.new()
	var style: StyleBox = FANTASY_FRAME.new()
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	var title := _label("Cửa hàng", 12, TEXT)
	header.add_child(title)
	_mode_buy = _button("Mua")
	_mode_buy.name = "ModeBuy"
	_mode_buy.toggle_mode = true
	_mode_buy.pressed.connect(func() -> void: set_selling(false))
	header.add_child(_mode_buy)
	_mode_sell = _button("Bán")
	_mode_sell.name = "ModeSell"
	_mode_sell.toggle_mode = true
	_mode_sell.pressed.connect(func() -> void: set_selling(true))
	header.add_child(_mode_sell)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	_gold_label = _label("", 9, ACCENT)
	_gold_label.name = "GoldLabel"
	header.add_child(_gold_label)
	# (2026-12-19) Nâng Cửa hàng ngay trong bảng: cấp cao bày thêm món, giảm giá sâu hơn.
	_upgrade_button = _button("Nâng cấp")
	_upgrade_button.name = "UpgradeShop"
	_upgrade_button.pressed.connect(_on_upgrade_pressed)
	header.add_child(_upgrade_button)
	var close_button := _button("✕")
	close_button.name = "CloseButton"
	close_button.tooltip_text = "Đóng (Esc)"
	close_button.pressed.connect(close)
	header.add_child(close_button)
	box.add_child(header)

	_tabs = HBoxContainer.new()
	_tabs.name = "Tabs"
	_tabs.add_theme_constant_override("separation", 3)
	box.add_child(_tabs)

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(body)
	_grid = GridContainer.new()
	_grid.name = "ItemGrid"
	_grid.columns = GRID_COLUMNS
	_grid.add_theme_constant_override("h_separation", 3)
	_grid.add_theme_constant_override("v_separation", 3)
	body.add_child(_grid)

	var detail_panel := PanelContainer.new()
	detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var detail_style := StyleBoxFlat.new()
	detail_style.bg_color = Color8(30, 19, 16, 235)
	detail_style.set_border_width_all(1)
	detail_style.border_color = SLOT_BORDER
	detail_style.set_content_margin_all(6)
	detail_style.anti_aliasing = false
	detail_panel.add_theme_stylebox_override("panel", detail_style)
	body.add_child(detail_panel)
	var detail := VBoxContainer.new()
	detail.add_theme_constant_override("separation", 4)
	detail_panel.add_child(detail)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 5)
	detail.add_child(name_row)
	_detail_icon = TextureRect.new()
	_detail_icon.custom_minimum_size = Vector2(44, 44)
	_detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_detail_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	name_row.add_child(_detail_icon)
	_detail_name = _label("", 12, Color(1.0, 0.86, 0.45))
	_detail_name.name = "DetailName"
	_detail_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_row.add_child(_detail_name)
	_detail_info = _label("", 9, MUTED)
	_detail_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(_detail_info)
	_detail_desc = _label("", 9, TEXT)
	_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_child(_detail_desc)
	var amount_row := HBoxContainer.new()
	amount_row.add_theme_constant_override("separation", 4)
	detail.add_child(amount_row)
	amount_row.add_child(_label("Số lượng", 8, TEXT))
	_amount_spin = SpinBox.new()
	_amount_spin.name = "AmountSpin"
	_amount_spin.min_value = 1
	_amount_spin.max_value = 99
	_amount_spin.step = 1
	_amount_spin.rounded = true
	_amount_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_amount_spin.select_all_on_focus = true
	_amount_spin.update_on_text_changed = true
	_amount_spin.get_line_edit().add_theme_font_size_override("font_size", 8)
	_amount_spin.value_changed.connect(func(_v: float) -> void: refresh())
	amount_row.add_child(_amount_spin)
	var all_button := _button("Hết")
	all_button.name = "AmountAllButton"
	all_button.pressed.connect(func() -> void: _amount_spin.value = max_amount())
	amount_row.add_child(all_button)
	_total_label = _label("", 9, ACCENT)
	_total_label.name = "TotalLabel"
	detail.add_child(_total_label)
	_buy_button = _button("Mua")
	_buy_button.name = "BuyButton"
	_buy_button.custom_minimum_size = Vector2(0, 22)
	_buy_button.pressed.connect(_on_buy_pressed)
	detail.add_child(_buy_button)

	_hint = _label("", 8, MUTED)
	_hint.name = "Hint"
	box.add_child(_hint)

func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 9)
	return button
