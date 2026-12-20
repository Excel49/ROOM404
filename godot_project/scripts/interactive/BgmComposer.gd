extends RefCounted
## BgmComposer.gd
## Menghasilkan backsound musikal prosedural yang kaya di rentang mid-range (196-880 Hz)
## agar jernih terdengar di speaker laptop maupun headphone, unik di tiap halaman & chapter,
## serta mulus melakukan LOOP_FORWARD tanpa jeda klik.

const SAMPLE_RATE: int = 11025
const LOOP_SEC: float = 8.0

static var _cache: Dictionary = {}

static func clear_cache() -> void:
	_cache.clear()

static func get_theme_stream(theme_id: String) -> AudioStreamWAV:
	if _cache.has(theme_id):
		return _cache[theme_id] as AudioStreamWAV
	var wav: AudioStreamWAV = _build_theme(theme_id)
	_cache[theme_id] = wav
	return wav

static func _midi_to_hz(midi_note: float) -> float:
	return 440.0 * pow(2.0, (midi_note - 69.0) / 12.0)

static func _warm_wave(phase: float) -> float:
	# Campuran fundamental hangat + harmonik ke-2 dan ke-3 agar tembus di speaker kecil
	var p := phase * TAU
	return sin(p) * 0.62 + sin(p * 2.0) * 0.26 + sin(p * 3.0) * 0.12

static func _theme_spec(theme_id: String) -> Dictionary:
	# 4 akord (masing-masing 2.0 detik = total 8.0 detik), skala nada melodi, tempo langkah (ketuk per 2 detik)
	match theme_id:
		"menu":
			return {
				"chords": [[57, 60, 64], [53, 57, 60], [50, 53, 57], [52, 56, 59]],
				"arp": [0, 1, 2, 1],
				"steps_per_bar": 4,
				"lead_shift": 12,
				"pulse_gain": 0.08,
				"tone": "bell"
			}
		"day_ch1":
			return {
				"chords": [[50, 53, 57], [46, 50, 53], [43, 46, 50], [45, 49, 52]],
				"arp": [0, 2, 1, 2],
				"steps_per_bar": 4,
				"lead_shift": 12,
				"pulse_gain": 0.05,
				"tone": "warm"
			}
		"day_ch2":
			return {
				"chords": [[48, 51, 55], [44, 48, 51], [41, 44, 48], [43, 47, 50]],
				"arp": [0, 1, 2, 0],
				"steps_per_bar": 6,
				"lead_shift": 12,
				"pulse_gain": 0.10,
				"tone": "glass"
			}
		"day_ch3":
			return {
				"chords": [[40, 43, 47], [48, 52, 55], [45, 48, 52], [47, 51, 54]],
				"arp": [0, 2, 1, 0],
				"steps_per_bar": 3,
				"lead_shift": 12,
				"pulse_gain": 0.06,
				"tone": "bell"
			}
		"day_ch4":
			return {
				"chords": [[54, 57, 61], [50, 54, 57], [57, 61, 64], [52, 56, 59]],
				"arp": [0, 1, 2, 1],
				"steps_per_bar": 4,
				"lead_shift": 12,
				"pulse_gain": 0.07,
				"tone": "warm"
			}
		"day_ch5":
			return {
				"chords": [[49, 52, 56], [45, 49, 52], [42, 45, 49], [44, 48, 51]],
				"arp": [0, 1, 2, 2],
				"steps_per_bar": 8,
				"lead_shift": 12,
				"pulse_gain": 0.14,
				"tone": "glass"
			}
		"night":
			return {
				"chords": [[45, 46, 52], [43, 44, 50], [45, 48, 51], [40, 41, 47]],
				"arp": [0, 2, 1, 2],
				"steps_per_bar": 2,
				"lead_shift": 12,
				"pulse_gain": 0.04,
				"tone": "bell"
			}
		"tension":
			return {
				"chords": [[43, 46, 50], [43, 46, 51], [41, 44, 48], [43, 47, 50]],
				"arp": [0, 2, 1, 2],
				"steps_per_bar": 8,
				"lead_shift": 12,
				"pulse_gain": 0.22,
				"tone": "glass"
			}
		"workshop":
			return {
				"chords": [[48, 52, 55], [53, 57, 60], [50, 53, 57], [55, 59, 62]],
				"arp": [0, 1, 2, 1],
				"steps_per_bar": 4,
				"lead_shift": 12,
				"pulse_gain": 0.06,
				"tone": "warm"
			}
		"console":
			return {
				"chords": [[48, 52, 55], [55, 59, 62], [57, 60, 64], [53, 57, 60]],
				"arp": [0, 1, 2, 1],
				"steps_per_bar": 8,
				"lead_shift": 12,
				"pulse_gain": 0.15,
				"tone": "chip"
			}
		_:
			# calm_sleep / credits / vn_dialogue
			return {
				"chords": [[43, 47, 50], [48, 52, 55], [45, 48, 52], [50, 54, 57]],
				"arp": [0, 1, 2, 0],
				"steps_per_bar": 2,
				"lead_shift": 12,
				"pulse_gain": 0.03,
				"tone": "warm"
			}

static func _build_theme(theme_id: String) -> AudioStreamWAV:
	var spec: Dictionary = _theme_spec(theme_id)
	var chords: Array = spec["chords"]
	var arp: Array = spec["arp"]
	var steps_per_bar: int = int(spec["steps_per_bar"])
	var lead_shift: float = float(spec["lead_shift"])
	var pulse_gain: float = float(spec["pulse_gain"])
	var tone: String = str(spec["tone"])

	var count: int = int(round(float(SAMPLE_RATE) * LOOP_SEC))
	var pcm := PackedByteArray()
	pcm.resize(count * 2)

	var bar_len: float = LOOP_SEC / 4.0
	var step_len: float = bar_len / float(maxi(1, steps_per_bar))

	# Precompute frekuensi tiap bar untuk kecepatan maksimal
	var pad_hz: Array = []
	var bass_hz: Array = []
	for b in range(4):
		var c_notes: Array = chords[b]
		pad_hz.append([
			_midi_to_hz(float(c_notes[0]) + 12.0),
			_midi_to_hz(float(c_notes[1]) + 12.0),
			_midi_to_hz(float(c_notes[2]) + 12.0)
		])
		bass_hz.append(_midi_to_hz(float(c_notes[0])))

	var ph_b: float = 0.0
	var ph_p0: float = 0.0
	var ph_p1: float = 0.0
	var ph_p2: float = 0.0
	var ph_l: float = 0.0
	var dt: float = 1.0 / float(SAMPLE_RATE)

	for i in range(count):
		var t: float = float(i) * dt
		var bar_idx: int = mini(3, int(floor(t / bar_len)))
		var bt: float = t - float(bar_idx) * bar_len
		var step_idx: int = int(floor(bt / step_len))
		var st: float = bt - float(step_idx) * step_len

		# Envelope halus per bar & loop seam agar 0 klik
		var bar_env: float = minf(1.0, minf(bt / 0.06, (bar_len - bt) / 0.06))
		var step_frac: float = st / step_len
		var pluck_env: float = minf(1.0, step_frac / 0.05) * exp(-step_frac * (3.2 if tone == "bell" else 2.2))

		var b_hz: float = float(bass_hz[bar_idx])
		var p_arr: Array = pad_hz[bar_idx]
		var arp_idx: int = int(arp[step_idx % arp.size()])
		var l_hz: float = _midi_to_hz(float(chords[bar_idx][arp_idx]) + lead_shift)

		ph_b = fmod(ph_b + b_hz * dt, 1.0)
		ph_p0 = fmod(ph_p0 + float(p_arr[0]) * dt, 1.0)
		ph_p1 = fmod(ph_p1 + float(p_arr[1]) * dt, 1.0)
		ph_p2 = fmod(ph_p2 + float(p_arr[2]) * dt, 1.0)
		ph_l = fmod(ph_l + l_hz * dt, 1.0)

		# Pad + Bass hangat di rentang 130-440 Hz
		var pad_sig: float = (_warm_wave(ph_p0) + _warm_wave(ph_p1) * 0.85 + _warm_wave(ph_p2) * 0.80) * 0.14 * bar_env
		var bass_sig: float = _warm_wave(ph_b) * 0.16 * bar_env

		# Melodi / arpeggio di rentang 260-880 Hz (jelas di speaker laptop)
		var lead_wave: float = 0.0
		if tone == "chip":
			lead_wave = (0.45 if ph_l < 0.35 else -0.45) + sin(ph_l * TAU) * 0.25
		elif tone == "bell":
			lead_wave = sin(ph_l * TAU) * 0.72 + sin(ph_l * TAU * 2.0) * 0.28
		elif tone == "glass":
			lead_wave = sin(ph_l * TAU) * 0.58 + sin(ph_l * TAU * 3.0) * 0.20
		else:
			lead_wave = _warm_wave(ph_l)
		var lead_sig: float = lead_wave * 0.22 * pluck_env

		# Denyut ritmik halus jika mode tension / console / chapter gelap
		var pulse_env: float = exp(-fmod(bt, 0.5) * 9.0)
		var pulse_sig: float = sin(ph_b * TAU * 2.0) * pulse_gain * pulse_env * bar_env

		# Fade loop 35ms ujung ke ujung sebagai pengaman tambahan
		var seam_env: float = minf(1.0, minf(t / 0.035, (LOOP_SEC - t) / 0.035))
		var mix: float = clampf((pad_sig + bass_sig + lead_sig + pulse_sig) * 0.85 * seam_env, -0.92, 0.92)
		var samp: int = clampi(int(round(mix * 32767.0)), -32767, 32767)
		pcm[i * 2] = samp & 0xFF
		pcm[i * 2 + 1] = (samp >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = count
	wav.data = pcm
	return wav
