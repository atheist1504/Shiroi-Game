"""Vẽ sơ đồ cho báo cáo (mực đen trên nền trắng, chữ Times New Roman)."""
import math
import os
from PIL import Image, ImageDraw, ImageFont

FONT = "C:/Windows/Fonts/times.ttf"
FONT_B = "C:/Windows/Fonts/timesbd.ttf"
FONT_I = "C:/Windows/Fonts/timesi.ttf"
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "fig") + "/"
os.makedirs(OUT, exist_ok=True)


def f(size, bold=False, italic=False):
    return ImageFont.truetype(FONT_B if bold else (FONT_I if italic else FONT), size)


class Canvas:
    def __init__(self, w, h):
        self.im = Image.new("RGB", (w, h), "white")
        self.d = ImageDraw.Draw(self.im)

    def text_c(self, xy, text, font, fill="black"):
        lines = text.split("\n")
        hs = [self.d.textbbox((0, 0), l, font=font) for l in lines]
        lh = max(b[3] - b[1] for b in hs) + 6
        total = lh * len(lines)
        y = xy[1] - total / 2
        for l, b in zip(lines, hs):
            w = b[2] - b[0]
            self.d.text((xy[0] - w / 2, y), l, font=font, fill=fill)
            y += lh

    def box(self, cx, cy, w, h, text, font=None, radius=14, width=3):
        font = font or f(30)
        self.d.rounded_rectangle((cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2), radius=radius, outline="black", width=width, fill="white")
        self.text_c((cx, cy), text, font)
        return (cx, cy, w, h)

    def ellipse(self, cx, cy, w, h, text, font=None):
        font = font or f(28)
        self.d.ellipse((cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2), outline="black", width=3, fill="white")
        self.text_c((cx, cy), text, font)

    def arrow(self, p0, p1, label=None, font=None, dashed=False, head=True, width=3, label_off=(0, -22)):
        x0, y0 = p0
        x1, y1 = p1
        if dashed:
            L = math.hypot(x1 - x0, y1 - y0)
            n = int(L / 16)
            for i in range(0, n, 2):
                a = i / n
                b = min((i + 1) / n, 1)
                self.d.line((x0 + (x1 - x0) * a, y0 + (y1 - y0) * a, x0 + (x1 - x0) * b, y0 + (y1 - y0) * b), fill="black", width=width)
        else:
            self.d.line((x0, y0, x1, y1), fill="black", width=width)
        if head:
            ang = math.atan2(y1 - y0, x1 - x0)
            s = 18
            pts = [(x1, y1), (x1 - s * math.cos(ang - 0.4), y1 - s * math.sin(ang - 0.4)), (x1 - s * math.cos(ang + 0.4), y1 - s * math.sin(ang + 0.4))]
            self.d.polygon(pts, fill="black")
        if label:
            self.text_c(((x0 + x1) / 2 + label_off[0], (y0 + y1) / 2 + label_off[1]), label, font or f(24, italic=True))

    def save(self, name):
        self.im.save(OUT + name)


def edge(b, toward):
    """Điểm trên viền hộp b hướng về điểm toward."""
    cx, cy, w, h = b
    dx, dy = toward[0] - cx, toward[1] - cy
    if dx == 0 and dy == 0:
        return (cx, cy)
    sx = (w / 2) / abs(dx) if dx else 1e9
    sy = (h / 2) / abs(dy) if dy else 1e9
    s = min(sx, sy)
    return (cx + dx * s, cy + dy * s)


def link(c, a, b, label=None, **kw):
    c.arrow(edge(a, (b[0], b[1])), edge(b, (a[0], a[1])), label, **kw)


# 1. Vòng chơi chính
c = Canvas(1500, 900)
c.text_c((750, 50), "Vòng chơi chính", f(40, bold=True))
b1 = c.box(750, 190, 520, 130, "KHÁM PHÁ\nthu tài nguyên, đánh quái, giải câu đố")
b2 = c.box(1170, 470, 520, 130, "XÂY TRẠI\nxây, nâng cấp công trình, giao việc")
b3 = c.box(750, 760, 520, 130, "TRẠI SINH TÀI NGUYÊN\nvàng, nguyên liệu, Tinh Vẫn")
b4 = c.box(330, 470, 520, 130, "MẠNH LÊN\nrèn vũ khí, triệu hồi, lên cấp")
link(c, b1, b2, "mang đồ về", label_off=(60, -30))
link(c, b2, b3, label_off=(0, 0))
link(c, b3, b4, label_off=(0, 0))
link(c, b4, b1, "vùng khó hơn", label_off=(-60, -30))
c.box(750, 470, 260, 100, "Đột kích\ntheo đợt", f(26, italic=True), radius=4, width=2)
c.save("vong_choi.png")

# 2. Use case
c = Canvas(1800, 1200)
c.d.rectangle((30, 30, 1770, 1170), outline="black", width=3)
c.text_c((900, 70), "Hệ thống game Shiroi: The Lost Heir", f(32, bold=True))
ax, ay = 900, 640
c.d.ellipse((ax - 30, ay - 150, ax + 30, ay - 90), outline="black", width=3)
c.d.line((ax, ay - 90, ax, ay + 10), fill="black", width=3)
c.d.line((ax - 55, ay - 50, ax + 55, ay - 50), fill="black", width=3)
c.d.line((ax, ay + 10, ax - 45, ay + 90), fill="black", width=3)
c.d.line((ax, ay + 10, ax + 45, ay + 90), fill="black", width=3)
c.text_c((ax, ay + 130), "Người chơi", f(30, bold=True))
cases = [
    "1. Điều khiển, chiến đấu", "2. Khám phá bản đồ", "3. Đánh quái và boss", "4. Xây dựng căn cứ", "5. Giao việc ở trạm",
    "6. Phòng thủ đột kích", "7. Mua bán, chế tạo, rèn", "8. Triệu hồi, xếp đội", "9. Làm nhiệm vụ", "10. Lưu, tải, cài đặt",
]
for i, t in enumerate(cases):
    col = i // 5
    row = i % 5
    cx = 330 if col == 0 else 1470
    cy = 210 + row * 210
    c.ellipse(cx, cy, 540, 130, t, f(32))
    tx = cx + 270 if col == 0 else cx - 270
    sx = ax - 60 if col == 0 else ax + 60
    c.d.line((sx, ay - 50, tx, cy), fill="black", width=2)
c.save("use_case.png")

# 3. Biểu đồ lớp hệ thống căn cứ
c = Canvas(1800, 1150)


def klass(cx, cy, w, name, attrs, ops):
    lh = 34
    h = 56 + lh * (len(attrs) + len(ops)) + 30
    top = cy - h / 2
    c.d.rectangle((cx - w / 2, top, cx + w / 2, top + h), outline="black", width=3, fill="white")
    c.text_c((cx, top + 28), name, f(30, bold=True))
    y = top + 56
    c.d.line((cx - w / 2, y, cx + w / 2, y), fill="black", width=2)
    y += 8
    for a in attrs:
        c.d.text((cx - w / 2 + 14, y), a, font=f(25), fill="black")
        y += lh
    y += 7
    c.d.line((cx - w / 2, y, cx + w / 2, y), fill="black", width=2)
    y += 8
    for o in ops:
        c.d.text((cx - w / 2 + 14, y), o, font=f(25), fill="black")
        y += lh
    return (cx, cy, w, h)


bm = klass(450, 300, 640, "BaseManager «autoload»", ["is_build_mode: bool", "_selected_type, _turned", "_moving: BaseBuilding"],
           ["place_building(type, grid, turned)", "start_move() / finish_move()", "rotate_placement()", "to_dict() / load_from_dict()"])
bb = klass(1330, 300, 640, "BaseBuilding «StaticBody2D»", ["building_type_id, grid_position", "level, current_health", "turned: bool"],
           ["configure(def, id, base, grid, ...)", "set_turned() / set_level()", "take_damage() / repair()", "_start_porter()", "to_save_dict()"])
bd = klass(1330, 860, 640, "BuildingDefinition «Resource»", ["display_name", "footprint_cells: Vector2i", "cost: Dictionary"], ["(dữ liệu .tres)"])
wm = klass(450, 860, 640, "WorkerManager", ["trạm khai thác, người chở hàng"], ["assign_worker()", "_tick_station()"])
link(c, bm, bb, "tạo, quản lý  0..*")
link(c, bb, bd, "dùng")
link(c, wm, bb, "đọc trạm", label_off=(0, -26))
link(c, bm, wm, "báo xây/phá", label_off=(-80, 0))
c.save("lop_can_cu.png")

# 4. Máy trạng thái quái
c = Canvas(1700, 800)
s_patrol = c.box(230, 260, 300, 110, "Đi tuần", f(32))
s_chase = c.box(720, 260, 300, 110, "Đuổi theo", f(32))
s_tele = c.box(1250, 260, 340, 110, "Báo trước đòn", f(32))
s_atk = c.box(1250, 600, 300, 110, "Tấn công", f(32))
s_cd = c.box(720, 600, 300, 110, "Hồi đòn", f(32))
s_dead = c.box(230, 600, 300, 110, "Chết, rơi đồ", f(32))
c.d.ellipse((40, 245, 70, 275), fill="black")
c.arrow((70, 260), (80, 260))
link(c, s_patrol, s_chase, "thấy người chơi")
link(c, s_chase, s_tele, "đủ tầm đánh")
link(c, s_tele, s_atk, "hết thời gian gồng", label_off=(130, 0))
link(c, s_atk, s_cd)
link(c, s_cd, s_chase, "hết hồi", label_off=(70, 0))
c.arrow((640, 300), (380, 300), "mất dấu", label_off=(0, 24))
s_any = c.box(230, 420, 260, 64, "Mọi trạng thái", f(26, italic=True), radius=4, width=2)
link(c, s_any, s_dead, "máu = 0", label_off=(75, 0))
c.save("trang_thai_quai.png")

# 5. Tuần tự lưu game
c = Canvas(1700, 1050)
parts = ["Người chơi", "SaveManager", "Các autoload", "Hệ thống tệp"]
xs = [200, 620, 1040, 1460]
for x, p in zip(xs, parts):
    c.box(x, 80, 330, 80, p, f(30, bold=True), radius=4)
    c.arrow((x, 120), (x, 1010), dashed=True, head=False, width=2)
msgs = [
    (0, 1, "F5 / nút Lưu", 190), (1, 1, "kiểm tra được lưu không", 270), (1, 2, "to_dict()", 360), (2, 1, "từ điển trạng thái", 440),
    (1, 1, "thêm schema_version, giờ lưu", 520), (1, 3, "ghi slot_NN.json.tmp", 610), (1, 3, "đổi tên tệp cũ → .replace_backup", 690),
    (1, 3, "đổi tên .tmp → slot_NN.json", 770), (3, 1, "thành công", 850), (1, 0, "thông báo \"Đã lưu\"", 930)]
for a, b, t, y in msgs:
    if a == b:
        c.d.line((xs[a], y, xs[a] + 70, y, xs[a] + 70, y + 40, xs[a] + 6, y + 40), fill="black", width=3)
        c.d.polygon([(xs[a] + 6, y + 40), (xs[a] + 22, y + 33), (xs[a] + 22, y + 47)], fill="black")
        c.d.text((xs[a] + 82, y + 4), t, font=f(25, italic=True), fill="black")
    else:
        c.arrow((xs[a], y), (xs[b], y), t, dashed=(b < a), label_off=(0, -20))
c.save("tuan_tu_luu.png")

# 6. Tuần tự đặt công trình
c = Canvas(1760, 1000)
parts = ["Người chơi", "BaseManager", "InventoryManager", "BaseBuilding", "NPCManager"]
xs = [170, 520, 870, 1220, 1560]
for x, p in zip(xs, parts):
    c.box(x, 80, 310, 80, p, f(27, bold=True), radius=4)
    c.arrow((x, 120), (x, 960), dashed=True, head=False, width=2)
msgs = [(0, 1, "G, chọn công trình, R xoay", 190), (1, 1, "xem trước: kiểm chỗ trống", 260), (0, 1, "chuột trái tại ô (x, y)", 350),
        (1, 2, "đủ nguyên liệu? trừ đồ", 430), (2, 1, "đồng ý", 500), (1, 3, "configure(), thêm vào cảnh", 580),
        (1, 1, "dọn tài nguyên dưới nền", 650), (1, 4, "refresh_navigation_area()", 740), (1, 0, "thông báo \"Đã xây\"", 830)]
for a, b, t, y in msgs:
    if a == b:
        c.d.line((xs[a], y, xs[a] + 70, y, xs[a] + 70, y + 40, xs[a] + 6, y + 40), fill="black", width=3)
        c.d.polygon([(xs[a] + 6, y + 40), (xs[a] + 22, y + 33), (xs[a] + 22, y + 47)], fill="black")
        c.d.text((xs[a] + 82, y + 4), t, font=f(25, italic=True), fill="black")
    else:
        c.arrow((xs[a], y), (xs[b], y), t, dashed=(b < a), label_off=(0, -20))
c.save("tuan_tu_xay.png")

# 7. Lưu đồ một lượt triệu hồi
c = Canvas(1500, 1960)


def diamond(cx, cy, w, h, text):
    c.d.polygon([(cx, cy - h / 2), (cx + w / 2, cy), (cx, cy + h / 2), (cx - w / 2, cy)], outline="black", width=3, fill="white")
    c.text_c((cx, cy), text, f(27))
    return (cx, cy, w * 0.5, h * 0.5)


F = f(29)
c.box(560, 70, 460, 90, "Chọn quay 1 lượt", F)
diamond(560, 260, 560, 180, "đủ 10 Tinh Vẫn?")
c.box(1200, 260, 400, 100, "Báo thiếu, không quay", F)
c.box(560, 450, 640, 100, "Trừ 10 Tinh Vẫn; tăng đếm bảo hiểm;\nrút số theo hạt giống", F)
diamond(560, 650, 560, 190, "đếm = 40\nhoặc số < 2%?")
c.box(1200, 650, 400, 100, "Vàng / nguyên liệu", F)
c.box(560, 840, 640, 90, "Đặt đếm bảo hiểm về 0", F)
diamond(560, 1030, 560, 180, "có mục tiêu?")
c.box(1200, 1030, 400, 100, "Nhân vật ngẫu nhiên", F)
diamond(560, 1270, 560, 190, "đang chắc chắn\nhoặc trúng 50%?")
c.box(1200, 1270, 400, 130, "Nhân vật khác;\nđánh dấu lần sau\nchắc chắn", F)
c.box(560, 1460, 640, 90, "Nhân vật mục tiêu; bỏ dấu chắc chắn", F)
diamond(560, 1660, 560, 180, "đã có nhân vật?")
c.box(1200, 1660, 400, 100, "Thêm vào danh sách", F)
c.box(560, 1860, 760, 100, "Nhận 1 Tinh Hồn\n(đã đủ 5 bậc: đổi thành 25 Tinh Vẫn)", F)
for y0, y1, t in [(115, 170, None), (350, 400, "có"), (500, 555, None), (745, 795, "có"), (885, 940, None), (1120, 1175, "có"),
                  (1365, 1415, "có"), (1505, 1570, None), (1750, 1810, "có")]:
    c.arrow((560, y0), (560, y1), t, label_off=(36, 0))
for y in (260, 650, 1030, 1270, 1660):
    c.arrow((840, y), (1000, y), "không")
# Hai nhánh nhân vật ngẫu nhiên / nhân vật khác cùng nhập vào bước kiểm tra trùng.
c.arrow((1400, 1030), (1450, 1030), head=False)
c.arrow((1400, 1270), (1450, 1270), head=False)
c.arrow((1450, 1030), (1450, 1537), head=False)
c.arrow((1450, 1537), (563, 1537))
c.save("luu_do_gacha.png")
print("ok")


# 8. Minh họa A* trên lưới
import heapq
W, H = 18, 11
walls = set()
for y in range(1, 9):
    walls.add((8, y))
for x in range(3, 9):
    walls.add((x, 8))
for x in range(11, 15):
    walls.add((x, 3))
start, goal = (2, 5), (15, 6)


def astar():
    def h(a):
        dx, dy = abs(a[0] - goal[0]), abs(a[1] - goal[1])
        return max(dx, dy) + (2 ** 0.5 - 1) * min(dx, dy)
    openq = [(h(start), 0.0, start)]
    g = {start: 0.0}
    parent = {}
    closed = set()
    while openq:
        _, gc, cur = heapq.heappop(openq)
        if cur in closed:
            continue
        closed.add(cur)
        if cur == goal:
            break
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                if dx == 0 and dy == 0:
                    continue
                n = (cur[0] + dx, cur[1] + dy)
                if not (0 <= n[0] < W and 0 <= n[1] < H) or n in walls:
                    continue
                if dx and dy and ((cur[0] + dx, cur[1]) in walls or (cur[0], cur[1] + dy) in walls):
                    continue
                ng = gc + (2 ** 0.5 if dx and dy else 1.0)
                if ng < g.get(n, 1e9):
                    g[n] = ng
                    parent[n] = cur
                    heapq.heappush(openq, (ng + h(n), ng, n))
    path = [goal]
    while path[-1] != start:
        path.append(parent[path[-1]])
    return closed, set(path)


closed, path = astar()
cs = 80
c = Canvas(W * cs + 40, H * cs + 140)
for x in range(W):
    for y in range(H):
        x0, y0 = 20 + x * cs, 20 + y * cs
        fill = "white"
        if (x, y) in walls:
            fill = (40, 40, 40)
        elif (x, y) in path:
            fill = (150, 150, 150)
        elif (x, y) in closed:
            fill = (222, 222, 222)
        c.d.rectangle((x0, y0, x0 + cs, y0 + cs), fill=fill, outline=(120, 120, 120), width=2)
for p, t in [(start, "S"), (goal, "G")]:
    c.text_c((20 + p[0] * cs + cs / 2, 20 + p[1] * cs + cs / 2), t, f(46, bold=True))
ly = H * cs + 70
for i, (fill, t) in enumerate([((40, 40, 40), "Ô bị chặn"), ((222, 222, 222), "Ô đã duyệt"), ((150, 150, 150), "Đường đi tìm được")]):
    x0 = 60 + i * 470
    c.d.rectangle((x0, ly - 22, x0 + 44, ly + 22), fill=fill, outline="black", width=2)
    c.d.text((x0 + 60, ly - 18), t, font=f(32), fill="black")
c.save("astar_luoi.png")
print("astar closed", len(closed), "path", len(path))

# 9. Phân bố số lượt tới nhân vật đầu tiên (bảo hiểm 40), mô phỏng 100.000 lần
import random
random.seed(2026)
hist = [0] * 41
for _ in range(100000):
    k = 0
    while True:
        k += 1
        if k == 40 or random.random() < 0.02:
            break
    hist[k] += 1
c = Canvas(1600, 900)
ox, oy, pw, ph = 150, 780, 1380, 680
mx = max(hist)
step = 5000
top = ((mx // step) + 1) * step
c.d.line((ox, oy, ox + pw, oy), fill="black", width=3)
c.d.line((ox, oy, ox, oy - ph), fill="black", width=3)
for v in range(0, top + 1, step * 2):
    y = oy - ph * v / top
    c.d.line((ox - 10, y, ox, y), fill="black", width=2)
    lab = f"{v:,}".replace(",", ".")
    c.d.text((ox - 20 - c.d.textlength(lab, font=f(26)), y - 14), lab, font=f(26), fill="black")
bw = pw / 40
for k in range(1, 41):
    x0 = ox + (k - 1) * bw + 4
    y = oy - ph * hist[k] / top
    c.d.rectangle((x0, y, x0 + bw - 8, oy), fill=(150, 150, 150) if k < 40 else (40, 40, 40), outline="black")
    if k % 5 == 0 or k == 1:
        c.text_c((x0 + bw / 2 - 4, oy + 28), str(k), f(26))
c.text_c((ox + pw / 2, oy + 80), "Số lượt quay tới khi ra nhân vật đầu tiên", f(30))
c.text_c((ox + pw - 220, oy - ph * hist[40] / top - 40), "lượt 40: bảo hiểm", f(28, italic=True))
c.d.text((ox - 120, oy - ph - 60), "Số người chơi", font=f(30), fill="black")
c.save("gacha_phan_bo.png")

# 10. Kênh dòng chảy (flow)
c = Canvas(1300, 1000)
ox, oy, L = 160, 860, 980
c.arrow((ox, oy), (ox + L + 40, oy))
c.arrow((ox, oy), (ox, oy - L + 120))
c.text_c((ox + L / 2, oy + 60), "Kỹ năng của người chơi", f(32))
c.d.text((ox + 20, 2), "Độ thử thách", font=f(32), fill="black")
band = [(ox, oy - 120), (ox + L - 120, oy - L + 120 - 40), (ox + L - 120 + 240, oy - L + 120 - 40), (ox + 240, oy)]
c.d.polygon([(ox, oy - 150), (ox + 690, oy - 840), (ox + 980, oy - 840), (ox + 980, oy - 690), (ox + 300, oy - 10), (ox, oy - 10)], fill=(225, 225, 225))
c.d.line((ox, oy - 150, ox + 690, oy - 840), fill="black", width=3)
c.d.line((ox + 300, oy - 10, ox + 980, oy - 690), fill="black", width=3)
c.text_c((ox + 640, oy - 400), "Dòng chảy\n(flow)", f(36, bold=True))
c.text_c((ox + 220, oy - 620), "Lo âu\n(quá khó)", f(32))
c.text_c((ox + 800, oy - 230), "Chán\n(quá dễ)", f(32))
pts = [(ox + 60, oy - 60), (ox + 200, oy - 230), (ox + 330, oy - 260), (ox + 450, oy - 420), (ox + 580, oy - 450), (ox + 690, oy - 600), (ox + 820, oy - 640)]
c.d.line(pts, fill="black", width=5, joint="curve")
c.text_c((ox + 880, oy - 700), "đường độ khó\ncủa game", f(26, italic=True))
c.save("dong_chay.png")
print("ok2")
