extends CanvasLayer

# (2026-12-26) Cảnh tung chiêu R: game dừng LENGTH giây, nền tối nhẹ, dải chéo màu nguyên tố lướt qua có ảnh nhân vật
# và tên chiêu, xong thì gọi on_done để chiêu tung ra. Bấm phím hoặc chuột để bỏ qua. Bật/tắt trong Cài đặt.

const LENGTH: float = 1.2 # đổi số này thì đổi cả tiếng r_charge trong tools/make_sfx.gd
static var enabled: bool = true

var _t: float = 0.0
var _canvas: Control
var _art: Texture2D
var _text: String = ""
var _color: Color = Color.WHITE
var _on_done: Callable
var _finished: bool = false

static func play(parent: Node, art: Texture2D, skill_name: String, tint: Color, on_done: Callable) -> void:
	var scene: CanvasLayer = (load("res://scripts/skill_cutin.gd") as GDScript).new()
	scene.name = "SkillCutin"
	scene.set("_art", art)
	scene.set("_text", skill_name)
	scene.set("_color", tint)
	scene.set("_on_done", on_done)
	parent.add_child(scene)

func _ready() -> void:
	layer = 80
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.draw.connect(_draw_scene)
	add_child(_canvas)

func _process(delta: float) -> void:
	_t += delta
	_canvas.queue_redraw()
	if _t >= LENGTH:
		finish()

func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	var click := event as InputEventMouseButton
	if (key and key.pressed and not key.echo) or (click and click.pressed):
		get_viewport().set_input_as_handled()
		finish()

func finish() -> void:
	if _finished:
		return
	_finished = true
	get_tree().paused = false
	queue_free()
	if _on_done.is_valid():
		_on_done.call()

func _draw_scene() -> void:
	var view := _canvas.get_viewport_rect().size
	var enter := 1.0 - pow(1.0 - clampf(_t / 0.16, 0.0, 1.0), 3.0)
	var leave := clampf((_t - LENGTH + 0.1) / 0.1, 0.0, 1.0)
	var alpha := 1.0 - leave
	_canvas.draw_rect(Rect2(Vector2.ZERO, view), Color(0, 0, 0, 0.45 * enter * alpha))
	# Dải chéo: hình bình hành, vào từ trái, nhích dần rồi mờ đi.
	var shift := (enter - 1.0) * view.x * 1.3 + _t * 24.0
	var half := view.y * 0.21
	var mid := view.y * 0.5
	var slope := view.y * 0.13
	var left := -40.0 + shift
	var right := view.x + 80.0 + shift
	var band := func(grow: float) -> PackedVector2Array:
		return PackedVector2Array([Vector2(left, mid + slope - half - grow), Vector2(right, mid - slope - half - grow), Vector2(right, mid - slope + half + grow), Vector2(left, mid + slope + half + grow)])
	_canvas.draw_colored_polygon(band.call(5.0), Color(_color.lightened(0.45), 0.95 * alpha))
	_canvas.draw_colored_polygon(band.call(0.0), Color(_color.darkened(0.62), 0.97 * alpha))
	for i in 9:
		var y := mid - half * 0.8 + half * 1.6 * i / 8.0
		var x := fposmod(i * 137.0 + _t * 900.0, view.x + 160.0) - 80.0
		_canvas.draw_line(Vector2(x, y - (x / view.x - 0.5) * slope * 2.0), Vector2(x + 70.0, y - ((x + 70.0) / view.x - 0.5) * slope * 2.0), Color(_color.lightened(0.3), 0.5 * alpha), 1.0)
	if _art:
		var side := half * 2.0 + 60.0
		var ratio := _art.get_size().x / maxf(_art.get_size().y, 1.0)
		_canvas.draw_texture_rect(_art, Rect2(view.x * 0.60 + shift * 0.6 - side * ratio * 0.5, mid - side * 0.55, side * ratio, side), false, Color(1, 1, 1, alpha))
	var font := _canvas.get_theme_default_font()
	var at := Vector2(view.x * 0.1 + shift * 0.4, mid + 12.0)
	_canvas.draw_string_outline(font, at, _text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 6, Color(0.06, 0.04, 0.08, alpha))
	_canvas.draw_string(font, at, _text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1, 1, 1, alpha))
