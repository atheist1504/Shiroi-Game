# Tài nguyên và kinh tế

Mảng 7. **Chưa triển khai.** Đã chốt hướng: mỗi nhân vật một ô vũ khí chế tạo, vàng dùng cho cửa hàng và nâng cấp công trình. Các con số là đề xuất khởi điểm, chỉnh sau khi chơi thử.

## Vũ khí

Chủ dự án chốt (2026-11-19) có 4 loại: **kiếm, búa, cung, phép** (gậy hoặc sách, chung một kiểu đánh). Mỗi nhân vật dùng một loại cố định và chỉ trang bị được vũ khí đúng loại đó. **Chưa chốt** nhân vật nào dùng loại nào; nhân vật chính hiện dùng kiếm.

Không vẽ hoạt ảnh đánh riêng. Kiểu đánh khác nhau nằm ở chỉ số và hiệu ứng vẽ bằng code; sprite nhân vật chỉ nhích như cú chém hiện có. Phần đánh thuộc mảng 3 (`player.gd`, `slash_effect.gd`).

| Loại | Kiểu đánh (chuột trái) | Hồi | Sát thương | Hiệu ứng |
|---|---|---|---|---|
| Kiếm | Vòng cung 90° trước mặt, tầm 48 (như hiện tại) | 0,45 giây | ×1 | Vệt chém vòng cung |
| Búa | Đập tại chỗ, trúng mọi quái trong vòng tròn bán kính 40 trước mặt, đẩy lùi | 0,9 giây | ×1,8 | Vòng sóng lan ra, rung màn hình nhẹ |
| Cung | Bắn mũi tên bay thẳng theo hướng chuột, tầm 220, trúng quái đầu tiên | 0,6 giây | ×0,8 | Mũi tên, dùng lại `tower_arrow.gd` |
| Phép | Bắn cầu năng lượng bay chậm, nổ vùng bán kính 24 khi trúng, mang nguyên tố của nhân vật | 0,8 giây | ×1 | Cầu sáng theo màu nguyên tố, vòng nổ |

Ba bậc cho mỗi loại, sát thương cộng thêm +3 / +7 / +12:

| Loại | Bậc 1 (Thô) | Bậc 2 (Tốt) | Bậc 3 (Tinh Luyện) |
|---|---|---|---|
| Kiếm | 5 quặng sắt, 3 gỗ | 12 quặng sắt, 5 ván gỗ | 20 quặng sắt, 2 tinh thể Phong |
| Búa | 8 quặng sắt, 4 gỗ | 18 quặng sắt, 6 ván gỗ | 28 quặng sắt, 2 tinh thể Phong |
| Cung | 8 gỗ, 2 quặng sắt | 10 ván gỗ, 5 quặng sắt | 15 ván gỗ, 8 quặng sắt, 2 tinh thể Phong |
| Phép | 6 gỗ, 3 thảo dược | 8 ván gỗ, 6 thảo dược, 1 tinh thể Phong | 12 ván gỗ, 3 tinh thể Phong, 2 vàng khối* |

\* "vàng khối" là chỗ dùng quặng vàng, chưa có vật phẩm này; chốt khi làm.

Chế tạo ở trạm hiện có, đổi vũ khí trong bảng tổ đội (phím P). Có Thợ rèn đang làm ở căn cứ thì giảm 20% quặng. Nếu chỉ thấy đổi vũ khí qua hiệu ứng là chưa đủ, có thể vẽ thêm 1 hình vũ khí gắn trên tay cho code xoay theo hướng đánh (mảng 9).

## Cửa hàng

Công trình mới ở căn cứ, bán thuốc hồi máu, ván gỗ, đá gia công, giá khoảng 20–40 vàng. Chỉ bán, chưa thu mua.

## Vỏ sò, bình mana (2026-11-19)

- **Vỏ sò** (`seashell`): nhặt trên bãi cát giáp biển (F), 1 mỗi lần, hồi sau 90 giây.
- **Bình mana** (`mana_potion`, tiêu hao): chế ở bàn chế tạo từ 2 Vỏ sò + 1 Thảo dược; uống hồi 40 Năng lượng (`InventoryManager.MANA_POTION_ENERGY`). Năng lượng đầy thì không uống, không mất bình. Icon tạm là bình hồi phục nhuộm xanh.
