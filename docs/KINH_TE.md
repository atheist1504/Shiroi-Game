# Tài nguyên và kinh tế

Mảng 7. **Vũ khí đã triển khai (2026-12-01)**, **cửa hàng đã triển khai (2026-12-15)**; nâng cấp công trình chưa làm. Vàng dùng cho cửa hàng và nâng cấp công trình. Các con số là đề xuất khởi điểm, chỉnh sau khi chơi thử.

## Vũ khí

Chủ dự án chốt (2026-11-19) có 4 loại: **kiếm, búa, cung, phép** (gậy hoặc sách, chung một kiểu đánh). Mỗi nhân vật dùng một loại cố định và chỉ trang bị được vũ khí đúng loại đó. Chốt 2026-12-01 chia theo nghề: nhân vật chính và Lính canh kiếm; Thợ rèn và Thợ mỏ búa; Tiều phu cung; Tiểu Mộng (Dược sư) gậy phép (khóa `weapon_type` trong `gacha_manager.gd`).

**Đã làm (2026-12-01):**
- **Thương** (chủ dự án yêu cầu 2026-12-01, kiểu đánh chốt qua câu hỏi): loại thứ 5 `spear`, Lính canh đổi từ kiếm sang thương. Save cũ Lính canh cầm kiếm thì kiếm được cất lại vào túi khi nạp. 15 vũ khí, 15 công thức.
- Vật phẩm `weapon_<loại>_<bậc>` (loại `sword`/`hammer`/`bow`/`magic`), nhóm Trang bị, mỗi ô 1 cái; tên "Kiếm Thô", "Búa Tốt", "Gậy phép Tinh Luyện"... Icon tạm vẽ bằng code (16×16, màu theo bậc).
- Vàng khối (`gold_bar`): bàn chế tạo, 3 quặng vàng → 1.
- 12 công thức vũ khí ở bàn chế tạo, nguyên liệu như bảng dưới.
- Ô vũ khí từng nhân vật nằm ở `PartyManager` (`equip_weapon`, `unequip_weapon`), lưu trong save tổ đội khóa `weapons`; save cũ không có thì tay không. Sát thương cộng thêm cộng vào `attack_damage`, nên E/R cũng mạnh lên.
- Đổi vũ khí: bảng Tổ đội (P), nút vũ khí trên mỗi thẻ mở danh sách vũ khí đúng loại trong túi, có "Tháo vũ khí". Vũ khí cũ trả về túi.
- Kiểu đánh trong `player.gd` (`WEAPON_STYLES`); cung và phép dùng `weapon_projectile.gd`, đạn dừng khi gặp vật cản ở lớp va chạm 1 (chưa thử xem nước có chặn đạn không). Cả 4 loại đều nạp Năng lượng khi trúng như kiếm.
- **Rèn vũ khí (2026-12-19):** mức rèn +1..+5 gắn với ô vũ khí của từng nhân vật (đổi vũ khí vẫn giữ, tay không thì không cộng), mỗi mức +2 sát thương. Mỗi 4 cấp nhân vật mở 1 mức (cấp 20 rèn tối đa +5). Giá mức n: 40×n vàng + 3×n quặng sắt, mức 4 và 5 thêm 1 Vàng khối. Rèn trong menu nút vũ khí ở bảng Tổ đội (P); dòng rèn hiện giá, khóa kèm lý do khi chưa đủ. Lưu trong save tổ đội khóa `refine`; save cũ thì 0. Code: `party_manager.gd` (`refine_weapon`), `party_ui.gd`.
- **Giảm quặng nhờ Thợ rèn (2026-12-19):** Thợ rèn đã được giao việc ở một công trình (đang làm ở căn cứ) thì mọi công thức vũ khí tốn ít hơn 20% quặng sắt, làm tròn lên (5 → 4, 28 → 23); gỗ, ván, tinh thể, vàng khối giữ nguyên. Bảng chế tạo hiện số đã giảm và ghi chú. Code: `crafting_manager.gd` (`get_material_cost`), `worker_manager.gd` (`has_assigned_job`).
- **Phép theo nguyên tố (2026-12-19):** cầu phép nổ thì gây thêm hiệu ứng theo nguyên tố người bắn (`weapon_projectile.gd`, `ELEMENT_EFFECTS`): Nước làm chậm 35% trong 2 giây; Đất choáng 0,4 giây; Gió hất văng ra khỏi tâm nổ; Lửa thêm 30% sát thương; (2026-12-27) Băng làm chậm 50% trong 1,5 giây; Ánh sáng thêm 15% sát thương và chậm 15% trong 1,5 giây. Boss miễn choáng và hất (luật cũ của `StatusEffectComponent`).
- **Mở khóa bậc Tinh Luyện (2026-12-21, giả định của Claude):** công thức vũ khí bậc 3 chỉ rèn được (và đặt thợ làm được) sau nhiệm vụ phụ "Lửa Rèn Tinh Luyện" (`side_refined_forge`, mở sau Dựng Căn Cứ, nhận ở J): hạ 1 Slime Rêu Tinh Anh và 1 Slime Đá Tinh Anh; thưởng 150 vàng, 60 KN, cờ `weapon_tier3_unlocked`. Khi khóa, bàn chế tạo ghi lý do. Vũ khí bậc 3 đã có, mua ở Cửa hàng/thương nhân không bị ảnh hưởng. Code `crafting_manager.gd` (`get_lock_reason`). Test `tests/test_weapon_unlock.gd`. Ảnh `docs/screenshots/che_tao_tinh_luyen_khoa.png`.
- **Hình vũ khí trên tay (2026-12-21, đã xem ảnh chụp, chưa thử tay):** `scripts/held_weapon.gd` (nút `HeldWeapon` con của Player, tạo trong `player.gd`) vẽ bằng code vũ khí người ra sân đang cầm, màu lưỡi theo bậc; tay không thì không vẽ. Lúc đi cầm chếch xuống bên hướng mặt; lúc đánh: kiếm vung một cung quanh hướng chuột, búa giơ rồi đập, thương đâm tới, cung/gậy giơ về hướng bắn. Lướt né thì ẩn; quay lên thì vẽ sau thân. Ảnh `docs/screenshots/vu_khi_*_cam.png`, `vu_khi_*_danh.png`. Test `tests/test_held_weapon.gd`. Hình vẽ tay/AI thay sau được.

Không vẽ hoạt ảnh đánh riêng. Kiểu đánh khác nhau nằm ở chỉ số và hiệu ứng vẽ bằng code; sprite nhân vật chỉ nhích như cú chém hiện có. Phần đánh thuộc mảng 3 (`player.gd`, `slash_effect.gd`).

| Loại | Kiểu đánh (chuột trái) | Hồi | Sát thương | Hiệu ứng |
|---|---|---|---|---|
| Kiếm | Vòng cung 90° trước mặt, tầm 48 (như hiện tại) | 0,45 giây | ×1 | Vệt chém vòng cung |
| Búa | Đập tại chỗ, trúng mọi quái trong vòng tròn bán kính 40 trước mặt, đẩy lùi | 0,9 giây | ×1,8 | Vòng sóng lan ra, rung màn hình nhẹ |
| Cung | Bắn mũi tên bay thẳng theo hướng chuột, tầm 220, trúng quái đầu tiên | 0,6 giây | ×0,8 | Mũi tên, dùng lại `tower_arrow.gd` |
| Thương | Đâm thẳng theo hướng chuột, dải dài 56 rộng 18, trúng mọi quái trên đường, không xuyên tường, đẩy lùi nhẹ | 0,6 giây | ×1,2 | Vệt đâm sáng ngắn |
| Phép | Bắn cầu năng lượng bay chậm, nổ vùng bán kính 24 khi trúng, mang nguyên tố của nhân vật | 0,8 giây | ×1 | Cầu sáng theo màu nguyên tố, vòng nổ |

Ba bậc cho mỗi loại, sát thương cộng thêm +3 / +7 / +12:

| Loại | Bậc 1 (Thô) | Bậc 2 (Tốt) | Bậc 3 (Tinh Luyện) |
|---|---|---|---|
| Kiếm | 5 quặng sắt, 3 gỗ | 12 quặng sắt, 5 ván gỗ | 20 quặng sắt, 2 tinh thể Phong |
| Búa | 8 quặng sắt, 4 gỗ | 18 quặng sắt, 6 ván gỗ | 28 quặng sắt, 2 tinh thể Phong |
| Cung | 8 gỗ, 2 quặng sắt | 10 ván gỗ, 5 quặng sắt | 15 ván gỗ, 8 quặng sắt, 2 tinh thể Phong |
| Phép | 6 gỗ, 3 thảo dược | 8 ván gỗ, 6 thảo dược, 1 tinh thể Phong | 12 ván gỗ, 3 tinh thể Phong, 2 vàng khối* |
| Thương | 4 quặng sắt, 6 gỗ | 10 quặng sắt, 8 ván gỗ | 18 quặng sắt, 4 ván gỗ, 2 tinh thể Phong |

\* Vàng khối luyện từ 3 quặng vàng (chốt 2026-12-01).

Chế tạo ở trạm hiện có, đổi vũ khí trong bảng tổ đội (phím P). Có Thợ rèn đang làm ở căn cứ thì giảm 20% quặng. Nếu chỉ thấy đổi vũ khí qua hiệu ứng là chưa đủ, có thể vẽ thêm 1 hình vũ khí gắn trên tay cho code xoay theo hướng đánh (mảng 9).

## Cửa hàng

Công trình mới ở căn cứ, bán thuốc hồi máu, ván gỗ, đá gia công, giá khoảng 20–40 vàng. Chỉ bán, chưa thu mua.

**Đã làm (2026-12-15):**
- Công trình `shop` "Cửa hàng" (`data/buildings/shop.tres`), 3×2 ô, xây bằng G, tốn 6 Ván gỗ + 4 Đá chế biến. Hình dùng chung nhà gỗ (`house_2.png`) thêm biển treo đồng vàng vẽ bằng code.
- Đứng cạnh hiện "[F] Mở cửa hàng", F mở bảng mua (`scripts/shop_panel.gd`), game tạm dừng, F/Esc đóng.
- Giá gốc (`BaseManager.SHOP_PRICES`, 2026-12-15) cho mọi vật phẩm trừ đồ nhiệm vụ: gỗ/đá 4, thảo dược/gel 6, vỏ sò 8, quặng sắt 12, nanh sói 15, quặng vàng 20, Ván gỗ 20, Đá chế biến 25, Mật hoa 25, bình hồi phục/mana 30, pha lê gió 30, Tinh ngân 35, Trường sinh thảo 40, Bình kinh nghiệm 40, Bộ dựng/Tinh hoa Phong/Vàng khối 60, vũ khí bậc 1/2/3: 80/200/450. Ô "Số lượng" 1–99; thiếu vàng thì nút khóa; túi không đủ chỗ thì không mua, không mất vàng (`buy_shop_item(id, quantity)`).
- **Kệ cố định** (2026-12-27, theo chủ dự án): ngày nào cũng bán nguyên liệu thường (gỗ, đá, thảo dược, gel, vỏ sò, quặng sắt, quặng vàng, nanh sói, Ván gỗ, Đá chế biến, Bộ dựng) và vũ khí (`SHOP_POOL`, `get_shop_shelf()`).
- **Bày hàng** (2026-12-27, theo chủ dự án): phần Mua là kệ gỗ 3 hàng × 5, món đứng trên ván, thẻ giá dưới mép ván; chi tiết, số lượng, nút Mua/Bán ở dải dưới như Kho. Bấm Bán thì kệ thu lại, túi đồ 24 ô mở bên cạnh, bấm ô nào bán đúng ô đó trước; món không bán được thì mờ. Ảnh `docs/screenshots/cua_hang_ke_hang.png`, `cua_hang_ban.png`.
- **Tab Giảm giá** (2026-12-27): cạnh tab Trang bị, mỗi ngày (lịch máy) 3 món giảm 10/20/30/40%, lấy từ kệ và nhóm chỉ bán khi giảm giá (`SHOP_DEAL_ONLY`: Tinh thể Phong, Bình hồi phục nhỏ, Bình mana). Gieo ngẫu nhiên theo ngày nên không cần lưu (`get_shop_deals()`). Món trên kệ đang giảm cũng bán đúng giá đã giảm. Số món, nhóm chỉ bán khi giảm giá là giả định của Claude. F3 có nút "Cửa hàng sang ngày mới" (không lưu).
- **Bán** (2026-12-15): chế độ "Bán" liệt kê món trong túi (mỗi loại một ô, có số lượng), bán mọi món có giá gốc trừ đồ nhiệm vụ, nhận 50% giá gốc (`SHOP_SELL_PERCENT`, `sell_shop_item(id, quantity)`). Giảm giá tối đa 50% nên mua rẻ bán lại không có lời.

## Số lượng, vứt đồ (2026-12-15)

- **Kho chứa**: ô "Số lượng" (mặc định 1, tối đa bằng ô đang chọn) và nút "Hết"; Gửi/Lấy chuyển đúng số đó.
- **Vứt đồ** ở Túi đồ (B): chọn ô, nhập số lượng (hoặc "Hết"), bấm "Vứt ra"; đồ rơi thành một đống dưới chân, lưu như đồ rơi khác, nhặt lại bằng F. Đồ nhiệm vụ không vứt được. Chủ dự án chọn rơi xuống đất thay vì xóa hẳn.
- Không giới hạn số Cửa hàng; save dùng chung dữ liệu công trình, không thêm khóa mới.
- Bảng Xây dựng xếp 2 cột cho vừa màn hình (trước đó danh sách 9 công trình đã tràn đáy màn).

## Vỏ sò, bình mana (2026-11-19)

- **Vỏ sò** (`seashell`): nhặt trên bãi cát giáp biển (F), 1 mỗi lần, hồi sau 90 giây.
- **Bình mana** (`mana_potion`, tiêu hao): chế ở bàn chế tạo từ 2 Vỏ sò + 1 Thảo dược; uống hồi 40 Năng lượng (`InventoryManager.MANA_POTION_ENERGY`). Năng lượng đầy thì không uống, không mất bình. Icon tạm là bình hồi phục nhuộm xanh.

## Bình hồi phục lớn (đã làm 2026-12-20, chưa thử tay)
Giả định của Claude: công thức đầu tiên dùng Nấm phát sáng (hái ban đêm, `docs/BAN_DO.md`).
- Bàn chế tạo: 2 Nấm phát sáng + 2 Thảo dược + 1 Gel slime → 1 **Bình hồi phục lớn** (`large_health_potion`, tiêu hao, icon bình nhỏ nhuộm xanh ngọc).
- Uống (B) hồi 80 HP cho người đang ra sân (bình nhỏ 30), máu đầy thì không uống; bảng `HEAL_POTIONS` trong `inventory_manager.gd`.
- Giá gốc 70 vàng (bán ra 35); không bày trên kệ Cửa hàng, chỉ chế được. Nguyên liệu bán ra 2×9 + 2×3 + 3 = 27 vàng, nên chế rồi bán vẫn lời ít; đáng giá chủ yếu để hồi máu.
- Test `tests/test_glow_potion.gd`.

## Bánh mật hoa — món ăn cho người chơi (đã làm 2026-12-20, chưa thử tay)
Giả định của Claude. Code `inventory_manager.gd` (`FOOD_*`, `_use_food`, `fed_time_left`), `player.gd` (`_fed_multiplier`), `crafting_manager.gd`; test `tests/test_honey_cake.gd`.
- Bàn chế tạo: 2 Mật hoa + 1 Thảo dược → 1 **Bánh mật hoa** (`honey_cake`, tiêu hao, icon bánh vẽ bằng code). Công thức đầu tiên dùng Mật hoa (trước chỉ để bán).
- Dùng trong Túi đồ: **no bụng** 300 giây giờ game; trong lúc no người ra sân hồi thể lực ×1,5 và tự hồi 1 máu/giây (không vượt máu tối đa). Ăn khi đang no thì đặt lại đủ 300 giây, không cộng dồn.
- Lưu ở cờ `player_fed_until` (giờ WorldClock hết no), không đổi cấu trúc save. Giá gốc 60 vàng (bán 30), chỉ chế được, không lên kệ.
- HUD: đang no thì thẻ người ra sân có nhãn "No" màu mật ong ở góc trên ảnh đại diện (`party_ui.gd`, nhãn `FedTag`); ảnh `docs/screenshots/hud_no_bung.png` (lần thử đầu ghi "· No" cạnh cấp làm tên bị cắt, đã đổi chỗ).
- Chưa làm: nấu ở Bếp (Bếp hiện chỉ nấu bữa cho thợ).

## Cửa hàng theo cấp (2026-12-19)

- Cửa hàng nay nâng cấp được (cấp tối đa 3, giá như công trình thường: cấp 2 100 vàng + 6 Ván gỗ + 3 Đá chế biến; cấp 3 250 vàng + 10 Ván + 6 Đá + 1 Bộ dựng). Nâng bằng nút "Cấp N → N+1" ở đầu bảng cửa hàng.
- Hàng theo cấp cao nhất trong các Cửa hàng đã xây (sửa 2026-12-27): mỗi cấp thêm 1 món giảm giá (3 / 4 / 5), giảm sâu thêm 5% (tối đa 50%). Cấp 2 bán thêm vũ khí bậc 2; cấp 3 thêm vũ khí bậc 3, và mục giảm giá có thể có Vàng khối, Bình kinh nghiệm. Kệ có 16 / 21 / 26 món.
- Cấp Cửa hàng cũng tính vào điểm căn cứ của đột kích.
- Code: `base_manager.gd` (`get_shop_level`, `get_shop_stock`, `get_main_shop`), `shop_panel.gd` (nút nâng cấp), `base_building.gd` (`UPGRADABLE_TYPES`). Ảnh: `docs/screenshots/cua_hang_cap.png`.

## Thương nhân lang thang (đã làm 2026-12-20, chưa thử tay)

Giả định của Claude (số liệu chưa hỏi chủ dự án).
- `scripts/wandering_merchant.gd` (nút `WanderingMerchant` trong `main.tscn`), dựa trên chu kỳ ngày đêm (`day_night.gd`).
- Mỗi ngày trong game 50% ghé Trại (gieo theo số ngày, cùng ngày luôn như nhau), đứng cạnh đống lửa từ sáng tới hết chiều tối, đêm thì đi. Cần đã mở Trại. Lúc ghé có thông báo.
- Bán 3 món hiếm không có trên kệ Cửa hàng thường (tinh hoa phong, mật hoa, tinh ngân, trường sinh thảo, bình kinh nghiệm, bình năng lượng, vũ khí bậc 2), mỗi món tối đa 2, giá gốc Cửa hàng x1,2.
- Đứng gần bấm F mở bảng mua; F/Esc hoặc đi xa thì đóng. Nếu cạnh đó có công trình nhận F (Kho, Nhà ở...) thì công trình được ưu tiên.
- Đã mua trong ngày lưu ở cờ `merchant_bought` (WorldState), không đổi cấu trúc save.
- Test `tests/test_wandering_merchant.gd`; ảnh `docs/screenshots/thuong_nhan.png`.


## Tài nguyên cạn dần (đã làm 2026-12-20, chưa thử tay)

Giả định của Claude (số liệu tự đặt, không dính lore). Code `scripts/resource_node.gd`, test `tests/test_resource_strain.gd`.
- Mỗi lần khai thác một điểm tài nguyên (người chơi bấm F hoặc NPC) cộng 1 "độ cạn"; độ cạn tự giảm 1 mỗi 300 giây giờ game.
- Độ cạn tới 2 vẫn mọc lại như cũ (gỗ 60s, đá 90s...); mỗi bậc trên 2 thời gian mọc lại nhân thêm 0,5, tối đa x4. Ví dụ chặt một cây mỗi lần nó mọc: lần 3 chờ ~78s, lần 4 ~100s, dần tới 240s.
- Không giảm số lượng mỗi lần thu; điểm không bao giờ mất hẳn (trừ trong Trại như trước).
- Chữ nhắc thêm " - đang cạn" khi đã chậm hơn bình thường.
- Lưu trong cờ WorldState `strain_<node_id>` = [độ cạn, giờ game lúc ghi], không đổi cấu trúc save. Tải save không cộng độ cạn.

## Bảng thu nhập vàng và chi phí (2026-12-20, giả định của Claude)

Tính từ hằng số trong code (không chơi thử); "giờ" là giờ chơi (5 ngày game). Test `tests/test_economy_table.gd` tính lại các số dưới đây, đổi hằng số thì test báo lệch. Nguyên liệu quy ra vàng theo giá mua ở Cửa hàng.

**Nguồn vàng**

| Nguồn | Vàng | Ghi chú |
|---|---|---|
| Trạm Mỏ vàng cấp 1, 1 NPC | ~680/giờ | quặng giao về Kho = 10 vàng/quặng; ban đêm chỉ tự sinh theo cấp; Mỏ vàng sinh chậm gấp 3 trạm khác (2026-12-21) |
| Trạm Mỏ vàng cấp 1, 3 NPC | ~1240/giờ | trừ thời gian trạm dừng khi chở (giả định 60 s/chuyến) còn ~92% |
| Tự đào quặng vàng (5 điểm × 2) | tối đa ~1200/giờ | khai thác liên tục thì độ cạn cân bằng ở 1 lần/300 s mỗi điểm; chưa trừ đường đi |
| Việc vặt hằng ngày | 250/ngày thật | 40 + 70 + 90 + 50, làm mới theo lịch máy |
| Rương ẩn | 2.730 một lần | 20 rương, cộng nguyên liệu và 158 Tinh Vẫn |
| Bán đồ ở Cửa hàng | 50% giá gốc | ví dụ gỗ 2, ván 10, quặng sắt 6 |

**Chi phí**

| Việc | Vàng (gồm nguyên liệu) |
|---|---|
| Xây trạm / Kho chứa (4 ván + 2 đá chế biến) | ~130 |
| Thuê 1 NPC ở trạm | 50 (tối đa 3 mỗi trạm) |
| Nâng công trình lên cấp 2 / cấp 3 | ~295 / ~660 |
| Rèn vũ khí +1 → +5 | 600 vàng + 45 quặng sắt (+2 Vàng khối) |
| Vũ khí ở Cửa hàng bậc 1 / 2 / 3 | 80 / 200 / 450 |
| Một lượt triệu hồi đổi bằng vàng | 200 (đổi tối đa 1000 vàng/ngày thật) |

**Nhận xét (chưa sửa, chờ chơi thử)**
- (Trước 2026-12-21) Mỏ vàng là nguồn vàng áp đảo: ~2040 vàng/giờ với 1 NPC, thuê hoàn vốn ~3,6 phút. **Đã chỉnh 2026-12-21:** Mỏ vàng sinh chậm gấp 3 (`BaseBuilding.STATION_SLOWDOWN`), còn ~680 vàng/giờ, thuê hoàn vốn ~10,7 phút; cần khoảng 1 giờ chơi cho mỗi bậc nâng cấp lớn. Chưa chơi thử để xác nhận.
- Đổi vàng → Tinh Vẫn bị giới hạn 400 vàng/ngày thật, nên vàng thừa không làm gacha mất cân bằng.
- Việc vặt và rương là phần nhỏ so với trạm; hợp lý cho giai đoạn đầu khi chưa có Mỏ vàng.

## Giới hạn mỗi ngày (đã làm 2026-12-26, chưa thử tay)

Chủ dự án duyệt, chống lạm phát ở các nguồn làm lại được mãi. Ngày theo lịch máy; đếm trong cờ `daily_limits`, số ở `BaseManager.DAILY_LIMITS`.

| Nguồn | Mỗi ngày |
|---|---|
| Bán đồ ở Cửa hàng | 300 vàng |
| Vàng từ quặng (Mỏ vàng, thợ đào, tự đào; `earn_ore_gold`) | 600 vàng |
| Việc vặt | 20 Tinh Vẫn |
| Mua Bình kinh nghiệm (Cửa hàng và thương nhân tính chung) | 3 bình |
| Thắng đột kích có Tinh Vẫn | 3 trận (45) |
| Đổi vàng lấy Tinh Vẫn (`gacha_manager.gd`) | 20 |

- Quặng vượt mức 600 vàng không ra vàng nữa cho tới hôm sau, vẫn tính cho nhiệm vụ đào quặng. Số 600 là ước lượng, chỉnh sau khi chơi thử.
