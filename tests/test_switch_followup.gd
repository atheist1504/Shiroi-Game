extends SceneTree

# Đòn nối khi đổi người (2026-12-20, docs/KY_NANG.md, giả định của Claude): người trên sân dùng E/R rồi đổi
# người trong 2 giây thì người vào sân chém quanh mình bán kính 72, sát thương 1,5 × tấn công của người vào,
# không xuyên tường; hồi 5 giây; không phụ thuộc nguyên tố (cùng nguyên tố vẫn có); đánh trúng thường không mở.
const HERO := &"protagonist"
const FIRE := &"gacha_char_01"
const WIND := &"gacha_char_03"

var _passed := 0
var _total := 0
var _party: Node
var _player: Node2D
var _skill: Node

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	await process_frame
	await physics_frame
	_party = root.get_node("PartyManager")
	_player = scene.get_node("Player")
	_skill = _player.get_node("SkillComponent")
	var slime: Node2D = scene.get_node("Slime1")
	for node in get_nodes_in_group("enemies"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
		if node != slime:
			node.global_position = Vector2(-5000, -5000)
	slime.set("max_health", 100000.0)
	slime.set("current_health", 100000.0)
	slime.global_position = _player.global_position + Vector2(50, 0)
	root.get_node("GachaManager").debug_unlock_all()
	_party.add_member(FIRE)
	_party.add_member(WIND)
	_check(_party.get_party() == [HERO, FIRE, WIND], "Đội 3 người: chính (gió), lửa, gió")
	var followups: Array = []
	_party.followup_triggered.connect(func(hits: int): followups.append(hits))

	# Dùng kỹ năng rồi đổi người: người vào chém nối.
	_skill.skill_used.emit("E")
	var hp := float(slime.get("current_health"))
	_party.set("_combo_cooldown", 99.0) # tắt phối hợp nguyên tố để đo riêng đòn nối
	var result: Dictionary = _party.try_switch(1)
	var fire_attack := float(_party.get_profile(FIRE)["attack_damage"])
	_check(result["ok"] and result["followup"] and followups == [1], "Dùng E rồi đổi người: có đòn nối, trúng 1 quái")
	_check(is_equal_approx(hp - float(slime.get("current_health")), 1.5 * fire_attack), "Sát thương đòn nối = 1,5 × tấn công người vào (%.1f)" % (hp - float(slime.get("current_health"))))

	# Đang hồi đòn nối thì không có.
	_ready_switch()
	_skill.skill_used.emit("R")
	result = _party.try_switch(0)
	_check(result["ok"] and not result["followup"], "Đang hồi đòn nối (5 giây) thì không có")

	# Cùng nguyên tố vẫn có đòn nối (khác phối hợp nguyên tố).
	_ready_switch()
	_party.set("_followup_cooldown", 0.0)
	_skill.skill_used.emit("E")
	hp = float(slime.get("current_health"))
	result = _party.try_switch(2)
	_check(result["followup"] and result["combo"] == "" and hp > float(slime.get("current_health")), "Gió sang gió: không phối hợp nguyên tố nhưng vẫn có đòn nối")

	# Quá 2 giây sau kỹ năng thì không có.
	_ready_switch()
	_party.set("_followup_cooldown", 0.0)
	_skill.skill_used.emit("E")
	_party.call("_process", 2.1)
	_party.set("_switch_cooldown", 0.0)
	_check(not _party.try_switch(0)["followup"], "Quá 2 giây sau kỹ năng thì không có đòn nối")

	# Chỉ đánh trúng (không dùng kỹ năng) thì không mở đòn nối.
	_ready_switch()
	_party.set("_followup_cooldown", 0.0)
	_party.notify_combat_action()
	_check(not _party.try_switch(1)["followup"], "Đánh thường trúng không mở đòn nối")

	# Quái ngoài bán kính 72 không trúng.
	_ready_switch()
	_party.set("_followup_cooldown", 0.0)
	slime.global_position = _player.global_position + Vector2(90, 0)
	_skill.skill_used.emit("E")
	hp = float(slime.get("current_health"))
	result = _party.try_switch(0)
	_check(result["followup"] and followups.back() == 0 and is_equal_approx(hp, float(slime.get("current_health"))), "Quái ngoài bán kính 72 không trúng")

	# Không xuyên tường.
	_ready_switch()
	_party.set("_followup_cooldown", 0.0)
	slime.global_position = _player.global_position + Vector2(50, 0)
	var wall := StaticBody2D.new()
	var wall_shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(6, 200)
	wall_shape.shape = rectangle
	wall.add_child(wall_shape)
	scene.add_child(wall)
	wall.global_position = _player.global_position + Vector2(25, 0)
	await physics_frame
	await physics_frame
	_skill.skill_used.emit("E")
	hp = float(slime.get("current_health"))
	_party.try_switch(1)
	_check(is_equal_approx(hp, float(slime.get("current_health"))), "Đòn nối không xuyên tường")
	wall.queue_free()

	# Đổi người hỏng (ô trống) không tiêu cửa sổ.
	_ready_switch()
	_party.set("_followup_cooldown", 0.0)
	_skill.skill_used.emit("E")
	_check(not _party.try_switch(5)["ok"] and float(_party.get("_followup_window")) > 0.0, "Đổi người không thành thì cửa sổ đòn nối vẫn còn")
	_finish()

func _ready_switch() -> void:
	_party.set("_switch_cooldown", 0.0)

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: " + description)
	else:
		printerr("FAIL: " + description)

func _finish() -> void:
	print("%d/%d PASS" % [_passed, _total])
	quit(0 if _passed == _total else 1)
