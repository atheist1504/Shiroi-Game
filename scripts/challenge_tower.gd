extends Node2D

# (2026-12-26) Tháp Thử Thách 10 tầng (tên tạm, không gắn cốt truyện; luật ở docs/THAP_THU_THACH.md).
# - Cổng đặt trên bản đồ, mở sau khi hạ Thủ Lĩnh Slime. Bấm F mở bảng chọn tầng (tower_panel.gd).
# - Mỗi tầng một đợt quái trong sân kín ở ngoài rìa bản đồ, tối đa TIME_LIMIT giây.
# - 3 sao: qua tầng; qua trong FAST_SECONDS giây; không ai gục. Sao mới được STAR_REWARD Tinh Vẫn, một lần.
# - Qua tầng: quái chết xong hiện tower_result.gd, chọn Thoát (về cổng) hoặc Qua tầng sau. Thua, hết giờ, bỏ cuộc: về cổng.
#   Vào và ra đều hồi đầy máu, Năng lượng, thể lực, hết chờ chiêu. Quái tháp (biến trial) không rơi đồ,
#   không cho kinh nghiệm, không tính nhiệm vụ và thành tựu. Đang trong tầng thì không lưu game, không dịch chuyển.
# Save: một cờ WorldState STARS_FLAG, mỗi tầng một chữ số 0..7 (tổng các sao đã có: 1, 2, 4).

signal finished(floor_index: int, won: bool)

const STARS_FLAG: StringName = &"tower_stars"
const TIME_LIMIT: float = 180.0
const FAST_SECONDS: float = 90.0
const STAR_REWARD: int = 10
const CLEAR_DELAY: float = 1.0 # chờ quái cuối chết xong rồi mới hiện bảng chọn
const GATE_RADIUS: float = 34.0
const ARENA_CENTER := Vector2(9000, 1000)
const ARENA_SIZE := Vector2(560, 320)
const START_OFFSET := Vector2(-200, 0)
const BOSS_ID: StringName = &"slime_king_boss"
const SLIME_SCENE: PackedScene = preload("res://slime.tscn")
const BOSS_SCENE: PackedScene = preload("res://scenes/test_boss.tscn")
const PANEL := preload("res://scripts/tower_panel.gd")
const RESULT := preload("res://scripts/tower_result.gd")
const KING: StringName = &"king"
# Mỗi tầng: [loài, tên hiện, số con]. Loài theo slime.gd VARIANTS, rỗng là slime thường.
const FLOORS: Array = [
	[[&"", "Slime", 5]],
	[[&"", "Slime", 4], [&"spore_shroom", "Nấm phun", 3]],
	[[&"wolf", "Sói", 5]],
	[[&"moss", "Slime rêu", 4], [&"night_bat", "Dơi đêm", 4]],
	[[KING, "Thủ Lĩnh Slime", 1]],
	[[&"rock_hog", "Nhím đá", 4], [&"rock", "Slime đá", 2]],
	[[&"moss_elite", "Slime Rêu Tinh Anh", 1], [&"rock_elite", "Slime Đá Tinh Anh", 1]],
	[[&"wolf_snow", "Sói tuyết", 5]],
	[[&"rock_hog", "Nhím đá", 3], [&"wolf_snow", "Sói tuyết", 4]],
	[[&"wolf_snow_alpha", "Sói Tuyết Đầu Đàn", 1], [&"wolf_snow", "Sói tuyết", 2]],
]

var current_floor: int = -1 # -1: không ở trong tầng nào
var time_used: float = 0.0
var someone_fell: bool = false
var cleared: bool = false # đã hạ hết quái, đang chờ chọn Thoát hay Qua tầng sau
var last_result: String = "" # dòng hiện trong bảng sau khi rời tầng

var _enemies: Array[Node2D] = []
var _arena: Node2D = null
var _panel: CanvasLayer = null
var _result: CanvasLayer = null
var _clear_left: float = 0.0
var _prompt: Label = null
var _hud: CanvasLayer = null
var _hud_label: Label = null
var _t: float = 0.0

func _ready() -> void:
	add_to_group("challenge_tower")
	z_index = 1
	_prompt = Label.new()
	_prompt.position = Vector2(-90, -64)
	_prompt.size = Vector2(180, 12)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_font_size_override("font_size", 7)
	_prompt.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55))
	_prompt.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.05))
	_prompt.add_theme_constant_override("outline_size", 3)
	add_child(_prompt)
	_panel = PANEL.new()
	_panel.name = "TowerPanel"
	_panel.set("tower", self)
	add_child(_panel)
	_result = RESULT.new()
	_result.name = "TowerResult"
	_result.set("tower", self)
	add_child(_result)
	_build_hud()
	var save := get_node_or_null("/root/SaveManager")
	if save:
		save.load_started.connect(func(_slot: int) -> void: _clear_floor())

# --- Sao ---

func get_stars(floor_index: int) -> int:
	var text := str(get_node("/root/WorldState").get_flag(STARS_FLAG, ""))
	return clampi(int(text[floor_index]), 0, 7) if floor_index < text.length() else 0

func star_count(floor_index: int) -> int:
	var mask := get_stars(floor_index)
	return (mask & 1) + (mask >> 1 & 1) + (mask >> 2 & 1)

func total_stars() -> int:
	var total := 0
	for i in FLOORS.size():
		total += star_count(i)
	return total

func _add_stars(floor_index: int, mask: int) -> int:
	var fresh := mask & ~get_stars(floor_index)
	if fresh == 0:
		return 0
	var text := ""
	for i in FLOORS.size():
		text += str(get_stars(i) | (mask if i == floor_index else 0))
	get_node("/root/WorldState").set_flag(STARS_FLAG, text)
	return (fresh & 1) + (fresh >> 1 & 1) + (fresh >> 2 & 1)

# --- Vào, ra ---

func is_running() -> bool:
	return current_floor >= 0

func is_unlocked() -> bool:
	return bool(get_node("/root/WorldState").is_unique_boss_defeated(BOSS_ID))

func is_floor_open(floor_index: int) -> bool:
	return is_unlocked() and (floor_index == 0 or get_stars(floor_index - 1) & 1 == 1)

func _player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D

func start_floor(floor_index: int) -> bool:
	var player := _player()
	if is_running() or floor_index < 0 or floor_index >= FLOORS.size() or not is_floor_open(floor_index) or not player:
		return false
	current_floor = floor_index
	time_used = 0.0
	someone_fell = false
	last_result = ""
	get_node("/root/PartyManager").refresh_party()
	if not player.player_died.is_connected(_on_player_died):
		player.player_died.connect(_on_player_died)
	_arena = Arena.new()
	get_parent().add_child(_arena)
	_arena.global_position = ARENA_CENTER
	player.call("respawn_at", ARENA_CENTER + START_OFFSET)
	var spots := _spawn_spots()
	for group in FLOORS[floor_index]:
		for i in int(group[2]):
			_enemies.append(_spawn(group[0], spots.pop_front()))
	_hud.visible = true
	_update_hud()
	return true

# Chỗ đứng của quái: các hàng ở nửa phải sân, con đầu ở giữa.
func _spawn_spots() -> Array:
	var spots: Array = []
	for x in [90.0, 170.0, 235.0]:
		for y in [0.0, -80.0, 80.0]:
			spots.append(ARENA_CENTER + Vector2(x, y))
	return spots

func _spawn(kind: StringName, at: Vector2) -> Node2D:
	var enemy: Node2D = (BOSS_SCENE if kind == KING else SLIME_SCENE).instantiate()
	enemy.set("trial", true)
	enemy.set("region_id", &"challenge_tower")
	enemy.set("aggro_range", 2000.0)
	if kind == KING:
		enemy.set("unique_boss_id", &"")
	else:
		enemy.set("variant", kind)
	enemy.position = at
	get_parent().add_child(enemy)
	return enemy

# Không ghi kiểu cho `enemy`: quái chết đã bị xóa mà ép kiểu thì filter lỗi, trả về 0 con (qua tầng oan).
func enemies_left() -> int:
	return _enemies.filter(func(enemy) -> bool: return is_instance_valid(enemy) and not enemy.get("is_dead")).size()

func _process(delta: float) -> void:
	_t = fmod(_t + delta, TAU)
	if not is_running():
		queue_redraw()
		var player := _player()
		_prompt.visible = player != null and not get_tree().paused and player.global_position.distance_to(global_position) <= GATE_RADIUS
		_prompt.text = "[F] Tháp Thử Thách" if is_unlocked() else "Hạ Thủ Lĩnh Slime để mở"
		return
	_prompt.visible = false
	if cleared:
		_clear_left -= delta
		if _clear_left <= 0.0 and not _result.visible:
			_result.open(current_floor, current_floor + 1 < FLOORS.size())
		return
	time_used += delta
	var party := get_node("/root/PartyManager")
	for id in party.get_party():
		someone_fell = someone_fell or party.is_fallen(id)
	_update_hud()
	if enemies_left() == 0:
		finish(true)
	elif time_used >= TIME_LIMIT:
		finish(false, "Hết giờ.")

func _on_player_died() -> void:
	if is_running():
		finish.call_deferred(false, "Cả đội đã gục.")

func finish(won: bool, reason: String = "") -> void:
	if not is_running() or cleared:
		return
	var floor_index := current_floor
	var title := "Tầng %d" % (floor_index + 1)
	if won:
		var mask := 1 | (2 if time_used <= FAST_SECONDS else 0) | (0 if someone_fell else 4)
		var fresh := _add_stars(floor_index, mask)
		last_result = "%s: qua trong %s." % [title, clock(time_used)]
		if fresh > 0:
			get_node("/root/WalletManager").add_tinh_van(fresh * STAR_REWARD)
			last_result += " Thêm %d sao, +%d Tinh Vẫn." % [fresh, fresh * STAR_REWARD]
		var audio := get_node_or_null("/root/AudioManager")
		if audio:
			audio.play_sfx(&"quest_done")
		cleared = true
		_clear_left = CLEAR_DELAY
		_hud.visible = false
		return
	last_result = "%s: %s" % [title, reason]
	_return_to_gate()
	finished.emit(floor_index, false)
	_panel.open(floor_index)

# Hai nút của bảng sau khi qua tầng.
func leave() -> void:
	var floor_index := current_floor
	_return_to_gate()
	finished.emit(floor_index, true)

func next_floor() -> void:
	var floor_index := current_floor
	_clear_floor()
	finished.emit(floor_index, true)
	start_floor(floor_index + 1)

func _return_to_gate() -> void:
	_clear_floor()
	get_node("/root/PartyManager").refresh_party()
	var player := _player()
	if player:
		player.call("respawn_at", global_position + Vector2(0, 22))

# Dọn sân; tải save giữa chừng cũng gọi vào đây.
func _clear_floor() -> void:
	current_floor = -1
	cleared = false
	_result.close()
	for enemy in _enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	_enemies.clear()
	if is_instance_valid(_arena):
		_arena.queue_free()
	_arena = null
	_hud.visible = false

static func clock(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]

func _unhandled_input(event: InputEvent) -> void:
	if not (event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_F)):
		return
	var player := _player()
	if get_tree().paused or is_running() or not player or bool(player.get("is_dead")) or player.global_position.distance_to(global_position) > GATE_RADIUS:
		return
	get_viewport().set_input_as_handled()
	if is_unlocked():
		last_result = ""
		_panel.open(_first_unfinished())

func _first_unfinished() -> int:
	for i in FLOORS.size():
		if get_stars(i) & 1 == 0:
			return i
	return 0

# --- Dòng trên màn hình khi đang trong tầng ---

func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.name = "TowerHud"
	_hud.layer = 15
	_hud.visible = false
	add_child(_hud)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	row.position.y = 36
	row.add_theme_constant_override("separation", 8)
	_hud.add_child(row)
	_hud_label = Label.new()
	_hud_label.add_theme_font_size_override("font_size", 10)
	_hud_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.7))
	_hud_label.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.05))
	_hud_label.add_theme_constant_override("outline_size", 4)
	row.add_child(_hud_label)
	var quit_button := Button.new()
	quit_button.name = "QuitButton"
	quit_button.text = "Bỏ cuộc"
	quit_button.focus_mode = Control.FOCUS_NONE
	quit_button.add_theme_font_size_override("font_size", 8)
	quit_button.pressed.connect(func() -> void: finish(false, "Đã bỏ cuộc."))
	row.add_child(quit_button)

func _update_hud() -> void:
	_hud_label.text = "Tầng %d  ·  %s  ·  Còn %d quái" % [current_floor + 1, clock(ceilf(maxf(0.0, TIME_LIMIT - time_used))), enemies_left()]

# Cổng đá: hai trụ, vòm, màn sáng xoáy khi đã mở.
func _draw() -> void:
	var stone := Color(0.46, 0.47, 0.52)
	var light := Color(0.62, 0.63, 0.68)
	var dark := Color(0.2, 0.2, 0.25)
	draw_circle(Vector2(0, 2), 22.0, Color(0, 0, 0, 0.18))
	draw_rect(Rect2(-22, -4, 44, 8), dark)
	draw_rect(Rect2(-21, -4, 42, 6), stone)
	draw_rect(Rect2(-21, -4, 42, 2), light)
	if is_unlocked():
		draw_rect(Rect2(-11, -38, 22, 34), Color(0.16, 0.12, 0.32))
		for i in 4:
			var y := -21.0 + sin(_t * 2.0 + i * 1.6) * 13.0
			draw_line(Vector2(-10, y), Vector2(10, y + cos(_t + i) * 5.0), Color(0.6, 0.55, 1.0, 0.55), 1.5)
		draw_circle(Vector2(0, -21), 5.0 + sin(_t * 3.0), Color(0.75, 0.72, 1.0, 0.35))
	else:
		draw_rect(Rect2(-11, -38, 22, 34), Color(0.12, 0.12, 0.15))
	for x in [-18.0, 11.0]:
		draw_rect(Rect2(x - 1, -41, 9, 38), dark)
		draw_rect(Rect2(x, -40, 7, 36), stone)
		draw_rect(Rect2(x, -40, 2, 36), light)
		for y in [-31.0, -22.0, -13.0]:
			draw_rect(Rect2(x, y, 7, 1), dark)
	draw_rect(Rect2(-21, -50, 42, 11), dark)
	draw_rect(Rect2(-20, -49, 40, 9), stone)
	draw_rect(Rect2(-20, -49, 40, 2), light)
	draw_circle(Vector2(0, -44), 3.0, Color(1.0, 0.85, 0.4) if is_unlocked() else dark)

# Sân kín: nền đá lát, tường quanh, ngoài tường tối đen.
class Arena extends Node2D:
	const WALL: float = 20.0

	func _ready() -> void:
		z_index = -5
		var half := ARENA_SIZE / 2.0
		var body := StaticBody2D.new()
		body.collision_layer = 1
		add_child(body)
		for side in [Rect2(-half.x - 60, -half.y - 60, ARENA_SIZE.x + 120, 60), Rect2(-half.x - 60, half.y, ARENA_SIZE.x + 120, 60),
				Rect2(-half.x - 60, -half.y, 60, ARENA_SIZE.y), Rect2(half.x, -half.y, 60, ARENA_SIZE.y)]:
			var shape := CollisionShape2D.new()
			shape.shape = RectangleShape2D.new()
			shape.shape.size = side.size
			shape.position = side.get_center()
			body.add_child(shape)

	func _draw() -> void:
		var half := ARENA_SIZE / 2.0
		draw_rect(Rect2(-half * 4.0, ARENA_SIZE * 4.0), Color(0.05, 0.05, 0.08))
		draw_rect(Rect2(-half - Vector2.ONE * WALL, ARENA_SIZE + Vector2.ONE * WALL * 2.0), Color(0.2, 0.2, 0.26))
		draw_rect(Rect2(-half - Vector2.ONE * (WALL - 2.0), ARENA_SIZE + Vector2.ONE * (WALL - 2.0) * 2.0), Color(0.36, 0.37, 0.44))
		draw_rect(Rect2(-half - Vector2.ONE * 3.0, ARENA_SIZE + Vector2.ONE * 6.0), Color(0.16, 0.16, 0.21))
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for x in int(ARENA_SIZE.x / 32.0) + 1:
			for y in int(ARENA_SIZE.y / 32.0):
				var tile := Rect2(-half + Vector2(x, y) * 32.0, Vector2(31, 31)).intersection(Rect2(-half, ARENA_SIZE))
				draw_rect(tile, Color(0.42, 0.43, 0.48).darkened(rng.randf_range(0.0, 0.14)))
				draw_rect(Rect2(tile.position, Vector2(tile.size.x, 1)), Color(0.52, 0.53, 0.58))
		draw_arc(Vector2.ZERO, 70.0, 0, TAU, 64, Color(0.6, 0.55, 0.9, 0.35), 2.0)
		draw_arc(Vector2.ZERO, 58.0, 0, TAU, 64, Color(0.6, 0.55, 0.9, 0.2), 1.0)
