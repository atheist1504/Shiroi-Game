# Ảnh toàn thân và ảnh đại diện của Thợ mỏ (gacha_char_04, 2026-12-27) từ ảnh chủ dự án gửi (source/gacha_char_04_art.webp).
# Ảnh gốc có nền đêm tối nên không dùng được make_char_art.gd (chỉ tách nền trắng). Bỏ nền, trăng, rừng; giữ bóng chân và tia sáng vàng.
# Chạy ở thư mục gốc: python -X utf8 tools/make_miner_art.py, rồi Godot --headless --path . --import
import numpy as np
from PIL import Image, ImageDraw

OUT = 'assets/characters/gacha_char_04/gacha_char_04_'
HEAD = (353, 163, 753, 563)  # ô vuông ảnh đầu trong ảnh gốc, chọn bằng mắt
HOLES = [(588, 881), (379, 753), (398, 240)]  # nền bị viền bao kín: giữa hai chân, vòng dây thừng, khe tóc
# Nền bị ánh đèn nhuộm ấm nên khoanh bằng tay: cạnh ống quần trái, khe trên giữa hai chân.
LIT = [[(420, 784), (440, 786), (456, 788), (460, 773), (465, 773), (466, 786), (463, 796), (461, 806), (456, 815), (453, 825), (456, 838), (459, 850), (458, 864), (420, 864)],
       [(574, 786), (576, 800), (577, 814), (574, 821), (573, 834), (578, 845), (578, 860), (550, 860), (553, 850), (561, 840), (561, 824), (563, 814), (566, 804), (571, 794)]]
# Vai áo xanh sẫm trùng màu nền, khoanh lại để không bị xóa.
KEEP = [(646, 545), (653, 548), (661, 558), (671, 568), (680, 583), (690, 594), (691, 600), (701, 603), (702, 610), (711, 620), (713, 632), (709, 645), (690, 650), (655, 650), (645, 600)]
SPARK = (205, 285, 860, 830)  # chỉ giữ tia sáng quanh người, tia ở xa làm ảnh bị thu nhỏ

img = Image.open('assets/characters/source/gacha_char_04_art.webp').convert('RGB')
R = np.asarray(img).astype(int)
h, w = R.shape[:2]
r, g, b = R[..., 0], R[..., 1], R[..., 2]


def flood(mask, seeds):
    m = mask.ravel().tolist()
    seen = bytearray(h * w)
    stack = [y * w + x for x, y in seeds]
    while stack:
        p = stack.pop()
        if seen[p] or not m[p]:
            continue
        seen[p] = 1
        x = p % w
        if x > 0: stack.append(p - 1)
        if x < w - 1: stack.append(p + 1)
        if p >= w: stack.append(p - w)
        if p < h * w - w: stack.append(p + w)
    return np.frombuffer(bytes(seen), np.uint8).reshape(h, w) > 0


dark = ((b >= r - 2) & (R.max(2) < 95) & (r < 62) & (g < 58)) | (R.max(2) < 34)
lit = Image.new('1', (w, h))
for poly in LIT:
    ImageDraw.Draw(lit).polygon(poly, fill=1)
lit = np.asarray(lit)
keep = Image.new('1', (w, h))
ImageDraw.Draw(keep).polygon(KEEP, fill=1)
keep = np.asarray(keep)
dark &= ~keep
border = [(x, y) for x in range(w) for y in (0, h - 1)] + [(x, y) for y in range(h) for x in (0, w - 1)]
back = flood(dark, border + HOLES) | lit
body = flood(~back, [(560, 450)])
body |= flood(~back, [(560, 940)])

# Tia sáng: nền xanh tím nên phần ấm hơn nền (đỏ trừ xanh dương) chính là độ đậm của tia.
glow = np.clip((r - b - 12) / 50, 0, 1)
near = np.zeros((h, w), bool)
ys, xs = np.where(body)
for dy in range(-5, 6):
    for dx in range(-5, 6):
        near[np.clip(ys + dy, 0, h - 1), np.clip(xs + dx, 0, w - 1)] = True
glow[near | lit] = 0
glow[760:870, 400:470] = 0
x0, y0, x1, y1 = SPARK
glow[:y0] = glow[y1:] = 0
glow[:, :x0] = glow[:, x1:] = 0
o = np.zeros((h, w, 4), np.uint8)
o[..., :3] = np.where(body[..., None], R, np.clip(R / np.maximum(glow, .35)[..., None], 0, 255))
o[..., 3] = np.where(body, 255, glow * 255)
full = Image.fromarray(o)
only = o.copy()
only[~body] = 0
whole = only.copy()  # make_miner_walk.py dùng lại
only[512:, :440] = 0  # bỏ cuộn chăn lọt vào góc ảnh đầu
Image.fromarray(only).crop(HEAD).resize((128, 128), Image.LANCZOS).save(OUT + 'portrait.png')
ys, xs = np.where(o[..., 3] > 60)
full.crop((max(xs.min() - 4, 0), max(ys.min() - 4, 0), xs.max() + 5, ys.max() + 5)).save(OUT + 'character.png')
print(Image.open(OUT + 'character.png').size)
