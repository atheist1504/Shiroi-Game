extends Node

# QuestManager - Hệ thống quản lý nhiệm vụ hướng sự kiện (Event-Driven Quest System)
# Tách bạch định nghĩa nhiệm vụ tĩnh và tiến độ runtime.

const SCHEMA_VERSION: int = 1

enum QuestStatus {
	LOCKED = 0,
	AVAILABLE = 1, # (2026-12-25) chỉ còn trong save cũ, nạp vào thì thành ACTIVE
	ACTIVE = 2,
	READY_TO_COMPLETE = 3,
	COMPLETED = 4
}

# Tín hiệu nhiệm vụ
signal quest_status_changed(quest_id: StringName, new_status: int)
signal quest_progress_updated(quest_id: StringName, objective_id: StringName, current: int, required: int)
signal quest_ready_to_complete(quest_id: StringName)
signal quest_completed(quest_id: StringName)
signal quest_notification(message: String)

# 1. DANH MỤC NHIỆM VỤ TĨNH: đọc từ data/quests/quests.json (docs/NHIEM_VU.md, mục "Sửa nhiệm vụ").
# Sửa nội dung nhiệm vụ thì chỉ sửa file dữ liệu, không cần sửa code.
const QUEST_DATA_PATH: String = "res://data/quests/quests.json"
const OBJECTIVE_TYPES: Array[String] = ["defeat_enemy", "discover_region", "collect_item", "build_building", "gacha_pull", "repel_raid", "first_night", "story_event"]
var _quest_definitions: Dictionary = {}

# Đọc file nhiệm vụ, đổi về đúng kiểu code dùng (mã -> StringName, số -> int).
# Nhiệm vụ sai cấu trúc bị bỏ qua và báo lỗi trong log, các nhiệm vụ khác vẫn chạy.
static func load_definitions(path: String) -> Dictionary:
	var result: Dictionary = {}
	if not FileAccess.file_exists(path):
		push_error("QuestManager: không thấy file nhiệm vụ " + path)
		return result
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary or not parsed.get("quests") is Array:
		push_error("QuestManager: file nhiệm vụ không đúng định dạng JSON {\"quests\": [...]}: " + path)
		return result
	for raw in parsed["quests"]:
		var quest := _parse_quest(raw)
		if quest.is_empty():
			continue
		if result.has(quest["id"]):
			push_error("QuestManager: trùng mã nhiệm vụ " + str(quest["id"]))
			continue
		result[quest["id"]] = quest
	for quest_id in result:
		var requires: StringName = result[quest_id].get("requires", &"")
		if requires != &"" and not result.has(requires):
			push_error("QuestManager: nhiệm vụ %s cần %s nhưng không có nhiệm vụ đó" % [quest_id, requires])
	return result

static func _parse_quest(raw: Variant) -> Dictionary:
	if not raw is Dictionary or str(raw.get("id", "")).is_empty() or not raw.get("objectives") is Array:
		push_error("QuestManager: nhiệm vụ thiếu id hoặc objectives: " + str(raw))
		return {}
	var quest: Dictionary = raw.duplicate(true)
	quest["id"] = StringName(str(raw["id"]))
	if raw.has("requires"):
		quest["requires"] = StringName(str(raw["requires"]))
	var objectives: Array = []
	for raw_obj in raw["objectives"]:
		if not raw_obj is Dictionary or str(raw_obj.get("id", "")).is_empty() or not str(raw_obj.get("type", "")) in OBJECTIVE_TYPES:
			push_error("QuestManager: mục tiêu sai trong nhiệm vụ %s: %s" % [raw["id"], str(raw_obj)])
			return {}
		var obj: Dictionary = raw_obj.duplicate(true)
		for key in ["id", "target_id", "region_id"]:
			obj[key] = StringName(str(raw_obj.get(key, "")))
		obj["required_amount"] = maxi(1, int(raw_obj.get("required_amount", 1)))
		if raw_obj.has("stage_tinh_van"):
			var stages: Dictionary = {}
			for stage in raw_obj["stage_tinh_van"]:
				stages[int(stage)] = int(raw_obj["stage_tinh_van"][stage])
			obj["stage_tinh_van"] = stages
		objectives.append(obj)
	quest["objectives"] = objectives
	var rewards: Dictionary = raw.get("rewards", {}).duplicate(true)
	if rewards.has("unlock_regions"):
		var regions: Array = []
		for region in rewards["unlock_regions"]:
			regions.append(StringName(str(region)))
		rewards["unlock_regions"] = regions
	if rewards.has("flags"):
		var flags: Dictionary = {}
		for flag in rewards["flags"]:
			flags[StringName(str(flag))] = rewards["flags"][flag]
		rewards["flags"] = flags
	for key in ["tinh_van", "xp", "gold"]:
		if rewards.has(key):
			rewards[key] = int(rewards[key])
	quest["rewards"] = rewards
	return quest

# 2. DỮ LIỆU TIẾN ĐỘ RUNTIME
var _quest_status: Dictionary = {} # quest_id -> QuestStatus
var _quest_progress: Dictionary = {} # quest_id -> { objective_id: current_count }
var _completed_quests: Array[StringName] = []
var _reward_ledger: Array[Dictionary] = [] # Ghi nhận phần thưởng an toàn chống trùng lặp

var _is_loading: bool = false
# (2026-12-19) Việc vặt lặp lại ("repeat": "daily"): sang ngày mới (lịch máy, như cửa hàng)
# thì việc đã trả mở lại với tiến độ 0.
var _daily_day: String = ""
var _daily_check_left: float = 0.0
const DAILY_CHECK_SECONDS: float = 2.0

func _ready() -> void:
	_quest_definitions = load_definitions(QUEST_DATA_PATH)
	_init_default_quest_states()
	_connect_event_bus()
	_connect_inventory.call_deferred() # InventoryManager nạp sau
	_daily_day = get_today()

func _process(delta: float) -> void:
	_daily_check_left -= delta
	if _daily_check_left <= 0.0:
		_daily_check_left = DAILY_CHECK_SECONDS
		refresh_daily()

func is_daily(quest_id: StringName) -> bool:
	return str(_quest_definitions.get(quest_id, {}).get("repeat", "")) == "daily"

# Ngày hiện tại theo lịch máy; dùng chung cách tính ngày với cửa hàng nếu có.
func get_today() -> String:
	var base_manager := get_node_or_null("/root/BaseManager")
	if base_manager and base_manager.has_method("get_shop_day"):
		return str(base_manager.call("get_shop_day"))
	return Time.get_date_string_from_system()

# (2026-12-26) Mỗi ngày bốc DAILY_COUNT việc vặt trong danh sách, nhiều nhất DAILY_FIGHTS việc đánh quái.
# Việc không được bốc thì khóa (ẩn khỏi Nhật ký). Cùng một ngày luôn bốc ra như nhau.
const DAILY_COUNT: int = 4
const DAILY_FIGHTS: int = 1

# Sang ngày mới thì bốc việc khác. Trả về số việc mới mở.
func refresh_daily() -> int:
	var today := get_today()
	if today == _daily_day:
		return 0
	_daily_day = today
	if get_open_dailies().is_empty():
		return 0 # chưa có Trại
	var opened := _roll_daily()
	if opened.is_empty():
		return 0
	quest_notification.emit("Việc vặt hôm nay: %d việc mới. Xem trong Nhật ký." % opened.size())
	return opened.size()

# Các việc vặt của hôm nay, gồm cả việc đã xong.
func get_open_dailies() -> Array[StringName]:
	var out: Array[StringName] = []
	for q_id in _quest_definitions.keys():
		if is_daily(q_id) and _quest_status.get(q_id, QuestStatus.LOCKED) != QuestStatus.LOCKED:
			out.append(q_id)
	return out

func _is_fight(quest_id: StringName) -> bool:
	return _quest_definitions[quest_id]["objectives"].any(func(obj): return obj["type"] == "defeat_enemy")

# Việc đang làm dở hoặc chờ nhận thưởng được giữ và chiếm chỗ. Việc nộp đồ không tính là làm dở
# vì tiến độ của nó chỉ là số đồ trong túi. keep_completed: nạp save cũ giữa ngày thì giữ việc đã xong.
func _roll_daily(keep_completed: bool = false) -> Array[StringName]:
	var picked: Array[StringName] = []
	var pool: Array[StringName] = []
	for q_id in _quest_definitions.keys():
		if not is_daily(q_id):
			continue
		var status: int = _quest_status.get(q_id, QuestStatus.LOCKED)
		var started: bool = status in [QuestStatus.ACTIVE, QuestStatus.READY_TO_COMPLETE] and not is_delivery(q_id) and _quest_progress[q_id].values().any(func(value): return int(value) > 0)
		if (started or (keep_completed and status == QuestStatus.COMPLETED)) and picked.size() < DAILY_COUNT:
			picked.append(q_id)
		else:
			pool.append(q_id)
	var kept := picked.duplicate()
	var fights: int = picked.filter(_is_fight).size()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("shiroi_chores_" + _daily_day)
	while picked.size() < DAILY_COUNT and not pool.is_empty():
		var q_id: StringName = pool.pop_at(rng.randi_range(0, pool.size() - 1))
		if _is_fight(q_id):
			if fights >= DAILY_FIGHTS:
				continue
			fights += 1
		picked.append(q_id)
	var opened: Array[StringName] = []
	for q_id in _quest_definitions.keys():
		if not is_daily(q_id) or q_id in kept:
			continue
		var status: int = QuestStatus.ACTIVE if q_id in picked else QuestStatus.LOCKED
		if status == QuestStatus.ACTIVE:
			opened.append(q_id)
		_completed_quests.erase(q_id)
		for obj in _quest_definitions[q_id].get("objectives", []):
			_quest_progress[q_id][obj["id"]] = 0
		_delivery_told.erase(q_id)
		_quest_status[q_id] = status
		if not _is_loading:
			quest_status_changed.emit(q_id, status)
	_sync_deliveries()
	return opened

# (2026-12-26) Nhiệm vụ nộp đồ: tiến độ là số đang có trong túi, dùng bớt thì giảm; chỉ trừ đồ khi bấm Nộp.
var _delivery_told: Dictionary = {} # đã báo "đủ đồ để nộp", tránh báo lại mỗi lần số đồ lên xuống

func _connect_inventory() -> void:
	var inventory = get_node_or_null("/root/InventoryManager")
	if inventory:
		inventory.inventory_changed.connect(_sync_deliveries)

func is_delivery(quest_id: StringName) -> bool:
	return _quest_definitions.get(quest_id, {}).get("objectives", []).any(func(obj): return bool(obj.get("consume", false)))

# Chữ trên nút, ví dụ "Nộp 15 Gỗ".
func get_delivery_text(quest_id: StringName) -> String:
	var inventory = get_node("/root/InventoryManager")
	var parts: Array[String] = []
	for obj in _quest_definitions.get(quest_id, {}).get("objectives", []):
		if bool(obj.get("consume", false)):
			var def = inventory.get_item_def(obj["target_id"])
			parts.append("%d %s" % [int(obj["required_amount"]), def.name if def else str(obj["target_id"])])
	return "Nộp " + ", ".join(parts)

func _sync_deliveries() -> void:
	var inventory = get_node_or_null("/root/InventoryManager")
	if not inventory or _is_loading:
		return
	for q_id in _quest_definitions.keys():
		if not is_delivery(q_id) or not (_quest_status.get(q_id) in [QuestStatus.ACTIVE, QuestStatus.READY_TO_COMPLETE]):
			continue
		for obj in _quest_definitions[q_id]["objectives"]:
			if not bool(obj.get("consume", false)):
				continue
			var held: int = mini(inventory.get_item_count(obj["target_id"]), int(obj["required_amount"]))
			if held != int(_quest_progress[q_id].get(obj["id"], 0)):
				_quest_progress[q_id][obj["id"]] = held
				quest_progress_updated.emit(q_id, obj["id"], held, int(obj["required_amount"]))
		var status: int = QuestStatus.READY_TO_COMPLETE if _are_all_objectives_completed(q_id) else QuestStatus.ACTIVE
		if status == _quest_status[q_id]:
			continue
		_quest_status[q_id] = status
		quest_status_changed.emit(q_id, status)
		if status == QuestStatus.READY_TO_COMPLETE and not _delivery_told.has(q_id):
			_delivery_told[q_id] = true
			quest_ready_to_complete.emit(q_id)
			quest_notification.emit("★ Đủ đồ để nộp: %s! Mở Nhật ký, bấm Nộp." % _quest_definitions[q_id].get("title", str(q_id)))

# Mục tiêu nộp đồ ("consume": true): đủ đồ trong túi mới trả được, trả thì trừ đồ.
func _missing_delivery(quest_id: StringName) -> String:
	var inventory = get_node_or_null("/root/InventoryManager")
	if not inventory:
		return ""
	for obj in _quest_definitions[quest_id].get("objectives", []):
		if obj.get("type") == "collect_item" and bool(obj.get("consume", false)):
			var need: int = obj["required_amount"]
			if inventory.get_item_count(obj["target_id"]) < need:
				var def = inventory.get_item_def(obj["target_id"])
				return "Cần có %d %s trong túi để nộp." % [need, def.name if def else str(obj["target_id"])]
	return ""

# Khởi tạo trạng thái ban đầu cho các nhiệm vụ
func _init_default_quest_states() -> void:
	for q_id in _quest_definitions.keys():
		var def: Dictionary = _quest_definitions[q_id]
		_quest_status[q_id] = QuestStatus.ACTIVE if def.get("auto_available", false) else QuestStatus.LOCKED

		_quest_progress[q_id] = {}
		for obj in def.get("objectives", []):
			_quest_progress[q_id][obj["id"]] = 0

# Lắng nghe sự kiện từ EventBus
func _connect_event_bus() -> void:
	var event_bus = get_node_or_null("/root/EventBus")
	if not event_bus:
		return

	if event_bus.has_signal("enemy_defeated"):
		event_bus.enemy_defeated.connect(_on_enemy_defeated)
	if event_bus.has_signal("region_discovered"):
		event_bus.region_discovered.connect(_on_region_discovered)
	if event_bus.has_signal("building_placed"):
		event_bus.building_placed.connect(func(_id: StringName, type_id: StringName, _base: StringName): _advance_matching("build_building", type_id))
	if event_bus.has_signal("gacha_pulled"):
		event_bus.gacha_pulled.connect(func(_count: int): _advance_matching("gacha_pull", &""))
	if event_bus.has_signal("raid_repelled"):
		event_bus.raid_repelled.connect(func(_wave: int): _advance_matching("repel_raid", &""))
	if event_bus.has_signal("item_collected"):
		event_bus.item_collected.connect(func(item_id: StringName, amount: int): _advance_matching("collect_item", item_id, amount))

# Cho các màn chơi tự báo mục tiêu không đi qua EventBus (ví dụ đêm đầu).
func report_objective(objective_type: String, target_id: StringName = &"") -> void:
	_advance_matching(objective_type, target_id)

func _advance_matching(objective_type: String, target_id: StringName, amount: int = 1) -> void:
	for q_id in _quest_status.keys():
		if _quest_status[q_id] != QuestStatus.ACTIVE:
			continue
		for obj in _quest_definitions.get(q_id, {}).get("objectives", []):
			if obj.get("type") == objective_type and obj.get("target_id") == target_id and not bool(obj.get("consume", false)):
				_advance_objective(q_id, obj["id"], amount, obj["required_amount"], obj.get("description", ""))

# Mở nhiệm vụ nối tiếp và làm được ngay, không cần bấm nhận (2026-12-25); việc người chơi đã làm trước đó vẫn được tính.
# Nhiều nhiệm vụ mở cùng lúc thì chỉ báo một dòng.
func _unlock_followups(completed_id: StringName) -> void:
	var opened: Array[StringName] = []
	for q_id in _quest_definitions.keys():
		var def: Dictionary = _quest_definitions[q_id]
		if def.get("requires", &"") != completed_id or _quest_status.get(q_id) != QuestStatus.LOCKED or is_daily(q_id):
			continue
		_quest_status[q_id] = QuestStatus.ACTIVE
		opened.append(q_id)
	# Việc vặt chỉ mở phần của hôm nay.
	if get_open_dailies().is_empty() and _quest_definitions.keys().any(func(q_id): return is_daily(q_id) and _quest_definitions[q_id].get("requires", &"") == completed_id):
		opened.append_array(_roll_daily())
	if opened.size() == 1:
		quest_notification.emit("Nhiệm vụ mới: " + str(_quest_definitions[opened[0]].get("title", opened[0])))
	elif opened.size() > 1:
		quest_notification.emit("Mở %d nhiệm vụ mới, làm cùng lúc được. Xem trong Nhật ký." % opened.size())
	for q_id in opened:
		quest_status_changed.emit(q_id, _quest_status[q_id])
		if not is_daily(q_id): # việc vặt phải làm trong ngày, đồ có sẵn trong túi không tính
			_apply_existing_progress(q_id)

func _apply_existing_progress(quest_id: StringName) -> void:
	var world_state = get_node_or_null("/root/WorldState")
	var gacha = get_node_or_null("/root/GachaManager")
	for obj in _quest_definitions[quest_id].get("objectives", []):
		var already_done := false
		match obj.get("type"):
			"discover_region":
				already_done = world_state != null and world_state.is_region_discovered(obj["target_id"])
			"gacha_pull":
				already_done = gacha != null and gacha.get_total_pulls() > 0
			"build_building":
				for building in get_tree().get_nodes_in_group("placed_buildings"):
					if StringName(str(building.get("building_type_id"))) == obj["target_id"]:
						already_done = true
			"collect_item":
				if bool(obj.get("consume", false)):
					_sync_deliveries()
					continue
				# Đồ đang có trong túi được tính luôn.
				var inventory = get_node_or_null("/root/InventoryManager")
				var held: int = inventory.get_item_count(obj["target_id"]) if inventory else 0
				if held > 0:
					_advance_objective(quest_id, obj["id"], held, obj["required_amount"], obj.get("description", ""))
		if already_done:
			_advance_objective(quest_id, obj["id"], obj["required_amount"], obj["required_amount"], obj.get("description", ""))

# Xử lý sự kiện tiêu diệt quái: CHỈ đếm cho các nhiệm vụ ACTIVE phù hợp
func _on_enemy_defeated(enemy_id: StringName, region_id: StringName) -> void:
	for q_id in _quest_status.keys():
		if _quest_status[q_id] != QuestStatus.ACTIVE:
			continue # Không đếm nếu nhiệm vụ chưa mở hoặc đã xong!

		var def: Dictionary = _quest_definitions.get(q_id, {})
		var objectives: Array = def.get("objectives", [])

		for obj in objectives:
			if obj.get("type") == "defeat_enemy":
				var target_match: bool = (obj.get("target_id") == enemy_id)
				var req_region: StringName = obj.get("region_id", &"")
				var region_match: bool = (req_region == StringName() or req_region == region_id)

				if target_match and region_match:
					_advance_objective(q_id, obj["id"], 1, obj["required_amount"], obj.get("description", ""))

# Xử lý sự kiện khám phá khu vực
func _on_region_discovered(region_id: StringName) -> void:
	for q_id in _quest_status.keys():
		if _quest_status[q_id] != QuestStatus.ACTIVE:
			continue

		var def: Dictionary = _quest_definitions.get(q_id, {})
		var objectives: Array = def.get("objectives", [])

		for obj in objectives:
			if obj.get("type") == "discover_region":
				if obj.get("target_id") == region_id:
					_advance_objective(q_id, obj["id"], 1, obj["required_amount"], obj.get("description", ""))

# Tăng tiến độ mục tiêu và kiểm tra điều kiện sẵn sàng trả
func _advance_objective(quest_id: StringName, obj_id: StringName, amount: int, required: int, desc: String) -> void:
	if not _quest_progress.has(quest_id):
		_quest_progress[quest_id] = {}

	var cur: int = _quest_progress[quest_id].get(obj_id, 0)
	if cur >= required:
		return # Không tăng vượt required_amount

	cur = mini(required, cur + amount)
	_quest_progress[quest_id][obj_id] = cur

	quest_progress_updated.emit(quest_id, obj_id, cur, required)

	var def: Dictionary = _quest_definitions.get(quest_id, {})
	var title: String = def.get("title", str(quest_id))
	quest_notification.emit("Tiến độ %s: %d/%d (%s)" % [title, cur, required, desc])
	_grant_stage_reward(def, obj_id, cur)

	# Kiểm tra xem toàn bộ mục tiêu của nhiệm vụ đã đạt chưa
	if _are_all_objectives_completed(quest_id):
		_quest_status[quest_id] = QuestStatus.READY_TO_COMPLETE
		quest_status_changed.emit(quest_id, QuestStatus.READY_TO_COMPLETE)
		quest_ready_to_complete.emit(quest_id)
		quest_notification.emit("★ Xong nhiệm vụ: %s! Mở Nhật ký để nhận thưởng." % title)

# Thưởng theo giai đoạn: mỗi mốc tiến độ chỉ đạt một lần vì tiến độ chỉ tăng.
func _grant_stage_reward(def: Dictionary, obj_id: StringName, progress: int) -> void:
	var wallet = get_node_or_null("/root/WalletManager")
	if not wallet:
		return
	for obj in def.get("objectives", []):
		if obj["id"] == obj_id:
			wallet.add_tinh_van(int(obj.get("stage_tinh_van", {}).get(progress, 0)))

func _are_all_objectives_completed(quest_id: StringName) -> bool:
	var def: Dictionary = _quest_definitions.get(quest_id, {})
	var objectives: Array = def.get("objectives", [])
	var prog: Dictionary = _quest_progress.get(quest_id, {})

	for obj in objectives:
		var cur: int = prog.get(obj["id"], 0)
		var req: int = obj.get("required_amount", 1)
		if cur < req:
			return false
	return true

# --- 3. PUBLIC APIS ---

# Hoàn thành nhiệm vụ và nhận thưởng đúng một lần
func complete_quest(quest_id: StringName) -> bool:
	if not _quest_definitions.has(quest_id):
		return false

	var status: int = _quest_status.get(quest_id, QuestStatus.LOCKED)
	if status != QuestStatus.READY_TO_COMPLETE:
		return false # Phải đạt trạng thái READY_TO_COMPLETE mới được trả

	var missing := _missing_delivery(quest_id)
	if not missing.is_empty():
		quest_notification.emit(missing)
		return false

	var def: Dictionary = _quest_definitions[quest_id]
	var rewards: Dictionary = def.get("rewards", {})
	var deliver_inventory = get_node_or_null("/root/InventoryManager")
	if deliver_inventory:
		_quest_status[quest_id] = QuestStatus.COMPLETED # trừ đồ làm túi đổi, đừng tính lại nhiệm vụ này
		_delivery_told.erase(quest_id)
		for obj in def.get("objectives", []):
			if obj.get("type") == "collect_item" and bool(obj.get("consume", false)):
				deliver_inventory.remove_item(obj["target_id"], int(obj["required_amount"]))

	# Áp dụng phần thưởng qua WorldState API (không sửa trực tiếp)
	var world_state = get_node_or_null("/root/WorldState")
	if world_state:
		# Mở khóa khu vực
		for r_id in rewards.get("unlock_regions", []):
			world_state.unlock_region(r_id)

		# Đặt cờ thế giới
		var flags: Dictionary = rewards.get("flags", {})
		for f_key in flags.keys():
			world_state.set_flag(f_key, flags[f_key])

	var wallet = get_node_or_null("/root/WalletManager")
	if wallet:
		wallet.add_tinh_van(int(rewards.get("tinh_van", 0)))
		if int(rewards.get("gold", 0)) > 0:
			wallet.add_gold(int(rewards["gold"]))

	var party = get_node_or_null("/root/PartyManager")
	if party:
		party.grant_xp(int(rewards.get("xp", 0)))

	# (2026-12-01) Vật phẩm thưởng, ví dụ {"exp_potion": 1}. Túi đầy thì phần dư bị mất, có báo.
	var inventory = get_node_or_null("/root/InventoryManager")
	if inventory:
		for item_id in rewards.get("items", {}):
			var excess: int = inventory.add_item(StringName(str(item_id)), int(rewards["items"][item_id]))
			var notif_mgr = get_node_or_null("/root/NotificationManager")
			if excess > 0 and notif_mgr:
				notif_mgr.show_warning("Túi đồ đầy, mất %d phần thưởng." % excess)

	# Ghi nhận sổ cái phần thưởng (Reward Ledger)
	var timestamp := Time.get_time_string_from_system()
	for item in rewards.get("ledger", []):
		_reward_ledger.append({
			"time": timestamp,
			"quest_id": str(quest_id),
			"reward": str(item)
		})

	# Cập nhật trạng thái COMPLETED
	_quest_status[quest_id] = QuestStatus.COMPLETED
	if not (quest_id in _completed_quests):
		_completed_quests.append(quest_id)

	# Phát sự kiện toàn cục
	var event_bus = get_node_or_null("/root/EventBus")
	if event_bus and event_bus.has_signal("quest_completed"):
		event_bus.quest_completed.emit(quest_id)

	quest_status_changed.emit(quest_id, QuestStatus.COMPLETED)
	quest_completed.emit(quest_id)

	var title: String = def.get("title", str(quest_id))
	quest_notification.emit("✓ HOÀN THÀNH: %s! Đã nhận thưởng." % title)
	_unlock_followups(quest_id)
	return true

func get_quest_status(quest_id: StringName) -> int:
	return _quest_status.get(quest_id, QuestStatus.LOCKED)

func get_quest_definition(quest_id: StringName) -> Dictionary:
	return _quest_definitions.get(quest_id, {}).duplicate(true)

func get_all_quest_ids() -> Array:
	return _quest_definitions.keys()

func get_objective_progress(quest_id: StringName, obj_id: StringName) -> int:
	if _quest_progress.has(quest_id):
		return _quest_progress[quest_id].get(obj_id, 0)
	return 0

# (2026-12-26) Nhiệm vụ còn khóa thì trả về việc phải làm trước ("Cần làm nhiệm vụ: ..."), không khóa thì trống.
func get_lock_text(quest_id: StringName) -> String:
	if get_quest_status(quest_id) != QuestStatus.LOCKED:
		return ""
	var first := quest_id
	while get_quest_status(first) == QuestStatus.LOCKED and _quest_definitions[first].get("requires", &"") != &"":
		first = _quest_definitions[first]["requires"]
	var title := str(_quest_definitions[first]["title"])
	title = title.get_slice("] ", 1) if title.begins_with("[") else title
	return ("Cần nhận thưởng nhiệm vụ: " if get_quest_status(first) == QuestStatus.READY_TO_COMPLETE else "Cần làm nhiệm vụ: ") + title

# --- Theo dõi nhiệm vụ (2026-12-25): một nhiệm vụ, mã lưu trong cờ WorldState ---
const TRACKED_FLAG: StringName = &"tracked_quest"

# Trống khi không theo dõi, hoặc nhiệm vụ đã nhận thưởng / còn khóa.
func get_tracked_quest() -> StringName:
	var quest_id := StringName(str(get_node("/root/WorldState").get_flag(TRACKED_FLAG, "")))
	return quest_id if get_quest_status(quest_id) in [QuestStatus.ACTIVE, QuestStatus.READY_TO_COMPLETE] else &""

func set_tracked_quest(quest_id: StringName) -> void:
	get_node("/root/WorldState").set_flag(TRACKED_FLAG, str(quest_id))

# Chỗ cần tới của các mục tiêu chưa xong: [{"position", "radius" (0 là đúng điểm), "text"}].
func get_tracked_places() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var quest_id := get_tracked_quest()
	if quest_id == &"":
		return out
	for obj in _quest_definitions[quest_id]["objectives"]:
		if get_objective_progress(quest_id, obj["id"]) >= int(obj["required_amount"]):
			continue
		for place in obj.get("places", []):
			out.append({"position": Vector2(place[0], place[1]), "radius": float(place[2]), "text": str(obj["description"])})
	return out

func get_reward_ledger() -> Array[Dictionary]:
	return _reward_ledger.duplicate(true)

func get_status_name(status: int) -> String:
	match status:
		QuestStatus.LOCKED: return "Chưa mở"
		QuestStatus.ACTIVE: return "Đang thực hiện"
		QuestStatus.READY_TO_COMPLETE: return "Chờ nhận thưởng"
		QuestStatus.COMPLETED: return "Đã hoàn thành"
		_: return "Không xác định"

# --- 4. SERIALIZATION (XUẤT & NẠP DỮ LIỆU) ---

func to_dict() -> Dictionary:
	var status_str: Dictionary = {}
	for k in _quest_status.keys():
		status_str[str(k)] = _quest_status[k]

	var prog_str: Dictionary = {}
	for q_key in _quest_progress.keys():
		prog_str[str(q_key)] = {}
		for o_key in _quest_progress[q_key].keys():
			prog_str[str(q_key)][str(o_key)] = _quest_progress[q_key][o_key]

	var comp_str: Array = []
	for c in _completed_quests:
		comp_str.append(str(c))

	return {
		"schema_version": SCHEMA_VERSION,
		"quest_status": status_str,
		"quest_progress": prog_str,
		"completed_quests": comp_str,
		"reward_ledger": _reward_ledger.duplicate(true),
		"daily_day": _daily_day
	}

func load_from_dict(data: Dictionary) -> bool:
	if not (data is Dictionary):
		push_error("QuestManager.load_from_dict: Dữ liệu không hợp lệ!")
		return false

	if not data.has("schema_version") or int(data["schema_version"]) > SCHEMA_VERSION:
		push_error("QuestManager.load_from_dict: Schema không tương thích!")
		return false

	if not (data.has("quest_status") and data.has("quest_progress") and data.has("completed_quests") and data.has("reward_ledger")):
		push_error("QuestManager.load_from_dict: Thiếu trường bắt buộc!")
		return false

	_is_loading = true

	# Save cũ chưa biết các quest mới: quest đó phải về trạng thái mặc định.
	_quest_status.clear()
	_quest_progress.clear()
	_init_default_quest_states()

	# Nạp status (chỉ chấp nhận các quest ID còn tồn tại trong danh mục)
	var in_status: Dictionary = data["quest_status"]
	var opened: Array[StringName] = [] # nhiệm vụ save cũ chưa nhận: tính việc đã làm sau khi nạp xong
	for k in in_status.keys():
		var s_name := StringName(k)
		if _quest_definitions.has(s_name):
			_quest_status[s_name] = int(in_status[k])
			if _quest_status[s_name] == QuestStatus.AVAILABLE:
				_quest_status[s_name] = QuestStatus.ACTIVE
				opened.append(s_name)

	# Nhiệm vụ mới chèn vào giữa chuỗi (đêm đầu, nơi trú ngụ): save cũ chưa có nó
	# nhưng nhiệm vụ đứng sau nó đã mở thì coi như đã xong.
	for q_id in _quest_definitions.keys():
		if in_status.has(str(q_id)):
			continue
		for other_id in _quest_definitions.keys():
			if _quest_definitions[other_id].get("requires", &"") == q_id and int(in_status.get(str(other_id), QuestStatus.LOCKED)) != QuestStatus.LOCKED:
				_quest_status[q_id] = QuestStatus.COMPLETED

	# (2026-12-19) Nhiệm vụ đứng sau nhiệm vụ đã xong mà save cũ chưa có hoặc còn khóa
	# (2026-12-25: nhiều nhiệm vụ đổi sang mở cùng lúc): mở luôn thay vì khóa mãi.
	for q_id in _quest_definitions.keys():
		if _quest_status.get(q_id) != QuestStatus.LOCKED or is_daily(q_id):
			continue
		var required: StringName = _quest_definitions[q_id].get("requires", &"")
		if required != &"" and _quest_status.get(required) == QuestStatus.COMPLETED:
			_quest_status[q_id] = QuestStatus.ACTIVE
			opened.append(q_id)

	# Nạp progress
	var in_prog: Dictionary = data["quest_progress"]
	for q_key in in_prog.keys():
		var q_name := StringName(q_key)
		if _quest_definitions.has(q_name):
			if not _quest_progress.has(q_name):
				_quest_progress[q_name] = {}
			for o_key in in_prog[q_key].keys():
				_quest_progress[q_name][StringName(o_key)] = int(in_prog[q_key][o_key])

	# Nạp completed quests
	_completed_quests.clear()
	for c in data["completed_quests"]:
		var c_name := StringName(c)
		if _quest_definitions.has(c_name):
			_completed_quests.append(c_name)

	# Nạp reward ledger
	_reward_ledger.clear()
	for r in data["reward_ledger"]:
		if r is Dictionary:
			_reward_ledger.append(r)

	# Save cũ không có ngày: coi như ngày hôm nay (không mở lại ngay lúc nạp).
	_daily_day = str(data.get("daily_day", get_today()))
	# Save trước khi có bốc việc: đã có Trại mà số việc mở không đúng thì bốc luôn.
	if get_open_dailies().size() != DAILY_COUNT:
		for q_id in _quest_definitions.keys():
			if is_daily(q_id) and _quest_status.get(_quest_definitions[q_id].get("requires", &"")) == QuestStatus.COMPLETED:
				_roll_daily(true)
				break
	_is_loading = false
	# Túi đồ và công trình nạp sau nhiệm vụ nên phải hoãn.
	if not opened.is_empty():
		_apply_opened.call_deferred(opened)
	return true

func _apply_opened(quest_ids: Array[StringName]) -> void:
	for quest_id in quest_ids:
		if _quest_status.get(quest_id) == QuestStatus.ACTIVE:
			_apply_existing_progress(quest_id)

func test_roundtrip() -> bool:
	var original := to_dict()
	var json_str := JSON.stringify(original)
	var parsed = JSON.parse_string(json_str)
	if not (parsed is Dictionary):
		return false

	var ok := load_from_dict(parsed)
	var after := to_dict()
	return ok and (original == after)
