extends CanvasLayer

# (2026-12-26) Bảng chọn tầng của Tháp Thử Thách (challenge_tower.gd): trái là 10 tầng, phải là quái, ba mục tiêu sao, nút Vào.

const FANTASY_FRAME := preload("res://scripts/fantasy_frame.gd")
const PAUSE_MENU := preload("res://scripts/pause_menu.gd")
const ACCENT := FANTASY_FRAME.UI_ACCENT
const TEXT := FANTASY_FRAME.UI_TEXT
const MUTED := FANTASY_FRAME.UI_MUTED
const GOALS: Array[String] = ["Qua tầng", "Qua trong 90 giây", "Không ai trong đội gục"]

var tower: Node2D = null
var selected: int = 0
var _star_label: Label
var _result: Label
var _rows: Array[Button] = []
var _title: Label
var _foes: Label
var _goal_labels: Array[Label] = []
var _enter: Button

func _ready() -> void:
	layer = 94
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()

func is_open() -> bool:
	return visible

func open(floor_index: int) -> void:
	visible = true
	get_tree().paused = true
	select(floor_index)

func close() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false

# Esc hoặc F đóng bảng; phím khác bị chặn để không mở bảng chồng lên.
func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or PAUSE_MENU.is_fullscreen_key(event):
		return
	var key := event as InputEventKey
	if key.pressed and not key.echo and key.physical_keycode in [KEY_ESCAPE, KEY_F]:
		close()
	get_viewport().set_input_as_handled()

func select(floor_index: int) -> void:
	selected = floor_index
	_star_label.text = "Sao: %d / %d" % [tower.total_stars(), tower.FLOORS.size() * 3]
	_result.text = tower.last_result
	for i in _rows.size():
		var stars: int = tower.star_count(i)
		_rows[i].text = "Tầng %d    %s" % [i + 1, "★".repeat(stars) + "☆".repeat(3 - stars) if tower.is_floor_open(i) else "Chưa mở"]
		_rows[i].set_pressed_no_signal(i == selected)
	_title.text = "Tầng %d" % (selected + 1)
	var lines: Array[String] = []
	for group in tower.FLOORS[selected]:
		lines.append("%d × %s" % [group[2], group[1]] if int(group[2]) > 1 else str(group[1]))
	_foes.text = "\n".join(lines)
	var mask: int = tower.get_stars(selected)
	for i in 3:
		var done := mask >> i & 1 == 1
		_goal_labels[i].text = "%s  %s%s" % ["★" if done else "☆", GOALS[i], "" if done else "  (+%d Tinh Vẫn)" % tower.STAR_REWARD]
		_goal_labels[i].add_theme_color_override("font_color", ACCENT if done else TEXT)
	_enter.disabled = not tower.is_floor_open(selected)
	_enter.text = "Vào tầng %d" % (selected + 1) if not _enter.disabled else "Qua tầng %d để mở" % selected

func _enter_floor() -> void:
	close()
	tower.start_floor(selected)

func _build() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(FANTASY_FRAME.UI_BACKDROP, 1.0)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var panel := PanelContainer.new()
	var style: StyleBox = FANTASY_FRAME.new()
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	box.add_child(header)
	header.add_child(_label("Tháp Thử Thách", 13, TEXT))
	_star_label = _label("", 10, ACCENT)
	header.add_child(_star_label)
	_result = _label("", 10, Color(0.6, 0.95, 0.65))
	_result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_result.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(_result)
	var close_button := _button("✕")
	close_button.name = "CloseButton"
	close_button.tooltip_text = "Đóng (Esc)"
	close_button.pressed.connect(close)
	header.add_child(close_button)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 24)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(body)
	var list := VBoxContainer.new()
	list.custom_minimum_size = Vector2(210, 0)
	list.add_theme_constant_override("separation", 4)
	body.add_child(list)
	for i in 10:
		var row := _button("")
		row.name = "Floor%d" % (i + 1)
		row.toggle_mode = true
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.custom_minimum_size = Vector2(0, 24)
		row.pressed.connect(func() -> void: select(i))
		list.add_child(row)
		_rows.append(row)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 7)
	body.add_child(side)
	_title = _label("", 16, ACCENT)
	side.add_child(_title)
	side.add_child(_label("Quái", 10, MUTED))
	_foes = _label("", 11, TEXT)
	side.add_child(_foes)
	side.add_child(HSeparator.new())
	side.add_child(_label("Ba sao", 10, MUTED))
	for i in 3:
		var goal := _label("", 11, TEXT)
		side.add_child(goal)
		_goal_labels.append(goal)
	side.add_child(HSeparator.new())
	var rules := _label("Tối đa 3 phút. Vào và ra đều hồi đầy máu cả đội. Quái trong tháp không rơi đồ, không cho kinh nghiệm. Không lưu game khi đang trong tầng.", 9, MUTED)
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(rules)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(spacer)
	_enter = _button("")
	_enter.name = "EnterButton"
	_enter.custom_minimum_size = Vector2(0, 28)
	_enter.pressed.connect(_enter_floor)
	side.add_child(_enter)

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
	button.add_theme_font_size_override("font_size", 10)
	return button
