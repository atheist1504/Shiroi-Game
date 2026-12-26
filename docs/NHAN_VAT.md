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
- **Vũ khí:** tên, bậc (sao), tấn công cộng thêm, kiểu đánh; nút Đổi vũ khí / Tháo. **Kho vũ khí** (2026-12-01, bố cục chủ dự án chọn): bấm Đổi vũ khí thì bên phải hiện lưới ô "Kho vũ khí · <loại>" gồm cây đang cầm (ô đầu, chữ E) và từng cây đúng loại trong túi (bậc cao trước, mỗi cây một ô); cột trái hiện chi tiết ô đang chọn, nút Trang bị / Quay lại. Đổi tab, đổi nhân vật hoặc đóng bảng thì thoát kho. Bảng Tổ đội (P) vẫn dùng danh sách thả xuống cũ.
- **Khóa khi đang chiến đấu** (2026-12-01, chủ dự án chốt): có quái còn sống trong bán kính 200 quanh người chơi (`PartyManager.COMBAT_LOCK_RADIUS`, `combat_lock_reason()`) thì không đổi vũ khí (Đổi vũ khí, Tháo, Trang bị ở bảng C; nút vũ khí ở bảng P) và không thêm/bỏ người khỏi đội (bảng P), hiện thông báo. Vẫn đổi người ra sân bằng 1/2/3 để phối hợp. Khóa đặt ở giao diện, các hàm `equip_weapon`/`add_member` không tự chặn.
- **Bảng C đang mở thì phím khác bị chặn** (`_input` của `character_ui.gd`, như bảng Hệ thống): chỉ Esc và C đóng bảng; B, J, P, H, M, G... không mở bảng khác; F11/Alt+Enter vẫn đổi toàn màn hình. Chuột vốn đã bị nền bảng chặn.
- **Cung mệnh:** chính là bậc Tinh Hồn sẵn có của gacha (`rank`, tối đa 5). 5 nút tròn có ảnh đầu nhân vật xếp vòng cung cạnh ảnh; mỗi nút cần 1 bản trùng (triệu hồi trùng nhân vật đã có), phải mở lần lượt; mỗi nút +10% máu, tấn công và tốc độ làm việc. Nhân vật chính không có cung mệnh. **Chưa chốt:** số cung mệnh tối đa và hiệu ứng riêng từng nút (chủ dự án quyết sau).

## Độ thân thiết (đã làm 2026-12-20, đã xem ảnh chụp, chưa thử tay)

Giả định của Claude, chỉ phần cơ chế; không đụng lore.
- Nhân vật triệu hồi **đang trong đội** tích thân thiết theo giờ game (WorldClock, chỉ chạy khi chơi). Nhân vật chính và người ở căn cứ không tích. Mỗi khung cộng tối đa 5 giây giờ game, nên tải save hay tua giờ không cộng vọt.
- 5 cấp ở mốc 10 / 30 / 60 / 100 / 150 phút đi cùng đội; mỗi cấp thưởng 5 Tinh Vẫn (tổng 25), có thông báo.
- Bảng Nhân vật (C), tab Nhân vật: dòng "Thân thiết N/5" với tiến độ "x/y phút" hoặc "tối đa". Ảnh `docs/screenshots/nhan_vat_than_thiet.png` (`tools/capture_dec20k.gd`; lần đầu chữ tràn khỏi khung, đã tách cấp sang cột tên).
- Lưu trong save tổ đội khóa `bond` (giây); save cũ không có thì 0.
- Code: `party_manager.gd` (`_tick_bond`, `add_bond`, `get_bond_level`, `get_bond_text`), `character_ui.gd`. Test `tests/test_bond.gd`.
- **Chưa làm, chờ chủ dự án:** dòng hồ sơ mở theo cấp thân thiết (cần nội dung truyện từng nhân vật).

## Phòng ngự và hồi mana (2026-12-26)

Phòng ngự là phần sát thương nhận được giảm; hồi mana nhân tốc độ tự hồi Năng lượng. Không tăng theo cấp.

| Nhân vật | Phòng ngự | Hồi mana |
|---|---|---|
| Nhân vật chính | 10% | ×1,0 |
| 01 Thợ rèn | 10% | ×0,9 |
| 02 Tiểu Mộng | 5% | ×1,3 |
| 03 | 5% | ×1,1 |
| 04 | 15% | ×0,9 |
| 05 Lính canh | 25% | ×0,8 |
| Sương Ly | 10% | ×1,0 |
| Lạc Nhi | 5% | ×1,2 |

Hình Sương Ly (`gacha_special_01`) và Lạc Nhi (`gacha_special_02`): đã có ảnh toàn thân và ảnh đầu (2026-12-27, chủ dự án đưa ảnh, tách nền bằng `tools/make_char_art.gd`). Ảnh đi bộ 8 hướng `<mã>_walk_sheet_8dir.png` làm bằng `tools/make_special_walk.py` (2026-12-27): Sương Ly lấy từ ảnh chủ dự án gửi (hàng quay trái là hàng quay phải lật lại vì bước rõ hơn); Lạc Nhi có ảnh gốc hướng xuống và trái, hướng lên và các hướng chéo Claude vẽ thêm trên lưới điểm ảnh gốc, hướng phải là hướng trái lật lại.

Bảng Nhân vật có thêm tab Giới thiệu (chữ ở `data/characters/gioi_thieu.json`) và chọn số Bình kinh nghiệm.
