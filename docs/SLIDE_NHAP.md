# Nháp bố cục slide thuyết trình — Shiroi: The Lost Heir

Bản nháp bố cục sơ (2026-12-21), Claude viết. Dự kiến **15–20 phút, 16 slide** (chưa biết thời lượng hội đồng cho, `[CẦN BỔ SUNG]`). Mỗi slide: tiêu đề · nội dung chính (ít chữ) · hình · lời nói gợi ý. Ảnh lấy ở `docs/screenshots/`. Khi chốt bố cục sẽ dựng thành file trình chiếu thật.

Phong cách gợi ý: nền tối tông đêm như màn hình chính, chữ trắng, điểm nhấn xanh ngọc (màu chữ SHIROI) và vàng gỗ (màu giao diện game).

| # | Tiêu đề | Nội dung trên slide | Hình | Lời nói gợi ý | Thời gian |
|---|---|---|---|---|---|
| 1 | Shiroi: The Lost Heir | Tên đề tài, sinh viên, GVHD `[CẦN BỔ SUNG]` | `man_hinh_chinh.png` toàn nền | Chào hội đồng, giới thiệu đề tài | 0:30 |
| 2 | Nội dung trình bày | 5 mục: Ý tưởng · Công nghệ · Thiết kế · Kết quả · Đánh giá | — | | 0:15 |
| 3 | Ý tưởng | 3 trụ: **Khám phá · Căn cứ sinh tồn · Triệu hồi nhân vật**; thế giới tự vận hành | 3 ảnh nhỏ: bản đồ M, Trại, bảng Triệu hồi | Vì sao chọn thể loại này | 1:00 |
| 4 | Cốt truyện | Người Việt xuyên tới Shiroi Arika; Kuro gặt nền văn minh; Hệ thống của người xưa; nhân vật gacha là ký ức người xưa | Ảnh màn chữ mở đầu + nhân vật chính | Kể ngắn, nhấn "The Lost Heir" = người kế thừa Hệ thống | 1:00 |
| 5 | Vòng chơi chính | Sơ đồ vòng: Khám phá → Trại → Vàng/tài nguyên → Vũ khí, Triệu hồi → Khám phá xa hơn; Đột kích ban đêm | Sơ đồ vòng (cần vẽ) | | 1:00 |
| 6 | Công nghệ | Godot 4.7, GDScript, Git, Python; hình AI (ghi rõ) | Logo + bảng nhỏ kỹ thuật | Lý do chọn Godot | 0:45 |
| 7 | Kiến trúc | Một cảnh chính, 13 autoload, luồng lưu/tải | `so_do_kien_truc.png` | Tách trạng thái chung khỏi nút trong cảnh | 1:30 |
| 8 | Lưu/tải bền vững | Cờ thế giới → thêm tính năng không đổi cấu trúc save; ghi file tạm rồi đổi tên | Sơ đồ luồng lưu (cần vẽ) | Điểm kỹ thuật đáng nói nhất | 1:00 |
| 9 | Chiến đấu & quái | Kỹ năng E/R/Q, đổi người có đòn nối; quái máy trạng thái, đòn báo trước; boss có thanh máu | `thanh_mau_boss.png`, ảnh đòn báo trước | Bảng `VARIANTS`: thêm loài không sửa logic | 1:15 |
| 10 | Khám phá | Bản đồ che theo chỗ đã đi, rương ẩn, 3 câu đố, cột dịch chuyển, ngày đêm, bão | `cau_do_bep_lua.png`, bản đồ M | | 1:00 |
| 11 | Căn cứ & dân làng | 15 loại công trình, nâng 3 cấp; dân làng đi lại thật (A*), ăn/ngủ; đột kích theo quy mô | Ảnh Trại có người chở hàng | Ý "thế giới tự vận hành" | 1:30 |
| 12 | Gacha & nhân vật | Bảo hiểm, mục tiêu 50/50; đội 3 người; cây kỹ năng; thân thiết | `trieu_hoi_moi.png` | | 1:00 |
| 13 | Demo | Chạy game trực tiếp: vào game → đánh boss → về Trại → triệu hồi | Video dự phòng (cần quay) | Có video phòng khi máy lỗi | 3:00–5:00 |
| 14 | Kiểm thử | 96 file test tự động, 2106/2106 mục đạt; chụp ảnh tự động; chơi thử `[CẦN BỔ SUNG]` | Bảng tóm tắt từ `KET_QUA_KIEM_THU.md` | Test chạy headless, có sao lưu save | 1:00 |
| 15 | Đánh giá | Đạt / Hạn chế (hình gacha mượn, phe phái chưa làm, âm thanh đơn giản) | — | Thẳng thắn về hạn chế | 0:45 |
| 16 | Hướng phát triển & cảm ơn | Cốt truyện các vùng, hình nhân vật riêng, cân bằng sau chơi thử | `man_hinh_chinh.png` mờ | Mời hội đồng đặt câu hỏi | 0:30 |

## Cần chuẩn bị thêm

- Vẽ 2 sơ đồ: vòng chơi (slide 5), luồng lưu/tải (slide 8).
- Quay video demo dự phòng 3–5 phút.
- Chụp thêm: Trại có dân làng đi lại, màn chữ mở đầu, đòn báo trước của boss.
- Chuẩn bị câu trả lời cho câu hỏi dễ gặp: vì sao dùng autoload; save cũ tải ở bản mới thế nào; gacha có công bằng không (seed, bảo hiểm); phần nào dùng AI.
