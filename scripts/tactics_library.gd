extends CanvasLayer

# (2026-12-21) Thư viện chiến thuật, mở bằng phím H (chủ dự án; Triệu hồi chuyển sang T).
# Sổ tra cứu những gì người chơi đã gặp: hướng dẫn giải đố, các loại nền (tileset) đã đi qua, vật phẩm
# (cả vật phẩm nhiệm vụ) đã cầm, quái đã gặp kèm đòn đánh, nhân vật đã có (kỹ năng E/R), các kiểu vũ khí,
# công trình (giá xây, chỉ số từng cấp, giá nâng; hiện sẵn hết vì bảng Xây dựng cũng cho xem hết).
# Mục chưa gặp hiện "???". Ghi nhận khi gặp: cờ mảng WorldState (GROUNDS_FLAG, MONSTERS_FLAG, ITEMS_FLAG),
# câu đố dùng cờ `puzzles_seen` sẵn có. Không đổi cấu trúc save.
# Câu chữ mô tả lấy theo những gì source đang có (slime.gd, world_terrain.gd, các câu đố); tên tab, bố cục là
# giả định của Claude.

const FANTASY_FRAME := preload("res://scripts/fantasy_frame.gd")
const GOLD_COLOR := Color(1.0, 0.85, 0.35)
const NORMAL_COLOR := Color(0.88, 0.9, 0.95)
const MUTED_COLOR := Color(0.62, 0.66, 0.74)
const GROUNDS_FLAG: StringName = &"library_grounds"
const MONSTERS_FLAG: StringName = &"library_monsters"
const ITEMS_FLAG: StringName = &"library_items"
const MEET_RADIUS: float = 160.0
const SCAN_SECONDS: float = 0.5

const TABS := [["Câu đố", &"puzzles"], ["Địa hình", &"grounds"], ["Quái vật", &"monsters"], ["Vật phẩm", &"items"], ["Nhân vật", &"characters"], ["Vũ khí", &"weapons"], ["Công trình", &"buildings"]]

# Số theo enum Ground (world_terrain.gd).
const GROUNDS := [
	["Cỏ", "Nền đi lại khắp nơi. Câu đố đẩy đá trượt được trên cỏ."],
	["Rừng", "Nền rừng, có cây và tài nguyên gỗ, thảo dược."],
	["Đất", "Nền đất nện, nhiều ở Trại và lối đi."],
	["Đá", "Nền đá vùng Mỏ Đá."],
	["Đất gỉ", "Nền đỏ gỉ vùng Mỏ Sắt."],
	["Đất vàng", "Nền vùng Mỏ Vàng."],
	["Bùn", "Nền bùn ẩm."],
	["Cát", "Nền cát bờ biển."],
	["Phế tích", "Nền lát đá cũ của Tàn Tích. Có câu đố đẩy đá, trụ đá, phiến đá."],
	["Nước", "Không đi qua được. Suối hẹp một ô thì nhảy qua được (Space)."],
	["Vách đá", "Không đi qua được. Đứng sát mép vách, nhảy (Space) để qua."],
	["Vực", "Không đi qua được."],
	["Tuyết", "Nền tuyết."],
]

const TREE_GUIDE := "Không nhấn thu thập được, nhưng chém bằng kiếm, búa hoặc thương 3 nhát thì đổ. Cho ít gỗ: đổ 2 cây mới được 1 gỗ. Muốn nhiều gỗ thì tìm cây, gốc cây có chữ [F]. Cây đổ rồi sẽ mọc lại."

const MONSTERS := [
	{"id": &"slime", "name": "Slime", "stats": "Máu 60, sát thương 10", "skills": "Gồng (đổi màu cam) rồi lao vào. Rơi Gel, đôi khi Tinh thể Phong."},
	{"id": &"wolf", "name": "Sói", "stats": "Máu 80, sát thương 12", "skills": "Chạy nhanh, gồng rồi lao vào cắn. Theo bầy trong đêm đầu tiên; sau đó có vài con đi lẻ quanh rừng và phía nam. Rơi Nanh sói."},
	{"id": &"wolf_alpha", "name": "Sói đầu đàn", "stats": "", "skills": "Đi cùng bầy sói đêm đầu."},
	{"id": &"slime_boss", "name": "Thủ Lĩnh Slime", "stats": "", "skills": "Boss: nhún rồi đập đất."},
	{"id": &"slime_moss", "name": "Slime rêu", "stats": "Máu 90, sát thương 12", "skills": "Gồng rồi lao vào. Bờ biển tây nam. Rơi Thảo dược."},
	{"id": &"slime_moss_elite", "name": "Slime Rêu Tinh Anh", "stats": "Máu 360, sát thương 20", "skills": "Dậm đất (vòng đỏ báo trước, chạy ra ngoài vòng). Gồng rồi phun 8 bào tử ra mọi phía, trúng thì bị chậm."},
	{"id": &"slime_rock", "name": "Slime đá", "stats": "Máu 140, sát thương 16", "skills": "Gồng rồi lao vào. Phía đông. Rơi Quặng sắt."},
	{"id": &"slime_rock_elite", "name": "Slime Đá Tinh Anh", "stats": "Máu 520, sát thương 26", "skills": "Dậm đất, xong thì 6 mảnh đá văng ra xung quanh: ra khỏi vòng đỏ chưa chắc an toàn."},
	{"id": &"altar_guardian", "name": "Kẻ Canh Đài Đá", "stats": "Máu 320, sát thương 18", "skills": "Canh Đài đá đón trăng, không rời đài. Dậm đất vòng tròn."},
	{"id": &"spore_shroom", "name": "Nấm phun", "stats": "Máu 70, sát thương 8", "skills": "Giữ khoảng cách, gồng rồi phun bào tử bay chậm; trúng thì bị chậm. Áp sát để đánh."},
	{"id": &"night_bat", "name": "Dơi đêm", "stats": "Máu 40, sát thương 9", "skills": "Chỉ ra ban đêm. Lượn chữ chi khi bay tới rồi cắn."},
	{"id": &"rock_hog", "name": "Nhím đá", "stats": "Máu 170, sát thương 22", "skills": "Gồng có vạch báo hướng rồi lăn thẳng; đâm tường thì choáng lâu. Đứng trước tường rồi né để nó đâm."},
	{"id": &"hog_lord", "name": "Nhím Đá Chúa (boss)", "stats": "Máu 900, sát thương 30", "skills": "Lăn liên tiếp 3 lần, mỗi lần ngắm lại; tới gần thì dậm đất. Rơi 2 Vàng khối."},
	{"id": &"wolf_snow", "name": "Sói tuyết", "stats": "Máu 190, sát thương 24", "skills": "Rải rác trên núi băng phía bắc. Chạy rất nhanh, gồng rồi lao vào cắn. Rơi Nanh sói."},
	{"id": &"wolf_snow_alpha", "name": "Sói Tuyết Đầu Đàn (boss)", "stats": "Máu 1300, sát thương 34", "skills": "Giữ đỉnh núi tuyết. Lao thẳng 2 lần, gồng rồi phun 10 mảnh băng (trúng thì chậm); tới gần thì dậm đất. Rơi 3 Tinh ngân."},
]

const WEAPONS := [
	[&"sword", "Kiếm"], [&"hammer", "Búa"], [&"spear", "Thương"], [&"bow", "Cung"], [&"magic", "Pháp khí"],
]
const CHARACTER_UI := preload("res://scripts/character_ui.gd")
const BUILDING_PANEL := preload("res://scripts/building_panel.gd")

var _tab: StringName = &"puzzles"
var _tab_buttons: Dictionary = {}
var _entries: VBoxContainer
var _count_label: Label
var _scan_left: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 93
	visible = false
	add_to_group("tactics_library")
	add_to_group("esc_panels") # pause_menu.gd nhường Esc khi thư viện đang mở
	_build()

func is_panel_open() -> bool:
	return visible

func set_open(open: bool) -> void:
	visible = open
	get_tree().paused = open
	if open:
		_scan()
		show_tab(_tab)

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		if event.is_action_pressed("open_library") and not get_tree().paused:
			set_open(true)
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause_game") or event.is_action_pressed("open_library"):
		set_open(false)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey:
		get_viewport().set_input_as_handled() # không mở bảng khác chồng lên

# Ghi nhận những gì người chơi đang gặp (chạy cả khi bảng đóng).
func _process(delta: float) -> void:
	if get_tree().paused:
		return
	_scan_left -= delta
	if _scan_left <= 0.0:
		_scan_left = SCAN_SECONDS
		_scan()

func _world() -> Node:
	return get_node_or_null("/root/WorldState")

func _flag_list(flag: StringName) -> Array:
	var world := _world()
	var value: Variant = world.get_flag(flag, []) if world else []
	return value as Array if value is Array else []

func _add_to_flag(flag: StringName, values: Array) -> void:
	var world := _world()
	if not world or values.is_empty():
		return
	var list := _flag_list(flag).duplicate()
	var changed := false
	for value in values:
		if not list.has(value):
			list.append(value)
			changed = true
	if changed:
		world.set_flag(flag, list)

func _scan() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if not player:
		return
	var scene := get_tree().current_scene
	if scene:
		for node in scene.find_children("*", "", true, false):
			if node.has_method("get_ground_at"):
				var ground := int(node.get_ground_at(player.global_position))
				if ground >= 0:
					_add_to_flag(GROUNDS_FLAG, [ground])
				break
	var met: Array = []
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy is Node2D and (enemy as Node2D).visible and (enemy as Node2D).global_position.distance_to(player.global_position) <= MEET_RADIUS:
			met.append(str(enemy.get("enemy_id")))
	_add_to_flag(MONSTERS_FLAG, met)
	var inventory := get_node_or_null("/root/InventoryManager")
	if inventory:
		var held: Array = []
		for slot in inventory.get_all_slots():
			var item_id := str(slot.get("item_id", ""))
			if not item_id.is_empty() and int(slot.get("amount", 0)) > 0:
				held.append(item_id)
		_add_to_flag(ITEMS_FLAG, held)

func is_ground_known(ground: int) -> bool:
	return _flag_list(GROUNDS_FLAG).has(ground)

func is_monster_known(enemy_id: StringName) -> bool:
	return _flag_list(MONSTERS_FLAG).has(str(enemy_id))

func is_item_known(item_id: StringName) -> bool:
	return _flag_list(ITEMS_FLAG).has(str(item_id))

func get_tab() -> StringName:
	return _tab

func get_entry_count() -> int:
	return _entries.get_child_count()

func _build() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.03, 0.04, 0.08, 0.78)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(600, 320)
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
	header.add_child(_label("THƯ VIỆN CHIẾN THUẬT", 12, GOLD_COLOR))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	_count_label = _label("", 8, MUTED_COLOR)
	header.add_child(_count_label)
	var close := _button("Đóng")
	close.pressed.connect(func(): set_open(false))
	header.add_child(close)
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 8)
	root_box.add_child(columns)
	var tabs := VBoxContainer.new()
	tabs.custom_minimum_size = Vector2(90, 0)
	columns.add_child(tabs)
	for tab in TABS:
		var button := _button(tab[0])
		button.name = "Tab_%s" % str(tab[1])
		button.pressed.connect(show_tab.bind(tab[1]))
		tabs.add_child(button)
		_tab_buttons[tab[1]] = button
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	columns.add_child(scroll)
	_entries = VBoxContainer.new()
	_entries.name = "Entries"
	_entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_entries.add_theme_constant_override("separation", 6)
	scroll.add_child(_entries)

func show_tab(tab: StringName) -> void:
	_tab = tab
	for key in _tab_buttons:
		(_tab_buttons[key] as Button).modulate = Color(1.3, 1.2, 0.9) if key == tab else Color(1, 1, 1)
	for child in _entries.get_children():
		_entries.remove_child(child)
		child.queue_free()
	var known := 0
	var total := 0
	match tab:
		&"puzzles":
			for puzzle in get_tree().get_nodes_in_group("map_puzzles"):
				total += 1
				if bool(puzzle.call("is_seen")):
					known += 1
					var chest: Node = puzzle.call("get_chest") if puzzle.has_method("get_chest") else null
					var status := "đã giải" if bool(puzzle.call("is_solved")) else "chưa giải"
					if chest and bool(chest.call("is_opened")):
						status = "đã giải, đã mở rương"
					_add_entry("%s (%s)" % [puzzle.call("get_map_name"), status], str(puzzle.call("get_guide")) if puzzle.has_method("get_guide") else "")
				else:
					_add_locked()
		&"grounds":
			_add_entry("Cây không có chữ [F]", TREE_GUIDE) # hiện sẵn, không tính vào số nền đã gặp
			for i in GROUNDS.size():
				total += 1
				if is_ground_known(i):
					known += 1
					_add_entry(GROUNDS[i][0], GROUNDS[i][1])
				else:
					_add_locked()
		&"monsters":
			for monster in MONSTERS:
				total += 1
				if is_monster_known(monster["id"]):
					known += 1
					var body := str(monster["skills"])
					if not str(monster["stats"]).is_empty():
						body = "%s. %s" % [monster["stats"], body]
					_add_entry(monster["name"], body)
				else:
					_add_locked()
		&"items":
			var inventory := get_node_or_null("/root/InventoryManager")
			if inventory:
				for category in [ItemDefinition.Category.QUEST, ItemDefinition.Category.MATERIAL, ItemDefinition.Category.CONSUMABLE, ItemDefinition.Category.EQUIPMENT]:
					for item_id in inventory.get_item_ids_by_category(category):
						total += 1
						if is_item_known(item_id):
							known += 1
							var definition = inventory.get_item_def(item_id)
							var title: String = definition.name
							if category == ItemDefinition.Category.QUEST:
								title = "[Nhiệm vụ] " + title
							_add_entry(title, definition.description)
						else:
							_add_locked()
		&"characters":
			var party := get_node_or_null("/root/PartyManager")
			var gacha := get_node_or_null("/root/GachaManager")
			if party:
				var ids: Array = [party.PROTAGONIST_ID]
				if gacha:
					for character in gacha.get_all_characters():
						ids.append(character["id"])
				for character_id in ids:
					total += 1
					if character_id != party.PROTAGONIST_ID and not bool(gacha.is_owned(character_id)):
						_add_locked()
						continue
					known += 1
					var profile: Dictionary = party.get_profile(character_id)
					var element: Dictionary = party.ELEMENTS.get(profile.get("element", &"wind"), {})
					var kit: Dictionary = party.get_skill_kit(character_id)
					var body := "Hệ %s. E – %s: %s R – %s: %s" % [element.get("name", "?"), kit["e"]["name"], kit["e"]["desc"], kit["r"]["name"], kit["r"]["desc"]]
					var job := str(profile.get("job_name", ""))
					_add_entry(str(profile.get("name", "")) + (" – " + job if not job.is_empty() else ""), body)
		&"weapons":
			for weapon in WEAPONS:
				total += 1
				known += 1
				_add_entry(weapon[1], CHARACTER_UI.WEAPON_STYLE_TEXT.get(weapon[0], ""))
		&"buildings":
			var base := get_node("/root/BaseManager")
			for type_id in base.BUILDING_DEFINITIONS:
				total += 1
				known += 1
				_add_entry(base.get_definition(type_id).display_name, _building_text(base, type_id), BUILDING_PANEL.get_art(type_id))
	_count_label.text = "Đã biết %d/%d   " % [known, total]

# Mô tả, giá xây, chỉ số cấp 1 / 2 / 3 và giá nâng của một công trình.
func _building_text(base: Node, type_id: StringName) -> String:
	var definition: BuildingDefinition = base.get_definition(type_id)
	var lines: Array[String] = [definition.description, "Giá xây: %s." % base._format_costs(definition.costs)]
	var levels := BaseBuilding.MAX_LEVEL if BUILDING_PANEL.is_upgradable(type_id) else 1
	var stats: Array[String] = []
	var first: Array = BUILDING_PANEL.get_stats(base, type_id, 1)
	for i in first.size():
		var values: Array[String] = []
		for level in range(1, levels + 1):
			values.append(BUILDING_PANEL.get_stats(base, type_id, level)[i][1])
		stats.append("%s %s" % [first[i][0], " / ".join(PackedStringArray(values))])
	lines.append(("Cấp 1 / 2 / 3: " if levels > 1 else "") + ", ".join(PackedStringArray(stats)) + ".")
	for level in range(2, levels + 1):
		var cost: Dictionary = BUILDING_PANEL.get_cost(base, type_id, level)
		lines.append("Lên cấp %d: %s." % [level, base.format_upgrade_cost(cost) if int(cost["gold"]) > 0 else base._format_costs(cost["items"])])
	if levels == 1:
		lines.append("Không nâng cấp.")
	return "\n".join(PackedStringArray(lines))

func _add_entry(title: String, body: String, art: Texture2D = null) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	box.add_child(_label(title, 9, GOLD_COLOR))
	if not body.is_empty():
		var text := _label(body, 8, NORMAL_COLOR)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.custom_minimum_size = Vector2(460 if art == null else 390, 0)
		box.add_child(text)
	if art == null:
		_entries.add_child(box)
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var picture := TextureRect.new()
	picture.texture = art
	picture.custom_minimum_size = Vector2(60, 60)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(picture)
	row.add_child(box)
	_entries.add_child(row)

func _add_locked() -> void:
	var box := VBoxContainer.new()
	box.add_child(_label("???", 9, MUTED_COLOR))
	box.add_child(_label("Chưa gặp.", 8, MUTED_COLOR))
	_entries.add_child(box)

func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_size_override("font_size", 9)
	var looks := {
		"normal": [Color(0.256, 0.168, 0.141), Color(0.525, 0.35, 0.21)],
		"hover": [Color(0.387, 0.253, 0.213), Color(1.0, 0.667, 0.4)],
		"pressed": [Color(0.18, 0.12, 0.1), Color(1.0, 0.667, 0.4)],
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
	return button
