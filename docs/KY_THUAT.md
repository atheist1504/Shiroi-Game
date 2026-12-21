# Kỹ thuật — kiến trúc Shiroi (mảng 12)

Tài liệu cho phần kỹ thuật của báo cáo đồ án. Viết 2026-12-20 theo source hiện có (Godot 4.7.2, GDScript). Chỉ mô tả cái đã có trong code; số liệu kiểm thử xem `PROJECT_STATUS.md`.

## Tổng quan

- Một cảnh chính duy nhất `main.tscn` (`run/main_scene`), chứa cả màn bắt đầu (`TitleMenu`, `title_menu.gd`), thế giới, nhân vật và mọi bảng giao diện. Không đổi cảnh khi chơi.
- Trạng thái dùng chung giữa các hệ thống nằm trong 13 **autoload** (singleton). Nút trong cảnh chỉ giữ hình, va chạm và logic tại chỗ; đọc/ghi trạng thái qua autoload.
- Hệ thống mới (từ tháng 12) lưu trạng thái bằng **cờ WorldState** (`set_flag`/`get_flag`), nên không phải đổi cấu trúc file save.

## Autoload (`project.godot`, theo thứ tự nạp)

| Autoload | File | Vai trò |
|---|---|---|
| EventBus | `event_bus.gd` | Tín hiệu chung (nhặt đồ, quái chết...) để các hệ thống không gọi thẳng nhau |
| WorldState | `world_state.gd` | Vùng đã khám phá/mở, boss đã hạ, **cờ thế giới** (từ điển khóa → giá trị) |
| QuestManager | `quest_manager.gd` | Nhiệm vụ, tiến độ; dữ liệu ở `data/quests/quests.json` |
| SaveManager | `save_manager.gd` | Lưu/tải JSON theo slot, F5/F9 |
| InventoryManager | `inventory_manager.gd` | Túi 24 ô, định nghĩa vật phẩm |
| NotificationManager | `notification_manager.gd` | Thông báo góc trên trái |
| CraftingManager | `crafting_manager.gd` | Công thức chế tạo, vũ khí |
| BaseManager | `base_manager.gd` | Trại: công trình, cấp, Kho chứa, vòng Trại |
| WorldClock | `world_clock.gd` | Đồng hồ giờ game, chỉ chạy khi chơi (mốc hồi sinh, ngày đêm, đột kích) |
| WalletManager | `wallet_manager.gd` | Vàng, Tinh Vẫn |
| GachaManager | `gacha_manager.gd` | Triệu hồi (tỉ lệ, bảo hiểm, seed) |
| PartyManager | `party_manager.gd` | Nhân vật sở hữu, đội 3 người, cấp, vũ khí, kỹ năng |
| AudioManager | `audio_manager.gd` | Tiếng hiệu ứng, nhạc theo vùng |

## Cảnh chính `main.tscn`

Các nhóm nút chính (con trực tiếp của `Main`):

- **Môi trường:** `Environment/Terrain` (`scenes/world_map.tscn`, `world_terrain.gd`, nhiều lớp TileMapLayer), `Environment/Zones` (vùng có tên, `map_zone.gd`), cổng vùng, `ResourceNodes` (cây, đá, quặng — `resource_node.gd`).
- **Nhân vật, quái:** `Player` (`player.gd`, `skill_component.gd`, `player_anim_controller.gd`), các slime/sói (`slime.gd`), `TestBoss`.
- **Hệ thống trong cảnh:** `NPCManager` (lưới đường A*, NPC), `WorkerManager` (trạm khai thác, người chở hàng), `BaseRaid` (đột kích), `TreasureChests`, `DayNight`, `TutorialTips`, `WanderingMerchant`, `FirstNight` (màn đêm đầu), `DiscoveryPoint`.
- **Giao diện:** `UI` (HUD, `hud.gd`), `Minimap` (bản đồ nhỏ + bản đồ M), `QuestJournal`, `InventoryUI`, `CraftingUI`, `GachaUI`, `PartyUI`, `CharacterUI`, `NarrativeUI`, `PauseMenu`, `TitleMenu`, `DebugPanel` (F3).

Sơ đồ kiến trúc dạng ảnh cho báo cáo: `docs/screenshots/so_do_kien_truc.png` (vẽ bằng `python tools/make_architecture_diagram.py`, thêm 2026-12-21; đổi kiến trúc thì sửa danh sách trong script rồi chạy lại).

Sơ đồ phụ thuộc (mũi tên: "đọc/ghi"):

```
 Nút trong cảnh (Player, ResourceNode, TreasureChests, DayNight, WorkerManager, UI...)
        │  gọi hàm / nghe tín hiệu
        ▼
 Autoload: WorldState · Inventory · Wallet · Party · Base · Quest · WorldClock · Gacha
        │  to_dict() / load_from_dict()
        ▼
 SaveManager ──JSON──▶ user://saves/slot_NN.json
```

## Luồng chạy

1. Mở game → `main.tscn` nạp, `TitleMenu` che màn hình: Chơi mới / Tiếp tục (Slot 1) / Thoát.
2. Chơi mới → đặt tên (cờ `player_name`) → `NarrativeUI` phát mở đầu → `FirstNight` chạy đêm đầu (tập kỹ năng, 3 sói + Sói Đầu Đàn) → trời sáng, chu kỳ ngày đêm bắt đầu (cờ `day_cycle_start`).
3. Tiếp tục → `SaveManager.load_game(1)`.
4. Khi chơi, `WorldClock` tăng giờ game; các hệ thống so giờ với mốc lưu trong cờ (hồi sinh tài nguyên `respawn_at_<id>`, quái đặt sẵn, đột kích, ngày/đêm, thương nhân).

## Luồng lưu/tải (`save_manager.gd`)

**Lưu (`save_game`)**
1. Chặn khi đang bận, nhân vật đã gục, hoặc đang bật kiểm thử túi đồ.
2. Gom dữ liệu: vị trí/máu/thể lực người chơi; `to_dict()` của WorldState, QuestManager, Inventory; tài nguyên đã khai thác; đồ rơi trên đất; trạng thái quái; Trại, NPC, thợ; các autoload tùy chọn (`world_clock`, `wallet`, `gacha`, `party`).
3. Ghi `schema_version` (hiện 3), `game_version`, giờ lưu, thời gian chơi, đường dẫn cảnh.
4. Ghi an toàn: ghi file tạm → đổi tên file cũ thành `.replace_backup` → đổi tên file tạm thành file chính; lỗi giữa chừng thì khôi phục bản cũ.

**Tải (`load_game`)**
1. Đọc file chính (thiếu thì đọc `.replace_backup`), phân tích JSON.
2. Từ chối file có `schema_version` mới hơn, file không hợp lệ (`_validate_snapshot`), hoặc thuộc cảnh khác.
3. Nạp lần lượt: thời gian chơi → autoload tùy chọn → WorldState → QuestManager → túi đồ → bản đồ, quái, Trại, NPC, người chơi. Khóa thiếu (save cũ) nhận giá trị mặc định.

**Quy ước cho hệ thống mới:** lưu bằng cờ WorldState, giá trị là kiểu JSON được (số, chuỗi, mảng, từ điển). Ví dụ: `chests_opened`, `chests_seen`, `waypoints_found`, `tips_seen`, `merchant_bought`, `strain_<id>`. Cờ thiếu nghĩa là trạng thái game mới, nên save cũ vẫn tải được.

## Kiểm thử tự động

- `tests/test_*.gd` là script `extends SceneTree`, nạp `main.tscn` chạy headless, kiểm từng mục bằng `_check`, in `PASS/FAIL` và thoát mã 0/1.
- `tests/run_tests.ps1` chạy từng file với Godot `--headless`, ghi log ra thư mục tạm, tóm tắt `pass/fail/script_errors`; sao lưu và trả lại thư mục save thật trước/sau khi chạy. Lọc bằng `-Filter <tên>`.
- Lưu ý: trong test headless `await process_frame` tới trước `_process` của nút, nên chờ 2 khung trước khi kiểm. Lưới đường (`npc_manager.gd`): dò cả bản đồ (100–260 ms) chỉ khi vào game và tải save; từ 2026-12-20 xây/phá công trình chỉ dò lại vùng quanh nó (`refresh_navigation_area`, ~0,2 ms), sau 2 khung vật lý để va chạm mới đã vào thế giới (cách cũ dò ngay nên bỏ sót công trình vừa xây). `test_week8_world` nay đo cập nhật cục bộ.
- Bảng kết quả cho báo cáo: `python tools/make_test_report.py <thư mục log> <ngày>` (thư mục log là dòng "Logs:" cuối lần chạy `run_tests.ps1`) ghi `docs/KET_QUA_KIEM_THU.md`: mỗi file test một dòng (chú thích đầu file, số mục đạt, kết quả) và tổng số mục. Sinh lại sau mỗi lần chạy toàn bộ, không sửa tay.
- Kiểm tra bằng mắt: chạy Godot có cửa sổ với script chụp (ví dụ `tools/capture_dec20.gd`), ảnh lưu ở `docs/screenshots/`.

## Công cụ sinh tài nguyên (`tools/`)

Chạy bằng Godot `--headless --script`: `gen_world_art.gd` (bản đồ, tile), `ai_art.gd` (ghép hình AI), `make_enemy_sprites.gd` (quái pixel), `make_char_sheets.gd`/`make_char_art.gd` (nhân vật), `make_ui_frames.gd`, `make_skill_icons.gd`, `make_sfx.gd` (âm thanh tổng hợp).

## Xuất bản

`Godot --headless --path . --export-release "Windows Desktop" build/Shiroi.exe` (pck nhúng trong exe, ~119 MB).
