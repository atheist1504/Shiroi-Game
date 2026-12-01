extends SceneTree

# (2026-12-01) Nhấn F một lần nhặt hết đồ rơi quanh người chơi.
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
