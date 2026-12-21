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
	_save("swing", _sweep(900.0, 300.0, 0.09, "noise_tone", 0.35))
	_save("hit", _mix([_sweep(220.0, 90.0, 0.12, "square", 0.45), _noise(0.06, 0.35)]))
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
	_save("music_camp", _music([0, 2, 4, 7, 4, 2, 0, -3, 0, 4, 7, 9, 7, 4, 2, 0], 196.0, 0.42, [0, -5, -3, -7]))
	_save("music_explore", _music([0, 3, 5, 7, 10, 7, 5, 3, 0, 5, 7, 12, 10, 7, 5, 3], 220.0, 0.34, [0, -4, -2, -5]))
	print("Đã ghi âm thanh vào ", OUT_DIR)
	quit(0)

func _save(name: String, samples: PackedFloat32Array) -> void:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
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
