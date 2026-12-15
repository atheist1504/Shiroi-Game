extends SceneTree

# (2026-12-01, sửa 2026-12-08) Nhấn F một lần nhặt hết đồ rơi quanh người chơi.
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
	var inventory: Node = root.get_node("InventoryManager")
	var player: Node2D = scene.get_node("Player")
	for node in get_nodes_in_group("pickup_items"):
		node.queue_free()
	await process_frame
	inventory.load_from_dict({})

	var base := player.global_position
	var near_a := _spawn(&"slime_gel", 2, base + Vector2(10, 0))
	var near_b := _spawn(&"slime_gel", 1, base + Vector2(-40, 30))
	var near_c := _spawn(&"wolf_fang", 1, base + Vector2(0, 80))
	var far := _spawn(&"herb", 1, base + Vector2(200, 0))
	await process_frame

	near_a.call("pickup_all_nearby")
	_check(inventory.get_item_count(&"slime_gel") == 3 and inventory.get_item_count(&"wolf_fang") == 1, "Một lần F nhặt cả 3 món trong vùng")
	_check(inventory.get_item_count(&"herb") == 0 and not far.get("is_being_picked"), "Món ở xa ngoài vùng không bị nhặt")
	_check(near_b.get("is_being_picked") and near_c.get("is_being_picked"), "Các món đã nhặt biến mất")

	# Túi đầy: nhặt phần vừa, phần còn lại nằm lại.
	inventory.load_from_dict({})
	for i in inventory.MAX_SLOTS - 1:
		inventory.add_item(&"stone", 99)
	var fit := _spawn(&"wood", 1, base + Vector2(5, 0))
	var left := _spawn(&"herb", 1, base + Vector2(-5, 0))
	await process_frame
	fit.call("pickup_all_nearby")
	_check(inventory.get_item_count(&"wood") + inventory.get_item_count(&"herb") == 1, "Túi còn 1 ô thì chỉ nhặt 1 món")
	_check(bool(fit.get("is_being_picked")) != bool(left.get("is_being_picked")), "Món không vừa túi vẫn nằm trên đất")

	# (2026-12-08) Nhãn đồ rơi kiểu Diablo: tô màu theo loại, xếp danh sách không đè nhau.
	inventory.load_from_dict({})
	var notif: Node = root.get_node("NotificationManager")
	var vbox: VBoxContainer = notif.get("_vbox")
	var feed: VBoxContainer = notif.get("_pickup_vbox")
	for child in vbox.get_children():
		child.free()
	for child in feed.get_children():
		child.free()
	(notif.get("_pickup_queue") as Array).clear()
	for node in get_nodes_in_group("pickup_items"):
		node.free() # bỏ món còn sót ở phần túi đầy
	var first := _spawn(&"wood", 4, base + Vector2(5, 0))
	var pile: Array[Node2D] = [first]
	pile.append(_spawn(&"stone", 2, base + Vector2(-5, 0)))
	pile.append(_spawn(&"herb", 1, base + Vector2(0, 5)))
	pile.append(_spawn(&"slime_gel", 3, base + Vector2(0, -5)))
	var extra_wood := _spawn(&"wood", 3, base + Vector2(8, 4))
	var far_label := _spawn(&"iron_ore", 1, base + Vector2(300, 0))
	for i in 3:
		await physics_frame
	await process_frame
	await process_frame
	var rects: Array[Rect2] = []
	var all_shown := true
	var f_hints := 0
	for p in pile:
		var lbl: Label = p.get_node("PromptLabel")
		all_shown = all_shown and lbl.visible
		rects.append(Rect2(lbl.global_position, lbl.size))
		if lbl.text.begins_with("[F]"):
			f_hints += 1
	var overlap := false
	for i in rects.size():
		for j in range(i + 1, rects.size()):
			overlap = overlap or rects[i].intersects(rects[j])
	_check(all_shown and not overlap, "4 món chồng nhau hiện 4 nhãn không đè nhau: %s" % str(rects))
	var sprite: Sprite2D = player.get_node("Sprite2D")
	var body: Rect2 = sprite.global_transform * sprite.get_rect()
	var on_body := false
	for r in rects:
		on_body = on_body or r.intersects(body)
	_check(not on_body, "Không nhãn nào đè lên hình nhân vật %s" % str(body))
	_check(f_hints == 1, "Chỉ một nhãn mang gợi ý [F] (được %d)" % f_hints)
	_check(not (far_label.get_node("PromptLabel") as Label).visible, "Món ở xa không hiện nhãn")
	var wood_labels: Array = []
	for p in [first, extra_wood]:
		var lbl: Label = p.get_node("PromptLabel")
		if lbl.visible:
			wood_labels.append(lbl.text)
	_check(wood_labels.size() == 1 and str(wood_labels[0]).ends_with("Gỗ x7"), "2 đống Gỗ gộp một nhãn Gỗ x7: %s" % str(wood_labels))
	var wood_color: Color = (first.get_node("PromptLabel") as Label).get_theme_color("font_color")
	var herb_color: Color = (pile[2].get_node("PromptLabel") as Label).get_theme_color("font_color")
	var gel_color: Color = (pile[3].get_node("PromptLabel") as Label).get_theme_color("font_color")
	_check(wood_color != herb_color and herb_color != gel_color and wood_color != gel_color, "Nhãn tô màu khác nhau theo loại")

	# Nhặt 4 loại: mỗi loại một dòng riêng ở cột nhặt đồ, nhảy lần lượt; không chiếm ô thông báo chung.
	first.call("pickup_all_nearby")
	# Chờ theo giây (dòng nhảy cách nhau PICKUP_STAGGER); headless chạy khung hình
	# nhanh hơn 60/s nên đếm khung không đủ thời gian. Dòng sống 2,5s nên 0,8s vẫn còn đủ.
	await create_timer(0.8).timeout
	var texts: Array = []
	for child in feed.get_children():
		if not child.is_queued_for_deletion():
			var row := child.get_child(0)
			texts.append((row.get_child(row.get_child_count() - 1) as Label).text)
	_check(texts.size() == 4 and str(texts).contains("Gỗ x7") and str(texts).contains("Gel Slime x3"), "Nhặt 4 loại hiện 4 dòng riêng: %s" % str(texts))
	_check(vbox.get_child_count() == 0, "Dòng nhặt đồ không đẩy thông báo chung")

	# Nhiều thông báo liền nhau trong cùng khung hình vẫn giữ đủ 3 cái mới nhất.
	for i in 5:
		notif.call("show_info", "Thông báo thử %d" % i)
	var alive := 0
	for child in vbox.get_children():
		if not child.is_queued_for_deletion():
			alive += 1
	_check(alive == 3, "5 thông báo liền nhau còn đúng 3 (được %d)" % alive)

	print("Pickup-all checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)

func _spawn(item_id: StringName, amount: int, at: Vector2) -> Node2D:
	var pickup: Node2D = (load("res://scenes/pickup_item.tscn") as PackedScene).instantiate()
	pickup.set("item_id", item_id)
	pickup.set("amount", amount)
	current_scene.add_child(pickup)
	pickup.global_position = at
	return pickup

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: " + description)
	else:
		printerr("FAIL: " + description)
