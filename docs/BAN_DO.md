# Bản đồ và khám phá

Mảng 6.

## Đã chốt

- (2026-11-10) Khu vực đầu tiên của game tên là **Rừng Nguyệt Ảnh**, chính là map đang làm.
- (2026-11-13, thay ngày 2026-11-15 bằng vùng nối ra lục địa) Vùng chơi hình bầu dục bo tròn, không chữ nhật; rừng chỉ dùng cây trăng tán xanh bạc (hợp tên Nguyệt Ảnh), cây khô ở Tàn Tích. Bản đồ nhỏ hình tròn.
- (2026-11-13) Thế giới là một lục địa lớn (núi tuyết phía bắc, sông, hồ, biển bao quanh). Hiện chỉ Rừng Nguyệt Ảnh chơi được; phần còn lại bị **mây đen** che, vừa là ranh giới trong game vừa che trên bản đồ M. Làm vùng mới thì mở mây chỗ đó.
- (2026-11-13, chốt lại) Rừng Nguyệt Ảnh là **rừng**, không xếp ô: bỏ Đầm Lầy, Đồi Cát và bức vách thẳng chia đôi bản đồ. Giữ 3 mỏ (thành bãi đá lộ quặng giữa rừng) và Tàn Tích (phế tích trong vòng vách đá, cổng ở khe phía bắc). Có sông chảy từ bắc xuống, uốn về tây nam đổ vào hồ, 4 cây cầu.
- (2026-11-13) Khu căn cứ tên **Trại** (bỏ tên Thung Lũng Hy Vọng): vòng tròn quanh đống lửa, bán kính 192, rộng thêm 32 mỗi cấp Nhà ở (2026-11-14), tối đa 320. Không xây sát đống lửa (40). Dân làng không còn tự khai thác; trạm khai thác lo việc này (xem `docs/CAN_CU.md`). Mã nội bộ (`hope_valley_*`) giữ nguyên để save cũ vẫn chạy.
- Chủ dự án có thể tự sửa bố cục sau trong editor.
- Hình bản đồ do code tạo (`tools/gen_world_art.gd`), phong cách tham khảo các bộ tile RPG top-down: cây to tán nhiều chùm, bụi, gốc cây, khúc gỗ, đá rêu, gò đất có vách. Không chép hình từ ảnh tham khảo.

## Đã có trong game

- Rừng Nguyệt Ảnh cũ 2560×1440 (160×90 ô) nay là một phần vùng chơi nối ra lục địa (xem dưới), 6 khu (Trại, Khu Rừng, 3 mỏ, Tàn Tích), cổng Tàn Tích mở theo nhiệm vụ. Khu không còn vẽ khung chữ nhật trong game; tên khu chỉ hiện trên bản đồ M.
- Các lớp trong `scenes/world_map.tscn` (từ dưới lên):
  - **Ground**: nền theo loại.
  - **Blend**: viền cỏ lấn sang nền khác, đường mòn, mảng cỏ cao, đất trống, đồng hoa.
  - **Obstacles**: nước có bờ và bọt, vách đá; các tile này chặn đường.
  - **Decoration**: hoa, đá, nấm, sậy, súng, tảng đá, bụi, gốc cây, khúc gỗ.
  - **StonePickups**: hòn đá nhỏ nhặt được (điểm tài nguyên, xem dưới).
  - **Canopy**: cây, vẽ đè lên nhân vật.
  - **FogBorder**: mây đen bằng shader quanh vùng chơi.
- Nền đổi sắc theo từng mảng lớn nhờ shader trên lớp Ground và Blend, nên không còn những mảng một màu.
- Bản đồ nhỏ (góc trên phải) hiện vùng quanh người chơi. Bản đồ M hiện cả lục địa (`assets/maps/continent.png`), Rừng Nguyệt Ảnh sáng rõ có tên, phần còn lại dưới mây.
- Tường biên và bốn khối chướng ngại cũ không còn hiện khối màu; va chạm vẫn giữ.

## Vùng chơi nối ra lục địa (2026-11-15)

Chủ dự án vẽ đường ranh phía bắc trên bản đồ M; vùng chơi là phần lục địa phía nam đường đó tới bờ biển, thay cho hình bầu dục. Đã bỏ cột mốc và % khám phá (thử một lượt rồi bỏ).

- Khung bản đồ 320×134 ô, bắt đầu ở ô (-80, -24) (`MAP_ORIGIN`, `MAP_CELLS` trong `scripts/world_terrain.gd`). Rừng Nguyệt Ảnh cũ giữ nguyên tọa độ 0..160 × 0..90 nên Trại, vật thể, nhiệm vụ không phải dời.
- Phần mới lấy địa hình theo độ cao, độ ẩm của ảnh lục địa: biển nông, bãi cát, cỏ, rừng (cùng nhiễu với rừng cũ để chỗ nối liền), đất cao, núi đá chặn đường, sông. Phía bắc đường ranh là mây; phía nam mở hết tới mép khung, cả biển sâu hai góc dưới (2026-11-15, chủ dự án yêu cầu), chỉ 3 ô sát mép khung là mây. Lá súng chỉ rải ở hồ, sông trong Rừng Nguyệt Ảnh. Vòng vách Tàn Tích chỗ trước bị hình bầu dục cắt đã đắp lại. Phần mới chưa có tài nguyên, quái, nhiệm vụ.
- Mép vùng chơi lưu ở `assets/maps/play_mask.png` (khoảng cách tới mép); mây trong game (`fog_border.gd`) và bản đồ M dùng ảnh này.
- Bản đồ M mở theo chỗ đã đi (bán kính 360 quanh người chơi, lưu cờ `map_revealed` trong WorldState). Chỉ có một nút ◆ ở Trại để dịch chuyển về (không dùng trong đêm đầu). Bản đồ nhỏ góc phải chưa che.
- Đá, sắt, vàng khai thác được vẽ thành cụm đá có tinh thể quặng (xám bạc, cam, vàng), hàng 24 cột 10/12/14 của ảnh tile.
- Lưới đường đi của NPC phủ cả bản đồ (khoảng 65 ms khi dựng lại). Bỏ 4 tường biên cũ.

## Hình do AI vẽ (2026-11-15)

Theo quyết định chung ở `docs/KE_HOACH.md` (dùng AI thì ghi rõ): cây, vật thể, quặng, cầu trên bản đồ là **hình do công cụ AI vẽ**, chủ dự án cung cấp, phong cách lấy cây tán xanh bạc làm chính, không chép hình game khác.
- Ảnh gốc: `assets/tiles/source/` (`tileset_ai_ref1.webp` tấm mẫu, `ai_trees`, `ai_shore`, `ai_cliff_bridge`, `ai_resources`, `ai_buildings`). Thư mục có `.gdignore` nên Godot không nhập. Nền ô vuông trong ảnh là vẽ giả, được xóa bằng code.
- `tools/ai_art.gd` cắt từng món theo khung ghi trong file, thu về cỡ ô 16 (cây to 48×48, cụm quặng 32×32) và dán đè lên `terrain_tiles.png` ở bước `-- images`; đồng thời ghi hình công trình vào `assets/art_ai/`. Đổi ảnh gốc thì phải đo lại khung.
- Đã thay: cây to (3 biến thể cây tán xanh bạc ở cột 0, 3, 12 hàng 21, rừng dùng xen kẽ; cây thu, cây hoa hồng), cây 2×2 (thông, cây khô...), bụi hoa, gốc cây, khúc gỗ, cỏ bụi, cụm đá/sắt/vàng, cột đá đổ, tinh thể, cầu gỗ. Điểm tài nguyên cây dùng cây tán xanh bạc, thảo dược dùng bụi quả đỏ `assets/art_ai/herb_bush.png` (2026-11-17, ảnh chủ dự án gửi, gốc ở `assets/tiles/source/ai_herb_bush.webp`; trước là bụi quả xanh).
- Chưa thay (vẫn vẽ bằng code): ô nền (cỏ, đất, cát, đá...), bờ nước, vách đá, gò đất, đá rêu, nấm. Ảnh mẫu AI có lưới kẻ sẵn, bờ nước và vách vẽ liền thành mảng chứ không phải ô rời theo hướng, nên chưa ghép được; cần AI vẽ lại thành ô 16×16 rời (8 hướng + 4 góc trong).
- (sau, cùng ngày) Hình AI gốc nhiều sắc độ nên trông như ảnh dán lên nền phẳng: `ai_art.gd` `flatten()` gom mỗi hình về 6–10 màu, hạ độ rực, thêm viền tối 1 điểm (công trình 8 màu). Riêng cụm đá xám giữ nguyên (chủ dự án thấy hợp) và thay luôn tảng đá, hòn đá nhỏ cũ. Quặng sắt và vàng cũng dùng cụm đá này, lộ vân gỉ cam / cục vàng trên các mặt sáng (`ore_tint()`), thay hình quặng AI riêng.
- (sau, cùng ngày) Dọn bố cục ở bước `-- expand`: bỏ cát giữa đất liền (chỉ còn cát ven nước), bỏ các dải vách trên đất cao của lục địa, bỏ cát và vách sót dọc mép khung Rừng Nguyệt Ảnh cũ (trừ vòng vách Tàn Tích). Phía đông giờ là bãi đất trống rộng.
- Ảnh chụp để duyệt: `docs/screenshots/` (Trại, rừng, mỏ đá, mỏ sắt, mỏ vàng, phía đông, Tàn Tích, bờ biển).

## Dọn bản đồ, hòn đá nhặt được (2026-11-17)

Chủ dự án yêu cầu, làm ở bước `-- paint`:
- Bỏ hết **gò đất cao** (đồi có vách), không sinh lại nữa.
- Bỏ **cây tán xanh bạc cột 12** (hàng 21) khỏi rừng; rừng dùng cột 0 và 3. Điểm tài nguyên cây cũng đổi sang cột 0.
- Bỏ **bụi hoa 2x2** (cột 2 hàng 24).
- Nền đá / gỉ sắt / vàng chỉ còn ở **3 bãi mỏ lớn**; 5 bãi nhỏ lạc chỗ (dưới 100 ô) đổi thành cỏ/rừng. Bỏ các điểm tài nguyên đá, vàng nằm trên đó (`far_rock_01..03`, `far_gold_01..02`) và 2 tảng đá ngoài mỏ (`rock_01`, `rock_02`); `zone_iron_01` dời vào nền quặng sắt (1448, 520). (sau) Bỏ luôn 2 cục đá trong Trại (`hv_rock_01`, `hv_rock_02`).
- **Hòn đá nhỏ nhặt được:** rải trên cỏ và đất trống (tránh Trại, đường mòn, cây, vật cản), mỗi hòn bấm F được 1 Đá, hồi sau 90 giây. Là điểm tài nguyên `node_type = "pebble"` dưới node `StonePickups` của `world_map.tscn`, `node_id = pebble_<x>_<y>` theo ô. Hiện 42 hòn. Đá trang trí nhỏ không còn rải trên cỏ, đất để khỏi lẫn với hòn nhặt được (trên bãi mỏ, cát vẫn còn).
- Còn lại chưa đổi: tảng đá trang trí 2x2 (cột 0 hàng 24) trông giống điểm đá mỏ nhưng không khai thác được.
- **Bụi thảo dược nhặt được** (sau, cùng ngày): bụi tối 1 ô (cột 7 hàng 24, dương xỉ) không còn rải làm trang trí; chỗ đó (ngoài Trại, xa mép mây) thành điểm thảo dược `node_type = "herb"`, hình bụi quả đỏ, 1 Thảo dược mỗi bụi, hồi sau 45 giây, dưới node `HerbPickups` (`node_id = herb_<x>_<y>`). Hiện 31 bụi. Cùng hình với các điểm thảo dược đặt sẵn.
- (sau nữa) **Cầu** rộng 3 ô thay vì 2 (nhân vật cao 24 px, đứng hàng dưới cầu 2 ô bị nước chặn); bước `-- paint` nới một lần, đánh dấu metadata `bridges_widened`.
- **Ô đất lạc giữa nước** (đảo dưới 8 ô, mũi đất 1 ô có 3 mặt là nước) đổi thành nước, trừ cầu và chỗ có người/quái/tài nguyên.
- Bỏ **bụi xanh nhỏ** (cột 12 hàng 15), **tinh thể xanh** (cột 9 hàng 15) và **tảng đá trang trí trên nền mỏ** (đá, sắt, vàng).
- **Gốc cây** (cột 4 hàng 24) bớt một nửa; gốc còn lại là điểm tài nguyên `node_type = "stump"`, 1 Gỗ, hồi sau 60 giây, dưới node `WoodPickups` (`node_id = stump_<x>_<y>`). Hiện 25 gốc; 33 bụi thảo dược, 42 hòn đá.
- (sau nữa) **Cây tán trơn sẫm** (cột 0 hàng 21) bớt còn khoảng 1/4 số cây rừng, cây nào cũng chặt được 3 Gỗ (node `TreeNodes`, `node_type = "tree"`); trong Trại hay sát mây thì dùng cây cột 3 trang trí. **Tảng đá 2x2** bớt một nửa, đập được 3 Đá (node `RockNodes`, `node_type = "rock"`). Hiện 47 cây, 26 tảng.
- (2026-12-25) **Cây trang trí chém được** (`scripts/decor_trees.gd`, lớp `Canopy`, cây không có chữ [F]): đòn đánh kiếm, búa, thương 3 nhát thì đổ, đổ 2 cây được 1 Gỗ (cây lẻ nhớ ở cờ `trees_felled_odd`), mọc lại sau 60 giây giờ game; tải lại thì cây đứng đủ. Cây có [F] giữ nguyên 3 Gỗ. Mô tả ở bảng H, tab Địa hình.
- **Không che nhau:** cây cách cây 3 ô (tán 3x3), cách mọi vật nhặt được và vật thể 2 ô; mọi vật thể tránh điểm đặt sẵn 2 ô. Test kiểm tán cây không chồng nhau.
- (sau nữa) **Sông thẳng ở chỗ cầu:** 3 ô trước và sau mỗi cầu, sông là dải thẳng đúng bề rộng cầu, vuông góc với cầu; nước lệch hai bên thành đất; nhánh sông đổ vào từ bên hông (cầu ở khúc rẽ) nối thẳng vào dải. Cầu thành hình chữ nhật. (`_straighten_bridges`)
- **Đường mòn tới cầu** nở rộng bằng cầu (3 ô) trong 4 ô cuối. (`_widen_trail_at_bridges`) Góc ô đường mòn lấp khi hai cạnh kề đều nối (`_trail_inside`), nên chỗ đường rộng không còn lộ chấm cỏ ở góc ô (ảnh `docs/screenshots/duong_mon_rong.png`).
- **Hồ tây nam thông ra biển** bằng kênh rộng 2 ô ở chỗ hồ gần biển nhất. (`_connect_lake_to_sea`)
- **Không còn ô lẻ:** mảng nền cỏ/rừng/cát/đất/bùn dưới 30 ô đổi theo nền bao quanh (trừ đất Trại, cầu); mảng cỏ cao/đất trống/đồng hoa dưới 24 ô bỏ. (`_merge_small_ground_patches`, `_patches`)
- (sau nữa) **Hình hòn đá nhặt được** (ô `MOSSROCK`, cột 8 hàng 24, `ART_PEBBLE`) thay bằng đống đá chủ dự án gửi (`assets/tiles/source/ai_pebble.png`, nền trong suốt), thu về 14×12 và căn giữa ô; dán ở bước `-- images`. `ai_art.gd` đọc được ảnh gốc `.png` khi không có `.webp`. Đá trang trí nền (cột 5 hàng 15) giữ cụm đá xám cũ. Ảnh: `docs/screenshots/hon_da_moi.png`.

## Bố cục tileset (2026-12-25)

Bỏ 98 ô bản đồ không dùng (và 16 ô trống ở hàng 35), xếp lại theo nhóm: `assets/tiles/terrain_tiles.png` còn 16 cột × 25 hàng (trước 41). Bản đồ giữ nguyên hình, va chạm, loại nền. **Số hàng/cột ở các mục khác trong file này là của bố cục cũ 41 hàng.** Ảnh: `docs/screenshots/tileset_moi.png`, so trước và sau: `docs/screenshots/ban_do_truoc_sau_tileset.png`.

| Hàng | Nội dung |
|---|---|
| 0–4 | Nền, mỗi loại 8 ô: cỏ, rừng / đất, đá / gỉ sắt, vàng / cát, phế tích / tuyết. Hàng 4 cột 8, 9 cầu; 10 ô khóa (trong suốt); 11 bóng vách |
| 5, 6 | Biển bờ cát; sông hồ bờ cỏ |
| 7, 8 | Viền cỏ; viền rừng |
| 9, 10, 11 | Đường mòn; cỏ cao; đồng hoa |
| 12 | Vách đá |
| 13–17 | Sườn đồi; sườn núi đá (ô ngoài, ô trong); sườn tuyết (ô ngoài, ô trong) |
| 18–20 | Cây: cột 0 cây thu thập [F], 3 cây trang trí, 6 dừa, 8 thông, 10 cây khô |
| 21–22 | Thu thập: cột 0 đá, 2 sắt, 4 vàng, 6 Tinh ngân, 8 bụi Mật hoa; hàng 22: 10 hòn đá, 11 vỏ sò, 12 gốc cây, 13 Trường sinh thảo |
| 23 | Trang trí nhỏ (hoa, sỏi, nấm, lá súng...); cột 7, 9, 12 để trống (đã bỏ lau sậy, tinh thể xanh, bụi xanh nhỏ) |
| 24 | Cột 0 khúc gỗ, 2 cột mốc, 3 sỏi, 4 nấm |

- **Quặng Tinh ngân** vẽ lại cùng cụm đá với quặng đá/sắt/vàng: đá ngả xanh lạnh, vân bạc xanh, tuyết phủ đỉnh (`cold_rock`, `snow_cap` trong `tools/ai_art.gd`). Ảnh `docs/screenshots/quang_tinh_ngan.png`.
- **Bản đồ nhỏ và bản đồ M** hiện thêm đồng hoa (ô có bông thì điểm màu hoa) và cỏ cao (`minimap.gd`); không vẽ cây. Ảnh `docs/screenshots/ban_do_nho_dong_hoa.png`.

`tools/gen_world_art.gd` vẽ trên bản nháp 41 hàng (hằng `ROW_*`, `*_TILE`) rồi chép sang ảnh tile theo bảng `LAYOUT`. Đổi chỗ ô thì sửa `LAYOUT`, chạy lại các bước sinh hình, và sửa vị trí trong `resource_node.gd`, `inventory_manager.gd`, `minimap.gd`.

## Sửa bản đồ

**Cách 1, vẽ tay trong editor:** mở `scenes/world_map.tscn`, chọn lớp, mở bảng **TileMap** rồi vẽ, xong lưu (Ctrl+S).
- Tile chặn đường đặt ở lớp Obstacles.
- Mỗi tile nền có **custom data "ground"** (0 cỏ, 1 rừng, 2 đất, 3 đá, 4 gỉ sắt, 5 vàng, 6 bùn, 7 cát, 8 tàn tích, 9 nước, 10 vách đá).
- Tile trong Ground: hàng = loại nền, cột 0–7 = biến thể.

**Cách 2, đổi loại nền rồi cho code tô lại:** sửa loại nền ở lớp Ground/Obstacles, rồi chạy bước 3 dưới đây. Code tự chọn biến thể, bờ nước, viền cỏ, đường mòn, cây và vật thể. Lưu ý: chạy bước 3 sẽ xóa những gì vẽ tay ở lớp Blend, Decoration và Canopy.

**Thay hình:** sửa thẳng `assets/tiles/terrain_tiles.png` bằng phần mềm vẽ, hoặc thay ảnh khác **cùng bố cục**; bản đồ đổi theo ngay. Bố cục từng hàng ghi ở đầu `tools/gen_world_art.gd`. Muốn thêm bộ tile mua hoặc tải về thì thêm atlas source mới vào `terrain_tileset.tres`, giữ ô 16×16 và đặt custom data "ground".

**Chạy lại code sinh hình** (từ thư mục dự án, dùng Godot ở ổ D):
1. `Godot --headless --path . -s tools/gen_world_art.gd -- images`: vẽ lại ảnh tile và ảnh lục địa.
2. `Godot --headless --path . --import`: Godot nhập ảnh mới.
2a. `Godot --headless --path . -s tools/gen_world_art.gd -- expand`: nối bản đồ ra lục địa theo đường ranh `NORTH_EDGE`, ghi lại `play_mask.png`; giữ Rừng Nguyệt Ảnh cũ. Sau đó chạy `--import` rồi bước 3.
2b. (Chỉ khi muốn dựng lại bố cục từ đầu) `Godot --headless --path . -s tools/gen_world_art.gd -- layout`: dựng lại loại nền theo các hằng số đầu phần "bố cục rừng" (sông, cầu, hồ, vòng vách Tàn Tích, bãi đá). Bước này chỉ dựng phần 160×90 cũ, xóa mọi sửa tay ở lớp Ground/Obstacles và báo nếu có vật thể bị nước hay vách đè lên. Sau đó chạy bước 2a rồi bước 3.
3. `Godot --headless --path . -s tools/gen_world_art.gd -- paint`: dựng tileset và tô lại bản đồ. Bo hồ chỉ chạy một lần (đánh dấu bằng metadata trên node Terrain), nên chạy lại không làm hồ bị ăn mòn thêm. Bước này cũng sinh lại hòn đá nhặt được (node `StonePickups`).

Khác:
- Khung bản đồ và vị trí trong lục địa khai báo trong `scripts/world_terrain.gd` (`MAP_ORIGIN`, `MAP_CELLS`, `WORLD_CELLS`, `REGION_OFFSET`); đường ranh phía bắc là `NORTH_EDGE` trong `tools/gen_world_art.gd`. Vật thể nên nằm chỗ `play_shape_value` < 0,85 (cách mép mây hơn khoảng 2 ô).
- Tên khu và viền khu là các node `Environment/Zones/*` trong `main.tscn`.
- `tests/test_map_terrain.gd` kiểm tra Trại, hồ, sông chặn đường và cầu, vòng vách Tàn Tích; đổi bố cục thì có thể phải sửa tọa độ trong đó.

## Còn cần chốt

- Tên và nội dung các vùng ngoài Rừng Nguyệt Ảnh (lore chưa chốt nên trên bản đồ chưa đặt tên).
- Tên các khu trong map, ví dụ "Khu Rừng" hiện tại dễ trùng ý với Rừng Nguyệt Ảnh.
- Bốn khối chướng ngại thử nghiệm cũ (Box1–4) đã xóa khỏi main.tscn.
- Cây hiện đè lên nhân vật khi đi qua (lớp Canopy ở trên); chưa có sắp xếp theo chiều sâu.

## Bờ nước, đường mòn, cột mốc (2026-11-19)

Chủ dự án yêu cầu (sau khi xem ảnh đường không khớp cầu, đường cụt, dải màu lạ giữa các nền): giáp biển thì thành bãi cát, gần sông thì cỏ rậm; bãi cát nhặt được vỏ sò. Làm ở bước `-- paint` (`tools/gen_world_art.gd`):
- **Biển hay nước ngọt** (`_sea_water`): nước ngọt là nước trong khung Rừng Nguyệt Ảnh 160x90 cũ và sông vẽ trên ảnh lục địa (`RIVER_COLOR`); biển là nước còn lại nối với ô biển `SEA_SEED` (100, 100), không loang qua nước ngọt (hồ nối biển bằng kênh vẫn là hồ).
- **Nền bờ** (`_shore_types`): đất trong 3 ô quanh biển thành cát; đất trong 2 ô quanh sông/hồ thành rừng (cỏ rậm). Không đụng bãi mỏ, Tàn Tích, Trại (24 ô quanh đống lửa).
- **Ô nước ngọt** dùng hàng 28 mới: mép cỏ rậm sẫm, nước sát bờ tối hơn, không bọt trắng. Biển giữ hàng 11 (cát ướt + bọt).
- **Viền chuyển tiếp** lấy màu theo ô bên cạnh: giáp rừng dùng hàng 29 mới (cỏ rậm), giáp cỏ dùng hàng 13 như cũ. Trước đây luôn là cỏ sáng nên giữa đất và rừng có vạch xanh lạ.
- **Đường mòn** dùng đúng màu nền đất (`DIRT_C`), nên nối vào bãi đất và đầu cầu không lệch màu.
- **Cột mốc gỗ** (ô hàng 25 cột 4) ở cuối 2 tuyến đường vào rừng không có địa danh: (40, 70) và (85, 80). Các tuyến khác dẫn tới khu mỏ, rừng, Tàn Tích, chỗ xuất phát.
- **Vỏ sò** (ô hàng 25 cột 5): vật nhặt được trên cát trong 4 ô quanh biển, thưa, node `ShellPickups`, `node_type = "shell"`, 1 Vỏ sò, hồi sau 90 giây. Hiện 22 vỏ sò.
- Ảnh tile cao thêm 2 hàng (`ROWS` 30). Ảnh: `docs/screenshots/bai_bien_vo_so.png`, `bo_ho_co_ram.png`, `duong_vao_cau.png`, `cot_moc.png`.
- Còn lại: nhiều cầu trên sông không có đường mòn nào đi qua (39 ô cầu, đường chỉ đi theo 8 tuyến cố định).

## Biển ngoài, sông trong; bãi cát có sỏi (2026-11-21)

Chủ dự án yêu cầu (ảnh có cây trên cát, vệt bờ cỏ sẫm giữa biển): ngoài đất liền là biển hết, vào sâu mới là sông; cây trên cát bỏ, thay bằng sỏi và ít đá nhỏ.
- **Biển** (`_sea_water`): không còn coi mọi nước trong khung 160x90 cũ là nước ngọt. "Lõi" là ô nước có cả khối 7x7 quanh nó là nước (ô mây ở mép khung tính như nước); biển là lõi nối với mép khung (hoặc gần `SEA_SEED`) cộng 3 ô quanh lõi, thêm vịnh hẹp dưới 40 ô dính biển. Sông, kênh hẹp không có lõi; hồ tây nam, hồ phía đông có lõi nhưng không nối biển nên vẫn là nước ngọt.
- Bờ biển vì vậy dài hơn: đất trong 3 ô quanh biển thành cát như cũ (`_shore_types`). Lá súng chỉ ở nước ngọt.
- **Bãi cát không có cây**: `_pick_tree` bỏ cây nếu tán 3x3 chạm ô cát. Trên cát rải **sỏi** (ô `GRAVEL_TILE` hàng 25 cột 6, 9%), hòn sỏi nhỏ (3%) và đá nhỏ (1,5%), đều chỉ để trang trí. Vỏ sò: 68.
- Ảnh: `docs/screenshots/bien_bai_cat.png`, `cat_soi.png`.

## Đường mòn nối liền (2026-11-24)

Chủ dự án báo đường bị hở ở chỗ vào Trại và đầu cầu. Nguyên nhân: ô đường mòn chỉ coi ô đường mòn bên cạnh là nối, nên chỗ giáp nền đất (bãi Trại) hay cầu vẫn chừa viền cỏ 2 px. Bước `-- paint` giờ coi ô cầu và ô nền đất (không vật cản) bên cạnh cũng là nối. Ảnh: `docs/screenshots/duong_noi_trai.png`, `duong_noi_cau.png`. Một số cầu vẫn chưa có đường mòn đi qua (việc cũ chưa làm).
- (sau, cùng ngày) Kiểm hết đường mòn và 4 cầu: đường giờ nối liền cả sang bãi mỏ đá/sắt/vàng và nền Tàn Tích (`TRAIL_JOIN_GROUNDS`); bỏ mẩu đường lẻ 1–2 ô sót lại khi đường cắt góc bãi mỏ (trước trông như nối chéo, hở góc); tuyến Cổng Tàn Tích đi tới nền Tàn Tích (133, 51) qua khe cổng thay vì dừng giữa rừng; thêm tuyến Trại → cầu đông nam (73..75, 51..54) → đường phía đông, nên cả 4 cầu đều có đường qua; thêm cột mốc ở đầu đường chỗ xuất phát (40, 22). Chỉ còn 3 đầu cụt, đều có cột mốc. Ảnh: `cau_dong_nam.png`, `duong_tan_tich.png`, `duong_mo_vang.png`.
- (sau nữa, cùng ngày) Chủ dự án thấy cầu đông nam Trại (ô 73..75, 51..54, cầu (1180, 860) trong `BRIDGES`) không cần: bỏ cầu (ô cầu thành nước, `REMOVED_BRIDGES`) và bỏ tuyến đường vừa thêm qua nó. Còn 3 cầu, đều có đường qua; phía nam sông vẫn tới được qua cầu tây nam (800, 1000). Ảnh: `bo_cau_dong_nam.png`.

## Vẽ cả lục địa, chỉ mở vùng chơi (2026-11-24)

Chủ dự án chốt: vẽ ô tile cho cả lục địa; vùng đi được giữ như cũ (Rừng Nguyệt Ảnh và phần đất phía nam tới bờ biển); phần còn lại phủ mây đen như trước.
- Khung bản đồ thành **320x180 ô** (`MAP_ORIGIN` (-80, -70), `MAP_CELLS` (320, 180) trong `scripts/world_terrain.gd`), trùng với lục địa (`WORLD_CELLS`). Tọa độ Rừng Nguyệt Ảnh, Trại, vật thể không đổi.
- **Lớp `Locked`** (sau Obstacles trong `world_map.tscn`): ô chưa mở, tile VOID trong suốt có va chạm. Ô bên dưới có địa hình thật (nền, nước có bờ, cây). Trước đây ô ngoài vùng chơi là VOID ở lớp Obstacles, không có địa hình. `get_ground_at` đọc lớp Locked trước. Mở vùng mới: đổi đường ranh `NORTH_EDGE` rồi chạy `-- expand`, `--import`, `-- paint` (hoặc xóa ô ở lớp Locked trong editor và sửa `play_mask.png`).
- **Phía bắc** (chỉ trong vùng chưa mở): nền **tuyết** mới (loại nền `SNOW` = 12, hàng tile 30), đá núi (nền STONE), đất cao, rừng, cỏ theo độ cao/độ ẩm của ảnh lục địa như `_biome`. Đá núi vùng chưa mở không bị đổi thành cỏ (`_drop_stray_rock_patches` bỏ qua ô khóa).
- **Sông trên ảnh lục địa** giờ mới lên bản đồ: trước đây so màu bằng `is_equal_approx` nên không bao giờ khớp (PNG làm tròn màu). Chỉ vẽ ở vùng chưa mở để vùng chơi không bị sông mới cắt; sông từ hồ trên núi chảy liền xuống sông trong rừng.
- Rừng dày chỉ ở dải sát mép mây (`near_edge` trong `_pick_tree`), không phủ kín cả vùng chưa mở. Vật nhặt được, đường mòn không vào vùng chưa mở.
- Bản đồ nhỏ, bản đồ M: ô khóa để trong suốt nên vẫn thấy ảnh lục địa dưới mây như trước. Lưới "đã đi qua" vẫn theo khung cũ (`PLAY_FRAME_ORIGIN` (-80, -24), 320x134) để save cũ đúng chỗ. Lưới đường đi NPC vẫn theo `FloorBackground` (phần phía nam), không chậm thêm.
- Ảnh: `docs/screenshots/ca_luc_dia.png` (không mây), `ca_luc_dia_may.png` (trong game), `song_nui_bac.png`.
- (sau, cùng ngày) **Nút F3 "Mở thế giới (đi xem thử)"** (tab EventBus & Thao tác, dưới "Gọi đợt quái ngay"): bật thì tắt va chạm lớp `Locked` và ẩn mây để đi xem phần chưa mở; bấm lại ("Khóa lại thế giới") thì chặn lại. Chỉ trong phiên chơi, không lưu vào save (`world_terrain.gd` `set_world_open`). Bản đồ nhỏ và bản đồ M cũng hiện hết (không che ô khóa, không mây, không lớp "chưa đi qua"; `minimap.gd` `rebuild_map_texture`), khóa lại thì che như cũ.

## Địa hình theo dãy núi (2026-11-24)

Chủ dự án thấy địa hình (ngưỡng trên nhiễu) phân bố bừa, chốt làm theo quy luật dãy núi, áp cho cả lục địa trừ khung Rừng Nguyệt Ảnh cũ 160x90. Code ở `_continent_fields` (dùng chung cho ảnh lục địa bước `-- images` và bản đồ ô bước `-- expand`):
- **Hình lục địa** (bờ biển, hồ) giữ như cũ (`_continent_elevation`).
- **Độ cao** = nền cao dần trong 40 điểm ảnh tính từ bờ biển + sống núi vẽ sẵn (`RIDGES`: dãy bắc dọc bờ bắc, nhánh đông chạy xuống nam thấp dần, nhánh tây ngắn; mỗi điểm có độ cao đỉnh, giảm theo `exp(-(d/w)^2)`). Trong khung rừng cũ bỏ phần núi.
- **Dải** (`_band_type`, ngưỡng `BAND_*`): cát ven biển → (từ sống núi ra) tuyết → đá → đồi đất → rừng thông → rừng hoặc cỏ theo độ ẩm. Đỉnh thấp thì không có tuyết.
- **Độ ẩm** theo khoảng cách tới nước (biển, hồ, sông): rừng dày dọc sông, hồ, bờ biển; đồng cỏ ở chỗ khô.
- **Sông** vẽ sẵn (`RIVERS`): nguồn ở chân sống núi, theo thung lũng xuống biển hoặc hồ, rộng dần về hạ lưu. Thử cho sông tự dò dốc nhưng đồng bằng phẳng nên sông kẹt thành nhiều hồ, đã bỏ.
- **Cầu tự đặt** (`_bridge_rivers`): sông cắt qua đất chơi được thì đặt cầu 3 ô ở giữa đoạn, vuông góc dòng chảy; chỗ nước rộng hơn 6 ô (cửa sông vào hồ) không bắc. Hiện có 1 cầu mới trên sông phía đông Tàn Tích (ô 170..172, 54..56). Bước `-- expand` in số ô đất chơi được không tới được từ Trại (hiện 4 ô, đảo nhỏ).
- Đất cao sót dọc mép khung rừng cũ (trong 12 ô) đổi thành rừng/cỏ để không lộ dải cắt thẳng.
- Ảnh: `ca_luc_dia.png`, `ca_luc_dia_may.png`, `song_nui_bac.png`, `cau_song_dong.png`.

## Sửa gộp 15 lỗi bản đồ, tầng địa hình, nhảy (2026-11-24)

Chủ dự án báo 15 lỗi và chốt: ngưỡng gộp 30 ô; trong vòng tường Tàn Tích là nền đá cổ; đồi/đá/tuyết là **tầng có vách chặn, có đèo**, áp cả lục địa (khung Rừng Nguyệt Ảnh cũ vẫn phẳng); sông (a) xuyên qua hồ; dừa vẽ bằng code, chỉ trang trí; đồng hoa 12x8, đường dừng ở mép, có bụi hái ra **Mật hoa**; núi tuyết có quặng hiếm **Tinh ngân** và thảo dược **Trường sinh thảo** (tên do chủ dự án đặt). Ảnh trong `docs/screenshots/`.
- **Gộp mảng nhỏ** (`_merge_small_ground_patches`) chạy sau cùng ở `-- paint` (sau đổi nền ven nước), xét cả tuyết/đá ngoài khung cũ; không đụng Trại, bãi mỏ, cầu.
- **Tàn Tích** (`-- expand`): mọi ô không phải vách trong vòng tường là nền Tàn Tích. Ảnh `tan_tich_nen_da.png`.
- **Bờ đá chỗ núi sát biển**: có ô đồi trở lên trong 7 ô thì bờ biển (và cát) thành nền đá thay bãi cát (`_near_high`, `_band_type`). Ảnh `bo_da_nui.png`.
- **Bờ sông theo độ cao**: chỉ đất thấp ven sông/hồ mới thành cỏ rậm; trên núi giữ nền của dải. `-- expand` ghi độ cao từng ô vào metadata `heights` của `world_map.tscn` (0..250).
- **Nguồn sông**: mỗi sông bắt đầu từ hồ tuyết tan nhỏ (`SOURCE_LAKE_R`) dưới đỉnh, suối 1 ô rộng dần; nguồn không ở dải đồi trở lên hoặc sát biển thì báo `LỖI` khi chạy `-- images`. Sông phía tây cũ bỏ (nằm hẳn trong lạch biển, kiểm tra nguồn phát hiện). Ảnh `nguon_song.png`.
- **Sông (a)** (`RIVERS[1]`): từ dãy bắc chảy xéo sang tây, xuyên hồ phía trên Rừng Nguyệt Ảnh (gặp sông chính ở hồ), ra vịnh tây; bỏ đoạn dọc cũ và cầu phía đông Tàn Tích. Ảnh `song_a_qua_ho.png`.
- **Sông đông** (`RIVERS[2]`) qua hồ đông rồi ra biển phía đông. Ảnh `song_dong_ra_bien.png`.
- **Cầu tự đặt** (`_bridge_rivers`): khoảng mỗi 60–80 ô dọc sông dài (tránh 8 ô quanh hồ/biển), và bắt buộc nơi sông cắt đất (xét đất chơi được trước, rồi cả lục địa), cách cửa sông ≥ 6 ô; áp cả vùng khóa; 3 cầu cũ giữ. Hiện 6 cầu mới; cầu ra biển phía đông nằm sát hồ đông (đoạn sông chỉ vài ô, bắt buộc để không cô lập đất). `-- expand` liệt kê mảng đất cô lập: chỉ còn 2 đảo nhỏ (4 ô). Ảnh `cau_tu_sinh.png`.
- **Cửa sông** (`_sea_water`): 6 ô nước ngọt tính từ biển là biển (bờ cát có bọt), nên đổi kiểu bờ ở đoạn sông hẹp bên trong. Ảnh `cua_song.png`.
- **Tầng, vách, đèo** (`_tier_cliffs`): tầng 0 thấp, 1 đồi, 2 đá, 3 tuyết theo độ cao; ô tầng cao giáp đất tầng thấp là vách (CLIFF). Đèo hở theo nhiễu, rồi mảng nào bị nhốt thì mở thêm đèo 3 ô. Không vách trong khung cũ và quanh cầu. Ảnh `vach_tang_deo.png`.
- **Cây** (`_plan_trees`): chọn chỗ theo thứ tự ngẫu nhiên, cách nhau 3–5 ô (giữa cụm 3, mép cụm xa hơn), trộn cây to 3x3 và cây nhỏ 2x2, lệch vài điểm ảnh (ô thay thế 1–4 trong tileset); rừng thông dùng thông. Tán vẫn không che nhau. Ảnh `cay_ngau_nhien.png`.
- **Đồng hoa** (`FLOWER_FIELD` (28, 18) 12x8) cạnh cột mốc (40, 22), không cây, 4 bụi hoa nhặt được 1 Mật hoa (`NectarPickups`, hình hàng 31 cột 5). Ảnh `dong_hoa.png`.
- **Tài nguyên núi** (`_mountain_resource`, thưa, đặt sẵn sâu trong vùng khóa): đồi có tảng đá (`RockNodes`), mạch sắt; đá núi có sắt (`IronNodes`), ít vàng (`GoldNodes`); rừng thông 1/3 cây chặt được 3 Gỗ (`PineNodes`); tuyết có Tinh ngân (`SilverNodes`, `tinh_ngan`) và Trường sinh thảo (`SnowHerbPickups`, `truong_sinh_thao`). Ảnh `tai_nguyen_nui.png`. Chưa có công thức dùng 3 vật phẩm mới.
- **Cây dừa** (hàng 31 cột 0, 2x3, lớp Canopy): thưa trên cát giáp biển, cách nhau ≥ 6 ô, không ở mũi đất hẹp, không dưới chân núi. Ảnh `cay_dua.png`.
- **Nhảy** (Space, `player.gd`): đứng mép vách quay ra vách thì nhảy qua xuống tầng thấp hơn (`find_jump_landing`, `world_terrain.gd` `get_tier_at`); lên tầng cao phải đi đèo; chỗ khác chỉ bật tại chỗ. Lướt né chuyển sang nhấn nhanh chuột phải, giữ chuột phải là chạy.
- Ảnh tile cao thêm 3 hàng (`ROWS` 34): hàng 31 cột 0 dừa, cột 2 Tinh ngân, cột 4 Trường sinh thảo, cột 5 bụi hoa.
- Chưa làm: viền chuyển tiếp giữa các nền đồi/đá/tuyết ở chỗ đèo (vẫn giáp cứng).
- (sau, cùng ngày, chủ dự án thử tay báo) **Cầu nhỏ hơn người**: cầu tự đặt dài tối thiểu 5 ô (`BRIDGE_MIN_LEN`), suối hẹp thì cầu gác lên bờ hai bên và khúc sông ở chỗ cầu rộng ra bằng cầu. Ảnh `cau_dai.png`.
- **Vách trông như thanh đá lơ lửng**: vách tầng thành sườn đá dày 2 ô (`CLIFF_THICK`), vẽ bằng ô riêng hàng 34 (ô ngoài) và 35 (ô trong) theo hướng xuống thấp: tầng thấp ở phía nam thì mặt đá dựng chia khối tảng (cao ~1,5 ô, chân đổ bóng); phía bắc/đông/tây là viền đá lởm chởm thưa dần, phần còn lại trong suốt để nền tầng trên (đất đồi, đá, tuyết) lộ ra. Độ cao được làm mượt trước khi chia tầng nên ranh tầng uốn theo đường đồng mức. Tầng từng ô ghi riêng ở metadata `tiers` (tránh lệch tầng do làm tròn độ cao). Ảnh `vach_suon_da.png`, `vach_tang_deo.png`.
- **Nhảy qua suối hẹp 1 ô** (Space, quay mặt ra suối); nước rộng 2 ô trở lên không qua được; qua suối không lên tầng cao hơn. Suối 1 ô chủ yếu ở gần nguồn (vùng khóa); sông trong vùng chơi phần lớn rộng hơn.

## Vách tầng rõ bậc (2026-12-07)

Chủ dự án so với ảnh map tham khảo, thấy vách tầng không rõ cao thấp; chọn làm cả ba hướng:
- **Ô vách vẽ lại** (`_slope`, hàng 34/35): mặt vách phía nam cao gần 2 ô (ô trong từ điểm ảnh 2 + ô ngoài), màu đá nâu tách khỏi nền, sống đá dọc 4 điểm ảnh, gờ sáng ở mép trên, tối dần xuống chân, chân viền tối. Cạnh đông/tây: dải mặt đá 5 điểm ảnh; cạnh bắc: gờ 5 điểm ảnh. Ô trong chỉ vẽ mặt nam khi ô ngoài bên dưới là mặt nam thật (góc lõm không thò mẩu vách). **Bóng chân vách** là ô hàng 36 cột 0 (`ROW_CLIFF_SHADOW`, `ROWS` 37), đặt ở lớp Decoration ngay dưới mặt vách nam (thử lớp riêng thì cập nhật lưới đường NPC chậm hơn, nên bỏ).
- **Ranh tầng vuông vức** (`_tier_cliffs`, bước `-- expand`): sau khi làm mượt, tầng lấy theo khối 4×4 ô (`TIER_BLOCK`), độ cao từng ô kẹp vào dải của tầng khối; vách chạy thành đoạn thẳng, bẻ góc vuông.
- **Nền**: dải đồi giữ cỏ/rừng (`_band_type` không còn trả đất nâu cho đồi; ô đổi tầng dùng `_tier_ground`); tài nguyên đồi (đá, sắt) chuyển sang nền cỏ/rừng ở độ cao đồi. Nền bớt hạt: `_fill_noise` màu chính ~80%, đốm theo cụm 2×2; bớt lá vụn nền rừng, đá trên nền đá, sỏi trên nền đất.
- Ảnh: `docs/screenshots/vach_tang_moi.png`, `vach_tang_moi_2.png` (chụp với mây và lớp khóa ẩn; vách tầng hiện đều nằm trong vùng còn khóa phía bắc).

## Cây tán xám nhỏ, bờ cát, vật sát nhau (2026-12-07, sau)

Chủ dự án gửi ảnh, chọn qua câu hỏi:
- **Cây tán xám nhỏ** (`TREE.MOON`, hàng 16 cột 4) xóa hẳn, không thay cây khác: `_plan_trees` xếp chỗ như cũ rồi bỏ các cây này, nên cây khác giữ nguyên vị trí.
- **Đường mòn**: có lúc bỏ đường hẹp 1 ô (hiểu "sọc thừa ven đường" là chính đường mòn), chủ dự án hỏi lại nên **khôi phục như cũ**. "Sọc thừa" thật sự là gì thì chưa rõ.
- **Ranh cát–rừng thẳng đứng** (vd. cột x=-2 phía tây, do mép khung Rừng Nguyệt Ảnh cũ): `_shore_types` cho bãi cát rộng `SAND_REACH_MIN`..`MAX` (2,5–7,5 ô) theo nhiễu, đo khoảng cách tròn; cát ngoài tầm biển đổi sang nền xanh chiếm nhiều nhất quanh 7×7 ô (`_green_around`, để không thành dải cỏ mỏng bị gộp lại về cát). `test_map_terrain.gd` nới mục "cát chỉ ở bãi biển" từ 3 lên 8 ô.
- **Vật sát nhau** (`_thin_crowded_items`, cuối bước `-- paint`): vật cách vật ưu tiên hơn dưới 3 ô (`ITEM_GAP` 2) thì bỏ. Thứ tự giữ: cây, dừa, tài nguyên khai thác (không bỏ) > vật nhặt được > khúc gỗ, nấm... > sỏi, đá nhỏ, mảnh vụn. Lần chạy cuối bỏ 540/1133 vật.
- Ảnh: `docs/screenshots/bo_cat_luon.png`.

## Sọc cỏ thừa ven đường mòn (2026-12-08)

Chủ dự án gửi ảnh: dải cỏ sáng mỏng sát mép đường, mảng cỏ lẻ cạnh đường. Nguyên nhân: ô đường mòn chỉ phủ giữa ô, hai bên lộ nền của chính ô đường; ranh cỏ–rừng chạy dọc đường thì lộ thành sọc mỏng.
- `_settle_trail_ground` (bước `-- paint`, sau `_trails`): mỗi ô đường chọn cỏ hay rừng theo đa số 5×5 quanh nó; các ô sát đường theo phiếu của ô đường quanh chúng; ô đường lấy đa số ô sát nó. Ranh cỏ–rừng bị đẩy ra cách đường ít nhất một ô.
- Gọi lại `_merge_small_ground_patches` ngay sau đó để gộp mảng cỏ/rừng lẻ nhỏ còn sót.
- Đường mòn giữ nguyên (290 ô). Lần chạy cuối: 497 cây, 89 cây chặt được, 30 tảng đá.
- Ảnh: `docs/screenshots/duong_mon_gon.png`.

## Vách đất theo tầng, đường mòn tới mọi cầu (2026-12-08)

Chủ dự án thấy vách tầng "lỏ" (mặt nam như hàng rào gỗ, cạnh khác chỉ là vạch mảnh), gửi ảnh tham khảo kiểu vách đất của game RPG top-down; chốt vẽ lại kiểu này, **không** làm nền tầng cao sáng hơn. Chỉ lấy phong cách, vẽ bằng code.
- **Ô vách theo tầng** (`_slope(o, mask, outer, tier)`, `SLOPE_ROWS`): đồi hàng 34-35, đá 37-38, tuyết 39-40 (`ROWS` 41). Mép trên có viền phủ chồm xuống mặt vách, dày 3-5 điểm ảnh lởm chởm theo cột (cỏ / đá vụn / tuyết), điểm ảnh cuối viền tối. Mặt vách nâu đất (đồi) hoặc xám nâu (đá, tuyết), vỉa ngang 4 điểm ảnh lượn nhẹ theo chu kỳ 1 ô (không lộ đường nối giữa các ô), lác đác hòn đá 2x2, tối dần xuống chân. Cạnh đông/tây: dải mặt vách 4 điểm ảnh + viền; cạnh bắc: gờ 2 điểm ảnh + viền. Bóng chân vách đậm hơn (7 điểm ảnh, alpha 0,5).
- **Đồi là gờ thấp 1 ô**: `_tier_cliffs` không đắp lớp vách thứ hai lên ô tầng đồi; tầng đá, tuyết vẫn dày 2 ô (mặt vách ~2 ô). Chạy lại `-- expand`: 2013 ô vách, 7 đèo mở thêm, 4 ô không tới được từ Trại.
- **Đường mòn tới mọi cầu** (`_trail_to_bridges`, bước `-- paint`): xét cầu từ gần Trại ra xa; đầu cầu chưa có đường trong 2 ô thì BFS tìm ô đường mòn gần nhất (được qua cầu khác, không qua chính cầu đó) rồi nối bằng A* trọng số nhiễu như `_trails`; vùng chỉ ra được qua chính cầu đó thì kéo đường thẳng vào đất tối đa 10 ô. Đường tới cầu **được đi vào vùng chưa mở** (khác 8 tuyến cố định). Lần chạy: 6 cầu, nối 3 đầu, 1 đầu kéo đoạn ngắn, thêm 297 ô; tổng 623 ô đường mòn. Đường chỉ vẽ trên nền cỏ/rừng nên qua cát, đá sẽ đứt quãng.
- Bản đồ M và minimap vẫn không vẽ đường mòn (chỉ lớp Ground/Obstacles), chưa đổi.
- Ảnh: `docs/screenshots/vach_dat_doi.png`, `vach_dat_da_doi.png`, `vach_dat_tuyet_da.png`, `duong_cau_bac.png`, `duong_mon_trai_con.png`.

## Mở rộng đồng hoa (2026-12-08, sau)

Chủ dự án (qua phiên khác chuyển sang): "mở rộng đồng hoa, đoạn ở Trại lên đồng hoa trên, mở rộng đồng hoa tới con đường".
- **Cánh đồng hoa** `FLOWER_FIELD` nới từ 12x8 (28, 18) ra 17x13 (25, 15), mép đông chạm đường mòn ở cột mốc (40, 22); không phủ lên ô đường.
- **Dải đồng hoa dọc đường Trại → cánh đồng** (`_flower_field`): ô đường mòn trong `MEADOW_TRAIL_BOX` (36, 19, 21x20), hai bên đường phủ đồng hoa rộng 2-3 ô theo nhiễu (`MEADOW_TRAIL_REACH`), không cây (như cánh đồng).
- **Mảng đồng hoa ngẫu nhiên** to hơn: ngưỡng nhiễu `_patches` 0,45 → 0,36.
- (sau, 2026-12-08) Chủ dự án hỏi mất bãi đất trước cầu: bản "đường thẳng giữa cầu" bỏ luôn bãi rộng 3 ô. Nay `_widen_trail_at_bridges` nối dải giữa xong thì lát lại bãi `BRIDGE_APPROACH` ô × bề rộng cầu (`_pave_bridge_pad`), nên đường đi vào giữa bãi. Đốm hoa bớt dày: đồng hoa 25% ô có hoa (trước 55%), hoa trên cỏ 1,5% ô (trước 3,5%, bớt hoa trắng), hoa trắng trong rừng 1% (trước 3%).
- Đường mòn tới cầu (`_trail_to_bridges`) không cắt ngang cánh đồng hoa (chặn khung `FLOWER_FIELD` nới 1 ô), đi vòng phía nam.
- Lần chạy: đồng hoa có chủ đích 286 ô (trước 60), 4 bụi Mật hoa. Ảnh `docs/screenshots/dong_hoa_mo_rong.png`.

Sửa tiếp 2026-12-08 theo chủ dự án: "bỏ đoạn hoa" ven đường, cánh đồng "mở rộng sang bên phải" 6-8 ô, "mấy cái thu thập cũ bỏ đi, thêm vài hoa thu thập".
- **Bỏ dải đồng hoa ven đường** Trại → cánh đồng (`MEADOW_TRAIL_BOX`/`MEADOW_TRAIL_REACH` đã xóa).
- **Cánh đồng lan đông** `FLOWER_FIELD_EAST` = 7 ô, vượt qua đường mòn; đường mòn vẫn tránh khung `FLOWER_FIELD` gốc nên lối đi không đổi.
- **Điểm thu thập**: trong cánh đồng chỉ còn bụi Mật hoa, `NECTAR_COUNT` = 7 (trước 4); đá/thảo dược/gốc cây/cây chặt rơi vào cánh đồng bị bỏ.
- Cây xếp bằng danh sách xáo seed cố định: đổi tập ô trồng cây sẽ xáo lại cây cả bản đồ. `_plan_trees` xáo trên tập ô cũ (`_flower_field_layout_2026_12_08`) rồi mới bỏ ô trong đồng hoa mới, nên ngoài cánh đồng không đổi.
- Lần chạy: đồng hoa 242 ô, 7 bụi Mật hoa; so với bản trước chỉ khác thêm 3 bụi Mật hoa và mất hòn đá (37, 20). Ảnh `docs/screenshots/dong_hoa_lan_dong.png`.

## Đường dọc bờ đông cầu (2026-12-15)

Theo ảnh chủ dự án: đường từ bãi đầu cầu (80..82, 37..39) xuống nam chạy ở cột 83 rồi lệch sang cột 84 ở hàng 51, đầu trên hở 1 ô với bãi (bước lát bãi xóa đường ở hàng sát bãi). Bước `-- paint` gọi `_straighten_trail_2026_12_15` sau `_widen_trail_at_bridges`: đường đi thẳng cột 84 từ hàng 40 tới 51, bỏ cột 83. Chỉ sửa đoạn này; các cầu khác chưa kiểm lỗi hở tương tự.

## Rà đường quanh các cầu còn lại (2026-12-15)

Dò ô đường hở 1 ô và đầu cụt, thấy 4 cầu lỗi; `_fix_bridge_branches_2026_12_15` (bảng `BRIDGE_BRANCH_FIXES`: ô thêm, ô bỏ) chạy ngay sau bước nắn đường ở trên:
- Cầu (79..81, 12..14): nhánh cụt (75..77, 16..18) dừng cách bãi 1 ô, bỏ đi (đường cột 74 đã nối bãi).
- Cầu (50..52, 60..62), (60..62, −19..−16), (−4..−2, 0..3): nhánh rẽ đi quá ngã rồi vòng lại (chữ U); nối thẳng vào bãi, bỏ khúc vòng.
Còn 11 đầu đường cụt xa cầu chưa xem (có thể là đường dẫn tới điểm đến).

## Điểm dịch chuyển nhanh (2026-12-19)

- Ngoài ◆ Trại, có 2 cột đá dịch chuyển: **Bờ biển tây nam** (-240, 1428) và **Vùng phía đông** (2748, 532), khai báo ở `WAYPOINTS` trong `scripts/minimap.gd`. Tên là tên tả chỗ Claude đặt tạm, chưa phải tên vùng chính thức.
- Cột đá vẽ bằng code (`scripts/waypoint_stone.gd`): chân đá xám, viên thoi trên đỉnh tắt khi chưa mở, sáng xanh nhấp nháy khi đã mở. Không chặn đường.
- Đi tới cách cột đá 56 một lần thì mở (có thông báo); danh sách đã mở lưu trong cờ thế giới `waypoints_found`. Bản đồ M hiện ◆ xanh nhạt cho điểm đã mở, bấm để tới (đứng lệch xuống 20 so với cột đá). Đêm đầu không dịch chuyển được (luật cũ của ◆ Trại).
- Ảnh: `docs/screenshots/diem_dich_chuyen.png`, `docs/screenshots/diem_dich_chuyen_ban_do.png`.

## Bản đồ nhỏ che chỗ chưa đi (2026-12-19)

Bản đồ nhỏ góc trên phải nay che chỗ chưa đi giống bản đồ M, dùng chung lưới mảng 4×4 ô (cờ `map_revealed`, `build_fog_image` trong `scripts/minimap.gd`). Lớp che (`MinimapFog`) trượt theo người chơi cùng ảnh bản đồ, cắt tròn bằng cùng shader. Bật "Mở thế giới" (F3) thì bỏ che. Ảnh: `docs/screenshots/ban_do_nho_che.png`.

## Xác nhận dịch chuyển (đã làm 2026-12-25)

Bấm ◆ trên bản đồ M chỉ hiện nút "Dịch chuyển tới ..." ngay dưới nó; bấm nút mới đi, bấm chỗ khác thì nút ẩn. Ảnh `docs/screenshots/dich_chuyen_xac_nhan.png`.

## Núi băng phía bắc (đã làm 2026-12-25, chưa thử tay)

- Mây khóa tan khi có cả hai cờ: `gold_lord_defeated` (nhận thưởng Kẻ Giữ Mỏ Vàng) và `demo_completed` (Bản Ghi Trong Tàn Tích). `scripts/north_pass.gd` mở vùng `north_mountains` trong WorldState, nên đi theo save; tải save chưa mở thì khóa lại.
- Còn khóa mà lại gần mây (72 px, chỉ tính mây trên đất liền) thì ô [HỆ THỐNG] hiện "Mây đen giăng lối, hãy hoàn thành nhiệm vụ: ..." với các nhiệm vụ còn thiếu. Ảnh `docs/screenshots/nhac_may_den.png`.
- Khi mở: lớp Locked hết chặn, mây chỉ còn viền quanh khung bản đồ, thêm tường mép khung. Bản đồ vẽ địa hình thật nhưng vẫn che chỗ chưa đi tới (lưới che kéo thêm hàng âm lên mép trên, `_chunk_top` trong `minimap.gd`; chỉ số cũ trong save không đổi). Nút F3 "Mở thế giới" vẫn như cũ.
- Còn khóa thì sói tuyết đứng yên (lớp khóa có va chạm sẽ đẩy lệch chúng).
- 11 rương mới (tổng 20): 6 ven biển, 5 trên núi băng (`"north": true`, không dời theo lưới đường dân làng). Test `tests/test_north.gd` dò đi bộ từ Trại tới đủ 20 rương và mọi con sói.
- Ảnh `docs/screenshots/boss_soi_tuyet.png`, `soi_tuyet_dinh_dong.png`.

## Rương ẩn (đã làm 2026-12-20, chưa thử tay, chưa xem bằng mắt)

Giả định của Claude (chủ dự án giao tự làm; vị trí, phần thưởng do Claude đặt, không dính lore).
- 6 rương (`scripts/treasure_chests.gd`, nút `TreasureChests` trong `main.tscn`): rễ cây Rừng, gờ đá Mỏ Đá, hốc Mỏ Sắt, bệ Tàn Tích, bờ biển tây nam, đồi phía đông. Vị trí dời về ô đi được gần nhất khi lưới đường dựng xong.
- Ẩn trong cỏ: cách xa hơn 180 px không thấy gì, trong 180 px có đốm lấp lánh, trong 90 px hiện rương; đứng sát 28 px có chữ "[F] Mở rương".
- Thưởng: 60–150 vàng, nguyên liệu (gỗ, đá, quặng, ván, bình máu, bộ dụng cụ), 4 rương xa thêm 5–10 Tinh Vẫn. Túi đầy thì phần dư rơi cạnh rương. Báo "Mở rương ẩn (n/6): ...".
- Đã mở lưu trong cờ `chests_opened` (WorldState), không đổi cấu trúc save. Test `tests/test_treasure_chests.gd`.
- Bản đồ M (thêm 2026-12-20, giả định của Claude): chỉ đánh dấu rương **đã thấy** (từng tới trong 90 px, cờ `chests_seen`) hoặc đã mở, để không lộ chỗ giấu; ô vuông vàng là chưa mở, xám là đã mở; dòng "Rương ẩn: n/6" giữa tiêu đề. Test `tests/test_chest_map_marks.gd`.
- Chưa làm: câu đố nhỏ (đẩy đá, công tắc).

## Chu kỳ ngày đêm (đã làm 2026-12-20, chưa thử tay, chưa xem bằng mắt)

Giả định của Claude (số liệu chưa hỏi chủ dự án; phần lore như đêm Kuro, bóng người đêm trăng chưa làm).
- `scripts/day_night.gd` (nút `DayNight` trong `main.tscn`), theo `WorldClock` (giờ game, dừng khi tạm dừng).
- Một ngày 720 giây (12 phút): Sáng 7 phút 54 giây, Chiều tối 15 giây, Đêm 3 phút 36 giây (30% ngày, như cũ), Rạng đông 15 giây (chủ dự án chốt 15 giây, 2026-12-27). Màu trời chuyển dần; đêm phủ xanh tối (nhẹ hơn đêm đầu), quầng sáng 200 px quanh nhân vật.
- Chỉ chạy sau đêm đầu; mốc bắt đầu lưu ở cờ `day_cycle_start` (đặt lúc đêm đầu xong, save cũ thì lúc tải), nên lần đầu luôn là buổi sáng Ngày 1. Không đổi cấu trúc save.
- Ban đêm quái thường và tinh anh gây sát thương x1,25 (`slime.gd` `_night_damage_mult`); Thủ Lĩnh Slime chưa đổi.
- Nhãn "Ngày n • Sáng/Chiều tối/Đêm/Rạng đông" dưới bản đồ nhỏ.
- (2026-12-27) Chiều tối và rạng đông sáng hơn. Quầng sáng quanh nhân vật mạnh dần theo độ tối của trời (trước luôn bật hết cỡ nên chói lúc chập tối, rạng sáng); đèn của nấm và bóng người không hắt lên thân nhân vật.
- Test `tests/test_day_night.gd`.
- Chưa làm: việc vặt theo ngày trong game (hiện theo lịch máy). Lịch trình dân làng đã làm (`docs/CAN_CU.md`).

### Đêm Kuro (đã làm 2026-12-21, chủ dự án đã thử tay 2026-12-27)

Lore đã chốt (`docs/COT_TRUYEN.md`): dân quanh rừng kiêng vào rừng một đêm trong năm; đêm đó rừng tối hẳn, không có bóng người. Giả định của Claude: game chưa có năm, nên đêm của mỗi ngày thứ 7 (7, 14, 21...) là đêm Kuro (`KURO_EVERY_DAYS` trong `day_night.gd`).
- Trời gần đen (`KURO_COLOR`), quầng sáng quanh nhân vật 110 px thay 200 px; nhãn "Ngày n • Đêm Kuro"; vào đêm báo "Đêm Kuro. Rừng tối hẳn."
- Bóng người Rừng Nguyệt Ảnh không hiện, không quan sát được. 
- (2026-12-27, chủ dự án duyệt) **Khó hơn đêm thường** (`kuro_night.gd`; số liệu do Claude đặt, chủ dự án đã thử và thấy ổn):
  - Cứ 20 giây một bầy 3–4 con hiện ngoài quầng sáng rồi săn người chơi, tối đa 12 con; loài lấy theo quái đặt sẵn gần đó. Bị công trình chắn thì phá. Không rơi đồ, vẫn cho kinh nghiệm, không lưu vào save.
  - Quái đánh gấp 1,5 ban ngày (đêm thường 1,25), nhận sát thương chia 1,3. Không áp dụng cho Tháp Thử Thách; Thủ Lĩnh Slime giữ nguyên.
  - Khoảng 45 giây sau khi trời tối có **thú triều** (`base_raid_manager.gd`): 20 con (8 slime, 5 sói, 4 dơi đêm, 3 nấm phun) tràn về Trại từ mọi phía, báo trước 30 giây; chỉ số theo loài, không nhân theo quy mô căn cứ. Trong lúc đó bầy săn tạm ngưng. **Hạ hết thì trời sáng luôn** (chủ dự án, 2026-12-27; chỉ dời mốc ngày đêm, đồng hồ thế giới không nhảy); không hạ hết thì tới sáng chúng tự rút. Thưởng như đột kích thường. Quái thú triều có rơi đồ. Chưa có công trình thì không có thú triều, đêm đó chỉ dài 2 phút. Đột kích đêm thường không đổi.
  - Sáng ngày 7 có lời nhắc; ngày đó chỉ nghỉ được tới tối, trong đêm Kuro không nghỉ được.
  - Trụ tới sáng, cả đội không gục: +150 vàng, +30 Tinh Vẫn, một lần mỗi đêm Kuro. Test `tests/test_kuro_hunt.gd`.
- Hàm `is_kuro_day`, `is_kuro_night`, `days_until_kuro`. Không đổi save (tính từ số ngày).
- Test `tests/test_kuro_night.gd`. Ảnh `docs/screenshots/dem_thuong_ngay6.png`, `dem_kuro.png`.

## Nấm phát sáng ban đêm (đã làm 2026-12-20, đã xem ảnh chụp, chưa thử tay)

Giả định của Claude (vị trí, số lượng, giá chưa hỏi chủ dự án; không dính lore).
- `scripts/night_mushrooms.gd` (nút `NightMushrooms` trong `main.tscn`): 8 chỗ mọc ngoài Trại (4 ở Khu Rừng, 2 phía tây Trại, 1 gần Tàn Tích, 1 phía đông), dời về ô đi được gần nhất khi lưới đường dựng xong. Chỗ mọc nằm trên nền cỏ/rừng, cách nước và cầu ít nhất 2 ô, cách điểm tài nguyên ≥32 px (lần chụp đầu thấy một chỗ trên cầu, lần sau dưới cây chặt được, đã dời). Ảnh `docs/screenshots/nam_phat_sang.png`.
- Chỉ khi `DayNight.is_night()` (62–92% của ngày): nấm hiện, có quầng sáng xanh ngọc nhỏ nhấp nháy; ban ngày ẩn hẳn.
- Đứng sát 28 px: chữ "[F] Hái Nấm phát sáng", nhận 2 **Nấm phát sáng** (vật phẩm mới `glow_mushroom`, nguyên liệu, icon vẽ bằng code; bán Cửa hàng giá gốc 18 → bán ra 9). Túi đầy thì không hái.
- Mỗi chỗ hái một lần mỗi đêm; đêm của ngày sau mọc lại. Lưu bằng cờ `mushrooms_picked` = {mã chỗ: số ngày đã hái}, không đổi cấu trúc save.
- Dùng nấm: công thức **Bình hồi phục lớn** ở bàn chế tạo (2026-12-20, xem `docs/KINH_TE.md`). Test `tests/test_night_mushrooms.gd`.

## Bão (đã làm 2026-12-20, đã xem ảnh chụp, chưa thử tay)

Giả định của Claude (tỉ lệ, thời gian, độ chậm chưa hỏi chủ dự án; không dính lore).
- `scripts/weather.gd` (nút `Weather` trong `main.tscn`): mỗi ngày của chu kỳ ngày đêm có 25% nổi bão (quay theo số ngày; thử 200 ngày ra 40 ngày bão), từ 30% của ngày (buổi sáng) kéo dài 150 giây giờ game, luôn tan trước chiều tối.
- Trong bão: mưa xiên phủ màn, trời xám nhẹ, mép màn tối dần (sáng rõ trong ~150 px quanh nhân vật); người chơi đi/chạy chậm còn 85% (`player.gd` đọc `get_move_speed_multiplier`). Thông báo khi bão nổi và khi tan.
- Tính hoàn toàn từ giờ game và số ngày nên không lưu gì thêm; tải save giữa bão thì bão vẫn đúng chỗ.
- (2026-12-20, vòng 4) Quái cũng chậm còn 85% (`slime.gd` đọc `get_monster_speed_multiplier`, gồm quái đột kích, đàn di cư); người làm ở trạm khai thác trú mưa như ban đêm (trạm chỉ tự sinh theo cấp, kho đầy thì báo "Bão: người làm trú mưa, tạnh mới chở hàng."), xem `docs/CAN_CU.md`. Tháp canh vẫn gác. Test `tests/test_storm_effects.gd`.
- (2026-12-20, vòng 5) Công trình hư hại nhẹ (2% máu tối đa mỗi 30 giây, không dưới 50%), xem `docs/CAN_CU.md`; tiếng mưa lặp khi bão, xem `docs/AM_THANH.md`.
- Chưa làm: bão ảnh hưởng công trình (hư hại); tiếng mưa. Test `tests/test_weather.gd`, ảnh `docs/screenshots/bao.png`.

## Câu đố trụ đá (đã làm 2026-12-20, đã xem ảnh chụp, chưa thử tay)

Giả định của Claude (vị trí, luật, thưởng chưa hỏi chủ dự án; không dính lore).
- `scripts/switch_puzzle.gd` (nút `SwitchPuzzle` trong `main.tscn`): bãi cỏ trống phía tây Mỏ Vàng, quanh (1960, 408) (dò bằng `get_ground_at`, cách tài nguyên/rương/nấm), dời về ô đi được gần nhất khi lưới đường dựng xong.
- 4 trụ đá xếp hàng, phía trên là rương bị xích phong ấn. Tới trong 80 px hiện chữ luật; đứng sát trụ 20 px: "[F] Xoay trụ đá". Bấm một trụ thì nó và hai trụ cạnh đổi sáng/tối. Đầu: chỉ trụ 2 sáng; lời giải ngắn nhất là bấm trụ 1 rồi trụ 3.
- Thắp sáng cả 4 trụ: phong ấn mở, nhận 120 vàng, 10 Tinh Vẫn, 2 Tinh thể Phong, 1 Bình hồi phục lớn (túi đầy thì rơi cạnh rương). Một lần duy nhất, cờ `puzzles_solved` (mảng mã, câu này là `pillar_row`), không đổi cấu trúc save.
- Trạng thái trụ đang dở không lưu: rời xa 260 px hoặc tải game thì trụ về trạng thái đầu.
- Ảnh `docs/screenshots/cau_do_tru_da.png`, `cau_do_tru_da_bam.png`, `cau_do_tru_da_giai.png` (`tools/capture_dec20e.gd`). Thấy: đứng ngay dưới trụ thì trụ vẽ đè đầu nhân vật (không sắp theo y), để nguyên. Test `tests/test_switch_puzzle.gd`.
- Bản đồ M: xem mục "Câu đố trên bản đồ M".

## Câu đố đẩy đá (đã làm 2026-12-20, đã xem ảnh chụp, chưa thử tay)

Giả định của Claude (vị trí, bố cục, thưởng chưa hỏi chủ dự án; không dính lore).
- `scripts/rock_puzzle.gd` (nút `RockPuzzle` trong `main.tscn`): khung 7×5 ô (viền mờ) trên bãi cỏ phía tây bắc Trại, góc trên trái (440, 392); trong khung có tảng đá (vật cản), bàn đạp viền vàng, rương có khóa đá ở góc trên phải.
- Tới trong 90 px hiện chữ luật; đứng sát đá 22 px: "[F] Đẩy tảng đá", đá trượt 1 ô theo hướng từ người chơi tới đá (trục lệch nhiều hơn). Đá không ra khỏi khung, không lên ô rương, ô không phải cỏ/rừng hay ô có vật cản; không được thì báo "Tảng đá không nhích được về phía đó."
- Đá đầu ở ô (2, 2), bàn đạp ô (4, 1): lời giải ngắn nhất là đẩy phải 2 lần rồi đẩy lên 1 lần. Đá lên bàn đạp: rương mở, nhận 100 vàng, 5 Tinh Vẫn, 3 Quặng vàng, 2 Bình hồi phục nhỏ; một lần, cờ `puzzles_solved` (mã `rock_plate`, chung cờ với câu đố trụ đá).
- Đẩy dở không lưu: rời xa 260 px hoặc tải game thì đá về chỗ đầu. Không có cách gỡ khi đá kẹt ngoài việc rời xa.
- Ảnh `docs/screenshots/cau_do_day_da.png`, `cau_do_day_da_bam.png`, `cau_do_day_da_giai.png` (`tools/capture_dec20f.gd`; lần chụp đầu khung/bàn đạp/rương bị nền che vì `z_index` âm, đã sửa). Test `tests/test_rock_puzzle.gd`.

## Câu đố bếp lửa (đã làm 2026-12-21, đã xem ảnh chụp, chưa thử tay)

Giả định của Claude (vị trí, luật, thưởng chưa hỏi chủ dự án; không dính lore).
- `scripts/brazier_puzzle.gd` (nút `BrazierPuzzle` trong `main.tscn`): bãi cỏ trống phía đông Mỏ Vàng quanh (2816, 848), dò bằng `get_ground_at` và lớp tán cây `Canopy` (lần dò đầu chỉ xét loại nền nên đặt vào giữa rừng cây, đã dời).
- 3 bếp lửa xếp tam giác quanh rương phong ấn (xích cam). Tới trong 110 px hiện chữ luật; đứng sát bếp 20 px: "[F] Thắp bếp lửa".
- Bếp đầu tiên thắp thì đếm 12 giây; chữ hiện "Còn n giây — k/3 bếp". Hết giờ mà chưa đủ 3 bếp: mọi bếp tắt, báo "Hết giờ, các bếp lửa tắt."
- Đủ 3 bếp trong giờ: phong ấn mở, nhận 150 vàng, 10 Tinh Vẫn, 6 Quặng sắt, 1 Bình hồi phục lớn; một lần, cờ `puzzles_solved` (mã `brazier_race`). Đã giải thì bếp cháy mãi.
- Có dấu trên bản đồ M như hai câu đố kia (dòng đếm thành "Câu đố: n/3").
- Ảnh `docs/screenshots/cau_do_bep_lua.png`. Test `tests/test_brazier_puzzle.gd`; `test_puzzle_map_marks.gd` sửa số đếm từ /2 thành /3.

## Câu đố trên bản đồ M (đã làm 2026-12-20, đã xem ảnh chụp, chưa thử tay)

Giả định của Claude, cùng kiểu với rương ẩn.
- Câu đố đã thấy (tới trong vùng chữ luật: trụ đá 80 px, đẩy đá 90 px) hoặc đã giải thì bản đồ M có chấm tròn: xanh ngọc chưa giải, xám đã giải; rê chuột hiện tên và trạng thái. Chưa thấy thì không có dấu.
- Dòng "Câu đố: n/2" (số đã giải / tổng) bên phải dòng đếm rương.
- Cờ `puzzles_seen` (mảng mã), không đổi cấu trúc save. Hai câu đố ở nhóm `map_puzzles` (`is_seen`, `is_solved`, `get_map_position`, `get_map_name`); câu đố mới chỉ cần vào nhóm này.
- Ảnh `docs/screenshots/ban_do_cau_do.png` (`tools/capture_dec20g.gd`). Test `tests/test_puzzle_map_marks.gd`.
