extends SceneTree

# (2026-12-21) Hình vũ khí trên tay (scripts/held_weapon.gd): theo vũ khí người ra sân, tay không thì ẩn,
# đánh thì đổi góc theo hướng đánh, lướt né thì ẩn.
var _passed := 0
var _total := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	await physics_frame
	var player: CharacterBody2D = scene.get_node("Player")
	player.set_physics_process(false)
	var party := root.get_node("PartyManager")
	var weapons: Dictionary = party.get("_weapons")
	var active: StringName = party.get_active_id()
	await _frames(3)

	var held: Node2D = player.get_node_or_null("HeldWeapon")
	_check(held != null, "Người chơi có nút HeldWeapon")
	weapons.erase(active)
	await _frames(2)
	_check(not held.visible and held.get("weapon_type") == &"", "Tay không thì không vẽ vũ khí")

	weapons[active] = &"weapon_sword_2"
	await _frames(2)
	_check(held.visible and held.get("weapon_type") == &"sword" and int(held.get("tier")) == 2, "Cầm Kiếm Tốt: hiện kiếm bậc 2")
	player.set("last_move_direction", Vector2.RIGHT)
	await _frames(1)
	var idle_right: float = held.call("get_hold_angle")
	player.set("last_move_direction", Vector2.LEFT)
	await _frames(1)
	var idle_left: float = held.call("get_hold_angle")
	_check(cos(idle_right) > 0.0 and cos(idle_left) < 0.0, "Lúc đi cầm chếch về phía đang quay")

	player.set("last_attack_dir", Vector2.UP)
	player.set("attack_anim_timer", 0.2)
	await _frames(1)
	var start_angle: float = held.call("get_hold_angle")
	player.set("attack_anim_timer", 0.02)
	await _frames(1)
	var end_angle: float = held.call("get_hold_angle")
	_check(absf(angle_difference(start_angle, end_angle)) > 1.5, "Kiếm vung một cung khi đánh")
	_check(absf(angle_difference(end_angle, Vector2.UP.angle())) < 1.3, "Cung vung quanh hướng đánh")
	player.set("attack_anim_timer", 0.0)

	weapons[active] = &"weapon_bow_1"
	player.set("last_attack_dir", Vector2.DOWN)
	player.set("attack_anim_timer", 0.15)
	await _frames(2)
	_check(held.get("weapon_type") == &"bow" and absf(angle_difference(float(held.call("get_hold_angle")), Vector2.DOWN.angle())) < 0.01, "Đổi vũ khí thì đổi hình; cung giơ thẳng về hướng bắn")
	player.set("attack_anim_timer", 0.0)

	player.set("is_dodging", true)
	await _frames(2)
	_check(not held.visible, "Đang lướt né thì ẩn vũ khí")
	player.set("is_dodging", false)
	player.set("last_move_direction", Vector2.UP)
	await _frames(2)
	_check(held.visible and held.z_index < 0, "Quay mặt lên thì vũ khí vẽ sau thân")
	_finish()

func _frames(count: int) -> void:
	for i in count:
		await process_frame

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: ", description)
	else:
		print("FAIL: ", description)

func _finish() -> void:
	print("Held weapon checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)
