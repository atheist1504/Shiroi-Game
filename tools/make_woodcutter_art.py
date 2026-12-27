"""Tiều phu (gacha_char_03): đưa ảnh chủ dự án đã chốt (nền trong suốt) về đúng
lưới 128x152 ô, mỗi ô 8 px, rồi xuất ảnh toàn thân và ảnh đầu 128x128.
Chạy: python tools/make_woodcutter_art.py
"""
import numpy as np
from PIL import Image
SRC = "assets/characters/source/gacha_char_03_full_v2.webp"
OUT = "assets/characters/gacha_char_03/gacha_char_03_%s.png"
GW, GH, CELL = 128, 152, 8
HEAD = (37, 3, 109, 75)  # ô vuông ảnh đầu, tính bằng ô

a = np.array(Image.open(SRC).convert("RGBA")).astype(float)
fx, fy = a.shape[1] / (GW * CELL + 8), a.shape[0] / (GH * CELL + 8)
g = np.zeros((GH, GW, 4), "uint8")
for j in range(GH):
    for i in range(GW):
        # lấy phần giữa ô, tránh mép bị nhòe
        c = a[round((j * CELL + 6) * fy):round((j * CELL + 10) * fy), round((i * CELL + 6) * fx):round((i * CELL + 10) * fx)].reshape(-1, 4)
        solid = c[c[:, 3] > 127]
        if len(solid) * 2 >= len(c):
            g[j, i, :3], g[j, i, 3] = np.median(solid[:, :3], axis=0), 255

# chấm sẫm lẻ trong tóc: thay bằng màu quanh nó
lum = g[..., :3] @ np.array([.3, .59, .11])
src = g.copy()
for j in range(9, 48):
    for i in range(44, 100):
        n = [(j + d, i + e) for d in (-1, 0, 1) for e in (-1, 0, 1) if d or e]
        red = src[j, i, 0] > src[j, i, 1] * 1.8 and all(src[p][3] and src[p][0] > src[p][1] * 1.6 for p in n)
        if red and np.median([lum[p] for p in n]) - lum[j, i] > 22 and sum(abs(lum[p] - lum[j, i]) < 18 for p in n) == 0:
            g[j, i, :3] = np.median([src[p][:3] for p in n], axis=0)

# lá góc dưới phải vẽ lại theo lá bên trái cùng hướng
leaf = g[126:137, 29:41].copy()
g[131:144, 107:121] = 0
g[132:143, 108:120] = leaf

im = Image.fromarray(g)
big = Image.new("RGBA", (GW * CELL + 8, GH * CELL + 8))
big.paste(im.resize((GW * CELL, GH * CELL), Image.NEAREST), (4, 4))
big.save(OUT % "character")
im.crop(HEAD).resize((576, 576), Image.NEAREST).resize((128, 128), Image.LANCZOS).save(OUT % "portrait")
