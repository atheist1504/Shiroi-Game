# Kỹ năng, chiến đấu (mảng 3)

Trạng thái thực tế xem `PROJECT_STATUS.md`. Mục nào chưa ghi "đã làm" là dự kiến.

## Cấp độ (lớp 3, đã làm 2026-11-17)

Chủ dự án chốt: mỗi người cấp riêng, tối đa cấp 20, lên cấp tăng máu và sát thương, kinh nghiệm lấy từ hạ quái/boss, hoàn thành nhiệm vụ, khai thác và xây dựng. Các con số dưới đây Claude đặt, chỉnh được trong `scripts/party_manager.gd`.

- **Ai lên cấp:** nhân vật chính và từng nhân vật gacha có cấp, kinh nghiệm (KN) riêng. Chỉ người trong tổ đội nhận KN: người đang ra sân nhận đủ, người còn lại nhận một nửa (làm tròn xuống), kể cả người đang gục.
- **Cấp:** bắt đầu cấp 1, tối đa 20. Từ cấp L lên L+1 cần `30 × L` KN (cấp 1→2 cần 30, tổng tới cấp 20 là 5.700). Đủ cấp 20 thì KN không cộng nữa.
- **Chỉ số:** mỗi cấp trên 1 cộng 8% máu tối đa và sát thương (cấp 20 = ×2,52). Nhân với hệ số bậc Tinh Hồn của nhân vật gacha. Sát thương kỹ năng E/R theo sát thương đánh thường nên cũng tăng.
- **Lên cấp:** hồi đầy máu người đó (trừ khi đang gục), hiện thông báo "<tên> lên cấp N!".
- **Nguồn KN:**

| Nguồn | KN |
|---|---|
| Slime (`slime`), quái không có trong bảng | 10 |
| Sói (`wolf`) | 15 |
| Sói Đầu Đàn (`wolf_alpha`) | 60 |
| Thủ Lĩnh Slime (`slime_boss`) | 100 |
| Người chơi tự khai thác một điểm tài nguyên (cây, đá, quặng, thảo dược, hòn đá, gốc cây) | 2 |
| Xây một công trình | 15 |
| Nhiệm vụ: `rewards.xp` trong `quest_manager.gd` | Thanh Trừng Slime 50, mỗi nhiệm vụ Hệ thống 20 |

  Thợ, NPC khai thác và tháp canh hạ quái đều không tính riêng; quái chết do tháp canh vẫn tính cho đội vì dùng chung sự kiện `enemy_defeated`.
- **Lưu:** trong mục `party` của save (`levels`). Save cũ không có mục này thì mọi người cấp 1.
- **Giao diện:** dòng tổ đội góc dưới trái ghi "Cấp N"; bảng tổ đội (P) ghi thêm KN hiện có / KN cần.

## Kỹ năng riêng (lớp 4, đã làm 2026-12-01)

Chủ dự án chốt: mỗi nhân vật một bộ E/R riêng; thêm tab Kỹ năng ở bảng Nhân vật (C); chưa làm cây kỹ năng nhân vật chính; không nâng cấp kỹ năng riêng, sát thương vẫn tăng theo cấp, cung mệnh, vũ khí. Tên, mô tả, con số Claude đề xuất, chủ dự án duyệt phạm vi; chỉnh trong `PartyManager.SKILL_KITS` (`scripts/party_manager.gd`).

- Sát thương ghi theo 20 tấn công, nhân với `tấn công thật / 20`. R tốn 100 Năng lượng. E trúng mỗi quái +10 Năng lượng. Màu hiệu ứng theo nguyên tố.

| Nhân vật | E | R |
|---|---|---|
| Nhân vật chính (gió, kiếm) | **Phong Nhận**: lưỡi gió bay theo chuột, xuyên quái, 30 ST, hồi 5s | **Bão Phong**: lốc hút quái thường, 15 × 4 đợt, hồi 15s |
| Nhân vật 01 Thợ rèn (lửa, búa) | **Búa Nung**: vung búa quanh mình bán kính 72, 24 ST, không đẩy lùi, thiêu đốt 6 ST/giây trong 4s (mỗi 0,5s một lần; trúng lại thì làm mới), hồi 6s | **Lò Rèn Bùng Cháy**: nện búa, sóng lửa quanh mình bán kính 130, một đòn 70 ST, hồi 15s |
| Tiểu Mộng Dược sư (nước, gậy phép) | **Thủy Cầu**: cầu nước bay, 26 ST, làm chậm 40% trong 2s, hồi 5s | **Suối Dược**: hồi ngay 30% máu tối đa cho mọi đồng đội chưa gục (cả người không ra sân), không còn vùng nước, hồi 18s |
| Nhân vật 03 Tiều phu (gió, cung) | **Tên Gió Tỏa**: 3 mũi tỏa quạt, 20 ST mỗi mũi, tầm 260, hồi 5s | **Mưa Tên**: vùng 9 × 8 đợt, hồi 15s |
| Nhân vật 04 Thợ mỏ (đất, búa) | **Địa Chấn**: đập quanh mình bán kính 64, 24 ST, choáng 1s, hồi 7s | **Búa Nghiêm Túc** (thay Lở Đá): giữ R để gồng, đi chậm 50%, hiện dải ngắm về phía chuột; thả R nện theo đường thẳng dài 220 rộng 40, dừng ở tường, trúng mọi quái trên đường. Sát thương 40 (thả ngay) tăng đều tới 120 (gồng đủ 3s). Năng lượng chỉ trừ khi thả; đổi người, gục hoặc thả lúc đang mở bảng thì hủy gồng. Hồi 16s |
| Nhân vật 05 Lính canh (đất, kiếm) | **Khiên Đá**: giảm 50% sát thương nhận trong 4s, +10 Năng lượng, hồi 10s | **Thành Trì**: sóng đá quanh mình bán kính 96, 40 ST, đẩy lùi, choáng 1,5s, hồi 15s |

- **Bị động Tiểu Mộng – Giọt Dược** (chủ dự án yêu cầu, chốt con số 2026-12-01): cầu phép đánh tay không trúng quái thì nằm lại cuối đường (hoặc chỗ chạm tường) 8 giây, tối đa 5 cầu (cầu cũ nhất tan trước), sắp tan thì nhấp nháy. Ai đang ra sân đi qua (bán kính 16) cũng nhặt được, hồi 5% máu tối đa của người nhặt; đầy máu mà cầu không có Năng lượng thì cầu nằm yên. Không vào save. Code `heal_orb.gd`, `weapon_projectile.gd` (`rest_orb`), `PartyManager.get_orb_drop()`.
- **Cung mệnh 1 của Tiểu Mộng – Dược Linh:** nhặt cầu hồi thêm 5 Năng lượng (cộng thêm vào +10% chỉ số sẵn có của nút). Hiệu ứng riêng của nút cung mệnh ghi ở khóa `constellations` trong `SKILL_KITS`, tab Cung mệnh hiện thêm một dòng.
- **Cung mệnh 2 của Tiểu Mộng – Mạch Suối:** Suối Dược hồi thêm 20 Năng lượng cho mọi đồng đội chưa gục (Tiểu Mộng nhận sau khi đã trừ 100). `PartyManager.constellation_bonus`, `restore_party_energy`.
- Thay đổi 2026-12-01 theo chủ dự án (chốt con số qua câu hỏi): Suối Dược bỏ vùng nước; Búa Nung đổi đẩy lùi thành thiêu đốt (`burn_effect.gd`); Lò Rèn Bùng Cháy thành một đòn sóng lửa rộng; Lở Đá thành Búa Nghiêm Túc (`charge_aim.gd`, `SkillComponent.release_charge`). Hình mới trong `skill_burst.gd`: `firewave`, `water`, `smash`. Ảnh `docs/screenshots/ky_nang_moi.png`.
- Sửa kèm: đạn đánh tay (cung, gậy phép) có lúc đứng mãi ở cuối đường do sai số số thực, nay luôn tan.
- **Hình riêng từng kỹ năng** (2026-12-01, chủ dự án báo thử tay thấy mọi kỹ năng vẫn là lưỡi gió / lốc xoáy đổi màu): khóa `"fx"` trong `SKILL_KITS`, vẽ bằng code. Đạn E (`wind_blade.gd` `style`): lưỡi gió (Phong Nhận), cầu nước có giọt văng (Thủy Cầu), mũi tên có vệt gió (Tên Gió Tỏa). Vùng R (`cyclone.gd` `style`): lốc (Bão Phong), lò lửa bập bùng có tàn lửa (Lò Rèn Bùng Cháy), mặt nước gợn sóng có dấu cộng xanh bay lên (Suối Dược), tên rơi cắm xuống (Mưa Tên), đá rơi có bóng và bụi vỡ (Lở Đá). Đòn quanh mình (`skill_burst.gd`): sóng lửa răng cưa (Búa Nung), nứt đất văng đá (Địa Chấn), vòng đá trồi lên (Thành Trì). Khiên Đá (`shield_aura.gd`): lục giác đá quanh người, sắp hết thì nhấp nháy. Ảnh `docs/screenshots/hinh_ky_nang.png`.
- Boss miễn choáng (sẵn có trong `StatusEffectComponent`), vẫn bị làm chậm. Đòn quanh mình và vùng không xuyên tường.
- Đổi người thì mất khiên đang có. Phối hợp nguyên tố khi đổi người (`COMBOS`) giữ nguyên.
- **Đòn nối khi đổi người** (2026-12-20, giả định của Claude, chưa thử tay): người trên sân dùng E hoặc R rồi đổi người trong 2 giây thì người vào sân chém quanh mình bán kính 72, sát thương 1,5 × tấn công của người vào (người chính cấp 1: 30), không xuyên tường, vòng sáng vàng nhạt + chữ "Đòn nối!"; hồi 5 giây. Chỉ kỹ năng mở cửa sổ (đánh thường trúng không mở); không phụ thuộc nguyên tố nên cùng nguyên tố vẫn có, khác nguyên tố thì có cả phối hợp nguyên tố. Không lưu. Code `PartyManager.notify_skill_used`, `_try_trigger_followup`, hằng `FOLLOWUP_*`; test `tests/test_switch_followup.gd`.
- **Bảng Nhân vật, tab Kỹ năng (tab 4):** tên, sát thương (đã nhân tấn công hiện tại), hồi chiêu, Năng lượng, mô tả của E và R.
- HUD ô E ghi sát thương E (Khiên Đá ghi "Giảm ST"), bỏ chữ "(5s)" cố định.
- Code: `skill_component.gd` (kiểu blade, fan, slam, shield, cyclone, heal), `cyclone.gd` (`pull_enabled`), `player.gd` (`take_damage` nhân hệ số khiên), `party_manager.gd` (`SKILL_KITS`, `get_skill_kit`, `heal_party`), `character_ui.gd`, `ui_icon.gd` (biểu tượng `skill`). Test `tests/test_skill_kits.gd`.

## Cây kỹ năng nhân vật chính (lớp 4, đã làm 2026-12-19, chưa thử tay)

Chủ dự án chốt: điểm mua bằng Tinh Vẫn; 3 nhánh; nút cộng chỉ số, nút cuối nhánh đổi E/R; tẩy điểm tốn vàng. Tên, con số Claude đề xuất, chỉnh trong `PartyManager.SKILL_TREE`, `TREE_COSTS`, `TREE_LEVELS`, `TREE_RESET_GOLD` (`scripts/party_manager.gd`).

- Mở theo thứ tự trong nhánh. Bậc 1–5 tốn 5 / 10 / 15 / 20 / 30 Tinh Vẫn (một nhánh 80, cả cây 240 = 24 lần triệu hồi) và cần nhân vật chính cấp 1 / 4 / 8 / 12 / 16.
- Tẩy điểm: 100 vàng, trả lại hết điểm và Tinh Vẫn đã dùng.
- **Điểm kỹ năng (đã làm 2026-12-26, đã xem ảnh chụp, chủ dự án đã thử tay (27/12)):** mỗi ô tốn thêm 1 điểm, tối đa **10 điểm cho 15 ô**, giá Tinh Vẫn và cấp cần giữ nguyên.
  - 6 điểm theo cấp nhân vật chính: 1, 4, 8, 12, 16, 20 (`TREE_POINT_LEVELS`).
  - 4 điểm từ nhiệm vụ: Thanh Trừng Slime, Bản Ghi Trong Tàn Tích, Cùng Một Khoảnh Khắc, Tiếng Hú Trên Đỉnh Núi (`"skill_points": 1` trong `rewards` của `quests.json`). Việc vặt không cho.
  - Điểm tính lại từ cấp và nhiệm vụ đã nhận thưởng, không lưu vào save. Save cũ mở quá số điểm thì lúc tải được tẩy miễn phí, trả đủ Tinh Vẫn (`_refund_extra_nodes`).
- Chỉ nhân vật chính nhận hiệu ứng; người khác ra sân thì không.

| Bậc | Kiếm | Phong | Sinh tồn |
|---|---|---|---|
| 1 | Lưỡi Bén: +10% sát thương | Gió Lành: Năng lượng tự hồi +50% | Da Dày: +15% máu tối đa |
| 2 | Nhịp Kiếm: đánh thường nhanh hơn 15% | Gió Nhanh: hồi chiêu Phong Nhận −1 giây | Bền Bỉ: thể lực hồi nhanh hơn 25% |
| 3 | Hấp Linh: chém trúng +3 Năng lượng | Bão Lớn: Bão Phong rộng +25% | Vững Chân: giảm 10% sát thương nhận |
| 4 | Lưỡi Bén II: +15% sát thương | Gió Mạnh: sát thương E/R +20% | Da Dày II: +20% máu tối đa |
| 5 | Song Phong Nhận: E phóng 2 lưỡi tỏa | Cuồng Phong: R 6 đợt, tốn 80 Năng lượng | Phong Thuẫn: dùng E có khiên giảm 30% sát thương 2 giây |

- Giao diện: bảng Nhân vật (C), tab 5 "Cây kỹ năng" (biểu tượng `tree` trong `ui_icon.gd`): 3 cột nút đè lên ảnh (ảnh làm mờ), cột trái ghi chi tiết, giá, Tinh Vẫn đang có, nút Mở khóa, Tẩy điểm. Nhân vật triệu hồi hiện ghi chú.
- Code: `party_manager.gd` (`unlock_tree_node`, `reset_skill_tree`, `tree_bonus`, `_protagonist_kit`), `skill_component.gd` (`passive_reduction`, `sword_energy_bonus`, `self_shield` của E), `player.gd` (`attack_speed`, `stamina_regen` trong profile), `character_ui.gd` (`_build_tree`).
- Save: mục `party` thêm `skill_tree` (danh sách mã nút). Save cũ không có thì chưa mở nút nào.
- Test `tests/test_skill_tree.gd`.

## Kỹ năng vùng Q: Lưu Ảnh (đã làm 2026-12-21)

- Nhận khi xong nhiệm vụ 4 chuỗi Rừng Nguyệt Ảnh (cờ `skill_luu_anh`, xem `docs/NHIEM_VU.md`). Chưa có thì Q không làm gì.
- Q: hồi 50% máu và 50% Năng lượng tối đa (chủ dự án, 2026-12-27; trước là 35% máu), chờ 60 giây. Hiện một bóng mờ chữa thương tại chỗ rồi tan. Còn chờ thì báo số giây.
- Dùng trên đài đá đón trăng, ban đêm, lúc đang làm nhiệm vụ 5: bóng của người chơi đứng lại trên đài, tính là đối chiếu.
- Phím Q cố định (dành riêng, không đổi được), ghi trong bảng phím ở Cài đặt. Thời gian chờ không lưu.
- Ô Q trên HUD (2026-12-21): ô tròn thứ ba cạnh E/R, chỉ ở thẻ người ra sân và khi đã nhận Lưu Ảnh; icon `assets/ui/skills/luu_anh.png` (`tools/make_skill_icons.gd`), đang chờ thì phủ tối và ghi số giây. Khung gợi ý Hệ thống dời sang phải 18 điểm để không che ô này. Ảnh `docs/screenshots/hud_o_q_luu_anh.png`.
- Code: `scripts/moon_forest.gd` (`use_luu_anh`). Test `tests/test_moon_forest.gd`.

## Dự kiến

- Kỹ năng vùng cho các khu khác (chờ lore).

## Hồi Năng lượng (mana) (đã làm 2026-11-19)

- Mặc định tự hồi 0,5 Năng lượng mỗi giây cho người đang ra sân (đầy 100 sau 200 giây), `skill_component.gd` `energy_regen_base`.
- `energy_regen_bonus` là phần tăng theo phần trăm (0,5 = +50%), để sau này đồ mặc cộng vào; hiện chưa có đồ nào dùng.
- Người không ra sân chưa tự hồi. Bình mana (`docs/KINH_TE.md`) hồi 40.

## Bổ sung 2026-12-26

| Nhân vật | E | R | Q | Bị động |
|---|---|---|---|---|
| Sương Ly | **Lướt Kiếm**: lao 90, 34 sát thương, hồi 6 giây; đủ 5 tầng thì +50%; chậm 30% trong 2 giây | **Kiếm Vũ**: 4 × 14 rồi 40, bán kính 60, nhát cuối choáng 1,5 giây, quái dính ấn nước thì đóng băng 3 giây và mất ấn (boss miễn) | **Kiếm Tâm**: 8 giây đủ tầng, chém nhanh 30%, sóng kiếm; hồi 30 giây | **Kiếm Ý**: tối đa 5 tầng, mỗi tầng +4% |
| Lạc Nhi | **Ấn Thánh Quang**: chỉ định quái gần chuột nhất (trong 60, tầm 180), nổ 26 sát thương, chậm 20% trong 3 giây, hồi 6 giây | **Thánh Ca**: hồi 25% máu, +20% tấn công 10 giây, đồng đội khác +20 Năng lượng; mở lãnh địa bán kính 140 trong 10 giây, nằm lại một chỗ, quái ở trong nhận thêm 15%, đánh yếu 15% (boss một nửa) | **Thánh Vực**: 8 giây, người ra sân mỗi giây hồi 2% máu và 1,5 Năng lượng, không có vòng, đi đâu cũng hồi (2026-12-27); hồi 30 giây | **Ân Phước**: đánh quái dính ấn thì hồi người yếu nhất |

- (2026-12-27) Thêm hệ **Băng** (Sương Ly) và **Ánh sáng** (Lạc Nhi). Phối hợp khi đổi người, số do Claude đặt, chưa cân bằng: Băng + Gió Bão Tuyết 35, chậm 50%; Băng + Lửa Tan Chảy 60; Băng + Nước Đóng Băng 25, choáng 1,5 giây; Băng + Đất Băng Vỡ 40, choáng 0,8 giây; Ánh sáng + Gió Quang Phong 45, chậm 30%; Ánh sáng + Lửa Liệt Dương 60; Ánh sáng + Nước Cầu Vồng 35, chậm 40%; Ánh sáng + Đất Thánh Thạch 35, choáng 1 giây; Băng + Ánh sáng Cực Quang 40, chậm 50%.
- Hình: `skill_burst.gd` kiểu "frost" (tinh thể băng, hoa tuyết), "holy" (cột sáng, vòng ấn), "buff" (mũi tên sáng quanh người, chiêu Q Lạc Nhi); lãnh địa `light_domain.gd`; quái dính băng có mảnh băng ở chân, bị đóng băng thì có khối băng phủ quanh (`status_effect_component.gd`).
- **Ấn nước** 8 giây (ba giọt nước trên đầu quái): do Thủy Cầu của Tiểu Mộng, cầu phép hệ Nước và phối hợp có Nước để lại; chỉ nhát cuối Kiếm Vũ dùng ấn.
- Cung mệnh 1 và 2: Lướt Kiếm hạ quái chỉ chờ 1 giây / Kiếm Vũ thêm 2 nhát; Ấn rộng 65 / Thánh Ca xóa làm chậm và giảm 10% sát thương nhận. Lạc Nhi cung mệnh 3: lãnh địa dài thêm 4 giây.
- **Lưu Ảnh (Q)** là chiêu riêng của nhân vật chính, có trong tab Kỹ năng kèm cách mở.
- **Cảnh tung chiêu R**: game dừng 1,2 giây (2026-12-27, trước là 0,6), dải chéo màu nguyên tố có ảnh và tên chiêu; phím bất kỳ bỏ qua; tắt được trong Cài đặt (`skill_cutin.gd`).
- Code: `skill_component.gd`, `party_manager.gd` (`SKILL_KITS`), `holy_field.gd`. Test `tests/test_special_characters.gd`.
