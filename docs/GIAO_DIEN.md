# Giao diện (mảng 11)

Trạng thái thực tế xem `PROJECT_STATUS.md`.

## HUD trong lúc chơi (đã làm 2026-11-17)

Chủ dự án thấy HUD cũ xấu, muốn đẹp hơn và thẻ tổ đội có ảnh đại diện. Màn hình gốc 640×360.

- **Khung trạng thái** (góc trên trái, `hud.gd` `_restyle_status()`): nền tối trong mờ bo góc, viền mảnh. Dòng đầu: chấm màu nguyên tố, tên người đang ra sân, "Cấp N" màu vàng. Dưới là ba thanh bo góc có số ở giữa: Máu (đỏ, cao 11), Thể lực (xanh lá, 9), Năng lượng (xanh lam, 9; đầy thì sáng lên). Các node cũ trong `main.tscn` giữ nguyên tên, code chỉ bọc lại và đổi kiểu.
- **Thẻ tổ đội** (góc dưới trái, `party_ui.gd` `_make_hud_row()`): mỗi thành viên một thẻ, xếp từ dưới lên. Ảnh đại diện 24×24: nhân vật chính dùng ảnh chân dung `assets/player/shiroi_portrait.png` (ảnh AI chủ dự án làm, bản gốc ở `assets/player/reference/`); nhân vật gacha cắt phần đầu ở khung nhìn thẳng của hình đi bộ (`AVATAR_REGION`, không có hình riêng thì dùng hình nhân vật chính nhuộm màu); số ô 1/2/3 ở góc ảnh, tên, "Cấp N", thanh máu nhỏ và số máu. Người đang ra sân: viền màu nguyên tố, tên vàng. Người gục: thẻ mờ, ghi "gục Ns".
- Ảnh: `docs/screenshots/hud_moi.png`.
- **Nút Hệ thống** (góc trên phải, sát bên trái bản đồ nhỏ, `hud.gd` `_build_system_button()`): một nút tròn 24×24 xanh đậm viền xanh ngọc, icon bốn hình thoi quanh điểm sáng (Claude vẽ bằng code, `ui_icon.gd` kind `system`). Thay cho hàng 6 nút trước đó. Bấm thì mở bảng Hệ thống.
- **Bảng Hệ thống** (`scripts/system_menu.gd`, chủ dự án lấy ý bố cục từ màn Terminal của Wuthering Waves nhưng tông xanh): phủ kín màn hình, nền xanh đậm trong mờ, game tạm dừng. Trên: icon + chữ "Hệ thống", đường kẻ, nút X. Trái: khung ảnh nhân vật chính `assets/player/shiroi_character.png` (ảnh AI chủ dự án làm, bản gốc ở `assets/player/reference/`), dải tên ở dưới. Phải: lưới 4 cột, mỗi ô icon 40 + tên: Túi đồ (B), Nhiệm vụ (J), Xây dựng (G), Triệu hồi (H), Tổ đội (P), Bản đồ (M); thêm chức năng thì thêm dòng vào `ITEMS`. Chọn một ô thì bảng đóng rồi gửi phím đó (`hud.gd` `press_shortcut()`), nên bảng nào cũng mở như bấm phím. Esc hoặc X đóng bảng (không mở menu tạm dừng); khi bảng mở, phím khác bị chặn, trừ F11/Alt+Enter. Ảnh: `docs/screenshots/bang_he_thong.png`, `nut_he_thong.png`.
- Icon chức năng: cả 6 icon là ảnh chủ dự án cung cấp (ảnh AI hoặc tự vẽ): ba lô, tờ nhiệm vụ có dấu tích, bản thiết kế ngôi nhà, ngôi sao (tinh tú), nhóm hai người, bản đồ gấp. Ảnh gốc ở `assets/ui/source/` (`icon_*_src`, `gacha_star.png`); `tools/make_ui_icons.gd` xóa nền ô caro vẽ sẵn (ba lô, bản đồ), bỏ vòng tròn đỏ và nền đen của ngôi sao, cắt sát hình, thu về 64 px, ghi ra `assets/ui/icon_*.png`. `scripts/ui_icon.gd` vẽ ảnh vừa nút, lọc mượt; ngôi sao vẽ to và sáng hơn chút. Đổi icon: thay ảnh gốc rồi chạy lại tool. Các nút không giữ tiêu điểm bàn phím; bấm chuột lên nút thì nhân vật không chém (`player.gd` `_is_attack_triggered()` bỏ qua khi chuột trên một `BaseButton`). Ảnh các bản cũ: `nut_canh_ban_do.png` (cột chữ), `nut_icon.png` (hàng 6 nút).
- **Thông báo** (nhặt đồ, lên cấp, cảnh báo; `notification_manager.gd`): ở bên trái, dưới khung trạng thái, trên thẻ tổ đội (trước ở bên phải dưới bản đồ nhỏ, đè lên khung nhiệm vụ Hệ thống).

## Dự kiến

- Ảnh chân dung riêng cho từng nhân vật (hiện dùng khung đầu của hình đi bộ).
- Các bảng khác (túi đồ, nhiệm vụ, gacha, xây dựng) chưa đổi theo kiểu mới.
