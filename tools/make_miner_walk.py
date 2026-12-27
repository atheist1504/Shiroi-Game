# Hình đi 8 hướng của Thợ mỏ (gacha_char_04, 2026-12-27), dựng từ chính ảnh toàn thân (make_miner_art.py) để giống ảnh đại diện.
# Khung 160x170, 4 cột x 8 hàng: xuống, lên, trái, phải, xuống-trái, xuống-phải, lên-trái, lên-phải. Cột 0, 2 đứng; 1, 3 bước.
# Mỗi ô 2 px. Đầu phóng to, thân thu ngắn cho mập như các nhân vật khác.
# Chạy ở thư mục gốc: python -X utf8 tools/make_miner_walk.py, rồi Godot --headless --path . --import
import numpy as np
from PIL import Image
import make_miner_art as art

A = art.whole.copy()         # ảnh gốc đã bỏ nền (939x1056)
A[905:, 380:458] = 0         # bỏ bóng chân
A[905:, 526:588] = 0
A[905:, 680:] = 0
A[942:, 526:] = 0
A[953:] = 0
W, H, CX = 80, 85, 40
OUT = (30, 18, 26, 255)
P = dict(k=OUT, h=(222, 215, 206, 255), H=(188, 182, 178, 255), g=(150, 143, 150, 255), G=(104, 96, 110, 255),
         b=(128, 96, 76, 255), B=(100, 74, 60, 255), d=(68, 48, 42, 255), n=(252, 204, 170, 255), N=(228, 158, 126, 255), r=(236, 150, 124, 255),
         l=(150, 100, 64, 255), L=(116, 74, 50, 255), m=(80, 50, 40, 255), t=(208, 184, 146, 255), T=(164, 138, 106, 255), q=(120, 96, 76, 255),
         s=(190, 196, 208, 255), y=(255, 226, 130, 255), u=(74, 104, 146, 255), U=(52, 74, 110, 255), w=(255, 252, 246, 255), a=(150, 92, 46, 255), A=(214, 148, 70, 255), e=(74, 40, 30, 255), f=(253, 222, 194, 255), o=(226, 150, 58, 255), O=(150, 92, 40, 255), c=(140, 164, 204, 255))


def new():
    return np.zeros((H, W, 4), np.uint8)


def shrink(src, w, h):
    """Thu về w x h ô, giữ màu gọn và mép dứt khoát."""
    f = src.astype(float)
    f[..., :3] *= f[..., 3:4] / 255
    chans = [np.asarray(Image.fromarray(f[..., i].astype(np.float32)).resize((w, h), Image.BOX)) for i in range(4)]
    al = chans[3]
    rgb = np.dstack(chans[:3]) / np.maximum(al, 1)[..., None] * 255
    mid = rgb.mean(2, keepdims=True)
    rgb = np.clip((rgb - mid) * 1.12 + (mid - 118) * 1.14 + 114, 0, 255)   # nét hơn sau khi thu nhỏ
    o = np.zeros((h, w, 4), np.uint8)
    o[..., :3] = rgb
    o[..., 3] = np.where(al > 120, 255, 0)
    return o


def warp(y0, y1, stops):
    """Lấy các cột ảnh gốc theo mốc [(cột ảnh gốc, vị trí đích 0..1)], để xoay mặt/thân sang hướng khác."""
    n = 720
    xs = np.interp((np.arange(n) + .5) / n, [s[1] for s in stops], [s[0] for s in stops]).astype(int)
    return A[y0:y1][:, xs]


def put(c, src, x, y):
    for j in range(src.shape[0]):
        for i in range(src.shape[1]):
            if src[j, i, 3] and 0 <= y + j < H and 0 <= x + i < W:
                c[y + j, x + i] = src[j, i]


def draw(c, x, y, rows):
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch in P:
                c[y + j, x + i] = P[ch]


def rim(c):
    a = c[..., 3] > 0
    p = np.pad(a, 1)
    inner = p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:]
    c[a & ~inner] = OUT
    return c


def dark(a, k):
    a = a.copy()
    a[..., :3] = (a[..., :3] * k).astype(np.uint8)
    return a


HY, HH = 5, 46     # hàng đầu tiên và chiều cao đầu
BY = 46            # vai


EYE = ['.eeeee.', 'eekkkee', 'ewkwkaw', '.wkkkaw', '.waAAaw', '..aAAa.', '...NN..']


def eyes(c, y, *xs, left=-4):
    """Vẽ lại mắt to, rõ như ảnh đại diện (thu nhỏ thì mắt bị nhòe)."""
    for x, back in xs:
        for j in range(-1, 7):
            for i in range(left, 5):
                if c[y + j, x + i, 3] and c[y + j, x + i, 0] < 245 and not (i in (-4, 4) and c[y + j, x + i, :3].sum() > 420):
                    c[y + j, x + i] = P['f']
        draw(c, x - 3, y, [q[::-1] for q in EYE] if back else EYE)


def beard(src, lo, dl, hi, dh):
    """Dưới tai chỉ giữ chòm râu thon dần, bỏ vai và cuộn chăn."""
    for y in range(348, src.shape[0]):
        src[y, :int(lo + (y - 348) * dl)] = 0
        src[y, int(hi - (y - 348) * dh):] = 0


def head_dr():
    c = new()
    src = A[167:592, 280:712].copy()
    beard(src, 150, 1.9, 405, .9)
    put(c, shrink(src, 47, HH), CX - 27, HY)
    eyes(c, HY + 25, (CX - 2, 0), (CX + 11, 1))
    return rim(c)


def head_front():
    c = new()
    keep = A[375:520, 280:398].copy()
    A[375:520, 280:398] = 0                    # bỏ đuôi khăn
    src = warp(167, 592, [(338, 0), (400, .07), (592, .5), (672, .88), (712, 1)])
    A[375:520, 280:398] = keep
    beard(src, 135, 2.6, 640, 2.8)
    put(c, shrink(src, 43, HH), CX - 21, HY)
    for y in range(HY + 20, HY + 37):         # tai và tóc mai bên phải theo bên trái
        c[y, CX + 14:CX + 22] = c[y, CX - 21:CX - 13][::-1]
    eyes(c, HY + 25, (CX - 8, 0), (CX + 8, 1))
    return rim(c)


def head_right():
    c = new()
    src = warp(167, 592, [(280, 0), (338, .13), (440, .42), (600, .93), (612, 1)])
    beard(src, 290, 3.6, 720, 0)
    n = src.shape[1]
    for y in range(src.shape[0]):             # mép trán, mặt, râu cong dần
        cut = 0
        if y < 95: cut = int((95 - y) * 1.5)
        elif y > 330: cut = int((y - 330) * 1.1)
        elif 175 < y < 300: cut = 22
        if cut: src[y, n - cut:] = 0
    put(c, shrink(src, 44, HH), CX - 24, HY)
    eyes(c, HY + 25, (CX + 6, 0), left=-7)
    x = CX + 18
    draw(c, x, HY + 28, ['Nk..', 'nNk.', 'nnNk', 'nNNk', 'Nkk.'])   # mũi
    draw(c, x - 1, HY + 33, ['hhhk', 'HhhhHk', 'gHhhk', 'HHHk'])     # ria
    return rim(c)


def head_up():
    f = head_front()
    c = new()
    a = f[..., 3] > 0
    c[:HY + 19] = f[:HY + 19]
    lo = [30, 32, 31, 33, 35, 34, 33, 36, 37, 35, 34, 37, 38, 36, 35, 37, 39, 38, 36, 37, 39, 37, 35, 38, 37, 35, 36, 38, 36, 34, 35, 36, 34, 32, 33, 34, 32, 31, 30]
    for i, end in enumerate(lo):
        end += 5
        x = CX - 19 + i
        for r in range(17, end + 1):
            sl = i + (1 if i > 19 else -1) * ((r - 17) // 5)
            ch = 'h' if sl % 8 in (1, 2, 3, 4) else 'H'
            if r < 20: ch = 'g' if r < 19 else 'H'
            if r > 27 + (i * 5) % 4: ch = 'H' if sl % 8 in (1, 2, 3) else 'g'
            if r > end - 3 and i % 5 == 2: ch = 'G'
            if abs(i - 19) > 17: ch = 'g'
            c[HY + r, x] = P[ch]
    band = [16, 15, 14, 13, 12, 11, 11, 10, 10, 10]                   # dải khăn cong ôm sau đầu
    for x in range(CX - 21, CX + 22):
        d = abs(x - CX)
        top = HY + 11 + d * d // 160
        for r in range(8):
            if 0 <= top + r < H and (a[top + r, x] or d < 19):
                c[top + r, x] = P['k' if r == 7 else 'd' if r == 6 else 'bBbbBbbB'[(x * 3 + r * 5) % 8] if r else 'B']
    draw(c, CX - 7, HY + 11, ['..kkk...kkk...', '.kbbBk.kBbbk..', 'kbBdBkkBdBbbk.', 'kBbbddkddbbBk.', '.kkBdkbbkdBkk.', '...kkkbbkkk...', '..kbBkkkkBbk..',
                             '..kbBk..kBbk..', '.kbBdk..kdBbk.', '.kBbk....kbBk.', '.kBdk....kdBk.', '..kk......kk..'])
    return rim(c)


def head_ur():
    b = head_up()
    c = new()
    put(c, b, -1, 0)
    # tai, má và chòm râu ló ra bên phải
    draw(c, CX + 12, HY + 21, ['.GHnnk...', 'GnnGnnNk.', 'GnrNGnnnk', 'GnrNGnnNk', 'GNnNGHhk.', '.GNGHhhhk', '.GHhhhhHk', '.GHhhHhhk', '.GHhhhHk.', '..GHhhhk.', '..GHhHk..', '...GHk...', '....k....'])
    return rim(c)


def leg_near():
    s = A[800:953, 452:552].copy()
    s[:50, 80:] = 0
    return shrink(s, 12, 14)


def leg_far():
    s = A[790:942, 574:684].copy()
    return shrink(s, 13, 14)


LN, LF = leg_near(), leg_far()
HIP = 65


def legs(kind, st):
    c = new()
    near, far = {0: (0, 0), 1: (0, 3), 2: (0, 0), 3: (3, 0)}[st]
    if kind == 'side':
        if st in (0, 2):
            put(c, dark(LF, .62), CX - 2, HIP)
            put(c, LF, CX - 7, HIP + 1)
        else:
            front, back = (LF, dark(LF, .62)) if st == 1 else (dark(LF, .62), LF)
            pair = [(back, -1), (front, 1)] if st == 1 else [(front, 1), (back, -1)]
            for l, s in pair:
                for y in range(14):
                    put(c, l[y:y + 1], CX - 5 + round(s * y * 7 / 13), HIP + 1 + y - (2 if s < 0 else 0))
        return c
    L, R_ = (LN, LN[:, ::-1]) if kind == 'front' else (LN, LF)
    for l, x, up in ((R_, CX + (1 if kind == 'front' else 2), far), (L, CX - 13, near)):
        l = dark(l, .8) if up else l
        put(c, l[:7], x, HIP + 1)
        put(c, l[7:], x, HIP + 8 - up)
    return c


def swing(t, a0, a1, top, dy):
    """Nhấc hoặc hạ một cánh tay dy ô."""
    if dy == 0:
        return
    arm = t[top:, a0:a1].copy()
    t[top:, a0:a1] = 0
    if dy > 0:
        t[top:top + dy, a0:a1] = arm[:1]
        t[top + dy:, a0:a1] = arm[:-dy]
    else:
        t[top:top + arm.shape[0] + dy, a0:a1] = arm[-dy:]


def lamp(c, x, y):
    draw(c, x, y, ['..kk..', '.kook.', 'koooOk', 'kywyOk', 'kywyOk', 'koyyOk', 'kOOOOk', '.kkkk.'])


def torso_front(sw):
    c = new()
    src = warp(545, 835, [(398, 0), (470, .2), (600, .5), (655, .8), (716, 1)])
    t = shrink(src, 42, 23)
    n = t.shape[1]
    t[:, n - 9:] = t[:, :9][:, ::-1]          # hai tay buông như nhau
    for y, d in ((0, 5), (1, 3), (2, 2), (3, 1), (4, 1)):
        t[y, :d] = 0
        t[y, n - d:] = 0
    swing(t, 0, 9, 8, sw)
    swing(t, n - 9, n, 8, -sw)
    put(c, t, CX - 21, BY)
    lamp(c, CX - 11, BY + 11)
    return c


def torso_dr(sw):
    c = new()
    src = A[512:835, 306:718].copy()
    t = shrink(src, 48, 26)
    put(c, t, CX - 29, BY - 3 + (1 if sw else 0))
    lamp(c, CX - 9, BY + 11)
    return c


PACK = ['..kkkkkkkkkkkkkkkkkkkkk..', '.kTttttttttttttttttttTk.', 'kTqtTttTttmLttttttmLtTqTk'[:25], 'kTqtttttttmLttttttmLttqTk', 'kTqTtTttTtmLtTttTtmLTtqTk', 'kqTTTTTTTTmLTTTTTTmLTTTqk',
        '.kkkkkkkkkkkkkkkkkkkkkkk.', '.kLllllllllllllllllllLLk.', '.kLlllllllllllllllllLLLk.', '.kLllllllllllllllllllLLk.', '.kkLLlllllllllllllllLkkk.', '.kLkkkLLlllllllLLkkkLLLk.', '.kLLLLkkkkLLLkkkkLLLLLmk.',
        'kkLLLLLLLLkykLLLLLLLLLmkk', 'klkLLLLLLLksLLLLLLLLLmklk', 'kLkLLLLLLLLLLLLLLLLLLmkLk', 'kLkLLLLLLLLLLLLLLLLLmmkLk', 'kmkmLLLLLLLLLLLLLLLmmmkmk', '.kkkmmmmmmmmmmmmmmmmmkkk.', '...kkkkkkkkkkkkkkkkkkk...']


def torso_back(sw):
    c = torso_front(sw)
    for y in range(BY, BY + 23):
        for x in range(CX - 11, CX + 12):
            if c[y, x, 3]:
                c[y, x] = P['B'] if y > BY + 17 else P['U']
    draw(c, CX - 12, BY + 1, PACK)
    return c


def torso_side(sw):
    c = new()
    src = A[512:835, 306:590].copy()
    n = src.shape[1]
    src[:, n - 6:] = 0
    t = shrink(src, 40, 26)
    put(c, t, CX - 26, BY - 3)
    lamp(c, CX + 1 + sw, BY + 11)
    return c


VIEW = dict(down=('front', torso_front, head_front), up=('front', torso_back, head_up), right=('side', torso_side, head_right),
            dr=('34', torso_dr, head_dr), ur=('34', torso_back, head_ur))


def frame(v, st):
    kind, torso, head = VIEW[v]
    sw = {0: 0, 1: 1, 2: 0, 3: -1}[st]
    bob = 1 if st in (1, 3) else 0
    c = legs(kind, st)
    put(c, torso(sw), 0, 0)
    rim(c)
    h = head()
    put(c, h, 0, bob)
    return Image.fromarray(c)


def shadow():
    y, x = np.mgrid[0:170, 0:160]
    o = np.zeros((170, 160, 4), np.uint8)
    d = np.hypot((x + .5 - 80) / 34, (y + .5 - 157) / 8)
    o[..., :3] = (20, 15, 36)
    o[..., 3] = 97 * np.clip((1 - d) / .35, 0, 1)
    return Image.fromarray(o)


def main():
    order = [('down', 0), ('up', 0), ('right', 1), ('right', 0), ('dr', 1), ('dr', 0), ('ur', 1), ('ur', 0)]
    sheet = Image.new('RGBA', (640, 1360))
    for r, (v, flip) in enumerate(order):
        for s in range(4):
            f = frame(v, s)
            f = f.transpose(0) if flip else f
            fr = shadow()
            fr.alpha_composite(f.resize((W * 2, H * 2), 0))
            sheet.paste(fr, (s * 160, r * 170))
    sheet.save(art.OUT + 'walk_sheet_8dir.png')


if __name__ == '__main__':
    main()
