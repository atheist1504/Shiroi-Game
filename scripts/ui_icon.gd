extends Control

# Icon cho hàng nút cạnh bản đồ nhỏ (docs/GIAO_DIEN.md). Ảnh do chủ dự án cung cấp,
# tách nền bằng tools/make_ui_icons.gd ra assets/ui/.

@export var kind: StringName = &"bag"

const TEXTURES := {
	&"bag": preload("res://assets/ui/icon_bag.png"),
	&"quest": preload("res://assets/ui/icon_quest.png"),
	&"build": preload("res://assets/ui/icon_build.png"),
	&"summon": preload("res://assets/ui/icon_summon.png"),
	&"party": preload("res://assets/ui/icon_party.png"),
	&"map": preload("res://assets/ui/icon_map.png"),
}
# Ngôi sao Triệu hồi nét mảnh, màu bạc hơi tối: vẽ to hơn và sáng hơn chút cho đều với icon khác.
const SUMMON_SCALE := 1.25
const SUMMON_BRIGHTEN := Color(1.3, 1.3, 1.3)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Ảnh thu nhỏ nhiều lần, lọc mượt cho khỏi răng cưa.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	resized.connect(queue_redraw)

func _draw() -> void:
	var texture: Texture2D = TEXTURES.get(kind)
	if not texture:
		return
	var is_summon := kind == &"summon"
	var tex_size := texture.get_size()
	var side := minf(size.x, size.y) * (SUMMON_SCALE if is_summon else 1.0)
	var draw_size := tex_size * side / maxf(tex_size.x, tex_size.y)
	draw_texture_rect(texture, Rect2((size - draw_size) * 0.5, draw_size), false, SUMMON_BRIGHTEN if is_summon else Color.WHITE)
