# Kỹ năng, chiến đấu (mảng 3)

Trạng thái thực tế xem `PROJECT_STATUS.md`. Mục nào chưa ghi "đã làm" là dự kiến.

## Cấp độ (lớp 3, đã làm 2026-11-17)

Chủ dự án chốt: mỗi người cấp riêng, tối đa cấp 20, lên cấp tăng máu và sát thương, kinh nghiệm lấy từ hạ quái/boss, hoàn thành nhiệm vụ, khai thác và xây dựng. Các con số dưới đây Claude đặt, chỉnh được trong `scripts/party_manager.gd`.

- **Ai lên cấp:** nhân vật chính và từng nhân vật gacha có cấp, kinh nghiệm (KN) riêng. Chỉ người trong tổ đội nhận KN: người đang ra sân nhận đủ, người còn lại nhận một nửa (làm tròn xuống), kể cả người đang gục.
- **Cấp:** bắt đầu cấp 1, tối đa 20. Từ cấp L lên L+1 cần `30 × L` KN (cấp 1→2 cần 30, tổng tới cấp 20 là 5.700). Đủ cấp 20 thì KN không cộng nữa.
- **Chỉ số:** mỗi cấp trên 1 cộng 8% máu tối đa và sát thương (cấp 20 = ×2,52). Nhân với hệ số bậc Tinh Hồn của nhân vật gacha. Sát thương kỹ năng E/R theo sát thương đánh thường nên cũng tăng.
- **Lên cấp:** hồi đầy máu người đó (trừ khi đang gục), hiện thông báo "<tên> lên cấp N!".
- **Nguồn KN:**

| Nguồn | KN |
|---|---|
| Slime (`slime`), quái không có trong bảng | 10 |
| Sói (`wolf`) | 15 |
| Sói Đầu Đàn (`wolf_alpha`) | 60 |
| Thủ Lĩnh Slime (`slime_boss`) | 100 |
| Người chơi tự khai thác một điểm tài nguyên (cây, đá, quặng, thảo dược, hòn đá, gốc cây) | 2 |
| Xây một công trình | 15 |
| Nhiệm vụ: `rewards.xp` trong `quest_manager.gd` | Thanh Trừng Slime 50, Dấu Vết Trong Rừng 30, mỗi nhiệm vụ Hệ thống 20 |

  Thợ, NPC khai thác và tháp canh hạ quái đều không tính riêng; quái chết do tháp canh vẫn tính cho đội vì dùng chung sự kiện `enemy_defeated`.
- **Lưu:** trong mục `party` của save (`levels`). Save cũ không có mục này thì mọi người cấp 1.
- **Giao diện:** dòng tổ đội góc dưới trái ghi "Cấp N"; bảng tổ đội (P) ghi thêm KN hiện có / KN cần.

## Dự kiến

- Cây kỹ năng nhân vật chính, kỹ năng riêng từng nhân vật gacha (lớp 4).
- Kỹ năng phụ theo khu vực (nút Q), đầu tiên là Lưu Ảnh ở Rừng Nguyệt Ảnh.

## Hồi Năng lượng (mana) (đã làm 2026-11-19)

- Mặc định tự hồi 0,5 Năng lượng mỗi giây cho người đang ra sân (đầy 100 sau 200 giây), `skill_component.gd` `energy_regen_base`.
- `energy_regen_bonus` là phần tăng theo phần trăm (0,5 = +50%), để sau này đồ mặc cộng vào; hiện chưa có đồ nào dùng.
- Người không ra sân chưa tự hồi. Bình mana (`docs/KINH_TE.md`) hồi 40.
