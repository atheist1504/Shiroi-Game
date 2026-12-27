# Danh sách thử tay (lập 2026-12-21, cập nhật 2026-12-28: đạt 88/88)

Cho chủ dự án thử trọn game một lượt rồi báo lỗi một lần (bước 1 của lộ trình). Mỗi dòng: việc cần làm → điều đúng ra phải thấy. Đánh `[x]` khi đạt; không đạt thì ghi ngắn cái thấy được vào cột "Ghi chú" hoặc cuối file. Mọi mục dưới đây đã có test tự động. Mục `[x]`: chủ dự án báo đã thử tay, ngày 2026-12-27 và 2026-12-28 (đêm đầu, dựng Trại, vòng đặc biệt, âm thanh và các phần chủ dự án từng kêu sửa). Mục `[ ]`: chưa ai thử tay.

Mục ghi **[22/12]** là đợt sửa lỗi + chức năng mới commit `6f5c442`: thử trước nếu ít thời gian.

Mẹo cho nhanh (chỉ khi chạy từ Godot; bản `.exe` đã tắt F3 từ 25/12): F3 mở bảng debug (+100 Tinh Vẫn, +200 vàng, mở 5 nhân vật, gọi đợt quái ngay, mở thế giới). Thử phần đầu game thì đừng dùng debug.

## 1. Vào game (khoảng 10 phút)

- [x] Mở game → màn hình chính có trời đêm, sao, trăng, rừng trôi, đom đóm, nhân vật bên phải; "Tiếp tục" mờ nếu chưa có save.
- [x] Chơi mới → đặt tên → màn chữ mở đầu → đêm đầu: tập đánh sói con, E/R, 3 sói + Sói Đầu Đàn, F nhặt răng nanh → trời sáng, +10 Tinh Vẫn.
- [x] Gợi ý [HỆ THỐNG] hiện ở đáy màn hình mỗi hệ thống lần đầu, tự tắt, không lặp sau khi tải save.
- [x] Đánh quái thấy số sát thương bay lên (vàng to khi ≥ 50); bị đánh thấy số đỏ; hồi máu thấy số xanh "+".
- [x] Quái chết văng chùm giọt màu thân.
- [x] Máu dưới 25% → mép màn hình đỏ nhấp nháy, không che khung máu; hồi máu thì tắt.
- [x] **[22/12]** Chuột phải: bấm nhanh (cả bấm touchpad) là lướt; giữ quá ~0,25 giây là chạy; bấm lúc đang hồi lướt thì lướt ngay khi hồi xong; thiếu thể lực thì có chữ báo.

## 2. Chiến đấu, boss (10 phút)

- [x] Thủ Lĩnh Slime: lại gần, đánh → thanh máu lớn giữa phía trên có tên, phần máu vừa mất màu vàng nhạt tụt dần; chết thì màn hình rung nhẹ, thanh mờ đi.
- [x] Tinh anh tây/đông (Slime Rêu, Slime Đá): có thanh máu lớn; dậm đất có báo trước; Slime Rêu bắn vòng 8 bào tử (làm chậm); Slime Đá văng mảnh đá sau khi dậm.
- [x] Nhím Đá Chúa ở Mỏ Vàng (2296, 600): lăn 3 lần liên tiếp, có tiếng báo trước; rơi 2 Vàng khối.
- [x] Ba loài mới: Nấm phun (bắn bào tử), Dơi đêm (chỉ ban đêm), Nhím đá (lăn).
- [x] Đổi người 1/2/3 ngay sau kỹ năng → đòn nối chém quanh mình.
- [x] **[22/12]** Kỹ năng và đòn thường nhỏ lại 70% theo cỡ nhân vật: còn đánh trúng dễ không, hiệu ứng có đẹp hơn không (thử đủ 5 nhân vật, F3 mở hết).
- [x] **[22/12]** Kiếm: vệt chém là vòng cung mảnh, thuôn hai đầu, đổi chiều mỗi nhát (hết giống lưỡi hái).
- [x] **[22/12]** Thương: đâm xa hơn (dài 56), nhanh hơn (0,5 giây); so với kiếm đã thấy công bằng chưa.
- [x] **[22/12]** Búa đánh thường: không còn vòng "mặt trời", không rung màn hình, chỉ có cú chạm nhỏ ở đầu búa.
- [x] **[22/12]** Thợ mỏ (hệ đất): E Địa Chấn và R Búa Nghiêm Túc có búa lớn gõ xuống; R gồng thì búa giơ trên đầu rung dần, thả ra trúng cả vòng nhỏ quanh mình lẫn đường thẳng.

## 3. Khám phá (15 phút)

- [x] Bản đồ nhỏ che chỗ chưa đi; M mở bản đồ lớn, có dòng "Rương ẩn: n/20", "Câu đố: n/7".
- [x] **[22/12]** Chỉ chuột vào biểu tượng trên bản đồ M: khung gợi ý chữ nhỏ, nền tối viền nâu.
- [x] 20 rương ẩn (**[22/12]** thêm 3: tây bắc (244, 212), nam (1000, 1300), bắc rừng (1720, 76)): tới gần thì bản đồ M đánh dấu, mở được bằng F; rương ở Tàn Tích không còn nằm trong tường.
- [x] **[22/12]** Mọi câu đố: chưa giải thì không thấy rương; giải xong rương bật lên có cột sáng, đứng sát bấm F mới nhận thưởng.
- [x] Câu đố trụ đá (tây Mỏ Vàng): bấm trụ 1 rồi trụ 3 là giải.
- [x] **[22/12]** Câu đố đẩy đá dời sang bãi cỏ trống tây nam Trại (344, 700): không bấm F, cứ đi vào đá là đá trượt 1 ô; đẩy phải 2, lên 1. Chỗ đặt có hợp ý chưa.
- [x] **[22/12]** Tàn Tích có 3 câu đố mới: đẩy đá (trái 3, lên 2), trụ đá (bấm lần lượt cả 4 trụ), phiến đá (bước lên theo số chấm 1→4, sai thì tắt hết). Chữ gợi ý của 3 câu có đè nhau không.
- [x] **[22/12]** Bếp lửa trong rừng (1544, 300): 4 bếp trong 14 giây.
- [x] **Mới:** câu đố bếp lửa (đông Mỏ Vàng, quanh 2816, 848): thắp 3 bếp trong 12 giây; để hết giờ thử xem bếp tắt và có báo.
- [x] Cột đá dịch chuyển (tây nam, đông) dùng được sau khi đã tới.
- [x] Chu kỳ ngày đêm 12 phút: đêm tối hơn, quái mạnh hơn; nấm phát sáng chỉ hái ban đêm.
- [x] **[22/12]** Ánh sáng: ban ngày sáng, ấm (sớm vàng nhạt, trưa sáng nhất, chiều ngả cam); chiều tối còn sáng ấm tới gần hết buổi rồi mới tối nhanh. Ghi nếu còn tối hoặc chói quá.
- [x] Bão: mưa, mép tối, đi chậm, có tiếng mưa.
- [x] Đàn quái di cư đi ngang bản đồ.
- [x] Tài nguyên khai thác liên tục thì mọc lại chậm dần, chữ nhắc "- đang cạn".
- [x] Rừng Nguyệt Ảnh: đài đá đón trăng → nhận Lưu Ảnh (Q hồi máu); bóng người đêm trăng; cuối chuỗi chọn giữ/tiễn các bóng (phím 1/2), chọn xong Sổ Sự Thật (J) có mảnh tương ứng.
- [x] **[22/12]** Đứng gần Đài đá đón trăng (ngày lẫn đêm) luôn có chữ nhắc việc cần làm theo tiến độ chuỗi. Duyệt câu chữ: "Đài đá đón trăng", "— hạ quái canh giữ", "Quay lại ban đêm, dùng Lưu Ảnh (Q) trên đài", "[Q] Dùng Lưu Ảnh trên đài".

## 4. Trại và công trình (20 phút)

- [x] G mở bảng xây: ô có hình công trình; đặt Kho, trạm, Nhà ở, Bếp, Giếng, Tường đá, Cổng, Ruộng thảo dược, Tháp canh.
- [x] **Nâng cấp công trình** (việc ★): lên cấp 2, 3; thấy đồ trang trí theo cấp (cờ, thùng, đèn...); trạm sinh nhanh hơn.
- [x] Thuê NPC ở trạm (50 vàng): người chở hàng đi bộ thật về Kho; đêm nghỉ, sáng làm lại.
- [x] **Mới:** Mỏ vàng sinh chậm hơn trước (~680 vàng/giờ với 1 NPC). Ghi cảm nhận: vàng còn thừa hay đã thiếu?
- [x] Bếp nấu bữa → thợ làm nhanh; lâu không nấu → thợ đói.
- [x] Thiếu chỗ ngủ (Nhà ở) → người làm chậm; thợ gacha tối đi về Nhà ở ngủ.
- [x] Giếng F hồi 30% máu cả đội; Ruộng gieo 1 thu 4; Cổng cho người qua, chặn quái.
- [x] Đột kích: có báo trước, quái đi về Trại, Tháp canh có người thì bắn; công trình hỏng sửa được bằng nguyên liệu.
- [x] Kho chứa: tên vật phẩm dài hiện "…" chứ không mất chữ đầu.
- [x] Bàn chế tạo: "Đặt thợ làm" (60 giây/món, xong vào Kho).

## 5. Kinh tế, gacha, nhân vật (10 phút)

- [x] Cửa hàng: mua/bán, nâng cấp Cửa hàng bày thêm món.
- [x] **Mới:** thương nhân lang thang (ngẫu nhiên theo ngày, ban ngày ở Trại): bảng có hình vật phẩm, giá đỏ khi thiếu vàng.
- [x] **[22/12]** Mở bảng thương nhân (F) rồi bấm Esc → chỉ đóng bảng, không bật bảng Tạm dừng.
- [x] **[22/12]** Ngày thương nhân không ghé Trại: đôi khi (30%) gặp ông ấy đứng ngoài bản đồ (rừng, các mỏ, bãi cỏ tây bắc), không có thông báo.
- [x] Rèn vũ khí +1..+5; nhiệm vụ mở vũ khí bậc Tinh Luyện.
- [x] **[22/12]** T triệu hồi (không còn là H): vòng tròn sáng khi quay, thẻ nhân vật có viền màu nghề; mục tiêu 50/50, lịch sử, đổi vàng → Tinh Vẫn (tối đa 1000 vàng/ngày).
- [x] P tổ đội, C nhân vật: cây kỹ năng mua bằng Tinh Vẫn; độ thân thiết tăng khi cùng đi. **Mới:** nền hai bảng đục, không lộ thông báo phía sau.
- [x] **[22/12]** Quay xong kết quả là các ô úp (viền vàng là nhân vật): bấm từng ô để lật, "Mở hết" lật tất cả. Lật ra nhân vật thì màn tối, cột sáng màu hệ, ảnh nhân vật (chưa có ảnh thì bóng đen), 5 sao, tên; bấm hoặc Esc để tiếp.
- [x] **[22/12]** H mở Thư viện chiến thuật: 7 mục (Câu đố, Địa hình, Quái vật, Vật phẩm, Nhân vật, Vũ khí, Công trình); cái chưa gặp hiện "???", đi gặp rồi mở lại thì có nội dung. Duyệt lời mô tả. Bảng Hệ thống có ô Thư viện; Esc đóng thư viện không bật Tạm dừng.
- [x] Việc vặt hằng ngày (4 việc) trong J.

## 6. Hệ thống (5 phút)

- [x] F5 lưu, F9 tải; thoát ra màn hình chính rồi "Tiếp tục" → đúng chỗ, đúng đồ, đúng tiến độ.
- [x] Esc → Cài đặt: toàn màn hình, âm lượng, đổi 8 phím (W/A/S/D, E, R, B, J), "Phím mặc định". **[22/12]** Danh sách phím ghi "T: Triệu hồi", "H: Thư viện chiến thuật".
- [x] **[22/12]** Màn hình chính: nhân vật đứng thấp xuống, ngang cụm nút.
- [x] **Nghe thử âm thanh:** 11 tiếng hiệu ứng (đánh, nhặt, giao diện, báo trước đòn quái...), nhạc Trại / ngoài, tiếng mưa. Ghi tiếng nào khó nghe.
- [x] Bản `.exe` xuất ra chạy được, không tự tắt (chủ dự án báo đạt ngày 2026-12-28, bản xuất 27/12).
- [x] **Thành tựu (J):** hạ slime, đào quặng, mở rương thấy thông báo; bấm nhận thưởng và Nhận tất cả; lưu rồi tải lại vẫn giữ mốc, không nhận lại được.
- [x] **Bảng mới:** J, B, Chế tạo kín màn; bấm đủ năm ô trong J; G thấy đất, đặt được công trình ở vùng trước đây bị che; nút ✕ của bản đồ (M) và Thương nhân.
- [x] **Nhiệm vụ tự nhận:** mở game mới, hạ slime thấy Thanh Trừng Slime tăng ngay; xong bấm Nhận thưởng thì nhiệm vụ biến khỏi bảng.
- [x] **Nhiệm vụ mở cùng lúc:** tới Trại, nhận thưởng Người Đến Sau thì J có xây Nhà ở, Kho chứa, triệu hồi, khảo sát, giữ căn cứ.
- [x] **Chém cây không có [F]:** 3 nhát thì đổ, đổ 2 cây được 1 gỗ; cây mọc lại; bảng H (Địa hình) có mô tả.
- [x] **Lưới ô khi xây (G):** ô đỏ/cam/xanh đúng với chỗ đặt được và không đặt được.
- [x] **Mây đen phía bắc:** lại gần thì ô [HỆ THỐNG] nhắc nhiệm vụ còn thiếu; đi ra thì mất.
- [x] **Quặng và thảo dược núi băng:** tìm và thu thập Tinh ngân, Trường sinh thảo ở sườn tây, đỉnh giữa, đỉnh đông.
- [x] **Sổ Sự Thật:** bấm từng ô manh mối đọc được, ô ??? chỉ hiện chỗ tìm, đọc rồi thì hết chấm.
- [x] **Núi băng:** hạ Nhím Đá Chúa + xong Bản Ghi Trong Tàn Tích, nhận thưởng cả hai thì mây tan; lên đỉnh gặp boss sói; đi sát mép bản đồ không lọt ra ngoài.
- [x] **Sói thường và sói tuyết:** độ khó vừa tay chưa; 6 rương ven biển tìm được không.
- [x] **Theo dõi và Gợi ý (Nhật ký):** bấm Theo dõi thì bản đồ nhỏ có dấu hoặc mũi tên, đi theo có tới đúng chỗ không; đọc gợi ý có hiểu cách làm không.
- [x] **Bầy sói:** 4 con một lúc có quá khó ở cấp thấp không; sói có kéo cả bầy ra ngoài không.
- [x] **Việc vặt random:** mỗi ngày 4 việc, sang ngày khác đổi; 4 việc có quá dài hay quá ngắn không.
- [x] **Giới hạn ngày:** bán đủ 300 vàng, mua 3 bình, thắng trận thứ 4 thì có báo; mức có quá chặt không.
- [x] **Điểm kỹ năng (C, tab Cây kỹ năng):** tải save cũ có bị mở quá điểm thì được tẩy miễn phí không; hết điểm thì có báo; lên cấp 4, 8… có thêm điểm.
- [x] **Nộp đồ (Củi cho Trại):** số gỗ có theo đúng túi không, chưa đủ 15 thì nút Nộp mờ, bấm Nộp mới mất gỗ.
- [x] **Nghỉ ở đống lửa:** F để nghỉ tới tối, tới sáng; hết 2 lượt thì có báo; bị quái đánh thức thì nghỉ tiếp được.
- [x] **Chưa tới lượt thì khóa F:** người giữ đèn, bóng người, đài đá ghi "Cần làm nhiệm vụ: …".
- [x] **Dịch chuyển (M):** bấm ◆ hiện nút "Dịch chuyển tới ...", bấm nút mới đi, bấm chỗ khác thì nút ẩn.

## 7. Đợt sửa 26–27/12

- [x] Vòng đặc biệt: khóa ai thì 5★ ra đúng người đó; chưa mở hết ô thì không quay tiếp được.
- [x] Cảnh quay trúng Sương Ly và Lạc Nhi: bốn ảnh lần lượt, ảnh cuối có sao và tên.
- [x] Chiêu E, Q, R của Sương Ly và Lạc Nhi; Q của Lạc Nhi chỉ hiện buff một lần, không có vòng.
- [x] Nhấn R: cảnh tung chiêu dài 1,2 giây.
- [x] Túi đồ, Cửa hàng (kệ gỗ, bán đồ), HUD tổ đội thu nhỏ, hình công trình và lò rèn mới.
- [x] Esc mở bảng Hệ thống; Cài đặt có Về màn hình chính và Thoát game.
- [x] Tháp Thử Thách 10 tầng: chọn tầng, sao, thưởng, thua, hết giờ.
- [x] Chế độ xây (G) ngưng thời gian, Ruộng và Dược viên nằm ngang; Nhà ở, hàng rào chỉ cản quái.
- [x] Quái đã giãn chỗ, ánh sáng chập tối, đêm, rạng sáng; Lưu Ảnh hồi 50% máu và Năng lượng.

## Ghi chú lỗi

| # | Ở đâu | Thấy gì | Đúng ra |
|---|---|---|---|
| 1 | | | |
