extends Control

# (2026-12-27) Banner nhân vật ở vòng đặc biệt của bảng Triệu hồi: hình nền có sẵn nhân vật bên phải
# (tools/make_banner_art.gd), tên ở bảng gỗ góc dưới trái, khung gỗ. Đã chọn mục tiêu thì hiện người đó, chưa chọn thì đổi luân phiên.
const TURN_TIME := 6.0
const FADE_TIME := 0.5
const WOOD := Color8(110, 68, 40)
const WOOD_DARK := Color8(44, 28, 24)
const GOLD := Color8(240, 196, 92)

var _characters: Array = []
var _index := 0
var _time := 0.0
var _target: StringName = &""
var _pages: Array[Control] = []
var _frame: Control
var _ratio := 2.0 # rộng / cao của hình

func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_fit)

# Luôn hiện trọn hình đúng tỉ lệ, khung gỗ ôm sát hình; khung chứa cao thấp thế nào cũng không cắt nhân vật.
func _fit() -> void:
	var area := Vector2(minf(size.x, size.y * _ratio), minf(size.y, size.x / _ratio)).floor()
	for part in _pages + ([_frame] if _frame else []):
		part.position = Vector2(floorf((size.x - area.x) * 0.5), 0.0)
		part.size = area
		part.queue_redraw()

func setup(characters: Array, elements: Dictionary) -> void:
	_characters = characters.filter(func(character: Dictionary) -> bool: return character.has("banner"))
	for character in _characters:
		var element: Dictionary = elements.get(character["element"], {})
		var page := TextureRect.new()
		page.texture = load(str(character["banner"])) as Texture2D
		page.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		page.stretch_mode = TextureRect.STRETCH_SCALE
		_ratio = page.texture.get_size().aspect()
		page.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.modulate.a = 0.0 if not _pages.is_empty() else 1.0
		add_child(page)
		_pages.append(page)
		_add_text(page, str(character["name"]), 19, Color(1.0, 0.98, 0.94), -53)
		_add_text(page, "★★★★★  %s • Hệ %s" % [character["job_name"], element.get("name", "?")], 8, GOLD, -24)
		page.draw.connect(_draw_plate.bind(page))
	var frame := Control.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.draw.connect(_draw_frame.bind(frame))
	add_child(frame)
	_frame = frame
	_fit()

func get_shown_id() -> StringName:
	return _characters[_index]["id"] if not _characters.is_empty() else &""

func show_target(target: StringName) -> void:
	_target = target
	for i in _characters.size():
		if _characters[i]["id"] == target:
			_index = i
	_time = 0.0

func _process(delta: float) -> void:
	if not is_visible_in_tree() or _pages.is_empty():
		return
	_time += delta
	if _target == &"" and _time >= TURN_TIME:
		_time = 0.0
		_index = (_index + 1) % _pages.size()
	for i in _pages.size():
		_pages[i].modulate.a = move_toward(_pages[i].modulate.a, 1.0 if i == _index else 0.0, delta / FADE_TIME)

func _add_text(page: Control, text: String, font_size: int, color: Color, from_bottom: float) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	label.offset_left = 10
	label.offset_right = 166
	label.offset_top = from_bottom
	label.offset_bottom = from_bottom
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color8(30, 20, 26))
	label.add_theme_constant_override("outline_size", 6 if font_size > 12 else 4)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(label)

# Bảng gỗ sau tên ở góc dưới trái, chừa trọn cảnh phía trên; đường kẻ vàng dưới tên, thoi ở giữa.
func _draw_plate(page: Control) -> void:
	var plate := Rect2(10, page.size.y - 54, 156, 45)
	page.draw_rect(plate, Color(WOOD_DARK, 0.94))
	page.draw_rect(plate, WOOD, false, 2.0)
	page.draw_rect(plate.grow(-3.0), Color(GOLD, 0.35), false, 1.0)
	var mid := Vector2(plate.get_center().x, plate.position.y + 28)
	page.draw_rect(Rect2(mid.x - 60, mid.y - 0.5, 120, 1), GOLD)
	page.draw_colored_polygon(PackedVector2Array([mid + Vector2(-3.5, 0), mid + Vector2(0, -3.5), mid + Vector2(3.5, 0), mid + Vector2(0, 3.5)]), GOLD)

func _draw_frame(frame: Control) -> void:
	var area := Rect2(Vector2.ZERO, frame.size)
	frame.draw_rect(area.grow(-1.0), WOOD_DARK, false, 4.0)
	frame.draw_rect(area.grow(-1.0), WOOD, false, 2.0)
	for corner in [area.position, Vector2(area.end.x - 6, 0), Vector2(0, area.end.y - 6), area.end - Vector2(6, 6)]:
		frame.draw_rect(Rect2(corner, Vector2(6, 6)), WOOD_DARK)
		frame.draw_rect(Rect2(corner + Vector2(1, 1), Vector2(4, 4)), GOLD)
