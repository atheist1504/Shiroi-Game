extends StyleBoxTexture

# Khung pixel dùng chung cho HUD và các bảng: ảnh 9-slice 16×16 vẽ bằng tools/make_ui_frames.gd
# (gỗ nâu phẳng: viền tối, dải gỗ có vân, viền tối trong, nền nâu tối). Lọc nearest nên giữ nét pixel.
# Dùng: var s = FANTASY_FRAME.new(); s.set("active", true) để dải gỗ sáng cho ô đang chọn.

const PANEL_TEXTURE: Texture2D = preload("res://assets/ui/frame_panel.png")
const ACTIVE_TEXTURE: Texture2D = preload("res://assets/ui/frame_active.png")
const BAR_TEXTURE: Texture2D = preload("res://assets/ui/frame_bar.png")
const BORDER := 4.0
# Màu khớp ảnh khung, cho các phần vẽ tay (vòng bản đồ nhỏ, viền ảnh đại diện).
const OUTLINE := Color8(40, 22, 16)
const WOOD := Color8(122, 74, 42)

# Bảng màu gỗ nâu cho các bảng mở bằng phím (2026-12-08, thay tông xanh cũ).
const UI_BACKDROP := Color8(26, 16, 14, 235)
const UI_PANEL := Color8(58, 36, 26, 225)
const UI_BAND := Color8(44, 26, 20, 240)
const UI_ACCENT := Color8(226, 184, 112)
const UI_LINE := Color8(150, 96, 54, 210)
const UI_TEXT := Color8(244, 232, 210)
const UI_MUTED := Color8(196, 170, 140)

var active := false:
	set(value):
		active = value
		texture = ACTIVE_TEXTURE if value else PANEL_TEXTURE

func _init() -> void:
	texture = PANEL_TEXTURE
	set_texture_margin_all(BORDER)
	set_content_margin_all(BORDER + 3.0)
