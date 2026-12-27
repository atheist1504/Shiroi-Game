# Giao diện (mảng 11)

Trạng thái thực tế xem `PROJECT_STATUS.md`.

## HUD trong lúc chơi (đã làm 2026-11-17)

Chủ dự án thấy HUD cũ xấu, muốn đẹp hơn và thẻ tổ đội có ảnh đại diện. Màn hình gốc 640×360.

- **Khung trạng thái** (góc trên trái, `hud.gd` `_restyle_status()`): nền tối trong mờ bo góc, viền mảnh. Dòng đầu: chấm màu nguyên tố, tên người đang ra sân, "Cấp N" màu vàng. Dưới là ba thanh bo góc có số ở giữa: Máu (đỏ, cao 11), Thể lực (xanh lá, 9), Năng lượng (xanh lam, 9; đầy thì sáng lên). Các node cũ trong `main.tscn` giữ nguyên tên, code chỉ bọc lại và đổi kiểu.
- **Thẻ tổ đội** (góc dưới trái, `party_ui.gd` `_make_hud_row()`): mỗi thành viên một thẻ, xếp từ dưới lên. Ảnh đại diện 24×24: nhân vật chính dùng ảnh chân dung `assets/player/shiroi_portrait.png` (ảnh AI chủ dự án làm, bản gốc ở `assets/player/reference/`); nhân vật gacha cắt phần đầu ở khung nhìn thẳng của hình đi bộ (`AVATAR_REGION`, không có hình riêng thì dùng hình nhân vật chính nhuộm màu); số ô 1/2/3 ở góc ảnh, tên, "Cấp N", thanh máu nhỏ và số máu. Người đang ra sân: viền màu nguyên tố, tên vàng. Người gục: thẻ mờ, ghi "gục Ns".
- Ảnh: `docs/screenshots/hud_moi.png`.
- **Nút Hệ thống** (góc trên phải, sát bên trái bản đồ nhỏ, `hud.gd` `_build_system_button()`): một nút tròn 24×24 xanh đậm viền xanh ngọc, icon bốn hình thoi quanh điểm sáng (Claude vẽ bằng code, `ui_icon.gd` kind `system`). Thay cho hàng 6 nút trước đó. Bấm thì mở bảng Hệ thống.
- **Bảng Hệ thống** (`scripts/system_menu.gd`, chủ dự án lấy ý bố cục từ màn Terminal của Wuthering Waves nhưng tông xanh): phủ kín màn hình, nền xanh đậm trong mờ, game tạm dừng. Trên: icon + chữ "Hệ thống", đường kẻ, nút X. Trái: khung ảnh nhân vật chính `assets/player/shiroi_character.png` (ảnh AI chủ dự án làm, bản gốc ở `assets/player/reference/`), dải tên ở dưới. Phải: lưới 4 cột × 3 hàng, ô 84 (2026-12-19, trước 92), mỗi ô icon 36 + tên; icon Lưu (đĩa mềm), Tải (mũi tên lên), Cài đặt (bánh răng) vẽ bằng code: Túi đồ (B), Nhiệm vụ (J), Xây dựng (G), Triệu hồi (T, trước 2026-12-21 là H), Tổ đội (P), Bản đồ (M), Nhân vật (C), Thư viện chiến thuật (H, 2026-12-21, icon quyển sách vẽ bằng code), Lưu game (F5), Tải game (F9), Cài đặt (mở menu Esc ở bảng Cài đặt), Cửa hàng (thêm 2026-12-19, không có phím tắt: mở thẳng bảng Cửa hàng từ xa nếu đã xây Cửa hàng ở Trại, chưa xây thì báo; `BaseManager.open_shop_from_menu`, icon túi tiền `shop` vẽ bằng code); thêm chức năng thì thêm dòng vào `ITEMS`. Chọn một ô thì bảng đóng rồi gửi phím đó (`hud.gd` `press_shortcut()`), nên bảng nào cũng mở như bấm phím. Esc hoặc X đóng bảng (không mở menu tạm dừng); khi bảng mở, phím khác bị chặn, trừ F11/Alt+Enter. Ảnh: `docs/screenshots/bang_he_thong.png`, `nut_he_thong.png`.
- Icon chức năng: cả 6 icon là ảnh chủ dự án cung cấp (ảnh AI hoặc tự vẽ): ba lô, tờ nhiệm vụ có dấu tích, bản thiết kế ngôi nhà, ngôi sao (tinh tú), nhóm hai người, bản đồ gấp. Ảnh gốc ở `assets/ui/source/` (`icon_*_src`, `gacha_star.png`); `tools/make_ui_icons.gd` xóa nền ô caro vẽ sẵn (ba lô, bản đồ), bỏ vòng tròn đỏ và nền đen của ngôi sao, cắt sát hình, thu về 64 px, ghi ra `assets/ui/icon_*.png`. `scripts/ui_icon.gd` vẽ ảnh vừa nút, lọc mượt; ngôi sao vẽ to và sáng hơn chút. Đổi icon: thay ảnh gốc rồi chạy lại tool. Các nút không giữ tiêu điểm bàn phím; bấm chuột lên nút thì nhân vật không chém (`player.gd` `_is_attack_triggered()` bỏ qua khi chuột trên một `BaseButton`). Ảnh các bản cũ: `nut_canh_ban_do.png` (cột chữ), `nut_icon.png` (hàng 6 nút).
- **Phím Esc** (2026-12-27, chủ dự án yêu cầu): đang chơi thì Esc mở bảng Hệ thống, bấm lần nữa thì đóng; trong Cài đặt, Esc hoặc Quay lại thì về bảng Hệ thống. Cài đặt có thêm mục Thoát: **Về màn hình chính** (dời từ menu Tạm dừng) và **Thoát game**, đều phải bấm hai lần. Menu Tạm dừng ở dòng dưới không còn hiện khi chơi.
- **Menu Esc (tạm dừng)** (bản cũ, làm lại 2026-12-19, `scenes/pause_menu.tscn`, `scripts/pause_menu.gd`): khung gỗ nhỏ, chữ "TẠM DỪNG", dòng tình trạng slot 1, 5 nút: Tiếp tục, Lưu game (F5), Tải game (F9), Cài đặt, Về màn hình chính (chữ đỏ; bấm lần đầu đổi thành "Bấm lần nữa: chưa lưu sẽ mất", lần hai nạp lại cảnh chính để màn bắt đầu tự mở; thay nút "Khởi động lại màn chơi"). Bỏ nút Toàn màn hình và bảng phím tắt khỏi menu. **Bảng Cài đặt** (dựng bằng code, cùng khung): Toàn màn hình (công tắc), Âm lượng tổng 0–100% (bus Master; 0 thì tắt tiếng; game chưa có âm thanh nên mới làm sẵn), phím tắt xếp 2 cột, nút Quay lại; Esc trong Cài đặt quay về menu. Cài đặt lưu ở `user://settings.cfg` (tách khỏi save game), mở game thì nạp lại; F11/Alt+Enter cũng ghi vào đó. Ảnh `docs/screenshots/menu_esc.png`, `cai_dat.png`.
- **Đổi phím trong bảng Cài đặt** (2026-12-20, giả định của Claude, chưa thử tay): 8 phím đổi được — Đi lên/xuống/trái/phải (mặc định W/S/A/D; phím mũi tên luôn đi được), Kỹ năng 1/2 (E/R), Túi đồ (B), Nhiệm vụ (J). Bấm nút thì nút ghi "...", nhấn phím mới để gán, Esc hủy (không đóng bảng). Trùng phím khác trong nhóm thì hai phím đổi chỗ; phím dành riêng (Esc, F, G, C, P, H, M, 1/2/3, Space, F3/F5/F9/F11, Enter, Tab, mũi tên, Shift/Ctrl/Alt) bị từ chối, dòng nhỏ dưới lưới báo kết quả. Nút "Phím mặc định" trả lại như cũ. Lưu mục `[keys]` trong `user://settings.cfg`. Các phím còn lại vẫn cố định, liệt kê ở "Phím cố định" (12 dòng; sửa "Space: Né" thành "Space: Nhảy", bỏ dòng "Game chưa có âm thanh"). Để đổi được, bỏ chỗ bắt phím cứng cho 8 phím này trong `player.gd`, `skill_component.gd`, `inventory_ui.gd`, `quest_journal.gd`; bảng Hệ thống mở Túi đồ/Nhiệm vụ theo phím đang gán (`PauseMenu.bound_key`). Ô kỹ năng trên HUD ghi theo phím đang gán (2026-12-20, `party_ui.gd` `_skill_slot`). Chưa làm: chữ nhắc ("Nhấn B hoặc Esc để đóng", gợi ý hướng dẫn) vẫn ghi phím mặc định. Code `pause_menu.gd` (`REBINDABLE`, `rebind_key`, `reset_keys`), test `tests/test_key_rebind.gd`.
- **Thông báo** (nhặt đồ, lên cấp, cảnh báo; `notification_manager.gd`): ở bên trái, dưới khung trạng thái, trên thẻ tổ đội (trước ở bên phải dưới bản đồ nhỏ, đè lên khung nhiệm vụ Hệ thống). (2026-12-27) Ô thu nhỏ: chữ cỡ 7, ô ôm sát chữ, rộng nhất khoảng 150 điểm rồi xuống dòng.

## HUD gỗ nâu pixel (2026-12-08)

Chủ dự án muốn HUD có khung riêng, bớt lấp lánh. Bản vẽ mượt bằng code bị chê "đậm chất AI"; bản pixel có vát sáng/tối và đinh tán bị chê "AI 3D". Chủ dự án gửi ảnh kiểu mong muốn (khung gỗ nâu pixel phẳng, ô ảnh đại diện kèm thanh so le); làm lại theo kiểu đó, không chép ảnh mẫu.

- **Ảnh khung** (`tools/make_ui_frames.gd` → `assets/ui/`): `frame_panel.png` 16×16 9-slice viền 4 (viền tối góc khuyết, dải gỗ 2 điểm có vân, viền tối trong, nền nâu tối), `frame_active.png` (gỗ sáng cho ô đang chọn), `frame_bar.png` 8×8 viền 2 (ống thanh), `skill_slot.png` 26×26 (ô tròn), `skill_shade.png` (phủ tối tròn). Màu theo tông đất/đường mòn. Sửa: đổi hằng màu trong tool, chạy tool rồi `--import`.
- `scripts/fantasy_frame.gd`: StyleBoxTexture dùng `frame_panel.png`; `set("active", true)` đổi sang `frame_active.png`.
- **Thẻ tổ đội góc dưới trái** (`party_ui.gd` `_make_hud_row`/`_update_hud_row`, gộp khung trạng thái cũ vào đây theo yêu cầu): mỗi thành viên một thẻ khung gỗ (người ra sân dải gỗ sáng, tên vàng): ô ảnh khung gỗ 28×28 có số ô, tên, "Cấp N", ba thanh máu, thể lực, năng lượng dài bằng nhau, sau mỗi thanh có số "hiện/tối đa" (máu gục thì "gục Ns"; năng lượng đầy thì sáng hơn). Thể lực riêng từng người (xem dưới). Bên phải thẻ 2 ô kỹ năng tròn E/R của chính người đó: icon theo khóa `"fx"` (`assets/ui/skills/<fx>.png`, vẽ bằng `tools/make_skill_icons.gd`), đang hồi thì phủ tối + số giây, R thiếu năng lượng hoặc người gục thì phủ tối. Số liệu lấy từ `party_manager.gd` `get_member_status` (máu, thể lực, năng lượng, `e_cd`, `r_cd`; người ra sân đọc từ Player/SkillComponent), làm mới mỗi 0,2 giây.
- **Thể lực riêng từng người** (`party_manager.gd`): mỗi thành viên giữ `stamina` (tối đa `MAX_STAMINA` 100), người ngoài sân hồi `STAMINA_REGEN_OFF_FIELD` 18/giây; đổi người thì Player nhận thể lực của người vào sân. Lưu game có khóa `stamina`, thiếu thì đầy.
- `hud.gd`: khung trạng thái và 2 ô kỹ năng cũ trong `main.tscn` ẩn/bỏ khi chạy; còn nút Hệ thống, bảng thua, chữ phản hồi kỹ năng.
- Nút Hệ thống, bảng thua, thông báo (cột trên trái, y=40) dùng cùng khung; vòng bản đồ nhỏ viền tối + gỗ.
- **Các bảng mở bằng phím** cùng tông gỗ nâu: bảng màu `UI_BACKDROP/UI_PANEL/UI_BAND/UI_ACCENT/UI_LINE/UI_TEXT/UI_MUTED` trong `fantasy_frame.gd`, các bảng dựng bằng code (`system_menu.gd`, `party_ui.gd`, `character_ui.gd`, `staff_panel.gd`) trỏ hằng màu về đó; `_box` góc vuông (chỉ hình tròn bán kính ≥ 12 giữ tròn), không khử răng cưa; nút dài góc vuông. Khung ngoài gacha, nhân sự, xây dựng/kho là khung gỗ. Túi đồ, chế tạo, nhiệm vụ, tạm dừng sửa trong `.tscn`: khung ngoài StyleBoxTexture ảnh gỗ, nền/viền xanh xám đổi nâu, bỏ bo góc, nút xanh lá/đỏ giữ màu. Ảnh `docs/screenshots/bang_go_*.png`.
- Chữ vẫn là font mặc định Godot (chưa có font pixel).
- Ảnh: `docs/screenshots/hud_the_to_doi.png`.

## Bảng phủ kín màn (2026-12-25)

- **Nhiệm vụ (J), Túi đồ (B), Chế tạo** phủ kín màn, chừa viền 4 điểm. Thông báo bị che nên dòng mới nhất hiện cạnh nút ✕ (`notification_manager.gd` `attach_notice`).
- **Nhật ký nhiệm vụ** (`quest_journal.gd`): cột trái năm ô Chính tuyến, Phụ, Vặt, Sổ Sự Thật, Thành tựu; cột giữa là danh sách của ô đang chọn; cột phải là chi tiết. Sổ Sự Thật (bảng ô manh mối) và Thành tựu dùng luôn cột giữa.
- **Xây dựng (G)**: cột hẹp bên trái, mỗi công trình một dòng (hình, tên, giá bằng icon); trạng thái đặt ở dải dưới; thông báo dời sang phải bảng.
- Bỏ dòng nhắc phím mở/đóng ở các bảng và thông báo; danh sách phím ở Cài đặt. Bản đồ và bảng Thương nhân có thêm nút ✕. Giữ phím trong gợi ý lần đầu, mô tả nhiệm vụ và lời nhắc F tại chỗ.
- Test `tests/test_panel_layout.gd`. Ảnh: `nhat_ky_nhiem_vu.png`, `tui_do_kin_man.png`, `che_tao_kin_man.png`, `xay_dung_gon.png`.

## Dự kiến

- Ảnh chân dung riêng cho từng nhân vật (hiện dùng khung đầu của hình đi bộ).
- Bảng Xây dựng chưa chụp kiểm tra (Trại còn khóa khi chụp tự động).

## Gợi ý hướng dẫn lần đầu (đã làm 2026-12-20, chưa thử tay)

Giả định của Claude (chủ dự án giao tự làm; chữ chỉ nói cách chơi, không đụng cốt truyện).
- `scripts/tutorial_tips.gd` (nút `TutorialTips` trong `main.tscn`): khung "[HỆ THỐNG] Gợi ý" viền xanh ngọc ở giữa phía dưới (bên phải thẻ nhân vật), không dừng game, tự tắt sau 9 giây, nhiều gợi ý thì xếp hàng.
- 10 gợi ý, mỗi cái hiện một lần: mở Trại, vào chế độ xây, có Kho chứa, có trạm khai thác, đủ 10 Tinh Vẫn (triệu hồi), lên cấp (bảng C, cây kỹ năng), báo đột kích, công trình hỏng (F sửa), đêm đầu tiên của chu kỳ, mở cột đá dịch chuyển (M). Thêm 2026-12-21: nhận Lưu Ảnh (Q), có mảnh Sổ Sự Thật (J), bị bào tử làm chậm (lướt né để tránh); tổng 13. Khung gợi ý dời sang phải 18 điểm để không che ô Q.
- Đêm đầu có hướng dẫn riêng nên lúc đó không hiện. Đã xem lưu trong cờ `tips_seen`.
- Test `tests/test_tutorial_tips.gd`. Ảnh `docs/screenshots/goi_y_ruong_ngay.png` (cùng rương ẩn), `ban_dem.png` (ban đêm); chụp bằng `tools/capture_dec20.gd` (chạy có cửa sổ).


## Số sát thương bay lên (đã làm 2026-12-21, chưa thử tay)

Giả định của Claude. `scripts/damage_number.gd` (`DamageNumber.spawn`): mỗi lần trúng đòn hiện số nảy lên rồi mờ trong 0,75 giây, chữ có viền tối. Quái, boss, bù nhìn tập mất máu: số trắng; đòn từ 50 trở lên: số vàng to hơn; người chơi mất máu: đỏ; hồi máu (bình, Lưu Ảnh): xanh có dấu "+". Số không vượt lượng máu còn lại. Đánh dồn dập trong 0,4 giây thì số sau nổi cao hơn (tối đa 4 tầng); quái to thì số nằm cao hơn đầu. Lướt né miễn sát thương thì không hiện số. Test `tests/test_damage_numbers.gd`.

## Làm đẹp bảng Triệu hồi (2026-12-21, chưa thử tay)

Giả định của Claude, chỉ đổi giao diện (`gacha_ui.gd`), không đổi luật gacha: nút kiểu gỗ như menu Tạm dừng; mỗi nhân vật một thẻ có viền màu nghề, ô chân dung (chưa có: bóng tối + "?"; đã có mà chưa có ảnh: chữ cái đầu của nghề), hàng sao ★ (vàng khi đã có); khoảng trống bên trái là vòng triệu hồi vẽ bằng code xoay chậm, quay thì lóe sáng, có kết quả thì mờ xuống. Bảng rộng cố định 632 để không giãn khi hiện nút "Tăng bậc". Ảnh `docs/screenshots/trieu_hoi_moi.png`.

## Bảng Chế tạo: cỡ chữ danh sách (2026-12-21)

Nút công thức trước không đặt cỡ chữ nên lấy cỡ mặc định 16 (to gấp đôi phần chi tiết, chỉ thấy 5 công thức). Nay chữ 10, icon 16, nút cao 22: thấy 7 công thức một lúc (`crafting_ui.gd`).

## Bảng Xây dựng: hình công trình (2026-12-21)

Ô vạch màu cạnh mỗi nút nay là ô hình thu nhỏ có viền màu công trình: công trình có hình (Kho, nhà, tháp, rào, trạm, Cửa hàng) dùng hình thật; 5 công trình vẽ bằng code (giếng, tường đá, cổng, ruộng, bếp) có biểu tượng vẽ riêng (`base_manager.gd`, lớp `BuildIcon`). Ảnh `docs/screenshots/bang_xay_dung_hinh.png`.

## Theme chung cho nút (2026-12-21)

`assets/ui/game_theme.tres`, đặt ở `project.godot` (`gui/theme/custom`): mọi nút không có kiểu riêng (Cửa hàng, màn hình chính, Nhật ký, bảng thợ, debug...) thành nút gỗ như menu Tạm dừng (nền nâu, viền đồng, sáng viền khi rê chuột, mờ khi không bấm được). Nút đã có kiểu riêng giữ nguyên. Ảnh `docs/screenshots/cua_hang_nut_go.png`.

Túi đồ: số lượng trong ô trước nằm giữa mép phải, đè viền (PanelContainer bỏ qua neo); nay ở góc dưới phải, có viền tối (`inventory_ui.gd`).

Kho chứa: tên vật phẩm dài trong ô trước bị cắt cả hai đầu ("inh kinh nghiệ"); nay cắt đuôi có "…" ("Bình kinh n…") (`base_manager.gd`).

## Thanh máu boss (đã làm 2026-12-21, chưa thử tay)

Giả định của Claude. `scripts/boss_bar.gd` (nút `BossBar` trong `main.tscn`): thanh đỏ rộng 220 ở giữa phía trên, có tên. Hiện khi một quái nhóm `boss_bar` còn sống, cách người chơi dưới 260 và đã giao chiến (mất máu hoặc đang đuổi); xa ra hoặc quái chết thì mờ đi. Phần máu vừa mất hiện màu vàng nhạt rồi tụt dần. Có thanh: Thủ Lĩnh Slime, Nhím Đá Chúa, Slime Rêu Tinh Anh, Slime Đá Tinh Anh, Kẻ Canh Đài Đá (khóa `title` trong `VARIANTS` của `slime.gd`; tên là tên tạm Claude đặt). Nhím Đá Chúa vào nhóm `boss` nên Lốc xoáy không hút được (như Thủ Lĩnh Slime). Test `tests/test_boss_bar.gd`. Ảnh `docs/screenshots/thanh_mau_boss.png`.

## Màn hình chính (làm đẹp 2026-12-21)

Trước là nền đen trơn. Nay (`title_menu.gd`, lớp `TitleBackdrop`, vẽ bằng code): trời đêm chuyển màu, 90 sao lấp lánh, trăng có quầng mịn, ba lớp rừng thông in bóng trôi chậm (lớp xa trôi chậm hơn), đom đóm bay; hình nhân vật chính (hình của bảng Nhân vật) đứng bên phải; chữ SHIROI có viền và quầng sáng. Nút dùng theme gỗ chung. Ảnh `docs/screenshots/man_hinh_chinh.png`.

## Hiệu ứng quái chết (2026-12-21)

`scripts/death_burst.gd` (`DeathBurst.spawn`): quái chết văng chùm giọt màu thân (lấy từ `VARIANTS`, slime thường xanh lá, sói xám), bay toả rồi rơi nhẹ, mờ trong 0,55 giây; quái to văng nhiều và xa hơn. Boss (Thủ Lĩnh Slime, Nhím Đá Chúa) chết thì rung màn hình nhẹ. Kiểm trong `tests/test_damage_numbers.gd`.

## Cảnh báo sắp gục (2026-12-21)

`scripts/low_health_warning.gd` (nút `LowHealthWarning`): máu người ra sân dưới 25% thì mép màn hình phủ đỏ nhấp nháy, càng ít máu càng đậm và nhịp nhanh hơn; hồi máu hoặc chết thì tắt. Vẽ dưới HUD (cùng lớp 1, đứng trước `UI`). Test `tests/test_low_health_warning.gd`. Ảnh `docs/screenshots/canh_bao_sap_guc.png`.

## Bảng thương nhân lang thang (làm đẹp 2026-12-21)

Trước mỗi hàng là một dòng chữ trơn ("Bình mana — 36 vàng (còn 2)"). Nay (`wandering_merchant.gd` `_refresh_panel`): hình vật phẩm, tên chữ sáng, giá màu vàng (đỏ khi không đủ vàng), "còn N" chữ mờ, nút Mua (hết hàng thì ghi "Hết"). Ảnh `docs/screenshots/thuong_nhan_moi.png`. Bảng Nhân viên (Dược viên) đã chụp xem, ổn, không sửa.

## Rà soát lần 2 (2026-12-21)

Chạy lại `tools/audit_tour.gd` (20 điểm ngày + đêm, 8 bảng). Sửa: bảng Nhân vật (C) và Tổ đội (P) chiếm cả màn hình, chữ nằm thẳng trên nền, thông báo góc trái lộ mờ qua nền 92% đè lên tên và chỉ số; nay nền hai bảng đục hẳn. Các bảng còn lại và cảnh bản đồ không thấy chỗ lỗi.

## Các bảng (2026-12-26)

- **Kho chứa** kín màn: Túi 24 ô bên trái, Kho 30–50 ô bên phải (cuộn), dải dưới hiện hình, tên, mô tả, số lượng, nút Cất vào kho / Lấy ra. Bấm đúp chuyển cả ô. "Cất hết nguyên liệu" giữ lại vũ khí, đồ dùng và Bình kinh nghiệm. Nút nâng cấp ở đầu cột Kho.
- **Cửa hàng** kín màn: lưới 7×4 bên trái, chi tiết bên phải.
- **Chọn số lượng + "Hết"**: Chế tạo (vũ khí vẫn từng cái), Bình kinh nghiệm ở bảng Nhân vật (dừng ở cấp tối đa), Cửa hàng Mua (theo vàng, chỗ trống trong túi, giới hạn ngày) và Bán.
- **Mỗi lúc một bảng**: bảng đang mở thì phím mở bảng khác không chạy; đang xây thì nhắc "Thoát xây dựng (G) trước đã.".
- **Đồ trong Kho**: ở trong Trại thì xây, nâng cấp, sửa và chế tạo dùng cả túi lẫn Kho, trừ túi trước (`base_manager.gd` `count_available`, `take_available`). Ngoài Trại, nộp nhiệm vụ và bán hàng chỉ tính túi.
- **Giới thiệu**: tab thứ 6 của bảng Nhân vật, chữ ở `data/characters/gioi_thieu.json` (mỗi mã nhân vật một đoạn, xuống dòng bằng \n), để trống thì hiện "Chưa có thông tin.".
- Test `tests/test_panels.gd`.
