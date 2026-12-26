# Gacha (mảng 4)

Trạng thái thực tế xem `PROJECT_STATUS.md`. Code `scripts/gacha_manager.gd`, giao diện `scripts/gacha_ui.gd` (phím T, trước 2026-12-21 là H). Con số chỉnh trong hằng số đầu `gacha_manager.gd`.

## Đã có từ trước (tuần 6)

- Mỗi lượt 10 Tinh Vẫn, quay 1 hoặc 10. Tỉ lệ nhân vật 5★ 2%, chắc chắn có sau tối đa 40 lượt (bảo hiểm).
- Lượt không ra nhân vật: vàng hoặc nguyên liệu (túi đầy thì đổi phần dư ra vàng).
- Trùng nhân vật: +1 Tinh Hồn, dùng tăng bậc cung mệnh (tối đa 5), mỗi bậc +10% máu/tấn công và tốc độ làm việc.
- Kết quả chỉ phụ thuộc seed và số lượt đã quay (đều trong save), nên lưu rồi tải lại không đổi được kết quả.

## Thêm 2026-12-19 (chưa thử tay)

Chủ dự án chọn cả bốn phần; con số Claude đặt.

- **Nhân vật mục tiêu:** bấm "Mục tiêu" ở dòng nhân vật (chọn được cả nhân vật chưa có), "Bỏ" để quay ngẫu nhiên như cũ. Khi ra nhân vật: 50% đúng mục tiêu; trượt thì lần ra nhân vật kế tiếp chắc chắn đúng. Đổi mục tiêu giữa chừng vẫn giữ "lần sau chắc chắn". Dòng dưới nút quay ghi mục tiêu và trạng thái.
- **Lịch sử:** nút "Lịch sử" hiện 50 lượt gần nhất (mới nhất lên đầu) ở cột kết quả.
- **Tinh Hồn dư:** nếu bậc + Tinh Hồn đang có đã đủ 5 thì lần trùng tới đổi thành 25 Tinh Vẫn thay vì cộng Tinh Hồn.
- **Đổi vàng lấy Tinh Vẫn:** nút "Đổi 10 Tinh Vẫn (200 vàng)", tối đa 20 Tinh Vẫn mỗi ngày (2 lần, giảm từ 50 ngày 2026-12-26). Ngày theo lịch máy, dùng chung ngày của Cửa hàng (`BaseManager.get_shop_day`).
- Save (mục `gacha`): thêm `target`, `target_guaranteed`, `history`, `exchange_day`, `exchanged_today`. Save cũ không có thì không mục tiêu, lịch sử trống, chưa đổi hôm nay.
- Test `tests/test_gacha_target.gd` (seed cố định).

## Nguồn Tinh Vẫn hiện có

Nhiệm vụ chính và Hệ thống (một lần, khoảng 1000), nhiệm vụ phụ (một lần, 240), việc vặt (5 mỗi việc, 20 mỗi ngày), thành tựu, rương; thắng đột kích 15 mỗi trận, chỉ 3 trận đầu mỗi ngày; đổi vàng tối đa 20 mỗi ngày. Chi tiêu: triệu hồi 10/lượt, cây kỹ năng nhân vật chính 240 cho cả cây (`docs/KY_NANG.md`). Chưa cân bằng.

## Vòng đặc biệt (2026-12-26)

- Hai nhân vật **Sương Ly** (`gacha_special_01`) và **Lạc Nhi** (`gacha_special_02`), chỉ ra ở vòng này. 15 Tinh Vẫn mỗi lượt, bảo hiểm 40 và mục tiêu đếm riêng với vòng thường.
- (2026-12-27, chủ dự án chốt) **Mục tiêu ở vòng đặc biệt không trượt:** khóa ai thì ra 5★ chắc chắn là người đó; không khóa thì ngẫu nhiên giữa hai người. Luật 50% chỉ còn ở vòng thường. Tỉ lệ 5★ 2% và bảo hiểm 40 lượt giữ nguyên.
- (2026-12-27) **Banner nhân vật** dưới danh sách ở vòng đặc biệt (`scripts/character_banner.gd`): Sương Ly trước cung điện dưới trăng, Lạc Nhi trong nhà thờ (chủ dự án chọn bối cảnh). Đã chọn mục tiêu thì hiện người đó, chưa chọn thì đổi luân phiên mỗi 6 giây. Hình vẽ bằng `tools/make_banner_art.gd`, sau khi đổi ảnh toàn thân thì chạy lại.
- (2026-12-27) **Cảnh quay trúng** (`scripts/pull_scene.gd`): nhân vật có từ 3 ảnh `<mã>_scene_1.jpg`, `_2`, ... thì khi trúng chiếu lần lượt (bấm để sang ảnh kế), ảnh cuối hiện sao, tên, nghề, hệ. Sương Ly và Lạc Nhi mỗi người có 4 ảnh. Ảnh chưa có chuyển động, dự kiến làm sau.
- Mở khi có đủ hình của cả hai **và** đã hạ Thủ Lĩnh Slime; lúc mở tặng 150 Tinh Vẫn một lần. Chưa có hình thì ghi "Sắp ra mắt", không quay được.
- **Thêm hình**: chép vào `assets/characters/gacha_special_01/` các file `gacha_special_01_walk_sheet_8dir.png` (bắt buộc), `gacha_special_01_portrait.png`, `gacha_special_01_character.png`; nhân vật kia tương tự với `_02`. Mở Godot một lần để nhập hình.
- (2026-12-27) Sương Ly hệ **Băng**, Lạc Nhi hệ **Ánh sáng** (chủ dự án chốt). Nghề (Lính canh, Dược sư) là tạm, sửa ở `SPECIAL_CHARACTERS` trong `gacha_manager.gd`.
- Bản sau đổi nhân vật: không xóa dòng cũ, người đã quay được vẫn giữ.
