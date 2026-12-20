extends Control
## SleepPOVScene.gd
## Fase 1: Pilihan Istirahat Kasur + Cutscene First-Person POV Menatap Langit-Langit Kamar 404,
## Tarik Tali Lampu Gantung -> Kedip Padam -> Bayangan Bulan Jendela -> Kelopak Mata Menutup & Membuka Saat Fajar.

signal sleep_chosen(guard_mode: bool)
signal sleep_cancelled
signal midnight_startle_finished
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
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = Vector2(1280.0, 720.0)
	custom_minimum_size = Vector2(1280.0, 720.0)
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
	warn_lbl.position = Vector2(32.0, 62.0)
	warn_lbl.size = Vector2(716.0, 74.0)
	warn_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warn_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	warn_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	warn_lbl.add_theme_font_size_override("font_size", 14)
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
	var home_up := GameState.get_home_name().to_upper()
	var ch_pov: int = GameState.current_chapter
	if ch_pov == 4:
		title_lbl.text = GameState.L("⛺ ISTIRAHAT DI TENDA ATAP — PILIH MODE", "⛺ REST INSIDE ROOFTOP TENT — CHOOSE MODE")
	elif ch_pov == 2:
		title_lbl.text = GameState.L("🛏️ VELBED POS LOBI — PILIH MODE", "🛏️ LOBBY GUARD COT — CHOOSE MODE")
	elif ch_pov == 3:
		title_lbl.text = GameState.L("🛏️ MATRAS BASEMENT — PILIH MODE", "🛏️ BASEMENT MATTRESS — CHOOSE MODE")
	elif ch_pov >= 5:
		title_lbl.text = GameState.L("🛏️ VELBED KARANTINA — PILIH MODE", "🛏️ QUARANTINE COT — CHOOSE MODE")
	else:
		title_lbl.text = GameState.L("🛏️ ISTIRAHAT DI %s — PILIH MODE", "🛏️ REST AT %s — CHOOSE MODE") % home_up
	var cfg := GameState.get_chapter_config()
	var loc_s := str(cfg.get("location_en" if GameState.language == "en" else "location", home_up))
	var notes: Array[String] = []
	var early_pen: int = GameState.get_early_sleep_sanity_penalty()
	if early_pen > 0:
		warn_lbl.add_theme_color_override("font_color", Color(1.0, 0.50, 0.36, 1.0))
		notes.append(GameState.L(
			"⚠️ Masih ada %d/3 AP! Tidur cepat tanpa beraktivitas menguras mental (-%d%% Waras).",
			"⚠️ %d/3 AP unused! Sleeping early without acting causes cabin-fever stress (-%d%% Sanity)."
		) % [GameState.action_points, early_pen])
	elif not GameState.is_night_time and GameState.action_points == 1:
		warn_lbl.add_theme_color_override("font_color", Color(0.95, 0.84, 0.46, 1.0))
		notes.append(GameState.L(
			"🌇 Menjelang malam (Sisa 1 AP) — Aman beristirahat atau selesaikan 1 aksi terakhir.",
			"🌇 Evening (1 AP left) — Safe to rest now or spend your final action."
		))
	else:
		warn_lbl.add_theme_color_override("font_color", Color(0.88, 0.90, 0.96, 1.0))
		notes.append(GameState.L("🌙 Malam telah tiba di %s. Waktunya memejamkan mata.", "🌙 Night has fallen over %s. Time to rest your eyes.") % loc_s)
	if GameState.has_unresolved_room_event():
		notes.append(GameState.L("⚠️ Gangguan di Tab 3 Buku Catatan belum diselesaikan!", "⚠️ Unresolved Disturbance in Notebook Tab 3!"))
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
	var ch_sleep: int = GameState.current_chapter
	if ch_sleep == 4:
		pov_caption.text = GameState.L(
			"Kamu berbaring di dalam tenda Shelter Atap, menatap terpal basah hujan & lentera gantung...",
			"You lie inside the Rooftop Shelter tent, staring up at the rain-lashed tarp and hanging lantern..."
		)
	elif ch_sleep == 2:
		pov_caption.text = GameState.L(
			"Kamu merebahkan diri di velbed lipat Pos Lobi, menatap lampu neon panjang yang redup...",
			"You lie back on the Lobby Post cot, staring up at the flickering fluorescent tube..."
		)
	elif ch_sleep == 3:
		pov_caption.text = GameState.L(
			"Kamu berbaring di matras Ruang Pompa Basement, menatap lampu sangkar & jaringan pipa baja...",
			"You lie on the Basement utility bunk, gazing up at the cage bulb and overhead steel pipes..."
		)
	elif ch_sleep >= 5:
		pov_caption.text = GameState.L(
			"Kamu berbaring di velbed Pos Karantina, menatap lampu strip darurat di plafon baja...",
			"You lie on the Quarantine Post cot, staring up at the emergency strip light on steel plating..."
		)
	else:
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
	var ch: int = GameState.current_chapter
	if ch == 4:
		pov_caption.text = GameState.L(
			"*KLIK* — Lentera tenda padam... bunyi rintik hujan membasahi kanvas terpal di atas kepalamu.",
			"*CLICK* — The tent lantern goes out... steady raindrops patter across the canvas tarp overhead."
		)
	elif ch == 3:
		pov_caption.text = GameState.L(
			"*KLIK* — Lampu sangkar basement padam... pipa besi & kisi saluran atas memantulkan cahaya redup.",
			"*CLICK* — The basement cage lamp clicks off... steel pipes and the drain grate catch a dim glow."
		)
	elif ch == 2:
		pov_caption.text = GameState.L(
			"*KLIK* — Lampu neon lobi mati... bayangan jalanan menyapu kaca depan pos keamanan.",
			"*CLICK* — Lobby lights cut out... street shadows sweep past the front security glass."
		)
	elif ch >= 5:
		pov_caption.text = GameState.L(
			"*KLIK* — Lampu bunker karantina padam... tinggal kedip redup lampu siaga di langit-langit baja.",
			"*CLICK* — Quarantine strip dims out... only faint red alert beacons pulse across the steel ceiling."
		)
	else:
		pov_caption.text = GameState.L(
			"*KLIK* — Lampu meredup padam... bayangan cahaya bulan menyapu langit-langit kamar.",
			"*CLICK* — The bulb flickers out... cold moonlight bars sweep across the ceiling."
		)

func play_midnight_startle(is_heavy: bool = false) -> void:
	mode = "midnight_startle"
	anim_t = 0.0
	lamp_pulled = true
	lamp_brightness = 0.0
	eyelid_close = 0.92
	choice_card.visible = false
	btn_pull_cord.visible = false
	visible = true
	if is_heavy:
		pov_caption.text = GameState.L(
			"💥 (( BRUAK!! )) Suara hantaman keras di luar membangunkanmu dari tidur!",
			"💥 (( BAM!! )) A violent slam outside jolts you awake in the dark!"
		)
	else:
		pov_caption.text = GameState.L(
			"🚪 (( TOK... TOK... )) Ketukan di luar membangunkanmu di tengah malam...",
			"🚪 (( KNOCK... KNOCK... )) Faint knocking outside wakes you in the middle of the night..."
		)
	SynthAudio.play(sfx_player, "bed_creak", GameState.sfx_volume * 0.72)
	queue_redraw()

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
	var ch_w: int = GameState.current_chapter
	if ch_w == 4:
		pov_caption.text = GameState.L(
			"☀️ Cahaya fajar menembus kain terpal tenda Shelter Atap... (DAY %d)",
			"☀️ Morning sun glows through the Rooftop Shelter tent tarp... (DAY %d)"
		) % day_num
	elif ch_w == 3:
		pov_caption.text = GameState.L(
			"☀️ Seberkas cahaya pagi menembus kisi saluran udara menuju Pos Basement... (DAY %d)",
			"☀️ A faint shaft of morning light filters through the drain grate into Basement Post... (DAY %d)"
		) % day_num
	elif ch_w == 2:
		pov_caption.text = GameState.L(
			"☀️ Sinar fajar menyinari kaca depan Pos Lobi... (DAY %d)",
			"☀️ Morning daylight filters across the Ground Lobby front glass... (DAY %d)"
		) % day_num
	elif ch_w >= 5:
		pov_caption.text = GameState.L(
			"☀️ Pergantian fajar di Pos Karantina Militer... (DAY %d)",
			"☀️ Dawn breaks over the Military Quarantine Post... (DAY %d)"
		) % day_num
	else:
		pov_caption.text = GameState.adapt_text_for_chapter(GameState.L(
			"☀️ Sinar fajar menembus teralis jendela Kamar 404... (DAY %d)",
			"☀️ Morning light filters through Room 404's barred window... (DAY %d)"
		)) % day_num
	SynthAudio.play(sfx_player, "breath_slow", GameState.sfx_volume * 0.75)
	queue_redraw()

func _finish_midnight_startle() -> void:
	visible = false
	mode = "idle"
	midnight_startle_finished.emit()

func _finish_wake_up() -> void:
	visible = false
	mode = "idle"
	wake_finished.emit()

func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if mode == "midnight_startle" and anim_t >= 0.30:
				_finish_midnight_startle()
			elif mode == "waking_up" and anim_t >= 0.45:
				_finish_wake_up()
			accept_event()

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
			elif mode == "midnight_startle" and anim_t >= 0.30 and (k.keycode == KEY_SPACE or k.keycode == KEY_ENTER):
				_finish_midnight_startle()
			elif mode == "waking_up" and anim_t >= 0.45 and (k.keycode == KEY_SPACE or k.keycode == KEY_ENTER):
				_finish_wake_up()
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

	elif mode == "midnight_startle":
		anim_t += delta
		var p_m: float = clampf(anim_t / 1.05, 0.0, 1.0)
		eyelid_close = lerpf(0.92, 0.34, minf(1.0, p_m * 1.4))
		if anim_t >= 1.15:
			_finish_midnight_startle()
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
			_finish_wake_up()
			return
		queue_redraw()

func _draw() -> void:
	var w: float = 1280.0
	var h: float = 720.0
	var is_dawn: bool = (mode == "waking_up")

	# 1. Warna Dasar Langit-Langit Sesuai Chapter (POV menghadap ke atas)
	var ch: int = GameState.current_chapter
	var ch_ceil_cols: Array[Color] = [Color(0.11, 0.09, 0.08), Color(0.11, 0.09, 0.08), Color(0.08, 0.11, 0.16), Color(0.07, 0.11, 0.08), Color(0.10, 0.14, 0.11), Color(0.11, 0.09, 0.11)]
	var ch_ceil_tint: Color = ch_ceil_cols[clampi(ch, 1, 5)]
	var base_ceil: Color = ch_ceil_tint
	if is_dawn:
		base_ceil = ch_ceil_tint.lightened(0.14)
	elif lamp_brightness <= 0.02:
		base_ceil = Color(0.03, 0.04, 0.07, 1.0)
	else:
		base_ceil = Color(0.04, 0.05, 0.06, 1.0).lerp(ch_ceil_tint.lightened(0.10), lamp_brightness)
	draw_rect(Rect2(0.0, 0.0, w, h), base_ceil, true)

	# 2. Bingkai Perspektif & Langit-Langit Khas Tiap Chapter (BUKAN Kamar 404 di semua chapter!)
	var inner := Rect2(140.0, 72.0, 1000.0, 560.0)
	if ch == 4:
		# CHAPTER 4 ATAP: Dinding kain terpal Tenda Dome melengkung menghadap langit, tanpa pipa/retakan/teralis!
		var tarp_dark := base_ceil.darkened(0.28)
		var tarp_mid := Color(0.16, 0.24, 0.17, 1.0).lerp(Color(0.32, 0.36, 0.22, 1.0), lamp_brightness * 0.65)
		if is_dawn:
			tarp_mid = Color(0.32, 0.34, 0.20, 1.0)
		draw_rect(Rect2(0.0, 0.0, w, h), tarp_dark, true)
		draw_colored_polygon(PackedVector2Array([
			Vector2(80.0, 48.0), Vector2(1200.0, 48.0), Vector2(1140.0, 640.0), Vector2(140.0, 640.0)
		]), tarp_mid)
		draw_rect(Rect2(80.0, 48.0, 1120.0, 592.0), Color(0.06, 0.09, 0.07, 0.55), false, 4.0)
		# Kilau cahaya fajar/petir luar menerpa celah ritsleting pintu tenda di sisi bawah
		if is_dawn or lamp_brightness < 0.65:
			var glow_c := Color(1.0, 0.84, 0.44, 0.22) if is_dawn else Color(0.42, 0.64, 0.96, 0.16 * (1.0 - lamp_brightness * 0.7))
			draw_colored_polygon(PackedVector2Array([
				Vector2(622.0, 640.0), Vector2(658.0, 640.0), Vector2(720.0, 720.0), Vector2(560.0, 720.0)
			]), glow_c)
	elif ch == 3:
		# CHAPTER 3 BASEMENT: Pipa besar berlapis baut & uap lembab hijau, kisi saluran atas (tanpa jendela apartemen!)
		var wall_top_col := base_ceil.darkened(0.28)
		var wall_side_col := base_ceil.darkened(0.36)
		draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(inner.end.x, inner.position.y), Vector2(inner.position.x, inner.position.y)]), wall_top_col)
		draw_colored_polygon(PackedVector2Array([Vector2(0, h), Vector2(inner.position.x, inner.end.y), Vector2(inner.end.x, inner.end.y), Vector2(w, h)]), wall_top_col)
		draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(inner.position.x, inner.position.y), Vector2(inner.position.x, inner.end.y), Vector2(0, h)]), wall_side_col)
		draw_colored_polygon(PackedVector2Array([Vector2(w, 0), Vector2(w, h), Vector2(inner.end.x, inner.end.y), Vector2(inner.end.x, inner.position.y)]), wall_side_col)
		draw_rect(Rect2(inner.position.x, inner.position.y + 30.0, inner.size.x, 26.0), Color(0.18, 0.25, 0.20, 0.95), true)
		draw_rect(Rect2(inner.position.x, inner.end.y - 56.0, inner.size.x, 22.0), Color(0.16, 0.22, 0.18, 0.95), true)
		# Kisi drainase jalanan di pojok atas kiri (sumber cahaya fajar basement)
		draw_rect(Rect2(200.0, 124.0, 160.0, 96.0), Color(0.03, 0.05, 0.04, 0.92), true)
		for vy in range(136, 214, 16):
			draw_line(Vector2(208.0, float(vy)), Vector2(352.0, float(vy)), Color(0.20, 0.28, 0.22, 0.9), 4.0)
		if is_dawn or lamp_brightness < 0.65:
			var d_col := Color(0.85, 0.92, 0.68, 0.16) if is_dawn else Color(0.26, 0.68, 0.42, 0.14)
			draw_colored_polygon(PackedVector2Array([Vector2(200.0, 220.0), Vector2(360.0, 220.0), Vector2(460.0, 480.0), Vector2(180.0, 480.0)]), d_col)
	elif ch == 2 or ch >= 5:
		# CHAPTER 2 LOBI (Ubin Plafon & Sorot Kaca Lebar) | CHAPTER 5 KARANTINA (Pelat Baja & Strip Hazard)
		var wall_top_col := base_ceil.darkened(0.24)
		var wall_side_col := base_ceil.darkened(0.32)
		draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(inner.end.x, inner.position.y), Vector2(inner.position.x, inner.position.y)]), wall_top_col)
		draw_colored_polygon(PackedVector2Array([Vector2(0, h), Vector2(inner.position.x, inner.end.y), Vector2(inner.end.x, inner.end.y), Vector2(w, h)]), wall_top_col)
		draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(inner.position.x, inner.position.y), Vector2(inner.position.x, inner.end.y), Vector2(0, h)]), wall_side_col)
		draw_colored_polygon(PackedVector2Array([Vector2(w, 0), Vector2(w, h), Vector2(inner.end.x, inner.end.y), Vector2(inner.end.x, inner.position.y)]), wall_side_col)
		var grid_col := Color(0.0, 0.0, 0.0, 0.28)
		for gx in [340.0, 540.0, 740.0, 940.0]:
			draw_line(Vector2(gx, inner.position.y), Vector2(gx, inner.end.y), grid_col, 2.0)
		for gy in [212.0, 352.0, 492.0]:
			draw_line(Vector2(inner.position.x, gy), Vector2(inner.end.x, gy), grid_col, 2.0)
		if ch >= 5:
			# Pelat baja karantina + lampu siaga merah halus
			draw_rect(Rect2(inner.position.x, inner.position.y, inner.size.x, 14.0), Color(0.76, 0.58, 0.14, 0.55), true)
			if lamp_brightness < 0.65:
				var red_a: float = 0.08 + 0.08 * absf(sin(cord_swing_t * 3.2))
				draw_circle(Vector2(220.0, 140.0), 90.0, Color(1.0, 0.18, 0.18, red_a))
		elif lamp_brightness < 0.65 or is_dawn:
			var ray_a: float = (0.20 if is_dawn else 0.14) * (1.0 - lamp_brightness * 0.8)
			var l_ray := Color(1.0, 0.84, 0.48, ray_a) if is_dawn else Color(0.45, 0.68, 1.0, ray_a)
			draw_colored_polygon(PackedVector2Array([Vector2(190.0, 110.0), Vector2(490.0, 110.0), Vector2(610.0, 580.0), Vector2(260.0, 580.0)]), l_ray)
	else:
		# CHAPTER 1: Kamar 404 Plafon Beton Retak + Pipa + Ventilasi + Bayangan 4 Teralis Jendela
		var wall_top_col := base_ceil.darkened(0.26)
		var wall_side_col := base_ceil.darkened(0.34)
		draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(inner.end.x, inner.position.y), Vector2(inner.position.x, inner.position.y)]), wall_top_col)
		draw_colored_polygon(PackedVector2Array([Vector2(0, h), Vector2(inner.position.x, inner.end.y), Vector2(inner.end.x, inner.end.y), Vector2(w, h)]), wall_top_col)
		draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(inner.position.x, inner.position.y), Vector2(inner.position.x, inner.end.y), Vector2(0, h)]), wall_side_col)
		draw_colored_polygon(PackedVector2Array([Vector2(w, 0), Vector2(w, h), Vector2(inner.end.x, inner.end.y), Vector2(inner.end.x, inner.position.y)]), wall_side_col)
		draw_rect(inner, Color(0.0, 0.0, 0.0, 0.35), false, 3.0)

		var seam_col := Color(0.0, 0.0, 0.0, 0.22)
		for sx in [340.0, 540.0, 740.0, 940.0]:
			draw_line(Vector2(sx, inner.position.y), Vector2(sx, inner.end.y), seam_col, 2.0)
		var pipe_col := base_ceil.lightened(0.08)
		draw_rect(Rect2(inner.position.x, inner.position.y + 34.0, inner.size.x, 16.0), pipe_col, true)
		draw_line(Vector2(inner.position.x, inner.position.y + 50.0), Vector2(inner.end.x, inner.position.y + 50.0), Color(0, 0, 0, 0.35), 2.0)

		var crack_col := Color(0.02, 0.02, 0.03, 0.42)
		draw_circle(Vector2(310.0, 210.0), 48.0, Color(0.04, 0.05, 0.04, 0.16))
		draw_line(Vector2(275.0, 175.0), Vector2(325.0, 218.0), crack_col, 2.0)
		draw_line(Vector2(325.0, 218.0), Vector2(368.0, 206.0), crack_col, 1.5)
		draw_line(Vector2(325.0, 218.0), Vector2(342.0, 258.0), crack_col, 1.5)
		draw_line(Vector2(890.0, 440.0), Vector2(950.0, 478.0), crack_col, 2.0)
		draw_line(Vector2(950.0, 478.0), Vector2(990.0, 468.0), crack_col, 1.5)

		draw_rect(Rect2(880.0, 155.0, 96.0, 62.0), Color(0.04, 0.04, 0.05, 0.72), true)
		for vy in range(165, 212, 10):
			draw_line(Vector2(888.0, float(vy)), Vector2(968.0, float(vy)), Color(0.18, 0.18, 0.20, 0.45), 2.0)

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

	# Fitting Kap Lampu & Bohlam Sesuai Chapter (Dilihat dari Bawah)
	if ch == 2 or ch == 5:
		draw_rect(Rect2(540.0, 273.0, 200.0, 24.0), Color(0.16, 0.18, 0.22, 1.0), true)
		var bar_c := Color(0.26, 0.30, 0.34, 0.9).lerp(Color(0.88, 0.96, 1.0, 1.0) if ch == 2 else Color(1.0, 0.42, 0.40, 1.0), lamp_brightness)
		draw_rect(Rect2(552.0, 279.0, 176.0, 12.0), bar_c, true)
	elif ch == 4:
		# Jahitan atap terpal tenda bertemu di lentera tengah
		draw_line(Vector2(140.0, 72.0), bulb_pos, Color(0.08, 0.12, 0.09, 0.75), 4.0)
		draw_line(Vector2(1140.0, 72.0), bulb_pos, Color(0.08, 0.12, 0.09, 0.75), 4.0)
		draw_line(Vector2(140.0, 632.0), bulb_pos, Color(0.08, 0.12, 0.09, 0.75), 4.0)
		draw_line(Vector2(1140.0, 632.0), bulb_pos, Color(0.08, 0.12, 0.09, 0.75), 4.0)
		draw_circle(bulb_pos, 38.0, Color(0.18, 0.26, 0.18, 0.96))
		var tent_bc := Color(0.24, 0.25, 0.28, 0.9).lerp(Color(1.0, 0.86, 0.48, 1.0), lamp_brightness)
		draw_circle(bulb_pos, 19.0, tent_bc)
	else:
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
