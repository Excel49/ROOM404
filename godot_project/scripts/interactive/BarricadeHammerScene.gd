extends Control
## BarricadeHammerScene.gd
## Fase 4B: Mini-Game Memperkuat Pintu Kamar 404 — Pasang Papan Kayu & Pukul 6 Paku Baja
## dengan Timing Meter Akurasi Palu (Perfect / Good / Miss + Risiko Jari Terketuk!).

signal barricade_finished(barricade_gain: int)
signal barricade_cancelled

const SynthAudio = preload("res://scripts/interactive/SynthAudio.gd")

const CARD_RECT := Rect2(180.0, 56.0, 920.0, 608.0)
const DOOR_RECT := Rect2(430.0, 138.0, 420.0, 350.0)
const METER_RECT := Rect2(350.0, 514.0, 580.0, 34.0)

var sfx_player: AudioStreamPlayer = null

var title_lbl: Label = null
var sub_lbl: Label = null
var rating_lbl: Label = null
var btn_strike: Button = null
var btn_cancel: Button = null

var phase: String = "place_plank" # "place_plank" | "hammering" | "done"
var plank_pos: Vector2 = Vector2(280.0, 320.0)
var dragging_plank: bool = false
var plank_target := Vector2(640.0, 310.0)

var nails: Array[Dictionary] = []
var active_nail_idx: int = 0
var cursor_u: float = 0.1
var cursor_dir: float = 1.0
var cursor_speed: float = 1.38

var total_gain: int = 0
var thumb_hurt: bool = false
var hammer_swing_t: float = 0.0
var shake_t: float = 0.0
var hurt_flash_t: float = 0.0
var splinters: Array[Dictionary] = []
var done_wait_t: float = 0.0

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
	st.content_margin_top = 6.0
	st.content_margin_bottom = 6.0
	return st

func _build_ui() -> void:
	title_lbl = Label.new()
	title_lbl.position = Vector2(200.0, 64.0)
	title_lbl.size = Vector2(880.0, 34.0)
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.add_theme_font_size_override("font_size", 22)
	title_lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.28, 1.0))
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title_lbl)

	sub_lbl = Label.new()
	sub_lbl.position = Vector2(190.0, 98.0)
	sub_lbl.size = Vector2(900.0, 44.0)
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_lbl.add_theme_font_size_override("font_size", 14)
	sub_lbl.add_theme_color_override("font_color", Color(0.90, 0.88, 0.80, 1.0))
	sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sub_lbl)

	rating_lbl = Label.new()
	rating_lbl.position = Vector2(310.0, 474.0)
	rating_lbl.size = Vector2(660.0, 36.0)
	rating_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rating_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rating_lbl.add_theme_font_size_override("font_size", 18)
	rating_lbl.add_theme_color_override("font_color", Color(0.48, 0.98, 0.65, 1.0))
	rating_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rating_lbl)

	btn_strike = Button.new()
	btn_strike.position = Vector2(340.0, 566.0)
	btn_strike.size = Vector2(390.0, 68.0)
	btn_strike.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn_strike.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_strike.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_strike.focus_mode = Control.FOCUS_NONE
	btn_strike.add_theme_font_size_override("font_size", 18)
	btn_strike.add_theme_stylebox_override("normal", _make_style(Color(0.32, 0.20, 0.08, 0.96), Color(0.98, 0.78, 0.26, 0.96)))
	btn_strike.add_theme_stylebox_override("hover", _make_style(Color(0.44, 0.28, 0.11, 1.0), Color(1.0, 0.90, 0.45, 1.0)))
	btn_strike.pressed.connect(_on_strike_pressed)
	add_child(btn_strike)

	btn_cancel = Button.new()
	btn_cancel.position = Vector2(746.0, 566.0)
	btn_cancel.size = Vector2(194.0, 68.0)
	btn_cancel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn_cancel.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_cancel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_cancel.focus_mode = Control.FOCUS_NONE
	btn_cancel.add_theme_font_size_override("font_size", 16)
	btn_cancel.add_theme_stylebox_override("normal", _make_style(Color(0.44, 0.11, 0.12, 0.96), Color(0.98, 0.42, 0.42, 0.95)))
	btn_cancel.add_theme_stylebox_override("hover", _make_style(Color(0.58, 0.15, 0.16, 1.0), Color(1.0, 0.62, 0.62, 1.0)))
	btn_cancel.pressed.connect(_on_cancel_pressed)
	add_child(btn_cancel)

func open_barricade_game() -> void:
	phase = "place_plank"
	plank_pos = Vector2(292.0, 315.0)
	dragging_plank = false
	active_nail_idx = 0
	cursor_u = 0.12
	cursor_dir = 1.0
	cursor_speed = 1.35
	total_gain = 0
	thumb_hurt = false
	hammer_swing_t = 0.0
	shake_t = 0.0
	hurt_flash_t = 0.0
	done_wait_t = 0.0
	splinters.clear()
	nails = [
		{"pos": Vector2(495.0, 235.0), "sunk": 0.0},
		{"pos": Vector2(640.0, 235.0), "sunk": 0.0},
		{"pos": Vector2(785.0, 235.0), "sunk": 0.0},
		{"pos": Vector2(495.0, 382.0), "sunk": 0.0},
		{"pos": Vector2(640.0, 382.0), "sunk": 0.0},
		{"pos": Vector2(785.0, 382.0), "sunk": 0.0}
	]
	visible = true
	refresh_labels()
	queue_redraw()

func refresh_labels() -> void:
	if title_lbl == null:
		return
	var hm := GameState.get_home_name()
	var hc := GameState.get_home_code()
	if GameState.current_chapter == 4:
		title_lbl.text = GameState.L("🔨 PENGAMAN TANGGA & TENDA ATAP (+RAKIT PIPA)", "🔨 SECURE ROOF HATCH & TENT (+REPAIR PIPE)")
	elif GameState.current_chapter >= 2:
		title_lbl.text = GameState.L("🔨 PERKUAT GERBANG %s (+RAKIT PIPA)", "🔨 REINFORCE %s GATE (+REPAIR PIPE)") % hc
	else:
		title_lbl.text = GameState.L("🔨 PERKUAT BARIKADE PINTU 404 (+RAKIT PIPA)", "🔨 REINFORCE DOOR 404 BARRICADE (+REPAIR PIPE)")
	btn_cancel.text = GameState.L("✖ BATAL", "✖ CANCEL")
	var is_steel: bool = (GameState.current_chapter >= 3)
	if phase == "place_plank":
		sub_lbl.text = GameState.L("Tahap 1: Seret (atau Klik) %s dari kiri ke tengah %s!", "Step 1: Drag (or Click) the %s onto the center of %s!") % [GameState.L("pelat penguat baja", "steel brace plate") if is_steel else GameState.L("palang kayu ek", "oak plank"), hm]
		rating_lbl.text = GameState.L("🔩 Pelat Baja Siap Dipasang...", "🔩 Steel Brace Ready to Mount...") if is_steel else GameState.L("🪵 Papan Siap Dipasang...", "🪵 Plank Ready to Mount...")
		btn_strike.text = GameState.L("🔩 PASANG PELAT BAJA [SPASI]", "🔩 MOUNT STEEL BRACE [SPACE]") if is_steel else GameState.L("🪵 PASANG PALANG PENGUAT [SPASI]", "🪵 MOUNT REINFORCE BAR [SPACE]")
	elif phase == "hammering":
		if is_steel:
			sub_lbl.text = GameState.L("Tahap 2: Tekan [SPASI] atau Klik [🔧 KENCANGKAN BAUT] tepat di ZONA HIJAU! (%d/6)", "Step 2: Press [SPACE] or Click [🔧 TIGHTEN BOLT] inside the GREEN ZONE! (%d/6)") % [active_nail_idx + 1]
			btn_strike.text = GameState.L("🔧 KENCANGKAN BAUT! [SPASI]", "🔧 TIGHTEN BOLT! [SPACE]")
		else:
			sub_lbl.text = GameState.L("Tahap 2: Tekan [SPASI] atau Klik [🔨 PUKUL PAKU] tepat saat penanda di ZONA HIJAU! (%d/6)", "Step 2: Press [SPACE] or Click [🔨 HAMMER NAIL] inside the GREEN ZONE! (%d/6)") % [active_nail_idx + 1]
			btn_strike.text = GameState.L("🔨 PUKUL PAKU! [SPASI]", "🔨 HAMMER NAIL! [SPACE]")
	btn_strike.size = Vector2(390.0, 68.0)
	btn_cancel.size = Vector2(194.0, 68.0)

func _mount_plank_now() -> void:
	if phase != "place_plank":
		return
	plank_pos = plank_target
	dragging_plank = false
	phase = "hammering"
	btn_cancel.disabled = true
	rating_lbl.text = GameState.L("🎯 Bidik Zona Hijau Tengah!", "🎯 Hit the Center Green Zone!")
	SynthAudio.play(sfx_player, "footstep", GameState.sfx_volume)
	refresh_labels()
	queue_redraw()

func _on_strike_pressed() -> void:
	if phase == "place_plank":
		_mount_plank_now()
		return
	if phase != "hammering" or active_nail_idx >= nails.size():
		return

	hammer_swing_t = 0.24
	var dist_center: float = absf(cursor_u - 0.5)
	var nail_pt: Vector2 = nails[active_nail_idx]["pos"]
	var is_steel: bool = (GameState.current_chapter >= 3)

	if dist_center <= 0.11:
		# PERFECT HIT
		total_gain += 7
		nails[active_nail_idx]["sunk"] = 1.0
		shake_t = 0.16
		rating_lbl.text = GameState.L("💥 SEMPURNA! (+7% Barikade)", "💥 PERFECT STRIKE! (+7% Barricade)")
		rating_lbl.add_theme_color_override("font_color", Color(0.38, 1.0, 0.58, 1.0))
		_spawn_splinters(nail_pt, Color(0.74, 0.90, 1.0, 1.0) if is_steel else Color(0.95, 0.84, 0.45, 1.0), 10)
		SynthAudio.play(sfx_player, "crate_pry" if is_steel else "hammer_hit", GameState.sfx_volume, 1.06, 1.15)
	elif dist_center <= 0.25:
		# GOOD HIT
		total_gain += 5
		nails[active_nail_idx]["sunk"] = 0.85
		shake_t = 0.10
		rating_lbl.text = GameState.L("✓ KUAT! (+5% Barikade)", "✓ SOLID HIT! (+5% Barricade)")
		rating_lbl.add_theme_color_override("font_color", Color(0.98, 0.86, 0.34, 1.0))
		_spawn_splinters(nail_pt, Color(0.64, 0.78, 0.92, 1.0) if is_steel else Color(0.76, 0.56, 0.32, 1.0), 6)
		SynthAudio.play(sfx_player, "hammer_hit", GameState.sfx_volume * 0.88, 1.05 if is_steel else 0.92, 1.15 if is_steel else 0.98)
	else:
		# MISS / THUMB GRAZED
		total_gain += 2
		thumb_hurt = true
		nails[active_nail_idx]["sunk"] = 0.45
		hurt_flash_t = 0.35
		rating_lbl.text = GameState.L("💢 MELESET! Jari terketuk palu! (+2% Barikade)", "💢 MISSED! Grazed your thumb! (+2% Barricade)")
		rating_lbl.add_theme_color_override("font_color", Color(1.0, 0.36, 0.34, 1.0))
		SynthAudio.play(sfx_player, "hammer_miss", GameState.sfx_volume)

	active_nail_idx += 1
	cursor_speed = minf(2.15, cursor_speed + 0.12)
	if active_nail_idx >= nails.size():
		phase = "done"
		done_wait_t = 0.0
		btn_strike.disabled = true
		var clamped_g: int = clampi(total_gain, 18, 42)
		total_gain = clamped_g
		GameState.reinforce_door_with_hammer(total_gain, thumb_hurt)
		sub_lbl.text = GameState.L("✓ Selesai! Barikade %s bertambah +%d%% & Pipa Besi dirawat!", "✓ Done! %s Barricade reinforced +%d%% & Iron Pipe serviced!") % [GameState.get_home_name(), total_gain]
	else:
		refresh_labels()
	queue_redraw()

func _on_cancel_pressed() -> void:
	if phase != "place_plank":
		return
	SynthAudio.play(sfx_player, "light_click", GameState.sfx_volume)
	visible = false
	btn_cancel.disabled = false
	btn_strike.disabled = false
	barricade_cancelled.emit()

func _spawn_splinters(pt: Vector2, col: Color, cnt: int) -> void:
	for _i in range(cnt):
		var a: float = randf() * TAU
		var s: float = randf_range(50.0, 170.0)
		splinters.append({"pos": pt, "vel": Vector2(cos(a), sin(a)) * s, "t": 0.32, "col": col})

func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if phase == "place_plank":
				var pr := Rect2(plank_pos - Vector2(95.0, 32.0), Vector2(190.0, 64.0))
				if mb.pressed and pr.has_point(mb.position):
					dragging_plank = true
				elif not mb.pressed and dragging_plank:
					dragging_plank = false
					if plank_pos.distance_to(plank_target) <= 180.0 or DOOR_RECT.has_point(mb.position):
						_mount_plank_now()
					else:
						plank_pos = Vector2(292.0, 315.0)
						queue_redraw()
			elif phase == "hammering" and mb.pressed and DOOR_RECT.has_point(mb.position):
				_on_strike_pressed()
	elif event is InputEventMouseMotion and dragging_plank:
		var mm := event as InputEventMouseMotion
		plank_pos = mm.position
		queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo:
			if k.keycode == KEY_SPACE or k.keycode == KEY_ENTER:
				_on_strike_pressed()
			elif k.keycode == KEY_ESCAPE and phase == "place_plank":
				_on_cancel_pressed()
			get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not visible:
		return
	if hammer_swing_t > 0.0:
		hammer_swing_t = maxf(0.0, hammer_swing_t - delta)
	if shake_t > 0.0:
		shake_t = maxf(0.0, shake_t - delta)
	if hurt_flash_t > 0.0:
		hurt_flash_t = maxf(0.0, hurt_flash_t - delta)

	for i in range(splinters.size() - 1, -1, -1):
		var sp: Dictionary = splinters[i]
		sp["t"] = float(sp["t"]) - delta
		sp["pos"] = (sp["pos"] as Vector2) + (sp["vel"] as Vector2) * delta
		if float(sp["t"]) <= 0.0:
			splinters.remove_at(i)

	if phase == "hammering":
		cursor_u += cursor_dir * cursor_speed * delta
		if cursor_u >= 1.0:
			cursor_u = 1.0
			cursor_dir = -1.0
		elif cursor_u <= 0.0:
			cursor_u = 0.0
			cursor_dir = 1.0
		queue_redraw()
	elif phase == "done":
		done_wait_t += delta
		queue_redraw()
		if done_wait_t >= 1.15:
			visible = false
			btn_cancel.disabled = false
			btn_strike.disabled = false
			barricade_finished.emit(total_gain)
	elif hammer_swing_t > 0.0 or shake_t > 0.0 or hurt_flash_t > 0.0 or not splinters.is_empty():
		queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0.0, 0.0, 1280.0, 720.0), Color(0.01, 0.01, 0.02, 0.88), true)
	var shk := Vector2(randf_range(-6.0, 6.0), randf_range(-4.0, 4.0)) if shake_t > 0.0 else Vector2.ZERO

	draw_rect(Rect2(CARD_RECT.position + shk, CARD_RECT.size), Color(0.10, 0.09, 0.08, 0.98), true)
	draw_rect(Rect2(CARD_RECT.position + shk, CARD_RECT.size), Color(0.68, 0.45, 0.20, 0.95), false, 3.0)

	# Panel Pintu / Gerbang / Palka Atap Sesuai Chapter!
	var ch: int = GameState.current_chapter
	var door_cols: Array[Color] = [Color(0.26, 0.17, 0.11), Color(0.26, 0.17, 0.11), Color(0.18, 0.22, 0.28), Color(0.18, 0.24, 0.20), Color(0.20, 0.24, 0.28), Color(0.24, 0.20, 0.22)]
	var dr := Rect2(DOOR_RECT.position + shk, DOOR_RECT.size)
	draw_rect(dr, door_cols[clampi(ch, 1, 5)], true)
	draw_rect(dr, Color(0.08, 0.08, 0.10, 1.0), false, 5.0)
	if ch == 2:
		for sy in range(int(dr.position.y) + 18, int(dr.end.y) - 10, 24):
			draw_line(Vector2(dr.position.x + 8.0, float(sy)), Vector2(dr.end.x - 8.0, float(sy)), Color(0.32, 0.38, 0.46, 0.8), 2.5)
		draw_circle(dr.position + Vector2(dr.size.x * 0.5, 58.0), 10.0, Color(0.82, 0.68, 0.26, 1.0))
	elif ch == 3:
		# Palka Besi Terowongan Basement: rusuk baja horizontal & roda katup tengah
		for hy in range(int(dr.position.y) + 32, int(dr.end.y) - 24, 58):
			draw_line(Vector2(dr.position.x + 14.0, float(hy)), Vector2(dr.end.x - 14.0, float(hy)), Color(0.28, 0.36, 0.30, 0.9), 5.0)
		var wheel_c := dr.position + Vector2(dr.size.x * 0.5, 86.0)
		draw_circle(wheel_c, 22.0, Color(0.70, 0.24, 0.18, 1.0))
		draw_circle(wheel_c, 22.0, Color(0.10, 0.10, 0.12, 1.0), false, 3.0)
		draw_line(wheel_c - Vector2(18.0, 0.0), wheel_c + Vector2(18.0, 0.0), Color(0.12, 0.12, 0.12, 1.0), 3.0)
	elif ch == 4:
		# Palka Tangga Darurat Atap & Kerangka Tenda Shelter (Bukan Pintu Kamar!)
		draw_rect(Rect2(dr.position.x, dr.position.y, dr.size.x, 34.0), Color(0.82, 0.62, 0.14, 0.85), true)
		for hx in range(int(dr.position.x), int(dr.end.x) - 18, 38):
			draw_rect(Rect2(float(hx), dr.position.y, 18.0, 34.0), Color(0.10, 0.10, 0.12, 0.92), true)
		for rx in [dr.position.x + 28.0, dr.end.x - 42.0]:
			draw_rect(Rect2(rx, dr.position.y + 42.0, 14.0, 36.0), Color(0.45, 0.50, 0.58, 1.0), true)
		draw_rect(Rect2(dr.position.x + 34.0, dr.position.y + 92.0, dr.size.x - 68.0, 88.0), Color(0.15, 0.22, 0.17, 0.92), true)
		draw_rect(Rect2(dr.position.x + 34.0, dr.position.y + 92.0, dr.size.x - 68.0, 88.0), Color(0.42, 0.54, 0.44, 0.9), false, 3.0)
	elif ch == 5:
		draw_rect(Rect2(dr.position.x, dr.end.y - 36.0, dr.size.x, 36.0), Color(0.78, 0.62, 0.14, 0.85), true)
		draw_rect(Rect2(dr.end.x - 48.0, dr.position.y + 52.0, 22.0, 42.0), Color(0.14, 0.26, 0.34, 1.0), true)
	else:
		draw_circle(dr.position + Vector2(dr.size.x * 0.5, 58.0), 10.0, Color(0.82, 0.68, 0.26, 1.0))

	var is_steel_bar: bool = (ch >= 3)
	var bar_col := Color(0.32, 0.38, 0.44, 1.0) if is_steel_bar else Color(0.54, 0.35, 0.17, 1.0)
	var bar_border := Color(0.68, 0.76, 0.84, 1.0) if is_steel_bar else Color(0.30, 0.18, 0.08, 1.0)
	if phase == "place_plank":
		# Siluet posisi papan/pelat di pintu
		draw_rect(Rect2(DOOR_RECT.position.x + 25.0, 205.0, 370.0, 60.0), Color(0.95, 0.85, 0.40, 0.18), true)
		draw_rect(Rect2(DOOR_RECT.position.x + 25.0, 205.0, 370.0, 60.0), Color(0.98, 0.86, 0.34, 0.80), false, 2.0)
		draw_rect(Rect2(DOOR_RECT.position.x + 25.0, 352.0, 370.0, 60.0), Color(0.95, 0.85, 0.40, 0.18), true)
		draw_rect(Rect2(DOOR_RECT.position.x + 25.0, 352.0, 370.0, 60.0), Color(0.98, 0.86, 0.34, 0.80), false, 2.0)

		# Papan/Pelat yang bisa diseret
		var pr := Rect2(plank_pos - Vector2(95.0, 30.0), Vector2(190.0, 60.0))
		draw_rect(pr, bar_col, true)
		draw_rect(pr, Color(0.98, 0.84, 0.42, 1.0), false, 2.0)
	else:
		# 2 Papan Ek atau Pelat Baja Terpasang Melintang di Akses Shelter
		for py in [205.0, 352.0]:
			var p_rect := Rect2(dr.position.x + 20.0, py + shk.y, 380.0, 60.0)
			draw_rect(p_rect, bar_col, true)
			draw_rect(p_rect, bar_border, false, 3.0)

		# 6 Paku Baja (Ch.1-2) atau Baut Heksagonal Baja (Ch.3-5)
		for i in range(nails.size()):
			var nl: Dictionary = nails[i]
			var np: Vector2 = (nl["pos"] as Vector2) + shk
			var sunk: float = float(nl["sunk"])
			var stick_h: float = lerpf(26.0, 3.0, sunk)
			if i == active_nail_idx and phase == "hammering":
				draw_circle(np, 22.0, Color(0.38, 1.0, 0.58, 0.25))
			if is_steel_bar:
				draw_circle(np, 12.0, Color(0.45, 0.50, 0.58, 1.0))
				draw_line(np, np + Vector2(0.0, -stick_h * 0.72), Color(0.68, 0.74, 0.82, 1.0), 8.0)
				draw_rect(Rect2(np.x - 10.0, np.y - stick_h * 0.72 - 7.0, 20.0, 9.0), Color(0.86, 0.92, 0.98, 1.0), true)
				draw_rect(Rect2(np.x - 10.0, np.y - stick_h * 0.72 - 7.0, 20.0, 9.0), Color(0.24, 0.28, 0.34, 1.0), false, 1.5)
			else:
				draw_line(np, np + Vector2(0.0, -stick_h), Color(0.76, 0.82, 0.90, 1.0), 5.0)
				draw_rect(Rect2(np.x - 8.0, np.y - stick_h - 4.0, 16.0, 5.0), Color(0.88, 0.92, 0.98, 1.0), true)

		# Animasi Kepala Palu Mengayun pada Paku Aktif
		var hammer_idx: int = clampi(active_nail_idx, 0, nails.size() - 1)
		if hammer_swing_t > 0.0 and active_nail_idx > 0:
			hammer_idx = active_nail_idx - 1
		var target_np: Vector2 = (nails[hammer_idx]["pos"] as Vector2) + shk
		var swing_drop: float = sin((hammer_swing_t / 0.24) * PI) * 28.0 if hammer_swing_t > 0.0 else 0.0
		var hm_head := target_np + Vector2(24.0, -48.0 + swing_drop)
		draw_line(hm_head + Vector2(14.0, 6.0), hm_head + Vector2(78.0, 44.0), Color(0.58, 0.36, 0.16, 1.0), 10.0)
		draw_rect(Rect2(hm_head.x - 18.0, hm_head.y - 12.0, 36.0, 22.0), Color(0.66, 0.72, 0.80, 1.0), true)

	# Timing Meter Akurasi Palu (Merah - Kuning - HIJAU - Kuning - Merah)
	draw_rect(METER_RECT, Color(0.55, 0.14, 0.14, 0.95), true)
	draw_rect(Rect2(METER_RECT.position.x + METER_RECT.size.x * 0.25, METER_RECT.position.y, METER_RECT.size.x * 0.50, METER_RECT.size.y), Color(0.86, 0.66, 0.16, 0.95), true)
	draw_rect(Rect2(METER_RECT.position.x + METER_RECT.size.x * 0.39, METER_RECT.position.y, METER_RECT.size.x * 0.22, METER_RECT.size.y), Color(0.20, 0.86, 0.44, 0.98), true)
	draw_rect(METER_RECT, Color(0.94, 0.90, 0.82, 0.95), false, 2.0)

	var cx: float = METER_RECT.position.x + METER_RECT.size.x * cursor_u
	draw_rect(Rect2(cx - 4.0, METER_RECT.position.y - 6.0, 8.0, METER_RECT.size.y + 12.0), Color(1.0, 1.0, 1.0, 1.0), true)

	for sp in splinters:
		draw_circle(sp["pos"] as Vector2, 3.0, sp["col"] as Color)

	if hurt_flash_t > 0.0:
		draw_rect(Rect2(0.0, 0.0, 1280.0, 720.0), Color(0.95, 0.12, 0.12, hurt_flash_t * 0.55), true)
