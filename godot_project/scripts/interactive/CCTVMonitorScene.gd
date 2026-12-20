extends Control
## CCTVMonitorScene.gd
## Terminal Pengawasan CCTV Interaktif Pos Lobi (Chapter 2):
## - Mode QUAD 4-KAMERA atau Single Feed (CAM-01: 101, CAM-02: Koridor 102/Troli, CAM-03: 103, CAM-04: 105)
## - Geser sudut pandang kamera (Pan), nyalakan Infra-Merah (IR) untuk menyingkap ancaman & barang kunci,
##   Pindai & Tandai sektor (-35% Risiko Sergapan + intel di Pintu Keluar), & Interkom 1x/hari untuk mengusir zombie!

signal cctv_closed(report_msg: String)

const SynthAudio = preload("res://scripts/interactive/SynthAudio.gd")

const FRAME_RECT := Rect2(130.0, 48.0, 1020.0, 624.0)
const VIEW_RECT := Rect2(152.0, 148.0, 700.0, 412.0)
const INFO_RECT := Rect2(866.0, 148.0, 262.0, 182.0)

const CAM_DEFS: Array[Dictionary] = [
	{"slot": "401", "code": "CAM-01", "id_name": "Ruang Satpam 101", "en_name": "Guard Office 101"},
	{"slot": "corridor", "code": "CAM-02", "id_name": "Koridor 102 & Troli", "en_name": "Corridor 102 & Cart"},
	{"slot": "403", "code": "CAM-03", "id_name": "Kantin & Gudang 103", "en_name": "Canteen & Shed 103"},
	{"slot": "405", "code": "CAM-04", "id_name": "Gerbang Utama 105", "en_name": "Main Gate 105"}
]

var sfx_player: AudioStreamPlayer = null

var title_lbl: Label = null
var rec_badge_lbl: Label = null
var intel_lbl: Label = null
var summary_lbl: Label = null

var btn_quad: Button = null
var cam_tab_btns: Array[Button] = []
var btn_pan_left: Button = null
var btn_pan_right: Button = null
var btn_ir_toggle: Button = null
var btn_scan_cam: Button = null
var btn_divert: Button = null
var btn_close: Button = null

var quad_mode: bool = true
var active_cam_idx: int = 0
var ir_enabled: bool = false
var pan_offsets: Array[float] = [0.0, 0.0, 0.0, 0.0]
var dragging_view: bool = false
var last_drag_x: float = 0.0
var anim_t: float = 0.0
var scan_pulse_t: float = 0.0
var divert_wave_t: float = 0.0
var divert_wave_cam: int = -1
var session_san_gained: int = 0
var last_status_msg: String = ""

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
	title_lbl.position = Vector2(152.0, 58.0)
	title_lbl.size = Vector2(730.0, 32.0)
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lbl.clip_text = true
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_lbl.add_theme_font_size_override("font_size", 20)
	title_lbl.add_theme_color_override("font_color", Color(0.42, 0.94, 0.72, 1.0))
	add_child(title_lbl)

	rec_badge_lbl = Label.new()
	rec_badge_lbl.position = Vector2(890.0, 58.0)
	rec_badge_lbl.size = Vector2(238.0, 32.0)
	rec_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rec_badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rec_badge_lbl.clip_text = true
	rec_badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rec_badge_lbl.add_theme_font_size_override("font_size", 14)
	rec_badge_lbl.add_theme_color_override("font_color", Color(1.0, 0.36, 0.34, 1.0))
	add_child(rec_badge_lbl)

	btn_quad = Button.new()
	btn_quad.position = Vector2(152.0, 98.0)
	btn_quad.size = Vector2(184.0, 38.0)
	btn_quad.focus_mode = Control.FOCUS_NONE
	btn_quad.clip_text = true
	btn_quad.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	btn_quad.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_quad.add_theme_font_size_override("font_size", 13)
	btn_quad.pressed.connect(_on_quad_pressed)
	add_child(btn_quad)

	cam_tab_btns.clear()
	for i in range(CAM_DEFS.size()):
		var b := Button.new()
		b.position = Vector2(344.0 + float(i) * 198.0, 98.0)
		b.size = Vector2(190.0, 38.0)
		b.focus_mode = Control.FOCUS_NONE
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.add_theme_font_size_override("font_size", 12)
		var cap_i: int = i
		b.pressed.connect(func(): _select_camera(cap_i))
		add_child(b)
		cam_tab_btns.append(b)

	intel_lbl = Label.new()
	intel_lbl.position = Vector2(876.0, 156.0)
	intel_lbl.size = Vector2(242.0, 166.0)
	intel_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intel_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	intel_lbl.add_theme_font_size_override("font_size", 13)
	intel_lbl.add_theme_color_override("font_color", Color(0.84, 0.96, 0.88, 1.0))
	add_child(intel_lbl)

	btn_pan_left = Button.new()
	btn_pan_left.position = Vector2(866.0, 338.0)
	btn_pan_left.size = Vector2(126.0, 40.0)
	btn_pan_left.focus_mode = Control.FOCUS_NONE
	btn_pan_left.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_pan_left.add_theme_font_size_override("font_size", 13)
	btn_pan_left.pressed.connect(func(): _nudge_pan(-65.0))
	add_child(btn_pan_left)

	btn_pan_right = Button.new()
	btn_pan_right.position = Vector2(1002.0, 338.0)
	btn_pan_right.size = Vector2(126.0, 40.0)
	btn_pan_right.focus_mode = Control.FOCUS_NONE
	btn_pan_right.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_pan_right.add_theme_font_size_override("font_size", 13)
	btn_pan_right.pressed.connect(func(): _nudge_pan(65.0))
	add_child(btn_pan_right)

	btn_ir_toggle = Button.new()
	btn_ir_toggle.position = Vector2(866.0, 386.0)
	btn_ir_toggle.size = Vector2(262.0, 44.0)
	btn_ir_toggle.focus_mode = Control.FOCUS_NONE
	btn_ir_toggle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn_ir_toggle.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_ir_toggle.add_theme_font_size_override("font_size", 13)
	btn_ir_toggle.pressed.connect(_on_toggle_ir)
	add_child(btn_ir_toggle)

	btn_scan_cam = Button.new()
	btn_scan_cam.position = Vector2(866.0, 438.0)
	btn_scan_cam.size = Vector2(262.0, 54.0)
	btn_scan_cam.focus_mode = Control.FOCUS_NONE
	btn_scan_cam.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn_scan_cam.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_scan_cam.add_theme_font_size_override("font_size", 13)
	btn_scan_cam.pressed.connect(_on_scan_current_cam)
	add_child(btn_scan_cam)

	btn_divert = Button.new()
	btn_divert.position = Vector2(866.0, 500.0)
	btn_divert.size = Vector2(262.0, 58.0)
	btn_divert.focus_mode = Control.FOCUS_NONE
	btn_divert.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn_divert.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_divert.add_theme_font_size_override("font_size", 13)
	btn_divert.pressed.connect(_on_divert_intercom)
	add_child(btn_divert)

	summary_lbl = Label.new()
	summary_lbl.position = Vector2(152.0, 574.0)
	summary_lbl.size = Vector2(730.0, 74.0)
	summary_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	summary_lbl.add_theme_font_size_override("font_size", 13)
	summary_lbl.add_theme_color_override("font_color", Color(0.95, 0.92, 0.72, 1.0))
	add_child(summary_lbl)

	btn_close = Button.new()
	btn_close.position = Vector2(906.0, 586.0)
	btn_close.size = Vector2(222.0, 54.0)
	btn_close.focus_mode = Control.FOCUS_NONE
	btn_close.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_close.add_theme_font_size_override("font_size", 15)
	btn_close.add_theme_stylebox_override("normal", _make_btn_style(Color(0.42, 0.12, 0.12, 0.96), Color(0.96, 0.42, 0.42, 0.95)))
	btn_close.add_theme_stylebox_override("hover", _make_btn_style(Color(0.58, 0.16, 0.16, 1.0), Color(1.0, 0.60, 0.60, 1.0)))
	btn_close.pressed.connect(_on_close_pressed)
	add_child(btn_close)

func open_cctv() -> void:
	quad_mode = true
	active_cam_idx = 0
	ir_enabled = false
	dragging_view = false
	scan_pulse_t = 0.0
	divert_wave_t = 0.0
	session_san_gained = 0
	last_status_msg = ""
	visible = true
	SynthAudio.play(sfx_player, "keycard_beep", GameState.sfx_volume * 0.72)
	refresh_labels()
	queue_redraw()

func _on_quad_pressed() -> void:
	quad_mode = true
	SynthAudio.play(sfx_player, "radio_static", GameState.sfx_volume * 0.35)
	refresh_labels()
	queue_redraw()

func _select_camera(idx: int) -> void:
	active_cam_idx = clampi(idx, 0, CAM_DEFS.size() - 1)
	quad_mode = false
	SynthAudio.play(sfx_player, "radio_static", GameState.sfx_volume * 0.42, 0.95, 1.12)
	refresh_labels()
	queue_redraw()

func _nudge_pan(dx: float) -> void:
	if quad_mode:
		quad_mode = false
	pan_offsets[active_cam_idx] = clampf(pan_offsets[active_cam_idx] + dx, -150.0, 150.0)
	SynthAudio.play(sfx_player, "light_click", GameState.sfx_volume * 0.55)
	queue_redraw()

func _on_toggle_ir() -> void:
	ir_enabled = not ir_enabled
	SynthAudio.play(sfx_player, "light_click", GameState.sfx_volume * 0.75, 1.05 if ir_enabled else 0.90, 1.12 if ir_enabled else 0.96)
	refresh_labels()
	queue_redraw()

func _on_scan_current_cam() -> void:
	if quad_mode:
		_select_camera(active_cam_idx)
	var cam: Dictionary = CAM_DEFS[active_cam_idx]
	var slot_id: String = str(cam["slot"])
	var res: Dictionary = GameState.mark_cctv_cam_scanned(slot_id)
	scan_pulse_t = 0.90
	if bool(res.get("first_global", false)):
		session_san_gained += int(res.get("san_gain", 2))
	SynthAudio.play(sfx_player, "powerup_8bit" if int(res.get("scanned_count", 0)) >= 4 else "keycard_beep", GameState.sfx_volume * 0.8)
	last_status_msg = GameState.L(
		"✓ %s terpindai! Risiko sergapan jelajah hari ini turun -35%%. Cek tag 📹 di Menu Pintu!",
		"✓ %s scanned! Today's scavenge ambush risk cut -35%%. Check 📹 intel at the Gate Menu!"
	) % str(cam["code"])
	refresh_labels()
	queue_redraw()

func _on_divert_intercom() -> void:
	if quad_mode:
		_select_camera(active_cam_idx)
	var cam: Dictionary = CAM_DEFS[active_cam_idx]
	var slot_id: String = str(cam["slot"])
	if not GameState.cctv_diverted_room.is_empty():
		SynthAudio.play(sfx_player, "hammer_miss", GameState.sfx_volume * 0.65)
		return
	if GameState.trigger_cctv_intercom_divert(slot_id):
		divert_wave_t = 1.6
		divert_wave_cam = active_cam_idx
		SynthAudio.play(sfx_player, "radio_static", GameState.sfx_volume * 0.85)
		last_status_msg = GameState.L(
			"🔊 Interkom koridor berbunyi di %s! Pelari malam terpancing menjauh (Kebisingan awal 0%%!).",
			"🔊 Hall intercom triggered at %s! Runners lured away (Starts at 0%% Noise!)."
		) % GameState.get_slot_code(slot_id)
	refresh_labels()
	queue_redraw()

func _on_close_pressed() -> void:
	SynthAudio.play(sfx_player, "light_click", GameState.sfx_volume)
	visible = false
	var rep := last_status_msg
	if rep.is_empty() and GameState.cctv_scouted_today:
		rep = GameState.L("📹 CCTV Lobi terhubung (%d/4 kamera dipindai • Sergapan -35%%).", "📹 Lobby CCTV linked (%d/4 cams scanned • -35%% Ambush).") % GameState.cctv_scanned_cams.size()
	cctv_closed.emit(rep)

func refresh_labels() -> void:
	if title_lbl == null:
		return
	title_lbl.text = GameState.L("📹 TERMINAL PENGAWAS CCTV — POS LOBI (0 AP)", "📹 LOBBY SECURITY CCTV TERMINAL (0 AP)")
	rec_badge_lbl.text = GameState.L("● LIVE • DAY %d/10", "● LIVE • DAY %d/10") % GameState.day
	btn_close.text = GameState.L("✖ TUTUP MONITOR", "✖ CLOSE MONITOR")

	var act_st := _make_btn_style(Color(0.10, 0.36, 0.28, 1.0), Color(0.35, 0.96, 0.72, 1.0))
	var off_st := _make_btn_style(Color(0.10, 0.13, 0.18, 0.95), Color(0.32, 0.40, 0.50, 0.85))
	btn_quad.text = GameState.L("⊞ QUAD 4-LAYAR", "⊞ QUAD 4-VIEW")
	btn_quad.add_theme_stylebox_override("normal", act_st if quad_mode else off_st)
	btn_quad.add_theme_stylebox_override("hover", act_st if quad_mode else off_st)

	for i in range(cam_tab_btns.size()):
		var b: Button = cam_tab_btns[i]
		var cd: Dictionary = CAM_DEFS[i]
		var sl: String = str(cd["slot"])
		var tag := "🔊 " if GameState.cctv_diverted_room == sl else ("✓ " if GameState.cctv_scanned_cams.has(sl) else "")
		b.text = "%s%s (%s)" % [tag, str(cd["code"]), GameState.get_slot_code(sl)]
		var sel := (not quad_mode) and (active_cam_idx == i)
		b.add_theme_stylebox_override("normal", act_st if sel else off_st)
		b.add_theme_stylebox_override("hover", act_st if sel else off_st)

	var cur_cam: Dictionary = CAM_DEFS[active_cam_idx]
	var cur_slot: String = str(cur_cam["slot"])
	var cam_nm: String = str(cur_cam["en_name"] if GameState.language == "en" else cur_cam["id_name"])
	var is_sc: bool = GameState.cctv_scanned_cams.has(cur_slot)
	var is_div: bool = (GameState.cctv_diverted_room == cur_slot)

	if quad_mode:
		intel_lbl.text = GameState.L(
			"⊞ MODE QUAD (4 KAMERA)\n• Terpindai hari ini: %d/4\n• Klik layar kamera atau tab di atas untuk memperbesar, menggeser sudut, menyalakan IR, & memindai sektor!",
			"⊞ QUAD VIEW (4 CAMERAS)\n• Scanned today: %d/4\n• Click any camera feed or tab above to zoom in, pan view, toggle IR, & tag threats!"
		) % GameState.cctv_scanned_cams.size()
	else:
		var intel_str: String = GameState.get_cctv_sector_intel(cur_slot) if (is_sc or ir_enabled) else GameState.L("Sudut gelap tertutup bayangan. Nyalakan [Infra-Merah] atau tekan [Pindai Sektor]!", "Dark corners hidden. Switch on [Infra-Red] or hit [Scan Sector]!")
		var div_note: String = GameState.L("\n🔊 STATUS: Gerombolan dialihkan jauh!", "\n🔊 STATUS: Infected lured far away!") if is_div else ""
		intel_lbl.text = "[%s] %s\n\n%s%s" % [str(cur_cam["code"]), cam_nm, intel_str, div_note]

	btn_pan_left.text = GameState.L("◀ GESER KIRI", "◀ PAN LEFT")
	btn_pan_right.text = GameState.L("GESER KANAN ▶", "PAN RIGHT ▶")
	btn_pan_left.disabled = quad_mode
	btn_pan_right.disabled = quad_mode

	btn_ir_toggle.text = GameState.L("🌙 INFRA-MERAH: AKTIF" if ir_enabled else "🌙 INFRA-MERAH: MATI", "🌙 INFRA-RED: ON" if ir_enabled else "🌙 INFRA-RED: OFF")
	btn_ir_toggle.add_theme_stylebox_override("normal", act_st if ir_enabled else off_st)
	btn_ir_toggle.add_theme_stylebox_override("hover", act_st if ir_enabled else off_st)

	if is_sc:
		btn_scan_cam.text = GameState.L("✓ SEKTOR TERPINDAI (Pindai Ulang)", "✓ SECTOR TAGGED (Re-Scan)")
		btn_scan_cam.add_theme_stylebox_override("normal", _make_btn_style(Color(0.14, 0.38, 0.22, 0.98), Color(0.45, 0.96, 0.60, 0.95)))
	else:
		btn_scan_cam.text = GameState.L("📡 PINDAI & TANDAI SEKTOR", "📡 SCAN & TAG SECTOR")
		btn_scan_cam.add_theme_stylebox_override("normal", _make_btn_style(Color(0.16, 0.30, 0.44, 0.98), Color(0.45, 0.84, 1.0, 0.98)))

	if not GameState.cctv_diverted_room.is_empty():
		btn_divert.disabled = true
		btn_divert.text = GameState.L("✓ INTERKOM DIPAKAI (%s STERIL)", "✓ INTERCOM USED (%s CLEARED)") % GameState.get_slot_code(GameState.cctv_diverted_room)
		btn_divert.add_theme_stylebox_override("normal", off_st)
	else:
		btn_divert.disabled = false
		btn_divert.text = GameState.L("🔊 BUNYIKAN INTERKOM DISINI (1x)", "🔊 TRIGGER INTERCOM LURE (1x)")
		btn_divert.add_theme_stylebox_override("normal", _make_btn_style(Color(0.42, 0.28, 0.10, 0.98), Color(0.98, 0.78, 0.32, 0.98)))

	var global_buff: String = GameState.L("✓ AKTIF (-35% Sergapan)", "✓ ACTIVE (-35% Ambush)") if GameState.cctv_scouted_today else GameState.L("Belum aktif — pindai min. 1 kamera", "Inactive — scan at least 1 camera")
	if not last_status_msg.is_empty():
		summary_lbl.text = last_status_msg
	else:
		summary_lbl.text = GameState.L(
			"Status Jaringan: %s  |  Kamera Dipindai: %d/4  |  Interkom: %s",
			"Grid Status: %s  |  Cams Scanned: %d/4  |  Intercom: %s"
		) % [
			global_buff,
			GameState.cctv_scanned_cams.size(),
			GameState.get_slot_code(GameState.cctv_diverted_room) if not GameState.cctv_diverted_room.is_empty() else GameState.L("Siap 1x", "Ready 1x")
		]

func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and VIEW_RECT.has_point(mb.position):
				if quad_mode:
					var rel: Vector2 = mb.position - VIEW_RECT.position
					var col_i: int = 0 if rel.x < VIEW_RECT.size.x * 0.5 else 1
					var row_i: int = 0 if rel.y < VIEW_RECT.size.y * 0.5 else 1
					_select_camera(row_i * 2 + col_i)
				else:
					dragging_view = true
					last_drag_x = mb.position.x
			elif not mb.pressed:
				dragging_view = false
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed and VIEW_RECT.has_point(mb.position):
			_on_toggle_ir()
			accept_event()
	elif event is InputEventMouseMotion and dragging_view and not quad_mode:
		var mm := event as InputEventMouseMotion
		var dx: float = mm.position.x - last_drag_x
		last_drag_x = mm.position.x
		pan_offsets[active_cam_idx] = clampf(pan_offsets[active_cam_idx] - dx * 0.9, -150.0, 150.0)
		queue_redraw()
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
				_nudge_pan(-55.0)
			elif k.keycode in [KEY_D, KEY_RIGHT]:
				_nudge_pan(55.0)
			elif k.keycode == KEY_SPACE:
				_on_scan_current_cam()
			get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not visible:
		return
	anim_t += delta
	if scan_pulse_t > 0.0:
		scan_pulse_t = maxf(0.0, scan_pulse_t - delta)
	if divert_wave_t > 0.0:
		divert_wave_t = maxf(0.0, divert_wave_t - delta)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0.0, 0.0, 1280.0, 720.0), Color(0.01, 0.01, 0.02, 0.90), true)
	draw_rect(FRAME_RECT, Color(0.08, 0.10, 0.13, 0.98), true)
	draw_rect(FRAME_RECT, Color(0.28, 0.62, 0.56, 0.95), false, 3.0)

	# Panel Info Kanan
	draw_rect(INFO_RECT, Color(0.05, 0.08, 0.10, 0.96), true)
	draw_rect(INFO_RECT, Color(0.24, 0.58, 0.48, 0.85), false, 2.0)

	# Bingkai Layar Kamera
	draw_rect(VIEW_RECT, Color(0.03, 0.05, 0.04, 1.0), true)
	var fnt: Font = ThemeDB.fallback_font
	if quad_mode:
		var qw: float = (VIEW_RECT.size.x - 10.0) * 0.5
		var qh: float = (VIEW_RECT.size.y - 10.0) * 0.5
		for qi in range(4):
			var cx: float = VIEW_RECT.position.x + float(qi % 2) * (qw + 10.0)
			var cy: float = VIEW_RECT.position.y + float(floori(float(qi) * 0.5)) * (qh + 10.0)
			_draw_camera_feed(qi, Rect2(cx, cy, qw, qh), true, fnt)
	else:
		_draw_camera_feed(active_cam_idx, VIEW_RECT, false, fnt)

	# Scanlines CRT & Reticle Sapuan
	for sy in range(int(VIEW_RECT.position.y) + 4, int(VIEW_RECT.end.y), 6):
		draw_line(Vector2(VIEW_RECT.position.x, float(sy)), Vector2(VIEW_RECT.end.x, float(sy)), Color(0.0, 0.0, 0.0, 0.18), 1.0)
	draw_rect(VIEW_RECT, Color(0.32, 0.86, 0.64, 0.92), false, 2.5)

func _draw_camera_feed(cam_idx: int, rect: Rect2, is_mini: bool, fnt: Font) -> void:
	var cd: Dictionary = CAM_DEFS[cam_idx]
	var sl: String = str(cd["slot"])
	var is_sc: bool = GameState.cctv_scanned_cams.has(sl)
	var is_div: bool = (GameState.cctv_diverted_room == sl)
	var pan: float = 0.0 if is_mini else pan_offsets[cam_idx]

	var bg_col: Color = Color(0.04, 0.17, 0.10, 1.0) if ir_enabled else Color(0.05, 0.08, 0.09, 1.0)
	draw_rect(rect, bg_col, true)

	# Lantai & Dinding Koridor/Sektor
	var floor_y: float = rect.position.y + rect.size.y * 0.70
	draw_rect(Rect2(rect.position.x, floor_y, rect.size.x, rect.end.y - floor_y), bg_col.darkened(0.28), true)
	draw_line(Vector2(rect.position.x, floor_y), Vector2(rect.end.x, floor_y), Color(0.22, 0.42, 0.34, 0.55), 2.0)

	# Furnitur khusus tiap kamera (digeser oleh pan kamera dalam batas rect)
	var cx: float = rect.get_center().x - pan * (0.28 if is_mini else 0.75)
	cx = clampf(cx, rect.position.x + 70.0, rect.end.x - 70.0)
	if cam_idx == 0:
		# CAM-01 Satpam 101: Meja Dokumen & Brankas
		draw_rect(Rect2(cx - 80.0, floor_y - 44.0, 96.0, 44.0), Color(0.14, 0.24, 0.20, 1.0), true)
		draw_rect(Rect2(cx + 42.0, floor_y - 68.0, 56.0, 68.0), Color(0.12, 0.20, 0.24, 1.0), true)
		if (not bool(GameState.quest_flags.get("has_keycard_405", false))) and (ir_enabled or is_sc):
			var glint_a: float = 0.55 + 0.45 * sin(anim_t * 5.0)
			draw_circle(Vector2(cx - 34.0, floor_y - 48.0), 6.0, Color(1.0, 0.88, 0.24, glint_a))
	elif cam_idx == 1:
		# CAM-02 Koridor 102 & Troli
		draw_rect(Rect2(cx - 95.0, floor_y - 102.0, 64.0, 102.0), Color(0.18, 0.22, 0.18, 1.0), true)
		draw_rect(Rect2(cx - 95.0, floor_y - 12.0, 64.0, 5.0), Color(0.95, 0.76, 0.28, 0.42), true)
		draw_rect(Rect2(cx + 25.0, floor_y - 42.0, 72.0, 34.0), Color(0.20, 0.28, 0.24, 1.0), true)
		if (not bool(GameState.inventory.get("has_radio", false))) and int(GameState.inventory.get("radio_parts", 0)) < 3 and (ir_enabled or is_sc):
			draw_circle(Vector2(cx + 60.0, floor_y - 46.0), 5.0, Color(0.35, 0.90, 1.0, 0.9))
	elif cam_idx == 2:
		# CAM-03 Kantin 103: Rak Stok & Meja Kerja
		for rx in [-75.0, 30.0]:
			draw_rect(Rect2(cx + rx, floor_y - 98.0, 52.0, 98.0), Color(0.14, 0.22, 0.18, 1.0), true)
		if (not bool(GameState.quest_flags.get("has_bolt_cutter", false))) and (ir_enabled or is_sc):
			draw_circle(Vector2(cx + 55.0, floor_y - 52.0), 6.0, Color(0.96, 0.84, 0.28, 0.95))
	else:
		# CAM-04 Gerbang Utama 105: Jeruji Gate & Bio Cooler
		for gx in range(-96, 100, 24):
			draw_line(Vector2(cx + float(gx), rect.position.y + 34.0), Vector2(cx + float(gx), floor_y), Color(0.20, 0.28, 0.26, 0.8), 4.0)
		if (not bool(GameState.quest_flags.get("has_vaccine_case", false))) and (ir_enabled or is_sc):
			draw_circle(Vector2(cx, floor_y - 30.0), 7.0, Color(0.35, 1.0, 0.65, 0.92))

	# Siluet Zombie / Pelari Malam di Feed
	var lvl: int = GameState.get_current_level()
	var half_lvl: int = floori(float(lvl) * 0.5)
	var z_count: int = 1 if cam_idx == 0 else (2 if cam_idx == 1 else (2 + half_lvl if cam_idx == 2 else 3 + half_lvl))
	if is_div:
		var esc_x: float = rect.end.x - 28.0 - fmod(anim_t * 32.0, 30.0)
		draw_circle(Vector2(esc_x, floor_y - 44.0), 7.0, Color(0.45, 0.95, 0.65, 0.35))
		var spk_p := Vector2(rect.end.x - 18.0, rect.position.y + 44.0)
		draw_circle(spk_p, 6.0 + fmod(anim_t * 28.0, 22.0), Color(1.0, 0.82, 0.24, 0.38), false, 2.0)
	else:
		for zi in range(mini(z_count, 5)):
			var z_phase: float = anim_t * (1.2 + float(zi) * 0.35) + float(cam_idx + zi)
			var zx: float = clampf(cx + sin(z_phase) * (rect.size.x * 0.28), rect.position.x + 24.0, rect.end.x - 24.0)
			var zb: float = absf(sin(z_phase * 2.2)) * (2.5 if is_mini else 5.0)
			var z_alpha: float = 0.90 if ir_enabled else 0.50
			var z_col := Color(0.65, 1.0, 0.72, z_alpha) if ir_enabled else Color(0.06, 0.12, 0.10, z_alpha)
			var zh: float = 28.0 if is_mini else 46.0
			draw_circle(Vector2(zx, floor_y - zh - zb), 5.0 if is_mini else 8.0, z_col)
			draw_rect(Rect2(zx - (6.0 if is_mini else 10.0), floor_y - zh + 6.0 - zb, 12.0 if is_mini else 20.0, zh - 6.0 + zb), z_col, true)
			if ir_enabled or is_sc:
				draw_circle(Vector2(zx, floor_y - zh - zb), 2.0, Color(1.0, 0.28, 0.26, 0.95))

	# Kabut sudut jika belum IR & belum discan
	if not ir_enabled and not is_sc:
		draw_rect(Rect2(rect.position.x, rect.position.y, rect.size.x * 0.22, rect.size.y), Color(0.01, 0.02, 0.02, 0.62), true)
		draw_rect(Rect2(rect.end.x - rect.size.x * 0.22, rect.position.y, rect.size.x * 0.22, rect.size.y), Color(0.01, 0.02, 0.02, 0.62), true)

	# Kotak Reticle Scan
	if scan_pulse_t > 0.0 and not is_mini:
		var pulse_r := Rect2(rect.position + Vector2(24.0, 24.0), rect.size - Vector2(48.0, 48.0))
		draw_rect(pulse_r, Color(0.35, 1.0, 0.65, clampf(scan_pulse_t, 0.0, 1.0)), false, 3.0)

	# Label OSD Kamera
	draw_rect(Rect2(rect.position.x + 6.0, rect.position.y + 6.0, rect.size.x - 12.0, 24.0), Color(0.02, 0.04, 0.04, 0.72), true)
	var osd_col := Color(0.38, 1.0, 0.68, 1.0) if (is_sc or is_div) else Color(0.86, 0.96, 0.88, 0.92)
	var status_s := " [🔊 STERIL]" if is_div else (" [✓]" if is_sc else "")
	if fnt != null:
		draw_string(fnt, Vector2(rect.position.x + 12.0, rect.position.y + 23.0), "%s • %s%s" % [str(cd["code"]), GameState.get_slot_code(sl), status_s], HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 24.0, 12 if is_mini else 14, osd_col)
	draw_rect(rect, Color(0.36, 0.94, 0.65, 0.95) if (not is_mini or is_sc) else Color(0.22, 0.44, 0.36, 0.80), false, 2.0)
