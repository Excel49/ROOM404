extends RefCounted
## SynthAudio.gd
## Generator & cache AudioStreamWAV prosedural 16-bit PCM untuk seluruh interaksi sinematik & mini-game ROOM 404.

const MIX_RATE: int = 22050

static var _cache: Dictionary = {}
static var _rng_seed: int = 4041337

static func _next_noise() -> float:
	_rng_seed = int((_rng_seed * 1103515245 + 12345) & 0x7FFFFFFF)
	return (float(_rng_seed % 65536) / 32768.0) - 1.0

static func _vol_to_db(linear_vol: float) -> float:
	if linear_vol <= 0.001:
		return -80.0
	return linear_to_db(clampf(linear_vol, 0.001, 1.0))

static func clear_cache() -> void:
	_cache.clear()

static func get_sfx(key: String) -> AudioStreamWAV:
	if _cache.has(key):
		return _cache[key] as AudioStreamWAV
	var stream := _generate(key)
	_cache[key] = stream
	return stream

static func play(player: AudioStreamPlayer, key: String, sfx_vol: float = 0.85, pitch_min: float = 0.96, pitch_max: float = 1.04) -> void:
	if player == null or sfx_vol <= 0.001:
		return
	var stream := get_sfx(key)
	if stream == null:
		return
	var sfx_bus_idx := AudioServer.get_bus_index(&"SFX")
	var rel_vol := sfx_vol
	if sfx_bus_idx >= 0:
		player.bus = &"SFX"
		var master_sfx := 1.0
		var tree := player.get_tree()
		if tree != null and tree.root != null:
			var gs := tree.root.get_node_or_null("GameState")
			if gs != null and "sfx_volume" in gs:
				master_sfx = float(gs.get("sfx_volume"))
		if master_sfx <= 0.001:
			return
		rel_vol = clampf(sfx_vol / master_sfx, 0.0, 1.0)
	player.stream = stream
	player.pitch_scale = pitch_min if is_equal_approx(pitch_min, pitch_max) else randf_range(pitch_min, pitch_max)
	player.volume_db = _vol_to_db(rel_vol)
	player.play()

static func _pack_pcm(samples: PackedFloat32Array) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	var n: int = samples.size()
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var s_i: int = clampi(int(round(clampf(samples[i], -1.0, 1.0) * 32767.0)), -32767, 32767)
		var u16: int = s_i & 0xFFFF
		data[i * 2] = u16 & 0xFF
		data[i * 2 + 1] = (u16 >> 8) & 0xFF
	wav.data = data
	return wav

static func _generate(key: String) -> AudioStreamWAV:
	var dur: float = 0.14
	match key:
		"footstep":
			dur = 0.14
		"run_step":
			dur = 0.11
		"door_creak":
			dur = 0.52
		"door_slam":
			dur = 0.32
		"bed_creak":
			dur = 0.42
		"light_click":
			dur = 0.045
		"lamp_buzz":
			dur = 0.22
		"heartbeat":
			dur = 0.34
		"breath_slow":
			dur = 0.55
		"laser_pew":
			dur = 0.11
		"explosion_8bit":
			dur = 0.28
		"powerup_8bit":
			dur = 0.26
		"gun_shot":
			dur = 0.18
		"gun_reload":
			dur = 0.20
		"dynamo_crank":
			dur = 0.16
		"hammer_hit":
			dur = 0.16
		"hammer_miss":
			dur = 0.22
		"snap_part":
			dur = 0.09
		"wire_spark":
			dur = 0.18
		"can_open":
			dur = 0.22
		"spoon_eat":
			dur = 0.18
		"water_glug":
			dur = 0.16
		"bandage_wrap":
			dur = 0.24
		"zombie_chase":
			dur = 0.46
		"radio_static":
			dur = 0.24
		"keycard_beep":
			dur = 0.16
		"page_flip":
			dur = 0.10
		"thunder_distant":
			dur = 0.72
		"zipper_open":
			dur = 0.28
		"crate_pry":
			dur = 0.34
		"steam_hiss":
			dur = 0.38
		"glass_rattle":
			dur = 0.28
		_:
			dur = 0.10

	var count: int = maxi(64, int(round(float(MIX_RATE) * dur)))
	var buf := PackedFloat32Array()
	buf.resize(count)
	var lp_state: float = 0.0
	var phase: float = 0.0

	for i in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var frac: float = float(i) / maxf(1.0, float(count - 1))
		var v: float = 0.0

		match key:
			"footstep":
				var env: float = exp(-frac * 9.5)
				var n_raw: float = _next_noise()
				lp_state = lp_state * 0.78 + n_raw * 0.22
				v = (sin(TAU * (82.0 - 30.0 * frac) * t) * 0.55 + lp_state * 0.45) * env * 0.65
			"run_step":
				var env: float = exp(-frac * 12.0)
				var n_raw: float = _next_noise()
				lp_state = lp_state * 0.68 + n_raw * 0.32
				v = (sin(TAU * (110.0 - 45.0 * frac) * t) * 0.58 + lp_state * 0.52) * env * 0.75
			"door_creak":
				var env: float = sin(PI * frac)
				var f_mod: float = 205.0 + 48.0 * sin(TAU * 2.4 * t) + 18.0 * sin(TAU * 19.0 * t)
				phase += TAU * f_mod / float(MIX_RATE)
				v = (clampf(sin(phase) * 2.2, -0.85, 0.85) * 0.34 + 0.12 * sin(phase * 2.03)) * env
			"door_slam":
				var env: float = exp(-frac * 7.5)
				var n_raw: float = _next_noise()
				lp_state = lp_state * 0.72 + n_raw * 0.28
				v = (sin(TAU * (68.0 - 26.0 * frac) * t) * 0.65 + lp_state * 0.55) * env * 0.82
			"bed_creak":
				var env: float = sin(PI * frac) * exp(-frac * 1.6)
				var f_sq: float = 340.0 + 135.0 * sin(PI * frac) + 16.0 * sin(TAU * 14.0 * t)
				phase += TAU * f_sq / float(MIX_RATE)
				v = sin(phase) * 0.28 * env
			"light_click":
				var env: float = exp(-frac * 16.0)
				v = (sin(TAU * 1480.0 * t) * 0.55 + _next_noise() * 0.45) * env * 0.65
			"lamp_buzz":
				var env: float = sin(PI * frac)
				v = (sin(TAU * 120.0 * t) * 0.22 + sin(TAU * 360.0 * t) * 0.14 + _next_noise() * 0.06) * env * 0.45
			"heartbeat":
				var beat1: float = exp(-pow((frac - 0.16) / 0.10, 2.0))
				var beat2: float = exp(-pow((frac - 0.52) / 0.12, 2.0)) * 0.78
				v = (sin(TAU * 56.0 * t) * beat1 + sin(TAU * 46.0 * t) * beat2) * 0.78
			"breath_slow":
				var env: float = sin(PI * frac)
				var n_raw: float = _next_noise()
				lp_state = lp_state * 0.88 + n_raw * 0.12
				v = lp_state * env * 0.48
			"laser_pew":
				var env: float = pow(1.0 - frac, 1.3)
				var freq: float = lerpf(960.0, 210.0, frac)
				phase += TAU * freq / float(MIX_RATE)
				v = (0.42 if sin(phase) >= 0.0 else -0.42) * env
			"explosion_8bit":
				var env: float = pow(1.0 - frac, 1.6)
				var n_raw: float = _next_noise()
				lp_state = lp_state * 0.65 + n_raw * 0.35
				v = (lp_state * 0.65 + sin(TAU * lerpf(115.0, 36.0, frac) * t) * 0.45) * env * 0.75
			"powerup_8bit":
				var notes: Array[float] = [523.25, 659.25, 783.99, 1046.5]
				var step_idx: int = clampi(int(frac * 4.0), 0, 3)
				var freq: float = notes[step_idx]
				phase += TAU * freq / float(MIX_RATE)
				v = (0.36 if sin(phase) >= 0.0 else -0.36) * (1.0 - frac * 0.35)
			"gun_shot":
				var env: float = exp(-frac * 9.0)
				var n_raw: float = _next_noise()
				lp_state = lp_state * 0.55 + n_raw * 0.45
				v = (lp_state * 0.72 + sin(TAU * lerpf(190.0, 58.0, frac) * t) * 0.48) * env * 0.80
			"gun_reload":
				var c1: float = exp(-pow((frac - 0.18) / 0.06, 2.0))
				var c2: float = exp(-pow((frac - 0.68) / 0.06, 2.0))
				v = (sin(TAU * 980.0 * t) * c1 + sin(TAU * 1340.0 * t) * c2 + _next_noise() * 0.25 * (c1 + c2)) * 0.55
			"dynamo_crank":
				var env: float = sin(PI * frac)
				var freq: float = lerpf(170.0, 410.0, frac)
				phase += TAU * freq / float(MIX_RATE)
				v = (sin(phase) * 0.35 + sin(phase * 3.0) * 0.15) * env * 0.62
			"hammer_hit":
				var env: float = exp(-frac * 11.0)
				v = (sin(TAU * 215.0 * t) * 0.55 + sin(TAU * 1620.0 * t) * exp(-frac * 22.0) * 0.42 + _next_noise() * 0.28) * env * 0.80
			"hammer_miss":
				var env: float = exp(-frac * 6.5)
				var freq: float = lerpf(185.0, 95.0, frac)
				phase += TAU * freq / float(MIX_RATE)
				v = sin(phase) * env * 0.58
			"snap_part":
				var env: float = exp(-frac * 13.0)
				var freq: float = 840.0 if frac < 0.45 else 1280.0
				phase += TAU * freq / float(MIX_RATE)
				v = sin(phase) * env * 0.56
			"wire_spark":
				var env: float = exp(-frac * 7.0)
				v = (_next_noise() * 0.42 * exp(-frac * 12.0) + sin(TAU * 880.0 * t) * 0.34) * env * 0.68
			"can_open":
				var pop: float = exp(-pow((frac - 0.15) / 0.05, 2.0))
				var hiss: float = exp(-maxf(0.0, frac - 0.15) * 7.5) if frac >= 0.15 else 0.0
				v = (sin(TAU * 740.0 * t) * pop * 0.55 + _next_noise() * hiss * 0.32) * 0.72
			"spoon_eat":
				var env: float = sin(PI * frac) * exp(-frac * 2.5)
				var freq: float = 520.0 if frac < 0.5 else 660.0
				v = sin(TAU * freq * t) * env * 0.42
			"water_glug":
				var env: float = sin(PI * frac)
				var freq: float = lerpf(230.0, 410.0, 0.5 + 0.5 * sin(TAU * 7.0 * t))
				phase += TAU * freq / float(MIX_RATE)
				v = sin(phase) * env * 0.46
			"bandage_wrap":
				var env: float = sin(PI * frac)
				var n_raw: float = _next_noise()
				lp_state = lp_state * 0.80 + n_raw * 0.20
				v = (lp_state * 0.35 + sin(TAU * 698.0 * t) * 0.20 * frac) * env * 0.55
			"zombie_chase":
				var env: float = sin(PI * frac)
				var freq: float = 118.0 + 26.0 * sin(TAU * 21.0 * t) - 24.0 * frac
				phase += TAU * freq / float(MIX_RATE)
				v = (clampf(sin(phase) * 2.0, -0.8, 0.8) * 0.45 + _next_noise() * 0.18) * env * 0.76
			"radio_static":
				var env: float = sin(PI * frac)
				var n_raw: float = _next_noise()
				lp_state = lp_state * 0.45 + n_raw * 0.55
				v = (lp_state * 0.65 + sin(TAU * 1320.0 * t) * 0.08 * sin(TAU * 9.0 * t)) * env * 0.42
			"keycard_beep":
				var f_k: float = 1120.0 if frac < 0.45 else 1560.0
				var env_k: float = exp(-frac * 5.0)
				v = sin(TAU * f_k * t) * env_k * 0.45
			"page_flip":
				var env_p: float = sin(PI * frac) * exp(-frac * 3.5)
				var n_p: float = _next_noise()
				lp_state = lp_state * 0.62 + n_p * 0.38
				v = (n_p - lp_state) * env_p * 0.75
			"thunder_distant":
				var env_t: float = pow(sin(PI * frac), 0.7) * exp(-frac * 1.4)
				var n_t: float = _next_noise()
				lp_state = lp_state * 0.94 + n_t * 0.06
				v = (lp_state * 0.85 + sin(TAU * lerpf(58.0, 28.0, frac) * t) * 0.35) * env_t * 0.78
			"zipper_open":
				var env_z: float = sin(PI * frac)
				var tooth: float = 0.5 + 0.5 * sin(TAU * 95.0 * t)
				v = (_next_noise() * 0.38 + sin(TAU * lerpf(1600.0, 2400.0, frac) * t) * 0.22 * tooth) * env_z * 0.64
			"crate_pry":
				var clunk: float = exp(-pow((frac - 0.72) / 0.07, 2.0)) * sin(TAU * 130.0 * t) * 0.65
				var scrape: float = sin(TAU * lerpf(260.0, 420.0, frac) * t) * 0.28 * sin(PI * frac)
				v = (clunk + scrape + _next_noise() * 0.18 * exp(-frac * 4.0)) * 0.72
			"steam_hiss":
				var env_s: float = sin(PI * frac) * exp(-frac * 1.8)
				var n_s: float = _next_noise()
				lp_state = lp_state * 0.35 + n_s * 0.65
				v = (n_s - lp_state * 0.45) * env_s * 0.75
			"glass_rattle":
				var env_g: float = exp(-frac * 6.0)
				var vib1: float = sin(TAU * 1860.0 * t) * (0.5 + 0.5 * sin(TAU * 34.0 * t))
				var vib2: float = sin(TAU * 2440.0 * t) * (0.5 + 0.5 * cos(TAU * 27.0 * t))
				v = (vib1 * 0.45 + vib2 * 0.35 + _next_noise() * 0.14) * env_g * 0.55
			_:
				v = sin(TAU * 440.0 * t) * (1.0 - frac) * 0.35

		buf[i] = v

	return _pack_pcm(buf)
