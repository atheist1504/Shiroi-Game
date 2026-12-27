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

| `spore_shroom` (Nấm phun) | Đồng hoa, 8 con (`ForestShroom1..8`) | 70 | 8 | Thảo dược 50% | 15 |
| `night_bat` (Dơi đêm) | Rừng quanh Trại, 4 con (`NightBat1..4`), chỉ ban đêm | 40 | 9 | Nấm phát sáng 25% | 12 |
| `rock_hog` (Nhím đá) | Mỏ Đá 2 con, Mỏ Vàng 1 con (`MineHog1..3`) | 170 | 22 | 2 Đá 70% | 25 |
| `hog_lord` (Nhím Đá Chúa, boss) | Mỏ Vàng, 1 con (`MineBossHogLord`) | 900 | 30 | 2 Vàng khối (chắc chắn) | 200 |

- (2026-12-19) Loài theo vùng dùng chung `slime.tscn`, chọn bằng `variant` (`slime.gd`, bảng `VARIANTS`: màu, cỡ, máu, sát thương, tốc độ, đồ rơi). Bản tinh anh to gấp 1,7–1,8 lần, khung va chạm to theo. Tên "Slime rêu / Slime đá" là tên tạm Claude đặt, chưa hiện trong game.
- Chỗ đặt (`main.tscn`, `WestSlime1..5`, `EastSlime1..6`) chọn bằng cách dò đất đi được (cỏ/rừng/đất/cát) có đường từ Trại.
- (2026-12-27) Giãn các chỗ quá dày, không bớt con nào, vẫn đúng loại nền: đồng hoa tây bắc còn 4 Nấm phun đứng thưa, 1 con sang đồng hoa phía nam; bầy sói phía nam dời về (1200, 1024), bầy phía đông về (2956, 1284); 1 slime rời đường tây Trại, 1 slime rời Mỏ Vàng. Nhiều nhất còn 4 con khác trong 200 px (trước là 7). Save lưu thêm `home_x/home_y`: save cũ nạp vào thì quái đặt sẵn đứng ở chỗ của bản đồ hiện tại.
- Quái đột kích: xem `docs/CAN_CU.md` (mạnh dần theo tổng cấp công trình).

## Ba loài mới (đã làm 2026-12-21, đã xem ảnh chụp, chưa thử tay)

Chủ dự án yêu cầu thêm quái cho đa dạng. Tên kiểu mô tả, không gắn lore (Claude đặt, đổi được); số liệu là giả định của Claude. Biến thể trong `slime.gd` (`VARIANTS`, khóa `behavior`), hình vẽ bằng code (`tools/make_enemy_sprites.gd`).
- **Nấm phun** (`spitter`): đi chậm, giữ khoảng cách (gần dưới 70 thì lùi). Người chơi trong 150 thì gồng 0,6 giây rồi phun một viên bào tử bay chậm (110/giây, tầm ~200, `scripts/spore_projectile.gd`); trúng thì mất máu và chậm 40% trong 2 giây. Lướt né thì xuyên qua, không bị chậm. Hồi 2,6 giây.
- **Dơi đêm** (`bat`): chỉ có ban đêm (cả đêm Kuro); ban ngày ẩn hẳn, không va chạm, không bị nhắm, về chỗ cũ và hồi đầy máu. Nhanh (95), lượn chữ chi khi bay tới rồi cắn như slime (gồng 0,22 giây).
- **Nhím đá** (`charger`): người chơi trong 150 thì gồng 0,8 giây, dưới chân có vạch đỏ dài dần chỉ hướng lăn; rồi cuộn tròn lăn thẳng 250/giây trong 0,6 giây, trúng người chơi một lần mỗi lần lăn. Đâm tường thì dừng và choáng 1,4 giây (lúc đánh dễ). Gần thì cắn thường.
- Người chơi có thêm `apply_slow` (`player.gd`).
- **Boss vùng mỏ: Nhím Đá Chúa** (`hog_lord`, to gấp đôi, thân sẫm gai vàng mắt đỏ). Đòn đặc trưng: gồng 1 giây rồi **lăn liên tiếp 3 lần**, giữa các lần gồng ngắn 0,45 giây và ngắm lại người chơi (vạch đỏ mỗi lần); đâm tường thì dừng cả chuỗi và choáng. Người chơi sát bên (dưới 60) thì dậm đất (bán kính 70, ×1,3, hồi 8 giây). Hồi sinh sau 1200 giây giờ game. Ảnh `docs/screenshots/boss_nhim_da_chua.png`.
- Test `tests/test_new_monsters.gd`. Ảnh `docs/screenshots/quai_nam_phun.png`, `quai_nhim_da.png`, `quai_doi_dem.png`.

## Đòn dậm đất của tinh anh

(2026-12-19) Hai tinh anh có đòn dậm đất (`slime.gd`, khóa `slam` trong `VARIANTS`): tới gần người chơi (64–70) thì đứng gồng, dưới chân hiện vòng đỏ với phần tô lớn dần; hết gồng thì trúng mọi thứ trong vòng. Đang gồng thì bị đánh không ngắt đòn. Lướt né lúc dậm thì miễn sát thương (như đòn cắn).

| Tinh anh | Bán kính | Sát thương | Gồng | Hồi |
|---|---|---|---|---|
| Slime rêu tinh anh | 64 | ×1,3 | 1,0 giây | 7 giây |
| Slime đá tinh anh | 56 | ×1,6 | 0,9 giây | 6 giây |

Ảnh: `docs/screenshots/tinh_anh_dam_dat.png`.

### Đòn thứ hai (2026-12-21, giả định của Claude, chưa thử tay)

- **Slime rêu tinh anh – vòng bào tử** (khóa `ring`): người chơi ở tầm trung (70–140, ngoài tầm dậm) thì đứng gồng 0,8 giây, quanh thân hiện 8 tia xanh dài dần; hết gồng phun 8 viên bào tử đều ra mọi phía (×0,6 sát thương, trúng thì chậm 2 giây như Nấm phun), rồi khựng lại. Hồi 9 giây; vào trận 3 giây đầu chưa dùng. Chết khi đang gồng thì không phun.
- **Slime đá tinh anh – mảnh đá văng** (khóa `shards_after_slam`): mỗi lần dậm đất xong văng 6 mảnh đá ra xung quanh (×0,5 sát thương, tốc độ 140, không làm chậm). Lùi ra ngoài vòng đỏ chưa chắc an toàn; đứng giữa hai mảnh hoặc lướt né thì tránh được.
- Hai loại đạn dùng chung `spore_projectile.gd` (biến `kind`: "spore" hoặc "shard"). Test `tests/test_elite_moves.gd`.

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

## Sói (đã làm 2026-12-25, chưa thử tay)

| Loài | Chỗ | Máu | Sát thương | Rơi | KN |
|---|---|---|---|---|---|
| `wolf` (Sói) | 5 con thay 5 slime (`Wolf1`–`Wolf5`): 2 quanh Trại, 1 Khu Rừng, 2 phía nam; thêm 3 bầy 2026-12-26 (`PackSouth` 4, `PackWest` 3, `PackEast` 4) | 80 | 12 | Nanh sói 60% | 15 |
| `wolf_snow` (Sói tuyết) | 15 con rải trên núi băng | 190 | 24 | 2 Nanh sói 80% | 35 |
| `wolf_snow_alpha` (Sói Tuyết Đầu Đàn, boss) | Đỉnh tuyết giữa (1032, -776), không đi quá 320 | 1300 | 34 | 3 Tinh ngân chắc chắn | 300 |

Boss lao thẳng 2 lần, phun 10 mảnh băng làm chậm, tới gần thì dậm đất; hồi sinh sau 20 phút.

## Chưa làm

- Đòn đặc trưng thứ hai cho tinh anh (đã có phun làm chậm ở Nấm phun).
- Nhiệm vụ cho vùng tây/đông (cần chủ dự án định hình).
- Tên vùng tây/đông trên bản đồ (dính lore, chờ chủ dự án).

## Chỗ ở theo loại cỏ (đã làm 2026-12-26, đã xem ảnh chụp, chưa thử tay)

Slime thường ở cỏ nhạt (trừ 2 con ở Tàn Tích), sói ở cỏ đậm (rừng), nấm phun ở đồng hoa. Quái khác giữ chỗ cũ. Không quái nào đặt sẵn trong bán kính Trại nâng hết cỡ (352): đồng hoa đông nam sát Trại không có nấm. Thêm 5 bụi Mật hoa (`FieldNectar01..05`). Save cũ giữ vị trí quái lúc lưu, hạ xong thì chúng hồi sinh ở chỗ mới. Test `tests/test_daily_limits.gd`. Ảnh `bay_soi.png`, `nam_dong_hoa.png`.
