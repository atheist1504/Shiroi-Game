extends StaticBody2D
class_name BaseBuilding

@export var instance_id: StringName = &""
@export var building_type_id: StringName = &""
@export var base_id: StringName = &"hope_valley_base"
@export var grid_position: Vector2i = Vector2i.ZERO
@export var is_preview: bool = false

const DEFAULT_MAX_HEALTH: float = 250.0
const MAX_HEALTH_BY_TYPE: Dictionary = {&"storage": 400.0, &"watchtower": 350.0, &"fence": 75.0, &"stone_wall": 225.0, &"gate": 300.0}
# Vật cản (2026-12-20 thêm Tường đá): quái đột kích không nhắm tới, chỉ phá khi bị chặn đường; xây sát nhau được.
const BARRIER_TYPES: Array[StringName] = [&"fence", &"stone_wall", &"gate"]
# Cổng (2026-12-20): nằm ở lớp va chạm 5 (giá trị 16) thay vì lớp 1, nên người chơi (mặt nạ 1), dân làng
# (mặt nạ 1) và lưới đường A* (dò lớp 1) đi xuyên qua; chỉ quái (slime.gd bật thêm lớp 5) bị chặn.
const GATE_COLLISION_LAYER: int = 16
const GATE_OPEN_RADIUS: float = 26.0
var _gate_open: bool = false
# (2026-12-22) Hướng (phím R khi đặt/dời trong chế độ G): rào, tường, cổng xoay dọc (ô nền đổi 2×1 thành 1×2,
# hình riêng *_v); công trình khác lật trái - phải (chỉ hình, ô nền giữ nguyên). Lưu trong save khóa "turned".
# (2026-12-26) Rào và tường nay 1 ô, không xoay: tự nối theo hàng xóm (links: 1 bắc, 2 đông, 4 nam, 8 tây).
var turned: bool = false
const LINKED_TYPES: Array[StringName] = [&"fence", &"stone_wall"]
var links: int = 0
var _cells: Vector2i = Vector2i(2, 2)
var _farm_redraw_left: float = 0.0

var max_health: float = DEFAULT_MAX_HEALTH
var current_health: float = DEFAULT_MAX_HEALTH
var _footprint: Vector2 = Vector2(32, 32)
var _building_color: Color = Color(0.55, 0.38, 0.22, 1)
var _placement_valid: bool = false
# Cấp nhà ở: mỗi cấp làm vòng Trại rộng thêm (BaseManager.get_camp_radius).
var level: int = 1
const HOUSE_MAX_LEVEL: int = 3
# Nâng cấp công trình (docs/CAN_CU.md): mọi loại tối đa cấp 3, mỗi cấp +30% máu.
const MAX_LEVEL: int = 3
const HEALTH_PER_LEVEL: float = 0.3
# Công trình nâng cấp bằng vàng + nguyên liệu (Nhà ở nâng riêng bằng nguyên liệu, Cửa hàng không nâng).
const UPGRADABLE_TYPES: Array[StringName] = [&"storage", &"watchtower", &"fence", &"lumber_camp", &"stone_quarry", &"iron_mine", &"gold_mine", &"herb_garden", &"shop"]
# Tháp canh bắn quái đã vào trong vòng Trại.
const TOWER_RANGE: float = 160.0
const TOWER_RANGE_PER_LEVEL: float = 16.0
const TOWER_DAMAGE: float = 12.0
const TOWER_DAMAGE_PER_LEVEL: float = 4.0
const TOWER_COOLDOWN: float = 1.0
const ARROW_SCRIPT := preload("res://scripts/tower_arrow.gd")
var _tower_timer: float = 0.0
# Trạm khai thác: tự sinh tài nguyên vào kho trạm; đầy thì người làm chở về Kho chứa ở Trại.
const STATION_ITEMS: Dictionary = {&"lumber_camp": &"wood", &"stone_quarry": &"stone", &"iron_mine": &"iron_ore", &"gold_mine": &"gold_ore", &"herb_garden": &"herb"}
# Xuất đặc biệt khi có nhân vật gacha đúng nghề: cứ STATION_SPECIAL_EVERY đơn vị thì thêm 1 món.
const STATION_SPECIAL_ITEMS: Dictionary = {&"lumber_camp": &"wooden_plank", &"stone_quarry": &"processed_stone", &"iron_mine": &"basic_building_kit", &"gold_mine": &"gold_ore", &"herb_garden": &"small_health_potion"}
const STATION_SPECIAL_EVERY: int = 5
const STATION_CAPACITY: int = 30
const STATION_CAPACITY_PER_LEVEL: int = 15
const STATION_MAX_HIRED: int = 3
const STATION_SECONDS_PER_UNIT: float = 30.0
# (2026-12-21) Cân bằng: Mỏ vàng sinh chậm gấp 3 (trước ~2040 vàng/giờ với 1 NPC, áp đảo mọi nguồn; docs/KINH_TE.md).
const STATION_SLOWDOWN: Dictionary = {&"gold_mine": 3.0}
const STATION_HAUL_SECONDS: float = 20.0
const STATION_HAUL_RETRY: float = 10.0
var stock: Dictionary = {} # item_id -> số lượng trong kho trạm
var hired: int = 0
var station_status: String = ""
var _produce_progress: float = 0.0
var _special_progress: int = 0
var _haul_left: float = -1.0
# Người chở hàng có thân (2026-12-20): đi bộ theo lưới đường từ trạm tới Kho chứa, giao rồi quay về.
# Không có lưới đường hoặc không tìm được đường thì chở bằng thời gian như cũ (STATION_HAUL_SECONDS).
const PORTER_SCENE: PackedScene = preload("res://scenes/autonomous_test_npc.tscn")
const PORTER_SPEED: float = 80.0
const PORTER_REACH: float = 32.0
const PORTER_GAP: float = 16.0
const PORTER_MAX_REPATHS: int = 3
const PORTER_COLOR: Color = Color(0.35, 0.7, 0.95, 1)
var _porter: Node2D = null
var _porter_returning: bool = false
var _porter_home: Vector2 = Vector2.ZERO
var _porter_repaths: int = 0

func _ready() -> void:
	if not is_preview:
		add_to_group("placed_buildings")
	collision_layer = _solid_layer()
	collision_mask = 0
	_configure_collision()

func configure(definition: BuildingDefinition, p_instance_id: StringName, p_base_id: StringName, p_grid_position: Vector2i, preview: bool = false, p_turned: bool = false) -> void:
	building_type_id = definition.building_type_id
	turned = p_turned and not building_type_id in LINKED_TYPES
	instance_id = p_instance_id
	base_id = p_base_id
	grid_position = p_grid_position
	_cells = definition.footprint_cells
	_footprint = Vector2(footprint_cells_for(building_type_id, _cells, turned)) * 16.0
	_building_color = definition.color
	is_preview = preview
	max_health = _max_health_for_level(level)
	current_health = max_health
	position = center_for(grid_position, footprint_cells_for(building_type_id, _cells, turned))
	if is_inside_tree():
		collision_layer = _solid_layer()
		_configure_collision()
		queue_redraw()

func _solid_layer() -> int:
	if is_preview:
		return 0
	return GATE_COLLISION_LAYER if building_type_id == &"gate" else 1

func is_gate_open() -> bool:
	return _gate_open

# Cổng mở (chỉ hình) khi người chơi hoặc dân làng đứng gần; quái tới gần thì vẫn đóng.
func _update_gate() -> void:
	var open := false
	for group_name in [&"player", &"autonomous_test_npcs"]:
		for node in get_tree().get_nodes_in_group(group_name):
			var body := node as Node2D
			if body and body.visible and body.global_position.distance_to(global_position) <= GATE_OPEN_RADIUS:
				open = true
				break
		if open:
			break
	if open != _gate_open:
		_gate_open = open
		queue_redraw()

func get_footprint() -> Vector2:
	return _footprint

static func footprint_cells_for(type_id: StringName, cells: Vector2i, is_turned: bool) -> Vector2i:
	return Vector2i(cells.y, cells.x) if is_turned and type_id in BARRIER_TYPES else cells

# (2026-12-26) Một lưới chung: công trình lẻ ô có tâm ở giữa ô grid, chẵn ô có tâm ở góc trên trái ô grid,
# nên mép nền luôn trùng vạch ô 16 px.
static func center_for(grid: Vector2i, cells: Vector2i) -> Vector2:
	return Vector2(grid) * 16.0 + Vector2(cells.x % 2, cells.y % 2) * 8.0

static func grid_for(world_position: Vector2, cells: Vector2i) -> Vector2i:
	return Vector2i(((world_position - Vector2(cells.x % 2, cells.y % 2) * 8.0) / 16.0).round())

func get_cells() -> Vector2i:
	return footprint_cells_for(building_type_id, _cells, turned)

# Ô nền tính theo ô lưới (góc trên trái, số ô).
func get_cell_rect() -> Rect2i:
	var cells := get_cells()
	return Rect2i(grid_position - cells / 2, cells)

func set_links(value: int) -> void:
	if links != value:
		links = value
		queue_redraw()

func set_grid(grid: Vector2i) -> void:
	grid_position = grid
	position = center_for(grid, get_cells())

func set_turned(value: bool) -> void:
	turned = value and not building_type_id in LINKED_TYPES
	_footprint = Vector2(footprint_cells_for(building_type_id, _cells, turned)) * 16.0
	if is_inside_tree():
		_configure_collision()
	queue_redraw()

# Phần chặn đường: rộng bằng hình (Nhà ở cấp thấp hẹp hơn ô nền), không thì không có tường vô hình hai bên.
func get_solid_size() -> Vector2:
	var art := _art()
	if art:
		return Vector2(minf(_footprint.x, art.get_width()), _footprint.y)
	return _footprint

func take_damage(amount: float) -> void:
	if is_preview or current_health <= 0.0:
		return
	current_health = maxf(0.0, current_health - amount)
	queue_redraw()
	if current_health <= 0.0:
		get_node("/root/BaseManager").destroy_building(self)

func repair_full() -> void:
	current_health = max_health
	queue_redraw()

# Save cũ không có máu công trình sẽ giữ đầy máu.
func restore_health(saved_health: float) -> void:
	if saved_health > 0.0:
		current_health = minf(saved_health, max_health)

func set_preview_valid(valid: bool) -> void:
	if _placement_valid == valid:
		return
	_placement_valid = valid
	queue_redraw()

# Điểm có nằm trên hình công trình không (nhấp chuột mở bảng công trình): ô nền cộng phần mái nhô lên.
# Hình thấp hơn nền (Nhà cấp 1, Ruộng): nhích lên cho nằm giữa nền.
func _art_lift(size: Vector2) -> float:
	return 0.0 if building_type_id in BARRIER_TYPES else maxf(3.0, floorf((_footprint.y - size.y) * 0.5))

func contains_point(world_point: Vector2) -> bool:
	var size := _footprint
	var art := _art()
	if art:
		size = Vector2(maxf(size.x, art.get_width()), maxf(size.y, art.get_height()))
	return Rect2(global_position + Vector2(-size.x * 0.5, _footprint.y * 0.5 - size.y), size).has_point(world_point)

func set_level(new_level: int) -> void:
	level = clampi(new_level, 1, MAX_LEVEL)
	# Máu tối đa tăng theo cấp; phần tăng thêm cộng vào máu hiện tại.
	var new_max := _max_health_for_level(level)
	current_health = clampf(current_health + new_max - max_health, 1.0, new_max)
	max_health = new_max
	_configure_collision()
	queue_redraw()

func _max_health_for_level(for_level: int) -> float:
	return float(MAX_HEALTH_BY_TYPE.get(building_type_id, DEFAULT_MAX_HEALTH)) * (1.0 + HEALTH_PER_LEVEL * (for_level - 1))

func is_upgradable() -> bool:
	return building_type_id in UPGRADABLE_TYPES

func get_station_capacity() -> int:
	return STATION_CAPACITY + STATION_CAPACITY_PER_LEVEL * (level - 1)

func get_tower_damage() -> float:
	return TOWER_DAMAGE + TOWER_DAMAGE_PER_LEVEL * (level - 1)

func get_tower_range() -> float:
	return TOWER_RANGE + TOWER_RANGE_PER_LEVEL * (level - 1)

func is_station() -> bool:
	return STATION_ITEMS.has(building_type_id)

func get_station_item() -> StringName:
	return STATION_ITEMS.get(building_type_id, &"")

func get_stock_total() -> int:
	var total := 0
	for item_id in stock:
		total += int(stock[item_id])
	return total

func is_hauling() -> bool:
	return _haul_left >= 0.0

# Số nhân vật gacha đúng nghề đang làm ở trạm (WorkerManager giữ việc phân công).
# Số người đang làm ở công trình: NPC thuê + nhân vật gacha được giao (đếm chỗ ngủ).
func worker_count() -> int:
	var workers := get_tree().get_first_node_in_group("worker_manager")
	var assigned := int(workers.call("count_assigned_to", instance_id)) if workers and workers.has_method("count_assigned_to") else 0
	return hired + assigned

func _gacha_worker_count() -> int:
	var workers := get_tree().get_first_node_in_group("worker_manager")
	if not workers or not workers.has_method("count_station_workers"):
		return 0
	return int(workers.call("count_station_workers", instance_id))

# Đơn vị tài nguyên mỗi giây: trạm tự sinh theo cấp (1/2/3), mỗi NPC thuê +1, mỗi nhân vật gacha đúng nghề +2.
# (2026-12-20) Ban đêm người làm ở trạm nghỉ (giả định của Claude): trạm chỉ tự sinh theo cấp.
func get_production_rate() -> float:
	var per_unit: float = STATION_SECONDS_PER_UNIT * float(STATION_SLOWDOWN.get(building_type_id, 1.0))
	if is_resting():
		return float(level) / per_unit
	# (2026-12-20) Bếp: thợ đã ăn thì phần người làm nhanh hơn (BaseManager.get_worker_meal_bonus).
	var manager := get_node_or_null("/root/BaseManager")
	var meal := float(manager.call("get_worker_meal_bonus")) if manager and manager.has_method("get_worker_meal_bonus") else 1.0
	# (2026-12-20) Thiếu chỗ ngủ (BaseManager.get_worker_sleep_factor): phần người làm chậm lại.
	if manager and manager.has_method("get_worker_sleep_factor"):
		meal *= float(manager.call("get_worker_sleep_factor"))
	return (float(level) + (hired + 2.0 * _gacha_worker_count()) * meal) / per_unit

# Lịch trình ngày đêm (2026-12-20, giả định của Claude): đêm (day_night.gd) hoặc bão người làm ở trạm khai thác
# nghỉ, không làm thêm và người chở hàng không xuất phát (chuyến đang đi vẫn đi nốt). Tháp canh vẫn gác đêm.
func is_resting() -> bool:
	if not is_station() or not is_inside_tree():
		return false
	var day_night := get_tree().get_first_node_in_group("day_night")
	return (day_night != null and bool(day_night.call("is_night"))) or _is_storm()

# (2026-12-20, giả định của Claude) Bão (weather.gd): người làm ở trạm trú mưa như ban đêm.
func _is_storm() -> bool:
	var weather := get_tree().get_first_node_in_group("weather")
	return weather != null and bool(weather.call("is_storm"))

# (2026-12-20) Thợ đói khi Trại có Bếp mà lâu không nấu (BaseManager.are_workers_hungry).
func _workers_hungry() -> bool:
	var manager := get_node_or_null("/root/BaseManager")
	return manager != null and manager.has_method("are_workers_hungry") and bool(manager.call("are_workers_hungry"))

func _lacks_beds() -> bool:
	var manager := get_node_or_null("/root/BaseManager")
	return manager != null and manager.has_method("lacks_beds") and bool(manager.call("lacks_beds"))

func _rest_status() -> String:
	var day_night := get_tree().get_first_node_in_group("day_night")
	if day_night != null and bool(day_night.call("is_night")):
		return "Đêm: người làm nghỉ, sáng mai chở hàng."
	return "Bão: người làm trú mưa, tạnh mới chở hàng."

# Công trình nhận người: trạm khai thác và tháp canh (bảng giao việc, NPC thuê).
func is_staffable() -> bool:
	return is_station() or building_type_id == &"watchtower"

# Tháp canh chỉ bắn khi có người: NPC thuê hoặc Lính canh đang ở trong.
func is_manned() -> bool:
	return hired + _gacha_worker_count() > 0

func hire_npc() -> bool:
	if not is_staffable() or hired >= STATION_MAX_HIRED:
		return false
	hired += 1
	queue_redraw()
	return true

func _update_station(delta: float) -> void:
	if is_hauling():
		if is_instance_valid(_porter):
			_update_porter()
			return
		_haul_left -= delta
		if _haul_left <= 0.0:
			# Hết giờ chờ (thử lại, hoặc save cũ đang chở): có đường thì cho người đi bộ chở, không thì giao luôn.
			if get_stock_total() == 0:
				_haul_left = -1.0
			elif is_resting():
				_haul_left = 0.0 # đêm: chờ sáng mới đi chở
				station_status = _rest_status()
			elif not _start_porter():
				_finish_haul()
		return
	if get_stock_total() >= get_station_capacity():
		# Đầy: có người làm thì chở về kho, không có thì đứng chờ.
		if hired + _gacha_worker_count() > 0:
			if is_resting():
				station_status = _rest_status()
				return
			if not _start_porter():
				_haul_left = STATION_HAUL_SECONDS
			station_status = "Đang chở hàng về kho Trại..."
		else:
			station_status = "Kho trạm đầy. Thuê NPC để chở về kho."
		return
	station_status = ""
	if hired + _gacha_worker_count() > 0 and _workers_hungry():
		station_status = "Thợ đói: làm chậm. Nấu bữa ở Bếp."
	if hired + _gacha_worker_count() > 0 and _lacks_beds():
		station_status = ("Thợ đói, thiếu chỗ ngủ: làm chậm." if not station_status.is_empty() else "Thiếu chỗ ngủ: làm chậm. Nâng hoặc xây Nhà ở.")
	_produce_progress += get_production_rate() * delta
	while _produce_progress >= 1.0 and get_stock_total() < get_station_capacity():
		_produce_progress -= 1.0
		_add_stock(get_station_item(), 1)
		if _gacha_worker_count() > 0:
			_special_progress += 1
			if _special_progress >= STATION_SPECIAL_EVERY and STATION_SPECIAL_ITEMS.has(building_type_id) and get_stock_total() < get_station_capacity():
				_special_progress = 0
				_add_stock(STATION_SPECIAL_ITEMS[building_type_id], 1)
	queue_redraw()

func _add_stock(item_id: StringName, amount: int) -> void:
	stock[item_id] = int(stock.get(item_id, 0)) + amount

func _finish_haul() -> void:
	var base := get_node_or_null("/root/BaseManager")
	if base and bool(base.call("deliver_station_stock", stock)):
		stock = {}
		_haul_left = -1.0
		station_status = ""
	else:
		# Kho Trại đầy hoặc chưa có: chờ rồi thử lại.
		_haul_left = STATION_HAUL_RETRY
		station_status = "Không có Kho chứa còn chỗ ở Trại."
	queue_redraw()

func is_porter_out() -> bool:
	return is_instance_valid(_porter)

func get_porter() -> Node2D:
	return _porter if is_instance_valid(_porter) else null

func _navigation() -> Node:
	var scene := get_tree().current_scene
	var navigation := scene.get_node_or_null("NPCManager") if scene else null
	if navigation and navigation.has_method("has_world_navigation") and bool(navigation.call("has_world_navigation")):
		return navigation
	return null

# Kho chứa gần nhất còn chỗ cho hàng của trạm (quặng vàng đổi thẳng ra vàng nên không cần chỗ).
func _find_target_storage(from: Vector2) -> Node2D:
	var base := get_node_or_null("/root/BaseManager")
	if not base:
		return null
	var storable := {}
	for item_id in stock:
		if StringName(str(item_id)) != &"gold_ore" and int(stock[item_id]) > 0:
			storable[item_id] = int(stock[item_id])
	var best: Node2D = null
	for node in get_tree().get_nodes_in_group("placed_buildings"):
		var storage := node as BaseBuilding
		if not storage or storage.building_type_id != &"storage":
			continue
		if not storable.is_empty() and not bool(base.call("can_deposit_npc_cargo", storage.instance_id, storable)):
			continue
		if not best or from.distance_squared_to(storage.global_position) < from.distance_squared_to(best.global_position):
			best = storage
	return best

func _stand_point(building: Node2D, from: Vector2) -> Vector2:
	var half: Vector2 = (building.call("get_footprint") as Vector2) * 0.5 + Vector2(PORTER_GAP, PORTER_GAP)
	return from.clamp(building.global_position - half, building.global_position + half)

func _near_building(point: Vector2, building: Node2D) -> bool:
	var half: Vector2 = (building.call("get_footprint") as Vector2) * 0.5
	var closest := point.clamp(building.global_position - half, building.global_position + half)
	return point.distance_to(closest) <= PORTER_REACH

# Cho một người ra khỏi trạm, đi bộ tới Kho chứa. Không đi được thì trả false (dùng cách tính giờ cũ).
func _start_porter() -> bool:
	var navigation := _navigation()
	if not navigation:
		return false
	var home: Vector2 = navigation.call("find_walkable_near", global_position + Vector2(0, _footprint.y * 0.5 + PORTER_GAP))
	if not is_finite(home.x):
		return false
	var storage := _find_target_storage(home)
	if not storage:
		return false
	var path: PackedVector2Array = navigation.call("get_world_path", home, _stand_point(storage, home))
	if path.is_empty() or not _near_building(path[path.size() - 1], storage):
		return false
	var body := PORTER_SCENE.instantiate() as Node2D
	body.set("npc_id", StringName("porter_%s" % str(instance_id)))
	body.set("move_speed", PORTER_SPEED)
	body.set("tunic_color", PORTER_COLOR)
	body.set("display_name", "Chở hàng")
	body.set("cargo", stock.duplicate())
	var scene := get_tree().current_scene if get_tree().current_scene else get_parent()
	scene.add_child(body)
	body.global_position = home
	body.connect("repath_requested", _on_porter_repath)
	body.call("set_path", path, path[path.size() - 1])
	_porter = body
	_porter_home = home
	_porter_returning = false
	_porter_repaths = 0
	_haul_left = STATION_HAUL_SECONDS # đánh dấu đang chở để save; giờ không đếm khi người đang đi
	station_status = "Đang chở hàng về kho Trại..."
	queue_redraw()
	return true

# Người chở tới Kho thì giao hàng rồi quay về; về tới trạm thì vào trong, hết lượt chở.
func _update_porter() -> void:
	if str(_porter.call("get_state_name")) == "MOVING":
		return
	if _porter_returning:
		_end_porter()
		return
	var base := get_node_or_null("/root/BaseManager")
	if base and bool(base.call("deliver_station_stock", stock)):
		stock = {}
		station_status = ""
		_porter_returning = true
		_porter.set("cargo", {})
	else:
		station_status = "Không có Kho chứa còn chỗ ở Trại."
		_porter_returning = true
	_walk_porter_to(_porter_home)
	queue_redraw()

func _walk_porter_to(destination: Vector2) -> void:
	var navigation := _navigation()
	var path: PackedVector2Array = navigation.call("get_world_path", _porter.global_position, destination) if navigation else PackedVector2Array()
	_porter_repaths = 0
	if path.is_empty():
		_porter.global_position = destination
		_porter.call("set_idle")
	else:
		_porter.call("set_path", path, destination)

func _end_porter() -> void:
	_porter.queue_free()
	_porter = null
	# Giao xong thì hết lượt; Kho đầy thì chờ rồi thử lại.
	_haul_left = -1.0 if get_stock_total() == 0 else STATION_HAUL_RETRY
	queue_redraw()

# Kẹt đường: tìm lại vài lần, vẫn kẹt thì cho tới thẳng nơi cần đến để không treo việc chở.
func _on_porter_repath(_npc_id: StringName, destination: Vector2) -> void:
	if not is_instance_valid(_porter):
		return
	_porter_repaths += 1
	var navigation := _navigation()
	var path: PackedVector2Array = navigation.call("get_world_path", _porter.global_position, destination) if navigation and _porter_repaths <= PORTER_MAX_REPATHS else PackedVector2Array()
	if path.is_empty():
		_porter.global_position = destination
		_porter.call("set_idle")
	else:
		_porter.call("set_path", path, destination)

func _exit_tree() -> void:
	if is_instance_valid(_porter):
		_porter.queue_free()
	_porter = null

# (2026-12-26) Không che tầm nhìn: người chơi đứng sau (phần mái nhô lên trên nền) hoặc đang xây thì hình mờ đi.
const FADE_BEHIND: float = 0.45
const FADE_BUILDING: float = 0.6

func _process(delta: float) -> void:
	if is_preview:
		return
	var target := 1.0
	if building_type_id not in BARRIER_TYPES:
		if get_node("/root/BaseManager").is_build_mode:
			target = FADE_BUILDING
		elif _hides_player():
			target = FADE_BEHIND
	if modulate.a != target:
		modulate.a = move_toward(modulate.a, target, delta * 4.0)

func _hides_player() -> bool:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var art := _art()
	if not player or not art:
		return false
	var offset := player.global_position - global_position
	return offset.y < -_footprint.y * 0.5 + 4.0 and offset.y > _footprint.y * 0.5 - art.get_height() - 8.0 and absf(offset.x) < art.get_width() * 0.5 + 6.0

func _physics_process(delta: float) -> void:
	if is_preview:
		return
	if is_station():
		_update_station(delta)
		return
	if building_type_id == &"gate":
		_update_gate()
		return
	if building_type_id in [&"farm", &"kitchen"]:
		_farm_redraw_left -= delta
		if _farm_redraw_left <= 0.0:
			_farm_redraw_left = 1.0 if building_type_id == &"farm" else 0.1 # bếp: khói chuyển động
			queue_redraw() # cây lớn dần theo giờ game
		return
	if building_type_id != &"watchtower":
		return
	if not is_manned():
		return
	_tower_timer -= delta
	if _tower_timer > 0.0:
		return
	var target := _find_tower_target()
	if not target:
		return
	_tower_timer = TOWER_COOLDOWN
	shoot_at(target)

# Quái gần nhất trong tầm bắn và đã vào vòng Trại (cọc tập không tính).
func _find_tower_target() -> Node2D:
	var base := get_node_or_null("/root/BaseManager")
	var best: Node2D = null
	var best_distance := get_tower_range()
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Node2D
		if not enemy or enemy.is_in_group("training_targets") or enemy.get("is_dead") == true:
			continue
		if base and not bool(base.call("is_in_camp", enemy.global_position)):
			continue
		var distance := global_position.distance_to(enemy.global_position)
		if distance <= best_distance:
			best = enemy
			best_distance = distance
	return best

func shoot_at(target: Node2D) -> void:
	var arrow := Node2D.new()
	arrow.set_script(ARROW_SCRIPT)
	arrow.set("target", target)
	arrow.set("damage", get_tower_damage())
	get_parent().add_child(arrow)
	arrow.global_position = global_position + Vector2(0, -_footprint.y * 0.5)

func _configure_collision() -> void:
	var col := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if not col:
		return
	var rectangle := RectangleShape2D.new()
	rectangle.size = get_solid_size() - Vector2(2, 2)
	col.shape = rectangle
	col.disabled = is_preview

# Hình công trình do công cụ AI vẽ (cắt bằng tools/ai_art.gd, xem docs/CAN_CU.md).
const ART_BY_TYPE: Dictionary = {
	&"watchtower": preload("res://assets/art_ai/watchtower.png"),
	&"storage": preload("res://assets/art_ai/shed.png"),
	# (2026-12-22) Rào cọc gỗ vẽ lại (fence.png cũ chỉ là khúc gỗ nằm), tools/make_building_art.gd.
	&"fence": preload("res://assets/art_ai/fence_h.png"),
	# (2026-12-25) Trại gỗ và ba mỏ có hình riêng (trước dùng chung lán với Kho chứa, ba mỏ gần như một hình).
	&"lumber_camp": preload("res://assets/art_ai/lumber_camp.png"),
	&"stone_quarry": preload("res://assets/art_ai/station_stone.png"),
	&"iron_mine": preload("res://assets/art_ai/station_iron.png"),
	&"gold_mine": preload("res://assets/art_ai/station_gold.png"),
	&"herb_garden": preload("res://assets/art_ai/herb_garden.png"),
	# (2026-12-22) Hình vẽ bằng tools/make_building_art.gd cho đồng bộ kiểu các công trình khác: Cửa hàng là sạp
	# hàng (thay nhà gỗ house_2 và biển treo vẽ code); Giếng, Bếp, Ruộng, Tường đá, Cổng trước vẽ phẳng bằng code.
	&"shop": preload("res://assets/art_ai/shop_stall.png"),
	&"well": preload("res://assets/art_ai/well.png"),
	&"kitchen": preload("res://assets/art_ai/kitchen.png"),
	&"farm": preload("res://assets/art_ai/farm.png"),
	&"stone_wall": preload("res://assets/art_ai/stone_wall.png"),
}
const ART_GATE_CLOSED := preload("res://assets/art_ai/gate_closed.png")
const ART_GATE_OPEN := preload("res://assets/art_ai/gate_open.png")
const ART_GATE_CLOSED_V := preload("res://assets/art_ai/gate_closed_v.png")
const ART_GATE_OPEN_V := preload("res://assets/art_ai/gate_open_v.png")
# Rào, tường từng ô: 16 khung xếp ngang, khung thứ i ứng với links = i.
const ART_LINKED: Dictionary = {
	&"fence": preload("res://assets/art_ai/fence_cells.png"),
	&"stone_wall": preload("res://assets/art_ai/stone_wall_cells.png"),
}
static var _linked_frames: Dictionary = {}

static func linked_art(type_id: StringName, mask: int) -> Texture2D:
	var key := "%s_%d" % [type_id, mask]
	if not _linked_frames.has(key):
		var frame := AtlasTexture.new()
		frame.atlas = ART_LINKED[type_id]
		frame.region = Rect2(mask * 16, 0, 16, frame.atlas.get_height())
		_linked_frames[key] = frame
	return _linked_frames[key]

# Nhà ở cấp 1-3: lều tranh, nhà gỗ, nhà đá.
const ART_HOUSE: Array[Texture2D] = [
	preload("res://assets/art_ai/house_1.png"),
	preload("res://assets/art_ai/house_2.png"),
	preload("res://assets/art_ai/house_3.png"),
]

func _art() -> Texture2D:
	if building_type_id == &"house":
		return ART_HOUSE[clampi(level, 1, 3) - 1]
	if building_type_id == &"gate":
		if turned:
			return ART_GATE_OPEN_V if _gate_open else ART_GATE_CLOSED_V
		return ART_GATE_OPEN if _gate_open else ART_GATE_CLOSED
	if ART_LINKED.has(building_type_id):
		return linked_art(building_type_id, links)
	return ART_BY_TYPE.get(building_type_id, null)

func _draw() -> void:
	var rect := Rect2(-_footprint * 0.5, _footprint)
	var art := _art()
	var top := -_footprint.y * 0.5
	if not building_type_id in BARRIER_TYPES:
		_draw_yard(rect)
	if art:
		# Hình đặt sát đáy ô nền, phần mái nhô lên trên.
		var size := art.get_size()
		var mod := Color(1, 1, 1, 0.55 if is_preview else 1.0)
		top = _footprint.y * 0.5 - size.y - _art_lift(size)
		# Lật trái - phải (công trình không phải rào/tường/cổng, đã xoay): chỉ lật hình, chữ và thanh vẫn xuôi.
		var flip := turned and not building_type_id in BARRIER_TYPES
		if flip:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1, 1))
		draw_texture(art, Vector2(-size.x * 0.5, top).round(), mod)
		if building_type_id == &"farm":
			_draw_farm_crops(Vector2(-size.x * 0.5, top))
		if building_type_id == &"kitchen":
			_draw_kitchen_fire(Vector2(-size.x * 0.5, top))
		if flip:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if is_staffable() and not is_preview:
			_draw_station_status()
		if not is_preview and level > 1:
			_draw_level_props(size, top)
			_draw_level_marks()
	else:
		_draw_block(rect)

	if is_preview:
		var outline := Color(0.25, 1.0, 0.4, 0.95) if _placement_valid else Color(1.0, 0.25, 0.2, 0.95)
		draw_rect(rect, outline, false, 2.0)
	elif current_health < max_health:
		var bar := Rect2(-_footprint.x * 0.5, top - 6.0, _footprint.x, 3.0)
		draw_rect(bar, Color(0.1, 0.1, 0.12, 0.9), true)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * current_health / max_health, bar.size.y)), Color(0.9, 0.3, 0.25, 1), true)

# (2026-12-26) Sân riêng vừa khít ô nền: Ruộng, Dược viên nền đất, còn lại lát đá. Lấp bốn góc trống của hình chéo.
const YARD_STONE: Array[Color] = [Color(0.6, 0.57, 0.5), Color(0.65, 0.62, 0.55), Color(0.56, 0.53, 0.47)]
const YARD_SOIL: Array[Color] = [Color(0.5, 0.36, 0.22), Color(0.53, 0.39, 0.24), Color(0.47, 0.34, 0.2)]

func _draw_yard(rect: Rect2) -> void:
	var tones := YARD_SOIL if building_type_id in [&"farm", &"herb_garden"] else YARD_STONE
	var alpha := 0.55 if is_preview else 1.0
	draw_rect(Rect2(rect.position + Vector2(1, 2), rect.size), Color(0, 0, 0, 0.22 * alpha))
	draw_rect(rect, Color(tones[2].darkened(0.45), alpha))
	var cells := get_cells()
	if tones == YARD_SOIL:
		draw_rect(rect.grow(-1.0), Color(tones[0], alpha))
		for i in cells.x * cells.y * 3:
			var at := Vector2((i * 13) % int(rect.size.x - 6.0), (i * 29) % int(rect.size.y - 4.0)) + Vector2(2, 2)
			draw_rect(Rect2(rect.position + at, Vector2(2, 1)), Color(tones[1 + i % 2], alpha))
		return
	for y in cells.y * 2:
		var shift := 0 if y % 2 == 0 else 1
		for x in range(0, cells.x + shift):
			var left := maxf(x * 16.0 - shift * 8.0, 0.0) + 1.0
			var right := minf((x + 1) * 16.0 - shift * 8.0, rect.size.x) - (1.0 if x == cells.x + shift - 1 else 0.0)
			var tone: Color = tones[(x * 7 + y * 5 + x * y) % 3]
			draw_rect(Rect2(rect.position + Vector2(left, y * 8.0 + 1.0), Vector2(right - left, 7.0 if y < cells.y * 2 - 1 else 6.0)), Color(tone, alpha))

# (2026-12-19) Dấu cấp: công trình cấp 2+ có nền đá dưới chân (cấp 3 thêm viền vàng)
# và mỗi cấp trên 1 một viên thoi vàng giữa nền đá.
func _draw_level_marks() -> void:
	var base_rect := Rect2(-_footprint.x * 0.5 - 1, _footprint.y * 0.5 - 2, _footprint.x + 2, 3)
	draw_rect(base_rect, Color(0.52, 0.5, 0.48, 1), true)
	draw_rect(Rect2(base_rect.position, Vector2(base_rect.size.x, 1)), Color(0.68, 0.66, 0.62, 1), true)
	if level >= 3:
		draw_rect(Rect2(base_rect.position + Vector2(0, base_rect.size.y), Vector2(base_rect.size.x, 1)), Color(0.95, 0.78, 0.3, 1), true)
	for i in level - 1:
		var c := Vector2((i - (level - 2) * 0.5) * 8.0, _footprint.y * 0.5 + 4)
		var diamond := PackedVector2Array([c + Vector2(0, -3), c + Vector2(3, 0), c + Vector2(0, 3), c + Vector2(-3, 0)])
		draw_colored_polygon(diamond, Color(0.98, 0.82, 0.3, 1))
		draw_polyline(diamond + PackedVector2Array([diamond[0]]), Color(0.35, 0.22, 0.08, 1), 1.0)

# (2026-12-21) Đồ trang trí theo cấp vẽ bằng code, cho tới khi có hình riêng từng cấp (docs/CAN_CU.md):
# tháp canh cờ (cấp 3 thêm đèn lửa), kho thùng gỗ (cấp 3 thêm thùng tròn, đèn), rào đai sắt (cấp 3 gai),
# trạm bao hàng màu sản phẩm (cấp 3 thêm cột đèn).
const PROP_LINE := Color(0.16, 0.1, 0.07, 1)
const PROP_WOOD := Color(0.6, 0.4, 0.22, 1)
const PROP_WOOD_LIGHT := Color(0.76, 0.55, 0.3, 1)
const PROP_IRON := Color(0.42, 0.44, 0.48, 1)
const PROP_FLAG := Color(0.78, 0.2, 0.18, 1)
const PROP_GOLD := Color(0.98, 0.8, 0.3, 1)
const STATION_PROP_COLORS: Dictionary = {
	&"lumber_camp": Color(0.55, 0.36, 0.2), &"stone_quarry": Color(0.62, 0.6, 0.56),
	&"iron_mine": Color(0.5, 0.42, 0.38), &"gold_mine": Color(0.95, 0.78, 0.3), &"herb_garden": Color(0.4, 0.7, 0.35),
}

func _draw_level_props(art_size: Vector2, top: float) -> void:
	var bottom := _footprint.y * 0.5
	var half_w := art_size.x * 0.5
	match building_type_id:
		&"watchtower":
			var pole := Vector2(half_w - 6, top + 2)
			draw_rect(Rect2(pole + Vector2(0, -12), Vector2(1, 13)), PROP_LINE)
			var cloth := PackedVector2Array([pole + Vector2(1, -12), pole + Vector2(9, -9), pole + Vector2(1, -6)])
			draw_colored_polygon(cloth, PROP_FLAG if level < 3 else PROP_GOLD)
			draw_polyline(cloth + PackedVector2Array([cloth[0]]), PROP_LINE, 1.0)
			if level >= 3:
				var fire := Vector2(-half_w + 6, top + 6)
				draw_circle(fire, 5.0, Color(1.0, 0.65, 0.2, 0.25))
				draw_rect(Rect2(fire + Vector2(-2, 1), Vector2(4, 2)), PROP_IRON)
				draw_colored_polygon(PackedVector2Array([fire + Vector2(-2, 1), fire + Vector2(0, -3), fire + Vector2(2, 1)]), Color(1.0, 0.7, 0.2))
		&"storage":
			_prop_crate(Vector2(half_w - 2, bottom - 7), 7.0)
			_prop_crate(Vector2(half_w + 5, bottom - 6), 6.0)
			if level >= 3:
				_prop_crate(Vector2(half_w + 1, bottom - 13), 6.0)
				_prop_barrel(Vector2(-half_w - 3, bottom - 8))
				_prop_lantern(Vector2(-half_w + 8, bottom - 22))
		&"fence":
			for y in [top + 8, top + 15]:
				draw_rect(Rect2(-2, y, 4, 2), PROP_IRON)
			if level >= 3:
				draw_colored_polygon(PackedVector2Array([Vector2(-1.5, top + 4), Vector2(0, top - 1), Vector2(1.5, top + 4)]), Color(0.75, 0.76, 0.8))
		_:
			if not STATION_PROP_COLORS.has(building_type_id):
				return
			var c: Color = STATION_PROP_COLORS[building_type_id]
			_prop_sack(Vector2(half_w + 2, bottom - 6), c)
			if level >= 3:
				_prop_sack(Vector2(half_w + 8, bottom - 5), c.darkened(0.15))
				_prop_lantern(Vector2(-half_w - 2, bottom - 14))
				draw_rect(Rect2(Vector2(-half_w - 2.5, bottom - 12), Vector2(1, 12)), PROP_LINE)

func _prop_crate(at: Vector2, s: float) -> void:
	var r := Rect2(at - Vector2(s, s) * 0.5, Vector2(s, s))
	draw_rect(r.grow(1), PROP_LINE)
	draw_rect(r, PROP_WOOD)
	draw_rect(Rect2(r.position, Vector2(s, 1)), PROP_WOOD_LIGHT)
	draw_line(r.position, r.end, PROP_LINE, 1.0)

func _prop_barrel(at: Vector2) -> void:
	var r := Rect2(at - Vector2(3, 4), Vector2(6, 8))
	draw_rect(r.grow(1), PROP_LINE)
	draw_rect(r, PROP_WOOD)
	draw_rect(Rect2(r.position + Vector2(0, 2), Vector2(6, 1)), PROP_IRON)
	draw_rect(Rect2(r.position + Vector2(0, 5), Vector2(6, 1)), PROP_IRON)

func _prop_sack(at: Vector2, c: Color) -> void:
	draw_circle(at, 3.8, PROP_LINE)
	draw_circle(at, 3.0, Color(0.82, 0.72, 0.52))
	draw_circle(at + Vector2(0, -2), 1.6, c)

func _prop_lantern(at: Vector2) -> void:
	draw_circle(at, 4.0, Color(1.0, 0.8, 0.4, 0.22))
	draw_rect(Rect2(at - Vector2(2, 2.5), Vector2(4, 5)).grow(0.5), PROP_LINE)
	draw_rect(Rect2(at - Vector2(1.5, 2), Vector2(3, 4)), Color(1.0, 0.85, 0.45))

# Người làm (chấm áo xanh = NPC thuê) và thanh kho trạm (tháp canh không có kho).
func _draw_station_status() -> void:
	var at_home := hired - (1 if is_porter_out() and hired > 0 else 0)
	var dot_color := Color(0.25, 0.32, 0.45, 1) if is_resting() else Color(0.35, 0.7, 0.95, 1) # đêm: chấm tối = đang nghỉ
	for i in at_home:
		draw_circle(Vector2(-_footprint.x * 0.5 + 6 + i * 8, _footprint.y * 0.5 + 6), 3.0, dot_color)
	if not is_station():
		return
	var fill_ratio := float(get_stock_total()) / float(get_station_capacity())
	var stock_bar := Rect2(-_footprint.x * 0.5, _footprint.y * 0.5 + 12, _footprint.x, 3)
	draw_rect(stock_bar, Color(0.1, 0.1, 0.12, 0.9), true)
	draw_rect(Rect2(stock_bar.position, Vector2(stock_bar.size.x * fill_ratio, 3)), Color(0.95, 0.8, 0.3, 1), true)

# (2026-12-20) Mầm cây trên ruộng (hình farm.png, ba luống chéo; art_pos = góc trên trái hình): đã gieo thì mầm lớn
# dần theo BaseManager.farm_progress, chín thì lá xanh đậm có hoa đỏ.
func _draw_farm_crops(art_pos: Vector2) -> void:
	if is_preview or not is_inside_tree():
		return
	var manager := get_node_or_null("/root/BaseManager")
	if not manager or not bool(manager.call("is_farm_planted", self)):
		return
	var progress := float(manager.call("farm_progress", self))
	var ripe := progress >= 1.0
	var leaf := Color(0.2, 0.55, 0.22) if ripe else Color(0.45, 0.75, 0.35)
	var height := 2.0 + 5.0 * progress
	# Từ luống sau ra luống trước để cây trước che cây sau.
	for r in [2, 1, 0]:
		var t: float = (r + 0.62) / 3.0
		for i in 5:
			var u := 0.14 + i * 0.18
			var at := (art_pos + Vector2(1 + 21 * (u + t), 13 + 12 * (u - t))).round()
			var x := at.x
			var y := at.y
			draw_line(Vector2(x, y), Vector2(x, y - height), leaf, 1.5)
			if progress > 0.4:
				draw_line(Vector2(x, y - height * 0.6), Vector2(x - 2, y - height * 0.8), leaf, 1.0)
				draw_line(Vector2(x, y - height * 0.6), Vector2(x + 2, y - height * 0.8), leaf, 1.0)
			if ripe:
				draw_circle(Vector2(x, y - height), 1.3, Color(0.9, 0.25, 0.25))

# (2026-12-20) Bếp (hình kitchen.png): đang có bữa (thợ no) thì lửa dưới nồi và khói bốc lên.
func _draw_kitchen_fire(art_pos: Vector2) -> void:
	var c := art_pos + Vector2(12.5, 34) # dưới đáy nồi
	var cooking := false
	if not is_preview and is_inside_tree():
		var manager := get_node_or_null("/root/BaseManager")
		cooking = manager != null and float(manager.call("meal_time_left")) > 0.0
	if cooking:
		draw_rect(Rect2(c.x - 4, c.y + 1, 8, 2), Color(1.0, 0.55, 0.15))
		draw_rect(Rect2(c.x - 2, c.y, 4, 1), Color(1.0, 0.85, 0.35))
		var t := float(Time.get_ticks_msec() % 3000) / 3000.0
		for i in 3:
			var k := fmod(t + i / 3.0, 1.0)
			draw_circle(c + Vector2(sin(k * 6.0) * 2.0, -10.0 - k * 14.0), 1.5 + k * 1.5, Color(0.85, 0.85, 0.85, 0.6 * (1.0 - k)))

# Khối màu cũ, dùng khi loại công trình chưa có hình.
func _draw_block(rect: Rect2) -> void:
	var fill := _building_color
	if is_preview:
		fill.a = 0.45
	draw_rect(rect, fill, true)
	draw_rect(rect, Color(0.12, 0.1, 0.08, 1), false, 2.0)

	match building_type_id:
		&"fence":
			for x in range(int(-_footprint.x * 0.5) + 4, int(_footprint.x * 0.5), 8):
				draw_rect(Rect2(x, -_footprint.y * 0.5, 3, _footprint.y), Color(0.78, 0.58, 0.34, 1), true)
			draw_line(Vector2(-_footprint.x * 0.5, -3), Vector2(_footprint.x * 0.5, -3), Color(0.78, 0.58, 0.34, 1), 3)
			draw_line(Vector2(-_footprint.x * 0.5, 3), Vector2(_footprint.x * 0.5, 3), Color(0.78, 0.58, 0.34, 1), 3)
		&"watchtower":
			draw_rect(Rect2(-_footprint.x * 0.25, -_footprint.y * 0.25, _footprint.x * 0.5, _footprint.y * 0.5), Color(0.72, 0.6, 0.82, 1), true)
			draw_line(Vector2(-_footprint.x * 0.5, -_footprint.y * 0.5), Vector2(_footprint.x * 0.5, _footprint.y * 0.5), Color(0.3, 0.25, 0.4, 1), 2)
			draw_line(Vector2(_footprint.x * 0.5, -_footprint.y * 0.5), Vector2(-_footprint.x * 0.5, _footprint.y * 0.5), Color(0.3, 0.25, 0.4, 1), 2)
		_:
			var roof := Color(fill.r + 0.15, fill.g + 0.12, fill.b + 0.08, 1)
			draw_rect(Rect2(-_footprint.x * 0.35, -_footprint.y * 0.3, _footprint.x * 0.7, _footprint.y * 0.48), roof, true)
			draw_rect(Rect2(-4, _footprint.y * 0.15, 8, _footprint.y * 0.35), Color(0.28, 0.2, 0.14, 1), true)
			if is_staffable() and not is_preview:
				_draw_station_status()

func to_save_dict() -> Dictionary:
	return {
		"instance_id": str(instance_id),
		"building_type_id": str(building_type_id),
		"base_id": str(base_id),
		"grid_x": grid_position.x,
		"grid_y": grid_position.y,
		"rotation": rotation,
		"turned": turned,
		"health": current_health,
		"level": level,
		"stock": _stock_for_save(),
		"hired": hired,
		"haul_left": _haul_left
	}

func _stock_for_save() -> Dictionary:
	var out := {}
	for item_id in stock:
		out[str(item_id)] = int(stock[item_id])
	return out

# Save cũ không có các trường trạm thì trạm bắt đầu trống.
func restore_station(saved_stock: Dictionary, saved_hired: int, saved_haul_left: float) -> void:
	stock = {}
	for item_key in saved_stock:
		stock[StringName(str(item_key))] = int(saved_stock[item_key])
	hired = clampi(saved_hired, 0, STATION_MAX_HIRED)
	_haul_left = saved_haul_left
	queue_redraw()
