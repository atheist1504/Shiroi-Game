# Quái, boss (mảng 5)

Trạng thái: phần dưới là những gì source có. Hình quái vẫn là icon Godot nhuộm màu (chờ mảng 9).

## Quái hiện có

| Mã | Ở đâu | Máu | Sát thương | Rơi | KN |
|---|---|---|---|---|---|
| `slime` | Rừng Nguyệt Ảnh, mỏ, Tàn Tích | 60 | 10 | Gel 70%, Tinh thể Phong 10% | 10 |
| `wolf`, `wolf_alpha` | Đêm đầu (sinh lúc chạy) | | | Nanh sói | 15, 60 |
| `slime_boss` | Thủ Lĩnh Slime (`test_boss.gd`) | | | | 100 |
| `slime_moss` (Slime rêu) | Phía tây, ven hồ tây nam (`west_lands`), 4 con | 90 | 12 | Thảo dược 60% | 15 |
| `slime_moss_elite` (Slime rêu tinh anh) | Phía tây, 1 con | 360 | 20 | 2 Tinh thể Phong (chắc chắn) | 80 |
| `slime_rock` (Slime đá) | Phía đông (`east_lands`), 5 con | 140 | 16 | Quặng sắt 50% | 20 |
| `slime_rock_elite` (Slime đá tinh anh) | Phía đông, 1 con | 520 | 26 | Vàng khối (chắc chắn) | 100 |

- (2026-12-19) Loài theo vùng dùng chung `slime.tscn`, chọn bằng `variant` (`slime.gd`, bảng `VARIANTS`: màu, cỡ, máu, sát thương, tốc độ, đồ rơi). Bản tinh anh to gấp 1,7–1,8 lần, khung va chạm to theo. Tên "Slime rêu / Slime đá" là tên tạm Claude đặt, chưa hiện trong game.
- Chỗ đặt (`main.tscn`, `WestSlime1..5`, `EastSlime1..6`) chọn bằng cách dò đất đi được (cỏ/rừng/đất/cát) có đường từ Trại.
- Quái đột kích: xem `docs/CAN_CU.md` (mạnh dần theo tổng cấp công trình).

## Đòn dậm đất của tinh anh

(2026-12-19) Hai tinh anh có đòn dậm đất (`slime.gd`, khóa `slam` trong `VARIANTS`): tới gần người chơi (64–70) thì đứng gồng, dưới chân hiện vòng đỏ với phần tô lớn dần; hết gồng thì trúng mọi thứ trong vòng. Đang gồng thì bị đánh không ngắt đòn. Lướt né lúc dậm thì miễn sát thương (như đòn cắn).

| Tinh anh | Bán kính | Sát thương | Gồng | Hồi |
|---|---|---|---|---|
| Slime rêu tinh anh | 64 | ×1,3 | 1,0 giây | 7 giây |
| Slime đá tinh anh | 56 | ×1,6 | 0,9 giây | 6 giây |

Ảnh: `docs/screenshots/tinh_anh_dam_dat.png`.

## Hồi sinh

(2026-12-19) Quái đặt sẵn trên bản đồ chết thì hồi lại tại chỗ cũ, đầy máu, sau `respawn_seconds` = 300 giây giờ game (đồng hồ chỉ chạy khi chơi), và chỉ khi người chơi cách chỗ đó từ 320 trở lên. Quái sinh lúc chạy (đêm đầu, đột kích) không hồi. Giờ chết (`dead_at`) lưu cùng save; save cũ không có thì tính từ lúc nạp. Thủ Lĩnh Slime dùng script riêng, chưa hồi.

## Chưa làm

- Hình riêng cho từng loài; đòn đặc trưng thứ hai (vd. phun chất làm chậm).
- Nhiệm vụ cho vùng tây/đông (cần chủ dự án định hình).
- Tên vùng tây/đông trên bản đồ (dính lore, chờ chủ dự án).
