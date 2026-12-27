extends CanvasLayer

# Bảng Cài đặt và phím Esc (docs/GIAO_DIEN.md). (2026-12-27) Esc mở bảng Hệ thống (system_menu.gd); Cài đặt có nút
# Về màn hình chính và Thoát game. Khung Tạm dừng cũ chỉ hiện khi cảnh không có bảng Hệ thống. Bảng Cài đặt dựng bằng code: toàn màn hình, âm lượng tổng, phím tắt.
# Cài đặt lưu ở user://settings.cfg, tách khỏi file save game.

const SETTINGS_PATH := "user://settings.cfg"
const FRAME_TEXTURE := preload("res://assets/ui/frame_panel.png")
const TITLE_COLOR := Color(0.9, 0.765, 0.6, 1)
const TEXT_COLOR := Color(0.88, 0.84, 0.78, 1)
const MUTED_COLOR := Color(0.7, 0.66, 0.6, 1)
# Phím cố định, xếp 2 cột trong bảng Cài đặt.
const CONTROLS: Array[String] = [
	"Chuột trái: Đánh", "Chuột phải: Chạy / lướt", "Space: Nhảy", "1 / 2 / 3: Đổi người",
	"F: Tương tác", "G: Xây dựng", "C: Nhân vật", "P: Tổ đội",
	"T: Triệu hồi", "M: Bản đồ", "F5 / F9: Lưu / Tải", "F11: Toàn màn hình",
	"Q: Chiêu riêng", "H: Thư viện chiến thuật", "Esc: Hệ thống",
]
# (2026-12-20, giả định của Claude, docs/GIAO_DIEN.md) Phím đổi được: bấm nút rồi nhấn phím mới (Esc hủy).
# Trùng phím khác trong nhóm thì hai phím đổi chỗ; phím dành riêng (RESERVED_KEYS) bị từ chối. Phím mũi tên
# luôn đi được. Lưu ở mục [keys] của user://settings.cfg.
const REBINDABLE: Array = [
	[&"move_up", "Đi lên"], [&"move_down", "Đi xuống"], [&"move_left", "Sang trái"], [&"move_right", "Sang phải"],
	[&"skill_e", "Kỹ năng 1"], [&"skill_r", "Kỹ năng 2"], [&"toggle_inventory", "Túi đồ"], [&"toggle_journal", "Nhiệm vụ"],
]
const DEFAULT_KEYS: Dictionary = {
	&"move_up": KEY_W, &"move_down": KEY_S, &"move_left": KEY_A, &"move_right": KEY_D,
	&"skill_e": KEY_E, &"skill_r": KEY_R, &"toggle_inventory": KEY_B, &"toggle_journal": KEY_J,
}
const ARROW_KEYS: Dictionary = {&"move_up": KEY_UP, &"move_down": KEY_DOWN, &"move_left": KEY_LEFT, &"move_right": KEY_RIGHT}
const RESERVED_KEYS: Array = [
	KEY_ESCAPE, KEY_F, KEY_G, KEY_Q, KEY_C, KEY_P, KEY_H, KEY_T, KEY_M, KEY_1, KEY_2, KEY_3, KEY_SPACE,
	KEY_F3, KEY_F5, KEY_F9, KEY_F11, KEY_ENTER, KEY_KP_ENTER, KEY_TAB, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT,
	KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META, KEY_CAPSLOCK,
]

@onready var color_rect: ColorRect = $ColorRect
@onready var panel_container: PanelContainer = $PanelContainer
@onready var resume_btn: Button = $PanelContainer/Margin/VBox/ResumeBtn
@onready var save_btn: Button = $PanelContainer/Margin/VBox/SaveBtn
@onready var load_btn: Button = $PanelContainer/Margin/VBox/LoadBtn
@onready var settings_btn: Button = $PanelContainer/Margin/VBox/SettingsBtn
@onready var title_btn: Button = $PanelContainer/Margin/VBox/TitleBtn
@onready var status_label: Label = $PanelContainer/Margin/VBox/StatusLabel

var settings_panel: PanelContainer
const CUTIN := preload("res://scripts/skill_cutin.gd")
var fullscreen_check: CheckButton
var cutin_check: CheckButton
var volume_slider: HSlider
var _volume_label: Label
var quit_btn: Button
var _confirm_btn: Button = null # nút đang chờ bấm lần hai (Về màn hình chính, Thoát game)
var master_volume: float = 1.0 # 0..1
# (2026-12-26) Âm lượng riêng của nhạc và hiệu ứng: tên bus → 0..1, thanh kéo, chữ phần trăm.
var bus_volume: Dictionary = {&"Music": 1.0, &"SFX": 1.0}
var _bus_sliders: Dictionary = {}
var _bus_labels: Dictionary = {}
var waiting_action: StringName = &"" # đang chờ nhấn phím mới cho hành động này
var _key_buttons: Dictionary = {} # hành động -> Button
var _key_status: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	add_to_group("pause_menu")
	resume_btn.pressed.connect(resume_game)
	save_btn.pressed.connect(_on_save_pressed)
	load_btn.pressed.connect(_on_load_pressed)
	settings_btn.pressed.connect(open_settings)
	title_btn.pressed.connect(_on_title_pressed)
	_build_settings()
	load_settings()

# F11 hoặc Alt+Enter bật/tắt toàn màn hình ở mọi lúc (cả khi đang đặt tên hay xem màn chữ).
# Alt+Enter cho laptop có F11 là phím đa phương tiện (phải giữ Fn).
func _input(event: InputEvent) -> void:
	if waiting_action != &"" and event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).physical_keycode
		if key == KEY_ESCAPE:
			_set_key_status("Đã hủy đổi phím.")
		else:
			var error := rebind_key(waiting_action, key)
			_set_key_status(error if not error.is_empty() else "Đã đổi phím.")
		waiting_action = &""
		_refresh_key_buttons()
		get_viewport().set_input_as_handled()
		return
	if is_fullscreen_key(event):
		toggle_fullscreen()
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_game") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE):
		var root := get_tree().current_scene
		if root:
			# Nếu QuestJournal hoặc DebugPanel đang mở thì nhường cho chúng đóng trước
			for panel_name in ["QuestJournal", "DebugPanel", "InventoryUI"]:
				var panel := root.get_node_or_null(panel_name)
				if panel and panel.visible:
					return
			# (2026-12-21) Bảng tự đăng ký nhóm esc_panels (có is_panel_open) đang mở thì nhường Esc cho nó đóng,
			# vì Godot đưa phím chưa xử lý tới PauseMenu trước các node đứng trước nó trong cây.
			for panel in get_tree().get_nodes_in_group("esc_panels"):
				if panel.has_method("is_panel_open") and bool(panel.call("is_panel_open")):
					return
		if visible and is_settings_open():
			leave_settings()
		elif visible:
			resume_game()
		elif not _open_system_menu():
			pause_game()
		get_viewport().set_input_as_handled()

static func is_fullscreen_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if not key or not key.pressed or key.echo:
		return false
	return key.physical_keycode == KEY_F11 or (key.alt_pressed and key.physical_keycode in [KEY_ENTER, KEY_KP_ENTER])

func is_fullscreen() -> bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]

func toggle_fullscreen() -> void:
	set_fullscreen(not is_fullscreen())

func set_fullscreen(enabled: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if enabled else DisplayServer.WINDOW_MODE_WINDOWED)
	if fullscreen_check:
		fullscreen_check.set_pressed_no_signal(enabled)
	save_settings(enabled)

# Âm lượng tổng (bus Master), 0..1. Game chưa có âm thanh, thanh trượt làm sẵn.
func set_bus_volume(bus_name: StringName, value: float) -> void:
	bus_volume[bus_name] = clampf(value, 0.0, 1.0)
	var bus := AudioServer.get_bus_index(bus_name)
	if bus >= 0:
		AudioServer.set_bus_volume_db(bus, linear_to_db(bus_volume[bus_name]))
		AudioServer.set_bus_mute(bus, bus_volume[bus_name] <= 0.0)
	if _bus_sliders.has(bus_name):
		_bus_sliders[bus_name].set_value_no_signal(bus_volume[bus_name] * 100.0)
		_bus_labels[bus_name].text = "%d%%" % roundi(bus_volume[bus_name] * 100.0)

func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(bus, linear_to_db(master_volume))
	AudioServer.set_bus_mute(bus, master_volume <= 0.0)
	if volume_slider:
		volume_slider.set_value_no_signal(master_volume * 100.0)
	if _volume_label:
		_volume_label.text = "%d%%" % roundi(master_volume * 100.0)

func save_settings(fullscreen: bool = is_fullscreen()) -> void:
	var config := ConfigFile.new()
	config.set_value("display", "fullscreen", fullscreen)
	config.set_value("display", "skill_cutin", CUTIN.enabled)
	config.set_value("audio", "master_volume", master_volume)
	config.set_value("audio", "music_volume", bus_volume[&"Music"])
	config.set_value("audio", "sfx_volume", bus_volume[&"SFX"])
	for entry in REBINDABLE:
		config.set_value("keys", str(entry[0]), int(bound_key(entry[0], DEFAULT_KEYS[entry[0]])))
	config.save(SETTINGS_PATH)

# Chưa có file thì giữ mặc định (cửa sổ, âm lượng 100%). Bản chạy thử headless không đổi cửa sổ.
func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		set_master_volume(1.0)
		return
	CUTIN.enabled = bool(config.get_value("display", "skill_cutin", true))
	if cutin_check:
		cutin_check.set_pressed_no_signal(CUTIN.enabled)
	set_master_volume(float(config.get_value("audio", "master_volume", 1.0)))
	set_bus_volume(&"Music", float(config.get_value("audio", "music_volume", 1.0)))
	set_bus_volume(&"SFX", float(config.get_value("audio", "sfx_volume", 1.0)))
	for entry in REBINDABLE:
		var saved_key := int(config.get_value("keys", str(entry[0]), DEFAULT_KEYS[entry[0]]))
		if saved_key > 0 and not saved_key in RESERVED_KEYS:
			_set_action_key(entry[0], saved_key)
	_refresh_key_buttons()
	var fullscreen := bool(config.get_value("display", "fullscreen", false))
	if fullscreen_check:
		fullscreen_check.set_pressed_no_signal(fullscreen)
	if DisplayServer.get_name() != "headless" and fullscreen != is_fullscreen():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)

func pause_game() -> void:
	visible = true
	get_tree().paused = true
	close_settings()
	_update_slot_status()

func resume_game() -> void:
	visible = false
	close_settings()
	var root := get_tree().current_scene
	if root:
		for panel_name in ["InventoryUI", "QuestJournal", "DebugPanel"]:
			var panel := root.get_node_or_null(panel_name)
			if panel and panel.visible:
				return
	get_tree().paused = false

func is_settings_open() -> bool:
	return settings_panel != null and settings_panel.visible

# Rời Cài đặt thì về bảng Hệ thống.
func leave_settings() -> void:
	resume_game()
	if not _open_system_menu():
		pause_game()

func _open_system_menu() -> bool:
	var hud := get_tree().current_scene.get_node_or_null("UI") if get_tree().current_scene else null
	var menu: Node = hud.get("system_menu") if hud else null
	if not menu:
		return false
	menu.call("set_open", true)
	return true

func open_settings() -> void:
	_reset_confirm()
	panel_container.visible = false
	settings_panel.visible = true
	fullscreen_check.set_pressed_no_signal(is_fullscreen())
	set_master_volume(master_volume)

func close_settings() -> void:
	waiting_action = &""
	if settings_panel:
		settings_panel.visible = false
	panel_container.visible = true

func _on_save_pressed() -> void:
	var save_mgr = get_node_or_null("/root/SaveManager")
	if save_mgr and save_mgr.has_method("save_game"):
		save_mgr.save_game(1)
		_update_slot_status()

func _on_load_pressed() -> void:
	var save_mgr = get_node_or_null("/root/SaveManager")
	if save_mgr and save_mgr.has_method("load_game"):
		if save_mgr.load_game(1):
			resume_game()

# Về màn hình chính: nạp lại cảnh chính, màn bắt đầu tự mở. Bấm hai lần vì phần chưa lưu sẽ mất.
func _on_title_pressed() -> void:
	if not _confirmed(title_btn):
		return
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_quit_pressed() -> void:
	if _confirmed(quit_btn):
		get_tree().quit()

# Lần bấm đầu chỉ hỏi lại, bấm nút khác thì hỏi lại từ đầu.
func _confirmed(button: Button) -> bool:
	var again := _confirm_btn == button
	_reset_confirm()
	if not again:
		_confirm_btn = button
		button.text = "Bấm lần nữa: chưa lưu sẽ mất"
	return again

func _reset_confirm() -> void:
	_confirm_btn = null
	title_btn.text = "Về màn hình chính"
	quit_btn.text = "Thoát game"

func _update_slot_status() -> void:
	if not status_label:
		return
	var save_mgr = get_node_or_null("/root/SaveManager")
	if save_mgr and save_mgr.has_method("has_save_file"):
		if save_mgr.has_save_file(1):
			status_label.text = "Slot 1: Có dữ liệu lưu sẵn"
			status_label.modulate = Color(0.4, 0.9, 0.6)
		else:
			status_label.text = "Slot 1: Trống (Chưa có file lưu)"
			status_label.modulate = Color(0.7, 0.7, 0.7)

# --- Bảng Cài đặt ---

func _build_settings() -> void:
	settings_panel = PanelContainer.new()
	settings_panel.name = "SettingsPanel"
	settings_panel.visible = false
	settings_panel.set_anchors_preset(Control.PRESET_CENTER)
	# (2026-12-26) Hai cột: trái màn hình, âm lượng, phím cố định; phải đổi phím.
	settings_panel.offset_left = -250
	settings_panel.offset_right = 250
	settings_panel.offset_top = -155
	settings_panel.offset_bottom = 155
	settings_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	settings_panel.add_theme_stylebox_override("panel", panel_container.get_theme_stylebox("panel"))
	add_child(settings_panel)
	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_right"]:
		margin.add_theme_constant_override(side, 14)
	for side in ["margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 10)
	settings_panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	margin.add_child(box)

	var title := _label("CÀI ĐẶT", 14, TITLE_COLOR)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var sides := HBoxContainer.new()
	sides.add_theme_constant_override("separation", 16)
	box.add_child(sides)
	box = VBoxContainer.new()
	box.custom_minimum_size = Vector2(225, 0)
	box.add_theme_constant_override("separation", 5)
	sides.add_child(box)
	var keys_box := VBoxContainer.new()
	keys_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	keys_box.add_theme_constant_override("separation", 5)
	sides.add_child(keys_box)

	var screen_row := HBoxContainer.new()
	box.add_child(screen_row)
	var screen_label := _label("Toàn màn hình (F11)", 10, TEXT_COLOR)
	screen_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	screen_row.add_child(screen_label)
	fullscreen_check = CheckButton.new()
	fullscreen_check.name = "FullscreenCheck"
	fullscreen_check.focus_mode = Control.FOCUS_NONE
	fullscreen_check.toggled.connect(set_fullscreen)
	screen_row.add_child(fullscreen_check)

	var cutin_row := HBoxContainer.new()
	box.add_child(cutin_row)
	var cutin_label := _label("Cảnh tung chiêu (R)", 10, TEXT_COLOR)
	cutin_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cutin_row.add_child(cutin_label)
	cutin_check = CheckButton.new()
	cutin_check.name = "CutinCheck"
	cutin_check.focus_mode = Control.FOCUS_NONE
	cutin_check.button_pressed = CUTIN.enabled
	cutin_check.toggled.connect(func(on: bool) -> void:
		CUTIN.enabled = on
		save_settings())
	cutin_row.add_child(cutin_check)

	var volume_row := HBoxContainer.new()
	volume_row.add_theme_constant_override("separation", 6)
	box.add_child(volume_row)
	volume_row.add_child(_label("Âm lượng", 10, TEXT_COLOR))
	volume_slider = HSlider.new()
	volume_slider.name = "VolumeSlider"
	volume_slider.min_value = 0
	volume_slider.max_value = 100
	volume_slider.step = 5
	volume_slider.focus_mode = Control.FOCUS_NONE
	volume_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	volume_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	volume_slider.value_changed.connect(func(value: float) -> void:
		set_master_volume(value / 100.0)
		save_settings())
	volume_row.add_child(volume_slider)
	_volume_label = _label("100%", 9, MUTED_COLOR)
	_volume_label.custom_minimum_size = Vector2(30, 0)
	volume_row.add_child(_volume_label)
	for entry in [[&"Music", "Nhạc"], [&"SFX", "Hiệu ứng"]]:
		var bus_name: StringName = entry[0]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		box.add_child(row)
		var caption := _label("  " + entry[1], 9, MUTED_COLOR)
		caption.custom_minimum_size = Vector2(48, 0)
		row.add_child(caption)
		var slider := HSlider.new()
		slider.name = str(bus_name) + "Slider"
		slider.max_value = 100
		slider.step = 5
		slider.focus_mode = Control.FOCUS_NONE
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.value_changed.connect(func(value: float) -> void:
			set_bus_volume(bus_name, value / 100.0)
			save_settings())
		row.add_child(slider)
		var percent := _label("100%", 9, MUTED_COLOR)
		percent.custom_minimum_size = Vector2(30, 0)
		row.add_child(percent)
		_bus_sliders[bus_name] = slider
		_bus_labels[bus_name] = percent
		set_bus_volume(bus_name, bus_volume[bus_name])

	var line := HSeparator.new()
	box.add_child(line)
	keys_box.add_child(_label("Đổi phím (bấm rồi nhấn phím mới)", 11, TITLE_COLOR))
	var bindings := GridContainer.new()
	bindings.name = "KeyBindings"
	bindings.columns = 2
	bindings.add_theme_constant_override("h_separation", 4)
	bindings.add_theme_constant_override("v_separation", 2)
	keys_box.add_child(bindings)
	for entry in REBINDABLE:
		var key_button := Button.new()
		key_button.name = "Key_" + str(entry[0])
		key_button.focus_mode = Control.FOCUS_NONE
		key_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		key_button.custom_minimum_size = Vector2(0, 16)
		key_button.add_theme_font_size_override("font_size", 8)
		key_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		for state in ["normal", "hover", "pressed"]:
			key_button.add_theme_stylebox_override(state, resume_btn.get_theme_stylebox("hover" if state != "normal" else "normal"))
		key_button.pressed.connect(start_rebind.bind(entry[0]))
		bindings.add_child(key_button)
		_key_buttons[entry[0]] = key_button
	_key_status = _label("Phím mũi tên luôn dùng để đi được.", 8, MUTED_COLOR)
	_key_status.name = "KeyStatus"
	keys_box.add_child(_key_status)
	_refresh_key_buttons()
	keys_box.add_child(_label("Thoát", 11, TITLE_COLOR))
	title_btn.reparent(keys_box, false)
	quit_btn = title_btn.duplicate(0) as Button
	quit_btn.name = "QuitBtn"
	quit_btn.text = "Thoát game"
	quit_btn.pressed.connect(_on_quit_pressed)
	keys_box.add_child(quit_btn)
	var controls_title := _label("Phím cố định", 11, TITLE_COLOR)
	box.add_child(controls_title)
	var controls := GridContainer.new()
	controls.name = "Controls"
	controls.columns = 2
	controls.add_theme_constant_override("h_separation", 12)
	controls.add_theme_constant_override("v_separation", 0)
	box.add_child(controls)
	for entry in CONTROLS:
		controls.add_child(_label(entry, 8, TEXT_COLOR))

	var back := Button.new()
	back.name = "BackButton"
	back.text = "Quay lại"
	back.focus_mode = Control.FOCUS_NONE
	back.custom_minimum_size = Vector2(0, 22)
	back.add_theme_font_size_override("font_size", 10)
	for state in ["normal", "hover", "pressed"]:
		back.add_theme_stylebox_override(state, resume_btn.get_theme_stylebox("hover" if state != "normal" else "normal"))
	back.pressed.connect(leave_settings)
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var reset := Button.new()
	reset.name = "ResetKeysButton"
	reset.text = "Phím mặc định"
	reset.focus_mode = Control.FOCUS_NONE
	reset.custom_minimum_size = Vector2(0, 22)
	reset.add_theme_font_size_override("font_size", 10)
	for state in ["normal", "hover", "pressed"]:
		reset.add_theme_stylebox_override(state, resume_btn.get_theme_stylebox("hover" if state != "normal" else "normal"))
	reset.pressed.connect(reset_keys)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 6)
	bottom.add_child(reset)
	bottom.add_child(back)
	box.add_child(bottom)

# Phím đang gán cho hành động (sự kiện phím đầu tiên không phải mũi tên); chưa có thì trả fallback.
static func bound_key(action: StringName, fallback: Key = KEY_NONE) -> Key:
	if not InputMap.has_action(action):
		return fallback
	for event in InputMap.action_get_events(action):
		var key := event as InputEventKey
		if key and key.physical_keycode != ARROW_KEYS.get(action, KEY_NONE):
			return key.physical_keycode
	return fallback

# Gán phím mới. Trùng phím khác trong nhóm thì đổi chỗ. Trả chuỗi lỗi, rỗng nếu đổi được.
func rebind_key(action: StringName, key: Key) -> String:
	if not DEFAULT_KEYS.has(action):
		return "Phím này không đổi được."
	if key in RESERVED_KEYS:
		return "Phím %s đang dùng cho việc khác." % OS.get_keycode_string(key)
	var old_key := bound_key(action, DEFAULT_KEYS[action])
	for entry in REBINDABLE:
		if entry[0] != action and bound_key(entry[0]) == key:
			_set_action_key(entry[0], old_key)
	_set_action_key(action, key)
	save_settings()
	_refresh_key_buttons()
	return ""

func reset_keys() -> void:
	for entry in REBINDABLE:
		_set_action_key(entry[0], DEFAULT_KEYS[entry[0]])
	save_settings()
	_refresh_key_buttons()
	_set_key_status("Đã đặt lại phím mặc định.")

# Thay hết sự kiện phím của hành động bằng một phím (giữ thêm mũi tên cho phím đi).
func _set_action_key(action: StringName, key: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			InputMap.action_erase_event(action, event)
	for code in [key, ARROW_KEYS.get(action, KEY_NONE)]:
		if code != KEY_NONE:
			var event := InputEventKey.new()
			event.physical_keycode = code
			InputMap.action_add_event(action, event)

func start_rebind(action: StringName) -> void:
	waiting_action = action
	_refresh_key_buttons()
	_set_key_status("Nhấn phím mới (Esc để hủy).")

func _refresh_key_buttons() -> void:
	for entry in REBINDABLE:
		var button: Button = _key_buttons.get(entry[0])
		if button:
			var key_text := "..." if waiting_action == entry[0] else OS.get_keycode_string(bound_key(entry[0], DEFAULT_KEYS[entry[0]]))
			button.text = "%s: %s" % [entry[1], key_text]

func _set_key_status(text: String) -> void:
	if _key_status:
		_key_status.text = text

func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
