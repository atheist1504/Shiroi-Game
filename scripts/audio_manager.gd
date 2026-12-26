extends Node

# AudioManager (2026-12-20): tiếng hiệu ứng và nhạc nền. Âm thanh tổng hợp bằng code (tools/make_sfx.gd).
# - Tiếng theo sự kiện của EventBus (nhặt đồ, hạ quái, xây, nhiệm vụ, gacha) và lời gọi play_sfx() từ code.
# - Mọi nút bấm (Button) trong game kêu "tách" khi bấm.
# - Nhạc nền: trong vòng Trại phát music_camp, ra ngoài phát music_explore; đổi bài thì mờ dần.
# Âm lượng chung do bus Master, nhạc và hiệu ứng do bus Music, SFX (bảng Cài đặt, pause_menu.gd) quyết định.

const SFX_IDS: Array[StringName] = [&"swing", &"hit", &"hurt", &"enemy_die", &"pickup", &"ui_click", &"level_up", &"quest_done", &"build", &"gacha", &"raid_warning",
	# (2026-12-26) đánh thường và trúng đòn theo vũ khí, né, chiêu E/Q, chiêu R (dồn rồi nổ theo nguyên tố), boss gầm
	&"swing_hammer", &"swing_spear", &"shoot_bow", &"shoot_magic", &"hit_blunt", &"hit_pierce", &"hit_magic", &"dodge",
	&"skill_blade", &"skill_dash", &"skill_slam", &"skill_shield", &"skill_heal", &"skill_light", &"r_charge", &"r_wind", &"r_fire", &"r_water", &"r_earth", &"r_ice", &"r_light", &"boss_roar",
	&"windup", &"roll", &"spit", &"slam"] # (2026-12-21) tiếng đòn quái: gồng, lăn, phun, dậm
const MUSIC_IDS: Array[StringName] = [&"music_camp", &"music_explore"]
# (2026-12-20) Tiếng mưa lặp khi bão (weather.gd is_storm), mờ dần vào/ra; xem docs/AM_THANH.md.
const RAIN_ID: StringName = &"rain"
const RAIN_DB: float = -12.0
const RAIN_FADE: float = 2.0
# Trúng đòn kêu khác nhau theo vũ khí người đang ra sân: chém (hit), nện, đâm, phép.
const HIT_BY_WEAPON := {&"hammer": &"hit_blunt", &"spear": &"hit_pierce", &"bow": &"hit_pierce", &"magic": &"hit_magic"}
# Các tiếng lặp nhiều thì cao thấp lệch nhẹ mỗi lần cho đỡ đều đều.
const VARIED: Array[StringName] = [&"swing", &"swing_hammer", &"swing_spear", &"shoot_bow", &"shoot_magic", &"hit", &"hit_blunt", &"hit_pierce", &"hit_magic", &"dodge"]
const PITCH_SPREAD: float = 0.08
const SFX_BUS: StringName = &"SFX"
const MUSIC_BUS: StringName = &"Music"
const AUDIO_DIR := "res://assets/audio/"
const SFX_VOICES: int = 8
const SFX_DB: float = -6.0
const MUSIC_DB: float = -14.0
const MUSIC_FADE: float = 1.5 # giây mờ dần khi đổi bài
const MUSIC_CHECK: float = 1.0 # giây giữa hai lần xem người chơi đang ở đâu
# Cùng một tiếng phát quá dày (vd. nhiều quái trúng đòn một lúc) thì bỏ bớt.
const SFX_MIN_GAP: float = 0.04

var _streams: Dictionary = {} # id -> AudioStream
var _voices: Array[AudioStreamPlayer] = []
var _next_voice: int = 0
var _last_played: Dictionary = {} # id -> giây (Time) lần phát gần nhất
var _music_player: AudioStreamPlayer = null
var current_music: StringName = &""
var _music_check_left: float = 0.0
var _rain_player: AudioStreamPlayer = null
var rain_on: bool = false
var played_log: Array[StringName] = [] # để kiểm thử: các tiếng đã phát gần đây
const LOG_SIZE: int = 32

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Hai bus con của Master để chỉnh riêng âm lượng nhạc và hiệu ứng (bảng Cài đặt).
	for bus_name in [SFX_BUS, MUSIC_BUS]:
		if AudioServer.get_bus_index(bus_name) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, &"Master")
	for id in SFX_IDS + MUSIC_IDS + [RAIN_ID]:
		var path := AUDIO_DIR + str(id) + ".wav"
		if ResourceLoader.exists(path):
			_streams[id] = load(path)
	var rain_stream := _streams.get(RAIN_ID) as AudioStreamWAV
	if rain_stream:
		rain_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		rain_stream.loop_begin = 0
		rain_stream.loop_end = rain_stream.data.size() / 2 # 16 bit mono
	_rain_player = AudioStreamPlayer.new()
	_rain_player.volume_db = -60.0
	_rain_player.stream = rain_stream
	_rain_player.bus = SFX_BUS
	add_child(_rain_player)
	for i in SFX_VOICES:
		var voice := AudioStreamPlayer.new()
		voice.volume_db = SFX_DB
		voice.bus = SFX_BUS
		add_child(voice)
		_voices.append(voice)
	_music_player = AudioStreamPlayer.new()
	_music_player.volume_db = MUSIC_DB
	_music_player.bus = MUSIC_BUS
	_music_player.finished.connect(_on_music_finished)
	add_child(_music_player)
	var bus := get_node_or_null("/root/EventBus")
	if bus:
		bus.item_collected.connect(func(_id: StringName, _n: int) -> void: play_sfx(&"pickup"))
		bus.enemy_defeated.connect(func(_id: StringName, _r: StringName) -> void: play_sfx(&"enemy_die"))
		bus.building_placed.connect(func(_i: StringName, _t: StringName, _b: StringName) -> void: play_sfx(&"build"))
		bus.quest_completed.connect(func(_q: StringName) -> void: play_sfx(&"quest_done"))
		bus.gacha_pulled.connect(func(_n: int) -> void: play_sfx(&"gacha"))
	var party := get_node_or_null("/root/PartyManager")
	if party and party.has_signal("level_up"):
		party.level_up.connect(func(_c: StringName, _l: int) -> void: play_sfx(&"level_up"))
	get_tree().node_added.connect(_on_node_added)

func has_sfx(id: StringName) -> bool:
	return _streams.has(id)

func play_sfx(id: StringName) -> void:
	if id == &"hit":
		var player := get_tree().get_first_node_in_group("player")
		if player:
			id = HIT_BY_WEAPON.get(player.get("weapon_type"), id)
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last_played.get(id, -1.0)) < SFX_MIN_GAP:
		return
	_last_played[id] = now
	played_log.append(id)
	if played_log.size() > LOG_SIZE:
		played_log.pop_front()
	if not _streams.has(id):
		return
	var voice := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % _voices.size()
	voice.stream = _streams[id]
	voice.pitch_scale = randf_range(1.0 - PITCH_SPREAD, 1.0 + PITCH_SPREAD) if id in VARIED else 1.0
	voice.play()

func _on_node_added(node: Node) -> void:
	var button := node as BaseButton
	if button and not button.pressed.is_connected(_on_button_pressed):
		button.pressed.connect(_on_button_pressed)

func _on_button_pressed() -> void:
	play_sfx(&"ui_click")

func _process(delta: float) -> void:
	_music_check_left -= delta
	if _music_check_left > 0.0:
		return
	_music_check_left = MUSIC_CHECK
	set_music(pick_music())
	set_rain(_is_storm())

func _is_storm() -> bool:
	var weather := get_tree().get_first_node_in_group("weather")
	return weather != null and bool(weather.call("is_storm"))

# Bật/tắt tiếng mưa, mờ dần trong RAIN_FADE giây.
func set_rain(on: bool) -> void:
	if on == rain_on or not _rain_player or not _rain_player.stream:
		return
	rain_on = on
	var tween := create_tween()
	if on:
		_rain_player.volume_db = -60.0
		_rain_player.play()
		tween.tween_property(_rain_player, "volume_db", RAIN_DB, RAIN_FADE)
	else:
		tween.tween_property(_rain_player, "volume_db", -60.0, RAIN_FADE)
		tween.tween_callback(_rain_player.stop)

# Bài hợp chỗ người chơi đang đứng: trong vòng Trại thì nhạc Trại, còn lại nhạc khám phá.
func pick_music() -> StringName:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if not player:
		return &""
	var base := get_node_or_null("/root/BaseManager")
	if base and base.has_method("is_in_camp") and bool(base.call("is_in_camp", player.global_position)):
		return &"music_camp"
	return &"music_explore"

func set_music(id: StringName) -> void:
	if id == current_music:
		return
	current_music = id
	var tween := create_tween()
	if _music_player.playing:
		tween.tween_property(_music_player, "volume_db", -60.0, MUSIC_FADE * 0.5)
	tween.tween_callback(_start_music)
	tween.tween_property(_music_player, "volume_db", MUSIC_DB, MUSIC_FADE * 0.5)

func _start_music() -> void:
	_music_player.stop()
	_music_player.stream = _streams.get(current_music)
	if _music_player.stream:
		_music_player.play()

func _on_music_finished() -> void:
	if _music_player.stream:
		_music_player.play() # lặp lại bài
