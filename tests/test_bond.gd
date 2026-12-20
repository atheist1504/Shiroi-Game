extends SceneTree

# (2026-12-20) Độ thân thiết: nhân vật triệu hồi trong đội tích giờ game; mốc 10/30/60/100/150 phút,
# mỗi cấp +5 Tinh Vẫn; người ngoài đội và nhân vật chính không tích; tua giờ không cộng vọt; lưu/tải.
const MEMBER := &"gacha_char_02"
const OUTSIDE := &"gacha_char_04"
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
	scene.get_node("Player").process_mode = Node.PROCESS_MODE_DISABLED
	var party := root.get_node("PartyManager")
	var wallet := root.get_node("WalletManager")
	var clock := root.get_node("WorldClock")
	root.get_node("GachaManager").debug_unlock_all()
	party.add_member(MEMBER)
	_check(MEMBER in party.get_party() and not OUTSIDE in party.get_party(), "Đội có Tiểu Mộng, Thợ mỏ ở ngoài")
	_check(party.get_bond_level(MEMBER) == 0 and party.get_bond_text(MEMBER) == "0/10 phút", "Mới vào đội: cấp 0, tiến độ 0/10 phút")

	var before_member: float = party.get_bond_seconds(MEMBER)
	party.call("_tick_bond")
	clock.advance(3.0)
	party.call("_tick_bond")
	_check(is_equal_approx(party.get_bond_seconds(MEMBER) - before_member, 3.0), "3 giây giờ game trong đội: +3")
	_check(party.get_bond_seconds(OUTSIDE) == 0.0 and party.get_bond_seconds(party.PROTAGONIST_ID) == 0.0, "Người ngoài đội và nhân vật chính không tích")
	clock.advance(1000.0)
	party.call("_tick_bond")
	_check(is_equal_approx(party.get_bond_seconds(MEMBER) - before_member, 8.0), "Tua 1000 giây chỉ cộng tối đa 5")

	var tinh_van: int = int(wallet.get_tinh_van())
	party.add_bond(MEMBER, 600.0)
	_check(party.get_bond_level(MEMBER) == 1 and int(wallet.get_tinh_van()) == tinh_van + 5, "Đủ 10 phút: cấp 1, +5 Tinh Vẫn")
	party.add_bond(MEMBER, 3000.0)
	_check(party.get_bond_level(MEMBER) == 3 and int(wallet.get_tinh_van()) == tinh_van + 15, "Vượt 2 mốc một lúc: cấp 3, thưởng đủ 2 lần")
	party.add_bond(MEMBER, 99999.0)
	_check(party.get_bond_level(MEMBER) == 5 and party.get_bond_text(MEMBER) == "tối đa" and int(wallet.get_tinh_van()) == tinh_van + 25, "Tối đa cấp 5, tổng +25 Tinh Vẫn")
	party.add_bond(party.PROTAGONIST_ID, 600.0)
	_check(party.get_bond_level(party.PROTAGONIST_ID) == 0, "Nhân vật chính không có thân thiết")

	var saved: Dictionary = party.to_dict()
	_check(party.is_valid_snapshot(saved), "Save có thân thiết hợp lệ")
	party.add_bond(OUTSIDE, 700.0)
	party.load_from_dict(saved)
	_check(party.get_bond_level(MEMBER) == 5 and party.get_bond_seconds(OUTSIDE) == 0.0, "Tải lại giữ đúng thân thiết")
	var old_save: Dictionary = saved.duplicate(true)
	old_save.erase("bond")
	_check(party.load_from_dict(old_save) and party.get_bond_seconds(MEMBER) == 0.0, "Save cũ không có thân thiết: mọi người 0")
	var bad: Dictionary = saved.duplicate(true)
	bad["bond"] = {str(MEMBER): -5}
	_check(not party.is_valid_snapshot(bad), "Save thân thiết âm bị từ chối")
	_finish()

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: ", description)
	else:
		print("FAIL: ", description)

func _finish() -> void:
	print("Bond checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)
