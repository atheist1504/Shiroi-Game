# Giao diện (mảng 11)

Trạng thái thực tế xem `PROJECT_STATUS.md`.

## HUD trong lúc chơi (đã làm 2026-11-17)

Chủ dự án thấy HUD cũ xấu, muốn đẹp hơn và thẻ tổ đội có ảnh đại diện. Màn hình gốc 640×360.

- **Khung trạng thái** (góc trên trái, `hud.gd` `_restyle_status()`): nền tối trong mờ bo góc, viền mảnh. Dòng đầu: chấm màu nguyên tố, tên người đang ra sân, "Cấp N" màu vàng. Dưới là ba thanh bo góc có số ở giữa: Máu (đỏ, cao 11), Thể lực (xanh lá, 9), Năng lượng (xanh lam, 9; đầy thì sáng lên). Các node cũ trong `main.tscn` giữ nguyên tên, code chỉ bọc lại và đổi kiểu.
- **Thẻ tổ đội** (góc dưới trái, `party_ui.gd` `_make_hud_row()`): mỗi thành viên một thẻ, xếp từ dưới lên. Ảnh đại diện 24×24 cắt phần đầu ở khung nhìn thẳng của hình đi bộ (`AVATAR_REGION`, nhân vật không có hình riêng thì dùng hình nhân vật chính nhuộm màu), số ô 1/2/3 ở góc ảnh, tên, "Cấp N", thanh máu nhỏ và số máu. Người đang ra sân: viền màu nguyên tố, tên vàng. Người gục: thẻ mờ, ghi "gục Ns".
- Ảnh: `docs/screenshots/hud_moi.png`.
- **Cột nút cạnh bản đồ nhỏ** (góc trên phải, sát bên trái bản đồ nhỏ, `hud.gd` `_build_quick_buttons()`): Túi đồ (B), Nhiệm vụ (J), Xây dựng (G), Triệu hồi (H), Tổ đội (P), Bản đồ (M). Mỗi nút gửi đúng phím đó (`press_shortcut()`), nên bảng nào cũng mở/đóng như bấm phím; nút không giữ tiêu điểm bàn phím. Bấm chuột lên nút thì nhân vật không chém (`player.gd` `_is_attack_triggered()` bỏ qua khi chuột trên một `BaseButton`). Khi một bảng đang mở, game tạm dừng nên các nút không bấm được; đóng bằng phím như cũ. Ảnh: `docs/screenshots/nut_canh_ban_do.png`.

## Dự kiến

- Ảnh chân dung riêng cho từng nhân vật (hiện dùng khung đầu của hình đi bộ).
- Các bảng khác (túi đồ, nhiệm vụ, gacha, xây dựng) chưa đổi theo kiểu mới.
