# Danh sách thử tay (lập 2026-12-21, cập nhật 2026-12-22)

Cho chủ dự án thử trọn game một lượt rồi báo lỗi một lần (bước 1 của lộ trình). Mỗi dòng: việc cần làm → điều đúng ra phải thấy. Đánh `[x]` khi đạt; không đạt thì ghi ngắn cái thấy được vào cột "Ghi chú" hoặc cuối file. Mọi mục dưới đây **đã có test tự động nhưng chưa ai thử tay**.

Mục ghi **[22/12]** là đợt sửa lỗi + chức năng mới commit `6f5c442`: thử trước nếu ít thời gian.

Mẹo cho nhanh: F3 mở bảng debug (+100 Tinh Vẫn, +200 vàng, mở 5 nhân vật, gọi đợt quái ngay, mở thế giới). Thử phần đầu game thì đừng dùng debug.

## 1. Vào game (khoảng 10 phút)

- [ ] Mở game → màn hình chính có trời đêm, sao, trăng, rừng trôi, đom đóm, nhân vật bên phải; "Tiếp tục" mờ nếu chưa có save.
- [ ] Chơi mới → đặt tên → màn chữ mở đầu → đêm đầu: tập đánh sói con, E/R, 3 sói + Sói Đầu Đàn, F nhặt răng nanh → trời sáng, +10 Tinh Vẫn.
- [ ] Gợi ý [HỆ THỐNG] hiện ở đáy màn hình mỗi hệ thống lần đầu, tự tắt, không lặp sau khi tải save.
- [ ] Đánh quái thấy số sát thương bay lên (vàng to khi ≥ 50); bị đánh thấy số đỏ; hồi máu thấy số xanh "+".
- [ ] Quái chết văng chùm giọt màu thân.
- [ ] Máu dưới 25% → mép màn hình đỏ nhấp nháy, không che khung máu; hồi máu thì tắt.
- [ ] **[22/12]** Chuột phải: bấm nhanh (cả bấm touchpad) là lướt; giữ quá ~0,25 giây là chạy; bấm lúc đang hồi lướt thì lướt ngay khi hồi xong; thiếu thể lực thì có chữ báo.

## 2. Chiến đấu, boss (10 phút)

- [ ] Thủ Lĩnh Slime: lại gần, đánh → thanh máu lớn giữa phía trên có tên, phần máu vừa mất màu vàng nhạt tụt dần; chết thì màn hình rung nhẹ, thanh mờ đi.
- [ ] Tinh anh tây/đông (Slime Rêu, Slime Đá): có thanh máu lớn; dậm đất có báo trước; Slime Rêu bắn vòng 8 bào tử (làm chậm); Slime Đá văng mảnh đá sau khi dậm.
- [ ] Nhím Đá Chúa ở Mỏ Vàng (2296, 600): lăn 3 lần liên tiếp, có tiếng báo trước; rơi 2 Vàng khối.
- [ ] Ba loài mới: Nấm phun (bắn bào tử), Dơi đêm (chỉ ban đêm), Nhím đá (lăn).
- [ ] Đổi người 1/2/3 ngay sau kỹ năng → đòn nối chém quanh mình.
- [ ] **[22/12]** Kỹ năng và đòn thường nhỏ lại 70% theo cỡ nhân vật: còn đánh trúng dễ không, hiệu ứng có đẹp hơn không (thử đủ 5 nhân vật, F3 mở hết).
- [ ] **[22/12]** Kiếm: vệt chém là vòng cung mảnh, thuôn hai đầu, đổi chiều mỗi nhát (hết giống lưỡi hái).
- [ ] **[22/12]** Thương: đâm xa hơn (dài 56), nhanh hơn (0,5 giây); so với kiếm đã thấy công bằng chưa.
- [ ] **[22/12]** Búa đánh thường: không còn vòng "mặt trời", không rung màn hình, chỉ có cú chạm nhỏ ở đầu búa.
- [ ] **[22/12]** Thợ mỏ (hệ đất): E Địa Chấn và R Búa Nghiêm Túc có búa lớn gõ xuống; R gồng thì búa giơ trên đầu rung dần, thả ra trúng cả vòng nhỏ quanh mình lẫn đường thẳng.

## 3. Khám phá (15 phút)

- [ ] Bản đồ nhỏ che chỗ chưa đi; M mở bản đồ lớn, có dòng "Rương ẩn: n/9", "Câu đố: n/7".
- [ ] **[22/12]** Chỉ chuột vào biểu tượng trên bản đồ M: khung gợi ý chữ nhỏ, nền tối viền nâu.
- [ ] 9 rương ẩn (**[22/12]** thêm 3: tây bắc (244, 212), nam (1000, 1300), bắc rừng (1720, 76)): tới gần thì bản đồ M đánh dấu, mở được bằng F; rương ở Tàn Tích không còn nằm trong tường.
- [ ] **[22/12]** Mọi câu đố: chưa giải thì không thấy rương; giải xong rương bật lên có cột sáng, đứng sát bấm F mới nhận thưởng.
- [ ] Câu đố trụ đá (tây Mỏ Vàng): bấm trụ 1 rồi trụ 3 là giải.
- [ ] **[22/12]** Câu đố đẩy đá dời sang bãi cỏ trống tây nam Trại (344, 700): không bấm F, cứ đi vào đá là đá trượt 1 ô; đẩy phải 2, lên 1. Chỗ đặt có hợp ý chưa.
- [ ] **[22/12]** Tàn Tích có 3 câu đố mới: đẩy đá (trái 3, lên 2), trụ đá (bấm lần lượt cả 4 trụ), phiến đá (bước lên theo số chấm 1→4, sai thì tắt hết). Chữ gợi ý của 3 câu có đè nhau không.
- [ ] **[22/12]** Bếp lửa trong rừng (1544, 300): 4 bếp trong 14 giây.
- [ ] **Mới:** câu đố bếp lửa (đông Mỏ Vàng, quanh 2816, 848): thắp 3 bếp trong 12 giây; để hết giờ thử xem bếp tắt và có báo.
- [ ] Cột đá dịch chuyển (tây nam, đông) dùng được sau khi đã tới.
- [ ] Chu kỳ ngày đêm 12 phút: đêm tối hơn, quái mạnh hơn; nấm phát sáng chỉ hái ban đêm.
- [ ] **[22/12]** Ánh sáng: ban ngày sáng, ấm (sớm vàng nhạt, trưa sáng nhất, chiều ngả cam); chiều tối còn sáng ấm tới gần hết buổi rồi mới tối nhanh. Ghi nếu còn tối hoặc chói quá.
- [ ] Bão: mưa, mép tối, đi chậm, có tiếng mưa.
- [ ] Đàn quái di cư đi ngang bản đồ.
- [ ] Tài nguyên khai thác liên tục thì mọc lại chậm dần, chữ nhắc "- đang cạn".
- [ ] Rừng Nguyệt Ảnh: đài đá đón trăng → nhận Lưu Ảnh (Q hồi máu); bóng người đêm trăng; cuối chuỗi chọn giữ/tiễn các bóng (phím 1/2), chọn xong Sổ Sự Thật (J) có mảnh tương ứng.
- [ ] **[22/12]** Đứng gần Đài đá đón trăng (ngày lẫn đêm) luôn có chữ nhắc việc cần làm theo tiến độ chuỗi. Duyệt câu chữ: "Đài đá đón trăng", "— hạ quái canh giữ", "Quay lại ban đêm, dùng Lưu Ảnh (Q) trên đài", "[Q] Dùng Lưu Ảnh trên đài".

## 4. Trại và công trình (20 phút)

- [ ] G mở bảng xây: ô có hình công trình; đặt Kho, trạm, Nhà ở, Bếp, Giếng, Tường đá, Cổng, Ruộng thảo dược, Tháp canh.
- [ ] **Nâng cấp công trình** (việc ★): lên cấp 2, 3; thấy đồ trang trí theo cấp (cờ, thùng, đèn...); trạm sinh nhanh hơn.
- [ ] Thuê NPC ở trạm (50 vàng): người chở hàng đi bộ thật về Kho; đêm nghỉ, sáng làm lại.
- [ ] **Mới:** Mỏ vàng sinh chậm hơn trước (~680 vàng/giờ với 1 NPC). Ghi cảm nhận: vàng còn thừa hay đã thiếu?
- [ ] Bếp nấu bữa → thợ làm nhanh; lâu không nấu → thợ đói.
- [ ] Thiếu chỗ ngủ (Nhà ở) → người làm chậm; thợ gacha tối đi về Nhà ở ngủ.
- [ ] Giếng F hồi 30% máu cả đội; Ruộng gieo 1 thu 4; Cổng cho người qua, chặn quái.
- [ ] Đột kích: có báo trước, quái đi về Trại, Tháp canh có người thì bắn; công trình hỏng sửa được bằng nguyên liệu.
- [ ] Kho chứa: tên vật phẩm dài hiện "…" chứ không mất chữ đầu.
- [ ] Bàn chế tạo: "Đặt thợ làm" (60 giây/món, xong vào Kho).

## 5. Kinh tế, gacha, nhân vật (10 phút)

- [ ] Cửa hàng: mua/bán, nâng cấp Cửa hàng bày thêm món.
- [ ] **Mới:** thương nhân lang thang (ngẫu nhiên theo ngày, ban ngày ở Trại): bảng có hình vật phẩm, giá đỏ khi thiếu vàng.
- [ ] **[22/12]** Mở bảng thương nhân (F) rồi bấm Esc → chỉ đóng bảng, không bật bảng Tạm dừng.
- [ ] **[22/12]** Ngày thương nhân không ghé Trại: đôi khi (30%) gặp ông ấy đứng ngoài bản đồ (rừng, các mỏ, bãi cỏ tây bắc), không có thông báo.
- [ ] Rèn vũ khí +1..+5; nhiệm vụ mở vũ khí bậc Tinh Luyện.
- [ ] **[22/12]** T triệu hồi (không còn là H): vòng tròn sáng khi quay, thẻ nhân vật có viền màu nghề; mục tiêu 50/50, lịch sử, đổi vàng → Tinh Vẫn (tối đa 1000 vàng/ngày).
- [ ] P tổ đội, C nhân vật: cây kỹ năng mua bằng Tinh Vẫn; độ thân thiết tăng khi cùng đi. **Mới:** nền hai bảng đục, không lộ thông báo phía sau.
- [ ] **[22/12]** Quay xong kết quả là các ô úp (viền vàng là nhân vật): bấm từng ô để lật, "Mở hết" lật tất cả. Lật ra nhân vật thì màn tối, cột sáng màu hệ, ảnh nhân vật (chưa có ảnh thì bóng đen), 5 sao, tên; bấm hoặc Esc để tiếp.
- [ ] **[22/12]** H mở Thư viện chiến thuật: 7 mục (Câu đố, Địa hình, Quái vật, Vật phẩm, Nhân vật, Vũ khí, Công trình); cái chưa gặp hiện "???", đi gặp rồi mở lại thì có nội dung. Duyệt lời mô tả. Bảng Hệ thống có ô Thư viện; Esc đóng thư viện không bật Tạm dừng.
- [ ] Việc vặt hằng ngày (4 việc) trong J.

## 6. Hệ thống (5 phút)

- [ ] F5 lưu, F9 tải; thoát ra màn hình chính rồi "Tiếp tục" → đúng chỗ, đúng đồ, đúng tiến độ.
- [ ] Esc → Cài đặt: toàn màn hình, âm lượng, đổi 8 phím (W/A/S/D, E, R, B, J), "Phím mặc định". **[22/12]** Danh sách phím ghi "T: Triệu hồi", "H: Thư viện chiến thuật".
- [ ] **[22/12]** Màn hình chính: nhân vật đứng thấp xuống, ngang cụm nút.
- [ ] **Nghe thử âm thanh:** 11 tiếng hiệu ứng (đánh, nhặt, giao diện, báo trước đòn quái...), nhạc Trại / ngoài, tiếng mưa. Ghi tiếng nào khó nghe.
- [ ] Bản `.exe` xuất ra chạy được, không tự tắt.

## Ghi chú lỗi

| # | Ở đâu | Thấy gì | Đúng ra |
|---|---|---|---|
| 1 | | | |
