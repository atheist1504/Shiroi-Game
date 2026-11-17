extends CanvasLayer

@onready var health_bar: ProgressBar = $StatusContainer/HealthContainer/HealthBar
@onready var health_label: Label = $StatusContainer/HealthContainer/HealthLabel

@onready var stamina_bar: ProgressBar = $StatusContainer/StaminaContainer/StaminaBar
@onready var stamina_label: Label = $StatusContainer/StaminaContainer/StaminaLabel

@onready var energy_bar: ProgressBar = $StatusContainer/EnergyContainer/EnergyBar
@onready var energy_label: Label = $StatusContainer/EnergyContainer/EnergyLabel

@onready var slot_e_cd: Label = $SkillContainer/SlotE/CooldownLabel
@onready var slot_e_overlay: ColorRect = $SkillContainer/SlotE/CooldownOverlay

@onready var slot_r_cd: Label = $SkillContainer/SlotR/CooldownLabel
@onready var slot_r_overlay: ColorRect = $SkillContainer/SlotR/CooldownOverlay
@onready var slot_r_cost: Label = $SkillContainer/SlotR/VBox/CostLabel
@onready var slot_r_panel: PanelContainer = $SkillContainer/SlotR

@onready var slot_e_key: Label = $SkillContainer/SlotE/VBox/KeyLabel
@onready var slot_e_desc: Label = $SkillContainer/SlotE/VBox/DescLabel
@onready var slot_r_key: Label = $SkillContainer/SlotR/VBox/KeyLabel

@onready var feedback_label: Label = $SkillFeedbackLabel

@onready var game_over_panel: PanelContainer = $GameOverPanel
@onready var retry_button: Button = $GameOverPanel/VBoxContainer/RetryButton

const RESPAWN_POSITION: Vector2 = Vector2(640, 360)

var feedback_tween: Tween = null
var current_energy_cache: float = 0.0

# Khung trạng thái góc trên trái: tên, cấp người đang ra sân, thanh máu/thể lực/năng lượng có số bên trong.
const PANEL_BG := Color(0.05, 0.06, 0.09, 0.74)
const HP_COLOR := Color(0.86, 0.27, 0.33)
const STAMINA_COLOR := Color(0.33, 0.78, 0.55)
const ENERGY_COLOR := Color(0.25, 0.7, 0.85)
const ENERGY_FULL_COLOR := Color(0.45, 0.98, 0.95)
const LEVEL_COLOR := Color(1.0, 0.85, 0.35)

var _name_label: Label
var _level_label: Label
var _element_dot: ColorRect
var _energy_fill: StyleBoxFlat

# Hàng nút tròn có icon bên trái bản đồ nhỏ: bấm chuột thay cho phím tắt. Mỗi nút giả lập đúng phím đó.
# Tên và phím hiện khi rê chuột; danh sách phím có ở menu Esc.
const UI_ICON := preload("res://scripts/ui_icon.gd")
const QUICK_BUTTONS := [
	["Túi đồ", "B", KEY_B, &"bag"], ["Nhiệm vụ", "J", KEY_J, &"quest"], ["Xây dựng", "G", KEY_G, &"build"],
	["Triệu hồi", "H", KEY_H, &"summon"], ["Tổ đội", "P", KEY_P, &"party"], ["Bản đồ", "M", KEY_M, &"map"],
]
const QUICK_BUTTON_SIZE := Vector2(24, 24)
const QUICK_BUTTON_GAP := 4
const QUICK_BUTTON_RIGHT := 526.0 # sát mép trái bản đồ nhỏ (minimap.gd DISPLAY_POSITION.x 533, viền 3)

var quick_buttons: HBoxContainer

func _ready() -> void:
	_restyle_status()
	_build_quick_buttons()
	if game_over_panel:
		game_over_panel.visible = false

	if feedback_label:
		feedback_label.modulate.a = 0.0

	if retry_button:
		retry_button.pressed.connect(_on_retry_button_pressed)

	var player: Node = get_parent().get_node_or_null("Player")
	if not player:
		player = get_tree().get_first_node_in_group("player")

	if player:
		if player.has_signal("health_changed"):
			player.health_changed.connect(_on_player_health_changed)
			_on_player_health_changed(player.current_health, player.max_health)
		if player.has_signal("stamina_changed"):
			player.stamina_changed.connect(_on_player_stamina_changed)
			_on_player_stamina_changed(player.stamina, player.max_stamina)
		if player.has_signal("player_died"):
			player.player_died.connect(_on_player_died)

		# Kết nối SkillComponent
		var skill_comp: Node = player.get_node_or_null("SkillComponent")
		if skill_comp:
			if skill_comp.has_signal("energy_changed"):
				skill_comp.energy_changed.connect(_on_energy_changed)
				_on_energy_changed(skill_comp.current_energy, skill_comp.max_energy)
			if skill_comp.has_signal("cooldown_changed"):
				skill_comp.cooldown_changed.connect(_on_cooldown_changed)
			if skill_comp.has_signal("skill_feedback"):
				skill_comp.skill_feedback.connect(_show_skill_feedback)
			if skill_comp.has_signal("kit_changed"):
				skill_comp.kit_changed.connect(_on_kit_changed)
				_on_kit_changed(skill_comp.e_skill_name, skill_comp.r_skill_name, skill_comp.e_damage)

func _process(_delta: float) -> void:
	# Cập nhật hiển thị đếm ngược thời gian hồi chiêu
	var player: Node = get_parent().get_node_or_null("Player")
	if not player:
		player = get_tree().get_first_node_in_group("player")
	if not player:
		return

	# F9 sau khi chết cũng phải đóng bảng thua.
	if game_over_panel and game_over_panel.visible and not bool(player.get("is_dead")):
		game_over_panel.visible = false

	var skill_comp: Node = player.get_node_or_null("SkillComponent")
	if not skill_comp:
		return

	# Cập nhật E
	var e_cd_var = skill_comp.get("e_cooldown_timer")
	var e_cd: float = float(e_cd_var) if e_cd_var != null else 0.0
	if e_cd > 0.0:
		if slot_e_cd:
			slot_e_cd.text = "%.1fs" % e_cd
			slot_e_cd.visible = true
		if slot_e_overlay:
			slot_e_overlay.visible = true
	else:
		if slot_e_cd:
			slot_e_cd.visible = false
		if slot_e_overlay:
			slot_e_overlay.visible = false

	# Cập nhật R
	var r_cd_var = skill_comp.get("r_cooldown_timer")
	var r_cd: float = float(r_cd_var) if r_cd_var != null else 0.0
	var energy_var = skill_comp.get("current_energy")
	var energy: float = float(energy_var) if energy_var != null else 0.0
	var cost_var = skill_comp.get("r_energy_cost")
	var cost: float = float(cost_var) if cost_var != null else 100.0

	if r_cd > 0.0:
		if slot_r_cd:
			slot_r_cd.text = "%.1fs" % r_cd
			slot_r_cd.visible = true
		if slot_r_overlay:
			slot_r_overlay.visible = true
	else:
		if slot_r_cd:
			slot_r_cd.visible = false
		if slot_r_overlay:
			slot_r_overlay.visible = (energy < cost) # Mờ đi nếu chưa đủ 100 NL

	# Đổi màu nhãn 100 NL khi sẵn sàng
	if slot_r_cost:
		if energy >= cost and r_cd <= 0.0:
			slot_r_cost.add_theme_color_override("font_color", Color(0.3, 1.0, 0.85, 1.0))
			slot_r_cost.text = "SẴN SÀNG"
		else:
			slot_r_cost.add_theme_color_override("font_color", Color(0.8, 0.8, 0.85, 0.7))
			slot_r_cost.text = "100 NL"

func _on_player_health_changed(current: float, maximum: float) -> void:
	if health_bar:
		health_bar.max_value = maximum
		health_bar.value = current
	if health_label:
		health_label.text = "Máu %d/%d" % [roundi(current), roundi(maximum)]

func _on_player_stamina_changed(current: float, maximum: float) -> void:
	if stamina_bar:
		stamina_bar.max_value = maximum
		stamina_bar.value = current
	if stamina_label:
		stamina_label.text = "Thể lực %d/%d" % [roundi(current), roundi(maximum)]

func _on_energy_changed(current: float, maximum: float) -> void:
	current_energy_cache = current
	if energy_bar:
		energy_bar.max_value = maximum
		energy_bar.value = current
	if energy_label:
		energy_label.text = "Năng lượng %d/%d" % [roundi(current), roundi(maximum)]
	if _energy_fill:
		_energy_fill.bg_color = ENERGY_FULL_COLOR if current >= maximum and maximum > 0.0 else ENERGY_COLOR

func _restyle_status() -> void:
	var status := get_node_or_null("StatusContainer") as VBoxContainer
	if not status:
		return
	var panel := PanelContainer.new()
	panel.name = "StatusPanel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.position = Vector2(8, 8)
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_BG
	style.set_border_width_all(1)
	style.border_color = Color(1, 1, 1, 0.12)
	style.set_corner_radius_all(5)
	style.content_margin_left = 7
	style.content_margin_right = 7
	style.content_margin_top = 5
	style.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	move_child(panel, status.get_index())
	remove_child(status)
	panel.add_child(status)
	status.add_theme_constant_override("separation", 3)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 4)
	_element_dot = ColorRect.new()
	_element_dot.custom_minimum_size = Vector2(5, 5)
	_element_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_element_dot)
	_name_label = _small_label(9, Color.WHITE)
	_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_name_label)
	_level_label = _small_label(8, LEVEL_COLOR)
	header.add_child(_level_label)
	status.add_child(header)
	status.move_child(header, 0)

	_style_bar(health_bar, health_label, 11, HP_COLOR, 8)
	_style_bar(stamina_bar, stamina_label, 9, STAMINA_COLOR, 7)
	_energy_fill = _style_bar(energy_bar, energy_label, 9, ENERGY_COLOR, 7)

	var party := get_node_or_null("/root/PartyManager")
	if party:
		party.party_changed.connect(_refresh_header)
	_refresh_header()

# Đặt số vào giữa thanh, bo góc, viền sáng phía trên phần đã đầy.
func _style_bar(bar: ProgressBar, label: Label, height: float, color: Color, font_size: int) -> StyleBoxFlat:
	bar.custom_minimum_size = Vector2(150, height)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.11, 0.11, 0.15, 0.95)
	bg.set_border_width_all(1)
	bg.border_color = Color(0, 0, 0, 0.55)
	bg.set_corner_radius_all(3)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.border_width_top = 1
	fill.border_color = color.lightened(0.35)
	fill.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	label.get_parent().remove_child(label)
	bar.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 3)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return fill

func _build_quick_buttons() -> void:
	quick_buttons = HBoxContainer.new()
	quick_buttons.name = "QuickButtons"
	quick_buttons.add_theme_constant_override("separation", QUICK_BUTTON_GAP)
	var width := QUICK_BUTTONS.size() * QUICK_BUTTON_SIZE.x + (QUICK_BUTTONS.size() - 1) * QUICK_BUTTON_GAP
	quick_buttons.position = Vector2(QUICK_BUTTON_RIGHT - width, 10)
	add_child(quick_buttons)
	var normal := _quick_style(Color(PANEL_BG, 0.92), Color(1, 1, 1, 0.16))
	var hover := _quick_style(Color(0.14, 0.16, 0.24, 0.92), LEVEL_COLOR)
	for entry in QUICK_BUTTONS:
		var button := Button.new()
		button.name = "Quick" + str(entry[1])
		button.custom_minimum_size = QUICK_BUTTON_SIZE
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_stylebox_override("normal", normal)
		button.add_theme_stylebox_override("hover", hover)
		button.add_theme_stylebox_override("pressed", hover)
		button.tooltip_text = "%s (%s)" % [entry[0], entry[1]]
		var icon: Control = UI_ICON.new()
		icon.set("kind", entry[3])
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon.offset_left = 5
		icon.offset_top = 5
		icon.offset_right = -5
		icon.offset_bottom = -5
		button.add_child(icon)
		var keycode: Key = entry[2]
		button.pressed.connect(func() -> void: press_shortcut(keycode))
		quick_buttons.add_child(button)

func _quick_style(bg: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.set_border_width_all(1)
	style.border_color = border
	style.set_corner_radius_all(int(QUICK_BUTTON_SIZE.x / 2))
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 2
	return style

# Gửi phím nhấn rồi nhả, để bảng nào cũng xử lý như khi người chơi bấm phím thật.
func press_shortcut(keycode: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = keycode
		event.keycode = keycode
		event.pressed = pressed
		Input.parse_input_event(event)

func _small_label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _refresh_header() -> void:
	var party := get_node_or_null("/root/PartyManager")
	if not party or not _name_label:
		return
	var active_id: StringName = party.get_active_id()
	var profile: Dictionary = party.get_profile(active_id)
	if profile.is_empty():
		return
	_name_label.text = str(profile["name"])
	_level_label.text = "Cấp %d" % party.get_level(active_id)
	_element_dot.color = party.ELEMENTS[profile["element"]]["color"]

func _on_cooldown_changed(skill_name: String, remaining: float, _total: float) -> void:
	if skill_name == "E":
		if slot_e_cd:
			slot_e_cd.visible = (remaining > 0.0)
			if remaining > 0.0:
				slot_e_cd.text = "%.1fs" % remaining
		if slot_e_overlay:
			slot_e_overlay.visible = (remaining > 0.0)
	elif skill_name == "R":
		if slot_r_cd:
			slot_r_cd.visible = (remaining > 0.0)
			if remaining > 0.0:
				slot_r_cd.text = "%.1fs" % remaining
		if slot_r_overlay:
			slot_r_overlay.visible = (remaining > 0.0 or current_energy_cache < 100.0)

func _on_kit_changed(e_name: String, r_name: String, e_damage_value: float) -> void:
	slot_e_key.text = "[ E ] %s" % e_name
	slot_e_desc.text = "%d ST (5s)" % roundi(e_damage_value)
	slot_r_key.text = "[ R ] %s" % r_name

# Hiển thị thông báo phản hồi khi kỹ năng chưa sẵn sàng hoặc thiếu năng lượng
func _show_skill_feedback(msg: String) -> void:
	if not feedback_label:
		return

	feedback_label.text = msg
	if feedback_tween and feedback_tween.is_valid():
		feedback_tween.kill()

	feedback_label.modulate.a = 1.0
	feedback_tween = create_tween()
	feedback_tween.tween_interval(0.8)
	feedback_tween.tween_property(feedback_label, "modulate:a", 0.0, 0.4)

func _on_player_died() -> void:
	if game_over_panel:
		game_over_panel.visible = true

func _on_retry_button_pressed() -> void:
	# Không tải lại scene: công trình và thợ là node trong scene, tải lại sẽ mất cả căn cứ.
	var player: Node = get_parent().get_node_or_null("Player")
	if player and player.has_method("respawn_at"):
		player.call("respawn_at", RESPAWN_POSITION)
	if game_over_panel:
		game_over_panel.visible = false
