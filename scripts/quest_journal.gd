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
	{"id": &"main", "title": "CHÍNH TUYẾN", "color": Color(1.0, 0.85, 0.35)},
	{"id": &"side", "title": "PHỤ", "color": Color(0.55, 0.85, 1.0)},
	{"id": &"chore", "title": "VẶT", "color": Color(0.7, 0.9, 0.55)},
]
var _category_lists: Dictionary = {} # category id -> VBoxContainer

# (2026-12-21) Sổ Sự Thật (docs/COT_TRUYEN.md "Tính năng đề xuất"): ô cuối cột trái, bấm thì cột phải
# liệt kê các mảnh đã có và câu hỏi còn bỏ ngỏ. Mục mở khi xong nhiệm vụ, dữ liệu ở TRUTH_BOOK_PATH.
const TRUTH_BOOK_PATH := "res://data/story/truth_book.json"
const TRUTH_COLOR := Color(0.85, 0.75, 1.0)
var _truth_button: Button = null
var _showing_truth: bool = false

static func load_truth_entries() -> Array:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(TRUTH_BOOK_PATH)) if FileAccess.file_exists(TRUTH_BOOK_PATH) else null
	if not data is Dictionary or not data.get("entries") is Array:
		return []
	var out: Array = []
	for entry in data["entries"]:
		if entry is Dictionary and entry.has("fact") and entry.has("after_quest"):
			out.append(entry)
	return out

# Các mục đã mở: nhiệm vụ đi kèm đã xong (QuestStatus.COMPLETED = 4).
func get_unlocked_truths() -> Array:
	var quest_mgr = get_node_or_null("/root/QuestManager")
	var out: Array = []
	if not quest_mgr:
		return out
	for entry in load_truth_entries():
		if int(quest_mgr.get_quest_status(StringName(str(entry["after_quest"])))) != 4:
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
		if quest_mgr.has_signal("quest_completed"):
			quest_mgr.quest_completed.connect(_on_quest_completed_truth)

func _unhandled_input(event: InputEvent) -> void:
	# Nhấn J để bật/tắt Nhật ký nhiệm vụ
	if event.is_action_pressed("toggle_journal"): # phím đổi được trong Cài đặt (2026-12-20)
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

		_refresh_quest_list()
		if selected_quest_id == StringName():
			var quest_mgr = get_node_or_null("/root/QuestManager")
			if quest_mgr:
				var all_ids: Array = quest_mgr.get_all_quest_ids()
				if not all_ids.is_empty():
					_select_quest(all_ids[0])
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

# Thay cột danh sách cũ bằng ba ô xếp dọc, mỗi ô có tiêu đề và thanh cuộn riêng.
func _build_category_boxes() -> void:
	if not left_col:
		return
	for child in left_col.get_children():
		left_col.remove_child(child)
		child.queue_free()
	left_col.custom_minimum_size.x = 180
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	left_col.add_child(column)
	for category in CATEGORIES:
		var box := PanelContainer.new()
		box.name = "Box_" + str(category["id"])
		box.size_flags_vertical = Control.SIZE_EXPAND_FILL
		# Ô Chính có nhiều nhiệm vụ nhất nên cao gấp đôi.
		box.size_flags_stretch_ratio = 2.0 if category["id"] == &"main" else 1.0
		var style := StyleBoxFlat.new()
		style.bg_color = Color8(36, 22, 20, 230)
		style.border_color = (category["color"] as Color) * Color(1, 1, 1, 0.55)
		style.set_border_width_all(1)
		style.anti_aliasing = false
		style.set_content_margin_all(3)
		box.add_theme_stylebox_override("panel", style)
		column.add_child(box)
		var inner := VBoxContainer.new()
		inner.add_theme_constant_override("separation", 2)
		box.add_child(inner)
		var header := Label.new()
		header.name = "Header"
		header.text = category["title"]
		header.add_theme_font_size_override("font_size", 8)
		header.add_theme_color_override("font_color", category["color"])
		inner.add_child(header)
		var scroll := ScrollContainer.new()
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		inner.add_child(scroll)
		var list := VBoxContainer.new()
		list.name = "List"
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_theme_constant_override("separation", 2)
		scroll.add_child(list)
		_category_lists[category["id"]] = list
	_truth_button = Button.new()
	_truth_button.name = "TruthBookBtn"
	_truth_button.custom_minimum_size = Vector2(0, 18)
	_truth_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_truth_button.add_theme_font_size_override("font_size", 8)
	_truth_button.add_theme_color_override("font_color", TRUTH_COLOR)
	_truth_button.pressed.connect(show_truth_book)
	column.add_child(_truth_button)

func _on_quest_completed_truth(quest_id: StringName, _rewards: Variant = null) -> void:
	for entry in load_truth_entries():
		if StringName(str(entry["after_quest"])) == quest_id:
			var notifications := get_node_or_null("/root/NotificationManager")
			if notifications:
				notifications.show_info("Sổ Sự Thật: thêm một mảnh (J).")
			return

# Ẩn tiêu đề "Mục tiêu:", "Phần thưởng:" và vạch ngăn thứ hai khi xem Sổ Sự Thật.
func _set_quest_headers_visible(is_vis: bool) -> void:
	var box := detail_title.get_parent() if detail_title else null
	if not box:
		return
	for node_name in ["ObjTitle", "RewardTitle", "HSeparator2"]:
		var node := box.get_node_or_null(node_name) as CanvasItem
		if node:
			node.visible = is_vis

# Cột phải hiện Sổ Sự Thật thay cho chi tiết nhiệm vụ.
func show_truth_book() -> void:
	_showing_truth = true
	_set_quest_headers_visible(false)
	selected_quest_id = &""
	var truths := get_unlocked_truths()
	if detail_title:
		detail_title.text = "Sổ Sự Thật"
	if detail_type:
		detail_type.text = "Mảnh đã có: %d" % truths.size()
	if detail_status:
		detail_status.text = "Những điều đã thấy tận mắt. Chưa chắc là sự thật."
		detail_status.modulate = TRUTH_COLOR
	if detail_desc:
		var lines: Array[String] = []
		for entry in truths:
			lines.append("• " + str(entry["fact"]))
		detail_desc.text = "\n".join(lines) if not lines.is_empty() else "Chưa có mảnh nào."
	if detail_objectives_box:
		for c in detail_objectives_box.get_children():
			c.queue_free()
		var questions: Array[String] = []
		for entry in truths:
			if not str(entry.get("question", "")).is_empty():
				questions.append(str(entry["question"]))
		if not questions.is_empty():
			var header := Label.new()
			header.add_theme_font_size_override("font_size", 9)
			header.text = "Câu hỏi còn bỏ ngỏ:"
			header.modulate = TRUTH_COLOR
			detail_objectives_box.add_child(header)
		for question in questions:
			var lbl := Label.new()
			lbl.add_theme_font_size_override("font_size", 9)
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl.text = "? " + question
			lbl.modulate = Color(0.9, 0.88, 0.95)
			detail_objectives_box.add_child(lbl)
	if detail_rewards_box:
		for c in detail_rewards_box.get_children():
			c.queue_free()
	if action_btn:
		action_btn.visible = false
	if status_info_label:
		status_info_label.visible = false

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

	var all_ids: Array = quest_mgr.get_all_quest_ids()
	for q_id in all_ids:
		var def: Dictionary = quest_mgr.get_quest_definition(q_id)
		var status: int = quest_mgr.get_quest_status(q_id)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 18)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		btn.clip_text = true
		btn.add_theme_font_size_override("font_size", 8)

		# Loại đã thể hiện bằng ô chứa nên không cần tiền tố [Chính]/[Phụ].
		var type_prefix := ""
		var status_badge := ""
		match status:
			0: # LOCKED
				status_badge = " (Khóa)"
				btn.modulate = Color(0.6, 0.6, 0.6)
			1: # AVAILABLE
				status_badge = " (Có thể nhận)"
				btn.modulate = Color(1.0, 0.9, 0.4)
			2: # ACTIVE
				status_badge = " (Đang làm)"
				btn.modulate = Color(0.3, 0.9, 1.0)
			3: # READY_TO_COMPLETE
				status_badge = " (★ Chờ trả)"
				btn.modulate = Color(0.3, 1.0, 0.6)
			4: # COMPLETED
				status_badge = " (Đã xong)"
				btn.modulate = Color(0.7, 0.7, 0.75)

		btn.text = type_prefix + def.get("title", str(q_id)) + status_badge
		btn.tooltip_text = btn.text
		btn.pressed.connect(func(): _select_quest(q_id))
		_category_lists[get_category(str(def.get("quest_type", "")))].add_child(btn)

	if _truth_button:
		_truth_button.text = "SỔ SỰ THẬT (%d mảnh)" % get_unlocked_truths().size()

	for list in _category_lists.values():
		if list.get_child_count() == 0:
			var empty := Label.new()
			empty.text = "Chưa có nhiệm vụ"
			empty.add_theme_font_size_override("font_size", 8)
			empty.modulate = Color(0.55, 0.58, 0.65)
			list.add_child(empty)

func _select_quest(quest_id: StringName) -> void:
	_showing_truth = false
	_set_quest_headers_visible(true)
	selected_quest_id = quest_id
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
		detail_status.text = "Trạng thái: " + quest_mgr.get_status_name(status)
		match status:
			1: detail_status.modulate = Color(1.0, 0.9, 0.3)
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
			r_lbl.add_theme_font_size_override("font_size", 8)
			r_lbl.text = "+ " + str(item)
			r_lbl.modulate = Color(1.0, 0.85, 0.4)
			detail_rewards_box.add_child(r_lbl)

	# 5. Nút hành động tương ứng với trạng thái
	if action_btn and status_info_label:
		match status:
			1: # AVAILABLE
				action_btn.visible = true
				action_btn.text = "Nhận nhiệm vụ"
				action_btn.disabled = false
				status_info_label.visible = false
			2: # ACTIVE
				action_btn.visible = false
				status_info_label.visible = true
				status_info_label.text = "Đang thực hiện mục tiêu..."
				status_info_label.modulate = Color(0.3, 0.85, 1.0)
			3: # READY_TO_COMPLETE
				action_btn.visible = true
				action_btn.text = "Hoàn thành & Nhận thưởng"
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
	var quest_mgr = get_node_or_null("/root/QuestManager")
	if not quest_mgr or selected_quest_id == StringName():
		return

	var status: int = quest_mgr.get_quest_status(selected_quest_id)
	if status == 1: # AVAILABLE -> Nhận
		quest_mgr.activate_quest(selected_quest_id)
	elif status == 3: # READY_TO_COMPLETE -> Trả
		quest_mgr.complete_quest(selected_quest_id)

	_refresh_quest_list()
	_update_selected_details()

func _on_quest_status_changed(_q_id: StringName, _new_status: int) -> void:
	if visible:
		_refresh_quest_list()
		if _showing_truth:
			show_truth_book()
		else:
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
