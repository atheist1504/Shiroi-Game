extends SceneTree

# Bảng cân bằng vàng (2026-12-20): tính lại các con số trong docs/KINH_TE.md mục
# "Bảng thu nhập vàng và chi phí" từ hằng số trong code, để tài liệu không lệch với game.
var _passed := 0
var _total := 0

const WALLET := preload("res://scripts/wallet_manager.gd")
const DAY_NIGHT := preload("res://scripts/day_night.gd")
const BASE := preload("res://scripts/base_manager.gd")
const GACHA := preload("res://scripts/gacha_manager.gd")
const PARTY := preload("res://scripts/party_manager.gd")
const RESOURCE := preload("res://scripts/resource_node.gd")
const HAUL_TRIP_SECONDS := 60.0 # giả định thời gian một chuyến chở đi + về

func _initialize() -> void:
	var day_fraction: float = 1.0 - (DAY_NIGHT.DAWN_AT - DAY_NIGHT.NIGHT_AT)
	_check(is_equal_approx(day_fraction, 0.7), "Ban ngày (người làm) chiếm 70% thời gian")

	# Trạm Mỏ vàng cấp 1: quặng/giờ (chưa trừ thời gian chở), mỗi quặng giao về = GOLD_PER_ORE vàng.
	var per_unit: float = BaseBuilding.STATION_SECONDS_PER_UNIT * float(BaseBuilding.STATION_SLOWDOWN[&"gold_mine"])
	var ore := func(level: int, hired: int) -> float:
		return 3600.0 * (day_fraction * (level + hired) + (1.0 - day_fraction) * level) / per_unit
	_check(roundi(ore.call(1, 1) * WALLET.GOLD_PER_ORE) == 680, "Mỏ vàng cấp 1, 1 NPC: ~680 vàng/giờ (2026-12-21 chậm gấp 3)")
	_check(roundi(ore.call(1, 3) * WALLET.GOLD_PER_ORE) == 1240, "Mỏ vàng cấp 1, 3 NPC: ~1240 vàng/giờ")
	var extra_per_hour: float = 3600.0 * day_fraction / per_unit * WALLET.GOLD_PER_ORE
	var payback_minutes: float = BASE.STATION_HIRE_GOLD / extra_per_hour * 60.0
	_check(is_equal_approx(snappedf(payback_minutes, 0.1), 10.7), "Thuê 1 NPC ở Mỏ vàng hoàn vốn ~10,7 phút")
	# Trạm ngừng sinh khi đang chở: 30 quặng mỗi lần đầy, cộng một chuyến.
	var day_rate: float = 4.0 / per_unit
	var fill: float = BaseBuilding.STATION_CAPACITY / day_rate
	var ratio: float = fill / (fill + HAUL_TRIP_SECONDS)
	_check(is_equal_approx(snappedf(ratio, 0.01), 0.92), "Trừ thời gian chở (60 s/chuyến) còn ~92%")

	# Tự đào quặng vàng: 5 điểm x 2 quặng; khai thác liên tục thì độ cạn cân bằng ở một lần mỗi 300 s.
	var steady_interval: float = maxf(float(RESOURCE.DEFAULT_RESPAWN_SECONDS[&"gold_ore"]), RESOURCE.STRAIN_DECAY_SECONDS)
	var self_mined: float = 5.0 * 2.0 * WALLET.GOLD_PER_ORE * 3600.0 / steady_interval
	_check(roundi(self_mined) == 1200, "Tự đào 5 điểm quặng vàng liên tục: tối đa ~1200 vàng/giờ")

	# Chi phí quy ra vàng theo giá mua ở Cửa hàng.
	var price: Dictionary = BASE.SHOP_PRICES
	var station_cost: int = 4 * int(price[&"wooden_plank"]) + 2 * int(price[&"processed_stone"])
	_check(station_cost == 130, "Xây một trạm/Kho chứa ~130 vàng nguyên liệu")
	var up2: Dictionary = BASE.UPGRADE_COST_STANDARD[2]
	var up3: Dictionary = BASE.UPGRADE_COST_STANDARD[3]
	_check(_worth(up2, price) == 295 and _worth(up3, price) == 660, "Nâng cấp 2 ~295, cấp 3 ~660 vàng (gồm nguyên liệu)")
	var refine_gold := 0
	var refine_iron := 0
	for step in range(1, PARTY.REFINE_MAX + 1):
		refine_gold += PARTY.REFINE_GOLD_PER_STEP * step
		refine_iron += PARTY.REFINE_IRON_PER_STEP * step
	_check(refine_gold == 600 and refine_iron == 45, "Rèn +1..+5: 600 vàng + 45 quặng sắt")
	_check(GACHA.COST_PER_PULL * GACHA.EXCHANGE_GOLD_PER == 200, "Một lượt triệu hồi đổi bằng vàng = 200 vàng")
	_check(GACHA.EXCHANGE_DAILY_MAX * GACHA.EXCHANGE_GOLD_PER == 1000, "Đổi vàng lấy Tinh Vẫn tối đa 1000 vàng mỗi ngày")
	print("%d/%d PASS" % [_passed, _total])
	quit(0 if _passed == _total else 1)

func _worth(cost: Dictionary, price: Dictionary) -> int:
	var total := int(cost.get("gold", 0))
	for item in cost.get("items", {}):
		total += int(cost["items"][item]) * int(price[StringName(item)])
	return total

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: " + description)
	else:
		printerr("FAIL: " + description)
