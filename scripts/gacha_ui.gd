extends CanvasLayer

# Giao diện Gacha, mở bằng phím H. UI chỉ gọi GachaManager/WalletManager.

const FANTASY_FRAME := preload("res://scripts/fantasy_frame.gd")
const GOLD_COLOR := Color(1.0, 0.85, 0.35)
const NORMAL_COLOR := Color(0.88, 0.9, 0.95)
const MUTED_COLOR := Color(0.62, 0.66, 0.74)

var _wallet_label: Label
var _pity_label: Label
var _status_label: Label
var _results_list: VBoxContainer
var _roster_list: VBoxContainer
var _pull_one_button: Button
var _pull_ten_button: Button
var _exchange_button: Button
var _exchange_label: Label
var _circle: SummonCircle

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
	if event.is_action_pressed("pause_game") or event.is_action_pressed("open_gacha"):
		set_gacha_visible(false)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey:
		# Khóa các phím khác để không mở giao diện chồng lên khi đang quay.
		get_viewport().set_input_as_handled()

func set_gacha_visible(is_visible_now: bool) -> void:
	visible = is_visible_now
	get_tree().paused = is_visible_now
	if is_visible_now:
		_circle.dim = false
		_clear_children(_results_list)
		_status_label.text = "Mỗi lượt tốn %d Tinh Vẫn." % _gacha().COST_PER_PULL
		_refresh()

func pull_and_show(count: int) -> void:
	var result: Dictionary = _gacha().pull(count)
	_status_label.text = str(result.get("reason", "")) if not result["ok"] else "Kết quả %d lượt quay:" % count
	if not result["ok"]:
		return
	_clear_children(_results_list)
	for entry in result["results"]:
		_add_result_row(entry)
	_circle.flash()
	_circle.dim = true
	_refresh()

# 50 kết quả gần nhất, mới nhất lên đầu.
func show_history() -> void:
	var history: Array = _gacha().get_history()
	_status_label.text = "Lịch sử %d lượt gần nhất:" % history.size() if not history.is_empty() else "Chưa có lượt quay nào."
	_clear_children(_results_list)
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
	backdrop.color = Color(0.03, 0.04, 0.08, 0.78)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(632, 320) # đủ chỗ cho nút "Tăng bậc", bảng không giãn khi có nhân vật
	panel.add_theme_stylebox_override("panel", FANTASY_FRAME.new())
	center.add_child(panel)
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
	_status_label = _label("", 9, NORMAL_COLOR)
	left.add_child(_status_label)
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

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(right)
	right.add_child(_label("NHÂN VẬT", 10, GOLD_COLOR))
	_roster_list = VBoxContainer.new()
	_roster_list.add_theme_constant_override("separation", 4)
	right.add_child(_roster_list)

func _refresh() -> void:
	if not visible:
		return
	var gacha := _gacha()
	var wallet := _wallet()
	var tinh_van := int(wallet.get_tinh_van())
	_wallet_label.text = "Tinh Vẫn: %d   Vàng: %d   " % [tinh_van, int(wallet.get_gold())]
	_pity_label.text = "Chắc chắn có nhân vật 5★ sau tối đa %d lượt nữa." % (gacha.PITY_PULLS - int(gacha.get_pity()))
	var target: StringName = gacha.get_target()
	if target == &"":
		_pity_label.text += "\nChưa chọn mục tiêu: nhân vật ra ngẫu nhiên."
	else:
		_pity_label.text += "\nMục tiêu: %s — %s" % [gacha.get_character(target)["name"], "lần ra nhân vật tới chắc chắn đúng." if gacha.is_target_guaranteed() else "%d%% ra đúng, trượt thì lần sau chắc chắn." % roundi(gacha.TARGET_RATE * 100.0)]
	var exchange_left: int = gacha.get_exchange_left()
	_exchange_label.text = " Hôm nay còn đổi %d" % exchange_left
	_exchange_button.disabled = exchange_left < gacha.EXCHANGE_STEP or int(wallet.get_gold()) < gacha.EXCHANGE_STEP * gacha.EXCHANGE_GOLD_PER
	_pull_one_button.disabled = tinh_van < gacha.COST_PER_PULL
	_pull_ten_button.disabled = tinh_van < gacha.COST_PER_PULL * 10
	_clear_children(_roster_list)
	for character in gacha.get_characters():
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
	var is_target: bool = gacha.get_target() == character_id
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
	target_button.pressed.connect(func(): gacha.set_target(&"" if is_target else character_id))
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
