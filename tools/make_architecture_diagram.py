# (2026-12-21) Vẽ sơ đồ kiến trúc cho báo cáo đồ án: docs/screenshots/so_do_kien_truc.png.
# Nội dung theo docs/KY_THUAT.md (cảnh chính, 13 autoload, luồng lưu/tải). Đổi kiến trúc thì sửa danh sách dưới rồi chạy lại:
#   python tools/make_architecture_diagram.py
# Cần Pillow và phông Segoe UI của Windows (có sẵn trên Windows 10/11).
from PIL import Image, ImageDraw, ImageFont

W, H = 1600, 1010
BG = (250, 247, 240)
INK = (40, 32, 28)
MUTED = (110, 98, 90)
FONT_DIR = "C:/Windows/Fonts/"

def font(size, bold=False):
    return ImageFont.truetype(FONT_DIR + ("segoeuib.ttf" if bold else "segoeui.ttf"), size)

img = Image.new("RGB", (W, H), BG)
d = ImageDraw.Draw(img)

def box(x, y, w, h, fill, outline, title=None, lines=(), title_size=22, line_size=17, radius=12):
    d.rounded_rectangle((x, y, x + w, y + h), radius, fill=fill, outline=outline, width=3)
    ty = y + 12
    if title:
        d.text((x + w / 2, ty), title, font=font(title_size, True), fill=INK, anchor="ma")
        ty += title_size + 12
    for line in lines:
        d.text((x + 16, ty), line, font=font(line_size), fill=INK)
        ty += line_size + 7

def arrow(x1, y1, x2, y2, label=None, color=INK):
    d.line((x1, y1, x2, y2), fill=color, width=4)
    import math
    a = math.atan2(y2 - y1, x2 - x1)
    for s in (-0.45, 0.45):
        d.line((x2, y2, x2 - 16 * math.cos(a + s), y2 - 16 * math.sin(a + s)), fill=color, width=4)
    if label:
        d.text(((x1 + x2) / 2 + 14, (y1 + y2) / 2), label, font=font(17), fill=MUTED, anchor="lm")

d.text((W / 2, 22), "Kiến trúc Shiroi — The Lost Heir (Godot 4.7, GDScript)", font=font(34, True), fill=INK, anchor="ma")

# Tầng 1: cảnh chính.
SCENE_FILL, SCENE_LINE = (226, 238, 222), (90, 130, 80)
d.rounded_rectangle((40, 80, W - 40, 400), 16, outline=SCENE_LINE, width=3, fill=(240, 246, 236))
d.text((60, 92), "main.tscn — cảnh chính duy nhất (không đổi cảnh khi chơi)", font=font(24, True), fill=SCENE_LINE)
groups = [
    ("Môi trường", ["Terrain (TileMapLayer)", "Vùng có tên, cổng vùng", "Điểm tài nguyên", "Rương ẩn, câu đố", "Thời tiết, ngày đêm"]),
    ("Nhân vật & quái", ["Player (kỹ năng, hoạt ảnh)", "Đội 3 người (đổi 1/2/3)", "Slime, sói, tinh anh", "Boss (Thủ Lĩnh, Nhím Đá)", "Đàn di cư, đột kích"]),
    ("Hệ thống trong cảnh", ["NPCManager (đường A*)", "WorkerManager (trạm, chở)", "BaseRaid, FirstNight", "Thương nhân, Rừng Nguyệt Ảnh", "TutorialTips"]),
    ("Giao diện", ["HUD, bản đồ nhỏ / bản đồ M", "Túi đồ, chế tạo, cửa hàng", "Nhật ký nhiệm vụ, Sổ Sự Thật", "Triệu hồi, Tổ đội, Nhân vật", "Màn bắt đầu, tạm dừng"]),
]
gw = (W - 80 - 3 * 24 - 40) / 4
for i, (title, lines) in enumerate(groups):
    box(60 + i * (gw + 24), 140, gw, 240, SCENE_FILL, SCENE_LINE, title, lines)

arrow(W / 2, 400, W / 2, 470, "gọi hàm, nghe tín hiệu (EventBus)")

# Tầng 2: autoload.
AUTO_FILL, AUTO_LINE = (222, 232, 246), (70, 100, 160)
d.rounded_rectangle((40, 475, W - 40, 790), 16, outline=AUTO_LINE, width=3, fill=(236, 242, 250))
d.text((60, 487), "13 autoload (singleton) — giữ trạng thái dùng chung", font=font(24, True), fill=AUTO_LINE)
autoloads = [
    ("EventBus", "tín hiệu chung"), ("WorldState", "vùng, boss, cờ thế giới"), ("QuestManager", "nhiệm vụ, tiến độ"),
    ("SaveManager", "lưu/tải JSON"), ("InventoryManager", "túi 24 ô, vật phẩm"), ("NotificationManager", "thông báo"),
    ("CraftingManager", "công thức, vũ khí"), ("BaseManager", "Trại, công trình, Kho"), ("WorldClock", "giờ game"),
    ("WalletManager", "vàng, Tinh Vẫn"), ("GachaManager", "triệu hồi, bảo hiểm"), ("PartyManager", "nhân vật, đội, kỹ năng"),
    ("AudioManager", "tiếng, nhạc theo vùng"),
]
cols = 5
aw = (W - 80 - 40 - (cols - 1) * 16) / cols
for i, (name, role) in enumerate(autoloads):
    r, c = divmod(i, cols)
    x = 60 + c * (aw + 16)
    y = 530 + r * 84
    fill = (255, 236, 205) if name == "SaveManager" else AUTO_FILL
    d.rounded_rectangle((x, y, x + aw, y + 70), 10, fill=fill, outline=AUTO_LINE, width=2)
    d.text((x + aw / 2, y + 10), name, font=font(20, True), fill=INK, anchor="ma")
    d.text((x + aw / 2, y + 40), role, font=font(16), fill=MUTED, anchor="ma")

# Tầng 3: dữ liệu.
arrow(W / 2 - 300, 790, W / 2 - 300, 860, "to_dict() / load_from_dict()")
arrow(W / 2 + 300, 860, W / 2 + 300, 790, "nạp lúc khởi động")
DATA_FILL, DATA_LINE = (246, 230, 222), (160, 90, 60)
box(140, 865, 640, 125, DATA_FILL, DATA_LINE, "File lưu: user://saves/slot_NN.json", [
    "schema_version 3; ghi file tạm rồi đổi tên (an toàn khi lỗi)",
    "Hệ thống mới lưu bằng cờ WorldState → không đổi cấu trúc save",
    "Thiếu khóa (save cũ) → nhận giá trị mặc định",
])
box(820, 865, 640, 125, DATA_FILL, DATA_LINE, "Dữ liệu tĩnh: data/*.json, *.tres", [
    "Nhiệm vụ (quests.json), Sổ Sự Thật (truth_book.json)",
    "Định nghĩa vật phẩm (*.tres), công thức chế tạo",
])

img.save("docs/screenshots/so_do_kien_truc.png")
print("saved")
