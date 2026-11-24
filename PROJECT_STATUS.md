# Shiroi - The Lost Heir — Trạng thái dự án

Game 2D top-down, Godot 4.7.2 (`D:\Godot\Godot_v4.7.2-stable_win64.exe`), GDScript. Scene chính `main.tscn`, script trong `scripts/`. Đồ án 10 tuần (2026-11-09 là tuần 5); đề tài nhấn mạnh gacha, khám phá, căn cứ sinh tồn.

- Kế hoạch: `docs/KE_HOACH.md` (8 lớp, 12 mảng). **Lớp 1 xong** (thử tay ổn, `week5-foundation` đã merge vào `main` 2026-11-17); **đang ở lớp 3** (vòng tiến trình): cấp độ đã làm, còn vũ khí → cửa hàng → nâng cấp công trình.
- Lịch sử kiểm thử và mô tả chi tiết cũ: `docs/NHAT_KY_KIEM_THU.md`. Chỉ đọc khi cần tra.
- Thiết kế từng mảng: xem tài liệu của mảng trong `docs/`.

> "Đã triển khai" là những gì source có; "đã kiểm thử" chỉ ghi khi có lần chạy thật; "dự kiến" là chưa làm.

## Đã triển khai

| Phần | Hiện trạng | File chính |
|---|---|---|
| Nền | Combat, kỹ năng, quest, túi đồ, chế tạo, HUD, lưu/tải | `player.gd`, `skill_component.gd`, `quest_manager.gd`, `inventory_manager.gd`, `crafting_manager.gd`, `save_manager.gd` |
| Trại (căn cứ) | Vòng tròn quanh đống lửa, rộng theo tổng cấp Nhà ở (+32/cấp, tối đa 320); nâng Nhà ở tới cấp 3 bằng nguyên liệu (F); tháp canh bắn quái trong Trại; quái đột kích phá rào chặn đường; tài nguyên còn thì chặn xây, đã khai thác thì xây lên và mất hẳn; tài nguyên trong Trại không hồi sinh. Mã nội bộ `hope_valley_*` giữ để save cũ chạy. Chi tiết `docs/CAN_CU.md` | `base_manager.gd`, `base_building.gd`, `tower_arrow.gd` |
| Trạm khai thác | 5 trạm (Trại gỗ, Mỏ đá/sắt/vàng, Dược viên) tự sinh vào kho trạm, thuê NPC 50 vàng (tối đa 3) chở về Kho chứa; nhân vật gacha đúng nghề làm nhanh hơn | `worker_manager.gd`, `crafting_station.gd` |
| NPC, thợ, đột kích | NPC FSM + A* (NPC thử nghiệm không còn tự có khi vào game, chỉ tạo khi kiểm thử); thợ gacha chưa giao việc thì ẩn, giao (F cạnh trạm/tháp canh, đúng nghề) thì hiện ra đi tới rồi vào trong (ẩn); tháp canh có người (NPC thuê hoặc Lính canh) mới bắn; đột kích đầu sau 300s, cách 240s, 2–6 quái | `npc_manager.gd`, `worker_manager.gd`, `base_raid_manager.gd` |
| Thời gian | Đồng hồ chỉ chạy khi chơi, tài nguyên ngoài Trại hồi sinh | `world_clock.gd`, `resource_node.gd` |
| Gacha | Ví vàng/Tinh Vẫn, 5★ 2%, bảo hiểm 40, Tinh Hồn, theo seed | `wallet_manager.gd`, `gacha_manager.gd`, `gacha_ui.gd` |
| Tổ đội | 3 người, đổi 1/2/3, 6 phối hợp nguyên tố, gục hồi sau 30s | `party_manager.gd`, `party_ui.gd` |
| Cấp độ | Mỗi người cấp riêng, tối đa 20, cần 30×cấp KN; mỗi cấp +8% máu và sát thương, lên cấp hồi đầy máu; KN từ quái/boss, nhiệm vụ, tự khai thác (2), xây (15); người ra sân nhận đủ, người khác nửa. Chi tiết `docs/KY_NANG.md` | `party_manager.gd`, `party_ui.gd` |
| Bản đồ | Không có gò đất; nền đá/quặng chỉ ở 3 bãi mỏ; hòn đá nhỏ trên cỏ, đất nhặt được 1 Đá; bụi quả đỏ là thảo dược nhặt được (1 Thảo dược); gốc cây nhặt được 1 Gỗ; cây tán trơn sẫm chặt được 3 Gỗ, tảng đá đập được 3 Đá; cây và vật không che nhau; cầu rộng 3 ô, sông thẳng vuông góc ở chỗ cầu, đường mòn nở rộng tới cầu; hồ tây nam thông ra biển; không còn mảng nền lẻ dưới 30 ô; Trại không có cục đá. Vùng chơi là lục địa phía nam (khung 320×134 ô, gốc (-80, -24), mặt nạ `assets/maps/play_mask.png`), Rừng Nguyệt Ảnh giữ tọa độ cũ; ngoài vùng là mây. Vẽ bằng `tools/gen_world_art.gd` (bước layout/expand/images/paint) và hình AI ghép bằng `tools/ai_art.gd`. Cách sửa ở `docs/BAN_DO.md` | `world_terrain.gd`, `map_zone.gd`, `region_gate.gd`, `scenes/world_map.tscn` |
| Bản đồ nhỏ, bản đồ M | Bản đồ nhỏ tròn góc trên phải, trượt theo người chơi; M mở bản đồ thế giới theo chỗ đã đi, nút ◆ ở Trại để dịch chuyển về; Ctrl + lăn chuột zoom 0,75–1,5. Bản đồ M che kín giao diện chơi, đang mở thì chỉ M/Esc chạy | `minimap.gd`, `camera_zoom.gd` |
| Cốt truyện | Mở đầu, lời kết demo (nháp), 6 nhiệm vụ Hệ thống; nội dung nhiệm vụ ở `data/quests/quests.json`. Khung truyện đã chốt trong `docs/COT_TRUYEN.md`, `docs/NHIEM_VU.md`; lời thoại trong game chưa đổi theo | `narrative_ui.gd`, `quest_manager.gd` |
| Màn bắt đầu | Chơi mới / Tiếp tục (Slot 1) / Thoát; Chơi mới: đặt tên → mở đầu → đêm đầu | `title_menu.gd` |
| Đêm đầu | Tập lướt/chạy, đánh cọc gỗ (chém 3, E 1, R 1), Enter vào đêm: 3 sói + Sói Đầu Đàn; sáng thì +10 Tinh Vẫn → Người Đến Sau → Dựng nơi trú ngụ → Dựng Căn Cứ | `first_night.gd`, `training_dummy.gd` |
| HUD | Khung trạng thái trên trái (tên, cấp, thanh máu/thể lực/năng lượng có số bên trong); thẻ tổ đội dưới trái có ảnh đại diện cắt từ hình nhân vật, cấp, thanh máu; nút Hệ thống bên trái bản đồ nhỏ mở bảng Hệ thống (ảnh nhân vật, 6 chức năng có icon); thông báo ở bên trái. Chi tiết `docs/GIAO_DIEN.md` | `hud.gd`, `party_ui.gd` |
| Tên, bảng nhiệm vụ | Tên lưu trong cờ `player_name`; bảng nhiệm vụ 3 ô Chính / Phụ / Vặt | `narrative_ui.gd`, `quest_journal.gd` |

Dữ liệu tạm: chỉ số, nguyên tố, tên kỹ năng, 5 nhân vật gacha (sprite đổi màu). Nhân vật số 2 là Tiểu Mộng (Dược sư, model cũ). Quặng sắt chưa có công thức dùng.

## Điều khiển

WASD di chuyển; chuột trái chém; chuột phải chạy; Space né; E/R kỹ năng; F tương tác; B túi; J nhiệm vụ; G xây; H gacha; P tổ đội; 1/2/3 đổi người; F3 debug; F5/F9 lưu/tải; F11 hoặc Alt+Enter toàn màn hình; Ctrl + lăn chuột zoom; M bản đồ; Esc tạm dừng.

## Kiểm thử

Chạy: `powershell -ExecutionPolicy Bypass -File tests\run_tests.ps1` (lọc bằng `-Filter`; tự sao lưu save).

- 2026-11-21, sửa giật hình khi chạy nhanh: bật `physics/common/physics_interpolation` (vật lý 60Hz được nội suy theo tần số màn hình), Camera2D chuyển sang cập nhật theo nhịp vật lý, gọi `reset_physics_interpolation()` khi hồi sinh, dịch chuyển về Trại, tải save (không trượt hình). Toàn bộ 28 file PASS. Chưa thử tay.

- 2026-11-17, sau khi đổi sang hàng nút icon và dời thông báo sang trái: toàn bộ 25 file PASS (`test_quick_buttons.gd` kiểm thêm nút có icon, không chữ, xếp ngang). Chụp `docs/screenshots/nut_icon.png`. Chưa thử tay.
- 2026-11-17, sau khi thêm cột nút cạnh bản đồ nhỏ: toàn bộ 25 file PASS; file mới `test_quick_buttons.gd` 20 mục (vị trí, mỗi nút mở đúng bảng rồi đóng được). Chưa thử được bằng chuột thật việc bấm nút không làm nhân vật chém (chạy không cửa sổ không có chuột). Chụp `docs/screenshots/nut_canh_ban_do.png`.
- 2026-11-17, sau khi lấp góc ô đường mòn và giảm tốc độ: toàn bộ 24 file PASS; chỉ hàng đường mòn (hàng 14) trong `terrain_tiles.png` đổi. Chụp `docs/screenshots/duong_mon_rong.png`. Chưa thử tay tốc độ mới.
- 2026-11-17, sau khi làm lại HUD: toàn bộ 24 file PASS. Chụp `docs/screenshots/hud_moi.png` (3 người trong đội). Chưa thử tay.
- 2026-11-17, sau khi thêm cấp độ: **812/812 PASS** ở 24 file; file mới `test_levels.gd` 28 mục (chia KN, lên cấp, nhiều cấp một lúc, cấp 20, nguồn KN, lưu/tải kể cả save cũ, giao diện). Chưa thử tay.
- 2026-11-17, sau khi đổi hình hòn đá nhặt được: toàn bộ 23 file PASS; chỉ ô hòn đá trong `terrain_tiles.png` đổi (đã so điểm ảnh). Chụp `docs/screenshots/hon_da_moi.png`. Chưa thử tay.
- 2026-11-17, sau khi sửa `test_step16.gd` (đổi mã nhiệm vụ cũ `q_slime_hunter` sang `main_clear_slimes`, so phiên bản save với `SaveManager.SCHEMA_VERSION`, đặt `current_scene` và chờ một khung hình trước khi lưu) và bỏ dòng bỏ qua file này trong `run_tests.ps1`: **784/784 PASS** ở 23 file, `test_step16.gd` 8/8. Lỗi 6/8 cũ nằm ở test, không phải ở lưu/tải. Chưa thử tay.
- 2026-11-17, sau khi nắn sông ở chỗ cầu, nở đường mòn tới cầu, nối hồ ra biển, gộp mảng nền lẻ, bản đồ M che kín và chặn phím, bỏ NPC thử nghiệm khỏi game, dời bàn chế tạo vào giữa Trại: toàn bộ 22 file PASS. `test_view.gd` thêm 3 mục bản đồ M (nền kín, B không mở túi khi đang xem bản đồ, đối chứng B mở túi khi đã đóng), dời điểm thử bản đồ nhỏ từ (1280, 720) sang (1180, 720) vì giờ sát sông; 4 file test NPC tự gọi `spawn_test_npc()`. Chụp `docs/screenshots/cau_1..4.png`, `kenh_ra_bien.png`, `trai.png`, `ban_do_m.png`. Chưa thử tay.
- 2026-11-17, sau khi bớt cây cột 0 và tảng đá (chặt 3 gỗ, đập 3 đá) và giãn khoảng cách để cây, vật không che nhau: toàn bộ 22 file PASS (`test_map_terrain.gd` 48 mục: thêm cây 3 gỗ, đá 3 đá, tán cây không chồng). Chưa thử tay.
- 2026-11-17, sau khi nới cầu, xóa ô đất lạc giữa nước, bụi xanh nhỏ, tinh thể, đá trên nền mỏ, và cho gốc cây nhặt được gỗ: chạy toàn bộ 22 file đều PASS (`test_map_terrain.gd` 41 mục, có mục đứng hàng dưới cầu cũ vẫn qua sông); sau đó thêm 2 mục gốc cây và chạy riêng: 43/43. Chụp `docs/screenshots/cau.png`, `goc_cay.png`, `mo_sat.png`, `bo_bien_dong.png`. Chưa thử tay.
- 2026-11-17, sau khi thêm bụi thảo dược nhặt được và bỏ đá trong Trại: chạy toàn bộ 22 file đều PASS; sau đó thêm 2 mục thảo dược vào `test_map_terrain.gd` và chạy riêng: 39/39. `test_camp.gd` thử dọn đất bằng cây `hv_tree_02`, `test_step21_3.gd` còn 4 điểm tài nguyên trong Trại, thử giờ hồi đá bằng `zone_rock_01`. Chụp `docs/screenshots/trai.png`, `bui_thao_duoc.png`. Chưa thử tay.
- 2026-11-17, sau khi dọn bản đồ và thêm hòn đá nhặt được: **761/761 PASS** ở 22 file (`test_map_terrain.gd` thêm 2 mục hòn đá, đổi số điểm tài nguyên phía nam 11 → 6); `test_step16.gd` bị bộ chạy bỏ qua vì lỗi thời (chạy riêng thì 6/8, lỗi lưu/tải có sẵn). Chụp màn hình có cửa sổ ở `docs/screenshots/` (thêm `hon_da_nho.png`, `bai_da_cu.png`). Chưa thử tay.
- **Thử tay:** 2026-11-17 chủ dự án thử tay trọn game, báo ổn, không ghi lỗi. Gacha đã được thử tay từ trước.

## Việc còn lại sau lớp 1

1. Phần đất mới phía nam chưa có tài nguyên, quái, nhiệm vụ; bản đồ nhỏ chưa che theo chỗ đã đi.
2. Xuất bản: đã có `export_presets.cfg`; lần xuất thử 2026-11-10 có một lần tự tắt sau 9 giây, chưa rõ nguyên nhân.

## Nhật ký gần nhất

- 2026-11-24 (nhánh `level-system`, mảng 6): địa hình ngoài khung Rừng Nguyệt Ảnh cũ làm lại theo dãy núi (`_continent_fields`): sống núi vẽ sẵn, dải tuyết → đá → đồi → rừng thông → rừng/cỏ theo độ ẩm (gần nước) → cát; 4 sông vẽ sẵn từ chân núi xuống biển/hồ; sông cắt đất chơi được thì tự đặt cầu (hiện 1 cầu mới phía đông Tàn Tích). Vùng chơi phía tây/đông/nam đổi theo (vật nhặt được xếp lại); khung rừng cũ giữ nguyên, bỏ dải đất cao sót ở mép khung. Còn 4 ô đất chơi được không tới được từ Trại (đảo nhỏ). Toàn bộ 28 file PASS. Chụp lại `ca_luc_dia.png`, `ca_luc_dia_may.png`, `song_nui_bac.png`, thêm `cau_song_dong.png`. Chưa thử tay.

- 2026-11-24 (nhánh `level-system`, mảng 6): vẽ ô tile cho cả lục địa (khung 320x180, `MAP_ORIGIN` (-80, -70)); vùng đi được giữ như cũ, phần còn lại dưới mây. Ô chưa mở có địa hình thật, bị chặn bằng lớp mới `Locked` (thay VOID ở Obstacles). Phía bắc có nền tuyết mới (`SNOW`, hàng tile 30), đá núi, sông từ hồ trên núi chảy liền xuống sông trong rừng (sửa lỗi so màu khiến sông lục địa chưa bao giờ lên bản đồ). Bản đồ nhỏ/M để trong suốt ô khóa; lưới "đã đi qua" giữ theo khung cũ nên save cũ đúng chỗ. Sửa `test_map_terrain.gd`, `test_view.gd` (thêm mục tuyết nằm trong vùng khóa, vùng phía bắc bị chặn, bản đồ nhỏ không lộ vùng chưa mở). Toàn bộ 28 file PASS. Chụp `docs/screenshots/ca_luc_dia.png`, `ca_luc_dia_may.png`, `song_nui_bac.png`. Sau đó thêm nút F3 "Mở thế giới (đi xem thử)": tắt chặn lớp Locked và ẩn mây, không lưu vào save, bản đồ nhỏ và bản đồ M cũng hiện hết khi mở; `test_map_terrain.gd` thêm 6 mục (57/57), toàn bộ 28 file PASS. Chưa thử tay, chưa xem bản đồ M bằng mắt.

- 2026-11-24 (nhánh `level-system`, mảng 9): nhân vật đi/chạy xuống rung lắc vì 4 frame hướng xuống trong `shiroi_walk_sheet.png` lệch ngang ~4 px (đầu x≈80→76→80→76, hướng lên chỉ ~1,6 px). Bù trong `player.tscn`: `walk_down`/`run_down` đặt `Sprite2D:position` theo frame (0 / +0,54 / 0 / +0,54, −6). Đã chạy `test_levels.gd` (28/28) và nạp thử scene thấy key đúng. Chưa thử tay trong game.
- 2026-11-24 (nhánh `level-system`, mảng 6): chủ dự án muốn vẽ lại tileset. Đã đếm ô đang dùng trong `world_map.tscn` (chỉ đọc, chưa sửa gì): nền hàng 0–5, 7, 8; nước biển hàng 11, nước ngọt hàng 28; vách hàng 12; viền cỏ/rừng hàng 13, 29; đường mòn hàng 14; mảng cỏ cao/đồng hoa hàng 18, 20; cầu và mây hàng 27; trang trí hàng 15, 24, 25; cây trang trí hàng 16 cột 6, hàng 21 cột 3. Sau đó chủ dự án bỏ ý vẽ lại tileset, giữ hình cũ.
- 2026-11-24 (nhánh `level-system`, mảng 6): đường mòn không còn hở ở chỗ vào Trại và đầu cầu: ô đường mòn coi ô cầu và nền đất bên cạnh là nối (bước `-- paint`). `world_map.tscn` trong máy đã bị editor lưu lại và có 273 ô nền lạ, nên lấy lại bản ở commit trước rồi mới tô. Toàn bộ 28 file test PASS. Chụp `docs/screenshots/duong_noi_trai.png`, `duong_noi_cau.png`. Sau đó kiểm hết: đường nối liền sang bãi mỏ và Tàn Tích, bỏ mẩu đường lẻ ở góc bãi mỏ, tuyến Tàn Tích tới nền Tàn Tích, cột mốc ở chỗ xuất phát; bỏ hẳn cầu đông nam Trại (chủ dự án thấy không cần), còn 3 cầu đều có đường qua; còn 3 đầu cụt đều có cột mốc. Toàn bộ 28 file PASS lại. Chụp thêm `bo_cau_dong_nam.png`, `duong_tan_tich.png`, `duong_mo_vang.png`. Chưa thử tay.
- 2026-11-21 (nhánh `level-system`, mảng 6): nước ngoài đất liền đều là biển (kể cả trong khung Rừng Nguyệt Ảnh cũ), sông/hồ chỉ sâu trong đất liền (`_sea_water` theo "lõi" nước rộng nối mép khung); bờ biển thành bãi cát, hết vệt bờ cỏ sẫm và đường nối thẳng ở mép khung cũ. Bãi cát không có cây (tán cũng không phủ lên cát), thay bằng sỏi (ô mới hàng 25 cột 6) và đá nhỏ. Vỏ sò tăng 22 → 68 vì bãi cát dài hơn. Sửa `test_mana.gd`, `test_map_terrain.gd` theo luật mới (thêm mục không cây trên cát). Toàn bộ 28 file PASS. Chụp `docs/screenshots/bien_bai_cat.png`, `cat_soi.png`. Chưa thử tay.

- 2026-11-21 (nhánh `level-system`, mảng 9): chủ dự án yêu cầu khôi phục nhân vật như cũ: đảo ngược commit `5e4baad` (làm hình nhân vật kiểu pixel). Hình đi bộ, tỉ lệ 0,135 và lọc mượt trở lại giống hệt trước đó (đã so với commit `1044218`); bỏ luôn tool `pixelize_sprites.gd`, hình gốc `_hd` và `docs/MY_THUAT.md` (còn trong lịch sử git). Toàn bộ 28 file test PASS.

- 2026-11-19 (nhánh `level-system`, mảng 6, 7, 3): giáp biển thành bãi cát có vỏ sò nhặt được; bờ sông, hồ thành cỏ rậm, nước ngọt không còn bọt cát; viền chuyển tiếp theo màu ô bên cạnh; đường mòn cùng màu đất; cột mốc cuối 2 đường vào rừng. Bình mana (2 vỏ sò + 1 thảo dược, hồi 40 Năng lượng); tự hồi Năng lượng 0,5/giây, có chỗ cộng thêm cho đồ mặc. Chi tiết `docs/BAN_DO.md`, `docs/KINH_TE.md`, `docs/KY_NANG.md`. Test mới `test_mana.gd` 14/14; `test_week7_party.gd` tắt tự hồi vì so Năng lượng chính xác. Toàn bộ 28 file: 27 PASS, `test_week8_world.gd` trượt mục đo tốc độ lưới đường (100,9 ms), chạy riêng lại PASS 62/62. Còn lại: nhiều cầu không có đường mòn đi qua. Chưa thử tay.

- 2026-11-19 (mảng 7, chỉ tài liệu): chốt 4 loại vũ khí kiếm/búa/cung/phép, kiểu đánh bằng chỉ số và hiệu ứng code, không vẽ hoạt ảnh; công thức 3 bậc mỗi loại ở `docs/KINH_TE.md`. Chưa chốt nhân vật nào dùng loại nào. Chưa có code.

- 2026-11-17 (nhánh `level-system`, mảng 8): thợ gacha chưa giao việc thì ẩn (không đứng ở Trại), giao việc thì hiện ra đi tới công trình rồi vào trong; rút ra hoặc công trình bị phá thì ẩn lại. Bỏ việc Lính canh chưa giao tự đánh quái. Sửa `test_week8_world.gd`, `test_staffing.gd` (19 mục); toàn bộ 27 file PASS. Chụp `docs/screenshots/trai_tho_an.png`. Chưa thử tay.

- 2026-11-17 (nhánh `level-system`, mảng 1): nhiệm vụ tách ra `data/quests/quests.json`; `quest_manager.gd` chỉ đọc file (kiểm tra cấu trúc, đổi kiểu). Bản đọc từ file đã so khớp từng trường với bản cũ trong code (giống hệt cả kiểu và thứ tự). Cách sửa: `docs/NHIEM_VU.md` mục "Sửa nhiệm vụ". Thêm `data/*.json` vào `include_filter` khi xuất bản (chưa thử xuất). Test mới `test_quest_data.gd` 11/11; toàn bộ 27 file PASS.

- 2026-11-17 (nhánh `level-system`, mảng 8): giao việc cho thợ gacha bằng bảng F ở trạm và tháp canh (`staff_panel.gd`), chỉ đúng nghề, vào trong thì ẩn; tháp canh thuê được NPC và chỉ bắn khi có người. Test mới `test_staffing.gd` 17/17; sửa `test_camp.gd` (tháp trống không bắn) và `test_week8_world.gd` (giao việc thay tự tìm trạm). Chạy toàn bộ 26 file: 25 PASS, `test_week8_world.gd` trượt mục đo tốc độ lưới đường (106 ms, ngưỡng 100 ms); chạy riêng lại thì PASS 62/62 — mục này lúc qua lúc không, không thuộc phần đã sửa. Chưa thử tay.

- 2026-11-17: ghi tuần 6 (16/11) vào phiếu theo dõi đồ án `C:\Users\betub\Downloads\_NguyenVanDat_2280600626.doc` (bản cũ giữ ở `..._ban_truoc_tuan6.doc`). Không đụng code.
- 2026-11-17 (nhánh `level-system`): hàng 6 nút cạnh bản đồ nhỏ thay bằng một nút Hệ thống mở bảng Hệ thống tông xanh (`system_menu.gd`): trái ảnh `shiroi_character` + tên, phải lưới 6 chức năng có icon. Test `test_quick_buttons.gd` đổi thành `test_system_menu.gd` (29 mục). Toàn bộ 25 file test PASS. Chụp `docs/screenshots/bang_he_thong.png`, `nut_he_thong.png`. Chưa thử tay.
- 2026-11-17: ảnh Shiroi mới do Antigravity làm (ảnh lớn, chân dung 128×128, hình đi bộ chỉ có hướng trước) giữ làm tư liệu ở `assets/player/reference/` (Godot bỏ qua thư mục này); hình đi bộ game dùng trả về bản cũ đủ 4 hướng. Sau đó dùng ảnh chân dung làm ảnh đại diện nhân vật chính trên thẻ tổ đội (chép sang `assets/player/shiroi_portrait.png`); toàn bộ 25 file test PASS, chụp `docs/screenshots/avt_nhan_vat_chinh.png`.
- 2026-11-17 (nhánh `level-system`): 5 nút còn lại (Túi đồ, Nhiệm vụ, Xây dựng, Tổ đội, Bản đồ) dùng icon pixel art chủ dự án gửi (ảnh AI), gốc ở `assets/ui/source/`, tách bằng `tools/make_ui_icons.gd`; bỏ icon vẽ bằng code. Toàn bộ 25 file test PASS. Chưa thử tay.
- 2026-11-17 (nhánh `level-system`): icon nút Triệu hồi là ngôi sao chủ dự án gửi (`assets/ui/icon_summon.png`, tách từ `assets/ui/source/gacha_star.png` bằng `tools/make_ui_icons.gd`). Toàn bộ 25 file test PASS.
- 2026-11-17 (nhánh `level-system`): nút cạnh bản đồ nhỏ đổi thành hàng ngang nút tròn có icon tự vẽ (`ui_icon.gd`), bỏ chữ; thông báo nhặt đồ dời sang bên trái để không đè khung nhiệm vụ Hệ thống.
- 2026-11-17 (nhánh `level-system`): cột 6 nút bên trái bản đồ nhỏ để mở các bảng bằng chuột; bấm nút không chém.
- 2026-11-17 (nhánh `level-system`): bỏ chấm cỏ ở góc ô đường mòn rộng; tốc độ đi 130 → 110, chạy 230 → 195 (`player.gd`).
- 2026-11-17 (nhánh `level-system`): làm lại HUD theo yêu cầu: khung trạng thái bo góc có tên và cấp, số nằm trong thanh; thẻ tổ đội có ảnh đại diện. Tạo `docs/GIAO_DIEN.md`.
- 2026-11-17 (nhánh `level-system`, tách sau `pebble-art`): cấp độ nhân vật theo `docs/KY_NANG.md`; nhiệm vụ có thêm `rewards.xp` (50/30, Hệ thống 20), sổ thưởng ghi "KN" thay cho "XP (ghi sổ chờ…)"; save thêm `party.levels`.
- 2026-11-17 (nhánh `pebble-art`): hòn đá nhặt được dùng hình đống đá chủ dự án gửi (ảnh AI, `assets/tiles/source/ai_pebble.png`), căn giữa ô. Chi tiết `docs/BAN_DO.md`.
- 2026-11-17: chủ dự án thử tay trọn game, ổn; merge `week5-foundation` vào `main` qua PR, khép lớp 1.
- 2026-11-17: sửa `test_step16.gd` cho khớp mã nhiệm vụ và phiên bản save hiện tại; bộ chạy test không còn bỏ qua file này.
- 2026-11-17: sông thẳng vuông góc ở chỗ cầu, đường mòn nở rộng tới cầu; hồ tây nam thông ra biển; gộp mảng nền lẻ; bản đồ M che kín giao diện và chặn phím khác; NPC thử nghiệm không còn tự có trong game (save cũ cũng không khôi phục); bàn chế tạo dời từ mép nam Trại (944, 728) vào (1000, 650).
- 2026-11-17: cây tán trơn sẫm bớt còn 47 cây, chặt được 3 Gỗ; tảng đá bớt còn 26, đập được 3 Đá; cây cách nhau 3 ô, vật không nằm dưới tán cây.
- 2026-11-17: cầu rộng 3 ô (đứng hàng dưới cầu cũ bị kẹt); xóa ô đất lạc giữa nước; bỏ bụi xanh nhỏ, tinh thể xanh, tảng đá trên nền mỏ; gốc cây bớt một nửa, gốc còn lại nhặt được 1 Gỗ (25 gốc, `WoodPickups`). Chi tiết `docs/BAN_DO.md`.
- 2026-11-17: bụi tối trên bản đồ thay bằng bụi quả đỏ (ảnh chủ dự án gửi), là thảo dược nhặt được (31 bụi, `HerbPickups`); các điểm thảo dược đặt sẵn cũng dùng hình này; bỏ 2 cục đá trong Trại (`hv_rock_01/02`). `tools/ai_art.gd` bỏ qua điểm ảnh trong suốt của ảnh gốc.
- 2026-11-17: dọn bản đồ theo yêu cầu (chi tiết `docs/BAN_DO.md`, mục "Dọn bản đồ"): bỏ gò đất, cây tán xanh bạc cột 12, bụi hoa 2x2, 5 bãi đá/vàng nhỏ ngoài 3 khu mỏ cùng 7 điểm đá/vàng lạc chỗ; dời `zone_iron_01` vào mỏ sắt; thêm 42 hòn đá nhỏ nhặt được (1 Đá mỗi hòn).
- 2026-11-17: xóa 8 thư mục `backup_*` và các file `.bak` khỏi git (còn trong lịch sử git); thêm `*.bak`, `backup_*/`, `*.log` vào `.gitignore`; rút gọn file này, chuyển nhật ký cũ sang `docs/NHAT_KY_KIEM_THU.md`.
