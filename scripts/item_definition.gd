extends Resource
class_name ItemDefinition

# ItemDefinition - Định nghĩa dữ liệu vật phẩm (Bước 17)
enum Category {
	MATERIAL,    # Nguyên liệu
	CONSUMABLE,  # Tiêu hao
	QUEST,       # Nhiệm vụ
	EQUIPMENT    # Trang bị
}

@export var id: StringName = &""
@export var name: String = ""
@export var description: String = ""
@export var icon: Texture2D = null
@export var category: Category = Category.MATERIAL
@export var max_stack: int = 99

func _init(p_id: StringName = &"", p_name: String = "", p_desc: String = "", p_icon: Texture2D = null, p_cat: Category = Category.MATERIAL, p_stack: int = 99) -> void:
	id = p_id
	name = p_name
	description = p_desc
	icon = p_icon
	category = p_cat
	max_stack = p_stack

func get_category_name() -> String:
	match category:
		Category.MATERIAL:
			return "Nguyên liệu"
		Category.CONSUMABLE:
			return "Tiêu hao"
		Category.QUEST:
			return "Nhiệm vụ"
		Category.EQUIPMENT:
			return "Trang bị"
		_:
			return "Khác"

# (2026-12-08) Màu nhãn theo loại vật phẩm (đồ rơi và dòng thông báo nhặt), kiểu Diablo.
const HERB_IDS: Array[StringName] = [&"herb", &"mat_hoa", &"truong_sinh_thao"]
const ORE_IDS: Array[StringName] = [&"iron_ore", &"gold_ore", &"tinh_ngan"]
const MAGIC_IDS: Array[StringName] = [&"wind_crystal", &"wind_essence"]
const MONSTER_IDS: Array[StringName] = [&"slime_gel", &"wolf_fang"]
const CRAFTED_IDS: Array[StringName] = [&"wooden_plank", &"processed_stone", &"gold_bar", &"basic_building_kit"]
const POTION_IDS: Array[StringName] = [&"exp_potion"]

func get_type_color() -> Color:
	if category == Category.EQUIPMENT:
		return Color(1.0, 0.6, 0.25)    # Vũ khí: cam
	if category == Category.CONSUMABLE or id in POTION_IDS:
		return Color(1.0, 0.55, 0.8)    # Bình thuốc: hồng
	if category == Category.QUEST:
		return Color(1.0, 0.92, 0.3)    # Nhiệm vụ: vàng
	if id in HERB_IDS:
		return Color(0.45, 0.95, 0.45)  # Thảo dược: lục
	if id in ORE_IDS:
		return Color(0.9, 0.75, 0.5)    # Khoáng: nâu vàng
	if id in MAGIC_IDS:
		return Color(0.45, 0.8, 1.0)    # Tinh thể: lam
	if id in MONSTER_IDS:
		return Color(1.0, 0.5, 0.45)    # Đồ quái rơi: đỏ
	if id in CRAFTED_IDS:
		return Color(0.75, 0.6, 1.0)    # Đã chế biến: tím
	return Color(0.92, 0.92, 0.92)      # Nguyên liệu thô: trắng
