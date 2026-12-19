extends Control
## RoomEventActionScene.gd
## Adegan Aksi Interaktif Singkat untuk 9 Event Gangguan Kamar 404
## (Gebuk Tikus Pakai Pipa Besi, Semprot Racun, Tambal Pipa/Kabel, Siram Air, dll).

signal action_anim_finished(ev_id: String, choice_idx: int)

const SynthAudio = preload("res://scripts/interactive/SynthAudio.gd")

const CARD_RECT := Rect2(290.0, 170.0, 700.0, 380.0)
const STAGE_RECT := Rect2(318.0, 224.0, 644.0, 240.0)

var sfx_player: AudioStreamPlayer = null
var title_lbl: Label = null
var hint_lbl: Label = null

var cur_ev_id: String = ""
var cur_choice_idx: int = 1
var action_kind: String = "rat_pipe" # "rat_pipe" | "poison_spray" | "toolkit_repair" | "water_flush" | "console_calm"
var anim_t: float = 0.0
var duration: float = 1.65
var hit_triggered: bool = false
var hit_t: float = -1.0
var pipe_swing_angle: float = -0.85
var particles: Array[Dictionary] = []
var critters: Array[Dictionary] = []

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280.0, 720.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	sfx_player = AudioStreamPlayer.new()
	add_child(sfx_player)

	title_lbl = Label.new()
	title_lbl.position = Vector2(318.0, 182.0)
	title_lbl.size = Vector2(644.0, 36.0)
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.clip_text = true
	title_lbl.add_theme_font_size_override("font_size", 21)
	title_lbl.add_theme_color_override("font_color", Color(0.98, 0.85, 0.34, 1.0))
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title_lbl)

	hint_lbl = Label.new()
	hint_lbl.position = Vector2(318.0, 478.0)
	hint_lbl.size = Vector2(644.0, 56.0)
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_lbl.add_theme_font_size_override("font_size", 15)
	hint_lbl.add_theme_color_override("font_color", Color(0.94, 0.92, 0.86, 1.0))
	hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint_lbl)

func _resolve_action_kind(ev_id: String, choice_idx: int) -> String:
	if choice_idx == 1:
		if ev_id in ["rat_shelf", "roach_bed", "rat_pack", "mutant_rat", "toxic_mold", "final_quake"]:
			return "poison_spray"
		return "toolkit_repair"
	else:
		if ev_id in ["rat_shelf", "rat_pack", "mutant_rat"]:
			return "rat_pipe"
		elif ev_id in ["roach_bed", "final_quake"]:
			return "toolkit_repair"
		elif ev_id == "green_pipe":
			return "water_flush"
		elif ev_id == "gas_vent":
			return "console_calm"
		return "poison_spray"

func play_event_action(ev_id: String, choice_idx: int) -> void:
	cur_ev_id = ev_id
	cur_choice_idx = choice_idx
	action_kind = _resolve_action_kind(ev_id, choice_idx)
	anim_t = 0.0
	hit_triggered = false
	hit_t = -1.0
	pipe_swing_angle = -0.90
	particles.clear()
	critters.clear()

	var crit_count: int = 3 if ev_id == "rat_pack" else (5 if ev_id == "roach_bed" else 1)
	for i in range(crit_count):
		critters.append({
			"x": 420.0 + float(i) * 85.0,
			"y": 385.0 + float(i % 2) * 26.0,
			"vx": 135.0 if (i % 2 == 0) else -135.0,
			"alive": true
		})

	match action_kind:
		"rat_pipe":
			duration = 1.95
			title_lbl.text = GameState.L("🔧 GEBUK TIKUS DENGAN PIPA BESI!", "🔧 SMASH RATS WITH IRON PIPE!")
			hint_lbl.text = GameState.L("Klik layar / Spasi untuk mengayunkan pipa besi!", "Click anywhere / Space to swing the iron pipe!")
		"poison_spray":
			duration = 1.45
			title_lbl.text = GameState.L("☠️ SEMPROT RACUN HAMA %s!", "☠️ SPRAYING PEST POISON AT %s!") % GameState.get_home_name().to_upper()
			hint_lbl.text = GameState.L("Menyebarkan kabut racun untuk membasmi hama di area %s...", "Spreading poison mist to wipe out pests around %s...") % GameState.get_home_name()
			_spawn_burst(Vector2(640.0, 355.0), Color(0.45, 0.94, 0.35, 0.95), 24)
			SynthAudio.play(sfx_player, "lamp_buzz", GameState.sfx_volume * 0.55)
		"toolkit_repair":
			duration = 1.45
			title_lbl.text = GameState.L("🧰 PERBAIKAN DARURAT %s", "🧰 EMERGENCY %s REPAIR") % GameState.get_home_name().to_upper()
			hint_lbl.text = GameState.L("Mengencangkan baut, menambal kebocoran & menyegel celah...", "Tightening bolts, patching leaks & sealing cracks...")
			SynthAudio.play(sfx_player, "snap_part", GameState.sfx_volume)
		"water_flush":
			duration = 1.35
			title_lbl.text = GameState.L("💧 SIRAM & NETRALKAN CAIRAN KIMIA", "💧 FLUSH & NEUTRALIZE CHEMICALS")
			hint_lbl.text = GameState.L("Mengguyur tumpahan hijau dengan air bersih hingga uap hilang...", "Flushing the green spill with clean water until fumes clear...")
			_spawn_burst(Vector2(640.0, 340.0), Color(0.32, 0.78, 1.0, 0.95), 22)
			SynthAudio.play(sfx_player, "water_glug", GameState.sfx_volume)
		_:
			duration = 1.25
			title_lbl.text = GameState.L("🎮 TENANGKAN PIKIRAN DENGAN KONSOL", "🎮 CALMING NERVES WITH CONSOLE")
			hint_lbl.text = GameState.L("Mengalihkan fokus dari bau pengap ventilasi...", "Shifting focus away from the foul vent fumes...")
			SynthAudio.play(sfx_player, "powerup_8bit", GameState.sfx_volume * 0.8)

	visible = true
	queue_redraw()

func _spawn_burst(origin: Vector2, col: Color, count: int) -> void:
	for _i in range(count):
		var a: float = randf() * TAU
		var sp: float = randf_range(55.0, 195.0)
		particles.append({
			"pos": origin + Vector2(randf_range(-24.0, 24.0), randf_range(-18.0, 18.0)),
			"vel": Vector2(cos(a), sin(a)) * sp,
			"col": col,
			"life": randf_range(0.45, 0.95)
		})

func _trigger_pipe_hit() -> void:
	if hit_triggered:
		return
	hit_triggered = true
	hit_t = anim_t
	pipe_swing_angle = 0.35
	for c in critters:
		c["alive"] = false
	_spawn_burst(Vector2(640.0, 385.0), Color(1.0, 0.88, 0.32, 1.0), 22)
	SynthAudio.play(sfx_player, "hammer_hit", GameState.sfx_volume)
	hint_lbl.text = GameState.L("💥 BONK! Tepat sasaran! Tikus kabur terbirit-birit!", "💥 BONK! Direct hit! The rats fled in panic!")

func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if action_kind == "rat_pipe" and not hit_triggered:
				_trigger_pipe_hit()
			elif anim_t >= 0.45:
				_finish_now()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo:
			if action_kind == "rat_pipe" and not hit_triggered and k.keycode in [KEY_SPACE, KEY_ENTER]:
				_trigger_pipe_hit()
			get_viewport().set_input_as_handled()

func _finish_now() -> void:
	visible = false
	action_anim_finished.emit(cur_ev_id, cur_choice_idx)

func _process(delta: float) -> void:
	if not visible:
		return
	anim_t += delta

	for c in critters:
		if bool(c["alive"]):
			var nx: float = float(c["x"]) + float(c["vx"]) * delta
			if nx < 365.0 or nx > 915.0:
				c["vx"] = -float(c["vx"])
				nx = clampf(nx, 365.0, 915.0)
			c["x"] = nx

	if action_kind == "rat_pipe":
		if not hit_triggered and anim_t >= 1.05:
			_trigger_pipe_hit()
		elif hit_triggered:
			pipe_swing_angle = lerpf(pipe_swing_angle, 0.15, clampf(delta * 10.0, 0.0, 1.0))

	if action_kind == "toolkit_repair" and int(floor(anim_t * 4.0)) != int(floor((anim_t - delta) * 4.0)):
		SynthAudio.play(sfx_player, "hammer_hit", GameState.sfx_volume * 0.55)
		_spawn_burst(Vector2(640.0, 345.0), Color(1.0, 0.85, 0.35, 1.0), 6)

	for i in range(particles.size() - 1, -1, -1):
		var p: Dictionary = particles[i]
		p["life"] = float(p["life"]) - delta
		p["pos"] = (p["pos"] as Vector2) + (p["vel"] as Vector2) * delta
		if float(p["life"]) <= 0.0:
			particles.remove_at(i)

	if anim_t >= duration:
		_finish_now()
		return
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0.0, 0.0, 1280.0, 720.0), Color(0.01, 0.01, 0.02, 0.82), true)
	draw_rect(CARD_RECT, Color(0.11, 0.09, 0.08, 0.98), true)
	draw_rect(CARD_RECT, Color(0.86, 0.62, 0.24, 0.96), false, 3.0)

	# Latar panggung sesuai palet Chapter aktif
	var ch: int = clampi(GameState.current_chapter, 1, 5)
	var st_cols: Array[Color] = [Color(0.18, 0.14, 0.11), Color(0.18, 0.14, 0.11), Color(0.12, 0.16, 0.22), Color(0.11, 0.17, 0.13), Color(0.14, 0.17, 0.22), Color(0.17, 0.13, 0.15)]
	draw_rect(STAGE_RECT, st_cols[ch], true)
	draw_rect(Rect2(STAGE_RECT.position.x, 405.0, STAGE_RECT.size.x, 59.0), st_cols[ch].darkened(0.28), true)
	draw_line(Vector2(STAGE_RECT.position.x, 405.0), Vector2(STAGE_RECT.end.x, 405.0), st_cols[ch].lightened(0.20), 3.0)
	draw_rect(STAGE_RECT, Color(0.42, 0.32, 0.22, 0.9), false, 2.0)

	var fnt: Font = ThemeDB.fallback_font

	if action_kind == "rat_pipe":
		for c in critters:
			var cx: float = float(c["x"])
			var cy: float = float(c["y"])
			var alive: bool = bool(c["alive"])
			var body_col := Color(0.42, 0.16, 0.18, 1.0) if cur_ev_id == "mutant_rat" else Color(0.42, 0.40, 0.38, 1.0)
			var sz_m: float = 1.35 if cur_ev_id == "mutant_rat" else 1.0
			if alive:
				draw_circle(Vector2(cx, cy), 16.0 * sz_m, body_col)
				draw_circle(Vector2(cx + (14.0 * sz_m if float(c["vx"]) > 0.0 else -14.0 * sz_m), cy - 3.0), 9.0 * sz_m, body_col)
				draw_circle(Vector2(cx + (18.0 * sz_m if float(c["vx"]) > 0.0 else -18.0 * sz_m), cy - 5.0), 2.5, Color(1.0, 0.2, 0.2, 1.0) if cur_ev_id == "mutant_rat" else Color(0.1, 0.1, 0.1, 1.0))
				draw_line(Vector2(cx - (16.0 * sz_m if float(c["vx"]) > 0.0 else -16.0 * sz_m), cy + 4.0), Vector2(cx - (36.0 * sz_m if float(c["vx"]) > 0.0 else -36.0 * sz_m), cy - 4.0), Color(0.68, 0.50, 0.50, 1.0), 3.0)
			else:
				draw_circle(Vector2(cx, cy + 6.0), 14.0, Color(0.32, 0.30, 0.28, 0.6))

		# Pipa besi mengayun dari kanan atas
		var pivot := Vector2(760.0, 265.0)
		var tip := pivot + Vector2(-cos(pipe_swing_angle), sin(pipe_swing_angle)) * 165.0
		draw_line(pivot, tip, Color(0.64, 0.72, 0.80, 1.0), 16.0)
		draw_line(pivot, pivot + (tip - pivot) * 0.26, Color(0.76, 0.18, 0.18, 1.0), 18.0)
		if hit_triggered and (anim_t - hit_t) < 0.45 and fnt != null:
			draw_string(fnt, Vector2(520.0, 320.0), "💥 BONK!", HORIZONTAL_ALIGNMENT_CENTER, 240.0, 32, Color(1.0, 0.90, 0.28, 1.0))

	elif action_kind == "poison_spray":
		# Kaleng semprotan + target spora jamur / serangga + kabut racun
		if cur_ev_id == "toxic_mold":
			for mi in range(5):
				var ma: float = clampf(1.0 - anim_t / 1.25, 0.08, 0.95)
				draw_circle(Vector2(695.0 + float(mi) * 28.0, 392.0 - float(mi % 2) * 16.0), 14.0 * ma, Color(0.16, 0.14, 0.18, ma))
		elif cur_ev_id == "roach_bed":
			for c in critters:
				if bool(c["alive"]):
					var ca: float = clampf(1.0 - anim_t / 1.25, 0.15, 1.0)
					draw_circle(Vector2(float(c["x"]), float(c["y"])), 7.5, Color(0.28, 0.16, 0.08, ca))
		var can_x: float = 520.0 + sin(anim_t * 8.0) * 18.0
		draw_rect(Rect2(can_x - 18.0, 315.0, 36.0, 74.0), Color(0.24, 0.62, 0.28, 1.0), true)
		draw_rect(Rect2(can_x - 18.0, 315.0, 36.0, 74.0), Color(0.08, 0.12, 0.08, 1.0), false, 2.0)
		draw_rect(Rect2(can_x - 6.0, 302.0, 12.0, 13.0), Color(0.86, 0.88, 0.90, 1.0), true)
		var mist_r: float = 28.0 + anim_t * 70.0
		draw_circle(Vector2(can_x + 95.0, 340.0), mist_r, Color(0.38, 0.92, 0.34, clampf(0.45 - anim_t * 0.22, 0.08, 0.45)))

	elif action_kind == "toolkit_repair":
		if cur_ev_id == "short_circuit":
			# Kabel listrik putus & percikan api mereda
			draw_line(Vector2(500.0, 344.0), Vector2(636.0, 344.0), Color(0.88, 0.24, 0.22, 1.0), 8.0)
			draw_line(Vector2(644.0, 344.0), Vector2(780.0, 344.0), Color(0.24, 0.62, 0.94, 1.0), 8.0)
			var spk_a: float = clampf(1.0 - anim_t / 1.0, 0.0, 1.0)
			if spk_a > 0.05 and fmod(anim_t, 0.22) < 0.12:
				draw_circle(Vector2(640.0, 344.0), 22.0 * spk_a, Color(1.0, 0.88, 0.32, spk_a * 0.85))
		elif cur_ev_id == "gas_vent":
			# Kisi Ventilasi Beracun / Asap Kota Ditutup Pelat Penutup
			var v_r := Rect2(536.0, 294.0, 208.0, 100.0)
			draw_rect(v_r, Color(0.14, 0.18, 0.16, 1.0), true)
			for vy in range(306, 388, 16):
				draw_line(Vector2(v_r.position.x + 8.0, float(vy)), Vector2(v_r.end.x - 8.0, float(vy)), Color(0.28, 0.36, 0.32, 1.0), 5.0)
			draw_rect(v_r, Color(0.45, 0.52, 0.48, 0.9), false, 3.0)
			var gas_a: float = clampf(1.0 - anim_t / 1.15, 0.0, 1.0)
			if gas_a > 0.05:
				draw_circle(Vector2(640.0, 344.0 - anim_t * 28.0), 36.0 * gas_a, Color(0.32, 0.86, 0.38, gas_a * 0.45))
			var seal_h: float = clampf(anim_t / 1.15, 0.0, 1.0) * v_r.size.y
			draw_rect(Rect2(v_r.position.x, v_r.position.y, v_r.size.x, seal_h), Color(0.36, 0.42, 0.48, 0.92), true)
		else:
			# Pipa/Kabel/Celah + Kunci pas berputar
			draw_rect(Rect2(500.0, 326.0, 280.0, 36.0), Color(0.42, 0.48, 0.55, 1.0), true)
			var leak_a: float = clampf(1.0 - anim_t / 1.1, 0.0, 1.0)
			if leak_a > 0.05:
				draw_circle(Vector2(640.0, 365.0), 18.0 * leak_a, Color(0.25, 0.92, 0.35, leak_a * 0.7))
		var wr_ang: float = sin(anim_t * 14.0) * 0.55
		var wp := Vector2(640.0, 344.0)
		draw_line(wp, wp + Vector2(cos(wr_ang), sin(wr_ang)) * 78.0, Color(0.85, 0.88, 0.92, 1.0), 10.0)
		draw_circle(wp, 14.0, Color(0.75, 0.78, 0.82, 1.0))

	elif action_kind == "water_flush":
		draw_rect(Rect2(510.0, 378.0, 260.0, 26.0), Color(0.22, 0.72, 0.34, clampf(1.0 - anim_t * 0.7, 0.15, 0.85)), true)
		draw_rect(Rect2(605.0, 265.0, 40.0, 68.0), Color(0.24, 0.62, 0.94, 1.0), true)
		draw_line(Vector2(625.0, 333.0), Vector2(625.0, 385.0), Color(0.55, 0.88, 1.0, 0.85), 10.0)

	else:
		draw_rect(Rect2(580.0, 290.0, 120.0, 84.0), Color(0.18, 0.22, 0.30, 1.0), true)
		draw_rect(Rect2(594.0, 304.0, 92.0, 56.0), Color(0.22, 0.72, 0.45, 0.75 + 0.25 * sin(anim_t * 10.0)), true)

	for p in particles:
		draw_circle(p["pos"] as Vector2, 4.5, p["col"] as Color)
