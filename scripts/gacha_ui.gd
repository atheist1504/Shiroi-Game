extends CanvasLayer

# Giao diện Gacha, mở bằng phím T (2026-12-21: trước là H). UI chỉ gọi GachaManager/WalletManager.

const FANTASY_FRAME := preload("res://scripts/fantasy_frame.gd")
const CHARACTER_BANNER := preload("res://scripts/character_banner.gd")
const PULL_SCENE := preload("res://scripts/pull_scene.gd")
const GOLD_COLOR := Color(1.0, 0.85, 0.35)
const NORMAL_COLOR := Color(0.88, 0.9, 0.95)
const MUTED_COLOR := Color(0.62, 0.66, 0.74)

var _wallet_label: Label
# (2026-12-26) Đang xem vòng đặc biệt hay vòng thường.
var _special: bool = false
var _banner_buttons: Array[Button] = []
var _pity_label: Label
var _status_label: Label
var _results_list: VBoxContainer
var _roster_list: VBoxContainer
var _character_banner: Control
var _pull_one_button: Button
var _pull_ten_button: Button
var _history_button: Button
var _exchange_button: Button
var _exchange_label: Label
var _circle: SummonCircle
# (2026-12-21) Kết quả quay hiện thành ô úp (chủ dự án: chờ người chơi bấm lật, có nút Mở hết); ra nhân vật
# 5★ thì phát màn hiện nhân vật (CharacterReveal). Lịch sử vẫn là danh sách chữ như cũ.
var _card_grid: GridContainer
var _open_all_button: Button
var _reveal_layer: Control
var _reveal: Control = null # CharacterReveal, hoặc PULL_SCENE khi nhân vật có ảnh cảnh
var _reveal_queue: Array[Dictionary] = []

const CHARACTER_BORDER := Color(1.0, 0.8, 0.3)
const ITEM_BORDER := Color(0.45, 0.7, 1.0)
const GOLD_BORDER := Color(0.7, 0.72, 0.78)

# Một ô kết quả: úp mặt (viền màu theo độ hiếm), bấm thì lật (co ngang rồi mở ra mặt trước).
class ResultCard extends Control:
	signal revealed(card: ResultCard)
	var entry: Dictionary = {}
	var title: String = ""
	var subtitle: String = ""
	var border: Color = Color.WHITE
	var face_up: bool = false
	var _flip: float = -1.0 # <0: chưa lật; 0..1 đang lật; 1 xong
	var _delay: float = 0.0
	var _t: float = 0.0
	# (2026-12-22, chủ dự án: giữ hồi hộp) Mặt úp mọi ô giống hệt; lật tới nửa thì lóe màu độ hiếm.
	# Ô nhân vật lóe mạnh, giữ HOLD_CHARACTER giây rồi mới báo revealed (vào màn nhân vật).
	const BACK_COLOR := Color(0.78, 0.74, 0.92)
	const HOLD_CHARACTER: float = 0.45
	var _glow: float = 0.0
	var _hold: float = 0.0
	var _done: bool = false

	func _init() -> void:
		custom_minimum_size = Vector2(44, 58)
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func is_character() -> bool:
		return str(entry.get("type", "")) == "character"

	# Bắt đầu lật (sau delay giây). Trả true nếu ô chưa lật.
	func flip(delay: float = 0.0) -> bool:
		if _flip >= 0.0:
			return false
		_flip = 0.0
		_delay = delay
		return true

	func is_done() -> bool:
		return _done

	func is_flipping_or_up() -> bool:
		return _flip >= 0.0

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			flip()
			accept_event()

	func _process(delta: float) -> void:
		_t += delta
		if _flip >= 0.0 and _flip < 1.0:
			if _delay > 0.0:
				_delay -= delta
			else:
				_flip = minf(1.0, _flip + delta / 0.28)
				if _flip >= 0.5 and not face_up:
					face_up = true
					_glow = 1.0
					_hold = HOLD_CHARACTER if is_character() else 0.0
		if _flip >= 1.0 and not _done:
			_hold -= delta
			if _hold <= 0.0:
				_done = true
				revealed.emit(self)
		_glow = maxf(0.0, _glow - delta * (0.9 if is_character() else 2.2))
		queue_redraw()

	func _draw() -> void:
		var w := absf(cos(clampf(_flip, 0.0, 1.0) * PI)) if _flip >= 0.0 else 1.0
		var c := size * 0.5
		draw_set_transform(Vector2(c.x * (1.0 - w), 0), 0.0, Vector2(maxf(w, 0.02), 1.0))
		var rect := Rect2(Vector2.ZERO, size)
		var font := get_theme_default_font()
		if not face_up:
			draw_rect(rect, Color(0.12, 0.1, 0.2))
			draw_rect(rect.grow(-3), Color(0.2, 0.16, 0.32))
			draw_circle(c, 9.0, Color(BACK_COLOR, 0.2))
			draw_arc(c, 9.0, 0, TAU, 24, Color(BACK_COLOR, 0.8), 1.0)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -6), c + Vector2(4, 0), c + Vector2(0, 6), c + Vector2(-4, 0)]), Color(BACK_COLOR, 0.9))
			draw_rect(rect, BACK_COLOR, false, 1.0)
		else:
			# Lóe màu độ hiếm quanh ô lúc vừa lật; ô nhân vật lóe to hơn, có tia.
			if _glow > 0.0:
				var spread := (10.0 if is_character() else 5.0) * (1.2 - _glow)
				draw_rect(rect.grow(spread), Color(border, 0.45 * _glow))
				draw_rect(rect.grow(spread * 0.5), Color(border.lightened(0.4), 0.5 * _glow))
				if is_character():
					for i in 8:
						var dir := Vector2.from_angle(TAU * i / 8.0 + _t)
						draw_line(c + dir * 20.0, c + dir * (28.0 + 22.0 * (1.0 - _glow)), Color(1.0, 0.95, 0.7, _glow), 1.5)
			draw_rect(rect, Color(border.darkened(0.7), 0.95))
			draw_rect(rect.grow(-2), Color(border.darkened(0.45), 0.6))
			draw_rect(rect, border, false, 2.0 if is_character() else 1.0)
			if is_character():
				draw_string(font, Vector2(0, 12), "★★★★★", HORIZONTAL_ALIGNMENT_CENTER, size.x, 6, Color(1.0, 0.88, 0.4))
			draw_multiline_string(font, Vector2(2, 24), title, HORIZONTAL_ALIGNMENT_CENTER, size.x - 4, 7, 3, Color(1, 1, 1))
			draw_string(font, Vector2(0, size.y - 5), subtitle, HORIZONTAL_ALIGNMENT_CENTER, size.x, 6, Color(0.85, 0.88, 0.95))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# Màn hiện nhân vật 5★: tối nền, cột sáng màu hệ, ảnh nhân vật trượt vào, 5 sao hiện dần, tên/nghề/hệ.
# Bấm chuột hoặc Esc để tiếp.
class CharacterReveal extends Control:
	signal closed
	var color: Color = Color(1.0, 0.85, 0.4)
	var _t: float = 0.0
	var _art: TextureRect
	var _info: VBoxContainer
	var _stars: Label

	func setup(character: Dictionary, entry: Dictionary, element: Dictionary) -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		position = Vector2.ZERO
		size = get_viewport_rect().size
		mouse_filter = Control.MOUSE_FILTER_STOP
		color = element.get("color", color)
		var path := str(character.get("art", character.get("portrait", "")))
		_art = TextureRect.new()
		_art.name = "Art"
		_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_art.texture = load(path) as Texture2D if not path.is_empty() and ResourceLoader.exists(path) else null
		_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_art)
		_info = VBoxContainer.new()
		_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_info)
		_stars = _make_label("", 14, Color(1.0, 0.86, 0.35))
		_stars.name = "Stars"
		_info.add_child(_stars)
		var name_label := _make_label(str(character.get("name", "")), 16, Color(1, 1, 1))
		name_label.name = "CharacterName"
		_info.add_child(name_label)
		_info.add_child(_make_label("%s · Hệ %s" % [character.get("job_name", ""), element.get("name", "?")], 9, color.lightened(0.3)))
		var note := "MỚI!" if entry.get("is_new", false) else ("Đủ cung mệnh: +%d Tinh Vẫn" % int(entry["tinh_van"]) if int(entry.get("tinh_van", 0)) > 0 else "Trùng: +1 Tinh Hồn")
		_info.add_child(_make_label(note, 10, Color(1.0, 0.95, 0.7) if entry.get("is_new", false) else Color(0.8, 0.85, 0.95)))
		_info.add_child(_make_label("Bấm để tiếp tục", 7, Color(0.7, 0.72, 0.8)))
		_layout()

	func _make_label(text: String, font_size: int, font_color: Color) -> Label:
		var label := Label.new()
		label.text = text
		label.add_theme_font_size_override("font_size", font_size)
		label.add_theme_color_override("font_color", font_color)
		label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		label.add_theme_constant_override("outline_size", 3)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return label

	func _ease(x: float) -> float:
		var c := clampf(x, 0.0, 1.0)
		return 1.0 - (1.0 - c) * (1.0 - c) * (1.0 - c)

	func _layout() -> void:
		var view := get_viewport_rect().size if is_inside_tree() else Vector2(640, 360)
		var slide := _ease((_t - 0.35) / 0.5)
		_art.size = Vector2(view.y * 0.95, view.y * 0.95)
		_art.position = Vector2(view.x * 0.42 + (1.0 - slide) * 160.0, view.y * 0.04)
		_art.modulate = Color(1, 1, 1, slide) if _art.texture else Color(0, 0, 0, 0)
		_info.position = Vector2(view.x * 0.1, view.y * 0.5 - 40)
		_info.modulate.a = _ease((_t - 1.1) / 0.4)
		_stars.text = "★".repeat(clampi(int((_t - 0.8) / 0.12) + 1, 0, 5)) if _t >= 0.8 else ""

	func _process(delta: float) -> void:
		_t += delta
		_layout()
		queue_redraw()

	func _draw() -> void:
		var view := get_viewport_rect().size
		draw_rect(Rect2(Vector2.ZERO, view), Color(0.01, 0.01, 0.03, 0.88 * _ease(_t / 0.25)))
		# Cột sáng màu hệ từ trên xuống chỗ nhân vật, loé rồi dịu lại.
		var beam := _ease(_t / 0.35)
		var fade := 1.0 - 0.6 * _ease((_t - 0.6) / 0.8)
		var cx := view.x * 0.42 + view.y * 0.475
		var half := 50.0 * beam
		draw_rect(Rect2(cx - half, 0, half * 2.0, view.y), Color(color, 0.18 * fade))
		draw_rect(Rect2(cx - half * 0.4, 0, half * 0.8, view.y), Color(color.lightened(0.4), 0.3 * fade))
		draw_circle(Vector2(cx, view.y * 0.6), 90.0 * beam, Color(color, 0.12 * fade))
		# Bóng người khi nhân vật chưa có ảnh.
		if not _art.texture:
			var a := _ease((_t - 0.35) / 0.5)
			var base := Vector2(cx, view.y * 0.85)
			draw_circle(base + Vector2(0, -150), 22.0, Color(0, 0, 0, 0.85 * a))
			draw_colored_polygon(PackedVector2Array([base + Vector2(-34, 0), base + Vector2(-24, -120), base + Vector2(24, -120), base + Vector2(34, 0)]), Color(0, 0, 0, 0.85 * a))
			draw_arc(base + Vector2(0, -150), 23.0, 0, TAU, 32, Color(color, 0.7 * a), 1.5)
		# Hạt sáng bay lên.
		for i in 14:
			var seed := float(i) * 12.9898
			var px := cx + (fmod(sin(seed) * 43758.5, 1.0) - 0.5) * 160.0
			var py := view.y - fmod(_t * (40.0 + 6.0 * i) + i * 37.0, view.y)
			draw_circle(Vector2(px, py), 1.5, Color(color.lightened(0.5), 0.6 * beam))

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			accept_event()
			if _t > 0.4:
				close()

	func close() -> void:
		closed.emit()
		queue_free()

# (2026-12-21) Vòng triệu hồi vẽ bằng code nằm sau danh sách kết quả: 3 vòng tròn, ký tự xoay hai chiều,
# ngôi sao 6 cánh ở giữa. Quay gacha thì lóe sáng; đang hiện kết quả thì mờ xuống để chữ dễ đọc.
class SummonCircle extends Control:
	var dim: bool = false
	var _t: float = 0.0
	var _flash: float = 0.0

	func flash() -> void:
		_flash = 1.0

	func _process(delta: float) -> void:
		if is_visible_in_tree():
			_t += delta
			_flash = maxf(0.0, _flash - delta * 1.6)
			queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.46
		var base_a := (0.12 if dim else 0.55) + (0.25 if dim else 0.45) * _flash
		var gold := Color(1.0, 0.82, 0.4)
		var cyan := Color(0.5, 0.9, 1.0)
		draw_circle(c, r * (1.05 + 0.1 * _flash), Color(0.45, 0.35, 0.9, 0.08 + 0.2 * _flash))
		draw_arc(c, r, 0, TAU, 72, Color(gold, base_a), 1.5)
		draw_arc(c, r * 0.8, 0, TAU, 64, Color(cyan, base_a * 0.8), 1.0)
		draw_arc(c, r * 0.42, 0, TAU, 48, Color(gold, base_a * 0.7), 1.0)
		# Ký tự nhỏ giữa vòng ngoài và vòng giữa, xoay thuận; chấm vòng trong xoay ngược.
		for i in 16:
			var a := _t * 0.25 + TAU * i / 16.0
			var p := c + Vector2.from_angle(a) * r * 0.9
			var d := Vector2.from_angle(a) * 2.5
			var t := d.orthogonal()
			draw_colored_polygon(PackedVector2Array([p + d, p + t, p - d, p - t]), Color(gold, base_a))
		for i in 8:
			var a := -_t * 0.4 + TAU * i / 8.0
			draw_circle(c + Vector2.from_angle(a) * r * 0.61, 1.6, Color(cyan, base_a))
		# Ngôi sao 6 cánh (hai tam giác lồng nhau) xoay chậm.
		for k in 2:
			var pts := PackedVector2Array()
			for j in 4:
				pts.append(c + Vector2.from_angle(_t * 0.1 + TAU * j / 3.0 + k * PI / 3.0 - PI / 2.0) * r * 0.8)
			draw_polyline(pts, Color(cyan, base_a * 0.7), 1.0)
		draw_circle(c, 3.0 + 4.0 * _flash, Color(1.0, 0.95, 0.8, base_a))

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 93
	visible = false
	_build_layout()
	var wallet := get_node_or_null("/root/WalletManager")
	if wallet:
		wallet.wallet_changed.connect(_refresh)
	var gacha := get_node_or_null("/root/GachaManager")
	if gacha:
		gacha.roster_changed.connect(_refresh)

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		if event.is_action_pressed("open_gacha") and not get_tree().paused:
			set_gacha_visible(true)
			get_viewport().set_input_as_handled()
		return
	if is_revealing() and (event.is_action_pressed("pause_game") or event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_SPACE)):
		_reveal.close()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause_game") or event.is_action_pressed("open_gacha"):
		set_gacha_visible(false)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey:
		# Khóa các phím khác để không mở giao diện chồng lên khi đang quay.
		get_viewport().set_input_as_handled()

func set_gacha_visible(is_visible_now: bool) -> void:
	visible = is_visible_now
	get_tree().paused = is_visible_now
	if not is_visible_now:
		_clear_cards()
	if is_visible_now:
		_circle.dim = false
		_clear_children(_results_list)
		_clear_cards()
		var gift: int = _gacha().claim_special_gift()
		show_banner(_special)
		if gift > 0:
			_status_label.text = "Vòng đặc biệt đã mở! Tặng %d Tinh Vẫn." % gift

# Còn ô chưa lật, hoặc màn nhân vật chưa xem xong. Lúc đó không quay tiếp, đổi vòng hay xem lịch sử (sẽ xóa mất các ô).
func has_unopened() -> bool:
	return is_revealing() or not _reveal_queue.is_empty() or _card_grid.get_children().any(func(card: Node) -> bool: return not card.is_queued_for_deletion() and not (card as ResultCard).is_done())

func show_banner(special: bool) -> void:
	if has_unopened():
		return
	_special = special
	_circle.dim = false
	_clear_children(_results_list)
	_clear_cards()
	var lock: String = _gacha().get_special_lock_reason() if special else ""
	_status_label.text = lock if lock != "" else "Mỗi lượt tốn %d Tinh Vẫn." % _gacha().get_cost(special)
	_refresh()

func pull_and_show(count: int) -> void:
	if has_unopened():
		return
	var result: Dictionary = _gacha().pull(count, _special)
	_status_label.text = str(result.get("reason", "")) if not result["ok"] else "Kết quả %d lượt quay:" % count
	if not result["ok"]:
		return
	_clear_children(_results_list)
	_clear_cards()
	_card_grid.columns = 1 if result["results"].size() == 1 else 5
	for entry in result["results"]:
		_add_result_card(entry)
	_open_all_button.visible = true
	_status_label.text = "Bấm từng ô để lật, hoặc Mở hết."
	_circle.flash()
	_circle.dim = true
	_refresh()

# 50 kết quả gần nhất, mới nhất lên đầu.
func show_history() -> void:
	if has_unopened():
		return
	var history: Array = _gacha().get_history()
	_status_label.text = "Lịch sử %d lượt gần nhất:" % history.size() if not history.is_empty() else "Chưa có lượt quay nào."
	_clear_children(_results_list)
	_clear_cards()
	_circle.dim = not history.is_empty()
	for i in range(history.size() - 1, -1, -1):
		_add_result_row(history[i])

func exchange_gold() -> void:
	var reason: String = _gacha().exchange_gold()
	_status_label.text = reason if not reason.is_empty() else "Đã đổi %d Tinh Vẫn." % _gacha().EXCHANGE_STEP
	_refresh()

func _gacha() -> Node:
	return get_node("/root/GachaManager")

func _wallet() -> Node:
	return get_node("/root/WalletManager")

func _build_layout() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(FANTASY_FRAME.UI_BACKDROP, 1.0) # (2026-12-27) kín màn như Cửa hàng, Kho: không lộ cảnh game
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", FANTASY_FRAME.new())
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	add_child(panel)
	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 8)
	panel.add_child(margin)
	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 6)
	margin.add_child(root_box)

	var header := HBoxContainer.new()
	root_box.add_child(header)
	header.add_child(_label("HỆ THỐNG TRIỆU HỒI", 12, GOLD_COLOR))
	for special in [false, true]:
		var banner := _button("Vòng đặc biệt" if special else "Vòng thường")
		banner.name = "BannerSpecial" if special else "BannerNormal"
		banner.pressed.connect(show_banner.bind(special))
		header.add_child(banner)
		_banner_buttons.append(banner)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	_wallet_label = _label("", 9, NORMAL_COLOR)
	header.add_child(_wallet_label)
	var close_button := _button("Đóng")
	close_button.pressed.connect(func(): set_gacha_visible(false))
	header.add_child(close_button)

	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 10)
	root_box.add_child(columns)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(250, 0)
	columns.add_child(left)
	var pull_row := HBoxContainer.new()
	left.add_child(pull_row)
	_pull_one_button = _button("Quay 1 lượt")
	_pull_one_button.pressed.connect(pull_and_show.bind(1))
	pull_row.add_child(_pull_one_button)
	_pull_ten_button = _button("Quay 10 lượt")
	_pull_ten_button.pressed.connect(pull_and_show.bind(10))
	pull_row.add_child(_pull_ten_button)
	var history_button := _button("Lịch sử")
	history_button.name = "HistoryButton"
	history_button.pressed.connect(show_history)
	pull_row.add_child(history_button)
	_history_button = history_button
	var exchange_row := HBoxContainer.new()
	left.add_child(exchange_row)
	var gacha := _gacha()
	_exchange_button = _button("Đổi %d Tinh Vẫn (%d vàng)" % [gacha.EXCHANGE_STEP, gacha.EXCHANGE_STEP * gacha.EXCHANGE_GOLD_PER])
	_exchange_button.name = "ExchangeButton"
	_exchange_button.pressed.connect(exchange_gold)
	exchange_row.add_child(_exchange_button)
	_exchange_label = _label("", 8, MUTED_COLOR)
	exchange_row.add_child(_exchange_label)
	_pity_label = _label("", 9, MUTED_COLOR)
	left.add_child(_pity_label)
	var status_row := HBoxContainer.new()
	left.add_child(status_row)
	_status_label = _label("", 9, NORMAL_COLOR)
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_row.add_child(_status_label)
	_open_all_button = _button("Mở hết")
	_open_all_button.name = "OpenAllButton"
	_open_all_button.visible = false
	_open_all_button.pressed.connect(open_all)
	status_row.add_child(_open_all_button)
	var stage := Control.new()
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.custom_minimum_size = Vector2(0, 150)
	left.add_child(stage)
	_circle = SummonCircle.new()
	_circle.name = "SummonCircle"
	_circle.set_anchors_preset(Control.PRESET_FULL_RECT)
	_circle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_circle)
	var results_scroll := ScrollContainer.new()
	results_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage.add_child(results_scroll)
	_results_list = VBoxContainer.new()
	_results_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	results_scroll.add_child(_results_list)
	var card_center := CenterContainer.new()
	card_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	card_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(card_center)
	_card_grid = GridContainer.new()
	_card_grid.name = "ResultCards"
	_card_grid.columns = 5
	_card_grid.add_theme_constant_override("h_separation", 4)
	_card_grid.add_theme_constant_override("v_separation", 4)
	card_center.add_child(_card_grid)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(right)
	right.add_child(_label("NHÂN VẬT", 10, GOLD_COLOR))
	_roster_list = VBoxContainer.new()
	_roster_list.add_theme_constant_override("separation", 4)
	right.add_child(_roster_list)
	_character_banner = CHARACTER_BANNER.new()
	_character_banner.name = "CharacterBanner"
	_character_banner.custom_minimum_size = Vector2(0, 150)
	_character_banner.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_character_banner)
	_character_banner.setup(gacha.get_special_characters(), get_node("/root/PartyManager").ELEMENTS)
	_reveal_layer = Control.new()
	_reveal_layer.name = "RevealLayer"
	_reveal_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_reveal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_reveal_layer)

func _refresh() -> void:
	if not visible:
		return
	var gacha := _gacha()
	var wallet := _wallet()
	var tinh_van := int(wallet.get_tinh_van())
	_wallet_label.text = "Tinh Vẫn: %d   Vàng: %d   " % [tinh_van, int(wallet.get_gold())]
	_pity_label.text = "Chắc chắn có nhân vật 5★ sau tối đa %d lượt nữa." % (gacha.PITY_PULLS - int(gacha.get_pity(_special)))
	var waiting := has_unopened()
	for i in 2:
		_banner_buttons[i].disabled = waiting or _special == (i == 1)
	_history_button.disabled = waiting
	var locked: bool = _special and gacha.get_special_lock_reason() != ""
	var target: StringName = gacha.get_target(_special)
	_character_banner.visible = _special
	_character_banner.show_target(target if _special else &"")
	if target == &"":
		_pity_label.text += "\nChưa chọn mục tiêu: nhân vật ra ngẫu nhiên."
	else:
		_pity_label.text += "\nMục tiêu: %s — %s" % [gacha.get_character(target)["name"], "ra nhân vật 5★ thì chắc chắn đúng." if gacha.is_target_guaranteed(_special) else "%d%% ra đúng, trượt thì lần sau chắc chắn." % roundi(gacha.TARGET_RATE * 100.0)]
	var exchange_left: int = gacha.get_exchange_left()
	_exchange_label.text = " Hôm nay còn đổi %d" % exchange_left
	_exchange_button.disabled = exchange_left < gacha.EXCHANGE_STEP or int(wallet.get_gold()) < gacha.EXCHANGE_STEP * gacha.EXCHANGE_GOLD_PER
	_pull_one_button.disabled = waiting or locked or tinh_van < gacha.get_cost(_special)
	_pull_ten_button.disabled = waiting or locked or tinh_van < gacha.get_cost(_special) * 10
	_clear_children(_roster_list)
	for character in gacha.get_special_characters() if _special else gacha.get_characters():
		_add_roster_row(character)

func _add_roster_row(character: Dictionary) -> void:
	var gacha := _gacha()
	var character_id: StringName = character["id"]
	var owned: bool = gacha.is_owned(character_id)
	# (2026-12-21) Mỗi nhân vật một thẻ: chân dung (chưa có: bóng mờ + "?"), viền màu nghề, sao, tên, nghề.
	var job_color: Color = character["color"]
	var card := PanelContainer.new()
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.16, 0.11, 0.1, 0.9) if owned else Color(0.11, 0.09, 0.09, 0.85)
	card_style.border_color = job_color if owned else job_color.darkened(0.55)
	card_style.border_width_left = 3
	card_style.set_content_margin_all(3)
	card.add_theme_stylebox_override("panel", card_style)
	_roster_list.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	card.add_child(row)
	var frame := PanelContainer.new()
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = job_color.darkened(0.7)
	frame_style.border_color = job_color.darkened(0.2) if owned else Color(0.3, 0.27, 0.27)
	frame_style.set_border_width_all(1)
	frame.add_theme_stylebox_override("panel", frame_style)
	frame.custom_minimum_size = Vector2(26, 26)
	row.add_child(frame)
	var portrait_path := str(character.get("portrait", ""))
	if not portrait_path.is_empty() and ResourceLoader.exists(portrait_path):
		var picture := TextureRect.new()
		picture.texture = load(portrait_path)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		picture.custom_minimum_size = Vector2(24, 24)
		picture.modulate = Color.WHITE if owned else Color(0.1, 0.1, 0.14, 0.9)
		frame.add_child(picture)
	elif owned:
		# Chưa có ảnh: chữ cái đầu của nghề, màu nghề.
		var initial := _label(str(character["job_name"]).left(1), 12, job_color.lightened(0.35))
		initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		frame.add_child(initial)
	if not owned:
		var unknown := _label("?", 12, Color(0.75, 0.7, 0.65))
		unknown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		unknown.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		frame.add_child(unknown)
	var is_target: bool = gacha.get_target(_special) == character_id
	var text := ("◎ " if is_target else "") + "%s – %s" % [character["name"], character["job_name"]]
	if owned:
		text += " | Bậc %d · Tinh Hồn %d" % [gacha.get_rank(character_id), gacha.get_souls(character_id)]
	else:
		text += " | Chưa có"
	var info_box := VBoxContainer.new()
	info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_box.add_theme_constant_override("separation", 0)
	row.add_child(info_box)
	var info := _label(text, 9, GOLD_COLOR if is_target else (NORMAL_COLOR if owned else MUTED_COLOR))
	info_box.add_child(info)
	info_box.add_child(_label("★★★★★", 7, GOLD_COLOR if owned else Color(0.45, 0.38, 0.25)))
	var target_button := _button("Bỏ" if is_target else "Mục tiêu")
	target_button.name = "Target_%s" % str(character_id)
	target_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	target_button.pressed.connect(func(): gacha.set_target(&"" if is_target else character_id, _special))
	row.add_child(target_button)
	if owned:
		var upgrade := _button("Tăng bậc")
		upgrade.disabled = gacha.get_souls(character_id) < 1 or gacha.get_rank(character_id) >= gacha.MAX_RANK
		upgrade.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		upgrade.pressed.connect(func(): gacha.rank_up(character_id))
		row.add_child(upgrade)

func _add_result_row(entry: Dictionary) -> void:
	var text := ""
	var color := NORMAL_COLOR
	match entry["type"]:
		"character":
			var character: Dictionary = _gacha().get_character(entry["character_id"])
			text = "★★★★★ %s – %s" % [character["name"], character["job_name"]]
			if entry["is_new"]:
				text += " (MỚI!)"
			elif int(entry.get("tinh_van", 0)) > 0:
				text += " (đủ cung mệnh: +%d Tinh Vẫn)" % int(entry["tinh_van"])
			else:
				text += " (trùng: +1 Tinh Hồn)"
			color = GOLD_COLOR
		"gold":
			text = "Vàng x%d" % int(entry["amount"])
		"item":
			var definition = get_node("/root/InventoryManager").get_item_def(entry["item_id"])
			var item_name: String = definition.name if definition else str(entry["item_id"])
			text = "%s x%d" % [item_name, int(entry["amount"])]
			if int(entry["converted_gold"]) > 0:
				text += " (túi đầy: +%d vàng)" % int(entry["converted_gold"])
	_results_list.add_child(_label(text, 9, color))

func _add_result_card(entry: Dictionary) -> void:
	var card := ResultCard.new()
	card.entry = entry
	match entry["type"]:
		"character":
			var character: Dictionary = _gacha().get_character(entry["character_id"])
			card.border = CHARACTER_BORDER
			card.title = str(character["name"])
			card.subtitle = "MỚI!" if entry["is_new"] else ("+%d Tinh Vẫn" % int(entry["tinh_van"]) if int(entry.get("tinh_van", 0)) > 0 else "+1 Tinh Hồn")
		"gold":
			card.border = GOLD_BORDER
			card.title = "Vàng"
			card.subtitle = "x%d" % int(entry["amount"])
		"item":
			var definition = get_node("/root/InventoryManager").get_item_def(entry["item_id"])
			card.border = ITEM_BORDER
			card.title = definition.name if definition else str(entry["item_id"])
			card.subtitle = "x%d" % int(entry["amount"]) if int(entry["converted_gold"]) <= 0 else "+%d vàng" % int(entry["converted_gold"])
	card.tooltip_text = ""
	card.revealed.connect(_on_card_revealed)
	_card_grid.add_child(card)

func get_cards() -> Array[Node]:
	return _card_grid.get_children()

# Lật mọi ô còn úp, lần lượt cách nhau một chút.
func open_all() -> void:
	var delay := 0.0
	for card in _card_grid.get_children():
		if (card as ResultCard).flip(delay):
			delay += 0.07
	_open_all_button.visible = false

func _on_card_revealed(card: ResultCard) -> void:
	if card.is_character():
		_reveal_queue.append(card.entry)
		_show_next_reveal()
	var all_up := true
	for other in _card_grid.get_children():
		all_up = all_up and (other as ResultCard).is_flipping_or_up()
	if all_up:
		_open_all_button.visible = false
	if not has_unopened():
		_refresh()

func is_revealing() -> bool:
	return _reveal != null and is_instance_valid(_reveal)

func _show_next_reveal() -> void:
	if is_revealing() or _reveal_queue.is_empty():
		return
	var entry: Dictionary = _reveal_queue.pop_front()
	var character: Dictionary = _gacha().get_character(entry["character_id"])
	var party := get_node_or_null("/root/PartyManager")
	var element: Dictionary = party.ELEMENTS.get(character.get("element", &""), {}) if party else {}
	_reveal = PULL_SCENE.new() if character.has("scenes") else CharacterReveal.new()
	_reveal.name = "CharacterReveal"
	_reveal_layer.add_child(_reveal)
	_reveal.setup(character, entry, element)
	_reveal.closed.connect(func():
		_reveal = null
		_show_next_reveal.call_deferred()
		_refresh.call_deferred())
	var audio := get_node_or_null("/root/AudioManager")
	if audio:
		audio.play_sfx(&"quest_done")

func _clear_cards() -> void:
	if _card_grid:
		_clear_children(_card_grid)
	_reveal_queue.clear()
	if is_revealing():
		_reveal.queue_free()
		_reveal = null
	if _open_all_button:
		_open_all_button.visible = false

func _clear_children(container: Node) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()

func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

# (2026-12-21) Nút kiểu gỗ như menu Tạm dừng (pause_menu.tscn).
func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_size_override("font_size", 9)
	var looks := {
		"normal": [Color(0.256, 0.168, 0.141), Color(0.525, 0.35, 0.21)],
		"hover": [Color(0.387, 0.253, 0.213), Color(1.0, 0.667, 0.4)],
		"pressed": [Color(0.18, 0.12, 0.1), Color(1.0, 0.667, 0.4)],
		"disabled": [Color(0.17, 0.13, 0.12), Color(0.3, 0.24, 0.2)],
		"focus": [Color(0, 0, 0, 0), Color(1.0, 0.8, 0.5)],
	}
	for state in looks:
		var style := StyleBoxFlat.new()
		style.bg_color = looks[state][0]
		style.border_color = looks[state][1]
		style.set_border_width_all(1)
		style.content_margin_left = 6
		style.content_margin_right = 6
		style.content_margin_top = 2
		style.content_margin_bottom = 2
		button.add_theme_stylebox_override(state, style)
	button.add_theme_color_override("font_disabled_color", Color(0.5, 0.45, 0.42))
	return button
