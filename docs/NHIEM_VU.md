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

## Đề xuất: 6 nhiệm vụ hướng dẫn (2026-12-25, CHỜ DUYỆT, chưa làm trong game)

**Chủ dự án 25/12:** phần xây căn cứ chuyển sang mục Thành tựu riêng, tức nhiệm vụ 2, 5, 6 không làm dạng nhiệm vụ. Còn 1, 3, 4 chờ duyệt.

Lý do: giảng viên góp ý nên giới thiệu từng hệ thống qua nhiệm vụ. Các hệ thống dưới đây mới chỉ có gợi ý chữ.

Cách chạy chung: nằm ở ô **Phụ**, tự nhận khi mở, trả bằng J như nhiệm vụ khác, **không chặn cốt truyện chính**. Việc đã làm từ trước được tính luôn. Mỗi nhiệm vụ thưởng thêm 20 KN.

| # | Tên | Mở khi | Mục tiêu | Lời nhiệm vụ | Thưởng |
|---|---|---|---|---|---|
| 1 | Mạnh Hơn Hôm Qua | xong Dựng Nơi Trú Ngụ | Dùng 1 Bình kinh nghiệm (C); mở 1 ô Cây kỹ năng | "Sức mạnh không tự đến. Nhấn C." | 10 Tinh Vẫn |
| 2 | Mái Nhà Rộng Hơn | xong Dựng Căn Cứ | Nâng Nhà ở lên cấp 2 | "Trại còn hẹp. Đứng cạnh Nhà ở, nhấn F." | 20 Tinh Vẫn, 50 vàng |
| 3 | Người Đồng Hành | có nhân vật triệu hồi đầu tiên | Xếp 1 nhân vật vào đội (P); đổi người ra sân 1 lần (1/2/3) | "Ngươi không còn một mình. Nhấn P." | 20 Tinh Vẫn, 1 Bình kinh nghiệm |
| 4 | Lưỡi Kiếm Đầu Tiên | xong Khảo Sát Vùng Đất | Rèn 1 vũ khí ở bàn chế tạo; trang bị vũ khí (C) | "Mỏ Sắt đã lộ. Hãy rèn." | 15 Tinh Vẫn, 1 Bình hồi phục nhỏ |
| 5 | Trại Không Ngủ | xong Khảo Sát Vùng Đất | Xây Trại gỗ trong Khu Rừng; thuê 1 người làm (F) | "Có những việc không cần tự tay làm." | 20 Tinh Vẫn, 1 Bình kinh nghiệm |
| 6 | Chuyến Hàng Đầu | xong Trại Không Ngủ | Xây Cửa hàng; bán 1 món; mua 1 món | "Thứ thừa ở đây là thứ thiếu ở nơi khác." | 15 Tinh Vẫn, 60 vàng |

Chi phí người chơi phải bỏ ra, lấy từ mã hiện tại:

- 1: ô kỹ năng đầu 5 Tinh Vẫn; bình đã có sẵn từ các nhiệm vụ trước.
- 2: 10 Ván gỗ, 4 Đá chế biến. 50 vàng thưởng vừa đủ thuê người ở nhiệm vụ 5.
- 4: kiếm bậc 1 cần 5 quặng sắt, 3 gỗ. Nhân vật chính chỉ dùng được kiếm.
- 5: 4 Ván gỗ, 2 Đá chế biến, 50 vàng.
- 6: 6 Ván gỗ, 4 Đá chế biến.

Ảnh hưởng cân bằng: thêm 100 Tinh Vẫn (10 lượt quay) và 110 vàng. Các nhiệm vụ làm một lần hiện cho tổng 940 Tinh Vẫn, nên tăng khoảng 11%.

Vì sao nhiệm vụ 3 mở theo nhân vật: khi tới nhiệm vụ Triệu Hồi, người chơi mới nhận 140 Tinh Vẫn từ nhiệm vụ, đủ 14 lượt; với tỉ lệ 2% thì khoảng 75% người chơi chưa có nhân vật nào. Mở ngay sau Triệu Hồi thì nhiều người bị kẹt.

Khi làm cần thêm loại mục tiêu mới trong `quest_manager.gd` (dùng bình, mở ô kỹ năng, nâng công trình, xếp đội, đổi người, rèn, trang bị, thuê, bán, mua) và cho save cũ nhận được nhiệm vụ mới. Số nhiệm vụ tăng từ 20 lên 26, phải sửa trong báo cáo.

## Mục Thành tựu: chức năng (duyệt và đã làm vào game 2026-12-25: `scripts/achievements.gd`, bảng J)

Chủ dự án yêu cầu mục riêng gồm khám phá bản đồ, xây căn cứ, săn quái lần đầu, nhặt thảo dược, khai thác quặng. Gợi ý chức năng của Claude:

- Chỗ đặt: ô "Thành tựu" trong bảng Nhiệm vụ (J). Bảng Hệ thống đã kín 12 ô.
- Thanh tiến độ và ba mốc (Đồng, Bạc, Vàng) cho loại đếm số; loại "lần đầu" chỉ một mốc.
- Thông báo khi đạt; bấm nhận thưởng trong bảng, có nút nhận tất cả.
- Thành tựu ẩn "???" cho boss và cốt truyện.
- Lưu bằng cờ WorldState, không đổi cấu trúc save. Save cũ: tính lại được khu đã tới, rương, câu đố, công trình đang có; số quái, thảo dược, quặng đếm từ đầu.
- Đào quặng vàng hiện đổi thẳng ra vàng và không báo `item_collected`, nên cần thêm tín hiệu để đếm.

## Danh sách thành tựu chi tiết (2026-12-25, đã duyệt, đã làm; dữ liệu ở `data/achievements/achievements.json`)

Tên và lời do Claude đề xuất. Mốc tách bằng dấu "/" theo thứ tự Đồng, Bạc, Vàng. "Ẩn" nghĩa là tên hiện "???" tới khi đạt, còn cách làm và thưởng vẫn hiện. "Save cũ" nghĩa là file lưu cũ được tính lại; không có dấu thì đếm từ khi có chức năng.

### Khám phá (4)

| Tên | Việc cần làm | Mốc | Thưởng | Ẩn | Save cũ |
|---|---|---|---|---|---|
| Người Vẽ Bản Đồ | Tới các khu có tên (Trại, Khu Rừng, Mỏ Đá, Mỏ Sắt, Mỏ Vàng, Tàn Tích) | 2 / 4 / 6 khu | 5 Tinh Vẫn / 7 Tinh Vẫn / 10 Tinh Vẫn |  | ✓ |
| Thợ Săn Rương | Mở rương rải trên bản đồ | 1 / 8 / 20 rương | 5 Tinh Vẫn / 7 Tinh Vẫn / 10 Tinh Vẫn |  | ✓ |
| Kẻ Giải Đố | Giải câu đố ngoài trời | 1 / 4 / 7 câu đố | 5 Tinh Vẫn / 7 Tinh Vẫn / 10 Tinh Vẫn |  | ✓ |
| Tiếng Vọng Tàn Tích | Tìm ra bản ghi cổ | 1 lần | 10 Tinh Vẫn | ✓ | ✓ |

### Xây căn cứ (8)

| Tên | Việc cần làm | Mốc | Thưởng | Ẩn | Save cũ |
|---|---|---|---|---|---|
| Mái Nhà Đầu Tiên | Xây Nhà ở | 1 căn | 5 Tinh Vẫn |  | ✓ |
| Trại Lớn Dần | Nâng Nhà ở | cấp 2 / cấp 3 | 7 Tinh Vẫn / 10 Tinh Vẫn |  | ✓ |
| Guồng Quay | Có các loại trạm khai thác khác nhau (Trại gỗ, Mỏ đá, Mỏ sắt, Mỏ vàng, Dược viên) | 1 / 3 / 5 loại | 5 Tinh Vẫn / 7 Tinh Vẫn / 10 Tinh Vẫn |  | ✓ |
| Người Làm Đầu Tiên | Thuê một người ở trạm hoặc tháp | 1 người | 5 Tinh Vẫn |  | ✓ |
| Chuyến Hàng Đầu | Bán 1 món và mua 1 món ở Cửa hàng | 1 lần mỗi việc | 5 Tinh Vẫn |  |  |
| Kiến Trúc Sư | Xây các loại công trình khác nhau | 5 / 10 / 15 loại | 5 Tinh Vẫn / 7 Tinh Vẫn / 10 Tinh Vẫn |  | ✓ |
| Vững Như Đá | Nâng một công trình (trừ Nhà ở) lên cấp 3 | 1 công trình | 10 Tinh Vẫn |  | ✓ |
| Người Giữ Trại | Đẩy lùi đợt quái đột kích | 1 / 5 / 15 đợt | 5 Tinh Vẫn / 7 Tinh Vẫn / 10 Tinh Vẫn |  | ✓ |

### Săn quái (12)

| Tên | Việc cần làm | Mốc | Thưởng | Ẩn | Save cũ |
|---|---|---|---|---|---|
| Lần Đầu: Slime | Hạ Slime lần đầu | 1 con | 5 Tinh Vẫn |  |  |
| Lần Đầu: Slime rêu | Hạ Slime rêu lần đầu | 1 con | 5 Tinh Vẫn |  |  |
| Lần Đầu: Slime đá | Hạ Slime đá lần đầu | 1 con | 5 Tinh Vẫn |  |  |
| Lần Đầu: Nấm phun | Hạ Nấm phun lần đầu | 1 con | 5 Tinh Vẫn |  |  |
| Lần Đầu: Dơi đêm | Hạ Dơi đêm lần đầu | 1 con | 5 Tinh Vẫn |  |  |
| Lần Đầu: Nhím đá | Hạ Nhím đá lần đầu | 1 con | 5 Tinh Vẫn |  |  |
| Lần Đầu: Slime Rêu Tinh Anh | Hạ Slime Rêu Tinh Anh lần đầu | 1 con | 7 Tinh Vẫn |  |  |
| Lần Đầu: Slime Đá Tinh Anh | Hạ Slime Đá Tinh Anh lần đầu | 1 con | 7 Tinh Vẫn |  |  |
| Phế Truất | Hạ Thủ Lĩnh Slime | 1 con | 10 Tinh Vẫn | ✓ | ✓ |
| Đá Cũng Vỡ | Hạ Nhím Đá Chúa | 1 con | 10 Tinh Vẫn | ✓ |  |
| Kẻ Không Rời Đi | Hạ Kẻ Canh Đài Đá | 1 con | 10 Tinh Vẫn | ✓ | ✓ |
| Thợ Săn | Hạ quái bất kỳ | 50 / 200 / 500 con | 5 Tinh Vẫn / 7 Tinh Vẫn / 10 Tinh Vẫn |  |  |

### Thảo dược (3)

| Tên | Việc cần làm | Mốc | Thưởng | Ẩn | Save cũ |
|---|---|---|---|---|---|
| Tay Hái Thuốc | Tự tay nhặt Thảo dược hoặc thu ở Ruộng | 10 / 50 / 150 | 5 Tinh Vẫn / 7 Tinh Vẫn / 10 Tinh Vẫn |  |  |
| Ánh Sáng Dưới Chân | Hái Nấm phát sáng ban đêm | 2 / 20 | 5 Tinh Vẫn / 7 Tinh Vẫn |  |  |
| Mùa Đầu Tiên | Thu hoạch một Ruộng | 1 lần | 5 Tinh Vẫn |  |  |

### Khai thác (4)

| Tên | Việc cần làm | Mốc | Thưởng | Ẩn | Save cũ |
|---|---|---|---|---|---|
| Nhát Cuốc Đầu Tiên | Đào quặng sắt hoặc quặng vàng | 1 lần | 5 Tinh Vẫn |  |  |
| Phá Đá | Tự tay đập Đá | 30 / 100 / 250 | 5 Tinh Vẫn / 7 Tinh Vẫn / 10 Tinh Vẫn |  |  |
| Mạch Sắt | Tự tay đào Quặng sắt | 20 / 60 / 150 | 5 Tinh Vẫn / 7 Tinh Vẫn / 10 Tinh Vẫn |  |  |
| Mạch Vàng | Tự tay đào Quặng vàng | 10 / 30 / 80 | 5 Tinh Vẫn / 7 Tinh Vẫn / 10 Tinh Vẫn |  |  |

### Nhân vật (6)

| Tên | Việc cần làm | Mốc | Thưởng | Ẩn | Save cũ |
|---|---|---|---|---|---|
| Không Còn Một Mình | Sở hữu nhân vật triệu hồi | 1 / 3 / 5 người | 5 Tinh Vẫn / 7 Tinh Vẫn / 10 Tinh Vẫn |  | ✓ |
| Trưởng Thành | Một nhân vật đạt cấp | 5 / 10 / 20 | 5 Tinh Vẫn / 7 Tinh Vẫn / 10 Tinh Vẫn |  | ✓ |
| Tiếng Búa Đầu Tiên | Rèn một vũ khí | 1 món | 5 Tinh Vẫn |  |  |
| Lửa Tinh Luyện | Rèn một vũ khí bậc 3 | 1 món | 10 Tinh Vẫn |  |  |
| Hai Nguyên Tố | Kích hoạt một phản ứng phối hợp khi đổi người | 1 lần | 5 Tinh Vẫn |  |  |
| Cùng Một Nhịp | Chọn số phận của các bóng ở Rừng Nguyệt Ảnh | 1 lần, chọn bên nào cũng được | 10 Tinh Vẫn | ✓ | ✓ |

### Cân bằng và lưu ý

- Tổng: 37 thành tựu, 65 mốc, 5 thành tựu ẩn. Thưởng 464 Tinh Vẫn (46 lượt quay, bằng khoảng 49% tổng nhiệm vụ một lần hiện có).
- Chủ dự án 25/12 đổi thưởng từ vàng sang 5–10 Tinh Vẫn theo độ khó: Đồng và việc làm một lần 5, Bạc 7, Vàng và boss 10. Triệu hồi vì vậy dễ hơn bản đầu (210 Tinh Vẫn).
- Mốc khai thác tính theo số điểm trên bản đồ: một vòng đào hết được 18 quặng sắt, 10 quặng vàng, 18 đá. Hàng do trạm sinh ra không tính.
- Sói và Sói đầu đàn không có thành tựu, vì chỉ xuất hiện trong đêm đầu.
- Kẻ Canh Đài Đá trong save cũ tính theo nhiệm vụ Đài Đá Đón Trăng đã xong; Thủ Lĩnh Slime tính theo danh sách boss đã hạ.

## Rừng Nguyệt Ảnh

### Chính tuyến (bản nháp, chờ duyệt)

Chưa đối chiếu với 6 nhiệm vụ đang có trong game. Hệ thống chỉ thông báo, không giải thích. Dân làng không thấy Hệ thống.

Mở đầu (đã chốt): **Sống sót đến sáng.** Nhiệm vụ đầu tiên, chỉ một dòng hiện giữa đêm tối.

Diễn biến đêm đầu (đã chốt). **Đã làm 2026-11-10** trong `scripts/first_night.gd`, nhiệm vụ `sys_00_first_night`. Sói đang dùng hình slime đổi màu. "Dựng nơi trú ngụ" đã thêm (`sys_01b_shelter`): lấy 9 gỗ, xây Nhà ở (giá đổi thành 6 ván gỗ, bỏ đá). Thứ tự hiện tại: đêm đầu → Người Đến Sau (tới Thung Lũng, mở căn cứ) → Dựng nơi trú ngụ → Dựng Căn Cứ (kho), vì muốn xây phải đứng trong căn cứ.

- Một con sói con xuất hiện để người chơi thử di chuyển: Space lướt, chuột phải chạy.
- Để thử kỹ năng, sói con một đòn là chết. Người chơi lần lượt được hướng dẫn: đánh tay hạ 1 con, E (đâm xuyên theo đường thẳng) hạ 2 con, R (gom quái lại) hạ 3 con.
- Thử chiêu xong, máu quái dày lên như bình thường: 3 sói thường và sói đầu đàn (boss) kéo đến. Sói rớt răng nanh; lần đầu có đồ rơi, người chơi được hướng dẫn nhấn F để nhặt.
- Hạ xong, màn hình tắt tối và nhân vật chính độc thoại: "Cứ thế, đêm đầu tiên đã qua, và tôi vẫn còn sống."
- Suốt đêm người chơi chỉ thấy khu vực quanh mình; trời sáng tầm nhìn mới mở rộng ra xa.
- Cảnh sau trời sáng, Hệ thống hiện: "Hoàn thành nhiệm vụ. Nhận 10 Tinh Vẫn." Không một lời giải thích.
- Tầm nhìn mở ra, thấy rõ chỗ đứng đêm qua là một khu trại cũ: bãi đất trống, đống lửa còn cháy, bàn chế tạo, không có ai. (Đổi 2026-12-27 theo chủ dự án; trước là thị trấn cũ dưới lớp cỏ. Không vẽ nền nhà, đường đá.)
- Slime và Thủ Lĩnh Slime đã có trong game chuyển sang xuất hiện sau khi trời sáng.
- Hệ thống giao việc tiếp theo: "Dựng nơi trú ngụ. Cần: gỗ." Người chơi nhặt gỗ về xây nhà ở, bắt đầu dựng căn cứ. Nếu 6 nhiệm vụ đang có đã gồm việc này thì dùng lại, không thêm trùng.

1. **Ánh sáng không có nguồn.** Hệ thống: "Tìm nơi ánh sáng không có nguồn." Đêm trăng, người chơi gặp bóng một người đang quét một cái sân không còn tồn tại. Bóng quét được vài nhát thì khựng lại, rồi lặp lại từ đầu.
2. **Người giữ đèn.** Hệ thống: "Hỏi người còn sống." Ở khu định cư ven rừng, người giữ đèn nói: "Rừng thì đêm nào cũng vào được. Trừ đêm Kuro." Hỏi Kuro là gì: "Là đêm Kuro. Bà ta đã kiêng, mẹ ta đã kiêng." Rồi nhíu mày: "Mà ngươi cứ nhìn vào khoảng không gật gù làm gì thế?"
3. **Ba cái bóng.** Hệ thống: "Quan sát. Số lượng: 3." Người chơi tìm ba bóng ở ba nơi: người bán hàng đang đưa tiền thối, đứa trẻ đang chạy, người học phép đang đọc dở một câu. Cả ba đều dừng khi việc còn dang dở.
4. **Đài đá đón trăng.** Hệ thống: "Đến nơi nó không rời đi." Một con quái không chịu rời đài đá, khác hẳn đám lang thang. Hạ nó xong, bóng một người hiện lên làm nghi thức chữa thương. Hệ thống: "Đã ghi nhận: Lưu Ảnh."
5. **Cùng một khoảnh khắc.** Hệ thống: "Đối chiếu." Dùng Lưu Ảnh trên đài, bóng của chính người chơi hiện ra bên cạnh các bóng cũ, và người chơi nhận ra chúng đều dừng ở cùng một nhịp. Hệ thống: "Thời điểm: không xác định. Đã lưu." Người giữ đèn, nếu được hỏi: "Đêm Kuro, trong rừng không có bóng nào. Ta cũng không biết vì sao."

Điều người chơi có sau chuỗi này: bóng người là dấu vết của cùng một khoảnh khắc, và Kuro là một đêm mà rừng tối hẳn. Chưa ai nói hai điều đó liên quan với nhau.

**Đã làm 2026-12-21** (`scripts/moon_forest.gd`, nút `MoonForest` trong `main.tscn`, nhiệm vụ `moon_01_light`…`moon_05_moment` trong `data/quests/quests.json`, test `tests/test_moon_forest.gd`). Giả định của Claude:
- Chuỗi mở khi có Trại (`sys_01_arrival`, đổi 2026-12-25), từng nhiệm vụ tự nhận, xong là tự trả (không cần J) rồi hiện màn chữ. Thưởng 30–60 KN và 40 / 40 / 60 / 70 / 100 Tinh Vẫn (tăng 2026-12-26).
- Bóng người vẽ bằng code, xanh trăng, có quầng sáng, chỉ hiện ban đêm, lặp động tác rồi khựng: người quét sân (gần Trại, phía nam), người bán hàng (đông), đứa trẻ (tây nam), người học phép (nam). F để quan sát.
- Người giữ đèn đứng ven rừng phía tây Trại (cột đèn lồng), lúc nào cũng có. (2026-12-26) Chưa tới lượt thì người giữ đèn, bóng người và đài đá **không bấm F được**, chỉ ghi "Cần làm nhiệm vụ: …" (`QuestManager.get_lock_text`, `moon_forest.gd`). Sau chuỗi, người giữ đèn nói câu về đêm Kuro.
- Ba cái bóng: xem mỗi bóng một lần (cờ `moon_ghosts_seen`), xem lại không tính thêm.
- Đài đá đón trăng giữa rừng phía bắc; vòng khắc sáng lên ban đêm. Quái canh giữ (`altar_guardian`, slime to màu trăng, 320 máu, hình `assets/enemies/altar_guardian.png`) chỉ có lúc làm nhiệm vụ 4, không rời đài quá 120 px (người chơi ra xa thì nó quay về), không lưu vào save (tải lại thì tạo lại). Hạ nó: bóng người chữa thương hiện trên đài, nhận Lưu Ảnh.
- Nhiệm vụ 5: ban đêm đứng trên đài, bấm Q.
- **Lựa chọn có hậu quả** (thêm 2026-12-21, chủ dự án đồng ý làm, lời do Claude viết): sau màn chữ nhiệm vụ 5 là trang chọn "Các bóng vẫn đứng đó, chờ hết một nhịp không bao giờ hết." với 2 lựa chọn, bấm 1/2 hoặc nhấp (không bỏ qua bằng Space/Esc). Lỡ đóng màn chữ trước khi tới trang chọn thì ban đêm đứng trên đài bấm F "Quyết định về các bóng". Chọn một lần, không đổi lại; lưu ở cờ WorldState `moon_ghost_choice`.
  - **Để họ ở lại**: bóng vẫn hiện ban đêm, quan sát được như cũ.
  - **Tiễn họ đi**: màn chữ các bóng làm nốt việc dang dở rồi tan, "[HỆ THỐNG] Đã xóa: 4 bản ghi."; từ đó không còn bóng; Sổ Sự Thật thêm mục `released` (mục có `flag`/`flag_value` trong `truth_book.json`); người giữ đèn: "Mấy đêm nay rừng yên quá. Ta vẫn thắp đèn, chẳng để làm gì."
  - Màn chữ (`narrative_ui.gd`) nay hỗ trợ trang lựa chọn (khóa `choices`, tín hiệu `choice_made`), dùng lại được cho nhiệm vụ khác. Ảnh `docs/screenshots/nguyet_anh_lua_chon.png`.
- Đêm Kuro (thêm 2026-12-21, xem `docs/BAN_DO.md`): không có bóng người; ngày có đêm Kuro người giữ đèn nói "Đêm nay là đêm Kuro. Đừng vào rừng." (câu của Claude).

### Phụ

- (2026-12-25, chữ do Claude viết, chờ chủ dự án xem) Bốn nhiệm vụ phụ:
  - **Quặng Đỏ** (sau khi tới Trại): có 6 Quặng sắt → 80 vàng, 30 KN, 20 Tinh Vẫn.
  - **Kẻ Giữ Mỏ Vàng** (sau khi tới Trại): hạ Nhím Đá Chúa → 150 vàng, 60 KN, 1 Bình kinh nghiệm, 50 Tinh Vẫn; một nửa điều kiện mở núi băng.
  - **Mây Tan Phía Bắc** (sau Kẻ Giữ Mỏ Vàng): tới Núi Tuyết → 60 KN, 100 vàng, 30 Tinh Vẫn.
  - **Tiếng Hú Trên Đỉnh Núi** (sau Mây Tan): hạ Sói Tuyết Đầu Đàn → 300 vàng, 120 KN, 2 Bình kinh nghiệm, 1 điểm kỹ năng, 80 Tinh Vẫn.
- (2026-12-21, không dính lore) **Lửa Rèn Tinh Luyện**: hạ Slime Rêu Tinh Anh và Slime Đá Tinh Anh để mở khóa rèn vũ khí bậc 3, 40 Tinh Vẫn. Chi tiết `docs/KINH_TE.md`.

### Vặt

(2026-12-19, đổi 2026-12-26 theo chủ dự án duyệt) **10 việc vặt, mỗi ngày bốc 4** (nhiều nhất 1 việc đánh quái), mở khi có Trại (`requires: sys_01_arrival`), nhận thưởng ở bảng J. Mỗi việc thêm 10 KN và 5 Tinh Vẫn (20 mỗi ngày); mỗi ngày tổng khoảng 160–230 vàng:

| Mã | Việc | Vàng |
|---|---|---|
| `chore_daily_herb` | Hái 5 Thảo dược | 40 |
| `chore_daily_nectar` | Lấy 4 Mật hoa | 50 |
| `chore_daily_seashell` | Nhặt 6 Vỏ sò | 40 |
| `chore_daily_stone` | Lấy 10 Đá | 40 |
| `chore_daily_iron` | Đào 5 Quặng sắt | 50 |
| `chore_daily_gold` | Đào 3 Quặng vàng | 60 |
| `chore_daily_wolf` | Hạ 4 Sói | 70 |
| `chore_daily_shroom` | Hạ 4 Nấm phun | 60 |
| `chore_daily_slime` | Hạ 5 slime | 40 |
| `chore_daily_wood` | Nộp 15 Gỗ (chỉ trừ khi bấm nút Nộp) | 50 |

- `"repeat": "daily"`: bốc theo ngày lịch máy (`QuestManager._roll_daily`, `DAILY_COUNT`, `DAILY_FIGHTS`), cùng ngày luôn ra như nhau. Việc không được bốc thì khóa và ẩn. Việc đang làm dở giữ tiến độ sang hôm sau và chiếm 1 chỗ (việc nộp đồ thì không). Đồ có sẵn trong túi không tính. Save cũ bốc lại ngay khi tải, việc đã xong trong ngày giữ nguyên. Đã bỏ `chore_daily_moss`, `chore_daily_rock`.
- **Nhiệm vụ phụ cho Tinh Vẫn** (chủ dự án duyệt 2026-12-26, thay quyết định bỏ trước đó cùng ngày): Quặng Đỏ 20, Mây Tan Phía Bắc 30, Lửa Rèn Tinh Luyện 40, Kẻ Giữ Mỏ Vàng 50, Tiếng Hú Trên Đỉnh Núi 80 (tổng 220; 27/12 bỏ Dấu Vết Trong Rừng). Save cũ đã trả nhiệm vụ thì không nhận bù.
- Thưởng mới `gold` (vàng). Mục tiêu `collect_item` có `"consume": true` là nộp đồ (đổi 2026-12-26): tiến độ là số đang có trong túi, dùng bớt thì giảm; nút trong Nhật ký ghi "Nộp 15 Gỗ", chưa đủ thì mờ; bấm một lần là trừ đồ và nhận thưởng.
- Save cũ đã qua nhiệm vụ đứng trước (vd. đã xây Kho) mà chưa biết nhiệm vụ mới thì nhiệm vụ mới mở luôn.
- Ảnh: `docs/screenshots/viec_vat_hang_ngay.png`.

## Sổ Sự Thật (đã làm 2026-12-21, đổi sang ô manh mối 2026-12-26, chủ dự án đã thử tay (27/12))

Ô Sổ Sự Thật trong Nhật ký: mỗi bí ẩn một hàng ô manh mối, bấm ô thì đọc nội dung và câu hỏi bỏ ngỏ ở bên phải. Kiểu này chủ dự án chọn để sau thêm bí ẩn dễ.
- Ô chưa có ghi "???", bấm chỉ hiện chỗ tìm. Manh mối chưa đọc có chấm. Đủ manh mối thì hàng sáng vàng; không có lời giải, chờ chủ dự án định hình.
- Bí ẩn chưa có manh mối nào thì ẩn cả hàng. Một manh mối nằm được ở nhiều bí ẩn.
- **Thêm bí ẩn, manh mối** (`data/story/truth_book.json`, không sửa code): thêm dòng vào `mysteries` (`id`, `title`); thêm mục vào `entries` với `id`, `title` (tên ô), `mysteries`, `after_quest` (mở ngay khi làm xong nhiệm vụ đó, chưa cần nhận thưởng), `hint` (chỗ tìm), `fact`, `question` (để trống nếu không có). Mục có `flag` (như tiễn các bóng) chỉ hiện ô khi đã mở.
- Manh mối mở từ rương, bia đá, dân làng: **mới dự kiến**, chưa làm.
- Hiện có 3 bí ẩn, 8 manh mối. **Câu chữ do Claude viết** từ phần đã chốt/đã duyệt, không thêm lore.
- Manh mối tính theo nhiệm vụ đã xong nên save cũ dùng tiếp; chỉ thêm cờ `truths_read` nhớ ô đã đọc.
- Code `scripts/quest_journal.gd` (`show_truth_book`, `get_unlocked_truths`). Test `tests/test_truth_book.gd`. Ảnh `docs/screenshots/so_su_that_manh_moi.png`.

## Sửa nhiệm vụ (dữ liệu riêng, 2026-11-17)

Nội dung nhiệm vụ nằm ở **`data/quests/quests.json`**, không còn viết trong code. Sửa, thêm, bớt nhiệm vụ chỉ cần sửa file này (mở bằng trình soạn thảo bất kỳ, lưu dạng UTF-8), rồi chạy lại game. `scripts/quest_manager.gd` chỉ còn phần đọc file và luật chạy nhiệm vụ.

Mỗi nhiệm vụ là một mục trong `"quests"`, theo thứ tự hiện trong bảng nhiệm vụ:

| Trường | Ý nghĩa |
|---|---|
| `id` | Mã nhiệm vụ, không trùng, không dấu (vd. `sys_02_build`). Save lưu theo mã này, nên đổi mã thì save cũ mất tiến độ nhiệm vụ đó |
| `title`, `description` | Tên và mô tả hiện trong bảng nhiệm vụ |
| `quest_type` | `main` (Chính), `side` (Phụ), `system` (Hệ thống, xếp vào Chính); loại khác vào Vặt |
| `auto_available` | `true`: có sẵn từ đầu game. Mọi nhiệm vụ mở ra là làm được ngay, không cần bấm nhận (2026-12-25); xong thì bấm Nhận thưởng, nhận xong rời khỏi bảng. Nhiệm vụ còn khóa thì ẩn. Xong Người Đến Sau thì mở cùng lúc: Dựng Nơi Trú Ngụ, Dựng Căn Cứ, Triệu Hồi, Khảo Sát, Giữ Vững Căn Cứ, Ánh Sáng Không Có Nguồn, Lửa Rèn Tinh Luyện, 4 việc vặt; Bản Ghi Trong Tàn Tích vẫn chờ Giữ Vững Căn Cứ (mở cổng) |
| `requires` | Mã nhiệm vụ phải xong trước thì nhiệm vụ này mới mở |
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
| `places` | Chỗ cần tới để theo dõi trên bản đồ: `[[x, y, bán kính], ...]`; bán kính 0 là đúng điểm, lớn hơn là vòng tròn vùng cần tìm |

`hint` (cấp nhiệm vụ): chữ Gợi ý, luôn hiện trong Nhật ký khi nhiệm vụ chưa xong.

## Hướng dẫn nhiệm vụ (đã làm 2026-12-25, chủ dự án đã thử tay (27/12))

- Nhật ký có nút **Theo dõi** và dòng **Gợi ý** (2026-12-27: luôn hiện khi nhiệm vụ chưa xong, bỏ nút bấm). Theo dõi một nhiệm vụ mỗi lúc, lưu theo save (cờ `tracked_quest`), nhận thưởng xong thì tự tắt.
- Bản đồ M hiện chấm cam hoặc vòng tròn vùng; bản đồ nhỏ cũng vậy, ở xa thì có mũi tên ở mép chỉ tới chỗ gần nhất.
- Dòng nhắc dưới bản đồ nhỏ: tên, tiến độ, việc kế tiếp (`scripts/quest_tracker.gd`); ẩn trong đêm đầu vì có khung hướng dẫn riêng.
- Nguyệt Ảnh và Bản Ghi chỉ khoanh vùng, tâm vòng cố ý lệch khỏi chỗ thật. Triệu Hồi và Sống Sót không có chỗ cần tới nên chỉ có dòng nhắc.
- Test `tests/test_quest_guide.gd` kiểm mỗi dấu trùng với quái, khu, nhân vật thật.
- Ảnh `docs/screenshots/nhat_ky_goi_y.png`, `theo_doi_nhiem_vu.png`.

Kiểm tra khi đọc: nhiệm vụ thiếu `id`/`objectives` hoặc có mục tiêu sai `type` thì bị bỏ qua và báo lỗi trong log, các nhiệm vụ khác vẫn chạy; `requires` trỏ tới mã không có thì báo lỗi. Sửa xong nên chạy `powershell -ExecutionPolicy Bypass -File tests\run_tests.ps1 -Filter quest` để kiểm tra. File được đóng gói khi xuất bản (`export_presets.cfg` `include_filter="data/*.json"`).
