# Âm thanh (mảng 10)

Đã làm 2026-12-20, **chưa nghe thử bằng tai** (máy làm việc chạy headless). Giả định của Claude (chủ dự án bận, giao tự làm): chưa có file âm thanh nên tổng hợp tiếng kiểu 8-bit bằng code, giống cách làm hình quái; sau này có âm thanh thật thì thay file cùng tên trong `assets/audio/`.

## Cách sinh

- `tools/make_sfx.gd` ghi `assets/audio/*.wav` (22050 Hz, 16-bit, mono) từ sóng vuông, tam giác và tiếng ồn.
- Chạy: `Godot --headless --path . --script res://tools/make_sfx.gd`, rồi `Godot --headless --path . --import`.

## Danh sách

| Tiếng | Khi nào |
|---|---|
| swing | Chém (`player.gd` `_perform_attack`) |
| hit | Quái hoặc cọc tập trúng đòn (`slime.gd`, `training_dummy.gd`) |
| hurt | Người chơi bị đánh (`player.gd` `take_damage`) |
| enemy_die | `EventBus.enemy_defeated` |
| pickup | `EventBus.item_collected` |
| build | `EventBus.building_placed` |
| quest_done | `EventBus.quest_completed` |
| gacha | `EventBus.gacha_pulled` |
| level_up | `PartyManager.level_up` |
| ui_click | Mọi nút bấm (`BaseButton.pressed`, tự nối khi nút được tạo) |
| raid_warning | Báo trước đột kích 30 giây (`base_raid_manager.gd`) |
| music_camp | Nhạc nền khi đứng trong vòng Trại (~13 giây, lặp) |
| music_explore | Nhạc nền khi ra ngoài (~11 giây, lặp) |
| rain | Tiếng mưa khi bão (`weather.gd` `is_storm`): ồn lọc thấp + giọt tí tách, ~1,75 giây lặp, hai đầu trộn nối nhau (thêm 2026-12-20, giả định của Claude) |

## Phát

- `scripts/audio_manager.gd` (autoload `AudioManager`): 8 kênh hiệu ứng (−6 dB), một kênh nhạc (−14 dB); cùng tiếng trong 0,04 giây chỉ phát một lần; mỗi giây xem người chơi đứng đâu để đổi bài, mờ dần 1,5 giây.
- Tiếng mưa: kênh riêng, lặp (`AudioManager` đặt `loop_mode` khi nạp); mỗi giây xem có bão, có thì mờ dần lên −12 dB trong 2 giây, tạnh thì mờ dần rồi dừng. Test `tests/test_rain_sound.gd`.
- Âm lượng chung: thanh Âm lượng ở bảng Cài đặt (bus Master).
- Test: `tests/test_audio.gd`.
- (2026-12-21) Tiếng đòn quái, tổng hợp bằng `tools/make_sfx.gd`: `windup` (gồng: Nhím đá, Nhím Đá Chúa, tinh anh dậm đất và phun vòng), `roll` (bắt đầu lăn), `spit` (Nấm phun, vòng bào tử), `slam` (dậm đất). Chỉ kêu khi quái cách người chơi dưới 320 (`slime.gd` `_sfx`). Test trong `tests/test_elite_moves.gd`.

## Chưa làm

- Nghe thử, chỉnh độ to, nhạc riêng cho từng vùng (tây, đông), nhạc đêm, tiếng kỹ năng E/R riêng, tách âm lượng nhạc/hiệu ứng.
