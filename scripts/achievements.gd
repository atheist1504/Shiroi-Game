extends Node

# (2026-12-25) Thành tựu (docs/NHIEM_VU.md "Mục Thành tựu"): đếm việc đã làm, báo khi đạt mốc, trả thưởng
# một lần mỗi mốc. Xem và nhận trong bảng nhiệm vụ (J).
# - Số đếm và mốc đã nhận nằm trong một cờ WorldState nên không đổi cấu trúc save.
# - Số tính được từ trạng thái game (khu đã tới, công trình, cấp...) thì tính lại, nên save cũ vẫn có;
#   chỉ giữ số lớn nhất, phá công trình không mất mốc đã đạt.

signal changed

const DATA_PATH := "res://data/achievements/achievements.json"
const FLAG: StringName = &"achievements"
const CHECK_SECONDS := 1.0
const MAX_SEPARATE_NOTICES := 3 # đạt nhiều hơn cùng lúc (tải save cũ) thì gộp một dòng
const REGIONS: Array[StringName] = [&"hope_valley_area", &"zone_forest", &"zone_stone_mine", &"zone_iron_mine", &"zone_gold_mine", &"zone_ruins"]
const TIER_NAMES: Array[String] = ["Đồng", "Bạc", "Vàng"]

var _groups: Array = []
var _list: Array = []
var _check_left := CHECK_SECONDS

func _ready() -> void:
	add_to_group("achievements")
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if data is Dictionary:
		_groups = data.get("groups", [])
		_list = data.get("achievements", [])
	else:
		push_error("Achievements: không đọc được " + DATA_PATH)
	var bus := get_node("/root/EventBus")
	bus.enemy_defeated.connect(func(enemy_id: StringName, _region: StringName) -> void:
		_add({"kill_total": 1, "kill_" + str(enemy_id): 1}))
	bus.player_activity.connect(_on_player_activity)
	get_node("/root/PartyManager").combo_triggered.connect(func(_name: Variant, _hits: Variant) -> void: _add({"combo": 1}))

func _process(delta: float) -> void:
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_SECONDS
		refresh()

func _on_player_activity(kind: StringName, amount: int) -> void:
	match kind:
		&"mine_herb", &"gather_herb":
			_add({"herb": amount})
		&"farm":
			_add({"herb": amount, "farm": 1})
		&"gather_glow_mushroom":
			_add({"glow_mushroom": amount})
		&"mine_stone":
			_add({"stone": amount})
		&"mine_iron_ore", &"mine_gold_ore":
			_add({"ore": amount, str(kind).trim_prefix("mine_"): amount})
		&"shop_sell":
			_add({"sold": 1})
		&"shop_buy":
			_add({"bought": 1})
		_:
			var info: Dictionary = load("res://scripts/inventory_manager.gd").get_weapon_info(StringName(str(kind).trim_prefix("craft_")))
			if str(kind).begins_with("craft_") and not info.is_empty():
				_add({"weapon": 1, "weapon_tier_%d" % int(info["tier"]): 1})

# --- Trạng thái lưu: {"count": {số đo: số}, "reached": {mã: số mốc}, "claimed": {mã: số mốc}} ---

func _load_state() -> Dictionary:
	var saved: Variant = get_node("/root/WorldState").get_flag(FLAG, {})
	var state := {}
	for key in ["count", "reached", "claimed"]:
		var part: Variant = saved.get(key) if saved is Dictionary else null
		state[key] = part.duplicate() if part is Dictionary else {}
	return state

func _add(amounts: Dictionary) -> void:
	var state := _load_state()
	for metric in amounts:
		state["count"][metric] = int(state["count"].get(metric, 0)) + int(amounts[metric])
	_store(state)

# Tính lại các số lấy từ trạng thái game.
func refresh() -> void:
	var state := _load_state()
	var before := state.duplicate(true)
	var current := _measure(state["count"])
	for metric in current:
		if int(current[metric]) > int(state["count"].get(metric, 0)):
			state["count"][metric] = int(current[metric])
	if state != before or _has_new_tier(state):
		_store(state)

func _measure(counts: Dictionary) -> Dictionary:
	var world := get_node("/root/WorldState")
	var gacha := get_node("/root/GachaManager")
	var party := get_node("/root/PartyManager")
	var quests := get_node("/root/QuestManager")
	var out := {"regions": 0, "houses": 0, "house_level": 0, "building_level": 0, "hired": 0, "owned": 0}
	for region in REGIONS:
		if world.is_region_discovered(region):
			out["regions"] += 1
	out["archive"] = int(world.is_region_discovered(&"ancient_archive"))
	out["chests"] = _flag_size(world, &"chests_opened")
	out["puzzles"] = _flag_size(world, &"puzzles_solved")
	out["raids"] = _raids_repelled(world)
	out["ghost_choice"] = int(str(world.get_flag(&"moon_ghost_choice", "")) != "")
	out["kill_slime_boss"] = int(world.is_unique_boss_defeated(&"slime_king_boss"))
	out["kill_altar_guardian"] = int(int(quests.get_quest_status(&"moon_04_altar")) >= 3) # đã hạ xong, chờ trả hoặc đã trả
	out["trade"] = mini(int(counts.get("sold", 0)), 1) + mini(int(counts.get("bought", 0)), 1)
	var types := {}
	var stations := {}
	for node in get_tree().get_nodes_in_group("placed_buildings"):
		var building := node as BaseBuilding
		if not building or building.is_preview or building.is_queued_for_deletion():
			continue
		types[building.building_type_id] = true
		out["hired"] = maxi(out["hired"], building.hired)
		if building.is_station():
			stations[building.building_type_id] = true
		if building.building_type_id == &"house":
			out["houses"] += 1
			out["house_level"] = maxi(out["house_level"], building.level)
		else:
			out["building_level"] = maxi(out["building_level"], building.level)
	out["building_types"] = types.size()
	out["station_types"] = stations.size()
	out["level"] = int(party.get_level(party.PROTAGONIST_ID))
	for character in gacha.get_all_characters():
		if gacha.is_owned(character["id"]):
			out["owned"] += 1
			out["level"] = maxi(out["level"], int(party.get_level(character["id"])))
	return out

func _flag_size(world: Node, flag: StringName) -> int:
	var value: Variant = world.get_flag(flag, [])
	return value.size() if value is Array or value is Dictionary else 0

# base_raid_wave tăng ngay khi đợt bắt đầu, nên đợt đang đánh chưa tính.
func _raids_repelled(world: Node) -> int:
	var wave := int(world.get_flag(&"base_raid_wave", 0))
	return wave - 1 if bool(world.get_flag(&"base_raid_active", false)) else wave

func _tiers_met(entry: Dictionary, state: Dictionary) -> int:
	var met := 0
	for need in entry["tiers"]:
		if int(state["count"].get(entry["metric"], 0)) >= int(need):
			met += 1
	return met

func _has_new_tier(state: Dictionary) -> bool:
	return _list.any(func(entry: Dictionary) -> bool: return _tiers_met(entry, state) > int(state["reached"].get(entry["id"], 0)))

func _store(state: Dictionary) -> void:
	var notices: Array[String] = []
	for entry in _list:
		var met := _tiers_met(entry, state)
		for tier in range(int(state["reached"].get(entry["id"], 0)), met):
			notices.append("Thành tựu: %s%s" % [entry["name"], ", mốc %s" % TIER_NAMES[tier_rank(entry, tier)] if entry["tiers"].size() > 1 else ""])
		if met > int(state["reached"].get(entry["id"], 0)):
			state["reached"][entry["id"]] = met
	get_node("/root/WorldState").set_flag(FLAG, state)
	if notices.size() > MAX_SEPARATE_NOTICES:
		notices = ["Đạt %d mốc thành tựu" % notices.size()]
	for notice in notices:
		get_node("/root/NotificationManager").show_success(notice)
	changed.emit()

# --- Cho bảng nhiệm vụ ---

func get_sections() -> Array:
	return _groups

# Hạng của mốc theo phần thưởng: 0 Đồng, 1 Bạc, 2 Vàng.
static func tier_rank(entry: Dictionary, tier: int) -> int:
	var tinh_van := int(entry["rewards"][tier]["tinh_van"])
	return 2 if tinh_van >= 10 else (1 if tinh_van >= 7 else 0)

static func reward_text(reward: Dictionary) -> String:
	return "%d Tinh Vẫn" % int(reward["tinh_van"])

# Danh sách kèm tiến độ: thêm count, reached, claimed, pending (thưởng chờ nhận) vào mỗi mục.
func get_entries() -> Array:
	var state := _load_state()
	var out: Array = []
	for entry in _list:
		var item: Dictionary = entry.duplicate()
		item["count"] = int(state["count"].get(entry["metric"], 0))
		item["reached"] = int(state["reached"].get(entry["id"], 0))
		item["claimed"] = int(state["claimed"].get(entry["id"], 0))
		var pending := {}
		for tier in range(item["claimed"], item["reached"]):
			for kind in entry["rewards"][tier]:
				pending[kind] = int(pending.get(kind, 0)) + int(entry["rewards"][tier][kind])
		item["pending"] = pending
		out.append(item)
	return out

# {"reached", "total": số mốc; "claimable": số thành tựu có thưởng chờ nhận}
func get_summary() -> Dictionary:
	var summary := {"reached": 0, "total": 0, "claimable": 0}
	for entry in get_entries():
		summary["reached"] += entry["reached"]
		summary["total"] += entry["tiers"].size()
		if not entry["pending"].is_empty():
			summary["claimable"] += 1
	return summary

# Nhận mọi mốc đang chờ của một thành tựu; để trống mã thì nhận tất cả. Trả phần thưởng đã nhận.
func claim(achievement_id: String = "") -> Dictionary:
	var state := _load_state()
	var total := {}
	for entry in get_entries():
		if (achievement_id != "" and entry["id"] != achievement_id) or entry["pending"].is_empty():
			continue
		state["claimed"][entry["id"]] = entry["reached"]
		for kind in entry["pending"]:
			total[kind] = int(total.get(kind, 0)) + int(entry["pending"][kind])
	if total.is_empty():
		return total
	get_node("/root/WorldState").set_flag(FLAG, state)
	get_node("/root/WalletManager").add_tinh_van(int(total["tinh_van"]))
	get_node("/root/NotificationManager").show_success("Thưởng thành tựu: +" + reward_text(total))
	changed.emit()
	return total
