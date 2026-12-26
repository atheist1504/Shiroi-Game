extends Control

# (2026-12-27) Cảnh quay trúng nhân vật đặc biệt: chiếu lần lượt các ảnh ô pixel
# (assets/characters/<mã>/<mã>_scene_1.png, _2, ..., sinh bằng tools/make_pull_scene.py), ảnh cuối giữ lại và hiện sao, tên, nghề, hệ.
# Từng ảnh tự chuyển động (pull_shot.gdshader): tóc, váy bay, máy quay lia nhẹ, đèn lập lòe, nước chảy, mắt chớp.
# Bấm thì sang ảnh kế tiếp, ở ảnh cuối thì đóng. Dùng thay CharacterReveal (gacha_ui.gd) khi nhân vật có ảnh cảnh.

signal closed

const SHOT := 2.0 # giây mỗi ảnh
const MOVING := false # chuyển động trong ảnh: tạm tắt, chờ chủ dự án chốt ảnh; chưa chạy thử
const FADE := 0.35
const SHADER := preload("res://scripts/pull_shot.gdshader")
const CELL := 2.0 # một ô pixel trên khung 640x360
# Riêng từng ảnh, tính theo ô 320x180: khung thác nước, tâm hạt sáng bay ra, gió mạnh nhẹ.
const MOTION := {
	&"gacha_special_01": [
		{"water": Vector4(213, 97, 13, 32)},
		{"sparks": Vector2(228, 94), "reach": 40.0},
		{"sparks": Vector2(220, 40), "reach": 130.0, "wind": 1.5},
		{"water": Vector4(256, 85, 16, 34)},
	],
}

var color: Color = Color(1.0, 0.85, 0.4)
var _t: float = 0.0
var _shot: int = 0
var _age: float = 0.0 # ảnh hiện tại đã hiện bao lâu
var _shots: Array[TextureRect] = []
var _motion: Array = []
var _front: Control # tuyết, hạt sáng, lóe sáng: vẽ đè lên ảnh
var _info: VBoxContainer
var _stars: Label
var _sfx: StringName = &""
var _played: int = -1

func setup(character: Dictionary, entry: Dictionary, element: Dictionary) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_STOP
	color = element.get("color", color)
	_sfx = StringName("r_%s" % character.get("element", ""))
	_motion = MOTION.get(character["id"], [])
	for path in character["scenes"]:
		_shots.append(_add_shot(path))
	_front = Control.new()
	_front.set_anchors_preset(Control.PRESET_FULL_RECT)
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.draw.connect(_draw_front)
	add_child(_front)
	_info = VBoxContainer.new()
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info.add_theme_constant_override("separation", 0)
	_info.modulate.a = 0.0
	_info.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_info)
	_stars = _add_label("", 14, Color(1.0, 0.86, 0.35))
	_add_label(str(character.get("name", "")), 22, Color.WHITE).name = "CharacterName"
	_add_label("%s · Hệ %s" % [character.get("job_name", ""), element.get("name", "?")], 10, color.lightened(0.3))
	var is_new: bool = entry.get("is_new", false)
	var spare := int(entry.get("tinh_van", 0))
	_add_label("MỚI!" if is_new else ("Đủ cung mệnh: +%d Tinh Vẫn" % spare if spare > 0 else "Trùng: +1 Tinh Hồn"), 10, Color(1.0, 0.95, 0.7))
	_add_label("Bấm để tiếp tục", 7, Color(0.8, 0.82, 0.9))

# Hiện trọn ảnh, giữ tỉ lệ; màn hình khác tỉ lệ thì phần thừa để đen (chủ dự án chọn).
func _add_shot(path: String) -> TextureRect:
	var shot := TextureRect.new()
	shot.texture = load(path) as Texture2D
	shot.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shot.set_anchors_preset(Control.PRESET_FULL_RECT)
	shot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shot.visible = false
	var material := ShaderMaterial.new()
	material.shader = SHADER
	var motion := _get_motion(_shots.size())
	material.set_shader_parameter("move_map", load(path.replace(".png", "_move.png")))
	var shut := path.replace(".png", "_shut.png")
	if ResourceLoader.exists(shut):
		material.set_shader_parameter("shut_map", load(shut))
	else:
		material.set_shader_parameter("shut_map", ImageTexture.create_from_image(Image.create(1, 1, false, Image.FORMAT_RGBA8)))
	material.set_shader_parameter("water", motion.get("water", Vector4.ZERO))
	material.set_shader_parameter("wind", motion.get("wind", 1.0))
	material.set_shader_parameter("light", color.lightened(0.45))
	if MOVING:
		shot.material = material
	add_child(shot)
	return shot

func _get_motion(index: int) -> Dictionary:
	return _motion[index] if index < _motion.size() else {}

func _update_shots() -> void:
	for i in _shots.size():
		_shots[i].visible = i == _shot or (i == _shot - 1 and _age < FADE)
		if not _shots[i].visible:
			continue
		if not MOVING:
			_shots[i].modulate.a = smoothstep(0.0, FADE, _age) if i == _shot else 1.0
			continue
		var age := _age if i == _shot else SHOT + _age
		var material := _shots[i].material as ShaderMaterial
		material.set_shader_parameter("time", _t)
		material.set_shader_parameter("fade", smoothstep(0.0, FADE, _age) if i == _shot else 1.0)
		# Lia chậm từ trái sang phải; ảnh cuối đung đưa qua lại.
		material.set_shader_parameter("push", 5.0 * sin(age * 0.6 - 0.75) if i == _shots.size() - 1 else lerpf(-5.0, 5.0, age / (SHOT + FADE)))
		# Chớp mắt ở giây 1,5 rồi mỗi 3 giây.
		material.set_shader_parameter("shut", 1.0 if fposmod(age - 1.5, 3.0) < 0.14 else 0.0)

func _add_label(text: String, font_size: int, font_color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", font_color)
	label.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.12, 0.9))
	label.add_theme_constant_override("outline_size", 4)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info.add_child(label)
	return label

func is_final() -> bool:
	return _shot == _shots.size() - 1

func next_shot() -> void:
	_age = 0.0
	_shot += 1

func _process(delta: float) -> void:
	_t += delta
	_age += delta
	if _age >= SHOT and not is_final():
		next_shot()
	if _shot != _played:
		_played = _shot
		# Ảnh tung chiêu (áp chót) kêu tiếng chiêu R theo hệ.
		if _shot == _shots.size() - 2:
			var audio := get_node_or_null("/root/AudioManager")
			if audio:
				audio.play_sfx(_sfx)
	var held := _age if is_final() else 0.0
	_info.position = Vector2(34, get_viewport_rect().size.y - _info.size.y - 14)
	_info.modulate.a = smoothstep(0.9, 1.4, held)
	_stars.text = "★".repeat(clampi(int((held - 1.1) / 0.12) + 1, 0, 5)) if held >= 1.1 else " "
	_update_shots()
	_front.queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color.BLACK)

func _draw_cell(at: Vector2, cells: float, tint: Color) -> void:
	_front.draw_rect(Rect2((at / CELL).floor() * CELL, Vector2.ONE * CELL * cells), tint)

func _draw_front() -> void:
	var view := get_viewport_rect().size
	# Tuyết và cánh hoa bay chéo qua khung.
	for i in 34:
		var drift := Vector2(fposmod(i * 97.3 - _t * (14.0 + i % 7 * 5.0), view.x + 20.0) - 10.0, fposmod(i * 53.7 + _t * (18.0 + i % 5 * 7.0), view.y + 20.0) - 10.0)
		drift.x += 5.0 * sin(_t * 1.3 + i)
		_draw_cell(drift, 2.0 if i % 6 == 0 else 1.0, Color(color.lightened(0.6), 0.75))
	# Hạt sáng xoáy ra từ bông hoa, sen băng.
	var motion := _get_motion(_shot)
	if MOVING and motion.has("sparks"):
		var center: Vector2 = view * 0.5 + (motion["sparks"] - Vector2(160, 90)) * minf(view.x / 320.0, view.y / 180.0)
		for i in 26:
			var life := fposmod(_t * 0.55 + i * 0.381, 1.0)
			var turn := i * 2.4 + life * 1.6
			_draw_cell(center + Vector2(cos(turn), sin(turn) * 0.7) * life * motion["reach"] * CELL, 2.0 if i % 4 == 0 and life < 0.5 else 1.0, Color(color.lightened(0.55), (1.0 - life) * smoothstep(0.0, FADE, _age)))
	# Ảnh tung chiêu sáng dần tới trắng rồi tan ra ở ảnh cuối, che chỗ đổi cảnh.
	var flash := 0.0
	if is_final():
		flash = 1.0 - smoothstep(0.15, 1.1, _age)
	elif _shot == _shots.size() - 2:
		flash = maxf(0.6 * (1.0 - smoothstep(0.0, 0.5, _age)), smoothstep(SHOT - 0.5, SHOT, _age))
	if flash > 0.0:
		_front.draw_rect(Rect2(Vector2.ZERO, view), Color(color.lightened(0.75), flash))
	# Nền tối dưới chữ ở ảnh cuối.
	var held := _age if is_final() else 0.0
	var shade := smoothstep(0.2, 0.8, held) * 0.85
	var dark := Color(0.03, 0.02, 0.1, shade)
	var clear := Color(dark, 0.0)
	if shade > 0.0:
		_front.draw_polygon(PackedVector2Array([Vector2(0, view.y * 0.5), Vector2(view.x, view.y * 0.5), view, Vector2(0, view.y)]), PackedColorArray([clear, clear, Color(dark, shade * 0.5), dark]))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		accept_event()
		if _age > FADE: # chặn bấm đúp lướt qua hai ảnh
			close()

# Đang chiếu thì sang ảnh kế, ở ảnh cuối thì đóng (Esc, F, Space gọi vào đây).
func close() -> void:
	if not is_final():
		next_shot()
		return
	closed.emit()
	queue_free()
