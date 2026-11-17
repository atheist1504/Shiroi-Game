# Giao diện (mảng 11)

Trạng thái thực tế xem `PROJECT_STATUS.md`.

## HUD trong lúc chơi (đã làm 2026-11-17)

Chủ dự án thấy HUD cũ xấu, muốn đẹp hơn và thẻ tổ đội có ảnh đại diện. Màn hình gốc 640×360.

- **Khung trạng thái** (góc trên trái, `hud.gd` `_restyle_status()`): nền tối trong mờ bo góc, viền mảnh. Dòng đầu: chấm màu nguyên tố, tên người đang ra sân, "Cấp N" màu vàng. Dưới là ba thanh bo góc có số ở giữa: Máu (đỏ, cao 11), Thể lực (xanh lá, 9), Năng lượng (xanh lam, 9; đầy thì sáng lên). Các node cũ trong `main.tscn` giữ nguyên tên, code chỉ bọc lại và đổi kiểu.
- **Thẻ tổ đội** (góc dưới trái, `party_ui.gd` `_make_hud_row()`): mỗi thành viên một thẻ, xếp từ dưới lên. Ảnh đại diện 24×24 cắt phần đầu ở khung nhìn thẳng của hình đi bộ (`AVATAR_REGION`, nhân vật không có hình riêng thì dùng hình nhân vật chính nhuộm màu), số ô 1/2/3 ở góc ảnh, tên, "Cấp N", thanh máu nhỏ và số máu. Người đang ra sân: viền màu nguyên tố, tên vàng. Người gục: thẻ mờ, ghi "gục Ns".
- Ảnh: `docs/screenshots/hud_moi.png`.
- **Hàng nút icon cạnh bản đồ nhỏ** (góc trên phải, sát bên trái bản đồ nhỏ, `hud.gd` `_build_quick_buttons()`): 6 nút tròn 24×24 xếp ngang, nền tối viền mảnh, rê chuột thì viền vàng và hiện tên + phím. Thứ tự: Túi đồ (B), Nhiệm vụ (J), Xây dựng (G), Triệu hồi (H), Tổ đội (P), Bản đồ (M). Không ghi chữ trên nút (phím có ở menu Esc). Cả 6 icon là ảnh chủ dự án cung cấp (ảnh AI hoặc tự vẽ): ba lô, tờ nhiệm vụ có dấu tích, bản thiết kế ngôi nhà, ngôi sao (tinh tú), nhóm hai người, bản đồ gấp. Ảnh gốc ở `assets/ui/source/` (`icon_*_src`, `gacha_star.png`); `tools/make_ui_icons.gd` xóa nền ô caro vẽ sẵn (ba lô, bản đồ), bỏ vòng tròn đỏ và nền đen của ngôi sao, cắt sát hình, thu về 64 px, ghi ra `assets/ui/icon_*.png`. `scripts/ui_icon.gd` vẽ ảnh vừa nút, lọc mượt; ngôi sao vẽ to và sáng hơn chút. Đổi icon: thay ảnh gốc rồi chạy lại tool. Mỗi nút gửi đúng phím đó (`press_shortcut()`), nên bảng nào cũng mở/đóng như bấm phím; nút không giữ tiêu điểm bàn phím. Bấm chuột lên nút thì nhân vật không chém (`player.gd` `_is_attack_triggered()` bỏ qua khi chuột trên một `BaseButton`). Khi một bảng đang mở, game tạm dừng nên các nút không bấm được; đóng bằng phím như cũ. Ảnh: `docs/screenshots/nut_icon.png` (bản cột chữ cũ: `nut_canh_ban_do.png`).
- **Thông báo** (nhặt đồ, lên cấp, cảnh báo; `notification_manager.gd`): ở bên trái, dưới khung trạng thái, trên thẻ tổ đội (trước ở bên phải dưới bản đồ nhỏ, đè lên khung nhiệm vụ Hệ thống).

## Dự kiến

- Ảnh chân dung riêng cho từng nhân vật (hiện dùng khung đầu của hình đi bộ).
- Các bảng khác (túi đồ, nhiệm vụ, gacha, xây dựng) chưa đổi theo kiểu mới.
