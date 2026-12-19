extends Control
## SleepPOVScene.gd
## Fase 1: Pilihan Istirahat Kasur + Cutscene First-Person POV Menatap Langit-Langit Kamar 404,
## Tarik Tali Lampu Gantung -> Kedip Padam -> Bayangan Bulan Jendela -> Kelopak Mata Menutup & Membuka Saat Fajar.

signal sleep_chosen(guard_mode: bool)
signal sleep_cancelled
signal wake_finished

const SynthAudio = preload("res://scripts/interactive/SynthAudio.gd")

var sfx_player: AudioStreamPlayer = null
var choice_card: Panel = null
var title_lbl: Label = null
var warn_lbl: Label = null
var btn_deep_sleep: Button = null
var btn_night_watch: Button = null
var btn_cancel: Button = null
var btn_pull_cord: Button = null
var pov_caption: Label = null

var mode: String = "idle" # "choice" | "falling_asleep" | "waking_up"
var chosen_guard: bool = false
var anim_t: float = 0.0
var lamp_pulled: bool = false
var lamp_pull_t: float = 0.0
var lamp_brightness: float = 1.0
var eyelid_close: float = 0.0 # 0.0 = terbuka penuh, 1.0 = tertutup rapat
var cord_swing_t: float = 0.0
var breath_played: bool = false
var buzz_played: bool = false
var wake_day_num: int = 1
var dust_pts: Array[Vector3] = []

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280.0, 720.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	for i in range(26):
		dust_pts.append(Vector3(
			180.0 + float((i * 137) % 920),
			90.0 + float((i * 89) % 460),
			0.4 + float(i % 5) * 0.22
		))

	sfx_player = AudioStreamPlayer.new()
	add_child(sfx_player)

	_build_ui()

func _make_box_style(bg: Color, border: Color, radius: int = 10) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(2)
	st.set_corner_radius_all(radius)
	st.content_margin_left = 14.0
	st.content_margin_right = 14.0
	st.content_margin_top = 8.0
	st.content_margin_bottom = 8.0
	return st

func _build_ui() -> void:
	pov_caption = Label.new()
	pov_caption.position = Vector2(110.0, 602.0)
	pov_caption.size = Vector2(1060.0, 68.0)
	pov_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pov_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pov_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pov_caption.add_theme_font_size_override("font_size", 19)
	pov_caption.add_theme_color_override("font_color", Color(0.94, 0.92, 0.86, 0.95))
	pov_caption.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 1.0))
	pov_caption.add_theme_constant_override("outline_size", 6)
	pov_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pov_caption)

	btn_pull_cord = Button.new()
	btn_pull_cord.position = Vector2(470.0, 360.0)
	btn_pull_cord.size = Vector2(340.0, 54.0)
	btn_pull_cord.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn_pull_cord.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_pull_cord.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_pull_cord.add_theme_font_size_override("font_size", 16)
	btn_pull_cord.add_theme_stylebox_override("normal", _make_box_style(Color(0.24, 0.19, 0.09, 0.92), Color(0.98, 0.82, 0.28, 0.95), 8))
	btn_pull_cord.add_theme_stylebox_override("hover", _make_box_style(Color(0.36, 0.28, 0.12, 0.96), Color(1.0, 0.92, 0.45, 1.0), 8))
	btn_pull_cord.add_theme_stylebox_override("pressed", _make_box_style(Color(0.18, 0.14, 0.07, 0.96), Color(0.98, 0.82, 0.28, 1.0), 8))
	btn_pull_cord.pressed.connect(_on_pull_cord_pressed)
	btn_pull_cord.visible = false
	add_child(btn_pull_cord)

	choice_card = Panel.new()
	choice_card.position = Vector2(250.0, 120.0)
	choice_card.size = Vector2(780.0, 480.0)
	choice_card.clip_contents = true
	choice_card.add_theme_stylebox_override("panel", _make_box_style(Color(0.08, 0.07, 0.09, 0.96), Color(0.75, 0.22, 0.22, 0.94), 12))
	add_child(choice_card)

	title_lbl = Label.new()
	title_lbl.position = Vector2(28.0, 18.0)
	title_lbl.size = Vector2(724.0, 42.0)
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.add_theme_font_size_override("font_size", 23)
	title_lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.30, 1.0))
	choice_card.add_child(title_lbl)

	warn_lbl = Label.new()
	warn_lbl.position = Vector2(36.0, 64.0)
	warn_lbl.size = Vector2(708.0, 68.0)
	warn_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warn_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	warn_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	warn_lbl.add_theme_font_size_override("font_size", 15)
	warn_lbl.add_theme_color_override("font_color", Color(0.95, 0.82, 0.58, 1.0))
	choice_card.add_child(warn_lbl)

	btn_deep_sleep = Button.new()
	btn_deep_sleep.position = Vector2(44.0, 146.0)
	btn_deep_sleep.size = Vector2(692.0, 96.0)
	btn_deep_sleep.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn_deep_sleep.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_deep_sleep.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_deep_sleep.add_theme_font_size_override("font_size", 15)
	btn_deep_sleep.add_theme_stylebox_override("normal", _make_box_style(Color(0.11, 0.27, 0.18, 0.95), Color(0.35, 0.88, 0.52, 0.95), 8))
	btn_deep_sleep.add_theme_stylebox_override("hover", _make_box_style(Color(0.16, 0.36, 0.24, 0.98), Color(0.52, 0.98, 0.68, 1.0), 8))
	btn_deep_sleep.add_theme_stylebox_override("pressed", _make_box_style(Color(0.09, 0.22, 0.14, 0.98), Color(0.35, 0.88, 0.52, 1.0), 8))
	btn_deep_sleep.pressed.connect(func(): _begin_pov_sleep(false))
	choice_card.add_child(btn_deep_sleep)

	btn_night_watch = Button.new()
	btn_night_watch.position = Vector2(44.0, 258.0)
	btn_night_watch.size = Vector2(692.0, 96.0)
	btn_night_watch.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn_night_watch.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_night_watch.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_night_watch.add_theme_font_size_override("font_size", 15)
	btn_night_watch.add_theme_stylebox_override("normal", _make_box_style(Color(0.24, 0.18, 0.10, 0.95), Color(0.92, 0.72, 0.30, 0.95), 8))
	btn_night_watch.add_theme_stylebox_override("hover", _make_box_style(Color(0.34, 0.25, 0.13, 0.98), Color(1.0, 0.85, 0.42, 1.0), 8))
	btn_night_watch.add_theme_stylebox_override("pressed", _make_box_style(Color(0.18, 0.14, 0.08, 0.98), Color(0.92, 0.72, 0.30, 1.0), 8))
	btn_night_watch.pressed.connect(func(): _begin_pov_sleep(true))
	choice_card.add_child(btn_night_watch)

	btn_cancel = Button.new()
	btn_cancel.position = Vector2(230.0, 382.0)
	btn_cancel.size = Vector2(320.0, 56.0)
	btn_cancel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn_cancel.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_cancel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_cancel.add_theme_font_size_override("font_size", 16)
	btn_cancel.add_theme_stylebox_override("normal", _make_box_style(Color(0.42, 0.11, 0.11, 0.95), Color(0.95, 0.38, 0.38, 0.92), 8))
	btn_cancel.add_theme_stylebox_override("hover", _make_box_style(Color(0.56, 0.15, 0.15, 0.98), Color(1.0, 0.55, 0.55, 1.0), 8))
	btn_cancel.add_theme_stylebox_override("pressed", _make_box_style(Color(0.34, 0.09, 0.09, 0.98), Color(0.95, 0.38, 0.38, 1.0), 8))
	btn_cancel.pressed.connect(_on_cancel_pressed)
	choice_card.add_child(btn_cancel)

func open_bed_choice() -> void:
	mode = "choice"
	anim_t = 0.0
	lamp_pulled = false
	lamp_pull_t = 0.0
	lamp_brightness = 1.0
	eyelid_close = 0.0
	cord_swing_t = 0.0
	visible = true
	choice_card.visible = true
	btn_pull_cord.visible = false
	pov_caption.text = ""
	refresh_labels()
	queue_redraw()

func refresh_labels() -> void:
	if title_lbl == null:
		return
	title_lbl.text = GameState.L("🛏️ KASUR KAMAR 404 — PILIH CARA ISTIRAHAT", "🛏️ ROOM 404 BED — CHOOSE HOW TO REST")
	var notes: Array[String] = []
	if not GameState.is_night_time and GameState.action_points > 0:
		notes.append(GameState.L("☀️ Masih tersisa %d Tenaga Aksi (AP) siang ini.", "☀️ You still have %d Action Points (AP) left today.") % GameState.action_points)
	else:
		notes.append(GameState.L("🌙 Malam telah tiba di Lantai 4. Waktunya memejamkan mata.", "🌙 Night has fallen over Floor 4. Time to rest your eyes."))
	if GameState.has_unresolved_room_event():
		notes.append(GameState.L("⚠️ PERINGATAN: Event Kamar di Tab 3 Buku Catatan belum diselesaikan!", "⚠️ WARNING: Unresolved Room Event in Notebook Tab 3!"))
	warn_lbl.text = "\n".join(notes)

	btn_deep_sleep.text = GameState.L(
		"😴 TIDUR LELAP & MATIKAN LAMPU\nRebahkan diri menatap langit-langit & pulihkan tenaga (+8% HP jika cukup makan/minum)",
		"😴 DEEP SLEEP & TURN OFF LAMP\nLie back staring at the ceiling & recover strength (+8% HP if well-fed & hydrated)"
	)
	btn_night_watch.text = GameState.L(
		"👁️ TIDUR AYAM / BERJAGA SEMALAMAN\nGenggam Pipa Besi menghadap pintu (Keropos barikade malam -65%, menguras -8% Waras)",
		"👁️ NIGHT WATCH VIGIL\nHalf-sleep clutching Iron Pipe toward door (-65% night barricade decay, costs -8% Sanity)"
	)
	btn_cancel.text = GameState.L("✖ JANGAN TIDUR DULU", "✖ STAY UP FOR NOW")
	btn_pull_cord.text = GameState.L("💡 TARIK TALI LAMPU [SPASI]", "💡 PULL LAMP CORD [SPACE]")
	btn_deep_sleep.size = Vector2(692.0, 96.0)
	btn_night_watch.size = Vector2(692.0, 96.0)
	btn_cancel.size = Vector2(320.0, 56.0)
	btn_pull_cord.size = Vector2(340.0, 54.0)

func _on_cancel_pressed() -> void:
	SynthAudio.play(sfx_player, "light_click", GameState.sfx_volume)
	visible = false
	mode = "idle"
	sleep_cancelled.emit()

func _begin_pov_sleep(guard_mode: bool) -> void:
	chosen_guard = guard_mode
	mode = "falling_asleep"
	anim_t = 0.0
	lamp_pulled = false
	lamp_pull_t = 0.0
	lamp_brightness = 1.0
	eyelid_close = 0.06
	cord_swing_t = 0.0
	breath_played = false
	buzz_played = false
	choice_card.visible = false
	btn_pull_cord.visible = true
	pov_caption.text = GameState.L(
		"Kamu merebahkan punggung di kasur Kamar 404, menatap lampu gantung di langit-langit...",
		"You lie back on Room 404's mattress, staring up at the hanging ceiling bulb..."
	)
	SynthAudio.play(sfx_player, "bed_creak", GameState.sfx_volume)
	queue_redraw()

func _on_pull_cord_pressed() -> void:
	if mode != "falling_asleep" or lamp_pulled:
		return
	lamp_pulled = true
	lamp_pull_t = 0.0
	btn_pull_cord.visible = false
	SynthAudio.play(sfx_player, "light_click", GameState.sfx_volume)
	pov_caption.text = GameState.L(
		"*KLIK* — Lampu meredup padam... bayangan cahaya bulan menyapu langit-langit kamar.",
		"*CLICK* — The bulb flickers out... cold moonlight bars sweep across the ceiling."
	)

func play_wake_up(day_num: int) -> void:
	wake_day_num = day_num
	mode = "waking_up"
	anim_t = 0.0
	lamp_pulled = true
	lamp_brightness = 0.0
	eyelid_close = 1.0
	choice_card.visible = false
	btn_pull_cord.visible = false
	visible = true
	pov_caption.text = GameState.L(
		"☀️ Sinar fajar menembus teralis jendela Kamar 404... (DAY %d)",
		"☀️ Morning light filters through Room 404's barred window... (DAY %d)"
	) % day_num
	SynthAudio.play(sfx_player, "breath_slow", GameState.sfx_volume * 0.75)
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo:
			if mode == "choice" and k.keycode == KEY_ESCAPE:
				_on_cancel_pressed()
			elif mode == "falling_asleep" and not lamp_pulled and (k.keycode == KEY_SPACE or k.keycode == KEY_ENTER):
				_on_pull_cord_pressed()
			get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not visible or mode == "idle":
		return
	cord_swing_t += delta
	if mode == "choice":
		queue_redraw()
		return

	if mode == "falling_asleep":
		anim_t += delta
		if not lamp_pulled and anim_t >= 1.45:
			_on_pull_cord_pressed()

		if not lamp_pulled:
			lamp_brightness = 0.92 + 0.08 * sin(anim_t * 11.0)
			eyelid_close = lerpf(0.06, 0.14, clampf(anim_t / 1.45, 0.0, 1.0))
		else:
			lamp_pull_t += delta
			if lamp_pull_t < 0.42:
				if not buzz_played:
					buzz_played = true
					SynthAudio.play(sfx_player, "lamp_buzz", GameState.sfx_volume * 0.7)
				# 3 kedipan filamen sebelum padam total
				var f_wave: float = sin(lamp_pull_t * 46.0)
				lamp_brightness = clampf(0.55 * (1.0 - lamp_pull_t / 0.42) + (0.32 if f_wave > 0.15 else -0.1), 0.0, 1.0)
			else:
				lamp_brightness = 0.0

			if lamp_pull_t >= 0.55 and not breath_played:
				breath_played = true
				SynthAudio.play(sfx_player, "breath_slow", GameState.sfx_volume * 0.85)
				if chosen_guard:
					pov_caption.text = GameState.L(
						"Kamu tetap menggenggam Pipa Besi dalam gelap sambil mengawasi celah pintu...",
						"You keep your grip on the Iron Pipe in the dark, watching the door crack..."
					)
				else:
					pov_caption.text = GameState.L(
						"Napasmu melambat... kelopak matamu terasa semakin berat...",
						"Your breathing slows... your eyelids grow heavy in the quiet dark..."
					)

			# Kurva 2x kedip mengantuk lalu terpejam rapat
			var p: float = clampf((lamp_pull_t - 0.25) / 2.35, 0.0, 1.0)
			if p < 0.28:
				eyelid_close = lerpf(0.14, 0.58, p / 0.28)
			elif p < 0.42:
				eyelid_close = lerpf(0.58, 0.24, (p - 0.28) / 0.14)
			elif p < 0.68:
				eyelid_close = lerpf(0.24, 0.80, (p - 0.42) / 0.26)
			elif p < 0.78:
				eyelid_close = lerpf(0.80, 0.56 if chosen_guard else 0.48, (p - 0.68) / 0.10)
			else:
				eyelid_close = lerpf(0.52, 1.0, (p - 0.78) / 0.22)

			if lamp_pull_t >= 2.85:
				var g := chosen_guard
				visible = false
				mode = "idle"
				sleep_chosen.emit(g)
				return
		queue_redraw()

	elif mode == "waking_up":
		anim_t += delta
		var p: float = clampf(anim_t / 1.95, 0.0, 1.0)
		if p < 0.35:
			eyelid_close = lerpf(1.0, 0.50, p / 0.35)
		elif p < 0.50:
			eyelid_close = lerpf(0.50, 0.68, (p - 0.35) / 0.15)
		else:
			eyelid_close = lerpf(0.68, 0.0, (p - 0.50) / 0.50)
		if anim_t >= 2.15:
			visible = false
			mode = "idle"
			wake_finished.emit()
			return
		queue_redraw()

func _draw() -> void:
	var w: float = 1280.0
	var h: float = 720.0
	var is_dawn: bool = (mode == "waking_up")

	# 1. Warna Dasar Langit-Langit Kamar 404 (POV menghadap ke atas)
	var base_ceil := Color(0.11, 0.09, 0.08, 1.0)
	if is_dawn:
		base_ceil = Color(0.20, 0.17, 0.14, 1.0)
	elif lamp_brightness <= 0.02:
		base_ceil = Color(0.03, 0.04, 0.07, 1.0)
	else:
		base_ceil = Color(0.05, 0.05, 0.06, 1.0).lerp(Color(0.19, 0.15, 0.11, 1.0), lamp_brightness)
	draw_rect(Rect2(0.0, 0.0, w, h), base_ceil, true)

	# 2. Bingkai Perspektif 4 Dinding Bertemu Langit-Langit
	var inner := Rect2(140.0, 72.0, 1000.0, 560.0)
	var wall_top_col := base_ceil.darkened(0.26)
	var wall_side_col := base_ceil.darkened(0.34)
	draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(inner.end.x, inner.position.y), Vector2(inner.position.x, inner.position.y)]), wall_top_col)
	draw_colored_polygon(PackedVector2Array([Vector2(0, h), Vector2(inner.position.x, inner.end.y), Vector2(inner.end.x, inner.end.y), Vector2(w, h)]), wall_top_col)
	draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(inner.position.x, inner.position.y), Vector2(inner.position.x, inner.end.y), Vector2(0, h)]), wall_side_col)
	draw_colored_polygon(PackedVector2Array([Vector2(w, 0), Vector2(w, h), Vector2(inner.end.x, inner.end.y), Vector2(inner.end.x, inner.position.y)]), wall_side_col)
	draw_rect(inner, Color(0.0, 0.0, 0.0, 0.35), false, 3.0)

	# Garis Sambungan Panel Beton & Pipa Plafon
	var seam_col := Color(0.0, 0.0, 0.0, 0.22)
	for sx in [340.0, 540.0, 740.0, 940.0]:
		draw_line(Vector2(sx, inner.position.y), Vector2(sx, inner.end.y), seam_col, 2.0)
	# Pipa besi tua melintang di pinggir plafon atas
	var pipe_col := base_ceil.lightened(0.08)
	draw_rect(Rect2(inner.position.x, inner.position.y + 34.0, inner.size.x, 16.0), pipe_col, true)
	draw_line(Vector2(inner.position.x, inner.position.y + 50.0), Vector2(inner.end.x, inner.position.y + 50.0), Color(0, 0, 0, 0.35), 2.0)

	# Retakan Plafon & Noda Lembab Kamar 404
	var crack_col := Color(0.02, 0.02, 0.03, 0.42)
	draw_circle(Vector2(310.0, 210.0), 48.0, Color(0.04, 0.05, 0.04, 0.16))
	draw_line(Vector2(275.0, 175.0), Vector2(325.0, 218.0), crack_col, 2.0)
	draw_line(Vector2(325.0, 218.0), Vector2(368.0, 206.0), crack_col, 1.5)
	draw_line(Vector2(325.0, 218.0), Vector2(342.0, 258.0), crack_col, 1.5)
	draw_line(Vector2(890.0, 440.0), Vector2(950.0, 478.0), crack_col, 2.0)
	draw_line(Vector2(950.0, 478.0), Vector2(990.0, 468.0), crack_col, 1.5)

	# Ventilasi Udara Plafon
	draw_rect(Rect2(880.0, 155.0, 96.0, 62.0), Color(0.04, 0.04, 0.05, 0.72), true)
	for vy in range(165, 212, 10):
		draw_line(Vector2(888.0, float(vy)), Vector2(968.0, float(vy)), Color(0.18, 0.18, 0.20, 0.45), 2.0)

	# 3. Sorot Bayangan Teralis Jendela (Cahaya Bulan Biru saat Lampu Mati / Cahaya Emas saat Fajar)
	if lamp_brightness < 0.65 or is_dawn:
		var moon_alpha: float = (0.24 if is_dawn else 0.17) * (1.0 - lamp_brightness * 0.8)
		var ray_col := Color(1.0, 0.82, 0.46, moon_alpha) if is_dawn else Color(0.38, 0.60, 0.95, moon_alpha)
		for b in range(4):
			var bx: float = 210.0 + float(b) * 105.0
			var poly := PackedVector2Array([
				Vector2(bx, inner.position.y + 40.0),
				Vector2(bx + 68.0, inner.position.y + 40.0),
				Vector2(bx + 210.0, inner.end.y - 30.0),
				Vector2(bx + 132.0, inner.end.y - 30.0)
			])
			draw_colored_polygon(poly, ray_col)

	# 4. Cahaya Hangat Lampu Gantung Tengah & Partikel Debu
	var swing_x: float = sin(cord_swing_t * 2.1) * (10.0 if lamp_pulled else 4.0) * exp(-lamp_pull_t * 0.6)
	var bulb_pos := Vector2(640.0 + swing_x, 285.0)
	if lamp_brightness > 0.01:
		draw_circle(bulb_pos, 340.0, Color(1.0, 0.84, 0.46, 0.07 * lamp_brightness))
		draw_circle(bulb_pos, 210.0, Color(1.0, 0.86, 0.52, 0.12 * lamp_brightness))
		draw_circle(bulb_pos, 96.0, Color(1.0, 0.92, 0.68, 0.24 * lamp_brightness))
		for dp in dust_pts:
			var dx: float = dp.x + sin(cord_swing_t * dp.z + dp.y) * 14.0
			var dy: float = dp.y + cos(cord_swing_t * dp.z * 0.8) * 9.0
			draw_circle(Vector2(dx, dy), 1.8, Color(1.0, 0.94, 0.76, 0.26 * lamp_brightness))

	# Fitting Kap Lampu & Bohlam (Dilihat dari Bawah)
	draw_circle(Vector2(640.0, 255.0), 18.0, Color(0.05, 0.05, 0.06, 0.9))
	draw_line(Vector2(640.0, 255.0), bulb_pos, Color(0.08, 0.08, 0.09, 0.95), 4.0)
	draw_circle(bulb_pos, 52.0, Color(0.10, 0.10, 0.12, 0.96))
	draw_circle(bulb_pos, 44.0, Color(0.18, 0.17, 0.16, 0.95))
	var bulb_col := Color(0.24, 0.25, 0.28, 0.9).lerp(Color(1.0, 0.95, 0.72, 1.0), lamp_brightness)
	draw_circle(bulb_pos, 21.0, bulb_col)

	# Tali Sakelar Tarik Lampu Gantung
	var pull_stretch: float = 18.0 * exp(-lamp_pull_t * 5.0) if lamp_pulled else 0.0
	var cord_end := bulb_pos + Vector2(26.0 + swing_x * 0.4, 74.0 + pull_stretch)
	draw_line(bulb_pos + Vector2(24.0, 12.0), cord_end, Color(0.72, 0.66, 0.54, 0.85), 2.0)
	draw_circle(cord_end, 6.0, Color(0.88, 0.76, 0.42, 0.95))

	# 5. Kelopak Mata Menutup & Membuka (Atas + Bawah Melengkung Natural)
	if eyelid_close > 0.005:
		var c: float = clampf(eyelid_close, 0.0, 1.0)
		var lid_col := Color(0.01, 0.01, 0.015, 1.0)
		var center_meet: float = h * 0.5 + 14.0
		var arch: float = (1.0 - c) * 110.0

		var top_pts := PackedVector2Array()
		top_pts.append(Vector2(0.0, 0.0))
		top_pts.append(Vector2(w, 0.0))
		var steps: int = 20
		for s in range(steps, -1, -1):
			var u: float = float(s) / float(steps)
			var px: float = u * w
			var curve: float = sin(PI * u) * arch
			var py: float = lerpf(0.0, center_meet + 8.0, c) - curve * (1.0 - c * 0.85)
			top_pts.append(Vector2(px, clampf(py, 0.0, h)))
		draw_colored_polygon(top_pts, lid_col)

		var bot_pts := PackedVector2Array()
		bot_pts.append(Vector2(0.0, h))
		for s in range(0, steps + 1):
			var u: float = float(s) / float(steps)
			var px: float = u * w
			var curve: float = sin(PI * u) * arch * 0.75
			var py: float = lerpf(h, center_meet - 8.0, c) + curve * (1.0 - c * 0.85)
			bot_pts.append(Vector2(px, clampf(py, 0.0, h)))
		bot_pts.append(Vector2(w, h))
		draw_colored_polygon(bot_pts, lid_col)

		# Vignette bulu mata / bayangan lembut tepi kelopak
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.0, 0.0, 0.0, c * c * 0.55), true)
