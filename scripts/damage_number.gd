class_name DamageNumber
extends Node2D

# (2026-12-21) Số bay lên khi trúng đòn hoặc hồi máu: nảy lên, trôi chậm rồi mờ dần (0,75 giây).
# Màu theo loại: "enemy" trắng (quái mất máu), "big" vàng to hơn (đòn từ 50 trở lên), "player" đỏ, "heal" xanh lá.
# Gọi DamageNumber.spawn(node_bị_trúng, lượng, loại); số gắn vào cảnh hiện tại nên quái chết vẫn thấy.

const LIFE: float = 0.75
const RISE: float = 18.0
const BIG_AT: float = 50.0
const STACK_WINDOW: float = 0.4
const COLORS: Dictionary = {
	"enemy": Color(1.0, 1.0, 1.0),
	"big": Color(1.0, 0.85, 0.3),
	"player": Color(1.0, 0.38, 0.32),
	"heal": Color(0.45, 1.0, 0.5),
}
const OUTLINE := Color(0.08, 0.05, 0.06, 0.95)

var text: String = ""
var kind: String = "enemy"
var _t: float = 0.0
var _drift: float = 0.0

static func spawn(target: Node2D, amount: float, number_kind: String) -> DamageNumber:
	if not is_instance_valid(target) or not target.is_inside_tree() or amount < 0.5:
		return null
	var scene := target.get_tree().current_scene
	if not scene:
		return null
	var number := DamageNumber.new()
	number.kind = "big" if number_kind == "enemy" and amount >= BIG_AT else number_kind
	number.text = ("+%d" if number_kind == "heal" else "%d") % roundi(amount)
	# Đánh dồn dập: số mới trong STACK_WINDOW giây nổi cao hơn số trước (tối đa 4 tầng) để không đè nhau.
	var now := Time.get_ticks_msec() / 1000.0
	var stack: Array = target.get_meta(&"dmg_stack", [-10.0, 0])
	var level := (int(stack[1]) + 1) % 4 if now - float(stack[0]) < STACK_WINDOW else 0
	target.set_meta(&"dmg_stack", [now, level])
	# Quái to (thuộc tính scale của thân) thì số nằm cao hơn đầu.
	var body_size := float(target.get("_body_size")) if target.get("_body_size") != null else 1.0
	number.global_position = target.global_position + Vector2(randf_range(-5.0, 5.0), -18.0 * maxf(1.0, body_size) - level * 11.0)
	number._drift = randf_range(-8.0, 8.0)
	number.z_index = 50
	scene.add_child(number)
	return number

func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var p := _t / LIFE
	# Nảy nhanh lúc đầu rồi chậm lại.
	var offset := Vector2(_drift * p, -RISE * (1.0 - pow(1.0 - p, 3.0)))
	var alpha := 1.0 if p < 0.6 else 1.0 - (p - 0.6) / 0.4
	var size := 10 if kind == "big" else 8
	var pop := 1.0 + 0.35 * maxf(0.0, 1.0 - p * 6.0)
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size * pop)).x
	var pos := offset + Vector2(-width * 0.5, 0)
	var color: Color = COLORS.get(kind, Color.WHITE)
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size * pop), 3, Color(OUTLINE, alpha * OUTLINE.a))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size * pop), Color(color, alpha))
