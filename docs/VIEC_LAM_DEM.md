# Việc làm trong đêm (bàn 2026-12-26)

**Trạng thái: chủ dự án đã duyệt hết, đang làm từ 2026-12-26.** Làm xong phần nào thì tự test, xem lại, sửa cho ổn rồi mới sang phần sau.

## Đã duyệt vào danh sách

**1. Nền vuông** (làm chung một lượt với rào và lưới, để chỉ chuyển save một lần)

| Công trình | Nền cũ | Nền mới |
|---|---|---|
| Nhà ở | 4×3 | 4×4 |
| Kho, Cửa hàng, Trại gỗ, ba mỏ, Dược viên | 3×2 | 3×3 |
| Giếng, Bếp, Ruộng, Tháp canh | 2×2 | giữ nguyên |
| Rào, Tường đá | 2×1 | 1×1 |
| Cổng | 2×1 | giữ nguyên |

- Save cũ: nhà đang chồng nền lên nhau thì giữ nguyên chỗ; chỉ nhà xây mới hoặc dời mới theo luật mới.

**5. Đất quanh công trình** (chủ dự án yêu cầu 2026-12-26)
- Xây ở đâu thì nền công trình và 1 ô xung quanh thành đất; các mảng gần nhau tự nối liền.
- Đường mòn cũng mở rộng như vậy khi xây cạnh hoặc xây đè lên: vành đất 1 ô nối vào đường, đi vòng qua công trình được. Vì vậy bỏ ý "cấm xây lên đường mòn". Đường chỉ rộng ra khi xây cạnh hoặc đè lên, không tự kéo dài tới công trình ở xa. (Chủ dự án đã chốt.)
- Dời hoặc phá thì cỏ, hoa hiện lại như cũ.

**8. Dời và phá bỏ** (chủ dự án yêu cầu 2026-12-26)
- Dời: đã có sẵn trong chế độ xây (bấm vào công trình), miễn phí; giữ nguyên.
- Phá bỏ: làm mới, trả lại 80% vật liệu.
- Chi tiết Claude đề xuất, chủ dự án đã duyệt: tính cả vật liệu nâng cấp, không trả vàng; làm tròn gần nhất; hỏi lại trước khi phá; thợ đang làm được trả về rảnh; Kho còn đồ mà không có chỗ chứa thì không cho phá.

**9. Nền riêng cho mỗi công trình** (chủ dự án duyệt 2026-12-26)
- Mảng sân vuông đúng bằng ô nền, bằng đá hoặc đất nện, viền gọn, có bóng đổ; lấp bốn góc trống của hình vẽ chéo.
- Rào, tường, cổng không có sân. Vành đất 1 ô ở mục 5 nằm ngoài sân này.
- Nhà ở cấp 1 đặt giữa nền.

**10. Vẽ lại 6 hình tối** (chủ dự án duyệt 2026-12-26)
- Nhà ở cấp 1, 2, 3, Kho, Tháp canh, Dược viên: cùng kiểu với Cửa hàng (sáng hơn, bớt vân vụn, mỗi loại một màu mái riêng), vẽ bằng `tools/make_building_art.gd`.
- **Giữ góc chéo** như hiện tại; đã xem bản nháp góc nhìn thẳng và không chọn. Các hình khác không vẽ lại.
- Giữ hình cũ trong Git để so sánh và quay lại.

### Duyệt thêm 2026-12-26

**1b. Ruộng và Bếp 3×3** thay vì 2×2: hình rộng 44 và 42 px, tràn nền 32 px (ảnh ghép thử `docs/screenshots/ghep_thu_nen_vuong.png`).

**2. Rào và tường từng ô:** tự nối với khúc bên cạnh, không cần xoay, giữ chuột kéo để xây cả đường. Giá và máu mỗi ô bằng nửa khúc cũ. Cổng vẫn 2 ô, xoay được. Save cũ: mỗi khúc tách thành 2 ô.

**4. Che tầm nhìn:** công trình mờ đi khi nhân vật đứng sau và khi đang ở chế độ xây.

**6. Giới hạn vàng:** tổng vàng từ Mỏ vàng và tự đào tối đa 600 mỗi ngày (số ước lượng, chỉnh sau khi chơi thử).

**7. Commit trên máy trước khi làm** để quay lại được; không đẩy lên GitHub.

**3. Một lưới chung:** mọi công trình nằm trên cùng một lưới, hết lệch nửa ô. Save cũ: vài công trình có thể dịch 8 px.

**11. Màn Kho toàn màn hình** (chủ dự án yêu cầu 2026-12-26)
- Kín màn, cùng kiểu màn Túi đồ (B), nút ✕ góc phải; Túi đồ 24 ô bên trái, Kho 30–50 ô bên phải (cuộn khi nhiều ô).
- Chi tiết Claude đề xuất, làm theo trừ khi chủ dự án đổi: ô to hơn, bỏ chữ tên trong ô; dải dưới hiện hình, tên, mô tả, số lượng, nút Cất vào kho / Lấy ra; bấm đúp chuyển cả ô; nút "Cất hết nguyên liệu" (giữ vũ khí và Bình kinh nghiệm); nút nâng cấp trên đầu cột Kho.
- Không đổi số ô, save, tầm mở Kho. Không làm kéo thả.

**12. Chọn số lượng** (chủ dự án yêu cầu 2026-12-26)
- Thêm ô số lượng và nút "Hết" (nhiều nhất làm được), cùng kiểu Cửa hàng, ở: Chế tạo (nguyên liệu và công thức làm nhiều được; vũ khí vẫn từng cái) và dùng Bình kinh nghiệm ở bảng Nhân vật (không cho chọn quá số cần để đạt cấp tối đa).
- Nguyên liệu hiện theo số lượng đã chọn; không cho chọn quá số làm được hay quá giới hạn ngày.
- Đã có sẵn, giữ nguyên: Cửa hàng, vứt đồ trong Túi đồ, Kho. Không thêm: triệu hồi (đã có 1 và 10), thương nhân lang thang (mỗi món tối đa 2 cái), đổi Tinh Vẫn (tối đa 2 lần/ngày), nấu bữa (mỗi lần một bữa).

## Cách làm khi chủ dự án ngủ

- Không dừng để hỏi việc lặt vặt: chọn cách đơn giản nhất và ghi lại ở cuối file này.
- Không xóa dữ liệu, không đụng báo cáo Word/PDF, không đẩy lên GitHub.
- Xong thì chạy đủ kiểm thử, xuất lại `build/Shiroi.exe`, cập nhật tài liệu.

## Không làm trong đêm

Cân bằng độ khó (cần chơi thử), tính cách Tiểu Mộng và cốt truyện (cần ý chủ dự án), model nhân vật.
