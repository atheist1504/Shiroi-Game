# Kế hoạch phát triển Shiroi

Trang điều hướng của kế hoạch, **chưa triển khai** trừ khi ghi rõ. Trạng thái thực tế xem ở `PROJECT_STATUS.md`.

## Định hướng

Game offline: khám phá vùng đất sau khi nền văn minh bị xóa sổ, triệu hồi linh hồn và ký ức người xưa để cùng chiến đấu hoặc xây căn cứ sống sót, và dần tìm ra sự thật.

Vòng chơi mong muốn: khám phá và làm nhiệm vụ → tài nguyên, vàng, Tinh Vẫn → triệu hồi, chế tạo, nâng cấp → đội và căn cứ mạnh hơn → đi xa hơn.

## Lộ trình

Xếp theo thứ tự phụ thuộc, lớp sau dựa trên lớp trước.

1. **Nền:** thử tay trọn game, sửa lỗi, merge vào `main`.
2. **Khung cốt truyện:** thảm họa, người tạo Hệ thống, "The Lost Heir", phe phái, kết thúc. Chỉ chốt khung, lời thoại viết sau.
3. **Vòng tiến trình:** cấp độ → vũ khí → cửa hàng → nâng cấp công trình.
4. **Nhân vật:** kỹ năng riêng từng nhân vật gacha, cây kỹ năng nhân vật chính, combo khi đổi người, tên và hồ sơ thật.
5. **Khám phá:** quái và boss theo vùng, nhiệm vụ thế giới cho vũ khí, bản đồ nhỏ, thêm điểm khám phá.
6. **Cộng đồng căn cứ:** dân làng có nghề, lịch trình, nhu cầu; sản xuất, kho vận; tháp canh và rào phòng thủ; thợ rèn và dược sư chế tạo.
7. **Thế giới sống:** thế giới đổi theo thời gian, lựa chọn để lại hậu quả, quan hệ phe phái.
8. **Hoàn thiện:** hình ảnh, âm thanh, cân bằng, người ngoài chơi thử, bản phát hành.

## 12 mảng công việc

Tài liệu của một mảng chỉ được tạo khi bắt đầu làm mảng đó.

| # | Mảng | Tài liệu | Code chính |
|---|---|---|---|
| 1 | Cốt truyện, nhiệm vụ | `docs/COT_TRUYEN.md`, `docs/NHIEM_VU.md` | `narrative_ui.gd`, `quest_manager.gd` |
| 2 | Nhân vật | `docs/NHAN_VAT.md` | `party_manager.gd` |
| 3 | Kỹ năng, chiến đấu | `docs/KY_NANG.md` (chưa tạo) | `skill_component.gd`, `player.gd` |
| 4 | Gacha | `docs/GACHA.md` | `gacha_manager.gd`, `gacha_ui.gd` |
| 5 | Quái, boss | `docs/QUAI_BOSS.md` | `slime.gd` |
| 6 | Bản đồ, khám phá | `docs/BAN_DO.md` | `world_terrain.gd`, `map_zone.gd`, `region_gate.gd` |
| 7 | Tài nguyên, kinh tế | `docs/KINH_TE.md` | `inventory_manager.gd`, `crafting_manager.gd`, `resource_node.gd`, `wallet_manager.gd` |
| 8 | Căn cứ, NPC | `docs/CAN_CU.md` | `base_manager.gd`, `worker_manager.gd`, `npc_manager.gd`, `base_raid_manager.gd` |
| 9 | Mỹ thuật | `docs/MY_THUAT.md` (chưa tạo) | sprite, tileset |
| 10 | Âm thanh | `docs/AM_THANH.md` | `audio_manager.gd`, `tools/make_sfx.gd` |
| 11 | Giao diện | `docs/GIAO_DIEN.md` | `hud.gd` |
| 12 | Kỹ thuật | `docs/KY_THUAT.md` | `save_manager.gd`, `tests/` |

Cách làm:
- Mỗi phiên làm một mảng, chỉ đọc `PROJECT_STATUS.md`, trang này và tài liệu của mảng đó.
- Việc đụng nhiều mảng thì giao một mảng làm chính, ghi chú sang mảng kia.
- Mỗi lúc chỉ một phiên sửa code.
- Xong việc thì ghi tài liệu, commit, rồi mở phiên mới.

## Chức năng phát sinh từ cốt truyện

Mới dự kiến, trừ màn hướng dẫn đêm đầu (đã làm 2026-11-10, xem `docs/NHIEM_VU.md`; tầm nhìn đêm hiện chỉ là lớp tối cố định của đêm đầu, chưa có chu kỳ ngày đêm). Nội dung truyện xem `docs/COT_TRUYEN.md`.

| Chức năng | Mảng chính | Ghi chú sang |
|---|---|---|
| Kỹ năng phụ riêng của mỗi khu vực, dùng nút Q; đầu tiên là Lưu Ảnh (hồi máu) ở Rừng Nguyệt Ảnh — đã làm 2026-12-21, xem `docs/KY_NANG.md` | 3 | 6, 11 |
| Đài đá đón trăng ở Rừng Nguyệt Ảnh để nhận Lưu Ảnh — đã làm 2026-12-21, xem `docs/NHIEM_VU.md` | 6 | 1 |
| Điểm manh mối theo vùng: di tích, đồ vật, dân địa phương, bóng người đêm trăng — bóng người và người giữ đèn ở Rừng Nguyệt Ảnh đã làm 2026-12-21 | 6 | 1 |
| Màn hướng dẫn đêm đầu: sói con một đòn là chết để thử kỹ năng, hạ theo số lượng bằng đánh tay/E/R, rồi máu thường với 3 sói và sói đầu đàn làm boss (rớt răng nanh, hướng dẫn F nhặt lần đầu), chuyển cảnh trời sáng, thưởng 10 Tinh Vẫn; slime và Thủ Lĩnh Slime hiện có chuyển sang sau khi trời sáng | 1 | 3, 5, 11 |
| Khu vực bắt đầu có nền nhà, đường đá cũ dưới lớp cỏ, chỉ lộ rõ khi trời sáng | 6 | 9 |
| Cơ chế sáng tối theo thời gian; game bắt đầu vào buổi tối, đêm đầu chỉ thấy khu vực quanh mình, trời sáng tầm nhìn mở rộng | 6 | 1, 9, 12 |
| Bóng người chỉ hiện vào đêm trăng; đêm Kuro trong năm, khi rừng không có bóng (cần chu kỳ ngày đêm) — đã làm 2026-12-21 (đêm mỗi ngày thứ 7), xem `docs/BAN_DO.md` | 6 | 1, 12 |
| Quái canh giữ không rời chỗ ở đài đá — đã làm 2026-12-21, xem `docs/QUAI_BOSS.md` | 5 | 6 |
| Ký ức nhân vật gacha chỉ mở khi đưa họ tới đúng vùng liên quan | 2 | 6 |
| Sổ Sự Thật trong bảng nhiệm vụ — đã làm 2026-12-21, xem `docs/NHIEM_VU.md` | 1 | 11 |
| Chốt nhân vật gacha có thân xác, có thể "chết" không | 2 | 3 |

## Thêm việc để làm ở rìa bản đồ và núi băng (chủ dự án yêu cầu 2026-12-25; A, B, C đã làm; mục C4 làm 2026-12-26)

Lý do: rìa bản đồ và ba mỏ ít lý do để tới; phía bắc (núi băng) chưa có rương, quái, nhiệm vụ. Phân bố hiện tại: `docs/screenshots/phan_bo_noi_dung.png`. Phần thưởng, số lượng, tên là Claude đề xuất, chờ duyệt.

**A. Nhiệm vụ phụ ở mỏ** (mở sau `sys_01_arrival`, không cần chờ nhau)

| Nhiệm vụ | Mục tiêu | Thưởng đề xuất |
|---|---|---|
| Quặng Đỏ (Mỏ Sắt) | Thu 6 Quặng sắt | 80 vàng, 30 KN, 20 Tinh Vẫn |
| Kẻ Giữ Mỏ Vàng | Hạ Nhím Đá Chúa | 150 vàng, 60 KN, 50 Tinh Vẫn |

**B. Rương ven biển** (6 rương; đã dò: đi bộ tới được, trên cát, không vướng cây hay điểm thu thập)

| Chỗ | Vị trí |
|---|---|
| Bờ tây | (-56, 792) |
| Bờ nam, phía tây | (648, 1528) |
| Bờ nam, giữa | (1144, 1464) |
| Bờ nam, dưới Tàn Tích | (2056, 1496) |
| Bờ đông | (3336, 1000) |
| Mũi đông nam | (3192, 1480) |

Thưởng đề xuất: 100–150 vàng, 5–10 Tinh Vẫn và vỏ sò hoặc bình thuốc; càng xa Trại càng nhiều. Thêm vào `CHESTS` trong `treasure_chests.gd`; thành tựu và số đếm rương phải tính lại theo tổng mới.

**C. Núi băng phía bắc.** Trước khi làm, vùng này khóa bằng mây; người chơi bản phát hành không vào được (chỉ nút "Mở thế giới" ở F3 mở được, mà F3 đã tắt). Địa hình, vách, tài nguyên đã có sẵn: 40 cây, 40 thông, 6 sắt, 4 vàng, 3 đá, 2 Trường sinh thảo, 1 Tinh ngân.
1. Cách mở vùng trong game, lưu vào save. Đề xuất: mở khi hạ cả Nhím Đá Chúa lẫn xong Bản Ghi Trong Tàn Tích.
2. 5 rương: (168, -296), (56, -648), (1080, -776) đỉnh tuyết giữa, (3128, -712) đỉnh tuyết đông, (2936, -296).
3. Quái (chủ dự án chốt): sói tuyết rải rác (15 con), 1 boss sói trên đỉnh núi. Đã vẽ hình bằng code.
4. Thêm 4 điểm Tinh ngân, 3 điểm Trường sinh thảo (tổng 5 và 5). **Đã làm 2026-12-26.**
5. 2 nhiệm vụ: khám phá núi băng; hạ boss tuyết. Nội dung cốt truyện của vùng cần chủ dự án định hình.

Thứ tự đề xuất: A và B trước (nhỏ, dùng đồ có sẵn), C sau (việc lớn, sửa cách khóa vùng).

## Việc cụ thể theo lớp (dự kiến, thêm 2026-12-19)

Danh sách việc để chọn dần, **chưa làm** trừ khi ghi rõ. Số trong ngoặc là mảng chính. ★ là việc sát với đề tài đồ án (gacha, khám phá, căn cứ sinh tồn), nên làm trước. Con số, tên gọi do Claude đề xuất khi bắt đầu làm; phần dính lore phải hỏi chủ dự án trước.

### Lớp 3 — khép lại vòng tiến trình
- ★ Thử tay nâng cấp công trình, commit (8).
- Hình công trình đổi theo cấp cho Kho, tháp, rào, trạm (9, 8). — 2026-12-19: tạm có dấu cấp vẽ bằng code (nền đá, thoi vàng); 2026-12-21 thêm đồ trang trí theo cấp (cờ, thùng, đai sắt, bao hàng, đèn); còn hình riêng.
- Nâng cấp vũ khí bằng nguyên liệu + vàng, giới hạn theo cấp nhân vật (7, 3) — đã làm 2026-12-19 (rèn +1..+5), xem `docs/KINH_TE.md`.
- Cửa hàng: mỗi cấp Cửa hàng bày thêm món/giảm giá sâu hơn (7). — đã làm 2026-12-19, xem `docs/KINH_TE.md`.
- Cân bằng giá: bảng thu nhập vàng mỗi giờ chơi so với chi phí xây, nâng, thuê (7). — 2026-12-20: đã lập bảng (`docs/KINH_TE.md`); thấy Mỏ vàng cho quá nhiều vàng, đề xuất chỉnh sau khi chơi thử.

### Lớp 4 — Nhân vật
- ★ Cây kỹ năng nhân vật chính (3, 11) — đã làm 2026-12-19, mua bằng Tinh Vẫn, xem `docs/KY_NANG.md`.
- Combo khi đổi người: đổi nhân vật ngay sau khi dùng kỹ năng thì người vào sân ra đòn nối (3). — đã làm 2026-12-20 (trong 2 giây, chém quanh mình 1,5 × tấn công, hồi 5 giây), xem `docs/KY_NANG.md`.
- Hình hiệu ứng riêng cho từng kỹ năng (9, 3) — đã làm 2026-12-01 (khóa `fx`), xem `docs/KY_NANG.md`.
- Hình quái pixel art cho mọi loài hiện có (9, 5) — đã làm 2026-12-19 bằng code, xem `docs/QUAI_BOSS.md`.
- Hình 8 hướng cho 4 nhân vật gacha còn mượn hình Shiroi (9, 2) — chờ chủ dự án chốt tên, hồ sơ, ảnh.
- ★ Gacha (4) — đã làm 2026-12-19: mục tiêu 50/50, lịch sử, Tinh Hồn dư đổi Tinh Vẫn, đổi vàng; xem `docs/GACHA.md`.
- Độ thân thiết với từng nhân vật: tăng khi cùng đi, mở dòng hồ sơ (2). — 2026-12-20: phần cơ chế đã làm (5 cấp theo phút đi cùng đội, mỗi cấp +5 Tinh Vẫn), xem `docs/NHAN_VAT.md`; dòng hồ sơ chờ chủ dự án viết.
- Tên và hồ sơ thật cho nhân vật gacha (2) — cần chủ dự án định hình.

### Lớp 5 — Khám phá
- ★ Vùng đất phía nam: tài nguyên, quái, 2–3 nhiệm vụ (6, 5, 1). — 2026-12-19: vùng tây và đông đã có tài nguyên (từ bước vẽ bản đồ) và nay có quái riêng; còn nhiệm vụ (cần chủ dự án). Xem `docs/QUAI_BOSS.md`.
- ★ Mỗi vùng một loại quái riêng và một boss có đòn đặc trưng, rớt nguyên liệu hiếm (5). — 2026-12-19: tây/đông có loài riêng + 1 tinh anh rơi đồ hiếm, có đòn dậm đất báo trước; 2026-12-21 thêm Nấm phun, Dơi đêm, Nhím đá và boss mỏ Nhím Đá Chúa (lăn 3 lần liên tiếp), xem `docs/QUAI_BOSS.md`.
- Bản đồ nhỏ che theo chỗ đã đi (6, 11). — đã làm 2026-12-19, xem `docs/BAN_DO.md`.
- Điểm khám phá: rương ẩn, di tích, câu đố nhỏ (đẩy đá, công tắc) (6). — 2026-12-20: 6 rương ẩn (bản đồ M đánh dấu rương đã thấy/đã mở), xem `docs/BAN_DO.md`; câu đố 4 trụ đá phía tây Mỏ Vàng và câu đố đẩy đá phía tây bắc Trại (2026-12-20). 2026-12-21: 9 rương ẩn; 7 câu đố (thêm đẩy đá, trụ đá, phiến đá ở Tàn Tích và bếp lửa trong rừng), rương câu đố ẩn tới khi giải; đẩy đá bằng cách đi vào đá.
- Thư viện chiến thuật, phím H (6, 11; chủ dự án yêu cầu 2026-12-21): hướng dẫn giải đố, các loại nền đã đi qua, vật phẩm (cả vật phẩm nhiệm vụ), quái đã gặp kèm đòn đánh, nhân vật đã có, vũ khí; mục chưa gặp hiện "???". — đã làm 2026-12-21 (`scripts/tactics_library.gd`); Triệu hồi chuyển sang phím T. Còn có thể thêm: công trình, hệ nguyên tố và combo.
- Nhiệm vụ thế giới mở khóa vũ khí; bảng nhiệm vụ lặp lại hằng ngày (1, 7). — 2026-12-19: đã có 4 việc vặt hằng ngày (xem `docs/NHIEM_VU.md`); nhiệm vụ mở khóa vũ khí bậc Tinh Luyện đã làm 2026-12-21 (`docs/KINH_TE.md`).
- Điểm dịch chuyển nhanh giữa các vùng đã mở (6, 11). — 2026-12-19: 2 cột đá (tây nam, đông), xem `docs/BAN_DO.md`.
- Chu kỳ ngày đêm: quái đêm mạnh hơn, một số thứ chỉ hiện ban đêm (6, 12). — 2026-12-20: chu kỳ 12 phút, đêm tối + quái x1,25; nấm phát sáng chỉ hái được ban đêm, chế Bình hồi phục lớn (`docs/KINH_TE.md`). Xem `docs/BAN_DO.md`.

### Lớp 6 — Cộng đồng căn cứ
- ★ Áp lực đột kích tăng theo quy mô căn cứ (tổng cấp công trình), báo trước đợt tấn công (8, 5) — đã làm 2026-12-19, xem `docs/CAN_CU.md`.
- ★ NPC thuê có thân đi lại thật giữa trạm và Kho (8). — đã làm 2026-12-20 (người chở hàng đi bộ theo lưới đường), xem `docs/CAN_CU.md`.
- Dân làng có nhu cầu (ăn, ngủ): thiếu thì làm chậm; cần bếp và nhà ở đủ chỗ (8, 7). — 2026-12-20: Bếp cho thợ ăn để làm nhanh hơn; có Bếp mà lâu không nấu thì thợ đói, làm chậm ×0,75 (xem `docs/CAN_CU.md`); món ăn cho người chơi: Bánh mật hoa (`docs/KINH_TE.md`); chỗ ngủ: mỗi cấp Nhà ở 2 chỗ, thiếu thì người làm ×0,85 (2026-12-20).
- Lịch trình ngày đêm cho dân làng: ngày làm, tối về nhà (8). — 2026-12-20: đêm người làm ở trạm nghỉ, người chở hàng chờ sáng; thợ gacha đi bộ về Nhà ở ngủ, sáng quay lại (2026-12-20), xem `docs/CAN_CU.md`.
- Thợ rèn và Dược sư chế tạo tại căn cứ theo đơn đặt (8, 7). — đã làm 2026-12-20 (nút "Đặt thợ làm" ở bàn chế tạo, nguyên liệu từ Kho chứa rồi túi, 60 giây/món, xong vào Kho chứa), xem `docs/CAN_CU.md`.
- Công trình mới: bếp, ruộng, giếng, tường đá, cổng (8, 7). — 2026-12-20: Giếng nước (F hồi 30% máu cả đội, chờ 2 phút), Tường đá (450 máu, chặn quái như rào), Cổng (người và dân làng qua, quái bị chặn), Ruộng thảo dược (gieo 1, chờ 3 phút thu 4), Bếp (nấu bữa, thợ làm nhanh ×1,25 trong 6 phút); xem `docs/CAN_CU.md`.
- Sửa công trình bị hỏng bằng nguyên liệu (8). — đã làm 2026-12-20, xem `docs/CAN_CU.md`.

### Lớp 7 — Thế giới sống
- Thế giới tiếp tục chạy khi người chơi đi xa: trạm sinh, dân làm, đột kích xảy ra (12, 8). — 2026-12-20 rà lại: không có chỗ nào tắt xử lý theo khoảng cách; test `test_world_far.gd` đứng ở cột đá phía đông vẫn thấy trạm sinh hàng, đồng hồ chạy, đột kích tới và quái đi về Trại. Chưa mô phỏng lúc tắt game.
- Tài nguyên ngoài thế giới cạn dần nếu khai thác quá mức, hồi chậm (7, 6). — đã làm 2026-12-20 (mọc lại chậm dần tới x4), xem `docs/KINH_TE.md`.
- Sự kiện ngẫu nhiên: thương nhân lang thang, bão, đàn quái di cư (1, 6). — 2026-12-20: đã có thương nhân lang thang (`docs/KINH_TE.md`) và đàn quái di cư (`docs/QUAI_BOSS.md`); bão (mưa, mép tối, người và quái đi chậm 85%, người làm ở trạm trú mưa, công trình hư hại nhẹ tới tối đa còn 50% máu, tiếng mưa; `docs/BAN_DO.md`, `docs/CAN_CU.md`).
- Lựa chọn trong nhiệm vụ để lại hậu quả (NPC ở lại/rời đi, vùng đổi trạng thái) (1). — 2026-12-21: làm mẫu ở cuối chuỗi Rừng Nguyệt Ảnh (giữ hay tiễn các bóng), màn chữ có trang lựa chọn dùng lại được; xem `docs/NHIEM_VU.md`.
- Quan hệ phe phái (1) — chờ chốt lore.

### Lớp 8 — Hoàn thiện
- ★ Sửa lỗi xuất bản tự tắt sau 9 giây, có bản `.exe` chạy được (12). — 2026-12-20: xuất lại, chạy thử không còn tự tắt; xem `PROJECT_STATUS.md`.
- ★ Âm thanh: nhạc nền theo vùng, tiếng đánh, nhặt đồ, giao diện (10). — 2026-12-20: tổng hợp bằng code 11 tiếng + 2 nhạc (Trại/ngoài) + tiếng mưa khi bão (thêm 2026-12-20), chưa nghe thử; xem `docs/AM_THANH.md`.
- Font pixel tiếng Việt (11) — chủ dự án chọn.
- Đổi khung pixel cho các bảng mở bằng phím còn lại (11). — 2026-12-20 rà lại: mọi bảng mở bằng phím đã tông gỗ (`docs/GIAO_DIEN.md`); còn bảng debug F3 và thông báo lưu cũ của `save_manager.gd` (chỉ hiện khi không có NotificationManager), để nguyên.
- Cài đặt (11) — đã làm 2026-12-19: toàn màn hình, âm lượng, xem phím tắt; 2026-12-20: đổi 8 phím (đi, E, R, B, J), xem `docs/GIAO_DIEN.md`.
- Màn hướng dẫn ngắn cho các hệ thống chính (1, 11). — 2026-12-20: 10 gợi ý lần đầu, xem `docs/GIAO_DIEN.md`.
- Cân bằng toàn game, người ngoài chơi thử, ghi nhận phản hồi (12).
- Tài liệu báo cáo đồ án: sơ đồ kiến trúc, ảnh chụp, kết quả kiểm thử (12). — 2026-12-20: `docs/KY_THUAT.md` (autoload, cảnh chính, luồng lưu/tải, kiểm thử); bảng kết quả kiểm thử sinh tự động `docs/KET_QUA_KIEM_THU.md` (`tools/make_test_report.py`, 2026-12-20); 2026-12-21 chọn sơ bộ ảnh theo từng phần ở `docs/ANH_BAO_CAO.md`, chờ chủ dự án duyệt.

## Quyết định chung

- Hình ảnh thật: chủ dự án tự vẽ hoặc dùng AI; nếu dùng AI thì ghi rõ trong báo cáo.

## Còn cần chốt

- Ngày bảo vệ, yêu cầu của hội đồng, mẫu báo cáo.
- Cốt truyện: xem `docs/COT_TRUYEN.md`.
- Thiết kế chi tiết các lớp 4–8.
