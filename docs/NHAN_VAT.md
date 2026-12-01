# Nhân vật

Mảng 2. **Chưa triển khai.** Đã chốt hướng: cấp độ riêng từng nhân vật. Các con số là đề xuất khởi điểm, chỉnh sau khi chơi thử.

## Nhân vật đã đặt tên

| Số | Tên | Nghề | Ghi chú |
|---|---|---|---|
| 2 (`gacha_char_02`) | Tiểu Mộng | Dược sư | Đã làm 2026-11-10: tên và hình riêng (model cũ của nhân vật chính). Nguyên tố Nước, chỉ số giữ nguyên. Hồ sơ, tính cách, kỹ năng riêng chưa có |

## Cấp độ

- Cấp tối đa 20; mỗi cấp cần `50 × cấp hiện tại` kinh nghiệm.
- Người trên sân nhận 100%, hai người còn lại trong đội nhận 50%; thợ ở căn cứ không nhận.
- Slime 10, boss 100, nhiệm vụ 50–150.
- Mỗi cấp +5% máu và sát thương, cộng dồn với bậc Tinh Hồn.

## Bảng Nhân vật (2026-12-01, đã triển khai)

Mở bằng phím C, nút "Nhân vật" trong bảng Hệ thống, hoặc bấm thẻ có người ở bảng Tổ đội (P). Code `scripts/character_ui.gd`. Bố cục do chủ dự án chọn: ảnh toàn thân ở giữa, cột trái là thông tin, cột phải là ảnh đầu tròn các nhân vật đã có, thanh trái cùng 3 tab.

- **Nhân vật:** nguyên tố, tên, cấp và KN, máu, tấn công (đã cộng vũ khí), loại vũ khí; nhân vật triệu hồi có thêm nghề, tốc độ làm việc, cung mệnh. Nút **Nâng cấp** dùng 1 **Bình kinh nghiệm** (+50 KN, `InventoryManager.EXP_POTION_XP`).
- **Bình kinh nghiệm** (`exp_potion`): thưởng nhiệm vụ (khóa `rewards.items` trong `data/quests/quests.json`): nhiệm vụ 50 KN trở lên cho 2 bình, còn lại 1 bình.
- **Vũ khí:** tên, bậc (sao), tấn công cộng thêm, kiểu đánh; nút Đổi vũ khí / Tháo.
- **Cung mệnh:** chính là bậc Tinh Hồn sẵn có của gacha (`rank`, tối đa 5). 5 nút tròn có ảnh đầu nhân vật xếp vòng cung cạnh ảnh; mỗi nút cần 1 bản trùng (triệu hồi trùng nhân vật đã có), phải mở lần lượt; mỗi nút +10% máu, tấn công và tốc độ làm việc. Nhân vật chính không có cung mệnh. **Chưa chốt:** số cung mệnh tối đa và hiệu ứng riêng từng nút (chủ dự án quyết sau).
