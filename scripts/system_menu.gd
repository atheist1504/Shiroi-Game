extends CanvasLayer

# Bảng Hệ thống (docs/GIAO_DIEN.md): mở bằng nút Hệ thống cạnh bản đồ nhỏ hoặc phím Esc.
# Bên trái ảnh nhân vật chính và tên; bên phải lưới chức năng có icon.
# Bấm một chức năng thì đóng bảng rồi gửi phím tắt của chức năng đó.
# Cửa hàng không có phím tắt: mở thẳng bảng Cửa hàng (cần đã xây Cửa hàng ở Trại).
# Cài đặt không có phím tắt: mở thẳng bảng Cài đặt (pause_menu.gd).

signal item_chosen(keycode: Key)

const FANTASY_FRAME := preload("res://scripts/fantasy_frame.gd")
const UI_ICON := preload("res://scripts/ui_icon.gd")
const PAUSE_MENU := preload("res://scripts/pause_menu.gd")
const CHARACTER_ART: Texture2D = preload("res://assets/player/shiroi_character.png")
const ITEMS := [
	["Túi đồ", KEY_B, &"bag"], ["Nhiệm vụ", KEY_J, &"quest"], ["Xây dựng", KEY_G, &"build"],
	["Triệu hồi", KEY_T, &"summon"], ["Tổ đội", KEY_P, &"party"], ["Bản đồ", KEY_M, &"map"],
	["Nhân vật", KEY_C, &"character"], ["Thư viện", KEY_H, &"library"], ["Cửa hàng", KEY_NONE, &"shop"],
	["Lưu game", KEY_F5, &"save"], ["Tải game", KEY_F9, &"load"], ["Cài đặt", KEY_NONE, &"settings"],
]
const ITEM_SIZE := 84.0 # 12 ô, 4 cột × 3 hàng vừa màn 360
const COLUMNS := 4

# Tông xanh hợp với viền bản đồ nhỏ, váy và tóc Shiroi.
const BACKDROP := FANTASY_FRAME.UI_BACKDROP
const PANEL_BG := FANTASY_FRAME.UI_PANEL
const ACCENT := FANTASY_FRAME.UI_ACCENT
const LINE := FANTASY_FRAME.UI_LINE
const TEXT := FANTASY_FRAME.UI_TEXT

var _name_label: Label

func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()

func is_open() -> bool:
	return visible

func set_open(open: bool) -> void:
	if open == visible:
		return
	# (2026-12-27) Đang xây (G) thì không mở, để không chồng bảng khác lên chế độ xây.
	if open and get_node("/root/BaseManager").is_build_mode:
		get_node("/root/NotificationManager").show_warning("Đang xây dựng, bấm G để thoát trước.")
		return
	visible = open
	get_tree().paused = open
	if open:
		_refresh_name()

# Chạy trước _unhandled_input của các bảng khác: Esc đóng bảng này mà không mở lại,
# các phím khác bị chặn để không mở bảng chồng lên. F11/Alt+Enter vẫn để toàn màn hình xử lý.
func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or PAUSE_MENU.is_fullscreen_key(event):
		return
	var key := event as InputEventKey
	if key.pressed and not key.echo and key.physical_keycode == KEY_ESCAPE:
		set_open(false)
	get_viewport().set_input_as_handled()

func choose(index: int) -> void:
	var keycode: Key = ITEMS[index][1]
	# (2026-12-20) Túi đồ, Nhiệm vụ: phím đổi được trong Cài đặt, bấm theo phím đang gán.
	if ITEMS[index][2] == &"bag":
		keycode = PAUSE_MENU.bound_key(&"toggle_inventory", keycode)
	elif ITEMS[index][2] == &"quest":
		keycode = PAUSE_MENU.bound_key(&"toggle_journal", keycode)
	set_open(false)
	if ITEMS[index][2] == &"shop":
		get_node("/root/BaseManager").call("open_shop_from_menu")
		return
	if ITEMS[index][2] == &"settings":
		var pause_menu := get_tree().get_first_node_in_group("pause_menu")
		if pause_menu:
			pause_menu.call("pause_game")
			pause_menu.call("open_settings")
		return
	item_chosen.emit(keycode)

func _refresh_name() -> void:
	var party := get_node_or_null("/root/PartyManager")
	var player_name := "Shiroi"
	if party:
		player_name = str(party.get_profile(party.PROTAGONIST_ID)["name"])
	_name_label.text = player_name

func _build() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = BACKDROP
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	# Tiêu đề và đường kẻ trên.
	var title_icon: Control = UI_ICON.new()
	title_icon.set("kind", &"system")
	title_icon.set("color", ACCENT)
	title_icon.position = Vector2(16, 12)
	title_icon.size = Vector2(16, 16)
	add_child(title_icon)
	var title := _label("Hệ thống", 13, TEXT)
	title.position = Vector2(38, 9)
	add_child(title)
	var top_line := ColorRect.new()
	top_line.color = LINE
	top_line.position = Vector2(16, 34)
	top_line.size = Vector2(608, 1)
	add_child(top_line)

	var close := Button.new()
	close.name = "CloseButton"
	close.focus_mode = Control.FOCUS_NONE
	close.position = Vector2(600, 10)
	close.custom_minimum_size = Vector2(20, 20)
	close.size = Vector2(20, 20)
	close.tooltip_text = "Đóng"
	for state in ["normal", "hover", "pressed"]:
		close.add_theme_stylebox_override(state, _box(Color(0, 0, 0, 0) if state == "normal" else Color(ACCENT, 0.2), Color(0, 0, 0, 0), 10))
	var close_icon: Control = UI_ICON.new()
	close_icon.set("kind", &"close")
	close_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	close_icon.offset_left = 4
	close_icon.offset_top = 4
	close_icon.offset_right = -4
	close_icon.offset_bottom = -4
	close.add_child(close_icon)
	close.pressed.connect(set_open.bind(false))
	add_child(close)

	# Bên trái: ảnh nhân vật chính, tên ở dưới.
	var portrait := Panel.new()
	portrait.position = Vector2(16, 46)
	portrait.size = Vector2(176, 298)
	portrait.clip_contents = true
	portrait.add_theme_stylebox_override("panel", _box(PANEL_BG, LINE, 8))
	add_child(portrait)
	var art := TextureRect.new()
	art.texture = CHARACTER_ART
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	# (2026-12-22) Ảnh lấp kín chiều cao khung, phần thừa hai bên bị cắt; trước cắt đều nên nhân vật trông lệch
	# phải, nay dời ảnh sang trái 8 px.
	var art_h := portrait.size.y - 30.0
	var art_w := art_h * CHARACTER_ART.get_width() / CHARACTER_ART.get_height()
	# Khung cắt riêng nằm trong viền để ảnh lệch ra không đè lên viền khung.
	var art_clip := Control.new()
	art_clip.clip_contents = true
	art_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_clip.position = Vector2(1, 1)
	art_clip.size = Vector2(portrait.size.x - 2, art_h)
	portrait.add_child(art_clip)
	art.position = Vector2((art_clip.size.x - art_w) / 2.0 - 8.0, 0)
	art.size = Vector2(art_w, art_h)
	art_clip.add_child(art)
	var name_band := ColorRect.new()
	name_band.color = Color(0.17, 0.1, 0.08, 0.92)
	name_band.position = Vector2(1, portrait.size.y - 30)
	name_band.size = Vector2(portrait.size.x - 2, 29)
	portrait.add_child(name_band)
	var band_line := ColorRect.new()
	band_line.color = ACCENT
	band_line.position = Vector2(12, portrait.size.y - 30)
	band_line.size = Vector2(portrait.size.x - 24, 1)
	portrait.add_child(band_line)
	_name_label = _label("", 12, TEXT)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name_label.position = Vector2(0, portrait.size.y - 29)
	_name_label.size = Vector2(portrait.size.x, 28)
	portrait.add_child(_name_label)

	# Bên phải: lưới chức năng.
	var grid := GridContainer.new()
	grid.name = "Items"
	grid.columns = COLUMNS
	grid.position = Vector2(222, 60)
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	add_child(grid)
	var normal := _box(Color(PANEL_BG, 0.0), Color(0, 0, 0, 0), 8)
	var hover := _box(Color(ACCENT, 0.14), LINE, 8)
	for i in ITEMS.size():
		var button := Button.new()
		button.name = "Item%d" % i
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(ITEM_SIZE, ITEM_SIZE)
		button.add_theme_stylebox_override("normal", normal)
		button.add_theme_stylebox_override("hover", hover)
		button.add_theme_stylebox_override("pressed", hover)
		var icon: Control = UI_ICON.new()
		icon.set("kind", ITEMS[i][2])
		icon.position = Vector2((ITEM_SIZE - 36.0) / 2.0, 12)
		icon.size = Vector2(36, 36)
		button.add_child(icon)
		var text := _label(ITEMS[i][0], 10, TEXT)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.position = Vector2(0, 56)
		text.size = Vector2(ITEM_SIZE, 16)
		button.add_child(text)
		button.pressed.connect(choose.bind(i))
		grid.add_child(button)

func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.05, 0.8))
	label.add_theme_constant_override("outline_size", 2)
	return label

func _box(bg: Color, border: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1 if border.a > 0.0 else 0)
	# Kiểu pixel: góc vuông, chỉ hình tròn (bán kính lớn) giữ tròn; không khử răng cưa.
	style.set_corner_radius_all(radius if radius >= 12 else 0)
	style.anti_aliasing = false
	return style
