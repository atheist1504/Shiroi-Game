extends SceneTree

# (2026-12-25) Máu hiện tại không được vượt máu tối đa, cả giá trị lẫn chữ trên thẻ nhân vật
# (trước đây 97,2 máu hiện thành 98/97).
var _passed := 0
var _total := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	var party := root.get_node("PartyManager")
	var ui := scene.get_node("PartyUI")
	root.get_node("GachaManager").debug_unlock_all()

	_check(ui._health_text({"hp": 97.2, "max_hp": 97.2}) == "97/97", "Đầy máu lẻ hiện 97/97")
	_check(ui._health_text({"hp": 0.4, "max_hp": 97.2}) == "1/97", "Còn chút máu vẫn hiện 1, không hiện 0")
	_check(ui._health_text({"hp": 50.0, "max_hp": 100.0}) == "50/100", "Máu giữa chừng hiện đúng")

	var ids: Array[StringName] = [party.PROTAGONIST_ID]
	for character in root.get_node("GachaManager").get_characters():
		ids.append(character["id"])
	for id in ids:
		var bad := ""
		while true:
			var status: Dictionary = party.get_member_status(id)
			var parts: PackedStringArray = ui._health_text(status).split("/")
			if float(status["hp"]) > float(status["max_hp"]) + 0.001 or parts[0] != parts[1]:
				bad += " cấp %d: %s" % [party.get_level(id), ui._health_text(status)]
			if party.get_level(id) >= party.MAX_LEVEL:
				break
			party._add_xp(id, party.xp_to_next(party.get_level(id)))
		_check(bad.is_empty(), "%s: đầy máu đúng ở mọi cấp 1-20%s" % [id, bad])

	# Đổi qua lại giữa người máu nhiều và máu ít.
	var player := get_first_node_in_group("player")
	party.add_member(&"gacha_char_05")
	party.add_member(&"gacha_char_02")
	var over := false
	for slot in [1, 2, 0, 2, 1, 0]:
		party._switch_cooldown = 0.0
		party.try_switch(slot)
		await process_frame
		over = over or party.get_active_slot() != slot or float(player.current_health) > float(player.max_health)
	_check(not over, "Đổi người không làm máu vượt mức tối đa")
	print("Health display checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: " + description)
	else:
		printerr("FAIL: " + description)
