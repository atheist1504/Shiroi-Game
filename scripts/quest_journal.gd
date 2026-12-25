extends CanvasLayer

@onready var panel: PanelContainer = $PanelContainer
@onready var left_col: PanelContainer = $PanelContainer/Margin/VBox/Content/LeftCol
@onready var close_btn: Button = $PanelContainer/Margin/VBox/Header/CloseBtn

# Các thành phần chi tiết nhiệm vụ bên phải
@onready var detail_title: Label = $PanelContainer/Margin/VBox/Content/RightCol/MarginRight/VBox/TitleLabel
@onready var detail_type: Label = $PanelContainer/Margin/VBox/Content/RightCol/MarginRight/VBox/TypeLabel
@onready var detail_status: Label = $PanelContainer/Margin/VBox/Content/RightCol/MarginRight/VBox/StatusLabel
@onready var detail_desc: Label = $PanelContainer/Margin/VBox/Content/RightCol/MarginRight/VBox/DescLabel
@onready var detail_objectives_box: VBoxContainer = $PanelContainer/Margin/VBox/Content/RightCol/MarginRight/VBox/ObjectivesVBox
@onready var detail_rewards_box: VBoxContainer = $PanelContainer/Margin/VBox/Content/RightCol/MarginRight/VBox/RewardsVBox
@onready var action_btn: Button = $PanelContainer/Margin/VBox/Content/RightCol/MarginRight/VBox/ActionBtn
@onready var status_info_label: Label = $PanelContainer/Margin/VBox/Content/RightCol/MarginRight/VBox/StatusInfoLabel

# Toast thông báo tiến độ nhiệm vụ
@onready var toast_panel: PanelContainer = $ToastPanel
@onready var toast_label: Label = $ToastPanel/Margin/ToastLabel

var selected_quest_id: StringName = &""
var toast_tween: Tween = null

# Ba ô danh sách theo loại đã chốt ở docs/NHIEM_VU.md.
# Nhiệm vụ Hệ thống là mạch chính hiện nay nên nằm trong ô Chính.
const CATEGORIES: Array[Dictionary] = [
	{"id": &"main", "title": "Chính tuyến", "color": Color(1.0, 0.85, 0.35)},
	{"id": &"side", "title": "Phụ", "color": Color(0.55, 0.85, 1.0)},
	{"id": &"chore", "title": "Vặt", "color": Color(0.7, 0.9, 0.55)},
]
var _category_lists: Dictionary = {} # category id -> VBoxContainer
var _category_buttons: Dictionary = {} # category id -> Button
var _category: StringName = &"main"
var _list_col: PanelContainer = null

# (2026-12-21) Sổ Sự Thật (docs/COT_TRUYEN.md "Tính năng đề xuất"): ô cuối cột trái, bấm thì cột phải
# hiện bảng manh mối xếp theo bí ẩn. Manh mối mở khi xong nhiệm vụ, dữ liệu ở TRUTH_BOOK_PATH.
const TRUTH_BOOK_PATH := "res://data/story/truth_book.json"
const TRUTH_COLOR := Color(0.85, 0.75, 1.0)
var _truth_button: Button = null
var _showing_truth: bool = false
const TRUTH_FULL_COLOR := Color(1.0, 0.85, 0.45) # bí ẩn đã đủ manh mối
const TRUTHS_READ_FLAG: StringName = &"truths_read" # mã các manh mối đã bấm đọc
var _truth_board: HBoxContainer = null
var _selected_clue: String = ""

# (2026-12-25) Nút Theo dõi (dấu trên bản đồ, dòng nhắc quest_tracker.gd) và nút Gợi ý (bấm mới hiện cách làm).
const HINT_COLOR := Color(0.7, 0.95, 0.75)
var _guide_row: HBoxContainer = null
var _track_button: Button = null
var _hint_button: Button = null
var _hint_label: Label = null

# (2026-12-25) Thành tựu: ô cuối cột trái, bấm thì cột phải liệt kê thành tựu theo nhóm (scripts/achievements.gd).
const ACHIEVEMENTS := preload("res://scripts/achievements.gd")
const ACHIEVEMENT_COLOR := Color(1.0, 0.75, 0.45)
const TIER_COLORS: Array[Color] = [Color8(205, 127, 70), Color8(200, 206, 216), Color8(255, 205, 70)]
var _achievement_button: Button = null
var _achievement_scroll: ScrollContainer = null
var _showing_achievements: bool = false

static func load_truth_entries() -> Array:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(TRUTH_BOOK_PATH)) if FileAccess.file_exists(TRUTH_BOOK_PATH) else null
	if not data is Dictionary or not data.get("entries") is Array:
		return []
	var out: Array = []
	for entry in data["entries"]:
		if entry is Dictionary and entry.has("fact") and entry.has("after_quest"):
			out.append(entry)
	return out

# Các mục đã mở: đã làm xong nhiệm vụ đi kèm, chưa nhận thưởng cũng tính (READY_TO_COMPLETE = 3, COMPLETED = 4).
func get_unlocked_truths() -> Array:
	var quest_mgr = get_node_or_null("/root/QuestManager")
	var out: Array = []
	if not quest_mgr:
		return out
	for entry in load_truth_entries():
		if int(quest_mgr.get_quest_status(StringName(str(entry["after_quest"])))) < 3:
			continue
		# (2026-12-21) Mục có "flag" chỉ mở khi cờ WorldState bằng "flag_value" (lựa chọn trong nhiệm vụ).
		if entry.has("flag"):
			var world_state := get_node_or_null("/root/WorldState")
			if not world_state or str(world_state.get_flag(StringName(str(entry["flag"])), "")) != str(entry["flag_value"]):
				continue
		out.append(entry)
	return out

static func get_category(quest_type: String) -> StringName:
	match quest_type:
		"main", "system":
			return &"main"
		"chore":
			return &"chore"
		_:
			return &"side"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	if toast_panel:
		toast_panel.visible = false
	_build_category_boxes()
	_build_achievement_list()
	_build_truth_board()
	_build_guide_row()
	_make_detail_scroll()
	get_node("/root/NotificationManager").attach_notice(self, close_btn)

	if close_btn:
		close_btn.pressed.connect(_on_close_btn_pressed)

	if action_btn:
		action_btn.pressed.connect(_on_action_btn_pressed)

	# Kết nối tín hiệu từ QuestManager
	var quest_mgr = get_node_or_null("/root/QuestManager")
	if quest_mgr:
		if quest_mgr.has_signal("quest_status_changed"):
			quest_mgr.quest_status_changed.connect(_on_quest_status_changed)
		if quest_mgr.has_signal("quest_progress_updated"):
			quest_mgr.quest_progress_updated.connect(_on_quest_progress_updated)
		# (2026-12-21) Bỏ băng thông báo riêng của nhật ký: trùng dòng của NotificationManager và đè lên tiêu đề bảng.
		quest_mgr.quest_ready_to_complete.connect(_on_quest_ready_truth)

func _unhandled_input(event: InputEvent) -> void:
	# Nhấn J để bật/tắt Nhật ký nhiệm vụ
	if event.is_action_pressed("toggle_journal") and (visible or not get_tree().paused): # phím đổi được trong Cài đặt (2026-12-20)
		set_journal_visible(not visible)
		get_viewport().set_input_as_handled()
		return

	if visible:
		# Nhấn Esc để đóng Journal nếu đang mở
		if event.is_action_pressed("pause_game") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE):
			set_journal_visible(false)
			get_viewport().set_input_as_handled()
			return

		# Nhấn F để nhanh chóng nhận hoặc trả thưởng nhiệm vụ đang chọn
		if event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F):
			if action_btn and action_btn.visible and not action_btn.disabled:
				_on_action_btn_pressed()
				get_viewport().set_input_as_handled()
				return

func _on_close_btn_pressed() -> void:
	set_journal_visible(false)

func set_journal_visible(is_vis: bool) -> void:
	visible = is_vis
	if visible:
		# Tạm dừng thế giới/quái để người chơi không bị tấn công khi đang xem nhiệm vụ
		get_tree().paused = true

		# Đóng túi đồ nếu đang mở để tránh đè giao diện
		var root := get_tree().current_scene
		if root:
			var inv = root.get_node_or_null("InventoryUI")
			if inv and inv.visible and inv.has_method("set_inventory_visible"):
				inv.set_inventory_visible(false)

		if _achievements():
			_achievements().refresh()
		_refresh_quest_list()
		if selected_quest_id == StringName() or int(get_node("/root/QuestManager").get_quest_status(selected_quest_id)) == 4:
			open_category(_category)
		else:
			_update_selected_details()
	else:
		_check_resume_pause()

func _check_resume_pause() -> void:
	var root := get_tree().current_scene
	if root:
		var pm = root.get_node_or_null("PauseMenu")
		if pm and pm.visible:
			return
		var inv = root.get_node_or_null("InventoryUI")
		if inv and inv.visible:
			return
		var dbg = root.get_node_or_null("DebugPanel")
		if dbg and dbg.visible:
			return
	get_tree().paused = false

# (2026-12-25) Cột trái là năm ô mục chính; bấm ô nhiệm vụ thì cột giữa hiện danh sách của mục đó,
# Sổ Sự Thật và Thành tựu không có danh sách riêng nên cột phải rộng ra.
func _build_category_boxes() -> void:
	if not left_col:
		return
	for child in left_col.get_children():
		left_col.remove_child(child)
		child.queue_free()
	left_col.custom_minimum_size.x = 112
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	left_col.add_child(column)
	_list_col = PanelContainer.new()
	_list_col.name = "ListCol"
	_list_col.custom_minimum_size.x = 200
	_list_col.add_theme_stylebox_override("panel", left_col.get_theme_stylebox("panel"))
	left_col.add_sibling(_list_col)
	for category in CATEGORIES:
		_add_category_button(column, category["id"], "Box_" + str(category["id"]), category["color"])
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_list_col.add_child(scroll)
		var list := VBoxContainer.new()
		list.name = "List"
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_theme_constant_override("separation", 3)
		scroll.add_child(list)
		_category_lists[category["id"]] = list
	_truth_button = _add_category_button(column, &"truth", "TruthBookBtn", TRUTH_COLOR)
	_achievement_button = _add_category_button(column, &"achievements", "AchievementBtn", ACHIEVEMENT_COLOR)

func _add_category_button(column: Node, category_id: StringName, node_name: String, color: Color) -> Button:
	var button := Button.new()
	button.name = node_name
	button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	button.toggle_mode = true
	button.add_theme_font_size_override("font_size", 9)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, color)
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var chosen: bool = state.ends_with("pressed")
		var style := StyleBoxFlat.new()
		style.bg_color = Color8(78, 48, 34) if chosen else (Color8(56, 35, 28) if state == "hover" else Color8(36, 22, 20))
		style.border_color = color if chosen else Color(color, 0.35)
		style.set_border_width_all(1)
		style.border_width_left = 4 if chosen else 1
		style.anti_aliasing = false
		button.add_theme_stylebox_override(state, style)
	button.pressed.connect(open_category.bind(category_id))
	column.add_child(button)
	_category_buttons[category_id] = button
	return button

func open_category(category_id: StringName) -> void:
	match category_id:
		&"truth":
			show_truth_book()
		&"achievements":
			show_achievements()
		_:
			var quest_id := _first_quest_of(category_id)
			if quest_id != &"":
				_select_quest(quest_id)
			else:
				_show_empty_category(category_id)

# Mục không có việc đang làm: cột phải chỉ còn tên mục và một dòng báo.
func _show_empty_category(category_id: StringName) -> void:
	_showing_truth = false
	_set_achievements_shown(false)
	_set_quest_headers_visible(false)
	_set_category(category_id)
	selected_quest_id = &""
	for category in CATEGORIES:
		if category["id"] == category_id:
			detail_title.text = category["title"]
	detail_type.text = ""
	detail_status.visible = false
	if not _is_category_done(category_id):
		detail_desc.text = "Chưa có nhiệm vụ. Làm tiếp chính tuyến để mở thêm."
	elif category_id == &"chore":
		detail_desc.text = "Đã xong hết việc hôm nay. Ngày mai có việc mới."
	else:
		detail_desc.text = "Đã xong hết nhiệm vụ của mục này."
	for box in [detail_objectives_box, detail_rewards_box]:
		for child in box.get_children():
			child.queue_free()
	action_btn.visible = false
	status_info_label.visible = false

func _is_category_done(category_id: StringName) -> bool:
	var quest_mgr := get_node("/root/QuestManager")
	for quest_id in quest_mgr.get_all_quest_ids():
		if get_category(str(quest_mgr.get_quest_definition(quest_id).get("quest_type", ""))) == category_id and int(quest_mgr.get_quest_status(quest_id)) != 4 and not (int(quest_mgr.get_quest_status(quest_id)) == 0 and quest_mgr.is_daily(quest_id) and not quest_mgr.get_open_dailies().is_empty()):
			return false
	return true

# Mở mục thì chọn sẵn nhiệm vụ cần để ý nhất: chờ nhận thưởng rồi tới đang làm.
func _first_quest_of(category_id: StringName) -> StringName:
	var quest_mgr := get_node("/root/QuestManager")
	var found: StringName = &""
	var best := 0 # 0: còn khóa, không hiện
	for quest_id in quest_mgr.get_all_quest_ids():
		if get_category(str(quest_mgr.get_quest_definition(quest_id).get("quest_type", ""))) != category_id:
			continue
		var status := int(quest_mgr.get_quest_status(quest_id))
		if status != 4 and status > best: # 4: đã xong, không còn trong danh sách
			best = status
			found = quest_id
	return found

func _set_category(category_id: StringName) -> void:
	_category = category_id
	for id in _category_buttons:
		_category_buttons[id].set_pressed_no_signal(id == category_id)
	for id in _category_lists:
		_category_lists[id].get_parent().visible = id == category_id
	_list_col.visible = _category_lists.has(category_id)

# (2026-12-26) Cột phải cuộn được: nội dung dài hơn màn hình thì không đẩy cả bảng tràn ra ngoài.
func _make_detail_scroll() -> void:
	var box := detail_title.get_parent() as VBoxContainer
	var margin := box.get_parent()
	var scroll := ScrollContainer.new()
	scroll.name = "DetailScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.remove_child(box)
	margin.add_child(scroll)
	scroll.add_child(box)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL

func _build_guide_row() -> void:
	_hint_label = Label.new()
	_hint_label.name = "HintLabel"
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_label.add_theme_font_size_override("font_size", 9)
	_hint_label.add_theme_color_override("font_color", HINT_COLOR)
	_hint_label.visible = false
	detail_desc.add_sibling(_hint_label)
	_guide_row = HBoxContainer.new()
	_guide_row.name = "GuideRow"
	_guide_row.add_theme_constant_override("separation", 6)
	_track_button = _add_guide_button("TrackBtn", _on_track_pressed)
	_hint_button = _add_guide_button("HintBtn", _on_hint_pressed)
	action_btn.get_parent().add_child(_guide_row)
	action_btn.get_parent().move_child(_guide_row, action_btn.get_index())

func _add_guide_button(node_name: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.name = node_name
	button.custom_minimum_size = Vector2(0, 22)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 9)
	button.pressed.connect(on_pressed)
	_guide_row.add_child(button)
	return button

func _on_track_pressed() -> void:
	var quest_mgr := get_node("/root/QuestManager")
	quest_mgr.set_tracked_quest(&"" if quest_mgr.get_tracked_quest() == selected_quest_id else selected_quest_id)
	_refresh_quest_list()
	_update_guide_row()

func _on_hint_pressed() -> void:
	_hint_label.visible = not _hint_label.visible
	_update_guide_row()

# Chỉ nhiệm vụ đang làm mới cần chỉ đường; xong rồi thì còn mỗi nút Nhận thưởng.
func _update_guide_row() -> void:
	var quest_mgr := get_node("/root/QuestManager")
	_guide_row.visible = int(quest_mgr.get_quest_status(selected_quest_id)) == 2
	if not _guide_row.visible:
		_hint_label.visible = false
	_track_button.text = "Bỏ theo dõi" if quest_mgr.get_tracked_quest() == selected_quest_id else "Theo dõi"
	_hint_label.text = "Gợi ý: " + str(quest_mgr.get_quest_definition(selected_quest_id).get("hint", ""))
	_hint_button.text = "Ẩn gợi ý" if _hint_label.visible else "Gợi ý"

func _achievements() -> Node:
	return get_tree().get_first_node_in_group("achievements")

func _build_achievement_list() -> void:
	_achievement_scroll = ScrollContainer.new()
	_achievement_scroll.name = "AchievementScroll"
	_achievement_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_achievement_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_achievement_scroll.visible = false
	detail_desc.add_sibling(_achievement_scroll)
	var list := VBoxContainer.new()
	list.name = "List"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 3)
	_achievement_scroll.add_child(list)

# Cột phải đổi giữa danh sách thành tựu, bảng manh mối (_showing_truth, đặt trước khi gọi) và chi tiết nhiệm vụ.
func _set_achievements_shown(is_shown: bool) -> void:
	_showing_achievements = is_shown
	_achievement_scroll.visible = is_shown
	_truth_board.visible = _showing_truth
	for node in [detail_desc, detail_objectives_box, detail_rewards_box, detail_title.get_parent().get_node_or_null("HSeparator1"), detail_title.get_parent().get_node_or_null("Spacer")]:
		if node:
			node.visible = not is_shown and not _showing_truth

func show_achievements() -> void:
	var achievements := _achievements()
	if not achievements:
		return
	_set_category(&"achievements")
	_showing_truth = false
	selected_quest_id = &""
	_set_quest_headers_visible(false)
	_set_achievements_shown(true)
	var summary: Dictionary = achievements.get_summary()
	detail_title.text = "Thành tựu"
	detail_type.text = "Mốc đã đạt: %d / %d" % [summary["reached"], summary["total"]]
	detail_status.visible = true
	detail_status.text = "Mỗi mốc thưởng một lần."
	detail_status.modulate = ACHIEVEMENT_COLOR
	status_info_label.visible = false
	action_btn.visible = int(summary["claimable"]) > 0
	action_btn.disabled = false
	action_btn.text = "Nhận tất cả (%d)" % int(summary["claimable"])
	var list := _achievement_scroll.get_node("List")
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	var entries: Array = achievements.get_entries()
	for group in achievements.get_sections():
		_add_text(list, str(group["name"]).to_upper(), 8, ACHIEVEMENT_COLOR)
		for entry in entries:
			if entry["group"] == group["id"]:
				list.add_child(_make_achievement_row(entry))

func _add_text(parent: Node, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

# Một dòng: ô màu từng mốc, tên, thưởng hoặc nút nhận; dưới là mô tả, số đếm và thanh tiến độ tới mốc kế.
func _make_achievement_row(entry: Dictionary) -> Control:
	var tiers: Array = entry["tiers"]
	var reached: int = entry["reached"]
	var done: bool = reached >= tiers.size()
	var is_secret: bool = bool(entry.get("hidden", false)) and reached == 0 # chỉ giấu tên, vẫn hiện cách làm
	var row := VBoxContainer.new()
	row.name = "Row_" + str(entry["id"])
	row.add_theme_constant_override("separation", 1)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 3)
	row.add_child(top)
	for tier in tiers.size():
		var mark := ColorRect.new()
		mark.custom_minimum_size = Vector2(6, 6)
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mark.color = TIER_COLORS[ACHIEVEMENTS.tier_rank(entry, tier)] if tier < reached else Color(1, 1, 1, 0.14)
		top.add_child(mark)
	var title := _add_text(top, "???" if is_secret else str(entry["name"]), 9, Color(0.95, 0.95, 1.0) if reached > 0 else Color(0.72, 0.72, 0.76))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not entry["pending"].is_empty():
		var button := Button.new()
		button.name = "ClaimBtn"
		button.text = "Nhận " + ACHIEVEMENTS.reward_text(entry["pending"])
		button.add_theme_font_size_override("font_size", 8)
		button.pressed.connect(_claim_achievements.bind(str(entry["id"])))
		top.add_child(button)
	elif done:
		_add_text(top, "Đã nhận", 8, Color(0.55, 0.85, 0.55))
	else:
		_add_text(top, ACHIEVEMENTS.reward_text(entry["rewards"][reached]), 8, Color(1.0, 0.85, 0.4))
	var target := int(tiers[mini(reached, tiers.size() - 1)])
	var detail := "%s  %d/%d" % [entry["description"], mini(int(entry["count"]), target), target]
	var info := _add_text(row, detail, 8, Color(0.7, 0.72, 0.76))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not done:
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(0, 3)
		bar.show_percentage = false
		bar.max_value = target
		bar.value = int(entry["count"])
		var back := StyleBoxFlat.new()
		back.bg_color = Color(0, 0, 0, 0.45)
		bar.add_theme_stylebox_override("background", back)
		var fill := StyleBoxFlat.new()
		fill.bg_color = TIER_COLORS[ACHIEVEMENTS.tier_rank(entry, reached)]
		bar.add_theme_stylebox_override("fill", fill)
		row.add_child(bar)
	return row

# Mã trống: nhận tất cả.
func _claim_achievements(achievement_id: String = "") -> void:
	_achievements().claim(achievement_id)
	_refresh_quest_list()
	show_achievements()

func _on_quest_ready_truth(quest_id: StringName) -> void:
	for entry in load_truth_entries():
		if StringName(str(entry["after_quest"])) == quest_id:
			var notifications := get_node_or_null("/root/NotificationManager")
			if notifications:
				notifications.show_info("Sổ Sự Thật: thêm một manh mối.")
			return

# Ẩn tiêu đề "Mục tiêu:", "Phần thưởng:" và vạch ngăn thứ hai khi xem Sổ Sự Thật.
func _set_quest_headers_visible(is_vis: bool) -> void:
	var box := detail_title.get_parent() if detail_title else null
	if not box:
		return
	_guide_row.visible = is_vis
	_hint_label.visible = false
	for node_name in ["ObjTitle", "RewardTitle", "HSeparator2"]:
		var node := box.get_node_or_null(node_name) as CanvasItem
		if node:
			node.visible = is_vis

# --- Bảng manh mối của Sổ Sự Thật (2026-12-26) ---

func _build_truth_board() -> void:
	_truth_board = HBoxContainer.new()
	_truth_board.name = "TruthBoard"
	_truth_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_truth_board.add_theme_constant_override("separation", 8)
	_truth_board.visible = false
	detail_desc.add_sibling(_truth_board)
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_stretch_ratio = 1.6
	_truth_board.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.name = "Rows"
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 5)
	scroll.add_child(rows)
	_truth_board.add_child(VSeparator.new())
	var detail := VBoxContainer.new()
	detail.name = "Clue"
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 5)
	_truth_board.add_child(detail)

static func load_mysteries() -> Array:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(TRUTH_BOOK_PATH))
	return data.get("mysteries", []) if data is Dictionary else []

func _read_truths() -> Array:
	var read: Variant = get_node("/root/WorldState").get_flag(TRUTHS_READ_FLAG, [])
	return read if read is Array else []

func _count_new_truths() -> int:
	var read := _read_truths()
	return get_unlocked_truths().filter(func(entry: Dictionary) -> bool: return not str(entry["id"]) in read).size()

# Cột phải: mỗi bí ẩn một hàng ô manh mối, ô đang chọn đọc ở bên phải. Bí ẩn chưa có manh mối nào thì ẩn.
func show_truth_book() -> void:
	_set_category(&"truth")
	_showing_truth = true
	_set_achievements_shown(false)
	_set_quest_headers_visible(false)
	selected_quest_id = &""
	action_btn.visible = false
	status_info_label.visible = false
	var unlocked: Array = get_unlocked_truths().map(func(entry: Dictionary) -> String: return str(entry["id"]))
	detail_title.text = "Sổ Sự Thật"
	detail_type.text = "Manh mối đã có: %d" % unlocked.size()
	detail_status.visible = true
	detail_status.text = "Những điều đã thấy tận mắt. Chưa chắc là sự thật." if not unlocked.is_empty() else "Chưa có manh mối nào."
	detail_status.modulate = TRUTH_COLOR
	var rows := _truth_board.get_node("Scroll/Rows")
	_clear(rows)
	var read := _read_truths()
	for mystery in load_mysteries():
		var clues: Array = load_truth_entries().filter(func(entry: Dictionary) -> bool:
			return mystery["id"] in entry.get("mysteries", []) and (str(entry["id"]) in unlocked or not entry.has("flag")))
		var found: int = clues.filter(func(entry: Dictionary) -> bool: return str(entry["id"]) in unlocked).size()
		if found == 0:
			continue
		var is_full := found == clues.size()
		var row := VBoxContainer.new()
		row.name = "Mystery_" + str(mystery["id"])
		row.add_theme_constant_override("separation", 2)
		rows.add_child(row)
		_add_text(row, "%s  %d/%d%s" % [mystery["title"], found, clues.size(), "  ★ Đủ" if is_full else ""], 9, TRUTH_FULL_COLOR if is_full else TRUTH_COLOR)
		var grid := GridContainer.new()
		grid.name = "Clues"
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 3)
		grid.add_theme_constant_override("v_separation", 3)
		row.add_child(grid)
		for entry in clues:
			grid.add_child(_make_clue_cell(entry, str(entry["id"]) in unlocked, not str(entry["id"]) in read, is_full))
	_show_clue(unlocked)

func _make_clue_cell(entry: Dictionary, is_found: bool, is_new: bool, is_full: bool) -> Button:
	var cell := Button.new()
	cell.name = "Clue_" + str(entry["id"])
	cell.custom_minimum_size = Vector2(0, 30)
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.focus_mode = Control.FOCUS_NONE
	cell.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cell.add_theme_font_size_override("font_size", 8)
	cell.text = "???" if not is_found else ("● " if is_new else "") + str(entry["title"])
	var is_selected := str(entry["id"]) == _selected_clue
	var color := TRUTH_FULL_COLOR if is_full else TRUTH_COLOR
	for state in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(color, 0.3 if is_selected else (0.2 if state == "hover" else 0.1)) if is_found else Color(1, 1, 1, 0.08 if is_selected or state == "hover" else 0.03)
		style.border_color = color if is_selected else Color(color, 0.45 if is_found else 0.15)
		style.set_border_width_all(1)
		style.set_content_margin_all(2)
		cell.add_theme_stylebox_override(state, style)
	for font_state in ["font_color", "font_hover_color", "font_pressed_color"]:
		cell.add_theme_color_override(font_state, Color(0.95, 0.94, 1.0) if is_found else Color(0.55, 0.55, 0.6))
	cell.pressed.connect(_select_clue.bind(str(entry["id"]), is_found))
	return cell

func _select_clue(clue_id: String, is_found: bool) -> void:
	_selected_clue = clue_id
	var read := _read_truths().duplicate()
	if is_found and not clue_id in read:
		read.append(clue_id)
		get_node("/root/WorldState").set_flag(TRUTHS_READ_FLAG, read)
	_refresh_quest_list()
	show_truth_book()

func _show_clue(unlocked: Array) -> void:
	var box := _truth_board.get_node("Clue")
	_clear(box)
	if unlocked.is_empty():
		return
	var chosen: Dictionary = {}
	for entry in load_truth_entries():
		if str(entry["id"]) == _selected_clue and (_selected_clue in unlocked or not entry.has("flag")):
			chosen = entry
	var lines: Array = [["Bấm vào một ô để đọc.", 9, Color(0.7, 0.72, 0.76)]]
	if not chosen.is_empty() and _selected_clue in unlocked:
		lines = [[str(chosen["title"]), 10, TRUTH_COLOR], [str(chosen["fact"]), 9, Color(0.95, 0.95, 1.0)]]
		if not str(chosen.get("question", "")).is_empty():
			lines.append(["Còn bỏ ngỏ: " + str(chosen["question"]), 9, TRUTH_FULL_COLOR])
	elif not chosen.is_empty():
		lines = [["???", 10, Color(0.7, 0.72, 0.76)], ["Chỗ tìm: " + str(chosen.get("hint", "")), 9, HINT_COLOR]]
	for line in lines:
		_add_text(box, line[0], line[1], line[2]).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _clear(box: Node) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()

func get_category_list(category_id: StringName) -> VBoxContainer:
	return _category_lists.get(category_id)

func _refresh_quest_list() -> void:
	if _category_lists.is_empty():
		return

	for list in _category_lists.values():
		for child in list.get_children():
			list.remove_child(child)
			child.queue_free()

	var quest_mgr = get_node_or_null("/root/QuestManager")
	if not quest_mgr:
		return

	var totals: Dictionary = {}
	var done: Dictionary = {}
	var ready: Dictionary = {}
	var deliverable: Dictionary = {} # trong số đó, bao nhiêu nhiệm vụ nộp đồ
	var all_ids: Array = quest_mgr.get_all_quest_ids()
	for q_id in all_ids:
		var def: Dictionary = quest_mgr.get_quest_definition(q_id)
		var status: int = quest_mgr.get_quest_status(q_id)
		var category_id := get_category(str(def.get("quest_type", "")))
		if status == 0 and quest_mgr.is_daily(q_id): # việc vặt không được bốc hôm nay
			continue
		totals[category_id] = int(totals.get(category_id, 0)) + 1
		if status == 4: # (2026-12-25) đã xong thì bỏ khỏi danh sách, chỉ còn trong số đếm
			done[category_id] = int(done.get(category_id, 0)) + 1
			continue
		if status == 0: # (2026-12-25) còn khóa thì ẩn, tới lượt mới hiện
			continue
		ready[category_id] = int(ready.get(category_id, 0)) + int(status == 3)
		deliverable[category_id] = int(deliverable.get(category_id, 0)) + int(status == 3 and quest_mgr.is_delivery(q_id))

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 18)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		btn.clip_text = true
		btn.add_theme_font_size_override("font_size", 9)

		# Loại đã thể hiện bằng ô chứa nên không cần tiền tố [Chính]/[Phụ].
		var type_prefix := "» " if q_id == quest_mgr.get_tracked_quest() else ""
		var status_badge := ""
		match status:
			2: # ACTIVE
				btn.modulate = Color(0.3, 0.9, 1.0)
			3: # READY_TO_COMPLETE
				status_badge = " (★ Nộp được)" if quest_mgr.is_delivery(q_id) else " (★ Nhận thưởng)"
				btn.modulate = Color(0.3, 1.0, 0.6)

		btn.text = type_prefix + def.get("title", str(q_id)) + status_badge
		btn.tooltip_text = btn.text
		btn.pressed.connect(func(): _select_quest(q_id))
		_category_lists[category_id].add_child(btn)

	for category in CATEGORIES:
		var id: StringName = category["id"]
		_category_buttons[id].text = "%s\n%d/%d xong" % [category["title"], int(done.get(id, 0)), int(totals.get(id, 0))]
		if int(ready.get(id, 0)) > 0:
			var word := "nhận thưởng"
			if int(deliverable[id]) > 0:
				word = "nộp được" if deliverable[id] == ready[id] else "chờ nhận"
			_category_buttons[id].text += "\n★ %d %s" % [int(ready[id]), word]

	if _truth_button:
		_truth_button.text = "Sổ Sự Thật\n%d manh mối" % get_unlocked_truths().size()
		if _count_new_truths() > 0:
			_truth_button.text += "\n● %d mới" % _count_new_truths()

	var achievements := _achievements()
	if _achievement_button and achievements:
		var summary: Dictionary = achievements.get_summary()
		_achievement_button.text = "Thành tựu\n%d/%d mốc" % [summary["reached"], summary["total"]]
		if int(summary["claimable"]) > 0:
			_achievement_button.text += "\n★ %d chờ nhận" % int(summary["claimable"])

	for category_id in _category_lists:
		var list: VBoxContainer = _category_lists[category_id]
		if list.get_child_count() == 0:
			var empty := Label.new()
			empty.text = "Đã xong hết" if _is_category_done(category_id) else "Chưa có nhiệm vụ"
			empty.add_theme_font_size_override("font_size", 9)
			empty.modulate = Color(0.55, 0.58, 0.65)
			list.add_child(empty)

func _select_quest(quest_id: StringName) -> void:
	_showing_truth = false
	_set_achievements_shown(false)
	_set_quest_headers_visible(true)
	selected_quest_id = quest_id
	_set_category(get_category(str(get_node("/root/QuestManager").get_quest_definition(quest_id).get("quest_type", ""))))
	_update_selected_details()

func _update_selected_details() -> void:
	var quest_mgr = get_node_or_null("/root/QuestManager")
	if not quest_mgr or selected_quest_id == StringName():
		return

	var def: Dictionary = quest_mgr.get_quest_definition(selected_quest_id)
	if def.is_empty():
		return

	var status: int = quest_mgr.get_quest_status(selected_quest_id)

	# 1. Tiêu đề và phân loại
	if detail_title:
		detail_title.text = def.get("title", str(selected_quest_id))
	if detail_type:
		var type_names := {&"main": "Chính tuyến", &"side": "Phụ", &"chore": "Vặt"}
		var quest_type := str(def.get("quest_type", ""))
		detail_type.text = "Loại: " + str(type_names[get_category(quest_type)]) + (" (Hệ thống)" if quest_type == "system" else "")
	if detail_status:
		detail_status.visible = status != 2 # đang làm là chuyện hiển nhiên, không cần ghi
		detail_status.text = "Trạng thái: " + quest_mgr.get_status_name(status)
		if status == 3 and quest_mgr.is_delivery(selected_quest_id):
			detail_status.text = "Trạng thái: Đủ đồ để nộp"
		match status:
			2: detail_status.modulate = Color(0.3, 0.9, 1.0)
			3: detail_status.modulate = Color(0.3, 1.0, 0.6)
			4: detail_status.modulate = Color(0.6, 0.8, 0.6)
			_: detail_status.modulate = Color.WHITE

	# 2. Mô tả
	if detail_desc:
		detail_desc.text = def.get("description", "")

	# 3. Mục tiêu & Tiến độ
	if detail_objectives_box:
		for c in detail_objectives_box.get_children():
			c.queue_free()

		var objectives: Array = def.get("objectives", [])
		for obj in objectives:
			var obj_id: StringName = obj["id"]
			var req: int = obj.get("required_amount", 1)
			var cur: int = quest_mgr.get_objective_progress(selected_quest_id, obj_id)

			var hbox := HBoxContainer.new()
			var lbl := Label.new()
			lbl.add_theme_font_size_override("font_size", 9)
			lbl.text = "• %s: %d / %d" % [obj.get("description", ""), cur, req]
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if cur >= req:
				lbl.modulate = Color(0.4, 1.0, 0.6)
			else:
				lbl.modulate = Color(0.9, 0.9, 0.95)

			hbox.add_child(lbl)
			detail_objectives_box.add_child(hbox)

	# 4. Phần thưởng
	if detail_rewards_box:
		for c in detail_rewards_box.get_children():
			c.queue_free()

		var rewards: Dictionary = def.get("rewards", {})
		for item in rewards.get("ledger", []):
			var r_lbl := Label.new()
			r_lbl.add_theme_font_size_override("font_size", 9)
			r_lbl.text = "+ " + str(item)
			r_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			r_lbl.modulate = Color(1.0, 0.85, 0.4)
			detail_rewards_box.add_child(r_lbl)

	_update_guide_row()

	# 5. Nút hành động tương ứng với trạng thái
	if action_btn and status_info_label:
		match status:
			2: # ACTIVE
				# Nhiệm vụ nộp đồ luôn thấy nút, chưa đủ thì mờ.
				action_btn.visible = quest_mgr.is_delivery(selected_quest_id)
				action_btn.text = quest_mgr.get_delivery_text(selected_quest_id)
				action_btn.disabled = true
				status_info_label.visible = false
			3: # READY_TO_COMPLETE
				action_btn.visible = true
				action_btn.text = quest_mgr.get_delivery_text(selected_quest_id) if quest_mgr.is_delivery(selected_quest_id) else "Nhận thưởng"
				action_btn.disabled = false
				status_info_label.visible = false
			4: # COMPLETED
				action_btn.visible = false
				status_info_label.visible = true
				status_info_label.text = "✓ Nhiệm vụ đã hoàn thành"
				status_info_label.modulate = Color(0.5, 0.9, 0.5)
			_:
				action_btn.visible = false
				status_info_label.visible = true
				status_info_label.text = "Nhiệm vụ đang bị khóa"
				status_info_label.modulate = Color(0.6, 0.6, 0.6)

func _on_action_btn_pressed() -> void:
	if _showing_achievements:
		_claim_achievements()
		return
	var quest_mgr = get_node_or_null("/root/QuestManager")
	if not quest_mgr or selected_quest_id == StringName():
		return

	# Nhận xong thì nhiệm vụ rời danh sách, chuyển sang nhiệm vụ kế trong mục.
	if quest_mgr.complete_quest(selected_quest_id):
		_refresh_quest_list()
		open_category(_category)

func _on_quest_status_changed(_q_id: StringName, _new_status: int) -> void:
	if visible:
		_refresh_quest_list()
		if _showing_truth:
			show_truth_book()
		elif not _showing_achievements:
			_update_selected_details()

func _on_quest_progress_updated(_q_id: StringName, _obj_id: StringName, _cur: int, _req: int) -> void:
	if visible:
		_update_selected_details()

# Hiển thị Toast thông báo trên màn hình
func _show_toast(msg: String) -> void:
	if not toast_panel or not toast_label:
		return

	toast_label.text = msg
	toast_panel.visible = true
	toast_panel.modulate.a = 1.0

	if toast_tween and toast_tween.is_valid():
		toast_tween.kill()

	toast_tween = create_tween()
	toast_tween.tween_interval(2.2)
	toast_tween.tween_property(toast_panel, "modulate:a", 0.0, 0.5)
	toast_tween.finished.connect(func(): toast_panel.visible = false)
