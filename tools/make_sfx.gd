extends SceneTree

# Tổng hợp âm thanh kiểu 8-bit bằng code (2026-12-20), ghi vào assets/audio/*.wav.
# Chạy: Godot --headless --path . --script res://tools/make_sfx.gd
# rồi Godot --headless --path . --import để nhập file mới.
# Không dùng âm thanh tải về: mọi tiếng đều do công thức dưới đây sinh ra.

const RATE := 22050
const OUT_DIR := "res://assets/audio/"

var _rng := RandomNumberGenerator.new()

func _initialize() -> void:
	_rng.seed = 2026_12_20
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_save("hurt", _sweep(420.0, 140.0, 0.22, "square", 0.4))
	_save("enemy_die", _mix([_sweep(300.0, 60.0, 0.35, "square", 0.35), _noise(0.25, 0.25)]))
	_save("pickup", _concat([_tone(988.0, 0.05, "square", 0.3), _tone(1319.0, 0.08, "square", 0.3)]))
	_save("ui_click", _tone(660.0, 0.035, "square", 0.22))
	_save("level_up", _concat([_tone(523.0, 0.08, "square", 0.3), _tone(659.0, 0.08, "square", 0.3), _tone(784.0, 0.08, "square", 0.3), _tone(1047.0, 0.22, "square", 0.3)]))
	_save("quest_done", _concat([_tone(784.0, 0.1, "triangle", 0.45), _tone(988.0, 0.1, "triangle", 0.45), _tone(1175.0, 0.3, "triangle", 0.45)]))
	_save("build", _concat([_mix([_tone(130.0, 0.06, "square", 0.35), _noise(0.05, 0.3)]), _silence(0.07), _mix([_tone(110.0, 0.08, "square", 0.35), _noise(0.06, 0.3)])]))
	_save("gacha", _gacha())
	_save("raid_warning", _concat([_tone(440.0, 0.25, "square", 0.3), _silence(0.08), _tone(330.0, 0.4, "square", 0.3)]))
	_save("rain", _rain(2.0))
	# (2026-12-21) Đòn quái: gồng (tiếng ù lên cao), lăn (rền trầm), phun (xì ngắn), dậm (bùm trầm + bụi).
	_save("windup", _sweep(140.0, 420.0, 0.35, "triangle", 0.3))
	_save("roll", _mix([_sweep(90.0, 70.0, 0.4, "square", 0.25), _noise(0.4, 0.18)]))
	_save("spit", _mix([_sweep(600.0, 250.0, 0.1, "noise_tone", 0.3), _noise(0.08, 0.2)]))
	_save("slam", _mix([_sweep(110.0, 40.0, 0.4, "square", 0.45), _noise(0.3, 0.35)]))
	_combat()
	_save("music_camp", _music([0, 2, 4, 7, 4, 2, 0, -3, 0, 4, 7, 9, 7, 4, 2, 0], 196.0, 0.42, [0, -5, -3, -7]))
	_save("music_explore", _music([0, 3, 5, 7, 10, 7, 5, 3, 0, 5, 7, 12, 10, 7, 5, 3], 220.0, 0.34, [0, -4, -2, -5]))
	# (2026-12-27) Chiêu R hệ Băng (gió lạnh, tinh thể vỡ) và Ánh sáng (chuông ngân). Để cuối cho tiếng cũ không đổi.
	_save("r_ice", _mix([_air(3600.0, 900.0, 0.8, 0.7, 0.05), _bells([12, 19, 7, 24], 990.0, 0.05, 0.5, 0.13), _metal(2500.0, 0.6, 0.09), _boom(170.0, 55.0, 0.3, 0.5)]))
	_save("r_light", _mix([_bells([0, 4, 7, 12, 16], 587.0, 0.07, 0.8, 0.17), _air(1200.0, 4800.0, 0.9, 0.4, 0.4), _boom(160.0, 70.0, 0.35, 0.45)]))
	print("Đã ghi âm thanh vào ", OUT_DIR)
	quit(0)

# --- Âm thanh chiến đấu (2026-12-26) ---
# Ghép từ các lớp: tiếng gió (ồn lọc theo dải), thân trầm (sin hạ dần), tiếng kim loại (vài sin lệch nhau), tiếng nổ.

func _combat() -> void:
	# Đánh thường: búa vù nặng, giáo xé gió ngắn, cung bật dây rồi tên bay, phép vù lên.
	_save("swing", _mix([_air(2600.0, 900.0, 0.13, 0.75, 0.35), _metal(2100.0, 0.10, 0.05)]))
	_save("swing_hammer", _mix([_air(700.0, 260.0, 0.24, 1.0, 0.55), _pad([_boom(120.0, 45.0, 0.2, 0.55), _air(500.0, 200.0, 0.12, 0.5, 0.1)], 0.13)]))
	_save("swing_spear", _mix([_air(3200.0, 2200.0, 0.07, 0.8, 0.2), _metal(2700.0, 0.06, 0.04)]))
	_save("shoot_bow", _mix([_sweep(310.0, 190.0, 0.09, "triangle", 0.5), _noise(0.012, 0.35), _pad([_air(3000.0, 1500.0, 0.17, 0.4, 0.15)], 0.03)]))
	_save("shoot_magic", _mix([_sweep(420.0, 980.0, 0.18, "sine", 0.28), _sweep(633.0, 1470.0, 0.18, "sine", 0.14), _air(900.0, 2400.0, 0.18, 0.3, 0.6)]))
	# Trúng đòn: chém sắc, nện đục, đâm gọn, phép nổ nhỏ.
	_save("hit", _mix([_air(3400.0, 1200.0, 0.08, 0.8, 0.02), _boom(230.0, 110.0, 0.09, 0.45)]))
	_save("hit_blunt", _mix([_boom(150.0, 48.0, 0.22, 0.8), _air(600.0, 250.0, 0.1, 0.7, 0.02)]))
	_save("hit_pierce", _mix([_boom(420.0, 190.0, 0.05, 0.5), _air(4200.0, 2600.0, 0.04, 0.7, 0.02)]))
	_save("hit_magic", _mix([_boom(260.0, 80.0, 0.18, 0.5), _air(1800.0, 500.0, 0.18, 0.5, 0.02), _tone(1240.0, 0.12, "sine", 0.1)]))
	_save("dodge", _air(700.0, 1900.0, 0.17, 0.55, 0.45))
	# Chiêu E, Q.
	_save("skill_blade", _mix([_air(1100.0, 3200.0, 0.26, 0.8, 0.25), _metal(1500.0, 0.2, 0.05)]))
	_save("skill_dash", _mix([_air(1400.0, 4000.0, 0.2, 0.8, 0.5), _pad([_metal(2300.0, 0.3, 0.12), _air(4000.0, 1500.0, 0.1, 0.5, 0.05)], 0.12)]))
	_save("skill_slam", _mix([_boom(130.0, 36.0, 0.45, 0.85), _air(900.0, 150.0, 0.4, 0.7, 0.03), _rubble(0.45, 0.25)]))
	_save("skill_shield", _mix([_metal(620.0, 0.55, 0.16), _boom(180.0, 90.0, 0.18, 0.4), _sweep(240.0, 480.0, 0.35, "sine", 0.2)]))
	_save("skill_heal", _bells([0, 4, 7, 12], 659.0, 0.08, 0.5, 0.2))
	_save("skill_light", _mix([_bells([0, 7, 12], 880.0, 0.04, 0.4, 0.16), _air(1500.0, 4500.0, 0.3, 0.35, 0.3), _boom(200.0, 90.0, 0.16, 0.35)]))
	# Chiêu R: tiếng dồn dài đúng bằng cảnh tung chiêu (0,6 giây) rồi nổ theo nguyên tố.
	_save("r_charge", _mix([_swell(90.0, 540.0, 1.2, 0.32), _air_rise(500.0, 4500.0, 1.2, 0.5)]))
	_save("r_wind", _mix([_air(600.0, 2600.0, 0.9, 0.9, 0.25), _air(1800.0, 700.0, 0.9, 0.5, 0.5), _boom(150.0, 50.0, 0.3, 0.5)]))
	_save("r_fire", _mix([_boom(140.0, 34.0, 0.6, 0.85), _air(1700.0, 220.0, 0.9, 0.85, 0.05), _rubble(0.9, 0.22)]))
	_save("r_water", _mix([_air(500.0, 1500.0, 0.8, 0.7, 0.3), _boom(210.0, 60.0, 0.35, 0.5), _drops(0.8, 0.22)]))
	_save("r_earth", _mix([_boom(100.0, 26.0, 0.9, 0.95), _air(420.0, 110.0, 0.8, 0.9, 0.03), _rubble(0.9, 0.35)]))
	_save("boss_roar", _roar(0.95))

# Tiếng gió: tiếng ồn qua bộ lọc dải, tần số chạy từ f0 tới f1; peak là chỗ to nhất (0..1).
func _air(f0: float, f1: float, dur: float, vol: float, peak: float) -> PackedFloat32Array:
	var count := int(RATE * dur)
	var out := PackedFloat32Array()
	out.resize(count)
	var low := 0.0
	var band := 0.0
	for i in count:
		var t := float(i) / count
		var f := 2.0 * sin(PI * minf(lerpf(f0, f1, t), RATE / 6.5) / RATE)
		low += f * band
		var high := _rng.randf_range(-1.0, 1.0) - low - 0.55 * band
		band += f * high
		var env := pow(t / peak, 1.5) if t < peak else pow(1.0 - (t - peak) / (1.0 - peak), 2.0)
		out[i] = band * vol * env
	return out

# Như _air nhưng to dần tới hết rồi ngắt nhanh (tiếng dồn).
func _air_rise(f0: float, f1: float, dur: float, vol: float) -> PackedFloat32Array:
	return _air(f0, f1, dur, vol, 0.95)

func _swell(f0: float, f1: float, dur: float, vol: float) -> PackedFloat32Array:
	var count := int(RATE * dur)
	var out := PackedFloat32Array()
	out.resize(count)
	var phase := 0.0
	for i in count:
		var t := float(i) / count
		phase += f0 * pow(f1 / f0, t) / RATE
		out[i] = (sin(phase * TAU) + 0.5 * sin(phase * TAU * 1.5)) * vol * t * t * minf(1.0, (1.0 - t) * 25.0)
	return out

# Thân trầm: sin hạ nhanh từ f0 xuống f1.
func _boom(f0: float, f1: float, dur: float, vol: float) -> PackedFloat32Array:
	var count := int(RATE * dur)
	var out := PackedFloat32Array()
	out.resize(count)
	var phase := 0.0
	for i in count:
		var t := float(i) / count
		phase += (f1 + (f0 - f1) * exp(-t * 6.0)) / RATE
		out[i] = tanh(sin(phase * TAU) * 1.6) * vol * minf(1.0, i / (RATE * 0.002)) * pow(1.0 - t, 2.0)
	return out

func _metal(freq: float, dur: float, vol: float) -> PackedFloat32Array:
	var count := int(RATE * dur)
	var out := PackedFloat32Array()
	out.resize(count)
	for i in count:
		var s := float(i) / RATE
		var sum := 0.0
		for ratio in [1.0, 1.483, 2.12, 2.71]:
			sum += sin(TAU * freq * ratio * s) if freq * ratio < RATE * 0.45 else 0.0
		out[i] = sum * vol * minf(1.0, i / (RATE * 0.002)) * pow(1.0 - float(i) / count, 3.0)
	return out

func _bells(steps: Array, root: float, gap: float, ring: float, vol: float) -> PackedFloat32Array:
	var parts := []
	for i in steps.size():
		var freq := root * pow(2.0, steps[i] / 12.0)
		parts.append(_pad([_tone(freq, ring, "sine", vol), _tone(freq * 2.0, ring * 0.5, "sine", vol * 0.35)], gap * i))
	return _mix(parts)

# Đất đá rơi lộp bộp / lửa nổ lách tách.
func _rubble(dur: float, vol: float) -> PackedFloat32Array:
	var parts := []
	for i in int(dur * 26.0):
		var at := _rng.randf() * dur * 0.85
		parts.append(_pad([_boom(_rng.randf_range(180.0, 700.0), 80.0, 0.03, vol * (1.0 - at / dur))], at))
	return _mix(parts)

func _drops(dur: float, vol: float) -> PackedFloat32Array:
	var parts := []
	for i in int(dur * 18.0):
		var at := _rng.randf() * dur * 0.85
		var freq := _rng.randf_range(500.0, 1300.0)
		parts.append(_pad([_sweep(freq, freq * 1.7, 0.05, "sine", vol * (1.0 - at / dur))], at))
	return _mix(parts)

# Boss gầm: răng cưa trầm rung chậm, méo nhẹ, kèm hơi thở.
func _roar(dur: float) -> PackedFloat32Array:
	var count := int(RATE * dur)
	var out := PackedFloat32Array()
	out.resize(count)
	var phase := 0.0
	var low := 0.0
	for i in count:
		var t := float(i) / count
		var pitch := lerpf(62.0, 88.0, sin(t * PI)) * (1.0 + 0.07 * sin(TAU * 27.0 * i / RATE))
		phase += pitch / RATE
		var saw := fposmod(phase, 1.0) * 2.0 - 1.0 + fposmod(phase * 1.51, 1.0) - 0.5
		low += (saw * 1.4 + _rng.randf_range(-0.9, 0.9) - low) * (0.10 + 0.16 * sin(t * PI))
		out[i] = tanh(low * 2.2) * 0.85 * minf(1.0, t * 9.0) * pow(1.0 - t, 0.8)
	return out

# Trộn các lớp rồi lùi lại delay giây.
func _pad(parts: Array, delay: float) -> PackedFloat32Array:
	return _concat([_silence(delay), _mix(parts)])

func _save(name: String, samples: PackedFloat32Array) -> void:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	# Lớp chồng lớp dễ vượt mức: hạ cả tiếng xuống cho khỏi rè.
	var top := 0.0
	for value in samples:
		top = maxf(top, absf(value))
	var gain := minf(1.0, 0.92 / maxf(top, 0.001))
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i] * gain, -1.0, 1.0) * 32000.0))
	wav.data = data
	wav.save_to_wav(ProjectSettings.globalize_path(OUT_DIR + name + ".wav"))

func _wave(kind: String, phase: float) -> float:
	var p := fposmod(phase, 1.0)
	match kind:
		"square":
			return 1.0 if p < 0.5 else -1.0
		"triangle":
			return 4.0 * absf(p - 0.5) - 1.0
		"noise_tone":
			return (1.0 if p < 0.5 else -1.0) * 0.5 + _rng.randf_range(-0.5, 0.5)
	return sin(p * TAU)

# Đường bao: bật nhanh rồi tắt dần, tránh tiếng tách ở hai đầu.
func _env(i: int, count: int) -> float:
	var attack := mini(int(RATE * 0.004), count)
	var a := float(i) / maxf(1.0, attack) if i < attack else 1.0
	return a * pow(1.0 - float(i) / float(count), 1.5)

func _tone(freq: float, dur: float, kind: String, vol: float) -> PackedFloat32Array:
	return _sweep(freq, freq, dur, kind, vol)

func _sweep(f0: float, f1: float, dur: float, kind: String, vol: float) -> PackedFloat32Array:
	var count := int(RATE * dur)
	var out := PackedFloat32Array()
	out.resize(count)
	var phase := 0.0
	for i in count:
		var t := float(i) / float(count)
		phase += lerpf(f0, f1, t) / RATE
		out[i] = _wave(kind, phase) * vol * _env(i, count)
	return out

func _noise(dur: float, vol: float) -> PackedFloat32Array:
	var count := int(RATE * dur)
	var out := PackedFloat32Array()
	out.resize(count)
	for i in count:
		out[i] = _rng.randf_range(-1.0, 1.0) * vol * _env(i, count)
	return out

func _silence(dur: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(RATE * dur))
	return out

func _concat(parts: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for part in parts:
		out.append_array(part)
	return out

func _mix(parts: Array) -> PackedFloat32Array:
	var size := 0
	for part in parts:
		size = maxi(size, (part as PackedFloat32Array).size())
	var out := PackedFloat32Array()
	out.resize(size)
	for part in parts:
		for i in (part as PackedFloat32Array).size():
			out[i] += part[i]
	return out

# (2026-12-20) Mưa: tiếng ồn lọc thấp (rì rào) + giọt tí tách ngẫu nhiên; hai đầu nối nhau để AudioManager lặp
# không có tiếng tách (đoạn cuối trộn dần vào đoạn đầu).
func _rain(dur: float) -> PackedFloat32Array:
	var count := int(RATE * dur)
	var out := PackedFloat32Array()
	out.resize(count)
	var low := 0.0
	for i in count:
		low += (_rng.randf_range(-1.0, 1.0) - low) * 0.18
		out[i] = low * 0.55
	for drop in int(dur * 14.0):
		var at := _rng.randi_range(0, count - 1)
		var length := int(RATE * 0.012)
		var vol := _rng.randf_range(0.08, 0.22)
		for k in length:
			out[(at + k) % count] += _rng.randf_range(-1.0, 1.0) * vol * (1.0 - float(k) / length)
	var fade := int(RATE * 0.25)
	var looped := PackedFloat32Array()
	looped.resize(count - fade)
	for i in looped.size():
		looped[i] = out[i]
	for i in fade:
		var t := float(i) / fade
		looped[i] = out[count - fade + i] * (1.0 - t) + out[i] * t
	return looped

# Gacha: chuỗi nốt đi lên lấp lánh rồi hợp âm sáng.
func _gacha() -> PackedFloat32Array:
	var parts := []
	for semitone in [0, 4, 7, 12, 16, 19]:
		parts.append(_tone(523.0 * pow(2.0, semitone / 12.0), 0.05, "square", 0.22))
	var chord := _mix([_tone(1047.0, 0.5, "triangle", 0.3), _tone(1319.0, 0.5, "triangle", 0.25), _tone(1568.0, 0.5, "triangle", 0.2)])
	parts.append(chord)
	return _concat(parts)

# Nhạc nền lặp: giai điệu tam giác nhẹ + bè trầm sóng vuông nhỏ; 4 ô nhịp mỗi vòng, lặp 2 lần.
func _music(melody: Array, root: float, beat: float, bass_roots: Array) -> PackedFloat32Array:
	var total := int(RATE * beat * melody.size() * 2)
	var out := PackedFloat32Array()
	out.resize(total)
	var note_len := int(RATE * beat)
	for rep in 2:
		for n in melody.size():
			var freq := root * 2.0 * pow(2.0, float(melody[n]) / 12.0)
			var start := (rep * melody.size() + n) * note_len
			var phase := 0.0
			for i in note_len:
				phase += freq / RATE
				var env := minf(1.0, float(i) / (RATE * 0.01)) * pow(1.0 - float(i) / note_len, 0.8)
				out[start + i] += _wave("triangle", phase) * 0.18 * env
		var bar_len := note_len * 4
		for bar in melody.size() / 4:
			var bass := root * 0.5 * pow(2.0, float(bass_roots[bar % bass_roots.size()]) / 12.0)
			var start := (rep * melody.size() / 4 + bar) * bar_len
			var phase := 0.0
			for i in bar_len:
				phase += bass / RATE
				var env := minf(1.0, float(i) / (RATE * 0.02)) * (1.0 - 0.6 * float(i) / bar_len)
				out[start + i] += _wave("square", phase) * 0.05 * env
	return out
