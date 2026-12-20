extends Control
## ChapterSelectScene.gd
## Layar Pemilihan Chapter 1-5 Bergaya Galeri Visual (Mirip Galeri Ending):
## - 5 Tab Chapter di atas + Pratinjau Ilustrasi Lokasi di tengah + Info & Tombol Mulai di bawah.

signal chapter_selected(chapter_num: int)
signal cancelled

const SynthAudio = preload("res://scripts/interactive/SynthAudio.gd")

const CARD_RECT := Rect2(140.0, 56.0, 1000.0, 608.0)
const PREVIEW_RECT := Rect2(180.0, 166.0, 920.0, 276.0)

var sfx_player: AudioStreamPlayer = null
var title_lbl: Label = null
var tab_btns: Array[Button] = []
var ch_title_lbl: Label = null
var ch_desc_lbl: Label = null
var btn_start_ch: Button = null
var btn_back: Button = null
var btn_demo_unlock: Button = null

var selected_ch: int = 1
var demo_unlock_all: bool = false
var anim_t: float = 0.0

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

func _make_style(bg: Color, border: Color, rad: int = 8) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(2)
	st.set_corner_radius_all(rad)
	st.content_margin_left = 10.0
	st.content_margin_right = 10.0
	st.content_margin_top = 4.0
	st.content_margin_bottom = 4.0
	return st

func _build_ui() -> void:
	title_lbl = Label.new()
	title_lbl.position = Vector2(170.0, 68.0)
	title_lbl.size = Vector2(940.0, 36.0)
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.clip_text = true
	title_lbl.add_theme_font_size_override("font_size", 22)
	title_lbl.add_theme_color_override("font_color", Color(0.98, 0.85, 0.34, 1.0))
	add_child(title_lbl)

	tab_btns.clear()
	for i in range(5):
		var tb := Button.new()
		tb.position = Vector2(180.0 + float(i) * 186.0, 114.0)
		tb.size = Vector2(176.0, 40.0)
		tb.clip_text = true
		tb.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		tb.alignment = HORIZONTAL_ALIGNMENT_CENTER
		tb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tb.add_theme_font_size_override("font_size", 13)
		var cap_ch: int = i + 1
		tb.pressed.connect(func(): _select_tab(cap_ch))
		add_child(tb)
		tab_btns.append(tb)

	ch_title_lbl = Label.new()
	ch_title_lbl.position = Vector2(180.0, 454.0)
	ch_title_lbl.size = Vector2(920.0, 32.0)
	ch_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ch_title_lbl.clip_text = true
	ch_title_lbl.add_theme_font_size_override("font_size", 18)
	ch_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.85, 0.34, 1.0))
	add_child(ch_title_lbl)

	ch_desc_lbl = Label.new()
	ch_desc_lbl.position = Vector2(180.0, 490.0)
	ch_desc_lbl.size = Vector2(920.0, 88.0)
	ch_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ch_desc_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ch_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ch_desc_lbl.add_theme_font_size_override("font_size", 14)
	ch_desc_lbl.add_theme_color_override("font_color", Color(0.92, 0.92, 0.88, 0.96))
	add_child(ch_desc_lbl)

	btn_back = Button.new()
	btn_back.position = Vector2(180.0, 594.0)
	btn_back.size = Vector2(200.0, 48.0)
	btn_back.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_back.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_back.add_theme_font_size_override("font_size", 15)
	btn_back.add_theme_stylebox_override("normal", _make_style(Color(0.45, 0.11, 0.12, 0.96), Color(0.98, 0.42, 0.42, 0.95)))
	btn_back.add_theme_stylebox_override("hover", _make_style(Color(0.60, 0.15, 0.16, 1.0), Color(1.0, 0.62, 0.62, 1.0)))
	btn_back.pressed.connect(_on_back_pressed)
	add_child(btn_back)

	btn_demo_unlock = Button.new()
	btn_demo_unlock.position = Vector2(398.0, 594.0)
	btn_demo_unlock.size = Vector2(360.0, 48.0)
	btn_demo_unlock.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_demo_unlock.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_demo_unlock.add_theme_font_size_override("font_size", 13)
	btn_demo_unlock.add_theme_stylebox_override("normal", _make_style(Color(0.18, 0.20, 0.28, 0.96), Color(0.65, 0.78, 1.0, 0.90)))
	btn_demo_unlock.add_theme_stylebox_override("hover", _make_style(Color(0.24, 0.28, 0.38, 1.0), Color(0.82, 0.90, 1.0, 1.0)))
	btn_demo_unlock.pressed.connect(_on_toggle_demo_unlock)
	add_child(btn_demo_unlock)

	btn_start_ch = Button.new()
	btn_start_ch.position = Vector2(776.0, 594.0)
	btn_start_ch.size = Vector2(324.0, 48.0)
	btn_start_ch.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_start_ch.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_start_ch.add_theme_font_size_override("font_size", 16)
	btn_start_ch.pressed.connect(_on_start_selected_chapter)
	add_child(btn_start_ch)

func open_chapter_select() -> void:
	selected_ch = clampi(selected_ch, 1, 5)
	visible = true
	refresh_labels()
	queue_redraw()

func _select_tab(ch_num: int) -> void:
	selected_ch = clampi(ch_num, 1, 5)
	SynthAudio.play(sfx_player, "light_click", GameState.sfx_volume * 0.75)
	refresh_labels()
	queue_redraw()

func _on_toggle_demo_unlock() -> void:
	demo_unlock_all = not demo_unlock_all
	SynthAudio.play(sfx_player, "powerup_8bit" if demo_unlock_all else "light_click", GameState.sfx_volume * 0.75)
	refresh_labels()
	queue_redraw()

func refresh_labels() -> void:
	if title_lbl == null:
		return
	var max_unlocked: int = 5 if demo_unlock_all else GameState.highest_unlocked_chapter
	title_lbl.text = GameState.L("🗺️ GALERI & PILIH CHAPTER (%d/5 TERBUKA)", "🗺️ CHAPTERS GALLERY (%d/5 UNLOCKED)") % GameState.highest_unlocked_chapter
	btn_back.text = GameState.L("✖ TUTUP", "✖ CLOSE")
	btn_demo_unlock.text = GameState.L("🔒 KEMBALIKAN KUNCI", "🔒 RESTORE LOCKS") if demo_unlock_all else GameState.L("🔓 MODE DEMO: BUKA SEMUA (1–5)", "🔓 DEMO MODE: UNLOCK ALL (1–5)")

	var short_tabs_id := ["1. Kamar 404", "2. Pos Lobi", "3. Basement", "4. Atap", "5. Karantina"]
	var short_tabs_en := ["1. Room 404", "2. Lobby", "3. Basement", "4. Rooftop", "5. Quarantine"]
	for i in range(tab_btns.size()):
		var ch_i: int = i + 1
		var tb: Button = tab_btns[i]
		var is_unl: bool = (ch_i <= max_unlocked)
		var is_sel: bool = (ch_i == selected_ch)
		var is_comp: bool = GameState.is_chapter_completed(ch_i)
		var ico_s: String = ("✓ " if is_comp else ("▸ " if is_unl else "🔒 "))
		tb.text = ico_s + (short_tabs_en[i] if GameState.language == "en" else short_tabs_id[i])
		var st := _make_style(
			Color(0.14, 0.34, 0.22, 0.98) if is_sel else Color(0.14, 0.15, 0.18, 0.92),
			Color(0.45, 0.98, 0.62, 1.0) if is_sel else Color(0.38, 0.42, 0.48, 0.85),
			6
		)
		tb.add_theme_stylebox_override("normal", st)
		tb.add_theme_stylebox_override("hover", st)
		tb.size = Vector2(176.0, 40.0)

	var cfg: Dictionary = GameState.get_chapter_config(selected_ch)
	var is_open: bool = (selected_ch <= max_unlocked)
	var title_s: String = str(cfg["title_en"] if GameState.language == "en" else cfg["title"])
	var loc_s: String = str(cfg["location_en"] if GameState.language == "en" else cfg["location"])
	var desc_s: String = str(cfg["desc_en"] if GameState.language == "en" else cfg["desc"])

	var diff_mult_val: float = float(cfg.get("diff_mult", 1.0))
	var diff_badge: String = GameState.L("Standar (1.0x)", "Standard (1.0x)") if selected_ch == 1 else (GameState.L("Ketat (%.2fx Keropos/Kebutuhan)" % diff_mult_val, "Tight (%.2fx Drain)" % diff_mult_val) if selected_ch == 2 else (GameState.L("Beracun (%.2fx Drain)" % diff_mult_val, "Toxic (%.2fx Drain)" % diff_mult_val) if selected_ch == 3 else (GameState.L("Badai Keras (%.2fx Drain)" % diff_mult_val, "Severe Storm (%.2fx Drain)" % diff_mult_val) if selected_ch == 4 else GameState.L("Ekstrem Puncak (%.2fx Drain)" % diff_mult_val, "Extreme Siege (%.2fx Drain)" % diff_mult_val))))
	if is_open:
		var done_tag: String = GameState.L("  •  ✓ TAMAT", "  •  ✓ CLEARED") if GameState.is_chapter_completed(selected_ch) else ""
		ch_title_lbl.text = "%s  •  [%s]%s" % [title_s, loc_s, done_tag]
		ch_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.85, 0.34, 1.0))
		ch_desc_lbl.text = "%s\n%s  •  %s" % [
			desc_s,
			GameState.L("Durasi: 10 Hari (LVL 1 ➔ LVL 5)", "Duration: 10 Days (LVL 1 ➔ LVL 5)"),
			GameState.L("Tingkat Risiko: ", "Threat Scale: ") + diff_badge
		]
		btn_start_ch.disabled = false
		btn_start_ch.text = GameState.L("▶ MULAI CHAPTER %d", "▶ START CHAPTER %d") % selected_ch
		btn_start_ch.add_theme_stylebox_override("normal", _make_style(Color(0.12, 0.38, 0.22, 0.98), Color(0.45, 0.98, 0.62, 1.0)))
		btn_start_ch.add_theme_stylebox_override("hover", _make_style(Color(0.16, 0.48, 0.28, 1.0), Color(0.65, 1.0, 0.78, 1.0)))
	else:
		ch_title_lbl.text = GameState.L("🔒 %s — BELUM TERBUKA", "🔒 %s — LOCKED") % title_s
		ch_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.56, 0.42, 1.0))
		ch_desc_lbl.text = "%s\n%s" % [
			desc_s,
			GameState.L("Syarat Buka: Tamatkan Chapter %d (atau aktifkan Mode Demo di bawah).", "Unlock Requirement: Clear Chapter %d (or toggle Demo Mode below).") % (selected_ch - 1)
		]
		btn_start_ch.disabled = true
		btn_start_ch.text = GameState.L("🔒 CHAPTER TERKUNCI", "🔒 CHAPTER LOCKED")
		btn_start_ch.add_theme_stylebox_override("normal", _make_style(Color(0.18, 0.16, 0.18, 0.85), Color(0.48, 0.28, 0.28, 0.85)))

func _on_start_selected_chapter() -> void:
	var max_unlocked: int = 5 if demo_unlock_all else GameState.highest_unlocked_chapter
	if selected_ch > max_unlocked:
		SynthAudio.play(sfx_player, "hammer_miss", GameState.sfx_volume * 0.8)
		return
	SynthAudio.play(sfx_player, "light_click", GameState.sfx_volume)
	visible = false
	chapter_selected.emit(selected_ch)

func _on_back_pressed() -> void:
	SynthAudio.play(sfx_player, "light_click", GameState.sfx_volume * 0.7)
	visible = false
	cancelled.emit()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
			_on_back_pressed()
			get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not visible:
		return
	anim_t += delta
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0.0, 0.0, 1280.0, 720.0), Color(0.01, 0.01, 0.02, 0.88), true)
	draw_rect(CARD_RECT, Color(0.09, 0.08, 0.08, 0.98), true)
	draw_rect(CARD_RECT, Color(0.86, 0.64, 0.24, 0.96), false, 3.0)

	var max_unlocked: int = 5 if demo_unlock_all else GameState.highest_unlocked_chapter
	var is_open: bool = (selected_ch <= max_unlocked)
	_draw_chapter_preview(selected_ch)
	if not is_open:
		draw_rect(PREVIEW_RECT, Color(0.02, 0.02, 0.03, 0.74), true)
		var fnt: Font = ThemeDB.fallback_font
		if fnt != null:
			draw_string(fnt, Vector2(PREVIEW_RECT.position.x, PREVIEW_RECT.get_center().y + 6.0), GameState.L("🔒 CHAPTER BELUM TERBUKA", "🔒 CHAPTER LOCKED"), HORIZONTAL_ALIGNMENT_CENTER, PREVIEW_RECT.size.x, 24, Color(0.98, 0.82, 0.34, 1.0))
	draw_rect(PREVIEW_RECT, Color(0.45, 0.52, 0.62, 0.85), false, 2.0)

func _draw_chapter_preview(ch: int) -> void:
	var r := PREVIEW_RECT
	if ch == 1:
		# Kamar 404: Dinding kayu, jendela kota, lampu gantung & pintu 404
		draw_rect(r, Color(0.24, 0.18, 0.12, 1.0), true)
		draw_rect(Rect2(r.position.x, r.end.y - 54.0, r.size.x, 54.0), Color(0.16, 0.11, 0.08, 1.0), true)
		draw_rect(Rect2(r.position.x + 80.0, r.position.y + 42.0, 92.0, 180.0), Color(0.32, 0.20, 0.12, 1.0), true)
		draw_rect(Rect2(r.position.x + 360.0, r.position.y + 46.0, 200.0, 120.0), Color(0.26, 0.42, 0.52, 1.0), true)
		draw_line(Vector2(r.get_center().x, r.position.y), Vector2(r.get_center().x, r.position.y + 48.0), Color(0.08, 0.08, 0.08, 1.0), 3.0)
		draw_circle(Vector2(r.get_center().x, r.position.y + 52.0), 8.0, Color(1.0, 0.92, 0.52, 1.0))
		draw_rect(Rect2(r.end.x - 220.0, r.end.y - 94.0, 170.0, 44.0), Color(0.24, 0.46, 0.24, 1.0), true)
	elif ch == 2:
		# Pos Lobi Bawah: Gerbang besi, kaca gelap, & panel sekring berkedip
		draw_rect(r, Color(0.12, 0.15, 0.22, 1.0), true)
		for gx in range(int(r.position.x + 60.0), int(r.position.x + 260.0), 26):
			draw_line(Vector2(float(gx), r.position.y + 24.0), Vector2(float(gx), r.end.y - 24.0), Color(0.35, 0.40, 0.48, 0.85), 5.0)
		draw_rect(Rect2(r.end.x - 240.0, r.position.y + 54.0, 110.0, 140.0), Color(0.20, 0.24, 0.30, 1.0), true)
		var b: bool = fmod(anim_t, 1.0) < 0.5
		draw_circle(Vector2(r.end.x - 205.0, r.position.y + 84.0), 7.0, Color(1.0, 0.25, 0.20, 1.0) if b else Color(0.35, 0.1, 0.1, 1.0))
		draw_circle(Vector2(r.end.x - 170.0, r.position.y + 84.0), 7.0, Color(0.98, 0.78, 0.22, 1.0))
	elif ch == 3:
		# Basement & Terowongan: Pipa industri, boiler, katup merah & kabut uap kimia hijau
		draw_rect(r, Color(0.10, 0.16, 0.11, 1.0), true)
		draw_rect(Rect2(r.position.x, r.position.y + 38.0, r.size.x, 30.0), Color(0.26, 0.32, 0.28, 1.0), true)
		draw_rect(Rect2(r.position.x + 120.0, r.position.y + 88.0, 130.0, 150.0), Color(0.16, 0.22, 0.18, 1.0), true)
		draw_circle(Vector2(r.position.x + 185.0, r.position.y + 150.0), 22.0, Color(0.72, 0.24, 0.18, 1.0))
		draw_rect(Rect2(r.position.x + 360.0, r.position.y + 94.0, 200.0, 130.0), Color(0.06, 0.09, 0.07, 1.0), true)
		for vy in range(int(r.position.y + 110.0), int(r.position.y + 220.0), 22):
			draw_line(Vector2(r.position.x + 360.0, float(vy)), Vector2(r.position.x + 560.0, float(vy)), Color(0.24, 0.28, 0.25, 1.0), 4.0)
		var ma: float = 0.22 + 0.10 * sin(anim_t * 2.5)
		draw_rect(Rect2(r.position.x, r.end.y - 60.0, r.size.x, 60.0), Color(0.25, 0.85, 0.36, ma), true)
	elif ch == 4:
		# Atap Apartemen (Rooftop): Langit badai, tenda shelter atap, menara radio & peti airdrop
		draw_rect(r, Color(0.07, 0.11, 0.20, 1.0), true)
		draw_rect(Rect2(r.position.x, r.end.y - 52.0, r.size.x, 52.0), Color(0.22, 0.24, 0.28, 1.0), true)
		# Tenda dome kiri
		draw_colored_polygon(PackedVector2Array([
			Vector2(r.position.x + 70.0, r.end.y - 48.0),
			Vector2(r.position.x + 125.0, r.position.y + 125.0),
			Vector2(r.position.x + 215.0, r.position.y + 125.0),
			Vector2(r.position.x + 270.0, r.end.y - 48.0)
		]), Color(0.18, 0.30, 0.21, 1.0))
		# Peti airdrop + menara radio
		draw_rect(Rect2(r.position.x + 300.0, r.end.y - 102.0, 68.0, 54.0), Color(0.38, 0.30, 0.18, 1.0), true)
		draw_line(Vector2(r.get_center().x, r.position.y + 34.0), Vector2(r.get_center().x - 36.0, r.end.y - 52.0), Color(0.45, 0.50, 0.58, 1.0), 4.0)
		draw_line(Vector2(r.get_center().x, r.position.y + 34.0), Vector2(r.get_center().x + 36.0, r.end.y - 52.0), Color(0.45, 0.50, 0.58, 1.0), 4.0)
		var ba: float = 0.4 + 0.6 * absf(sin(anim_t * 4.0))
		draw_circle(Vector2(r.get_center().x, r.position.y + 34.0), 9.0, Color(1.0, 0.24, 0.20, ba))
	else:
		# Zona Karantina Militer: Tenda medis, kawat berduri, tirai biohazard, & koper vaksin
		draw_rect(r, Color(0.16, 0.10, 0.11, 1.0), true)
		draw_line(Vector2(r.position.x, r.position.y + 92.0), Vector2(r.end.x, r.position.y + 92.0), Color(0.55, 0.58, 0.62, 0.7), 2.5)
		draw_colored_polygon(PackedVector2Array([
			Vector2(r.position.x + 120.0, r.end.y - 36.0),
			Vector2(r.position.x + 150.0, r.position.y + 110.0),
			Vector2(r.position.x + 260.0, r.position.y + 110.0),
			Vector2(r.position.x + 290.0, r.end.y - 36.0)
		]), Color(0.22, 0.28, 0.22, 1.0))
		for sx in [40.0, 80.0, 820.0, 860.0]:
			draw_rect(Rect2(r.position.x + sx, r.position.y, 26.0, r.size.y), Color(0.75, 0.88, 0.90, 0.22), true)
		var sa: float = 0.4 + 0.6 * absf(sin(anim_t * 5.0))
		draw_circle(Vector2(r.get_center().x, r.position.y + 44.0), 14.0, Color(1.0, 0.22, 0.18, sa))
		draw_rect(Rect2(r.get_center().x - 60.0, r.end.y - 84.0, 120.0, 54.0), Color(0.28, 0.34, 0.40, 1.0), true)
