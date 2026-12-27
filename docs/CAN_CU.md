# Căn cứ và NPC

Mảng 8. Các con số là đề xuất khởi điểm, chỉnh sau khi chơi thử.

## Nâng cấp công trình (đã làm 2026-12-19, chưa thử tay)

Chủ dự án chốt: nâng được Kho chứa, tháp canh, rào, 5 trạm khai thác; tối đa cấp 3; trả nguyên liệu + vàng; mỗi cấp tăng chỉ số chính. Con số do Claude chọn. Nhà ở vẫn nâng riêng bằng nguyên liệu như cũ; Cửa hàng không nâng.

| Lên cấp | Kho, tháp, trạm | Rào |
|---|---|---|
| 2 | 100 vàng, 6 Ván gỗ, 3 Đá chế biến | 20 vàng, 2 Ván gỗ |
| 3 | 250 vàng, 10 Ván gỗ, 6 Đá chế biến, 1 Bộ dụng cụ xây dựng | 50 vàng, 3 Ván gỗ, 2 Đá chế biến |

- Mọi công trình (cả Nhà ở): mỗi cấp +30% máu tối đa, phần tăng cộng vào máu hiện tại.
- Kho chứa: 30 / 40 / 50 ô. Bảng Kho ghi "Kho chứa cấp N", cột kho cuộn được (khung cao 5 hàng), nút "Nâng cấp (+10 ô)" ở chân bảng.
- Tháp canh: sát thương 12 / 16 / 20, tầm 160 / 176 / 192.
- Trạm khai thác: kho trạm 30 / 45 / 60; tự sinh 1 / 2 / 3 đơn vị mỗi 30 giây (NPC thuê, nhân vật gacha cộng thêm như cũ).
- **Bảng công trình** (2026-12-22, `scripts/building_panel.gd`): nhấp chuột trái vào công trình (hoặc F cạnh Nhà ở, rào) để mở; hiện tình trạng, chỉ số cấp này → cấp sau, giá (có/cần), nút Nâng cấp, nút dùng (việc của F) và nút Sửa khi hỏng. Nâng được từ xa, dùng và sửa phải đứng gần. Có quái trong 200 px quanh người chơi thì nhấp là chém, không mở bảng. Mọi chữ nổi trên công trình đã bỏ; các chỗ dưới đây ghi "chữ nhắc", "chữ trên tháp" nay xem trong bảng này.
- Nâng ở bảng Kho và bảng giao việc (F) vẫn dùng được như cũ.
- Thiếu vàng hoặc nguyên liệu thì không trừ gì. Code: `base_manager.gd` `upgrade_building`, `get_upgrade_cost`; chỉ số theo cấp ở `base_building.gd`.
- Save: dùng trường `level` có sẵn; Kho đã nâng lưu `max_slots` bằng số ô của cấp (save cũ 30 ô vẫn đọc được).
- Chưa làm: hình công trình không đổi theo cấp (trừ Nhà ở).

## Đột kích

Đã chốt: căn cứ càng phát triển càng thu hút sự chú ý, áp lực đột kích tăng dần. Đã làm 2026-12-19 (`base_raid_manager.gd`): điểm căn cứ = tổng cấp các công trình; 4 điểm đầu miễn phí, mỗi điểm dư +8% máu và sát thương quái đột kích (tối đa x2,5), rút nhịp đột kích 8 giây (240 → tối thiểu 150); mỗi 4 điểm dư thêm 1 quái (tối đa 9). Báo trước 30 giây kèm số quái dự kiến. Máu tối đa và sát thương quái đột kích được lưu cùng save.

## Đã làm (2026-11-14)

- Trại rộng theo tổng cấp Nhà ở (+32 mỗi cấp, tối đa 352 = 22 ô, tới cầu sông phía đông; trước 2026-12-08 là 320); bấm F cạnh nhà để nâng, tối đa cấp 3. Khung đi lại của dân làng (`HopeValleyBasePlot`) 704x704 theo vòng lớn nhất.
- Tháp canh bắn quái đã vào vòng Trại; quái đột kích phải phá hàng rào khi bị chặn.
- Dọn đất: tài nguyên trong Trại khai thác xong là hết, không hồi sinh; xây lên chỗ đã khai thác thì chỗ đó mất hẳn.

## Trạm khai thác (đã làm 2026-11-14, chưa thử tay)

Chủ dự án chốt: trạm đặt ở đâu cũng được; trạm tự sinh, NPC làm tăng tốc và chở hàng; thuê NPC 50 vàng, tối đa 3 mỗi trạm; trạm tốn 4 ván gỗ + 2 đá chế biến như Kho chứa; kho trạm chứa 30; nhân vật gacha có nghề làm nhanh hơn và có xuất đặc biệt.

Cách hoạt động (`base_building.gd`, `base_manager.gd`, `worker_manager.gd`):
- 5 trạm trong menu xây (G): Trại gỗ (gỗ), Mỏ đá (đá), Mỏ sắt (quặng sắt), Mỏ vàng (quặng vàng), Dược viên (thảo dược).
- (2026-12-25) **Lưới ô khi xây** (`scripts/build_grid.gd`): kẻ ô 16 px trong vòng Trại (trạm: trong khu của nó); đỏ là đã có công trình, tài nguyên, bàn chế tạo; cam là quá sát (dưới 1 ô); ô đang cầm xanh là đặt được, đỏ là không. Ảnh `docs/screenshots/luoi_o_xay_nha.png`.
- Chế độ xây mở được ở mọi nơi. Công trình thường vẫn phải nằm trong vòng Trại. Trạm phải nằm gọn trong khu của nó và khu đã được khám phá. (2026-12-27) Dược viên chỉ đặt trong vòng Trại như Ruộng; cái đã đặt ngoài Trại từ trước vẫn giữ. Vào chế độ xây thì thời gian ngưng (quái, đồng hồ, thợ), nhân vật vẫn đi được.
- Hai công trình phải cách nhau ít nhất 1 ô (rào nối sát rào thì được), để không có khe hẹp nhìn như lối đi mà không lọt.
- Tốc độ sinh: (1 + số NPC thuê + 2 × số nhân vật gacha đúng nghề đang làm) đơn vị mỗi 30 giây.
- Đứng cạnh trạm: hiện tình trạng kho và "[F] Khai thác lâu dài: thuê NPC (50 vàng)".
- Kho trạm đầy: có người làm thì chở về Kho chứa ở Trại sau 20 giây (quặng vàng đổi thẳng ra vàng); không có người làm thì đứng chờ. Kho Trại đầy hoặc chưa có thì 10 giây thử lại.
- (Thay ngày 2026-11-17 bằng giao việc, xem dưới) Nhân vật gacha đúng nghề làm ở trạm (Tiều phu → Trại gỗ, Thợ mỏ → Mỏ đá/Mỏ vàng, Thợ rèn → Mỏ sắt, Dược sư → Dược viên). Cứ 5 đơn vị có thêm 1 món đặc biệt: ván gỗ, đá chế biến, bộ dụng cụ xây dựng, quặng vàng, bình máu nhỏ.
- NPC dân làng và nhân vật gacha không còn tự đi khai thác điểm tài nguyên.
- Save lưu kho trạm, số NPC, thời gian chở còn lại.

- (2026-12-20) **Người chở hàng có thân**: kho trạm đầy và có người làm thì một người áo xanh ("Chở hàng", mang bao trên lưng) ra khỏi trạm, đi bộ theo lưới đường toàn bản đồ (80 px/giây) tới Kho chứa gần nhất còn chỗ, giao hàng rồi đi về, vào trạm thì hết lượt; thời gian chở nay tùy khoảng cách. Khi người đi, chấm NPC ở trạm bớt một. Kho không còn chỗ khi tới nơi: mang hàng về, chờ 10 giây thử lại. Kẹt đường 3 lần thì cho tới thẳng nơi cần đến. Không có lưới đường hoặc không tìm được đường/Kho thì chở bằng thời gian như cũ (20 giây). Người chở không lưu vào save: lưu giữa chuyến thì hàng còn ở trạm, tải lại chờ hết giờ rồi đi chở tiếp. Code: `base_building.gd` (`_start_porter`, `_update_porter`).

Chưa làm: NPC thuê lúc không chở vẫn chỉ là chấm xanh dưới trạm; số liệu chưa cân bằng.

## Hình công trình do AI vẽ (2026-11-15)

Công trình, bàn chế tạo và đống lửa Trại dùng **hình do công cụ AI vẽ** (theo quyết định chung ở `docs/KE_HOACH.md`), cắt từ `assets/tiles/source/ai_buildings.webp` bằng `tools/ai_art.gd`, lưu ở `assets/art_ai/`. Hình đặt sát đáy ô nền, mái nhô lên trên; ô nền không đổi, va chạm rộng bằng hình (Nhà ở cấp 1–2 hẹp hơn ô nền).
- Nhà ở cấp 1–3 (vẽ lại 2026-12-26 cho hợp bối cảnh hoang sơ): lều tranh, nhà thân cây mái tranh, nhà gỗ chân đá mái ván (`house_1..3.png`), thay cho chấm vàng báo cấp.
- Tháp canh; Kho chứa dùng lán gỗ; hàng rào.
- (2026-12-25) Cửa hàng, Giếng, Bếp, Ruộng vẽ lại nhìn chéo góc (`tools/make_building_art.gd`), va chạm không đổi. Mầm cây và lửa bếp vẽ bằng code theo vị trí trong hình (`base_building.gd` `_draw_farm_crops`, `_draw_kitchen_fire`), xoay thì lật theo.
- (2026-12-25) Trại gỗ có hình riêng `lumber_camp.png` (lán mái tranh xếp gỗ tròn, gốc cây cắm rìu), vẽ bằng `tools/make_building_art.gd`. Ba mỏ dựng trên hang đá `mine_stone.png`: `station_stone.png` (vách xẻ bậc, cần trục), `station_iron.png` (đá sẫm vân gỉ, xe goòng), `station_gold.png` (quặng vàng, đèn).
- Dược viên = chậu thảo dược. (2026-12-27) Ruộng và Dược viên vẽ lại nằm ngang theo ô vuông bản đồ, `tools/make_garden_beds.py`.
- Bàn chế tạo (`crafting_station.gd`) = bàn rèn; đống lửa Trại (`base_plot.gd`) = đống lửa AI, quầng sáng lập lòe vẽ thêm bằng code.
- Loại công trình chưa có hình thì vẫn vẽ khối màu như cũ.

## Giao việc (đã làm 2026-11-17, chưa thử tay)

Chủ dự án chốt: nhân vật gacha ngoài đội không tự đi làm nữa (trước đứng chờ giữa Trại khi chưa có trạm); người chơi đứng cạnh công trình bấm F để chọn người; chỉ đúng nghề mới vào được; tháp canh phải có người (NPC thuê hoặc Lính canh) mới bắn.

- **Bảng giao việc** (`scripts/staff_panel.gd`, mở bằng F cạnh trạm khai thác hoặc tháp canh, game tạm dừng; F/Esc đóng): dòng tình trạng, nút **Thuê NPC (50 vàng)** (tối đa 3, cả tháp canh), danh sách nhân vật đúng nghề với nút **Đưa vào / Rút ra** và nơi đang ở (rảnh / đang tới / ở đây / ở công trình khác).
- **Đúng nghề** (`worker_manager.gd` `JOB_BUILDINGS`): Tiều phu → Trại gỗ; Thợ mỏ → Mỏ đá, Mỏ vàng; Thợ rèn → Mỏ sắt; Dược sư → Dược viên; Lính canh → Tháp canh.
- Người được giao đi tới công trình, tới nơi thì **vào trong và ẩn** (không va chạm). (Sửa cùng ngày theo yêu cầu) Chưa được giao việc thì **ẩn**, không đứng ở Trại; chỉ hiện khi được gọi ra (đang đi tới công trình). Rút ra hoặc công trình bị phá thì hết giao việc và ẩn lại. Lính canh chưa giao cũng ẩn, không tự đánh quái nữa (muốn canh thì đưa vào tháp). Luật hiện/ẩn ở `worker_manager.gd` `_refresh_visibility()`.
- **Tháp canh** chỉ bắn khi có ít nhất 1 người (`BaseBuilding.is_manned()`); chữ trên tháp ghi "Không có người canh: tháp không bắn". Chấm xanh dưới tháp là NPC thuê.
- Chữ trên trạm/tháp: "<tài nguyên> • Kho x/30 • NPC a/3 • <nghề> b" (tháp: "Tháp canh • NPC a/3 • Lính canh b"), đứng gần thêm "[F] Giao việc" (thay cho "[F] Khai thác lâu dài: thuê NPC").
- Save: mỗi thợ lưu `assigned` (mã công trình); NPC thuê của tháp lưu chung trường `hired`.
- Ảnh: `docs/screenshots/thap_canh_trong.png`, `bang_giao_viec.png`.

## Dấu cấp trên công trình (2026-12-19)

**(2026-12-26) Đã bỏ dấu cấp theo ý chủ dự án:** cấp chỉ hiện ở bảng khi bấm vào công trình. Đoạn dưới là cách cũ.

Công trình có hình (Kho, nhà, trạm, tháp, Cửa hàng) từ cấp 2 có nền đá xám dưới chân, cấp 3 thêm viền vàng; mỗi cấp trên 1 thêm một viên thoi vàng giữa nền đá (`_draw_level_marks` trong `base_building.gd`). Chỉ là dấu vẽ bằng code, chưa phải hình riêng theo cấp (mảng 9). Ảnh: `docs/screenshots/cong_trinh_cap.png`.

**(2026-12-27) Đã bỏ luôn đồ trang trí theo cấp** (cờ, chậu lửa, thùng, bao, đèn, đai sắt) vì vẽ đè nên trông lạc lõng. Đoạn dưới là cách cũ.

(2026-12-21, giả định của Claude) Thêm **đồ trang trí theo cấp** vẽ bằng code (`_draw_level_props`), để nhìn là biết cấp: tháp canh cấp 2 có cờ đỏ trên nóc, cấp 3 cờ vàng và chậu lửa; Kho chứa cấp 2 hai thùng gỗ bên phải, cấp 3 thêm thùng chồng, thùng tròn bên trái và đèn lồng; Hàng rào cấp 2 hai đai sắt, cấp 3 thêm hàng gai sắt; trạm khai thác cấp 2 một bao hàng (chấm màu sản phẩm), cấp 3 thêm bao thứ hai và cột đèn. Nhà ở đã có hình riêng từng cấp; Cửa hàng giữ biển hiệu. Vẫn chờ hình vẽ tay/AI từng cấp. Ảnh `docs/screenshots/cong_trinh_theo_cap.png`, `cong_trinh_theo_cap_thap_kho.png`.

## Sửa công trình (đã làm 2026-12-20, chưa thử tay)

Giả định của Claude (chủ dự án giao tự làm): sửa bằng nguyên liệu thô trong túi, một lần là đầy máu.
- Đứng cạnh công trình bị hỏng (trong tầm như nâng cấp): thanh máu đỏ hiện trên công trình; giá sửa và nút Sửa ở bảng công trình (2026-12-22 bỏ chữ nhắc màu cam).
- Giá theo máu đã mất: mỗi 50 máu 1 gỗ, mỗi 100 máu 1 đá (làm tròn lên); hàng rào chỉ cần gỗ.
- Bấm F: đủ nguyên liệu thì sửa trước (ưu tiên hơn mở kho, giao việc, nâng cấp); thiếu thì F làm việc cũ. Đồ nhặt, điểm tài nguyên, bàn chế tạo ở gần vẫn được ưu tiên như trước.
- Đẩy lùi đột kích vẫn tự sửa đầy mọi công trình như cũ.
- Code: `base_manager.gd` (`get_repair_cost`, `repair_building`). Test `tests/test_building_repair.gd`.

## Bão hư hại nhẹ công trình (đã làm 2026-12-20, chưa thử tay)
Giả định của Claude. Code `weather.gd` (`damage_buildings`, `_storm_tick`, hằng `STORM_DAMAGE_*`), test `tests/test_storm_damage.gd`.
- Cứ 30 giây giờ game của cơn bão, mọi công trình đã xây (kể cả rào, tường, trạm) mất 2% máu tối đa; một cơn bão 150 giây trừ 4 lần = 8%. Không xuống dưới 50% máu tối đa nên bão không phá sập.
- Lần trừ đầu báo "Mưa gió làm hư hại nhẹ công trình trong Trại. Sửa bằng F khi tạnh." Sửa như cũ (mục Sửa công trình).
- Mốc tính từ giờ game: tải save giữa bão chỉ trừ các mốc chưa qua; máu công trình vẫn lưu như trước, không thêm dữ liệu save.

## Lịch trình ngày đêm ở trạm khai thác (đã làm 2026-12-20, chưa thử tay)

Giả định của Claude. Code `base_building.gd` (`is_resting`), test `tests/test_station_schedule.gd`.
- Ban đêm (theo `day_night.gd`, khoảng 62%–92% của ngày 12 phút) người làm ở trạm khai thác (NPC thuê và nhân vật gacha) nghỉ: trạm chỉ tự sinh theo cấp, chấm người làm vẽ tối.
- Kho trạm đầy vào ban đêm: không ai đi chở, trạm báo "Đêm: người làm nghỉ, sáng mai chở hàng."; rạng đông thì người chở xuất phát. Chuyến đang đi giữa đường khi trời tối vẫn đi nốt.
- Tháp canh không nghỉ (gác đêm). Không lưu gì thêm vào save (tính từ giờ game).
- (2026-12-20) Bão (`weather.gd`) cũng làm người làm trú mưa y như đêm; trạm báo "Bão: người làm trú mưa, tạnh mới chở hàng." (đêm thì vẫn báo đêm). Giả định của Claude.
- Chưa làm: dân làng có nhà riêng để "về nhà" (cần nhà ở có chỗ, nhu cầu ăn ngủ).

## Giếng nước (đã làm 2026-12-20, chưa thử tay, chưa xem bằng mắt)
Giả định của Claude (giá, con số chưa hỏi chủ dự án). Dữ liệu `data/buildings/well.tres`, code `base_manager.gd` (`use_well`, `well_cooldown_left`), hình vẽ bằng code `base_building.gd` (`_draw_well`), test `tests/test_well.gd`.
- Xây bằng G trong vòng Trại, ô nền 2×2, giá 8 Đá + 2 Ván gỗ; máu 250 như công trình thường; không nâng cấp (sửa được như mọi công trình).
- Đứng cạnh: "[F] Uống nước giếng (hồi 30% máu cả đội)"; F hồi 30% máu tối đa cho mọi người chưa gục trong đội (`PartyManager.heal_party`).
- Mỗi giếng chờ 120 giây giờ game mới uống lại; trong lúc chờ chữ nhắc "Giếng đang đầy lại: n giây". Lần uống lưu ở cờ `well_used_at` = {mã công trình: giờ WorldClock}, không đổi cấu trúc save.
- Ảnh `docs/screenshots/gieng_tuong_da.png`. Chưa làm: cổng, bếp, ruộng.

## Tường đá (đã làm 2026-12-20, chưa thử tay)
Giả định của Claude. Dữ liệu `data/buildings/stone_wall.tres`, hình vẽ bằng code `base_building.gd` (`_draw_stone_wall`), test `tests/test_stone_wall.gd`.
- Xây bằng G trong vòng Trại, ô nền 1×1 như rào (từ 2026-12-26), giá 1 Đá chế biến; 225 máu mỗi ô (rào 75); không nâng cấp.
- Là vật cản như hàng rào (`BaseBuilding.BARRIER_TYPES`): quái đột kích không nhắm tới, bị chặn đường thì phá tới khi sập; tường và rào xây nối sát nhau được.
- Sửa chỉ tốn đá (mỗi 100 máu 1 đá), không tốn gỗ.
- Ảnh `docs/screenshots/gieng_tuong_da.png`.

## Cổng (đã làm 2026-12-20, đã xem ảnh chụp, chưa thử tay)
Giả định của Claude. Dữ liệu `data/buildings/gate.tres`, code `base_building.gd` (`_draw_gate`, `_update_gate`), test `tests/test_gate.gd`.
- Xây bằng G trong vòng Trại, ô nền 2×1, giá 3 Ván gỗ + 1 Đá chế biến; 300 máu; không nâng cấp; sửa như công trình thường (gỗ + đá).
- Người chơi và dân làng (người chở hàng, thợ) đi xuyên qua, quái bị chặn: cổng nằm ở lớp va chạm 5 (giá trị 16, `BaseBuilding.GATE_COLLISION_LAYER`) thay vì lớp 1; người chơi và dân làng chỉ va lớp 1, `slime.gd` bật thêm lớp 5. Lưới đường A* của dân làng dò lớp 1 nên coi ô cổng là lối đi.
- (2026-12-27, chủ dự án) **Mọi công trình chỉ cản quái**, người đi xuyên qua (lớp va chạm 5); công trình nào che nhân vật thì mờ đi, kể cả rào, tường, cổng. Đòn bắn của người cũng bay qua. Tường đá vẽ mỏng còn 8 px. Bảng công trình (nhấp chuột) có nút **Phá bỏ**, bấm hai lần, trả 80% vật liệu như phím X trong chế độ xây.
- Là vật cản như rào (`BARRIER_TYPES`): quái đột kích không nhắm tới, bị chặn thì phá; nối sát rào/tường được.
- Hình: 2 cột đá, 2 cánh gỗ; người chơi hoặc dân làng đứng trong 26 px thì cánh gập mở (chỉ là hình), quái tới gần thì vẫn đóng.
- Ảnh `docs/screenshots/cong_dong.png`, `cong_mo.png`, `xay_dung_13_o.png` (bảng Xây dựng 13 ô vừa màn), chụp bằng `tools/capture_dec20d.gd`.

## Ruộng thảo dược (đã làm 2026-12-20, đã xem ảnh chụp, chưa thử tay)
Giả định của Claude. Dữ liệu `data/buildings/farm.tres`, code `base_manager.gd` (`use_farm`, `farm_progress`), hình `base_building.gd` (`_draw_farm`), test `tests/test_farm.gd`.
- Xây bằng G trong vòng Trại, ô nền 3×3, giá 4 Gỗ + 2 Ván gỗ; không nâng cấp; sửa như công trình thường.
- F khi trống: gieo 1 Thảo dược. Lớn trong 180 giây giờ game (cả đêm lẫn bão), chữ nhắc đếm ngược. Chín: F thu 4 Thảo dược (túi đầy thì không thu, ruộng giữ nguyên), ruộng trống lại. Thu hoạch tính như nhặt đồ cho nhiệm vụ thu thập (`EventBus.item_collected`).
- Hình: đất 3 luống, cọc gỗ 4 góc; mầm cao dần theo tiến độ, chín thì lá đậm có hoa đỏ.
- Lúc gieo lưu ở cờ `farm_planted_at` = {mã công trình: giờ WorldClock}, không đổi cấu trúc save; tải giữa chừng vẫn đúng tiến độ. Ruộng bị phá thì mục cờ cũ để lại (vô hại).
- Lời: 1 Thảo dược → 4 sau 3 phút; Dược viên (trạm) vẫn là cách lấy thảo dược không cần đứng gần.
- Ảnh `docs/screenshots/ruong.png`, `xay_dung_14_o.png` (`tools/capture_dec20h.gd`).

## Bếp (đã làm 2026-12-20, đã xem ảnh chụp, chưa thử tay)
Giả định của Claude. Dữ liệu `data/buildings/kitchen.tres`, code `base_manager.gd` (`cook_meal`, `get_worker_meal_bonus`), hình `base_building.gd` (`_draw_kitchen`), test `tests/test_kitchen.gd`.
- Xây bằng G trong vòng Trại, ô nền 3×3, giá 6 Đá + 4 Ván gỗ; không nâng cấp.
- F nấu một bữa cho thợ: 2 Thảo dược + 2 Gỗ (củi). Trong 360 giây giờ game (nửa ngày) phần người làm ở trạm khai thác (NPC thuê, nhân vật gacha đúng nghề) làm nhanh ×1,25; phần trạm tự sinh theo cấp không đổi; ban đêm/bão người làm vẫn nghỉ.
- Một bữa dùng chung cho cả Trại (xây nhiều bếp không cộng dồn); còn no thì không nấu tiếp, chữ nhắc đếm ngược "Thợ đang no".
- Đang có bữa: bếp đỏ lửa, khói bốc. Lưu ở cờ `meal_until` (giờ WorldClock hết no), không đổi cấu trúc save.
- Thợ đói (2026-12-20, giả định của Claude; `are_workers_hungry`, test `tests/test_worker_hunger.gd`): chỉ khi Trại đã có Bếp. Hết no quá 360 giây giờ game thì thợ đói, phần người làm ở trạm khai thác ×0,75; trạm có người báo "Thợ đói: làm chậm. Nấu bữa ở Bếp.", chữ nhắc ở Bếp "Thợ đói (làm chậm -25%)". Bếp đầu tiên xây xong tính như vừa ăn (đặt `meal_until` = bây giờ); Bếp thứ hai không. Chưa xây Bếp thì không ai đói để giữ nhịp chơi đầu game. Ban đêm/bão trạm nghỉ, đói không trừ thêm.
- Món ăn cho người chơi: Bánh mật hoa chế ở bàn chế tạo (`docs/KINH_TE.md`). Nhu cầu ngủ: xem "Chỗ ngủ" dưới.
- Bảng Xây dựng nay 15 ô (8 hàng): nút "Thoát xây dựng • G / Esc" dời lên hàng tiêu đề, bảng sát mép trên, ô cao tối thiểu 24 để vừa màn 640×360. Ảnh `docs/screenshots/bep_nguoi.png`, `bep_nau.png`, `xay_dung_15_o.png` (`tools/capture_dec20i.gd`; lần chụp đầu bảng tràn đáy, mất nút Thoát, đã sửa).

## Đơn đặt thợ (đã làm 2026-12-20, đã xem ảnh chụp, chưa thử tay)

Giả định của Claude. Ở bàn chế tạo, chọn món rồi bấm **Đặt thợ làm** (nút cạnh nút Chế tạo):
- Thợ rèn nhận vũ khí (mọi bậc) và Vàng khối; Dược sư nhận Bình hồi phục nhỏ, lớn và Bình mana. Món khác không có nút.
- Chỉ đặt được khi người nghề đó đang được giao việc ở căn cứ (như giảm quặng của Thợ rèn, vẫn áp dụng cho đơn).
- Nguyên liệu trả ngay lúc đặt: lấy trong các Kho chứa trước, thiếu thì lấy trong túi. Dòng nguyên liệu ghi "Có: túi (+kho)".
- Mỗi nghề tối đa 5 đơn, làm lần lượt, 60 giây giờ game mỗi món; thợ bị rút khỏi công trình thì đơn dừng, giao lại thì làm tiếp.
- Xong thì gửi vào Kho chứa đầu tiên còn chỗ; không có kho thì vào túi; cả hai đầy thì chờ.
- Dòng dưới thanh nút: "Thợ rèn: 1/5 đơn - đang làm ... (còn N giây)" kèm lý do khi không đặt được.
- Lưu trong save thợ, khóa `orders` (save cũ không có thì rỗng).
- Code: `worker_manager.gd` (`place_order`, `_tick_orders`), `base_manager.gd` (`count_in_storages`, `take_from_storages`, `deposit_to_any_storage`), `crafting_ui.gd`. Test `tests/test_worker_orders.gd`.
- Ảnh: `docs/screenshots/che_tao_dat_tho.png`, `che_tao_chua_co_tho.png` (`tools/capture_dec20k.gd`); lần đầu nút "Đặt thợ làm" chữ to, không kiểu, đã cho cùng cỡ nút Chế tạo, nền nâu vàng.

## Chỗ ngủ (đã làm 2026-12-20, chưa thử tay)

Giả định của Claude, làm tiếp nhu cầu của dân làng (sau Bếp/thợ đói).
- Mỗi cấp Nhà ở có 2 chỗ ngủ (cộng mọi Nhà ở). Người cần chỗ ngủ: NPC thuê và nhân vật gacha được giao việc ở trạm khai thác và tháp canh.
- Người làm nhiều hơn chỗ ngủ thì phần người làm ở trạm khai thác chỉ còn ×0,85 (nhân thêm với hệ số Bếp: no ×1,25, đói ×0,75); phần trạm tự sinh theo cấp giữ nguyên. Tháp canh vẫn bắn bình thường.
- Chữ nhắc ở Nhà ở thêm dòng "Chỗ ngủ: người/chỗ", thiếu thì ghi "thiếu, người làm chậm -15%". Trạm có người báo "Thiếu chỗ ngủ: làm chậm. Nâng hoặc xây Nhà ở." (đói cùng lúc thì "Thợ đói, thiếu chỗ ngủ: làm chậm.").
- Không đổi save (tính từ cấp Nhà ở và số người làm). Code: `base_manager.gd` (`get_bed_count`, `get_sleeper_count`, `get_worker_sleep_factor`), `base_building.gd` (`worker_count`, `get_production_rate`). Test `tests/test_sleep_beds.gd`.
- Chưa làm: dân làng đi về nhà ngủ thật ban đêm (đêm người làm vẫn chỉ nghỉ tại trạm).

## Thợ tối về Nhà ở ngủ (đã làm 2026-12-20, chưa thử tay, chưa xem bằng mắt)

Giả định của Claude, nối tiếp lịch trình ngày đêm.
- Ban đêm (`day_night.is_night`) nhân vật gacha được giao ở trạm khai thác ra khỏi trạm, đi bộ (hiện hình) về Nhà ở gần nhất, vào trong thì ẩn ("Đang ngủ ở Nhà ở."). Sáng ra đi bộ quay lại trạm làm tiếp.
- Lính canh vẫn gác tháp cả đêm. Chưa có Nhà ở thì nghỉ ngay trong trạm như trước. Bão không về nhà (trú tại trạm).
- Đang ngủ vẫn giữ việc giao; chỗ ngủ đếm theo người được giao (`count_assigned_to`), không theo người đang ở trong trạm. Đơn đặt thợ vẫn chạy ban đêm.
- NPC thuê không có thân nên không đi; người chở hàng vẫn chờ sáng như cũ.
- Không đổi save: tải lúc đêm thì thợ tự tìm đường về nhà.
- Code: `worker_manager.gd` (`_should_sleep`, `_nearest_house`, `is_sleeping`, nhánh `task_kind == "home"`). Test `tests/test_worker_sleep_home.gd`.

## Nghỉ ở đống lửa Trại (đã làm 2026-12-26, đã xem ảnh chụp, chủ dự án đã thử tay (27/12))

- Đứng cạnh đống lửa bấm F: chọn nghỉ tới tối hoặc tới sáng, giờ trong game trôi tới lúc đó (`scripts/camp_rest.gd`, node `CampRest`).
- Giới hạn **2 lượt trong mỗi 12 phút chơi thật**; giờ trôi khi nghỉ không làm hồi lượt. Bị quái đánh thức thì nghỉ tiếp tới mốc cũ không mất thêm lượt.
- Không nghỉ được khi chưa có Trại, đêm đầu, đang bị tấn công, sắp có đợt quái (30 giây), có quái trong 150 px.
- Trạm khai thác không làm thêm trong lúc nghỉ; cây, quặng, ruộng vẫn lớn theo giờ trong game.
- Lưu cờ `camp_rest` (`used`, `rested`, `goal`).

## Lưới, nền vuông, rào từng ô, phá bỏ (2026-12-26, chủ dự án duyệt)

- **Một lưới chung 16 px:** nền lẻ ô có tâm giữa ô, chẵn ô có tâm ở góc ô (`BaseBuilding.center_for`, `grid_for`). Nhà ở 4×4; Kho, Cửa hàng, trạm, Dược viên, Ruộng, Bếp 3×3; Giếng, Tháp canh 2×2; Rào, Tường 1×1; Cổng 2×1.
- **Rào, tường** tự nối theo ô bên cạnh (`links`, hình `fence_cells.png`, `stone_wall_cells.png`), không xoay, giữ chuột kéo để xây cả đường (`BaseManager.drag_build_to`). Giá xây, nâng cấp và máu mỗi ô bằng nửa khúc cũ.
- **Phá bỏ:** chế độ xây (G), bấm công trình để nhấc lên, X hoặc nút "Phá bỏ", bấm lần hai để phá. Trả 80% vật liệu xây và nâng cấp, không trả vàng; đồ trong Kho và kho trạm chuyển vào túi hoặc Kho khác, hết chỗ thì không cho phá.
- **Đất:** ô nền và 1 ô xung quanh thành đất, dùng đúng ô đất và viền cỏ của bãi Trại nên liền một mảng, nối vào đường mòn (`build_dirt.gd`, lớp `BuildSoil`); dời hoặc phá thì cỏ hiện lại. Không lưu trong save.
- **Sân** là vệt đất giẫm sẫm nhẹ, rải đá thô và cỏ, nằm gọn trong ô nền (`BaseBuilding.yard_art`; trừ rào, tường, cổng). Công trình mờ khi người chơi đứng sau hoặc đang xây.
- **Save:** phần căn cứ lên schema 3; save cũ tự tách rào, tường thành từng ô, công trình 3×3 giữ đáy nền cũ.
- Đo 2026-12-26: vòng Trại lúc đầu chứa được ít nhất 11 công trình nền mới (Nhà, 3 Kho, Cửa hàng, Bếp, 2 Ruộng, Giếng, 2 Tháp canh), chưa cần nới.
