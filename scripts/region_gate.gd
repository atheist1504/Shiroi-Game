extends StaticBody2D

# Cổng chặn lối vào một vùng cho tới khi WorldState mở khóa vùng đó.

@export var region_id: StringName = &"ruins"
@export var gate_size: Vector2 = Vector2(96, 32)

var is_open: bool = false
var _shape: CollisionShape2D

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_shape = CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = gate_size
	_shape.shape = rectangle
	add_child(_shape)
	_apply_state(_is_unlocked())

# Kiểm tra liên tục vì F9 có thể khóa lại vùng đã mở.
func _process(_delta: float) -> void:
	if _is_unlocked() != is_open:
		_apply_state(not is_open)
		_refresh_navigation()

func _is_unlocked() -> bool:
	return bool(get_node("/root/WorldState").is_region_unlocked(region_id))

func _apply_state(open: bool) -> void:
	is_open = open
	_shape.set_deferred("disabled", open)
	visible = not open

func _refresh_navigation() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var navigation := get_tree().current_scene.get_node_or_null("NPCManager")
	if navigation:
		navigation.refresh_navigation()

# (2026-12-21) Vẽ lại cho bớt thô: hai trụ đá hai đầu, giữa là màn sáng tím lăn tăn có ký tự phát sáng.
const STONE := Color(0.42, 0.4, 0.46)
const STONE_LIGHT := Color(0.58, 0.56, 0.62)
const STONE_DARK := Color(0.2, 0.19, 0.24)
const VEIL := Color(0.55, 0.42, 0.95)
const RUNE := Color(0.75, 0.95, 1.0)
const LABEL_TEXT := "Cần hoàn thành Giữ Vững Căn Cứ"
var _t: float = 0.0

func _physics_process(delta: float) -> void:
	if visible:
		_t += delta
		queue_redraw()

func _draw() -> void:
	var area := Rect2(-gate_size * 0.5, gate_size)
	var pillar_w := 10.0
	var veil := Rect2(area.position + Vector2(pillar_w, 4), Vector2(area.size.x - pillar_w * 2, area.size.y - 6))
	# Màn sáng: nền trong suốt, các dải dọc sáng tối chạy chậm.
	draw_rect(veil, Color(VEIL, 0.18), true)
	var strip := 4.0
	var x := veil.position.x
	var i := 0
	while x < veil.end.x:
		var glow := 0.18 + 0.22 * (0.5 + 0.5 * sin(_t * 2.2 + i * 0.9))
		draw_rect(Rect2(Vector2(x, veil.position.y), Vector2(minf(strip, veil.end.x - x), veil.size.y)), Color(VEIL, glow), true)
		x += strip
		i += 1
	draw_line(veil.position, Vector2(veil.end.x, veil.position.y), Color(RUNE, 0.6), 1.0)
	draw_line(Vector2(veil.position.x, veil.end.y), veil.end, Color(VEIL, 0.7), 1.0)
	# Ký tự phát sáng (hình thoi nhỏ) nổi lên xuống.
	var count := int(veil.size.x / 18.0)
	for k in count:
		var cx := veil.position.x + (k + 0.5) * veil.size.x / count
		var cy := veil.get_center().y + sin(_t * 1.6 + k * 1.3) * 3.0
		var a := 0.5 + 0.5 * sin(_t * 3.0 + k)
		var c := Vector2(cx, cy)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -3), c + Vector2(2, 0), c + Vector2(0, 3), c + Vector2(-2, 0)]), Color(RUNE, 0.35 + 0.5 * a))
	# Hai trụ đá.
	for side in [-1, 1]:
		var px: float = area.position.x if side < 0 else area.end.x - pillar_w
		var pillar := Rect2(Vector2(px, area.position.y - 6), Vector2(pillar_w, area.size.y + 6))
		draw_rect(pillar.grow(1), STONE_DARK, true)
		draw_rect(pillar, STONE, true)
		draw_rect(Rect2(pillar.position, Vector2(pillar.size.x, 2)), STONE_LIGHT, true)
		draw_rect(Rect2(pillar.position + Vector2(0, pillar.size.y * 0.45), Vector2(pillar.size.x, 1)), STONE_DARK, true)
		var gem := pillar.position + Vector2(pillar_w * 0.5, 7)
		draw_circle(gem, 4.0, Color(VEIL, 0.25))
		draw_circle(gem, 2.0, Color(RUNE, 0.6 + 0.4 * sin(_t * 2.0)))
	# Chữ có viền tối để đọc được trên mọi nền.
	var font := ThemeDB.fallback_font
	var pos := Vector2(-110.0, -gate_size.y * 0.5 - 9.0)
	for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		draw_string(font, pos + o, LABEL_TEXT, HORIZONTAL_ALIGNMENT_CENTER, 220.0, 7, Color(0.05, 0.04, 0.08, 0.9))
	draw_string(font, pos, LABEL_TEXT, HORIZONTAL_ALIGNMENT_CENTER, 220.0, 7, Color(0.9, 0.85, 1.0))
