extends Node

# PlayerAnimationController component
@export var anim_player: AnimationPlayer
@export var sprite: Sprite2D

var current_facing: String = "down" # "down", "up", "left", "right"
# Hướng chéo khi sheet có 8 hàng ("down_left"...); rỗng = đang nhìn thẳng hướng chính.
var current_diagonal: String = ""
var is_locked: bool = false # Khóa animation khi đang né, chém hoặc gục

# Hàng của hướng chéo trong sheet 8 hướng (4 hàng đầu là xuống, lên, trái, phải).
const DIAGONAL_ROWS := {"down_left": 4, "down_right": 5, "up_left": 6, "up_right": 7}
# Nhả hai phím chéo gần như không bao giờ cùng lúc; khoảng lệch dưới mức này bỏ qua.
const DIAGONAL_RELEASE_MS := 120

var _released_diagonal: String = ""
var _released_diagonal_at: int = 0
var _pending_dir: Vector2 = Vector2.ZERO

func _ready() -> void:
	if not anim_player:
		anim_player = get_parent().get_node_or_null("AnimationPlayer")
	if not sprite:
		sprite = get_parent().get_node_or_null("Sprite2D")
	_add_diagonal_animations()

# Tạo animation hướng chéo từ animation hướng lên/xuống: giữ nhịp và chuyển động,
# chỉ đổi khung hình sang hàng chéo tương ứng.
func _add_diagonal_animations() -> void:
	if not anim_player or not anim_player.has_animation_library(""):
		return
	var lib := anim_player.get_animation_library("")
	for prefix in ["idle", "walk", "run", "dodge", "attack"]:
		for diagonal in DIAGONAL_ROWS:
			var base_name: String = prefix + "_" + str(diagonal).get_slice("_", 0)
			var diag_name: String = prefix + "_" + str(diagonal)
			if not lib.has_animation(base_name) or lib.has_animation(diag_name):
				continue
			var anim: Animation = lib.get_animation(base_name).duplicate(true)
			var row: int = DIAGONAL_ROWS[diagonal]
			for t in anim.get_track_count():
				if str(anim.track_get_path(t)) != "Sprite2D:frame":
					continue
				for k in anim.track_get_key_count(t):
					var f := int(anim.track_get_key_value(t, k))
					anim.track_set_key_value(t, k, row * 4 + f % 4)
			lib.add_animation(diag_name, anim)

func _has_diagonals() -> bool:
	return sprite != null and sprite.vframes >= 8

# Hướng chéo của vector (chia 8 cung 45°), rỗng nếu gần hướng chính hơn.
func get_diagonal_direction(dir: Vector2) -> String:
	if dir == Vector2.ZERO:
		return current_diagonal
	var sector := wrapi(roundi(dir.angle() / (PI / 4.0)), 0, 8) # 0 = phải, 2 = xuống
	match sector:
		1: return "down_right"
		3: return "down_left"
		5: return "up_left"
		7: return "up_right"
	return ""

# Tên hướng dùng ghép tên animation: hướng chéo nếu sheet có, không thì hướng chính.
func get_anim_facing() -> String:
	if _has_diagonals() and not current_diagonal.is_empty():
		return current_diagonal
	return current_facing

# Chuyển đổi vector 8 hướng thành 4 hướng chính (Down, Up, Left, Right)
func get_cardinal_direction(dir: Vector2) -> String:
	if dir == Vector2.ZERO:
		return current_facing
	if absf(dir.x) > absf(dir.y):
		return "right" if dir.x > 0.0 else "left"
	else:
		return "down" if dir.y > 0.0 else "up"

# Cập nhật hướng nhìn hiện tại
func set_facing(dir: Vector2) -> void:
	if dir != Vector2.ZERO:
		current_facing = get_cardinal_direction(dir)
		current_diagonal = get_diagonal_direction(dir)

# Cập nhật animation di chuyển / đứng yên hàng frame
func update_movement_animation(velocity: Vector2, is_sprinting: bool, move_dir: Vector2) -> void:
	if is_locked:
		return

	var now := Time.get_ticks_msec()
	if move_dir != Vector2.ZERO:
		if _has_diagonals() and not current_diagonal.is_empty() \
				and get_diagonal_direction(move_dir).is_empty():
			# Từ chéo sang thẳng: giữ nguyên tư thế chéo một lúc, phòng khi đó chỉ là
			# lúc nhả hai phím lệch nhau (đổi hình ngay sẽ thấy nhân vật giật hướng).
			if _released_diagonal.is_empty():
				_released_diagonal = current_diagonal
				_released_diagonal_at = now
			_pending_dir = move_dir
			if now - _released_diagonal_at > DIAGONAL_RELEASE_MS:
				set_facing(move_dir)
				_released_diagonal = ""
		else:
			set_facing(move_dir)
			_released_diagonal = ""
	elif not _released_diagonal.is_empty():
		# Dừng khi đang giữ tư thế chéo: đi thẳng đủ lâu thì đứng hướng thẳng,
		# còn không thì giữ hướng chéo cũ.
		if now - _released_diagonal_at > DIAGONAL_RELEASE_MS:
			set_facing(_pending_dir)
		_released_diagonal = ""

	var speed := velocity.length()
	if speed > 10.0:
		if sprite:
			sprite.scale = Vector2(0.0945, 0.0945)
		if is_sprinting:
			_play_anim("run_" + get_anim_facing())
		else:
			_play_anim("walk_" + get_anim_facing())
	else:
		_play_anim("idle_" + get_anim_facing())

# Phát animation né tránh
func play_dodge(dir: Vector2) -> void:
	set_facing(dir)
	is_locked = true
	_play_anim("dodge_" + get_anim_facing())

# Kết thúc né tránh
func end_dodge() -> void:
	is_locked = false

# Phát animation vung kiếm theo hướng chuột
func play_attack(dir: Vector2) -> void:
	set_facing(dir)
	is_locked = true
	_play_anim("attack_" + get_anim_facing())

# Kết thúc vung kiếm
func end_attack() -> void:
	is_locked = false

# Phát animation nhận sát thương
func play_hurt() -> void:
	if anim_player and anim_player.has_animation("hurt"):
		anim_player.play("hurt")

# Phát animation gục ngã
func play_die() -> void:
	is_locked = true
	if anim_player and anim_player.has_animation("die"):
		anim_player.play("die")

func _play_anim(anim_name: String) -> void:
	if anim_player and anim_player.has_animation(anim_name):
		if anim_player.current_animation != anim_name:
			anim_player.play(anim_name)
