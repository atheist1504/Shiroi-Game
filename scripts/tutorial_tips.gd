extends Node

# TutorialTips (2026-12-20): gợi ý ngắn lần đầu gặp mỗi hệ thống chính (mảng 1 + 11).
# Khung "[HỆ THỐNG] Gợi ý" ở giữa phía trên, không dừng game, tự tắt sau SHOW_SECONDS;
# nhiều gợi ý cùng lúc thì xếp hàng. Gợi ý đã hiện lưu trong cờ WorldState SEEN_FLAG (mảng mã),
# nên tải save không hiện lại. Nội dung do Claude viết, chỉ nói cách chơi, không đụng cốt truyện.
# Mỗi nửa giây xem điều kiện (đọc trạng thái các hệ thống, không sửa gì của chúng).

const SEEN_FLAG: StringName = &"tips_seen"
const SHOW_SECONDS: float = 9.0
const CHECK_SECONDS: float = 0.5
const SYSTEM_COLOR := Color(0.45, 0.95, 0.85)
const TIPS: Dictionary = {
	"camp": "Trại đã mở. Bấm G để vào chế độ xây: Nhà ở làm Trại rộng ra, Kho chứa giữ đồ, tháp canh và rào chống quái. Nhấp chuột trái vào công trình để xem và nâng cấp.",
	"build_mode": "Chuột trái đặt công trình, chuột phải hủy, G hoặc Esc thoát. Công trình tốn nguyên liệu trong túi (B).",
	"storage": "Đứng cạnh Kho chứa bấm F để cất/lấy đồ. Trạm khai thác chở hàng về đây.",
	"station": "Trạm khai thác tự sinh tài nguyên. Bấm F cạnh trạm để thuê NPC hoặc giao nhân vật đúng nghề; kho trạm đầy thì người chở hàng mang về Kho chứa.",
	"gacha": "Đã có đủ Tinh Vẫn để triệu hồi. Bấm T mở bảng Triệu hồi; P để xếp đội, 1/2/3 để đổi người.",
	"level_up": "Lên cấp! Bấm C mở bảng Nhân vật: xem chỉ số, vũ khí và Cây kỹ năng (mở ô bằng điểm kỹ năng và Tinh Vẫn).",
	"raid": "Quái sắp đột kích Trại. Tháp canh chỉ bắn khi có người canh (F cạnh tháp). Rào chặn đường quái.",
	"damaged": "Có công trình bị hỏng. Đứng cạnh và bấm F để sửa bằng gỗ, đá trong túi.",
	"night": "Trời tối: quái gây sát thương mạnh hơn. Về Trại hoặc cẩn thận khi đi xa.",
	"map": "Bấm M mở bản đồ lớn. Cột đá dịch chuyển ◆ mở khi tới gần, bấm trên bản đồ để đi nhanh.",
	# (2026-12-21) Gợi ý cho phần mới: kỹ năng vùng, Sổ Sự Thật, bị làm chậm.
	"luu_anh": "Nhân vật chính có chiêu Lưu Ảnh. Đang ra sân bằng nhân vật chính, bấm Q để hồi máu và Năng lượng; ô Q cạnh E/R hiện thời gian chờ.",
	"truth_book": "Bảng nhiệm vụ (J) có mục Sổ Sự Thật: ghi những gì đã thấy và các câu hỏi chưa có lời đáp.",
	"slowed": "Trúng bào tử nên đi chậm một lúc. Lướt né (nhấn nhanh chuột phải) để tránh viên bào tử.",
}

var _queue: Array[String] = []
var _showing: String = ""
var _show_left: float = 0.0
var _check_left: float = 0.0
var _panel: PanelContainer = null
var _text: Label = null
var _title: Label = null
var _notice: String = "" # câu nhắc tại chỗ (mây đen, north_pass.gd): hiện tới khi bị xóa, gợi ý chờ phía sau

func _ready() -> void:
	add_to_group("tutorial_tips")
	_build_ui()
	var base := get_node_or_null("/root/BaseManager")
	if base and base.has_signal("build_mode_changed"):
		base.build_mode_changed.connect(func(active: bool) -> void:
			if active:
				request_tip("build_mode"))
	var party := get_node_or_null("/root/PartyManager")
	if party and party.has_signal("level_up"):
		party.level_up.connect(func(_c: StringName, _l: int) -> void: request_tip("level_up"))

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 60
	add_child(layer)
	_panel = PanelContainer.new()
	_panel.name = "TipPanel"
	# Giữa phía dưới, bên phải thẻ nhân vật và ô kỹ năng; không đè thông báo góc trái trên.
	_panel.position = Vector2(214, 0) # 2026-12-21: dời phải 18 để không che ô Q trên HUD
	_panel.custom_minimum_size = Vector2(300, 0)
	_panel.size = Vector2(300, 10)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.06, 0.08, 0.88)
	style.border_color = SYSTEM_COLOR
	style.set_border_width_all(1)
	style.set_content_margin_all(5)
	_panel.add_theme_stylebox_override("panel", style)
	layer.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	_panel.add_child(box)
	_title = Label.new()
	_title.text = "[HỆ THỐNG] Gợi ý"
	_title.add_theme_font_size_override("font_size", 8)
	_title.add_theme_color_override("font_color", SYSTEM_COLOR)
	box.add_child(_title)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(290, 0)
	_text.add_theme_font_size_override("font_size", 7)
	_text.add_theme_color_override("font_color", Color(0.92, 0.95, 0.95))
	box.add_child(_text)
	_panel.visible = false

# Đáy khung cách đáy màn 8 px (tính lại theo chiều cao chữ).
func _place_panel() -> void:
	var view_height := 360.0
	_panel.reset_size()
	_panel.position.y = view_height - _panel.size.y - 8.0

func is_seen(tip_id: String) -> bool:
	var world_state := get_node_or_null("/root/WorldState")
	var seen: Variant = world_state.get_flag(SEEN_FLAG, []) if world_state else []
	return seen is Array and (seen as Array).has(tip_id)

func set_notice(text: String) -> void:
	if text == _notice:
		return
	_notice = text
	_title.text = "[HỆ THỐNG] Thông báo" if text != "" else "[HỆ THỐNG] Gợi ý"
	_text.text = text if text != "" else str(TIPS.get(_showing, ""))
	_panel.visible = _text.text != ""
	_panel.reset_size()
	_place_panel.call_deferred()

func get_showing() -> String:
	return _showing

# Xếp gợi ý vào hàng nếu chưa từng hiện; ghi "đã xem" ngay để tải save không lặp.
func request_tip(tip_id: String) -> bool:
	if not TIPS.has(tip_id) or is_seen(tip_id) or _queue.has(tip_id) or _showing == tip_id:
		return false
	var world_state := get_node_or_null("/root/WorldState")
	if world_state:
		var seen: Array = (world_state.get_flag(SEEN_FLAG, []) as Array).duplicate() if world_state.get_flag(SEEN_FLAG, []) is Array else []
		seen.append(tip_id)
		world_state.set_flag(SEEN_FLAG, seen)
	_queue.append(tip_id)
	return true

func _process(delta: float) -> void:
	if _notice != "":
		return
	if _showing != "":
		_show_left -= delta
		if _show_left <= 0.0:
			_showing = ""
			_panel.visible = false
	if _showing == "" and not _queue.is_empty():
		_showing = _queue.pop_front()
		_text.text = TIPS[_showing]
		_panel.visible = true
		_panel.reset_size()
		_place_panel.call_deferred()
		_show_left = SHOW_SECONDS
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_SECONDS
	_check_conditions()

func _check_conditions() -> void:
	var night := get_parent().get_node_or_null("FirstNight") if get_parent() else null
	if night and bool(night.call("is_night_active")):
		return # đêm đầu có hướng dẫn riêng
	var base := get_node_or_null("/root/BaseManager")
	if base and bool(base.call("is_base_unlocked")):
		request_tip("camp")
	var has_storage := false
	var has_station := false
	var damaged := false
	for node in get_tree().get_nodes_in_group("placed_buildings"):
		var building := node as BaseBuilding
		if not building or building.is_preview:
			continue
		has_storage = has_storage or building.building_type_id == &"storage"
		has_station = has_station or building.is_station()
		damaged = damaged or building.current_health < building.max_health - 0.5
	if has_storage:
		request_tip("storage")
	if has_station:
		request_tip("station")
	if damaged:
		request_tip("damaged")
	var wallet := get_node_or_null("/root/WalletManager")
	if wallet and int(wallet.call("get_tinh_van")) >= 10:
		request_tip("gacha")
	var world_state := get_node_or_null("/root/WorldState")
	if world_state and float(world_state.get_flag(&"base_raid_warned_at", -1.0)) >= 0.0:
		request_tip("raid")
	var day_night := get_tree().get_first_node_in_group("day_night")
	if day_night and bool(day_night.call("is_night")):
		request_tip("night")
	if world_state and world_state.get_flag(&"waypoints_found", []) is Array and not (world_state.get_flag(&"waypoints_found", []) as Array).is_empty():
		request_tip("map")
	if world_state and world_state.get_flag(&"skill_luu_anh", false) == true:
		request_tip("luu_anh")
	var journal := get_parent().get_node_or_null("QuestJournal") if get_parent() else null
	if journal and journal.has_method("get_unlocked_truths") and not (journal.call("get_unlocked_truths") as Array).is_empty():
		request_tip("truth_book")
	var player := get_tree().get_first_node_in_group("player")
	if player and float(player.get("slow_left")) > 0.0:
		request_tip("slowed")
