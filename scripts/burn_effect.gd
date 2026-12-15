extends Node2D

# (2026-12-01) Thiêu đốt (Búa Nung): gắn làm con "Burn" của quái, mỗi TICK giây gây dps × TICK sát thương
# trong duration giây; trúng lại thì làm mới thời gian, giữ dps lớn hơn. Quái chết thì tan theo.

const TICK: float = 0.5

var dps: float = 6.0
var duration: float = 4.0

var _left: float = 0.0
var _tick: float = 0.0
var _t: float = 0.0

static func apply_to(enemy: Node2D, damage_per_second: float, time: float) -> Node2D:
	var burn := enemy.get_node_or_null("Burn") as Node2D
	if burn and not burn.is_queued_for_deletion():
		burn.set("dps", maxf(float(burn.get("dps")), damage_per_second))
	else:
		burn = (load("res://scripts/burn_effect.gd") as GDScript).new()
		burn.name = "Burn"
		burn.set("dps", damage_per_second)
		enemy.add_child(burn)
	burn.set("duration", time)
	burn.call("refresh")
	return burn

func refresh() -> void:
	_left = duration
	_tick = TICK

func _ready() -> void:
	z_index = 6
	position = Vector2(0, -10)

func _physics_process(delta: float) -> void:
	_t += delta
	var enemy := get_parent()
	if not is_instance_valid(enemy) or enemy.get("is_dead") == true or _left <= 0.0:
		queue_free()
		return
	_left -= delta
	_tick -= delta
	if _tick <= 0.0:
		_tick += TICK
		if enemy.has_method("take_damage"):
			enemy.call("take_damage", dps * TICK, Vector2.ZERO)
	queue_redraw()

func _draw() -> void:
	for i in 3:
		var x := -6.0 + i * 6.0
		var h := 7.0 + 3.0 * absf(sin(_t * 10.0 + i * 1.7))
		draw_colored_polygon(PackedVector2Array([Vector2(x - 3, 4), Vector2(x, 4 - h), Vector2(x + 3, 4)]), Color(1.0, 0.45, 0.12, 0.85))
		draw_colored_polygon(PackedVector2Array([Vector2(x - 1.5, 4), Vector2(x, 4 - h * 0.55), Vector2(x + 1.5, 4)]), Color(1.0, 0.88, 0.35, 0.95))
