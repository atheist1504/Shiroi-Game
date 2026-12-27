extends CanvasLayer

# Bảng Cửa hàng (docs/KINH_TE.md): mở bằng F cạnh công trình Cửa hàng.
# Mua: kệ gỗ, hàng đứng trên ván có thẻ giá; tab theo loại (kệ cố định: nguyên liệu thường, vũ khí) và tab "Giảm giá"
# cạnh tab Trang bị, đổi theo ngày (lịch máy). Bán: túi đồ mở bên cạnh kệ như Kho chứa, bấm ô trong túi để bán; mọi món
# có giá (trừ đồ nhiệm vụ) bán được một nửa giá gốc. Dải dưới: chi tiết món, số lượng, tổng giá, nút Mua/Bán.

const FANTASY_FRAME := preload("res://scripts/fantasy_frame.gd")
const PAUSE_MENU := preload("res://scripts/pause_menu.gd")
const BACKDROP := Color(FANTASY_FRAME.UI_BACKDROP, 1.0)
const ACCENT := FANTASY_FRAME.UI_ACCENT
const TEXT := FANTASY_FRAME.UI_TEXT
const MUTED := FANTASY_FRAME.UI_MUTED
const DEALS_TAB := 100 # tab "Giảm giá", đứng sau các loại của ItemDefinition.Category
const MAX_AMOUNT := 999 # kệ thường mua một lần được nhiều; tab Giảm giá 99
const SHELF_COLUMNS := 5 # 5 loại vũ khí, mỗi bậc một hàng
const SHELF_ROWS := 3
const SHELF_ICON := 36.0
const TAG_HEIGHT := 14.0 # phần dưới mỗi hàng: mép ván và thẻ giá
const BAG_COLUMNS := 6
const BAG_SLOT := Vector2(43, 41) # như bảng Kho chứa
const TAG_COLOR := Color8(232, 212, 164)
const TAG_SALE := Color8(168, 226, 140)
const TAG_TEXT := Color8(58, 34, 22)
const TAG_SHORT := Color8(176, 40, 32)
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
var _shelf: PanelContainer
var _grid: GridContainer
var _bag_column: VBoxContainer
var _bag_grid: GridContainer
var _bag_slot: int = -1 # ô túi đang chọn để bán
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
	_selected = &""
	_bag_slot = -1
	_amount_spin.value = 1
	refresh()

# Chọn tab của kệ (ItemDefinition.Category hoặc DEALS_TAB); dùng cho nút và kiểm thử.
func select_category(category: int) -> void:
	_category = category
	if not _selling:
		_selected = &""
	refresh()

# Chọn món trên kệ để mua (đang ở chế độ Bán thì về Mua).
func select_item(item_id: StringName) -> void:
	_selling = false
	_selected = item_id
	_amount_spin.value = 1
	refresh()

# Chọn ô trong túi để bán.
func select_bag_slot(index: int) -> void:
	_bag_slot = index
	_amount_spin.value = 1
	refresh()

func _categories() -> Array[int]:
	var inventory := get_node("/root/InventoryManager")
	var result: Array[int] = []
	for item_id in get_node("/root/BaseManager").call("get_shop_shelf"):
		var def = inventory.call("get_item_def", item_id)
		if def and not result.has(int(def.category)):
			result.append(int(def.category))
	result.sort()
	result.append(DEALS_TAB)
	return result

func _items_in(category: int) -> Array[StringName]:
	var base := get_node("/root/BaseManager")
	var inventory := get_node("/root/InventoryManager")
	var result: Array[StringName] = []
	if category == DEALS_TAB:
		result.assign(base.call("get_shop_deals").keys())
		return result
	for item_id in base.call("get_shop_shelf"):
		var def = inventory.call("get_item_def", item_id)
		if def and int(def.category) == category:
			result.append(item_id)
	return result

func _unit_price(item_id: StringName) -> int:
	var base := get_node("/root/BaseManager")
	return int(base.call("get_shop_sell_price", item_id)) if _selling else int(base.call("get_shop_buy_price", item_id, _is_deal_tab()))

# Giá giảm chỉ tính khi đang ở tab Giảm giá; kệ thường bán giá gốc.
func _is_deal_tab() -> bool:
	return _category == DEALS_TAB

func refresh() -> void:
	if not visible:
		return
	var base := get_node("/root/BaseManager")
	var wallet := get_node("/root/WalletManager")
	var inventory := get_node("/root/InventoryManager")
	_refresh_upgrade_button(base)
	var gold := int(wallet.call("get_gold"))
	_gold_label.text = "Vàng: %d" % gold
	var categories := _categories()
	if not categories.has(_category):
		_category = categories[0]
	var deals: Dictionary = base.call("get_shop_deals") if _is_deal_tab() else {}
	_mode_buy.button_pressed = not _selling
	_mode_sell.button_pressed = _selling
	if _selling:
		_hint.text = "Bán được %d%% giá gốc. Hôm nay còn bán được %d vàng." % [int(base.SHOP_SELL_PERCENT), int(base.get_daily_left("sell_gold"))]
	else:
		var day := str(base.call("get_shop_day")).split("-")
		_hint.text = "Món giảm giá ngày %s/%s, sang ngày mới (theo lịch máy) sẽ đổi." % [day[2], day[1]] if _is_deal_tab() else ""
	var items := _items_in(_category)
	if _selling:
		_pick_bag_slot(base, inventory)
	elif not items.has(_selected):
		_selected = items[0] if not items.is_empty() else &""
	_refresh_tabs(categories)
	_refresh_shelf(items, deals, gold)
	_bag_column.visible = _selling
	if _selling:
		_refresh_bag(base, inventory)
	_refresh_detail(base, inventory, deals, gold)

# Ô đang chọn đã hết đồ thì chuyển sang ô khác cùng món, không còn thì ô bán được đầu tiên.
func _pick_bag_slot(base: Node, inventory: Node) -> void:
	var slots: Array[Dictionary] = inventory.call("get_all_slots")
	if _bag_slot >= 0 and bool(base.call("can_sell_shop_item", slots[_bag_slot]["item_id"])):
		_selected = slots[_bag_slot]["item_id"]
		return
	var same := -1
	var first := -1
	for i in slots.size():
		if not bool(base.call("can_sell_shop_item", slots[i]["item_id"])):
			continue
		if first < 0:
			first = i
		if same < 0 and slots[i]["item_id"] == _selected:
			same = i
	_bag_slot = same if same >= 0 else first
	_selected = slots[_bag_slot]["item_id"] if _bag_slot >= 0 else &""

func _refresh_tabs(categories: Array[int]) -> void:
	_clear(_tabs)
	for category in categories:
		var tab := _button(_category_name(category))
		tab.name = "Tab_%d" % category
		tab.toggle_mode = true
		tab.button_pressed = category == _category
		tab.pressed.connect(select_category.bind(category))
		_tabs.add_child(tab)

# Kệ: hàng đứng trên ván, thẻ giá gắn dưới mép ván (ván vẽ ở _draw_shelf).
func _refresh_shelf(items: Array[StringName], deals: Dictionary, gold: int) -> void:
	_clear(_grid)
	var base := get_node("/root/BaseManager")
	var inventory := get_node("/root/InventoryManager")
	for item_id in items:
		var def = inventory.call("get_item_def", item_id)
		var price := int(base.call("get_shop_buy_price", item_id, _is_deal_tab()))
		var discount := int(deals.get(item_id, 0))
		var slot := Button.new()
		slot.name = "Item_%s" % str(item_id)
		slot.focus_mode = Control.FOCUS_NONE
		slot.tooltip_text = "%s • %d vàng" % [def.name, price]
		var selected := not _selling and item_id == _selected
		for state in ["normal", "hover", "pressed"]:
			slot.add_theme_stylebox_override(state, _shelf_slot_style(selected, state == "hover"))
		var icon := _icon(def.icon)
		icon.anchor_left = 0.5
		icon.anchor_right = 0.5
		icon.anchor_top = 1.0
		icon.anchor_bottom = 1.0
		icon.offset_left = -SHELF_ICON * 0.5
		icon.offset_right = SHELF_ICON * 0.5
		icon.offset_bottom = -TAG_HEIGHT + _empty_below(def.icon) * SHELF_ICON
		icon.offset_top = icon.offset_bottom - SHELF_ICON
		slot.add_child(icon)
		var holder := CenterContainer.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		holder.offset_top = -TAG_HEIGHT + 2
		slot.add_child(holder)
		var tag := _label(str(price), 8, TAG_SHORT if gold < price else TAG_TEXT)
		tag.name = "Price"
		var tag_style := StyleBoxFlat.new()
		tag_style.bg_color = TAG_SALE if discount > 0 else TAG_COLOR
		tag_style.content_margin_left = 4
		tag_style.content_margin_right = 4
		tag_style.anti_aliasing = false
		tag.add_theme_stylebox_override("normal", tag_style)
		var tags := HBoxContainer.new()
		tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tags.add_theme_constant_override("separation", 0)
		holder.add_child(tags)
		tags.add_child(tag)
		if discount > 0:
			var badge := _label("-%d%%" % discount, 8, SALE_COLOR)
			badge.name = "Discount"
			var badge_style := tag_style.duplicate() as StyleBoxFlat
			badge_style.bg_color = Color8(38, 74, 36)
			badge.add_theme_stylebox_override("normal", badge_style)
			tags.add_child(badge)
		slot.pressed.connect(select_item.bind(item_id))
		_grid.add_child(slot)
	for i in range(items.size(), SHELF_COLUMNS * maxi(SHELF_ROWS, ceili(items.size() / float(SHELF_COLUMNS)))):
		var empty := Control.new()
		empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_grid.add_child(empty)
	for slot: Control in _grid.get_children():
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_shelf.queue_redraw()

# Phần trống dưới chân hình (0–1), để món đứng sát ván. Tính một lần cho mỗi hình.
static var _empty_below_cache: Dictionary = {}

func _empty_below(texture: Texture2D) -> float:
	if _empty_below_cache.has(texture):
		return _empty_below_cache[texture]
	var image: Image = texture.get_image() if texture else null
	var result := 0.0
	if image and not image.is_empty():
		if image.is_compressed():
			image.decompress()
		result = 1.0 - image.get_used_rect().end.y / float(image.get_height())
	_empty_below_cache[texture] = result
	return result

func _draw_shelf() -> void:
	var full := Rect2(Vector2.ZERO, _shelf.size)
	_shelf.draw_rect(full, Color8(46, 29, 23))
	for x in range(14, int(full.size.x), 24):
		_shelf.draw_rect(Rect2(x, 0, 1, full.size.y), Color8(36, 22, 18))
	var rows := ceili(_grid.get_child_count() / float(SHELF_COLUMNS))
	var row_height := _grid.size.y / maxi(rows, 1)
	for row in rows:
		var y := roundf(_grid.position.y + row_height * (row + 1) - TAG_HEIGHT)
		_shelf.draw_rect(Rect2(0, y + 5, full.size.x, 6), Color(0, 0, 0, 0.3))
		_shelf.draw_rect(Rect2(0, y, full.size.x, 5), Color8(116, 72, 42))
		_shelf.draw_rect(Rect2(0, y, full.size.x, 2), Color8(168, 112, 66))
	for x in [0.0, full.size.x - 6.0]:
		_shelf.draw_rect(Rect2(x, 0, 6, full.size.y), Color8(96, 58, 36))
		_shelf.draw_rect(Rect2(x, 0, 2, full.size.y), Color8(140, 90, 54))
	_shelf.draw_rect(Rect2(0, 0, full.size.x, 4), Color8(140, 90, 54))
	_shelf.draw_rect(Rect2(0, full.size.y - 2, full.size.x, 2), Color8(96, 58, 36))

# Túi đồ đúng thứ tự ô như bảng Túi đồ; món không bán được thì mờ.
func _refresh_bag(base: Node, inventory: Node) -> void:
	_clear(_bag_grid)
	var slots: Array[Dictionary] = inventory.call("get_all_slots")
	for i in slots.size():
		var item_id: StringName = slots[i]["item_id"]
		var button := Button.new()
		button.name = "Bag_%d" % i
		button.custom_minimum_size = BAG_SLOT
		button.focus_mode = Control.FOCUS_NONE
		for state in ["normal", "hover", "pressed", "disabled"]:
			button.add_theme_stylebox_override(state, _slot_style(i == _bag_slot, state == "hover"))
		button.disabled = not bool(base.call("can_sell_shop_item", item_id))
		var def = inventory.call("get_item_def", item_id)
		if def:
			var icon := _icon(def.icon)
			icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
			icon.modulate.a = 0.35 if button.disabled else 1.0
			button.add_child(icon)
			var amount := int(slots[i]["amount"])
			var count := _label(str(amount) if amount > 1 else "", 10, Color(1, 0.95, 0.72))
			count.mouse_filter = Control.MOUSE_FILTER_IGNORE
			count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			count.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
			count.offset_top = -14
			count.offset_right = -3
			count.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.05))
			count.add_theme_constant_override("outline_size", 3)
			button.add_child(count)
			button.tooltip_text = "%s • %s" % [def.name, "không bán được" if button.disabled else "bán %d vàng" % int(base.call("get_shop_sell_price", item_id))]
		button.pressed.connect(select_bag_slot.bind(i))
		_bag_grid.add_child(button)

func _refresh_detail(base: Node, inventory: Node, deals: Dictionary, gold: int) -> void:
	var has_item := _selected != &""
	_amount_spin.editable = has_item
	if not has_item:
		_detail_icon.texture = null
		_detail_name.text = "Túi không có món bán được" if _selling else "Chọn một món"
		_detail_info.text = ""
		_detail_desc.text = ""
		_total_label.text = ""
		_buy_button.text = "Bán" if _selling else "Mua"
		_buy_button.disabled = true
		return
	var item_def = inventory.call("get_item_def", _selected)
	var unit := _unit_price(_selected)
	var owned := int(inventory.call("get_item_count", _selected))
	var limit := 99 if _is_deal_tab() else MAX_AMOUNT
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
	elif int(deals.get(_selected, 0)) > 0:
		price_text = "Giá %d vàng (gốc %d, giảm %d%%)" % [unit, int(base.SHOP_PRICES[_selected]), int(deals[_selected])]
	_detail_info.text = "%s • Đang có %d" % [price_text, owned]
	if _selected == &"exp_potion" and not _selling:
		_detail_info.text += " • Hôm nay còn mua được %d" % limit
	_detail_desc.text = item_def.description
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
	_upgrade_button.tooltip_text = "Nâng Cửa hàng: %s. Cấp cao bán thêm vũ khí bậc kế, thêm 1 món giảm giá, giảm sâu hơn 5%%." % str(base.call("format_upgrade_cost", base.call("get_upgrade_cost", shop)))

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
		base.call("sell_shop_item", _selected, int(_amount_spin.value), _bag_slot)
		_amount_spin.value = 1
	else:
		base.call("buy_shop_item", _selected, int(_amount_spin.value), _is_deal_tab())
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
		DEALS_TAB:
			return "Giảm giá"
	return "Khác"

func _shelf_slot_style(selected: bool, hover: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1.0, 0.8, 0.5, 0.16 if selected else 0.08 if hover else 0.0)
	style.set_border_width_all(1 if selected else 0)
	style.border_color = SLOT_SELECTED
	style.anti_aliasing = false
	return style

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
	box.add_theme_constant_override("separation", 5)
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
	_shelf = PanelContainer.new()
	_shelf.name = "Shelf"
	_shelf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var shelf_margin := StyleBoxEmpty.new()
	shelf_margin.content_margin_left = 8
	shelf_margin.content_margin_right = 8
	shelf_margin.content_margin_top = 6
	shelf_margin.content_margin_bottom = 2
	_shelf.add_theme_stylebox_override("panel", shelf_margin)
	_shelf.draw.connect(_draw_shelf)
	body.add_child(_shelf)
	_grid = GridContainer.new()
	_grid.name = "ItemGrid"
	_grid.columns = SHELF_COLUMNS
	_grid.add_theme_constant_override("h_separation", 0)
	_grid.add_theme_constant_override("v_separation", 0)
	_grid.resized.connect(_shelf.queue_redraw)
	_shelf.add_child(_grid)
	_bag_column = VBoxContainer.new()
	_bag_column.name = "Bag"
	_bag_column.add_theme_constant_override("separation", 3)
	_bag_column.add_child(_label("Túi đồ: bấm món cần bán", 9, ACCENT))
	_bag_grid = GridContainer.new()
	_bag_grid.name = "BagGrid"
	_bag_grid.columns = BAG_COLUMNS
	_bag_grid.add_theme_constant_override("h_separation", 3)
	_bag_grid.add_theme_constant_override("v_separation", 3)
	_bag_column.add_child(_bag_grid)
	body.add_child(_bag_column)

	# Dải chi tiết phía dưới, như bảng Kho chứa.
	var detail := HBoxContainer.new()
	detail.custom_minimum_size = Vector2(0, 50)
	detail.add_theme_constant_override("separation", 6)
	box.add_child(detail)
	_detail_icon = _icon(null)
	_detail_icon.custom_minimum_size = Vector2(44, 44)
	detail.add_child(_detail_icon)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	detail.add_child(words)
	_detail_name = _label("", 10, Color(1.0, 0.86, 0.45))
	_detail_name.name = "DetailName"
	words.add_child(_detail_name)
	_detail_info = _label("", 8, MUTED)
	_detail_info.clip_text = true
	words.add_child(_detail_info)
	_detail_desc = _label("", 8, TEXT)
	_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_desc.max_lines_visible = 2
	words.add_child(_detail_desc)
	_amount_spin = SpinBox.new()
	_amount_spin.name = "AmountSpin"
	_amount_spin.min_value = 1
	_amount_spin.max_value = 99
	_amount_spin.step = 1
	_amount_spin.rounded = true
	_amount_spin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_amount_spin.select_all_on_focus = true
	_amount_spin.update_on_text_changed = true
	_amount_spin.get_line_edit().add_theme_font_size_override("font_size", 8)
	_amount_spin.value_changed.connect(func(_v: float) -> void: refresh())
	detail.add_child(_amount_spin)
	var all_button := _button("Hết")
	all_button.name = "AmountAllButton"
	all_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	all_button.pressed.connect(func() -> void: _amount_spin.value = max_amount())
	detail.add_child(all_button)
	_total_label = _label("", 9, ACCENT)
	_total_label.name = "TotalLabel"
	_total_label.custom_minimum_size = Vector2(84, 0)
	_total_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.add_child(_total_label)
	_buy_button = _button("Mua")
	_buy_button.name = "BuyButton"
	_buy_button.custom_minimum_size = Vector2(52, 24)
	_buy_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_buy_button.pressed.connect(_on_buy_pressed)
	detail.add_child(_buy_button)

	_hint = _label("", 8, MUTED)
	_hint.name = "Hint"
	box.add_child(_hint)

func _clear(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func _icon(texture: Texture2D) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon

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
