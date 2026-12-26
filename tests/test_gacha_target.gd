extends SceneTree

# (2026-12-19) docs/GACHA.md: nhân vật mục tiêu (50%, trượt thì lần sau chắc chắn), lịch sử 50 lượt,
# Tinh Hồn dư đổi Tinh Vẫn, đổi vàng lấy Tinh Vẫn có giới hạn mỗi ngày; lưu/tải; giao diện.
const TARGET := &"gacha_char_02"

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
	var wallet := root.get_node("WalletManager")
	var gacha := root.get_node("GachaManager")
	var base := root.get_node("BaseManager")

	# Mục tiêu: ra nhân vật thì đúng mục tiêu, hoặc trượt và lần sau chắc chắn đúng.
	_check(gacha.get_target() == &"" and not gacha.set_target(&"khong_co"), "Mặc định không có mục tiêu; mã sai không chọn được")
	_check(gacha.set_target(TARGET) and gacha.get_target() == TARGET, "Chọn Tiểu Mộng làm mục tiêu")
	gacha.set("_seed", "test_gacha_target") # cố định kết quả để mục đếm tỉ lệ không lúc qua lúc trượt
	wallet.add_tinh_van(10 * 400)
	var characters: Array = []
	var excess_seen := false
	for i in 40:
		for entry in gacha.pull(10)["results"]:
			if entry["type"] == "character":
				characters.append(entry["character_id"])
				excess_seen = excess_seen or int(entry.get("tinh_van", 0)) == 25
	var follows_rule := true
	var target_count := 0
	for i in characters.size():
		if characters[i] == TARGET:
			target_count += 1
		elif i + 1 < characters.size() and characters[i + 1] != TARGET:
			follows_rule = false
	_check(characters.size() >= 10, "400 lượt ra ít nhất 10 nhân vật (%d)" % characters.size())
	_check(follows_rule, "Trượt mục tiêu thì lần ra nhân vật kế tiếp luôn đúng mục tiêu")
	_check(target_count * 2 >= characters.size(), "Ít nhất một nửa là mục tiêu (%d/%d)" % [target_count, characters.size()])
	_check(not characters.is_empty() and characters.any(func(c): return c != TARGET), "Vẫn có lúc trượt ra người khác")

	# Tinh Hồn dư: Tiểu Mộng đã có Tinh Hồn đủ 5 bậc thì trùng thêm đổi 25 Tinh Vẫn.
	var souls_ok: bool = gacha.get_rank(TARGET) + gacha.get_souls(TARGET) <= gacha.MAX_RANK
	_check(souls_ok, "Tinh Hồn + bậc không vượt 5 (%d + %d)" % [gacha.get_rank(TARGET), gacha.get_souls(TARGET)])
	_check(excess_seen, "Có lần trùng dư được đổi thành 25 Tinh Vẫn")
	# Kiểm thẳng: đủ Tinh Hồn cho 5 bậc thì lần trùng tới đổi 25 Tinh Vẫn, không cộng Tinh Hồn.
	gacha.get("_roster")[TARGET] = {"rank": 1, "souls": 4}
	gacha.set("_target_guaranteed", true)
	var tinh_van_before := int(wallet.get_tinh_van())
	var excess: Dictionary = gacha._grant_character(RandomNumberGenerator.new())
	_check(excess["character_id"] == TARGET and int(excess["tinh_van"]) == 25 and gacha.get_souls(TARGET) == 4 and int(wallet.get_tinh_van()) == tinh_van_before + 25, "Bậc 1 + 4 Tinh Hồn: trùng thêm đổi 25 Tinh Vẫn")

	# Lịch sử: giữ 50 lượt gần nhất.
	var history: Array = gacha.get_history()
	_check(history.size() == 50 and int(gacha.get_total_pulls()) == 400, "Lịch sử giữ 50 lượt gần nhất")
	var last_pull: Array = gacha.pull(1)["results"] if int(wallet.get_tinh_van()) >= 10 else []
	if last_pull.is_empty():
		wallet.add_tinh_van(10)
		last_pull = gacha.pull(1)["results"]
	_check(gacha.get_history().size() == 50 and gacha.get_history()[-1]["type"] == last_pull[0]["type"], "Lượt mới nhất ở cuối lịch sử")

	# Lưu/tải (qua JSON như file save) giữ mục tiêu, lịch sử, số đã đổi.
	var snapshot: Dictionary = JSON.parse_string(JSON.stringify(gacha.to_dict()))
	var guaranteed: bool = gacha.is_target_guaranteed()
	gacha.set_target(&"")
	_check(gacha.load_from_dict(snapshot) and gacha.get_target() == TARGET and gacha.is_target_guaranteed() == guaranteed, "Tải lại giữ mục tiêu và trạng thái chắc chắn")
	_check(gacha.get_history().size() == 50 and gacha.get_history()[-1]["type"] == last_pull[0]["type"], "Tải lại giữ lịch sử")
	var old_snapshot := snapshot.duplicate(true)
	for key in ["target", "target_guaranteed", "history", "exchange_day", "exchanged_today"]:
		old_snapshot.erase(key)
	_check(gacha.load_from_dict(old_snapshot) and gacha.get_target() == &"" and gacha.get_history().is_empty(), "Save cũ: không mục tiêu, lịch sử trống")

	# Đổi vàng: 200 vàng -> 10 Tinh Vẫn, tối đa 20 mỗi ngày.
	_empty(wallet)
	_check(gacha.exchange_gold().contains("vàng") and int(wallet.get_tinh_van()) == 0, "Thiếu vàng thì không đổi")
	wallet.add_gold(2000)
	for i in 5:
		gacha.exchange_gold()
	_check(int(wallet.get_tinh_van()) == 20 and int(wallet.get_gold()) == 1600 and gacha.get_exchange_left() == 0, "Bấm 5 lần chỉ đổi được 2: 20 Tinh Vẫn, tốn 400 vàng")
	_check(gacha.exchange_gold().contains("20") and int(wallet.get_tinh_van()) == 20, "Hết giới hạn ngày thì không đổi thêm")
	var day_snapshot: Dictionary = gacha.to_dict()
	base.shop_day_offset = 1
	_check(gacha.get_exchange_left() == 20 and gacha.exchange_gold() == "" and int(wallet.get_tinh_van()) == 30, "Sang ngày mới đổi lại được")
	base.shop_day_offset = 0
	gacha.load_from_dict(day_snapshot)
	_check(gacha.get_exchange_left() == 0, "Tải lại giữ số đã đổi hôm nay")

	# Giao diện (phím T).
	var ui: Node = scene.get_node("GachaUI")
	ui.set_gacha_visible(true)
	await process_frame
	var target_button := ui.find_child("Target_gacha_char_03", true, false) as Button
	_check(target_button != null and ui.find_child("HistoryButton", true, false) != null and ui.find_child("ExchangeButton", true, false) != null, "Bảng có nút Mục tiêu, Lịch sử, Đổi Tinh Vẫn")
	if target_button:
		target_button.pressed.emit()
	await process_frame
	_check(gacha.get_target() == &"gacha_char_03" and str(ui.get("_pity_label").text).contains("Mục tiêu"), "Bấm Mục tiêu đổi mục tiêu, dòng bảo hiểm ghi mục tiêu")
	wallet.add_tinh_van(10)
	wallet.add_tinh_van(10)
	ui.pull_and_show(1)
	var held := int(wallet.get_tinh_van())
	var first_card: Node = ui.get_cards()[0]
	var pull_button: Button = ui.get("_pull_one_button")
	_check(ui.has_unopened() and pull_button.disabled and (ui.find_child("HistoryButton", true, false) as Button).disabled, "Chưa mở ô thì nút Quay, Lịch sử tắt")
	ui.pull_and_show(1)
	ui.show_banner(true)
	_check(int(wallet.get_tinh_van()) == held and ui.get_cards() == [first_card], "Chưa mở ô thì không quay tiếp, không mất Tinh Vẫn, ô còn nguyên")
	ui.open_all()
	await create_timer(1.0).timeout
	while ui.is_revealing():
		ui.get("_reveal").close()
		await process_frame
	await process_frame
	_check(not ui.has_unopened() and not pull_button.disabled, "Mở hết thì quay tiếp được")
	wallet.spend_tinh_van(10)
	ui.show_history()
	await process_frame
	_check(ui.get("_results_list").get_child_count() == 1, "Lịch sử hiện lượt vừa quay")
	_check((ui.find_child("ExchangeButton", true, false) as Button).disabled, "Hết lượt đổi hôm nay thì nút Đổi tắt")
	ui.set_gacha_visible(false)

	# Vòng đặc biệt: khóa ai ra đúng người đó, không khóa thì ra cả hai; không đụng trạng thái vòng thường.
	var normal_state: bool = gacha.is_target_guaranteed()
	var picks := {}
	for special_id in [&"gacha_special_01", &"gacha_special_02", &""]:
		gacha.set_target(special_id, true)
		var seen := {}
		for i in 300:
			var rng := RandomNumberGenerator.new()
			rng.seed = i * 7919
			seen[gacha._pick_character(rng, true)] = true
		picks[special_id] = seen.keys()
	_check(picks[&"gacha_special_01"] == [&"gacha_special_01"] and picks[&"gacha_special_02"] == [&"gacha_special_02"], "Vòng đặc biệt: khóa ai thì 300 lần đều ra người đó")
	_check(picks[&""].size() == 2 and gacha.is_target_guaranteed() == normal_state, "Vòng đặc biệt không khóa thì ra cả hai; vòng thường giữ nguyên trạng thái")

	print("Gacha target checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)

func _empty(wallet: Node) -> void:
	if int(wallet.get_tinh_van()) > 0:
		wallet.spend_tinh_van(int(wallet.get_tinh_van()))
	if int(wallet.get_gold()) > 0:
		wallet.spend_gold(int(wallet.get_gold()))

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: " + description)
	else:
		printerr("FAIL: " + description)
