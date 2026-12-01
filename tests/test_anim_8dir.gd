extends SceneTree

# Hoạt ảnh 8 hướng: chọn đúng hàng chéo, giữ hướng chéo khi nhả hai phím lệch nhau.
var _passed := 0
var _total := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var player: Node2D = (load("res://player.tscn") as PackedScene).instantiate()
	root.add_child(player)
	# Tự gọi controller, không để vòng vật lý của nhân vật (không có phím bấm) ghi đè.
	player.set_physics_process(false)
	await process_frame
	var ctrl: Node = player.get_node("AnimationController")
	var anim: AnimationPlayer = player.get_node("AnimationPlayer")
	var sprite: Sprite2D = player.get_node("Sprite2D")
	var moving := Vector2(60, 0)

	_check(sprite.vframes == 8, "Sheet nhân vật chính có 8 hàng")
	_check(anim.has_animation("walk_down_left") and anim.has_animation("attack_up_right"), "Có animation hướng chéo")

	ctrl.update_movement_animation(moving, false, Vector2(-1, 1).normalized())
	await process_frame
	_check(anim.current_animation == "walk_down_left" and sprite.frame / 4 == 4, "Đi xuống-trái dùng hàng 5")
	ctrl.update_movement_animation(moving, false, Vector2(1, 1).normalized())
	await process_frame
	_check(anim.current_animation == "walk_down_right" and sprite.frame / 4 == 5, "Đi xuống-phải dùng hàng 6")

	# Nhả phím: một khung chỉ còn phím xuống, rồi dừng ngay.
	ctrl.update_movement_animation(moving, false, Vector2(0, 1))
	_check(anim.current_animation == "walk_down_right", "Khung nhả lệch phím không giật sang hướng thẳng")
	ctrl.update_movement_animation(Vector2.ZERO, false, Vector2.ZERO)
	_check(anim.current_animation == "idle_down_right", "Nhả hai phím lệch nhau vẫn đứng hướng chéo")

	# Cố ý đi thẳng một lúc rồi mới dừng thì đứng theo hướng thẳng.
	ctrl.update_movement_animation(moving, false, Vector2(-1, -1).normalized())
	ctrl.update_movement_animation(moving, false, Vector2(0, -1))
	await create_timer(0.2).timeout
	ctrl.update_movement_animation(Vector2.ZERO, false, Vector2.ZERO)
	_check(anim.current_animation == "idle_up", "Đi thẳng lâu rồi dừng thì đứng hướng thẳng")

	print("Anim 8dir checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: " + description)
	else:
		printerr("FAIL: " + description)
