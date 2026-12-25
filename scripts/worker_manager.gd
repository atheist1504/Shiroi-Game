extends Node

# WorkerManager - Nhân vật gacha không ở trong đội sẽ làm việc theo nghề.
# Dùng chung thân NPC và lưới toàn bản đồ của NPCManager; NPC dân làng cũ vẫn do NPCManager lo.

const NPC_SCENE: PackedScene = preload("res://scenes/autonomous_test_npc.tscn")
const SCHEMA_VERSION: int = 1
const SPAWN_POSITION: Vector2 = Vector2(704, 600)
const MOVE_SPEED: float = 80.0
const INTERACTION_RANGE: float = 32.0
const INTERACTION_GAP: float = 16.0
const RETRY_DELAY: float = 2.0
const MAX_PATH_TRIES: int = 3
const MAX_STUCK_REPATHS: int = 3
# (2026-11-17) Giao việc: người chơi đứng cạnh công trình bấm F để đưa người vào. Chỉ đúng nghề
# mới vào được; vào tới nơi thì ẩn trong công trình. Chưa được giao thì ẩn (không đứng ở Trại).
const JOB_BUILDINGS: Dictionary = {
	&"lumberjack": [&"lumber_camp"],
	&"miner": [&"stone_quarry", &"gold_mine"],
	&"blacksmith": [&"iron_mine"],
	&"alchemist": [&"herb_garden"],
	&"guard": [&"watchtower"],
}

class Worker:
	var character_id: StringName
	var npc_id: StringName
	var job: StringName
	var body: Node2D
	var task_kind: String = ""
	var task_node: Node2D = null
	var task_building: Node2D = null
	var work_remaining: float = 0.0
	var idle_retry: float = 0.0
	var repaths: int = 0
	var assigned_id: StringName = &"" # instance_id công trình được giao; rỗng là chưa giao

var _workers: Dictionary = {} # character_id -> Worker
var _sync_pending: bool = true

# (2026-12-20) Đơn đặt thợ (giả định của Claude): Thợ rèn nhận vũ khí và Vàng khối, Dược sư nhận bình thuốc.
# Nguyên liệu trả lúc đặt (Kho chứa trước, túi sau); thợ được giao việc mới làm, mỗi món ORDER_SECONDS giây;
# xong gửi vào Kho chứa, không có kho thì vào túi.
const ORDER_SECONDS: float = 60.0
const MAX_ORDERS: int = 5
const ALCHEMIST_ORDERS: Array[StringName] = [&"small_health_potion", &"large_health_potion", &"mana_potion"]
const ORDER_JOB_NAMES: Dictionary = {&"blacksmith": "Thợ rèn", &"alchemist": "Dược sư"}
var _orders: Dictionary = {&"blacksmith": [], &"alchemist": []} # job -> [{recipe, progress}]

func _ready() -> void:
	add_to_group("worker_manager") # trạm khai thác hỏi số thợ đang làm
	get_node("/root/GachaManager").roster_changed.connect(_request_sync)
	get_node("/root/PartyManager").party_changed.connect(_request_sync)

func _process(delta: float) -> void:
	_tick_orders(delta)
	var navigation := _navigation()
	if not navigation or not navigation.has_world_navigation():
		return
	if _sync_pending:
		sync_workers()
	for worker: Worker in _workers.values():
		if not is_instance_valid(worker.body):
			continue
		_update_gatherer(worker, delta)
		_refresh_visibility(worker)

func get_worker_body(character_id: StringName) -> Node2D:
	return _workers[character_id].body if _workers.has(character_id) else null

func get_worker_ids() -> Array:
	return _workers.keys()

# --- Giao việc ---

static func job_fits(job: StringName, building_type_id: StringName) -> bool:
	return building_type_id in JOB_BUILDINGS.get(job, [])

# Có người nghề này đã được giao việc ở một công trình (đang làm ở căn cứ).
func has_assigned_job(job: StringName) -> bool:
	for worker in _workers.values():
		if worker.job == job and worker.assigned_id != &"":
			return true
	return false

func get_assignment(character_id: StringName) -> StringName:
	return _workers[character_id].assigned_id if _workers.has(character_id) else &""

func is_inside_building(character_id: StringName) -> bool:
	if not _workers.has(character_id):
		return false
	var worker: Worker = _workers[character_id]
	return worker.assigned_id != &"" and worker.task_kind == "station" and is_instance_valid(worker.body) \
			and str(worker.body.call("get_state_name")) == "WORKING"

# Người đúng nghề với công trình (để bảng giao việc liệt kê), kèm nơi đang được giao.
func get_candidates(building: Node2D) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var gacha := get_node("/root/GachaManager")
	var type_id := StringName(str(building.get("building_type_id")))
	for worker: Worker in _workers.values():
		if job_fits(worker.job, type_id):
			var character: Dictionary = gacha.get_character(worker.character_id)
			result.append({"id": worker.character_id, "name": str(character.get("name", worker.character_id)), "job_name": str(character.get("job_name", "")), "assigned_id": worker.assigned_id})
	return result

func assign(character_id: StringName, building: Node2D) -> bool:
	if not _workers.has(character_id) or not is_instance_valid(building):
		return false
	var worker: Worker = _workers[character_id]
	if not job_fits(worker.job, StringName(str(building.get("building_type_id")))):
		return false
	_leave_building(worker)
	worker.assigned_id = StringName(str(building.get("instance_id")))
	worker.idle_retry = 0.0
	_refresh_visibility(worker)
	return true

func unassign(character_id: StringName) -> bool:
	if not _workers.has(character_id) or _workers[character_id].assigned_id == &"":
		return false
	var worker: Worker = _workers[character_id]
	_leave_building(worker)
	worker.assigned_id = &""
	_refresh_visibility(worker)
	return true

# Ra khỏi công trình (rút ra, đổi chỗ, công trình mất): dừng việc, chờ việc mới.
func _leave_building(worker: Worker) -> void:
	_release_task(worker)
	if not is_instance_valid(worker.body):
		return
	worker.body.call("set_idle")
	worker.idle_retry = 0.5

# (2026-11-17) Chỉ hiện khi đang đi làm: đã được giao và đang trên đường tới công trình
# (hoặc đang chở hàng cũ về kho). Chưa giao việc hay đã vào trong công trình thì ẩn.
func is_shown(character_id: StringName) -> bool:
	return _workers.has(character_id) and is_instance_valid(_workers[character_id].body) and _workers[character_id].body.visible

func _refresh_visibility(worker: Worker) -> void:
	if not is_instance_valid(worker.body):
		return
	var working_inside := str(worker.body.call("get_state_name")) == "WORKING"
	var shown := worker.task_kind == "deliver" or (worker.assigned_id != &"" and not working_inside)
	worker.body.visible = shown
	worker.body.set("collision_layer", 8 if shown else 0)

func _find_building(instance_id: StringName) -> Node2D:
	for node in get_tree().get_nodes_in_group("placed_buildings"):
		if StringName(str(node.get("instance_id"))) == instance_id:
			return node as Node2D
	return null

# Ai đã sở hữu mà không ở trong đội thì ở lại căn cứ làm việc.
func sync_workers() -> void:
	var navigation := _navigation()
	if not navigation or not navigation.has_world_navigation():
		return
	_sync_pending = false
	var gacha := get_node("/root/GachaManager")
	var party_ids: Array[StringName] = get_node("/root/PartyManager").get_party()
	var wanted: Dictionary = {}
	for character in gacha.get_characters():
		if gacha.is_owned(character["id"]) and not character["id"] in party_ids:
			wanted[character["id"]] = character
	for character_id in _workers.keys():
		if not wanted.has(character_id):
			_flush_cargo(_workers[character_id])
			_remove_worker(character_id)
	for character_id in wanted:
		if not _workers.has(character_id):
			_spawn_worker(wanted[character_id], {})

func to_dict() -> Dictionary:
	var entries: Array[Dictionary] = []
	for worker: Worker in _workers.values():
		if is_instance_valid(worker.body):
			var entry: Dictionary = worker.body.call("to_save_dict")
			entry["character_id"] = str(worker.character_id)
			entry["assigned"] = str(worker.assigned_id)
			entries.append(entry)
	var orders: Dictionary = {}
	for job in _orders:
		var list: Array = []
		for order in _orders[job]:
			list.append({"recipe": str(order["recipe"]), "progress": float(order["progress"])})
		orders[str(job)] = list
	return {"schema_version": SCHEMA_VERSION, "workers": entries, "orders": orders}

func validate_save_data(data: Variant) -> bool:
	if not data is Dictionary or int(data.get("schema_version", 0)) > SCHEMA_VERSION:
		return false
	var entries: Variant = data.get("workers", [])
	if not entries is Array:
		return false
	var gacha := get_node("/root/GachaManager")
	var inventory := get_node("/root/InventoryManager")
	var seen: Dictionary = {}
	for entry in entries:
		if not entry is Dictionary:
			return false
		var character_id := str(entry.get("character_id", ""))
		if seen.has(character_id) or gacha.get_character(StringName(character_id)).is_empty():
			return false
		seen[character_id] = true
		for key in ["x", "y"]:
			var coordinate := float(entry.get(key, INF))
			if not is_finite(coordinate) or absf(coordinate) > 100000.0:
				return false
		var cargo: Variant = entry.get("cargo", {})
		if not cargo is Dictionary:
			return false
		var total := 0
		for item_key in cargo:
			if int(cargo[item_key]) <= 0 or not inventory.get_item_def(StringName(str(item_key))):
				return false
			total += int(cargo[item_key])
		if total > maxi(1, int(entry.get("cargo_capacity", 10))):
			return false
	var orders: Variant = data.get("orders", {})
	if not orders is Dictionary:
		return false
	for job in orders:
		if not _orders.has(StringName(str(job))) or not orders[job] is Array or orders[job].size() > MAX_ORDERS:
			return false
		for order in orders[job]:
			if not order is Dictionary or order_job_for(StringName(str(order.get("recipe", "")))) != StringName(str(job)):
				return false
			var progress := float(order.get("progress", -1.0))
			if not is_finite(progress) or progress < 0.0:
				return false
	return true

# Save cũ không có dữ liệu thợ: bỏ thợ hiện tại rồi tạo lại theo danh sách nhân vật.
func load_from_dict(data: Dictionary) -> bool:
	if not validate_save_data(data):
		return false
	for character_id in _workers.keys():
		_remove_worker(character_id)
	var gacha := get_node("/root/GachaManager")
	var party_ids: Array[StringName] = get_node("/root/PartyManager").get_party()
	for entry in data.get("workers", []):
		var character_id := StringName(str(entry["character_id"]))
		if gacha.is_owned(character_id) and not character_id in party_ids:
			_spawn_worker(gacha.get_character(character_id), entry)
	for job in _orders:
		_orders[job] = []
	var orders: Dictionary = data.get("orders", {})
	for job in orders:
		for order in orders[job]:
			_orders[StringName(str(job))].append({"recipe": StringName(str(order["recipe"])), "progress": minf(float(order["progress"]), ORDER_SECONDS)})
	_sync_pending = true
	return true

# --- Đơn đặt thợ ---

func order_job_for(recipe_id: StringName) -> StringName:
	if recipe_id in ALCHEMIST_ORDERS:
		return &"alchemist"
	if recipe_id == &"gold_bar" or not load("res://scripts/inventory_manager.gd").get_weapon_info(recipe_id).is_empty():
		return &"blacksmith"
	return &""

func get_orders(job: StringName) -> Array:
	return _orders.get(job, []).duplicate(true)

func _order_costs(recipe: CraftingRecipe) -> Dictionary:
	var crafting := get_node("/root/CraftingManager")
	var costs: Dictionary = {}
	for mat_id in recipe.materials:
		costs[StringName(mat_id)] = int(crafting.get_material_cost(recipe, mat_id))
	return costs

func check_order(recipe_id: StringName) -> Dictionary:
	var job := order_job_for(recipe_id)
	var recipe: CraftingRecipe = get_node("/root/CraftingManager").get_recipe(recipe_id)
	if job == &"" or not recipe:
		return {"ok": false, "reason": "Món này không đặt thợ làm được"}
	var lock_reason := str(get_node("/root/CraftingManager").call("get_lock_reason", recipe_id))
	if not lock_reason.is_empty():
		return {"ok": false, "reason": lock_reason}
	if not has_assigned_job(job):
		return {"ok": false, "reason": "Cần %s đang làm ở căn cứ" % ORDER_JOB_NAMES[job]}
	if _orders[job].size() >= MAX_ORDERS:
		return {"ok": false, "reason": "%s đã nhận đủ %d đơn" % [ORDER_JOB_NAMES[job], MAX_ORDERS]}
	var base_manager := get_node("/root/BaseManager")
	var inventory := get_node("/root/InventoryManager")
	var costs := _order_costs(recipe)
	for mat_id in costs:
		if int(base_manager.count_in_storages(mat_id)) + int(inventory.get_item_count(mat_id)) < int(costs[mat_id]):
			return {"ok": false, "reason": "Kho chứa và túi không đủ nguyên liệu"}
	return {"ok": true, "reason": ""}

func place_order(recipe_id: StringName) -> bool:
	var check := check_order(recipe_id)
	if not bool(check["ok"]):
		get_node("/root/NotificationManager").show_warning(str(check["reason"]))
		return false
	var recipe: CraftingRecipe = get_node("/root/CraftingManager").get_recipe(recipe_id)
	var base_manager := get_node("/root/BaseManager")
	var inventory := get_node("/root/InventoryManager")
	var costs := _order_costs(recipe)
	for mat_id in costs:
		var rest := int(costs[mat_id]) - int(base_manager.take_from_storages(mat_id, int(costs[mat_id])))
		if rest > 0:
			inventory.remove_item(mat_id, rest)
	var job := order_job_for(recipe_id)
	_orders[job].append({"recipe": recipe_id, "progress": 0.0})
	get_node("/root/NotificationManager").show_success("%s nhận đơn: %s" % [ORDER_JOB_NAMES[job], recipe.name])
	return true

func _tick_orders(delta: float) -> void:
	for job in _orders:
		var list: Array = _orders[job]
		if list.is_empty() or not has_assigned_job(job):
			continue
		var order: Dictionary = list[0]
		order["progress"] = minf(float(order["progress"]) + delta, ORDER_SECONDS)
		if float(order["progress"]) >= ORDER_SECONDS and _deliver_order(job, order):
			list.pop_front()

# Gửi món xong vào Kho chứa, không được thì vào túi; cả hai đầy thì chờ (giữ nguyên đơn).
func _deliver_order(job: StringName, order: Dictionary) -> bool:
	var recipe: CraftingRecipe = get_node("/root/CraftingManager").get_recipe(order["recipe"])
	if not recipe:
		return true
	var cargo := {recipe.output_item_id: recipe.output_amount}
	var where := "Kho chứa"
	if not bool(get_node("/root/BaseManager").deposit_to_any_storage(cargo)):
		var inventory := get_node("/root/InventoryManager")
		if not bool(inventory.can_add_item(recipe.output_item_id, recipe.output_amount)):
			return false
		inventory.add_item(recipe.output_item_id, recipe.output_amount)
		where = "túi"
	get_node("/root/EventBus").player_activity.emit(StringName("craft_" + str(recipe.output_item_id)), recipe.output_amount)
	get_node("/root/NotificationManager").show_success("%s làm xong %s, đã gửi vào %s" % [ORDER_JOB_NAMES[job], recipe.name, where])
	return true

func _request_sync() -> void:
	_sync_pending = true

func _navigation() -> Node:
	return get_parent().get_node_or_null("NPCManager") if get_parent() else null

func _spawn_worker(character: Dictionary, saved: Dictionary) -> void:
	var scene := get_tree().current_scene if get_tree().current_scene else get_parent()
	var body := NPC_SCENE.instantiate() as Node2D
	if not body:
		return
	var worker := Worker.new()
	worker.character_id = character["id"]
	worker.npc_id = StringName("worker_%s" % str(character["id"]))
	worker.job = character["job"]
	worker.body = body
	body.set("npc_id", worker.npc_id)
	body.set("move_speed", MOVE_SPEED)
	body.set("tunic_color", character["color"])
	body.set("display_name", character["job_name"])
	if saved.is_empty():
		var spawn: Vector2 = _navigation().find_walkable_near(SPAWN_POSITION + Vector2(_workers.size() * 44, 0))
		body.global_position = spawn if is_finite(spawn.x) else SPAWN_POSITION
	else:
		body.call("restore_saved_state", saved)
		var cargo: Dictionary = {}
		var saved_cargo: Dictionary = saved.get("cargo", {})
		for item_key in saved_cargo:
			cargo[StringName(str(item_key))] = int(saved_cargo[item_key])
		body.set("cargo", cargo)
		# Công trình được giao; nạp công trình xong mới tìm thấy nên chỉ giữ mã.
		worker.assigned_id = StringName(str(saved.get("assigned", "")))
	scene.add_child(body)
	body.call("set_idle")
	body.connect("repath_requested", _on_repath_requested.bind(worker))
	worker.idle_retry = 0.2 * _workers.size()
	_workers[worker.character_id] = worker
	_refresh_visibility(worker)

func _remove_worker(character_id: StringName) -> void:
	var worker: Worker = _workers[character_id]
	_release_task(worker)
	if is_instance_valid(worker.body):
		if worker.body.get_parent():
			worker.body.get_parent().remove_child(worker.body)
		worker.body.free()
	_workers.erase(character_id)

func _release_task(worker: Worker) -> void:
	if is_instance_valid(worker.task_node):
		worker.task_node.call("release_npc_reservation", worker.npc_id)
	worker.task_node = null
	worker.task_building = null
	worker.task_kind = ""

func _cancel_task(worker: Worker, reason: String) -> void:
	_release_task(worker)
	worker.body.call("set_idle")
	worker.body.set("status_message", reason)
	worker.idle_retry = 0.5

func _update_gatherer(worker: Worker, delta: float) -> void:
	var body := worker.body
	var state := str(body.call("get_state_name"))
	if state == "MOVING":
		if worker.task_kind == "home" and (not is_instance_valid(worker.task_building) or not _should_sleep(worker)):
			_cancel_task(worker, "Trời sáng, đi làm." if is_instance_valid(worker.task_building) else "Nhà ở không còn.")
		elif worker.task_kind == "station" and not is_instance_valid(worker.task_building):
			_drop_assignment(worker, "Công trình được giao không còn.")
		elif worker.task_kind == "deliver" and not is_instance_valid(worker.task_building):
			_cancel_task(worker, "Kho không còn.")
		return
	if state == "WORKING":
		# (2026-12-20) Đang ngủ ở Nhà ở: sáng (hoặc nhà mất, bị rút việc) thì ra đi làm.
		if worker.task_kind == "home":
			if not is_instance_valid(worker.task_building) or not _should_sleep(worker):
				_cancel_task(worker, "Trời sáng, đi làm.")
				worker.idle_retry = 0.0
				_refresh_visibility(worker)
			return
		# Làm trong công trình (ẩn đi): trạm tự tính sản lượng, tháp có người thì bắn (BaseBuilding).
		if worker.task_kind != "station" or not is_instance_valid(worker.task_building):
			_drop_assignment(worker, "Công trình được giao không còn.")
		elif _should_sleep(worker) and _nearest_house(worker.body.global_position):
			_cancel_task(worker, "Tối rồi, về nhà ngủ.")
			worker.idle_retry = 0.0
			_refresh_visibility(worker)
		return
	if state != "IDLE":
		body.call("set_idle")
		return
	if worker.task_kind == "station":
		if is_instance_valid(worker.task_building) and _distance_to_building(body.global_position, worker.task_building) <= INTERACTION_RANGE:
			body.call("set_working")
			body.set("status_message", "Đang làm trong công trình.")
			_refresh_visibility(worker)
		else:
			_cancel_task(worker, "Không tới được công trình được giao.")
		return
	if worker.task_kind == "home":
		if is_instance_valid(worker.task_building) and _distance_to_building(body.global_position, worker.task_building) <= INTERACTION_RANGE:
			body.call("set_working")
			body.set("status_message", "Đang ngủ ở Nhà ở.")
			_refresh_visibility(worker)
		else:
			_cancel_task(worker, "Không về được Nhà ở.")
		return
	if worker.task_kind == "deliver":
		if is_instance_valid(worker.task_building) and _distance_to_building(body.global_position, worker.task_building) <= INTERACTION_RANGE:
			_deliver(worker)
		else:
			_cancel_task(worker, "Không tới được kho chứa.")
		return
	worker.idle_retry -= delta
	if worker.idle_retry > 0.0:
		return
	worker.idle_retry = RETRY_DELAY
	# Hàng cũ còn mang (save trước khi có trạm) thì giao nốt trước.
	if int(body.call("cargo_used")) > 0:
		if not _assign_delivery(worker):
			body.set("status_message", "Cần xây kho chứa còn chỗ trong căn cứ.")
		return
	if worker.assigned_id == &"":
		body.set("status_message", "Chờ giao việc (ẩn; F cạnh công trình hợp nghề để gọi ra).")
		return
	var building := _find_building(worker.assigned_id)
	if not building:
		_drop_assignment(worker, "Công trình được giao không còn.")
		return
	if _should_sleep(worker):
		var house := _nearest_house(body.global_position)
		if house and _go_to_building(worker, house, "home"):
			body.set("status_message", "Tối rồi, về nhà ngủ.")
			return
	if not _go_to_building(worker, building):
		body.set("status_message", "Chưa tìm được đường tới công trình được giao.")

# (2026-12-20) Lịch trình (giả định của Claude): ban đêm người làm ở trạm khai thác về Nhà ở gần nhất ngủ
# (ẩn trong nhà), sáng ra đi làm lại. Lính canh vẫn gác đêm; bão chỉ trú tại trạm; chưa có Nhà ở thì nghỉ tại trạm.
func _should_sleep(worker: Worker) -> bool:
	if worker.assigned_id == &"" or worker.job == &"guard":
		return false
	var day_night := get_tree().get_first_node_in_group("day_night")
	return day_night != null and bool(day_night.call("is_night"))

func _nearest_house(point: Vector2) -> Node2D:
	var best: Node2D = null
	var best_distance := INF
	for node in get_tree().get_nodes_in_group("placed_buildings"):
		if node.get("building_type_id") == &"house" and not bool(node.get("is_preview")) and not node.is_queued_for_deletion():
			var distance := point.distance_to((node as Node2D).global_position)
			if distance < best_distance:
				best = node
				best_distance = distance
	return best

func is_sleeping(character_id: StringName) -> bool:
	if not _workers.has(character_id):
		return false
	var worker: Worker = _workers[character_id]
	return worker.task_kind == "home" and is_instance_valid(worker.body) and str(worker.body.call("get_state_name")) == "WORKING"

# Đi tới công trình được giao; tới nơi thì vào trong làm việc (xem nhánh "station" ở trên).
func _go_to_building(worker: Worker, building: Node2D, kind: String = "station") -> bool:
	var body := worker.body
	if _distance_to_building(body.global_position, building) <= INTERACTION_RANGE:
		worker.task_building = building
		worker.task_kind = kind
		return true
	var half: Vector2 = (building.call("get_footprint") as Vector2) * 0.5 + Vector2(INTERACTION_GAP, INTERACTION_GAP)
	var stand_point: Vector2 = body.global_position.clamp(building.global_position - half, building.global_position + half)
	# (2026-12-26) Đứng chéo góc công trình thì điểm gần nhất có thể vẫn ngoài tầm: thử tiếp giữa bốn mặt.
	var stand_points: Array[Vector2] = [stand_point]
	for side in [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]:
		stand_points.append(building.global_position + side * half)
	var path := PackedVector2Array()
	for point in stand_points:
		path = _navigation().get_world_path(body.global_position, point)
		if not path.is_empty() and _distance_to_building(path[path.size() - 1], building) <= INTERACTION_RANGE:
			break
		path = PackedVector2Array()
	if path.is_empty():
		return false
	worker.task_building = building
	worker.task_kind = kind
	worker.repaths = 0
	body.call("set_path", path, path[path.size() - 1])
	return true

# Công trình bị phá hoặc không còn: bỏ giao việc, hiện lại ở chỗ cũ.
func _drop_assignment(worker: Worker, reason: String) -> void:
	_leave_building(worker)
	worker.assigned_id = &""
	worker.body.set("status_message", reason)
	_refresh_visibility(worker)

# Số nhân vật gacha được giao vào công trình (kể cả đang đi đường hay về nhà ngủ): dùng đếm chỗ ngủ.
func count_assigned_to(building_id: StringName) -> int:
	var count := 0
	for worker: Worker in _workers.values():
		if worker.assigned_id == building_id:
			count += 1
	return count

# Số nhân vật gacha đang làm việc tại trạm (BaseBuilding dùng để tăng tốc và xuất đặc biệt).
func count_station_workers(station_id: StringName) -> int:
	var count := 0
	for worker: Worker in _workers.values():
		if worker.task_kind == "station" and is_instance_valid(worker.task_building) and is_instance_valid(worker.body) \
				and StringName(str(worker.task_building.get("instance_id"))) == station_id and str(worker.body.call("get_state_name")) == "WORKING":
			count += 1
	return count

func _split_cargo(body: Node2D) -> Dictionary:
	var storable: Dictionary = {}
	var gold_ore := 0
	var cargo: Dictionary = body.get("cargo")
	for item_key in cargo:
		if StringName(str(item_key)) == &"gold_ore":
			gold_ore += int(cargo[item_key])
		else:
			storable[StringName(str(item_key))] = int(cargo[item_key])
	return {"storable": storable, "gold_ore": gold_ore}

func _assign_delivery(worker: Worker) -> bool:
	var body := worker.body
	var base_manager := get_node("/root/BaseManager")
	var storable: Dictionary = _split_cargo(body)["storable"]
	var storages: Array[Node2D] = []
	for candidate in get_tree().get_nodes_in_group("placed_buildings"):
		var building := candidate as Node2D
		if building and StringName(str(building.get("building_type_id"))) == &"storage":
			if storable.is_empty() or bool(base_manager.can_deposit_npc_cargo(StringName(str(building.get("instance_id"))), storable)):
				storages.append(building)
	storages.sort_custom(func(a: Node2D, b: Node2D) -> bool: return body.global_position.distance_squared_to(a.global_position) < body.global_position.distance_squared_to(b.global_position))
	for building in storages.slice(0, MAX_PATH_TRIES):
		var half: Vector2 = (building.call("get_footprint") as Vector2) * 0.5 + Vector2(INTERACTION_GAP, INTERACTION_GAP)
		var stand_point: Vector2 = body.global_position.clamp(building.global_position - half, building.global_position + half)
		var path: PackedVector2Array = _navigation().get_world_path(body.global_position, stand_point)
		if path.is_empty() or _distance_to_building(path[path.size() - 1], building) > INTERACTION_RANGE:
			continue
		worker.task_building = building
		worker.task_kind = "deliver"
		worker.repaths = 0
		body.call("set_path", path, path[path.size() - 1])
		return true
	return false

func _deliver(worker: Worker) -> void:
	var body := worker.body
	var parts := _split_cargo(body)
	var storable: Dictionary = parts["storable"]
	var building_id := StringName(str(worker.task_building.get("instance_id")))
	if storable.is_empty() or bool(get_node("/root/BaseManager").deposit_npc_cargo(building_id, storable)):
		_collect_gold(int(parts["gold_ore"]))
		body.set("cargo", {})
	_release_task(worker)
	body.call("set_idle")
	worker.idle_retry = 0.5

func _collect_gold(gold_ore: int) -> void:
	if gold_ore > 0:
		var wallet := get_node("/root/WalletManager")
		wallet.add_gold(gold_ore * wallet.GOLD_PER_ORE)

# Thợ vào đội thì hàng đang mang không bị mất: vào kho, không có kho thì vào túi người chơi.
func _flush_cargo(worker: Worker) -> void:
	if not is_instance_valid(worker.body):
		return
	var parts := _split_cargo(worker.body)
	_collect_gold(int(parts["gold_ore"]))
	worker.body.set("cargo", {})
	var storable: Dictionary = parts["storable"]
	if storable.is_empty():
		return
	var base_manager := get_node("/root/BaseManager")
	for building in get_tree().get_nodes_in_group("placed_buildings"):
		if StringName(str(building.get("building_type_id"))) == &"storage" and bool(base_manager.deposit_npc_cargo(StringName(str(building.get("instance_id"))), storable)):
			return
	var inventory := get_node("/root/InventoryManager")
	for item_id in storable:
		inventory.add_item(item_id, int(storable[item_id]))

func _distance_to_building(point: Vector2, building: Node2D) -> float:
	var half: Vector2 = (building.call("get_footprint") as Vector2) * 0.5
	return point.distance_to(point.clamp(building.global_position - half, building.global_position + half))

func _on_repath_requested(_npc_id: StringName, destination: Vector2, worker: Worker) -> void:
	if not is_instance_valid(worker.body):
		return
	worker.repaths += 1
	if worker.repaths > MAX_STUCK_REPATHS:
		_cancel_task(worker, "Bị kẹt; đang tìm việc khác.")
		return
	var path: PackedVector2Array = _navigation().get_world_path(worker.body.global_position, destination)
	if path.is_empty():
		_cancel_task(worker, "Không tìm thấy đường.")
	else:
		worker.body.call("set_path", path, path[path.size() - 1])
