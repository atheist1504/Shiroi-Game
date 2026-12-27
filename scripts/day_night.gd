extends Node

# DayNight (2026-12-20): chu kỳ ngày đêm theo WorldClock (giờ game, dừng khi tạm dừng).
# Số liệu do Claude đặt (chưa hỏi chủ dự án):
# - Một ngày dài DAY_LENGTH giây: ngày → chạng vạng → đêm → rạng đông.
# - Chỉ chạy sau đêm đầu (first_night.gd tự lo trời của màn hướng dẫn). Mốc bắt đầu lưu ở cờ
#   WorldState CYCLE_FLAG, đặt lúc đêm đầu xong (save cũ: lúc tải) nên lần đầu luôn là buổi sáng.
# - Đêm: phủ màu tối xanh, quầng sáng quanh nhân vật; quái gây sát thương x NIGHT_ENEMY_DAMAGE.
# - Góc phải dưới bản đồ nhỏ ghi "Ngày n • Sáng/Chiều tối/Đêm/Rạng đông".
# - (2026-12-21) Đêm Kuro (docs/COT_TRUYEN.md: dân quanh rừng kiêng một đêm trong năm; rừng tối hẳn, không có
#   bóng người). Game chưa có năm nên giả định: đêm của mỗi ngày thứ KURO_EVERY_DAYS là đêm Kuro. Trời gần đen,
#   quầng sáng quanh nhân vật nhỏ lại; nhãn ghi "Đêm Kuro"; bóng người (moon_forest.gd) không hiện.

const CYCLE_FLAG: StringName = &"day_cycle_start"
const DAY_LENGTH: float = 720.0
# Mốc (phần của một ngày) bắt đầu từng buổi.
const TWILIGHT: float = 15.0 / DAY_LENGTH # (2026-12-27, chủ dự án) chiều tối và rạng đông mỗi buổi 15 giây
const DAWN_AT: float = 1.0 - TWILIGHT
const NIGHT_AT: float = DAWN_AT - 0.3 # đêm giữ 30% ngày: giờ làm của thợ (test_economy_table) không đổi
const DUSK_AT: float = NIGHT_AT - TWILIGHT
const DAY_COLOR := Color(1, 1, 1) # không phủ màu (trước chu kỳ ngày đêm, màn đêm đầu tự lo trời)
# (2026-12-21) Nắng ban ngày (chủ dự án thấy ban ngày chưa sáng, chiều tối tối quá): ảnh cảnh vốn tối nên
# phủ màu sáng hơn gốc (>1 làm sáng lên). Sáng sớm vàng nhạt, trưa sáng nhất, chiều ngả cam, chiều tối
# giữ màu ấm tới DUSK_HOLD_UNTIL rồi mới tối nhanh vào đêm.
const MORNING_COLOR := Color(1.08, 1.06, 0.96)
const NOON_COLOR := Color(1.13, 1.13, 1.09)
const AFTERNOON_COLOR := Color(1.12, 1.04, 0.92)
const MORNING_UNTIL: float = 0.12
const AFTERNOON_FROM: float = 0.38
const DUSK_HOLD_UNTIL: float = NIGHT_AT - TWILIGHT * 0.5
const DUSK_COLOR := Color(1.1, 0.98, 0.86) # (2026-12-27) chiều tối, rạng đông sáng hơn theo chủ dự án
const NIGHT_COLOR := Color(0.32, 0.36, 0.58)
const DAWN_COLOR := Color(1.02, 0.98, 1.02)
const NIGHT_ENEMY_DAMAGE: float = 1.25
# (2026-12-27) Đêm Kuro: quái đánh đau hơn đêm thường và trâu hơn (nhận sát thương chia cho số này).
const KURO_ENEMY_DAMAGE: float = 1.5
const KURO_ENEMY_TOUGHNESS: float = 1.3
const LIGHT_RADIUS: float = 200.0
const LIGHT_ENERGY: float = 0.9
# (2026-12-27) Quầng sáng mạnh dần theo độ tối của trời; trời sáng hơn mức này thì tắt hẳn, không cộng thành chói.
const LIGHT_OFF_LUMINANCE: float = 0.95
const LABEL_POSITION := Vector2(533, 108)
const KURO_EVERY_DAYS: int = 7
const KURO_COLOR := Color(0.13, 0.13, 0.2)
const KURO_LIGHT_RADIUS: float = 110.0

var _modulate: CanvasModulate = null
var _light: PointLight2D = null
var _label: Label = null
var _check_left: float = 0.0
var _was_kuro: bool = false

func _ready() -> void:
	add_to_group("day_night")
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_label = Label.new()
	_label.name = "DayLabel"
	_label.position = LABEL_POSITION
	_label.size = Vector2(102, 12)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 7)
	_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.8))
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_label.add_theme_constant_override("outline_size", 2)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.visible = false
	layer.add_child(_label)

func _clock_time() -> float:
	var clock := get_node_or_null("/root/WorldClock")
	return float(clock.call("get_time")) if clock else 0.0

func _first_night() -> Node:
	return get_parent().get_node_or_null("FirstNight") if get_parent() else null

# Chu kỳ chỉ chạy khi đêm đầu đã xong và không đang diễn.
func is_active() -> bool:
	var night := _first_night()
	if night and (not bool(night.call("is_night_done")) or bool(night.call("is_night_active"))):
		return false
	var world_state := get_node_or_null("/root/WorldState")
	return world_state != null and world_state.get_flag(CYCLE_FLAG, null) != null

func _ensure_started() -> void:
	var night := _first_night()
	if night and (not bool(night.call("is_night_done")) or bool(night.call("is_night_active"))):
		return
	var world_state := get_node_or_null("/root/WorldState")
	if world_state and world_state.get_flag(CYCLE_FLAG, null) == null:
		world_state.set_flag(CYCLE_FLAG, _clock_time())

# Phần đã trôi của ngày hiện tại, 0..1 (0 = đầu buổi sáng).
func get_phase() -> float:
	if not is_active():
		return 0.0
	var start := float(get_node("/root/WorldState").get_flag(CYCLE_FLAG, 0.0))
	return fposmod(_clock_time() - start, DAY_LENGTH) / DAY_LENGTH

func get_day_number() -> int:
	if not is_active():
		return 1
	var start := float(get_node("/root/WorldState").get_flag(CYCLE_FLAG, 0.0))
	return int(floor(maxf(0.0, _clock_time() - start) / DAY_LENGTH)) + 1

func is_night() -> bool:
	var phase := get_phase()
	return is_active() and phase >= NIGHT_AT and phase < DAWN_AT

# Ngày có đêm Kuro (đêm của ngày thứ 7, 14, ...).
func is_kuro_day(day: int = -1) -> bool:
	if day < 0:
		day = get_day_number()
	return day % KURO_EVERY_DAYS == 0

func is_kuro_night() -> bool:
	return is_night() and is_kuro_day()

# Số ngày còn tới đêm Kuro gần nhất (0 = đêm nay).
func days_until_kuro() -> int:
	var day := get_day_number()
	return (KURO_EVERY_DAYS - day % KURO_EVERY_DAYS) % KURO_EVERY_DAYS

func get_period_name() -> String:
	var phase := get_phase()
	if is_kuro_night():
		return "Đêm Kuro"
	if phase < DUSK_AT:
		return "Sáng"
	if phase < NIGHT_AT:
		return "Chiều tối"
	if phase < DAWN_AT:
		return "Đêm"
	return "Rạng đông"

func get_enemy_damage_multiplier() -> float:
	return KURO_ENEMY_DAMAGE if is_kuro_night() else NIGHT_ENEMY_DAMAGE if is_night() else 1.0

func get_enemy_toughness() -> float:
	return KURO_ENEMY_TOUGHNESS if is_kuro_night() else 1.0

# Màu trời theo giờ: chuyển dần giữa các buổi.
func get_sky_color() -> Color:
	if not is_active():
		return DAY_COLOR
	var phase := get_phase()
	if phase < MORNING_UNTIL:
		return MORNING_COLOR.lerp(NOON_COLOR, phase / MORNING_UNTIL)
	if phase < AFTERNOON_FROM:
		return NOON_COLOR
	if phase < DUSK_AT:
		return NOON_COLOR.lerp(AFTERNOON_COLOR, (phase - AFTERNOON_FROM) / (DUSK_AT - 0.05 - AFTERNOON_FROM)) if phase < DUSK_AT - 0.05 \
			else AFTERNOON_COLOR.lerp(DUSK_COLOR, (phase - (DUSK_AT - 0.05)) / 0.05)
	var night_color := KURO_COLOR if is_kuro_day() else NIGHT_COLOR
	if phase < DUSK_HOLD_UNTIL:
		return DUSK_COLOR
	if phase < NIGHT_AT:
		var k := (phase - DUSK_HOLD_UNTIL) / (NIGHT_AT - DUSK_HOLD_UNTIL)
		return DUSK_COLOR.lerp(night_color, k * k)
	if phase < DAWN_AT:
		return night_color
	var dawn := (phase - DAWN_AT) / TWILIGHT * 2.0 # nửa đầu sáng dần, nửa sau ngả sang nắng sớm
	return night_color.lerp(DAWN_COLOR, minf(1.0, dawn)).lerp(MORNING_COLOR, maxf(0.0, dawn - 1.0))

func _process(delta: float) -> void:
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = 1.0
		_ensure_started()
	var active := is_active()
	_label.visible = active
	if active:
		_label.text = "Ngày %d • %s" % [get_day_number(), get_period_name()]
	_apply_sky(get_sky_color() if active else DAY_COLOR, active and get_phase() >= DUSK_HOLD_UNTIL)
	var kuro := active and is_kuro_night()
	if kuro and not _was_kuro:
		var notifications := get_node_or_null("/root/NotificationManager")
		if notifications:
			notifications.show_warning("Đêm Kuro. Rừng tối hẳn. Hãy trụ tới sáng.")
	_was_kuro = kuro

func _apply_sky(color: Color, want_light: bool) -> void:
	if color.is_equal_approx(DAY_COLOR):
		if is_instance_valid(_modulate):
			_modulate.queue_free()
		_modulate = null
	else:
		if not is_instance_valid(_modulate):
			_modulate = CanvasModulate.new()
			_modulate.name = "DayNightModulate"
			get_parent().add_child.call_deferred(_modulate)
		_modulate.color = color
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if want_light and player:
		if not is_instance_valid(_light):
			_light = PointLight2D.new()
			_light.name = "DayNightLight"
			_light.texture = _make_light_texture()
			_light.color = Color(1.0, 0.92, 0.8)
			_light.range_item_cull_mask = 3 # cả cảnh vật (1) lẫn thân nhân vật (2, player.gd)
			player.add_child(_light)
		_light.texture_scale = (KURO_LIGHT_RADIUS if is_kuro_day() else LIGHT_RADIUS) * 2.0 / 256.0
		_light.energy = LIGHT_ENERGY * clampf((LIGHT_OFF_LUMINANCE - color.get_luminance()) / (LIGHT_OFF_LUMINANCE - NIGHT_COLOR.get_luminance()), 0.0, 1.0)
	elif is_instance_valid(_light):
		_light.queue_free()
		_light = null

func has_night_light() -> bool:
	return is_instance_valid(_light)

func _make_light_texture() -> Texture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 0.7)) # giữa không sáng hết cỡ, để tóc và áo trắng không cháy
	gradient.set_color(1, Color(1, 1, 1, 0))
	gradient.add_point(0.6, Color(1, 1, 1, 0.6))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 256
	texture.height = 256
	return texture
