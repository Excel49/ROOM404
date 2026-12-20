extends Control
## RoomLampOverlay.gd
## Lampu Gantung Interaktif Kamar 404 (berayun fisik, kerucut cahaya hangat, & mode gelap/senyap malam).

var swing_angle: float = 0.0
var swing_vel: float = 0.0
var flicker_t: float = 0.0
var _last_lamp_state: bool = false
var _last_night_state: bool = false

func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = Vector2(1280.0, 720.0)
	custom_minimum_size = Vector2(1280.0, 720.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_last_lamp_state = GameState.room_lamp_on
	_last_night_state = GameState.is_night_time

func trigger_swing(impulse: float = 0.16) -> void:
	swing_vel += impulse if swing_angle <= 0.0 else -impulse
	queue_redraw()

func _process(delta: float) -> void:
	if not visible:
		return
	flicker_t += delta
	var dirty: bool = false
	if _last_lamp_state != GameState.room_lamp_on or _last_night_state != GameState.is_night_time:
		_last_lamp_state = GameState.room_lamp_on
		_last_night_state = GameState.is_night_time
		dirty = true

	if absf(swing_angle) > 0.0008 or absf(swing_vel) > 0.0008:
		var spring_acc: float = -18.0 * swing_angle - 2.6 * swing_vel
		swing_vel += spring_acc * delta
		swing_angle += swing_vel * delta
		dirty = true
	else:
		swing_angle = 0.0
		swing_vel = 0.0

	var has_short_ev: bool = GameState.has_unresolved_room_event() and str(GameState.current_room_event.get("id", "")) == "short_circuit"
	if GameState.room_lamp_on or dirty or has_short_ev:
		queue_redraw()

func _draw() -> void:
	var lamp_on: bool = GameState.room_lamp_on
	var is_night: bool = GameState.is_night_time

	# Mode Gelap / Senyap Malam saat lampu dimatikan
	if not lamp_on and is_night:
		draw_rect(Rect2(0.0, 0.0, 1280.0, 720.0), Color(0.02, 0.04, 0.11, 0.28), true)

	var pivot := Vector2(640.0, 0.0)
	var cord_len: float = 85.0
	var dir := Vector2(sin(swing_angle), cos(swing_angle))
	var perp := Vector2(dir.y, -dir.x)

	var shade_top := pivot + dir * cord_len
	var shade_bot := pivot + dir * (cord_len + 27.0)
	var bulb_pos := pivot + dir * (cord_len + 29.0)

	var has_short: bool = GameState.has_unresolved_room_event() and str(GameState.current_room_event.get("id", "")) == "short_circuit"
	var ch2_dip: bool = (GameState.current_chapter == 2 and fmod(flicker_t, 5.2) < 0.12) or (has_short and fmod(flicker_t, 1.15) < 0.14)
	# Kerucut cahaya hangat saat lampu menyala
	if lamp_on:
		var pulse: float = 0.94 + 0.06 * sin(flicker_t * 14.0) + 0.03 * sin(flicker_t * 31.0)
		if ch2_dip:
			pulse *= 0.18
		var cone_alpha_top: float = (0.24 if is_night else 0.14) * pulse
		var cone_alpha_bot: float = 0.02 * pulse
		var cone_pts := PackedVector2Array([
			shade_bot - perp * 52.0,
			shade_bot + perp * 52.0,
			Vector2(640.0 + sin(swing_angle) * 320.0 + 340.0, 690.0),
			Vector2(640.0 + sin(swing_angle) * 320.0 - 340.0, 690.0)
		])
		var cone_cols := PackedColorArray([
			Color(1.0, 0.86, 0.42, cone_alpha_top),
			Color(1.0, 0.86, 0.42, cone_alpha_top),
			Color(1.0, 0.78, 0.30, cone_alpha_bot),
			Color(1.0, 0.78, 0.30, cone_alpha_bot)
		])
		draw_polygon(cone_pts, cone_cols)
		draw_circle(bulb_pos, 58.0, Color(1.0, 0.88, 0.45, (0.22 if is_night else 0.12) * pulse))
		draw_circle(bulb_pos, 26.0, Color(1.0, 0.94, 0.68, 0.38 * pulse))

	# Kabel gantung
	draw_line(pivot, shade_top, Color(0.08, 0.07, 0.07, 1.0), 4.0)

	# Tali sakelar tarik kecil di samping kap lampu
	var pull_top := shade_bot + perp * 34.0
	var pull_bot := pull_top + dir * 24.0
	draw_line(pull_top, pull_bot, Color(0.75, 0.70, 0.58, 0.9), 1.8)
	draw_circle(pull_bot, 3.2, Color(0.96, 0.82, 0.34, 1.0) if lamp_on else Color(0.55, 0.55, 0.58, 0.95))

	var ch: int = GameState.current_chapter
	# Kap / Fitting Lampu Khas Chapter!
	if ch == 2 or ch == 5:
		# Lampu Neon Panjang Lobi (Ch.2) / Strip Bunker Karantina (Ch.5)
		var bar_pts := PackedVector2Array([
			shade_bot - perp * 72.0 - dir * 10.0,
			shade_bot + perp * 72.0 - dir * 10.0,
			shade_bot + perp * 76.0,
			shade_bot - perp * 76.0
		])
		draw_colored_polygon(bar_pts, Color(0.18, 0.20, 0.24, 1.0))
		draw_polyline(PackedVector2Array([bar_pts[0], bar_pts[1], bar_pts[2], bar_pts[3], bar_pts[0]]), Color(0.06, 0.07, 0.09, 1.0), 2.5)
		var tube_col := (Color(0.35, 0.40, 0.48, 0.70) if ch2_dip else Color(0.90, 0.97, 1.0, 1.0)) if (lamp_on and ch == 2) else (Color(1.0, 0.42, 0.38, 1.0) if lamp_on else Color(0.55, 0.58, 0.62, 1.0))
		draw_line(bulb_pos - perp * 62.0, bulb_pos + perp * 62.0, tube_col, 7.0)
	elif ch == 4:
		# Lentera Shelter Atap (tiang/gantungan lentera hangat tahan hujan)
		var l_top := shade_top - perp * 22.0
		var l_pts := PackedVector2Array([
			l_top,
			shade_top + perp * 22.0,
			shade_bot + perp * 30.0,
			shade_bot - perp * 30.0
		])
		draw_colored_polygon(l_pts, Color(0.22, 0.30, 0.24, 1.0))
		draw_rect(Rect2(bulb_pos.x - 12.0, bulb_pos.y - 12.0, 24.0, 24.0), Color(1.0, 0.88, 0.48, 1.0) if lamp_on else Color(0.48, 0.50, 0.52, 0.9), true)
	else:
		# Kap lampu trapesium (Ch.1 Kamar / Ch.3 Sangkar Industri Basement)
		var shade_pts := PackedVector2Array([
			shade_top - perp * 35.0,
			shade_top + perp * 35.0,
			shade_bot + perp * 55.0,
			shade_bot - perp * 55.0
		])
		draw_colored_polygon(shade_pts, Color(0.18, 0.24, 0.19, 1.0) if ch == 3 else Color(0.24, 0.24, 0.27, 1.0))
		draw_polyline(PackedVector2Array([shade_pts[0], shade_pts[1], shade_pts[2], shade_pts[3], shade_pts[0]]), Color(0.09, 0.09, 0.11, 1.0), 3.0)
		var bulb_col := Color(1.0, 0.96, 0.74, 1.0) if lamp_on else Color(0.74, 0.72, 0.70, 1.0)
		draw_circle(bulb_pos, 10.5, bulb_col)
		draw_arc(bulb_pos, 10.5, 0.0, TAU, 16, Color(0.18, 0.16, 0.14, 0.8), 1.5)
		if ch == 3:
			draw_arc(bulb_pos, 14.5, 0.0, PI, 12, Color(0.25, 0.30, 0.26, 0.95), 2.5)
