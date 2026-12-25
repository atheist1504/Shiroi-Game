extends CanvasLayer

# (2026-12-25) Dòng nhắc nhiệm vụ đang theo dõi, dưới bản đồ nhỏ: tên, tiến độ, việc kế tiếp.
# Chọn nhiệm vụ ở nút Theo dõi trong Nhật ký; dấu trên bản đồ do minimap.gd vẽ.

const WIDTH: float = 170.0
const TOP: float = 124.0 # dưới dòng ngày giờ (day_night.gd)
const RIGHT: float = 632.0

var _title: Label
var _detail: Label

func _ready() -> void:
	layer = 15
	var box := VBoxContainer.new()
	box.position = Vector2(RIGHT - WIDTH, TOP)
	box.custom_minimum_size.x = WIDTH
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 0)
	add_child(box)
	_title = _make_label(box, 9, Color(1.0, 0.62, 0.45))
	_detail = _make_label(box, 8, Color(0.95, 0.95, 0.98))

func _make_label(parent: Node, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.custom_minimum_size.x = WIDTH
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("outline_size", 4)
	parent.add_child(label)
	return label

func _process(_delta: float) -> void:
	var quests := get_node("/root/QuestManager")
	var quest_id: StringName = quests.get_tracked_quest()
	# Đêm đầu có khung hướng dẫn riêng ở đúng chỗ này.
	var first_night := get_parent().get_node_or_null("FirstNight")
	visible = quest_id != &"" and not (first_night and first_night.is_night_active())
	if not visible:
		return
	var definition: Dictionary = quests.get_quest_definition(quest_id)
	var title := str(definition["title"]).get_slice("] ", 1) if str(definition["title"]).begins_with("[") else str(definition["title"])
	var objectives: Array = definition["objectives"]
	var done := 0
	var next: Dictionary = {}
	for objective in objectives:
		if quests.get_objective_progress(quest_id, objective["id"]) >= int(objective["required_amount"]):
			done += 1
		elif next.is_empty():
			next = objective
	if next.is_empty():
		_title.text = title
		_detail.text = "★ Đủ đồ, mở Nhật ký để nộp" if quests.is_delivery(quest_id) else "★ Xong, mở Nhật ký để nhận thưởng"
		return
	if objectives.size() > 1:
		_title.text = "%s: %d/%d" % [title, done, objectives.size()]
	else:
		_title.text = "%s: %d/%d" % [title, quests.get_objective_progress(quest_id, next["id"]), int(next["required_amount"])]
	_detail.text = str(next["description"])
