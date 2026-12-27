# Phân tích nhận xét của GVHD (2026-12-25)

Nguồn: `NhanXet_GVHD_Shiroi.docx`. Đối chiếu với PDF báo cáo bản 24/12, mã nguồn và git. Mới phân tích bằng cách đọc, **chưa sửa gì, chưa chạy game hay test**.

**Cập nhật cuối ngày 25/12:** lỗi lưu game, hiển thị máu 98/97, Hình 2.1/2.3/2.6 đã sửa, `.exe` đã xuất lại, hiệu năng đã đo; câu phản biện 7 nay đã có test (`test_save_recovery.gd`). Việc còn lại: `docs/VIEC_CAN_LAM_THEO_GVHD.md`.

Ký hiệu: **Đúng** = đã kiểm, thầy nói đúng; **Đúng một phần** = có chỗ cần nói lại; **Ý kiến** = đánh giá, không kiểm đúng sai được. Người làm: **[Bạn]** phải tự làm; **[Claude]** có thể làm giúp.

## 0. Ba vấn đề thầy chưa thấy, nên xử lý trước

1. **`build/Shiroi.exe` trong máy là bản 20/12 lúc 12:28.** Ngày đêm, rương ẩn (20/12 chiều), câu đố, boss Nhím Đá Chúa (21/12), xoay và dời công trình (commit 24/12) đều được thêm sau đó. Các dòng 3, 4, 5 của Bảng 3.6 không thể thử trên tệp này. Thầy yêu cầu mở đúng tệp .exe khi bảo vệ, nên phải xuất lại trước khi thử và chụp hình.
2. **Lưu game có hai lỗ hổng khi mất điện** (`scripts/save_manager.gd:229-262`):
   - Mất điện *giữa* hai lần đổi tên: chỉ còn `.replace_backup`. `load_game` đọc được bản này, nhưng nút "Tiếp tục" bị mờ vì `has_save_file` chỉ tìm tệp chính (`scripts/title_menu.gd:31`). Người chơi tưởng mất save.
   - Mất điện *sau* lần đổi tên thứ hai, trước khi xóa bản dự phòng: hai tệp cùng tồn tại, và mọi lần lưu sau đều bị từ chối ("Có bản save dự phòng cần được kiểm tra").
   - Không có test nào cho hai tình huống này; `test_step19.gd` chỉ xóa tệp dự phòng khi dọn dẹp.
3. **Bảng 2.3 ghi sai chú thích.** 1.240 vàng/giờ là số *chưa* trừ thời gian chở hàng, không phải "đã trừ". Trừ rồi còn khoảng 1.140 (92%).

## 1. Nhận xét chung

| Thầy nói | Đánh giá | Phân tích |
|---|---|---|
| Cần làm rõ nhất: minh chứng thử nghiệm và đóng góp của sinh viên so với AI | **Đúng** | Đây là trọng tâm. Hai điểm này liên quan tới tính trung thực của báo cáo, nặng hơn mọi lỗi hình thức |
| Ưu điểm: vòng chơi, lý thuyết gắn sản phẩm, xác suất đúng, có bản dự phòng, 100 tệp test, khai báo AI | **Đúng** | Đã tính lại 27,7 và 41,6 lượt: khớp. Riêng "có bản dự phòng" còn lỗ hổng ở mục 0 |
| Khi bảo vệ phải hiểu và sửa được mã | Yêu cầu | Không thể làm thay. Nên tập với đúng các hàm ở mục 5 **[Bạn]** |

## 2. Nội dung trò chơi

| Mục | Đánh giá | Phân tích và việc nên làm |
|---|---|---|
| Cốt truyện: chưa giải thích "The Lost Heir" | **Đúng** | `docs/COT_TRUYEN.md` có sẵn: nhân vật chính là người kế thừa Hệ thống, không phải huyết thống. Thêm nửa trang tóm tắt. Dễ, nên làm ngay **[Bạn]** |
| Lượng nội dung: chưa liệt kê khu vực, nhiệm vụ, thời lượng | **Đúng** | 20 nhiệm vụ = 8 Hệ thống, 5 Nguyệt Ảnh, 4 việc vặt, 3 chính/phụ. Thêm bảng khu vực và bảng nhiệm vụ **[Claude]**; thời lượng phải đo khi chơi **[Bạn]** |
| Bốn nhân vật còn tên tạm | **Đúng** | `gacha_manager.gd` vẫn ghi "Nhân vật 01, 03, 04, 05", dùng hình đổi màu. Tên và tính cách ít việc và dễ thấy; hình tốn công hơn. Bạn cần chốt tên **[Bạn]** (Đã xong 27/12: Xích Viêm, Diệp Nhi, Lão Thạch, Hoàng Cái, đều có hình riêng) |
| Độ sâu, nhịp độ: nhiều hệ thống, khó học | **Ý kiến**, hợp lý | Game đã có gợi ý một lần cho từng hệ thống và nhiệm vụ dẫn dắt, nhưng báo cáo không nói. Bổ sung vào báo cáo; phần cân bằng phải chờ người chơi thử |
| Lựa chọn Nguyệt Ảnh chưa rõ hậu quả | **Đúng một phần** | Có hậu quả nhưng nhỏ: tiễn đi thì bóng biến mất, Sổ Sự Thật thêm một mục, người giữ đèn đổi lời. Báo cáo cần viết ra, và thừa nhận chưa ảnh hưởng về sau |
| Thêm mục tiêu dài hạn, thử thách | **Ý kiến** | Đưa vào Hướng phát triển, không nên làm thêm lúc này |
| Hình ảnh chưa thống nhất, Hình 3.5 chỉ có ô màu, âm thanh đơn giản | **Đúng** | Hình 3.5 chụp 20/12; hình thu nhỏ công trình thêm 21/12, nên chụp lại là hết. Phần còn lại giữ ở mục Hạn chế |

## 3. Lỗi và thiếu sót (18 ý)

| # | Thầy nói | Đánh giá | Phân tích và cách xử lý |
|---|---|---|---|
| 1 | Bảng 3.6 đạt 11/11 nhưng không có minh chứng | **Đúng, nghiêm trọng nhất** | `THU_TAY.md` có 59 mục, 0 mục đánh dấu. Xuất lại .exe, tự thử, ghi ngày, cấu hình, lỗi, ảnh hoặc video. Dòng nào không đạt thì ghi không đạt **[Bạn]** |
| 2 | Hình 3.2–3.8 là bản cũ/gỡ lỗi | **Đúng** | Hình 3.2 và 3.6 từ 17/11, 3.7 từ 8/12, 3.4 và 3.5 từ 20/12, 3.3 và 3.8 từ 21/12. Chụp lại cả 7 hình khi thử ở ý 1 |
| 3 | Máu 120/116, 98/97 | **Đúng, 98/97 vẫn còn lỗi** | Tiểu Mộng cấp 2 có 97,2 máu; `party_ui.gd:460` làm tròn *lên* máu hiện tại (98) nhưng làm tròn *gần nhất* máu tối đa (97). Chỉ sai hiển thị. 120/116 thì chưa rõ nguyên nhân: các chỗ đã đọc đều có chặn mức tối đa, cần test xác nhận **[Claude]** |
| 4 | Khai báo AI quá ngắn; 144/149 commit | **Đúng, nghiêm trọng** | Đếm lại đúng 144/149. Phụ lục C chỉ một đoạn, còn lời cam đoan ghi "do chính em tạo ra". Lập bảng theo phân hệ và viết lại lời cam đoan. Claude lấy được số liệu từ git; phần tự làm phải do bạn khai đúng sự thật **[Bạn]** |
| 5 | Commit dồn vào 20–21/12, không khớp "lặp hằng tuần" | **Đúng** | 75/149 commit trong hai ngày. Sửa câu chữ theo thực tế và thêm bảng mốc thời gian từ git (06/11 → 24/12) **[Claude]**. Không chỉnh lịch sử git |
| 6 | Không có FPS, bộ nhớ, thời gian tải; 100–260 ms và 0,2 ms thiếu cách đo | **Đúng** | Tài liệu cũng không ghi cấu hình hay số lần đo. Đo lại trên .exe ở 3 cảnh (đứng yên, Trại nhiều công trình, đột kích), mỗi cảnh nhiều lần |
| 7 | Test 100% không chứng minh game dễ chơi; cần 5–10 người thử | **Đúng** | Làm sau khi sửa lỗi. Phiếu ngắn: thời gian chơi, chỗ bị kẹt, điểm dễ hiểu, độ khó **[Bạn]** |
| 8 | "Autoload liên kết yếu" không thuyết phục, 13 đối tượng | **Đúng** | `base_manager.gd` gọi thẳng Inventory, Wallet, Party, WorldState ở hàng chục chỗ; EventBus chỉ có 9 tín hiệu. Viết lại: *gọi thẳng* khi cần kết quả ngay (trừ nguyên liệu); *tín hiệu* khi chỉ báo sự việc (quái chết). Bỏ chữ "liên kết yếu", không cần sửa mã |
| 9 | Hình 2.6 thiếu bước | **Đúng, chỉ sai hình** | Mã làm đủ: kiểm tra Tinh Vẫn, đặt bộ đếm về 0 ở mọi nhánh ra nhân vật, xử lý trùng. Vẽ lại **[Claude]** |
| 10 | Mục 1.3.3 sai cơ chế 50/50 | **Đúng, chỉ sai chữ** | Sửa: "nếu ra nhân vật nhưng *không phải mục tiêu* thì lần ra nhân vật kế tiếp chắc chắn là mục tiêu" |
| 11 | Công thức 2.1 dương khi N = C = 0; 800/1.600 khác 680/1.240 | **Đúng** | Trạm tự sinh theo cấp, đó là chủ ý thiết kế. Chênh lệch *chỉ* do ban đêm: người làm việc 70% thời gian. 1 NPC: 400 × (0,7×2 + 0,3×1) = 680; 3 NPC: 400 × (0,7×4 + 0,3×1) = 1.240. Sửa luôn chú thích sai ở mục 0 |
| 12 | Hình 2.3 mâu thuẫn; 1..* phải là 0..* | **Đúng** | `BaseBuilding` có máu, nhận sát thương, bắn tên, sản xuất, chở hàng, nên không "chỉ hiển thị". Sửa lời mô tả và bội số |
| 13 | Hình 2.1 có 12 ca, Bảng 2.1 có 10 nhóm; thiếu đặc tả | **Đúng** | Thêm cột "ca sử dụng tương ứng" vào bảng, bỏ câu một–một; đặc tả 2–3 ca chính (đặt công trình, triệu hồi, lưu game) |
| 14 | "Dễ mở rộng" mới đạt một phần | **Đúng** | Mục 2.3.2 đã tự nhận. Sửa mục tiêu và kết luận cho khớp; chưa cần tách dữ liệu |
| 15 | Hình 3.6 là Tháp canh, 3.7 bị che, hình nhỏ | **Đúng** | Chụp bảng của trạm thật, chờ thông báo tắt, mỗi hình một hàng |
| 16 | Văn khẩu ngữ, viết tắt ý | **Đúng** | "up level", "lượm đồ", "rút tướng" ở 1.1.1; nhiều đoạn mở bằng "Hình x:". Trường yêu cầu báo cáo tự viết, nên bạn sửa, Claude chỉ ra chỗ **[Bạn]** |
| 17 | Chưa so sánh game tham khảo; thiếu nguồn Unity/GameMaker, font, ảnh | **Đúng** | Thêm bảng so sánh Stardew Valley, Genshin Impact, Shiroi. Font đang là mặc định của Godot. Nguồn ảnh mẫu do bạn cung cấp |
| 18 | Thầy nhắc `PROJECT_STATUS.md` ghi Bảng 3.6 cần xác nhận | **Đúng** | Kho mã công khai và thầy có đọc, nên báo cáo phải khớp với tài liệu trong kho |

## 4. Nội dung thừa

Cả 7 ý đều hợp lý và ít tốn công; chỗ trống dùng cho phần bổ sung ở trên.

| Thầy đề nghị | Cách làm |
|---|---|
| Bỏ đoạn mã khai báo `BaseBuilding` | Thay bằng cập nhật lưới A* cục bộ. Đây cũng là hàm thầy định hỏi, nên bạn học luôn |
| Rút gọn Node, Scene, signal, layer/mask | Giữ ví dụ cái Cổng: người đi qua, quái bị chặn |
| Bảng 2.2 trùng Hình 2.2 | Giữ bảng (chữ dễ đọc), hoặc giữ hình nếu phóng to được |
| Số 91 tệp, 26.700 dòng, 100 test lặp lại | Chỉ để ở Bảng 3.2 |
| Phụ lục B chỉ dẫn tới GitHub | Đưa bảng tóm tắt theo phân hệ |
| Phím bấm nhắc lại nhiều lần | Chỉ để ở Bảng A.1 |
| Liệt kê tính năng nhỏ ở 3.2.3, 3.2.4 | Gom vào một bảng |

## 5. Câu hỏi phản biện: ý trả lời theo mã hiện tại

1. **Chơi trên .exe, không gỡ lỗi:** xuất lại bản mới và tập nhiều lần. Kiểm tra trước là chơi thật có đủ nguyên liệu và Tinh Vẫn cho một trạm và một lượt triệu hồi.
2. **Phần nào tự viết:** nói thật, khớp với Phụ lục C mới. Tập giải thích `refresh_navigation_area` trong `npc_manager.gd`: chờ 2 khung vật lý, dò lại các ô quanh công trình, đánh dấu ô bị chặn.
3. **Kiểm tra mã AI thế nào:** cả mã và test do AI viết thì có thể cùng hiểu sai yêu cầu. Cách bù là thử tay và người chơi thử, và phần này hiện chưa có bằng chứng.
4. **Bảng 3.6 thử ngày nào, máy nào:** chưa có câu trả lời. Phải thử lại, không điền ngày bù.
5. **Công thức 1.2:** E[X] = tổng P(X > k) với k = 0…39 = tổng (1−p)^k = [1−(1−p)^40]/p = 27,7. Với 50/50: một nửa cần 1 lần ra nhân vật, một nửa cần 2, nên trung bình 1,5 × 27,7 = 41,6. Với 2% và 40 lượt, khoảng 45% trường hợp phải dùng tới bảo hiểm; lý do chọn hai số này bạn cần tự nêu, tài liệu ghi là chưa cân bằng.
6. **Sửa tệp lưu, đoán kết quả:** hiện không chống. Game ngoại tuyến, một người chơi, không có tiền thật nên chấp nhận được; hạt giống chỉ để chặn tải lại đổi kết quả. Muốn chống thì thêm mã kiểm tra (HMAC), nhưng khóa nằm trong game nên vẫn phá được.
7. **Mất điện giữa hai lần đổi tên:** đã sửa 25/12. Còn bản dự phòng thì lần mở sau tự đưa về làm tệp chính; còn cả hai tệp thì dùng bản mới và dọn bản cũ. Test `test_save_recovery.gd` dựng lại các trạng thái tệp này (không rút điện thật).
8. **Mọi đường về Kho bị chặn:** A* trả về đường rỗng, trạm chuyển sang chở theo giờ (20 giây), tức hàng vẫn về Kho. Kẹt giữa đường thì tìm lại tối đa 3 lần rồi đưa thẳng tới đích. Đây là đánh đổi để game không treo. Quái đột kích **không** dùng A*: đi thẳng tới công trình gần nhất, bị rào chặn thì phá rào. A* dùng cho dân làng, người chở hàng, thợ và bầy slime di cư.
9. **Vì sao 13 autoload, bỏ EventBus thì sao:** mỗi autoload giữ một loại trạng thái dùng chung suốt trò chơi. 16 tệp đang dùng EventBus; các nơi phát (quái chết, nhặt đồ, xây) sẽ phải gọi thẳng nhiệm vụ, thông báo, âm thanh…
10. **Đủ năm nhân vật thì còn gì, có tiền thật không:** không có tiền thật, Tinh Vẫn kiếm trong game. Trùng thì thành Tinh Hồn mở tối đa 5 bậc. Sau đó động lực yếu, nên thừa nhận.
11. **Chơi hết mất bao lâu, biết hoàn thành bằng cách nào:** chưa đo. Có lời kết bản demo, chưa có kết truyện.
12. **Giữ một trong ba thể loại:** câu quan điểm, bạn tự trả lời. Gợi ý: xây căn cứ, vì A*, sản xuất, đột kích và dân làng đều xoay quanh Trại.

## 6. Thứ tự đề xuất

1. Sửa mã: lưu game, hiển thị máu; thêm test **[Claude]**
2. Chốt tên bốn nhân vật **[Bạn]**, đưa vào game **[Claude]**
3. Xuất lại .exe **[Claude]**
4. Thử tay, đo hiệu năng, chụp hình cùng một lượt **[Bạn]**
5. Vẽ lại Hình 2.1, 2.3, 2.6; lập bảng tiến độ, khu vực, nhiệm vụ **[Claude]**
6. Viết lại Phụ lục C, lời cam đoan, văn phong **[Bạn]**
7. Mời 5–10 người chơi thử, đưa kết quả vào báo cáo **[Bạn]**
8. Tập trả lời và tập sửa mã **[Bạn]**
