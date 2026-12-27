extends Node

signal build_mode_changed(is_active: bool)
signal storage_changed(building_id: StringName)
signal building_destroyed(instance_id: StringName)
signal building_moved(instance_id: StringName)
signal buildings_changed # xây, dời, phá, tải save: đất quanh nhà (build_dirt.gd) vẽ lại

const BASE_ID: StringName = &"hope_valley_base"
const BASE_NAME: String = "Trại"
const BASE_REGION_ID: StringName = &"forest_clearing"
const GRID_SIZE: int = 16
const STORAGE_SLOT_COUNT: int = 30 # Kho chứa cấp 1
const STORAGE_SLOTS_PER_LEVEL: int = 10
const STORAGE_MAX_SLOT_COUNT: int = 50
const STORAGE_INTERACTION_RANGE: float = 48.0
# Trại là một vòng tròn quanh đống lửa, nở rộng thêm mỗi khi xây một công trình.
const CAMP_CENTER: Vector2 = Vector2(944, 600)
const CAMP_RADIUS_START: float = 192.0
const CAMP_RADIUS_STEP: float = 32.0 # mỗi cấp Nhà ở
# Giá nâng Nhà ở lên cấp tương ứng.
const HOUSE_UPGRADE_COSTS: Dictionary = {2: {"wooden_plank": 10, "processed_stone": 4}, 3: {"wooden_plank": 14, "processed_stone": 8, "basic_building_kit": 1}}
const HOUSE_INTERACTION_RANGE: float = 28.0
# Nâng cấp công trình (docs/CAN_CU.md): cấp đích -> {"gold": vàng, "items": nguyên liệu}.
const UPGRADE_COST_STANDARD: Dictionary = {
	2: {"gold": 100, "items": {"wooden_plank": 6, "processed_stone": 3}},
	3: {"gold": 250, "items": {"wooden_plank": 10, "processed_stone": 6, "basic_building_kit": 1}},
}
const UPGRADE_COST_FENCE: Dictionary = {
	2: {"gold": 10, "items": {"wooden_plank": 1}}, # (2026-12-26) rào còn 1 ô nên giá bằng nửa khúc cũ
	3: {"gold": 25, "items": {"wooden_plank": 2, "processed_stone": 1}},
}
# Trạm khai thác xây ngoài Trại, trong khu đã khám phá của loại tài nguyên đó. Dược viên và Ruộng nằm trong vòng Trại (2026-12-27).
const STATION_REGIONS: Dictionary = {&"lumber_camp": &"zone_forest", &"stone_quarry": &"zone_stone_mine", &"iron_mine": &"zone_iron_mine", &"gold_mine": &"zone_gold_mine"}
const STATION_HIRE_GOLD: int = 50
# (2026-12-08) 320 -> 352 (22 ô): Trại nở tới cầu sông phía đông (sông cách đống lửa ~356 px).
const CAMP_RADIUS_MAX: float = 352.0
# Quanh đống lửa giữ trống để đi lại.
const CAMP_FIRE_CLEAR: float = 40.0
const BUILDING_SCENE: PackedScene = preload("res://scenes/base_building.tscn")
const BUILDING_DEFINITIONS: Dictionary = {
	&"storage": preload("res://data/buildings/storage.tres"),
	&"house": preload("res://data/buildings/house.tres"),
	&"watchtower": preload("res://data/buildings/watchtower.tres"),
	&"fence": preload("res://data/buildings/fence.tres"),
	&"lumber_camp": preload("res://data/buildings/lumber_camp.tres"),
	&"stone_quarry": preload("res://data/buildings/stone_quarry.tres"),
	&"iron_mine": preload("res://data/buildings/iron_mine.tres"),
	&"gold_mine": preload("res://data/buildings/gold_mine.tres"),
	&"herb_garden": preload("res://data/buildings/herb_garden.tres"),
	&"shop": preload("res://data/buildings/shop.tres"),
	&"well": preload("res://data/buildings/well.tres"),
	&"stone_wall": preload("res://data/buildings/stone_wall.tres"),
	&"gate": preload("res://data/buildings/gate.tres"),
	&"farm": preload("res://data/buildings/farm.tres"),
	&"kitchen": preload("res://data/buildings/kitchen.tres")
}
# Cửa hàng (docs/KINH_TE.md): giá gốc (vàng) mỗi món. Mua theo giá gốc (trừ giảm giá trong ngày),
# bán lại SHOP_SELL_PERCENT% giá gốc. Món không có giá thì không mua/bán được.
const SHOP_PRICES: Dictionary = {
	&"wood": 4, &"stone": 4, &"herb": 6, &"slime_gel": 6, &"seashell": 8,
	&"iron_ore": 12, &"gold_ore": 20, &"wolf_fang": 15, &"wind_crystal": 30,
	&"mat_hoa": 25, &"tinh_ngan": 35, &"truong_sinh_thao": 40, &"glow_mushroom": 18,
	&"wooden_plank": 20, &"processed_stone": 25, &"basic_building_kit": 60,
	&"wind_essence": 60, &"gold_bar": 60, &"exp_potion": 40,
	&"small_health_potion": 30, &"mana_potion": 30, &"large_health_potion": 70, &"honey_cake": 60,
	&"weapon_sword_1": 80, &"weapon_hammer_1": 80, &"weapon_bow_1": 80, &"weapon_magic_1": 80, &"weapon_spear_1": 80,
	&"weapon_sword_2": 200, &"weapon_hammer_2": 200, &"weapon_bow_2": 200, &"weapon_magic_2": 200, &"weapon_spear_2": 200,
	&"weapon_sword_3": 450, &"weapon_hammer_3": 450, &"weapon_bow_3": 450, &"weapon_magic_3": 450, &"weapon_spear_3": 450,
}
const SHOP_SELL_PERCENT := 50
# (2026-12-26) Giới hạn mỗi ngày (theo lịch máy) cho các nguồn làm lại được mãi, chống lạm phát.
# Đếm trong cờ DAILY_FLAG = {"day": ngày, khóa: đã dùng}; exp_potion chung Cửa hàng và thương nhân lang thang.
const DAILY_FLAG: StringName = &"daily_limits"
const DAILY_LIMITS: Dictionary = {"sell_gold": 300, "exp_potion": 3, "raid_reward": 3, "ore_gold": 600}
# (2026-12-27) Kệ hàng cố định: nguyên liệu thường và vũ khí, ngày nào cũng có. Mục giảm giá bên cạnh đổi theo ngày
# (lịch máy): SHOP_DEAL_COUNT món giảm 10–40%, lấy từ kệ và SHOP_DEAL_ONLY (chỉ bán khi vào mục giảm giá).
const SHOP_POOL: Array[StringName] = [
	&"wood", &"stone", &"herb", &"slime_gel", &"seashell", &"iron_ore", &"gold_ore", &"wolf_fang",
	&"wooden_plank", &"processed_stone", &"basic_building_kit",
	&"weapon_sword_1", &"weapon_hammer_1", &"weapon_bow_1", &"weapon_magic_1", &"weapon_spear_1",
]
const SHOP_DEAL_ONLY: Array[StringName] = [&"wind_crystal", &"small_health_potion", &"mana_potion"]
const SHOP_DEAL_COUNT := 3
# Cửa hàng theo cấp (cấp cao nhất trong các Cửa hàng đã xây): mỗi cấp thêm 1 món giảm giá, giảm sâu thêm
# SHOP_DISCOUNT_BONUS_PER_LEVEL%; cấp 2 bán thêm vũ khí bậc 2, cấp 3 thêm vũ khí bậc 3 và có thể giảm giá
# Vàng khối, Bình kinh nghiệm.
const SHOP_DISCOUNT_BONUS_PER_LEVEL := 5
const SHOP_MAX_DISCOUNT := 50
const SHOP_POOL_BY_LEVEL: Dictionary = {
	2: [&"weapon_sword_2", &"weapon_hammer_2", &"weapon_bow_2", &"weapon_magic_2", &"weapon_spear_2"],
	3: [&"weapon_sword_3", &"weapon_hammer_3", &"weapon_bow_3", &"weapon_magic_3", &"weapon_spear_3"],
}
const SHOP_DEAL_ONLY_BY_LEVEL: Dictionary = {3: [&"gold_bar", &"exp_potion"]}
# Lệch ngày cho nút F3 "Cửa hàng sang ngày mới" và kiểm thử; không lưu.
var shop_day_offset: int = 0
const SHOP_PANEL := preload("res://scripts/shop_panel.gd")
var _shop_panel: CanvasLayer = null

const PANEL_ACTIONS: Array[StringName] = [&"toggle_inventory", &"toggle_journal", &"open_party", &"open_character", &"open_library", &"open_gacha"]
var is_build_mode: bool = false
const STAFF_PANEL := preload("res://scripts/staff_panel.gd")
var _staff_panel: CanvasLayer = null
const BUILDING_PANEL := preload("res://scripts/building_panel.gd")
var _building_panel: CanvasLayer = null
# Có quái còn sống trong khoảng này quanh người chơi thì nhấp chuột là đánh, không mở bảng công trình.
const BUILDING_CLICK_ENEMY_RANGE: float = 200.0
var _selected_type: StringName = &""
var _preview: Node2D = null
# (2026-12-22) Xoay và dời công trình trong chế độ G: R đổi hướng công trình đang cầm (BaseBuilding.turned);
# chưa chọn công trình mà bấm chuột trái vào công trình đã xây thì nhấc nó lên (ẩn, tắt va chạm), đặt lại chỗ
# mới không tốn nguyên liệu, giữ nguyên cấp, máu, thợ, kho; chuột phải / Esc / G trả về chỗ cũ.
var _turned: bool = false
var _moving: BaseBuilding = null
# (2026-12-26) Giữ chuột kéo để xây rào, tường; phá bỏ (X khi đang cầm công trình đã xây, bấm hai lần).
var _dragging: bool = false
var _drag_cell: Vector2i = Vector2i.ZERO
const DEMOLISH_REFUND: float = 0.8
var _demolish_armed: bool = false
var _demolish_button: Button = null
var _build_ui: CanvasLayer = null
var _build_panel: PanelContainer = null
var _build_status_panel: PanelContainer = null
var _status_label: Label = null
var _building_buttons: Dictionary = {}
var _next_instance_number: int = 1
var _is_loading: bool = false
var _placement_in_progress: bool = false
var _storage_inventories: Dictionary = {}
var is_storage_interaction_open: bool = false
var _storage_ui: CanvasLayer = null
var _storage_panel: PanelContainer = null
var _storage_status_label: Label = null
var _storage_title: Label = null
var _storage_upgrade_button: Button = null
var _storage_inventory_status: Label = null
var _storage_selection_label: Label = null
var _storage_detail_icon: TextureRect = null
var _storage_detail_desc: Label = null
var _storage_feedback_label: Label = null
var _storage_deposit_button: Button = null
var _storage_withdraw_button: Button = null
var _storage_amount_spin: SpinBox = null
var _storage_transfer_pending: bool = false
var _player_storage_slots: Array[Button] = []
var _base_storage_slots: Array[Button] = []
var _selected_storage_source: StringName = &""
var _selected_storage_slot: int = -1
var _active_storage_building_id: StringName = &""


# (2026-12-21) Biểu tượng nhỏ cho công trình vẽ bằng code (bảng Xây dựng), khung 20x22.
class BuildIcon extends Control:
	var type_id: StringName = &""
	var base_color: Color = Color.GRAY

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var line := Color(0.12, 0.08, 0.06)
		var stone := Color(0.6, 0.58, 0.55)
		var stone_d := Color(0.42, 0.4, 0.38)
		var wood := Color(0.62, 0.42, 0.24)
		match type_id:
			&"well":
				draw_rect(Rect2(w * 0.15, h * 0.45, w * 0.7, h * 0.4), stone)
				draw_rect(Rect2(w * 0.15, h * 0.45, w * 0.7, h * 0.4), line, false, 1.0)
				draw_rect(Rect2(w * 0.25, h * 0.5, w * 0.5, h * 0.12), Color(0.3, 0.55, 0.85))
				draw_rect(Rect2(w * 0.18, h * 0.12, 2, h * 0.34), wood)
				draw_rect(Rect2(w * 0.78, h * 0.12, 2, h * 0.34), wood)
				draw_rect(Rect2(w * 0.12, h * 0.1, w * 0.76, 3), Color(0.55, 0.25, 0.2))
			&"stone_wall":
				for row in 3:
					for col in 3:
						var off := 0.0 if row % 2 == 0 else w * 0.15
						var r := Rect2(w * 0.05 + col * w * 0.3 + off - (w * 0.15 if row % 2 == 1 and col == 2 else 0.0), h * 0.2 + row * h * 0.22, w * 0.28, h * 0.2)
						draw_rect(r, stone if (row + col) % 2 == 0 else stone_d)
						draw_rect(r, line, false, 1.0)
			&"gate":
				draw_rect(Rect2(w * 0.08, h * 0.15, 3, h * 0.75), wood.darkened(0.2))
				draw_rect(Rect2(w * 0.92 - 3, h * 0.15, 3, h * 0.75), wood.darkened(0.2))
				draw_rect(Rect2(w * 0.08 + 3, h * 0.3, w * 0.38, h * 0.55), wood)
				draw_rect(Rect2(w * 0.54, h * 0.3, w * 0.38 - 3, h * 0.55), wood)
				draw_line(Vector2(w * 0.5, h * 0.3), Vector2(w * 0.5, h * 0.85), line, 1.0)
				draw_rect(Rect2(w * 0.08, h * 0.12, w * 0.84, 3), Color(0.45, 0.3, 0.18))
			&"farm":
				draw_rect(Rect2(w * 0.08, h * 0.3, w * 0.84, h * 0.6), Color(0.42, 0.28, 0.16))
				for k in 3:
					var y := h * 0.42 + k * h * 0.17
					draw_line(Vector2(w * 0.12, y), Vector2(w * 0.88, y), Color(0.3, 0.2, 0.12), 1.0)
					for m in 3:
						var x := w * 0.25 + m * w * 0.25
						draw_line(Vector2(x, y), Vector2(x, y - 3), Color(0.45, 0.8, 0.35), 1.0)
			&"kitchen":
				draw_rect(Rect2(w * 0.2, h * 0.7, w * 0.6, h * 0.15), Color(0.4, 0.38, 0.36))
				draw_colored_polygon(PackedVector2Array([Vector2(w * 0.35, h * 0.72), Vector2(w * 0.5, h * 0.5), Vector2(w * 0.65, h * 0.72)]), Color(1.0, 0.6, 0.2))
				draw_rect(Rect2(w * 0.22, h * 0.3, w * 0.56, h * 0.28), Color(0.25, 0.25, 0.28))
				draw_rect(Rect2(w * 0.22, h * 0.3, w * 0.56, h * 0.28), line, false, 1.0)
				draw_line(Vector2(w * 0.4, h * 0.25), Vector2(w * 0.45, h * 0.1), Color(0.85, 0.85, 0.9, 0.7), 1.0)
				draw_line(Vector2(w * 0.58, h * 0.25), Vector2(w * 0.55, h * 0.12), Color(0.85, 0.85, 0.9, 0.7), 1.0)
			_:
				draw_rect(Rect2(Vector2.ZERO, size), base_color)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_create_build_ui()
	_create_storage_ui()
	_staff_panel = STAFF_PANEL.new()
	_staff_panel.name = "StaffPanel"
	add_child(_staff_panel)
	_shop_panel = SHOP_PANEL.new()
	_shop_panel.name = "ShopPanel"
	add_child(_shop_panel)
	_building_panel = BUILDING_PANEL.new()
	_building_panel.name = "BuildingPanel"
	add_child(_building_panel)
	var inventory := get_node_or_null("/root/InventoryManager")
	if inventory and inventory.has_signal("inventory_changed"):
		inventory.inventory_changed.connect(_on_storage_inventory_changed)
	storage_changed.connect(_on_storage_changed)

func _process(_delta: float) -> void:
	if is_storage_interaction_open:
		var active_storage := _find_building_by_id(_active_storage_building_id)
		if not active_storage or StringName(str(active_storage.get("building_type_id"))) != &"storage":
			close_storage_interaction()
		return
	if not is_build_mode:
		return
	# Thời gian đang ngưng nên công trình không tự làm mờ được, làm mờ thay cho chúng.
	for building in get_tree().get_nodes_in_group("placed_buildings"):
		if building.get("building_type_id") not in BaseBuilding.BARRIER_TYPES:
			(building as Node2D).modulate.a = BaseBuilding.FADE_BUILDING
	if not is_instance_valid(_preview):
		_build_status_panel.visible = false # chưa chọn công trình thì không có gì để nhắc
		return
	if _other_modal_is_open():
		_exit_build_mode()
		return
	var grid_pos := _world_to_grid(_mouse_world_position())
	_preview.call("set_grid", grid_pos)
	if _selected_type in BaseBuilding.LINKED_TYPES:
		_preview.call("set_links", _links_at(_preview.call("get_cell_rect").position, _barrier_cells()))
	var placement_reason := "Chưa chọn công trình."
	if _selected_type != StringName():
		placement_reason = _get_placement_block_reason(_selected_type, grid_pos, _turned, _moving)
		if placement_reason.is_empty() and not is_instance_valid(_moving):
			placement_reason = _get_cost_block_reason(get_definition(_selected_type))
	_preview.call("set_preview_valid", _selected_type != StringName() and placement_reason.is_empty())
	if _status_label:
		var validity_text := "Vị trí hợp lệ — Chuột trái để đặt." if placement_reason.is_empty() else placement_reason
		var action := "Dời" if is_instance_valid(_moving) else "Đặt"
		var hint := "R: Xoay • Chuột phải: Hủy"
		if _selected_type in BaseBuilding.LINKED_TYPES:
			hint = "Giữ chuột kéo: xây cả đường • Chuột phải: Hủy" if not is_instance_valid(_moving) else "Chuột phải: Hủy"
		if is_instance_valid(_moving):
			hint += " • X: Phá bỏ"
		_build_status_panel.visible = true
		_status_label.text = "%s\nChuột trái: %s • %s" % [validity_text, action, hint]

func _is_typing() -> bool:
	var focus := get_viewport().gui_get_focus_owner()
	return focus is LineEdit or focus is TextEdit

func _input(event: InputEvent) -> void:
	# Đang gõ chữ (ví dụ ô đặt tên) thì phím G là chữ, không phải phím xây dựng.
	if event is InputEventKey and _is_typing():
		return
	if is_storage_interaction_open:
		if event is InputEventKey:
			var storage_key := event as InputEventKey
			if storage_key.pressed and not storage_key.echo and (storage_key.physical_keycode == KEY_ESCAPE or storage_key.is_action_pressed("pause_game")):
				close_storage_interaction()
			get_viewport().set_input_as_handled()
		return

	if not is_build_mode:
		var pressed_build_key: bool = false
		if event.is_action_pressed("toggle_build_mode"):
			pressed_build_key = true
		if event is InputEventKey:
			var key_event: InputEventKey = event as InputEventKey
			if key_event.pressed and not key_event.echo and key_event.physical_keycode == KEY_G:
				pressed_build_key = true
		if pressed_build_key:
			if get_tree().paused:
				# Debug pauses the game. Let G close that panel and enter build mode
				# directly, so the unlocked base is still reachable from the debug flow.
				var root := get_tree().current_scene
				var debug_panel: Node = null
				if root:
					debug_panel = root.get_node_or_null("DebugPanel")
				if debug_panel and bool(debug_panel.get("visible")):
					if debug_panel.has_method("toggle_visibility"):
						debug_panel.call("toggle_visibility", false)
					else:
						debug_panel.set("visible", false)
						get_tree().paused = false
				if not get_tree().paused:
					_enter_build_mode()
			else:
				_enter_build_mode()
			get_viewport().set_input_as_handled()
			return
		if _is_interact_pressed(event) and (_try_repair_nearby() or _try_open_nearby_storage() or _try_use_nearby_building()):
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _try_click_building((event as InputEventMouseButton).position):
			get_viewport().set_input_as_handled()
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE or event.physical_keycode == KEY_G:
			_exit_build_mode()
			get_viewport().set_input_as_handled()
			return
		if event.physical_keycode == KEY_R or event.is_action_pressed("skill_r"):
			rotate_placement()
			get_viewport().set_input_as_handled()
			return
		if event.physical_keycode == KEY_X and is_instance_valid(_moving):
			_press_demolish()
			get_viewport().set_input_as_handled()
			return
		# (2026-12-26) Mỗi lúc một bảng: đang xây thì phím mở bảng khác không chạy.
		if event.physical_keycode == KEY_M or PANEL_ACTIONS.any(func(action: StringName) -> bool: return InputMap.has_action(action) and event.is_action_pressed(action)):
			_notify("Thoát xây dựng (G) trước đã.", true)
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseMotion and _dragging:
		if (event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT and _selected_type in BaseBuilding.LINKED_TYPES and not is_instance_valid(_moving):
			drag_build_to(_world_to_grid(_screen_to_world((event as InputEventMouseMotion).position)))
		else:
			_dragging = false
		return

	# _input runs before Control nodes handle mouse clicks. This allows world clicks
	# to reach the autoload even when GUI controls consume the later event stage.
	if not (event is InputEventMouseButton):
		return
	var mouse_event := event as InputEventMouseButton
	if not mouse_event.pressed:
		_dragging = false
		return
	if mouse_event.button_index == MOUSE_BUTTON_RIGHT:
		_cancel_placement()
		get_viewport().set_input_as_handled()
		return
	var hovered_control := get_viewport().gui_get_hovered_control()
	if hovered_control:
		if _is_build_ui_control(hovered_control):
			return
		if not _is_world_environment_control(hovered_control):
			if mouse_event.button_index == MOUSE_BUTTON_LEFT and _selected_type != StringName():
				_notify("Không đặt được: chuột đang nằm trên giao diện '%s'. Hãy nhấp vào bản đồ." % hovered_control.name, true)
			return
	if mouse_event.button_index == MOUSE_BUTTON_LEFT and is_instance_valid(_moving):
		finish_move(_world_to_grid(_screen_to_world(mouse_event.position)))
		get_viewport().set_input_as_handled()
	elif mouse_event.button_index == MOUSE_BUTTON_LEFT and _selected_type != StringName():
		var pressed_grid := _world_to_grid(_screen_to_world(mouse_event.position))
		place_building(_selected_type, pressed_grid, _turned)
		_dragging = _selected_type in BaseBuilding.LINKED_TYPES
		_drag_cell = pressed_grid
		get_viewport().set_input_as_handled()
	elif mouse_event.button_index == MOUSE_BUTTON_LEFT:
		var picked := building_at(_screen_to_world(mouse_event.position))
		if picked and start_move(picked):
			get_viewport().set_input_as_handled()

func _enter_build_mode() -> void:
	var player := _get_player()
	if not player:
		_notify("Không tìm thấy Shiroi trong khu vực hiện tại.", true)
		return
	if not is_base_unlocked(BASE_ID):
		_notify("Trại chưa được mở khóa. Hãy mở khóa Trại trước.", true)
		return
	if _other_modal_is_open():
		_notify("Hãy đóng bảng đang mở trước khi vào chế độ xây dựng.", true)
		return
	if not is_instance_valid(_build_ui) or not is_instance_valid(_build_panel):
		push_error("BaseManager: Build Mode UI chưa được khởi tạo.")
		_notify("Không thể mở giao diện xây dựng. Hãy khởi động lại game.", true)
		return
	is_build_mode = true
	# (2026-12-27, chủ dự án) Xây thì ngưng thời gian: quái, đồng hồ, thợ đứng yên; riêng nhân vật vẫn đi được để tới chỗ xây.
	get_tree().paused = true
	if player.process_mode == Node.PROCESS_MODE_INHERIT:
		player.process_mode = Node.PROCESS_MODE_ALWAYS
	_selected_type = &""
	_build_ui.visible = true
	_build_panel.visible = true
	_update_build_ui()
	build_mode_changed.emit(true)

func _exit_build_mode() -> void:
	if not is_build_mode:
		return
	_cancel_move()
	_dragging = false
	is_build_mode = false
	var player := _get_player()
	if player and player.process_mode == Node.PROCESS_MODE_ALWAYS:
		player.process_mode = Node.PROCESS_MODE_INHERIT
	if not _other_modal_is_open():
		get_tree().paused = false
	_selected_type = &""
	_build_panel.visible = false
	_build_ui.visible = false
	_clear_preview()
	build_mode_changed.emit(false)

func _cancel_placement() -> void:
	_cancel_move()
	_selected_type = &""
	_clear_preview()
	_update_build_ui()

# R: đổi hướng công trình đang cầm (xây mới hoặc đang dời).
func rotate_placement() -> void:
	if not is_instance_valid(_preview) or _selected_type in BaseBuilding.LINKED_TYPES:
		return
	_turned = not _turned
	_preview.call("set_turned", _turned)

# (2026-12-26) Kéo chuột xây rào, tường: đặt lần lượt mọi ô từ ô trước tới ô này. Ô vướng thì bỏ qua,
# hết nguyên liệu thì báo một lần rồi ngừng kéo.
func drag_build_to(grid: Vector2i) -> int:
	var built := 0
	var definition := get_definition(_selected_type)
	while _drag_cell != grid and definition:
		var step := grid - _drag_cell
		# Đi từng cạnh ô (không chéo góc) để hàng rào kín.
		_drag_cell += Vector2i(signi(step.x), 0) if absi(step.x) >= absi(step.y) else Vector2i(0, signi(step.y))
		if not _get_placement_block_reason(_selected_type, _drag_cell).is_empty():
			continue
		var cost_reason := _get_cost_block_reason(definition)
		if not cost_reason.is_empty():
			_notify(cost_reason, true)
			_dragging = false
			break
		if _place_building_transaction(_selected_type, _drag_cell, false, true):
			built += 1
	return built

# Ô có rào, tường hoặc cổng -> công trình (để biết rào nối về phía nào).
func _barrier_cells() -> Dictionary:
	var cells := {}
	for node in get_tree().get_nodes_in_group("placed_buildings"):
		var building := node as BaseBuilding
		if not building or building == _moving or building.is_queued_for_deletion() or not building.building_type_id in BaseBuilding.BARRIER_TYPES:
			continue
		var rect := building.get_cell_rect()
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				cells[Vector2i(x, y)] = building
	return cells

func _links_at(cell: Vector2i, cells: Dictionary) -> int:
	var links := 0
	var sides := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
	for i in 4:
		var other: BaseBuilding = cells.get(cell + sides[i], null)
		# Cổng chỉ nối ở hai đầu.
		if other and (other.building_type_id != &"gate" or other.turned == (i % 2 == 0)):
			links |= 1 << i
	return links

func _refresh_buildings() -> void:
	var cells := _barrier_cells()
	for cell in cells:
		var building: BaseBuilding = cells[cell]
		if building.building_type_id in BaseBuilding.LINKED_TYPES:
			building.set_links(_links_at(cell, cells))
	buildings_changed.emit()

# Vật liệu trả lại khi phá: 80% giá xây và nâng cấp, làm tròn gần nhất, không trả vàng.
func get_demolish_refund(building: BaseBuilding) -> Dictionary:
	var spent: Dictionary = {}
	var parts: Array[Dictionary] = [get_definition(building.building_type_id).costs]
	for reached in range(2, building.level + 1):
		if building.building_type_id == &"house":
			parts.append(HOUSE_UPGRADE_COSTS[reached])
		else:
			parts.append((UPGRADE_COST_FENCE if building.building_type_id == &"fence" else UPGRADE_COST_STANDARD)[reached]["items"])
	for part in parts:
		for item_id in part:
			var key := StringName(str(item_id))
			spent[key] = int(spent.get(key, 0)) + int(part[item_id])
	var refund: Dictionary = {}
	for item_id in spent:
		var amount := roundi(spent[item_id] * DEMOLISH_REFUND)
		if amount > 0:
			refund[item_id] = amount
	return refund

# Phá công trình, đồ trong Kho hoặc kho trạm chuyển đi trước. Trả lý do nếu không phá được.
func demolish_building(building: BaseBuilding) -> String:
	if not is_instance_valid(building) or building.is_preview:
		return "Không có công trình để phá."
	var cargo := get_demolish_refund(building)
	var stored: Dictionary = {}
	if building.building_type_id == &"storage":
		for slot in _get_or_create_storage_slots(building.instance_id):
			if slot["item_id"] != StringName():
				stored[slot["item_id"]] = int(stored.get(slot["item_id"], 0)) + int(slot["amount"])
	var gold_ore := 0
	for item_id in building.stock:
		var key := StringName(str(item_id))
		if key == &"gold_ore":
			gold_ore = int(building.stock[item_id])
		else:
			stored[key] = int(stored.get(key, 0)) + int(building.stock[item_id])
	for item_id in stored:
		cargo[item_id] = int(cargo.get(item_id, 0)) + int(stored[item_id])
	if not _stash_cargo(cargo, building.instance_id):
		return "Không đủ chỗ chứa đồ và vật liệu trả lại. Hãy dọn túi hoặc Kho khác trước."
	earn_ore_gold(gold_ore)
	building.stock = {}
	var refund := get_demolish_refund(building)
	var display_name := str(get_definition(building.building_type_id).display_name)
	_remove_building(building)
	_notify("Đã phá %s%s." % [display_name, "" if refund.is_empty() else ", nhận lại " + _format_costs(refund)])
	return ""

# Cất hết hàng vào túi, phần túi không chứa nổi vào các Kho khác. Không đủ chỗ thì không đổi gì.
func _stash_cargo(cargo: Dictionary, except_id: StringName) -> bool:
	var inventory := get_node("/root/InventoryManager")
	var bag: Array[Dictionary] = []
	for slot in inventory.get_all_slots():
		bag.append((slot as Dictionary).duplicate())
	var staged: Dictionary = {}
	for id in _storage_ids():
		if id != except_id:
			staged[id] = _copy_storage_slots(_get_or_create_storage_slots(id))
	var to_bag: Dictionary = {}
	for item_id in cargo:
		for i in int(cargo[item_id]):
			if _add_to_storage_slots(bag, item_id, 1):
				to_bag[item_id] = int(to_bag.get(item_id, 0)) + 1
				continue
			var placed := false
			for id in staged:
				if _add_to_storage_slots(staged[id], item_id, 1):
					placed = true
					break
			if not placed:
				return false
	for item_id in to_bag:
		inventory.add_item(item_id, to_bag[item_id])
	for id in staged:
		_storage_inventories[id] = staged[id]
		storage_changed.emit(id)
	return true

func _press_demolish() -> void:
	if not is_instance_valid(_moving):
		return
	if not _demolish_armed:
		_demolish_armed = true
		_update_build_ui()
		return
	var building := _moving
	_cancel_placement()
	var reason := demolish_building(building)
	if not reason.is_empty():
		_notify(reason, true)

# Công trình đã xây có ô nền chứa điểm này (để nhấc lên dời chỗ).
func building_at(world_position: Vector2) -> BaseBuilding:
	for node in get_tree().get_nodes_in_group("placed_buildings"):
		var building := node as BaseBuilding
		if not building or building.is_preview or building.is_queued_for_deletion() or not building.visible:
			continue
		var footprint := building.get_footprint()
		if Rect2(building.global_position - footprint * 0.5, footprint).has_point(world_position):
			return building
	return null

func start_move(building: BaseBuilding) -> bool:
	if not is_build_mode or not is_instance_valid(building) or is_instance_valid(_moving):
		return false
	if not select_building(building.building_type_id):
		return false
	_moving = building
	_demolish_armed = false
	building.visible = false
	var col := building.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col:
		col.set_deferred("disabled", true)
	_turned = building.turned
	_preview.call("set_turned", _turned)
	_refresh_buildings()
	_update_build_ui()
	return true

func finish_move(grid_pos: Vector2i) -> bool:
	if not is_instance_valid(_moving):
		return false
	var reason := _get_placement_block_reason(_moving.building_type_id, grid_pos, _turned, _moving)
	if not reason.is_empty():
		_notify(reason, true)
		return false
	var building := _moving
	_moving = null
	building.set_turned(_turned)
	building.set_grid(grid_pos)
	_restore_moved(building)
	_clear_resources_under(building, get_definition(building.building_type_id))
	_selected_type = &""
	_clear_preview()
	_update_build_ui()
	building_moved.emit(building.instance_id)
	_notify("Đã dời %s." % get_definition(building.building_type_id).display_name)
	return true

func _cancel_move() -> void:
	if not is_instance_valid(_moving):
		_moving = null
		return
	var building := _moving
	_moving = null
	_restore_moved(building)

func _restore_moved(building: BaseBuilding) -> void:
	building.visible = true
	var col := building.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col:
		col.set_deferred("disabled", false)
	building.queue_redraw()
	_refresh_buildings()

func select_building(building_type_id: StringName) -> bool:
	if not is_build_mode or not BUILDING_DEFINITIONS.has(building_type_id):
		return false
	_selected_type = building_type_id
	_clear_preview()
	var def := get_definition(building_type_id)
	_preview = BUILDING_SCENE.instantiate() as Node2D
	if not _preview:
		_selected_type = &""
		return false
	_preview.call("configure", def, &"preview", BASE_ID, Vector2i.ZERO, true, _turned)
	var current_scene := get_tree().current_scene
	if not current_scene:
		_preview.free()
		_preview = null
		return false
	current_scene.add_child(_preview)
	_update_build_ui()
	return true

func get_definition(building_type_id: StringName) -> BuildingDefinition:
	return BUILDING_DEFINITIONS.get(building_type_id) as BuildingDefinition

func is_base_unlocked(base_id: StringName = BASE_ID) -> bool:
	var world_state := get_node_or_null("/root/WorldState")
	return bool(world_state.call("get_flag", _base_unlock_flag(base_id), false)) if world_state else false

func unlock_base_for_debug(base_id: StringName = BASE_ID) -> bool:
	if base_id != BASE_ID:
		return false
	var world_state := get_node_or_null("/root/WorldState")
	if not world_state:
		return false
	world_state.call("set_flag", _base_unlock_flag(base_id), true)
	_notify("Đã mở khóa căn cứ %s (Debug)." % BASE_NAME)
	_update_build_ui()
	return true

func get_current_region_id() -> StringName:
	return BASE_REGION_ID

func get_current_base_id() -> StringName:
	var player := _get_player()
	return BASE_ID if player and is_in_camp(player.global_position) else StringName()

# Bán kính Trại hiện tại: rộng thêm theo tổng cấp các Nhà ở (xây mới = cấp 1).
func get_camp_radius() -> float:
	return minf(CAMP_RADIUS_START + CAMP_RADIUS_STEP * get_house_level_total(), CAMP_RADIUS_MAX)

func get_house_level_total() -> int:
	var total := 0
	for building in get_tree().get_nodes_in_group("placed_buildings"):
		if is_instance_valid(building) and building.get("building_type_id") == &"house":
			total += int(building.get("level"))
	return total

# (2026-12-20) Chỗ ngủ (giả định của Claude, xem docs/CAN_CU.md): mỗi cấp Nhà ở có BEDS_PER_HOUSE_LEVEL chỗ.
# Người làm (NPC thuê + nhân vật gacha ở trạm và tháp canh) nhiều hơn chỗ ngủ thì người làm ở trạm khai thác
# chỉ còn x SLEEP_WORK_PENALTY.
const BEDS_PER_HOUSE_LEVEL: int = 2
const SLEEP_WORK_PENALTY: float = 0.85

func get_bed_count() -> int:
	return BEDS_PER_HOUSE_LEVEL * get_house_level_total()

func get_sleeper_count() -> int:
	var total := 0
	for node in get_tree().get_nodes_in_group("placed_buildings"):
		var building := node as BaseBuilding
		if building and not building.is_preview and not building.is_queued_for_deletion() and building.is_staffable():
			total += building.worker_count()
	return total

func lacks_beds() -> bool:
	return get_sleeper_count() > get_bed_count()

func get_worker_sleep_factor() -> float:
	return SLEEP_WORK_PENALTY if lacks_beds() else 1.0

func _beds_text() -> String:
	var text := "Chỗ ngủ: %d/%d" % [get_sleeper_count(), get_bed_count()]
	if lacks_beds():
		text += " - thiếu, người làm chậm -%d%%" % int(round((1.0 - SLEEP_WORK_PENALTY) * 100))
	return text

func is_in_camp(world_position: Vector2) -> bool:
	return world_position.distance_to(CAMP_CENTER) <= get_camp_radius()

func _camp_encloses(bounds: Rect2) -> bool:
	var radius := get_camp_radius()
	for corner in [bounds.position, Vector2(bounds.end.x, bounds.position.y), bounds.end, Vector2(bounds.position.x, bounds.end.y)]:
		if (corner as Vector2).distance_to(CAMP_CENTER) > radius:
			return false
	return true

# Trạm phải nằm gọn trong khu của nó và khu đó đã được khám phá.
func _station_region_block_reason(building_type_id: StringName, bounds: Rect2) -> String:
	var region_id: StringName = STATION_REGIONS[building_type_id]
	var zone := _find_zone(region_id)
	var zone_name := str(zone.get("zone_title")) if zone else str(region_id)
	var world_state := get_node_or_null("/root/WorldState")
	if not world_state or not bool(world_state.call("is_region_discovered", region_id)):
		return "Cần khám phá %s trước." % zone_name
	if not zone or not Rect2(zone.global_position, zone.get("zone_size")).encloses(bounds):
		return "%s phải đặt trong %s." % [get_definition(building_type_id).display_name, zone_name]
	return ""

func _find_zone(region_id: StringName) -> Node2D:
	var scene := get_tree().current_scene
	var zones := scene.get_node_or_null("Environment/Zones") if scene else null
	if not zones:
		return null
	for zone in zones.get_children():
		if zone.get("region_id") == region_id:
			return zone as Node2D
	return null

func get_building_count(base_id: StringName = BASE_ID) -> int:
	var count := 0
	for building in get_tree().get_nodes_in_group("placed_buildings"):
		if is_instance_valid(building) and building.get("base_id") == base_id:
			count += 1
	return count

func can_place_at(building_type_id: StringName, grid_pos: Vector2i, turned: bool = false) -> bool:
	return _get_placement_block_reason(building_type_id, grid_pos, turned).is_empty()

func crafting_station_rect(station: Node2D) -> Rect2:
	return Rect2(station.global_position - Vector2(12, 9), Vector2(24, 17))

# Công trình đang cầm, cho lưới ô (build_grid.gd). Rỗng khi chưa chọn; "zone" chỉ có với trạm
# (khung khu phải đặt, kích thước 0 là đặt đâu cũng được).
func get_held_placement() -> Dictionary:
	if not is_instance_valid(_preview) or _selected_type == StringName():
		return {}
	var footprint: Vector2 = _preview.call("get_footprint")
	var held := {
		"bounds": Rect2(_preview.global_position - footprint * 0.5, footprint),
		"valid": _preview.get("_placement_valid"),
		"barrier": _selected_type in BaseBuilding.BARRIER_TYPES,
		"moving": _moving,
	}
	if STATION_REGIONS.has(_selected_type):
		var zone := _find_zone(STATION_REGIONS[_selected_type])
		held["zone"] = Rect2(zone.global_position, zone.get("zone_size")) if zone else Rect2()
	return held

# ignore: công trình đang được dời (không tự chặn chính nó).
func _get_placement_block_reason(building_type_id: StringName, grid_pos: Vector2i, turned: bool = false, ignore: Node = null) -> String:
	var def := get_definition(building_type_id)
	if not def:
		return "Không tìm thấy dữ liệu công trình."
	if not is_base_unlocked(BASE_ID):
		return "Căn cứ chưa được mở khóa."
	var cells := BaseBuilding.footprint_cells_for(building_type_id, def.footprint_cells, turned and not building_type_id in BaseBuilding.LINKED_TYPES)
	var center := BaseBuilding.center_for(grid_pos, cells)
	var footprint := Vector2(cells) * GRID_SIZE
	var bounds := Rect2(center - footprint * 0.5, footprint)
	if STATION_REGIONS.has(building_type_id):
		var region_reason := _station_region_block_reason(building_type_id, bounds)
		if not region_reason.is_empty():
			return region_reason
	elif not _camp_encloses(bounds):
		return "Công trình nằm ngoài vòng Trại. Xây hoặc nâng cấp Nhà ở để Trại rộng ra."
	for existing in get_tree().get_nodes_in_group("placed_buildings"):
		if not is_instance_valid(existing) or existing == ignore:
			continue
		var other_definition := get_definition(StringName(str(existing.get("building_type_id"))))
		if other_definition:
			var other_cells: Rect2i = existing.call("get_cell_rect")
			var other_bounds := Rect2(Vector2(other_cells.position) * GRID_SIZE, Vector2(other_cells.size) * GRID_SIZE)
			if bounds.intersects(other_bounds):
				return "Vị trí bị công trình '%s' chiếm." % other_definition.display_name
			# Không để khe hẹp nhìn như lối đi mà không lọt: cách ít nhất 1 ô (rào nối liền nhau thì được sát).
			var gap_x := maxf(0.0, maxf(other_bounds.position.x - bounds.end.x, bounds.position.x - other_bounds.end.x))
			var gap_y := maxf(0.0, maxf(other_bounds.position.y - bounds.end.y, bounds.position.y - other_bounds.end.y))
			var both_fences: bool = building_type_id in BaseBuilding.BARRIER_TYPES and other_definition.building_type_id in BaseBuilding.BARRIER_TYPES
			if Vector2(gap_x, gap_y).length() < GRID_SIZE and not both_fences:
				return "Quá sát công trình '%s', cần cách ít nhất 1 ô." % other_definition.display_name

	# Giữ trống quanh đống lửa trại để luôn đi lại được.
	var nearest := Vector2(clampf(CAMP_CENTER.x, bounds.position.x, bounds.end.x), clampf(CAMP_CENTER.y, bounds.position.y, bounds.end.y))
	if nearest.distance_to(CAMP_CENTER) < CAMP_FIRE_CLEAR:
		return "Vị trí nằm trên lối đi quanh đống lửa trại."

	var query := PhysicsShapeQueryParameters2D.new()
	var shape := RectangleShape2D.new()
	shape.size = footprint - Vector2(2, 2)
	query.shape = shape
	query.transform = Transform2D(0.0, center)
	# Include the autonomous NPC layer so buildings cannot be placed on top of it.
	query.collision_mask = 1 | 2 | 4 | 8
	query.collide_with_areas = true
	query.collide_with_bodies = true
	var space := get_viewport().world_2d.direct_space_state
	var collisions: Array[Dictionary] = space.intersect_shape(query, 8)
	if not collisions.is_empty():
		var collider_value: Variant = collisions[0].get("collider")
		var collider_name := "vật cản"
		if collider_value is Node:
			collider_name = (collider_value as Node).name
		return "Vị trí va chạm với '%s'." % collider_name

	# ResourceNode dùng collision layer 0 nên được kiểm tra trực tiếp.
	# Tài nguyên còn thì chặn; đã khai thác thì xây lên được và chỗ đó bị dọn hẳn (_clear_resources_under).
	for node in get_tree().get_nodes_in_group("resource_nodes"):
		if not is_instance_valid(node):
			continue
		var resource_node := node as Node2D
		if not resource_node or node.get("is_harvested") == true:
			continue
		var shape_node := node.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if not shape_node:
			continue
		var circle := shape_node.shape as CircleShape2D
		if circle:
			var closest := Vector2(clampf(resource_node.global_position.x, bounds.position.x, bounds.end.x), clampf(resource_node.global_position.y, bounds.position.y, bounds.end.y))
			if closest.distance_to(resource_node.global_position) < circle.radius:
				return "Vị trí bị điểm tài nguyên '%s' chiếm." % node.name
	# Bàn chế tạo nằm trong Trại nhưng không có va chạm, chặn trực tiếp phần bàn (~24x17).
	for station in get_tree().get_nodes_in_group("crafting_stations"):
		if station is Node2D and bounds.intersects(crafting_station_rect(station)):
			return "Vị trí bị bàn chế tạo chiếm."
	return ""

func _get_cost_block_reason(definition: BuildingDefinition) -> String:
	if not definition:
		return "Không tìm thấy dữ liệu công trình."
	var inventory := get_node_or_null("/root/InventoryManager")
	if not inventory:
		return "Không tìm thấy túi đồ."
	var missing: Array[String] = []
	for item_id in definition.costs:
		var required := int(definition.costs[item_id])
		var owned := count_available(StringName(item_id))
		if owned < required:
			var item_name := str(item_id)
			var item_def = inventory.call("get_item_def", StringName(item_id))
			if item_def:
				item_name = str(item_def.name)
			missing.append("%s %d/%d" % [item_name, owned, required])
	if missing.is_empty():
		return ""
	return "Thiếu nguyên liệu: %s." % ", ".join(PackedStringArray(missing))

func place_building(building_type_id: StringName, grid_pos: Vector2i, turned: bool = false) -> bool:
	if not is_build_mode or _placement_in_progress:
		return false
	_placement_in_progress = true
	var result := _place_building_transaction(building_type_id, grid_pos, turned)
	_placement_in_progress = false
	return result

func _place_building_transaction(building_type_id: StringName, grid_pos: Vector2i, turned: bool = false, quiet: bool = false) -> bool:
	if not is_build_mode:
		return false
	var placement_reason := _get_placement_block_reason(building_type_id, grid_pos, turned)
	if not placement_reason.is_empty():
		_notify(placement_reason, true)
		return false
	var definition := get_definition(building_type_id)
	var inventory := get_node_or_null("/root/InventoryManager")
	if not definition or not inventory:
		_notify("Không tìm thấy dữ liệu công trình hoặc túi đồ.", true)
		return false
	var cost_reason := _get_cost_block_reason(definition)
	if not cost_reason.is_empty():
		_notify(cost_reason, true)
		return false
	if not _can_afford(definition):
		_notify("Túi đồ vừa thay đổi; hãy kiểm tra lại nguyên liệu.", true)
		return false

	var building := BUILDING_SCENE.instantiate()
	var current_scene := get_tree().current_scene
	if not building or not current_scene:
		if building:
			building.free()
		_notify("Không thể tạo công trình.", true)
		return false
	var instance_id := StringName("hope_valley_building_%06d" % _next_instance_number)
	_next_instance_number += 1
	building.call("configure", definition, instance_id, BASE_ID, grid_pos, false, turned)
	current_scene.add_child(building)
	if not is_instance_valid(building) or not building.is_inside_tree():
		_notify("Không thể tạo công trình.", true)
		return false
	if not take_available(definition.costs):
		current_scene.remove_child(building)
		building.free()
		_notify("Không đủ nguyên liệu.", true)
		return false
	var event_bus := get_node_or_null("/root/EventBus")
	if event_bus and event_bus.has_signal("building_placed"):
		event_bus.emit_signal("building_placed", instance_id, building_type_id, BASE_ID)
	if building_type_id == &"storage":
		_storage_inventories[instance_id] = _create_empty_storage_slots()
	_clear_resources_under(building as Node2D, definition)
	if building_type_id == &"kitchen" and _kitchen_count() == 1:
		_start_hunger_clock()
	_refresh_buildings()
	if not quiet:
		_notify("Đã xây %s." % definition.display_name)
	return true

# Dọn đất: tài nguyên đã khai thác nằm dưới công trình mới thì mất hẳn, không mọc lại.
func _clear_resources_under(building: Node2D, definition: BuildingDefinition) -> void:
	var footprint: Vector2 = building.call("get_footprint") if building.has_method("get_footprint") else Vector2(definition.footprint_cells) * GRID_SIZE
	var bounds := Rect2(building.global_position - footprint * 0.5, footprint)
	for node in get_tree().get_nodes_in_group("resource_nodes"):
		var resource_node := node as Node2D
		if not resource_node or node.get("is_harvested") != true:
			continue
		var shape_node := node.get_node_or_null("CollisionShape2D") as CollisionShape2D
		var radius := (shape_node.shape as CircleShape2D).radius if shape_node and shape_node.shape is CircleShape2D else 0.0
		var closest := resource_node.global_position.clamp(bounds.position, bounds.end)
		if closest.distance_to(resource_node.global_position) < radius:
			node.call("clear_for_building")

# Công trình hết máu: gỡ khỏi thế giới; kho bị phá thì đồ bên trong mất theo.
func destroy_building(building: Node2D) -> void:
	_remove_building(building)
	_notify("Một công trình đã bị phá hủy!", true)

func _remove_building(building: Node2D) -> void:
	var instance_id := StringName(str(building.get("instance_id")))
	if is_storage_interaction_open and _active_storage_building_id == instance_id:
		close_storage_interaction()
	_storage_inventories.erase(instance_id)
	if building.get_parent():
		building.get_parent().remove_child(building)
	building.queue_free()
	_refresh_buildings()
	building_destroyed.emit(instance_id)

func to_dict() -> Dictionary:
	var buildings: Array[Dictionary] = []
	var storage_inventories: Dictionary = {}
	for building in get_tree().get_nodes_in_group("placed_buildings"):
		if is_instance_valid(building) and building.has_method("to_save_dict"):
			var building_data: Dictionary = building.call("to_save_dict")
			buildings.append(building_data)
			if StringName(str(building_data.get("building_type_id", ""))) == &"storage":
				var building_id := StringName(str(building_data.get("instance_id", "")))
				storage_inventories[str(building_id)] = _serialize_storage_slots(_get_or_create_storage_slots(building_id))
	return {"schema_version": 3, "buildings": buildings, "next_instance_number": _next_instance_number, "storage_inventories": storage_inventories}

func validate_save_data(data: Variant) -> bool:
	if not data is Dictionary or int(data.get("schema_version", 0)) > 3:
		return false
	var entries: Variant = data.get("buildings", [])
	if not entries is Array:
		return false
	var seen: Dictionary = {}
	var storage_buildings: Dictionary = {}
	for entry in entries:
		if not entry is Dictionary:
			return false
		var instance_id := str(entry.get("instance_id", ""))
		var type_id := StringName(str(entry.get("building_type_id", "")))
		var base_id := StringName(str(entry.get("base_id", "")))
		if instance_id.is_empty() or seen.has(instance_id) or not BUILDING_DEFINITIONS.has(type_id) or base_id != BASE_ID:
			return false
		seen[instance_id] = true
		if type_id == &"storage":
			storage_buildings[instance_id] = _storage_slots_for_level(clampi(int(entry.get("level", 1)), 1, BaseBuilding.MAX_LEVEL))
		if abs(int(entry.get("grid_x", 0))) > 100000 or abs(int(entry.get("grid_y", 0))) > 100000:
			return false
		var saved_health := float(entry.get("health", 1.0))
		if not is_finite(saved_health) or saved_health <= 0.0:
			return false
		var saved_level := int(entry.get("level", 1))
		if saved_level < 1 or saved_level > BaseBuilding.MAX_LEVEL:
			return false
		var saved_hired := int(entry.get("hired", 0))
		if saved_hired < 0 or saved_hired > BaseBuilding.STATION_MAX_HIRED or not entry.get("stock", {}) is Dictionary:
			return false
	if data.has("storage_inventories"):
		var inventories: Variant = data["storage_inventories"]
		if not inventories is Dictionary:
			return false
		for raw_building_id in inventories:
			var building_id := str(raw_building_id)
			if not storage_buildings.has(building_id):
				return false
			if not _validate_storage_slots(inventories[raw_building_id], int(storage_buildings[building_id])):
				return false
	return true

# (2026-12-26) Save trước lưới chung (schema 2 trở xuống): mỗi khúc rào, tường 2 ô tách thành 2 ô, máu chia đôi;
# Ruộng, Bếp và công trình 3×3 giữ đáy cũ. Nhà cũ lỡ chồng nền lên nhau thì để nguyên.
func _upgrade_entries(data: Dictionary) -> Array:
	var entries: Array = data.get("buildings", [])
	if int(data.get("schema_version", 0)) >= 3:
		return entries
	var out: Array = []
	for old in entries:
		var entry: Dictionary = (old as Dictionary).duplicate(true)
		var type_id := StringName(str(entry["building_type_id"]))
		var grid := Vector2i(int(entry["grid_x"]), int(entry["grid_y"]))
		if type_id in BaseBuilding.LINKED_TYPES:
			var step := Vector2i(0, -1) if bool(entry.get("turned", false)) else Vector2i(-1, 0)
			entry["turned"] = false
			if entry.has("health"):
				entry["health"] = maxf(1.0, float(entry["health"]) * 0.5)
			var second: Dictionary = entry.duplicate(true)
			second["instance_id"] = str(entry["instance_id"]) + "_b"
			second["grid_x"] = grid.x + step.x
			second["grid_y"] = grid.y + step.y
			out.append(second)
		elif get_definition(type_id).footprint_cells == Vector2i(3, 3):
			entry["grid_y"] = grid.y - 1
		out.append(entry)
	return out

func load_from_dict(data: Dictionary) -> bool:
	if not validate_save_data(data):
		return false
	var staged: Array[Node2D] = []
	var staged_storage: Dictionary = {}
	var saved_storage: Dictionary = data.get("storage_inventories", {})
	for entry in _upgrade_entries(data):
		var type_id := StringName(str(entry.get("building_type_id", "")))
		var definition := get_definition(type_id)
		var instance_id := StringName(str(entry["instance_id"]))
		var building := BUILDING_SCENE.instantiate() as Node2D
		if not building:
			for item in staged:
				item.free()
			return false
		building.call("configure", definition, instance_id, StringName(str(entry["base_id"])), Vector2i(int(entry["grid_x"]), int(entry["grid_y"])), false, bool(entry.get("turned", false)))
		building.rotation = float(entry.get("rotation", 0.0))
		building.call("set_level", int(entry.get("level", 1)))
		building.call("restore_health", float(entry.get("health", -1.0)))
		var saved_stock: Variant = entry.get("stock", {})
		building.call("restore_station", saved_stock if saved_stock is Dictionary else {}, int(entry.get("hired", 0)), float(entry.get("haul_left", -1.0)))
		staged.append(building)
		if type_id == &"storage":
			staged_storage[instance_id] = _deserialize_storage_slots(saved_storage.get(str(instance_id), {}), _storage_slots_for_level(int(entry.get("level", 1))))

	var current_scene := get_tree().current_scene
	if not current_scene:
		for item in staged:
			item.free()
		return false
	_is_loading = true
	for existing in get_tree().get_nodes_in_group("placed_buildings"):
		if is_instance_valid(existing):
			existing.get_parent().remove_child(existing)
			existing.free()
	for item in staged:
		current_scene.add_child(item)
	_storage_inventories = staged_storage
	_next_instance_number = maxi(1, int(data.get("next_instance_number", 1)))
	_is_loading = false
	_refresh_buildings()
	return true

func get_storage_contents(building_id: StringName) -> Array[Dictionary]:
	if not _is_storage_building(building_id):
		return []
	var slots := _get_or_create_storage_slots(building_id)
	return _copy_storage_slots(slots)

func open_storage_interaction(building_id: StringName) -> bool:
	if is_storage_interaction_open or _world_interaction_is_blocked():
		return false
	var building := _find_building_by_id(building_id)
	var player := _get_player()
	if not building or StringName(str(building.get("building_type_id"))) != &"storage" or not player:
		return false
	if _storage_distance_to_building(player.global_position, building) > STORAGE_INTERACTION_RANGE:
		return false
	if not is_instance_valid(_storage_ui) or not is_instance_valid(_storage_panel):
		return false
	_active_storage_building_id = building_id
	_selected_storage_source = &""
	_selected_storage_slot = -1
	if _storage_feedback_label:
		_storage_feedback_label.text = ""
	is_storage_interaction_open = true
	_storage_ui.visible = true
	_update_storage_panel()
	return true

func close_storage_interaction() -> void:
	if not is_storage_interaction_open:
		return
	is_storage_interaction_open = false
	_active_storage_building_id = &""
	if is_instance_valid(_storage_ui):
		_storage_ui.visible = false
	_selected_storage_source = &""
	_selected_storage_slot = -1

func get_active_storage_building_id() -> StringName:
	return _active_storage_building_id

func _try_open_nearby_storage() -> bool:
	if _world_interaction_is_blocked():
		return false
	var player := _get_player()
	if not player or bool(player.get("is_dead")) or _has_existing_interaction_target():
		return false
	var storage := _get_nearest_storage(player)
	return open_storage_interaction(storage.instance_id) if storage else false

# Nâng Nhà ở lên một cấp, trừ nguyên liệu; mỗi cấp làm vòng Trại rộng thêm.
func upgrade_house(building: BaseBuilding) -> bool:
	if not building or building.building_type_id != &"house":
		return false
	var next_level := building.level + 1
	if next_level > BaseBuilding.HOUSE_MAX_LEVEL:
		_notify("Nhà ở đã đạt cấp tối đa.", true)
		return false
	var costs: Dictionary = HOUSE_UPGRADE_COSTS[next_level]
	var inventory := get_node_or_null("/root/InventoryManager")
	if not inventory or not bool(inventory.call("remove_items_atomic", costs)):
		_notify("Thiếu nguyên liệu: cần %s." % _format_costs(costs), true)
		return false
	building.set_level(next_level)
	_notify("Nhà ở lên cấp %d — Trại rộng ra." % next_level)
	return true

# Chi phí lên cấp kế tiếp; rỗng nếu không nâng được hoặc đã tối đa.
func get_upgrade_cost(building: BaseBuilding) -> Dictionary:
	if not building or not building.is_upgradable() or building.level >= BaseBuilding.MAX_LEVEL:
		return {}
	var table: Dictionary = UPGRADE_COST_FENCE if building.building_type_id == &"fence" else UPGRADE_COST_STANDARD
	return table[building.level + 1]

func format_upgrade_cost(cost: Dictionary) -> String:
	var text := "%d vàng" % int(cost.get("gold", 0))
	var items: Dictionary = cost.get("items", {})
	if not items.is_empty():
		text += ", " + _format_costs(items)
	return text

# Nâng công trình (trừ Nhà ở) lên một cấp: trừ vàng và nguyên liệu cùng lúc, thiếu thứ nào thì không trừ gì.
func upgrade_building(building: BaseBuilding) -> bool:
	if building and building.building_type_id == &"house":
		return upgrade_house(building)
	if not building or not building.is_upgradable():
		return false
	var display_name := str(get_definition(building.building_type_id).display_name)
	if building.level >= BaseBuilding.MAX_LEVEL:
		_notify("%s đã đạt cấp tối đa." % display_name, true)
		return false
	var cost := get_upgrade_cost(building)
	var gold := int(cost.get("gold", 0))
	var wallet := get_node_or_null("/root/WalletManager")
	var inventory := get_node_or_null("/root/InventoryManager")
	if not wallet or not inventory or int(wallet.call("get_gold")) < gold:
		_notify("Không đủ vàng: cần %s." % format_upgrade_cost(cost), true)
		return false
	if not take_available(cost.get("items", {})):
		_notify("Thiếu nguyên liệu: cần %s." % format_upgrade_cost(cost), true)
		return false
	wallet.call("spend_gold", gold)
	building.set_level(building.level + 1)
	if building.building_type_id == &"storage":
		var slots := _get_or_create_storage_slots(building.instance_id)
		while slots.size() < _storage_slots_for_level(building.level):
			slots.append({"item_id": StringName(), "amount": 0})
		storage_changed.emit(building.instance_id)
	_notify("%s lên cấp %d." % [display_name, building.level])
	return true

func _storage_slots_for_level(for_level: int) -> int:
	return STORAGE_SLOT_COUNT + STORAGE_SLOTS_PER_LEVEL * (for_level - 1)

func get_storage_slot_count(building_id: StringName) -> int:
	return _get_or_create_storage_slots(building_id).size()

# "Khai thác lâu dài": thuê NPC làm ở trạm, tốn vàng, tối đa STATION_MAX_HIRED mỗi trạm.
func hire_station_npc(building: BaseBuilding) -> bool:
	if not building or not building.is_staffable():
		return false
	if building.hired >= BaseBuilding.STATION_MAX_HIRED:
		_notify("Trạm đã đủ %d NPC." % BaseBuilding.STATION_MAX_HIRED, true)
		return false
	var wallet := get_node_or_null("/root/WalletManager")
	if not wallet or not bool(wallet.call("spend_gold", STATION_HIRE_GOLD)):
		_notify("Cần %d vàng để thuê NPC." % STATION_HIRE_GOLD, true)
		return false
	building.hire_npc()
	_notify("Đã thuê NPC cho %s (%d/%d)." % [get_definition(building.building_type_id).display_name, building.hired, BaseBuilding.STATION_MAX_HIRED])
	return true

# NPC chở kho trạm về Trại: quặng vàng đổi thẳng ra vàng, còn lại vào một Kho chứa còn chỗ.
func deliver_station_stock(station_stock: Dictionary) -> bool:
	var storable: Dictionary = {}
	var gold_ore := 0
	for item_id in station_stock:
		if StringName(str(item_id)) == &"gold_ore":
			gold_ore += int(station_stock[item_id])
		elif int(station_stock[item_id]) > 0:
			storable[StringName(str(item_id))] = int(station_stock[item_id])
	if not storable.is_empty():
		var delivered := false
		for node in get_tree().get_nodes_in_group("placed_buildings"):
			var storage := node as BaseBuilding
			if storage and storage.building_type_id == &"storage" and can_deposit_npc_cargo(storage.instance_id, storable):
				delivered = deposit_npc_cargo(storage.instance_id, storable)
				if delivered:
					break
		if not delivered:
			return false
	earn_ore_gold(gold_ore)
	return true

# Nghề nhận vào từng loại công trình (worker_manager.gd JOB_BUILDINGS), để nhắc người chơi.
const STAFF_JOB_NAMES: Dictionary = {&"lumber_camp": "Tiều phu", &"stone_quarry": "Thợ mỏ", &"gold_mine": "Thợ mỏ", &"iron_mine": "Thợ rèn", &"herb_garden": "Dược sư", &"watchtower": "Lính canh"}

func staff_job_hint(building: BaseBuilding) -> String:
	return "cần " + str(STAFF_JOB_NAMES.get(building.building_type_id, "?"))

func _gacha_staff_count(building: BaseBuilding) -> int:
	var workers := get_tree().get_first_node_in_group("worker_manager")
	return int(workers.call("count_station_workers", building.instance_id)) if workers else 0

# Một dòng tình trạng người làm, dùng cho chữ trên công trình và bảng giao việc.
func staff_summary(building: BaseBuilding) -> String:
	var job_name := str(STAFF_JOB_NAMES.get(building.building_type_id, "Thợ"))
	if building.building_type_id == &"watchtower":
		var text := "Tháp canh cấp %d • NPC %d/%d • %s %d" % [building.level, building.hired, BaseBuilding.STATION_MAX_HIRED, job_name, _gacha_staff_count(building)]
		if not building.is_manned():
			text += "\nKhông có người canh: tháp không bắn."
		return text
	var item_def = get_node("/root/InventoryManager").call("get_item_def", building.get_station_item())
	var item_name := str(item_def.name) if item_def else str(building.get_station_item())
	return "%s cấp %d • Kho %d/%d • NPC %d/%d • %s %d" % [item_name, building.level, building.get_stock_total(), building.get_station_capacity(), building.hired, BaseBuilding.STATION_MAX_HIRED, job_name, _gacha_staff_count(building)]

func open_staff_panel(building: BaseBuilding) -> bool:
	if not building or not building.is_staffable() or not _staff_panel:
		return false
	_staff_panel.call("open_for", building)
	return true

func open_shop_panel() -> bool:
	if not _shop_panel:
		return false
	_shop_panel.call("open")
	return true

# Ngày của cửa hàng theo lịch máy (giờ địa phương), "YYYY-MM-DD".
# Nút Cửa hàng ở bảng Hệ thống: mở bảng từ xa, nhưng phải đã xây Cửa hàng ở Trại.
func open_shop_from_menu() -> bool:
	for node in get_tree().get_nodes_in_group("placed_buildings"):
		var building := node as BaseBuilding
		if building and not building.is_preview and building.building_type_id == &"shop" and not building.is_queued_for_deletion():
			return open_shop_panel()
	_notify("Chưa có Cửa hàng: hãy xây Cửa hàng ở Trại.", true)
	return false

func get_shop_day() -> String:
	var bias := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	return Time.get_date_string_from_unix_time(int(Time.get_unix_time_from_system()) + bias + shop_day_offset * 86400)

func get_daily_left(key: String) -> int:
	var data: Variant = get_node("/root/WorldState").get_flag(DAILY_FLAG, {})
	if not data is Dictionary or str(data.get("day", "")) != get_shop_day():
		return int(DAILY_LIMITS[key])
	return maxi(int(DAILY_LIMITS[key]) - int(data.get(key, 0)), 0)

func use_daily(key: String, amount: int) -> void:
	var world := get_node("/root/WorldState")
	var saved: Variant = world.get_flag(DAILY_FLAG, {})
	var data: Dictionary = {"day": get_shop_day()}
	if saved is Dictionary and str(saved.get("day", "")) == get_shop_day():
		data = saved.duplicate()
	data[key] = int(data.get(key, 0)) + amount
	world.set_flag(DAILY_FLAG, data)

# (2026-12-26) Quặng vàng (Mỏ vàng, thợ đào, tự đào) đổi thẳng ra vàng, tối đa DAILY_LIMITS["ore_gold"] mỗi ngày.
# Trả về số vàng thật sự nhận; quặng vượt mức không ra vàng.
func earn_ore_gold(ore: int) -> int:
	var wallet := get_node("/root/WalletManager")
	var gold := mini(ore * int(wallet.GOLD_PER_ORE), get_daily_left("ore_gold"))
	if gold <= 0:
		return 0
	use_daily("ore_gold", gold)
	wallet.add_gold(gold)
	return gold

func get_shop_level() -> int:
	var best := 0
	for node in get_tree().get_nodes_in_group("placed_buildings"):
		var building := node as BaseBuilding
		if building and not building.is_preview and building.building_type_id == &"shop" and not building.is_queued_for_deletion():
			best = maxi(best, building.level)
	return maxi(1, best)

# Kệ hàng cố định theo cấp Cửa hàng.
func get_shop_shelf() -> Array[StringName]:
	return _shop_items(SHOP_POOL, SHOP_POOL_BY_LEVEL)

func _shop_items(base_items: Array[StringName], by_level: Dictionary) -> Array[StringName]:
	var result: Array[StringName] = base_items.duplicate()
	for item_level in by_level:
		if get_shop_level() >= int(item_level):
			result.append_array(by_level[item_level])
	return result

# Mục giảm giá hôm nay: {item_id: phần trăm giảm}. Cùng ngày luôn ra cùng món (gieo ngẫu nhiên theo ngày), không cần lưu.
func get_shop_deals() -> Dictionary:
	var level := get_shop_level()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("shiroi_shop_" + get_shop_day() + ("" if level <= 1 else "_lv%d" % level))
	var pool := get_shop_shelf()
	pool.append_array(_shop_items(SHOP_DEAL_ONLY, SHOP_DEAL_ONLY_BY_LEVEL))
	var deals := {}
	for i in SHOP_DEAL_COUNT + level - 1:
		var item_id: StringName = pool.pop_at(rng.randi_range(0, pool.size() - 1))
		deals[item_id] = mini(rng.randi_range(1, 4) * 10 + SHOP_DISCOUNT_BONUS_PER_LEVEL * (level - 1), SHOP_MAX_DISCOUNT)
	return deals

# Mọi món mua được hôm nay: {item_id: phần trăm giảm (0 = giá gốc)}, gồm kệ cố định và mục giảm giá.
# Cửa hàng cấp cao nhất (để nâng cấp từ bảng cửa hàng); null nếu chưa xây.
func get_main_shop() -> BaseBuilding:
	var best: BaseBuilding = null
	for node in get_tree().get_nodes_in_group("placed_buildings"):
		var building := node as BaseBuilding
		if building and not building.is_preview and building.building_type_id == &"shop" and not building.is_queued_for_deletion():
			if best == null or building.level > best.level:
				best = building
	return best

# (2026-12-27, chủ dự án) Kệ thường luôn bán giá gốc; giá giảm chỉ có khi mua ở tab Giảm giá (deal = true).
func get_shop_buy_price(item_id: StringName, deal: bool = false) -> int:
	var deals := get_shop_deals()
	if not SHOP_PRICES.has(item_id) or not (deals.has(item_id) if deal else get_shop_shelf().has(item_id)):
		return 0
	var discount := int(deals[item_id]) if deal else 0
	return maxi(1, int(round(int(SHOP_PRICES[item_id]) * (100 - discount) / 100.0)))

func get_shop_sell_price(item_id: StringName) -> int:
	if not SHOP_PRICES.has(item_id):
		return 0
	return maxi(1, int(SHOP_PRICES[item_id]) * SHOP_SELL_PERCENT / 100)

# Bán cho Cửa hàng: mọi món có giá gốc, trừ đồ nhiệm vụ; nhận SHOP_SELL_PERCENT% giá gốc.
func can_sell_shop_item(item_id: StringName) -> bool:
	var inventory := get_node_or_null("/root/InventoryManager")
	var item_def = inventory.call("get_item_def", item_id) if inventory else null
	return SHOP_PRICES.has(item_id) and item_def != null and item_def.category != ItemDefinition.Category.QUEST

# first_slot: trừ ở ô túi này trước.
func sell_shop_item(item_id: StringName, quantity: int = 1, first_slot: int = -1) -> bool:
	if quantity <= 0 or not can_sell_shop_item(item_id):
		return false
	var inventory := get_node_or_null("/root/InventoryManager")
	var wallet := get_node_or_null("/root/WalletManager")
	if not wallet or int(inventory.call("get_item_count", item_id)) < quantity:
		return false
	var item_name := str(inventory.call("get_item_def", item_id).name)
	var price := get_shop_sell_price(item_id) * quantity
	var left := get_daily_left("sell_gold")
	if price > left:
		_notify("Hôm nay đã bán đủ %d vàng." % DAILY_LIMITS["sell_gold"] if left <= 0 else "Hôm nay chỉ còn bán được %d vàng nữa." % left, true)
		return false
	if not bool(inventory.call("remove_item", item_id, quantity, first_slot)):
		return false
	use_daily("sell_gold", price)
	wallet.call("add_gold", price)
	get_node("/root/EventBus").player_activity.emit(&"shop_sell", quantity)
	_notify("Đã bán %d %s (+%d vàng)." % [quantity, item_name, price])
	return true

# Mua ở Cửa hàng: chỉ món trên kệ hoặc trong mục giảm giá hôm nay; túi còn chỗ cho đủ số lượng và đủ vàng mới trừ vàng.
func buy_shop_item(item_id: StringName, quantity: int = 1, deal: bool = false) -> bool:
	var price := get_shop_buy_price(item_id, deal) * quantity
	if price <= 0:
		return false
	var inventory := get_node_or_null("/root/InventoryManager")
	var wallet := get_node_or_null("/root/WalletManager")
	if not inventory or not wallet:
		return false
	var item_def = inventory.call("get_item_def", item_id)
	var item_name := str(item_def.name) if item_def else str(item_id)
	if not bool(inventory.call("can_add_item", item_id, quantity)):
		_notify("Túi đồ không đủ chỗ cho %d %s." % [quantity, item_name], true)
		return false
	if item_id == &"exp_potion" and quantity > get_daily_left("exp_potion"):
		_notify("Mỗi ngày chỉ mua được %d Bình kinh nghiệm, còn %d." % [DAILY_LIMITS["exp_potion"], get_daily_left("exp_potion")], true)
		return false
	if not bool(wallet.call("spend_gold", price)):
		_notify("Cần %d vàng để mua %d %s." % [price, quantity, item_name], true)
		return false
	inventory.call("add_item", item_id, quantity)
	if item_id == &"exp_potion":
		use_daily("exp_potion", quantity)
	get_node("/root/EventBus").player_activity.emit(&"shop_buy", quantity)
	_notify("Đã mua %d %s (-%d vàng)." % [quantity, item_name, price])
	return true

func _format_costs(costs: Dictionary) -> String:
	var parts: Array[String] = []
	var inventory := get_node_or_null("/root/InventoryManager")
	for item_id in costs:
		var item_name := str(item_id)
		var item_def = inventory.call("get_item_def", StringName(item_id)) if inventory else null
		if item_def:
			item_name = str(item_def.name)
		parts.append("%d %s" % [int(costs[item_id]), item_name])
	return ", ".join(PackedStringArray(parts))

func _get_nearest_usable(player: Node2D) -> BaseBuilding:
	var nearest: BaseBuilding = null
	var nearest_distance := HOUSE_INTERACTION_RANGE
	for node in get_tree().get_nodes_in_group("placed_buildings"):
		var building := node as BaseBuilding
		if not building or building.is_preview or not _is_usable(building):
			continue
		var distance := _storage_distance_to_building(player.global_position, building)
		if distance <= nearest_distance:
			nearest = building
			nearest_distance = distance
	return nearest

func _try_use_nearby_building() -> bool:
	if _world_interaction_is_blocked():
		return false
	var player := _get_player()
	if not player or bool(player.get("is_dead")) or _has_existing_interaction_target():
		return false
	var building := _get_nearest_usable(player)
	if not building:
		return false
	use_building(building)
	return true

# Việc của phím F ở từng công trình; Nhà ở và Hàng rào mở bảng công trình để nâng cấp.
func use_building(building: BaseBuilding) -> void:
	if building.is_staffable():
		open_staff_panel(building)
		return
	match building.building_type_id:
		&"storage":
			open_storage_interaction(building.instance_id)
		&"shop":
			open_shop_panel()
		&"well":
			use_well(building)
		&"farm":
			use_farm(building)
		&"kitchen":
			cook_meal()
		_:
			open_building_panel(building)

# Công trình bấm F được (Kho chứa xử lý riêng ở _try_open_nearby_storage).
func _is_usable(building: BaseBuilding) -> bool:
	return building.building_type_id in [&"house", &"shop", &"fence", &"well", &"farm", &"kitchen"] or building.is_staffable()

func open_building_panel(building: BaseBuilding) -> bool:
	if not building or building.is_preview or not _building_panel:
		return false
	_building_panel.call("open_for", building)
	return true

# (2026-12-22) Nhấp chuột trái lên công trình: mở bảng công trình (scripts/building_panel.gd).
func _try_click_building(screen_position: Vector2) -> bool:
	if _world_interaction_is_blocked():
		return false
	var player := _get_player()
	if not player or bool(player.get("is_dead")):
		return false
	var hovered := get_viewport().gui_get_hovered_control()
	if hovered and not _is_world_environment_control(hovered):
		return false
	var building := get_building_at(_screen_to_world(screen_position))
	if not building:
		return false
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Node2D
		if enemy and enemy.visible and not enemy.is_in_group("training_targets") and enemy.get("is_dead") != true and enemy.global_position.distance_to(player.global_position) <= BUILDING_CLICK_ENEMY_RANGE:
			return false
	return open_building_panel(building)

# Công trình dưới một điểm; hình chồng nhau thì lấy cái đứng trước (y lớn hơn).
func get_building_at(world_point: Vector2) -> BaseBuilding:
	var best: BaseBuilding = null
	for node in get_tree().get_nodes_in_group("placed_buildings"):
		var building := node as BaseBuilding
		if building and not building.is_preview and not building.is_queued_for_deletion() and building.contains_point(world_point):
			if not best or building.global_position.y > best.global_position.y:
				best = building
	return best

func is_player_near_building(building: BaseBuilding) -> bool:
	var player := _get_player()
	var reach := STORAGE_INTERACTION_RANGE if building.building_type_id == &"storage" else HOUSE_INTERACTION_RANGE
	return player != null and _storage_distance_to_building(player.global_position, building) <= reach

# Tên nút dùng trong bảng công trình; rỗng nếu công trình không có việc riêng.
func building_action_name(building: BaseBuilding) -> String:
	if building.is_staffable():
		return "Giao việc"
	match building.building_type_id:
		&"storage":
			return "Mở kho"
		&"shop":
			return "Mở cửa hàng"
		&"well":
			return "Uống nước"
		&"farm":
			return "Thu hoạch" if is_farm_planted(building) else "Gieo Thảo dược"
		&"kitchen":
			return "Nấu bữa"
	return ""

# Tình trạng hiện trong bảng công trình (trước 2026-12-22 là chữ nổi trên công trình).
func building_status_text(building: BaseBuilding) -> String:
	if building.is_staffable():
		var text := staff_summary(building)
		return text if building.station_status.is_empty() else text + "\n" + building.station_status
	match building.building_type_id:
		&"house":
			return _beds_text()
		&"well":
			var wait := well_cooldown_left(building)
			return "Uống nước hồi %d%% máu cả đội." % int(WELL_HEAL_RATIO * 100) if wait <= 0.0 else "Giếng đang đầy lại: %d giây" % int(ceil(wait))
		&"farm":
			return farm_status_text(building)
		&"kitchen":
			return kitchen_status_text()
	return ""

# (2026-12-20) Giếng nước (giả định của Claude, xem docs/CAN_CU.md): F uống nước hồi WELL_HEAL_RATIO máu
# cả đội; mỗi giếng chờ WELL_COOLDOWN giây giờ game. Lần uống lưu ở cờ WorldState WELL_FLAG
# = {mã công trình: giờ WorldClock}, không đổi cấu trúc save.
const WELL_HEAL_RATIO: float = 0.3
const WELL_COOLDOWN: float = 120.0
const WELL_FLAG: StringName = &"well_used_at"

func _clock_now() -> float:
	var clock := get_node_or_null("/root/WorldClock")
	return float(clock.call("get_time")) if clock else 0.0

func well_cooldown_left(building: BaseBuilding) -> float:
	var world_state := get_node_or_null("/root/WorldState")
	var used: Variant = world_state.get_flag(WELL_FLAG, {}) if world_state else {}
	if not (used is Dictionary) or not (used as Dictionary).has(str(building.instance_id)):
		return 0.0
	return maxf(0.0, float(used[str(building.instance_id)]) + WELL_COOLDOWN - _clock_now())

# Uống nước giếng: hồi máu cả đội. Trả false khi giếng đang đầy lại (không hồi, không tính lượt).
func use_well(building: BaseBuilding) -> bool:
	if not building or building.building_type_id != &"well":
		return false
	var notifications := get_node_or_null("/root/NotificationManager")
	var wait := well_cooldown_left(building)
	if wait > 0.0:
		if notifications:
			notifications.show_warning("Giếng đang đầy lại, chờ %d giây." % int(ceil(wait)))
		return false
	var world_state := get_node_or_null("/root/WorldState")
	if world_state:
		var used: Variant = world_state.get_flag(WELL_FLAG, {})
		var copy: Dictionary = (used as Dictionary).duplicate() if used is Dictionary else {}
		copy[str(building.instance_id)] = _clock_now()
		world_state.set_flag(WELL_FLAG, copy)
	var party := get_node_or_null("/root/PartyManager")
	var healed := int(party.call("heal_party", WELL_HEAL_RATIO)) if party else 0
	if notifications:
		notifications.show_success("Uống nước giếng: hồi máu %d người." % healed if healed > 0 else "Uống nước giếng: cả đội đã đầy máu.")
	return true

# (2026-12-20) Ruộng thảo dược (giả định của Claude, xem docs/CAN_CU.md): F gieo FARM_SEED_COST Thảo dược,
# sau FARM_GROW_SECONDS giây giờ game F thu FARM_YIELD Thảo dược. Lúc gieo lưu ở cờ WorldState FARM_FLAG
# = {mã công trình: giờ WorldClock}, không đổi cấu trúc save. Lớn cả đêm lẫn bão.
const FARM_SEED_ITEM: StringName = &"herb"
const FARM_SEED_COST: int = 1
const FARM_YIELD: int = 4
const FARM_GROW_SECONDS: float = 180.0
const FARM_FLAG: StringName = &"farm_planted_at"

func _farm_planted_at(building: BaseBuilding) -> float:
	var world_state := get_node_or_null("/root/WorldState")
	var planted: Variant = world_state.get_flag(FARM_FLAG, {}) if world_state else {}
	if not (planted is Dictionary) or not (planted as Dictionary).has(str(building.instance_id)):
		return -1.0
	return float(planted[str(building.instance_id)])

func is_farm_planted(building: BaseBuilding) -> bool:
	return _farm_planted_at(building) >= 0.0

# Tiến độ 0..1 (0 khi chưa gieo).
func farm_progress(building: BaseBuilding) -> float:
	var planted := _farm_planted_at(building)
	if planted < 0.0:
		return 0.0
	return clampf((_clock_now() - planted) / FARM_GROW_SECONDS, 0.0, 1.0)

func farm_time_left(building: BaseBuilding) -> float:
	var planted := _farm_planted_at(building)
	return 0.0 if planted < 0.0 else maxf(0.0, planted + FARM_GROW_SECONDS - _clock_now())

func _set_farm_planted(building: BaseBuilding, planted: bool) -> void:
	var world_state := get_node_or_null("/root/WorldState")
	if not world_state:
		return
	var current: Variant = world_state.get_flag(FARM_FLAG, {})
	var copy: Dictionary = (current as Dictionary).duplicate() if current is Dictionary else {}
	if planted:
		copy[str(building.instance_id)] = _clock_now()
	else:
		copy.erase(str(building.instance_id))
	world_state.set_flag(FARM_FLAG, copy)
	building.queue_redraw()

func farm_status_text(building: BaseBuilding) -> String:
	if not is_farm_planted(building):
		return "Gieo %d Thảo dược (thu %d sau %d giây)" % [FARM_SEED_COST, FARM_YIELD, int(FARM_GROW_SECONDS)]
	var wait := farm_time_left(building)
	if wait > 0.0:
		return "Thảo dược đang lớn: %d giây" % int(ceil(wait))
	return "Chín rồi: thu hoạch %d Thảo dược" % FARM_YIELD

# F ở ruộng: gieo khi trống, thu khi chín. Trả true nếu gieo hoặc thu được.
func use_farm(building: BaseBuilding) -> bool:
	if not building or building.building_type_id != &"farm":
		return false
	var notifications := get_node_or_null("/root/NotificationManager")
	var inventory := get_node_or_null("/root/InventoryManager")
	if not inventory:
		return false
	if not is_farm_planted(building):
		if int(inventory.get_item_count(FARM_SEED_ITEM)) < FARM_SEED_COST:
			if notifications:
				notifications.show_warning("Cần %d Thảo dược để gieo." % FARM_SEED_COST)
			return false
		inventory.remove_item(FARM_SEED_ITEM, FARM_SEED_COST)
		_set_farm_planted(building, true)
		if notifications:
			notifications.show_success("Đã gieo Thảo dược, %d giây nữa thu hoạch." % int(FARM_GROW_SECONDS))
		return true
	var wait := farm_time_left(building)
	if wait > 0.0:
		if notifications:
			notifications.show_warning("Thảo dược chưa lớn, chờ %d giây." % int(ceil(wait)))
		return false
	if not bool(inventory.can_add_item(FARM_SEED_ITEM, FARM_YIELD)):
		if notifications:
			notifications.show_warning("Túi đồ đầy, chưa thu hoạch được.")
		return false
	inventory.add_item(FARM_SEED_ITEM, FARM_YIELD)
	_set_farm_planted(building, false)
	var event_bus := get_node_or_null("/root/EventBus")
	if event_bus and event_bus.has_signal("item_collected"):
		event_bus.item_collected.emit(FARM_SEED_ITEM, FARM_YIELD) # tiếng nhặt + nhiệm vụ thu thập
		event_bus.player_activity.emit(&"farm", FARM_YIELD)
	if notifications:
		notifications.show_success("Thu hoạch %d Thảo dược." % FARM_YIELD)
	return true

# (2026-12-20) Bếp (giả định của Claude, xem docs/CAN_CU.md): F nấu một bữa cho thợ (MEAL_COSTS); trong
# MEAL_SECONDS giây giờ game người làm ở trạm khai thác (NPC thuê, nhân vật gacha) làm nhanh x MEAL_WORK_BONUS.
# Một bữa dùng chung cho cả Trại; hết giờ mới nấu tiếp. Lưu ở cờ MEAL_FLAG = giờ WorldClock hết no.
const MEAL_COSTS: Dictionary = {&"herb": 2, &"wood": 2}
const MEAL_SECONDS: float = 360.0
const MEAL_WORK_BONUS: float = 1.25
const MEAL_FLAG: StringName = &"meal_until"

func meal_time_left() -> float:
	var world_state := get_node_or_null("/root/WorldState")
	var until := float(world_state.get_flag(MEAL_FLAG, 0.0)) if world_state else 0.0
	return maxf(0.0, until - _clock_now())

# (2026-12-20) Thợ đói (giả định của Claude, xem docs/CAN_CU.md): khi Trại đã có Bếp, hết no quá HUNGER_GRACE
# giây giờ game thì người làm ở trạm khai thác đói, phần người làm chỉ còn x HUNGER_WORK_PENALTY. Chưa xây Bếp thì
# không ai đói (giữ nhịp chơi cũ). Xây Bếp đầu tiên tính như vừa ăn xong (đặt MEAL_FLAG = bây giờ).
const HUNGER_GRACE: float = 360.0
const HUNGER_WORK_PENALTY: float = 0.75

func _has_kitchen() -> bool:
	return _kitchen_count() > 0

func _kitchen_count() -> int:
	var count := 0
	for node in get_tree().get_nodes_in_group("placed_buildings"):
		if node.get("building_type_id") == &"kitchen" and not bool(node.get("is_preview")) and not node.is_queued_for_deletion():
			count += 1
	return count

func _start_hunger_clock() -> void:
	var world_state := get_node_or_null("/root/WorldState")
	if world_state and float(world_state.get_flag(MEAL_FLAG, 0.0)) < _clock_now():
		world_state.set_flag(MEAL_FLAG, _clock_now())

func are_workers_hungry() -> bool:
	if meal_time_left() > 0.0 or not _has_kitchen():
		return false
	var world_state := get_node_or_null("/root/WorldState")
	var until := float(world_state.get_flag(MEAL_FLAG, 0.0)) if world_state else 0.0
	return _clock_now() - until > HUNGER_GRACE

# Hệ số tốc độ phần người làm ở trạm khai thác (base_building.gd đọc): no x1,25, đói x0,75, còn lại x1.
func get_worker_meal_bonus() -> float:
	if meal_time_left() > 0.0:
		return MEAL_WORK_BONUS
	return HUNGER_WORK_PENALTY if are_workers_hungry() else 1.0

func kitchen_status_text() -> String:
	var left := meal_time_left()
	if left > 0.0:
		return "Thợ đang no: làm nhanh +%d%% còn %d giây" % [int(round((MEAL_WORK_BONUS - 1.0) * 100)), int(ceil(left))]
	if are_workers_hungry():
		return "Thợ đói (làm chậm -%d%%). Nấu bữa: %s" % [int(round((1.0 - HUNGER_WORK_PENALTY) * 100)), _format_costs(MEAL_COSTS)]
	return "Nấu bữa cho thợ: %s" % _format_costs(MEAL_COSTS)

# Nấu bữa: trừ nguyên liệu, đặt giờ hết no. Trả false khi thợ còn no hoặc thiếu nguyên liệu.
func cook_meal() -> bool:
	var notifications := get_node_or_null("/root/NotificationManager")
	var left := meal_time_left()
	if left > 0.0:
		if notifications:
			notifications.show_warning("Thợ còn no, %d giây nữa mới nấu tiếp." % int(ceil(left)))
		return false
	var inventory := get_node_or_null("/root/InventoryManager")
	if not inventory:
		return false
	for item_id in MEAL_COSTS:
		if int(inventory.get_item_count(item_id)) < int(MEAL_COSTS[item_id]):
			if notifications:
				notifications.show_warning("Thiếu nguyên liệu nấu bữa: %s." % _format_costs(MEAL_COSTS))
			return false
	for item_id in MEAL_COSTS:
		inventory.remove_item(item_id, int(MEAL_COSTS[item_id]))
	var world_state := get_node_or_null("/root/WorldState")
	if world_state:
		world_state.set_flag(MEAL_FLAG, _clock_now() + MEAL_SECONDS)
	for node in get_tree().get_nodes_in_group("placed_buildings"):
		if node.get("building_type_id") == &"kitchen":
			(node as Node2D).queue_redraw()
	if notifications:
		notifications.show_success("Đã nấu bữa: thợ ở trạm khai thác làm nhanh +%d%% trong %d giây." % [int(round((MEAL_WORK_BONUS - 1.0) * 100)), int(MEAL_SECONDS)])
	return true

func _is_interact_pressed(event: InputEvent) -> bool:
	return event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F)

func _world_interaction_is_blocked() -> bool:
	return get_tree().paused or is_build_mode or is_storage_interaction_open or _other_modal_is_open()

func _has_existing_interaction_target() -> bool:
	# Existing world interactions retain priority over storage.
	for pickup in get_tree().get_nodes_in_group("pickup_items"):
		if is_instance_valid(pickup) and bool(pickup.get("player_inside")) and not bool(pickup.get("is_being_picked")):
			return true
	for resource in get_tree().get_nodes_in_group("resource_nodes"):
		if is_instance_valid(resource) and bool(resource.get("player_inside")) and not bool(resource.get("is_harvested")):
			return true
	for discovery in get_tree().get_nodes_in_group("discovery_points"):
		if is_instance_valid(discovery) and bool(discovery.get("player_inside")) and not bool(discovery.get("is_discovered")):
			return true
	for station in get_tree().get_nodes_in_group("crafting_stations"):
		if not is_instance_valid(station) or not bool(station.get("player_inside")):
			continue
		var player := _get_player()
		var max_distance := float(station.get("max_interact_distance"))
		if player and station is Node2D and player.global_position.distance_to((station as Node2D).global_position) <= max_distance:
			return true
	return false

func _get_nearest_storage(player: Node2D) -> BaseBuilding:
	var nearest: BaseBuilding = null
	var nearest_distance := INF
	var nearest_id := ""
	for node in get_tree().get_nodes_in_group("placed_buildings"):
		var building := node as BaseBuilding
		if not building or building.is_preview or building.building_type_id != &"storage":
			continue
		var distance := _storage_distance_to_building(player.global_position, building)
		var building_id := str(building.instance_id)
		if distance > STORAGE_INTERACTION_RANGE:
			continue
		if distance < nearest_distance and not is_equal_approx(distance, nearest_distance) or (is_equal_approx(distance, nearest_distance) and (nearest_id.is_empty() or building_id < nearest_id)):
			nearest = building
			nearest_distance = distance
			nearest_id = building_id
	return nearest

func _storage_distance_to_building(world_position: Vector2, building: BaseBuilding) -> float:
	var definition := get_definition(building.building_type_id)
	if not definition:
		return INF
	var footprint := building.get_footprint()
	var bounds := Rect2(building.global_position - footprint * 0.5, footprint)
	var closest := Vector2(clampf(world_position.x, bounds.position.x, bounds.end.x), clampf(world_position.y, bounds.position.y, bounds.end.y))
	return world_position.distance_to(closest)

func _find_building_by_id(building_id: StringName) -> BaseBuilding:
	for node in get_tree().get_nodes_in_group("placed_buildings"):
		var building := node as BaseBuilding
		if building and not building.is_preview and building.instance_id == building_id:
			return building
	return null

# (2026-12-20) Sửa công trình bị hỏng bằng nguyên liệu trong túi: đứng cạnh, bấm F (ưu tiên trước
# mở kho/nâng cấp khi đủ nguyên liệu; thiếu thì F làm việc cũ). Giá sửa xem trong bảng công trình.
# Giá theo máu đã mất: mỗi 50 máu 1 gỗ, mỗi 100 máu 1 đá (rào chỉ cần gỗ). Sửa một lần là đầy máu.
const REPAIR_HP_PER_WOOD: float = 50.0
const REPAIR_HP_PER_STONE: float = 100.0

func get_repair_cost(building: BaseBuilding) -> Dictionary:
	if not building or building.is_preview:
		return {}
	var missing := building.max_health - building.current_health
	if missing <= 0.5:
		return {}
	if building.building_type_id == &"stone_wall":
		return {&"stone": ceili(missing / REPAIR_HP_PER_STONE)} # tường đá chỉ cần đá
	var cost := {&"wood": ceili(missing / REPAIR_HP_PER_WOOD)}
	if building.building_type_id != &"fence":
		cost[&"stone"] = ceili(missing / REPAIR_HP_PER_STONE)
	return cost

func can_afford_repair(building: BaseBuilding) -> bool:
	var cost := get_repair_cost(building)
	var inventory := get_node_or_null("/root/InventoryManager")
	if cost.is_empty() or not inventory:
		return false
	for item_id in cost:
		if count_available(item_id) < int(cost[item_id]):
			return false
	return true

func repair_building(building: BaseBuilding) -> bool:
	var cost := get_repair_cost(building)
	if cost.is_empty():
		return false
	var inventory := get_node_or_null("/root/InventoryManager")
	if not inventory or not take_available(cost):
		_notify("Thiếu nguyên liệu sửa: cần %s." % _format_costs(cost), true)
		return false
	building.repair_full()
	var audio := get_node_or_null("/root/AudioManager")
	if audio:
		audio.play_sfx(&"build")
	_notify("Đã sửa %s (-%s)." % [str(get_definition(building.building_type_id).display_name), _format_costs(cost)])
	return true

func _get_nearest_damaged(player: Node2D) -> BaseBuilding:
	var nearest: BaseBuilding = null
	var nearest_distance := HOUSE_INTERACTION_RANGE
	for node in get_tree().get_nodes_in_group("placed_buildings"):
		var building := node as BaseBuilding
		if not building or building.is_preview or get_repair_cost(building).is_empty():
			continue
		var distance := _storage_distance_to_building(player.global_position, building)
		if distance <= nearest_distance:
			nearest = building
			nearest_distance = distance
	return nearest

func _repair_target() -> BaseBuilding:
	var player := _get_player()
	if not player or _world_interaction_is_blocked() or bool(player.get("is_dead")) or _has_existing_interaction_target():
		return null
	return _get_nearest_damaged(player)

func _try_repair_nearby() -> bool:
	var target := _repair_target()
	if not target or not can_afford_repair(target):
		return false
	return repair_building(target)

func _update_storage_panel() -> void:
	if not _storage_status_label or not _storage_inventory_status:
		return
	var contents := get_storage_contents(_active_storage_building_id)
	var used_slots := 0
	for slot in contents:
		if slot["item_id"] != StringName() and int(slot["amount"]) > 0:
			used_slots += 1
	var slot_count := contents.size()
	_storage_status_label.text = "%d/%d ô" % [used_slots, slot_count]
	var storage := _find_building_by_id(_active_storage_building_id)
	if storage and _storage_title:
		_storage_title.text = "Kho chứa cấp %d" % storage.level
	if storage and _storage_upgrade_button:
		var cost := get_upgrade_cost(storage)
		_storage_upgrade_button.disabled = cost.is_empty()
		_storage_upgrade_button.text = "Đã tối đa" if cost.is_empty() else "Nâng (+%d ô): %s" % [STORAGE_SLOTS_PER_LEVEL, format_upgrade_cost(cost)]
	for index in _base_storage_slots.size():
		_base_storage_slots[index].visible = index < slot_count
	var inventory := get_node_or_null("/root/InventoryManager")
	var player_slots: Array[Dictionary] = inventory.call("get_all_slots") if inventory else []
	var player_used := 0
	for slot in player_slots:
		if slot["item_id"] != StringName() and int(slot["amount"]) > 0:
			player_used += 1
	_storage_inventory_status.text = "%d/%d ô" % [player_used, InventoryManager.MAX_SLOTS]
	_refresh_storage_slot_buttons(_player_storage_slots, player_slots, true)
	_refresh_storage_slot_buttons(_base_storage_slots, contents, false)
	_update_storage_selection(player_slots, contents)

func _refresh_storage_slot_buttons(buttons: Array[Button], slots: Array[Dictionary], is_player: bool) -> void:
	var inventory := get_node_or_null("/root/InventoryManager")
	for index in range(buttons.size()):
		var button := buttons[index]
		var slot: Dictionary = slots[index] if index < slots.size() else {"item_id": StringName(), "amount": 0}
		var item_id := StringName(str(slot.get("item_id", "")))
		var amount := int(slot.get("amount", 0))
		var definition: ItemDefinition = inventory.call("get_item_def", item_id) as ItemDefinition if inventory and item_id != StringName() else null
		var icon := button.get_node_or_null("Icon") as TextureRect
		var count := button.get_node_or_null("Amount") as Label
		if definition and amount > 0:
			icon.texture = definition.icon
			icon.visible = definition.icon != null
			count.text = str(amount) if amount > 1 else ""
			button.tooltip_text = "%s ×%d" % [definition.name, amount]
		else:
			icon.texture = null
			icon.visible = false
			count.text = ""
			button.tooltip_text = "Ô trống"
		var selected := _selected_storage_source == (StringName("player") if is_player else StringName("storage")) and _selected_storage_slot == index
		var style := StyleBoxFlat.new()
		style.bg_color = Color8(70, 44, 30) if selected else (Color8(48, 30, 24) if item_id != StringName() else Color8(34, 21, 18))
		style.set_border_width_all(2 if selected else 1)
		style.border_color = Color8(226, 184, 112) if selected else Color8(110, 68, 40)
		style.anti_aliasing = false
		button.add_theme_stylebox_override("normal", style)
		button.add_theme_stylebox_override("hover", style)
		button.add_theme_stylebox_override("pressed", style)

func _update_storage_selection(player_slots: Array[Dictionary], storage_slots: Array[Dictionary]) -> void:
	var slots := player_slots if _selected_storage_source == &"player" else storage_slots
	if _selected_storage_source == StringName() or _selected_storage_slot < 0 or _selected_storage_slot >= slots.size():
		_clear_storage_selection()
		return
	var item_id := StringName(str(slots[_selected_storage_slot].get("item_id", "")))
	var amount := int(slots[_selected_storage_slot].get("amount", 0))
	var inventory := get_node_or_null("/root/InventoryManager")
	var definition: ItemDefinition = inventory.call("get_item_def", item_id) as ItemDefinition if inventory and item_id != StringName() else null
	if not definition or amount <= 0:
		_clear_storage_selection()
		return
	_storage_selection_label.text = "%s ×%d  •  %s" % [definition.name, amount, "Túi đồ" if _selected_storage_source == &"player" else "Kho"]
	_storage_detail_icon.texture = definition.icon
	_storage_detail_desc.text = definition.description
	_storage_amount_spin.max_value = amount
	_storage_deposit_button.disabled = _storage_transfer_pending or _selected_storage_source != &"player"
	_storage_withdraw_button.disabled = _storage_transfer_pending or _selected_storage_source != &"storage"

func _clear_storage_selection() -> void:
	_selected_storage_source = &""
	_selected_storage_slot = -1
	if is_instance_valid(_storage_selection_label):
		_storage_selection_label.text = "Chọn một vật phẩm để xem chi tiết."
		_storage_detail_icon.texture = null
		_storage_detail_desc.text = "Bấm đúp vào ô để chuyển cả ô."
	if is_instance_valid(_storage_deposit_button):
		_storage_deposit_button.disabled = true
	if is_instance_valid(_storage_withdraw_button):
		_storage_withdraw_button.disabled = true
	if is_instance_valid(_storage_amount_spin):
		_storage_amount_spin.max_value = 1
		_storage_amount_spin.value = 1

func _on_storage_slot_selected(source: StringName, index: int) -> void:
	if not is_storage_interaction_open:
		return
	var slots: Array[Dictionary] = []
	if source == &"player":
		var inventory := get_node_or_null("/root/InventoryManager")
		if inventory:
			slots = inventory.call("get_all_slots")
	else:
		slots = get_storage_contents(_active_storage_building_id)
	if index < 0 or index >= slots.size():
		return
	var slot: Dictionary = slots[index]
	if StringName(str(slot.get("item_id", ""))) == StringName() or int(slot.get("amount", 0)) <= 0:
		_selected_storage_source = &""
		_selected_storage_slot = -1
	else:
		_selected_storage_source = source
		_selected_storage_slot = index
		if is_instance_valid(_storage_amount_spin):
			_storage_amount_spin.value = 1
	_update_storage_panel()

func _on_storage_transfer_pressed(is_deposit: bool) -> void:
	if is_instance_valid(_storage_amount_spin):
		_storage_amount_spin.get_line_edit().release_focus()
	if not is_storage_interaction_open or _storage_transfer_pending or _selected_storage_slot < 0:
		return
	if (is_deposit and _selected_storage_source != &"player") or (not is_deposit and _selected_storage_source != &"storage"):
		return
	var slots: Array[Dictionary] = []
	if is_deposit:
		var inventory := get_node_or_null("/root/InventoryManager")
		if inventory:
			slots = inventory.call("get_all_slots")
	else:
		slots = get_storage_contents(_active_storage_building_id)
	if _selected_storage_slot >= slots.size():
		_clear_storage_selection()
		_update_storage_panel()
		return
	var slot: Dictionary = slots[_selected_storage_slot]
	var item_id := StringName(str(slot.get("item_id", "")))
	if item_id == StringName() or int(slot.get("amount", 0)) <= 0:
		_storage_feedback_label.text = "Không đủ vật phẩm!"
		_clear_storage_selection()
		_update_storage_panel()
		return
	_storage_transfer_pending = true
	_storage_deposit_button.disabled = true
	_storage_withdraw_button.disabled = true
	var quantity := clampi(int(_storage_amount_spin.value) if is_instance_valid(_storage_amount_spin) else 1, 1, int(slot.get("amount", 0)))
	var success := deposit_item(_active_storage_building_id, item_id, quantity) if is_deposit else withdraw_item(_active_storage_building_id, item_id, quantity)
	if is_instance_valid(_storage_feedback_label):
		_storage_feedback_label.text = ("Đã cất %d vật phẩm vào kho." % quantity if is_deposit else "Đã lấy %d vật phẩm ra." % quantity) if success else _get_storage_transfer_failure_message(is_deposit, item_id, quantity)
	if success:
		var updated_slots: Array[Dictionary] = []
		if is_deposit:
			var inventory := get_node_or_null("/root/InventoryManager")
			if inventory:
				updated_slots = inventory.call("get_all_slots")
		else:
			updated_slots = get_storage_contents(_active_storage_building_id)
		var selected_still_exists := _selected_storage_slot < updated_slots.size()
		if selected_still_exists:
			var remaining_slot: Dictionary = updated_slots[_selected_storage_slot]
			selected_still_exists = StringName(str(remaining_slot.get("item_id", ""))) == item_id and int(remaining_slot.get("amount", 0)) > 0
		if not selected_still_exists:
			_selected_storage_source = &""
			_selected_storage_slot = -1
	_update_storage_panel()
	await get_tree().create_timer(0.18).timeout
	_storage_transfer_pending = false
	if is_storage_interaction_open:
		_update_storage_panel()

func _get_storage_transfer_failure_message(is_deposit: bool, item_id: StringName, quantity: int) -> String:
	if quantity <= 0 or not _get_item_definition(item_id) or not _is_storage_building(_active_storage_building_id):
		return "Không thể chuyển vật phẩm!"
	var inventory := get_node_or_null("/root/InventoryManager")
	if not inventory:
		return "Không thể chuyển vật phẩm!"
	if is_deposit:
		if not bool(inventory.call("has_item", item_id, quantity)):
			return "Không đủ vật phẩm!"
		return "Kho đã đầy!" if not can_deposit(_active_storage_building_id, item_id, quantity) else "Không thể chuyển vật phẩm!"
	var stored_quantity := 0
	for stored_slot in get_storage_contents(_active_storage_building_id):
		if StringName(str(stored_slot.get("item_id", ""))) == item_id:
			stored_quantity += int(stored_slot.get("amount", 0))
	if stored_quantity < quantity:
		return "Không đủ vật phẩm!"
	if not bool(inventory.call("can_add_item", item_id, quantity)):
		return "Túi đồ đã đầy!"
	return "Không thể chuyển vật phẩm!"

func _on_storage_inventory_changed() -> void:
	if is_storage_interaction_open:
		_update_storage_panel()

func _on_storage_changed(building_id: StringName) -> void:
	if is_storage_interaction_open and building_id == _active_storage_building_id:
		_update_storage_panel()

func _create_storage_ui() -> void:
	_storage_ui = CanvasLayer.new()
	_storage_ui.name = "StorageInteractionUI"
	_storage_ui.layer = 115
	_storage_ui.process_mode = Node.PROCESS_MODE_ALWAYS
	_storage_ui.visible = false
	add_child(_storage_ui)
	var backdrop := ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.015, 0.02, 0.03, 1.0)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_storage_ui.add_child(backdrop)
	# (2026-12-26) Kín màn như Túi đồ: túi bên trái, kho bên phải, dải chi tiết phía dưới.
	_storage_panel = PanelContainer.new()
	_storage_panel.name = "Panel"
	_storage_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	_storage_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_storage_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var frame := _panel_style()
	frame.content_margin_left = 14
	frame.content_margin_right = 14
	_storage_panel.add_theme_stylebox_override("panel", frame)
	_storage_ui.add_child(_storage_panel)
	var box := VBoxContainer.new()
	box.name = "VBoxContainer"
	box.add_theme_constant_override("separation", 5)
	_storage_panel.add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	_storage_title = _storage_label("Kho chứa", 13, Color(0.55, 0.95, 0.72))
	_storage_title.name = "Title"
	header.add_child(_storage_title)
	_storage_feedback_label = _storage_label("", 9, Color(0.65, 0.9, 0.7))
	_storage_feedback_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_storage_feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_child(_storage_feedback_label)
	var close_button := _storage_button("✕", close_storage_interaction)
	close_button.name = "CloseButton"
	close_button.tooltip_text = "Đóng (Esc)"
	header.add_child(close_button)
	var columns := HBoxContainer.new()
	columns.name = "InventoryColumns"
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 12)
	box.add_child(columns)
	columns.add_child(_create_storage_grid_column("Túi đồ", true))
	columns.add_child(VSeparator.new())
	columns.add_child(_create_storage_grid_column("Kho", false))

	var details := HBoxContainer.new()
	details.custom_minimum_size = Vector2(0, 50)
	details.add_theme_constant_override("separation", 6)
	box.add_child(details)
	_storage_detail_icon = TextureRect.new()
	_storage_detail_icon.custom_minimum_size = Vector2(44, 44)
	_storage_detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_storage_detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	details.add_child(_storage_detail_icon)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 1)
	details.add_child(words)
	_storage_selection_label = _storage_label("", 10, Color(1.0, 0.86, 0.45))
	words.add_child(_storage_selection_label)
	_storage_detail_desc = _storage_label("", 8, Color(0.88, 0.9, 0.9))
	_storage_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_storage_detail_desc.max_lines_visible = 2
	words.add_child(_storage_detail_desc)
	# Số lượng chuyển mỗi lần bấm Cất/Lấy; "Hết" đặt bằng cả ô đang chọn.
	_storage_amount_spin = _make_amount_spin()
	_storage_amount_spin.name = "AmountSpin"
	_storage_amount_spin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	details.add_child(_storage_amount_spin)
	var all_button := _storage_button("Hết", func() -> void: _storage_amount_spin.value = _storage_amount_spin.max_value)
	all_button.name = "AmountAllButton"
	details.add_child(all_button)
	_storage_deposit_button = _storage_button("Cất vào kho", _on_storage_transfer_pressed.bind(true))
	_storage_deposit_button.disabled = true
	details.add_child(_storage_deposit_button)
	_storage_withdraw_button = _storage_button("Lấy ra", _on_storage_transfer_pressed.bind(false))
	_storage_withdraw_button.disabled = true
	details.add_child(_storage_withdraw_button)

func _storage_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _storage_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(26, 24)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 9)
	button.pressed.connect(action)
	return button

func _create_storage_grid_column(heading: String, is_player: bool) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	column.add_child(head)
	head.add_child(_storage_label(heading, 10, Color(0.55, 0.95, 0.72)))
	var status := _storage_label("", 9, Color(0.75, 0.72, 0.68))
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(status)
	if is_player:
		_storage_inventory_status = status
		var stash_all := _storage_button("Cất hết nguyên liệu", stash_all_materials)
		stash_all.name = "StashAllButton"
		stash_all.tooltip_text = "Cất mọi nguyên liệu vào kho, giữ lại vũ khí và đồ dùng."
		head.add_child(stash_all)
	else:
		_storage_status_label = status
		_storage_upgrade_button = _storage_button("", func() -> void:
			var storage := _find_building_by_id(_active_storage_building_id)
			if storage:
				upgrade_building(storage)
				_update_storage_panel())
		_storage_upgrade_button.name = "UpgradeButton"
		head.add_child(_storage_upgrade_button)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	if is_player:
		column.add_child(grid)
	else:
		# Kho cấp cao nhiều ô hơn chiều cao màn: cuộn trong khung.
		var scroll := ScrollContainer.new()
		scroll.name = "StorageScroll"
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.add_child(grid)
		column.add_child(scroll)
	var slot_count := InventoryManager.MAX_SLOTS if is_player else STORAGE_MAX_SLOT_COUNT
	var source: StringName = &"player" if is_player else &"storage"
	var destination := _player_storage_slots if is_player else _base_storage_slots
	for index in range(slot_count):
		var slot_button := Button.new()
		slot_button.custom_minimum_size = Vector2(43, 41)
		slot_button.mouse_filter = Control.MOUSE_FILTER_STOP
		slot_button.focus_mode = Control.FOCUS_NONE
		var icon := TextureRect.new()
		icon.name = "Icon"
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_button.add_child(icon)
		var amount := _storage_label("", 10, Color(1, 0.95, 0.72))
		amount.name = "Amount"
		amount.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		amount.offset_top = -14
		amount.offset_right = -3
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		amount.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.05))
		amount.add_theme_constant_override("outline_size", 3)
		amount.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_button.add_child(amount)
		slot_button.pressed.connect(_on_storage_slot_selected.bind(source, index))
		slot_button.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.double_click:
				transfer_whole_slot(source, index))
		grid.add_child(slot_button)
		destination.append(slot_button)
	return column

# Bấm đúp một ô: chuyển cả ô sang bên kia.
func transfer_whole_slot(source: StringName, index: int) -> void:
	if _storage_transfer_pending:
		return
	_on_storage_slot_selected(source, index)
	if _selected_storage_slot == index and _selected_storage_source == source:
		_storage_amount_spin.value = _storage_amount_spin.max_value
		_on_storage_transfer_pressed(source == &"player")

# Cất mọi nguyên liệu trong túi, kho chứa được bao nhiêu thì cất bấy nhiêu. Trả về số món đã cất.
func stash_all_materials() -> int:
	if not is_storage_interaction_open:
		return 0
	var inventory := get_node("/root/InventoryManager")
	var moved := 0
	var left := 0
	for item_id in inventory.get_item_ids_by_category(ItemDefinition.Category.MATERIAL):
		if item_id == &"exp_potion": # xếp nhóm nguyên liệu nhưng dùng ở bảng Nhân vật nên giữ lại trong túi
			continue
		var owned: int = inventory.get_item_count(item_id)
		var amount := owned
		while amount > 0 and not can_deposit(_active_storage_building_id, item_id, amount):
			amount -= 1
		if amount > 0 and deposit_item(_active_storage_building_id, item_id, amount):
			moved += amount
			left += owned - amount
		else:
			left += owned
	_storage_feedback_label.text = "Không có nguyên liệu để cất." if moved + left == 0 else ("Đã cất %d nguyên liệu." % moved if left == 0 else "Đã cất %d, kho đầy nên còn %d." % [moved, left])
	return moved

func can_deposit(building_id: StringName, item_id: StringName, quantity: int) -> bool:
	if quantity <= 0 or not _is_storage_building(building_id):
		return false
	var item_def := _get_item_definition(item_id)
	if not item_def or item_def.max_stack <= 0:
		return false
	var remaining := quantity
	for slot in _get_or_create_storage_slots(building_id):
		if slot["item_id"] == item_id:
			remaining -= maxi(0, item_def.max_stack - int(slot["amount"]))
	if remaining <= 0:
		return true
	for slot in _get_or_create_storage_slots(building_id):
		if slot["item_id"] == StringName():
			remaining -= item_def.max_stack
			if remaining <= 0:
				return true
	return false

func deposit_item(building_id: StringName, item_id: StringName, quantity: int) -> bool:
	if not can_deposit(building_id, item_id, quantity):
		return false
	var inventory := get_node_or_null("/root/InventoryManager")
	if not inventory or not bool(inventory.call("has_item", item_id, quantity)):
		return false
	var staged := _copy_storage_slots(_get_or_create_storage_slots(building_id))
	if not _add_to_storage_slots(staged, item_id, quantity):
		return false
	if not bool(inventory.call("remove_item", item_id, quantity)):
		return false
	_storage_inventories[building_id] = staged
	storage_changed.emit(building_id)
	return true

# NPC cargo is not part of the player's inventory; validate and commit the whole cargo atomically.
func can_deposit_npc_cargo(building_id: StringName, cargo: Dictionary) -> bool:
	if cargo.is_empty() or not _is_storage_building(building_id):
		return false
	var staged := _copy_storage_slots(_get_or_create_storage_slots(building_id))
	for raw_item_id in cargo:
		var item_id := StringName(str(raw_item_id))
		var quantity := int(cargo[raw_item_id])
		if quantity <= 0 or not _get_item_definition(item_id) or not _add_to_storage_slots(staged, item_id, quantity):
			return false
	return true

func deposit_npc_cargo(building_id: StringName, cargo: Dictionary) -> bool:
	if not can_deposit_npc_cargo(building_id, cargo):
		return false
	var staged := _copy_storage_slots(_get_or_create_storage_slots(building_id))
	for raw_item_id in cargo:
		if not _add_to_storage_slots(staged, StringName(str(raw_item_id)), int(cargo[raw_item_id])):
			return false
	_storage_inventories[building_id] = staged
	storage_changed.emit(building_id)
	return true

func can_withdraw(building_id: StringName, item_id: StringName, quantity: int) -> bool:
	if quantity <= 0 or not _is_storage_building(building_id) or not _get_item_definition(item_id):
		return false
	var stored := 0
	for slot in _get_or_create_storage_slots(building_id):
		if slot["item_id"] == item_id:
			stored += int(slot["amount"])
	if stored < quantity:
		return false
	var inventory := get_node_or_null("/root/InventoryManager")
	return inventory != null and bool(inventory.call("can_add_item", item_id, quantity))

func withdraw_item(building_id: StringName, item_id: StringName, quantity: int) -> bool:
	if not can_withdraw(building_id, item_id, quantity):
		return false
	var staged := _copy_storage_slots(_get_or_create_storage_slots(building_id))
	if not _remove_from_storage_slots(staged, item_id, quantity):
		return false
	var inventory := get_node_or_null("/root/InventoryManager")
	if not inventory:
		return false
	var remainder := int(inventory.call("add_item", item_id, quantity))
	if remainder != 0:
		var added := quantity - remainder
		if added > 0:
			inventory.call("remove_item", item_id, added)
		return false
	_storage_inventories[building_id] = staged
	storage_changed.emit(building_id)
	return true

# (2026-12-26) Xây, nâng cấp, sửa và chế tạo khi người chơi ở trong Trại: tính cả đồ trong các Kho, trừ túi trước,
# thiếu mới lấy Kho. Ngoài Trại chỉ dùng đồ trong túi. Nộp nhiệm vụ và bán hàng vẫn chỉ tính túi.
func can_use_storages() -> bool:
	var player := _get_player()
	return player != null and is_in_camp(player.global_position)

func count_available(item_id: StringName) -> int:
	var owned := int(get_node("/root/InventoryManager").call("get_item_count", item_id))
	return owned + (count_in_storages(item_id) if can_use_storages() else 0)

# Đủ thì trừ hết các món, thiếu một món thì không trừ gì.
func take_available(costs: Dictionary) -> bool:
	for item_id in costs:
		if count_available(StringName(str(item_id))) < int(costs[item_id]):
			return false
	var inventory := get_node("/root/InventoryManager")
	var from_bag: Dictionary = {}
	for item_id in costs:
		var from_here := mini(int(inventory.call("get_item_count", StringName(str(item_id)))), int(costs[item_id]))
		if from_here > 0:
			from_bag[item_id] = from_here
	if not from_bag.is_empty() and not bool(inventory.call("remove_items_atomic", from_bag)):
		return false
	for item_id in costs:
		var rest := int(costs[item_id]) - int(from_bag.get(item_id, 0))
		if rest > 0:
			take_from_storages(StringName(str(item_id)), rest)
	return true

# (2026-12-20) Đơn đặt thợ: đếm và lấy nguyên liệu trong mọi Kho chứa đã xây.
func _storage_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for building in get_tree().get_nodes_in_group("placed_buildings"):
		if is_instance_valid(building) and StringName(str(building.get("building_type_id"))) == &"storage":
			ids.append(StringName(str(building.get("instance_id"))))
	return ids

func count_in_storages(item_id: StringName) -> int:
	var total := 0
	for building_id in _storage_ids():
		for slot in _get_or_create_storage_slots(building_id):
			if slot["item_id"] == item_id:
				total += int(slot["amount"])
	return total

# Lấy tối đa quantity món khỏi các Kho chứa, trả về số đã lấy.
func take_from_storages(item_id: StringName, quantity: int) -> int:
	var taken := 0
	for building_id in _storage_ids():
		var slots := _get_or_create_storage_slots(building_id)
		var stored := 0
		for slot in slots:
			if slot["item_id"] == item_id:
				stored += int(slot["amount"])
		var take := mini(stored, quantity - taken)
		if take > 0 and _remove_from_storage_slots(slots, item_id, take):
			taken += take
			storage_changed.emit(building_id)
		if taken >= quantity:
			break
	return taken

# Gửi hàng vào Kho chứa đầu tiên còn chỗ.
func deposit_to_any_storage(cargo: Dictionary) -> bool:
	for building_id in _storage_ids():
		if deposit_npc_cargo(building_id, cargo):
			return true
	return false

func _is_storage_building(building_id: StringName) -> bool:
	if building_id == StringName():
		return false
	for building in get_tree().get_nodes_in_group("placed_buildings"):
		if is_instance_valid(building) and StringName(str(building.get("instance_id"))) == building_id:
			return StringName(str(building.get("building_type_id"))) == &"storage"
	return false

func _get_item_definition(item_id: StringName) -> ItemDefinition:
	var inventory := get_node_or_null("/root/InventoryManager")
	return inventory.call("get_item_def", item_id) as ItemDefinition if inventory else null

func _create_empty_storage_slots(slot_count: int = STORAGE_SLOT_COUNT) -> Array[Dictionary]:
	var slots: Array[Dictionary] = []
	for _index in slot_count:
		slots.append({"item_id": StringName(), "amount": 0})
	return slots

func _get_or_create_storage_slots(building_id: StringName) -> Array[Dictionary]:
	if not _storage_inventories.has(building_id):
		var building := _find_building_by_id(building_id)
		_storage_inventories[building_id] = _create_empty_storage_slots(_storage_slots_for_level(building.level if building else 1))
	return _storage_inventories[building_id] as Array[Dictionary]

func _copy_storage_slots(slots: Array[Dictionary]) -> Array[Dictionary]:
	var copy: Array[Dictionary] = []
	for slot in slots:
		copy.append(slot.duplicate())
	return copy

func _add_to_storage_slots(slots: Array[Dictionary], item_id: StringName, quantity: int) -> bool:
	var item_def := _get_item_definition(item_id)
	if quantity <= 0 or not item_def:
		return false
	var remaining := quantity
	for slot in slots:
		if slot["item_id"] != item_id:
			continue
		var added := mini(remaining, item_def.max_stack - int(slot["amount"]))
		slot["amount"] = int(slot["amount"]) + added
		remaining -= added
		if remaining == 0:
			return true
	for slot in slots:
		if slot["item_id"] != StringName():
			continue
		var added := mini(remaining, item_def.max_stack)
		slot["item_id"] = item_id
		slot["amount"] = added
		remaining -= added
		if remaining == 0:
			return true
	return false

func _remove_from_storage_slots(slots: Array[Dictionary], item_id: StringName, quantity: int) -> bool:
	if quantity <= 0:
		return false
	var stored := 0
	for slot in slots:
		if slot["item_id"] == item_id:
			stored += int(slot["amount"])
	if stored < quantity:
		return false
	var remaining := quantity
	for index in range(slots.size() - 1, -1, -1):
		var slot := slots[index]
		if slot["item_id"] != item_id:
			continue
		var removed := mini(remaining, int(slot["amount"]))
		slot["amount"] = int(slot["amount"]) - removed
		remaining -= removed
		if slot["amount"] <= 0:
			slot["item_id"] = StringName()
			slot["amount"] = 0
		if remaining == 0:
			return true
	return false

func _serialize_storage_slots(slots: Array[Dictionary]) -> Dictionary:
	var data: Array[Dictionary] = []
	for index in slots.size():
		var slot := slots[index]
		if slot["item_id"] != StringName() and int(slot["amount"]) > 0:
			data.append({"slot": index, "id": str(slot["item_id"]), "amount": int(slot["amount"])})
	return {"schema_version": 1, "max_slots": slots.size(), "slots": data}

# Kho cũ ghi 30 ô; kho đã nâng ghi số ô của cấp nó. Không cho vượt số ô của cấp đã lưu.
func _validate_storage_slots(data: Variant, slot_count: int = STORAGE_SLOT_COUNT) -> bool:
	if not data is Dictionary or int(data.get("schema_version", 0)) > 1:
		return false
	var max_slots := int(data.get("max_slots", 0))
	if max_slots < STORAGE_SLOT_COUNT or max_slots > slot_count:
		return false
	var slots: Variant = data.get("slots", [])
	if not slots is Array:
		return false
	var seen_slots: Dictionary = {}
	for entry in slots:
		if not entry is Dictionary:
			return false
		var slot_index := int(entry.get("slot", -1))
		var item_id := StringName(str(entry.get("id", "")))
		var quantity := int(entry.get("amount", 0))
		var item_def := _get_item_definition(item_id)
		if slot_index < 0 or slot_index >= max_slots or seen_slots.has(slot_index) or not item_def or quantity <= 0 or quantity > item_def.max_stack:
			return false
		seen_slots[slot_index] = true
	return true

func _deserialize_storage_slots(data: Variant, slot_count: int = STORAGE_SLOT_COUNT) -> Array[Dictionary]:
	var slots := _create_empty_storage_slots(slot_count)
	if not _validate_storage_slots(data, slot_count):
		return slots
	for entry in data.get("slots", []):
		var slot_index := int(entry["slot"])
		slots[slot_index] = {"item_id": StringName(str(entry["id"])), "amount": int(entry["amount"])}
	return slots

func get_enemy_debug_rows() -> Array[String]:
	var rows: Array[String] = []
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy):
			rows.append("%s (%s)" % [str(enemy.get("persistent_id")), str(enemy.get("region_id"))])
	return rows

func _create_build_ui() -> void:
	_build_ui = CanvasLayer.new()
	_build_ui.name = "BaseBuildUI"
	_build_ui.layer = 110
	_build_ui.process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui.visible = false
	add_child(_build_ui)
	_build_panel = PanelContainer.new()
	_build_panel.position = Vector2(8, 4) # (2026-12-20) sát mép trên để 15 ô vừa màn
	_build_panel.custom_minimum_size = Vector2(176, 0)
	_build_panel.add_theme_stylebox_override("panel", _panel_style())
	_build_ui.add_child(_build_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	_build_panel.add_child(box)
	# (2026-12-20) Nút thoát nằm cùng hàng tiêu đề để danh sách 15 ô vừa màn 640x360.
	var title_row := HBoxContainer.new()
	box.add_child(title_row)
	var title := Label.new()
	title.text = "XÂY DỰNG • %s" % BASE_NAME.to_upper()
	title.add_theme_font_size_override("font_size", 9)
	title.add_theme_color_override("font_color", Color(0.55, 0.95, 0.72))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title)
	# (2026-12-25) Trạng thái đặt nằm ở dải dưới, cạnh danh sách, để cột danh sách hẹp.
	_build_status_panel = PanelContainer.new()
	_build_status_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_status_panel.add_theme_stylebox_override("panel", _panel_style())
	_build_status_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_build_status_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_build_status_panel.offset_left = 192
	_build_status_panel.offset_top = -8
	_build_status_panel.offset_bottom = -8
	_build_ui.add_child(_build_status_panel)
	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", 8)
	var status_box := VBoxContainer.new()
	status_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_status_panel.add_child(status_box)
	status_box.add_child(_status_label)
	_demolish_button = Button.new()
	_demolish_button.name = "DemolishButton"
	_demolish_button.focus_mode = Control.FOCUS_NONE
	_demolish_button.visible = false
	_demolish_button.add_theme_font_size_override("font_size", 8)
	_demolish_button.pressed.connect(_press_demolish)
	status_box.add_child(_demolish_button)
	# Một cột, mỗi công trình một dòng: hình, tên, giá bằng icon nguyên liệu; 15 dòng vừa màn 640x360.
	for type_id in [&"storage", &"house", &"watchtower", &"fence", &"lumber_camp", &"stone_quarry", &"iron_mine", &"gold_mine", &"herb_garden", &"shop", &"well", &"stone_wall", &"gate", &"farm", &"kitchen"]:
		var captured_type: StringName = type_id
		var definition := get_definition(type_id)
		var button := Button.new()
		button.custom_minimum_size = Vector2(0, 20)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func(): select_building(captured_type))
		box.add_child(button)
		_building_buttons[type_id] = button
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 3)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 2)
		button.add_child(row)
		var art: Texture2D = BaseBuilding.ART_HOUSE[0] if type_id == &"house" else (BaseBuilding.ART_GATE_CLOSED if type_id == &"gate" else BaseBuilding.ART_BY_TYPE.get(type_id, null))
		if art:
			row.add_child(_small_picture(art, Vector2(20, 16)))
		else:
			var drawn := BuildIcon.new()
			drawn.type_id = type_id
			drawn.base_color = definition.color
			drawn.custom_minimum_size = Vector2(20, 16)
			drawn.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(drawn)
		var name_label := Label.new()
		name_label.text = definition.display_name
		name_label.add_theme_font_size_override("font_size", 8)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		var inventory := get_node_or_null("/root/InventoryManager")
		for item_id in definition.costs:
			var item_def = inventory.call("get_item_def", StringName(item_id)) if inventory else null
			if item_def and item_def.icon:
				row.add_child(_small_picture(item_def.icon, Vector2(12, 12)))
			var amount_label := Label.new()
			amount_label.text = str(int(definition.costs[item_id]))
			amount_label.custom_minimum_size = Vector2(8, 0)
			amount_label.add_theme_font_size_override("font_size", 8)
			row.add_child(amount_label)
	var exit_button := Button.new()
	exit_button.text = "✕"
	exit_button.tooltip_text = "Thoát xây dựng"
	exit_button.add_theme_font_size_override("font_size", 8)
	exit_button.pressed.connect(_exit_build_mode)
	title_row.add_child(exit_button)

func _small_picture(texture: Texture2D, min_size: Vector2) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = texture
	picture.custom_minimum_size = min_size
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return picture

# Ô nhập số lượng nhỏ, dùng ở Kho chứa.
func _make_amount_spin() -> SpinBox:
	var spin := SpinBox.new()
	spin.min_value = 1
	spin.max_value = 1
	spin.step = 1
	spin.rounded = true
	spin.value = 1
	spin.custom_minimum_size = Vector2(52, 24)
	spin.select_all_on_focus = true
	# Gõ số xong bấm nút ngay (nút không lấy focus) thì vẫn nhận số vừa gõ.
	spin.update_on_text_changed = true
	spin.get_line_edit().add_theme_font_size_override("font_size", 8)
	return spin

# Khung gỗ nâu pixel chung của HUD (fantasy_frame.gd).
func _panel_style() -> StyleBox:
	var style: StyleBox = preload("res://scripts/fantasy_frame.gd").new()
	style.content_margin_left = 7
	style.content_margin_right = 7
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style

func _format_cost(definition: BuildingDefinition) -> String:
	var inventory := get_node_or_null("/root/InventoryManager")
	var labels: Array[String] = []
	for item_id in definition.costs:
		var item_name := str(item_id)
		if inventory:
			var item_def = inventory.call("get_item_def", StringName(item_id))
			if item_def:
				item_name = item_def.name
		labels.append("%s x%d" % [item_name, int(definition.costs[item_id])])
	return " • ".join(PackedStringArray(labels))

func _update_build_ui() -> void:
	_demolish_button.visible = is_instance_valid(_moving)
	if _demolish_button.visible:
		var refund := get_demolish_refund(_moving)
		var back := "không nhận lại gì" if refund.is_empty() else "nhận lại " + _format_costs(refund)
		_demolish_button.text = ("Bấm lần nữa để phá: %s" if _demolish_armed else "Phá bỏ (X): %s") % back
	for type_id in _building_buttons:
		var button: Button = _building_buttons[type_id]
		var definition := get_definition(type_id)
		button.modulate = Color(0.55, 1.0, 0.72) if type_id == _selected_type else Color.WHITE
		button.tooltip_text = "%s\n%s" % [_format_cost(definition), definition.description]

func _clear_preview() -> void:
	if is_instance_valid(_preview):
		_preview.queue_free()
	_preview = null

# Ô lưới của công trình đang chọn khi con trỏ ở giữa nền.
func _world_to_grid(world_position: Vector2) -> Vector2i:
	var definition := get_definition(_selected_type) if _selected_type != StringName() else null
	var cells := BaseBuilding.footprint_cells_for(_selected_type, definition.footprint_cells, _turned) if definition else Vector2i(2, 2)
	return BaseBuilding.grid_for(world_position, cells)

func _mouse_world_position() -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_mouse_position()

func _screen_to_world(screen_position: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * screen_position

func _can_afford(definition: BuildingDefinition) -> bool:
	if not definition:
		return false
	var inventory := get_node_or_null("/root/InventoryManager")
	if not inventory:
		return false
	for item_id in definition.costs:
		if count_available(StringName(item_id)) < int(definition.costs[item_id]):
			return false
	return true

func _base_unlock_flag(base_id: StringName) -> StringName:
	return StringName("base_unlocked_" + str(base_id))

func _get_player() -> Node2D:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if not player and get_tree().current_scene:
		player = get_tree().current_scene.get_node_or_null("Player") as Node2D
	return player

func _is_build_ui_control(control: Control) -> bool:
	return is_instance_valid(_build_panel) and (control == _build_panel or _build_panel.is_ancestor_of(control) or control == _demolish_button)

func _is_world_environment_control(control: Control) -> bool:
	var current_scene := get_tree().current_scene
	if not current_scene:
		return false
	var environment := current_scene.get_node_or_null("Environment")
	return environment != null and environment.is_ancestor_of(control)

func _other_modal_is_open() -> bool:
	var root := get_tree().current_scene
	if not root:
		return false
	for child_name in ["PauseMenu", "InventoryUI", "QuestJournal", "DebugPanel", "CraftingUI"]:
		var control := root.get_node_or_null(child_name)
		if control and control.get("visible") == true:
			return true
	return false

func _notify(message: String, warning: bool = false) -> void:
	var notifications := get_node_or_null("/root/NotificationManager")
	if not notifications:
		return
	if warning:
		notifications.call("show_warning", message)
	else:
		notifications.call("show_success", message)
