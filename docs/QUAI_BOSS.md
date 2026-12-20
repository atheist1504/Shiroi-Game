# Quái, boss (mảng 5)

Trạng thái: phần dưới là những gì source có. Hình quái: pixel art vẽ bằng code (2026-12-19), xem mục Hình quái.

## Quái hiện có

| Mã | Ở đâu | Máu | Sát thương | Rơi | KN |
|---|---|---|---|---|---|
| `slime` | Rừng Nguyệt Ảnh, mỏ, Tàn Tích | 60 | 10 | Gel 70%, Tinh thể Phong 10% | 10 |
| `wolf`, `wolf_alpha` | Đêm đầu (sinh lúc chạy) | | | Nanh sói | 15, 60 |
| `slime_boss` | Thủ Lĩnh Slime (`test_boss.gd`) | | | | 100 |
| `slime_moss` (Slime rêu) | Bờ biển tây nam (`west_lands`), 4 con | 90 | 12 | Thảo dược 60% | 15 |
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

## Hình quái

(2026-12-19) `tools/make_enemy_sprites.gd` vẽ pixel art bằng code vào `assets/enemies/<enemy_id>.png`; chạy lại tool rồi `--import` khi sửa. Mỗi ảnh 5 khung ngang cùng cỡ: 0–3 đi/nhún (lặp, nhanh hơn khi đang di chuyển), 4 ra đòn (gồng, cắn, dậm). Hình quay phải.

- `slime.gd` (`_setup_sheet`) nạp ảnh theo `enemy_id`, không có thì dùng `slime.png` (quái đột kích dùng slime thường). Cỡ hiển thị giữ như cũ: `SCALE_NORMAL` cũ theo icon 128px được đổi sang cỡ khung, nên `first_night.gd` vẫn đặt cỡ sói như trước.
- Thủ Lĩnh Slime (`test_boss.gd`) dùng `slime_boss.png`, khung 4 khi đập đất.
- (2026-12-21) Quái canh giữ đài đá (`altar_guardian.png`, slime to màu trăng): biến thể `altar_guardian` trong `slime.gd`, có `leash_radius` (không rời chỗ đứng quá bán kính, người chơi ra ngoài thì quay về). Dùng ở chuỗi Rừng Nguyệt Ảnh (`docs/NHIEM_VU.md`).
- Thay bằng hình vẽ tay/AI: giữ bố cục 5 khung ngang, cỡ khung tuỳ ý (game tự tính tỉ lệ theo bề ngang khung).
- Tinh anh dậm đất: ngoài vòng đỏ báo trước, lúc dậm có vết nứt toả ra và mảnh đá văng.

Ảnh: `docs/screenshots/quai_pixel.png`.

## Đàn quái di cư (đã làm 2026-12-20, chưa thử tay, chưa xem bằng mắt)

Giả định của Claude (số liệu, tuyến đường tự đặt, không dính lore). Code `scripts/monster_migration.gd` (nút `MonsterMigration` trong `main.tscn`), thêm `migrate_path` trong `slime.gd`; test `tests/test_monster_migration.gd`.
- Mỗi ngày của chu kỳ ngày đêm có 40% xảy ra (quay theo số ngày, tải save không đổi kết quả), bắt đầu khi đã qua 20% ngày.
- 4 slime thường xuất hiện ở đầu một trong 3 tuyến (Khu Rừng, Mỏ Sắt, Mỏ Vàng), đi chậm (60% tốc độ) theo lưới đường tới cuối tuyến, mỗi con lệch hàng để không chen nhau. Người chơi tới gần thì đánh như quái thường; đi xa thì đi tiếp. Báo "Một đàn slime đang di cư qua ...".
- Tới nơi hoặc quá 240 giây giờ game, con nào cách người chơi trên 320 px thì biến mất. Hạ cả 4 con thưởng thêm 40 vàng (ngoài đồ rơi thường).
- Không lưu quái di cư vào save (nhóm `no_save`); cờ `migration_day` ghi ngày đã xét để không lặp lại. Lưu giữa lúc có đàn thì tải lại không còn đàn.
- Chưa kiểm đàn đi hết tuyến trong game thật (test chỉ kiểm có di chuyển); chưa có bão.

## Chưa làm

- Đòn đặc trưng thứ hai (vd. phun chất làm chậm).
- Nhiệm vụ cho vùng tây/đông (cần chủ dự án định hình).
- Tên vùng tây/đông trên bản đồ (dính lore, chờ chủ dự án).
