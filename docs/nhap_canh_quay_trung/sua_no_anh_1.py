# Ảnh 1 (Sương Ly nhìn từ sau): cánh nơ bên phải to bằng cánh trái (chủ dự án chọn), lật từ cánh trái để giữ nếp gấp gốc.
# Trên tóc: mép tối mảnh và bóng đổ; chỗ nhô ra nền trời: viền sáng như cánh trái.
# Chạy sau make_pull_scene.py, trên bản ô pixel 320x180.
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

N = "docs/nhap_canh_quay_trung/"
art = Image.open(N + "gacha_special_01_scene_1.png").convert("RGB")
src = np.asarray(art).astype(int)
LOOP = [(104, 52), (101, 49), (97, 46), (93, 44), (89, 42), (86, 41), (79, 41), (78, 43), (78, 47), (79, 50), (80, 53), (80, 55), (77, 57), (73, 58), (72, 60), (73, 63), (75, 65), (76, 67), (79, 67), (83, 65), (88, 63), (94, 61), (104, 61)]
SUM = 211  # cột x lật thành SUM - x
TOP, LOW = 55, 67  # cánh dưới: kéo dãn từ hàng TOP xuống


def drop(x):
    # Cánh dưới dãn thêm khoảng một ô ở cột x, càng ra ngoài càng nhiều.
    return 1.0 + 0.6 * min(1.0, max(0.0, (x - 108) / 22))


mask = Image.new("L", art.size)
# Cánh trên lật y nguyên; cánh dưới đặt tay để góc ngoài đầy và chạm đúng hàng thấp nhất của cánh trái (hàng 68).
LOWER = [(131, 55), (134, 57), (138, 58), (139, 60), (138, 63), (137, 66), (136, 68), (131, 68), (126, 66), (121, 64), (115, 62), (107, 61)]
ImageDraw.Draw(mask).polygon([(SUM - x, y) for x, y in LOOP if y <= TOP] + LOWER, fill=255)
size = lambda m, f: np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(f)) > 0
whole = np.asarray(mask) > 0
inner = size(whole, ImageFilter.MinFilter(3))
sky = (src[..., 0] < 100) & (src[..., 2] > src[..., 0] + 40)
sky[:, :132] = False
pin = ((src[..., 0] - src[..., 2] > 12) & (src[..., 0] > 120)) | (np.abs(np.arange(320) - 105)[None] + np.abs(np.arange(180) - 57)[:, None] < 9)
pin[:, 116:] = False
out = src.copy()
# Bóng đổ mềm xuống tóc.
for step, tone in ((2, 0.88), (1, 0.76)):
    shadow = np.roll(whole, (step, 0), (0, 1)) & ~whole & ~sky
    out[shadow] = (src[shadow] * np.array([tone, tone * 0.97, min(1, tone * 1.1)])).astype(int)
for y, x in zip(*np.nonzero(whole)):
    from_y = y if y <= TOP else TOP + (y - TOP) * (LOW - TOP) / (LOW - TOP + drop(x))
    c = src[round(from_y), SUM - x]
    if c.sum() > 300:  # điểm viền sáng lọt vào
        c = np.array([60, 41, 122])
    out[y, x] = c if inner[y, x] else (c * 0.62).astype(int)
rim = size(whole, ImageFilter.MaxFilter(3)) & ~whole
rim[:, :134] = False
out[rim] = (214, 186, 240)
out[pin] = src[pin]
Image.fromarray(out.astype(np.uint8)).save(N + "gacha_special_01_scene_1_no_hai_ben.png")
