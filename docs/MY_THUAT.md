# Mỹ thuật (mảng 9)

Trạng thái thực tế xem `PROJECT_STATUS.md`. Quyết định chung: hình ảnh thật do chủ dự án tự vẽ hoặc dùng AI; dùng AI thì ghi rõ trong báo cáo (`docs/KE_HOACH.md`).

## Phong cách

- Game hoàn toàn 2D: bản đồ là pixel art ô 16×16 (`docs/BAN_DO.md`), nhân vật là hình 2D (Sprite2D, tấm đi bộ 4×4 khung 160×170). Màn hình gốc 640×360, cửa sổ 1280×720.
- Hình nhân vật gốc do AI vẽ kiểu anime chibi, nhiều chi tiết và tô bóng mượt, nên đặt cạnh bản đồ pixel trông như "khối 3D". Chủ dự án chọn (2026-11-19) giữ hình gốc nhưng xử lý cho pixel hơn, thay vì vẽ lại.

## Làm hình nhân vật kiểu pixel (đã làm 2026-11-19)

- Tool `tools/pixelize_sprites.gd` (chạy `Godot --headless --path . -s tools/pixelize_sprites.gd`): đọc hình gốc chi tiết ở `assets/characters/source/*_hd.png`, gom khối 4×4 điểm ảnh, giảm còn 20 màu chung mỗi tấm, thêm viền tối 1 khối, phóng lại giữ khổ 160×170, ghi đè hình game dùng (`assets/player/shiroi_walk_sheet.png`, `assets/characters/tieu_mong/tieu_mong_walk_sheet_160x170.png`).
- Hiển thị: `player.tscn` Sprite2D tỉ lệ 0,125 (trước 0,135; nhân vật nhỏ đi khoảng 7%), lọc nearest (trước lọc mượt). Hoạt cảnh thở và `player_anim_controller.gd` đổi theo.
- Đã thử khối 8 (bằng đúng cỡ điểm ảnh bản đồ) thì mất hết mặt mũi nên dùng khối 4. So sánh cũ / khối 8 / khối 4: `docs/screenshots/nhan_vat_pixel_so_sanh.png`.
- Ảnh đại diện trên thẻ tổ đội cắt từ hình đi bộ (trừ nhân vật chính dùng `shiroi_portrait.png`) nên cũng thành kiểu pixel.
- Thêm nhân vật mới: đặt hình gốc vào `assets/characters/source/`, thêm dòng vào `SHEETS` trong tool rồi chạy lại.

## Dự kiến

- Vẽ lại nhân vật bằng tay theo kiểu pixel art cỡ 24–32 điểm ảnh (cách 1) nếu cần đồng bộ hơn.
- Ảnh tư liệu Shiroi (Antigravity làm) ở `assets/player/reference/`.
