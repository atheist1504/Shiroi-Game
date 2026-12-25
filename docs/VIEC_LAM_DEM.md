# Việc làm trong đêm (bàn 2026-12-26)

**Trạng thái: chủ dự án đã nhắn "chốt, làm đi" ngày 2026-12-26 lúc 3:50. Đang làm.**

- Dừng khi hạn mức tuần tới 85% (chừa cho báo cáo); hạn mức tuần làm mới 18:00 ngày 27/12 rồi làm tiếp.
- Thứ tự: xây dựng (1–5, 8, 9) → phiên bản và save (18, 19) → các bảng, số lượng, đồ trong Kho, Tinh Vẫn, vàng, giới thiệu (6, 11–13, 15, 20, 21, 21b, 21c) → chiến đấu, vòng triệu hồi, cảnh R (14, 16, 17) → âm thanh, vẽ 6 hình, tháp (21d, 10, 22).

## Tiến độ

- Xong 1–5, 8, 9 (xây dựng). Test mới `test_building_grid` 26/26, các test căn cứ liên quan đạt. Trại lúc đầu chứa ≥11 công trình, không chật. Sửa thêm: thợ đứng chéo góc nhà không tìm được đường vào; dời nhà thì lưới đường dò lại.

- Xong 18, 19 (số phiên bản, bảo vệ save). Test mới `test_save_version` 12/12.

- Mục 11, 11b, 12, 13, 15, 6, 20, 21, 21b, 21c xong (2026-12-26). Tự chọn: nâng cấp và sửa công trình cũng dùng được đồ trong Kho; quặng vàng vượt 600 mỗi ngày thì không ra vàng nữa.

- Mục 14, 16, 17 và 10 xong (2026-12-26). Tự chọn: hai nhân vật đặc biệt tạm là Nước / Lính canh và Lửa / Dược sư; vòng đặc biệt ghi Sắp ra mắt tới khi có đủ hình ở assets/characters/gacha_special_01 và _02; chiêu Q không tốn Năng lượng.

- Mục 21d xong (2026-12-26), chưa nghe thử bằng tai.

- Mục 22 xong (2026-12-26). Tự chọn: cổng ở (1084, 132) cạnh chỗ Thủ Lĩnh Slime; vào tầng cũng hồi đầy máu.

- Xong cả danh sách (2026-12-26, trước sáng): 116 tệp test, 2669/2669 mục đạt; đã xuất lại build/Shiroi.exe.

(Xong mục nào ghi vào đây, kèm commit.)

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

**11b. Cửa hàng toàn màn hình** (chủ dự án duyệt 2026-12-26)
- Kín màn, cùng kiểu Túi đồ và Kho, nút ✕ góc phải; lưới món bên trái, chi tiết món bên phải, ô to hơn.
- Giữ nguyên: nút Mua / Bán, các nhóm hàng, giá, giảm giá, nâng cấp Cửa hàng, dòng giới hạn bán trong ngày.

**12. Chọn số lượng** (chủ dự án yêu cầu 2026-12-26)
- Thêm ô số lượng và nút "Hết" (nhiều nhất làm được), cùng kiểu Cửa hàng, ở: Chế tạo (nguyên liệu và công thức làm nhiều được; vũ khí vẫn từng cái) và dùng Bình kinh nghiệm ở bảng Nhân vật (không cho chọn quá số cần để đạt cấp tối đa).
- Nguyên liệu hiện theo số lượng đã chọn; không cho chọn quá số làm được hay quá giới hạn ngày.
- **Cửa hàng** (chủ dự án yêu cầu): ô số lượng đã có ở cả Mua và Bán, thêm nút "Hết". Bán: hết số đang có, không quá giới hạn vàng còn lại trong ngày. Mua: nhiều nhất theo số vàng đang có và giới hạn ngày.
- Đã có sẵn, giữ nguyên: vứt đồ trong Túi đồ, Kho. Không thêm: triệu hồi (đã có 1 và 10), thương nhân lang thang (mỗi món tối đa 2 cái), đổi Tinh Vẫn (tối đa 2 lần/ngày), nấu bữa (mỗi lần một bữa).

**13. Mỗi lúc chỉ mở một bảng** (chủ dự án yêu cầu 2026-12-26)
- Đang mở một bảng hoặc đang ở chế độ xây (G) thì phím của bảng khác (B, J, P, C, H, T, M, G) không có tác dụng. Kiểm ở mọi bảng, kể cả Kho, Cửa hàng, Chế tạo, bảng công trình.
- Phím của chính bảng đó và Esc vẫn đóng như cũ. Đang xây thì Esc hoặc G thoát, chuột phải hủy món đang cầm.
- Claude đề xuất: phím bị chặn thì hiện nhắc ngắn "Thoát xây dựng (G) trước đã." khi đang xây; ở bảng khác thì im lặng.
- Test: thử mọi cặp phím, không cặp nào mở được hai bảng.

**14. Phòng ngự và hồi mana riêng từng nhân vật** (chủ dự án duyệt 2026-12-26; số ước lượng, chỉnh sau khi chơi thử)

| Nhân vật | Máu (có sẵn) | Tấn công (có sẵn) | Phòng ngự | Hồi mana |
|---|---|---|---|---|
| Nhân vật chính | 100 | 20 | 10% | ×1,0 |
| Nhân vật 01, Thợ rèn | 110 | 26 | 10% | ×0,9 |
| Tiểu Mộng, Dược sư | 90 | 16 | 5% | ×1,3 |
| Nhân vật 03, Tiều phu | 105 | 22 | 5% | ×1,1 |
| Nhân vật 04, Thợ mỏ | 130 | 18 | 15% | ×0,9 |
| Nhân vật 05, Lính canh | 150 | 15 | 25% | ×0,8 |

- Phòng ngự là phần trăm sát thương được giảm, không tăng theo cấp; nhân tiếp với khiên và cây kỹ năng như hiện có.
- Mana tối đa giữ 100 cho mọi người (chiêu R tốn 100).
- Bảng Nhân vật (C) hiện đủ Máu, Tấn công, Phòng ngự, Hồi mana.

**15. Xây và chế tạo dùng được đồ trong Kho** (chủ dự án duyệt 2026-12-26)
- Khi nhân vật ở trong Trại: tính cả đồ trong túi và trong mọi Kho; trừ túi trước, thiếu mới lấy từ Kho. Ngoài Trại chỉ tính đồ trong túi.
- Áp dụng cho xây công trình và chế tạo. Số nguyên liệu trên bảng hiện tổng túi + Kho.
- Trừ đồ phải trọn vẹn: không đủ thì không mất gì ở cả hai nơi.
- Không đổi: nộp đồ nhiệm vụ và bán ở Cửa hàng vẫn chỉ tính trong túi.

**16. Vòng triệu hồi đặc biệt** (chủ dự án yêu cầu 2026-12-26; đã duyệt cả gói)
- Chủ dự án chốt: thêm trong bảng Triệu hồi (T); chỉ có 2 nhân vật; **15 Tinh Vẫn mỗi lượt** (chủ dự án đổi từ 20); model chủ dự án thêm sau.
- Hai nhân vật: nữ chiến binh dùng kiếm (tóc trắng, giáp trắng xanh) và mục sư (tóc vàng, mũ trắng): buff tấn công, hồi máu, hồi mana mạnh, gây hiệu ứng xấu cho quái.
- Luật vòng (đã duyệt): tỉ lệ nhân vật 2% như vòng thường, chắc chắn có sau **40 lượt** như vòng thường (chủ dự án chốt), đếm bảo hiểm riêng; chọn mục tiêu như vòng thường; hai nhân vật này không ra ở vòng thường. Chưa có model thì vòng hiện "Sắp ra mắt" và không quay được.
- **Mở vòng** (đã duyệt): sau khi hạ Thủ Lĩnh Slime; lúc mở tặng một lần 150 Tinh Vẫn (10 lượt). Ai đã hạ boss từ trước vẫn được tặng. Vòng còn "Sắp ra mắt" thì chưa tặng, để tới khi có model và vòng quay được.
- **Cung mệnh như vòng thường** (đã duyệt): trùng 1 lần được 1 Tinh Hồn, mỗi bậc +10% chỉ số, tối đa 5; hiệu ứng riêng ở bậc 1 và 2; Tinh Hồn dư đổi 25 Tinh Vẫn.
- **Bộ kỹ năng (đã duyệt 2026-12-26; tên tạm; sát thương ghi theo 20 tấn công, nhân theo tấn công thật):**

| | Nữ chiến binh (kiếm) | Mục sư (phép) |
|---|---|---|
| Chỉ số | 115 máu, 28 tấn công, thủ 10%, hồi mana ×1,0 | 95 máu, 14 tấn công, thủ 5%, hồi mana ×1,2 |
| Bị động | Kiếm Ý: chém thường trúng quái +1 tầng (tối đa 5), mỗi tầng +4% sát thương; 6 giây không trúng thì mất | Ân Phước: đánh thường trúng quái đang dính hiệu ứng xấu của Mục sư thì hồi 1,5% máu cho đồng đội ít máu nhất và 1 mana cho đồng đội ít mana nhất, nhiều nhất 1 lần mỗi giây |
| E | Lướt Kiếm: lao 90 theo hướng chuột, 34 sát thương mọi quái trên đường, không bị thương khi lao; đủ 5 tầng thì dùng hết tầng, +50% sát thương; hồi 6 giây | Ấn Thánh Quang: vùng bán kính 50 tại chuột, 26 sát thương, quái chậm 20% trong 3 giây; hồi 6 giây |
| R (100 mana) | Kiếm Vũ: 4 nhát x 14 quanh mình bán kính 60, nhát cuối 40 và đẩy lùi; hồi 15 giây | Thánh Ca: vòng rộng bán kính 90 quanh mình. Cả đội hồi 25% máu, +20% tấn công 10 giây (đổi người vẫn còn), đồng đội khác +20 mana. Quái trong vòng nhận 20 sát thương, 8 giây nhận thêm 15% sát thương và đánh yếu đi 15%; hồi 18 giây |
| Q (chỉ nhân vật đặc biệt, không tốn mana, hồi 30 giây) | Kiếm Tâm: 8 giây luôn đủ 5 tầng Kiếm Ý (E không làm mất), chém nhanh hơn 30%, mỗi nhát phóng thêm sóng kiếm 12 sát thương | Thánh Vực: vòng sáng bán kính 70 dưới chân, 8 giây, đổi người vẫn còn; người ra sân đứng trong hồi 2% máu và 1,5 mana mỗi giây; không tác động lên quái |
| Cung mệnh 1 | Lướt Kiếm hạ được quái thì hồi chiêu còn 1 giây | Ấn Thánh Quang rộng 50 lên 65 |
| Cung mệnh 2 | Kiếm Vũ thêm 2 nhát | Thánh Ca xóa hiệu ứng xấu và giảm 10% sát thương nhận trong lúc còn tác dụng |

- Hiệu ứng xấu lên boss chỉ có một nửa tác dụng. Hiệu ứng cùng loại không cộng dồn, chỉ làm mới thời gian.
- **Lưu Ảnh là chiêu Q riêng của nhân vật chính** (chủ dự án chốt 2026-12-26): chỉ dùng được khi nhân vật chính ra sân. Thêm vào tab Kỹ năng của nhân vật chính kèm cách mở khóa (xong nhiệm vụ 4 chuỗi Rừng Nguyệt Ảnh); chưa có thì hiện khóa. Hồi 35% máu, chờ 60 giây, giữ như cũ; save đã có thì vẫn có. Người thường khác không có Q (ẩn ô Q). Nhiệm vụ 5 trên đài đá: đang ra sân người khác thì nhắc đổi sang nhân vật chính.
- Mục sư đã giảm sức mạnh so với bản đầu sau khi so với Bennett (Genshin) và Tingyun (Star Rail): mỗi game thường chỉ cho một người mạnh ở 1–2 việc; Tiểu Mộng vẫn hồi máu tức thì nhiều hơn (30%).
- Mục sư không tự hồi mana bằng R để không dùng liên tục.

**17. Cảnh tung chiêu R** (chủ dự án duyệt 2026-12-26)
- Dùng R thành công thì game dừng 0,6 giây, nền tối nhẹ, dải chéo màu nguyên tố lướt qua có ảnh nhân vật và tên chiêu, xong thì chiêu tung ra. Chỉ cho R, không cho E và Q.
- Trong lúc dừng: quái, hồi chiêu và buff đều đứng yên. Bấm phím bất kỳ để bỏ qua. R không dùng được (thiếu mana, đang hồi) thì không hiện.
- R phải giữ để gồng (Nhân vật 04): hiện lúc bắt đầu gồng.
- Cài đặt có nút Bật/Tắt, mặc định Bật, lưu cùng các cài đặt khác.
- Nhân vật chưa có ảnh thì chỉ hiện dải màu và tên chiêu. Chủ dự án có thể thêm ảnh nửa người nền trong suốt rộng khoảng 300 px sau.

**18. Số phiên bản** (chủ dự án duyệt 2026-12-26)
- Chữ nhỏ ở góc dưới màn hình chính, ví dụ "Bản 1.0". Số lấy từ một chỗ duy nhất: `config/version` trong `project.godot`. Bản dùng để báo cáo ghi 1.0 luôn (chủ dự án chốt); sau báo cáo thêm gì thì chủ dự án tự chỉnh số.
- Không đổi `config/name` (đổi là mất đường tới save cũ).

**19. Bảo vệ save giữa các phiên bản** (chủ dự án duyệt 2026-12-26; phải có từ bản 1.0)
- Mỗi save ghi kèm số phiên bản game đã lưu (`config/version`). Save cũ chưa có số thì coi là cũ hơn 1.0, mở bình thường.
- So theo từng phần số (1.10 mới hơn 1.9). Save của bản mới hơn: không mở, báo "Save này của bản X, hãy cập nhật game."
- Không lưu đè lên save của bản mới hơn: áp dụng cho lưu tay, F5, tự lưu và khi chơi mới.
- Quy tắc cho các bản sau: muốn đổi nhân vật trong vòng triệu hồi thì chỉ đưa ra khỏi vòng, không xóa dữ liệu nhân vật; không đổi mã nhân vật.
- Test: save bản cao hơn không mở được, file còn nguyên sau khi thử lưu; save cũ và cùng bản mở bình thường.

**20. Việc vặt cho 5 Tinh Vẫn** (chủ dự án duyệt 2026-12-26)
- Cả 10 việc vặt, mỗi việc +5 Tinh Vẫn (4 việc mỗi ngày = 20); vàng và kinh nghiệm giữ nguyên. Tổng tối đa mỗi ngày từ 65 lên 85.
- Sửa luôn chữ "không cho Tinh Vẫn" của việc vặt trong `docs/NHIEM_VU.md` và nguồn Tinh Vẫn trong `docs/GACHA.md`.

**21. Tinh Vẫn ở nhiệm vụ chính và phụ** (chủ dự án duyệt 2026-12-26, thay quyết định "nhiệm vụ phụ không cho Tinh Vẫn")

| Nhiệm vụ phụ (đang 0) | Tinh Vẫn | Nhiệm vụ chính | Cũ → mới |
|---|---|---|---|
| Dấu Vết Trong Rừng | 20 | Nguyệt Ảnh 1 | 30 → 40 |
| Quặng Đỏ | 20 | Nguyệt Ảnh 2 | 30 → 40 |
| Mây Tan Phía Bắc | 30 | Nguyệt Ảnh 3 | 40 → 60 |
| Lửa Rèn Tinh Luyện | 40 | Nguyệt Ảnh 4 | 50 → 70 |
| Kẻ Giữ Mỏ Vàng | 50 | Nguyệt Ảnh 5 | 60 → 100 |
| Tiếng Hú Trên Đỉnh Núi | 80 | Bản Ghi Trong Tàn Tích | 150 → 200 |
| **Cộng thêm** | **240** | **Cộng thêm** | **150** |

- Vàng, kinh nghiệm, vật phẩm, điểm kỹ năng giữ nguyên; nhiệm vụ khác giữ nguyên. Sửa cả dòng thưởng hiện trong Nhật ký (`ledger`).
- Save cũ đã trả nhiệm vụ thì không nhận bù.

**21b. Mục Giới thiệu nhân vật** (chủ dự án yêu cầu 2026-12-26)
- Bảng Nhân vật (C): thêm nút thứ sáu ở dưới cùng cột bên trái, dưới Cây kỹ năng, tên "Giới thiệu", icon quyển sách. Cột trái hiện tên, nghề, nguyên tố và đoạn giới thiệu (dài thì cuộn); ảnh nhân vật rõ ở bên phải.
- Có cho mọi nhân vật, kể cả nhân vật chính và hai nhân vật đặc biệt.
- Nội dung nằm riêng trong `data/characters/gioi_thieu.json`, mỗi mã nhân vật một đoạn, chủ dự án tự ghi sau. Để trống thì hiện "Chưa có thông tin." Claude không tự viết nội dung.

**21c. Canh lại Cây kỹ năng** (chủ dự án yêu cầu 2026-12-26)
- Đẩy cả ba nhánh Kiếm, Phong, Sinh tồn sang phải để cột Phong nằm đúng giữa hình nhân vật (khoảng 30 điểm trên màn 640×360, theo giữa khung ảnh; xem lại bằng ảnh chụp khi làm). Khoảng cách giữa ba nhánh giữ nguyên; cột Sinh tồn không đè lên ảnh đại diện bên phải.

**21d. Âm thanh chiến đấu** (chủ dự án yêu cầu 2026-12-26; tổng hợp bằng `tools/make_sfx.gd`, chủ dự án nghe thử rồi chỉnh)
- **Mỗi kiểu đánh thường một tiếng riêng** (chủ dự án nhấn mạnh): kiếm chém (vút sắc), búa nện (nặng, trầm), giáo đâm (ngắn, gọn), cung bắn (dây bật rồi tên bay), phép (vù rồi nổ). Cao thấp thay đổi nhẹ mỗi nhát. Trúng đòn cũng khác giữa chém, đâm và nện.
- Chiêu E và Q theo kiểu: lao chém, bắn, đập đất, dựng khiên, hồi máu, vòng sáng.
- Chiêu R: tiếng dồn trong 0,6 giây cảnh tung chiêu rồi nổ, khác theo Gió, Lửa, Nước, Đất.
- Boss sắp ra chiêu lớn: tiếng gầm trầm riêng, to hơn quái thường. Né: tiếng gió lướt ngắn.
- Cài đặt: tách âm lượng nhạc và hiệu ứng.
- Mỗi tiếng một file `.wav` trong `assets/audio/` để sau này chép đè tiếng thu thật cùng tên.

**22. Tháp Thử Thách 10 tầng** (chủ dự án muốn có trong 1.0; làm CUỐI CÙNG, tên tạm, không gắn cốt truyện)
- Cổng trên bản đồ, mở sau khi hạ Thủ Lĩnh Slime. Bảng chọn tầng: qua tầng trước mới mở tầng sau, tầng đã qua chơi lại được.
- Mỗi tầng một đợt quái trong sân kín, tối đa 3 phút. Dùng lại quái có sẵn, không vẽ quái mới.
- 3 sao mỗi tầng: qua tầng; qua trong 90 giây; không ai trong đội gục. Mỗi sao thưởng **10 Tinh Vẫn** (chủ dự án chốt), chỉ một lần (tối đa 300).
- Thua, hết giờ hoặc bỏ cuộc: ra trước cổng, không mất đồ, cả đội được hồi lại.
- Quái trong tháp không rơi đồ, không cho kinh nghiệm, không tính nhiệm vụ và thành tựu, để không cày được.
- Không lưu game khi đang trong tầng. Số sao từng tầng lưu trong save.
- Quái từng tầng (Claude đặt, chỉnh sau khi chơi thử): 1) 5 slime. 2) 4 slime, 3 nấm phun. 3) 5 sói. 4) 4 slime rêu, 4 dơi đêm. 5) Thủ Lĩnh Slime. 6) 4 nhím đá, 2 slime đá. 7) Slime Rêu Tinh Anh, Slime Đá Tinh Anh. 8) 5 sói tuyết. 9) 3 nhím đá, 4 sói tuyết. 10) Sói Tuyết Đầu Đàn, 2 sói tuyết.

## Cách làm khi chủ dự án ngủ

- Làm xong phần nào thì tự test phần đó, xem lại có làm tốt hơn được không, sửa cho ổn rồi mới sang phần sau. (Chủ dự án yêu cầu.)
- Không dừng để hỏi việc lặt vặt: chọn cách đơn giản nhất và ghi lại ở cuối file này.
- Không xóa dữ liệu, không đụng báo cáo Word/PDF, không đẩy lên GitHub.
- Xong thì chạy đủ kiểm thử, xuất lại `build/Shiroi.exe`, cập nhật tài liệu.

## Không làm trong đêm

Cân bằng độ khó (cần chơi thử), tính cách Tiểu Mộng và cốt truyện (cần ý chủ dự án), model nhân vật.
