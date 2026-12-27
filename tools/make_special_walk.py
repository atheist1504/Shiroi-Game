# Làm hình đi bộ 8 hướng của Sương Ly và Lạc Nhi (2026-12-27) từ ảnh chủ dự án gửi (nền đen).
# Ra: assets/characters/gacha_special_0X/gacha_special_0X_walk_sheet_8dir.png, 4 cột x 8 hàng khung 160x170.
# Hàng: xuống, lên, trái, phải, xuống-trái, xuống-phải, lên-trái, lên-phải. Khung đầu mỗi hàng là tư thế đứng.
# Chạy: python -X utf8 tools/make_special_walk.py   (cần Pillow, numpy), rồi Godot --headless --path . --import
from collections import deque

import numpy as np
from PIL import Image, ImageDraw

SRC = "assets/characters/source/"
FW, FH, BASE = 160, 170, 158
BG_T = 16  # tối hơn mức này và nối ra mép ảnh = nền


def cut_background(img):
    """Xóa nền đen loang từ mép, và các lỗ đen kịt trong tóc."""
    rgb = np.array(img.convert("RGB"))
    top = rgb.max(2)
    h, w = top.shape
    clear = np.zeros((h, w), bool)
    todo = deque([(y, x) for y in range(h) for x in (0, w - 1)] + [(y, x) for x in range(w) for y in (0, h - 1)])
    while todo:
        y, x = todo.popleft()
        if clear[y, x] or top[y, x] >= BG_T:
            continue
        clear[y, x] = True
        for ny, nx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
            if 0 <= ny < h and 0 <= nx < w and not clear[ny, nx]:
                todo.append((ny, nx))
    alpha = np.where(clear, 0, 255).astype(np.uint8)
    return np.dstack([rgb, alpha])


def runs(mask, least):
    edge = np.flatnonzero(np.diff(np.r_[0, mask.astype(int), 0])).reshape(-1, 2)
    return [(a, b) for a, b in edge if b - a > least]


def shadow():
    out = np.zeros((FH, FW, 4), np.uint8)
    y, x = np.mgrid[0:FH, 0:FW]
    d = np.hypot((x + 0.5 - FW / 2) / 30.0, (y + 0.5 - BASE + 2) / 8.0)
    out[..., :3] = (20, 15, 36)
    out[..., 3] = 97 * np.clip((1 - d) / 0.35, 0, 1)
    return Image.fromarray(out)


def place(art, center, bottom):
    """Đặt một hình (RGBA) vào khung: `center`, `bottom` là tâm ngang và đáy chân trong hình."""
    frame = shadow()
    frame.alpha_composite(art, (max(0, round(FW / 2 - center)), BASE - bottom))
    return frame


def save(name, rows):
    sheet = Image.new("RGBA", (FW * 4, FH * 8))
    for r, row in enumerate(rows):
        for c, frame in enumerate(row):
            sheet.paste(frame, (c * FW, r * FH))
    sheet.save(f"assets/characters/{name}/{name}_walk_sheet_8dir.png")


def flip(row):
    return [f.transpose(Image.Transpose.FLIP_LEFT_RIGHT) for f in row]


def piece(frame, shape):
    """Cắt một chiếc giày (kèm cổ chân) khỏi khung theo đa giác, bỏ phần bóng đất."""
    mask = Image.new("L", (FW, FH), 0)
    ImageDraw.Draw(mask).polygon(shape, fill=255)
    art = np.array(frame)
    art[(np.array(mask) == 0) | (art[..., 3] < 200)] = 0
    art = Image.fromarray(art)
    return art.crop(art.getbbox())


def step(frame, hem, under, legs):
    """Vẽ lại hai chân dưới vạt váy. `hem`: đường gấu váy, dưới đường này là chân cũ, bị xóa.
    `under`: mảng tối dưới váy nối hai chân.
    `legs`: (giày, x tâm, y đáy, góc xoay, độ sáng, điểm hông), vẽ lần lượt từ chân xa tới chân gần."""
    keep = Image.new("L", (FW, FH), 0)
    ImageDraw.Draw(keep).polygon([(0, 0)] + [(0, hem[0][1])] + hem + [(FW, hem[-1][1]), (FW, 0)], fill=255)
    body = np.array(frame)
    body[(np.array(keep) == 0) | (body[..., 3] < 200)] = 0
    out = shadow()
    ImageDraw.Draw(out).polygon(under, fill=(40, 35, 66, 255), outline=(10, 8, 18, 255))
    for boot, x, bottom, angle, light, hip in legs:
        art = boot.rotate(angle, Image.Resampling.BICUBIC, expand=True)
        art = art.crop(art.getbbox())
        px = np.array(art).astype(float)
        px[..., :3] *= light
        px[..., 3] = np.where(px[..., 3] > 127, 255, 0)
        art = Image.fromarray(px.astype(np.uint8))
        left, top = round(x - art.width / 2), bottom - art.height
        draw = ImageDraw.Draw(out)
        knee = (x, top + 5)
        draw.line([hip, knee], fill=(10, 8, 18, 255), width=14)
        draw.line([hip, knee], fill=tuple(round(v * light) for v in (52, 48, 88)) + (255,), width=10)
        out.alpha_composite(art, (left, top))
    out.alpha_composite(Image.fromarray(body))
    return out


def two_feet(right, down_right, up_right):
    """(2026-12-27) Ảnh gốc bước cùng một chân ở cả hai nhịp: vẽ lại để hai chân thay nhau."""
    far = 0.68
    near = piece(right[0], [(88, 137), (102, 137), (105, 142), (110, 146), (110, 160), (88, 160)])
    hem = [(48, 137), (61, 149), (67, 147), (93, 129), (97, 135), (107, 139), (114, 138), (118, 130)]
    right[3] = step(right[3], hem, [(70, 142), (90, 126), (110, 130), (106, 141), (94, 141), (84, 145)],
                    [(near, 106, 156, 6, far, (98, 132)), (near, 74, 158, -22, 1.0, (84, 136))])
    hem = [(48, 136), (66, 149), (72, 147), (94, 129), (98, 135), (107, 141), (113, 138), (118, 130)]
    right[2] = step(right[2], hem, [(76, 142), (92, 126), (106, 130), (104, 142)],
                    [(near, 86, 151, -14, far, (90, 134)), (near, 95, 158, 0, 1.0, (93, 134))])

    a, b = piece(down_right[0], [(67, 138), (82, 137), (83, 160), (66, 160)]), piece(down_right[0], [(86, 138), (94, 138), (102, 143), (102, 160), (86, 160)])
    hem = [(40, 132), (57, 149), (61, 147), (82, 126), (87, 134), (95, 141), (101, 137), (110, 134), (114, 128)]
    down_right[1] = step(down_right[1], hem, [(62, 144), (80, 124), (104, 128), (100, 141), (84, 143)],
                         [(a, 74, 152, -12, far, (82, 132)), (b, 92, 158, 0, 1.0, (88, 134))])
    hem = [(40, 132), (59, 149), (63, 147), (86, 126), (91, 134), (100, 141), (107, 137), (114, 134), (118, 128)]
    down_right[3] = step(down_right[3], hem, [(68, 144), (84, 124), (110, 128), (104, 141), (88, 143)],
                         [(b, 97, 152, 10, far, (92, 134)), (a, 81, 158, 0, 1.0, (84, 132))])

    a = piece(up_right[0], [(65, 143), (76, 146), (87, 150), (87, 162), (65, 162)])
    hem = [(48, 134), (60, 139), (80, 147), (84, 148), (89, 148), (101, 130), (106, 136), (114, 142), (118, 134)]
    up_right[3] = step(up_right[3], hem, [(78, 146), (98, 126), (112, 130), (108, 142), (92, 148)],
                       [(a, 72, 156, -12, far, (84, 138)), (a, 101, 158, 0, 1.0, (94, 136))])


def suong_ly():
    art = cut_background(Image.open(SRC + "gacha_special_01_8dir.jpg"))
    solid = art[..., :3].max(2) > 40
    solid &= art[..., 3] > 0
    bands = runs(solid.sum(1) > 2, 40)
    cols = runs(solid.sum(0) > 2, 40)
    assert len(bands) == 8 and len(cols) == 4
    rows = []
    for y0, y1 in bands:
        row = []
        for c in (1, 0, 3, 2):  # ảnh gốc: bước, đứng, bước, đứng
            x0, x1 = cols[c]
            part = Image.fromarray(art[y0 - 2:y1 + 2, x0 - 6:x1 + 6])
            row.append(place(part, part.width / 2, part.height - 2))
        rows.append(row)
    down, down_right, right, up_right, up = rows[:5]
    two_feet(right, down_right, up_right)
    # Các hàng quay trái trong ảnh gốc bước chân mờ hơn: lấy hàng quay phải lật lại.
    save("gacha_special_01", [down, up, flip(right), right, flip(down_right), down_right, flip(up_right), up_right])


# --- Lạc Nhi: ảnh gốc chỉ có hướng xuống và trái, các hướng khác vẽ thêm trên lưới điểm ảnh gốc ---
CELL = 5.17  # cạnh một điểm ảnh của tranh trong ảnh gốc
GW, GH = 62, 68
HAIR = {"light": (255, 240, 214), "base": (250, 220, 176), "mid": (226, 178, 136), "dark": (160, 112, 88), "line": (64, 38, 40)}
CAPE = {"light": (104, 128, 214), "base": (72, 94, 180), "dark": (50, 62, 132), "gold": (240, 186, 108), "line": (28, 22, 48)}


def grid(name):
    """4 khung của ảnh gốc, thu về đúng lưới điểm ảnh."""
    art = cut_background(Image.open(SRC + name))
    out = []
    for c in range(4):
        cell = art[:, c * 320:(c + 1) * 320]
        g = np.zeros((GH, GW, 4), np.uint8)
        for y in range(GH):
            for x in range(GW):
                block = cell[int(y * CELL) + 1:int((y + 1) * CELL), int(x * CELL) + 1:int((x + 1) * CELL)].reshape(-1, 4)
                g[y, x] = np.median(block, 0)
        g[..., 3] = np.where(g[..., 3] > 127, 255, 0)
        out.append(g)
    return out


def put(g, x, y, color):
    g[y, x] = (*color, 255)


def is_blue(p):
    return p[3] > 0 and int(p[2]) > int(p[0]) + 40


def hat_plain(g, x0, x1, y0, y1):
    """Xóa hình thêu trên mũ."""
    for y in range(y0, y1):
        for x in range(x0, x1):
            if g[y, x, 3] and int(g[y, x, 2]) > int(g[y, x, 0]) + 8:
                put(g, x, y, (250, 248, 255) if x < (x0 + x1) // 2 + 3 else (238, 234, 250))


def hair_color(x, y, top, center):
    """Lọn tóc rộng 6 điểm, xòe dần ra hai bên và uốn sóng theo chiều dọc."""
    spread = 1.0 + (y - top) * 0.006
    k = int((x - center) / spread + 1.6 * np.sin((y - top) / 5.5) + 60) % 6
    shine = y - top in (3, 4, 5)
    if k == 0:
        return HAIR["mid"] if y - top < 9 else HAIR["dark"]
    if k == 5:
        return HAIR["mid"]
    return HAIR["light"] if k == 2 or (shine and k in (1, 3)) else HAIR["base"]


def tips(x, center, half, low):
    """Đáy tóc: giữa dài hơn hai bên, mỗi lọn một đuôi nhọn."""
    return int(round(low - 5 * ((x - center) / half) ** 2)) + [0, 1, 3, 4, 2, 1][int(x - center + 60) % 6]


def back(g):
    """Nhìn từ sau, vẽ từ hướng xuống."""
    g = g.copy()
    hat_plain(g, 25, 39, 9, 17)
    # Lưng áo choàng xanh viền vàng.
    for y in range(44, 60):
        for x in range(19, 45):
            if g[y, x, 3] == 0:
                continue
            inside = g[min(y + 1, GH - 1), x, 3] > 0 and g[y, x - 1, 3] > 0 and g[y, x + 1, 3] > 0
            if not inside or y == 59:
                put(g, x, y, CAPE["line"])
            elif y >= 57:
                put(g, x, y, CAPE["gold"])
            else:
                put(g, x, y, CAPE["dark"] if x % 6 == 0 else CAPE["light"] if x % 6 == 2 else CAPE["base"])
    # Tóc dài phủ từ vành mũ xuống lưng.
    for x in range(17, 45):
        top = 22
        for y in range(18, 31):
            if is_blue(g[y, x]):
                top = y + 1
        low = min(56, tips(x, 31, 14, 52))
        for y in range(top, low + 1):
            if x > 42 and y < 40:
                continue  # chừa nơ
            put(g, x, y, HAIR["line"] if y in (top, low) else hair_color(x, y, top, 31))
    return g[:, ::-1]


def turn(g, center, to, left, right):
    """Xoay nửa mặt: kéo các chi tiết ở giữa sang trái, hai mép giữ nguyên."""
    out = np.zeros_like(g)
    for x in range(GW):
        if left <= x <= to:
            src = left + (x - left) * (center - left) / (to - left)
        elif to < x <= right:
            src = center + (x - to) * (right - center) / (right - to)
        else:
            src = x
        out[:, x] = g[:, min(GW - 1, int(round(src)))]
    return out


def back_side(g):
    """Lên-trái, vẽ từ hướng trái: tóc che mặt và vai."""
    g = g.copy()
    hat_plain(g, 17, 29, 10, 17)
    for x in range(13, 36):
        top = 0
        for y in range(18, 30):
            if is_blue(g[y, x]):
                top = y + 1
        top = max(top, 24 if x < 16 else 23)
        low = tips(x, 28, 12, 49)
        for y in range(top, low + 1):
            if g[y, x, 3] == 0 and (y < 38 or x < 18):
                continue
            if x > 32 and 28 < y < 41:
                continue  # chừa nơ
            edge = y in (top, low) or g[y, x - 1, 3] == 0
            put(g, x, y, HAIR["line"] if edge else hair_color(x, y, top, 25))
    return g


def big(g):
    """Phóng lưới lên cỡ khung trong game (2,5 lần)."""
    img = Image.fromarray(g).resize((GW * 5, GH * 5), Image.Resampling.NEAREST)
    return img.resize((GW * 5 // 2, GH * 5 // 2), Image.Resampling.BOX)


def frames(grids, center):
    low = max(np.flatnonzero(g[..., 3].any(1)).max() for g in grids) + 1
    return [place(big(g), center * 2.5, round(low * 2.5)) for g in grids]


def lac_nhi():
    down, left = grid("gacha_special_02_walk_down.jpg"), grid("gacha_special_02_walk_left.jpg")
    down_left = [turn(g, 31, 27, 13, 49) for g in down]
    rows = [frames(down, 31), frames([back(g) for g in down], GW - 31), frames(left, 30)]
    diagonal, away = frames(down_left, 30), frames([back_side(g) for g in left], 30)
    save("gacha_special_02", rows + [flip(rows[2]), diagonal, flip(diagonal), away, flip(away)])


if __name__ == "__main__":
    suong_ly()
    lac_nhi()
