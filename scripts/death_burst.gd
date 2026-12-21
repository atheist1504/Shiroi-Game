class_name DeathBurst
extends Node2D

# (2026-12-21) Chùm giọt văng ra khi quái chết: giọt màu thân quái bay toả ra, rơi nhẹ rồi mờ trong LIFE giây.
# Quái to (size) văng nhiều giọt và xa hơn. Gắn vào cảnh hiện tại nên quái ẩn đi vẫn thấy.

const LIFE: float = 0.55
var color: Color = Color(0.4, 0.9, 0.4)
var size_scale: float = 1.0
var _t: float = 0.0
var _drops: Array[Dictionary] = []

static func spawn(at_node: Node2D, body_color: Color, body_size: float) -> DeathBurst:
	if not is_instance_valid(at_node) or not at_node.is_inside_tree() or not at_node.get_tree().current_scene:
		return null
	var burst := DeathBurst.new()
	burst.color = body_color
	burst.size_scale = maxf(1.0, body_size)
	burst.global_position = at_node.global_position
	burst.z_index = 20
	at_node.get_tree().current_scene.add_child(burst)
	return burst

func _ready() -> void:
	var count := int(10 * size_scale)
	for i in count:
		var angle := TAU * i / count + randf_range(-0.3, 0.3)
		var speed := randf_range(40.0, 90.0) * sqrt(size_scale)
		_drops.append({"pos": Vector2.ZERO, "vel": Vector2.from_angle(angle) * speed + Vector2(0, -30),
			"r": randf_range(1.2, 2.4) * sqrt(size_scale), "light": randf() < 0.3})

func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	for d in _drops:
		d["vel"] = (d["vel"] as Vector2) * (1.0 - 3.0 * delta) + Vector2(0, 160.0 * delta)
		d["pos"] = (d["pos"] as Vector2) + (d["vel"] as Vector2) * delta
	queue_redraw()

func _draw() -> void:
	var fade := 1.0 - _t / LIFE
	draw_circle(Vector2.ZERO, 10.0 * size_scale * (0.5 + _t / LIFE), Color(color.lightened(0.4), 0.25 * fade))
	for d in _drops:
		var c: Color = color.lightened(0.35) if d["light"] else color
		draw_circle(d["pos"], float(d["r"]) * (0.6 + 0.4 * fade), Color(c, fade))
