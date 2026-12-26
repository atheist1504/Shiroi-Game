extends CanvasLayer

# HUD chung. (2026-12-08) Máu/thể lực/năng lượng, tên, cấp và hai ô kỹ năng E/R nằm trên thẻ tổ đội
# góc dưới trái (party_ui.gd); khung trạng thái và ô kỹ năng cũ trong main.tscn ẩn/bỏ khi chạy.
# Các node thanh cũ vẫn nhận số để code khác đọc được như trước.

@onready var health_bar: ProgressBar = $StatusContainer/HealthContainer/HealthBar
@onready var health_label: Label = $StatusContainer/HealthContainer/HealthLabel

@onready var stamina_bar: ProgressBar = $StatusContainer/StaminaContainer/StaminaBar
@onready var stamina_label: Label = $StatusContainer/StaminaContainer/StaminaLabel

@onready var energy_bar: ProgressBar = $StatusContainer/EnergyContainer/EnergyBar
@onready var energy_label: Label = $StatusContainer/EnergyContainer/EnergyLabel

@onready var feedback_label: Label = $SkillFeedbackLabel

@onready var game_over_panel: PanelContainer = $GameOverPanel
@onready var retry_button: Button = $GameOverPanel/VBoxContainer/RetryButton

const RESPAWN_POSITION: Vector2 = Vector2(944, 640) # cạnh đống lửa Trại, trùng chỗ xuất hiện khi mới vào game (main.tscn)

# Khung gỗ nâu pixel dùng chung (fantasy_frame.gd, ảnh từ tools/make_ui_frames.gd).
const FANTASY_FRAME := preload("res://scripts/fantasy_frame.gd")

var feedback_tween: Tween = null

# Nút Hệ thống bên trái bản đồ nhỏ: mở bảng Hệ thống (system_menu.gd) chứa các chức năng có icon.
# Chọn một chức năng thì gửi đúng phím tắt của nó (press_shortcut).
const UI_ICON := preload("res://scripts/ui_icon.gd")
const SYSTEM_MENU := preload("res://scripts/system_menu.gd")
const SYSTEM_BUTTON_SIZE := Vector2(24, 24)
const SYSTEM_BUTTON_RIGHT := 526.0 # sát mép trái bản đồ nhỏ (minimap.gd DISPLAY_POSITION.x 533, viền 3)

var system_button: Button
var system_menu: CanvasLayer

func _ready() -> void:
	_restyle_status()
	_build_system_button()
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

		var skill_comp: Node = player.get_node_or_null("SkillComponent")
		if skill_comp:
			if skill_comp.has_signal("energy_changed"):
				skill_comp.energy_changed.connect(_on_energy_changed)
				_on_energy_changed(skill_comp.current_energy, skill_comp.max_energy)
			if skill_comp.has_signal("skill_feedback"):
				skill_comp.skill_feedback.connect(_show_skill_feedback)

func _process(_delta: float) -> void:
	# F9 sau khi chết cũng phải đóng bảng thua.
	if game_over_panel and game_over_panel.visible:
		var player: Node = get_parent().get_node_or_null("Player")
		if not player:
			player = get_tree().get_first_node_in_group("player")
		if player and not bool(player.get("is_dead")):
			game_over_panel.visible = false

func _on_player_health_changed(current: float, maximum: float) -> void:
	if health_bar:
		health_bar.max_value = maximum
		health_bar.value = current
	if health_label:
		health_label.text = "%d/%d" % [roundi(current), roundi(maximum)]

func _on_player_stamina_changed(current: float, maximum: float) -> void:
	if stamina_bar:
		stamina_bar.max_value = maximum
		stamina_bar.value = current
	if stamina_label:
		stamina_label.text = "%d/%d" % [roundi(current), roundi(maximum)]

func _on_energy_changed(current: float, maximum: float) -> void:
	if energy_bar:
		energy_bar.max_value = maximum
		energy_bar.value = current
	if energy_label:
		energy_label.text = "%d/%d" % [roundi(current), roundi(maximum)]

func _restyle_status() -> void:
	var status := get_node_or_null("StatusContainer") as Control
	if status:
		status.visible = false
	var old_skills := get_node_or_null("SkillContainer")
	if old_skills:
		old_skills.queue_free()
	if game_over_panel:
		var over: StyleBox = FANTASY_FRAME.new()
		over.set_content_margin_all(14)
		game_over_panel.add_theme_stylebox_override("panel", over)

func _build_system_button() -> void:
	system_button = Button.new()
	system_button.name = "SystemButton"
	system_button.custom_minimum_size = SYSTEM_BUTTON_SIZE
	system_button.size = SYSTEM_BUTTON_SIZE
	system_button.position = Vector2(SYSTEM_BUTTON_RIGHT - SYSTEM_BUTTON_SIZE.x, 10)
	system_button.focus_mode = Control.FOCUS_NONE
	system_button.tooltip_text = "Hệ thống"
	# Khung gỗ như các ô HUD; rê chuột thì dải gỗ sáng.
	var normal: StyleBox = FANTASY_FRAME.new()
	var hover: StyleBox = FANTASY_FRAME.new()
	hover.set("active", true)
	system_button.add_theme_stylebox_override("normal", normal)
	system_button.add_theme_stylebox_override("hover", hover)
	system_button.add_theme_stylebox_override("pressed", hover)
	var icon: Control = UI_ICON.new()
	icon.set("kind", &"system")
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 5
	icon.offset_top = 5
	icon.offset_right = -5
	icon.offset_bottom = -5
	system_button.add_child(icon)
	add_child(system_button)

	system_menu = SYSTEM_MENU.new()
	system_menu.name = "SystemMenu"
	add_child(system_menu)
	system_button.pressed.connect(func() -> void: system_menu.call("set_open", true))
	system_menu.connect("item_chosen", press_shortcut)

# Gửi phím nhấn rồi nhả, để bảng nào cũng xử lý như khi người chơi bấm phím thật.
func press_shortcut(keycode: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = keycode
		event.keycode = keycode
		event.pressed = pressed
		Input.parse_input_event(event)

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
	var tower := get_tree().get_first_node_in_group("challenge_tower")
	if tower and tower.is_running():
		return # tháp tự đưa cả đội về cổng
	if game_over_panel:
		game_over_panel.visible = true

func _on_retry_button_pressed() -> void:
	# Không tải lại scene: công trình và thợ là node trong scene, tải lại sẽ mất cả căn cứ.
	var player: Node = get_parent().get_node_or_null("Player")
	if player and player.has_method("respawn_at"):
		player.call("respawn_at", RESPAWN_POSITION)
	if game_over_panel:
		game_over_panel.visible = false
