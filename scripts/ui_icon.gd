extends Control

# Icon giao diện (docs/GIAO_DIEN.md). Ảnh do chủ dự án cung cấp, tách nền bằng
# tools/make_ui_icons.gd ra assets/ui/. "system", "close", "weapon", "skill", "tree", "constellation" vẽ bằng code.

@export var kind: StringName = &"bag"
@export var color: Color = Color(0.93, 0.97, 1.0)

const TEXTURES := {
	&"bag": preload("res://assets/ui/icon_bag.png"),
	&"quest": preload("res://assets/ui/icon_quest.png"),
	&"build": preload("res://assets/ui/icon_build.png"),
	&"summon": preload("res://assets/ui/icon_summon.png"),
	&"party": preload("res://assets/ui/icon_party.png"),
	&"map": preload("res://assets/ui/icon_map.png"),
	# (2026-12-22) Thay bản vẽ bằng code bằng icon pixel cắt từ ảnh mẫu chủ dự án gửi.
	&"character": preload("res://assets/ui/icon_character.png"),
	&"library": preload("res://assets/ui/icon_library.png"),
	&"shop": preload("res://assets/ui/icon_shop.png"),
	&"save": preload("res://assets/ui/icon_save.png"),
	&"load": preload("res://assets/ui/icon_load.png"),
	&"settings": preload("res://assets/ui/icon_settings.png"),
}
# Ngôi sao Triệu hồi nét mảnh, màu bạc hơi tối: vẽ to hơn và sáng hơn chút cho đều với icon khác.
const SUMMON_SCALE := 1.25
const SUMMON_BRIGHTEN := Color(1.3, 1.3, 1.3)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Ảnh thu nhỏ nhiều lần, lọc mượt cho khỏi răng cưa.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	resized.connect(queue_redraw)

func _p(x: float, y: float) -> Vector2:
	var k := minf(size.x, size.y) / 16.0
	return (size - Vector2(16, 16) * k) * 0.5 + Vector2(x, y) * k

func _w(width: float) -> float:
	return width * minf(size.x, size.y) / 16.0

func _diamond(cx: float, cy: float, r: float, c: Color) -> void:
	draw_colored_polygon(PackedVector2Array([_p(cx, cy - r), _p(cx + r, cy), _p(cx, cy + r), _p(cx - r, cy)]), c)

func _draw() -> void:
	match kind:
		&"system":
			# Hệ thống: bốn hình thoi quanh một điểm sáng, như các ô chức năng xếp quanh lõi.
			for d in [Vector2(0, -4.6), Vector2(4.6, 0), Vector2(0, 4.6), Vector2(-4.6, 0)]:
				_diamond(8 + d.x, 8 + d.y, 2.6, color)
			_diamond(8, 8, 1.3, Color(0.55, 0.9, 1.0))
			return
		&"close":
			draw_line(_p(3.5, 3.5), _p(12.5, 12.5), color, _w(1.6), true)
			draw_line(_p(12.5, 3.5), _p(3.5, 12.5), color, _w(1.6), true)
			return
		&"weapon":
			draw_line(_p(3.5, 12.5), _p(12.8, 3.2), color, _w(1.5), true)
			draw_line(_p(3, 9.5), _p(6.5, 13), color, _w(1.4), true)
			draw_line(_p(2.2, 13.8), _p(4.2, 11.8), color, _w(1.8), true)
			return
		&"skill":
			# Tia chớp: kỹ năng E/R.
			draw_colored_polygon(PackedVector2Array([_p(9.5, 1.5), _p(3.5, 9), _p(7.5, 9), _p(6.5, 14.5), _p(12.5, 6.5), _p(8.5, 6.5)]), color)
			return
		&"tree":
			# Cây kỹ năng: một nút gốc tỏa ra ba nhánh.
			for end in [Vector2(3.5, 3.5), Vector2(8, 2.5), Vector2(12.5, 3.5)]:
				draw_line(_p(8, 12), _p(end.x, end.y), color, _w(1.2), true)
				draw_circle(_p(end.x, end.y), _w(1.9), color)
			draw_circle(_p(8, 12.5), _w(2.3), color)
			return
		&"constellation":
			draw_colored_polygon(PackedVector2Array([_p(8, 1.5), _p(9.3, 6.7), _p(14.5, 8), _p(9.3, 9.3), _p(8, 14.5), _p(6.7, 9.3), _p(1.5, 8), _p(6.7, 6.7)]), color)
			draw_circle(_p(8, 8), _w(1.2), Color(0.55, 0.9, 1.0))
			return
	var texture: Texture2D = TEXTURES.get(kind)
	if not texture:
		return
	var is_summon := kind == &"summon"
	var tex_size := texture.get_size()
	var side := minf(size.x, size.y) * (SUMMON_SCALE if is_summon else 1.0)
	var draw_size := tex_size * side / maxf(tex_size.x, tex_size.y)
	draw_texture_rect(texture, Rect2((size - draw_size) * 0.5, draw_size), false, SUMMON_BRIGHTEN if is_summon else Color.WHITE)
