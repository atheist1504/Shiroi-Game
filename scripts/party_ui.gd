extends Node

# Giao diện tổ đội: dải trạng thái luôn hiện ở góc trái dưới và bảng chọn đội mở bằng phím P.
# Bảng gồm 2 trang: đội hình (3 thẻ đứng) và chọn thành viên (lưới nhân vật đã có),
# dùng tông xanh của bảng Hệ thống (system_menu.gd).

const PAUSE_MENU_SCRIPT := preload("res://scripts/pause_menu.gd")
const GOLD_COLOR := Color(1.0, 0.85, 0.35)
const NORMAL_COLOR := Color(0.88, 0.9, 0.95)
const MUTED_COLOR := Color(0.62, 0.66, 0.74)
const HUD_REFRESH_SECONDS := 0.2
const HUD_SCALE := 0.75 # (2026-12-27, chủ dự án) thu nhỏ cả ba thẻ và ô chiêu cho đỡ chiếm màn hình
# Ảnh đại diện: cắt phần đầu ở khung đầu (nhìn thẳng) của hình đi bộ 160x170.
const DEFAULT_SHEET := "res://assets/player/shiroi_walk_sheet.png"
const AVATAR_REGION := Rect2(36, 6, 88, 88)
# Nguyên khung đầu (nhìn thẳng) cho thẻ đứng.
const FULL_BODY_REGION := Rect2(0, 0, 160, 170)
const AVATAR_SIZE := 24
const PROTAGONIST_PORTRAIT: Texture2D = preload("res://assets/player/shiroi_portrait.png")
const CHARACTER_ART: Texture2D = preload("res://assets/player/shiroi_character.png")
const UI_ICON := preload("res://scripts/ui_icon.gd")
const FANTASY_FRAME := preload("res://scripts/fantasy_frame.gd")
const CARD_BG := Color(0.07, 0.06, 0.08, 0.84)
const CARD_HP_COLOR := Color(0.86, 0.27, 0.33)

# (2026-12-21) Bảng chiếm cả màn hình, chữ nằm thẳng trên nền: nền đục hẳn để thông báo phía sau không lộ qua.
const BACKDROP := Color(FANTASY_FRAME.UI_BACKDROP, 1.0)
const PANEL_BG := FANTASY_FRAME.UI_PANEL
const BAND_BG := FANTASY_FRAME.UI_BAND
const ACCENT := FANTASY_FRAME.UI_ACCENT
const LINE := FANTASY_FRAME.UI_LINE
const TEXT := FANTASY_FRAME.UI_TEXT
const MUTED_TEXT := FANTASY_FRAME.UI_MUTED
const CARD_SIZE := Vector2(150, 262)
const TILE_SIZE := Vector2(76, 100)
const ROSTER_COLUMNS := 7

var _avatars: Dictionary = {} # đường dẫn hình -> AtlasTexture

var _modal_layer: CanvasLayer
var _hud_rows: VBoxContainer
var _title_label: Label
var _team_page: Control
var _roster_page: Control
var _party_list: HBoxContainer
var _roster_list: GridContainer
var _roster_empty: Label
var _hud_timer: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_hud()
	_build_modal()
	_party().party_changed.connect(_refresh_all.call_deferred)
	get_node("/root/GachaManager").roster_changed.connect(_refresh_all.call_deferred)
	_refresh_all()

func _process(delta: float) -> void:
	_hud_timer -= delta
	if _hud_timer <= 0.0:
		_hud_timer = HUD_REFRESH_SECONDS
		_refresh_hud()

func _unhandled_input(event: InputEvent) -> void:
	if not is_open():
		if event.is_action_pressed("open_party") and not get_tree().paused:
			set_party_visible(true)
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause_game") and _roster_page.visible:
		_show_roster_page(false)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause_game") or event.is_action_pressed("open_party"):
		set_party_visible(false)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey:
		get_viewport().set_input_as_handled()

func is_open() -> bool:
	return _modal_layer.visible

func set_party_visible(is_visible_now: bool) -> void:
	_modal_layer.visible = is_visible_now
	get_tree().paused = is_visible_now
	if is_visible_now:
		_show_roster_page(false)
		_refresh_all()

func _party() -> Node:
	return get_node("/root/PartyManager")

func _build_hud() -> void:
	var hud_layer := CanvasLayer.new()
	hud_layer.layer = 1
	add_child(hud_layer)
	# Thẻ xếp từ dưới lên, sát góc trái dưới.
	_hud_rows = VBoxContainer.new()
	_hud_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_rows.anchor_top = 1.0
	_hud_rows.anchor_bottom = 1.0
	_hud_rows.offset_left = 8
	_hud_rows.offset_bottom = -8
	_hud_rows.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hud_rows.alignment = BoxContainer.ALIGNMENT_END
	_hud_rows.add_theme_constant_override("separation", 3)
	hud_layer.add_child(_hud_rows)
	_hud_rows.scale = Vector2(HUD_SCALE, HUD_SCALE)
	# Thu về góc dưới trái dù đội có mấy người.
	_hud_rows.resized.connect(func() -> void: _hud_rows.pivot_offset = Vector2(0, _hud_rows.size.y))

func _build_modal() -> void:
	_modal_layer = CanvasLayer.new()
	_modal_layer.layer = 92
	_modal_layer.visible = false
	add_child(_modal_layer)
	var backdrop := ColorRect.new()
	backdrop.color = BACKDROP
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_layer.add_child(backdrop)

	# Tiêu đề, đường kẻ và nút đóng giống bảng Hệ thống.
	var title_icon: Control = UI_ICON.new()
	title_icon.set("kind", &"party")
	title_icon.position = Vector2(16, 11)
	title_icon.size = Vector2(18, 18)
	_modal_layer.add_child(title_icon)
	_title_label = _outlined_label(13, TEXT)
	_title_label.position = Vector2(40, 9)
	_modal_layer.add_child(_title_label)
	var top_line := ColorRect.new()
	top_line.color = LINE
	top_line.position = Vector2(16, 34)
	top_line.size = Vector2(608, 1)
	_modal_layer.add_child(top_line)
	var close := Button.new()
	close.name = "CloseButton"
	close.focus_mode = Control.FOCUS_NONE
	close.position = Vector2(600, 10)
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
	close.pressed.connect(set_party_visible.bind(false))
	_modal_layer.add_child(close)

	# Trang đội hình: 3 thẻ đứng.
	_team_page = Control.new()
	_team_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_team_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modal_layer.add_child(_team_page)
	_party_list = HBoxContainer.new()
	_party_list.position = Vector2(70, 44)
	_party_list.add_theme_constant_override("separation", 25)
	_team_page.add_child(_party_list)
	var hint := _outlined_label(8, MUTED_TEXT)
	hint.text = "Phím 1/2/3 đổi người; đánh rồi đổi sang nguyên tố khác trong %d giây để phối hợp.\nNgười không ở trong đội tự làm việc theo nghề (cần có Kho chứa)." % int(_party().COMBO_WINDOW)
	hint.position = Vector2(20, 318)
	_team_page.add_child(hint)
	var edit_button := _pill_button("Đổi đội hình", Vector2(504, 318), Vector2(116, 26))
	edit_button.name = "EditButton"
	edit_button.pressed.connect(_show_roster_page.bind(true))
	_team_page.add_child(edit_button)

	# Trang chọn thành viên: lưới nhân vật đã có.
	_roster_page = Control.new()
	_roster_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_roster_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_roster_page.visible = false
	_modal_layer.add_child(_roster_page)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(20, 46)
	scroll.size = Vector2(608, 262)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_roster_page.add_child(scroll)
	_roster_list = GridContainer.new()
	_roster_list.columns = ROSTER_COLUMNS
	_roster_list.add_theme_constant_override("h_separation", 10)
	_roster_list.add_theme_constant_override("v_separation", 10)
	scroll.add_child(_roster_list)
	_roster_empty = _outlined_label(10, MUTED_TEXT)
	_roster_empty.text = "Chưa có nhân vật nào khác. Hãy triệu hồi thêm."
	_roster_empty.position = Vector2(20, 46 + TILE_SIZE.y + 14)
	_roster_page.add_child(_roster_empty)
	var roster_hint := _outlined_label(8, MUTED_TEXT)
	roster_hint.text = "Bấm nhân vật để thêm vào hoặc rút khỏi đội (tối đa %d).\nNhân vật chính luôn ở ô 1." % _party().MAX_PARTY_SIZE
	roster_hint.position = Vector2(20, 318)
	_roster_page.add_child(roster_hint)
	var done_button := _pill_button("Xong", Vector2(504, 318), Vector2(116, 26))
	done_button.name = "DoneButton"
	done_button.pressed.connect(_show_roster_page.bind(false))
	_roster_page.add_child(done_button)
	_show_roster_page(false)

func _show_roster_page(show_roster: bool) -> void:
	_team_page.visible = not show_roster
	_roster_page.visible = show_roster
	_title_label.text = "Tổ đội · Chọn thành viên" if show_roster else "Tổ đội"

func _refresh_all() -> void:
	_refresh_hud()
	if is_open():
		_refresh_modal()

func _refresh_hud() -> void:
	var party_ids: Array[StringName] = _party().get_party()
	while _hud_rows.get_child_count() > party_ids.size():
		var extra := _hud_rows.get_child(_hud_rows.get_child_count() - 1)
		_hud_rows.remove_child(extra)
		extra.queue_free()
	while _hud_rows.get_child_count() < party_ids.size():
		_hud_rows.add_child(_make_hud_row())
	for slot in party_ids.size():
		_update_hud_row(_hud_rows.get_child(slot), slot, party_ids[slot])

# Thẻ thành viên (2026-12-08, gộp khung trạng thái cũ vào đây): ô ảnh khung gỗ (số ô ở góc), tên, cấp,
# ba thanh dài bằng nhau máu / thể lực / năng lượng, mỗi thanh có số phía sau; bên phải
# hai ô kỹ năng tròn E/R có icon, đang hồi thì phủ tối và hiện số giây, R thiếu năng lượng thì phủ tối.
const SKILL_SLOT_TEXTURE: Texture2D = preload("res://assets/ui/skill_slot.png")
const SKILL_SHADE_TEXTURE: Texture2D = preload("res://assets/ui/skill_shade.png")
const SKILL_ICON_DIR := "res://assets/ui/skills/"
const CARD_STAMINA_COLOR := Color(0.36, 0.74, 0.3)
const CARD_ENERGY_COLOR := Color(0.25, 0.62, 0.86)
const CARD_ENERGY_FULL_COLOR := Color(0.42, 0.86, 0.98)
const CARD_AVATAR := 24.0
const CARD_NUMBER_WIDTH := 25.0

func _make_hud_row() -> Control:
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 2)
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.custom_minimum_size = Vector2(110, 0)
	line.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)

	# Ô ảnh khung gỗ như khung HUD.
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(CARD_AVATAR, CARD_AVATAR)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.size_flags_vertical = Control.SIZE_SHRINK_END # ngang hàng 3 thanh, dưới dòng tên
	var frame_style: StyleBox = FANTASY_FRAME.new()
	frame_style.set_content_margin_all(2)
	frame.add_theme_stylebox_override("panel", frame_style)
	row.add_child(frame)
	var clip := Control.new()
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(clip)
	var avatar := TextureRect.new()
	avatar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	avatar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(avatar)
	var badge := _outlined_label(7, Color.WHITE)
	badge.position = Vector2(0, CARD_AVATAR - 17)
	clip.add_child(badge)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 1)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(info)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 4)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(top)
	var name_label := _outlined_label(7, NORMAL_COLOR)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	top.add_child(name_label)
	var level_label := _outlined_label(6, GOLD_COLOR)
	top.add_child(level_label)
	# Hàng chữ số cao hơn nét chữ: chồng hàng 3 điểm cho thẻ gọn (2026-12-08, chủ dự án thấy thẻ to).
	info.add_theme_constant_override("separation", -2)
	var hp := _stat_row(info, CARD_HP_COLOR)
	var stamina := _stat_row(info, CARD_STAMINA_COLOR)
	var energy := _stat_row(info, CARD_ENERGY_COLOR)

	var skills := HBoxContainer.new()
	skills.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skills.add_theme_constant_override("separation", 1)
	skills.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(skills)
	var e := _skill_slot("E", &"skill_e")
	var r := _skill_slot("R", &"skill_r")
	skills.add_child(e["root"])
	skills.add_child(r["root"])
	# (2026-12-21) Ô Q: kỹ năng vùng Lưu Ảnh (moon_forest.gd), hiện khi đã nhận.
	var q := _skill_slot("Q", &"skill_q")
	q["root"].visible = false
	skills.add_child(q["root"])

	line.set_meta("parts", {"card": card, "avatar": avatar, "badge": badge, "name": name_label, "level": level_label, "bar": hp[0], "hp": hp[1], "stamina": stamina[0], "stamina_text": stamina[1], "energy": energy[0], "energy_text": energy[1], "e": e, "r": r, "q": q})
	# Dải HUD thu nhỏ theo số lẻ: lọc mịn riêng cho chữ để không mất nét.
	for label in line.find_children("*", "Label", true, false):
		(label as Label).texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	return line

# Một hàng chỉ số: thanh co giãn + số rộng cố định, nên ba thanh trong thẻ dài bằng nhau.
func _stat_row(parent: Control, color: Color) -> Array:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	var bar := _bar(color)
	bar.custom_minimum_size = Vector2(0, 2)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)
	var label := _outlined_label(6, MUTED_COLOR)
	label.custom_minimum_size = Vector2(CARD_NUMBER_WIDTH, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(label)
	return [bar, label]

# (2026-12-20) Chữ phím trên ô lấy theo phím đang gán (đổi được trong Cài đặt, pause_menu.gd).
func _skill_slot(key: String, action: StringName) -> Dictionary:
	var root := Control.new()
	root.custom_minimum_size = SKILL_SLOT_TEXTURE.get_size()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := TextureRect.new()
	bg.texture = SKILL_SLOT_TEXTURE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	var icon := TextureRect.new()
	icon.position = Vector2(5, 5)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(icon)
	var shade := TextureRect.new()
	shade.texture = SKILL_SHADE_TEXTURE
	shade.visible = false
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	var cd := _outlined_label(8, Color(1.0, 0.9, 0.5))
	cd.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cd.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	root.add_child(cd)
	var key_label := _outlined_label(7, Color(0.96, 0.9, 0.78))
	key_label.text = key
	key_label.position = Vector2(19, 13)
	root.add_child(key_label)
	return {"icon": icon, "shade": shade, "cd": cd, "root": root, "key": key_label, "action": action, "default": key}

func _update_skill_slot(slot: Dictionary, spec: Dictionary, cooldown: float, blocked: bool) -> void:
	var path := SKILL_ICON_DIR + str(spec.get("fx", "")) + ".png"
	(slot["icon"] as TextureRect).texture = load(path) if ResourceLoader.exists(path) else null
	(slot["shade"] as Control).visible = cooldown > 0.0 or blocked
	(slot["cd"] as Label).text = "%d" % ceili(cooldown) if cooldown > 0.0 else ""
	var bound: Key = PAUSE_MENU_SCRIPT.bound_key(slot["action"])
	(slot["key"] as Label).text = OS.get_keycode_string(bound) if bound != KEY_NONE else str(slot["default"])

func _update_hud_row(line: Node, slot: int, character_id: StringName) -> void:
	var party := _party()
	var profile: Dictionary = party.get_profile(character_id)
	var status: Dictionary = party.get_member_status(character_id)
	var is_active: bool = slot == party.get_active_slot()
	var fallen := float(status["hp"]) <= 0.0
	var parts: Dictionary = line.get_meta("parts")

	# Khung pixel chung của HUD (fantasy_frame.gd): người ra sân dải gỗ sáng, người khác gỗ thường.
	var card_style: StyleBox = FANTASY_FRAME.new()
	card_style.set("active", is_active)
	card_style.content_margin_left = 4
	card_style.content_margin_right = 5
	card_style.content_margin_top = 3
	card_style.content_margin_bottom = 4
	(parts["card"] as Control).add_theme_stylebox_override("panel", card_style)
	(line as CanvasItem).modulate = Color(1, 1, 1, 0.55) if fallen else Color.WHITE
	set_head(parts["avatar"] as TextureRect, character_id, profile)

	(parts["badge"] as Label).text = str(slot + 1)
	var name_label := parts["name"] as Label
	name_label.text = str(profile["name"])
	name_label.add_theme_color_override("font_color", GOLD_COLOR if is_active else NORMAL_COLOR)
	(parts["level"] as Label).text = "Cấp %d" % party.get_level(character_id)
	# (2026-12-20) Người ra sân đang no bụng (Bánh mật hoa): nhãn "No" màu mật ong đè góc trên ảnh đại diện.
	var avatar := (parts["avatar"] as Control).get_parent() as Control # khung cắt ảnh (ảnh đại diện bị dời để lấy mặt)
	var fed_tag := avatar.get_node_or_null("FedTag") as Label
	if not fed_tag:
		fed_tag = _outlined_label(7, Color(1.0, 0.8, 0.3))
		fed_tag.name = "FedTag"
		fed_tag.text = "No"
		fed_tag.position = Vector2(1, -1)
		avatar.add_child(fed_tag)
	var inventory := get_node_or_null("/root/InventoryManager")
	fed_tag.visible = is_active and inventory != null and inventory.has_method("fed_time_left") and float(inventory.call("fed_time_left")) > 0.0
	var bar := parts["bar"] as ProgressBar
	bar.max_value = float(status["max_hp"])
	bar.value = float(status["hp"])
	(parts["hp"] as Label).text = _health_text(status)
	var stamina := parts["stamina"] as ProgressBar
	stamina.max_value = float(status["max_stamina"])
	stamina.value = float(status["stamina"])
	(parts["stamina_text"] as Label).text = "%d/%d" % [floori(stamina.value), roundi(stamina.max_value)]
	var energy := parts["energy"] as ProgressBar
	energy.max_value = 100.0
	energy.value = float(status["energy"])
	(parts["energy_text"] as Label).text = "%d/%d" % [floori(energy.value), roundi(energy.max_value)]
	(energy.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = CARD_ENERGY_FULL_COLOR if energy.value >= energy.max_value else CARD_ENERGY_COLOR

	var kit: Dictionary = party.get_skill_kit(character_id)
	var r_spec: Dictionary = kit["r"]
	_update_skill_slot(parts["e"], kit["e"], float(status["e_cd"]), fallen)
	_update_skill_slot(parts["r"], r_spec, float(status["r_cd"]), fallen or float(status["energy"]) < float(r_spec.get("cost", 100.0)))
	var moon := get_tree().get_first_node_in_group("moon_forest")
	# (2026-12-26) Ô Q: Lưu Ảnh của nhân vật chính, hoặc chiêu Q của nhân vật đặc biệt. Người khác không có.
	var is_hero: bool = character_id == party.PROTAGONIST_ID
	# (2026-12-27, chủ dự án) Hiện cả khi người đó không ra sân.
	var show_q: bool = kit.has("q") or (is_hero and moon != null and bool(moon.call("has_skill")))
	(parts["q"]["root"] as Control).visible = show_q
	if show_q and not is_hero:
		_update_skill_slot(parts["q"], kit["q"], float(status["q_cd"]), fallen)
	elif show_q:
		_update_skill_slot(parts["q"], {"fx": "luu_anh"}, float(moon.call("cooldown_left")), fallen)

# Ảnh đầu: nhân vật chính dùng chân dung riêng (2026-11-17), người khác cắt từ hình đi bộ.
func set_head(avatar: TextureRect, character_id: StringName, profile: Dictionary) -> void:
	if character_id == _party().PROTAGONIST_ID:
		avatar.texture = PROTAGONIST_PORTRAIT
		avatar.self_modulate = Color.WHITE
		return
	# Nhân vật có ảnh đầu riêng (Tiểu Mộng, 2026-11-25).
	if not str(profile.get("portrait", "")).is_empty():
		avatar.texture = load(str(profile["portrait"])) as Texture2D
		avatar.self_modulate = Color.WHITE
		return
	var own_sheet := str(profile.get("sprite_sheet", ""))
	avatar.texture = _sheet_region(own_sheet if not own_sheet.is_empty() else DEFAULT_SHEET, AVATAR_REGION)
	avatar.self_modulate = _sheet_tint(profile)

# Nhân vật chưa có hình riêng mượn hình nhân vật chính, nhuộm theo màu của họ.
func _sheet_tint(profile: Dictionary) -> Color:
	if not str(profile.get("sprite_sheet", "")).is_empty():
		return Color.WHITE
	var tint: Color = profile["color"]
	return tint.lerp(Color.WHITE, 0.35)

func _sheet_region(sheet_path: String, region: Rect2) -> Texture2D:
	var key := "%s#%s" % [sheet_path, region]
	if not _avatars.has(key):
		var atlas := AtlasTexture.new()
		atlas.atlas = load(sheet_path) as Texture2D
		atlas.region = region
		_avatars[key] = atlas
	return _avatars[key]

func _outlined_label(font_size: int, color: Color) -> Label:
	var label := _label("", font_size, color)
	label.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.05, 0.8))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _health_text(status: Dictionary) -> String:
	if float(status["hp"]) <= 0.0:
		return "gục %ds" % ceili(float(status["revive"]))
	# Máu lẻ (97,2) làm tròn lên thành 98/97, nên chặn ở máu tối đa đã làm tròn.
	var max_shown := roundi(float(status["max_hp"]))
	return "%d/%d" % [mini(ceili(float(status["hp"])), max_shown), max_shown]

func _level_text(character_id: StringName) -> String:
	var party := _party()
	var level: int = party.get_level(character_id)
	if level >= party.MAX_LEVEL:
		return "Cấp %d (tối đa)" % level
	return "Cấp %d (%d/%d KN)" % [level, party.get_xp(character_id), party.xp_to_next(level)]

func _refresh_modal() -> void:
	var party := _party()
	var party_ids: Array[StringName] = party.get_party()
	_clear_children(_party_list)
	for slot in party.MAX_PARTY_SIZE:
		_party_list.add_child(_make_team_card(slot, party_ids[slot] if slot < party_ids.size() else &""))
	_clear_children(_roster_list)
	_roster_list.add_child(_make_roster_tile(party.PROTAGONIST_ID, party_ids))
	var gacha := get_node("/root/GachaManager")
	var owned_count := 0
	for character in gacha.get_all_characters():
		if gacha.is_owned(character["id"]):
			owned_count += 1
			_roster_list.add_child(_make_roster_tile(character["id"], party_ids))
	_roster_empty.visible = owned_count == 0

# Thẻ đứng ở trang đội hình: số ô mờ phía sau, hình nhân vật, nguyên tố, cấp to, tên, KN và máu.
func _make_team_card(slot: int, character_id: StringName) -> Button:
	var party := _party()
	var card := Button.new()
	card.focus_mode = Control.FOCUS_NONE
	card.custom_minimum_size = CARD_SIZE
	card.clip_contents = true
	# Ô trống mở trang chọn thành viên; thẻ có người mở bảng Nhân vật của người đó (2026-12-01).
	if character_id == &"":
		card.pressed.connect(_show_roster_page.bind(true))
	else:
		card.pressed.connect(_open_character.bind(character_id))
	var ghost := _label(str(slot + 1), 110, Color(ACCENT, 0.09))
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ghost.position = Vector2(8, -22)
	card.add_child(ghost)

	if character_id == &"":
		card.tooltip_text = "Thêm thành viên"
		card.add_theme_stylebox_override("normal", _box(Color(PANEL_BG, 0.35), LINE, 10))
		card.add_theme_stylebox_override("hover", _box(Color(PANEL_BG, 0.7), ACCENT, 10))
		card.add_theme_stylebox_override("pressed", _box(Color(PANEL_BG, 0.7), ACCENT, 10))
		var plus := _outlined_label(34, Color(ACCENT, 0.8))
		plus.text = "+"
		plus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		plus.position = Vector2(0, 96)
		plus.size = Vector2(CARD_SIZE.x, 44)
		card.add_child(plus)
		var empty_text := _outlined_label(10, MUTED_TEXT)
		empty_text.text = "Ô trống"
		empty_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_text.position = Vector2(0, 142)
		empty_text.size = Vector2(CARD_SIZE.x, 16)
		card.add_child(empty_text)
		return card

	var profile: Dictionary = party.get_profile(character_id)
	var status: Dictionary = party.get_member_status(character_id)
	var element: Dictionary = party.ELEMENTS[profile["element"]]
	var is_active: bool = slot == party.get_active_slot()
	card.add_theme_stylebox_override("normal", _box(PANEL_BG, ACCENT if is_active else LINE, 10))
	card.add_theme_stylebox_override("hover", _box(PANEL_BG.lightened(0.08), ACCENT, 10))
	card.add_theme_stylebox_override("pressed", _box(PANEL_BG.lightened(0.08), ACCENT, 10))
	if float(status["hp"]) <= 0.0:
		card.modulate = Color(1, 1, 1, 0.55)
	card.tooltip_text = _describe(character_id)

	var art := TextureRect.new()
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var own_art: String = str(profile.get("art", ""))
	if character_id == party.PROTAGONIST_ID or not own_art.is_empty():
		# Ảnh toàn thân riêng: mọi nhân vật cùng một kiểu, phủ kín phần trên thẻ.
		art.texture = CHARACTER_ART if character_id == party.PROTAGONIST_ID else load(own_art) as Texture2D
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.position = Vector2(1, 1)
		art.size = Vector2(CARD_SIZE.x - 2, CARD_SIZE.y - 60)
	else:
		var own_sheet := str(profile.get("sprite_sheet", ""))
		art.texture = _sheet_region(own_sheet if not own_sheet.is_empty() else DEFAULT_SHEET, FULL_BODY_REGION)
		art.self_modulate = _sheet_tint(profile)
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		art.position = Vector2(4, 26)
		art.size = Vector2(CARD_SIZE.x - 8, CARD_SIZE.y - 96)
	card.add_child(art)
	card.add_child(_element_badge(element, Vector2(CARD_SIZE.x - 26, 8), 18))
	if is_active:
		var on_field := _outlined_label(8, ACCENT)
		on_field.text = "▶ Trên sân"
		on_field.position = Vector2(10, 9)
		card.add_child(on_field)
	card.add_child(_make_weapon_button(character_id, profile))

	# Dải thông tin dưới: cấp, tên, KN, máu.
	var band := Panel.new()
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.position = Vector2(1, CARD_SIZE.y - 70)
	band.size = Vector2(CARD_SIZE.x - 2, 69)
	var band_style := StyleBoxFlat.new()
	band_style.bg_color = BAND_BG
	band_style.corner_radius_bottom_left = 9
	band_style.corner_radius_bottom_right = 9
	band.add_theme_stylebox_override("panel", band_style)
	card.add_child(band)
	var band_line := ColorRect.new()
	band_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band_line.color = element["color"]
	band_line.position = Vector2(12, 0)
	band_line.size = Vector2(band.size.x - 24, 1)
	band.add_child(band_line)
	var level: int = party.get_level(character_id)
	var level_small := _outlined_label(9, MUTED_TEXT)
	level_small.text = "Cấp"
	level_small.position = Vector2(10, 14)
	band.add_child(level_small)
	var level_big := _outlined_label(22, TEXT)
	level_big.text = str(level)
	level_big.position = Vector2(31, -1)
	band.add_child(level_big)
	var name_label := _outlined_label(10, GOLD_COLOR if is_active else TEXT)
	name_label.text = str(profile["name"])
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	name_label.clip_text = true
	name_label.position = Vector2(60, 9)
	name_label.size = Vector2(band.size.x - 70, 16)
	band.add_child(name_label)
	var is_max: bool = level >= party.MAX_LEVEL
	var xp_bar := _bar(ACCENT)
	xp_bar.position = Vector2(10, 33)
	xp_bar.size = Vector2(band.size.x - 20, 3)
	xp_bar.max_value = 1.0 if is_max else float(party.xp_to_next(level))
	xp_bar.value = 1.0 if is_max else float(party.get_xp(character_id))
	band.add_child(xp_bar)
	var xp_label := _outlined_label(7, MUTED_TEXT)
	xp_label.text = "KN tối đa" if is_max else "KN %d/%d" % [party.get_xp(character_id), party.xp_to_next(level)]
	xp_label.position = Vector2(10, 37)
	band.add_child(xp_label)
	var hp_bar := _bar(CARD_HP_COLOR)
	hp_bar.position = Vector2(10, 55)
	hp_bar.size = Vector2(band.size.x - 72, 4)
	hp_bar.max_value = float(status["max_hp"])
	hp_bar.value = float(status["hp"])
	band.add_child(hp_bar)
	var hp_label := _outlined_label(7, MUTED_TEXT)
	hp_label.text = _health_text(status)
	hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hp_label.position = Vector2(band.size.x - 72, 49)
	hp_label.size = Vector2(62, 14)
	band.add_child(hp_label)
	return card

# Ô ở trang chọn thành viên: ảnh đầu, nguyên tố, tên, cấp; ô đang trong đội có số ô và viền vàng.
func _make_roster_tile(character_id: StringName, party_ids: Array[StringName]) -> Button:
	var party := _party()
	var profile: Dictionary = party.get_profile(character_id)
	var element: Dictionary = party.ELEMENTS[profile["element"]]
	var slot := party_ids.find(character_id)
	var in_party := slot >= 0
	var tile := Button.new()
	tile.focus_mode = Control.FOCUS_NONE
	tile.custom_minimum_size = TILE_SIZE
	tile.clip_contents = true
	tile.tooltip_text = _describe(character_id)
	var border: Color = GOLD_COLOR if in_party else LINE
	tile.add_theme_stylebox_override("normal", _box(PANEL_BG, border, 8))
	tile.add_theme_stylebox_override("hover", _box(PANEL_BG.lightened(0.08), GOLD_COLOR if in_party else ACCENT, 8))
	tile.add_theme_stylebox_override("pressed", _box(PANEL_BG.lightened(0.08), ACCENT, 8))
	tile.add_theme_stylebox_override("disabled", _box(PANEL_BG, border, 8))

	var element_color: Color = element["color"]
	var art_bg := ColorRect.new()
	art_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_bg.color = Color(element_color.darkened(0.6), 0.55)
	art_bg.position = Vector2(2, 2)
	art_bg.size = Vector2(TILE_SIZE.x - 4, TILE_SIZE.x - 4)
	tile.add_child(art_bg)
	var art := TextureRect.new()
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.position = art_bg.position
	art.size = art_bg.size
	set_head(art, character_id, profile)
	if character_id == party.PROTAGONIST_ID:
		art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tile.add_child(art)
	tile.add_child(_element_badge(element, Vector2(4, 4), 14))
	if in_party:
		var badge := Panel.new()
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.position = Vector2(TILE_SIZE.x - 18, 3)
		badge.size = Vector2(15, 15)
		badge.add_theme_stylebox_override("panel", _box(Color(0.14, 0.09, 0.07, 0.95), GOLD_COLOR, 3))
		tile.add_child(badge)
		var number := _outlined_label(9, GOLD_COLOR)
		number.text = str(slot + 1)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		number.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		badge.add_child(number)

	var name_label := _outlined_label(8, TEXT)
	name_label.text = str(profile["name"])
	name_label.clip_text = true
	name_label.position = Vector2(5, TILE_SIZE.x - 2)
	name_label.size = Vector2(TILE_SIZE.x - 10, 12)
	tile.add_child(name_label)
	var level_label := _outlined_label(8, GOLD_COLOR)
	level_label.text = "Cấp %d" % party.get_level(character_id)
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	level_label.position = Vector2(5, TILE_SIZE.x + 10)
	level_label.size = Vector2(TILE_SIZE.x - 10, 12)
	tile.add_child(level_label)

	if character_id == party.PROTAGONIST_ID:
		tile.disabled = true
	elif in_party:
		tile.pressed.connect(func() -> void:
			if not _combat_locked():
				party.remove_member(character_id))
	elif party_ids.size() >= party.MAX_PARTY_SIZE:
		tile.disabled = true
		tile.modulate = Color(1, 1, 1, 0.5)
	else:
		tile.pressed.connect(func() -> void:
			if not _combat_locked():
				party.add_member(character_id))
	return tile

# (2026-12-01) Có quái gần thì báo và không cho đổi đội hình / vũ khí (PartyManager.combat_lock_reason).
func _combat_locked() -> bool:
	var reason: String = _party().combat_lock_reason()
	if reason.is_empty():
		return false
	var notif := get_node_or_null("/root/NotificationManager")
	if notif:
		notif.show_warning(reason)
	return true

# Huy hiệu nguyên tố: vòng tròn màu nguyên tố với chữ cái đầu tên nguyên tố.
func _element_badge(element: Dictionary, at: Vector2, side: float) -> Panel:
	var color: Color = element["color"]
	var badge := Panel.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.position = at
	badge.size = Vector2(side, side)
	badge.add_theme_stylebox_override("panel", _box(color.darkened(0.55), color, int(side / 2)))
	var letter := _outlined_label(int(side * 0.55), color.lightened(0.35))
	letter.text = str(element["name"]).left(1)
	letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	letter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	badge.add_child(letter)
	return badge

func _open_character(character_id: StringName) -> void:
	var character_ui := get_parent().get_node_or_null("CharacterUI")
	if not character_ui:
		return
	set_party_visible(false)
	character_ui.call("open", character_id, 0)

# (2026-12-01) Nút vũ khí trên thẻ đội hình: bấm mở danh sách vũ khí đúng loại trong túi đồ.
func _make_weapon_button(character_id: StringName, profile: Dictionary) -> Button:
	var inventory := get_node("/root/InventoryManager")
	var weapon_id: StringName = profile.get("weapon_id", &"")
	var type_name: String = inventory.WEAPON_TYPE_NAMES[profile["weapon_type"]]
	var button := Button.new()
	button.name = "WeaponButton"
	button.focus_mode = Control.FOCUS_NONE
	button.position = Vector2(8, CARD_SIZE.y - 94)
	button.size = Vector2(CARD_SIZE.x - 16, 20)
	button.add_theme_font_size_override("font_size", 8)
	button.clip_text = true
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.expand_icon = false
	if weapon_id != &"":
		var weapon_def = inventory.get_item_def(weapon_id)
		button.text = "%s (+%d)" % [weapon_def.name, int(inventory.get_weapon_info(weapon_id)["bonus"])]
		var refine := int(profile.get("weapon_refine", 0))
		if refine > 0:
			button.text += " · rèn +%d" % refine
		button.icon = weapon_def.icon
	else:
		button.text = "Chưa cầm %s" % type_name.to_lower()
	button.tooltip_text = "Vũ khí: chỉ dùng %s. Bấm để đổi." % type_name.to_lower()
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, GOLD_COLOR if weapon_id != &"" else MUTED_TEXT)
	button.add_theme_stylebox_override("normal", _box(Color(BAND_BG, 0.85), LINE, 6))
	button.add_theme_stylebox_override("hover", _box(BAND_BG, ACCENT, 6))
	button.add_theme_stylebox_override("pressed", _box(BAND_BG, ACCENT, 6))
	button.pressed.connect(func() -> void:
		if not _combat_locked():
			_open_weapon_menu(character_id, button))
	return button

func _open_weapon_menu(character_id: StringName, anchor: Control) -> void:
	var party := _party()
	var inventory := get_node("/root/InventoryManager")
	var menu := PopupMenu.new()
	menu.name = "WeaponMenu"
	menu.add_theme_font_size_override("font_size", 9)
	var choices: Array[StringName] = party.get_equippable_weapons(character_id)
	for weapon_id in choices:
		var weapon_def = inventory.get_item_def(weapon_id)
		menu.add_icon_item(weapon_def.icon, "%s (+%d)" % [weapon_def.name, int(inventory.get_weapon_info(weapon_id)["bonus"])])
	if choices.is_empty():
		menu.add_item("Túi đồ chưa có %s (chế ở bàn chế tạo)" % str(inventory.WEAPON_TYPE_NAMES[party.get_profile(character_id)["weapon_type"]]).to_lower())
		menu.set_item_disabled(0, true)
	var refine_index := -1
	if party.get_weapon(character_id) != &"":
		menu.add_separator()
		menu.add_item("Tháo vũ khí")
		# (2026-12-19) Rèn ô vũ khí: hiện giá, khóa kèm lý do nếu chưa rèn được.
		refine_index = menu.item_count
		menu.add_item(_refine_menu_text(character_id))
		var block: String = party.refine_block_reason(character_id)
		if not block.is_empty():
			menu.set_item_disabled(refine_index, true)
			menu.set_item_tooltip(refine_index, block)
	menu.index_pressed.connect(func(index: int) -> void:
		var reason: String
		if index == refine_index:
			reason = party.refine_weapon(character_id)
			if reason.is_empty():
				var done := get_node_or_null("/root/NotificationManager")
				if done:
					done.show_success("Rèn vũ khí lên +%d." % party.get_refine(character_id))
		else:
			reason = party.equip_weapon(character_id, choices[index]) if index < choices.size() else party.unequip_weapon(character_id)
		if not reason.is_empty():
			var notif := get_node_or_null("/root/NotificationManager")
			if notif:
				notif.show_warning(reason))
	menu.popup_hide.connect(menu.queue_free)
	_modal_layer.add_child(menu)
	menu.popup(Rect2i(Vector2i(anchor.get_screen_position() + Vector2(0, anchor.size.y)), Vector2i.ZERO))

func _refine_menu_text(character_id: StringName) -> String:
	var party := _party()
	var step: int = party.get_refine(character_id) + 1
	if step > party.REFINE_MAX:
		return "Rèn vũ khí: đã tối đa (+%d)" % party.REFINE_MAX
	var block: String = party.refine_block_reason(character_id)
	var cost: Dictionary = party.get_refine_cost(step)
	var inventory := get_node("/root/InventoryManager")
	var parts: Array[String] = ["%d vàng" % int(cost["gold"])]
	for item_id in cost["items"]:
		parts.append("%d %s" % [int(cost["items"][item_id]), inventory.get_item_def(item_id).name])
	var text := "Rèn lên +%d (+%d sát thương): %s" % [step, int(party.REFINE_DAMAGE_PER_STEP), ", ".join(parts)]
	return text + (" — " + block if not block.is_empty() else "")

func _describe(character_id: StringName) -> String:
	var party := _party()
	var profile: Dictionary = party.get_profile(character_id)
	var text := "%s (%s)" % [profile["name"], party.ELEMENTS[profile["element"]]["name"]]
	var job := str(profile.get("job_name", ""))
	return text + (" · " + job if not job.is_empty() else "")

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

func _bar(fill_color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.1, 0.06, 0.05, 0.9)
	bar_bg.anti_aliasing = false
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = fill_color
	bar_fill.anti_aliasing = false
	bar.add_theme_stylebox_override("background", bar_bg)
	bar.add_theme_stylebox_override("fill", bar_fill)
	return bar

# Nút bo tròn nền sáng, chữ màu nền bảng.
func _pill_button(text: String, at: Vector2, button_size: Vector2) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.position = at
	button.size = button_size
	button.add_theme_font_size_override("font_size", 11)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, Color(0.16, 0.09, 0.06))
	var radius := 0 # Kiểu pixel: nút góc vuông.
	button.add_theme_stylebox_override("normal", _box(TEXT, ACCENT, radius))
	button.add_theme_stylebox_override("hover", _box(Color(1.0, 0.93, 0.8), ACCENT, radius))
	button.add_theme_stylebox_override("pressed", _box(ACCENT, ACCENT, radius))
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
