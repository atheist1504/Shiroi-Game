extends CanvasLayer

# Màn bắt đầu khi mở game: Chơi mới / Tiếp tục / Thoát.
# - Chơi mới: hỏi tên, chiếu mở đầu, rồi vào chặng tập trước màn đêm.
# - Tiếp tục: tải bản lưu (Slot mặc định); chưa có bản lưu thì nút bị mờ.
# Trong lúc hiện màn này thế giới tạm dừng. Kiểm thử headless không tự mở.

signal closed(choice: StringName)

const SYSTEM_COLOR := Color(0.45, 0.95, 0.85)

var _new_button: Button
var _continue_button: Button
var _quit_button: Button
var _status_label: Label
var _was_paused: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 115
	visible = false
	_build_ui()
	if DisplayServer.get_name() != "headless":
		open.call_deferred()

func open() -> void:
	_was_paused = get_tree().paused
	visible = true
	get_tree().paused = true
	_status_label.text = ""
	_continue_button.disabled = not get_node("/root/SaveManager").has_save_file()
	var focus := _new_button if _continue_button.disabled else _continue_button
	focus.grab_focus.call_deferred()

func is_open() -> bool:
	return visible

func start_new_game() -> void:
	if not visible:
		return
	_close(&"new")
	var main := get_parent()
	var narrative := main.get_node_or_null("NarrativeUI")
	if narrative:
		narrative.play_opening_if_needed()
	var night := main.get_node_or_null("FirstNight")
	if night:
		night.start_if_needed()

func continue_game() -> bool:
	if not visible:
		return false
	var save_manager := get_node("/root/SaveManager")
	if not save_manager.has_save_file():
		_status_label.text = "Chưa có bản lưu."
		return false
	# Tải khi thế giới vẫn đang dừng; tải xong mới đóng màn.
	save_manager.load_completed.connect(_on_load_completed, CONNECT_ONE_SHOT)
	if not save_manager.load_game():
		if save_manager.load_completed.is_connected(_on_load_completed):
			save_manager.load_completed.disconnect(_on_load_completed)
		if _status_label.text.is_empty():
			_status_label.text = "Không tải được bản lưu."
		return false
	return not visible

func _on_load_completed(_slot_id: int, success: bool, message: String) -> void:
	if not success:
		_status_label.text = message
		return
	_close(&"continue")
	var night := get_parent().get_node_or_null("FirstNight")
	if night:
		night.start_if_needed()

func _close(choice: StringName) -> void:
	visible = false
	get_tree().paused = _was_paused
	closed.emit(choice)

func _unhandled_input(event: InputEvent) -> void:
	# Chặn phím tắt của game (F5, F9, B, J...) khi đang ở màn bắt đầu.
	if visible and event is InputEventKey:
		get_viewport().set_input_as_handled()

# (2026-12-21) Nền màn bắt đầu vẽ bằng code: trời đêm chuyển màu, sao lấp lánh, trăng, ba lớp rừng in bóng
# trôi chậm, đom đóm bay. Nhân vật chính đứng bên phải (hình có sẵn của bảng Nhân vật).
const CHARACTER_ART: Texture2D = preload("res://assets/player/shiroi_character.png")

class TitleBackdrop extends Control:
	var _t: float = 0.0
	var _stars: Array[Vector3] = [] # x, y (0..1), pha nhấp nháy
	var _flies: Array[Vector3] = []

	func _ready() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i in 90:
			_stars.append(Vector3(rng.randf(), rng.randf() * 0.6, rng.randf() * TAU))
		for i in 18:
			_flies.append(Vector3(rng.randf(), 0.6 + rng.randf() * 0.35, rng.randf() * TAU))

	func _process(delta: float) -> void:
		if is_visible_in_tree():
			_t += delta
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		# Trời: dải màu từ xanh đen (trên) tới tím than (gần chân trời).
		var bands := 24
		for i in bands:
			var k := float(i) / bands
			var c := Color(0.02, 0.03, 0.08).lerp(Color(0.16, 0.12, 0.26), k)
			draw_rect(Rect2(0, h * k * 0.8, w, h * 0.8 / bands + 1), c)
		draw_rect(Rect2(0, h * 0.8, w, h * 0.2), Color(0.16, 0.12, 0.26))
		for star in _stars:
			var a := 0.35 + 0.65 * (0.5 + 0.5 * sin(_t * 1.5 + star.z))
			draw_rect(Rect2(star.x * w, star.y * h, 1.5, 1.5), Color(0.9, 0.92, 1.0, a))
		# Trăng có quầng.
		var moon := Vector2(w * 0.6, h * 0.15)
		for k in 12:
			draw_circle(moon, 20.0 + k * 3.0, Color(0.75, 0.82, 1.0, 0.018))
		draw_circle(moon, 18.0, Color(0.92, 0.94, 1.0))
		draw_circle(moon + Vector2(5, -3), 4.0, Color(0.8, 0.84, 0.94))
		draw_circle(moon + Vector2(-6, 5), 2.5, Color(0.82, 0.86, 0.95))
		# Ba lớp rừng: lớp xa nhạt, trôi chậm; lớp gần đậm, trôi nhanh hơn.
		_forest(h * 0.62, 26.0, Color(0.17, 0.14, 0.27), 4.0, 0.0)
		_forest(h * 0.72, 32.0, Color(0.07, 0.07, 0.13), 8.0, 2.0)
		_forest(h * 0.84, 40.0, Color(0.03, 0.04, 0.07), 14.0, 5.0)
		for fly in _flies:
			var p := Vector2(fmod(fly.x * w + _t * 6.0 + sin(_t * 0.7 + fly.z) * 12.0, w), fly.y * h + sin(_t * 1.3 + fly.z) * 6.0)
			var a := 0.4 + 0.6 * (0.5 + 0.5 * sin(_t * 2.6 + fly.z))
			draw_circle(p, 3.0, Color(0.85, 1.0, 0.5, 0.12 * a))
			draw_rect(Rect2(p - Vector2(0.75, 0.75), Vector2(1.5, 1.5)), Color(0.9, 1.0, 0.6, a))

	# Một hàng cây thông in bóng; speed là điểm/giây trôi ngang, seed đổi chiều cao từng cây.
	func _forest(base_y: float, tree_h: float, color: Color, speed: float, seed: float) -> void:
		var w := size.x
		var step := tree_h * 0.55
		var offset := fmod(_t * speed, step)
		var x := -step - offset
		var i := 0
		while x < w + step:
			var th := tree_h * (0.75 + 0.35 * (0.5 + 0.5 * sin(i * 2.3 + seed)))
			draw_colored_polygon(PackedVector2Array([Vector2(x, base_y), Vector2(x + step * 0.5, base_y - th), Vector2(x + step, base_y)]), color)
			x += step
			i += 1
		draw_rect(Rect2(0, base_y - 1, w, size.y - base_y + 1), color)

func _build_ui() -> void:
	var backdrop := TitleBackdrop.new()
	backdrop.name = "Backdrop"
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var art := TextureRect.new()
	art.texture = CHARACTER_ART
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	art.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	art.offset_left = -230
	art.offset_right = -10
	art.offset_top = 85
	art.offset_bottom = 49
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(art)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(220, 0)
	box.position = Vector2(-200, -90)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	var title := Label.new()
	title.text = "SHIROI"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", SYSTEM_COLOR)
	title.add_theme_color_override("font_outline_color", Color(0.05, 0.2, 0.25))
	title.add_theme_constant_override("outline_size", 6)
	title.add_theme_color_override("font_shadow_color", Color(0.45, 0.95, 0.85, 0.35))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 0)
	title.add_theme_constant_override("shadow_outline_size", 14)
	box.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "The Lost Heir"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 12)
	subtitle.add_theme_color_override("font_color", Color(0.8, 0.82, 0.9))
	box.add_child(subtitle)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 10)
	box.add_child(spacer)
	_new_button = _make_button("Chơi mới", start_new_game)
	box.add_child(_new_button)
	_continue_button = _make_button("Tiếp tục", continue_game)
	box.add_child(_continue_button)
	_quit_button = _make_button("Thoát", func() -> void: get_tree().quit())
	box.add_child(_quit_button)
	_status_label = Label.new()
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 10)
	_status_label.add_theme_color_override("font_color", Color(1.0, 0.6, 0.55))
	box.add_child(_status_label)
	var version_label := Label.new()
	version_label.name = "VersionLabel"
	version_label.text = "Bản " + get_node("/root/SaveManager").game_version()
	version_label.add_theme_font_size_override("font_size", 8)
	version_label.add_theme_color_override("font_color", Color(0.8, 0.82, 0.9, 0.8))
	version_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 8)
	version_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	version_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.get_parent().add_child(version_label)

func _make_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(220, 28)
	button.add_theme_font_size_override("font_size", 13)
	button.pressed.connect(func() -> void: action.call())
	return button
