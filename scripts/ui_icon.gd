extends Control

# Icon giao diện (docs/GIAO_DIEN.md). Ảnh do chủ dự án cung cấp, tách nền bằng
# tools/make_ui_icons.gd ra assets/ui/. Riêng "system" và "close" vẽ bằng code.

@export var kind: StringName = &"bag"
@export var color: Color = Color(0.93, 0.97, 1.0)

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
		# (2026-12-01) Ba tab bảng Nhân vật, vẽ bằng code.
		&"character":
			draw_circle(_p(8, 5), _w(2.6), color)
			draw_colored_polygon(PackedVector2Array([_p(3, 14.5), _p(4.2, 10), _p(8, 8.6), _p(11.8, 10), _p(13, 14.5)]), color)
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
		&"shop":
			# Cửa hàng: túi tiền buộc dây, đồng vàng phía trước.
			draw_colored_polygon(PackedVector2Array([_p(6, 4.5), _p(10, 4.5), _p(13, 9), _p(13, 13.5), _p(3, 13.5), _p(3, 9)]), color)
			draw_line(_p(5.5, 4.5), _p(10.5, 4.5), Color(0.55, 0.9, 1.0), _w(1.4), true)
			draw_colored_polygon(PackedVector2Array([_p(6.5, 1.5), _p(9.5, 1.5), _p(8, 4)]), color)
			draw_circle(_p(10.5, 11), _w(2.6), Color(1.0, 0.85, 0.35))
			return
		&"library":
			# (2026-12-21) Thư viện chiến thuật: quyển sách mở, gáy giữa, dải đánh dấu.
			draw_colored_polygon(PackedVector2Array([_p(1.5, 4), _p(7.5, 5), _p(7.5, 14), _p(1.5, 13)]), color)
			draw_colored_polygon(PackedVector2Array([_p(8.5, 5), _p(14.5, 4), _p(14.5, 13), _p(8.5, 14)]), color)
			for y in [7.0, 9.0, 11.0]:
				draw_line(_p(3, y), _p(6.5, y + 0.5), Color(0.17, 0.1, 0.08), _w(0.7), true)
				draw_line(_p(9.5, y + 0.5), _p(13, y), Color(0.17, 0.1, 0.08), _w(0.7), true)
			draw_colored_polygon(PackedVector2Array([_p(11, 2), _p(12.5, 2), _p(12.5, 6.5), _p(11.75, 5.5), _p(11, 6.5)]), Color(0.55, 0.9, 1.0))
			return
		&"save":
			# Lưu: đĩa mềm.
			draw_colored_polygon(PackedVector2Array([_p(2.5, 2.5), _p(11.5, 2.5), _p(13.5, 4.5), _p(13.5, 13.5), _p(2.5, 13.5)]), color)
			draw_rect(Rect2(_p(5, 2.5), _p(10.5, 6.5) - _p(5, 2.5)), Color(0.17, 0.1, 0.08), true)
			draw_rect(Rect2(_p(4.5, 9), _p(11.5, 13.5) - _p(4.5, 9)), Color(0.55, 0.9, 1.0), true)
			return
		&"load":
			# Tải: mũi tên đi lên ra khỏi khay.
			draw_colored_polygon(PackedVector2Array([_p(8, 2), _p(12.5, 7), _p(9.6, 7), _p(9.6, 10.5), _p(6.4, 10.5), _p(6.4, 7), _p(3.5, 7)]), color)
			draw_line(_p(2.5, 10.5), _p(2.5, 13.5), color, _w(1.4))
			draw_line(_p(2.5, 13.5), _p(13.5, 13.5), color, _w(1.4))
			draw_line(_p(13.5, 13.5), _p(13.5, 10.5), color, _w(1.4))
			return
		&"settings":
			# Cài đặt: bánh răng.
			for i in 8:
				var angle := TAU * i / 8.0
				draw_line(_p(8, 8) + Vector2.from_angle(angle) * _w(4.0), _p(8, 8) + Vector2.from_angle(angle) * _w(6.6), color, _w(2.2))
			draw_circle(_p(8, 8), _w(4.6), color)
			draw_circle(_p(8, 8), _w(2.0), Color(0.17, 0.1, 0.08))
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
