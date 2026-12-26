extends SceneTree
# (2026-12-26) Mỗi lúc một bảng, màn Kho kín màn, chọn số lượng, dùng đồ trong Kho.
const CAMP := Vector2(944, 650)
var _pass := 0
var _total := 0
func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, text: String) -> void:
	_total += 1
	if ok: _pass += 1
	print(("PASS: " if ok else "FAIL: ") + text)

func _key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		root.push_input(event)
	await process_frame
	await process_frame

func _empty(bag: Node) -> void:
	for slot in bag.get_all_slots():
		if slot["item_id"] != &"": bag.remove_item(slot["item_id"], slot["amount"])

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 5: await process_frame
	var title := scene.get_node_or_null("TitleMenu")
	if title: title.queue_free()
	paused = false
	await process_frame
	for enemy in get_nodes_in_group("enemies"): enemy.process_mode = Node.PROCESS_MODE_DISABLED
	var base := root.get_node("BaseManager")
	var bag := root.get_node("InventoryManager")
	var wallet := root.get_node("WalletManager")
	var party := root.get_node("PartyManager")
	var craft := root.get_node("CraftingManager")
	var player: Node2D = scene.get_node("Player")
	var inventory_ui := scene.get_node("InventoryUI")
	var journal := scene.get_node("QuestJournal")
	var party_ui: Node = scene.find_child("PartyUI", true, false)
	var character_ui: Node = scene.find_child("CharacterUI", true, false)
	var library := scene.get_node("TacticsLibrary")
	var gacha_ui := scene.get_node("GachaUI")
	var minimap := scene.get_node("Minimap")
	var crafting_ui := scene.get_node("CraftingUI")
	base.unlock_base_for_debug()
	player.global_position = CAMP
	_empty(bag)

	var panels := {
		KEY_B: func() -> bool: return inventory_ui.visible,
		KEY_J: func() -> bool: return journal.visible,
		KEY_P: func() -> bool: return party_ui.is_open(),
		KEY_C: func() -> bool: return character_ui.is_open(),
		KEY_H: func() -> bool: return library.visible,
		KEY_T: func() -> bool: return gacha_ui.visible,
		KEY_M: func() -> bool: return minimap.is_world_map_open(),
		KEY_G: func() -> bool: return base.is_build_mode,
	}
	var count_open := func() -> int:
		var open := 0
		for code in panels:
			if panels[code].call(): open += 1
		return open
	for first in panels:
		await _key(first)
		var opened: bool = panels[first].call()
		var alone := true
		for second in panels:
			if second == first: continue
			await _key(second)
			if count_open.call() != 1 or not panels[first].call():
				alone = false
				print("  chồng bảng: ", OS.get_keycode_string(first), " rồi ", OS.get_keycode_string(second))
		_check(opened and alone, "%s mở thì phím bảng khác không chạy" % OS.get_keycode_string(first))
		await _key(first)
		var closed: bool = count_open.call() == 0
		await _key(first)
		await _key(KEY_ESCAPE)
		_check(closed and count_open.call() == 0 and not paused, "%s đóng bằng chính phím đó và bằng Esc" % OS.get_keycode_string(first))

	# Kho
	base._enter_build_mode()
	bag.add_item(&"wooden_plank", 60); bag.add_item(&"processed_stone", 60)
	var cell := Vector2i(52, 34)
	bag.add_item(&"wood", 90); bag.add_item(&"stone", 90); bag.add_item(&"basic_building_kit", 5)
	_check(base.place_building(&"storage", cell), "Đặt được Kho")
	base._exit_build_mode()
	_empty(bag)
	var storage: Node2D = get_nodes_in_group("placed_buildings").filter(func(b): return b.building_type_id == &"storage")[0]
	player.global_position = storage.global_position + Vector2(0, 40)
	bag.add_item(&"wood", 30); bag.add_item(&"weapon_sword_1", 1); bag.add_item(&"exp_potion", 3); bag.add_item(&"herb", 12)
	_check(base.open_storage_interaction(storage.instance_id), "Mở Kho")
	for code in panels:
		await _key(code)
	_check(count_open.call() == 0 and base.is_storage_interaction_open, "Đang mở Kho thì phím bảng khác không chạy")
	var frame: Control = base._storage_panel
	_check(frame.size.x >= root.get_visible_rect().size.x - 10 and frame.size.y <= root.get_visible_rect().size.y, "Màn Kho kín màn, không tràn")
	base.stash_all_materials()
	_check(bag.get_item_count(&"wood") == 0 and bag.get_item_count(&"herb") == 0 and base.count_in_storages(&"wood") == 30, "Cất hết nguyên liệu")
	_check(bag.get_item_count(&"weapon_sword_1") == 1 and bag.get_item_count(&"exp_potion") == 3, "Giữ lại vũ khí và bình kinh nghiệm")
	base.transfer_whole_slot(&"storage", 0)
	_check(bag.get_item_count(&"wood") == 30 and base.count_in_storages(&"wood") == 0, "Bấm đúp chuyển cả ô ra túi")
	await create_timer(0.3).timeout
	base.stash_all_materials()
	await _key(KEY_ESCAPE)
	_check(not base.is_storage_interaction_open, "Esc đóng Kho")

	# Đồ trong Kho
	bag.add_item(&"wood", 5)
	_check(base.count_available(&"wood") == 35, "Trong Trại tính cả túi và Kho")
	_check(craft.max_craftable(&"wooden_plank") == 11 and craft.craft(&"wooden_plank", 10), "Chế 10 lần một lúc bằng đồ trong Kho")
	_check(bag.get_item_count(&"wood") == 0 and base.count_in_storages(&"wood") == 5 and bag.get_item_count(&"wooden_plank") == 20, "Trừ túi trước, thiếu mới lấy Kho")
	_check(not base.take_available({&"wood": 2, &"herb": 99}) and base.count_available(&"wood") == 5, "Thiếu một món thì không trừ gì")
	player.global_position = CAMP + Vector2(3000, 0)
	_check(base.count_available(&"wood") == 0 and not craft.can_craft(&"wooden_plank"), "Ngoài Trại chỉ dùng đồ trong túi")
	player.global_position = storage.global_position + Vector2(0, 40)

	# Bàn chế tạo
	crafting_ui.open_station()
	crafting_ui._select_recipe(&"wooden_plank")
	for code in panels:
		await _key(code)
	_check(count_open.call() == 0 and crafting_ui.visible, "Đang mở bàn chế tạo thì phím bảng khác không chạy")
	crafting_ui._select_recipe(&"weapon_sword_1")
	_check(not crafting_ui.amount_row.visible, "Vũ khí làm từng cái")
	bag.add_item(&"wood", 7)
	crafting_ui._select_recipe(&"wooden_plank")
	crafting_ui.amount_spin.value = crafting_ui.amount_spin.max_value
	_check(crafting_ui.amount_row.visible and int(crafting_ui.amount_spin.value) == 4 and "x4" in crafting_ui.craft_btn.text, "Nút Hết ở bàn chế tạo là số nhiều nhất làm được")
	crafting_ui._on_craft_pressed()
	_check(bag.get_item_count(&"wooden_plank") == 28, "Chế đúng số đã chọn")
	crafting_ui.set_crafting_visible(false)

	# Bình kinh nghiệm
	var hero: StringName = party.PROTAGONIST_ID
	bag.add_item(&"exp_potion", 200)
	var most: int = party.max_exp_potions(hero)
	party.use_exp_potion(hero, 9999)
	_check(party.get_level(hero) == party.MAX_LEVEL and bag.get_item_count(&"exp_potion") == 203 - most, "Dùng nhiều bình một lúc, dừng ở cấp tối đa (%d bình)" % most)

	# Cửa hàng: Hết
	var shop: Node = base.get_node("ShopPanel")
	_empty(bag)
	wallet.set("_gold", 0)
	wallet.add_gold(1000)
	shop.visible = true
	shop.set_selling(false)
	var on_sale: StringName = base.get_shop_stock().keys()[0] # hàng đổi theo ngày: chọn món đang bày
	shop.select_item(on_sale)
	var amount: int = shop.max_amount()
	var unit: int = shop._unit_price(on_sale)
	_check(amount >= 1 and amount * unit <= wallet.get_gold(), "Nút Hết khi mua không vượt số vàng (%d món)" % amount)
	shop.visible = false
	# Giới thiệu, cây kỹ năng
	character_ui.open(hero, 5)
	var intro: Label = character_ui._left.find_child("IntroText", true, false)
	_check(intro != null and not intro.text.is_empty() and character_ui._tab_buttons.size() == 6, "Tab Giới thiệu có chữ")
	_check(character_ui.get_intro(&"khong_co") == "Chưa có thông tin.", "Chưa ghi nội dung thì hiện Chưa có thông tin")
	character_ui.select_tab(4)
	_check(is_equal_approx(character_ui.TREE_COLUMN_X[1], character_ui._art.position.x + character_ui._art.size.x / 2.0 + 1.0), "Nhánh giữa nằm giữa ảnh nhân vật")
	character_ui.close()
	# Vàng từ quặng
	wallet.load_from_dict({"gold": 0, "tinh_van": 0})
	_check(base.earn_ore_gold(50) == 500 and base.earn_ore_gold(50) == 100 and base.earn_ore_gold(5) == 0 and wallet.get_gold() == 600, "Vàng từ quặng tối đa 600 mỗi ngày")
	print("Panel checks: %d/%d passed" % [_pass, _total])
	quit(0 if _pass == _total else 1)
