# Tháp Thử Thách (2026-12-26)

Tên tạm, không gắn cốt truyện. Đã làm và có test tự động; **chưa cân bằng độ khó; chủ dự án đang thử tay (27/12)**.

- **Cổng**: (1084, 132), cạnh chỗ Thủ Lĩnh Slime, ngoài vùng đất Trại rộng nhất. Mở sau khi hạ Thủ Lĩnh Slime. Bấm F mở bảng chọn tầng.
- **Mở tầng**: qua tầng trước mới mở tầng sau; tầng đã qua chơi lại được.
- **Sao**: qua tầng; qua trong 90 giây; không ai trong đội gục. Mỗi sao mới 10 Tinh Vẫn, một lần (tối đa 300).
- **Qua tầng** (2026-12-27): quái cuối chết xong thì hiện bảng có nút Thoát (Esc, về trước cổng) và Qua tầng sau (F, vào thẳng tầng kế; tầng 10 không có nút này).
- **Thua**, quá 3 phút, bỏ cuộc: về trước cổng, mở bảng chọn tầng.
- Vào hay ra tầng nào cả đội cũng đầy máu, Năng lượng, thể lực, E/R/Q hết thời gian chờ (kể cả Lưu Ảnh), hết mọi chiêu còn tác dụng.
- **Quái tháp** không rơi đồ, không cho kinh nghiệm, không tính nhiệm vụ và thành tựu, không mạnh lên ban đêm; dơi đêm có cả ban ngày.
- Đang trong tầng: không lưu, không dịch chuyển bằng bản đồ.

| Tầng | Quái |
|---|---|
| 1 | 5 slime |
| 2 | 4 slime, 3 nấm phun |
| 3 | 5 sói |
| 4 | 4 slime rêu, 4 dơi đêm |
| 5 | Thủ Lĩnh Slime |
| 6 | 4 nhím đá, 2 slime đá |
| 7 | Slime Rêu Tinh Anh, Slime Đá Tinh Anh |
| 8 | 5 sói tuyết |
| 9 | 3 nhím đá, 4 sói tuyết |
| 10 | Sói Tuyết Đầu Đàn, 2 sói tuyết |

Code: `scripts/challenge_tower.gd` (luật, sân, cổng; `FLOORS` là quái từng tầng), `scripts/tower_panel.gd` (bảng chọn tầng), `scripts/tower_result.gd` (bảng sau khi qua tầng). Save: cờ WorldState `tower_stars`, mỗi tầng một chữ số 0..7. Test: `tests/test_challenge_tower.gd`.
