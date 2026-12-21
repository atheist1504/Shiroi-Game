# Nháp báo cáo đồ án — Shiroi: The Lost Heir

Bản nháp lần 1 (2026-12-21), Claude viết theo code và tài liệu hiện có. **Chưa theo mẫu của trường** (mẫu, ngày bảo vệ, yêu cầu hội đồng còn chờ chốt, xem `docs/KE_HOACH.md`). Chỗ `[CẦN BỔ SUNG]` là thông tin chỉ chủ dự án có. Số liệu lấy ngày 2026-12-21; trước khi nộp cần chạy lại test và cập nhật.

---

## Trang bìa, lời cảm ơn, mục lục

`[CẦN BỔ SUNG]` tên trường, khoa, ngành, sinh viên, mã số, giảng viên hướng dẫn, năm học.

---

## Mở đầu

**Lý do chọn đề tài.** Game nhập vai có xây dựng căn cứ và triệu hồi nhân vật (gacha) là thể loại phổ biến, kết hợp nhiều hệ thống liên quan nhau: chiến đấu, khám phá, kinh tế, quản lý dân làng. Làm một game như vậy từ đầu là bài tập tốt để vận dụng thiết kế phần mềm hướng đối tượng, quản lý trạng thái và kiểm thử tự động trong một sản phẩm có nhiều thành phần. `[CẦN BỔ SUNG: lý do cá nhân]`

**Mục tiêu.**
- Xây dựng game 2D góc nhìn từ trên xuống, chạy trên Windows, gồm ba trụ chính: khám phá thế giới, xây căn cứ sinh tồn, triệu hồi và nuôi nhân vật.
- Thế giới "tự vận hành": trạm khai thác, dân làng, đột kích, ngày đêm vẫn chạy khi người chơi đi xa.
- Kiến trúc dễ mở rộng, lưu/tải ổn định qua nhiều phiên bản, có bộ kiểm thử tự động.

**Phạm vi.** Một người chơi, chơi offline, một bản đồ lớn 320 × 180 ô (5120 × 2880 px) chia vùng. Không có mạng, không có giao dịch thật.

**Phương pháp.** Phát triển lặp theo tuần; mỗi tính năng có tài liệu thiết kế ngắn (`docs/*.md`), test tự động headless, ảnh chụp kiểm tra bằng mắt.

**Bố cục báo cáo.** Gồm 5 chương: tổng quan, công nghệ, phân tích thiết kế, cài đặt, kiểm thử và đánh giá.

---

## Chương 1. Tổng quan

### 1.1 Thể loại và các game tham khảo
`[CẦN BỔ SUNG]` Nêu 2–3 game cùng thể loại chủ dự án đã chơi (sinh tồn xây căn cứ, nhập vai gacha), điểm học hỏi và điểm khác của Shiroi.

### 1.2 Ý tưởng và cốt truyện
- Nhân vật chính là một người Việt Nam bị hút tới thế giới Shiroi Arika, nơi nền văn minh từng phồn vinh rồi bị một thực thể tên Kuro "gặt" theo chu kỳ. Quái vật là tàn dư của Kuro.
- Nhân vật chính nhận được **Hệ thống** do một cường giả thời xưa để lại: giao nhiệm vụ khám phá và lưu giữ linh hồn, ký ức người xưa — chính là các nhân vật gacha.
- Người chơi dựng Trại cho người sống sót, khám phá các vùng, gom mảnh sự thật (Sổ Sự Thật). Kết mở: thế giới vẫn tiếp tục sau mạch chính.
- Nguồn: `docs/COT_TRUYEN.md` (chỉ phần "đã chốt").

### 1.3 Vòng chơi chính
Khám phá (thu tài nguyên, đánh quái, giải câu đố) → mang về Trại (xây, nâng cấp, thuê dân làng) → Trại sinh tài nguyên, vàng → nâng cấp vũ khí, triệu hồi nhân vật → khám phá vùng khó hơn. Đột kích ban đêm buộc người chơi phòng thủ Trại.

*Hình gợi ý:* sơ đồ vòng chơi (cần vẽ), ảnh `man_hinh_chinh.png`.

---

## Chương 2. Công nghệ sử dụng

### 2.1 Godot Engine 4.7 và GDScript
- Engine mã nguồn mở, cây cảnh (scene tree), nút (node), tín hiệu (signal).
- Lý do chọn: nhẹ, miễn phí, hỗ trợ 2D tốt, xuất Windows một file `.exe`.

### 2.2 Các kỹ thuật chính
| Kỹ thuật | Dùng ở đâu |
|---|---|
| Autoload (singleton) | 13 hệ thống dùng chung: kho đồ, ví, đội hình, Trại, nhiệm vụ, lưu/tải... |
| Signal, EventBus | Các hệ thống báo nhau (quái chết, nhặt đồ) mà không gọi thẳng nhau |
| TileMapLayer | Bản đồ nhiều lớp: nền, vật cản, vùng khóa, trang trí, tán cây |
| A* trên lưới (AStarGrid2D) | Dân làng, người chở hàng tìm đường; cập nhật cục bộ khi xây/phá công trình |
| Máy trạng thái | Quái: đi tuần → đuổi → báo trước đòn → tấn công → hồi |
| Vẽ bằng code (`_draw`) | Hiệu ứng, giao diện, quái pixel, nền màn hình chính |
| JSON | File lưu và dữ liệu nhiệm vụ |
| Âm thanh tổng hợp | Tiếng hiệu ứng, nhạc nền sinh bằng code (`tools/make_sfx.gd`) |

### 2.3 Công cụ hỗ trợ
Git (quản lý phiên bản), PowerShell (chạy test), Python + Pillow (sinh báo cáo test, sơ đồ), công cụ AI tạo hình (ảnh nhân vật, icon — chủ dự án làm, ghi rõ theo quyết định trong `docs/KE_HOACH.md`). `[CẦN BỔ SUNG: công cụ AI cụ thể]`

---

## Chương 3. Phân tích và thiết kế

### 3.1 Yêu cầu chức năng (tóm tắt)
1. Điều khiển nhân vật 8 hướng, đánh thường, 2 kỹ năng (E/R), kỹ năng vùng (Q), đổi người trong đội (1/2/3) có đòn nối.
2. Khám phá: bản đồ nhỏ che chỗ chưa đi, bản đồ lớn (M), vùng khóa mở dần, cột dịch chuyển, rương ẩn, 3 câu đố.
3. Quái theo vùng, tinh anh và boss có đòn đặc trưng báo trước.
4. Trại: xây 15 loại công trình, nâng cấp 3 cấp, sửa chữa; trạm khai thác có dân làng đi lại thật; nhu cầu ăn, ngủ.
5. Đột kích theo quy mô Trại, có báo trước.
6. Kinh tế: cửa hàng, thương nhân lang thang, chế tạo, rèn vũ khí.
7. Gacha: triệu hồi có bảo hiểm, mục tiêu 50/50, lịch sử; đội 3 người, cây kỹ năng, độ thân thiết.
8. Nhiệm vụ chính, phụ, việc vặt hằng ngày; Sổ Sự Thật; lựa chọn có hậu quả.
9. Ngày đêm 12 phút, bão, đàn quái di cư.
10. Lưu/tải, cài đặt (toàn màn hình, âm lượng, đổi phím).

### 3.2 Yêu cầu phi chức năng
- Lưu/tải không mất dữ liệu khi lỗi giữa chừng; save cũ tải được ở bản mới.
- Chạy 60 khung hình/giây trên máy phổ thông `[CẦN ĐO]`.
- Giao diện tiếng Việt đầy đủ.

### 3.3 Kiến trúc tổng thể
- Một cảnh chính `main.tscn`; trạng thái dùng chung nằm ở 13 autoload; nút trong cảnh chỉ giữ hình và logic tại chỗ.
- *Hình:* `docs/screenshots/so_do_kien_truc.png`. Chi tiết: `docs/KY_THUAT.md`.

### 3.4 Thiết kế dữ liệu lưu
- File `user://saves/slot_NN.json`, có `schema_version` (hiện 3).
- Hệ thống mới lưu bằng "cờ thế giới" (khóa → giá trị JSON) trong WorldState, nên **không phải đổi cấu trúc save** khi thêm tính năng; khóa thiếu → giá trị mặc định.
- Ghi an toàn: ghi file tạm → đổi tên file cũ thành bản dự phòng → đổi tên file tạm. *Hình gợi ý:* sơ đồ luồng lưu (cần vẽ).

### 3.5 Thiết kế một số hệ thống tiêu biểu
- **Gacha:** tỉ lệ, bảo hiểm, mục tiêu 50/50, seed để kiểm thử được (`docs/GACHA.md`).
- **Trạm khai thác và dân làng:** tốc độ sinh = (cấp + số NPC + 2 × nhân vật đúng nghề) / 30 giây, nhân hệ số ăn/ngủ; đêm chỉ tự sinh theo cấp; Mỏ vàng chậm gấp 3 (`docs/CAN_CU.md`, `docs/KINH_TE.md`).
- **Quái:** máy trạng thái, các biến thể khai báo bằng bảng dữ liệu `VARIANTS` (máu, sát thương, đòn đặc biệt) để thêm loài mới không sửa logic (`docs/QUAI_BOSS.md`).
- **Cân bằng kinh tế:** bảng thu nhập vàng/giờ so với chi phí, được test tự động tính lại từ hằng số trong code.

---

## Chương 4. Cài đặt

Mỗi mục: mô tả ngắn + 1–2 ảnh (danh sách ảnh ở `docs/ANH_BAO_CAO.md`).
4.1 Màn hình chính và mở đầu (đêm đầu hướng dẫn) · 4.2 Chiến đấu, kỹ năng, đổi người · 4.3 Quái, tinh anh, boss · 4.4 Bản đồ, khám phá, câu đố · 4.5 Trại: xây, nâng cấp, dân làng, đột kích · 4.6 Kinh tế, chế tạo · 4.7 Gacha, đội hình, nhân vật · 4.8 Nhiệm vụ, Sổ Sự Thật, lựa chọn · 4.9 Ngày đêm, thời tiết · 4.10 Giao diện, âm thanh, cài đặt · 4.11 Xuất bản `.exe`.

Quy mô (2026-12-21): `[CẦN ĐẾM LẠI trước khi nộp: số file script, số dòng code]`; 96 file test.

---

## Chương 5. Kiểm thử và đánh giá

### 5.1 Kiểm thử tự động
- 96 file test, mỗi file nạp cảnh chính và chạy không giao diện (headless), kiểm từng mục, thoát mã 0/1.
- Script `tests/run_tests.ps1` chạy toàn bộ, sao lưu save thật trước khi chạy.
- Kết quả 2026-12-21: **96/96 file, 2106/2106 mục đạt**. Bảng chi tiết sinh tự động: `docs/KET_QUA_KIEM_THU.md`.
- Giới hạn: test chỉ chứng minh logic từng mục, không thay được chơi thử.

### 5.2 Kiểm tra bằng mắt
Script chụp ảnh tự động đi vòng bản đồ ngày/đêm và mở từng bảng (`tools/audit_tour.gd`); các lỗi tìm được và đã sửa ghi trong `docs/GIAO_DIEN.md`.

### 5.3 Chơi thử
`[CẦN BỔ SUNG sau khi thử]` theo `docs/THU_TAY.md`: lỗi tìm được, đã sửa; ý kiến người chơi ngoài (số người, phản hồi chính).

### 5.4 Đánh giá
- Đạt: `[điền sau khi thử]`
- Chưa đạt / hạn chế: nhiều hình nhân vật gacha còn mượn hình nhân vật chính; nhiệm vụ vùng tây/đông và quan hệ phe phái chưa làm; âm thanh tổng hợp đơn giản; chưa cân bằng qua chơi thử thật.

---

## Kết luận và hướng phát triển

- Tóm tắt kết quả: game chơi được trọn vòng khám phá → xây Trại → triệu hồi, kiến trúc lưu/tải ổn định, bộ test tự động lớn.
- Hướng phát triển: hoàn thiện cốt truyện các vùng, hình riêng cho nhân vật gacha, ký ức nhân vật theo vùng, phe phái, âm nhạc thật, cân bằng sau chơi thử.

## Tài liệu tham khảo
`[CẦN BỔ SUNG]` Tài liệu Godot (docs.godotengine.org), sách/bài viết về thiết kế game đã đọc.

## Phụ lục
- A. Bảng kết quả kiểm thử (`docs/KET_QUA_KIEM_THU.md`).
- B. Hướng dẫn cài đặt và phím điều khiển.
- C. Danh sách tài nguyên do AI tạo.
