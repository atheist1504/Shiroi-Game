extends CanvasLayer

# Bảng công trình (2026-12-22): nhấp chuột trái vào công trình (hoặc F cạnh Nhà ở, Hàng rào) để mở, thay các
# dòng chữ nổi trên công trình. Hiện tình trạng, chỉ số cấp này → cấp sau, giá nâng cấp (có/cần), nút dùng và sửa.
# Chỉ số và giá đọc từ base_building.gd, base_manager.gd; Thư viện chiến thuật dùng chung get_stats, get_cost.

const FANTASY_FRAME := preload("res://scripts/fantasy_frame.gd")
const PAUSE_MENU := preload("res://scripts/pause_menu.gd")
const BACKDROP := Color(FANTASY_FRAME.UI_BACKDROP, 0.6)
const ACCENT := FANTASY_FRAME.UI_ACCENT
const TEXT := FANTASY_FRAME.UI_TEXT
const MUTED := FANTASY_FRAME.UI_MUTED
const GOOD := Color(0.55, 0.9, 0.5)
const BAD := Color(1.0, 0.5, 0.45)

var _building: BaseBuilding = null
var _art: TextureRect
var _title: Label
var _description: Label
var _status: Label
var _list: VBoxContainer
var _demolish_armed: bool = false

func _ready() -> void:
	layer = 94
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()

func is_open() -> bool:
	return visible

func get_building() -> BaseBuilding:
	return _building if is_instance_valid(_building) else null

func open_for(building: BaseBuilding) -> void:
	_building = building
	_demolish_armed = false
	visible = true
	get_tree().paused = true
	refresh()

func close() -> void:
	if not visible:
		return
	visible = false
	_building = null
	get_tree().paused = false

# Esc hoặc F đóng bảng; phím khác bị chặn (trừ toàn màn hình) để không mở bảng chồng lên.
func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or PAUSE_MENU.is_fullscreen_key(event):
		return
	var key := event as InputEventKey
	if key.pressed and not key.echo and key.physical_keycode in [KEY_ESCAPE, KEY_F]:
		close()
	get_viewport().set_input_as_handled()

static func is_upgradable(type_id: StringName) -> bool:
	return type_id == &"house" or type_id in BaseBuilding.UPGRADABLE_TYPES

# Chỉ số ở một cấp: [[tên, giá trị], ...].
static func get_stats(base: Node, type_id: StringName, level: int) -> Array:
	var up := level - 1
	var health := float(BaseBuilding.MAX_HEALTH_BY_TYPE.get(type_id, BaseBuilding.DEFAULT_MAX_HEALTH)) * (1.0 + BaseBuilding.HEALTH_PER_LEVEL * up)
	var stats := [["Máu", str(roundi(health))]]
	if BaseBuilding.STATION_ITEMS.has(type_id):
		var per_minute := 60.0 * level / (BaseBuilding.STATION_SECONDS_PER_UNIT * float(BaseBuilding.STATION_SLOWDOWN.get(type_id, 1.0)))
		stats.append(["Kho trạm", str(BaseBuilding.STATION_CAPACITY + BaseBuilding.STATION_CAPACITY_PER_LEVEL * up)])
		stats.append(["Tự sinh mỗi phút", String.num(per_minute, 1).trim_suffix(".0")])
	match type_id:
		&"house":
			stats.append(["Chỗ ngủ", str(int(base.BEDS_PER_HOUSE_LEVEL) * level)])
			stats.append(["Trại rộng thêm", str(roundi(float(base.CAMP_RADIUS_STEP) * level))])
		&"storage":
			stats.append(["Ô chứa", str(base.call("_storage_slots_for_level", level))])
		&"watchtower":
			stats.append(["Sát thương", str(roundi(BaseBuilding.TOWER_DAMAGE + BaseBuilding.TOWER_DAMAGE_PER_LEVEL * up))])
			stats.append(["Tầm bắn", str(roundi(BaseBuilding.TOWER_RANGE + BaseBuilding.TOWER_RANGE_PER_LEVEL * up))])
		&"shop":
			stats.append(["Món giảm giá mỗi ngày", str(int(base.SHOP_DEAL_COUNT) + up)])
			stats.append(["Giảm giá tối đa", "%d%%" % mini(40 + int(base.SHOP_DISCOUNT_BONUS_PER_LEVEL) * up, int(base.SHOP_MAX_DISCOUNT))])
	return stats

# Giá lên cấp `target`: {"gold": vàng, "items": nguyên liệu}; rỗng nếu không có cấp đó.
static func get_cost(base: Node, type_id: StringName, target: int) -> Dictionary:
	if not is_upgradable(type_id) or target < 2 or target > BaseBuilding.MAX_LEVEL:
		return {}
	if type_id == &"house":
		return {"gold": 0, "items": base.HOUSE_UPGRADE_COSTS[target]}
	return base.UPGRADE_COST_FENCE[target] if type_id == &"fence" else base.UPGRADE_COST_STANDARD[target]

static func get_art(type_id: StringName, level: int = 1) -> Texture2D:
	if type_id == &"house":
		return BaseBuilding.ART_HOUSE[clampi(level, 1, 3) - 1]
	if type_id == &"gate":
		return BaseBuilding.ART_GATE_CLOSED
	return BaseBuilding.ART_BY_TYPE.get(type_id, null)

func refresh() -> void:
	if not visible:
		return
	if not is_instance_valid(_building):
		close()
		return
	var base := get_node("/root/BaseManager")
	var type_id := _building.building_type_id
	var definition: BuildingDefinition = base.get_definition(type_id)
	var upgradable := is_upgradable(type_id)
	_art.texture = get_art(type_id, _building.level)
	_title.text = "%s · Cấp %d" % [definition.display_name, _building.level] if upgradable else definition.display_name
	_description.text = definition.description
	_status.text = str(base.call("building_status_text", _building))
	_status.visible = not _status.text.is_empty()
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_add_stats(base, type_id)
	if upgradable:
		_add_upgrade(base, type_id)
	_add_actions(base)
	_add_demolish(base)

func _add_stats(base: Node, type_id: StringName) -> void:
	var now := get_stats(base, type_id, _building.level)
	now[0][1] = "%d/%d" % [roundi(_building.current_health), roundi(_building.max_health)]
	var has_next := not get_cost(base, type_id, _building.level + 1).is_empty()
	var next := get_stats(base, type_id, _building.level + 1) if has_next else []
	var grid := GridContainer.new()
	grid.name = "Stats"
	grid.columns = 4 if has_next else 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 2)
	_list.add_child(grid)
	for i in now.size():
		var name_label := _label(now[i][0], 9, MUTED)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(name_label)
		grid.add_child(_label(now[i][1], 9, TEXT))
		if has_next:
			grid.add_child(_label("→", 9, MUTED))
			grid.add_child(_label(next[i][1], 9, GOOD))

func _add_upgrade(base: Node, type_id: StringName) -> void:
	_add_line()
	var cost := get_cost(base, type_id, _building.level + 1)
	if cost.is_empty():
		_list.add_child(_label("Đã đạt cấp tối đa.", 9, ACCENT))
		return
	_list.add_child(_label("Nâng lên cấp %d cần (đang có/cần):" % (_building.level + 1), 9, ACCENT))
	var costs := HFlowContainer.new()
	costs.name = "Costs"
	costs.add_theme_constant_override("h_separation", 12)
	_list.add_child(costs)
	var enough := true
	if int(cost["gold"]) > 0:
		enough = _add_cost(costs, "Vàng", int(get_node("/root/WalletManager").call("get_gold")), int(cost["gold"]))
	var inventory := get_node("/root/InventoryManager")
	for item_id in cost["items"]:
		var definition = inventory.call("get_item_def", StringName(item_id))
		var item_name := str(definition.name) if definition else str(item_id)
		enough = _add_cost(costs, item_name, int(inventory.call("get_item_count", StringName(item_id))), int(cost["items"][item_id])) and enough
	var upgrade := _button("Nâng cấp")
	upgrade.name = "UpgradeButton"
	upgrade.disabled = not enough
	upgrade.pressed.connect(func() -> void:
		base.call("upgrade_building", _building)
		refresh())
	_list.add_child(upgrade)

func _add_cost(parent: Control, item_name: String, have: int, need: int) -> bool:
	parent.add_child(_label("%s %d/%d" % [item_name, have, need], 9, GOOD if have >= need else BAD))
	return have >= need

# Nút dùng công trình (việc của phím F) và nút sửa khi hỏng.
func _add_actions(base: Node) -> void:
	var action := str(base.call("building_action_name", _building))
	var repair: Dictionary = base.call("get_repair_cost", _building)
	if action.is_empty() and repair.is_empty():
		return
	_add_line()
	var near := bool(base.call("is_player_near_building", _building))
	if not action.is_empty():
		var use := _button(action)
		use.name = "UseButton"
		use.disabled = not near
		use.pressed.connect(func() -> void:
			var target := _building
			close()
			base.call("use_building", target))
		_list.add_child(use)
	if not repair.is_empty():
		var fix := _button("Sửa: %s" % str(base.call("_format_costs", repair)))
		fix.name = "RepairButton"
		fix.disabled = not near or not bool(base.call("can_afford_repair", _building))
		fix.pressed.connect(func() -> void:
			base.call("repair_building", _building)
			refresh())
		_list.add_child(fix)
	if not near:
		_list.add_child(_label("Lại gần công trình để dùng hoặc sửa.", 8, MUTED))

# (2026-12-27) Phá bỏ như phím X trong chế độ xây: bấm hai lần, trả lại 80% vật liệu.
func _add_demolish(base: Node) -> void:
	_add_line()
	var refund: Dictionary = base.call("get_demolish_refund", _building)
	var back := "không nhận lại gì" if refund.is_empty() else "nhận lại " + str(base.call("_format_costs", refund))
	var demolish := _button(("Bấm lần nữa để phá: %s" if _demolish_armed else "Phá bỏ: %s") % back)
	demolish.name = "DemolishButton"
	demolish.add_theme_color_override("font_color", BAD)
	demolish.pressed.connect(_on_demolish_pressed)
	_list.add_child(demolish)

func _on_demolish_pressed() -> void:
	if not _demolish_armed:
		_demolish_armed = true
		refresh()
		return
	var target := _building
	close()
	var base := get_node("/root/BaseManager")
	var reason := str(base.call("demolish_building", target))
	if not reason.is_empty():
		base.call("_notify", reason, true)

func _build() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = BACKDROP
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(300, 0)
	var style: StyleBox = FANTASY_FRAME.new()
	style.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	box.add_child(header)
	_art = TextureRect.new()
	_art.custom_minimum_size = Vector2(56, 56)
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	header.add_child(_art)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(texts)
	_title = _label("", 12, TEXT)
	texts.add_child(_title)
	_description = _label("", 8, MUTED)
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(_description)
	var close_button := _button("Đóng")
	close_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	close_button.pressed.connect(close)
	header.add_child(close_button)
	_status = _label("", 9, ACCENT)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_status)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 5)
	box.add_child(_list)

func _add_line() -> void:
	var line := ColorRect.new()
	line.color = Color(ACCENT, 0.35)
	line.custom_minimum_size = Vector2(0, 1)
	_list.add_child(line)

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
