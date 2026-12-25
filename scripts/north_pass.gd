extends Node

# (2026-12-25) Núi băng phía bắc: mây khóa tan khi hạ Nhím Đá Chúa (nhiệm vụ Kẻ Giữ Mỏ Vàng) và xong
# Bản Ghi Trong Tàn Tích. Vùng mở lưu trong WorldState như cổng Tàn Tích (region_gate.gd).

const REGION: StringName = &"north_mountains"
const NEEDED_FLAGS: Array[StringName] = [&"demo_completed", &"gold_lord_defeated"]
const FLAG_QUESTS: Dictionary = {&"gold_lord_defeated": &"side_gold_lord", &"demo_completed": &"sys_06_archive"} # nhận thưởng thì có cờ
# Lại gần mây chừng này thì ô [HỆ THỐNG] nhắc nhiệm vụ còn thiếu.
const HINT_DISTANCE: float = 72.0
const HINT_INTERVAL: float = 0.2

var is_open: bool = false
var _hint_timer: float = 0.0

func _ready() -> void:
	_freeze_wolves(true)

# Câu nhắc hiện trong ô [HỆ THỐNG] (tutorial_tips.gd) suốt lúc đứng gần mây.
func _update_hint(delta: float) -> void:
	_hint_timer -= delta
	if _hint_timer > 0.0:
		return
	_hint_timer = HINT_INTERVAL
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var tips := get_tree().get_first_node_in_group("tutorial_tips")
	if not tips:
		return
	var first_night := get_parent().get_node_or_null("FirstNight")
	var near: bool = player != null and not is_open and not (first_night and first_night.is_night_active()) and _is_near_clouds(player.global_position)
	var missing := get_missing() if near else ([] as Array[String])
	tips.set_notice("" if missing.is_empty() else "Mây đen giăng lối, hãy hoàn thành nhiệm vụ:\n" + " và ".join(missing))

# Chỉ tính mây phủ trên đất liền: mây ngoài biển thì mở vùng cũng không đi tới được.
func _is_near_clouds(at: Vector2) -> bool:
	var terrain := get_tree().current_scene.get_node_or_null("Environment/Terrain")
	if not terrain:
		return false
	for i in 8:
		var point := at + Vector2.from_angle(TAU * i / 8.0) * HINT_DISTANCE
		if terrain.is_locked_at(point) and not terrain.get_terrain_at(point) in terrain.SOLID_GROUNDS:
			return true
	return false

# Các nhiệm vụ còn thiếu; làm xong mà chưa nhận thưởng thì nhắc nhận.
func get_missing() -> Array[String]:
	var world := get_node("/root/WorldState")
	var quests := get_node("/root/QuestManager")
	var out: Array[String] = []
	for flag in NEEDED_FLAGS:
		if bool(world.get_flag(flag, false)):
			continue
		var quest_id: StringName = FLAG_QUESTS[flag]
		out.append(_title(quest_id) + (" (đã xong, mở Nhật ký nhận thưởng)" if int(quests.get_quest_status(quest_id)) == 3 else ""))
	return out

func _title(quest_id: StringName) -> String:
	return str(get_node("/root/QuestManager").get_quest_definition(quest_id)["title"]).trim_prefix("[Hệ Thống] ")

# Còn khóa thì sói tuyết đứng yên: lớp khóa có va chạm sẽ đẩy chúng lệch khỏi chỗ đặt.
func _freeze_wolves(frozen: bool) -> void:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.get("region_id") == REGION:
			enemy.process_mode = Node.PROCESS_MODE_DISABLED if frozen else Node.PROCESS_MODE_INHERIT

# Kiểm tra liên tục vì tải save có thể khóa lại vùng đã mở.
func _process(delta: float) -> void:
	_update_hint(delta)
	var world := get_node("/root/WorldState")
	if not world.is_region_unlocked(REGION) and NEEDED_FLAGS.all(func(flag: StringName) -> bool: return bool(world.get_flag(flag, false))):
		world.unlock_region(REGION)
	if bool(world.is_region_unlocked(REGION)) != is_open:
		is_open = not is_open
		_apply()

func _apply() -> void:
	var scene := get_tree().current_scene
	var terrain := scene.get_node_or_null("Environment/Terrain")
	if terrain:
		terrain.set_north_open(is_open)
	var minimap := scene.get_node_or_null("Minimap")
	if minimap:
		minimap.rebuild_map_texture()
	await get_tree().physics_frame
	await get_tree().physics_frame
	var navigation := scene.get_node_or_null("NPCManager")
	if navigation:
		navigation.refresh_navigation()
	_freeze_wolves(not is_open)
