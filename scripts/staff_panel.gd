extends CanvasLayer

# Bảng giao việc (docs/CAN_CU.md): mở bằng F cạnh trạm khai thác hoặc tháp canh.
# Thuê NPC (vàng) và đưa/rút nhân vật gacha đúng nghề. Người được giao đi tới
# công trình rồi ẩn vào trong (worker_manager.gd).

const FANTASY_FRAME := preload("res://scripts/fantasy_frame.gd")
const PAUSE_MENU := preload("res://scripts/pause_menu.gd")
const BACKDROP := Color(FANTASY_FRAME.UI_BACKDROP, 0.6)
const PANEL_BG := FANTASY_FRAME.UI_PANEL
const ACCENT := FANTASY_FRAME.UI_ACCENT
const TEXT := FANTASY_FRAME.UI_TEXT
const MUTED := FANTASY_FRAME.UI_MUTED

var _building: BaseBuilding = null
var _title: Label
var _summary: Label
var _list: VBoxContainer

func _ready() -> void:
	layer = 94
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()

func is_open() -> bool:
	return visible

func open_for(building: BaseBuilding) -> void:
	_building = building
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

func refresh() -> void:
	if not visible:
		return
	if not is_instance_valid(_building):
		close()
		return
	var base := get_node("/root/BaseManager")
	var workers := get_tree().get_first_node_in_group("worker_manager")
	_title.text = str(base.get_definition(_building.building_type_id).display_name)
	_summary.text = str(base.call("staff_summary", _building))
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()

	var hire_row := _row()
	var hire_label := _label("NPC thuê: %d/%d" % [_building.hired, BaseBuilding.STATION_MAX_HIRED], 9, TEXT)
	hire_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hire_row.add_child(hire_label)
	var hire := _button("Thuê (%d vàng)" % base.STATION_HIRE_GOLD)
	hire.name = "HireButton"
	hire.disabled = _building.hired >= BaseBuilding.STATION_MAX_HIRED
	hire.pressed.connect(func() -> void:
		base.call("hire_station_npc", _building)
		refresh())
	hire_row.add_child(hire)

	# Nâng cấp công trình (docs/CAN_CU.md): trạm chứa và sinh nhiều hơn, tháp bắn mạnh và xa hơn.
	var upgrade_row := _row()
	var cost: Dictionary = base.call("get_upgrade_cost", _building)
	var upgrade_text := "Cấp %d (tối đa)" % _building.level if cost.is_empty() else "Cấp %d → %d: %s" % [_building.level, _building.level + 1, str(base.call("format_upgrade_cost", cost))]
	var upgrade_label := _label(upgrade_text, 9, TEXT)
	upgrade_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upgrade_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	upgrade_row.add_child(upgrade_label)
	var upgrade := _button("Nâng cấp")
	upgrade.name = "UpgradeButton"
	upgrade.disabled = cost.is_empty()
	upgrade.pressed.connect(func() -> void:
		base.call("upgrade_building", _building)
		refresh())
	upgrade_row.add_child(upgrade)

	var candidates: Array = workers.call("get_candidates", _building) if workers else []
	if candidates.is_empty():
		_list.add_child(_label("Chưa có nhân vật đúng nghề (%s)." % str(base.call("staff_job_hint", _building)), 9, MUTED))
	for entry in candidates:
		var row := _row()
		var here := StringName(entry["assigned_id"]) == _building.instance_id
		var where := ""
		if here:
			where = "ở đây" if bool(workers.call("is_inside_building", entry["id"])) else "đang tới"
		elif StringName(entry["assigned_id"]) != &"":
			var other: Node = base.call("_find_building_by_id", StringName(entry["assigned_id"]))
			where = "ở %s" % str(base.get_definition(other.building_type_id).display_name) if other else ""
		else:
			where = "rảnh"
		var info := _label("%s (%s) · %s" % [entry["name"], entry["job_name"], where], 9, TEXT)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		var button := _button("Rút ra" if here else "Đưa vào")
		button.name = "Worker_%s" % str(entry["id"])
		var character_id: StringName = entry["id"]
		button.pressed.connect(func() -> void:
			if here:
				workers.call("unassign", character_id)
			else:
				workers.call("assign", character_id, _building)
			refresh())
		row.add_child(button)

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
	var header := _row()
	_title = _label("", 12, TEXT)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)
	var close_button := _button("Đóng")
	close_button.pressed.connect(close)
	header.add_child(close_button)
	box.add_child(header)
	_summary = _label("", 9, ACCENT)
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_summary)
	var line := ColorRect.new()
	line.color = Color(ACCENT, 0.35)
	line.custom_minimum_size = Vector2(0, 1)
	box.add_child(line)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 4)
	box.add_child(_list)
	box.add_child(_label("Người được giao sẽ tới công trình rồi vào trong làm việc. F hoặc Esc để đóng.", 8, MUTED))

func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	if _list and not row.is_inside_tree():
		_list.add_child(row)
	return row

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
