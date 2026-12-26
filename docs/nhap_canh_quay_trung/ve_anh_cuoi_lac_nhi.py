# Ảnh cuối của Lạc Nhi, tự thiết kế: hình nhân vật trong game đứng giữa nhà thờ, có sáng hắt lên người và tia sáng phía trước.
# Chạy sau tach_anh_lac_nhi.py: python -X utf8 docs/nhap_canh_quay_trung/ve_anh_cuoi_lac_nhi.py
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

N = "docs/nhap_canh_quay_trung/"
code = open(N + "tach_anh_lac_nhi.py", encoding="utf-8").read()
exec(code[: code.index("review = Image.new")])
rng = np.random.default_rng(4)
W, H = 320, 180
yy, xx = np.mgrid[0:H, 0:W].astype(float)


def blur(m, r):
    return np.asarray(Image.fromarray(np.clip(m * 255, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))) / 255.0


# Nền: nhà thờ trong ảnh gốc, vá chỗ nhân vật cũ theo từng cột, làm mềm để lùi ra sau.
bg = np.asarray(to_grid(clean_nameplate(sheet.crop(PANELS[3])))).astype(float)
hole = np.zeros((H, W), bool)
hole[:, 146:296] = True
garden = bg.copy()
# Bệ đá thay cho vườn hoa trắng (chủ dự án yêu cầu bỏ hoa).
base = np.array([150, 136, 178])
for y in range(117, H):
    row, k = divmod(y - 117, 13)
    for x in range(W):
        col, q = divmod(x + (row % 2) * 15, 30)
        tone = 1.0 + ((row * 7 + col * 5) % 5 - 2) * 0.022 - (y - 117) / 63 * 0.3
        if k == 0 or q == 0:
            tone *= 0.8
        elif k == 1 or q == 1:
            tone *= 1.09
        bg[y, x] = base * tone
for x in range(146, 296):
    top = np.median(garden[0:3, x], 0)
    t = (np.arange(H) / H)[:, None]
    bg[:, x] = top * (1 - t * 0.35) + np.array([255, 236, 226]) * t * 0.35
soft = np.stack([blur(bg[..., c] / 255, 1.2) * 255 for c in range(3)], 2)
seam = blur(hole.astype(float), 5)[..., None]
bg = soft * seam + bg * (1 - seam)
bg = bg * 0.94 + np.array([176, 160, 220]) * 0.06
CX, CY = 212, 62
halo = np.clip(1 - np.hypot(xx - CX, yy - CY) / 150, 0, 1)[..., None] ** 0.8
bg += (np.array([255, 249, 226]) - bg) * halo * 0.95
ring = np.exp(-((np.hypot(xx - CX, yy - CY) - 86) / 1.3) ** 2) + 0.6 * np.exp(-((np.hypot(xx - CX, yy - CY) - 92) / 0.8) ** 2)
bg += (np.array([255, 252, 236]) - bg) * np.clip(ring, 0, 1)[..., None] * 0.75

# Nhân vật
h = Image.open("assets/characters/gacha_special_02/gacha_special_02_character.png").convert("RGBA")
a = h.getchannel("A").point(lambda v: 255 if v > 128 else 0).filter(ImageFilter.MinFilter(5))
small = a.resize((h.width // 4, h.height // 4), Image.NEAREST)
ImageDraw.floodfill(small, (small.width // 2, small.height // 2), 100)
body = small.point(lambda v: 255 if v == 100 else 0).filter(ImageFilter.MaxFilter(5)).resize(h.size, Image.NEAREST)
h.putalpha(Image.fromarray(np.minimum(np.asarray(a), np.asarray(body))))
size = 268
left, top = 212 - round(h.width * size / h.height / 2), -23
layer = Image.new("RGBA", (1280, 720))
big = h.resize((h.width * size * 4 // h.height, size * 4), Image.LANCZOS)
layer.paste(big, (left * 4, top * 4))
cover = np.asarray(layer.getchannel("A").resize((W, H), Image.BOX)) > 128
flat = Image.new("RGB", layer.size, (60, 50, 80))
flat.paste(layer, mask=layer.getchannel("A"))
who = np.asarray(to_grid(flat)).astype(float)
# Sáng từ phía sau trên: mép sáng vàng, trong tối dần xuống dưới và ngả tím như nền.
fall = np.clip((yy - 70) / 130, 0, 1)[..., None]
who = who * (1 - fall * np.array([0.16, 0.18, 0.06]))
inner = 1 - blur((~cover).astype(float), 3.5)
wrap = np.clip(1 - inner, 0, 1)[..., None] * np.clip(1.15 - yy / 170, 0.25, 1)[..., None]
who += (np.array([255, 238, 200]) - who) * wrap * 0.5
c = cover[..., None].astype(float)
shade = blur(np.roll(cover, 3, 0).astype(float), 5)[..., None] * 0.1  # bóng nhẹ quanh người trên nền
img = bg * (1 - shade * np.array([0.9, 1.0, 0.6]))
img = img * (1 - c) + who * c

# Tia sáng chéo phủ lên cả người lẫn nền.
for x0, wide, power in ((120, 10, 0.2), (176, 16, 0.2), (238, 9, 0.24), (286, 18, 0.2)):
    d = (xx + yy * 0.42 - x0 - 30) / wide
    beam = np.clip(1 - np.abs(d), 0, 1) ** 0.7 * np.clip(1.05 - yy / 175, 0, 1) * power
    img += (np.array([255, 246, 214]) - img) * beam[..., None]

pic = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))
d = ImageDraw.Draw(pic)


# Cánh hoa và đốm sáng bay
for x, y, s in ((118, 40, 4), (134, 96, 3), (292, 40, 4), (306, 112, 5), (100, 118, 3), (150, 22, 3), (270, 16, 3)):
    d.polygon([(x - s, y + s // 2), (x, y - s // 2), (x + s, y - s), (x + 1, y + s // 2)], fill=(255, 250, 255), outline=(196, 182, 232))
for _ in range(26):
    x, y = int(rng.integers(90, 318)), int(rng.integers(6, 160))
    if not cover[y, x]:
        d.point((x, y), fill=(255, 250, 220))
    if rng.random() < 0.35 and not cover[y, x]:
        d.line((x - 2, y, x + 2, y), fill=(255, 226, 150)); d.line((x, y - 2, x, y + 2), fill=(255, 226, 150)); d.point((x, y), fill=(255, 255, 255))

final = pic.resize((1280, 720), Image.NEAREST)
final.save(N + "gacha_special_02_scene_4.jpg", quality=95, subsampling=0)
review = Image.new("RGB", (2560, 1440))
for i in range(4):
    review.paste(Image.open(N + f"gacha_special_02_scene_{i + 1}.jpg"), (i % 2 * 1280, i // 2 * 720))
review.save(N + "lac_nhi_bon_anh_o_pixel.png")
