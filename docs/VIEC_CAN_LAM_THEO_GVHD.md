# Việc cần làm theo góp ý của thầy

Lập 2026-12-25. Bạn tự làm, xong mục nào thì đánh `[x]`. File Word **chưa bị sửa gì**. Lý do của từng mục: `docs/PHAN_TICH_NHAN_XET_GVHD.md`.

> **27/12/2026:** các việc sửa chữ, bảng, hình ở bước 2–6 và 7b–7e đã đưa vào `docs/bao_cao/BaoCao_DACN_Shiroi_sua_2712.docx`, trừ những chỗ tô vàng trong file đó. Các ô bên dưới chưa đánh dấu lại, chờ chủ dự án duyệt.

## Đã xong, không phải làm lại

- Lưu game khi mất điện: nút Tiếp tục không còn mờ, không còn bị chặn lưu.
- Máu 98/97: nay hiện 97/97. Trường hợp 120/116 không tái hiện được; test 6 nhân vật ở mọi cấp 1–20 và khi đổi người đều không vượt mức.
- Nhiệm vụ Triệu Hồi ghi nhầm "Nhấn H", đã đổi thành "Nhấn T".
- Kiểm thử tự động 25/12/2026: 107/107 tệp, 2.347/2.347 mục đạt.
- Xuất lại `build/Shiroi.exe` (25/12/2026, 20:48, ~120 MB). **Chưa ai chơi thử bản này.**
- Bảng Nhiệm vụ (J), Túi đồ (B), Chế tạo nay phủ kín màn; bảng Xây dựng (G) thu gọn bên trái. Hình cũ của các bảng này trong báo cáo cần chụp lại.
- Mục Thành tựu trong bảng Nhiệm vụ (J): 37 thành tựu, 65 mốc, thưởng 5–10 Tinh Vẫn; hình `docs/screenshots/thanh_tuu.png`. Có thể đưa vào báo cáo ở phần nhiệm vụ và mục tiêu dài hạn.
- Tắt F3 trong bản `.exe`: bấm F3 không còn mở bảng gỡ lỗi. Chạy từ Godot thì F3 vẫn dùng được.
- Vẽ hình riêng cho Trại gỗ, Mỏ đá, Mỏ sắt, Mỏ vàng (ảnh thử: `docs/screenshots/cong_trinh_moi.png`).
- Vẽ lại Cửa hàng, Giếng, Bếp, Ruộng theo góc chéo cho cùng kiểu với các công trình khác (ảnh thử: `docs/screenshots/cong_trinh_goc_cheo.png`).
- Vẽ lại Hình 2.1, 2.3, 2.6 trong `docs/bao_cao/src/fig/`. Bạn chỉ cần thay vào Word.

## Bước 1. Thử game trên `build/Shiroi.exe` (làm trước, vì cần số liệu và hình)

- [x] (chủ dự án báo 27/12) Chơi mới từ đầu: qua đêm đầu, xây một trạm, triệu hồi một lượt. Đây là câu hỏi 1 của thầy.
- [ ] Thử 11 dòng của Bảng 3.6. Mỗi dòng ghi: ngày, kết quả, lỗi gặp, tên ảnh hoặc video. Không đạt thì ghi không đạt.
- [ ] Đánh dấu `docs/THU_TAY.md` (88 mục, đã đánh dấu 87 mục theo lời chủ dự án ngày 27/12, còn 1: bản .exe mới). Thầy có đọc tệp này.
- [ ] Ghi thời gian chơi hết nội dung hiện có (thầy hỏi ở phần nội dung và câu 11).
- [ ] Mời 5–10 người chơi thử. Hỏi: chơi bao lâu, kẹt ở đâu, có hiểu cách chơi không, khó hay dễ, thích và không thích gì.

Cấu hình máy để ghi: Intel Core i5-11400H, 16 GB RAM, NVIDIA RTX 3050 Laptop, Windows 11.

## Bước 2. Chụp lại hình

Tránh ở mọi hình: chữ "(Debug)", máu 9999, thông báo che bảng, gợi ý phím cũ. Mỗi hình đặt một hàng riêng cho dễ đọc.

- [ ] **3.2 Màn hình chơi:** thấy thẻ nhân vật, ô E/R, bản đồ nhỏ; máu không vượt tối đa.
- [ ] **3.3 Boss Nhím Đá Chúa:** thấy thanh máu boss phía trên và vạch đỏ báo hướng lăn.
- [ ] **3.4 Tàn Tích ban đêm.**
- [ ] **3.5 Bảng xây dựng (G):** bản mới có hình từng công trình thay cho ô màu.
- [ ] **3.6 Giao việc cho trạm:** mở ở Trại gỗ hoặc mỏ, *không* phải Tháp canh.
- [ ] **3.7 Triệu hồi (T):** thấy tiêu đề, nút Quay 1/10 lượt, Mục tiêu, Lịch sử.
- [ ] **3.8 Rừng Nguyệt Ảnh:** đài đá ban đêm, lúc làm nghi thức.

Ảnh dùng tạm nếu cần: `docs/screenshots/bc_*.png`. Chúng được chụp bằng script chứ không phải từ `.exe`; `bc_boss.png` chưa có vạch đỏ.

## Bước 3. Sửa chỗ sai trong báo cáo

- [ ] **Lời cam đoan:** bỏ "do chính em tạo ra". Gợi ý: "do em thực hiện dưới sự hướng dẫn của giảng viên, có sử dụng công cụ trí tuệ nhân tạo trong phạm vi khai báo ở Phụ lục C".
- [ ] **Lời mở đầu, "lặp hằng tuần":** sửa theo thực tế, khoảng một nửa số commit nằm trong hai ngày 20–21/12.
- [ ] **1.3.3, vòng đặc biệt (đổi 27/12):** ghi rõ 50/50 chỉ áp dụng cho vòng thường; vòng đặc biệt khóa ai thì chắc chắn ra người đó.
- [ ] **1.3.3, cơ chế 50/50:** "Nếu nhân vật ra không phải mục tiêu thì lần ra nhân vật kế tiếp chắc chắn là mục tiêu".
- [ ] **1.3.2, số liệu A\*:** thay bằng số ở bảng hiệu năng bên dưới, kèm cấu hình và số lần đo.
- [ ] **2.1.1:** thay Hình 2.1. Hình mới có 10 ca, đánh số trùng 10 nhóm của Bảng 2.1, nên câu một–một giờ đúng.
- [ ] **2.2.1 và 3.3.3, "liên kết yếu":** bỏ. Viết: gọi thẳng khi cần kết quả ngay (BaseManager hỏi túi đồ có đủ nguyên liệu); dùng tín hiệu khi chỉ báo sự việc cho nhiều nơi (quái chết, nhặt đồ).
- [ ] **2.2.2, Hình 2.3:** thay hình (đã đổi thành 0..\*). Bỏ ý BaseBuilding "chỉ để hiển thị"; viết: BaseManager quản lý việc đặt và trừ nguyên liệu, BaseBuilding giữ máu, cấp, sản xuất và vận chuyển của từng công trình.
- [ ] **2.2.4, Hình 2.6:** thay hình. Thêm vào phần chữ: kiểm tra đủ Tinh Vẫn; đặt bộ đếm về 0 mỗi khi ra nhân vật; trùng thì nhận Tinh Hồn, đủ 5 bậc thì đổi thành 25 Tinh Vẫn.
- [ ] **2.3.3, công thức 2.1:** thêm hai ý:
  - Trạm không có người vẫn sinh hàng theo cấp L, đây là chủ ý.
  - Người chỉ làm ban ngày, 70% thời gian. 1 NPC: 400 × (0,7 × 2 + 0,3 × 1) = 680. 3 NPC: 400 × (0,7 × 4 + 0,3 × 1) = 1.240.
- [ ] **Bảng 2.3, dòng 1.240:** đổi "Đã trừ thời gian chở hàng" thành "Chưa trừ thời gian chở hàng (trừ rồi còn khoảng 1.140)".
- [ ] **Mục tiêu "dễ mở rộng":** ghi đạt một phần. Thêm nhiệm vụ chỉ sửa dữ liệu; thêm công trình phải sửa BaseManager; chỉ số quái, nhân vật còn trong mã.
- [ ] **3.3.1, 3.1.2:** cập nhật 107 tệp, 2.347 mục, ngày 25/12/2026.
- [ ] **Bảng 3.6, 3.3.3, Kết luận:** chỉ ghi "thử tay đạt" sau khi xong bước 1.

## Bước 4. Bổ sung vào báo cáo

- [ ] **Tóm tắt cốt truyện, khoảng nửa trang** (lấy từ `docs/COT_TRUYEN.md`): người Việt bị hút tới Shiroi Arika; Kuro xóa sổ nền văn minh khi nó đạt đỉnh; Hệ thống do một cường giả để lại; nhân vật triệu hồi là ký ức người xưa. "The Lost Heir" là người kế thừa Hệ thống, không phải huyết thống. Truyện hiện dừng ở Rừng Nguyệt Ảnh.
- [ ] **Hình Sổ Sự Thật:** `so_su_that.png` là giao diện cũ; từ 2026-12-26 Sổ là bảng ô manh mối, chụp lại hoặc dùng `docs/screenshots/so_su_that_manh_moi.png`.
- [ ] **Hậu quả lựa chọn Nguyệt Ảnh:** giữ lại thì các bóng vẫn hiện ban đêm; tiễn đi thì bóng mất, Sổ Sự Thật thêm một mục, người giữ đèn đổi lời. Chưa ảnh hưởng về sau.
- [ ] **Bảng khu vực:** Trại, Khu Rừng (Nguyệt Ảnh), Mỏ Đá, Mỏ Sắt, Mỏ Vàng, Tàn Tích (6 khu có tên trong `main.tscn`), thêm vùng tây nam và phía đông có quái riêng. Mỗi nơi ghi tài nguyên, quái, việc để làm.
- [ ] (27/12: đã bỏ nhiệm vụ Dấu Vết Trong Rừng, nay còn 29 nhiệm vụ) **Bảng nhiệm vụ (20):** 8 Hệ thống, 5 Nguyệt Ảnh, 4 việc vặt hằng ngày, 3 nhiệm vụ khác (Thanh Trừng Slime, Dấu Vết Trong Rừng, Lửa Rèn Tinh Luyện).
- [ ] **Hướng dẫn người mới:** nêu gợi ý hiện một lần cho từng hệ thống và chuỗi nhiệm vụ Hệ thống dẫn từng bước.
- [ ] **Đặc tả 2–3 ca sử dụng chính** (đặt công trình, triệu hồi, lưu game): điều kiện trước, luồng chính, luồng lỗi, kết quả.
- [ ] **Bảng tiến độ:** dùng bảng dưới.
- [ ] **Bảng hiệu năng:** dùng bảng dưới.
- [ ] **Kết quả người chơi thử** từ bước 1.
- [ ] **So sánh trò chơi tham khảo:** Stardew Valley, Genshin Impact, Shiroi; mỗi trò ghi điểm học hỏi và điểm riêng.
- [ ] **Nguồn trích dẫn** (đã kiểm link mở được): Godot `https://godotengine.org/license/`; Unity `https://docs.unity3d.com/Manual/Unity2D.html`; GameMaker `https://gamemaker.io/en/get`; `https://www.stardewvalley.net/`; `https://genshin.hoyoverse.com/en/`. Font là phông mặc định của Godot. Nguồn ảnh mẫu do bạn ghi.
- [ ] **Phụ lục C, khai báo AI theo phân hệ:** các cột *Phân hệ | AI làm gì | Em tự làm gì | Em kiểm tra, sửa thế nào*. Các dòng: chiến đấu, bản đồ, căn cứ, dân làng và A\*, triệu hồi, nhiệm vụ và cốt truyện, giao diện, hình ảnh, âm thanh, kiểm thử, báo cáo. Nêu rõ 144/149 commit có Claude là đồng tác giả. Khai đúng sự thật.
- [ ] **Phụ lục B:** đưa bảng tóm tắt theo nhóm vào, số lấy từ `docs/KET_QUA_KIEM_THU.md` (đã cập nhật).

### Bảng tiến độ (đếm từ git, 149 commit tới 24/12)

| Giai đoạn | Commit | Kết quả |
|---|---|---|
| 06–10/11 | 18 | Nền game, triệu hồi, tổ đội, trạm khai thác, đột kích, đêm đầu |
| 13–24/11 | 33 | Bản đồ lục địa, màn hình chính, cấp độ, giao diện, giao việc cho thợ |
| 01–15/12 | 7 | Vũ khí, bảng nhân vật, bộ kỹ năng, cửa hàng |
| 19–21/12 | 87 | Cây kỹ năng, ngày đêm, thời tiết, câu đố, chuỗi Nguyệt Ảnh, boss, âm thanh |
| 22–24/12 | 4 | Chỉnh hiệu ứng kiếm, xoay và dời công trình, báo cáo |

### Bảng hiệu năng (đo 25/12/2026)

Điều kiện: máy ở bước 1, cửa sổ 1280×720, tắt đồng bộ dọc, bản xuất phát hành. Bản đo cùng mã với `Shiroi.exe`, chỉ thêm nút đo. Mỗi lần đo 5 giây.

| Cảnh | FPS trung bình | 99% khung hình nhanh hơn | Số lần đo |
|---|---|---|---|
| Trại trống | 93–137 | 11–19 ms | 4 |
| Trại có 24 công trình | 101–126 | 14–16 ms | 4 |
| 20 quái đột kích | 89–111 | 15–18 ms | 3 |

- Từ lúc mở tới khung hình đầu: khoảng 5 giây (2 lần). Bộ nhớ cao nhất: 385 MB (1 lần).
- Dò lưới đường cả bản đồ: trung vị 95–101 ms, từ 80 tới 117 ms (2 lượt, mỗi lượt 10 lần).
- Dò cục bộ quanh công trình: trung vị 0,11–0,12 ms, lớn nhất 0,33 ms (2 lượt, mỗi lượt 100 lần).

## Bước 5. Lược bỏ

- [x] (đã làm 25/12/2026) Đoạn mã khai báo `BaseBuilding` ở 1.2.1. Thay bằng `refresh_navigation_area` (`scripts/npc_manager.gd:146`), đặt ở 1.3.2.
- [ ] Phần giới thiệu Node, Scene, signal, layer/mask: chỉ giữ cách dùng trong Shiroi, ví dụ cái Cổng.
- [ ] Bảng 2.2 hoặc Hình 2.2: giữ một.
- [ ] Các số 91 tệp, 26.700 dòng, số test: chỉ để ở Bảng 3.2.
- [ ] Phím bấm trong mục 3.2: bỏ, đã có Bảng A.1.
- [ ] Tính năng nhỏ ở 3.2.3, 3.2.4 (mua lại 50%, luyện +1 đến +5, lịch sử 50 lượt): gom vào một bảng.

## Bước 6. Văn phong

- [ ] "up level" → lên cấp; "lượm đồ" → thu thập vật phẩm; "rút tướng" → triệu hồi nhân vật; "tướng" → nhân vật; "bắt ta phải xây nhà thủ" → buộc người chơi xây công trình phòng thủ.
- [ ] Các đoạn mở đầu bằng "Hình x.y:" ở 1.1.1, 2.2.2, 2.2.3, 2.2.4, 3.2: viết thành câu, ví dụ "Hình 2.5 trình bày…".
- [ ] Các đoạn kiểu "Godot: …", "FSM: …", "Kiểm thử: …": viết thành câu có chủ ngữ, vị ngữ.
- [ ] Lỗi chữ ở 3.1.1: "Toàn bộ mã nguồn code".

## Bước 7. Game

- [ ] (27/12: đã xong tên và hình, còn tính cách) **(Hoãn, chủ dự án chốt 25/12: làm khi thêm model nhân vật)** Nếu nộp báo cáo trước khi làm, ghi vào Hạn chế là bốn nhân vật còn tên và hình tạm. Đặt tên, tính cách và hình cho bốn nhân vật còn tên tạm: 01 thợ rèn (lửa, búa), 03 tiều phu (gió, cung), 04 thợ mỏ (đất, búa), 05 lính canh (đất, thương). Tên nằm ở `scripts/gacha_manager.gd`, mảng `CHARACTERS`. Đổi xong phải xuất lại `.exe` và chụp lại Hình 3.7.
- [ ] Đưa vào Hướng phát triển, chưa cần làm: hồi kết, mục tiêu dài hạn, chế độ thử thách, hình ảnh thống nhất, nhạc riêng.

## Bước 7b. Hình ảnh: khai báo nguồn gốc và làm cho thống nhất

### Phụ lục C hiện khai sai và thiếu

Phụ lục C ghi "các công trình xây dựng nhờ Claude sinh mã". Thực tế có **ba kiểu**: 4 loại cắt từ ảnh AI, 3 mỏ là ảnh AI được mã vẽ thêm, 8 loại vẽ hoàn toàn bằng mã. Cột "Theo kho mã" lấy từ chú thích trong mã và tài liệu; cột cuối chỉ bạn biết.

| Loại hình | Theo kho mã | Bạn xác nhận |
|---|---|---|
| Nhà ở (3 cấp), Kho chứa, Tháp canh, Dược viên | Cắt từ ảnh AI `ai_buildings.webp` | Dùng AI nào? |
| Mỏ đá, Mỏ sắt, Mỏ vàng | Nền hang đá cắt từ ảnh AI, phần còn lại vẽ thêm bằng mã (`make_building_art.gd`, 25/12) | Dùng AI nào? |
| Trại gỗ, Cửa hàng, Giếng, Bếp, Ruộng, Hàng rào, Tường đá, Cổng | Vẽ bằng mã (`make_building_art.gd`, 22/12; Trại gỗ, Cửa hàng, Giếng, Bếp, Ruộng vẽ lại 25/12) | Bạn góp ý, sửa gì? |
| Bàn rèn, đống lửa, cây, quặng, bụi quả, cầu gỗ | Cắt từ ảnh AI `assets/tiles/source/` | Dùng AI nào? |
| Ô nền, nước, vách đá, bản đồ | Vẽ bằng mã (`gen_world_art.gd`) | Bạn vẽ ranh vùng chơi, bố cục nào? |
| Shiroi, Tiểu Mộng (toàn thân, 8 hướng) | **Mâu thuẫn:** chú thích công cụ ghi "AI vẽ", nhật ký ghi Tiểu Mộng do "chủ dự án vẽ" | Tự vẽ, hay AI vẽ theo mẫu tự vẽ? |
| Quái và boss (13 ảnh) | Vẽ bằng mã (`make_enemy_sprites.gd`) | |
| Biểu tượng nút (túi, bản đồ, lưu…) | Ảnh bạn gửi, ghi là "AI hoặc tự vẽ" | Cái nào tự vẽ? |
| Biểu tượng kỹ năng, khung gỗ | Vẽ bằng mã, theo kiểu bạn chọn | |
| Vật phẩm (10 ảnh `assets/items/`) | **Không ghi nguồn**, có từ 06/11 | Lấy từ đâu? |
| Âm thanh (18 WAV) | Tổng hợp bằng mã (`make_sfx.gd`), không tải về | |

- [ ] Điền cột cuối, rồi đưa bảng này vào Phụ lục C. Không nhớ chắc thì ghi "có dùng AI".
- [ ] Giữ bản phác thảo hoặc ảnh mẫu tự vẽ để đưa thầy xem khi được hỏi.
- [ ] Chọn một cách ghi cho hình "vẽ bằng mã": mã đó cũng do Claude viết, nên không tính là tự vẽ.

### Vì sao hình trông lộn xộn

- (Đã xử lý 25/12) Trước đây công trình vẽ bằng mã nhìn thẳng, công trình từ ảnh AI nhìn chéo. Nay chỉ Hàng rào, Tường đá, Cổng còn nhìn thẳng để nối liền nhau.
- Nhân vật chibi mịn, nhiều chi tiết; quái và công trình là pixel thô.
- (Đã xử lý 27/12) Bốn nhân vật thường trước dùng hình Shiroi đổi màu; nay đều có hình và tên riêng: Xích Viêm, Diệp Nhi, Lão Thạch, Hoàng Cái.

### Nên sửa, theo thứ tự ít công mà dễ thấy

- [x] Trại gỗ có hình riêng, khác Kho chứa (đã làm 25/12).
- [x] Ba mỏ phân biệt được bằng mắt (đã làm 25/12).
- [x] Vẽ lại Cửa hàng, Giếng, Bếp, Ruộng theo góc chéo (đã làm 25/12).
- [ ] Hình riêng cho bốn nhân vật còn lại (làm chung với bước 7).
- [ ] Chỗ nào không kịp thì ghi rõ vào Hạn chế, kèm lý do: hình lấy từ nhiều nguồn.

## Bước 7c. Ý của thầy còn sót ở bản trước

- [ ] **Báo cáo quá cô đọng, nhiều chỗ chỉ là gạch ý:** không chỉ sửa từ, mà mỗi mục cần đủ: làm gì, vì sao chọn cách đó, kết quả.
- [ ] **Cân bằng:** ghi rõ hiện mới cân bằng bằng công thức; sau khi có người chơi thử thì nêu đã chỉnh gì theo góp ý.
- [ ] **Kiểm thử tự động:** thêm câu nói rõ 100% chỉ chứng minh logic, không chứng minh game dễ chơi hay cân bằng.
- [ ] **Giá trị chơi lại:** thừa nhận còn ít nhân vật và chưa có hồi kết.
- [ ] **Âm thanh:** ghi là tự tổng hợp bằng mã, còn đơn giản.
- [ ] **Cách kiểm tra mã AI:** viết thành một đoạn, vì thầy hỏi thẳng ở câu 3.

## Bước 7d. Ý bổ sung sau lần đọc lại thứ hai

**Nội dung trò chơi**
- [ ] **Bản đồ có bị trống không:** đã đếm trong game 25/12/2026, chỉ còn chép vào báo cáo.

  | Khu (vùng đang mở) | Quái | Rương | Câu đố | Tài nguyên |
  |---|---|---|---|---|
  | Trại | 3 | 0 | 0 | 9 |
  | Khu Rừng | 3 | 2 | 1 | 14 |
  | Mỏ Đá | 3 | 1 | 0 | 6 |
  | Mỏ Sắt | 1 | 1 | 0 | 9 |
  | Mỏ Vàng | 4 | 0 | 1 | 9 |
  | Tàn Tích | 2 | 1 | 3 | 13 |
  | Phía tây | 10 | 2 | 1 | 73 |
  | Phía đông | 6 | 1 | 1 | 43 |
  | Phía nam (ven biển) | 1 | 1 | 0 | 23 |
  | Đường giữa các khu | 4 | 0 | 0 | 39 |
  | **Tổng** | **37** | **9** | **7** | **238** |

  Quái đếm lúc ban ngày, gồm cả boss, chưa tính 4 dơi chỉ ra ban đêm. Còn 96 điểm (gồm điểm Tinh ngân) nằm ở vùng chưa mở, không tính. Từ một ô bất kỳ tới quái, rương, câu đố hoặc điểm khám phá gần nhất, tính theo đường chim bay với tốc độ đi bộ 110: một nửa số ô dưới 1,2 giây, 90% dưới 2,4 giây, xa nhất khoảng 5 giây; đi thật sẽ lâu hơn. Chỗ thưa nên thừa nhận: phía đông xa và ven biển phía nam.
- [ ] **Tính cách cho cả năm nhân vật:** Tiểu Mộng cần chủ dự án cho ý, Claude viết chi tiết; bốn người còn lại chờ model (đã hoãn). Bảng năm nhân vật trong báo cáo: tên, nghề, hệ, tính cách.
- [ ] **Giới thiệu hệ thống theo nhiệm vụ:** ba nhiệm vụ hướng dẫn đã hoãn; ghi vào Hướng phát triển (câu mẫu ở dưới).
- [ ] **Hướng phát triển (mục 3 phần Kết luận):** báo cáo chưa có ý về Trại. Câu mẫu, gộp luôn mục trên: "Bổ sung nhiệm vụ hướng dẫn cho trạm khai thác, đổi đội, chế tạo vũ khí, cửa hàng và nâng cấp; mở thêm nhiều hướng phát triển Trại để người chơi tự chọn, như thiên về sản xuất, phòng thủ hoặc buôn bán." (Ba hướng là Claude gợi ý, đổi được.)

**Báo cáo**
- [ ] **Bảng tiến độ phải có cả kế hoạch:** thêm cột "Dự định" cạnh cột "Kết quả", lấy từ kế hoạch hoặc phiếu theo dõi tiến độ của bạn. Giải thích vì sao việc dồn vào 20–21/12.
- [ ] **Công thức 2.1:** ghi thêm giả định chở hàng 60 giây mỗi chuyến, trạm dừng sinh hàng khi chở, và quặng đổi 10 vàng.
- [ ] **Mục 3.2.1:** báo cáo nói màn hình chơi có "nhiệm vụ đang theo dõi", nhưng giao diện hiện tại không có. Bỏ ý này khi thay Hình 3.2.
- [ ] **Tệp lưu đọc và sửa được:** thêm vào Hạn chế, kèm lý do chấp nhận (ngoại tuyến, một người chơi, không có tiền thật).
- [ ] **Vì sao 2% và 40 lượt:** thêm một câu vào 1.3.3 (câu phản biện 5). Lần đầu dự án dùng 8% và bảo hiểm 30, sau đó giảm vì ra quá nhiều.
- [ ] **Triệu hồi không có tiền thật:** ghi rõ trong báo cáo (câu phản biện 10).

**Buổi bảo vệ**
- [x] Tắt F3 trong bản phát hành (đã làm 25/12).
- [ ] Mang đúng tệp `.exe` đã dùng để điền Bảng 3.6; sửa game sau đó thì phải xuất và thử lại.
- [ ] Chuẩn bị câu "biết mình hoàn thành bằng cách nào": xong nhiệm vụ Bản Ghi Trong Tàn Tích thì có lời kết bản demo.

## Bước 7e. Game đổi trong đợt làm ngày 26/12, báo cáo cần khớp theo

- [ ] **Chụp hình sau đợt này:** hình cũ của Trại, xây dựng, Kho, Cửa hàng, Chế tạo, Nhân vật, Triệu hồi, Cài đặt đều đã khác.
- [ ] **Triệu hồi:** có thêm vòng đặc biệt (15 Tinh Vẫn, 40 lượt, đếm riêng), đã đủ hình hai nhân vật Sương Ly (Băng) và Lạc Nhi (Ánh sáng) từ 2026-12-27, mở sau khi hạ Thủ Lĩnh Slime. Báo cáo ghi thêm hai nhân vật và hai nguyên tố mới (6 nguyên tố, 15 cặp phối hợp).
- [ ] **Chỉ số:** nhân vật có thêm phòng ngự và hồi mana (bảng ở `docs/NHAN_VAT.md`); kiểm lại công thức sát thương nếu báo cáo có ghi.
- [ ] **Kinh tế:** nhiệm vụ chính, phụ, hằng ngày cho Tinh Vẫn khác trước; vàng từ quặng tối đa 600 mỗi ngày (`docs/KINH_TE.md`).
- [ ] **Nền công trình:** nay vuông 2×2 đến 4×4, rào và tường từng ô; kiểm lại các số 4×3, 3×2, 2×1 trong báo cáo.
- [ ] **Tháp Thử Thách 10 tầng:** chức năng mới, thêm vào danh sách chức năng nếu muốn (`docs/THAP_THU_THACH.md`).
- [ ] **Số kiểm thử:** lấy lại từ `docs/KET_QUA_KIEM_THU.md`.
- [ ] **Phụ lục nguồn hình và âm thanh:** 6 hình công trình vẽ lại bằng code; âm thanh chiến đấu tổng hợp bằng code.

## Bước 8. Hoàn tất và chuẩn bị bảo vệ

- [ ] Cập nhật mục lục, danh mục bảng và hình; kiểm lại số thứ tự; xuất PDF.
- [ ] Đẩy mã và tài liệu mới lên GitHub để khớp với báo cáo.
- [ ] Tập trả lời 12 câu hỏi (mục 5 của `docs/PHAN_TICH_NHAN_XET_GVHD.md`).
- [ ] Tập mở `refresh_navigation_area`, giải thích từng bước và sửa thử một yêu cầu nhỏ.
