# Nhiệm vụ

Mảng 1. Nội dung truyện xem `docs/COT_TRUYEN.md`. Những gì ở đây chưa làm trong game, trừ khi ghi rõ.

## Phân loại (đã chốt 2026-11-10)

| Loại | Nội dung |
|---|---|
| Chính tuyến | Tìm hiểu khu vực đang ở, dần hướng tới chân tướng thế giới |
| Phụ | Chuyện riêng của từng vùng đất |
| Vặt | Việc lặt vặt như chặt củi, giúp dân làng |

Bảng nhiệm vụ (J) hiện ba ô theo đúng ba loại này (đã làm 2026-11-10). Trong code: `quest_type` "main"/"system" vào Chính tuyến, "side" vào Phụ, "chore" vào Vặt.

## Quy tắc

- Nhiệm vụ mới phải thảo luận với chủ dự án trước khi thêm.
- Nhiệm vụ đã có thì không thêm trùng.

## Đã có trong game

6 nhiệm vụ Hệ thống, chưa phân loại và chưa đối chiếu với các nhiệm vụ dưới đây.

## Rừng Nguyệt Ảnh

### Chính tuyến (bản nháp, chờ duyệt)

Chưa đối chiếu với 6 nhiệm vụ đang có trong game. Hệ thống chỉ thông báo, không giải thích. Dân làng không thấy Hệ thống.

Mở đầu (đã chốt): **Sống sót đến sáng.** Nhiệm vụ đầu tiên, chỉ một dòng hiện giữa đêm tối.

Diễn biến đêm đầu (đã chốt). **Đã làm 2026-11-10** trong `scripts/first_night.gd`, nhiệm vụ `sys_00_first_night`, trừ nền nhà và đường đá dưới cỏ (mảng 6). Sói đang dùng hình slime đổi màu. "Dựng nơi trú ngụ" đã thêm (`sys_01b_shelter`): lấy 9 gỗ, xây Nhà ở (giá đổi thành 6 ván gỗ, bỏ đá). Thứ tự hiện tại: đêm đầu → Người Đến Sau (tới Thung Lũng, mở căn cứ) → Dựng nơi trú ngụ → Dựng Căn Cứ (kho), vì muốn xây phải đứng trong căn cứ.

- Một con sói con xuất hiện để người chơi thử di chuyển: Space lướt, chuột phải chạy.
- Để thử kỹ năng, sói con một đòn là chết. Người chơi lần lượt được hướng dẫn: đánh tay hạ 1 con, E (đâm xuyên theo đường thẳng) hạ 2 con, R (gom quái lại) hạ 3 con.
- Thử chiêu xong, máu quái dày lên như bình thường: 3 sói thường và sói đầu đàn (boss) kéo đến. Sói rớt răng nanh; lần đầu có đồ rơi, người chơi được hướng dẫn nhấn F để nhặt.
- Hạ xong, màn hình tắt tối và nhân vật chính độc thoại: "Cứ thế, đêm đầu tiên đã qua, và tôi vẫn còn sống."
- Suốt đêm người chơi chỉ thấy khu vực quanh mình; trời sáng tầm nhìn mới mở rộng ra xa.
- Cảnh sau trời sáng, Hệ thống hiện: "Hoàn thành nhiệm vụ. Nhận 10 Tinh Vẫn." Không một lời giải thích.
- Tầm nhìn mở ra, lộ những nền nhà và con đường đá dưới lớp cỏ: đêm qua người chơi đã chiến đấu giữa một thị trấn cũ.
- Slime và Thủ Lĩnh Slime đã có trong game chuyển sang xuất hiện sau khi trời sáng.
- Hệ thống giao việc tiếp theo: "Dựng nơi trú ngụ. Cần: gỗ." Người chơi nhặt gỗ về xây nhà ở, bắt đầu dựng căn cứ. Nếu 6 nhiệm vụ đang có đã gồm việc này thì dùng lại, không thêm trùng.

1. **Ánh sáng không có nguồn.** Hệ thống: "Tìm nơi ánh sáng không có nguồn." Đêm trăng, người chơi gặp bóng một người đang quét một cái sân không còn tồn tại. Bóng quét được vài nhát thì khựng lại, rồi lặp lại từ đầu.
2. **Người giữ đèn.** Hệ thống: "Hỏi người còn sống." Ở khu định cư ven rừng, người giữ đèn nói: "Rừng thì đêm nào cũng vào được. Trừ đêm Kuro." Hỏi Kuro là gì: "Là đêm Kuro. Bà ta đã kiêng, mẹ ta đã kiêng." Rồi nhíu mày: "Mà ngươi cứ nhìn vào khoảng không gật gù làm gì thế?"
3. **Ba cái bóng.** Hệ thống: "Quan sát. Số lượng: 3." Người chơi tìm ba bóng ở ba nơi: người bán hàng đang đưa tiền thối, đứa trẻ đang chạy, người học phép đang đọc dở một câu. Cả ba đều dừng khi việc còn dang dở.
4. **Đài đá đón trăng.** Hệ thống: "Đến nơi nó không rời đi." Một con quái không chịu rời đài đá, khác hẳn đám lang thang. Hạ nó xong, bóng một người hiện lên làm nghi thức chữa thương. Hệ thống: "Đã ghi nhận: Lưu Ảnh."
5. **Cùng một khoảnh khắc.** Hệ thống: "Đối chiếu." Dùng Lưu Ảnh trên đài, bóng của chính người chơi hiện ra bên cạnh các bóng cũ, và người chơi nhận ra chúng đều dừng ở cùng một nhịp. Hệ thống: "Thời điểm: không xác định. Đã lưu." Người giữ đèn, nếu được hỏi: "Đêm Kuro, trong rừng không có bóng nào. Ta cũng không biết vì sao."

Điều người chơi có sau chuỗi này: bóng người là dấu vết của cùng một khoảnh khắc, và Kuro là một đêm mà rừng tối hẳn. Chưa ai nói hai điều đó liên quan với nhau.

**Đã làm 2026-12-21** (`scripts/moon_forest.gd`, nút `MoonForest` trong `main.tscn`, nhiệm vụ `moon_01_light`…`moon_05_moment` trong `data/quests/quests.json`, test `tests/test_moon_forest.gd`). Giả định của Claude:
- Chuỗi mở khi xong "Dựng Căn Cứ" (`sys_02_build`), từng nhiệm vụ tự nhận, xong là tự trả (không cần J) rồi hiện màn chữ. Thưởng 30–60 KN và 30–60 Tinh Vẫn mỗi nhiệm vụ.
- Bóng người vẽ bằng code, xanh trăng, có quầng sáng, chỉ hiện ban đêm, lặp động tác rồi khựng: người quét sân (gần Trại, phía nam), người bán hàng (đông), đứa trẻ (tây nam), người học phép (nam). F để quan sát.
- Người giữ đèn đứng ven rừng phía tây Trại (cột đèn lồng), lúc nào cũng có; trước nhiệm vụ 2 chỉ nói câu đầu, sau chuỗi nói câu về đêm Kuro.
- Ba cái bóng: xem mỗi bóng một lần (cờ `moon_ghosts_seen`), xem lại không tính thêm.
- Đài đá đón trăng giữa rừng phía bắc; vòng khắc sáng lên ban đêm. Quái canh giữ (`altar_guardian`, slime to màu trăng, 320 máu, hình `assets/enemies/altar_guardian.png`) chỉ có lúc làm nhiệm vụ 4, không rời đài quá 120 px (người chơi ra xa thì nó quay về), không lưu vào save (tải lại thì tạo lại). Hạ nó: bóng người chữa thương hiện trên đài, nhận Lưu Ảnh.
- Nhiệm vụ 5: ban đêm đứng trên đài, bấm Q.
- **Lựa chọn có hậu quả** (thêm 2026-12-21, chủ dự án đồng ý làm, lời do Claude viết): sau màn chữ nhiệm vụ 5 là trang chọn "Các bóng vẫn đứng đó, chờ hết một nhịp không bao giờ hết." với 2 lựa chọn, bấm 1/2 hoặc nhấp (không bỏ qua bằng Space/Esc). Lỡ đóng màn chữ trước khi tới trang chọn thì ban đêm đứng trên đài bấm F "Quyết định về các bóng". Chọn một lần, không đổi lại; lưu ở cờ WorldState `moon_ghost_choice`.
  - **Để họ ở lại**: bóng vẫn hiện ban đêm, quan sát được như cũ.
  - **Tiễn họ đi**: màn chữ các bóng làm nốt việc dang dở rồi tan, "[HỆ THỐNG] Đã xóa: 4 bản ghi."; từ đó không còn bóng; Sổ Sự Thật thêm mục `released` (mục có `flag`/`flag_value` trong `truth_book.json`); người giữ đèn: "Mấy đêm nay rừng yên quá. Ta vẫn thắp đèn, chẳng để làm gì."
  - Màn chữ (`narrative_ui.gd`) nay hỗ trợ trang lựa chọn (khóa `choices`, tín hiệu `choice_made`), dùng lại được cho nhiệm vụ khác. Ảnh `docs/screenshots/nguyet_anh_lua_chon.png`.
- Đêm Kuro (thêm 2026-12-21, xem `docs/BAN_DO.md`): không có bóng người; ngày có đêm Kuro người giữ đèn nói "Đêm nay là đêm Kuro. Đừng vào rừng." (câu của Claude).

### Phụ

- (2026-12-21, không dính lore) **Lửa Rèn Tinh Luyện**: hạ Slime Rêu Tinh Anh và Slime Đá Tinh Anh để mở khóa rèn vũ khí bậc 3. Chi tiết `docs/KINH_TE.md`.

### Vặt

(2026-12-19, Claude đặt, không dính cốt truyện) 4 việc vặt hằng ngày, mở sau "Dựng Căn Cứ" (`requires: sys_02_build`), nhận/trả ở bảng J:

| Mã | Việc | Thưởng |
|---|---|---|
| `chore_daily_slime` | Hạ 5 slime | 40 vàng, 10 KN |
| `chore_daily_moss` | Hạ 4 Slime rêu (bờ biển tây nam) | 70 vàng, 10 KN |
| `chore_daily_rock` | Hạ 4 Slime đá (phía đông) | 90 vàng, 10 KN |
| `chore_daily_wood` | Nộp 15 Gỗ (trừ khỏi túi khi trả) | 50 vàng, 10 KN |

- `"repeat": "daily"`: sang ngày mới (lịch máy, cùng cách tính với cửa hàng) thì việc đã trả mở lại với tiến độ 0; việc đang làm dở giữ tiến độ. Ngày lưu trong save (`daily_day`); save cũ không có thì tính là hôm nay.
- Thưởng mới `gold` (vàng). Mục tiêu `collect_item` có `"consume": true` là nộp đồ: lúc nhận tính luôn đồ đang có, lúc trả phải có đủ trong túi và bị trừ.
- Save cũ đã qua nhiệm vụ đứng trước (vd. đã xây Kho) mà chưa biết nhiệm vụ mới thì nhiệm vụ mới mở luôn.
- Ảnh: `docs/screenshots/viec_vat_hang_ngay.png`.

## Sổ Sự Thật (đã làm 2026-12-21, đã xem ảnh chụp, chưa thử tay)

Tính năng đề xuất trong `docs/COT_TRUYEN.md`. Nút "SỔ SỰ THẬT (n mảnh)" cuối cột trái bảng nhiệm vụ (J); bấm thì cột phải liệt kê các mảnh đã có và "Câu hỏi còn bỏ ngỏ". Chọn lại một nhiệm vụ thì về chi tiết nhiệm vụ.
- Dữ liệu `data/story/truth_book.json`: mỗi mục `after_quest` (mở khi nhiệm vụ đó xong), `fact`, `question` (để trống nếu không có). Không đổi save.
- 7 mục hiện có: thị trấn cũ (đêm đầu), tên Shiroi Arika (Bản Ghi Trong Tàn Tích), và 5 mục theo chuỗi Rừng Nguyệt Ảnh. **Câu chữ do Claude viết** chỉ từ phần đã chốt/đã duyệt, không thêm lore; chủ dự án sửa thẳng trong file.
- Xong nhiệm vụ có mục thì báo "Sổ Sự Thật: thêm một mảnh (J)."
- Code `scripts/quest_journal.gd` (`show_truth_book`, `get_unlocked_truths`). Test `tests/test_truth_book.gd`. Ảnh `docs/screenshots/so_su_that.png`.

## Sửa nhiệm vụ (dữ liệu riêng, 2026-11-17)

Nội dung nhiệm vụ nằm ở **`data/quests/quests.json`**, không còn viết trong code. Sửa, thêm, bớt nhiệm vụ chỉ cần sửa file này (mở bằng trình soạn thảo bất kỳ, lưu dạng UTF-8), rồi chạy lại game. `scripts/quest_manager.gd` chỉ còn phần đọc file và luật chạy nhiệm vụ.

Mỗi nhiệm vụ là một mục trong `"quests"`, theo thứ tự hiện trong bảng nhiệm vụ:

| Trường | Ý nghĩa |
|---|---|
| `id` | Mã nhiệm vụ, không trùng, không dấu (vd. `sys_02_build`). Save lưu theo mã này, nên đổi mã thì save cũ mất tiến độ nhiệm vụ đó |
| `title`, `description` | Tên và mô tả hiện trong bảng nhiệm vụ |
| `quest_type` | `main` (Chính), `side` (Phụ), `system` (Hệ thống, xếp vào Chính); loại khác vào Vặt |
| `auto_available` | `true`: có sẵn từ đầu game |
| `requires` | Mã nhiệm vụ phải xong trước thì nhiệm vụ này mới mở |
| `auto_activate` | `true`: mở là tự nhận, không cần bấm nhận |
| `objectives` | Danh sách mục tiêu (bảng dưới) |
| `repeat` | `"daily"`: việc lặp lại mỗi ngày (xem mục Vặt) |
| `rewards` | `gold` (vàng), `tinh_van` (Tinh Vẫn), `xp` (kinh nghiệm, `docs/KY_NANG.md`), `flags` (cờ thế giới, vd. `{"base_unlocked_hope_valley_base": true}` mở Trại), `unlock_regions` (mở khu), `ledger` (dòng ghi sổ thưởng) |

Mục tiêu:

| Trường | Ý nghĩa |
|---|---|
| `id` | Mã mục tiêu trong nhiệm vụ |
| `description` | Chữ hiện trong bảng |
| `type` | Một trong: `defeat_enemy` (hạ quái `target_id`, vd. `slime`, `wolf`), `discover_region` (tới khu `target_id`), `collect_item` (nhặt/khai thác vật phẩm `target_id`, vd. `wood`), `build_building` (xây công trình `target_id`, vd. `house`, `storage`), `gacha_pull` (triệu hồi), `repel_raid` (đẩy lùi đột kích), `first_night` (màn đêm đầu tự báo) |
| `target_id`, `region_id` | Mã đối tượng; `region_id` chỉ dùng cho `defeat_enemy` |
| `required_amount` | Số lần cần |
| `stage_tinh_van` | Thưởng Tinh Vẫn theo mốc, vd. `{"1": 10, "2": 10}` |

Kiểm tra khi đọc: nhiệm vụ thiếu `id`/`objectives` hoặc có mục tiêu sai `type` thì bị bỏ qua và báo lỗi trong log, các nhiệm vụ khác vẫn chạy; `requires` trỏ tới mã không có thì báo lỗi. Sửa xong nên chạy `powershell -ExecutionPolicy Bypass -File tests\run_tests.ps1 -Filter quest` để kiểm tra. File được đóng gói khi xuất bản (`export_presets.cfg` `include_filter="data/*.json"`).
