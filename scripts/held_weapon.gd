extends Node2D

# (2026-12-21) Hình vũ khí trên tay (docs/KINH_TE.md "Chưa làm: hình vũ khí trên tay"), vẽ bằng code.
# - Nút con của Player. Vẽ vũ khí người ra sân đang cầm (PartyManager.get_weapon), màu lưỡi theo bậc
#   (InventoryManager.WEAPON_TIER_COLORS). Tay không thì không vẽ.
# - Lúc đi: cầm chếch xuống bên hướng mặt. Lúc đánh (player.attack_anim_timer > 0) động tác theo loại:
#   kiếm vung một cung quanh hướng chuột, búa giơ rồi đập xuống, thương đâm tới, cung/gậy giơ về hướng bắn.
# - Quay mặt lên thì vẽ sau thân, còn lại trước thân.

const INVENTORY_SCRIPT := preload("res://scripts/inventory_manager.gd")
const HAND := Vector2(4, 1)
const DRAW_SCALE: float = 0.6 # nét vẽ dưới tính theo điểm ảnh, thu nhỏ cho vừa nhân vật ~24 điểm ảnh
const ATTACK_TIME: float = 0.2
const GRIP := Color8(92, 60, 36)
const GRIP_DARK := Color8(58, 38, 24)
const OUTLINE := Color8(28, 18, 20)
const MAGIC_FALLBACK := Color(0.25, 0.95, 0.82)

var weapon_type: StringName = &""
var tier: int = 0
var _player: Node2D = null
var _attack_dir: Vector2 = Vector2.RIGHT
var _last_timer: float = 0.0

func _ready() -> void:
	name = "HeldWeapon"
	_player = get_parent() as Node2D

func _process(_delta: float) -> void:
	_refresh_weapon()
	if not _player:
		return
	visible = weapon_type != &"" and not bool(_player.get("is_dead")) and not bool(_player.get("is_dodging"))
	var timer := float(_player.get("attack_anim_timer"))
	if timer > _last_timer + 0.01:
		var dir: Vector2 = _player.get("last_attack_dir")
		_attack_dir = dir if dir != Vector2.ZERO else Vector2.RIGHT
	_last_timer = timer
	var facing: Vector2 = _player.get("last_move_direction")
	if timer > 0.0:
		facing = _attack_dir
	z_index = -1 if facing.y < -0.5 and absf(facing.x) < 0.5 else 1
	queue_redraw()

# Đọc vũ khí người ra sân (đổi người/đổi vũ khí thì đổi hình ngay).
func _refresh_weapon() -> void:
	var party := get_node_or_null("/root/PartyManager")
	if not party:
		return
	var weapon_id: StringName = party.call("get_weapon", party.call("get_active_id"))
	var info: Dictionary = INVENTORY_SCRIPT.get_weapon_info(weapon_id)
	weapon_type = info.get("type", &"")
	tier = int(info.get("tier", 0))

# 0..1 tiến độ đòn đánh hiện tại; -1 là không đánh.
func attack_progress() -> float:
	if not _player:
		return -1.0
	var timer := float(_player.get("attack_anim_timer"))
	return 1.0 - clampf(timer / ATTACK_TIME, 0.0, 1.0) if timer > 0.0 else -1.0

# Góc cầm vũ khí lúc này (radian, 0 = sang phải), để test và vẽ.
func get_hold_angle() -> float:
	var progress := attack_progress()
	var facing: Vector2 = _player.get("last_move_direction") if _player else Vector2.DOWN
	var side := -1.0 if facing.x < -0.1 else 1.0
	if progress < 0.0:
		# Cầm chếch xuống phía trước theo bên đang quay.
		return PI * 0.5 - side * 0.9
	var base := _attack_dir.angle()
	match weapon_type:
		&"sword":
			var flip := -1.0 if _attack_dir.x < 0.0 else 1.0
			return base + flip * lerpf(-1.1, 1.1, ease(progress, 0.6))
		&"hammer":
			var flip_h := -1.0 if _attack_dir.x < 0.0 else 1.0
			return base - flip_h * lerpf(1.6, -0.2, ease(progress, 2.4))
		_:
			return base

func _draw() -> void:
	if weapon_type == &"":
		return
	var angle := get_hold_angle()
	var progress := attack_progress()
	var origin := HAND
	if _player:
		var facing: Vector2 = _player.get("last_move_direction")
		if progress < 0.0 and facing.x < -0.1:
			origin.x = -HAND.x
	if progress >= 0.0:
		origin = Vector2(0, -1) + _attack_dir * 4.0
		if weapon_type == &"spear":
			origin += _attack_dir * sin(progress * PI) * 6.0
	draw_set_transform(origin, angle, Vector2.ONE * DRAW_SCALE)
	var metal: Color = INVENTORY_SCRIPT.WEAPON_TIER_COLORS[clampi(tier, 1, 3) - 1]
	match weapon_type:
		&"sword":
			_rect(Vector2(-2, -1), Vector2(4, 2), GRIP)
			_rect(Vector2(2, -2.5), Vector2(1.5, 5), GRIP_DARK)
			_rect(Vector2(3.5, -1), Vector2(10, 2), metal)
			_rect(Vector2(3.5, -1), Vector2(10, 1), metal.lightened(0.35))
			_rect(Vector2(13.5, -0.5), Vector2(1.5, 1), metal)
		&"hammer":
			_rect(Vector2(-2, -0.75), Vector2(12, 1.5), GRIP)
			_rect(Vector2(9, -3.5), Vector2(5, 7), metal.darkened(0.2))
			_rect(Vector2(9, -3.5), Vector2(5, 2), metal.lightened(0.25))
		&"spear":
			_rect(Vector2(-6, -0.6), Vector2(18, 1.2), GRIP)
			_tri(Vector2(12, -2), Vector2(12, 2), Vector2(17, 0), metal)
			_rect(Vector2(11, -1.5), Vector2(1, 3), GRIP_DARK)
		&"bow":
			var c := Color8(150, 100, 55)
			draw_arc(Vector2(-2, 0), 7.0, -1.25, 1.25, 10, OUTLINE, 2.5)
			draw_arc(Vector2(-2, 0), 7.0, -1.25, 1.25, 10, c, 1.5)
			var top := Vector2(-2, 0) + Vector2.from_angle(-1.25) * 7.0
			var bottom := Vector2(-2, 0) + Vector2.from_angle(1.25) * 7.0
			draw_line(top, bottom, Color(0.92, 0.9, 0.85, 0.9), 0.6)
			_rect(Vector2(4, -0.5), Vector2(1.5, 1), metal)
		&"magic":
			var glow: Color = _player.get("element_color") if _player and _player.get("element_color") != null else MAGIC_FALLBACK
			_rect(Vector2(-3, -0.6), Vector2(14, 1.2), GRIP)
			draw_circle(Vector2(12, 0), 3.0, OUTLINE)
			draw_circle(Vector2(12, 0), 2.2, metal)
			draw_circle(Vector2(12, 0), 1.4 + (0.6 if progress >= 0.0 else 0.0), glow)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# Hình chữ nhật có viền tối 0,5 điểm ảnh cho hợp sprite pixel.
func _rect(pos: Vector2, size: Vector2, c: Color) -> void:
	draw_rect(Rect2(pos - Vector2(0.5, 0.5), size + Vector2(1, 1)), OUTLINE)
	draw_rect(Rect2(pos, size), c)

func _tri(a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([a, b, c]), OUTLINE)
	var center := (a + b + c) / 3.0
	draw_colored_polygon(PackedVector2Array([a.lerp(center, 0.25), b.lerp(center, 0.25), c.lerp(center, 0.25)]), col)
