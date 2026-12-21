# Shiroi - The Lost Heir — Trạng thái dự án

Game 2D top-down, Godot 4.7.2 (`D:\Godot\Godot_v4.7.2-stable_win64.exe`), GDScript. Scene chính `main.tscn`, script trong `scripts/`. Đồ án 10 tuần (2026-11-09 là tuần 5); đề tài nhấn mạnh gacha, khám phá, căn cứ sinh tồn.

- Kế hoạch: `docs/KE_HOACH.md` (8 lớp, 12 mảng). **Lớp 1 xong**; `level-system` (cấp độ, vũ khí, bảng Nhân vật) merge vào `main` 2026-12-01 (thử tay ổn, `week5-foundation` đã merge vào `main` 2026-11-17); **lớp 3** (vòng tiến trình): cấp độ, vũ khí, cửa hàng, nâng cấp công trình đã làm (nâng cấp công trình chưa thử tay).
- Lịch sử kiểm thử và mô tả chi tiết cũ: `docs/NHAT_KY_KIEM_THU.md`. Chỉ đọc khi cần tra.
- Thiết kế từng mảng: xem tài liệu của mảng trong `docs/`.

> "Đã triển khai" là những gì source có; "đã kiểm thử" chỉ ghi khi có lần chạy thật; "dự kiến" là chưa làm.

## Đã triển khai

| Phần | Hiện trạng | File chính |
|---|---|---|
| Nền | Combat, kỹ năng, quest, túi đồ, chế tạo, HUD, lưu/tải | `player.gd`, `skill_component.gd`, `quest_manager.gd`, `inventory_manager.gd`, `crafting_manager.gd`, `save_manager.gd` |
| Trại (căn cứ) | Vòng tròn quanh đống lửa, rộng theo tổng cấp Nhà ở (+32/cấp, tối đa 320); nâng Nhà ở tới cấp 3 bằng nguyên liệu (F); tháp canh bắn quái trong Trại; quái đột kích phá rào chặn đường; đột kích mạnh, đông và dày hơn theo tổng cấp công trình, báo trước 30 giây; tài nguyên còn thì chặn xây, đã khai thác thì xây lên và mất hẳn; tài nguyên trong Trại không hồi sinh. Mã nội bộ `hope_valley_*` giữ để save cũ chạy. Chi tiết `docs/CAN_CU.md` | `base_manager.gd`, `base_building.gd`, `tower_arrow.gd` |
| Trạm khai thác | 5 trạm (Trại gỗ, Mỏ đá/sắt/vàng, Dược viên) tự sinh vào kho trạm, thuê NPC 50 vàng (tối đa 3); kho trạm đầy thì một người chở hàng có thân đi bộ theo lưới đường tới Kho chứa rồi về; nhân vật gacha đúng nghề làm nhanh hơn | `worker_manager.gd`, `crafting_station.gd` |
| NPC, thợ, đột kích | NPC FSM + A* (NPC thử nghiệm không còn tự có khi vào game, chỉ tạo khi kiểm thử); thợ gacha chưa giao việc thì ẩn, giao (F cạnh trạm/tháp canh, đúng nghề) thì hiện ra đi tới rồi vào trong (ẩn); tháp canh có người (NPC thuê hoặc Lính canh) mới bắn; đột kích đầu sau 300s, cách 240s, 2–6 quái | `npc_manager.gd`, `worker_manager.gd`, `base_raid_manager.gd` |
| Cửa hàng, số lượng, vứt đồ | Cửa hàng: công trình xây bằng G (6 Ván gỗ, 4 Đá chế biến); F mở bảng mua/bán theo số lượng nhập, hàng đổi theo ngày; nâng tới cấp 3 trong bảng (thêm món, giảm sâu hơn). Kho chứa gửi/lấy theo số lượng nhập; Túi đồ vứt đồ ra đất theo số lượng. Chi tiết `docs/KINH_TE.md` | `shop_panel.gd`, `base_manager.gd` |
| Thời gian | Đồng hồ chỉ chạy khi chơi, tài nguyên ngoài Trại hồi sinh (khai thác liên tục thì hồi chậm dần, tối đa x4), quái đặt sẵn hồi sau 300 giây | `world_clock.gd`, `resource_node.gd` |
| Gacha | Ví vàng/Tinh Vẫn, 5★ 2%, bảo hiểm 40, Tinh Hồn, theo seed | `wallet_manager.gd`, `gacha_manager.gd`, `gacha_ui.gd` |
| Tổ đội | 3 người, đổi 1/2/3, 6 phối hợp nguyên tố, gục hồi sau 30s | `party_manager.gd`, `party_ui.gd` |
| Kỹ năng riêng | Mỗi nhân vật một bộ E/R (6 bộ: lưỡi bay, quạt 3 mũi, đập quanh mình, khiên, vùng nhiều đợt, hồi máu cả đội); tab Kỹ năng ở bảng C. Chưa có cây kỹ năng nhân vật chính. Chi tiết `docs/KY_NANG.md` | `skill_component.gd`, `party_manager.gd` (`SKILL_KITS`), `character_ui.gd` |
| Cấp độ | Mỗi người cấp riêng, tối đa 20, cần 30×cấp KN; mỗi cấp +8% máu và sát thương, lên cấp hồi đầy máu; KN từ quái/boss, nhiệm vụ, tự khai thác (2), xây (15); người ra sân nhận đủ, người khác nửa. Chi tiết `docs/KY_NANG.md` | `party_manager.gd`, `party_ui.gd` |
| Bản đồ | Không có gò đất; nền đá/quặng chỉ ở 3 bãi mỏ; hòn đá nhỏ trên cỏ, đất nhặt được 1 Đá; bụi quả đỏ là thảo dược nhặt được (1 Thảo dược); gốc cây nhặt được 1 Gỗ; cây tán trơn sẫm chặt được 3 Gỗ, tảng đá đập được 3 Đá; cây và vật không che nhau; cầu rộng 3 ô, sông thẳng vuông góc ở chỗ cầu, đường mòn nở rộng tới cầu; hồ tây nam thông ra biển; không còn mảng nền lẻ dưới 30 ô; Trại không có cục đá. Vùng chơi là lục địa phía nam (khung 320×134 ô, gốc (-80, -24), mặt nạ `assets/maps/play_mask.png`), Rừng Nguyệt Ảnh giữ tọa độ cũ; ngoài vùng là mây. Vẽ bằng `tools/gen_world_art.gd` (bước layout/expand/images/paint) và hình AI ghép bằng `tools/ai_art.gd`. Cách sửa ở `docs/BAN_DO.md` | `world_terrain.gd`, `map_zone.gd`, `region_gate.gd`, `scenes/world_map.tscn` |
| Bản đồ nhỏ, bản đồ M | Bản đồ nhỏ tròn góc trên phải, trượt theo người chơi, che chỗ chưa đi; M mở bản đồ thế giới theo chỗ đã đi, nút ◆ ở Trại để dịch chuyển về, thêm ◆ cho 2 cột đá dịch chuyển (tây nam, đông) khi đã tới; Ctrl + lăn chuột zoom 0,75–1,5. Bản đồ M che kín giao diện chơi, đang mở thì chỉ M/Esc chạy | `minimap.gd`, `camera_zoom.gd` |
| Cốt truyện | Mở đầu, lời kết demo (nháp), 6 nhiệm vụ Hệ thống; nội dung nhiệm vụ ở `data/quests/quests.json`. Khung truyện đã chốt trong `docs/COT_TRUYEN.md`, `docs/NHIEM_VU.md`; lời thoại trong game chưa đổi theo | `narrative_ui.gd`, `quest_manager.gd` |
| Màn bắt đầu | Chơi mới / Tiếp tục (Slot 1) / Thoát; Chơi mới: đặt tên → mở đầu → đêm đầu | `title_menu.gd` |
| Đêm đầu | Tập lướt/chạy, đánh cọc gỗ (chém 3, E 1, R 1), Enter vào đêm: 3 sói + Sói Đầu Đàn; sáng thì +10 Tinh Vẫn → Người Đến Sau → Dựng nơi trú ngụ → Dựng Căn Cứ | `first_night.gd`, `training_dummy.gd` |
| HUD | Khung gỗ nâu pixel phẳng (`fantasy_frame.gd`, ảnh vẽ bằng `tools/make_ui_frames.gd`). Góc dưới trái: thẻ từng thành viên (ô ảnh khung gỗ, số ô, tên, cấp, thanh máu có số, thể lực (người ra sân), năng lượng) kèm 2 ô kỹ năng tròn E/R có icon pixel (`tools/make_skill_icons.gd`), hồi chiêu phủ tối + số giây, R thiếu năng lượng phủ tối; người ra sân viền gỗ sáng. Thông báo trên trái; nút Hệ thống bên trái bản đồ nhỏ. Các bảng mở bằng phím cùng tông gỗ nâu. Chi tiết `docs/GIAO_DIEN.md` | `hud.gd`, `party_ui.gd` |
| Âm thanh | 11 tiếng hiệu ứng + nhạc Trại/khám phá + tiếng mưa khi bão, tổng hợp bằng code; chưa nghe thử. Chi tiết `docs/AM_THANH.md` | `audio_manager.gd`, `tools/make_sfx.gd` |
| Hình quái | Pixel art vẽ bằng code (`tools/make_enemy_sprites.gd` → `assets/enemies/`): slime, slime rêu, slime đá, 2 tinh anh, Thủ Lĩnh Slime (vương miện), sói, Sói Đầu Đàn; 5 khung (4 đi + 1 ra đòn) | `slime.gd`, `test_boss.gd` |
| Tên, bảng nhiệm vụ | Tên lưu trong cờ `player_name`; bảng nhiệm vụ 3 ô Chính / Phụ / Vặt; 4 việc vặt làm mới mỗi ngày, thưởng vàng | `narrative_ui.gd`, `quest_journal.gd` |

Dữ liệu tạm: chỉ số, nguyên tố, tên kỹ năng, 5 nhân vật gacha (sprite đổi màu). Nhân vật số 2 là Tiểu Mộng (Dược sư). Shiroi và Tiểu Mộng dùng model 8 hướng thử nghiệm (sheet 4 cột × 8 hàng, khung 160×170, bóng vẽ sẵn; cắt bằng `tools/make_char_sheets.gd` từ `assets/characters/source/`); animation chéo tạo lúc chạy trong `player_anim_controller.gd`, sheet 4 hàng vẫn chạy 4 hướng; sheet cũ còn giữ. Chân dung HUD/Tổ đội của Shiroi dùng `shiroi_portrait.png` riêng (không cắt từ sheet). Quặng sắt chưa có công thức dùng.

## Điều khiển

WASD di chuyển (đổi được trong Cài đặt cùng E/R/B/J); chuột trái chém; giữ chuột phải chạy, nhấn nhanh chuột phải lướt né; Space nhảy (xuống vách tầng thấp); E/R kỹ năng; F tương tác; B túi; J nhiệm vụ; G xây; H gacha; P tổ đội; 1/2/3 đổi người; F3 debug; F5/F9 lưu/tải; F11 hoặc Alt+Enter toàn màn hình; Ctrl + lăn chuột zoom; M bản đồ; Q kỹ năng vùng (Lưu Ảnh, khi đã nhận); Esc tạm dừng.

## Kiểm thử

Chạy: `powershell -ExecutionPolicy Bypass -File tests\run_tests.ps1` (lọc bằng `-Filter`; tự sao lưu save).

- 2026-12-21, sửa gom lỗi (giả định của Claude ghi trong code; chưa thử tay phần nào):
  - Esc: `pause_menu.gd` nhường Esc cho mọi bảng trong nhóm `esc_panels` đang mở (Thương nhân, Thư viện). `test_wandering_merchant` thêm mục Esc qua đường nhập thật (đã xác nhận trượt khi bỏ dòng nhóm).
  - Rương `ruins_altar` dời về (1768, 872); `test_treasure_chests` thêm mục "4 phía trống 12px".
  - Chuột phải: bắt sự kiện nhấn/nhả (`_input`), giữ quá 0,25 giây mới là chạy, nhấn khi đang hồi lướt thì nhớ 0,2 giây, thiếu thể lực thì báo. `test_map_terrain` thêm cú bấm ngắn hơn một khung và lướt nhớ khi đang hồi: 78/78.
  - Ánh sáng (`day_night.gd`): ban ngày phủ nắng sáng hơn gốc (sớm vàng nhạt, trưa sáng nhất, chiều ngả cam), chiều tối giữ màu ấm (1,02; 0,88; 0,76) tới phase 0,6 rồi tối nhanh. Đo ảnh: trưa sáng hơn không phủ ~11%. `test_day_night` 19/19, `test_kuro_night` 14/14, `test_first_night` 51/51.
  - Kiếm: vệt cong mảnh, dày giữa thuôn hai đầu, bỏ lóe mũi, vệt mờ đuổi sau (đã xem ảnh 4 khung). Thương dài 56, hồi 0,5 giây; `test_weapon_storage` 32/32, `test_weapons` 37/37.
  - Đài đá đón trăng hiện chữ theo tiến độ (câu chữ giả định, cần duyệt); thương nhân ngày không ghé Trại có 30% đứng ở 1 trong 5 điểm ngoài bản đồ (không báo, không chấm). `test_moon_forest` 42/42, `test_wandering_merchant` 17/17.
  - Câu đố: đẩy đá bằng cách đi vào đá (giữ hướng 0,15 giây), khung dời sang bãi cỏ trống tây nam Trại (344, 700) (chỗ cũ sát chỗ xuất hiện); rương thưởng `puzzle_chest.gd` ẩn tới khi giải, bấm F mở; thêm đẩy đá, trụ đá, phiến đá (loại mới, `slab_puzzle.gd`) ở Tàn Tích và bếp lửa 4 bếp trong rừng; thêm 3 rương ẩn (9). Save giải câu đố trước bản này sẽ nhận thưởng thêm một lần khi mở rương. `test_more_puzzles` mới 15/15, `test_rock_puzzle` 27/27, `test_switch_puzzle` 22/22, `test_brazier_puzzle` 12/12, `test_puzzle_map_marks` 12/12, `test_treasure_chests` 14/14, `test_chest_map_marks` 8/8. Đã xem ảnh Tàn Tích, rương hiện ra.
  - Triệu hồi: kết quả là ô úp viền theo độ hiếm, bấm lật từng ô, nút "Mở hết"; lật ô nhân vật thì màn tối, cột sáng màu hệ, ảnh trượt vào (chưa có ảnh thì bóng đen), 5 sao, tên/nghề/hệ, bấm hoặc Esc để tiếp. `test_week6_gacha` 50/50, `test_gacha_target` 23/23. Đã xem ảnh.
  - Phím: Triệu hồi sang **T**; **H** mở Thư viện chiến thuật (`tactics_library.gd`: Câu đố, Địa hình, Quái vật, Vật phẩm, Nhân vật, Vũ khí; chưa gặp hiện "???"; ghi nhận qua cờ WorldState). Bảng Hệ thống thêm ô Thư viện (12 ô). `test_tactics_library` mới 13/13, `test_system_menu` 46/46, `test_key_rebind` 20/20.
  - Toàn bộ 98 file: chỉ trượt 1 mục `test_pause_settings` (đếm 14 dòng phím, nay 15 vì thêm H); sửa test, chạy lại 13/13. Không có lỗi script.
- 2026-12-21, khung gợi ý (tooltip) chữ to gấp đôi, ví dụ khi chỉ chuột vào biểu tượng bản đồ M: theme chưa đặt nên lấy cỡ mặc định 16 (×3 lên màn hình). Thêm `TooltipLabel` (cỡ 8, màu kem) và `TooltipPanel` (nền tối, viền nâu như nút gỗ) vào `assets/ui/game_theme.tres`, áp cho mọi tooltip. Xem ảnh khung dựng bằng đúng kiểu đó cạnh biểu tượng Trại; chưa chụp được tooltip thật (chuột giả không bật được). `test_view` 39/39, `test_minimap_fog` 6/6, `test_system_menu` 43/43. Chưa thử tay.

- 2026-12-21, búa hệ đất + đòn búa thường: `hammer_strike.gd` mới (búa lớn giơ lên rồi gõ xuống trước mặt 14px, bóng mờ, lóe; phát `struck` lúc chạm). Kỹ năng có cờ `hammer_fx` (Địa Chấn, Búa Nghiêm Túc) hiện búa, hình đất nứt chờ búa chạm mới hiện (sát thương vẫn tính ngay). Búa Nghiêm Túc: gồng thì búa giơ trên đầu rung dần; thả ra trúng thêm **vòng 30 quanh người** ngoài đường thẳng (mỗi quái trúng 1 lần), mô tả cập nhật. Đòn búa thường: bỏ vòng sáng "mặt trời" và rung màn hình, thay bằng cú chạm nhỏ (style `impact`) tại đầu búa sau 0,13 giây; xóa `_spawn_ring` không còn dùng. `test_skill_kits` thêm mục vòng quanh người, chờ búa chạm trước khi đọc hình: 74/74; `test_weapons` 37/37, `test_weapon_storage` 32/32; toàn bộ 96 file chạy lại không có mục FAIL, không lỗi script. Đã xem ảnh chụp. Chưa thử tay.

- 2026-12-21, thu nhỏ đòn đánh + kỹ năng theo nhân vật 70% (cả 6 bộ kỹ năng): vùng trúng và hình ×0,7 — bán kính R/E trong `SKILL_KITS` (Bão Phong 45/hút 67, Búa Nung 50, Lò Rèn 91, Suối Dược 40, Mưa Tên 56, Địa Chấn 45, Thành Trì 67, Búa Nghiêm Túc rộng 28), phối hợp 67, đòn nối 50; kiếm 34, búa 28/15, thương 40×13, cầu phép nổ 17; dung sai thân quái 14 → 10, đạn trúng 12 → 9; khung lưỡi gió nhỏ lại. **Giả định:** tầm bay của đạn/lưỡi gió/mũi tên, tầm thả lốc 180 và dài Búa Nghiêm Túc 220 là khoảng cách nên giữ. Làm lại animation: chém kiếm quét có đầu sáng, đổi chiều mỗi nhát; vòng xung kích (búa/nổ/phối hợp) lóe + 2 sóng + bụi; đâm thương phóng mũi nhọn; `skill_burst` lan ease-out, sóng xung kích, đá văng có trọng lực, cột đá trồi lệch nhịp; lốc bung ra lúc thả, nhánh gió 2 lớp, vòng hút nét đứt xoay, lá cuốn vào tâm; lưỡi gió có bóng mờ nối đuôi; khiên bật ra lúc dựng. Sửa test theo cỡ mới (`test_skill_kits` 73/73, `test_weapon_storage` 32/32, `test_skill_tree` 34/34); toàn bộ test chạy trước khi sửa 3 test này chỉ trượt đúng 3 mục khoảng cách cũ. Đã xem ảnh chụp hiệu ứng. Chưa thử tay (cảm giác đánh, độ khó khi vùng trúng nhỏ lại).

- 2026-12-21, hạ nhân vật màn hình chính xuống 55 đơn vị (`title_menu.gd`) cho ngang cụm nút: đã xem ảnh chụp; `test_title_menu` 14/14. Chưa thử tay.

- 2026-12-21, cân bằng Mỏ vàng + câu đố bếp lửa: `test_brazier_puzzle.gd` mới 11/11, `test_economy_table` 11/11. Toàn bộ 96 file, 2106/2106 mục đạt. Chưa thử tay.

- 2026-12-21, bảng thương nhân: `test_wandering_merchant` 14/14; toàn bộ 95 file, 2095/2095 mục đạt. Chưa thử tay.

- 2026-12-21, cảnh báo sắp gục: `test_low_health_warning.gd` mới 4/4. Toàn bộ 95 file, 2095/2095 mục đạt. Chưa thử tay.

- 2026-12-21, hiệu ứng quái chết: `test_damage_numbers` thêm 2 mục (9/9). Toàn bộ 94 file, 2091/2091 mục đạt. Chưa thử tay.

- 2026-12-21, màn hình chính mới: đã xem ảnh; toàn bộ 94 file, 2089/2089 mục đạt (gồm `test_title_menu`).

- 2026-12-21, thanh máu boss: `test_boss_bar.gd` mới 11/11. Toàn bộ 94 file, 2089/2089 mục đạt. Chưa thử tay.

- 2026-12-21, theme nút gỗ + số lượng Túi đồ: đã xem ảnh 4 bảng; toàn bộ 93 file, 2078/2078 mục đạt.

- 2026-12-21, hình công trình trong bảng Xây dựng: đã xem ảnh; toàn bộ 93 file, 2078/2078 mục đạt.

- 2026-12-21, làm đẹp bảng Triệu hồi + cỡ chữ bảng Chế tạo: đã xem ảnh chụp; toàn bộ 93 file, 2078/2078 mục đạt. Chưa thử tay.

- 2026-12-21, số sát thương: `test_damage_numbers.gd` mới 7/7. Toàn bộ 93 file, 2078/2078 mục đạt. Chưa thử tay.

- 2026-12-21, rà soát + tiếng đòn quái: đi hết bản đồ bằng `tools/audit_tour.gd` không lỗi script; `test_elite_moves` 11/11. Toàn bộ 92 file, 2071/2071 mục đạt. Chưa nghe thử tay.

- 2026-12-21, lựa chọn Nguyệt Ảnh: `test_moon_forest.gd` thêm 10 mục (40/40), `test_truth_book` đếm 8 mục. Toàn bộ 92 file, 2065/2065 mục đạt. Chưa thử tay.

- 2026-12-21, đòn thứ hai tinh anh: `test_elite_moves.gd` mới 9/9. Toàn bộ 92 file, 2055/2055 mục đạt. Chưa thử tay.

- 2026-12-21, đồ trang trí theo cấp: không thêm test riêng (chỉ là hình vẽ), đã xem ảnh chụp. Toàn bộ 91 file, 2046/2046 mục đạt (gồm cả gợi ý mới). Chưa thử tay.

- 2026-12-21, gợi ý mới: `test_tutorial_tips.gd` 12/12; chạy riêng `test_moon_forest` 30, `test_truth_book` 15, `test_new_monsters` 21, `test_week9_story` 50 đều đạt. Chưa chạy lại toàn bộ.

- 2026-12-21, boss mỏ Nhím Đá Chúa: `test_new_monsters.gd` thêm 6 mục (21/21); `test_step19` đếm 41 quái. Toàn bộ 91 file, 2045/2045 mục đạt. Chụp `boss_nhim_da_chua.png`. Chưa thử tay.

- 2026-12-21, vũ khí trên tay: file mới `test_held_weapon.gd` 9/9. Toàn bộ 91 file, 2039/2039 mục đạt. Chụp `vu_khi_*.png`. Chưa thử tay.

- 2026-12-21, 3 loài quái mới: file mới `test_new_monsters.gd` 15/15; `test_step19` đếm quái thành 40 (Dơi đêm ban ngày ẩn nên cộng riêng). Toàn bộ 90 file, 2030/2030 mục đạt. Chụp `quai_nam_phun.png`, `quai_nhim_da.png`, `quai_doi_dem.png`. Chưa thử tay.

- 2026-12-21, mở khóa vũ khí Tinh Luyện: file mới `test_weapon_unlock.gd` 11/11; `test_quest_data` thành 20 nhiệm vụ. Toàn bộ 89 file, 2015/2015 mục đạt. Chụp `che_tao_tinh_luyen_khoa.png`. Chưa thử tay.

- 2026-12-21, Sổ Sự Thật: file mới `test_truth_book.gd` 15/15. Toàn bộ 88 file, 2004/2004 mục đạt (gồm cả ô Q trên HUD). Chụp `so_su_that.png`. Chưa thử tay.

- 2026-12-21, ô Q trên HUD: `test_moon_forest.gd` thêm 3 mục (30/30); chạy riêng các test đụng HUD đều đạt: `test_tutorial_tips` 11, `test_week7_party` 71, `test_key_rebind` 20, `test_character_ui` 22, `test_honey_cake` 20, `test_levels` 28, `test_system_menu` 43. Chụp `hud_o_q_luu_anh.png`. Chưa chạy lại toàn bộ.

- 2026-12-21, đêm Kuro: file mới `test_kuro_night.gd` 14/14. Toàn bộ 87 file, 1986/1986 mục đạt. Chụp `dem_thuong_ngay6.png`, `dem_kuro.png`. Chưa thử tay.

- 2026-12-21, chuỗi Rừng Nguyệt Ảnh và Lưu Ảnh: file mới `test_moon_forest.gd` 27/27 (khóa trước Dựng Căn Cứ, bóng chỉ hiện đêm, người giữ đèn, ba bóng không tính trùng, quái canh giữ quay về khi người chơi ra xa, nghi thức, Q hồi 35% và chờ 60 giây, đối chiếu trên đài, câu Kuro sau chuỗi). Sửa test cũ: `test_quest_data` 19 nhiệm vụ, `test_key_rebind` thử bằng Z (Q nay dành riêng), `test_pause_settings` 14 phím. Toàn bộ 86 file, 1972/1972 mục đạt (`docs/KET_QUA_KIEM_THU.md`). Chụp `nguyet_anh_*.png`. Chưa thử tay.

- 2026-12-20, độ thân thiết: file mới `test_bond.gd` 13/13; `test_week7_party` so dữ liệu tổ đội bỏ khóa `bond` (tăng theo giờ trong lúc chờ) 71/71; `test_monster_migration` lần chạy toàn bộ đầu trượt 3 mục do chờ 60 khung (máy nhanh chưa đủ 0,5 giây), đổi sang chờ theo điều kiện tối đa 3 giây, chạy riêng 3 lần đạt. Toàn bộ 85 file OK (`docs/KET_QUA_KIEM_THU.md`). Chụp `nhan_vat_than_thiet.png` (lần đầu chữ tràn khung, đã sửa). Chưa thử tay.

- 2026-12-20, lưới đường cập nhật cục bộ: file mới `test_nav_local_refresh.gd` 6/6 (giống dò cả bản đồ, 0,2 ms); `test_week8_world` đổi mục tốc độ sang đo cập nhật cục bộ (dò cả bản đồ chỉ in ra, chỉ chạy khi vào game/tải). Toàn bộ 84 file OK. Chưa thử tay.

- 2026-12-20, chỗ ngủ + thợ về nhà ngủ + thế giới chạy khi đi xa: file mới `test_sleep_beds.gd` 12/12, `test_worker_sleep_home.gd` 11/11, `test_world_far.gd` 8/8; sửa `test_kitchen`, `test_worker_hunger`, `test_week8_world` cho kỳ vọng tốc độ nhân hệ số chỗ ngủ (các test này thuê người mà không đủ Nhà ở). Toàn bộ 83 file: 82 OK, `test_week8_world` trượt mục đo tốc độ lưới đường (157,8 ms) như trước. Bảng `docs/KET_QUA_KIEM_THU.md` sinh từ lần chạy này. Chưa thử tay, chưa xem thợ đi về nhà bằng mắt.

- 2026-12-20, đơn đặt thợ: file mới `test_worker_orders.gd` 18/18; toàn bộ 80 file OK (cả mục tốc độ lưới đường của `test_week8_world`). Chụp `che_tao_dat_tho.png`, `che_tao_chua_co_tho.png` (`tools/capture_dec20k.gd`): nút đặt lần đầu chữ to, không kiểu, đã sửa cùng cỡ nút Chế tạo. Chưa thử tay.

- 2026-12-20, nhãn "No" trên HUD: `test_honey_cake` thêm 2 mục, 20/20; toàn bộ: 78 OK, `test_week8_world` trượt mục đo tốc độ lưới đường (125,5 ms). Chụp `hud_no_bung.png` (`tools/capture_dec20j.gd`): lần đầu ghi "· No" cạnh cấp làm tên bị cắt "Nhân vật ch", đã chuyển thành nhãn góc ảnh đại diện; save và `settings.cfg` không đổi.

- 2026-12-20, ô E/R trên HUD theo phím đã đổi: `test_key_rebind` thêm 1 mục, 20/20; toàn bộ: 78 OK, `test_week8_world` trượt mục đo tốc độ lưới đường (150,7 ms). Chưa xem bằng mắt.

- 2026-12-20, đổi phím: file mới `test_key_rebind.gd` 19/19, `test_pause_settings` 13/13 (sửa số dòng phím cố định 16 → 12). Lần chạy đầu `test_key_rebind` lỗi script giữa chừng, không trả lại `settings.cfg` thật nên 3 test sau (step19, view, weapon_storage) nhấn B không mở túi: đã xóa mục `[keys]` khỏi file thật và cho `tests/run_tests.ps1` trả lại `settings.cfg` sau từng test. Toàn bộ: 78 OK, `test_week8_world` trượt mục đo tốc độ lưới đường (108,8 ms). Chụp có cửa sổ (`tools/capture_dec20j.gd`): `cai_dat_doi_phim.png`, `cai_dat_cho_phim.png` (bảng vừa màn), `tui_banh_mat_hoa.png` (icon bánh), `tram_nghi_dem.png`, `tram_tru_bao.png` (2 chấm người tối = đang nghỉ; chữ "Đêm/Bão: người làm nghỉ" chỉ hiện khi kho trạm đầy); thư mục save và `settings.cfg` không đổi. Chưa thử tay.

- 2026-12-20, bão hư hại công trình: file mới `test_storm_damage.gd` 14/14; `test_weather`, `test_storm_effects`, `test_building_repair` PASS; toàn bộ: 77 OK, `test_week8_world` trượt mục đo tốc độ lưới đường (258 ms, càng về tối càng chậm; mục này không dính code đã sửa). Chưa thử tay.

- 2026-12-20, tiếng mưa: file mới `test_rain_sound.gd` 10/10, `test_audio` 28/28; toàn bộ: 76 OK, `test_week8_world` trượt mục đo tốc độ lưới đường (164,4 ms; chạy riêng hai lần cùng code 207,3 và 128,1 ms: dao động theo máy). Chưa nghe thử bằng tai.

- 2026-12-20, Bánh mật hoa: file mới `test_honey_cake.gd` 18/18; toàn bộ: 75 OK, `test_week8_world` trượt mục đo tốc độ lưới đường (141,9 ms; chạy lại riêng 162,6 ms) như các lần trước, mục này không dính code đã sửa. Chưa xem icon bằng mắt, chưa thử tay.

- 2026-12-20, đòn nối khi đổi người: file mới `test_switch_followup.gd` 10/10; `test_week7_party` 71/71, `test_skill_kits` 73/73; toàn bộ 75 file PASS. Chưa thử tay, chưa xem vòng sáng bằng mắt.

- 2026-12-20, thợ đói: file mới `test_worker_hunger.gd` 18/18, `test_kitchen` 16/16; toàn bộ 74 file PASS. Chưa thử tay, chưa xem bằng mắt.

- 2026-12-20, Bếp: file mới `test_kitchen.gd` 16/16; toàn bộ 73 file PASS. Chụp (`tools/capture_dec20i.gd`): lần đầu bảng Xây dựng 15 ô tràn đáy màn, mất nút Thoát; đã dời nút lên hàng tiêu đề, bảng sát mép trên, chụp lại `xay_dung_15_o.png` vừa màn; `bep_nguoi.png`, `bep_nau.png` (lửa, khói). Save không đổi. Chưa thử tay.

- 2026-12-20, Ruộng: file mới `test_farm.gd` 15/15; toàn bộ 72 file PASS. Chụp `ruong.png` (trống, đang lớn, chín), `xay_dung_14_o.png` (14 ô vừa màn) bằng `tools/capture_dec20h.gd`; save không đổi. Chưa thử tay.

- 2026-12-20, câu đố trên bản đồ M: file mới `test_puzzle_map_marks.gd` 12/12; toàn bộ 71 file PASS. Chụp `ban_do_cau_do.png` (`tools/capture_dec20g.gd`): ảnh cho thấy câu trụ đá thật ra nằm phía tây Mỏ Vàng (trước ghi nhầm "phía bắc Tàn Tích"), câu đẩy đá ở tây bắc Trại; đã sửa tài liệu. Save không đổi. Chưa thử tay.

- 2026-12-20, câu đố đẩy đá: file mới `test_rock_puzzle.gd` 20/20; toàn bộ 70 file PASS. Chụp có cửa sổ (`tools/capture_dec20f.gd`): lần đầu khung, bàn đạp, rương bị nền che (`z_index` âm), đã sửa và chụp lại `cau_do_day_da*.png`; thư mục save không đổi. Chưa thử tay.

- 2026-12-20, bão ảnh hưởng trạm và quái: file mới `test_storm_effects.gd` 15/15 (quái đột kích đi thật chậm còn 85%); toàn bộ 69 file PASS. Chưa thử tay.

- 2026-12-20, câu đố trụ đá: file mới `test_switch_puzzle.gd` 19/19; toàn bộ 68 file PASS. Chụp có cửa sổ (`tools/capture_dec20e.gd`): `cau_do_tru_da.png`, `cau_do_tru_da_bam.png`, `cau_do_tru_da_giai.png`; thư mục save không đổi. Chưa thử tay.

- 2026-12-20, Bình hồi phục lớn: file mới `test_glow_potion.gd` 15/15; toàn bộ 67 file PASS. Chụp `che_tao_dat_tho.png`, `che_tao_chua_co_tho.png` (`tools/capture_dec20k.gd`): nút đặt lần đầu chữ to, không kiểu, đã sửa cùng cỡ nút Chế tạo. Chưa thử tay.

- 2026-12-20, Cổng: file mới `test_gate.gd` 21/21 (người chơi, dân làng đi xuyên; quái bị chặn, đo bằng `test_move`); toàn bộ 66 file PASS. Chụp có cửa sổ (`tools/capture_dec20d.gd`): `cong_dong.png`, `cong_mo.png`, `xay_dung_13_o.png` (13 ô vừa màn); thư mục save không đổi (chỉ thêm log). Chưa thử tay.

- 2026-12-20, bão: file mới `test_weather.gd` 13/13 (đi bộ thật trong bão 93,5 so với 110); toàn bộ 65 file PASS. Chụp `bao.png` (thêm vào `tools/capture_dec20c.gd`); lần đầu mép tối gần như không thấy, đã đậm thêm. Chưa thử tay.

- 2026-12-20, Tường đá: file mới `test_stone_wall.gd` 13/13; toàn bộ 64 file PASS. Chụp có cửa sổ (`tools/capture_dec20c.gd`): `xay_dung_12_o.png` (bảng Xây dựng 12 ô vừa màn), `gieng_tuong_da.png` (giếng, 3 tường đá nối sát + rào), `nam_phat_sang.png` (đêm, 3 chỗ nấm phát sáng). Ảnh đầu cho thấy một chỗ nấm bị dời lên cầu, lần sau nằm dưới cây chặt được: đã dời chỗ, `test_night_mushrooms` thêm 2 mục (nền cỏ/rừng cách nước 2 ô, cách tài nguyên ≥32 px) 21/21. Chưa thử tay.

- 2026-12-20, Giếng nước: file mới `test_well.gd` 14/14; toàn bộ 63 file PASS. Chưa xem bảng Xây dựng (nay 11 ô) bằng mắt, chưa thử tay.

- 2026-12-20, nấm phát sáng ban đêm: file mới `test_night_mushrooms.gd` 19/19; toàn bộ 62 file PASS. Chưa thử tay, chưa xem bằng mắt.

- 2026-12-20, xem bằng mắt (chạy có cửa sổ `tools/capture_dec20b.gd`): `ban_do_ruong.png` (dòng "Rương ẩn: 1/6", ô vàng ở Mỏ Đá, ô xám đã mở; ô vàng đè chữ "M" của nhãn MỎ ĐÁ, để nguyên), `dan_quai_di_cu.png` (thông báo đàn di cư, slime trên đường), `tai_nguyen_dang_can.png` (chữ "[F] Thu thập Gỗ (x3) - đang cạn"). Chưa chụp trạm nghỉ đêm.

- 2026-12-20, đàn quái di cư: file mới `test_monster_migration.gd` 14/14; toàn bộ 61 file PASS (lần này cả mục tốc độ lưới đường của `test_week8_world`). Chưa thử tay.

- 2026-12-20, bảng cân bằng vàng: file mới `test_economy_table.gd` 11/11 (tính lại số trong bảng từ hằng số code). Không đổi code game.

- 2026-12-20, lịch trình ngày đêm ở trạm: file mới `test_station_schedule.gd` 14/14; toàn bộ: 58 OK, `test_week8_world` trượt mục đo tốc độ lưới đường (116,7 ms) như trước. Chưa thử tay, chưa xem bằng mắt.

- 2026-12-20, tài nguyên cạn dần: file mới `test_resource_strain.gd` 13/13; `test_step21_3`, `test_step17`, `test_levels`, `test_map_terrain`, `test_mana` PASS; `test_week8_world` 62/63 (mục tốc độ lưới đường 124,9 ms, dao động như trước). Chưa thử tay.

- 2026-12-20, rương ẩn trên bản đồ M: file mới `test_chest_map_marks.gd` 8/8; `test_treasure_chests`, `test_waypoints`, `test_minimap_fog`, `test_view` PASS; toàn bộ: 56 OK, `test_week8_world` trượt mục đo tốc độ lưới đường (114,2 ms) như trước. Chưa xem bằng mắt, chưa thử tay.

- 2026-12-20, thương nhân lang thang: file mới `test_wandering_merchant.gd` 14/14; toàn bộ 57 file: 56 OK, `test_week8_world` trượt mục đo tốc độ lưới đường (127,9 ms) như trước. Chụp `thuong_nhan.png` (lần đầu bảng bị thông báo đè, đã dời). Chưa thử tay.

- 2026-12-20, gợi ý lần đầu: file mới `test_tutorial_tips.gd` 11/11; `test_first_night`, `test_title_menu`, `test_week10_flow`, `test_system_menu`, `test_camp` PASS. Chụp có cửa sổ `goi_y_ruong_ngay.png` (khung gợi ý + rương ẩn + nhãn ngày), `ban_dem.png` (đêm); lần chụp đầu thấy khung bị thông báo che nên dời xuống dưới. Chưa thử tay.

- 2026-12-20, chu kỳ ngày đêm: file mới `test_day_night.gd` 18/18; toàn bộ 54 file: 53 OK, `test_week8_world` trượt mục đo tốc độ lưới đường (139,9 ms) như trước. Chưa xem bằng mắt, chưa thử tay.

- 2026-12-20, rương ẩn: file mới `test_treasure_chests.gd` 13/13; `test_view`, `test_waypoints`, `test_step21_1_2`, `test_week10_flow`, `test_map_terrain`, `test_minimap_fog`, `test_week9_story` PASS. Chưa xem bằng mắt, chưa thử tay.

- 2026-12-20, sửa công trình bằng nguyên liệu: file mới `test_building_repair.gd` 14/14; toàn bộ 52 file: 51 OK, `test_week8_world` trượt mục đo tốc độ lưới đường (100,4 ms) như trước. Chưa thử tay.

- 2026-12-20, âm thanh: file mới `test_audio.gd` 28/28; toàn bộ 51 file: 50 OK, `test_week8_world` trượt mục đo tốc độ lưới đường (103,5 ms, dao động như trước). Chưa nghe thử bằng tai.

- 2026-12-20, bản xuất `.exe`: màn hình chính để mở 11 phút không tắt; chạy `--headless` 60 giây (thế giới chạy, không lỗi); bấm Tiếp tục (tải save, không ghi), đi lại hơn 1 phút trong game, không tắt. Ảnh `docs/screenshots/ban_xuat_exe.jpg`. Lỗi 9 giây cũ (2026-11-10) coi như không còn; chưa chơi lâu, chưa thử máy khác.

- 2026-12-20, người chở hàng có thân (trạm → Kho chứa): file mới `test_station_porter.gd` 21/21; `test_week8_world` sửa mục chở hàng (chờ người đi bộ thật) 63/63; toàn bộ 50 file PASS. Chưa thử tay, chưa xem bằng mắt.

- 2026-12-19, dấu cấp trên công trình (nền đá, thoi vàng): `test_building_upgrade`, `test_step20_1/2/3`, `test_shop_levels` PASS. Chụp `docs/screenshots/cong_trinh_cap.png` (Kho cấp 2).

- 2026-12-19, cầu phép gây hiệu ứng theo nguyên tố: file mới `test_magic_elements.gd` 7/7; `test_weapons` sửa mục cầu phép theo thưởng Lửa, 37/37; `test_skill_kits`, `test_week7_party`, `test_anim_8dir`, `test_mana` PASS. Chưa thử tay.

- 2026-12-19, Cửa hàng nâng cấp được (thêm món, giảm sâu, hàng bậc cao): file mới `test_shop_levels.gd` 13/13; `test_shop`, `test_building_upgrade`, `test_raid_pressure`, `test_system_menu`, `test_camp`, `test_step20_4_5` PASS. Chụp `docs/screenshots/cua_hang_cap.png`. Chưa thử tay.

- 2026-12-19, bản đồ nhỏ che chỗ chưa đi: file mới `test_minimap_fog.gd` 6/6; `test_view`, `test_waypoints`, `test_map_terrain`, `test_step21_1_2` PASS. Chụp `docs/screenshots/ban_do_nho_che.png`.

- 2026-12-19, Thợ rèn đang làm ở căn cứ thì vũ khí giảm 20% quặng sắt: file mới `test_smith_discount.gd` 9/9; `test_weapons`, `test_step17/18`, `test_staffing` PASS, `test_week8_world` 61/62 (mục tốc độ dao động). Chưa thử tay.

- 2026-12-19, điểm dịch chuyển nhanh (2 cột đá, mở khi tới gần, ◆ trên bản đồ M): file mới `test_waypoints.gd` 11/11; `test_view`, `test_daily_chores`, `test_quest_journal`, `test_step21_1_2`, `test_week10_flow` PASS. Chụp `docs/screenshots/diem_dich_chuyen*.png`. Chưa thử tay bằng chuột.

- 2026-12-19, 4 việc vặt hằng ngày (thưởng vàng, nộp gỗ, làm mới theo ngày): file mới `test_daily_chores.gd` 21/21; sửa `test_quest_data` (10 → 14 nhiệm vụ) 11/11, `test_quest_journal` (ô Vặt có việc) 8/8; toàn bộ còn lại PASS trừ mục tốc độ lưới đường (dao động). Chụp `docs/screenshots/viec_vat_hang_ngay.png`. Chưa thử tay.

- 2026-12-19, đòn dậm đất (vòng đỏ báo trước) cho 2 tinh anh: `test_regional_enemies.gd` 23/23; `test_first_night`, `test_step16/18/19`, `test_skill_kits`, `test_camp`, `test_raid_pressure`, `test_week9_story`, `test_week10_flow` PASS. Chụp `docs/screenshots/tinh_anh_dam_dat.png` (chạy có cửa sổ). Chưa thử tay khi đánh thật.

- 2026-12-19, quái vùng tây/đông (Slime rêu, Slime đá, 2 tinh anh) + quái đặt sẵn hồi sinh sau 300 giây giờ game: file mới `test_regional_enemies.gd` 18/18; `test_step19` sửa số quái 19 → 30, 58/58; toàn bộ còn lại PASS trừ mục tốc độ lưới đường của `test_week8_world` (dao động). Chưa thử tay. Chi tiết `docs/QUAI_BOSS.md`.

- 2026-12-19, rèn vũ khí +1..+5 (bảng Tổ đội, menu nút vũ khí): file mới `test_weapon_refine.gd` 24/24; `test_weapons`, `test_levels`, `test_week7_party`, `test_skill_tree`, `test_character_ui`, `test_step21_1_2`, `test_weapon_storage` PASS. Chưa thử tay, chưa chụp menu.

- 2026-12-19, áp lực đột kích theo quy mô căn cứ + báo trước 30 giây: file mới `test_raid_pressure.gd` 20/20; `test_week8_world` 61/62 (mục tốc độ lưới đường dao động, lần chạy toàn bộ trước đó đạt), `test_step21_1_2`, `test_step21_3`, `test_camp` PASS. Chưa thử tay.

- 2026-12-19, thu nhỏ vật trên bản đồ cho hợp cỡ nhân vật: cụm đá mỏ, quặng sắt, vàng, Tinh ngân, bụi hoa vẽ 20px (trước 32px); bụi thảo dược còn 65%; đồ rơi luôn rộng 12px (trước icon 24px × 0,8). Vùng thu thập/nhặt giữ nguyên. Chạy `test_drop_and_quantity` 15/15, `test_pickup_all` 14/14, `test_step17` PASS, `test_week8_world` 61/62 (mục tốc độ lưới đường lỗi sẵn, trước khi sửa cũng lỗi). Chưa thử tay, chưa chụp.
- 2026-12-19, thu nhỏ slime (vẫn là icon Godot nhuộm xanh): hình từ ~28×23 xuống ~17×13px (`SCALE_NORMAL` 0,13×0,105), khung va chạm 16×12 (trước 24×18), thanh máu 16px sát đầu (`slime.tscn`). Sói đêm đầu dùng chung scene nên khung va chạm cũng nhỏ theo, cỡ hình sói giữ nguyên. Chạy `test_camp`, `test_first_night`, `test_levels`, `test_skill_kits`, `test_step16`, `test_step18`, `test_step19`, `test_weapons`, `test_week7_party`: không mục nào FAIL (lỗi "Parse JSON" ở `test_step16` có sẵn trước khi sửa). Chưa thử tay.

- 2026-11-24 (sau), sửa theo thử tay: Shiroi đi chéo xuống bị ngược (đổi hàng 5/6 trong `tools/make_char_sheets.gd`, cắt lại sheet); nhả hai phím chéo lệch nhau dưới 120 ms thì vẫn đứng hướng chéo (`player_anim_controller.gd`). File mới `test_anim_8dir.gd` 6/6; toàn bộ test PASS. Chưa thử tay lại.

- 2026-11-24, thử model 8 hướng cho Shiroi và Tiểu Mộng: toàn bộ test PASS (lần đầu `test_step21_1_2`, `test_step21_3` lỗi tải save, chạy lại riêng thì PASS). Sửa `test_step16`, `test_week7_party` theo sheet mới. Chụp `docs/screenshots/nhan_vat_8_huong.png`, `nhan_vat_8_huong_gan.png` (đứng yên, đủ 8 hướng). Chưa thử tay khi đi; chưa có hoạt ảnh tấn công/né/nhảy riêng (dùng khung đi bộ).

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
- **Thử tay:** 2026-12-15 chủ dự án thử tay toàn bộ phần làm từ 2026-12-01 tới 2026-12-08 (HUD/bảng gỗ nâu, thể lực riêng, kỹ năng riêng và hình kỹ năng, kho vũ khí, Thương, nhãn đồ rơi, bản đồ, Trại), báo ổn, không ghi lỗi. 2026-11-17 thử tay trọn game, ổn. Gacha đã được thử tay từ trước.

## Việc còn lại sau lớp 1

1. Phần đất mới (tây, đông) đã có tài nguyên và quái, chưa có nhiệm vụ cốt truyện.
2. Xuất bản: 2026-12-20 xuất lại `build/Shiroi.exe` (119 MB, nhúng pck) bằng lệnh `Godot --headless --path . --export-release "Windows Desktop" build/Shiroi.exe`; chạy thử không tái hiện lỗi tự tắt 9 giây (xem Kiểm thử). Chưa thử trên máy khác.

## Lỗi chờ sửa (ghi trước, sửa sau khi chủ dự án báo hết)

- (Danh sách gom ngày 2026-12-19 → 21 đã sửa hết ngày 2026-12-21, xem mục Kiểm thử và Nhật ký.)
- (trống)

## Nhật ký gần nhất

- 2026-12-22 (sửa): vệt chém kiếm dày đều (0,28 bán kính) suốt chiều dài, đuôi đứng ở mép bắt đầu nên quét xong thấy trọn cung 110° rồi mờ; vẫn đổi chiều mỗi nhát (chủ dự án chọn A). Đã xem ảnh 4 khung. `test_weapons` 37/37, `test_weapon_storage` 32/32, `test_held_weapon` 9/9. Chưa thử tay.

- 2026-12-22 (sửa gom lỗi): vệt chém kiếm quay lại bản quét cung (dựng lại từ lịch sử trò chuyện vì chưa từng commit), bỏ chấm lóe và 3 tia ở mũi; ô kết quả Triệu hồi lúc úp giống hệt nhau (chủ dự án chọn giữ hồi hộp), lật tới nửa mới lóe màu độ hiếm, ô nhân vật lóe to có tia rồi 0,45 giây sau mới vào màn nhân vật. `test_week6_gacha` 51/51 (thêm mục "lóe trước, chưa vào màn nhân vật ngay"), `test_gacha_target` 23/23, `test_weapons` 37/37, `test_weapon_storage` 32/32. Đã xem ảnh vệt chém 4 khung và lưới ô. Chưa thử tay.

- 2026-12-22 (mảng 12): `docs/THU_TAY.md` thêm 21 mục **[22/12]** cho đợt sửa commit `6f5c442`, sửa các dòng cũ (phím T/H, 9 rương, 7 câu đố, bỏ dòng "lỗi lướt chưa sửa"). Chỉ là tài liệu.

- 2026-12-21 (gom lỗi, nhiều mảng): sửa cả danh sách "Lỗi chờ sửa": Esc ở bảng Thương nhân; rương trong tường; chuột phải lướt; vệt chém kiếm; thương dài 56, hồi 0,5 giây; nắng ban ngày và chiều tối sáng hơn; chữ ở Đài đá đón trăng; thương nhân thỉnh thoảng đứng ngoài bản đồ; câu đố (đi vào đá là đẩy, rương ẩn tới khi giải, thêm 4 câu đố, 3 rương ẩn); bảng Triệu hồi lật ô + màn nhân vật 5★; Triệu hồi sang phím T, phím H mở **Thư viện chiến thuật** mới. Chi tiết ở mục Kiểm thử.

- 2026-12-21 (mảng 12): nháp cho chủ dự án: danh sách thử tay `docs/THU_TAY.md` (6 phần, đánh dấu mục mới), nháp báo cáo `docs/BAO_CAO_NHAP.md` (5 chương, chưa theo mẫu trường, chỗ `[CẦN BỔ SUNG]`), nháp bố cục slide `docs/SLIDE_NHAP.md` (16 slide). Chỉ là tài liệu, không đổi code.

- 2026-12-21 (mảng 12): **Sơ đồ kiến trúc** dạng ảnh cho báo cáo `docs/screenshots/so_do_kien_truc.png` (script `tools/make_architecture_diagram.py`).

- 2026-12-21 (mảng 11): rà soát lần 2; bảng Nhân vật và Tổ đội nền đục hẳn, thông báo không còn lộ qua. `test_character_ui` 22/22, `test_week7_party` đạt.

- 2026-12-21 (mảng 6): **Câu đố bếp lửa** phía đông Mỏ Vàng: thắp 3 bếp trong 12 giây để mở rương. Chi tiết `docs/BAN_DO.md`.

- 2026-12-21 (mảng 7): **Cân bằng vàng**: trạm Mỏ vàng sinh chậm gấp 3 (~680 vàng/giờ với 1 NPC thay vì ~2040). Chi tiết `docs/KINH_TE.md`.

- 2026-12-21 (mảng 11): bảng thương nhân lang thang có hình vật phẩm, giá tô màu theo tiền đang có. Bảng Nhân viên đã xem, ổn.

- 2026-12-21 (mảng 11): **Cảnh báo sắp gục**: máu dưới 25% thì mép màn hình đỏ nhấp nháy. Chi tiết `docs/GIAO_DIEN.md`.

- 2026-12-21 (mảng 11 + 5): quái chết văng chùm giọt màu thân, boss chết rung màn hình. Chi tiết `docs/GIAO_DIEN.md`.

- 2026-12-21 (mảng 11): **Màn hình chính** có nền trời đêm động (sao, trăng, rừng nhiều lớp, đom đóm) và hình nhân vật chính. Chi tiết `docs/GIAO_DIEN.md`.

- 2026-12-21 (mảng 11 + 5): **Thanh máu boss/tinh anh** ở giữa phía trên khi giao chiến, có tên và phần máu vừa mất tụt dần. Chi tiết `docs/GIAO_DIEN.md`.

- 2026-12-21 (mảng 11): Kho chứa: tên vật phẩm dài cắt đuôi có "…" thay vì mất chữ đầu. Chạy riêng 3 test Kho (`test_drop_and_quantity`, `test_step20_3`, `test_step20_4_5`) đều đạt.

- 2026-12-21 (mảng 11): **Theme nút gỗ chung** cho mọi nút chưa có kiểu riêng (`assets/ui/game_theme.tres`); sửa số lượng trong ô Túi đồ đè viền. Chi tiết `docs/GIAO_DIEN.md`.

- 2026-12-21 (mảng 11 + 8): bảng Xây dựng hiện hình thu nhỏ từng công trình thay cho vạch màu; bảng Chế tạo sửa cỡ chữ danh sách. Chi tiết `docs/GIAO_DIEN.md`.

- 2026-12-21 (mảng 11 + 4): **Làm đẹp bảng Triệu hồi**: nút gỗ, thẻ nhân vật có chân dung/viền màu nghề/sao, vòng triệu hồi xoay và lóe khi quay. Chi tiết `docs/GIAO_DIEN.md`.

- 2026-12-21 (mảng 11 + 5): **Số sát thương bay lên** (trắng/vàng khi đánh quái, đỏ khi mất máu, xanh khi hồi máu, xếp tầng khi đánh dồn dập). Chi tiết `docs/GIAO_DIEN.md`.

- 2026-12-21 (rà soát, mảng 11 + 9): công cụ `tools/audit_tour.gd` đi lưới 5×4 khắp bản đồ ngày/đêm và mở 8 bảng, chụp ảnh. Sửa: nhật ký nhiệm vụ hiện mã thô ("forest_clearing", "deep_forest_plot", dòng "Cờ: ... = true") nay là chữ thường; thông báo "Tiến độ [[Hệ Thống] ...]" bỏ ngoặc thừa; bỏ băng thông báo riêng của nhật ký (trùng thông báo góc trái, đè tiêu đề bảng). Vẽ lại cổng khóa vùng (trụ đá + màn sáng, chữ có viền), ảnh `docs/screenshots/cong_tan_tich_moi.png`. Thêm 4 tiếng đòn quái (`docs/AM_THANH.md`). Không thấy lỗi script khi đi hết bản đồ.

- 2026-12-21 (mảng 1): **Lựa chọn có hậu quả** cuối chuỗi Rừng Nguyệt Ảnh: để các bóng ở lại hoặc tiễn đi (bóng tan, thêm mảnh Sổ Sự Thật, người giữ đèn đổi lời). Màn chữ có trang lựa chọn. Chủ dự án đồng ý, lời do Claude viết. Chi tiết `docs/NHIEM_VU.md`.

- 2026-12-21 (mảng 12): chọn sơ bộ 17 cặp ảnh cho báo cáo đồ án, `docs/ANH_BAO_CAO.md` (đã kiểm các tệp có thật). Chờ chủ dự án duyệt.

- 2026-12-21 (mảng 5): **Đòn thứ hai cho hai tinh anh**: rêu tinh anh phun vòng 8 bào tử, đá tinh anh dậm xong văng 6 mảnh đá. Giả định của Claude. Chi tiết `docs/QUAI_BOSS.md`.

- 2026-12-21 (mảng 9 + 8): **Đồ trang trí theo cấp** cho tháp canh, Kho chứa, Hàng rào, trạm khai thác (vẽ bằng code, chờ hình riêng). Chi tiết `docs/CAN_CU.md`.

- 2026-12-21 (mảng 11): thêm 3 **gợi ý lần đầu** cho Lưu Ảnh, Sổ Sự Thật, bị làm chậm. Chi tiết `docs/GIAO_DIEN.md`.

- 2026-12-21 (mảng 5): **Boss vùng mỏ Nhím Đá Chúa** (Mỏ Vàng): lăn liên tiếp 3 lần có ngắm lại, dậm đất khi sát bên, rơi 2 Vàng khối, hồi sinh 20 phút. Giả định của Claude. Chi tiết `docs/QUAI_BOSS.md`.

- 2026-12-21 (mảng 9 + 3): **Hình vũ khí trên tay** vẽ bằng code cho 5 loại, động tác theo kiểu đánh. Chi tiết `docs/KINH_TE.md`.

- 2026-12-21 (mảng 5): **3 loài quái mới** (chủ dự án yêu cầu, tên/số liệu Claude đặt): Nấm phun (phun bào tử làm chậm, giữ khoảng cách), Dơi đêm (chỉ ban đêm, lượn chữ chi), Nhím đá (gồng có vạch báo rồi lăn, đâm tường thì choáng). 10 con đặt ở Khu Rừng và các mỏ. Chi tiết `docs/QUAI_BOSS.md`.

- 2026-12-21 (mảng 7 + 1): **Nhiệm vụ mở khóa vũ khí**: rèn bậc Tinh Luyện cần xong nhiệm vụ phụ "Lửa Rèn Tinh Luyện" (hạ 2 quái tinh anh). Giả định của Claude. Chi tiết `docs/KINH_TE.md`.

- 2026-12-21 (mảng 1 + 11): **Sổ Sự Thật** trong bảng nhiệm vụ (J): liệt kê mảnh đã có và câu hỏi bỏ ngỏ, mở theo nhiệm vụ đã xong; dữ liệu `data/story/truth_book.json`, câu chữ Claude viết từ phần đã chốt, chờ chủ dự án sửa. Chi tiết `docs/NHIEM_VU.md`.

- 2026-12-21 (mảng 11): **Ô Q trên HUD** cho Lưu Ảnh (chỉ hiện khi đã nhận, ở thẻ người ra sân, có số giây chờ); khung gợi ý Hệ thống dời phải để không che. Chi tiết `docs/KY_NANG.md`.

- 2026-12-21 (mảng 6): **Đêm Kuro** (giả định của Claude: đêm mỗi ngày thứ 7): trời gần đen, quầng sáng nhỏ lại, nhãn "Đêm Kuro", không có bóng người, người giữ đèn nhắc kiêng vào rừng. Chi tiết `docs/BAN_DO.md`.

- 2026-12-21 (mảng 1 + 3): **Chuỗi Rừng Nguyệt Ảnh và kỹ năng Q Lưu Ảnh**: 5 nhiệm vụ theo khung đã duyệt (bóng người đêm trăng, người giữ đèn, ba cái bóng, đài đá có quái canh giữ, đối chiếu); Q hồi 35% máu, chờ 60 giây. Vị trí, con số, câu dẫn là giả định của Claude; chưa làm lịch đêm Kuro. Chi tiết `docs/NHIEM_VU.md`, `docs/KY_NANG.md`.

- 2026-12-20 (mảng 2): **Độ thân thiết** (giả định của Claude, chỉ cơ chế): nhân vật triệu hồi trong đội tích theo phút giờ game, 5 cấp (10/30/60/100/150 phút), mỗi cấp +5 Tinh Vẫn; bảng Nhân vật ghi "Thân thiết N/5". Dòng hồ sơ chờ chủ dự án viết. Chi tiết `docs/NHAN_VAT.md`.

- 2026-12-20 (mảng 12): **Xây/phá công trình không còn khựng**: lưới đường chỉ dò lại vùng quanh công trình (~0,2 ms thay ~150 ms dò cả bản đồ); sửa luôn lỗi cũ dò ngay lúc xây nên lưới chưa thấy công trình mới. Chi tiết `docs/KY_THUAT.md`.

- 2026-12-20 (mảng 8): **Thợ tối về Nhà ở ngủ** (giả định của Claude): thợ gacha ở trạm khai thác đi bộ về Nhà ở gần nhất lúc đêm, sáng quay lại; Lính canh gác đêm; chưa có Nhà ở thì nghỉ tại trạm. Chi tiết `docs/CAN_CU.md`.

- 2026-12-20 (mảng 12): **Thế giới chạy khi đi xa**: rà code không có giới hạn theo khoảng cách, thêm test `test_world_far.gd`. **Bảng kết quả kiểm thử** cho báo cáo: `tools/make_test_report.py` sinh `docs/KET_QUA_KIEM_THU.md`.

- 2026-12-20 (mảng 8): **Chỗ ngủ** (giả định của Claude): mỗi cấp Nhà ở 2 chỗ; NPC thuê + thợ gacha ở trạm/tháp canh nhiều hơn chỗ ngủ thì người làm ở trạm ×0,85; Nhà ở ghi "Chỗ ngủ: người/chỗ". Chi tiết `docs/CAN_CU.md`.

- 2026-12-20 (mảng 11): rà khung bảng: mọi bảng mở bằng phím đã tông gỗ; còn bảng debug F3 và thông báo lưu cũ (không hiện trong game), để nguyên.

- 2026-12-20 (mảng 8 + 7): **Đơn đặt thợ** (giả định của Claude): nút "Đặt thợ làm" ở bàn chế tạo; Thợ rèn nhận vũ khí, Vàng khối; Dược sư nhận 3 loại bình; nguyên liệu lấy Kho chứa trước rồi túi; tối đa 5 đơn mỗi nghề, 60 giây/món khi thợ đang được giao việc; xong vào Kho chứa (không có thì túi). Chi tiết `docs/CAN_CU.md`.

- 2026-12-20 (mảng 11 + 7): **Nhãn "No" trên HUD** khi đang no bụng (Bánh mật hoa): góc trên ảnh đại diện thẻ người ra sân. Chi tiết `docs/KINH_TE.md`.

- 2026-12-20 (mảng 11): **Đổi phím trong Cài đặt** (giả định của Claude): 8 phím đổi được (đi 4 hướng, E, R, B, J), trùng thì đổi chỗ, phím dành riêng bị từ chối, nút "Phím mặc định"; lưu `[keys]` trong `user://settings.cfg`. Ô E/R trên HUD ghi theo phím đã đổi; chữ nhắc vẫn ghi phím mặc định. Chi tiết `docs/GIAO_DIEN.md`.

- 2026-12-20 (mảng 8 + 6): **Bão hư hại nhẹ công trình** (giả định của Claude): mỗi 30 giây giờ game của cơn bão mọi công trình mất 2% máu tối đa, không dưới 50%; tải save giữa bão không trừ lại. Chi tiết `docs/CAN_CU.md`.

- 2026-12-20 (mảng 10): **Tiếng mưa khi bão** (giả định của Claude): `tools/make_sfx.gd` sinh `rain.wav` (ồn lọc thấp + giọt tí tách, lặp liền); AudioManager phát lặp khi bão, mờ dần lên −12 dB, tạnh thì mờ dần rồi dừng. Chưa nghe thử. Chi tiết `docs/AM_THANH.md`.

- 2026-12-20 (mảng 7): **Bánh mật hoa** (giả định của Claude): món ăn cho người chơi, bàn chế tạo 2 Mật hoa + 1 Thảo dược; ăn thì no bụng 300 giây giờ game: hồi thể lực ×1,5, tự hồi 1 máu/giây; cờ `player_fed_until`. Chi tiết `docs/KINH_TE.md`.

- 2026-12-20 (mảng 3): **Đòn nối khi đổi người** (giả định của Claude): dùng E/R rồi đổi người trong 2 giây thì người vào chém quanh mình bán kính 72, 1,5 × tấn công, không xuyên tường, hồi 5 giây; độc lập với phối hợp nguyên tố. Chi tiết `docs/KY_NANG.md`.

- 2026-12-20 (mảng 8): **Thợ đói** (giả định của Claude): Trại đã có Bếp mà hết no quá 360 giây giờ game thì phần người làm ở trạm khai thác ×0,75, trạm báo "Thợ đói"; chưa xây Bếp thì không đói; Bếp đầu tiên tính như vừa ăn. Dùng lại cờ `meal_until`. Chi tiết `docs/CAN_CU.md`.

- 2026-12-20 (mảng 8): **Bếp** (giả định của Claude): 2×2, 6 Đá + 4 Ván gỗ; F nấu bữa (2 Thảo dược + 2 Gỗ), 360 giây giờ game thợ ở trạm khai thác làm nhanh ×1,25; cờ `meal_until`. Bảng Xây dựng 15 ô: nút Thoát lên hàng tiêu đề cho vừa màn. Chi tiết `docs/CAN_CU.md`.

- 2026-12-20 (mảng 8): **Ruộng thảo dược** (giả định của Claude): 2×2, 4 Gỗ + 2 Ván gỗ; F gieo 1 Thảo dược, 180 giây giờ game sau F thu 4; cờ `farm_planted_at`. Chi tiết `docs/CAN_CU.md`.

- 2026-12-20 (mảng 6 + 11): **Câu đố trên bản đồ M** (giả định của Claude): câu đố đã thấy/đã giải có chấm tròn (xanh ngọc chưa giải, xám đã giải), dòng "Câu đố: n/2"; cờ `puzzles_seen`. Chi tiết `docs/BAN_DO.md`.

- 2026-12-20 (mảng 6): **Câu đố đẩy đá** (giả định của Claude): khung 7×5 ô phía tây bắc Trại, F đẩy tảng đá 1 ô; đẩy lên bàn đạp thì rương mở (100 vàng, 5 Tinh Vẫn, 3 Quặng vàng, 2 Bình hồi phục nhỏ), một lần, cờ `puzzles_solved`. Chi tiết `docs/BAN_DO.md`.

- 2026-12-20 (mảng 6 + 8): **Bão ảnh hưởng thế giới** (giả định của Claude): quái đi chậm còn 85% như người chơi; người làm ở trạm khai thác trú mưa như ban đêm (trạm chỉ tự sinh theo cấp, chờ tạnh mới chở hàng); tháp canh vẫn gác. Chi tiết `docs/BAN_DO.md`, `docs/CAN_CU.md`.

- 2026-12-20 (mảng 6): **Câu đố trụ đá** (giả định của Claude): 4 trụ phía tây Mỏ Vàng, F bấm một trụ thì nó và hai trụ cạnh đổi sáng/tối; sáng cả 4 thì mở rương phong ấn (120 vàng, 10 Tinh Vẫn, 2 Tinh thể Phong, 1 Bình hồi phục lớn), một lần, cờ `puzzles_solved`. Chi tiết `docs/BAN_DO.md`.

- 2026-12-20 (mảng 7): **Bình hồi phục lớn** (giả định của Claude): công thức đầu tiên dùng Nấm phát sáng, bàn chế tạo 2 Nấm + 2 Thảo dược + 1 Gel slime → bình hồi 80 HP (nhỏ 30); giá gốc 70, chỉ chế được. Chi tiết `docs/KINH_TE.md`.

- 2026-12-20 (mảng 8): **Cổng** (giả định của Claude): 2×1, 3 Ván gỗ + 1 Đá chế biến, 300 máu; ở lớp va chạm riêng nên người chơi và dân làng đi qua, chỉ quái bị chặn; quái đột kích coi như rào (không nhắm, bị chặn thì phá); cánh mở khi người/dân làng đứng gần. Chi tiết `docs/CAN_CU.md`.

- 2026-12-20 (mảng 6): **Bão** (giả định của Claude): 25% số ngày, từ 30% ngày kéo dài 150 giây giờ game; mưa xiên, mép màn tối, người chơi chậm 85%; tính từ giờ game nên không lưu gì. Chi tiết `docs/BAN_DO.md`.

- 2026-12-20 (mảng 8): **Tường đá** (giả định của Claude): 2×1, 2 Đá chế biến, 450 máu; vật cản như rào (quái không nhắm, bị chặn thì phá), nối sát rào/tường; sửa chỉ tốn đá. Chi tiết `docs/CAN_CU.md`.

- 2026-12-20 (mảng 8): **Giếng nước** (giả định của Claude): công trình mới trong Trại (2×2, 8 Đá + 2 Ván gỗ, hình vẽ bằng code); F uống nước hồi 30% máu cả đội, mỗi giếng chờ 120 giây giờ game (cờ `well_used_at`). Không nâng cấp. Chi tiết `docs/CAN_CU.md`.

- 2026-12-20 (mảng 6 + 7): **Nấm phát sáng chỉ hiện ban đêm** (giả định của Claude): 8 chỗ mọc ngoài Trại, ban đêm hiện kèm quầng sáng, F hái 2 Nấm phát sáng (vật phẩm mới, bán 9 vàng); mỗi chỗ một lần mỗi đêm, cờ `mushrooms_picked`. Chưa có công thức dùng. Chi tiết `docs/BAN_DO.md`.

- 2026-12-20 (mảng 5 + 6): **Đàn quái di cư** (giả định của Claude): 40% số ngày, 4 slime đi theo một trong 3 tuyến (Khu Rừng, Mỏ Sắt, Mỏ Vàng), tới nơi hoặc quá 240 giây thì biến mất khi người chơi ở xa; hạ cả đàn +40 vàng; không lưu vào save, cờ `migration_day`. Chi tiết `docs/QUAI_BOSS.md`.

- 2026-12-20 (mảng 7): **Bảng thu nhập vàng và chi phí** trong `docs/KINH_TE.md` (giả định của Claude, tính từ code): Mỏ vàng 1 NPC ~2040 vàng/giờ, 3 NPC ~3720; tự đào tối đa ~1200; việc vặt 250/ngày; chi phí trạm ~130, nâng cấp ~295/~660, rèn +5 600 vàng. Nhận xét: Mỏ vàng áp đảo (thuê NPC hoàn vốn ~3,6 phút); mới đề xuất hướng chỉnh, chưa sửa.

- 2026-12-20 (mảng 8): **Lịch trình ngày đêm ở trạm khai thác** (giả định của Claude): đêm người làm nghỉ (trạm chỉ tự sinh theo cấp, chấm người tối), kho đầy thì người chở hàng chờ sáng; chuyến đang đi vẫn đi nốt; tháp canh vẫn gác. Chi tiết `docs/CAN_CU.md`.

- 2026-12-20 (mảng 12): **Tài liệu kiến trúc** `docs/KY_THUAT.md` cho báo cáo đồ án: 13 autoload và vai trò, các nhóm nút của `main.tscn`, luồng chạy, luồng lưu/tải (ghi tạm + `.replace_backup`, kiểm schema), quy ước lưu bằng cờ WorldState, cách chạy test, công cụ `tools/`, lệnh xuất bản. Chỉ là tài liệu, không có test; đã đối chiếu với `project.godot`, `main.tscn`, `save_manager.gd`.

- 2026-12-20 (mảng 7): **Tài nguyên cạn dần** (giả định của Claude): mỗi lần khai thác +1 độ cạn, tự giảm 1/300 giây giờ game; quá 2 thì thời gian mọc lại x1,5, x2... tối đa x4; chữ nhắc "- đang cạn"; cờ `strain_<id>`. Chi tiết `docs/KINH_TE.md`.

- 2026-12-20 (mảng 6 + 11): **Rương ẩn trên bản đồ M** (giả định của Claude): chỉ đánh dấu rương đã thấy (tới trong 90 px, cờ `chests_seen`) hoặc đã mở, ô vàng chưa mở / xám đã mở; dòng "Rương ẩn: n/6" giữa tiêu đề. Chi tiết `docs/BAN_DO.md`.

- 2026-12-20 (mảng 7): **Thương nhân lang thang** (số liệu do Claude đặt): mỗi ngày trong game 50% ghé cạnh đống lửa Trại từ sáng tới chiều tối, bán 3 món hiếm không có ở Cửa hàng (tối đa 2 mỗi món, giá x1,2); F mở bảng mua; cờ `merchant_bought`. Chi tiết `docs/KINH_TE.md`.

- 2026-12-20 (mảng 1 + 11): **Gợi ý hướng dẫn lần đầu**: 10 gợi ý "[HỆ THỐNG]" không dừng game cho Trại, xây, Kho, trạm, triệu hồi, lên cấp, đột kích, sửa, đêm, bản đồ; mỗi cái một lần (cờ `tips_seen`). Chi tiết `docs/GIAO_DIEN.md`.

- 2026-12-20 (mảng 6 + 12): **Chu kỳ ngày đêm** (số liệu do Claude đặt): 12 phút giờ game mỗi ngày, chạy sau đêm đầu, mốc ở cờ `day_cycle_start`; đêm phủ xanh tối + quầng sáng quanh nhân vật, quái thường x1,25 sát thương; nhãn "Ngày n • buổi" dưới bản đồ nhỏ. Chưa làm phần lore (đêm Kuro, bóng người). Chi tiết `docs/BAN_DO.md`.

- 2026-12-20 (mảng 6): **Rương ẩn**: 6 rương ngoài thế giới (rừng, mỏ đá, mỏ sắt, tàn tích, bờ tây nam, đồi đông), tới gần mới hiện, F mở nhận vàng/nguyên liệu/Tinh Vẫn; lưu bằng cờ `chests_opened`. Vị trí, thưởng do Claude đặt. Chi tiết `docs/BAN_DO.md`.

- 2026-12-20 (mảng 8): **Sửa công trình bị hỏng** (giả định của Claude): đứng cạnh, chữ nhắc cam "[F] Sửa"; mỗi 50 máu mất 1 gỗ, mỗi 100 máu 1 đá (rào chỉ gỗ), sửa một lần đầy máu; đủ nguyên liệu thì F sửa trước khi mở kho/giao việc/nâng cấp, thiếu thì F làm việc cũ. Chi tiết `docs/CAN_CU.md`.

- 2026-12-20 (mảng 10): **Âm thanh tổng hợp bằng code** (giả định của Claude, chủ dự án giao tự làm): `tools/make_sfx.gd` sinh 11 tiếng hiệu ứng + 2 nhạc nền vào `assets/audio/`; autoload mới `AudioManager` phát theo EventBus, chém/trúng đòn/bị đánh, mọi nút bấm, báo đột kích; nhạc Trại khi trong vòng Trại, nhạc khám phá khi ra ngoài. Chi tiết `docs/AM_THANH.md`. Chưa nghe thử.

- 2026-12-20 (mảng 8): **Người chở hàng có thân**: kho trạm đầy thì một người áo xanh mang bao đi bộ theo lưới đường tới Kho chứa gần nhất còn chỗ, giao rồi về trạm (thời gian chở tùy khoảng cách); Kho hết chỗ thì mang về, 10 giây thử lại; kẹt đường 3 lần thì tới thẳng; không có đường thì chở bằng thời gian như cũ. Không đổi save (người chở không lưu). Code `base_building.gd`, bao hàng vẽ trong `autonomous_test_npc.gd`. Chi tiết `docs/CAN_CU.md`. Còn lại: NPC thuê lúc rảnh vẫn là chấm xanh.

- 2026-12-19 (mảng 9 + 5): **Hình quái pixel art vẽ bằng code** (chủ dự án giao tự làm, không chờ ảnh). Tool `tools/make_enemy_sprites.gd` sinh 8 ảnh vào `assets/enemies/` (mỗi ảnh 5 khung ngang: 0–3 đi/nhún, 4 ra đòn; quay phải, game lật ngang): slime xanh, slime rêu (rêu + mầm lá), slime đá (vết nứt), slime rêu tinh anh (hoa, mắt vàng sáng), slime đá tinh anh (gai tinh thể hổ phách, mắt cam), Thủ Lĩnh Slime (tím, vương miện vàng ngọc đỏ), sói xám, Sói Đầu Đàn (bờm, mắt đỏ, sẹo); khung 4 của sói há miệng nhe răng. `slime.gd` tự nạp `assets/enemies/<enemy_id>.png` (không có thì dùng slime.png), đổi `SCALE_NORMAL` cũ (tính theo icon 128px) sang cỡ khung để hình giữ cỡ cũ; chạy khung theo tốc độ, gồng/cắn/dậm dùng khung 4, co giãn gồng giảm còn 40% (sói 25%) vì khung đã vẽ tư thế; bỏ nhuộm màu. Thủ Lĩnh Slime (`test_boss.tscn/.gd`) dùng ảnh mới, khung 4 khi đập đất. Đòn dậm đất của tinh anh thêm vết nứt toả ra và mảnh đá văng. `slime.tscn` bỏ icon Godot. Test `test_regional_enemies` đổi mục so cỡ (so bề ngang hiển thị thật vì khung khác cỡ) + 2 mục ảnh riêng: 25/25; `test_first_night` 51/51, `test_raid_pressure` 20/20, `test_camp` 37/37, `test_magic_elements` 7/7; toàn bộ 49 file: 48 OK, `test_week8_world` trượt mục đo tốc độ lưới đường (109 ms) như các lần trước. Chụp trong game `docs/screenshots/quai_pixel.png` (đủ loài cạnh nhau, cỡ hợp tile). Chưa thử tay (chưa xem chuyển động, chưa xem vết nứt dậm đất bằng mắt). **Còn lại của đợt nhân vật:** 4 nhân vật gacha (Thợ rèn, Tiều phu, Thợ mỏ, Lính canh) vẫn mượn hình Shiroi nhuộm màu; chờ chủ dự án chốt tên/hồ sơ và ảnh (tự vẽ hoặc AI) rồi cắt bằng `make_char_sheets.gd`. Hiệu ứng riêng từng kỹ năng đã có từ 2026-12-01 (kế hoạch ghi sót).

- 2026-12-19 (mảng 11): bảng Hệ thống thêm ô **Lưu game (F5)**, **Tải game (F9)**, **Cài đặt** (mở menu Esc ở bảng Cài đặt) theo yêu cầu "thêm hết nút còn thiếu"; không thêm Debug (F3, chỉ để phát triển) và Chế tạo (phải đứng cạnh bàn). 11 ô, thu ô 92 -> 84 cho vừa 3 hàng. `test_system_menu` 43/43; toàn bộ 40 file: 39 PASS, `test_week8_world` trượt mục đo tốc độ như trước. Ảnh `bang_he_thong.png` chụp lại. Chưa thử tay, chưa commit.

- 2026-12-19 (mảng 11): **Làm lại menu Esc** theo chọn của chủ dự án (menu gọn + bảng Cài đặt): 5 nút Tiếp tục / Lưu / Tải / Cài đặt / Về màn hình chính (bấm 2 lần, thay Khởi động lại); bảng Cài đặt có toàn màn hình, âm lượng tổng (chưa có âm thanh, làm sẵn), phím tắt 2 cột; lưu `user://settings.cfg`. Chi tiết `docs/GIAO_DIEN.md`. Test mới `test_pause_settings.gd` 13/13 (giữ nguyên file cài đặt thật của máy); toàn bộ 40 file PASS (lần này cả `test_week8_world`). Chụp `menu_esc.png`, `cai_dat.png` (lần đầu bảng Cài đặt tràn đáy, đã xếp phím tắt 2 cột). Chưa thử tay, chưa commit.

- 2026-12-19 (mảng 11): bảng Hệ thống thêm ô **Cửa hàng** theo yêu cầu chủ dự án: mở bảng Cửa hàng từ xa nếu đã xây Cửa hàng ở Trại, chưa xây thì báo (giả định của Claude, chưa hỏi). Icon túi tiền vẽ bằng code. `test_system_menu` thêm 4 mục, 36/36; chạy lại `test_shop`, `test_view`, `test_title_menu` PASS. Chưa xem bằng mắt, chưa thử tay, chưa commit.

- 2026-12-19 (mảng 4): **Gacha** thêm theo chọn của chủ dự án: nhân vật mục tiêu (50%, trượt thì lần sau chắc chắn), lịch sử 50 lượt, Tinh Hồn dư (đủ 5 bậc) đổi 25 Tinh Vẫn, đổi 200 vàng lấy 10 Tinh Vẫn (tối đa 50/ngày). Bảo hiểm 40 lượt và Tinh Hồn có từ trước. Tạo `docs/GACHA.md`. Test mới `test_gacha_target.gd` 23/23; sửa lỗi lịch sử tải từ JSON bị số thực (làm `test_week6_gacha` trượt, nay PASS). Toàn bộ 39 file: 38 PASS, `test_week8_world` trượt mục đo tốc độ như trước. Chưa xem bảng gacha bằng mắt, chưa thử tay, chưa commit (chủ dự án muốn thử tay rồi commit chung với nâng cấp công trình và cây kỹ năng).

- 2026-12-19 (mảng 3, lớp 4): **Cây kỹ năng nhân vật chính** theo chốt của chủ dự án (Tinh Vẫn, 3 nhánh Kiếm/Phong/Sinh tồn × 5 nút, chỉ số + đổi E/R, tẩy điểm 100 vàng hoàn Tinh Vẫn). Giá 5/10/15/20/30 Tinh Vẫn, cần cấp 1/4/8/12/16. Tab 5 "Cây kỹ năng" ở bảng C. Chi tiết `docs/KY_NANG.md`. Save: `party.skill_tree`. Test mới `test_skill_tree.gd` 34/34; toàn bộ 38 file: 37 PASS, `test_week8_world` trượt mục đo tốc độ như trước. Chưa chụp ảnh, chưa xem tab bằng mắt, chưa thử tay, chưa cân bằng, chưa commit. Còn lại: combo khi đổi người.

- 2026-12-19: thêm mục "Việc cụ thể theo lớp" vào `docs/KE_HOACH.md` (danh sách việc dự kiến cho lớp 3–8, đánh ★ việc sát đề tài). Không đụng code.

- 2026-12-19 (mảng 8): **Nâng cấp công trình** theo đề xuất chủ dự án chốt: Kho chứa, tháp canh, rào, 5 trạm khai thác tối đa cấp 3, trả vàng + nguyên liệu; mỗi cấp +30% máu; Kho 30/40/50 ô, tháp 12/16/20 sát thương và tầm 160/176/192, trạm kho 30/45/60 và tự sinh 1/2/3. Nâng qua bảng Kho, bảng giao việc, F cạnh rào. Chi tiết, giá: `docs/CAN_CU.md`. Test mới `test_building_upgrade.gd` 30/30; sửa `test_step20_2`, `test_step20_3` (tiêu đề "Kho chứa cấp 1", đếm ô hiện). Toàn bộ 38 file: 37 PASS, `test_week8_world` trượt mục đo tốc độ lưới đường như trước. Chưa chụp ảnh, chưa xem bảng Kho bằng mắt, chưa thử tay, chưa commit. Còn lại: hình công trình đổi theo cấp; áp lực đột kích tăng theo căn cứ.

- 2026-12-15: ghi tuần 10 (13/12) vào phiếu theo dõi đang mở trong WPS (`C:\Users\betub\Downloads\NguyenVanDat_2280600626_DACN.doc`, dòng tuần 10, 6 ý theo nhật ký 15/12: cửa hàng, số lượng + vứt đồ, nhân vật 70% + chữ, bảng tràn màn, đường quanh cầu, kiểm thử), chưa lưu file. Không đụng code.

- 2026-12-15 (mảng 7, Cửa hàng: bán đồ, hàng theo ngày, giảm giá): theo lựa chọn của chủ dự án: ngày theo lịch máy; bán mọi món có giá trừ đồ nhiệm vụ, 50% giá gốc; mỗi ngày 6 món từ `SHOP_POOL`, 1–2 món giảm 10–40%. `SHOP_PRICES` giờ là giá gốc cho mọi vật phẩm (3 món cũ giữ giá); `get_shop_day/get_shop_stock/get_shop_buy_price/get_shop_sell_price/sell_shop_item` trong `base_manager.gd`; hàng gieo ngẫu nhiên theo ngày nên không đổi save. Bảng có nút Mua/Bán, nhãn "-x%", ô bán hiện số lượng, lưới tự thêm hàng khi nhiều món. F3 thêm nút "Cửa hàng sang ngày mới" (không lưu). `test_shop` viết lại, 36/36; toàn bộ 36 file PASS (lần này `test_week8_world` cũng qua mục đo tốc độ). Ảnh `cua_hang_bang.png`, `cua_hang_ban.png`. Chưa thử tay. Commit theo yêu cầu chủ dự án, chung với phần sửa đường quanh cầu.

- 2026-12-15 (mảng 11, rà đường quanh cầu): dò toàn bản đồ tìm ô đường hở và đầu cụt gần cầu, thấy 4 cầu lỗi. Sửa trong `_fix_bridge_branches_2026_12_15` (`tools/gen_world_art.gd`, bảng `BRIDGE_BRANCH_FIXES`), đã chạy `-- paint`: cầu (79..81, 12..14) bỏ nhánh cụt (75..77, 16..18) vì đường cột 74 đã nối bãi; 3 cầu (50..52, 60..62), (60..62, −19..−16), (−4..−2, 0..3) cho nhánh rẽ nối thẳng vào bãi, bỏ khúc vòng chữ U. Dò lại: không còn ô hở. So với bản trước: Blend 38 ô, Ground 1, Decoration 3, Canopy 3 ô cạnh chỗ sửa, thêm 1 cây `Tree_-5_10` (ô cỏ mới trống), Obstacles/Locked không đổi. Toàn bộ 37 file: 36 PASS, `test_week8_world` trượt mục đo tốc độ như trước. Ảnh `duong_cau_*.png`. 11 đầu đường cụt xa cầu chưa xem. Chưa thử tay.

- 2026-12-15: commit cửa hàng (lưới ô), số lượng, vứt đồ, nhân vật 70%, chữ thế giới cỡ 7, sửa bảng tràn màn, thông báo dưới bảng, đường mòn bờ đông cầu (theo yêu cầu chủ dự án; chưa thử tay phần này, chưa push).

- 2026-12-15 (sửa gộp 4 mục, mảng 6 + 7 + 11): (1) **Đường mòn dọc bờ đông cầu (80..82, 37..39)** đi thẳng cột 84 từ hàng 40 tới 51, bỏ khúc cũ ở cột 83 (`_straighten_trail_2026_12_15` trong `tools/gen_world_art.gd`), đã chạy `-- paint`; so với bản trước chỉ khác ô trong khung (82..85, 39..51), cây/đồ nhặt không đổi (chỉ `unique_id`). Nguyên nhân hở 1 ô: bước lát bãi đầu cầu xóa đường ở hàng sát bãi. (2) **Chữ trong thế giới cỡ 7**: nhãn đồ rơi, chữ trên điểm tài nguyên, bàn chế tạo, điểm khám phá, tên boss thử, chữ nhắc công trình, cổng vùng (trước 8–9); nền nhãn đồ rơi lề 3 → 2. (3) **Nhãn đồ rơi không đè nhân vật**: vùng chừa lấy theo khung hình nhân vật đang vẽ (+4 px) thay cho khung cố định cỡ cũ; `test_pickup_all` thêm mục, 14/14 (chưa thử xem mục này có trượt với code cũ không). (4) **Cửa hàng dạng lưới ô**: tab theo loại (Nguyên liệu, Tiêu hao), lưới 5×3 ô icon + giá (giá đỏ khi thiếu vàng), bấm ô hiện chi tiết, số lượng, tổng giá, nút Mua (`shop_panel.gd` viết lại); `test_shop` viết lại phần giao diện, 27/27. Toàn bộ 37 file: 36 PASS, `test_week8_world` trượt mục đo tốc độ lưới đường (127,6 ms) như trước. Ảnh `cua_hang_bang.png`, `nhan_do_roi_co7.png`. Chưa thử tay, chưa commit.

- 2026-12-15: chủ dự án thử tay phần đang dở, ổn; commit `eae04ab` lên `main`, đã push lên GitHub. Việc tiếp theo: cửa hàng (mảng 7) → nâng cấp công trình (mảng 8).
- 2026-12-15 (sửa gộp 5 mục chủ dự án báo, mảng 11 + 7 + 9): (1) **Bảng F3 phình to**: 5 nút thêm bằng code thiếu cỡ chữ (lấy mặc định to gấp đôi) → đặt cỡ 9; dòng kẻ địch chỉ liệt kê 4 con đầu + "(+n)". (2) **Bảng Tạm dừng tràn màn**: rộng 220 → 300, khoảng cách 8 → 5, nút cao 22; hướng dẫn phím viết lại đúng hiện tại (Space nhảy, chuột phải giữ chạy/nhấn lướt, 1/2/3, C/P/H/M). Chụp soát mọi bảng (Tạm dừng, F3, B, J, H, P, C, M, G, Cửa hàng) ở 640×360: đều vừa màn. (3) **Nhập số lượng**: Kho chứa có ô "Số lượng" (mặc định 1, tối đa bằng ô đang chọn) + nút "Hết"; Cửa hàng có ô số lượng 1–99, giá trên nút nhân theo số lượng (`buy_shop_item(id, quantity)`). (4) **Vứt đồ** ở Túi đồ (B): hàng ô số lượng + "Hết" + "Vứt ra" dưới chi tiết món đang chọn, đồ rơi thành đống dưới chân (lưu như đồ rơi khác), nhặt lại bằng F; đồ nhiệm vụ không vứt được (chủ dự án chọn rơi xuống đất thay vì xóa). (5) **Nhân vật thu nhỏ còn 70%**: tỉ lệ sprite 0,135 → 0,0945 trong `player.tscn` (mọi khung hình) và `player_anim_controller.gd`, tâm hình −6 → −2,5 để chân giữ chỗ cũ; khung va chạm, tầm đánh giữ nguyên; thợ trong Trại vẽ bằng code nên không đổi. Test: mới `test_drop_and_quantity.gd` 15/15, `test_shop.gd` thêm mục số lượng 24/24; toàn bộ 37 file: 36 PASS, `test_week8_world` trượt mục đo tốc độ lưới đường (123,4 ms) như trước. Ảnh `cua_hang_trai.png` (nhân vật cỡ mới cạnh nhà), `cua_hang_bang.png`, `tui_vut_do.png`. Sau đó sửa **thông báo đè lên bảng**: lớp thông báo 120 → 85 (dưới mọi bảng ≥90, trên HUD/bản đồ nhỏ/màn đêm đầu); khi đang xây (bảng Xây dựng góc trên trái) thông báo "Đã xây" bị bảng che, công trình hiện trên bản đồ là đủ. Chạy toàn bộ test lần nữa: 37/37 file không có mục FAIL. Chụp lại `tui_vut_do.png`. Chưa thử tay, chưa commit.
- 2026-12-15 (mảng 7): **Cửa hàng** theo `docs/KINH_TE.md` (giá, chi phí xây do Claude chọn trong khoảng 20–40 vàng đã ghi). Bảng Xây dựng xếp 2 cột, chữ giá tự xuống dòng (danh sách đã tràn đáy màn từ trước). Test mới `test_shop.gd` 21/21; toàn bộ 36 file: 35 PASS, `test_week8_world` trượt mục đo tốc độ lưới đường (140,8 ms) như trước; sau khi đổi bảng 2 cột chạy lại `test_shop`, `test_camp`, `test_staffing`, `test_step20_*`, `test_step21_*` PASS. Ảnh `docs/screenshots/xay_cua_hang.png`, `cua_hang_trai.png`, `cua_hang_bang.png`. Thêm nút F3 "+200 Vàng (Cửa hàng)" để thử tay (`test_view`, `test_week6_gacha` PASS). Chưa thử tay, chưa commit. Còn lại: nâng cấp công trình (mảng 8).

- 2026-12-12: chuyển phiếu theo dõi sang mẫu Đồ án chuyên ngành (`C:\Users\betub\OneDrive\Desktop\NguyenVanDat_2280600626_DACN.doc`, tuần 1–8 chép từ phiếu cơ sở Tuần 8), ghi thêm tuần 9 (6/12) theo nhật ký 05–08/12, đã lưu file. Không đụng code.

- 2026-12-08 (cuối cùng, mảng 11 + 7): **thể lực riêng từng người**: `party_manager.gd` lưu `stamina` trong trạng thái mỗi thành viên (tối đa 100), người không ra sân hồi 18/giây, đổi người hoặc người ra sân gục thì nạp thể lực của người vào sân (`_apply_stamina_to_player`); lưu game thêm khóa `stamina` (save cũ thiếu khóa thì đầy). Thẻ tổ đội: ba thanh máu/thể lực/năng lượng dài bằng nhau, cả ba có số "hiện/tối đa", mọi thành viên đều có thanh thể lực. Thêm 3 kiểm tra vào `test_week7_party` (71/71 PASS). Ô ảnh đại diện hạ xuống ngang hàng 3 thanh (dưới dòng tên). Thẻ thu nhỏ (chủ dự án thấy to): rộng 150 → 122, ảnh 30 → 24, hàng số chồng 3 điểm, lề khung và khoảng giữa thẻ hẹp lại; ô kỹ năng giữ 26. Ảnh `hud_the_to_doi.png` chụp lại. Chưa thử tay, chưa commit.
- 2026-12-08 (cuối, mảng 11): theo yêu cầu chủ dự án: **gộp trạng thái vào thẻ tổ đội** góc dưới trái, bỏ cụm ảnh + thanh góc dưới phải: mỗi thẻ có ô ảnh khung gỗ, tên, cấp, thanh máu có số, thanh thể lực (chỉ người ra sân, thể lực dùng chung), thanh năng lượng, bên phải 2 ô kỹ năng tròn E/R của chính người đó với hồi chiêu (số giây) và phủ tối khi thiếu năng lượng. `party_manager.gd` `get_member_status` trả thêm `energy`, `e_cd`, `r_cd` (người ra sân đọc từ SkillComponent). `hud.gd` viết lại gọn (bỏ phần khung/ô kỹ năng). **Các bảng mở bằng phím đổi sang tông gỗ nâu**: bảng màu chung `UI_*` trong `fantasy_frame.gd` thay hằng màu xanh ở `system_menu.gd`, `party_ui.gd`, `character_ui.gd`, `staff_panel.gd`; khung ngoài gacha, nhân sự, xây dựng/kho (`base_manager.gd`), túi đồ, chế tạo, nhiệm vụ, tạm dừng (sửa `.tscn`: khung ngoài là ảnh gỗ, nền/viền xanh thành nâu, bỏ bo góc; nút xanh lá/đỏ giữ). Nút dài góc vuông. Cột thông báo ở y=40. Test: toàn bộ 35 file PASS. Ảnh `docs/screenshots/hud_the_to_doi.png`, `bang_go_*.png` (8 bảng; bảng Xây dựng chưa chụp vì Trại khóa). Chưa thử tay, chưa commit.

- 2026-12-08 (sau nữa, mảng 11): **HUD làm lại theo ảnh kiểu chủ dự án gửi** (khung gỗ nâu pixel, ảnh + thanh so le), vẽ lại bằng tool chứ không chép ảnh mẫu, màu theo tông đất bản đồ. Bỏ khung trạng thái trên trái; góc dưới phải: ô ảnh người ra sân (dùng `party_ui.gd` `set_head`, đổi tên từ `_set_head`) + thanh máu/thể lực/năng lượng chỉ ghi số "100/100". Ô kỹ năng thành 2 ô tròn 26×26 có icon (12 icon pixel 16×16 theo "fx": lưỡi gió, cầu nước, mũi tên, mưa tên, lửa, sóng lửa, suối dược, lốc, nứt đất, búa, khiên, tường đá), phím E/R ở góc, hồi chiêu phủ tối + số giây; vẫn ở góc dưới phải, ngay trên cụm trạng thái. Khung bỏ vát sáng/tối và đinh tán (chủ dự án thấy "AI 3D"). Cột thông báo lên sát mép trên. Tool mới `tools/make_skill_icons.gd`; `tools/make_ui_frames.gd` vẽ thêm `frame_bar.png`, `skill_slot.png`, `skill_shade.png`. Node `SkillContainer` cũ trong `main.tscn` bị xóa lúc chạy (chưa xóa khỏi scene). Test: toàn bộ 35 file PASS (lần này cả `test_week8_world` 62/62). Ảnh đã thay bằng `hud_the_to_doi.png`. Chưa dùng font pixel (chủ dự án dừng việc chọn font), chưa thử tay, chưa commit. Còn lại: các bảng mở bằng phím chưa đổi khung; ảnh chụp chỗ cầu.

- 2026-12-08 (sau, mảng 11 + 6): chủ dự án thấy khung vẽ mượt "đậm chất AI", không hợp game pixel: **đổi sang khung pixel** 9-slice 16×16 vẽ từng điểm ảnh (`tools/make_ui_frames.gd` → `assets/ui/frame_panel.png`, `frame_active.png` viền vàng cho ô đang chọn), lọc nearest; bỏ đá màu, hình thoi, bo góc, nét khử răng cưa; nút Hệ thống dùng khung vuông; vòng bản đồ nhỏ viền tối + đồng không khử răng cưa. Font vẫn là font mặc định Godot (mượt), dự án chưa có font pixel. **Bản đồ** (`tools/gen_world_art.gd`, đã chạy `-- paint`): khôi phục bãi đất 4 ô rộng bằng cầu trước mỗi đầu cầu, đường tới đi vào giữa bãi (`_pave_bridge_pad`, lát sau khi nối đường); đồng hoa 55% → 25% ô có hoa, hoa trên cỏ 3,5% → 1,5% (bớt hoa trắng), hoa trắng trong rừng 3% → 1%. Test: toàn bộ 35 file, 34 PASS, `test_week8_world` trượt mục đo tốc độ lưới đường (353 ms) như trước. Ảnh bản này đã thay bằng `hud_go_nau.png`. **Chưa chụp được chỗ cầu** (script chụp chưa đưa được camera tới cầu), chưa thử tay, chưa commit. Còn lại: các bảng mở bằng phím (Hệ thống, Tổ đội, Túi đồ, Nhiệm vụ, Gacha, Xây dựng, Nhân vật, Tạm dừng) chưa đổi khung; font pixel cần chủ dự án chọn.

- 2026-12-08 (mảng 11 Giao diện): **HUD khung viền fantasy** (đã thay bằng khung pixel ở mục trên) theo yêu cầu chủ dự án. Thêm `scripts/fantasy_frame.gd` (StyleBox vẽ bằng code) và áp cho: khung trạng thái (đá màu nguyên tố), ô kỹ năng E/R (neo góc dưới phải, hết tràn mép), thẻ tổ đội (người ra sân viền vàng + đá nguyên tố, người khác viền đồng; khung ảnh viền mảnh), thông báo chung (đá màu theo loại), bảng thua; nút Hệ thống và vòng bản đồ nhỏ đổi viền xanh ngọc sang đồng vàng. **Giảm lấp lánh trên HUD**: bỏ vệt sáng trên phần đầy của thanh máu/thể lực/năng lượng. Chưa đụng hiệu ứng trong thế giới, đang chờ chủ dự án chọn (đốm hoa "+" trên cỏ, đạn vũ khí nhấp nháy, vòng gồng, cầu hồi máu, khiên, rune điểm khám phá, đồ rơi nhấp nhô). Test: chạy toàn bộ 35 file, 34 PASS; `test_week8_world` 61/62 trượt mục đo tốc độ lưới đường (138–172 ms) như các lần trước, không liên quan HUD. Chưa thử tay, chưa commit.

- 2026-12-08 (mảng Nhân vật, sửa 2 lỗi chờ): **Shiroi đi lên chỉ thấy một chân, đi chéo không rõ hai chân.** Nguyên nhân thật ở hai chỗ: (1) bước xóa bóng gốc trong `tools/make_char_sheets.gd` ăn lan lên tới 24 px trên đế giày, xóa mất phần lớn chân xa (tối ngả lam) ở 4 hàng chéo; nay sát đáy (10 px) mới xóa cả xám ngả lam, cao hơn chỉ xóa xám trung tính. (2) Ảnh gốc hàng lên chỉ vẽ một ống chân: tool thêm `split_legs` tách thành hai chân ép hẹp, khung 1 nhấc chân trái, khung 3 nhấc chân phải 4 px, tóc vẽ đè che phần nhấc. Chạy lại tool + `--import`; sheet Tiểu Mộng không đổi (so byte). Soi ảnh phóng to: hàng chéo thấy rõ hai chân, hàng lên thấy hai chân bước so le (hơi thô, giữa hai chân có nền tối). Sửa `test_pickup_all.gd` chờ 0,8 giây thay vì 60 khung. Test PASS: `test_pickup_all` 13/13, `test_anim_8dir` 7/7, `test_step16` 8/8, `test_week7_party` 68/68, `test_character_ui` 22/22. Chưa thử tay, chưa commit.

- 2026-12-08 (mảng Căn cứ): **nâng trần vòng Trại** 320 → 352 px (22 ô), mỗi cấp Nhà ở vẫn +32; khung đi lại dân làng 640 → 704 (`base_plot.gd`, vị trí node trong `main.tscn` lùi 32 để tâm giữ ở đống lửa). Test PASS: `test_camp` 37/37, `test_staffing` 18/18, `test_step21_3` 27/27, `test_week8_world` 62/62, `test_first_night` 51/51. Chưa thử tay, chưa commit.

- 2026-12-08 (mảng Bản đồ): **bỏ dải hoa ven đường Trại lên, cánh đồng hoa lan đông 7 ô** (qua đường mòn), trong cánh đồng chỉ còn bụi Mật hoa (7, trước 4), bỏ điểm thu thập khác. Cây giữ nguyên ngoài cánh đồng (xáo trên tập ô cũ, xem `docs/BAN_DO.md`). Chạy `-- paint`, chụp `docs/screenshots/dong_hoa_lan_dong.png`. Test PASS: `test_map_terrain` 76/76, `test_first_night` 51/51, `test_camp` 37/37, `test_week8_world` 62/62, `test_week10_flow` 24/24. Chưa thử tay, chưa commit.

- 2026-12-08 (mảng Nhân vật): **Shiroi hụt bước khi đi sang trái**: ảnh gốc hàng hướng trái có bàn chân gần người xem đứng yên cả 4 khung. `tools/make_char_sheets.gd` thêm `"mirror": {2: 3}` (hàng trái = hàng phải lật ngang), chạy lại tool tạo `shiroi_walk_sheet_8dir.png` (sheet Tiểu Mộng không đổi). Test PASS: `test_anim_8dir` 7/7, `test_step16` 8/8, `test_week7_party` 68/68, `test_character_ui` 22/22. Chưa thử tay, chưa commit.

- 2026-12-08 (mảng Bản đồ, yêu cầu chuyển từ phiên khác): **mở rộng đồng hoa**: cánh đồng hoa 17x13 lan sát đường mòn, dải đồng hoa hai bên đường từ Trại lên, mảng đồng hoa ngẫu nhiên to hơn; đường tới cầu đi vòng, không cắt cánh đồng. Đồng hoa có chủ đích 286 ô (trước 60). Chạy `-- paint`, chụp `docs/screenshots/dong_hoa_mo_rong.png`; toàn bộ test như lần trước (35/36 file, chỉ `test_pickup_all` 12/13 do canh thời gian). Chưa thử tay, chưa commit.
- 2026-12-08 (mảng Bản đồ): **vách tầng kiểu vách đất** (viền cỏ/đá vụn/tuyết chồm xuống, mặt nâu đất hoặc xám nâu chia vỉa ngang, bóng chân đậm; đồi gờ 1 ô, đá/tuyết ~2 ô) và **đường mòn tới mọi cầu** (`_trail_to_bridges`, 6 cầu, thêm 297 ô, được vào vùng chưa mở). Không làm nền tầng cao sáng hơn. Đã chạy lại `-- images`, `--import`, `-- expand`, `-- paint`; chụp trong game (bật mở thế giới) ở `docs/screenshots/vach_dat_*.png`, `duong_cau_bac.png`. Chạy toàn bộ test: 35/36 file PASS (`test_map_terrain` 76/76); hỏng `test_pickup_all` 12/13 do canh thời gian, không liên quan bản đồ. Bản đồ M/minimap vẫn không vẽ đường mòn. Chưa thử tay, chưa commit. Chi tiết `docs/BAN_DO.md`.
- 2026-12-08 (sau thử tay, mảng 7): **nhãn đồ rơi cùng loại gộp một nhãn** ghi tổng số lượng (vd. 3 đống Gỗ x2 → "Gỗ x6"), đặt ở món gần người chơi nhất của loại đó. Sửa nhãn "[F] ..." đè nhãn bên cạnh: đo chữ bằng font thay vì kích thước tối thiểu của Label (chưa cập nhật ngay khung hình đổi chữ). Kiểm thử: `test_pickup_all.gd` thêm mục gộp Gỗ, 13/13. Chụp lại `docs/screenshots/loot_ground.png` (48 món → 16 nhãn). Chưa chạy lại toàn bộ test, chưa thử tay, chưa commit.

- 2026-12-08 (mảng bản đồ): **bỏ sọc cỏ thừa ven đường mòn** theo ảnh chủ dự án gửi: ô đường và ô sát đường lấy chung nền cỏ/rừng theo đa số (`_settle_trail_ground`), gộp lại mảng lẻ nhỏ; ranh cỏ–rừng cách đường ít nhất một ô. Đường mòn giữ nguyên 290 ô; cây 497, cây chặt được 89, tảng đá 30. Chạy lại `-- paint`. Kiểm thử: chạy toàn bộ test, chỉ `test_week8_world.gd` trượt mục đo tốc độ lưới đường (114–133 ms) như trước. Chụp `docs/screenshots/duong_mon_gon.png`. Chưa thử tay, chưa commit.

- 2026-12-08 (nhánh `main`, mảng 7 + giao diện): sửa 2 lỗi chủ dự án báo. **Nhãn đồ rơi kiểu Diablo**: mọi món trong vùng nhặt F (bán kính 96) hiện tên + số lượng, chữ và viền tô **màu theo loại** (`ItemDefinition.get_type_color()`: thô trắng, thảo dược lục, khoáng nâu vàng, tinh thể lam, đồ quái đỏ, đã chế tím, bình thuốc hồng, vũ khí cam), tự xếp tỏa trên/dưới/hai bên không đè nhau, chừa thân người chơi; chỉ nhãn gần nhất có "[F]". **Thông báo nhặt**: bỏ gộp một ô (`show_items_pickup` đã xoá); mỗi loại một dòng riêng có biểu tượng, nhảy lần lượt 0,12s/dòng ở cột riêng dưới thông báo chung (tối đa 8 dòng, sống 2,5s), không đẩy thông báo chung. Kiểm thử: `test_pickup_all.gd` viết lại phần cuối, 12/12; `test_step17.gd` PASS; toàn bộ 35 file: 34 PASS, `test_week8_world.gd` trượt mục đo tốc độ lưới đường (160,8 ms, lỗi chập chờn có sẵn; lần chạy này trước khi đổi cách xếp nhãn tỏa, sau đó chạy lại riêng `test_pickup_all` 12/12). Chụp `docs/screenshots/loot_ground.png`, `loot_feed.png` (16 món). Chưa thử tay, chưa commit.

- 2026-12-07 (sau, mảng bản đồ): theo ảnh chủ dự án gửi: **xóa cây tán xám nhỏ** `TREE.MOON`; đường mòn hẹp có lúc bị bỏ rồi **khôi phục như cũ** theo yêu cầu; **bãi cát rộng 2,5–7,5 ô theo nhiễu** nên ranh cát–rừng không còn thẳng; **bỏ vật sát nhau** (cách dưới 3 ô, giữ cây/tài nguyên trước). Cây 481, cây chặt được 68 (trước 80, bãi cát rộng hơn), tảng đá 26. Chi tiết `docs/BAN_DO.md`. Chạy lại `-- paint`. Kiểm thử: toàn bộ 34 file; `test_map_terrain.gd` nới mục cát cách biển 3 → 8 ô rồi chạy lại 76/76; `test_week8_world.gd` vẫn trượt mục đo tốc độ như trước (120 ms). Chụp `docs/screenshots/bo_cat_luon.png`. Chưa thử tay, chưa commit.

- 2026-12-07 (nhánh `main`, mảng bản đồ): **vách tầng rõ bậc** theo ảnh tham khảo chủ dự án gửi, làm cả ba hướng (chi tiết `docs/BAN_DO.md` mục "Vách tầng rõ bậc"): vẽ lại ô vách (mặt nam nâu cao ~2 ô, gờ sáng, chân tối, bóng chân vách hàng 36 ở lớp Decoration); ranh tầng theo khối 4×4 ô nên thẳng, góc vuông; đồi giữ cỏ/rừng, nền bớt hạt nhiễu. Đã chạy lại `-- images`, `-- expand`, `-- paint`. Kiểm thử: toàn bộ 34 file, 33 PASS; `test_week8_world.gd` trượt mục đo tốc độ lưới đường (123–246 ms) như trước đó, map cũ đo cùng lúc cũng 148–166 ms nên không do thay đổi này. Chụp `docs/screenshots/vach_tang_moi.png`, `vach_tang_moi_2.png`. Vách tầng hiện đều nằm trong vùng còn khóa nên chưa thấy trong game khi chưa mở vùng. Chưa thử tay, chưa commit.

- 2026-12-05 (nhánh `main`, mảng căn cứ): sửa **nhà trong Trại cản đường lung tung**: khung va chạm công trình rộng bằng hình (`get_solid_size()`, Nhà ở cấp 1 trước chặn 64 px mà hình 48 px), đổi khi lên cấp; khi xây, hai công trình phải cách ≥1 ô (rào–rào được sát) để không còn khe 8 px. Chi tiết `docs/CAN_CU.md`. Kiểm thử: `test_camp.gd` thêm 5 mục, 37/37; toàn bộ 35 file: 34 PASS, `test_week8_world.gd` trượt mục đo tốc độ lưới đường (124–137 ms), trượt cả khi bỏ thay đổi này nên không do nó. Chưa thử tay, chưa commit.

- 2026-12-05 (nhánh `main`, mảng bản đồ/di chuyển): sửa lỗi **ô ngay phía trên nước/vách đá bị cản**: khung va chạm người chơi 20×24 ở y=+4 thò xuống dưới chân ~11 px; đổi thành 14×8 ở y=+1 (quanh bàn chân) trong `player.tscn`. Kiểm thử: `test_map_terrain`, `test_first_night`, `test_week8_world`, `test_camp`, `test_week10_flow` PASS. Chưa thử tay, chưa commit.

- 2026-12-01: ghi tuần 8 (29/11) vào phiếu theo dõi đồ án đang mở trong WPS (`C:\Users\betub\Downloads\NguyenVanDat_2280600626_Tuan7.doc`, dòng tuần 8), chưa lưu file. Không đụng code.

- 2026-12-01 (nhánh `main`, mảng 2 + 11): **khóa đổi vũ khí và đội hình khi có quái trong bán kính 200** (bảng C và P báo "Đang chiến đấu..."; vẫn đổi người ra sân bằng 1/2/3); **bảng Nhân vật (C) đang mở thì chặn phím mở bảng khác**, chỉ Esc/C đóng. Chi tiết `docs/NHAN_VAT.md`. Kiểm thử: `test_weapon_storage.gd` thêm 10 mục (32/32, gồm phím giả lập B/J/P/H/M/G và đối chứng B mở túi khi bảng đóng); `test_character_ui.gd` đưa quái ra xa trước khi thử nút vũ khí (22/22); toàn bộ 35 file PASS. Chưa thử tay, chưa commit.

- 2026-12-01 (nhánh `main`, mảng 7 + 11): **kho vũ khí** trong bảng Nhân vật (C): bấm Đổi vũ khí mở lưới ô bên phải (cây đang cầm + từng cây đúng loại trong túi), cột trái chi tiết, nút Trang bị / Quay lại; thay danh sách thả xuống cũ ở bảng C (bảng P giữ nguyên). **Thương** (`spear`) cho Lính canh: đâm thẳng dài 56, x1,2, hồi 0,6s, 3 bậc chế ở bàn chế tạo; save cũ Lính canh cầm kiếm thì kiếm về túi. Chi tiết `docs/KINH_TE.md`, `docs/NHAN_VAT.md`. Kiểm thử: test mới `test_weapon_storage.gd` 22/22; `test_weapons.gd` kiểm 5 loại, 37/37; toàn bộ 35 file: 34 PASS, `test_week8_world.gd` trượt mục đo tốc độ lưới đường (103 ms, lúc chạy song song Godot chụp ảnh), chạy riêng PASS 62/62. Chụp `docs/screenshots/kho_vu_khi.png`. Chưa thử tay, chưa commit.

- 2026-12-01 (nhánh `main`, mảng 3, sau thử tay): theo chủ dự án (con số chốt qua câu hỏi): **Suối Dược** hồi ngay 30% máu cả đội, bỏ vùng nước; **cung mệnh 2 Mạch Suối** của Tiểu Mộng: Suối Dược +20 Năng lượng cho cả đội; **Búa Nung** không đẩy lùi, thiêu đốt 6/giây 4s (`burn_effect.gd`); **Lò Rèn Bùng Cháy** thành một đòn sóng lửa bán kính 130, 70 ST; **Lở Đá → Búa Nghiêm Túc**: giữ R gồng tối đa 3s (đi chậm 50%, dải ngắm `charge_aim.gd`), thả ra nện đường thẳng dài 220, 40→120 ST. Chi tiết `docs/KY_NANG.md`. Kiểm thử: `test_skill_kits.gd` 73/73; toàn bộ 34 file: 33 PASS, `test_week7_party.gd` trượt 1 mục còn số sát thương Búa Nung cũ, sửa rồi chạy riêng PASS 68/68. Chụp `docs/screenshots/ky_nang_moi.png`. Gồng bằng phím thật (giữ/thả R) chưa thử tay, test gọi hàm trực tiếp. Chưa commit.

- 2026-12-01 (nhánh `main`, mảng 3, sau thử tay): **hình riêng cho từng kỹ năng** (trước chỉ đổi màu lưỡi gió/lốc xoáy): cầu nước, mũi tên, lò lửa, suối dược, mưa tên, đá rơi, sóng lửa, nứt đất, vòng đá, khiên lục giác; file mới `skill_burst.gd`, `shield_aura.gd`. Chi tiết `docs/KY_NANG.md`. Kiểm thử: `test_skill_kits.gd` 56/56 (thêm mục mỗi kỹ năng sinh đúng kiểu hình, khiên tan khi hết); toàn bộ 34 file PASS. Chụp `docs/screenshots/hinh_ky_nang.png` (bày cùng lúc các hình). Chưa thử tay, chưa commit.

- 2026-12-01 (nhánh `main`, mảng 3, sau thử tay): **bị động Giọt Dược** của Tiểu Mộng (cầu phép đánh tay trượt thì nằm lại 8 giây, tối đa 5, ai ra sân đi qua nhặt hồi 5% máu) và **cung mệnh 1 Dược Linh** (nhặt cầu +5 Năng lượng); tab Kỹ năng hiện bị động, tab Cung mệnh hiện hiệu ứng riêng của nút. Sửa đạn đánh tay đứng mãi ở cuối đường. Chi tiết `docs/KY_NANG.md`. Chủ dự án thử tay thấy kỹ năng cũ: do một phiên khác chạy `git stash` lúc 07:58:36–07:58:48 làm code tạm về bản cũ đúng lúc mở game; code hiện đúng. Kiểm thử: `test_skill_kits.gd` 48/48; toàn bộ 34 file PASS (lần chạy trước trùng lúc stash, `test_step19` trượt 3 mục, chạy lại PASS). Chụp lại `docs/screenshots/ky_nang_tab.png`. Chưa thử tay lại, chưa commit.

- 2026-12-01 (nhánh `main`, mảng 3, lớp 4): **kỹ năng riêng từng nhân vật** theo chốt của chủ dự án (riêng từng người; tab Kỹ năng ở bảng C; cây kỹ năng nhân vật chính để sau; không nâng cấp kỹ năng riêng). Tên, mô tả, con số do Claude đề xuất, xem `docs/KY_NANG.md`. Sửa thêm: `cyclone.gd` có `pull_enabled`, `player.gd` nhân sát thương nhận theo khiên, HUD ô E bỏ "(5s)" cố định, biểu tượng tab `skill`. Kiểm thử: test mới `test_skill_kits.gd` 34/34; sửa `test_week7_party.gd` (tên/sát thương mới), `test_first_night.gd` (nối tín hiệu E theo hàm mới). Toàn bộ 34 file: 33 PASS, `test_first_night.gd` trượt 1 mục do test nối tín hiệu kiểu cũ, sửa rồi chạy riêng PASS 51/51; sau khi rút gọn chữ tab Kỹ năng chạy lại `test_skill_kits`, `test_character_ui` PASS. Chụp `docs/screenshots/ky_nang_tab.png`, `ky_nang_tab_linh_canh.png`. **Chưa thử tay**, chưa cân bằng, chưa commit. Còn lại: cây kỹ năng nhân vật chính; hình hiệu ứng riêng từng kỹ năng (hiện dùng lại lưỡi gió/lốc/vòng sáng đổi màu).

- 2026-12-01: commit `88239ae` trên nhánh `level-system` gồm toàn bộ phần đang dở (8 hướng, Tổ đội, túi đồ, bản đồ), vũ khí, nhặt hết bằng F, bảng Nhân vật. Đã merge vào `main` (merge commit, nội dung giống hệt `level-system`); chưa push.

- 2026-12-01 (nhánh `level-system`, mảng 2 + giao diện): **bảng Nhân vật** (`character_ui.gd`) theo bố cục chủ dự án gửi: phím C / nút "Nhân vật" ở bảng Hệ thống / bấm thẻ ở Tổ đội; 3 tab Nhân vật (chỉ số + Nâng cấp), Vũ khí (đổi/tháo), Cung mệnh (5 nút tròn ảnh đầu, kích hoạt bằng bản trùng, dùng bậc Tinh Hồn có sẵn). **Bình kinh nghiệm** (+50 KN) thưởng ở 10 nhiệm vụ (`rewards.items`). Chi tiết `docs/NHAN_VAT.md`. Test mới `test_character_ui.gd` 22/22; `test_system_menu.gd` thêm ô Nhân vật 32/32. Chạy toàn bộ 32 file: 31 PASS, `test_week8_world.gd` trượt mục đo tốc độ lưới đường (180,9 ms, lúc đó đang chạy song song Godot chụp màn hình); chạy riêng 3 lần: 124,8 ms trượt, 118,1 ms trượt, lần 3 PASS 62/62. Mục này vốn lúc qua lúc không, phần mới không đụng lưới đường. Chụp `docs/screenshots/nhan_vat_chi_so.png`, `nhan_vat_vu_khi.png`, `nhan_vat_cung_menh.png`, `nhan_vat_tieu_mong.png`. Chưa thử tay, chưa commit.

- 2026-12-01 (nhánh `level-system`, mảng 7): theo yêu cầu chủ dự án, nhấn F ở đồ rơi thì nhặt hết đồ rơi trong bán kính 96 quanh người chơi (`pickup_item.gd`, `pickup_all_nearby`); thông báo gộp theo loại, túi đầy thì nhặt phần vừa và báo một lần. Test mới `test_pickup_all.gd` 5/5. Chạy toàn bộ 31 file: tất cả PASS (gồm cả bản sửa `crafting_manager.gd` ở mục vũ khí). Chưa thử tay, chưa commit.
- 2026-12-01 (sửa lỗi chủ dự án báo): nhấn F nhặt đống đồ nhiều loại chỉ hiện 1 thông báo. Nguyên nhân: `notification_manager.gd` đếm cả toast đã `queue_free` nên xoá sạch toast vừa tạo. Sửa: chỉ đếm toast còn sống; nhặt bằng F gộp mọi loại vào một thông báo (`show_items_pickup`), chữ dài tự xuống dòng. `test_pickup_all.gd` 7/7, `test_step17/18` 11/11. `test_step19` chập chờn ở phần lưu/tải (mỗi lần hỏng mục khác, có lần 58/58), không liên quan thông báo. Chưa thử tay, chưa commit.

- 2026-12-01 (nhánh `level-system`, mảng 7 + 3): trước khi làm, chủ dự án báo đã thử tay toàn bộ phần đang dở (8 hướng, Tổ đội, túi đồ, nhảy, bản đồ), ổn; toàn bộ 29 file test PASS. **Vũ khí:** 12 vũ khí (kiếm/búa/cung/gậy phép × Thô/Tốt/Tinh Luyện, +3/+7/+12) và Vàng khối (3 quặng vàng) chế ở bàn chế tạo; mỗi nhân vật một ô vũ khí đúng loại theo nghề, đổi bằng nút trên thẻ ở bảng Tổ đội (P), lưu trong save (`weapons`, save cũ vẫn tải được). Đánh thường theo loại: kiếm như cũ; búa đập vòng tròn ×1,8, đẩy lùi, rung màn hình; cung bắn tên tầm 220 ×0,8; gậy phép bắn cầu chậm nổ vùng bán kính 24. Chi tiết và việc chưa làm ở `docs/KINH_TE.md`. Test mới `test_weapons.gd` 37/37. Chạy toàn bộ 30 file: 29 PASS, `test_step18.gd` lỗi script vì `crafting_manager.gd` gọi hàm tĩnh qua tên autoload đã bị giải phóng; đổi sang `preload` rồi chạy lại riêng `test_step18` 11/11 và `test_weapons` 37/37 PASS. Chụp `docs/screenshots/vu_khi_to_doi.png`, `vu_khi_chon.png`. Chưa thử tay, chưa commit.

- 2026-11-25 (giao diện): ảnh toàn thân Tiểu Mộng giữ lại hoa, ngôi sao trang trí quanh người (`tools/make_char_art.gd` chỉ bỏ mảng rời dưới 60 điểm thay vì chỉ giữ mảng lớn nhất); ảnh ra 783×1062. Chụp lại `docs/screenshots/to_doi_tieu_mong.png`: đủ họa tiết, hoa hai bên sát mép thẻ. Chưa thử tay, chưa commit.

- 2026-11-25 (giao diện): thẻ đội hình bảng Tổ đội: mọi nhân vật có ảnh toàn thân riêng (Shiroi, Tiểu Mộng, sau này người khác có khóa `art`) dùng chung một kiểu phủ kín phần trên thẻ (`party_ui.gd`); nhân vật chưa có ảnh vẫn cắt từ hình đi bộ. `test_week7_party` 68/68; chụp lại `docs/screenshots/to_doi_tieu_mong.png`. Chưa thử tay, chưa commit.

- 2026-11-25 (nhánh `level-system`, mảng 9 + giao diện): ảnh toàn thân mới của Tiểu Mộng (chủ dự án vẽ, gốc `assets/characters/source/tieu_mong_full.webp`). Tool mới `tools/make_char_art.gd`: xóa nền trắng (loang từ mép + vài điểm chỉ tay cho khoảng nền bị viền bao kín), bỏ hoa/ngôi sao trang trí, ra `tieu_mong_character.png` (753×1062) và ảnh đầu `tieu_mong_portrait.png` (128×128). Hồ sơ gacha có thêm khóa `art`, `portrait`; `party_ui.gd` dùng ảnh đầu ở dải tổ đội và ô chọn thành viên, ảnh toàn thân trên thẻ đội hình (nhân vật chưa có thì vẫn cắt từ hình đi bộ). `test_week7_party` 68/68 (thêm mục ảnh), `test_levels` 28/28, `test_system_menu` 29/29, `test_step16` 8/8. Ảnh `docs/screenshots/to_doi_tieu_mong.png`, `to_doi_chon_tieu_mong.png` (cửa sổ thật). Trước đó toàn bộ 29 file PASS sau sửa độ nảy. Chưa thử tay, chưa commit.

- 2026-11-24 (nhánh `level-system`, mảng 9): thay ảnh gốc Tiểu Mộng 8 hướng bằng bản chủ dự án vẽ lại (`assets/characters/source/tieu_mong_8dir.webp`, bản cũ chỉ còn ở scratchpad), bản mới đã xếp hàng chéo đúng thứ tự nên bỏ đảo hàng trong `tools/make_char_sheets.gd`; soi ảnh phóng to thấy 4 hướng chéo đúng. Sửa giật hình khi dừng đi chéo: `player_anim_controller.gd` giữ tư thế chéo trong 120 ms đầu khi chuyển sang đi thẳng (trước đây hiện hướng thẳng vài khung rồi quay lại chéo). `test_anim_8dir.gd` 7/7 (thêm mục không giật hướng). Sửa Tiểu Mộng đi bị nảy: ảnh gốc có đỉnh đầu cố định nhưng điểm thấp nhất (chân, ruy băng) lệch tới 9 px giữa các khung, tool lại canh từng khung theo điểm thấp nhất; nay cả hàng canh chung theo điểm thấp nhất của hàng, giữ độ cao như ảnh gốc (đỉnh đầu trong hàng lệch ≤ 1 px). Bỏ bù lệch ngang 0,54 ở `walk_down`/`run_down` trong `player.tscn` (dành cho sheet 4 hướng cũ, với sheet 8 hướng lại gây lắc). Hàng chéo của Tiểu Mộng vẽ thấp hơn hàng thẳng (~10–15 px) nên đổi hướng vẫn thấy cao thấp khác nhau. Chưa thử tay.

- 2026-11-24: ghi tuần 7 (22/11) vào phiếu theo dõi đồ án đang mở trong WPS (`C:\Users\betub\Downloads\NguyenVanDat_2280600626.doc`), chưa lưu file. Không đụng code.

- 2026-11-24 (nhánh `level-system`, giao diện): bảng Tổ đội (P) làm lại theo tông xanh bảng Hệ thống, 2 trang: **đội hình** 3 thẻ đứng (số ô mờ phía sau, hình nhân vật, huy hiệu nguyên tố, cấp to, tên, thanh KN và máu, "▶ Trên sân"; ô trống có dấu +), nút "Đổi đội hình"; **chọn thành viên** lưới 7 cột (ảnh đầu, nguyên tố, tên, cấp; trong đội có số ô + viền vàng; bấm để thêm/rút; nhân vật chính khóa), nút "Xong", Esc quay về trang đội hình. Dải HUD góc trái dưới giữ nguyên. `test_week7_party` 67/67, `test_levels` 28/28, `test_system_menu` 29/29 PASS; chụp cửa sổ thật `docs/screenshots/to_doi.png`, `to_doi_chon.png`. Chưa chạy toàn bộ test, chưa thử tay, chưa commit.

- 2026-11-24 (nhánh `level-system`, giao diện): phóng to bảng túi đồ (ô 30 → 42 px, khung 390×190 → 524×248 trên màn 640×360, chữ to hơn), giữ nguyên màu nền; tiêu đề bỏ chữ "BALO" thành "TÚI ĐỒ (24 Ô) - [B]", dòng hướng dẫn phím đổi "B: Túi đồ". `test_step17.gd` 11/11 PASS; chụp thử bảng bằng cửa sổ thật, vừa khung. Chưa chạy toàn bộ test, chưa thử tay, chưa commit.

- 2026-11-24 (nhánh `level-system`, mảng 6, sau thử tay của chủ dự án): cầu tự đặt dài tối thiểu 5 ô, sông rộng ra ở chỗ cầu; vách tầng thành sườn đá dày 2 ô (mặt đá khối tảng phía nam, viền đá thưa phía khác, nền tầng trên lộ ra), độ cao làm mượt nên ranh tầng uốn lượn, tầng ghi ở metadata `tiers`; Space nhảy qua được suối hẹp 1 ô (rộng hơn thì không). `test_map_terrain.gd` 76/76 (thêm nhảy qua suối 1 ô / không qua nước 2 ô, tìm vách dày nhiều ô); `test_step20_2.gd` đổi chỗ đứng thử "ngoài tầm Kho chứa" từ (300, 300) (giờ có cây chặt được) sang (944, 760) trong Trại. Toàn bộ 28 file PASS (`test_step20_2.gd` chạy lại riêng sau khi sửa). Ảnh `cau_dai.png`, `vach_suon_da.png`, chụp lại các ảnh bản đồ khác. Chưa thử tay, chưa commit.

- 2026-11-24 (nhánh `level-system`, mảng 6 + điều khiển): sửa gộp 15 lỗi bản đồ theo lựa chọn chủ dự án (chi tiết `docs/BAN_DO.md` mục "Sửa gộp 15 lỗi bản đồ"): gộp mảng nhỏ sau cùng; Tàn Tích nền đá tới tường; bờ đá chỗ núi sát biển; bờ sông theo độ cao; nguồn sông là hồ tuyết tan có kiểm tra; sông (a) xuyên hồ ra vịnh tây, sông đông ra biển; cầu tự đặt định kỳ và bắt buộc; cửa sông tính là biển; tầng đồi/đá/tuyết có vách và đèo; cây ngẫu nhiên, trộn cây nhỏ; đồng hoa + Mật hoa; tài nguyên núi (thông, sắt, vàng, Tinh ngân, Trường sinh thảo); cây dừa. Bỏ sông phía tây cũ (nằm trong biển). Điều khiển: Space nhảy (xuống tầng thấp qua vách), nhấn nhanh chuột phải lướt, giữ chạy. `-- expand`: chỉ còn 2 đảo nhỏ 4 ô không tới được. `test_map_terrain.gd` 74/74 (thêm mục tầng/nhảy, lướt/chạy, vật phẩm mới; tài nguyên núi được nằm sâu trong vùng khóa; dừa được ở trên cát); `test_first_night.gd` sửa chữ hướng dẫn. Toàn bộ 28 file PASS. Ảnh mới trong `docs/screenshots/` (`tan_tich_nen_da`, `bo_da_nui`, `vach_tang_deo`, `nguon_song`, `song_a_qua_ho`, `cau_tu_sinh`, `cua_song`, `dong_hoa`, `song_dong_ra_bien`, `cay_dua`, `tai_nguyen_nui`, `cay_ngau_nhien`, chụp lại `ca_luc_dia*`). Chưa thử tay; chưa commit.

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
