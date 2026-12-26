extends Node

# Autoload InventoryManager - Quản lý Túi đồ & Tài nguyên (Bước 17)
signal inventory_changed
signal item_added(item_id: StringName, amount: int)
signal item_removed(item_id: StringName, amount: int)
signal inventory_full(item_id: StringName, excess_amount: int)

const MAX_SLOTS: int = 24
const DEFAULT_MAX_STACK: int = 99
const MANA_POTION_ENERGY: int = 40 # (2026-11-19) Bình mana hồi 40 Năng lượng
const LARGE_POTION_HEAL: int = 80 # (2026-12-20) Bình hồi phục lớn (giả định của Claude)
const HEAL_POTIONS: Dictionary = {&"small_health_potion": 30, &"large_health_potion": LARGE_POTION_HEAL}
const EXP_POTION_XP: int = 50 # (2026-12-01) Bình kinh nghiệm +50 KN
# (2026-12-20, giả định của Claude, docs/KINH_TE.md) Bánh mật hoa: ăn thì "no bụng" FOOD_SECONDS giây giờ game,
# người ra sân hồi thể lực x FED_STAMINA_REGEN và tự hồi FED_HEALTH_REGEN máu/giây (player.gd đọc).
# Ăn khi đang no thì đặt lại đủ thời gian (không cộng dồn). Lưu ở cờ FED_FLAG = giờ WorldClock hết no.
const FOOD_ITEM: StringName = &"honey_cake"
const FOOD_SECONDS: float = 300.0
const FED_STAMINA_REGEN: float = 1.5
const FED_HEALTH_REGEN: float = 1.0
const FED_FLAG: StringName = &"player_fed_until"

# (2026-12-01) Vũ khí: 5 loại x 3 bậc (thương thêm cho Lính canh), mã `weapon_<loại>_<bậc>`. Chi tiết docs/KINH_TE.md.
const WEAPON_TYPE_NAMES: Dictionary = {&"sword": "Kiếm", &"hammer": "Búa", &"bow": "Cung", &"magic": "Gậy phép", &"spear": "Thương"}
const WEAPON_TIER_NAMES: Array[String] = ["Thô", "Tốt", "Tinh Luyện"]
const WEAPON_TIER_BONUS: Array[float] = [3.0, 7.0, 12.0]
const WEAPON_TIER_COLORS: Array[Color] = [Color(0.7, 0.62, 0.52), Color(0.72, 0.85, 0.95), Color(1.0, 0.82, 0.35)]

# Danh mục định nghĩa vật phẩm chuẩn toàn game
var _catalog: Dictionary = {}

# Mảng 24 ô túi đồ, mỗi ô là Dictionary: {"item_id": StringName, "amount": int}
var _slots: Array[Dictionary] = []

# Cờ nạp dữ liệu im lặng (không kích hoạt notification / tín hiệu thừa khi Load)
var _is_loading: bool = false

# Dữ liệu phục vụ kiểm thử Debug túi đồ (Bước 17)
var is_debug_testing: bool = false
var _debug_snapshot: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_init_catalog()
	_init_empty_slots()

# Khởi tạo danh mục 10 vật phẩm chuẩn (5 vật phẩm Bước 17 + 5 vật phẩm Bước 18)
func _init_catalog() -> void:
	var wood_tex: Texture2D = load("res://assets/items/wood.png") as Texture2D
	var stone_tex: Texture2D = load("res://assets/items/stone.png") as Texture2D
	var herb_tex: Texture2D = load("res://assets/items/herb.png") as Texture2D
	var gel_tex: Texture2D = load("res://assets/items/slime_gel.png") as Texture2D
	var crystal_tex: Texture2D = load("res://assets/items/wind_crystal.png") as Texture2D

	var plank_tex: Texture2D = load("res://assets/items/wooden_plank.png") as Texture2D
	var proc_stone_tex: Texture2D = load("res://assets/items/processed_stone.png") as Texture2D
	var potion_tex: Texture2D = load("res://assets/items/small_health_potion.png") as Texture2D
	var essence_tex: Texture2D = load("res://assets/items/wind_essence.png") as Texture2D
	var kit_tex: Texture2D = load("res://assets/items/basic_building_kit.png") as Texture2D

	# Quặng dùng tạm icon đá đổi màu cho tới khi có hình riêng.
	_catalog[&"iron_ore"] = ItemDefinition.new(
		&"iron_ore", "Quặng sắt",
		"Quặng sắt thô khai thác từ mỏ sắt.",
		_tinted_icon(stone_tex, Color(0.95, 0.62, 0.45)), ItemDefinition.Category.MATERIAL, 99
	)
	_catalog[&"gold_ore"] = ItemDefinition.new(
		&"gold_ore", "Quặng vàng",
		"Quặng vàng, được đổi thẳng thành vàng khi mang về.",
		_tinted_icon(stone_tex, Color(1.0, 0.85, 0.3)), ItemDefinition.Category.MATERIAL, 99
	)
	_catalog[&"wood"] = ItemDefinition.new(
		&"wood", "Gỗ",
		"Thân cây gỗ chắc khỏe lấy từ rừng sâu, dùng để chế tạo và gia cố.",
		wood_tex, ItemDefinition.Category.MATERIAL, 99
	)
	_catalog[&"stone"] = ItemDefinition.new(
		&"stone", "Đá",
		"Khối đá xám cứng cáp khai thác từ các vách đá cổ xưa.",
		stone_tex, ItemDefinition.Category.MATERIAL, 99
	)
	_catalog[&"herb"] = ItemDefinition.new(
		&"herb", "Thảo dược",
		"Lá cây thuốc thanh khiết tỏa hương thơm dịu, có dược tính phục hồi.",
		herb_tex, ItemDefinition.Category.MATERIAL, 99
	)
	_catalog[&"slime_gel"] = ItemDefinition.new(
		&"slime_gel", "Gel Slime",
		"Chất keo dẻo xanh lá trong suốt rơi ra từ Slime rừng.",
		gel_tex, ItemDefinition.Category.MATERIAL, 99
	)
	_catalog[&"wind_crystal"] = ItemDefinition.new(
		&"wind_crystal", "Tinh thể Phong",
		"Mảnh pha lê chứa luồng gió cuộn xoáy vĩnh cửu, tỏa sáng ngọc bích.",
		crystal_tex, ItemDefinition.Category.MATERIAL, 99
	)

	# Chưa có hình riêng: dùng tạm icon tinh thể đổi màu ngà.
	_catalog[&"wolf_fang"] = ItemDefinition.new(
		&"wolf_fang", "Răng nanh sói",
		"Chiếc răng nhọn rơi ra từ bầy sói đêm.",
		_tinted_icon(crystal_tex, Color(0.95, 0.9, 0.78)), ItemDefinition.Category.MATERIAL, 99
	)

	# (2026-11-19) Vỏ sò nhặt trên bãi cát giáp biển; icon cắt từ ô vỏ sò trong ảnh tile bản đồ.
	var shell_icon := AtlasTexture.new()
	shell_icon.atlas = load("res://assets/tiles/terrain_tiles.png") as Texture2D
	shell_icon.region = Rect2(11 * 16, 22 * 16, 16, 16)
	_catalog[&"seashell"] = ItemDefinition.new(
		&"seashell", "Vỏ sò",
		"Vỏ sò nhặt trên bãi cát ven biển, nguyên liệu pha bình mana.",
		shell_icon, ItemDefinition.Category.MATERIAL, 99
	)
	# (2026-11-24) Vật phẩm mới do chủ dự án đặt tên: Mật hoa (bụi hoa ở cánh đồng hoa),
	# Tinh ngân (quặng hiếm núi tuyết), Trường sinh thảo (thảo dược núi tuyết). Icon cắt từ ảnh
	# tile bản đồ; chưa có công thức dùng.
	_catalog[&"mat_hoa"] = ItemDefinition.new(
		&"mat_hoa", "Mật hoa",
		"Mật ngọt hái từ bụi hoa ở cánh đồng hoa.",
		_tile_icon(Rect2(8 * 16, 21 * 16, 32, 32)), ItemDefinition.Category.MATERIAL, 99
	)
	_catalog[&"tinh_ngan"] = ItemDefinition.new(
		&"tinh_ngan", "Tinh ngân",
		"Quặng hiếm ánh bạc xanh, chỉ gặp trên núi tuyết.",
		_tile_icon(Rect2(6 * 16, 21 * 16, 32, 32)), ItemDefinition.Category.MATERIAL, 99
	)
	_catalog[&"truong_sinh_thao"] = ItemDefinition.new(
		&"truong_sinh_thao", "Trường sinh thảo",
		"Thảo dược hiếm mọc giữa tuyết trên núi cao.",
		_tile_icon(Rect2(13 * 16, 22 * 16, 16, 16)), ItemDefinition.Category.MATERIAL, 99
	)
	# (2026-12-20) Nấm phát sáng: chỉ hái được ban đêm (night_mushrooms.gd). Tên, giá do Claude đặt.
	_catalog[&"glow_mushroom"] = ItemDefinition.new(
		&"glow_mushroom", "Nấm phát sáng",
		"Cây nấm nhỏ tỏa ánh xanh, chỉ thấy được vào ban đêm.",
		_mushroom_icon(), ItemDefinition.Category.MATERIAL, 99
	)
	_catalog[FOOD_ITEM] = ItemDefinition.new(
		FOOD_ITEM, "Bánh mật hoa",
		"Bánh nướng từ mật hoa và thảo dược. Ăn vào no bụng %d giây: hồi thể lực nhanh x%.1f, tự hồi %d máu mỗi giây." % [int(FOOD_SECONDS), FED_STAMINA_REGEN, int(FED_HEALTH_REGEN)],
		_cake_icon(), ItemDefinition.Category.CONSUMABLE, 99
	)
	_catalog[&"mana_potion"] = ItemDefinition.new(
		&"mana_potion", "Bình mana",
		"Dịch pha từ vỏ sò và thảo dược, hồi %d Năng lượng khi uống." % MANA_POTION_ENERGY,
		_tinted_icon(potion_tex, Color(0.45, 0.65, 1.3)), ItemDefinition.Category.CONSUMABLE, 99
	)

	# 5 vật phẩm chế tạo và tiêu hao mới (Bước 18)
	_catalog[&"wooden_plank"] = ItemDefinition.new(
		&"wooden_plank", "Ván gỗ",
		"Tấm ván gỗ đã được xẻ mịn và gia công từ gỗ thô.",
		plank_tex, ItemDefinition.Category.MATERIAL, 99
	)
	_catalog[&"processed_stone"] = ItemDefinition.new(
		&"processed_stone", "Đá chế biến",
		"Khối đá được mài phẳng góc cạnh, sẵn sàng cho việc xây dựng cơ bản.",
		proc_stone_tex, ItemDefinition.Category.MATERIAL, 99
	)
	# (2026-12-01) Bình kinh nghiệm: thưởng nhiệm vụ, dùng ở bảng Nhân vật (C) để nâng cấp.
	_catalog[&"exp_potion"] = ItemDefinition.new(
		&"exp_potion", "Bình kinh nghiệm",
		"Nhận khi hoàn thành nhiệm vụ. Dùng ở bảng Nhân vật, mỗi bình +%d KN cho một nhân vật." % EXP_POTION_XP,
		_tinted_icon(potion_tex, Color(1.25, 1.05, 0.45)), ItemDefinition.Category.MATERIAL, 99
	)
	_catalog[&"small_health_potion"] = ItemDefinition.new(
		&"small_health_potion", "Bình hồi phục nhỏ",
		"Dược phẩm pha chế từ thảo dược và gel slime, giúp hồi 30 HP khi uống.",
		potion_tex, ItemDefinition.Category.CONSUMABLE, 99
	)
	# (2026-12-20) Bình hồi phục lớn: chế từ Nấm phát sáng (crafting_manager.gd).
	_catalog[&"large_health_potion"] = ItemDefinition.new(
		&"large_health_potion", "Bình hồi phục lớn",
		"Dược dịch pha từ nấm phát sáng, hồi %d HP khi uống." % LARGE_POTION_HEAL,
		_tinted_icon(potion_tex, Color(0.55, 1.25, 1.15)), ItemDefinition.Category.CONSUMABLE, 99
	)
	_catalog[&"wind_essence"] = ItemDefinition.new(
		&"wind_essence", "Tinh hoa Phong",
		"Tinh chất gió cô đặc tinh khiết từ pha lê phong và chất xúc tác gel.",
		essence_tex, ItemDefinition.Category.MATERIAL, 99
	)
	_catalog[&"basic_building_kit"] = ItemDefinition.new(
		&"basic_building_kit", "Bộ dựng cơ bản",
		"Bộ dụng cụ và vật liệu tiền chế từ ván gỗ và gạch đá.",
		kit_tex, ItemDefinition.Category.MATERIAL, 99
	)

	# (2026-12-01) Vàng khối: luyện từ quặng vàng, dùng cho gậy phép bậc 3.
	_catalog[&"gold_bar"] = ItemDefinition.new(
		&"gold_bar", "Vàng khối",
		"Khối vàng luyện từ quặng vàng, dùng rèn vũ khí bậc cao.",
		_tinted_icon(proc_stone_tex, Color(1.0, 0.82, 0.3)), ItemDefinition.Category.MATERIAL, 99
	)
	for weapon_type in WEAPON_TYPE_NAMES:
		for tier in range(1, 4):
			var weapon_id := weapon_item_id(weapon_type, tier)
			_catalog[weapon_id] = ItemDefinition.new(
				weapon_id, "%s %s" % [WEAPON_TYPE_NAMES[weapon_type], WEAPON_TIER_NAMES[tier - 1]],
				"Vũ khí loại %s, +%d sát thương. Trang bị trong bảng Tổ đội cho nhân vật dùng %s." % [
					WEAPON_TYPE_NAMES[weapon_type].to_lower(), int(WEAPON_TIER_BONUS[tier - 1]), WEAPON_TYPE_NAMES[weapon_type].to_lower()],
				_weapon_icon(weapon_type, tier), ItemDefinition.Category.EQUIPMENT, 1
			)

# --- Vũ khí ---

static func weapon_item_id(weapon_type: StringName, tier: int) -> StringName:
	return StringName("weapon_%s_%d" % [weapon_type, tier])

# {"type", "tier", "bonus"} của một vũ khí; rỗng nếu không phải vũ khí.
static func get_weapon_info(item_id: StringName) -> Dictionary:
	var parts := str(item_id).split("_")
	if parts.size() != 3 or parts[0] != "weapon" or not WEAPON_TYPE_NAMES.has(StringName(parts[1])):
		return {}
	var tier := int(parts[2])
	if tier < 1 or tier > 3 or str(tier) != parts[2]:
		return {}
	return {"type": StringName(parts[1]), "tier": tier, "bonus": WEAPON_TIER_BONUS[tier - 1]}

# Icon tạm vẽ bằng code (16x16), màu theo bậc, cho tới khi có hình thật.
func _weapon_icon(weapon_type: StringName, tier: int) -> Texture2D:
	var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	var metal: Color = WEAPON_TIER_COLORS[tier - 1]
	var wood := Color(0.55, 0.36, 0.2)
	var dark := Color(0.15, 0.12, 0.1)
	match weapon_type:
		&"sword":
			for i in range(6, 14): # lưỡi chéo
				image.set_pixel(i, 15 - i, metal)
				image.set_pixel(i, 16 - i, metal.darkened(0.3))
			for p in [Vector2i(3, 8), Vector2i(4, 9), Vector2i(5, 10), Vector2i(6, 11), Vector2i(7, 12)]:
				image.set_pixel(p.x, p.y, dark) # chắn tay
			for p in [Vector2i(4, 11), Vector2i(3, 12), Vector2i(2, 13)]:
				image.set_pixel(p.x, p.y, wood) # chuôi
		&"hammer":
			for y in range(5, 15):
				image.set_pixel(8, y, wood)
			for y in range(1, 6):
				for x in range(3, 13):
					image.set_pixel(x, y, metal if y > 1 else metal.lightened(0.3))
			for x in range(3, 13):
				image.set_pixel(x, 6, metal.darkened(0.35))
		&"bow":
			for y in range(1, 15):
				var bend := int(round(4.0 * sin(PI * float(y - 1) / 13.0)))
				image.set_pixel(4 + bend, y, wood)
				image.set_pixel(5 + bend, y, wood.darkened(0.3))
			for y in range(2, 14):
				image.set_pixel(4, y, metal.lightened(0.2)) # dây cung
		&"spear":
			for i in range(1, 12): # cán dài chéo
				image.set_pixel(i, 15 - i, wood)
			for p in [Vector2i(11, 4), Vector2i(12, 3), Vector2i(13, 2), Vector2i(14, 1), Vector2i(12, 2), Vector2i(13, 3), Vector2i(11, 3), Vector2i(13, 1)]:
				image.set_pixel(p.x, p.y, metal) # mũi thương
			for p in [Vector2i(9, 4), Vector2i(10, 5), Vector2i(11, 6)]:
				image.set_pixel(p.x, p.y, dark) # đai buộc
		&"magic":
			for i in range(0, 11):
				image.set_pixel(3 + i, 15 - i, wood)
			for y in range(1, 6):
				for x in range(10, 15):
					if Vector2(x, y).distance_to(Vector2(12, 3)) <= 2.3:
						image.set_pixel(x, y, metal.lightened(0.2))
	return ImageTexture.create_from_image(image)

func _init_empty_slots() -> void:
	_slots.clear()
	for i in range(MAX_SLOTS):
		_slots.append({
			"item_id": StringName(),
			"amount": 0
		})

# Lấy định nghĩa vật phẩm từ catalog
# Icon cắt từ ảnh tile bản đồ (vật nhặt được vẽ trong tools/gen_world_art.gd).
func _tile_icon(region: Rect2) -> Texture2D:
	var icon := AtlasTexture.new()
	icon.atlas = load("res://assets/tiles/terrain_tiles.png") as Texture2D
	icon.region = region
	return icon

# Icon 16x16 bánh mật hoa vẽ bằng code: bánh vàng nâu, lớp mật vàng óng trên mặt.
func _cake_icon() -> Texture2D:
	var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	var crust := Color(0.78, 0.5, 0.24)
	var dark := Color(0.45, 0.26, 0.1)
	var honey := Color(1.0, 0.8, 0.25)
	for y in range(5, 13):
		var half: int = [5, 6, 6, 6, 6, 6, 6, 5][y - 5]
		for x in range(8 - half, 8 + half):
			var edge := y == 12 or x == 8 - half or x == 7 + half
			image.set_pixel(x, y, dark if edge else (honey if y <= 6 else crust))
	image.set_pixel(5, 7, honey)
	image.set_pixel(10, 7, honey)
	image.set_pixel(7, 8, honey)
	image.set_pixel(6, 5, Color(1.0, 0.95, 0.7))
	return ImageTexture.create_from_image(image)

# Icon 16x16 nấm phát sáng vẽ bằng code: mũ xanh ngọc, chân trắng ngà.
func _mushroom_icon() -> Texture2D:
	var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	var cap := Color(0.35, 0.95, 0.85)
	var dark := Color(0.12, 0.5, 0.5)
	var stem := Color(0.92, 0.9, 0.78)
	for y in range(3, 9):
		var half: int = [2, 4, 5, 6, 6, 5][y - 3]
		for x in range(8 - half, 8 + half):
			image.set_pixel(x, y, dark if y == 8 or x == 8 - half or x == 7 + half else cap)
	for y in range(9, 14):
		for x in range(7, 10):
			image.set_pixel(x, y, stem)
	image.set_pixel(6, 5, Color(0.85, 1.0, 0.95))
	image.set_pixel(9, 4, Color(0.85, 1.0, 0.95))
	return ImageTexture.create_from_image(image)

func _tinted_icon(source: Texture2D, tint: Color) -> Texture2D:
	var image: Image = source.get_image() if source else null
	if not image:
		return source
	image = image.duplicate() as Image
	if image.is_compressed():
		image.decompress()
	for y in image.get_height():
		for x in image.get_width():
			image.set_pixel(x, y, image.get_pixel(x, y) * tint)
	return ImageTexture.create_from_image(image)

func get_item_def(item_id: StringName) -> ItemDefinition:
	if _catalog.has(item_id):
		return _catalog[item_id] as ItemDefinition
	return null

func get_item_ids_by_category(category: ItemDefinition.Category) -> Array[StringName]:
	var result: Array[StringName] = []
	for item_id in _catalog:
		var definition := _catalog[item_id] as ItemDefinition
		if definition and definition.category == category:
			result.append(StringName(item_id))
	return result

# Kiểm tra túi đồ có đủ chỗ chứa lượng vật phẩm này không (không làm thay đổi dữ liệu)
func can_add_item(item_id: StringName, amount: int) -> bool:
	if amount <= 0:
		return false
	var def := get_item_def(item_id)
	if not def:
		return false

	var max_s: int = def.max_stack
	var space_available: int = 0

	for slot in _slots:
		if slot["item_id"] == item_id:
			space_available += max_s - int(slot["amount"])
		elif slot["item_id"] == StringName():
			space_available += max_s

	return space_available >= amount

# Thêm vật phẩm vào túi đồ (hỗ trợ cộng dồn theo max_stack)
# Trả về số lượng còn dư không thể thêm (0 nếu đã thêm trọn vẹn)
func add_item(item_id: StringName, amount: int) -> int:
	if amount <= 0:
		return amount
	var def := get_item_def(item_id)
	if not def:
		push_error("InventoryManager.add_item: Không tìm thấy vật phẩm có ID '%s'!" % item_id)
		return amount

	var remaining: int = amount
	var max_s: int = def.max_stack
	var added_total: int = 0

	# 1. Điền vào các ô đã có cùng loại vật phẩm nhưng chưa đầy stack
	for slot in _slots:
		if slot["item_id"] == item_id and slot["amount"] < max_s:
			var can_take: int = max_s - int(slot["amount"])
			var to_add: int = mini(remaining, can_take)
			slot["amount"] += to_add
			remaining -= to_add
			added_total += to_add
			if remaining <= 0:
				break

	# 2. Điền tiếp vào các ô trống nếu vẫn còn dư
	if remaining > 0:
		for slot in _slots:
			if slot["item_id"] == StringName():
				slot["item_id"] = item_id
				var to_add: int = mini(remaining, max_s)
				slot["amount"] = to_add
				remaining -= to_add
				added_total += to_add
				if remaining <= 0:
					break

	if added_total > 0:
		if not _is_loading:
			item_added.emit(item_id, added_total)
		inventory_changed.emit()

	if remaining > 0 and not _is_loading:
		inventory_full.emit(item_id, remaining)

	return remaining

# Loại bỏ số lượng vật phẩm khỏi túi đồ
# Trả về true nếu đủ số lượng và đã gỡ thành công, false nếu không đủ (giao dịch all-or-nothing)
# first_slot: trừ ở ô này trước (vứt đúng ô người chơi chọn), thiếu mới trừ ô khác.
func remove_item(item_id: StringName, amount: int, first_slot: int = -1) -> bool:
	if amount <= 0 or not has_item(item_id, amount):
		return false

	var remaining: int = amount

	# Gỡ từ ô sau về ô trước
	var order: Array = range(MAX_SLOTS - 1, -1, -1)
	if first_slot >= 0:
		order.erase(first_slot)
		order.push_front(first_slot)
	for i: int in order:
		var slot: Dictionary = _slots[i]
		if slot["item_id"] == item_id:
			var take: int = mini(remaining, int(slot["amount"]))
			slot["amount"] -= take
			remaining -= take
			if slot["amount"] <= 0:
				slot["item_id"] = StringName()
				slot["amount"] = 0
			if remaining <= 0:
				break

	if not _is_loading:
		item_removed.emit(item_id, amount)
	inventory_changed.emit()
	return true

# Gỡ nhiều loại nguyên liệu như một giao dịch: kiểm tra đủ toàn bộ trước,
# cập nhật tất cả ô rồi mới phát tín hiệu để listener không thấy trạng thái nửa chừng.
func remove_items_atomic(costs: Dictionary) -> bool:
	if costs.is_empty():
		return false
	for raw_id in costs:
		var item_id := StringName(raw_id)
		var amount := int(costs[raw_id])
		if amount <= 0 or not _catalog.has(item_id) or not has_item(item_id, amount):
			return false

	for raw_id in costs:
		var item_id := StringName(raw_id)
		var remaining := int(costs[raw_id])
		for i in range(MAX_SLOTS - 1, -1, -1):
			if _slots[i]["item_id"] != item_id:
				continue
			var take := mini(remaining, int(_slots[i]["amount"]))
			_slots[i]["amount"] -= take
			remaining -= take
			if _slots[i]["amount"] <= 0:
				_slots[i]["item_id"] = StringName()
				_slots[i]["amount"] = 0
			if remaining <= 0:
				break
	for raw_id in costs:
		if not _is_loading:
			item_removed.emit(StringName(raw_id), int(costs[raw_id]))
	inventory_changed.emit()
	return true

# Sắp xếp túi: dồn chồng cùng loại, xếp theo loại (nguyên liệu, tiêu hao, nhiệm vụ, trang bị) rồi theo thứ tự danh mục.
func sort_items() -> void:
	var totals := {}
	for slot in _slots:
		if slot["item_id"] != StringName():
			totals[slot["item_id"]] = int(totals.get(slot["item_id"], 0)) + int(slot["amount"])
	var catalog_order := _catalog.keys()
	var ids := totals.keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool:
		var category_a := int(get_item_def(a).category)
		var category_b := int(get_item_def(b).category)
		return category_a < category_b if category_a != category_b else catalog_order.find(a) < catalog_order.find(b))
	_init_empty_slots()
	var index := 0
	for item_id: StringName in ids:
		var left := int(totals[item_id])
		while left > 0:
			var amount := mini(left, get_item_def(item_id).max_stack)
			_slots[index] = {"item_id": item_id, "amount": amount}
			left -= amount
			index += 1
	inventory_changed.emit()

# Đếm tổng số lượng của vật phẩm trong túi đồ
func get_item_count(item_id: StringName) -> int:
	var total: int = 0
	for slot in _slots:
		if slot["item_id"] == item_id:
			total += int(slot["amount"])
	return total

# Kiểm tra xem có đủ số lượng vật phẩm yêu cầu không
func has_item(item_id: StringName, amount: int = 1) -> bool:
	return get_item_count(item_id) >= amount

# Lấy bản sao thông tin ô thứ index (read-only)
func get_slot(index: int) -> Dictionary:
	if index >= 0 and index < MAX_SLOTS:
		return _slots[index].duplicate()
	return {"item_id": StringName(), "amount": 0}

# Lấy bản sao toàn bộ danh sách 24 ô
func get_all_slots() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for slot in _slots:
		result.append(slot.duplicate())
	return result

# Chuyển đổi dữ liệu túi đồ sang Dictionary để lưu game (JSON serializable)
func to_dict() -> Dictionary:
	var slots_data: Array = []
	for i in range(MAX_SLOTS):
		var slot: Dictionary = _slots[i]
		if slot["item_id"] != StringName() and slot["amount"] > 0:
			slots_data.append({
				"slot": i,
				"id": str(slot["item_id"]),
				"amount": int(slot["amount"])
			})

	return {
		"schema_version": 1,
		"max_slots": MAX_SLOTS,
		"slots": slots_data
	}

# Khôi phục dữ liệu túi đồ từ Dictionary (Silent Load)
func load_from_dict(data: Dictionary) -> bool:
	if not (data is Dictionary):
		push_error("InventoryManager.load_from_dict: Dữ liệu không phải Dictionary!")
		return false

	_is_loading = true
	_init_empty_slots()

	var slots_arr = data.get("slots", [])
	if slots_arr is Array:
		for entry in slots_arr:
			if entry is Dictionary:
				var slot_idx: int = int(entry.get("slot", -1))
				var item_str: String = str(entry.get("id", ""))
				var amt: int = int(entry.get("amount", 0))

				if slot_idx >= 0 and slot_idx < MAX_SLOTS and item_str != "" and amt > 0:
					var item_id := StringName(item_str)
					if _catalog.has(item_id):
						var max_s: int = (_catalog[item_id] as ItemDefinition).max_stack
						_slots[slot_idx]["item_id"] = item_id
						_slots[slot_idx]["amount"] = clampi(amt, 1, max_s)

	_is_loading = false
	inventory_changed.emit()
	return true

# Sử dụng vật phẩm tiêu hao tại ô chỉ định (Bước 18 - Consumables)
func use_item_at_slot(slot_idx: int) -> bool:
	if slot_idx < 0 or slot_idx >= MAX_SLOTS:
		return false

	var slot = _slots[slot_idx]
	var item_id: StringName = slot.get("item_id", StringName())
	var amount: int = int(slot.get("amount", 0))

	if item_id == StringName() or amount <= 0:
		return false

	var def = get_item_def(item_id)
	if not def or def.category != ItemDefinition.Category.CONSUMABLE:
		var notif_mgr = get_node_or_null("/root/NotificationManager")
		if notif_mgr:
			notif_mgr.show_warning("Vật phẩm này không thể sử dụng!")
		return false

	if item_id == &"mana_potion":
		return _use_mana_potion(slot)
	if item_id == FOOD_ITEM:
		return _use_food(slot)

	if HEAL_POTIONS.has(item_id):
		var heal_amount: float = float(HEAL_POTIONS[item_id])
		var player = get_tree().get_first_node_in_group("player")
		if not player:
			var root = get_tree().current_scene
			if root:
				player = root.get_node_or_null("Player")

		if not player:
			return false

		if player.get("is_dead") == true:
			var notif_mgr = get_node_or_null("/root/NotificationManager")
			if notif_mgr:
				notif_mgr.show_warning("Nhân vật đã tử trận, không thể sử dụng vật phẩm!")
			return false

		var cur_hp: float = float(player.get("current_health"))
		var max_hp: float = float(player.get("max_health"))
		if cur_hp >= max_hp:
			var notif_mgr = get_node_or_null("/root/NotificationManager")
			if notif_mgr:
				notif_mgr.show_warning("HP đã đầy")
			return false

		# Hồi theo HEAL_POTIONS, không vượt quá max_health
		if player.has_method("heal"):
			player.heal(heal_amount)
		else:
			player.set("current_health", minf(cur_hp + heal_amount, max_hp))
			if player.has_signal("health_changed"):
				player.health_changed.emit(player.get("current_health"), max_hp)

		# Tiêu hao đúng 1 bình
		slot["amount"] -= 1
		if slot["amount"] <= 0:
			slot["item_id"] = StringName()
			slot["amount"] = 0

		item_removed.emit(item_id, 1)
		inventory_changed.emit()

		var notif_mgr = get_node_or_null("/root/NotificationManager")
		if notif_mgr:
			notif_mgr.show_success("Đã sử dụng %s" % def.name)

		return true

	return false

# Bình mana: hồi MANA_POTION_ENERGY Năng lượng cho người đang ra sân.
func _use_mana_potion(slot: Dictionary) -> bool:
	var player = get_tree().get_first_node_in_group("player")
	var notif_mgr = get_node_or_null("/root/NotificationManager")
	var skill: Node = player.get_node_or_null("SkillComponent") if player else null
	if not skill or player.get("is_dead") == true:
		if notif_mgr:
			notif_mgr.show_warning("Không dùng được bình mana lúc này!")
		return false
	if float(skill.get("current_energy")) >= float(skill.get("max_energy")):
		if notif_mgr:
			notif_mgr.show_warning("Năng lượng đã đầy")
		return false
	skill.call("add_energy", float(MANA_POTION_ENERGY))
	slot["amount"] -= 1
	if slot["amount"] <= 0:
		slot["item_id"] = StringName()
		slot["amount"] = 0
	item_removed.emit(&"mana_potion", 1)
	inventory_changed.emit()
	if notif_mgr:
		notif_mgr.show_success("Đã dùng Bình mana (+%d Năng lượng)" % MANA_POTION_ENERGY)
	return true

# Số giây giờ game người chơi còn no bụng (player.gd đọc để hồi thể lực, máu).
func fed_time_left() -> float:
	var world_state := get_node_or_null("/root/WorldState")
	var clock := get_node_or_null("/root/WorldClock")
	if not world_state or not clock:
		return 0.0
	return maxf(0.0, float(world_state.get_flag(FED_FLAG, 0.0)) - float(clock.get_time()))

func _use_food(slot: Dictionary) -> bool:
	var player = get_tree().get_first_node_in_group("player")
	var notif_mgr = get_node_or_null("/root/NotificationManager")
	var world_state := get_node_or_null("/root/WorldState")
	var clock := get_node_or_null("/root/WorldClock")
	if not world_state or not clock or (player and player.get("is_dead") == true):
		if notif_mgr:
			notif_mgr.show_warning("Không ăn được lúc này!")
		return false
	world_state.set_flag(FED_FLAG, float(clock.get_time()) + FOOD_SECONDS)
	slot["amount"] -= 1
	if slot["amount"] <= 0:
		slot["item_id"] = StringName()
		slot["amount"] = 0
	item_removed.emit(FOOD_ITEM, 1)
	inventory_changed.emit()
	if notif_mgr:
		notif_mgr.show_success("Đã ăn Bánh mật hoa: no bụng %d giây." % int(FOOD_SECONDS))
	return true

# Sử dụng vật phẩm tiêu hao theo ID (tìm ô đầu tiên có chứa vật phẩm)
func use_item(item_id: StringName) -> bool:
	for i in range(MAX_SLOTS):
		if _slots[i]["item_id"] == item_id and int(_slots[i]["amount"]) > 0:
			return use_item_at_slot(i)
	return false

# Đếm số ô đang chứa vật phẩm
func get_used_slot_count() -> int:
	var count: int = 0
	for slot in _slots:
		if slot["item_id"] != StringName() and int(slot["amount"]) > 0:
			count += 1
	return count

# Làm đầy toàn bộ 24 ô túi đồ bằng 5 vật phẩm hợp lệ theo max_stack (99)
func set_debug_fill(full_stacks: bool = true) -> void:
	if not is_debug_testing:
		_debug_snapshot = to_dict()
		is_debug_testing = true

	var test_items: Array[StringName] = [&"wood", &"stone", &"herb", &"slime_gel", &"wind_crystal"]
	for i in range(MAX_SLOTS):
		var item_id: StringName = test_items[i % test_items.size()]
		var def := get_item_def(item_id)
		var max_s: int = def.max_stack if def else DEFAULT_MAX_STACK
		_slots[i]["item_id"] = item_id
		# Nếu full_stacks = false, để ô đầu tiên chỉ có 50 vật phẩm để kiểm thử cộng dồn
		if not full_stacks and i == 0:
			_slots[i]["amount"] = 50
		else:
			_slots[i]["amount"] = max_s

	inventory_changed.emit()

# Khôi phục trạng thái túi đồ về đúng snapshot trước khi kiểm thử
func restore_debug_snapshot() -> bool:
	if not is_debug_testing or _debug_snapshot.is_empty():
		return false

	var ok := load_from_dict(_debug_snapshot)
	_debug_snapshot.clear()
	is_debug_testing = false
	inventory_changed.emit()
	return ok
