extends CanvasLayer

# (2026-12-27, chủ dự án) Bảng hiện sau khi qua một tầng của Tháp Thử Thách: Thoát hoặc Qua tầng sau (challenge_tower.gd).

const FANTASY_FRAME := preload("res://scripts/fantasy_frame.gd")
const PAUSE_MENU := preload("res://scripts/pause_menu.gd")

var tower: Node2D = null
var _title: Label
var _result: Label
var _next: Button

func _ready() -> void:
	layer = 94
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	var style: StyleBox = FANTASY_FRAME.new()
	style.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	_title = _label(16, FANTASY_FRAME.UI_ACCENT)
	box.add_child(_title)
	_result = _label(10, FANTASY_FRAME.UI_TEXT)
	box.add_child(_result)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var leave := _button("Thoát (Esc)")
	leave.name = "LeaveButton"
	leave.pressed.connect(_leave)
	row.add_child(leave)
	_next = _button("Qua tầng sau (F)")
	_next.name = "NextButton"
	_next.pressed.connect(_go_next)
	row.add_child(_next)

func open(floor_index: int, has_next: bool) -> void:
	_title.text = "Qua tầng %d" % (floor_index + 1)
	_result.text = tower.last_result
	_next.visible = has_next
	visible = true
	get_tree().paused = true

func close() -> void:
	if visible:
		visible = false
		get_tree().paused = false

func _leave() -> void:
	close()
	tower.leave()

func _go_next() -> void:
	close()
	tower.next_floor()

func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or PAUSE_MENU.is_fullscreen_key(event):
		return
	var key := event as InputEventKey
	get_viewport().set_input_as_handled()
	if key.pressed and not key.echo:
		if key.physical_keycode == KEY_ESCAPE:
			_leave()
		elif key.physical_keycode == KEY_F and _next.visible:
			_go_next()

func _label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(112, 26)
	button.add_theme_font_size_override("font_size", 10)
	return button
