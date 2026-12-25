extends Node

# (2026-12-01) Bảng Nhân vật (phím C, nút trong bảng Hệ thống, bấm thẻ ở bảng Tổ đội).
# Giữa: ảnh toàn thân. Phải: nhân vật đã có. Trái cùng: 6 tab Nhân vật / Vũ khí / Cung mệnh / Kỹ năng / Cây kỹ năng / Giới thiệu.
# Cột trái: chỉ số + nâng cấp bằng Bình kinh nghiệm; vũ khí đang cầm; nút cung mệnh đang chọn.
# Chi tiết docs/NHAN_VAT.md mục "Bảng Nhân vật".

const FANTASY_FRAME := preload("res://scripts/fantasy_frame.gd")
const UI_ICON := preload("res://scripts/ui_icon.gd")
const PAUSE_MENU := preload("res://scripts/pause_menu.gd")
const INVENTORY_SCRIPT := preload("res://scripts/inventory_manager.gd")
const PROTAGONIST_PORTRAIT: Texture2D = preload("res://assets/player/shiroi_portrait.png")
const CHARACTER_ART: Texture2D = preload("res://assets/player/shiroi_character.png")
const DEFAULT_SHEET := "res://assets/player/shiroi_walk_sheet.png"
const AVATAR_REGION := Rect2(36, 6, 88, 88)
const FULL_BODY_REGION := Rect2(0, 0, 160, 170)

# (2026-12-21) Bảng chiếm cả màn hình, chữ nằm thẳng trên nền: nền đục hẳn để thông báo phía sau không lộ qua.
const BACKDROP := Color(FANTASY_FRAME.UI_BACKDROP, 1.0)
const PANEL_BG := FANTASY_FRAME.UI_PANEL
const ACCENT := FANTASY_FRAME.UI_ACCENT
const LINE := FANTASY_FRAME.UI_LINE
const TEXT := FANTASY_FRAME.UI_TEXT
const MUTED := FANTASY_FRAME.UI_MUTED
const GOLD := Color(1.0, 0.85, 0.35)
const LOCKED := Color(0.75, 0.25, 0.3, 0.85)

const TABS := [["Nhân vật", &"character"], ["Vũ khí", &"weapon"], ["Cung mệnh", &"constellation"], ["Kỹ năng", &"skill"], ["Cây kỹ năng", &"tree"], ["Giới thiệu", &"library"]]
# (2026-12-26) Nội dung tab Giới thiệu: mỗi mã nhân vật một đoạn, để trống thì hiện INTRO_EMPTY.
const INTRO_PATH := "res://data/characters/gioi_thieu.json"
const INTRO_EMPTY := "Chưa có thông tin."
const AVATAR_SIZE := 34.0
const NODE_SIZE := 30.0
const WEAPON_STYLE_TEXT := {
	&"sword": "Chém vòng cung trước mặt.",
	&"hammer": "Đập vòng tròn trước mặt, x1,8 sát thương, đẩy lùi.",
	&"bow": "Bắn tên thẳng theo hướng chuột, tầm 220, x0,8 sát thương.",
	&"magic": "Bắn cầu phép chậm, nổ trúng quái quanh chỗ nổ.",
	&"spear": "Đâm thẳng theo hướng chuột, dài 56, trúng mọi quái trên đường, x1,2 sát thương, đẩy lùi nhẹ.",
}

var _layer: CanvasLayer
var _title_icon: Control
var _title: Label
var _tab_buttons: Array[Button] = []
var _left: Control
var _art: TextureRect
var _overlay: Control # vẽ thêm trên ảnh: vũ khí hoặc các nút cung mệnh
var _roster: VBoxContainer
var _tab: int = 0
var _character_id: StringName = &"protagonist"
var _node_index: int = 0 # nút cung mệnh đang chọn (0..MAX_RANK-1)
var _avatars: Dictionary = {}
var _weapon_picking: bool = false # tab Vũ khí đang mở kho vũ khí
var _picked_index: int = 0 # ô đang chọn trong kho vũ khí
var _tree_node: String = "blade_1" # nút cây kỹ năng đang chọn

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_party().party_changed.connect(_refresh_if_open.call_deferred)
	_gacha().roster_changed.connect(_refresh_if_open.call_deferred)
	get_node("/root/InventoryManager").inventory_changed.connect(_refresh_if_open.call_deferred)

func _unhandled_input(event: InputEvent) -> void:
	if not is_open() and event.is_action_pressed("open_character") and not get_tree().paused:
		open()
		get_viewport().set_input_as_handled()

# (2026-12-01) Đang mở bảng thì chạy trước _unhandled_input của các bảng khác: Esc / C đóng bảng,
# mọi phím khác bị chặn để không mở bảng chồng lên (B, J, P, H, M, G...). F11/Alt+Enter vẫn đổi toàn màn hình.
func _input(event: InputEvent) -> void:
	if not is_open() or not event is InputEventKey or PAUSE_MENU.is_fullscreen_key(event):
		return
	if event.is_action_pressed("pause_game") or event.is_action_pressed("open_character"):
		close()
	get_viewport().set_input_as_handled()

func is_open() -> bool:
	return _layer.visible

func open(character_id: StringName = &"", tab: int = -1) -> void:
	_character_id = character_id if character_id != &"" else _party().get_active_id()
	if tab >= 0:
		_tab = tab
	_node_index = clampi(_gacha().get_rank(_character_id), 0, _gacha().MAX_RANK - 1)
	_layer.visible = true
	get_tree().paused = true
	_refresh()

func close() -> void:
	_weapon_picking = false
	_layer.visible = false
	get_tree().paused = false

func select_character(character_id: StringName) -> void:
	_character_id = character_id
	_node_index = clampi(_gacha().get_rank(character_id), 0, _gacha().MAX_RANK - 1)
	_weapon_picking = false
	_refresh()

func select_tab(tab: int) -> void:
	_tab = tab
	_weapon_picking = false
	_refresh()

func select_node(index: int) -> void:
	_node_index = index
	_refresh()

func select_tree_node(node_id: String) -> void:
	_tree_node = node_id
	_refresh()

func unlock_tree_node() -> String:
	var reason := _feedback(_party().unlock_tree_node(_tree_node))
	_refresh()
	return reason

func reset_skill_tree() -> String:
	var reason := _feedback(_party().reset_skill_tree())
	_refresh()
	return reason

func level_up(amount: int = 1) -> String:
	return _feedback(_party().use_exp_potion(_character_id, amount))

func activate_constellation() -> String:
	var gacha := _gacha()
	if not gacha.rank_up(_character_id):
		return _feedback("Cần thêm bản trùng của nhân vật này khi triệu hồi.")
	_node_index = clampi(gacha.get_rank(_character_id), 0, gacha.MAX_RANK - 1)
	_refresh()
	return ""

func _feedback(reason: String) -> String:
	if not reason.is_empty():
		var notif := get_node_or_null("/root/NotificationManager")
		if notif:
			notif.show_warning(reason)
	return reason

func _party() -> Node:
	return get_node("/root/PartyManager")

func _gacha() -> Node:
	return get_node("/root/GachaManager")

func _owned_ids() -> Array[StringName]:
	var ids: Array[StringName] = [_party().PROTAGONIST_ID]
	for character in _gacha().get_all_characters():
		if _gacha().is_owned(character["id"]):
			ids.append(character["id"])
	return ids

# --- Dựng khung ---

func _build() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 93
	_layer.visible = false
	add_child(_layer)
	var backdrop := ColorRect.new()
	backdrop.color = BACKDROP
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(backdrop)

	_art = TextureRect.new()
	_art.name = "Art"
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# (2026-12-22) Nhỏ lại chút (300×342 → 270×308) và dời phải cho nằm giữa khoảng trống giữa bảng chỉ số
	# (mép phải ~240) và ảnh đại diện góc phải (~590).
	_art.position = Vector2(280, 34)
	_art.size = Vector2(270, 308)
	_layer.add_child(_art)
	_overlay = Control.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(_overlay)

	# Thanh tab bên trái cùng.
	var rail_line := ColorRect.new()
	rail_line.color = LINE
	rail_line.position = Vector2(44, 46)
	rail_line.size = Vector2(1, 280)
	_layer.add_child(rail_line)
	for i in TABS.size():
		var tab_button := Button.new()
		tab_button.name = "Tab%d" % i
		tab_button.focus_mode = Control.FOCUS_NONE
		tab_button.tooltip_text = TABS[i][0]
		tab_button.position = Vector2(8, 60 + i * 46)
		tab_button.size = Vector2(30, 30)
		var icon: Control = UI_ICON.new()
		icon.set("kind", TABS[i][1])
		icon.position = Vector2(6, 6)
		icon.size = Vector2(18, 18)
		tab_button.add_child(icon)
		tab_button.pressed.connect(select_tab.bind(i))
		_layer.add_child(tab_button)
		_tab_buttons.append(tab_button)

	_title_icon = UI_ICON.new()
	_title_icon.position = Vector2(54, 12)
	_title_icon.size = Vector2(16, 16)
	_layer.add_child(_title_icon)
	_title = _label("", 13, TEXT)
	_title.position = Vector2(76, 9)
	_layer.add_child(_title)

	_left = Control.new()
	_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left.position = Vector2(54, 40)
	_left.size = Vector2(186, 312)
	_layer.add_child(_left)

	# Cột phải: nhân vật đã có.
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(592, 44)
	scroll.size = Vector2(44, 310)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_layer.add_child(scroll)
	_roster = VBoxContainer.new()
	_roster.name = "Roster"
	_roster.add_theme_constant_override("separation", 8)
	scroll.add_child(_roster)

	var close_button := Button.new()
	close_button.name = "CloseButton"
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.tooltip_text = "Đóng"
	close_button.position = Vector2(604, 10)
	close_button.size = Vector2(20, 20)
	for state in ["normal", "hover", "pressed"]:
		close_button.add_theme_stylebox_override(state, _box(Color(0, 0, 0, 0) if state == "normal" else Color(ACCENT, 0.2), Color(0, 0, 0, 0), 10))
	var close_icon: Control = UI_ICON.new()
	close_icon.set("kind", &"close")
	close_icon.position = Vector2(4, 4)
	close_icon.size = Vector2(12, 12)
	close_button.add_child(close_icon)
	close_button.pressed.connect(close)
	_layer.add_child(close_button)

func _refresh_if_open() -> void:
	if is_open():
		_refresh()

func _refresh() -> void:
	var party := _party()
	if party.get_profile(_character_id).is_empty() or not _owned_ids().has(_character_id):
		_character_id = party.PROTAGONIST_ID
	var profile: Dictionary = party.get_profile(_character_id)
	_title.text = TABS[_tab][0]
	_title_icon.set("kind", TABS[_tab][1])
	_title_icon.queue_redraw()
	for i in _tab_buttons.size():
		var selected := i == _tab
		_tab_buttons[i].add_theme_stylebox_override("normal", _box(Color(ACCENT, 0.22) if selected else Color(0, 0, 0, 0), ACCENT if selected else Color(0, 0, 0, 0), 0))
		_tab_buttons[i].add_theme_stylebox_override("hover", _box(Color(ACCENT, 0.18), LINE, 0))
		_tab_buttons[i].add_theme_stylebox_override("pressed", _box(Color(ACCENT, 0.3), ACCENT, 0))
		_tab_buttons[i].get_child(0).set("color", GOLD if selected else TEXT)
		_tab_buttons[i].get_child(0).queue_redraw()
	_set_art(profile)
	_refresh_roster()
	_clear(_left)
	_clear(_overlay)
	match _tab:
		0:
			_build_stats(profile)
		1:
			_build_weapon(profile)
		2:
			_build_constellation(profile)
		3:
			_build_skills(profile)
		4:
			_build_tree()
		5:
			_build_intro(profile)
	# Tab cây kỹ năng vẽ các nút đè lên ảnh nên làm mờ ảnh.
	_art.modulate = Color(1, 1, 1, 0.22) if _tab == 4 and _character_id == party.PROTAGONIST_ID else Color.WHITE

func _set_art(profile: Dictionary) -> void:
	var own_art := str(profile.get("art", ""))
	if _character_id == _party().PROTAGONIST_ID or not own_art.is_empty():
		_art.texture = CHARACTER_ART if _character_id == _party().PROTAGONIST_ID else load(own_art) as Texture2D
		_art.self_modulate = Color.WHITE
		_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	else:
		var own_sheet := str(profile.get("sprite_sheet", ""))
		_art.texture = _sheet_region(own_sheet if not own_sheet.is_empty() else DEFAULT_SHEET, FULL_BODY_REGION)
		_art.self_modulate = Color.WHITE if not own_sheet.is_empty() else Color(profile["color"]).lerp(Color.WHITE, 0.35)
		_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _refresh_roster() -> void:
	_clear(_roster)
	for character_id in _owned_ids():
		var button := Button.new()
		button.name = "Avatar_%s" % character_id
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(AVATAR_SIZE + 6, AVATAR_SIZE + 6)
		button.tooltip_text = str(_party().get_profile(character_id)["name"])
		var selected := character_id == _character_id
		for state in ["normal", "hover", "pressed"]:
			button.add_theme_stylebox_override(state, _box(Color(0, 0, 0, 0), GOLD if selected else (LINE if state == "normal" else ACCENT), int(AVATAR_SIZE / 2.0) + 3))
		var circle := _avatar_circle(character_id, AVATAR_SIZE)
		circle.position = Vector2(3, 3)
		button.add_child(circle)
		button.pressed.connect(select_character.bind(character_id))
		_roster.add_child(button)

# --- Tab Nhân vật ---

func _build_stats(profile: Dictionary) -> void:
	var party := _party()
	var gacha := _gacha()
	var element: Dictionary = party.ELEMENTS[profile["element"]]
	var y := _header(profile, element)
	var level: int = party.get_level(_character_id)
	var is_max: bool = level >= party.MAX_LEVEL
	var level_label := _label("Cấp %d / %d" % [level, party.MAX_LEVEL], 11, TEXT)
	level_label.position = Vector2(0, y)
	_left.add_child(level_label)
	var xp_label := _label("KN tối đa" if is_max else "KN %d/%d" % [party.get_xp(_character_id), party.xp_to_next(level)], 8, MUTED)
	xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	xp_label.position = Vector2(90, y + 3)
	xp_label.size = Vector2(96, 12)
	_left.add_child(xp_label)
	var bar := _bar(ACCENT)
	bar.position = Vector2(0, y + 19)
	bar.size = Vector2(186, 3)
	bar.max_value = 1.0 if is_max else float(party.xp_to_next(level))
	bar.value = 1.0 if is_max else float(party.get_xp(_character_id))
	_left.add_child(bar)
	y += 30

	var is_hero: bool = _character_id == party.PROTAGONIST_ID
	var rows := [
		["Máu", str(roundi(float(profile["max_health"])))],
		["Tấn công", str(roundi(float(profile["attack_damage"])))],
		["Phòng ngự", "%d%%" % roundi(float(profile.get("defense", 0.0)) * 100.0)],
		["Hồi mana", "×" + ("%.1f" % float(profile.get("mana_regen", 1.0))).replace(".", ",")],
		["Vũ khí", str(INVENTORY_SCRIPT.WEAPON_TYPE_NAMES[profile["weapon_type"]])],
	]
	if not is_hero:
		rows.append(["Nghề", str(profile.get("job_name", ""))])
		rows.append(["Tốc độ làm việc", "x%.1f" % gacha.get_work_speed(_character_id)])
		rows.append(["Cung mệnh", "%d / %d" % [gacha.get_rank(_character_id), gacha.MAX_RANK]])
		rows.append(["Thân thiết %d/%d" % [party.get_bond_level(_character_id), party.BOND_THRESHOLDS.size()], str(party.get_bond_text(_character_id))])
	for row in rows:
		_stat_row(row[0], row[1], y)
		y += 19.5

	var potions: int = get_node("/root/InventoryManager").get_item_count(&"exp_potion")
	var hint := _label("Bình kinh nghiệm: %d  (+%d KN/bình)" % [potions, INVENTORY_SCRIPT.EXP_POTION_XP], 8, MUTED)
	hint.position = Vector2(0, 262)
	_left.add_child(hint)
	var level_button := _pill("Đã cấp tối đa" if is_max else "Nâng cấp", Vector2(110, 278), Vector2(76, 26))
	level_button.name = "LevelUpButton"
	level_button.disabled = is_max or potions <= 0
	level_button.tooltip_text = "Dùng số Bình kinh nghiệm đã chọn (nhận khi hoàn thành nhiệm vụ)."
	# (2026-12-26) Chọn số bình; "Hết" là số bình đang có nhưng không quá mức đạt cấp tối đa.
	var spin := SpinBox.new()
	spin.name = "PotionSpin"
	spin.min_value = 1
	spin.max_value = maxi(party.max_exp_potions(_character_id), 1)
	spin.rounded = true
	spin.editable = not level_button.disabled
	spin.select_all_on_focus = true
	spin.update_on_text_changed = true
	spin.get_line_edit().add_theme_font_size_override("font_size", 9)
	spin.position = Vector2(0, 278)
	spin.size = Vector2(62, 26)
	_left.add_child(spin)
	var all_button := _pill("Hết", Vector2(76, 278), Vector2(30, 26))
	all_button.name = "PotionAllButton"
	all_button.disabled = level_button.disabled
	all_button.pressed.connect(func() -> void: spin.value = spin.max_value)
	_left.add_child(all_button)
	level_button.pressed.connect(func() -> void: level_up(int(spin.value)))
	_left.add_child(level_button)

# --- Tab Giới thiệu ---

func get_intro(character_id: StringName) -> String:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(INTRO_PATH))
	var text := str(data.get(str(character_id), "")).strip_edges() if data is Dictionary else ""
	return INTRO_EMPTY if text.is_empty() else text

func _build_intro(profile: Dictionary) -> void:
	var y := _header(profile, _party().ELEMENTS[profile["element"]])
	var job := str(profile.get("job_name", ""))
	if not job.is_empty():
		_stat_row("Nghề", job, y)
		y += 26
	var scroll := ScrollContainer.new()
	scroll.name = "IntroScroll"
	scroll.position = Vector2(0, y)
	scroll.size = Vector2(186, 304 - y)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_left.add_child(scroll)
	var text := _label(get_intro(_character_id), 10, TEXT)
	text.name = "IntroText"
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(text)

func _header(profile: Dictionary, element: Dictionary) -> float:
	var badge := Panel.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.position = Vector2(0, 4)
	badge.size = Vector2(16, 16)
	badge.add_theme_stylebox_override("panel", _box(Color(element["color"], 0.3), element["color"], 8))
	_left.add_child(badge)
	var element_label := _label(str(element["name"]), 9, element["color"])
	element_label.position = Vector2(22, 4)
	_left.add_child(element_label)
	var name_label := _label(str(profile["name"]), 17, TEXT)
	name_label.clip_text = true
	name_label.position = Vector2(0, 20)
	name_label.size = Vector2(186, 26)
	_left.add_child(name_label)
	var line := ColorRect.new()
	line.color = LINE
	line.position = Vector2(0, 48)
	line.size = Vector2(186, 1)
	_left.add_child(line)
	return 56.0

func _stat_row(title: String, value: String, y: float) -> void:
	var row_bg := ColorRect.new()
	row_bg.color = Color(PANEL_BG, 0.5)
	row_bg.position = Vector2(0, y)
	row_bg.size = Vector2(186, 18)
	_left.add_child(row_bg)
	var title_label := _label(title, 9, MUTED)
	title_label.position = Vector2(6, y + 2)
	_left.add_child(title_label)
	var value_label := _label(value, 10, TEXT)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.position = Vector2(80, y + 1)
	value_label.size = Vector2(100, 16)
	_left.add_child(value_label)

# --- Tab Vũ khí ---

func _build_weapon(profile: Dictionary) -> void:
	if _weapon_picking:
		_build_weapon_storage(profile)
		return
	var inventory := get_node("/root/InventoryManager")
	var weapon_type: StringName = profile["weapon_type"]
	var type_name: String = INVENTORY_SCRIPT.WEAPON_TYPE_NAMES[weapon_type]
	var weapon_id: StringName = profile.get("weapon_id", &"")
	var y := 0.0
	if weapon_id != &"":
		var def = inventory.get_item_def(weapon_id)
		var info: Dictionary = INVENTORY_SCRIPT.get_weapon_info(weapon_id)
		var name_label := _label(def.name, 16, TEXT)
		name_label.position = Vector2(0, y)
		_left.add_child(name_label)
		var stars := _label("★".repeat(int(info["tier"])) + "☆".repeat(3 - int(info["tier"])), 12, GOLD)
		stars.position = Vector2(0, y + 26)
		_left.add_child(stars)
		y += 52
		_stat_row("Tấn công", "+%d" % int(info["bonus"]), y)
		y += 21
		# Hình vũ khí to cạnh nhân vật.
		var big := TextureRect.new()
		big.texture = def.icon
		big.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		big.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		big.position = Vector2(250, 40)
		big.size = Vector2(80, 80)
		big.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_overlay.add_child(big)
	else:
		var none := _label("Chưa cầm vũ khí", 15, MUTED)
		none.position = Vector2(0, y)
		_left.add_child(none)
		y += 32
	_stat_row("Loại", type_name, y)
	y += 25
	var style := _label("Kiểu đánh: " + str(WEAPON_STYLE_TEXT[weapon_type]), 9, MUTED)
	style.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	style.position = Vector2(0, y)
	style.size = Vector2(186, 40)
	_left.add_child(style)
	var note := _label("Chỉ dùng được %s. Chế vũ khí ở bàn chế tạo." % type_name.to_lower(), 8, MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.position = Vector2(0, 238)
	note.size = Vector2(186, 30)
	_left.add_child(note)
	var change := _pill("Đổi vũ khí", Vector2(0, 278), Vector2(118 if weapon_id != &"" else 186, 26))
	change.name = "ChangeWeaponButton"
	change.pressed.connect(open_weapon_storage)
	_left.add_child(change)
	if weapon_id != &"":
		var remove := _pill("Tháo", Vector2(124, 278), Vector2(62, 26))
		remove.name = "UnequipButton"
		remove.pressed.connect(func() -> void:
			if _feedback(_party().combat_lock_reason()).is_empty():
				_feedback(_party().unequip_weapon(_character_id)))
		_left.add_child(remove)

# --- Kho vũ khí (2026-12-01): bấm "Đổi vũ khí" mở lưới ô bên phải, cột trái hiện chi tiết ô đang chọn ---

# Có quái gần (đang chiến đấu) thì báo và không mở kho.
func open_weapon_storage() -> void:
	if not _feedback(_party().combat_lock_reason()).is_empty():
		return
	_weapon_picking = true
	_picked_index = 0
	_refresh()

func close_weapon_storage() -> void:
	_weapon_picking = false
	_refresh()

# Chọn ô thứ index trong kho (chọn theo ô vì có thể có nhiều cây cùng loại cùng bậc).
func pick_weapon(index: int) -> void:
	_picked_index = index
	_refresh()

# Trang bị vũ khí ở ô đang chọn rồi quay về tab Vũ khí.
func equip_picked_weapon() -> String:
	var choices := _storage_weapons()
	if _picked_index >= choices.size():
		return ""
	var reason: String = _party().combat_lock_reason()
	if reason.is_empty():
		reason = _party().equip_weapon(_character_id, choices[_picked_index])
	if reason.is_empty():
		_weapon_picking = false
	_feedback(reason)
	return reason

# Ô trong kho: cây đang cầm trước (nếu có), rồi từng cây đúng loại trong túi, bậc cao trước.
func _storage_weapons() -> Array[StringName]:
	var result: Array[StringName] = []
	var current: StringName = _party().get_weapon(_character_id)
	if current != &"":
		result.append(current)
	var in_bag: Array[StringName] = _party().get_equippable_weapons(_character_id)
	in_bag.reverse()
	for weapon_id in in_bag:
		for _copy in get_node("/root/InventoryManager").get_item_count(weapon_id):
			result.append(weapon_id)
	return result

func _build_weapon_storage(profile: Dictionary) -> void:
	var inventory := get_node("/root/InventoryManager")
	var weapon_type: StringName = profile["weapon_type"]
	var type_name: String = INVENTORY_SCRIPT.WEAPON_TYPE_NAMES[weapon_type]
	var current: StringName = profile.get("weapon_id", &"")
	var choices := _storage_weapons()
	if _picked_index >= choices.size():
		_picked_index = 0
	var picked: StringName = choices[_picked_index] if _picked_index < choices.size() else &""
	var has_equipped := current != &""

	# Lưới ô bên phải (cạnh cột nhân vật).
	var panel := Panel.new()
	panel.name = "WeaponStorage"
	panel.position = Vector2(412, 40)
	panel.size = Vector2(172, 270)
	panel.add_theme_stylebox_override("panel", _box(Color(PANEL_BG, 0.92), LINE, 6))
	_overlay.add_child(panel)
	var heading := _label("Kho vũ khí · %s" % type_name, 11, TEXT)
	heading.position = Vector2(10, 6)
	panel.add_child(heading)
	for i in choices.size():
		var weapon_id: StringName = choices[i]
		var cell := Button.new()
		cell.name = "WeaponCell_equipped" if i == 0 and has_equipped else "WeaponCell_%d_%s" % [i, weapon_id]
		cell.focus_mode = Control.FOCUS_NONE
		cell.tooltip_text = inventory.get_item_def(weapon_id).name
		cell.position = Vector2(10 + (i % 4) * 39, 28 + (i / 4) * 39)
		cell.size = Vector2(35, 35)
		var tier := int(INVENTORY_SCRIPT.get_weapon_info(weapon_id)["tier"])
		var ring: Color = GOLD if i == _picked_index else Color(INVENTORY_SCRIPT.WEAPON_TIER_COLORS[tier - 1], 0.6)
		for state in ["normal", "hover", "pressed"]:
			cell.add_theme_stylebox_override(state, _box(Color(0.1, 0.06, 0.05, 0.85), ring if state == "normal" else ACCENT, 4))
		var icon := TextureRect.new()
		icon.texture = inventory.get_item_def(weapon_id).icon
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.position = Vector2(4, 4)
		icon.size = Vector2(27, 27)
		cell.add_child(icon)
		if i == 0 and has_equipped:
			var tag := _label("E", 7, GOLD) # đang cầm
			tag.position = Vector2(22, 22)
			cell.add_child(tag)
		cell.pressed.connect(pick_weapon.bind(i))
		panel.add_child(cell)
	if choices.is_empty():
		var empty := _label("Túi đồ chưa có %s.\nChế ở bàn chế tạo." % type_name.to_lower(), 9, MUTED)
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.position = Vector2(10, 32)
		empty.size = Vector2(152, 40)
		panel.add_child(empty)

	# Cột trái: chi tiết vũ khí đang chọn.
	if picked != &"":
		var def = inventory.get_item_def(picked)
		var info: Dictionary = INVENTORY_SCRIPT.get_weapon_info(picked)
		var name_label := _label(def.name, 16, TEXT)
		name_label.name = "PickedWeaponName"
		_left.add_child(name_label)
		var stars := _label("★".repeat(int(info["tier"])) + "☆".repeat(3 - int(info["tier"])), 12, GOLD)
		stars.position = Vector2(0, 26)
		_left.add_child(stars)
		_stat_row("Tấn công", "+%d" % int(info["bonus"]), 52)
		_stat_row("Loại", type_name, 73)
		var is_current := _picked_index == 0 and has_equipped
		var state := _label("Đang cầm" if is_current else "Trong túi đồ", 9, GOLD if is_current else MUTED)
		state.position = Vector2(0, 98)
		_left.add_child(state)
		var big := TextureRect.new()
		big.texture = def.icon
		big.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		big.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		big.position = Vector2(250, 40)
		big.size = Vector2(80, 80)
		big.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_overlay.add_child(big)
		var equip := _pill("Đang cầm" if is_current else "Trang bị", Vector2(0, 278), Vector2(118, 26))
		equip.name = "EquipPickedButton"
		equip.disabled = is_current
		equip.pressed.connect(equip_picked_weapon)
		_left.add_child(equip)
	var back := _pill("Quay lại", Vector2(124 if picked != &"" else 0, 278), Vector2(62 if picked != &"" else 186, 26))
	back.name = "StorageBackButton"
	back.pressed.connect(close_weapon_storage)
	_left.add_child(back)

# --- Tab Cung mệnh ---

# Vị trí 5 nút cung mệnh: vòng cung bên phải ảnh nhân vật.
func _node_position(index: int, count: int) -> Vector2:
	var t := float(index) / float(maxi(count - 1, 1))
	return Vector2(500.0 - 46.0 * sin(PI * t), 58.0 + 250.0 * t)

func _build_constellation(profile: Dictionary) -> void:
	var gacha := _gacha()
	if _character_id == _party().PROTAGONIST_ID:
		var hero_note := _label("Nhân vật chính không có cung mệnh.\nCung mệnh mở thêm sức mạnh cho nhân vật triệu hồi khi triệu hồi trùng.", 10, MUTED)
		hero_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hero_note.size = Vector2(186, 80)
		_left.add_child(hero_note)
		return
	var max_rank: int = gacha.MAX_RANK
	var rank: int = gacha.get_rank(_character_id)
	var souls: int = gacha.get_souls(_character_id)

	# Đường nối và các nút tròn có ảnh đầu nhân vật.
	var links := Line2D.new()
	links.width = 1.5
	links.default_color = Color(ACCENT, 0.45)
	for i in max_rank:
		links.add_point(_node_position(i, max_rank))
	_overlay.add_child(links)
	for i in max_rank:
		var unlocked := i < rank
		var selected := i == _node_index
		var node_button := Button.new()
		node_button.name = "Node%d" % i
		node_button.focus_mode = Control.FOCUS_NONE
		node_button.tooltip_text = "Cung mệnh %d" % (i + 1)
		node_button.size = Vector2(NODE_SIZE + 8, NODE_SIZE + 8)
		node_button.position = _node_position(i, max_rank) - node_button.size / 2.0
		var ring := GOLD if selected else (ACCENT if unlocked else LINE)
		for state in ["normal", "hover", "pressed"]:
			node_button.add_theme_stylebox_override(state, _box(Color(0.1, 0.06, 0.05, 0.85), ring if state == "normal" else ACCENT, int(NODE_SIZE / 2.0) + 4))
		var circle := _avatar_circle(_character_id, NODE_SIZE)
		circle.position = Vector2(4, 4)
		circle.modulate = Color.WHITE if unlocked else Color(0.45, 0.5, 0.6, 0.75)
		node_button.add_child(circle)
		node_button.pressed.connect(select_node.bind(i))
		_overlay.add_child(node_button)

	var index := _node_index
	var title := _label("Cung mệnh %d" % (index + 1), 15, TEXT)
	_left.add_child(title)
	var state_label := _label("Đã kích hoạt" if index < rank else "Chưa kích hoạt", 9, GOLD if index < rank else MUTED)
	state_label.position = Vector2(0, 26)
	_left.add_child(state_label)
	var line := ColorRect.new()
	line.color = LINE
	line.position = Vector2(0, 44)
	line.size = Vector2(186, 1)
	_left.add_child(line)
	var effect_text := "◆ +%d%% máu và tấn công.\n◆ +%d%% tốc độ làm việc theo nghề." % [roundi(gacha.RANK_COMBAT_BONUS * 100.0), roundi(gacha.RANK_SPEED_BONUS * 100.0)]
	# Hiệu ứng riêng của nút (PartyManager.SKILL_KITS "constellations").
	var special: Dictionary = _party().get_skill_kit(_character_id).get("constellations", {}).get(index + 1, {})
	if not special.is_empty():
		effect_text += "\n◆ %s: %s" % [special["name"], special["desc"]]
	var effect := _label(effect_text, 10, TEXT)
	effect.name = "ConstellationEffect"
	effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	effect.position = Vector2(0, 52)
	effect.size = Vector2(186, 94)
	_left.add_child(effect)

	# Vật phẩm tiêu hao: bản trùng của nhân vật.
	var cost_title := _label("— Vật phẩm tiêu hao —", 8, MUTED)
	cost_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cost_title.position = Vector2(0, 150)
	cost_title.size = Vector2(186, 12)
	_left.add_child(cost_title)
	var cost_box := Panel.new()
	cost_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cost_box.position = Vector2(73, 168)
	cost_box.size = Vector2(40, 52)
	cost_box.add_theme_stylebox_override("panel", _box(PANEL_BG, LINE, 4))
	_left.add_child(cost_box)
	var cost_avatar := _avatar_circle(_character_id, 30)
	cost_avatar.position = Vector2(5, 4)
	cost_box.add_child(cost_avatar)
	var cost_count := _label("%d/1" % souls, 9, TEXT if souls >= 1 else LOCKED)
	cost_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cost_count.position = Vector2(0, 36)
	cost_count.size = Vector2(40, 14)
	cost_box.add_child(cost_count)
	var cost_note := _label("Bản trùng nhận khi triệu hồi lại nhân vật đã có.", 8, MUTED)
	cost_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cost_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cost_note.position = Vector2(0, 226)
	cost_note.size = Vector2(186, 28)
	_left.add_child(cost_note)

	if index < rank:
		_status_bar("Đã kích hoạt", Color(ACCENT, 0.35))
	elif index > rank:
		_status_bar("Cần kích hoạt cung mệnh trước", LOCKED)
	elif souls < 1:
		_status_bar("Chưa đủ bản trùng", LOCKED)
	else:
		var activate := _pill("Kích hoạt", Vector2(0, 278), Vector2(186, 26))
		activate.name = "ActivateButton"
		activate.pressed.connect(activate_constellation)
		_left.add_child(activate)

# --- Tab Cây kỹ năng (2026-12-19, docs/KY_NANG.md mục "Cây kỹ năng nhân vật chính") ---

const TREE_COLUMN_X: Array[float] = [330.0, 416.0, 502.0] # nhánh giữa nằm giữa ảnh nhân vật
const TREE_TOP: float = 70.0
const TREE_ROW: float = 56.0

func _build_tree() -> void:
	var party := _party()
	if _character_id != party.PROTAGONIST_ID:
		var note := _label("Chỉ nhân vật chính có cây kỹ năng.\nNhân vật triệu hồi mạnh lên bằng cung mệnh.", 10, MUTED)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.size = Vector2(186, 80)
		_left.add_child(note)
		return
	# Ba cột nhánh, nút trên cùng là bậc 1; đường nối sáng khi nút dưới đã mở.
	for b in party.SKILL_TREE.size():
		var branch: Dictionary = party.SKILL_TREE[b]
		var x: float = TREE_COLUMN_X[b]
		var head := _label(str(branch["name"]), 11, GOLD)
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		head.position = Vector2(x - 40, TREE_TOP - 36)
		head.size = Vector2(80, 16)
		_overlay.add_child(head)
		var nodes: Array = branch["nodes"]
		for tier in nodes.size():
			var node: Dictionary = nodes[tier]
			var node_id := str(node["id"])
			var center := Vector2(x, TREE_TOP + tier * TREE_ROW)
			var unlocked: bool = party.is_tree_node_unlocked(node_id)
			if tier > 0:
				var link := ColorRect.new()
				link.mouse_filter = Control.MOUSE_FILTER_IGNORE
				link.color = ACCENT if unlocked else LINE
				link.position = Vector2(x - 1, center.y - TREE_ROW + 26) # dưới tên ô trên, không gạch qua chữ
				link.size = Vector2(2, TREE_ROW - 41)
				_overlay.add_child(link)
			var available: bool = not unlocked and party.tree_unlock_block_reason(node_id).is_empty()
			var ring := GOLD if node_id == _tree_node else (ACCENT if unlocked or available else LINE)
			var fill := Color(ACCENT, 0.55) if unlocked else Color(0.1, 0.06, 0.05, 0.9)
			var button := Button.new()
			button.name = "Tree_" + node_id
			button.focus_mode = Control.FOCUS_NONE
			button.tooltip_text = str(node["name"])
			button.text = str(tier + 1)
			button.add_theme_font_size_override("font_size", 10)
			button.add_theme_color_override("font_color", TEXT if unlocked or available else MUTED)
			button.size = Vector2(30, 30)
			button.position = center - button.size / 2.0
			for state in ["normal", "hover", "pressed"]:
				button.add_theme_stylebox_override(state, _box(fill, ring if state == "normal" else ACCENT, 0))
			button.pressed.connect(select_tree_node.bind(node_id))
			_overlay.add_child(button)
			var name_label := _label(str(node["name"]), 7, TEXT if unlocked else MUTED)
			name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			name_label.name = "TreeName_" + node_id
			_overlay.add_child(name_label)
			# Đặt cỡ sau khi vào cây: trước đó nhãn đo theo cỡ chữ mặc định nên tên dài bị nới ra, lệch khỏi ô.
			name_label.reset_size()
			name_label.position = Vector2(x - name_label.size.x * 0.5, center.y + 15)

	# Cột trái: chi tiết nút đang chọn.
	var found: Dictionary = party._find_tree_node(_tree_node)
	if found.is_empty():
		_tree_node = "blade_1"
		found = party._find_tree_node(_tree_node)
	var node: Dictionary = found["node"]
	var title := _label(str(node["name"]), 15, TEXT)
	title.name = "TreeNodeName"
	_left.add_child(title)
	var where := _label("Nhánh %s · bậc %d" % [found["branch"]["name"], int(found["tier"]) + 1], 9, MUTED)
	where.position = Vector2(0, 26)
	_left.add_child(where)
	var line := ColorRect.new()
	line.color = LINE
	line.position = Vector2(0, 44)
	line.size = Vector2(186, 1)
	_left.add_child(line)
	var desc := _label(str(node["desc"]), 10, TEXT)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.position = Vector2(0, 52)
	desc.size = Vector2(186, 60)
	_left.add_child(desc)
	var wallet := get_node("/root/WalletManager")
	var cost_text := "Giá: 1 điểm, %d Tinh Vẫn · cần cấp %d\nCòn: %d điểm, %d Tinh Vẫn" % [party.get_tree_node_cost(_tree_node), party.get_tree_node_level(_tree_node), party.get_tree_points_left(), int(wallet.get_tinh_van())]
	var cost := _label(cost_text, 9, ACCENT)
	cost.name = "TreeNodeCost"
	cost.position = Vector2(0, 120)
	_left.add_child(cost)
	var spent := _label("Đã dùng %d/%d điểm, %d Tinh Vẫn." % [party._tree_nodes.size(), party.get_tree_points_total(), party.get_tree_spent()], 8, MUTED)
	spent.position = Vector2(0, 158)
	_left.add_child(spent)
	var reset := _pill("Tẩy điểm (%d vàng)" % party.TREE_RESET_GOLD, Vector2(0, 176), Vector2(186, 22))
	reset.name = "TreeResetButton"
	reset.add_theme_font_size_override("font_size", 9)
	reset.disabled = party.get_tree_spent() == 0
	reset.pressed.connect(reset_skill_tree)
	_left.add_child(reset)
	var reset_note := _label("Tẩy điểm trả lại hết điểm và Tinh Vẫn đã dùng.", 8, MUTED)
	reset_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reset_note.position = Vector2(0, 202)
	reset_note.size = Vector2(186, 24)
	_left.add_child(reset_note)
	var point_hint := _label(party.get_tree_point_hint(), 8, ACCENT)
	point_hint.name = "TreePointHint"
	point_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	point_hint.position = Vector2(0, 228)
	point_hint.size = Vector2(186, 24)
	_left.add_child(point_hint)

	var reason: String = party.tree_unlock_block_reason(_tree_node)
	if party.is_tree_node_unlocked(_tree_node):
		_status_bar("Đã mở", Color(ACCENT, 0.35))
	elif not reason.is_empty():
		_status_bar(reason, LOCKED)
	else:
		var unlock := _pill("Mở khóa", Vector2(0, 278), Vector2(186, 26))
		unlock.name = "TreeUnlockButton"
		unlock.pressed.connect(unlock_tree_node)
		_left.add_child(unlock)

# --- Tab Kỹ năng (2026-12-01, docs/KY_NANG.md mục "Kỹ năng riêng") ---

func _build_skills(profile: Dictionary) -> void:
	var party := _party()
	var kit: Dictionary = party.get_skill_kit(_character_id)
	var element: Dictionary = party.ELEMENTS[profile["element"]]
	var scale: float = float(profile["attack_damage"]) / party.BASE_ATTACK
	if _character_id == party.PROTAGONIST_ID or kit.has("q"):
		_build_skill_page(kit, scale, element["color"])
		return
	_skill_block("E", kit["e"], scale, element["color"], 0.0)
	if kit.has("passive"):
		# Có bị động thì xếp sít lại, bỏ dòng ghi chú cuối để đủ chỗ.
		_skill_block("R", kit["r"], scale, element["color"], 110.0)
		var passive: Dictionary = kit["passive"]
		var title := _label("Bị động · " + str(passive["name"]), 12, GOLD)
		title.name = "SkillP_Name"
		title.position = Vector2(0, 222)
		_left.add_child(title)
		var desc := _label(str(passive["desc"]), 9, MUTED)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.position = Vector2(0, 242)
		desc.size = Vector2(186, 68)
		_left.add_child(desc)
		return
	_skill_block("R", kit["r"], scale, element["color"], 132.0)
	var note := _label("Sát thương kỹ năng tăng theo cấp, cung mệnh và vũ khí.", 8, MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.position = Vector2(0, 278)
	note.size = Vector2(186, 26)
	_left.add_child(note)

# (2026-12-26) Người có chiêu Q: ba chiêu và bị động dài hơn cột nên cuộn được.
func _build_skill_page(kit: Dictionary, scale: float, color: Color) -> void:
	var column := _left
	var scroll := ScrollContainer.new()
	scroll.name = "SkillScroll"
	scroll.size = Vector2(200, 312)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var page := Control.new()
	scroll.add_child(page)
	_left = page # các hàm dưới vẽ vào trang cuộn
	_skill_block("E", kit["e"], scale, color, 0.0)
	_skill_block("R", kit["r"], scale, color, 142.0)
	var y := 284.0
	if kit.has("q"):
		_skill_block("Q", kit["q"], scale, color, y)
	else:
		var moon := get_tree().get_first_node_in_group("moon_forest")
		var has_it: bool = moon != null and bool(moon.call("has_skill"))
		_skill_block("Q", {"kind": "luu_anh", "name": "Lưu Ảnh" if has_it else "Lưu Ảnh (chưa mở)", "damage": 0.0, "heal": 0.35, "cooldown": 60.0,
			"desc": "Hồi 35% máu tối đa. Chỉ dùng được khi nhân vật chính ra sân." + ("" if has_it else " Mở khóa: xong nhiệm vụ \"Đài Đá Đón Trăng\" ở Rừng Nguyệt Ảnh.")}, scale, color if has_it else MUTED, y)
	y += 142.0
	if kit.has("passive"):
		var title := _label("Bị động · " + str(kit["passive"]["name"]), 12, GOLD)
		title.name = "SkillP_Name"
		title.position = Vector2(0, y)
		_left.add_child(title)
		var desc := _label(str(kit["passive"]["desc"]), 9, MUTED)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.position = Vector2(0, y + 20)
		desc.size = Vector2(186, 68)
		_left.add_child(desc)
		y += 92.0
	page.custom_minimum_size = Vector2(186, y)
	_left = column

func _skill_block(slot: String, spec: Dictionary, scale: float, color: Color, y: float) -> void:
	var badge := Panel.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.position = Vector2(0, y)
	badge.size = Vector2(24, 24)
	badge.add_theme_stylebox_override("panel", _box(Color(color, 0.3), color, 5))
	_left.add_child(badge)
	var key := _label(slot, 12, TEXT)
	key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key.size = badge.size
	badge.add_child(key)
	var name_label := _label(str(spec["name"]), 14, TEXT)
	name_label.name = "Skill%s_Name" % slot
	name_label.clip_text = true
	name_label.position = Vector2(30, y + 2)
	name_label.size = Vector2(156, 22)
	_left.add_child(name_label)

	var damage := float(spec["damage"]) * scale
	var row := ["Sát thương", str(roundi(damage))]
	match str(spec["kind"]):
		"shield":
			row = ["Hiệu ứng", "Giảm %d%% ST, %ds" % [roundi(float(spec["reduction"]) * 100.0), roundi(float(spec["duration"]))]]
		"heal":
			row = ["Hồi máu", "%d%% cả đội" % roundi(float(spec["heal"]) * 100.0)]
		"flurry":
			row[1] = "%d × %d + %d" % [roundi(damage), int(spec["ticks"]), roundi(float(spec["final_damage"]) * scale)]
		"hymn":
			row[1] += ", hồi %d%%" % roundi(float(spec["heal"]) * 100.0)
		"sword_heart":
			row = ["Sóng kiếm", "%d, trong %ds" % [roundi(damage), roundi(float(spec["duration"]))]]
		"sanctuary":
			row = ["Hồi máu", "%d%% mỗi giây, %ds" % [roundi(float(spec["heal"]) * 100.0), roundi(float(spec["duration"]))]]
		"luu_anh":
			row = ["Hồi máu", "%d%%" % roundi(float(spec["heal"]) * 100.0)]
		"fan":
			row[1] = "%d × %d mũi" % [roundi(damage), int(spec["count"])]
		"cyclone":
			row[1] = "%d × %d đợt" % [roundi(damage), int(spec["ticks"])]
		"charge_line":
			row[1] = "%d – %d" % [roundi(damage), roundi(float(spec["max_damage"]) * scale)]
	if spec.has("burn_dps"):
		row[1] += " + đốt %d/s" % roundi(float(spec["burn_dps"]) * scale)
	_stat_row(row[0], row[1], y + 30)
	if spec.has("cost"):
		_stat_row("Hồi chiêu / NL", "%ds / %d" % [roundi(float(spec["cooldown"])), roundi(float(spec["cost"]))], y + 51)
	else:
		_stat_row("Hồi chiêu", "%ds" % roundi(float(spec["cooldown"])), y + 51)
	var desc := _label(str(spec["desc"]), 9, MUTED)
	desc.name = "Skill%s_Desc" % slot
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.position = Vector2(0, y + 74)
	desc.size = Vector2(186, 48)
	_left.add_child(desc)

func _status_bar(text: String, color: Color) -> void:
	var bar := Panel.new()
	bar.name = "StatusBar"
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.position = Vector2(0, 278)
	bar.size = Vector2(186, 26)
	bar.add_theme_stylebox_override("panel", _box(color, Color(0, 0, 0, 0), 4))
	_left.add_child(bar)
	var label := _label(text, 10, TEXT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size = bar.size
	bar.add_child(label)

# --- Tiện ích ---

# Ảnh đầu cắt tròn (Panel bo tròn, cắt con theo hình của nó).
func _avatar_circle(character_id: StringName, side: float) -> Panel:
	var circle := Panel.new()
	circle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	circle.size = Vector2(side, side)
	circle.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	circle.add_theme_stylebox_override("panel", _box(Color.WHITE, Color(0, 0, 0, 0), int(side / 2.0)))
	var head := TextureRect.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	head.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	head.size = circle.size
	var profile: Dictionary = _party().get_profile(character_id)
	if character_id == _party().PROTAGONIST_ID:
		head.texture = PROTAGONIST_PORTRAIT
	elif not str(profile.get("portrait", "")).is_empty():
		head.texture = load(str(profile["portrait"])) as Texture2D
	else:
		var own_sheet := str(profile.get("sprite_sheet", ""))
		head.texture = _sheet_region(own_sheet if not own_sheet.is_empty() else DEFAULT_SHEET, AVATAR_REGION)
		head.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if own_sheet.is_empty():
			head.self_modulate = Color(profile["color"]).lerp(Color.WHITE, 0.35)
	circle.add_child(head)
	return circle

func _sheet_region(sheet_path: String, region: Rect2) -> Texture2D:
	var key := "%s#%s" % [sheet_path, region]
	if not _avatars.has(key):
		var atlas := AtlasTexture.new()
		atlas.atlas = load(sheet_path) as Texture2D
		atlas.region = region
		_avatars[key] = atlas
	return _avatars[key]

func _clear(container: Node) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()

func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.05, 0.8))
	label.add_theme_constant_override("outline_size", 2)
	return label

func _bar(fill_color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.1, 0.06, 0.05, 0.9)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = fill_color
	bar.add_theme_stylebox_override("background", bar_bg)
	bar.add_theme_stylebox_override("fill", bar_fill)
	return bar

func _pill(text: String, at: Vector2, button_size: Vector2) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.position = at
	button.size = button_size
	button.add_theme_font_size_override("font_size", 11)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, Color(0.16, 0.09, 0.06))
	button.add_theme_color_override("font_disabled_color", Color(0.16, 0.09, 0.06, 0.5))
	var radius := 0 # Kiểu pixel: nút góc vuông.
	button.add_theme_stylebox_override("normal", _box(TEXT, ACCENT, radius))
	button.add_theme_stylebox_override("hover", _box(Color(1.0, 0.93, 0.8), ACCENT, radius))
	button.add_theme_stylebox_override("pressed", _box(ACCENT, ACCENT, radius))
	button.add_theme_stylebox_override("disabled", _box(Color(TEXT, 0.35), Color(0, 0, 0, 0), radius))
	return button

func _box(bg: Color, border: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1 if border.a > 0.0 else 0)
	# Kiểu pixel: góc vuông, chỉ hình tròn (bán kính lớn) giữ tròn; không khử răng cưa.
	style.set_corner_radius_all(radius if radius >= 12 else 0)
	style.anti_aliasing = false
	return style
