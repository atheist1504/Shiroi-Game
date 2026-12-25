extends SceneTree

# (2026-12-19) Quái vùng đất mới (tây, đông), bản tinh anh, quái đặt sẵn hồi sinh sau 300 giây.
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
	var clock := root.get_node("WorldClock")
	var party := root.get_node("PartyManager")
	var player: Node2D = scene.get_node("Player")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.global_position = Vector2(700, 600)

	var west := []
	var east := []
	for enemy in get_nodes_in_group("enemies"):
		if enemy.get("region_id") == &"west_lands":
			west.append(enemy)
		elif enemy.get("region_id") == &"east_lands":
			east.append(enemy)
		enemy.process_mode = Node.PROCESS_MODE_DISABLED
	_check(west.size() == 8 and east.size() == 10, "Phía tây 8 quái, phía đông 10 quái (mỗi phía thêm một bầy sói)")
	var moss: Node = scene.get_node("WestSlime1")
	var rock: Node = scene.get_node("EastSlime1")
	var elite: Node = scene.get_node("EastSlime6")
	_check(moss.get("enemy_id") == &"slime_moss" and is_equal_approx(moss.get("max_health"), 90.0) and is_equal_approx(moss.get("current_health"), 90.0), "Slime rêu: mã riêng, 90 máu")
	_check(rock.get("enemy_id") == &"slime_rock" and is_equal_approx(rock.get("attack_damage"), 16.0) and rock.get("drop_item_id") == &"iron_ore", "Slime đá: sát thương 16, rơi quặng sắt")
	_check(elite.get("enemy_id") == &"slime_rock_elite" and is_equal_approx(elite.get("max_health"), 520.0) and elite.get("drop_item_id") == &"gold_bar" and is_equal_approx(elite.get("drop_item_chance"), 1.0), "Tinh anh phía đông: 520 máu, chắc chắn rơi Vàng khối")
	var elite_col := elite.get_node("CollisionShape2D") as Node2D
	# (2026-12-19) Mỗi loài một ảnh riêng, khung khác cỡ: so bề ngang hiển thị thật.
	var elite_sprite := elite.get_node("Sprite2D") as Sprite2D
	var rock_sprite := rock.get_node("Sprite2D") as Sprite2D
	_check(elite_col.scale.x > 1.5 and elite_sprite.get_rect().size.x * elite_sprite.scale.x > rock_sprite.get_rect().size.x * rock_sprite.scale.x * 1.4, "Tinh anh to hơn, khung va chạm to theo")
	_check(elite_sprite.texture.resource_path.ends_with("slime_rock_elite.png") and elite_sprite.hframes == 5, "Tinh anh dùng ảnh pixel riêng, 5 khung")
	_check(rock_sprite.texture.resource_path.ends_with("slime_rock.png"), "Slime đá dùng ảnh riêng")
	_check(int(party.ENEMY_XP.get(&"slime_rock_elite", 0)) == 100 and int(party.ENEMY_XP.get(&"slime_moss", 0)) == 15, "Có KN cho loài mới")
	var plain: Node = scene.get_node("Slime1")
	_check(plain.get("enemy_id") == &"slime" and is_equal_approx(plain.get("max_health"), 60.0), "Slime thường không đổi")

	# Hạ tinh anh: rơi Vàng khối.
	elite.process_mode = Node.PROCESS_MODE_INHERIT
	elite.call("take_damage", 99999.0, Vector2.ZERO)
	await process_frame
	await process_frame
	var found_bar := false
	for pickup in get_nodes_in_group("pickup_items"):
		if pickup.get("item_id") == &"gold_bar" and (pickup as Node2D).global_position.distance_to(elite.global_position) < 40.0:
			found_bar = true
	_check(found_bar, "Hạ tinh anh thì rơi Vàng khối")
	_check(bool(elite.get("is_dead")) and float(elite.get("dead_at")) >= 0.0, "Ghi giờ chết")

	# Hồi sinh.
	var home: Vector2 = elite.global_position
	elite.global_position = home + Vector2(30, 0)
	clock.advance(200.0)
	elite.call("_try_respawn")
	_check(bool(elite.get("is_dead")), "Chưa đủ 300 giây thì chưa hồi")
	clock.advance(101.0)
	player.global_position = home + Vector2(100, 0)
	elite.call("_try_respawn")
	_check(bool(elite.get("is_dead")), "Người chơi đứng gần thì chưa hồi")
	player.global_position = Vector2(700, 600)
	elite.call("_try_respawn")
	_check(not bool(elite.get("is_dead")) and is_equal_approx(elite.get("current_health"), 520.0) and (elite as Node2D).global_position == home and (elite as Node2D).visible, "Đủ giờ, người chơi ở xa: hồi đầy máu tại chỗ cũ")
	await physics_frame
	_check(not (elite.get_node("CollisionShape2D") as CollisionShape2D).disabled, "Hồi sinh thì bật lại va chạm")

	# Lưu/tải giờ chết.
	moss.process_mode = Node.PROCESS_MODE_INHERIT
	moss.call("take_damage", 99999.0, Vector2.ZERO)
	moss.process_mode = Node.PROCESS_MODE_DISABLED
	var row: Dictionary = moss.call("get_persistence_data", scene)
	_check(row.has("dead_at") and float(row["dead_at"]) >= 0.0, "Save ghi giờ chết")
	var died_at := float(row["dead_at"])
	moss.call("respawn")
	moss.call("restore_persistence_data", row)
	_check(bool(moss.get("is_dead")) and is_equal_approx(float(moss.get("dead_at")), died_at), "Tải lại giữ giờ chết")
	var old_row := row.duplicate()
	old_row.erase("dead_at")
	moss.call("restore_persistence_data", old_row)
	_check(is_equal_approx(float(moss.get("dead_at")), float(clock.get_time())), "Save cũ không có giờ chết thì tính từ lúc nạp")
	var alive_row := row.duplicate()
	alive_row["is_alive"] = true
	alive_row["current_hp"] = 50.0
	moss.call("restore_persistence_data", alive_row)
	_check(not bool(moss.get("is_dead")) and float(moss.get("dead_at")) < 0.0, "Quái còn sống thì không có giờ chết")

	# Đòn dậm đất của tinh anh: báo trước, trúng trong vòng, né ra ngoài thì trượt.
	var hero_hp := float(player.get("current_health"))
	_check((rock.get("_slam") as Dictionary).is_empty() and not (elite.get("_slam") as Dictionary).is_empty(), "Chỉ tinh anh có đòn dậm đất")
	elite.set("player_ref", player)
	player.global_position = elite.global_position + Vector2(40, 0)
	elite.call("start_slam")
	_check(int(elite.get("current_state")) == 5 and float(elite.get("state_timer")) > 0.5, "Dậm đất có thời gian gồng báo trước")
	elite.call("take_damage", 10.0, Vector2.ZERO)
	_check(int(elite.get("current_state")) == 5, "Bị đánh khi gồng dậm thì không bị ngắt")
	player.set("current_health", 200.0)
	elite.call("_execute_slam")
	_check(float(player.get("current_health")) < 200.0, "Đứng trong vòng thì trúng dậm")
	var after_hit := float(player.get("current_health"))
	player.global_position = elite.global_position + Vector2(120, 0)
	elite.call("_execute_slam")
	_check(is_equal_approx(float(player.get("current_health")), after_hit), "Né ra ngoài vòng thì trượt")
	player.set("current_health", hero_hp)

	# Quái sinh lúc chạy không hồi.
	var spawned := (load("res://slime.tscn") as PackedScene).instantiate()
	spawned.set("is_runtime_spawn", true)
	spawned.process_mode = Node.PROCESS_MODE_DISABLED
	scene.add_child(spawned)
	_check(not bool(spawned.call("can_respawn")) and bool(plain.call("can_respawn")), "Quái sinh lúc chạy không hồi, quái đặt sẵn thì hồi")
	_finish()

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: ", description)
	else:
		print("FAIL: ", description)

func _finish() -> void:
	print("Regional enemy checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)
