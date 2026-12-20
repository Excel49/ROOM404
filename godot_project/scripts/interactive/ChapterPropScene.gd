extends Control
## ChapterPropScene.gd
## Konsol & Mekanisme Interaktif Properti Khas Chapter 3, 4, & 5:
## - Chapter 3 ("boiler"): Putar roda katup merah untuk melepas uap berlebih hingga jarum PSI masuk zona hijau (+4% Barikade)
## - Chapter 4 ("radar"): Kalibrasi arah antena menara hingga mengunci azimuth sinyal evakuasi (2x lebar Tuner Radio + +10% Waras radio)
## - Chapter 5 ("biosensor"): Pindai spektrum biohazard 3 sektor (Q1/Q3/Q5) untuk menstabilkan segel karantina (+5% Barikade)

signal prop_closed(report_msg: String)

const SynthAudio = preload("res://scripts/interactive/SynthAudio.gd")

const CARD_RECT := Rect2(190.0, 62.0, 900.0, 596.0)
const VIEW_RECT := Rect2(220.0, 146.0, 536.0, 390.0)
const INFO_RECT := Rect2(772.0, 146.0, 290.0, 198.0)

var sfx_player: AudioStreamPlayer = null

var title_lbl: Label = null
var sub_lbl: Label = null
var status_lbl: Label = null
var btn_step_left: Button = null
var btn_step_right: Button = null
var btn_primary: Button = null
var btn_close: Button = null

var active_ch: int = 3
var anim_t: float = 0.0
var is_holding_action: bool = false
var action_done: bool = false
var last_report: String = ""

# Ch.3 Boiler state
var boiler_psi: float = 112.0
var valve_angle: float = 0.0
var steam_cd: float = 0.0
var steam_puffs: Array[Dictionary] = []

# Ch.4 Radar state
var dish_deg: float = 42.0
var target_deg: float = 145.0

# Ch.5 Bio-Sensor state
var bio_sectors_scanned: Array[bool] = [false, false, false]
var bio_pulse_t: float = 0.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = Vector2(1280.0, 720.0)
	custom_minimum_size = Vector2(1280.0, 720.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	sfx_player = AudioStreamPlayer.new()
	add_child(sfx_player)
	_build_ui()

func _exit_tree() -> void:
	if sfx_player != null:
		sfx_player.stop()
		sfx_player.stream = null

func _make_btn_style(bg: Color, border: Color, rad: int = 6) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(2)
	st.set_corner_radius_all(rad)
	st.content_margin_left = 8.0
	st.content_margin_right = 8.0
	st.content_margin_top = 4.0
	st.content_margin_bottom = 4.0
	return st

func _build_ui() -> void:
	title_lbl = Label.new()
	title_lbl.position = Vector2(220.0, 70.0)
	title_lbl.size = Vector2(842.0, 34.0)
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.clip_text = true
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_lbl.add_theme_font_size_override("font_size", 21)
	title_lbl.add_theme_color_override("font_color", Color(0.98, 0.86, 0.36, 1.0))
	add_child(title_lbl)

	sub_lbl = Label.new()
	sub_lbl.position = Vector2(220.0, 104.0)
	sub_lbl.size = Vector2(842.0, 34.0)
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_lbl.add_theme_font_size_override("font_size", 13)
	sub_lbl.add_theme_color_override("font_color", Color(0.86, 0.90, 0.92, 0.95))
	add_child(sub_lbl)

	status_lbl = Label.new()
	status_lbl.position = Vector2(784.0, 156.0)
	status_lbl.size = Vector2(266.0, 178.0)
	status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_lbl.add_theme_font_size_override("font_size", 13)
	status_lbl.add_theme_color_override("font_color", Color(0.92, 0.95, 0.90, 1.0))
	add_child(status_lbl)

	btn_step_left = Button.new()
	btn_step_left.position = Vector2(772.0, 356.0)
	btn_step_left.size = Vector2(140.0, 44.0)
	btn_step_left.focus_mode = Control.FOCUS_NONE
	btn_step_left.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_step_left.add_theme_font_size_override("font_size", 13)
	btn_step_left.pressed.connect(func(): _on_step_btn(-1))
	add_child(btn_step_left)

	btn_step_right = Button.new()
	btn_step_right.position = Vector2(922.0, 356.0)
	btn_step_right.size = Vector2(140.0, 44.0)
	btn_step_right.focus_mode = Control.FOCUS_NONE
	btn_step_right.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_step_right.add_theme_font_size_override("font_size", 13)
	btn_step_right.pressed.connect(func(): _on_step_btn(1))
	add_child(btn_step_right)

	btn_primary = Button.new()
	btn_primary.position = Vector2(772.0, 412.0)
	btn_primary.size = Vector2(290.0, 66.0)
	btn_primary.focus_mode = Control.FOCUS_NONE
	btn_primary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn_primary.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_primary.add_theme_font_size_override("font_size", 14)
	btn_primary.button_down.connect(_on_primary_down)
	btn_primary.button_up.connect(_on_primary_up)
	btn_primary.pressed.connect(_on_primary_pressed)
	add_child(btn_primary)

	btn_close = Button.new()
	btn_close.position = Vector2(772.0, 490.0)
	btn_close.size = Vector2(290.0, 50.0)
	btn_close.focus_mode = Control.FOCUS_NONE
	btn_close.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_close.add_theme_font_size_override("font_size", 14)
	btn_close.add_theme_stylebox_override("normal", _make_btn_style(Color(0.42, 0.12, 0.12, 0.96), Color(0.96, 0.42, 0.42, 0.95)))
	btn_close.add_theme_stylebox_override("hover", _make_btn_style(Color(0.58, 0.16, 0.16, 1.0), Color(1.0, 0.60, 0.60, 1.0)))
	btn_close.pressed.connect(_on_close_pressed)
	add_child(btn_close)

func open_prop(ch_num: int) -> void:
	active_ch = clampi(ch_num, 3, 5)
	is_holding_action = false
	last_report = ""
	steam_puffs.clear()
	action_done = GameState.chapter_prop_used_today or (active_ch == 4 and GameState.radar_calibrated_today)
	if active_ch == 3:
		boiler_psi = 54.0 if action_done else 114.0
		valve_angle = 0.0
	elif active_ch == 4:
		target_deg = 210.0
		dish_deg = target_deg if action_done else 42.0
	else:
		bio_sectors_scanned = [action_done, action_done, action_done]
		bio_pulse_t = 0.0
	visible = true
	SynthAudio.play(sfx_player, "steam_hiss" if active_ch == 3 else ("radio_static" if active_ch == 4 else "keycard_beep"), GameState.sfx_volume * 0.68)
	refresh_labels()
	queue_redraw()

func _on_step_btn(dir: int) -> void:
	if active_ch == 3:
		_vent_boiler_step(12.0)
	elif active_ch == 4:
		dish_deg = fmod(dish_deg + float(dir) * 18.0 + 360.0, 360.0)
		SynthAudio.play(sfx_player, "radio_static", GameState.sfx_volume * 0.35, 0.95, 1.08)
		_check_radar_alignment(false)
	else:
		var idx: int = clampi(0 if dir < 0 else 2, 0, 2)
		_scan_bio_sector(idx)
	refresh_labels()
	queue_redraw()

func _on_primary_down() -> void:
	if active_ch == 3 and not action_done:
		is_holding_action = true

func _on_primary_up() -> void:
	is_holding_action = false

func _on_primary_pressed() -> void:
	if active_ch == 3:
		_vent_boiler_step(16.0)
	elif active_ch == 4:
		_check_radar_alignment(true)
	else:
		var next_idx: int = -1
		for i in range(3):
			if not bio_sectors_scanned[i]:
				next_idx = i
				break
		if next_idx >= 0:
			_scan_bio_sector(next_idx)
		else:
			_complete_prop_reward()

func _vent_boiler_step(psi_drop: float) -> void:
	if action_done and boiler_psi <= 62.0:
		_complete_prop_reward()
		return
	boiler_psi = maxf(48.0, boiler_psi - psi_drop)
	valve_angle += 0.65
	SynthAudio.play(sfx_player, "steam_hiss", GameState.sfx_volume * 0.7)
	for _s in range(5):
		steam_puffs.append({
			"pos": VIEW_RECT.get_center() + Vector2(randf_range(-18.0, 18.0), -64.0),
			"vel": Vector2(randf_range(-35.0, 35.0), randf_range(-85.0, -45.0)),
			"t": 0.65
		})
	if boiler_psi <= 65.0:
		_complete_prop_reward()
	refresh_labels()
	queue_redraw()

func _check_radar_alignment(force_lock: bool) -> void:
	var diff: float = absf(fmod(dish_deg - target_deg + 540.0, 360.0) - 180.0)
	if diff <= 16.0:
		dish_deg = target_deg
		_complete_prop_reward()
	elif force_lock:
		# Arahkan mendekat 1 langkah + beri audio miss
		dish_deg = fmod(dish_deg + 24.0, 360.0)
		SynthAudio.play(sfx_player, "hammer_miss", GameState.sfx_volume * 0.65)
	refresh_labels()
	queue_redraw()

func _scan_bio_sector(idx: int) -> void:
	if idx < 0 or idx >= 3:
		return
	bio_sectors_scanned[idx] = true
	bio_pulse_t = 0.85
	SynthAudio.play(sfx_player, "keycard_beep", GameState.sfx_volume * 0.78, 0.96, 1.12)
	if bio_sectors_scanned[0] and bio_sectors_scanned[1] and bio_sectors_scanned[2]:
		_complete_prop_reward()
	refresh_labels()
	queue_redraw()

func _complete_prop_reward() -> void:
	var was_done := action_done
	action_done = true
	is_holding_action = false
	var res: Dictionary = GameState.complete_chapter_prop_interaction(active_ch)
	var first_t: bool = bool(res.get("first_today", false))
	if not was_done or first_t:
		SynthAudio.play(sfx_player, "powerup_8bit", GameState.sfx_volume * 0.85)
	if active_ch == 3:
		var filt_txt := GameState.L("Filter Ventilasi AKTIF!", "Vent Filter ACTIVE!") if bool(GameState.crafted_upgrades.get("vent_filter", false)) else GameState.L("Rakit Filter Ventilasi agar aman dari gas.", "Craft a Vent Filter against fumes.")
		last_report = GameState.L("⚙️ [Boiler] Tekanan uap aman! Palka Basement kini %d%%. %s", "⚙️ [Boiler] Steam vented! Hatch integrity now %d%%. %s") % [GameState.barricade, filt_txt]
	elif active_ch == 4:
		var roof_st := GameState.L("Sinyal helikopter SIAP dipancarkan lewat Radio!", "Chopper signal READY on Radio!") if GameState.stage >= 5 else GameState.L("Helikopter masuk radar mulai Day 5!", "Chopper enters radar Day 5+!")
		last_report = GameState.L("🗼 [Radar Atap Terkalibrasi] %s (Day %d) — Toleransi tuner Radio 2x lebih lebar & +10%% Waras hari ini!", "🗼 [Roof Radar Calibrated] %s (Day %d) — Radio tuner lock window 2x wider & +10%% extra Sanity today!") % [roof_st, GameState.day]
	else:
		var vac_ok := bool(GameState.quest_flags.get("has_vaccine_case", false))
		last_report = GameState.L("🧬 [Bio-Sensor Karantina] Segel +%d%%! Koper Vaksin %s!", "🧬 [Bio-Sensor] Perimeter sealed at %d%%! Vaccine Case %s!") % [GameState.barricade, GameState.L("SUDAH DIAMANKAN", "SECURED") if vac_ok else GameState.L("terdeteksi di %s", "detected inside %s") % GameState.get_slot_name("405")]

func _on_close_pressed() -> void:
	is_holding_action = false
	SynthAudio.play(sfx_player, "light_click", GameState.sfx_volume)
	visible = false
	prop_closed.emit(last_report)

func refresh_labels() -> void:
	if title_lbl == null:
		return
	btn_close.text = GameState.L("✖ TUTUP TERMINAL", "✖ CLOSE TERMINAL")
	var off_st := _make_btn_style(Color(0.10, 0.13, 0.18, 0.95), Color(0.32, 0.40, 0.50, 0.85))
	if active_ch == 3:
		title_lbl.text = GameState.L("⚙️ KONTROL BOILER & KATUP UAP BASEMENT", "⚙️ BASEMENT BOILER & STEAM VALVE CONTROL")
		sub_lbl.text = GameState.L("Putar & tahan katup merah untuk menurunkan tekanan uap pipa ke Zona Hijau (45–65 PSI).", "Turn & hold the red valve to bleed pipe steam into the Green Safe Zone (45–65 PSI).")
		btn_step_left.visible = true
		btn_step_right.visible = true
		btn_step_left.text = GameState.L("🔧 PUTAR PELAN", "🔧 BLEED VALVE")
		btn_step_right.text = GameState.L("💨 BUKA PENUH", "💨 VENT HARD")
		var f_st := GameState.L("✓ Filter Ventilasi Aktif", "✓ Vent Filter Active") if bool(GameState.crafted_upgrades.get("vent_filter", false)) else GameState.L("○ Filter Ventilasi Belum Ada", "○ No Vent Filter Crafted")
		status_lbl.text = GameState.L(
			"Tekanan Saat Ini: %d PSI\nTarget Aman: 45 – 65 PSI\nSegel Palka: %d%%\n%s\n\n%s",
			"Current Pressure: %d PSI\nSafe Target: 45 – 65 PSI\nHatch Seal: %d%%\n%s\n\n%s"
		) % [int(round(boiler_psi)), GameState.barricade, f_st, last_report if not last_report.is_empty() else GameState.L("Buang uap berlebih untuk +4% Barikade & +2% Waras!", "Vent excess pressure for +4% Barricade & +2% Sanity!")]
		btn_primary.text = GameState.L("✓ TEKANAN AMAN" if action_done else "⚙️ TAHAN / KLIK BUANG UAP [SPASI]", "✓ PRESSURE SAFE" if action_done else "⚙️ HOLD / CLICK VENT STEAM [SPACE]")
		btn_primary.add_theme_stylebox_override("normal", _make_btn_style(Color(0.14, 0.38, 0.22, 0.98) if action_done else Color(0.18, 0.36, 0.26, 0.98), Color(0.45, 0.96, 0.62, 0.95)))
	elif active_ch == 4:
		title_lbl.text = GameState.L("🗼 KALIBRASI ANTENA & RADAR ATAP", "🗼 ROOFTOP ANTENNA & RADAR CALIBRATION")
		sub_lbl.text = GameState.L("Putar arah parabola atap hingga mengunci suar sinyal evakuasi (%d°).", "Rotate the rooftop dish azimuth until it locks onto the evac beacon (%d°).") % int(target_deg)
		btn_step_left.visible = true
		btn_step_right.visible = true
		btn_step_left.text = GameState.L("◀ PUTAR KIRI", "◀ TURN LEFT")
		btn_step_right.text = GameState.L("PUTAR KANAN ▶", "TURN RIGHT ▶")
		var diff: int = int(round(absf(fmod(dish_deg - target_deg + 540.0, 360.0) - 180.0)))
		var chp_st: String = GameState.L("Helikopter siap dipanggil Day 5+!", "Chopper enters range Day 5+!") if GameState.stage < 5 else GameState.L("✓ Jalur Helikopter AKTIF!", "✓ Chopper Corridor LIVE!")
		status_lbl.text = GameState.L(
			"Arah Parabola: %d°\nSuar Sinyal: %d° (Selisih %d°)\n%s\n\n%s",
			"Dish Azimuth: %d°\nTarget Beacon: %d° (Offset %d°)\n%s\n\n%s"
		) % [int(round(dish_deg)), int(target_deg), diff, chp_st, last_report if not last_report.is_empty() else GameState.L("Kunci arah sinyal agar Tuner Radio 2x lebih mudah & +10% Waras!", "Lock the dish to double Radio Tuner lock window & add +10% Sanity!")]
		btn_primary.text = GameState.L("✓ RADAR TERKALIBRASI" if action_done else "📡 KUNCI ARAH SINYAL [SPASI]", "✓ RADAR CALIBRATED" if action_done else "📡 LOCK BEACON SIGNAL [SPACE]")
		btn_primary.add_theme_stylebox_override("normal", _make_btn_style(Color(0.14, 0.34, 0.44, 0.98), Color(0.45, 0.86, 1.0, 0.98)))
	else:
		title_lbl.text = GameState.L("🧬 TERMINAL BIO-SENSOR ZONA KARANTINA", "🧬 QUARANTINE BIO-SENSOR DIAGNOSTIC TERMINAL")
		sub_lbl.text = GameState.L("Klik 3 titik sektor (Q1, Q3, Q5) atau tekan Pindai Spektrum untuk menguji segel & melacak Koper Vaksin.", "Click the 3 sector nodes (Q1, Q3, Q5) or Scan Spectrum to reinforce perimeter seal & locate Vaccine Case.")
		btn_step_left.visible = false
		btn_step_right.visible = false
		var done_cnt: int = (1 if bio_sectors_scanned[0] else 0) + (1 if bio_sectors_scanned[1] else 0) + (1 if bio_sectors_scanned[2] else 0)
		var kc_st := GameState.L("✓ Kartu Q5 Terbawa", "✓ Q5 Keycard Held") if bool(GameState.quest_flags.get("has_keycard_405", false)) else GameState.L("○ Kartu Q5 ada di Tenda Q1", "○ Q5 Keycard at Med Tent Q1")
		var vc_st := GameState.L("✓ Koper Vaksin Diamankan!", "✓ Vaccine Case Secured!") if bool(GameState.quest_flags.get("has_vaccine_case", false)) else GameState.L("○ Koper Vaksin terdeteksi di Q5", "○ Vaccine Case detected at Q5")
		status_lbl.text = GameState.L(
			"Pemindaian Sektor: %d/3\nIntegritas Segel: %d%%\n%s\n%s\n\n%s",
			"Sector Sweep: %d/3\nPerimeter Seal: %d%%\n%s\n%s\n\n%s"
		) % [done_cnt, GameState.barricade, kc_st, vc_st, last_report if not last_report.is_empty() else GameState.L("Selesaikan pemindaian untuk +5% Barikade & +2% Waras!", "Complete sweep for +5% Barricade & +2% Sanity!")]
		btn_primary.text = GameState.L("✓ PEMINDAIAN LENGKAP" if action_done else "🧬 PINDAI SEKTOR BERIKUTNYA [SPASI]", "✓ SWEEP COMPLETE" if action_done else "🧬 SCAN NEXT SECTOR [SPACE]")
		btn_primary.add_theme_stylebox_override("normal", _make_btn_style(Color(0.38, 0.14, 0.18, 0.98) if not action_done else Color(0.14, 0.38, 0.24, 0.98), Color(0.98, 0.45, 0.45, 0.95) if not action_done else Color(0.45, 0.96, 0.62, 0.95)))
	for ob in [btn_step_left, btn_step_right]:
		ob.add_theme_stylebox_override("normal", off_st)
		ob.add_theme_stylebox_override("hover", _make_btn_style(Color(0.16, 0.22, 0.30, 0.98), Color(0.48, 0.72, 0.92, 0.95)))

func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and VIEW_RECT.has_point(mb.position):
			if active_ch == 3:
				_vent_boiler_step(16.0)
			elif active_ch == 4:
				var c := VIEW_RECT.get_center()
				var ang: float = rad_to_deg((mb.position - c).angle()) + 90.0
				dish_deg = fmod(ang + 360.0, 360.0)
				SynthAudio.play(sfx_player, "radio_static", GameState.sfx_volume * 0.35)
				_check_radar_alignment(false)
			else:
				var rel_x: float = (mb.position.x - VIEW_RECT.position.x) / VIEW_RECT.size.x
				var s_i: int = 0 if rel_x < 0.34 else (1 if rel_x < 0.67 else 2)
				_scan_bio_sector(s_i)
			accept_event()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo:
			if k.keycode == KEY_ESCAPE:
				_on_close_pressed()
			elif k.keycode in [KEY_A, KEY_LEFT]:
				_on_step_btn(-1)
			elif k.keycode in [KEY_D, KEY_RIGHT]:
				_on_step_btn(1)
			elif k.keycode == KEY_SPACE:
				_on_primary_pressed()
			get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not visible:
		return
	anim_t += delta
	if bio_pulse_t > 0.0:
		bio_pulse_t = maxf(0.0, bio_pulse_t - delta)
	if active_ch == 3 and is_holding_action and not action_done:
		boiler_psi = maxf(48.0, boiler_psi - delta * 28.0)
		valve_angle += delta * 4.5
		steam_cd -= delta
		if steam_cd <= 0.0:
			steam_cd = 0.22
			SynthAudio.play(sfx_player, "steam_hiss", GameState.sfx_volume * 0.55)
			steam_puffs.append({
				"pos": VIEW_RECT.get_center() + Vector2(randf_range(-16.0, 16.0), -64.0),
				"vel": Vector2(randf_range(-30.0, 30.0), randf_range(-85.0, -45.0)),
				"t": 0.65
			})
		if boiler_psi <= 65.0:
			_complete_prop_reward()
		refresh_labels()
	for i in range(steam_puffs.size() - 1, -1, -1):
		var sp: Dictionary = steam_puffs[i]
		sp["t"] = float(sp["t"]) - delta
		sp["pos"] = (sp["pos"] as Vector2) + (sp["vel"] as Vector2) * delta
		if float(sp["t"]) <= 0.0:
			steam_puffs.remove_at(i)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0.0, 0.0, 1280.0, 720.0), Color(0.01, 0.01, 0.02, 0.88), true)
	draw_rect(CARD_RECT, Color(0.09, 0.11, 0.12, 0.98), true)
	var rim_c := Color(0.36, 0.78, 0.48, 0.95) if active_ch == 3 else (Color(0.42, 0.78, 0.98, 0.95) if active_ch == 4 else Color(0.95, 0.38, 0.38, 0.95))
	draw_rect(CARD_RECT, rim_c, false, 3.0)
	draw_rect(INFO_RECT, Color(0.06, 0.08, 0.10, 0.96), true)
	draw_rect(INFO_RECT, rim_c.darkened(0.25), false, 2.0)
	draw_rect(VIEW_RECT, Color(0.04, 0.06, 0.07, 1.0), true)

	var fnt: Font = ThemeDB.fallback_font
	var vc := VIEW_RECT.get_center()
	if active_ch == 3:
		# Drum Boiler + Manometer PSI + Roda Katup Merah Putar
		draw_rect(Rect2(vc.x - 160.0, vc.y - 60.0, 320.0, 180.0), Color(0.16, 0.22, 0.18, 1.0), true)
		draw_rect(Rect2(vc.x - 160.0, vc.y - 60.0, 320.0, 180.0), Color(0.34, 0.46, 0.38, 1.0), false, 3.0)
		var g_pos := Vector2(vc.x - 80.0, vc.y + 10.0)
		draw_circle(g_pos, 56.0, Color(0.90, 0.90, 0.84, 1.0))
		draw_arc(g_pos, 46.0, deg_to_rad(150.0), deg_to_rad(235.0), 14, Color(0.20, 0.76, 0.36, 0.9), 8.0)
		draw_arc(g_pos, 46.0, deg_to_rad(235.0), deg_to_rad(390.0), 18, Color(0.90, 0.22, 0.20, 0.9), 8.0)
		var psi_u: float = clampf((boiler_psi - 30.0) / 100.0, 0.0, 1.0)
		var jitter: float = sin(anim_t * 24.0) * (0.08 if boiler_psi > 70.0 else 0.01)
		var needle_ang: float = deg_to_rad(lerpf(145.0, 395.0, psi_u)) + jitter
		draw_line(g_pos, g_pos + Vector2(cos(needle_ang), sin(needle_ang)) * 42.0, Color(0.12, 0.12, 0.14, 1.0), 4.0)
		var wh_pos := Vector2(vc.x + 84.0, vc.y + 24.0)
		draw_circle(wh_pos, 52.0, Color(0.78, 0.20, 0.18, 1.0), false, 8.0)
		for k in range(4):
			var sa: float = valve_angle + float(k) * (PI * 0.5)
			draw_line(wh_pos, wh_pos + Vector2(cos(sa), sin(sa)) * 48.0, Color(0.78, 0.20, 0.18, 1.0), 5.0)
		draw_circle(wh_pos, 11.0, Color(0.92, 0.80, 0.28, 1.0))
		for sp in steam_puffs:
			var a: float = clampf(float(sp["t"]) / 0.65, 0.0, 1.0)
			draw_circle(sp["pos"] as Vector2, 10.0 + (1.0 - a) * 14.0, Color(0.84, 0.96, 0.88, a * 0.45))
	elif active_ch == 4:
		# Polar Radar Scope
		var rad: float = 156.0
		for rr in [52.0, 104.0, 156.0]:
			draw_circle(vc, rr, Color(0.22, 0.65, 0.78, 0.35), false, 1.5)
		draw_line(Vector2(vc.x - rad, vc.y), Vector2(vc.x + rad, vc.y), Color(0.22, 0.65, 0.78, 0.25), 1.0)
		draw_line(Vector2(vc.x, vc.y - rad), Vector2(vc.x, vc.y + rad), Color(0.22, 0.65, 0.78, 0.25), 1.0)
		var sweep_a: float = fmod(anim_t * 1.9, TAU)
		draw_line(vc, vc + Vector2(cos(sweep_a), sin(sweep_a)) * rad, Color(0.38, 0.96, 0.78, 0.65), 2.5)
		# Suar Target
		var t_rad: float = deg_to_rad(target_deg - 90.0)
		var t_pt: Vector2 = vc + Vector2(cos(t_rad), sin(t_rad)) * 124.0
		draw_circle(t_pt, 10.0 + 3.0 * sin(anim_t * 5.0), Color(0.98, 0.84, 0.28, 0.95))
		# Arah Dish Saat Ini
		var d_rad: float = deg_to_rad(dish_deg - 90.0)
		draw_line(vc, vc + Vector2(cos(d_rad), sin(d_rad)) * rad, Color(0.45, 0.95, 1.0, 0.95), 4.0)
		if fnt != null:
			draw_string(fnt, Vector2(t_pt.x - 45.0, t_pt.y - 16.0), "HELI BEACON", HORIZONTAL_ALIGNMENT_CENTER, 90.0, 12, Color(1.0, 0.90, 0.42, 1.0))
	else:
		# Bio-Sensor 3 Sektor (Q1, Q3, Q5) + Gelombang Spektrum
		var codes := ["Q1", "Q3", "Q5"]
		for si in range(3):
			var bx: float = VIEW_RECT.position.x + 34.0 + float(si) * 168.0
			var box_r := Rect2(bx, VIEW_RECT.position.y + 44.0, 136.0, 160.0)
			var ok_s: bool = bio_sectors_scanned[si]
			draw_rect(box_r, Color(0.10, 0.28, 0.18, 0.95) if ok_s else Color(0.24, 0.10, 0.12, 0.95), true)
			draw_rect(box_r, Color(0.36, 0.96, 0.62, 1.0) if ok_s else Color(0.98, 0.36, 0.34, 0.95), false, 2.5)
			if fnt != null:
				draw_string(fnt, Vector2(box_r.position.x, box_r.position.y + 48.0), codes[si], HORIZONTAL_ALIGNMENT_CENTER, box_r.size.x, 22, Color.WHITE)
				draw_string(fnt, Vector2(box_r.position.x, box_r.position.y + 104.0), GameState.L("TERPINDAI ✓" if ok_s else "KLIK PINDAI", "SCANNED ✓" if ok_s else "CLICK SCAN"), HORIZONTAL_ALIGNMENT_CENTER, box_r.size.x, 13, Color(0.45, 0.98, 0.66, 1.0) if ok_s else Color(1.0, 0.72, 0.62, 1.0))
		# Gelombang spektrum di bagian bawah
		var wy_base: float = VIEW_RECT.end.y - 76.0
		var prev_pt := Vector2(VIEW_RECT.position.x + 24.0, wy_base)
		for wx_i in range(1, 36):
			var px: float = VIEW_RECT.position.x + 24.0 + float(wx_i) * 13.8
			var amp: float = 10.0 if action_done else 34.0
			var py: float = wy_base + sin(anim_t * 6.0 + float(wx_i) * 0.55) * amp
			var cur_pt := Vector2(px, py)
			draw_line(prev_pt, cur_pt, Color(0.35, 0.96, 0.65, 0.95) if action_done else Color(0.98, 0.38, 0.36, 0.95), 2.5)
			prev_pt = cur_pt
	draw_rect(VIEW_RECT, rim_c.darkened(0.15), false, 2.0)
