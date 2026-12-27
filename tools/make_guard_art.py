"""Ảnh toàn thân Lính canh (gacha_char_05): tách nhân vật khỏi nền đêm của ảnh gốc,
chuyển sang lưới ô vuông 8 px, gom bảng màu rồi vẽ tay lại mắt, mày, miệng, viền.
Chạy ở thư mục gốc: python -X utf8 tools/make_guard_art.py
"""
import os
from collections import deque
import numpy as np
from PIL import Image, ImageDraw, ImageEnhance

SRC = 'assets/characters/source/gacha_char_05_full.webp'
OUT = 'assets/characters/gacha_char_05/gacha_char_05_character.png'
img = Image.open(SRC).convert('RGB')
a = np.array(img).astype(int)
H, W = a.shape[:2]
R, G, B = a[..., 0], a[..., 1], a[..., 2]
yy, xx = np.mgrid[:H, :W]


def flood(ok, seeds):
    v = np.zeros(ok.shape, bool)
    q = deque(seeds)
    while q:
        y, x = q.popleft()
        if 0 <= y < ok.shape[0] and 0 <= x < ok.shape[1] and ok[y, x] and not v[y, x]:
            v[y, x] = 1
            q.extend([(y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)])
    return v


# --- Tách nền: trên y = 850 loang theo màu lạnh, dưới đó đất cùng tông giày nên khoanh tay ---
cold = (R <= np.maximum(G, B) + 3) & (yy < 850)
seeds = [(0, x) for x in range(W)] + [(y, 0) for y in range(850)] + [(y, W - 1) for y in range(850)]
seeds += [(845, x) for x in (390, 560, 700)]
back = flood(cold, seeds)
# khe tóc: chỉ những mảng lạnh kín nằm trong tóc
for x0, y0, x1, y1 in ((595, 125, 640, 145), (535, 135, 562, 195), (755, 255, 805, 345), (690, 280, 750, 340), (640, 470, 715, 520)):
    back |= cold & (B > R + 6) & (xx > x0) & (xx < x1) & (yy > y0) & (yy < y1)
low = Image.new('1', (W, H))
d = ImageDraw.Draw(low)
for poly in (
    [(457, 849), (460, 900), (457, 909), (440, 920), (425, 933), (422, 943), (424, 951), (440, 957), (455, 957), (470, 954), (486, 947), (508, 941), (511, 930), (508, 913), (512, 893), (518, 870), (521, 849)],
    [(576, 849), (595, 862), (605, 885), (615, 905), (617, 920), (620, 950), (622, 960), (640, 967), (655, 968), (668, 965), (678, 957), (678, 946), (667, 921), (664, 905), (661, 885), (661, 849)],
    [(745, 849), (741, 868), (732, 897), (766, 877), (776, 857), (779, 849), (783, 859), (796, 849)],
    [(370, 849), (382, 866), (383, 849)],
    [(455, 849), (455, 855), (470, 860), (520, 860), (524, 849)],
):
    d.polygon(poly, fill=1)
fg = np.where(yy < 850, ~back, np.asarray(low))
body = flood(fg, [(600, 560)])
r = np.array(ImageEnhance.Color(ImageEnhance.Brightness(img).enhance(1.14)).enhance(1.12)).astype(float)

# --- Lưới ô: mỗi ô lấy màu chính, ưu tiên nét tối và vệt sáng ---
x0, y0, C, h, w = 358, 122, 846 / 150, 151, 80
g = np.zeros((h, w, 3))
M = np.zeros((h, w), bool)
wt = np.array([.3, .59, .11])
for j in range(h):
    for i in range(w):
        s = np.s_[int(y0 + j * C):int(y0 + (j + 1) * C), int(x0 + i * C):int(x0 + (i + 1) * C)]
        m = body[s]
        if m.size == 0 or m.mean() < .45:
            continue
        k = r[s][m]
        L = k @ wt
        med = np.median(L)
        dark, light = L < med - 24, L > med + 34
        if dark.mean() > .3:
            k = k[dark]
        elif light.mean() > .36:
            k = k[light]
        elif (~dark).any():
            k = k[~dark]
        g[j, i] = np.median(k, axis=0)
        M[j, i] = 1


def nb(m):
    p = np.pad(m, 1).astype(int)
    return p[:-2, 1:-1] + p[2:, 1:-1] + p[1:-1, :-2] + p[1:-1, 2:]


for _ in range(2):
    M &= nb(M) >= 1
# làm phẳng mảng màu (lọc song phương trên lưới)
for _ in range(4):
    num, den = g.copy(), np.ones((h, w, 1))
    P, Q = np.pad(g, ((1, 1), (1, 1), (0, 0))), np.pad(M, 1)
    for e in range(3):
        for f in range(3):
            if e == f == 1:
                continue
            n, q = P[e:e + h, f:f + w], Q[e:e + h, f:f + w]
            k = np.exp(-((n - g) ** 2).sum(-1) / (2 * 15 ** 2)) * q
            num += n * k[..., None]
            den += k[..., None]
    g = num / den
g = np.clip((g - 110) * 1.1 + 112, 0, 255)
def hx(c):
    return tuple(int(c[t:t + 2], 16) for t in (1, 3, 5))


# --- Chất liệu: khoanh theo tọa độ ảnh gốc, vẽ từ sau ra trước, mỗi chất liệu một dải màu ---
RAMP = {
    'cape': '#43232a #5c3231 #75433a #8c5645',
    'cape_out': '#6b392c #93573a #b87a4a #d59c64 #ebbd85',
    'scarf': '#57292a #82452f #a9643c #c98652 #e3aa72',
    'tunic': '#28303f #394658 #4d5e70 #687c88 #8b9a99',
    'cloth': '#6b5036 #98784e #bd9b66 #dabd86 #efdcae',
    'pants': '#352e25 #4f4734 #6b6244 #887e58',
    'wrap': '#7d675a #b29c86 #d8c6ab #f1e5cd',
    'boot': '#40211c #643729 #885236 #a97048 #c7915f',
    'bracer': '#443025 #6b4d39 #94734f #bd9b70',
    'skin': '#cf7a6c #f3b094 #fccfb3 #ffe8d6',
    'band': '#554030 #7b6043 #9d7f56 #bd9e6f #d6bc8d',
    'hair': '#5e2519 #93452a #bf6a37 #d98a4e #efac6e #ffd6a0',
    'tip': '#54303f #80505f #a57282 #c4949c',
}
SLEEVE_L = [(461, 562), (432, 608), (445, 620), (455, 625), (470, 640), (475, 635), (475, 590), (465, 570)]
SLEEVE_R = [(655, 550), (622, 575), (618, 600), (625, 640), (640, 638), (656, 615), (690, 612), (697, 608), (672, 562)]
PARTS = [
    ('cape_out', [(403, 742), (385, 770), (355, 815), (357, 835), (380, 872), (383, 810), (400, 760)]),
    ('cape_out', [(676, 550), (725, 655), (780, 755), (810, 820), (805, 845), (766, 880), (728, 902), (748, 850), (752, 780), (740, 710), (700, 620)]),
    ('boot', [(415, 905), (512, 905), (515, 960), (415, 960)]),
    ('boot', [(612, 910), (670, 905), (685, 970), (615, 970)]),
    ('wrap', [(455, 852), (459, 908), (480, 915), (510, 915), (512, 893), (520, 855)]),
    ('wrap', [(592, 856), (615, 905), (617, 920), (640, 920), (666, 913), (664, 850)]),
    ('pants', [(451, 780), (448, 815), (440, 830), (453, 854), (480, 861), (520, 861), (537, 843), (537, 808), (530, 790)]),
    ('pants', [(562, 800), (574, 835), (576, 851), (600, 865), (628, 865), (660, 853), (671, 828), (656, 795), (650, 770), (600, 780)]),
    ('tunic', [(466, 700), (452, 730), (434, 775), (440, 785), (455, 792), (500, 806), (555, 808), (612, 798), (665, 775), (640, 720), (632, 700)]),
    ('cloth', [(476, 708), (485, 712), (483, 750), (468, 796), (454, 790)]),
    ('cloth', [(486, 706), (507, 710), (512, 780), (522, 807), (496, 807), (488, 750)]),
    ('tunic', [(462, 552), (476, 590), (474, 640), (467, 655), (474, 672), (632, 672), (636, 655), (632, 640), (616, 600), (620, 570), (640, 545), (530, 590)]),
    ('cloth', [(499, 578), (513, 620), (530, 600), (526, 588)]),
    ('cloth', [(541, 588), (576, 578), (515, 656), (515, 672), (492, 672), (491, 652)]),
    ('scarf', [(472, 512), (490, 528), (540, 540), (600, 520), (618, 500), (650, 522), (668, 533), (682, 562), (650, 545), (590, 580), (540, 590), (500, 580), (458, 556), (468, 540)]),
    ('cloth', SLEEVE_L), ('cloth', SLEEVE_R),
    ('skin', [(446, 622), (428, 655), (472, 675), (474, 640), (455, 627)]),
    ('skin', [(641, 634), (650, 665), (697, 658), (683, 613), (656, 617)]),
    ('cloth', [(470, 670), (630, 670), (632, 700), (620, 708), (560, 712), (466, 702)]),
    ('cloth', [(590, 690), (621, 755), (608, 760), (601, 773), (588, 712)]),
    ('cloth', [(566, 695), (558, 780), (575, 782), (577, 790), (588, 790), (578, 705)]),
    ('cloth', [(565, 680), (585, 676), (593, 685), (588, 704), (571, 701)]),
    ('skin', [(405, 708), (400, 742), (420, 760), (448, 750), (447, 715)]),
    ('skin', [(652, 712), (642, 740), (650, 765), (685, 769), (698, 745), (697, 720)]),
    ('bracer', [(424, 652), (472, 668), (472, 685), (447, 724), (405, 712)]),
    ('bracer', [(645, 662), (697, 651), (705, 662), (699, 727), (653, 718)]),
]
HEAD = [
    ('band', [(548, 203), (556, 189), (576, 184), (600, 192), (614, 210), (600, 208), (575, 203)]),
    ('band', [(400, 335), (430, 312), (485, 292), (560, 287), (600, 292), (665, 312), (716, 345), (712, 392), (660, 380), (600, 364), (540, 357), (480, 360), (404, 397), (396, 375)]),
    ('band', [(712, 370), (726, 385), (724, 405), (708, 403)]),
    ('band', [(722, 395), (765, 408), (802, 454), (768, 470), (752, 435)]),
    ('band', [(706, 405), (725, 402), (772, 500), (735, 512), (716, 516), (712, 450)]),
]
# lọn mái đè lên băng trán
LOCKS = [[(396, 305), (445, 272), (432, 312), (418, 352), (409, 322)], [(446, 285), (492, 268), (468, 318), (454, 360), (442, 325)],
         [(480, 296), (506, 268), (494, 304), (483, 340), (475, 315)], [(566, 266), (602, 282), (605, 330), (592, 300)],
         [(602, 280), (636, 285), (635, 322), (624, 352), (614, 318)], [(636, 280), (668, 302), (673, 346), (652, 314)]]


def area(pts):
    q = Image.new('L', (w * 8, h * 8))
    ImageDraw.Draw(q).polygon([((u - x0) / C * 8, (v - y0) / C * 8) for u, v in pts], fill=255)
    return np.asarray(q.resize((w, h), Image.BOX)) >= 128


lum = g @ wt
name = np.full((h, w), 'cape', dtype='U8')
pid = np.zeros((h, w), int)
neck = area([(340, 100), (820, 100), (820, 512), (650, 512), (620, 500), (585, 517), (540, 524), (500, 517), (470, 500), (462, 522), (340, 522)])
for t, (k, pts) in enumerate(PARTS, 1):
    m = area(pts) & M & ~neck
    name[m], pid[m] = k, t
skin = area([(532, 522), (585, 516), (585, 524), (560, 536), (530, 536)])
name[skin], pid[skin] = 'skin', 60
m = M & neck
name[m], pid[m] = 'hair', 70
m &= (g[..., 2] > g[..., 1] - 4) & (lum < 170) & (np.arange(w)[None] > 46)
name[m] = 'tip'
for t, (k, pts) in enumerate(HEAD, 71):
    m = area(pts) & M
    name[m], pid[m] = k, t
for pts in LOCKS:
    m = area(pts) & M
    name[m], pid[m] = 'hair', 80
face = area([(440, 366), (590, 362), (690, 410), (690, 480), (640, 480), (590, 517), (540, 524), (480, 508), (455, 470), (440, 440)]) & neck
m = face & (g[..., 0] > 222) & (g[..., 1] > 172) & (g[..., 2] > 138) & ~area([(484, 358), (560, 358), (552, 432), (520, 425), (495, 400)])
m |= area([(500, 445), (560, 445), (570, 470), (625, 468), (622, 490), (585, 515), (540, 523), (495, 512), (470, 490), (470, 474)])
name[m], pid[m] = 'skin', 90
m = area([(661, 425), (668, 414), (679, 417), (687, 438), (681, 460), (663, 471), (658, 455)]) & M
name[m], pid[m] = 'skin', 85
for k, ramp in RAMP.items():
    m = (name == k) & M
    c = np.array([hx(v) for v in ramp.split()], float)
    lo, hi = np.percentile(lum[m], (6, 95))
    t = np.clip((lum[m] - lo) / max(hi - lo, 1), 0, .999) * len(c)
    if k == 'skin':
        t = np.maximum(t, 1)
    g[m] = c[t.astype(int)]
g[pid == 90] = hx('#ffe8d6')
# băng tay, quấn chân: ảnh gốc quá nhiều vân nên tô phẳng rồi kẻ lại từng vòng quấn
for t, (k, pts) in enumerate(PARTS, 1):
    if k in ('bracer', 'wrap'):
        m = pid == t
        xs = np.where(m)[1]
        u = (np.arange(w)[None] - xs.min()) / (np.ptp(xs) + 1) * np.ones((h, 1))
        c = [hx(v) for v in RAMP[k].split()]
        g[m & (u < .4)], g[m & (u >= .4)], g[m & (u > .75)] = c[3], c[2], c[1]
name[pid == 85] = 'ear'


def gl(kind, c, *pts):
    q = Image.new('L', (w, h))
    ImageDraw.Draw(q).line([(int((u - x0) / C), int((v - y0) / C)) for u, v in pts], fill=255)
    g[(np.asarray(q) > 0) & (name == kind)] = hx(c)


for pts in ([(424, 670), (466, 686)], [(418, 694), (462, 672)], [(410, 700), (450, 716)], [(647, 682), (702, 668)], [(650, 700), (702, 686)], [(650, 688), (700, 710)]):
    gl('bracer', '#443025', *pts)
for pts in ([(458, 871), (514, 890)], [(458, 893), (518, 868)], [(458, 902), (510, 906)], [(594, 880), (662, 868)], [(602, 884), (664, 902)], [(610, 906), (662, 886)]):
    gl('wrap', '#8b7160', *pts)
for pts in ([(468, 683), (562, 690)], [(466, 698), (540, 694)], [(594, 692), (632, 684)]):
    gl('cloth', '#7d5f3c', *pts)
# nét viền lọn mái trên băng trán, chân tóc, vành tai
for pts in ([(409, 322), (418, 350), (432, 312), (445, 278)], [(442, 325), (454, 358), (468, 318), (490, 275)], [(475, 315), (483, 338), (494, 304)],
            [(570, 268), (592, 300), (605, 328), (603, 290)], [(606, 290), (614, 318), (624, 350), (635, 318)], [(640, 290), (652, 314), (673, 344), (668, 304), (640, 272)],
            [(610, 225), (640, 250), (662, 275)], [(618, 212), (655, 235), (690, 270)], [(520, 228), (485, 242), (460, 270)],
            [(620, 165), (660, 172), (690, 205), (720, 235)], [(585, 175), (605, 150), (635, 145)], [(640, 385), (668, 402), (662, 440), (650, 490)], [(412, 400), (412, 440), (430, 475)]):
    gl('hair', '#7a3520', *pts)
gl('ear', '#a8544a', (668, 430), (671, 440), (664, 455))
g[area([(661, 408), (672, 405), (694, 420), (694, 455), (676, 474), (660, 476)]) & (pid < 85) & (name != 'band') & M] = hx('#5e2519')
# nét ngăn hai mảng: vẽ lên mảng nằm sau
flat = g.copy()
for y in range(h):
    for x in range(w):
        if not M[y, x] or not 0 < pid.max() or pid[y, x] >= 70:
            continue
        for e, f in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            if 0 <= y + e < h and 0 <= x + f < w and M[y + e, x + f] and pid[y + e, x + f] > pid[y, x]:
                g[y, x] = flat[y, x] * .3 + np.array([22, 12, 18])
                break


OX, OY = 22, 2
o = np.zeros((h + 10, w + 44, 4), 'uint8')
o[OY:OY + h, OX:OX + w, :3] = np.where(M[..., None], g, 0)
o[OY:OY + h, OX:OX + w, 3] = M * 255


def rows(x, y, rs, key):
    for j, q in enumerate(rs):
        for i, ch in enumerate(q):
            if ch in key:
                o[OY + y + j, OX + x + i] = (*hx(key[ch]), 255)


def seg(x1, y1, x2, y2, c):
    q = Image.new('L', (w, h))
    ImageDraw.Draw(q).line([(x1, y1), (x2, y2)], fill=255)
    m = (np.asarray(q) > 0) & M
    o[OY:OY + h, OX:OX + w][m] = (*hx(c), 255)


# --- Vẽ tay: mắt, mày, má, mũi, miệng ---
K = {'S': '#ffe8d6', 's': '#fccfb3', 'L': '#2a1214', 'W': '#ffffff', 'w': '#d9c8d2', 'D': '#54281c', 'M': '#a4602a',
     'B': '#e8a636', 'b': '#ffe27e', 'p': '#ffab98', 'm': '#a8544a', 'h': '#5a2418'}
rows(14, 51, [
    "...LLLLL....",
    "LLLLLLLLLLL.",
    ".LLLDDDDDDLL",
    ".LWwDWWDDDL.",
    "..WWDWWDDDD.",
    "..WWDDDLDMD.",
    "..SWDMDLDMD.",
    "..SWDMBBBMD.",
    "..SSDBbbbBD.",
    "..SSSDbbBDS.",
    "..SSSSDDDSS."], K)
rows(35, 49, [
    ".....LLLLLLLL..",
    "...LLLLLLLLLLLL",
    ".LLLLDDDDDDDLLL",
    "LLWDDDDDDDDDDwL",
    "..WDWWDDDDDDDWL",
    "..WDWWDDLLDMDW.",
    "..WDDDDDLLDMDW.",
    "..SDMMDDDDMMDW.",
    "..SDMBBBBBBMDS.",
    "..SDBBbbbbBBDS.",
    "..SSDBbbbbBDSS.",
    "..SSSDDDDDDSSS."], K)
rows(18, 64, ["p.p.p"], K)
rows(41, 63, ["p.p.p"], K)
rows(29, 63, ["s"], K)
rows(30, 67, ["mmmm"], K)
for q in ((16, 48, 25, 51), (17, 49, 24, 51), (36, 48, 45, 44), (37, 48, 44, 45)):
    seg(*q, K['h'])

# --- Viền ngoài 1 ô, sẫm theo màu kề bên ---
al, src = o[..., 3] > 0, o.copy()
for y in range(al.shape[0]):
    for x in range(al.shape[1]):
        if al[y, x]:
            continue
        n = [src[y + e, x + f, :3].astype(float) for e, f in ((0, 1), (0, -1), (1, 0), (-1, 0))
             if 0 <= y + e < al.shape[0] and 0 <= x + f < al.shape[1] and al[y + e, x + f]]
        if n:
            o[y, x] = (*np.clip(np.mean(n, axis=0) * .13 + np.array([26, 14, 22]), 0, 255).astype(int), 255)

# --- Bóng chân, tia sáng, đom đóm như trong ảnh gốc ---
bot = Image.new('RGBA', (o.shape[1], o.shape[0]))
ImageDraw.Draw(bot).ellipse([OX + 4, OY + 142, OX + 68, OY + 154], fill=hx('#a9a7dc'))


def star(x, y, n, c, e):
    pts = {(x + t, y) for t in range(-n, n + 1)} | {(x, y + t) for t in range(-n, n + 1)}
    for p, q in pts:
        for s, t in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if (p + s, q + t) not in pts:
                bot.putpixel((p + s, q + t), (*hx(e), 255))
    for p in pts:
        bot.putpixel(p, (*hx(c), 255))


for x, y, n in ((9, 62, 3), (116, 104, 3), (112, 18, 2), (12, 112, 1), (18, 20, 1), (108, 86, 1), (5, 88, 1)):
    star(x, y, n, '#fff0b8', '#d9a04a')
bot.alpha_composite(Image.fromarray(o))
bot = bot.crop(bot.getbbox())
big = Image.new('RGBA', (bot.width * 8 + 8, bot.height * 8 + 8))
big.paste(bot.resize((bot.width * 8, bot.height * 8), 0), (4, 4))
os.makedirs(os.path.dirname(OUT), exist_ok=True)
big.save(OUT)
print(OUT, big.size)

# --- Ảnh đầu: cắt 64 x 64 ô quanh mặt, mỗi ô 2 px, bỏ bóng và tia sáng ---
Image.fromarray(o).crop((OX - 1, OY + 11, OX + 63, OY + 75)).resize((128, 128), 0).save(OUT.replace('_character.png', '_portrait.png'))
