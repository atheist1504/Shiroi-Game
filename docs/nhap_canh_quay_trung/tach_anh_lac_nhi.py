# Tách bộ bốn ảnh Lạc Nhi chủ dự án gửi (lac_nhi_bon_anh_goc.webp), đưa về ô pixel 320x180 phóng 4 lần = 1280x720
# như bộ Sương Ly. Ảnh 4 xóa bảng tên và sao in sẵn, vì game tự hiện tên, sao ở đúng chỗ đó.
# Chạy: python -X utf8 docs/nhap_canh_quay_trung/tach_anh_lac_nhi.py
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

N = "docs/nhap_canh_quay_trung/"
sheet = Image.open(N + "lac_nhi_bon_anh_goc.webp").convert("RGB")
PANELS = [(1, 1, 835, 470), (841, 1, 1671, 468), (1, 476, 835, 940), (841, 476, 1671, 940)]


def clean_nameplate(panel):
    a = np.asarray(panel).astype(float)
    out = a.copy()
    rng = np.random.default_rng(5)
    # Chu kỳ ô kính theo chiều dọc: chọn độ dời khớp nhất trên cửa sổ bên phải.
    g = a[90:192, 300:370].mean(2)
    shifts = range(24, 60)
    period = min(shifts, key=lambda s: np.abs(g[s:] - g[:-s]).mean())
    x0, x1, y0, y1, sill = 12, 358, 193, 366, 290
    for y in range(y0, sill):
        back = y
        while back >= y0:
            back -= period
        out[y, 96:x1] = a[back, 96:x1]
    # Cột đá chỉ có sọc dọc nên lấy màu giữa theo cột, bỏ được đốm sáng lặp lại; mép trái dùng lại cột giữa hai cửa sổ.
    column = np.median(a[95:190], 0)
    grain = rng.normal(0, 3, (a.shape[0] // 4 + 1, a.shape[1] // 4 + 1)).repeat(4, 0).repeat(4, 1)[: a.shape[0], : a.shape[1], None]
    for x in list(range(203, 294)) + list(range(374, x1)):
        out[y0:sill, x] = column[x] + grain[y0:sill, x]
    for x in range(x0, 98):
        out[y0:sill, x] = column[205 + (x - x0) * 85 // 86] * 0.92 + grain[y0:sill, x]
    # Vệt sáng chéo đi tiếp rồi tắt dần.
    yy, xx = np.mgrid[0 : a.shape[0], 0 : a.shape[1]]
    beam = np.clip(1 - np.abs(yy - (165 + (xx - 60) * 0.8)) / 11, 0, 1) * np.clip((165 - xx) / 75, 0, 1) * (yy >= y0)
    out += (np.array([255, 232, 214]) - out) * beam[..., None] * 0.75
    # Bệ cửa rồi chân tường mờ dần vào bụi hoa.
    stone = a[150:190, 215:275].mean((0, 1))
    foot = np.asarray(Image.fromarray(a[368:384].astype(np.uint8)).resize((a.shape[1] // 12, 1), Image.BOX).resize((a.shape[1], 1), Image.BICUBIC)).astype(float)[0]
    for y in range(sill, y1 + 2):
        t = (y - sill) / (y1 + 2 - sill)
        base = stone * (1.12 if y < sill + 5 else 0.78 if y < sill + 9 else 0.95)
        out[y, x0:x1] = base * (1 - t) + foot[x0:x1] * t
    # Mạch đá.
    for row, y in enumerate(range(sill + 24, y1 - 10, 20)):
        out[y : y + 3, x0:x1] *= 0.93
        for x in range(x0 + 20 + (row % 2) * 24, x1 - 4, 48):
            out[y - 20 : y, x : x + 3] *= 0.94
    # Hai mép chân tường hòa vào phần ảnh bên cạnh.
    for x in range(x1 - 45, x1):
        t = ((x - x1 + 45) / 45) ** 1.5
        out[sill : y1 + 2, x] = out[sill : y1 + 2, x] * (1 - t) + np.median(a[sill : y1 + 2, x1 + 1 : x1 + 8], 1) * t
    for x in range(x0, x0 + 20):
        t = 1 - (x - x0) / 20
        out[y0 : y1 + 2, x] = out[y0 : y1 + 2, x] * (1 - t) + np.median(a[y0 : y1 + 2, 2:9], 1) * t
    # Thêm mấy bông hoa cho kín chân tường: chép bông hoa góc trái, lật và thu nhỏ.
    base = Image.fromarray(a[368:430, 6:104].astype(np.uint8))
    cx, cy = np.meshgrid(np.arange(98), np.arange(62))
    rough = np.asarray(base).astype(float)
    petal = (rough.min(2) > 172) & (((cx - 49) / 49) ** 2 + ((cy - 27) / 33) ** 2 < 1)
    petal |= ((cx - 49) / 14) ** 2 + ((cy - 27) / 12) ** 2 < 1
    stamp = Image.fromarray((petal * 255).astype(np.uint8)).filter(ImageFilter.MedianFilter(5))
    for scale, turn, dx, dy in ((0.8, True, 92, 330), (1.0, True, 178, 322), (0.62, False, 268, 334), (0.9, False, 14, 318)):
        size = (int(98 * scale), int(62 * scale))
        art, mask = base.resize(size, Image.LANCZOS), stamp.resize(size, Image.BOX)
        if turn:
            art, mask = art.transpose(Image.FLIP_LEFT_RIGHT), mask.transpose(Image.FLIP_LEFT_RIGHT)
        on = np.asarray(mask) > 128
        # Viền tím quanh bông hoa cho tách khỏi tường.
        edge = (np.asarray(Image.fromarray((on * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5))) > 0) & ~on
        spot = out[dy : dy + size[1], dx : dx + size[0]]
        spot[edge] = spot[edge] * 0.45 + np.array([120, 110, 178]) * 0.55
        spot[on] = np.asarray(art)[on]
    # Vùng quanh ngôi sao, viền bảng: giữ phần ngoài khung, chỉ thay trong khung.
    keep = np.ones(a.shape[:2], bool)
    keep[193:242, 60:275] = False
    keep[238:368, x0:x1] = False
    for x in range(46, 56):  # chiếc lông trắng đè lên góc bảng
        keep[205:256, x] = keep[205:256, x]
    feather = (a[205:256, 14:56].min(2) > 170)
    keep[205:256, 14:56] |= feather
    out[keep] = a[keep]
    print("chu ky o kinh", period)
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))


def to_grid(image):
    w, h = image.size
    image = image.crop((0, 0, w, min(h, w * 9 // 16))) if h * 16 > w * 9 else image.crop(((w - h * 16 // 9) // 2, 0, (w + h * 16 // 9) // 2, h))
    a = np.asarray(image.resize((1280, 720), Image.LANCZOS)).reshape(180, 4, 320, 4, 3)[:, 1:3, :, 1:3]
    return Image.fromarray(np.median(a.transpose(0, 2, 1, 3, 4).reshape(180, 320, 4, 3), 2).astype(np.uint8))


# Nơ của Lạc Nhi trong game: màu nâu, không ghim sao, nút vải trắng nối vào vành mũ. Tọa độ theo ô 320x180.
# Gốc là ảnh 1 (tâm ghim sao 126,83); ảnh 3, 4 cùng dáng nên chỉ dời và thu; ảnh 2 nằm nghiêng nên khai riêng.
STAR = [(126, 69), (130, 78), (139, 82), (139, 85), (130, 88), (128, 95), (125, 95), (122, 87), (115, 84), (115, 82), (122, 79)]
HAT = [(120, 66), (128, 66), (141, 66), (140, 71), (130, 78), (124, 81), (121, 77)]
GOLD = [(142, 69), (136, 74), (129, 78), (123, 81)]
BLUE = [(142, 71), (136, 76), (129, 80), (124, 82), (126, 89), (131, 88), (137, 81), (143, 74)]
RIM = [(123, 82), (125, 89), (131, 88), (137, 81), (143, 74)]
KNOT = [(118, 82), (123, 83), (125, 89), (125, 95), (120, 96), (116, 90)]
place = lambda cx, cy, k: lambda points: [(cx + (x - 126) * k, cy + (y - 83) * k) for x, y in points]
BOWS = {
    0: {"at": place(126, 83, 1.0), "bow": [(104, 68), (124, 72), (131, 92), (131, 104), (127, 119), (112, 117), (113, 108), (111, 111), (98, 101), (100, 92), (104, 88)],
        "tips": [[(100, 99), (107, 104), (113, 106), (111, 111), (104, 108)], [(114, 112), (125, 115), (125, 119), (113, 117)]]},
    1: {"star": [(141, 90), (150, 90), (160, 87), (160, 96), (164, 106), (153, 104), (143, 108), (145, 99)],
        "hat": [(152, 84), (162, 84), (166, 96), (154, 95), (151, 92)], "gold": [(172, 96), (162, 96), (152, 94)],
        "blue": [(172, 97), (162, 98), (152, 96), (150, 101), (154, 107), (162, 105), (172, 102)], "rim": [(151, 95), (150, 101), (154, 107), (162, 105), (172, 102)],
        "knot": [(143, 95), (149, 94), (150, 101), (152, 107), (145, 108), (141, 102)],
        "bow": [(136, 74), (146, 76), (153, 86), (152, 94), (150, 106), (146, 118), (139, 128), (126, 121), (128, 115), (122, 117), (119, 110), (118, 94), (128, 90), (131, 82)],
        "tips": [[(120, 107), (125, 112), (131, 112), (122, 117), (120, 114)], [(128, 115), (134, 124), (139, 125), (137, 129), (127, 122)]]},
    2: {"at": place(139, 41, 0.95), "bow": [(118, 29), (134, 30), (142, 50), (141, 62), (136, 71), (125, 67), (126, 61), (122, 64), (113, 56), (114, 50), (119, 48)],
        "tips": [[(114, 56), (120, 60), (125, 61), (122, 65)], [(127, 65), (136, 67), (135, 71), (125, 68)]]},
    3: {"at": place(200, 41, 0.85), "bow": [(183, 36), (194, 34), (204, 50), (207, 62), (206, 74), (195, 72), (196, 66), (193, 70), (184, 63), (185, 55), (183, 46)],
        "tips": [[(185, 63), (190, 65), (194, 66), (193, 71)], [(196, 70), (206, 71), (206, 74), (196, 73)]]},
}


def region(points):
    mask = Image.new("L", (320, 180))
    ImageDraw.Draw(mask).polygon([(round(x), round(y)) for x, y in points], fill=255)
    return np.asarray(mask) > 0


def fix_bow(image, spec):
    if "at" in spec:
        spec = dict(spec, star=spec["at"](STAR), hat=spec["at"](HAT), gold=spec["at"](GOLD), blue=spec["at"](BLUE), rim=spec["at"](RIM), knot=spec["at"](KNOT))
    a = np.asarray(image).astype(float)
    out = a.copy()
    lum = a @ np.array([0.3, 0.59, 0.11])
    # Vải tím than thành nâu theo độ sáng; viền vàng và chóp xanh đậm giữ nguyên.
    cloth = region(spec["bow"]) & (a[..., 2] > a[..., 0] + 6) & (lum < 118)
    for tip in spec["tips"]:
        cloth &= ~region(tip)
    t = np.clip((lum - 28) / 60, 0, 1)[..., None]
    brown = np.array([40, 22, 32]) * (1 - t) + np.array([128, 82, 76]) * t
    out[cloth] = brown[cloth]
    # Xóa ghim sao: phần trong mũ màu trắng, còn lại là vải nơ hoặc tóc.
    star = region(spec["star"])
    out[star] = (92, 57, 58)
    side = star & (np.arange(320)[None] > max(x for x, _ in spec["knot"]) + 1)
    if "side" in spec:
        side = star & region(spec["side"])
    out[side] = (238, 214, 200)
    out[star & region(spec["hat"])] = (226, 222, 246)
    canvas = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))
    draw = ImageDraw.Draw(canvas)
    whole = lambda points: [(round(x), round(y)) for x, y in points]
    draw.polygon(whole(spec["knot"]), fill=(236, 234, 250), outline=(44, 36, 84))
    kx, ky = np.mean(spec["knot"], 0)
    draw.line(whole([(kx - 1, ky + 1), (kx + 1, ky + 5)]), fill=(178, 172, 220), width=2)
    draw.line(whole([(kx + 1, ky - 3), (kx, ky)]), fill=(200, 196, 232))
    draw.polygon(whole(spec["blue"]), fill=(66, 98, 206))
    # Vành xanh: sáng dần về phía vành mũ có sẵn, tối ở mép dưới.
    band = region(spec["blue"])
    c = np.asarray(canvas).astype(float)
    xs = np.nonzero(band.any(0))[0]
    for x in xs:
        ys = np.nonzero(band[:, x])[0]
        k = (x - xs[0]) / max(1, xs[-1] - xs[0])
        for y in ys:
            v = (y - ys[0]) / max(1, len(ys) - 1)
            c[y, x] = np.array([92, 124, 232]) * k + np.array([74, 104, 212]) * (1 - k) if v < 0.55 else np.array([70, 92, 214]) * k + np.array([52, 74, 178]) * (1 - k)
    canvas = Image.fromarray(c.astype(np.uint8))
    draw = ImageDraw.Draw(canvas)
    draw.line(whole(spec["rim"]), fill=(36, 32, 84))
    draw.line(whole(spec["gold"]), fill=(226, 184, 128), width=2)
    return canvas


# Tấm 4 cận cảnh, nhân vật kín khung như tấm cuối của Sương Ly (chủ dự án yêu cầu): cắt từ ảnh gốc, tránh hẳn bảng tên in sẵn.
CLOSE = (372, 0, 830, 258)


CLOSE_BOW = {
    "star": [(100, 55), (106, 58), (109, 65), (119, 67), (121, 73), (117, 81), (112, 83), (111, 91), (106, 93), (100, 87), (97, 83), (86, 79), (95, 70), (96, 59)],
    "hat": [(96, 55), (113, 55), (112, 61), (104, 64), (97, 66)], "gold": [(126, 45), (121, 50), (116, 56), (110, 61), (104, 63), (99, 64)],
    "blue": [(122, 51), (117, 57), (111, 62), (105, 65), (100, 66), (99, 70), (101, 76), (107, 75), (113, 71), (118, 66), (122, 61)],
    "rim": [(99, 67), (101, 76), (107, 75), (113, 71), (118, 66), (122, 61)],
    "knot": [(93, 66), (98, 66), (100, 74), (101, 82), (96, 85), (91, 79), (90, 71)],
    "side": [(102, 77), (113, 71), (122, 66), (122, 84), (112, 84), (102, 80)],
    "bow": [(73, 68), (80, 62), (96, 62), (104, 80), (112, 84), (113, 122), (97, 122), (97, 110), (91, 121), (74, 110), (79, 104), (80, 88), (72, 80)],
    "tips": [[(76, 111), (90, 119), (88, 124), (74, 116)], [(97, 123), (112, 123), (112, 130), (97, 130)]],
}


def closeup(panel):
    return fix_bow(to_grid(panel.crop(CLOSE)), CLOSE_BOW)


# Găng xám và bìa sách xanh như hình toàn thân trong game; giữ nguyên nét ngón tay, viền vàng, thánh giá trên bìa.
GEAR = [
    {"gloves": [[(149, 133), (156, 131), (163, 134), (163, 140), (158, 143), (149, 142)], [(203, 132), (209, 129), (213, 128), (213, 133), (209, 140), (203, 139)]],
     "book": [(164, 113), (190, 120), (201, 122), (194, 146), (185, 149), (160, 143), (157, 132)]},
    {"gloves": [[(140, 152), (150, 150), (159, 152), (163, 158), (160, 165), (140, 164)], [(223, 142), (232, 141), (238, 145), (236, 151), (224, 151)]],
     "book": [(220, 158), (253, 145), (293, 153), (291, 160), (263, 172), (221, 163)]},
    {"gloves": [[(165, 92), (177, 90), (178, 98), (165, 99)], [(205, 94), (210, 89), (213, 91), (206, 97)]],
     "book": [(177, 76), (198, 83), (208, 85), (222, 76), (220, 84), (204, 99), (190, 105), (173, 100), (173, 88)]},
    {"gloves": [[(160, 155), (175, 155), (176, 168), (160, 169)], [(209, 153), (221, 153), (223, 171), (209, 170)]],
     "book": [(174, 122), (210, 137), (219, 138), (237, 130), (231, 146), (222, 156), (209, 156), (203, 173), (193, 176), (171, 168), (167, 155)]},
]


def fix_gear(image, spec, dim=1.0):
    a = np.asarray(image).astype(float)
    out = a.copy()
    lum = a @ np.array([0.3, 0.59, 0.11])
    cover = region(spec["book"]) & (a[..., 2] > a[..., 0] + 8) & (lum > 30) & (lum < 112)
    t = np.clip((lum - 30) / 38, 0, 1)[..., None]
    out[cover] = ((np.array([34, 44, 116]) * (1 - t) + np.array([72, 106, 210]) * t) * dim)[cover]
    for points in spec["gloves"]:
        skin = region(points) & (lum > 105) & ((a[..., 0] > a[..., 2] + 2) | (lum > 185))
        t = np.clip((lum - 105) / 130, 0, 1)[..., None]
        out[skin] = ((np.array([54, 46, 70]) * (1 - t) + np.array([112, 101, 126]) * t) * dim)[skin]
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))


review = Image.new("RGB", (2560, 1440))
for i, box in enumerate(PANELS):
    panel = sheet.crop(box)
    if i == 3:
        full = fix_bow(to_grid(clean_nameplate(panel)), BOWS[3]).resize((1280, 720), Image.NEAREST)
        full.save(N + "lac_nhi_4_toan_than.png")
        grid = closeup(panel)
    else:
        grid = fix_bow(to_grid(panel), BOWS[i])
    big = fix_gear(grid, GEAR[i], 0.86 if i == 1 else 1.0).resize((1280, 720), Image.NEAREST)
    big.save(N + f"gacha_special_02_scene_{i + 1}.jpg", quality=95, subsampling=0)
    review.paste(big, (i % 2 * 1280, i // 2 * 720))
review.save(N + "lac_nhi_bon_anh_o_pixel.png")
