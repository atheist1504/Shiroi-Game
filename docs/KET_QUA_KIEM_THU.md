# Kết quả kiểm thử tự động

Sinh bằng `python tools/make_test_report.py <thư mục log>` từ một lần chạy `tests/run_tests.ps1` (Godot 4.7.2 headless). Không sửa tay; chạy lại công cụ khi có kết quả mới.

- Ngày chạy: 2026-12-26
- Số file test: 116; đạt trọn: 116
- Tổng số mục kiểm: 2671; đạt: 2671; trượt: 0
- Kiểm thử tự động chỉ chứng minh logic theo từng mục; phần chưa thử tay ghi trong `PROJECT_STATUS.md`.

| File | Nội dung (chú thích đầu file) | Mục đạt | Kết quả |
|---|---|---|---|
| `test_achievements.gd` | (2026-12-25) Thành tựu: dữ liệu, đếm việc thật trong game, mốc, thưởng một lần, mục ẩn, save cũ và ô trong bảng J. | 56/56 | Đạt |
| `test_anim_8dir.gd` | Hoạt ảnh 8 hướng: chọn đúng hàng chéo, giữ hướng chéo khi nhả hai phím lệch nhau. | 7/7 | Đạt |
| `test_audio.gd` | Âm thanh (2026-12-20): tiếng tổng hợp bằng code, AudioManager phát theo sự kiện, nhạc nền theo chỗ đứng. | 62/62 | Đạt |
| `test_bond.gd` | (2026-12-20) Độ thân thiết: nhân vật triệu hồi trong đội tích giờ game; mốc 10/30/60/100/150 phút, mỗi cấp +5 Tinh Vẫn; người ngoài đội và nhân vật chính khô... | 13/13 | Đạt |
| `test_boss_bar.gd` | (2026-12-21) Thanh máu boss/tinh anh (scripts/boss_bar.gd): hiện khi giao chiến gần, tên đúng, máu tụt theo, xa/chết thì ẩn. | 11/11 | Đạt |
| `test_brazier_puzzle.gd` | (2026-12-21) Câu đố bếp lửa (scripts/brazier_puzzle.gd). | 12/12 | Đạt |
| `test_build_grid.gd` | (2026-12-25) Lưới ô ở chế độ xây: chỉ hiện khi xây, khớp ô nền công trình đang cầm, báo đúng chỗ đặt được. | 7/7 | Đạt |
| `test_build_rotate_move.gd` | (2026-12-22) Xoay và dời công trình trong chế độ G: R xoay rào/tường/cổng thành dọc (ô nền 1×2), công trình khác lật hình (ô nền giữ); bấm vào công trình đã... | 24/24 | Đạt |
| `test_building_grid.gd` | (2026-12-26) Lưới chung, nền vuông, rào từng ô tự nối và kéo chuột để xây, phá bỏ trả 80% vật liệu, đất quanh công trình, mờ khi che nhân vật, chuyển save cũ. | 26/26 | Đạt |
| `test_building_panel.gd` | (2026-12-22) Bảng công trình (scripts/building_panel.gd): nhấp chuột trái vào công trình thì mở, có quái gần thì không; hiện chỉ số, giá, nút nâng cấp / dùng... | 27/27 | Đạt |
| `test_building_repair.gd` | Sửa công trình bị hỏng bằng nguyên liệu (2026-12-20). | 14/14 | Đạt |
| `test_building_upgrade.gd` | Nâng cấp công trình (docs/CAN_CU.md): Kho chứa, tháp canh, rào, trạm khai thác tối đa cấp 3, trả vàng + nguyên liệu (thiếu thì không trừ gì); mỗi cấp +30% má... | 30/30 | Đạt |
| `test_camp.gd` | Trại: vùng xây là vòng tròn quanh đống lửa, nở rộng theo cấp Nhà ở; tháp canh bắn quái, hàng rào chặn quái. Gọi hàm trực tiếp, không mô phỏng chuột. | 37/37 | Đạt |
| `test_camp_rest.gd` | (2026-12-26) Nghỉ ở đống lửa Trại: nhảy tới tối/sáng, bị đánh thức khi sắp có đợt quái, chặn khi nguy hiểm. | 26/26 | Đạt |
| `test_challenge_tower.gd` | (2026-12-26) Tháp Thử Thách: mở khóa, vào tầng, sao và thưởng, thua / hết giờ / bỏ cuộc, chặn lưu, quái không cho gì. | 24/24 | Đạt |
| `test_character_ui.gd` | (2026-12-01) Bảng Nhân vật: 3 tab, nâng cấp bằng Bình kinh nghiệm, vũ khí, cung mệnh; thưởng nhiệm vụ. | 22/22 | Đạt |
| `test_chest_map_marks.gd` | Rương ẩn trên bản đồ M (2026-12-20): chỉ đánh dấu rương đã thấy, màu theo đã/chưa mở, có dòng đếm. | 8/8 | Đạt |
| `test_daily_chores.gd` | (2026-12-19) Việc vặt hằng ngày: mở khi có Trại, thưởng vàng, nộp đồ bị trừ, làm mới khi sang ngày. | 26/26 | Đạt |
| `test_daily_limits.gd` | (2026-12-26) Giới hạn mỗi ngày chống lạm phát (docs/KINH_TE.md): bán đồ 300 vàng, 3 Bình kinh nghiệm, 3 trận đột kích có Tinh Vẫn; nhiệm vụ phụ không cho Tin... | 14/14 | Đạt |
| `test_damage_numbers.gd` | (2026-12-21) Số sát thương bay lên (scripts/damage_number.gd): quái trúng đòn, người chơi mất máu, hồi máu. | 9/9 | Đạt |
| `test_day_night.gd` | Chu kỳ ngày đêm (2026-12-20). | 19/19 | Đạt |
| `test_debug_hotkey.gd` | (2026-12-25) F3 chỉ mở bảng Debug khi chạy từ Godot, không mở được trong bản phát hành. | 4/4 | Đạt |
| `test_drop_and_quantity.gd` | Vứt đồ từ túi (B) và nhập số lượng khi gửi/lấy ở Kho chứa (docs/KINH_TE.md). | 15/15 | Đạt |
| `test_economy_table.gd` | Bảng cân bằng vàng (2026-12-20): tính lại các con số trong docs/KINH_TE.md mục "Bảng thu nhập vàng và chi phí" từ hằng số trong code, để tài liệu không lệch... | 11/11 | Đạt |
| `test_elite_moves.gd` | (2026-12-21) Đòn thứ hai của hai tinh anh (docs/QUAI_BOSS.md): Slime rêu tinh anh gồng rồi phun vòng 8 bào tử; Slime đá tinh anh dậm xong văng 6 mảnh đá. | 11/11 | Đạt |
| `test_farm.gd` | Ruộng thảo dược (2026-12-20, docs/CAN_CU.md): xây trong Trại; F gieo 1 Thảo dược, sau 180 giây giờ game F thu 4 Thảo dược; cờ farm_planted_at; lưu/tải giữ ti... | 15/15 | Đạt |
| `test_first_night.gd` | Màn đêm đầu: tập phím trên cọc gỗ lúc chạng vạng, Enter vào đêm, bầy sói, nhặt răng nanh, trời sáng. Đòn đánh được gọi theo đúng thứ tự như trong game (take_... | 51/51 | Đạt |
| `test_gacha_target.gd` | (2026-12-19) docs/GACHA.md: nhân vật mục tiêu (50%, trượt thì lần sau chắc chắn), lịch sử 50 lượt, Tinh Hồn dư đổi Tinh Vẫn, đổi vàng lấy Tinh Vẫn có giới hạ... | 23/23 | Đạt |
| `test_gate.gd` | Cổng (2026-12-20, docs/CAN_CU.md): người chơi và dân làng đi qua, quái bị chặn; quái đột kích không nhắm cổng nhưng bị chặn thì phá; nối sát rào/tường; lưới... | 21/21 | Đạt |
| `test_glow_potion.gd` | Bình hồi phục lớn (2026-12-20, docs/KINH_TE.md): công thức ở bàn chế tạo dùng Nấm phát sáng (2 nấm + 2 thảo dược + 1 gel slime), hồi 80 HP; Bình hồi phục nhỏ... | 15/15 | Đạt |
| `test_health_display.gd` | (2026-12-25) Máu hiện tại không được vượt máu tối đa, cả giá trị lẫn chữ trên thẻ nhân vật (trước đây 97,2 máu hiện thành 98/97). | 10/10 | Đạt |
| `test_held_weapon.gd` | (2026-12-21) Hình vũ khí trên tay (scripts/held_weapon.gd): theo vũ khí người ra sân, tay không thì ẩn, đánh thì đổi góc theo hướng đánh, lướt né thì ẩn. | 9/9 | Đạt |
| `test_honey_cake.gd` | Bánh mật hoa (2026-12-20, docs/KINH_TE.md, giả định của Claude): bàn chế tạo 2 Mật hoa + 1 Thảo dược; ăn thì no bụng 300 giây giờ game: người ra sân hồi thể... | 20/20 | Đạt |
| `test_key_rebind.gd` | Đổi phím trong Cài đặt (2026-12-20, docs/GIAO_DIEN.md, giả định của Claude): 8 phím (đi 4 hướng, E, R, B, J); bấm nút rồi nhấn phím mới, Esc hủy; trùng thì đ... | 20/20 | Đạt |
| `test_kitchen.gd` | Bếp (2026-12-20, docs/CAN_CU.md): F nấu bữa (2 Thảo dược + 2 Gỗ); 360 giây giờ game thợ ở trạm khai thác làm nhanh x1,25 (chỉ phần người làm, không phần trạm... | 16/16 | Đạt |
| `test_kuro_night.gd` | (2026-12-21) Đêm Kuro: đêm của mỗi ngày thứ 7 rừng tối hẳn, quầng sáng nhỏ lại, nhãn "Đêm Kuro", bóng người không hiện, người giữ đèn nhắc kiêng vào rừng. | 14/14 | Đạt |
| `test_levels.gd` | Lớp 3: cấp độ nhân vật (docs/KY_NANG.md). | 28/28 | Đạt |
| `test_low_health_warning.gd` | (2026-12-21) Cảnh báo sắp gục (scripts/low_health_warning.gd). | 4/4 | Đạt |
| `test_magic_elements.gd` | (2026-12-19) Cầu phép nổ gây hiệu ứng theo nguyên tố người bắn. | 7/7 | Đạt |
| `test_mana.gd` | (2026-11-19) Hồi Năng lượng mặc định, vỏ sò trên bãi biển, bình mana; bờ biển cát, bờ sông hồ cỏ rậm, cột mốc cuối đường mòn (docs/BAN_DO.md, docs/KINH_TE.md). | 15/15 | Đạt |
| `test_map_terrain.gd` | Bản đồ Rừng Nguyệt Ảnh: nền, sông và cầu, hồ, vòng vách Tàn Tích, cổng khóa theo nhiệm vụ, save/load. | 78/78 | Đạt |
| `test_minimap_fog.gd` | (2026-12-19) Bản đồ nhỏ che chỗ chưa đi, cùng lưới với bản đồ M. | 6/6 | Đạt |
| `test_monster_migration.gd` | (2026-12-26) Chờ theo giây chứ không đếm khung: sự kiện kiểm mỗi 0,5 giây, máy nhanh thì 40 khung chưa tới. Đàn quái di cư (2026-12-20): xảy ra theo ngày, đà... | 14/14 | Đạt |
| `test_moon_forest.gd` | (2026-12-21) Chuỗi Rừng Nguyệt Ảnh (docs/NHIEM_VU.md): bóng người chỉ hiện ban đêm, người giữ đèn, ba cái bóng, quái canh giữ không rời đài đá, nghi thức nhậ... | 47/47 | Đạt |
| `test_more_puzzles.gd` | (2026-12-21) Các câu đố thêm: đẩy đá, trụ đá, phiến đá ở Tàn Tích, bếp lửa trong rừng; rương thưởng ẩn tới khi giải (scripts/puzzle_chest.gd). | 15/15 | Đạt |
| `test_nav_local_refresh.gd` | (2026-12-20) Xây/phá công trình chỉ dò lại lưới đường quanh nó: kết quả phải giống dò cả bản đồ, và nhanh. | 6/6 | Đạt |
| `test_new_monsters.gd` | (2026-12-21) Ba loài quái mới (docs/QUAI_BOSS.md): Nấm phun (giữ khoảng cách, phun bào tử làm chậm), Dơi đêm (chỉ có ban đêm), Nhím đá (gồng có vạch báo, lăn... | 21/21 | Đạt |
| `test_night_mushrooms.gd` | Nấm phát sáng chỉ hiện ban đêm (2026-12-20): hiện/ẩn theo đêm, F hái, mỗi đêm một lần, lưu bằng cờ. | 21/21 | Đạt |
| `test_north.gd` | (2026-12-25) Núi băng phía bắc: mở vùng, rương, sói tuyết, boss; 2 nhiệm vụ mỏ; sói thường ở bản đồ quen. | 50/50 | Đạt |
| `test_panel_layout.gd` | (2026-12-25) Bảng J, B, Chế tạo phủ kín màn; bảng G gọn bên trái đủ 15 dòng; thông báo không bị bảng che. | 14/14 | Đạt |
| `test_panels.gd` | (2026-12-26) Mỗi lúc một bảng, màn Kho kín màn, chọn số lượng, dùng đồ trong Kho. | 39/39 | Đạt |
| `test_pause_settings.gd` | (2026-12-19) Menu Esc làm lại (docs/GIAO_DIEN.md): 5 nút, bảng Cài đặt (toàn màn hình, âm lượng, phím tắt), Esc trong Cài đặt quay về menu, lưu cài đặt ra us... | 13/13 | Đạt |
| `test_pickup_all.gd` | (2026-12-01, sửa 2026-12-08) Nhấn F một lần nhặt hết đồ rơi quanh người chơi. | 14/14 | Đạt |
| `test_player_name.gd` | Đặt tên nhân vật khi vào game mới: hỏi trước lời mở đầu, lưu theo save. | 18/18 | Đạt |
| `test_puzzle_map_marks.gd` | Câu đố trên bản đồ M (2026-12-20): chỉ đánh dấu câu đố đã thấy (tới gần) hoặc đã giải, màu theo đã/chưa giải; dòng "Câu đố: n/2"; cờ puzzles_seen giữ khi lưu... | 12/12 | Đạt |
| `test_quest_data.gd` | Nhiệm vụ đọc từ data/quests/quests.json (docs/NHIEM_VU.md, mục "Sửa nhiệm vụ"). | 11/11 | Đạt |
| `test_quest_guide.gd` | (2026-12-25) Hướng dẫn nhiệm vụ: Theo dõi (dấu trên bản đồ, dòng nhắc), Gợi ý. | 21/21 | Đạt |
| `test_quest_journal.gd` | Bảng nhiệm vụ chia ba ô: Chính tuyến, Phụ, Vặt. | 17/17 | Đạt |
| `test_raid_pressure.gd` | Đột kích tăng theo quy mô căn cứ (tổng cấp công trình) và báo trước 30 giây. | 20/20 | Đạt |
| `test_rain_sound.gd` | Tiếng mưa (2026-12-20, docs/AM_THANH.md, giả định của Claude): tools/make_sfx.gd sinh rain.wav; AudioManager lặp tiếng mưa khi bão (weather.gd is_storm), mờ... | 10/10 | Đạt |
| `test_regional_enemies.gd` | (2026-12-19) Quái vùng đất mới (tây, đông), bản tinh anh, quái đặt sẵn hồi sinh sau 300 giây. | 25/25 | Đạt |
| `test_resource_strain.gd` | Tài nguyên cạn dần khi khai thác quá mức, tự hồi chậm theo giờ game (2026-12-20). | 13/13 | Đạt |
| `test_rock_puzzle.gd` | Câu đố đẩy đá (2026-12-20, docs/BAN_DO.md): F đẩy tảng đá 1 ô theo hướng người chơi -> đá; không ra khỏi khung, không lên ô vướng; đá lên bàn đạp thì mở rươn... | 27/27 | Đạt |
| `test_save_recovery.gd` | (2026-12-25) Mất điện giữa các bước đổi tên khi lưu: dựng lại đúng trạng thái tệp còn sót rồi kiểm nút Tiếp tục, tải và lưu tiếp. Tệp save thật do tests/run_... | 16/16 | Đạt |
| `test_save_version.gd` | (2026-12-26) Số phiên bản và bảo vệ save: bản cũ không mở, không lưu đè save của bản mới hơn. | 12/12 | Đạt |
| `test_shop.gd` | Cửa hàng (docs/KINH_TE.md): xây trong Trại, F mở bảng; hàng đổi theo ngày, giảm giá ngẫu nhiên; mua bằng vàng (thiếu vàng hoặc túi đầy thì không mua), bán lạ... | 36/36 | Đạt |
| `test_shop_levels.gd` | (2026-12-19) Cửa hàng theo cấp: nâng trong bảng cửa hàng, cấp cao bày thêm món, giảm giá sâu hơn. | 13/13 | Đạt |
| `test_skill_kits.gd` | (2026-12-01) Kỹ năng E/R riêng từng nhân vật (docs/KY_NANG.md mục "Kỹ năng riêng") và tab Kỹ năng ở bảng C. | 74/74 | Đạt |
| `test_skill_tree.gd` | (2026-12-19) Cây kỹ năng nhân vật chính (docs/KY_NANG.md): 3 nhánh × 5 nút, mua bằng Tinh Vẫn, mở theo thứ tự và theo cấp; nút cộng chỉ số và đổi E/R; tẩy đi... | 45/45 | Đạt |
| `test_sleep_beds.gd` | (2026-12-20) Chỗ ngủ: mỗi cấp Nhà ở 2 chỗ; người làm nhiều hơn chỗ ngủ thì phần người làm ở trạm x0,85. | 12/12 | Đạt |
| `test_smith_discount.gd` | (2026-12-19) Thợ rèn đang làm ở căn cứ: vũ khí tốn ít quặng sắt hơn 20% (làm tròn lên). | 9/9 | Đạt |
| `test_special_characters.gd` | (2026-12-26) Phòng ngự và hồi mana riêng, vòng đặc biệt, bộ chiêu Nữ Chiến Binh và Mục Sư, cảnh tung chiêu R. | 42/42 | Đạt |
| `test_staffing.gd` | Giao việc ở tháp canh (docs/CAN_CU.md): F mở bảng, đưa Lính canh vào thì ẩn đi và tháp bắn; rút ra hoặc tháp bị phá thì hiện lại; save giữ việc giao. | 18/18 | Đạt |
| `test_station_porter.gd` | Người chở hàng có thân (2026-12-20): kho trạm đầy thì một người đi bộ thật tới Kho chứa, giao rồi quay về. | 21/21 | Đạt |
| `test_station_schedule.gd` | Lịch trình ngày đêm cho trạm khai thác (2026-12-20): đêm người làm nghỉ, người chở hàng chờ sáng. | 14/14 | Đạt |
| `test_step16.gd` | Kịch bản kiểm thử toàn diện Bước 16: Input Control V2 + Persistent Save & Load System | 8/8 | Đạt |
| `test_step17.gd` | Kịch bản kiểm thử toàn diện Bước 17: Inventory, Resource Gathering, Loot & Notifications | 11/11 | Đạt |
| `test_step18.gd` | Kịch bản kiểm thử toàn diện Bước 18: Crafting, Resource Processing, Consumables & Inventory Tests | 11/11 | Đạt |
| `test_step19.gd` | — | 58/58 | Đạt |
| `test_step20_1.gd` | — | 50/50 | Đạt |
| `test_step20_2.gd` | — | 33/33 | Đạt |
| `test_step20_3.gd` | — | 29/29 | Đạt |
| `test_step20_4_5.gd` | — | 63/63 | Đạt |
| `test_step21_1_2.gd` | — | 30/30 | Đạt |
| `test_step21_3.gd` | Bước 21.3: đồng hồ thế giới, hồi sinh tài nguyên, Save/Load và vòng lặp NPC lặp lại. | 27/27 | Đạt |
| `test_step21_4_5.gd` | — | 9/9 | Đạt |
| `test_stone_wall.gd` | Tường đá (2026-12-20, docs/CAN_CU.md): xây bằng Đá chế biến, 450 máu, chặn đường như hàng rào, quái đột kích không nhắm tới nhưng bị chặn thì phá; nối sát rà... | 13/13 | Đạt |
| `test_storm_damage.gd` | Bão hư hại nhẹ công trình (2026-12-20, docs/CAN_CU.md, giả định của Claude): mỗi 30 giây giờ game của cơn bão mọi công trình đã xây mất 2% máu tối đa, không... | 14/14 | Đạt |
| `test_storm_effects.gd` | Bão ảnh hưởng thế giới (2026-12-20, docs/BAN_DO.md): trong bão người làm ở trạm khai thác trú mưa như ban đêm (trạm chỉ tự sinh theo cấp, kho đầy thì chờ tạn... | 15/15 | Đạt |
| `test_switch_followup.gd` | Đòn nối khi đổi người (2026-12-20, docs/KY_NANG.md, giả định của Claude): người trên sân dùng E/R rồi đổi người trong 2 giây thì người vào sân chém quanh mìn... | 10/10 | Đạt |
| `test_switch_puzzle.gd` | Câu đố trụ đá (2026-12-20, docs/BAN_DO.md): 4 trụ, bấm một trụ thì nó và hai trụ cạnh đổi sáng/tối; thắp sáng cả 4 thì phong ấn mở, thưởng một lần, cờ puzzle... | 22/22 | Đạt |
| `test_system_menu.gd` | Nút Hệ thống cạnh bản đồ nhỏ và bảng Hệ thống (docs/GIAO_DIEN.md): mỗi chức năng trong bảng mở đúng bảng như phím tắt. | 46/46 | Đạt |
| `test_tactics_library.gd` | (2026-12-21) Thư viện chiến thuật (scripts/tactics_library.gd): phím H mở, T là Triệu hồi; mục chưa gặp hiện "???", gặp rồi thì ghi vào cờ WorldState và hiện... | 14/14 | Đạt |
| `test_title_menu.gd` | Màn bắt đầu: Chơi mới / Tiếp tục. Dùng slot mặc định (run_tests.ps1 sao lưu và trả lại save thật). Nút được gọi qua hàm, không mô phỏng chuột. | 14/14 | Đạt |
| `test_treasure_chests.gd` | Rương ẩn (2026-12-20): hiện khi tới gần, F mở, thưởng, lưu bằng cờ WorldState. | 14/14 | Đạt |
| `test_tree_chop.gd` | (2026-12-25) Cây trang trí: đòn cận chiến 3 nhát mới đổ, 2 cây được 1 gỗ; cây có [F] không đổi. | 10/10 | Đạt |
| `test_truth_book.gd` | (2026-12-21) Sổ Sự Thật trong bảng nhiệm vụ (J): mục mở khi xong nhiệm vụ đi kèm, cột phải là bảng manh mối xếp theo bí ẩn, bấm ô thì đọc; có thông báo khi t... | 26/26 | Đạt |
| `test_tutorial_tips.gd` | Gợi ý hướng dẫn lần đầu (2026-12-20). | 12/12 | Đạt |
| `test_view.gd` | Ctrl + lăn chuột phóng to thu nhỏ trong giới hạn; bản đồ nhỏ. | 41/41 | Đạt |
| `test_wandering_merchant.gd` | Thương nhân lang thang (2026-12-20). | 17/17 | Đạt |
| `test_waypoints.gd` | (2026-12-19) Điểm dịch chuyển nhanh: đi tới gần thì mở, hiện ◆ trên bản đồ M, bấm để tới. | 16/16 | Đạt |
| `test_weapon_refine.gd` | (2026-12-19) Rèn vũ khí: mức rèn theo ô vũ khí, giới hạn theo cấp, tốn vàng + quặng, lưu/tải. | 24/24 | Đạt |
| `test_weapon_storage.gd` | (2026-12-01) Kho vũ khí trong bảng Nhân vật (C) và thương của Lính canh. | 33/33 | Đạt |
| `test_weapon_unlock.gd` | (2026-12-21) Nhiệm vụ mở khóa vũ khí: rèn bậc 3 (Tinh Luyện) cần xong "Lửa Rèn Tinh Luyện" (hạ Slime Rêu Tinh Anh và Slime Đá Tinh Anh). Bậc 1, 2 không khóa;... | 12/12 | Đạt |
| `test_weapons.gd` | (2026-12-01) Vũ khí: vật phẩm, công thức, trang bị theo loại, kiểu đánh 4 loại, save/load, nút ở bảng Tổ đội. | 37/37 | Đạt |
| `test_weather.gd` | Bão (2026-12-20): ngày có bão quay theo số ngày, bão từ 30% ngày kéo dài 150 giây giờ game, mưa + mép tối, người chơi chậm x0,85; tính từ giờ game nên tải sa... | 13/13 | Đạt |
| `test_week10_flow.gd` | Tuần 10: chết rồi chơi lại không mất căn cứ, F9 sau khi chết, đợt quái thật mở cổng Tàn Tích. | 24/24 | Đạt |
| `test_week6_gacha.gd` | Tuần 6: ví, gacha 5 sao, bảo hiểm, chặn F5/F9, thưởng quest, save/load và UI. | 51/51 | Đạt |
| `test_week7_party.gd` | Tuần 7: đội hình, đổi người, chỉ số riêng, phối hợp nguyên tố, gục, save/load và UI. | 71/71 | Đạt |
| `test_week8_world.gd` | Tuần 8: bản đồ mở rộng, thợ theo nghề, giao hàng, lính canh, đợt quái, save/load. | 63/63 | Đạt |
| `test_week9_story.gd` | Tuần 9: màn mở đầu, chuỗi nhiệm vụ Hệ thống, khám phá vùng, save/load, lời kết demo. | 54/54 | Đạt |
| `test_well.gd` | Giếng nước (2026-12-20, docs/CAN_CU.md): xây trong Trại, F uống nước hồi 30% máu cả đội, mỗi giếng chờ 120 giây giờ game; lần uống lưu bằng cờ WorldState. | 14/14 | Đạt |
| `test_worker_hunger.gd` | Thợ đói (2026-12-20, docs/CAN_CU.md): chưa có Bếp thì không đói; có Bếp mà hết no quá 360 giây giờ game thì phần người làm ở trạm khai thác x0,75, trạm báo "... | 18/18 | Đạt |
| `test_worker_orders.gd` | (2026-12-20) Đơn đặt thợ: Thợ rèn/Dược sư nhận đơn, lấy nguyên liệu Kho chứa trước rồi túi, làm 60 giây mỗi món khi đang được giao việc, xong gửi vào Kho chứ... | 18/18 | Đạt |
| `test_worker_sleep_home.gd` | (2026-12-20) Lịch trình thợ: ban đêm người làm ở trạm khai thác đi bộ về Nhà ở gần nhất ngủ (ẩn trong nhà), sáng ra đi làm lại; Lính canh không về; chưa có N... | 11/11 | Đạt |
| `test_world_far.gd` | (2026-12-20) Thế giới tiếp tục chạy khi người chơi đi xa: đứng ở cột đá phía đông (cách Trại ~1800 px), trạm khai thác vẫn sinh hàng, đồng hồ vẫn chạy, đột k... | 8/8 | Đạt |
