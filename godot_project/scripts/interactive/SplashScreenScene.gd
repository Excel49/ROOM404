extends Control
## SplashScreenScene.gd
## Layar Splash Sinematik ROOM 404 dengan Animasi Pintu Retak Bercahaya,
## Partikel Bara Api, Efek CRT, & Audio Intro sebelum masuk ke Menu Utama.

signal splash_finished

const SynthAudio = preload("res://scripts/interactive/SynthAudio.gd")

var sfx_player: AudioStreamPlayer = null
var elapsed: float = 0.0
const TOTAL_DURATION: float = 4.2
var slam_played: bool = false
var chime_played: bool = false
var finishing: bool = false
var embers: Array[Dictionary] = []

func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = Vector2(1280.0, 720.0)
	custom_minimum_size = Vector2(1280.0, 720.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	sfx_player = AudioStreamPlayer.new()
	add_child(sfx_player)

	for i in range(28):
		embers.append({
			"x": randf_range(120.0, 1160.0),
			"y": randf_range(40.0, 700.0),
			"vy": randf_range(18.0, 46.0),
			"vx": randf_range(-12.0, 12.0),
			"r": randf_range(1.4, 3.2),
			"a": randf_range(0.25, 0.75)
		})

func _exit_tree() -> void:
	if sfx_player != null:
		sfx_player.stop()
		sfx_player.stream = null

func play_splash() -> void:
	elapsed = 0.0
	slam_played = false
	chime_played = false
	finishing = false
	modulate = Color(1.0, 1.0, 1.0, 1.0)
	visible = true
	SynthAudio.play(sfx_player, "heartbeat", GameState.sfx_volume * 0.85)
	queue_redraw()

func _finish_splash() -> void:
	if finishing:
		return
	finishing = true
	visible = false
	splash_finished.emit()

func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and elapsed >= 0.75:
			SynthAudio.play(sfx_player, "light_click", GameState.sfx_volume * 0.6)
			_finish_splash()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and elapsed >= 0.75:
			if k.keycode in [KEY_SPACE, KEY_ENTER, KEY_ESCAPE]:
				SynthAudio.play(sfx_player, "light_click", GameState.sfx_volume * 0.6)
				_finish_splash()
			get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not visible:
		return
	elapsed += delta

	for e in embers:
		e["y"] = float(e["y"]) - float(e["vy"]) * delta
		e["x"] = float(e["x"]) + (float(e["vx"]) + sin(elapsed * 2.4 + float(e["y"]) * 0.02) * 8.0) * delta
		if float(e["y"]) < -10.0:
			e["y"] = 730.0
			e["x"] = randf_range(120.0, 1160.0)

	if not chime_played and elapsed >= 0.85:
		chime_played = true
		SynthAudio.play(sfx_player, "powerup_8bit", GameState.sfx_volume * 0.75)
	if not slam_played and elapsed >= 1.55:
		slam_played = true
		SynthAudio.play(sfx_player, "door_slam", GameState.sfx_volume * 0.7)

	if elapsed >= TOTAL_DURATION:
		_finish_splash()
		return
	queue_redraw()

func _draw() -> void:
	var fade_out: float = 1.0
	if elapsed > 3.45:
		fade_out = clampf(1.0 - (elapsed - 3.45) / 0.75, 0.0, 1.0)

	# 1. Latar gelap bertingkat dengan aura merah halus (tanpa lingkaran keras)
	draw_rect(Rect2(0.0, 0.0, 1280.0, 720.0), Color(0.03, 0.02, 0.03, fade_out), true)
	var pulse: float = 0.65 + 0.35 * sin(elapsed * 4.2)
	for ring_i in range(6):
		var rad: float = 110.0 + float(ring_i) * 85.0
		var ring_a: float = (0.045 - float(ring_i) * 0.006) * pulse * fade_out
		draw_circle(Vector2(640.0, 310.0), rad, Color(0.58, 0.10, 0.08, maxf(0.0, ring_a)))

	# 2. Partikel bara api melayang
	for e in embers:
		draw_circle(Vector2(float(e["x"]), float(e["y"])), float(e["r"]), Color(1.0, 0.62, 0.20, float(e["a"]) * fade_out))

	# 3. Sudut bingkai sinematik tipis
	var brk_col := Color(0.82, 0.62, 0.24, 0.45 * fade_out)
	draw_line(Vector2(56.0, 48.0), Vector2(116.0, 48.0), brk_col, 2.0)
	draw_line(Vector2(56.0, 48.0), Vector2(56.0, 108.0), brk_col, 2.0)
	draw_line(Vector2(1224.0, 48.0), Vector2(1164.0, 48.0), brk_col, 2.0)
	draw_line(Vector2(1224.0, 48.0), Vector2(1224.0, 108.0), brk_col, 2.0)
	draw_line(Vector2(56.0, 672.0), Vector2(116.0, 672.0), brk_col, 2.0)
	draw_line(Vector2(56.0, 672.0), Vector2(56.0, 612.0), brk_col, 2.0)
	draw_line(Vector2(1224.0, 672.0), Vector2(1164.0, 672.0), brk_col, 2.0)
	draw_line(Vector2(1224.0, 672.0), Vector2(1224.0, 612.0), brk_col, 2.0)

	# 4. Efek garis CRT scanline halus
	for sy in range(0, 720, 6):
		draw_line(Vector2(0.0, float(sy)), Vector2(1280.0, float(sy)), Color(0.0, 0.0, 0.0, 0.16 * fade_out), 1.0)

	var fnt: Font = ThemeDB.fallback_font

	# 5. Emblem Pintu 404 dengan celah cahaya dramatis & palang barikade
	var logo_u: float = clampf((elapsed - 0.30) / 0.70, 0.0, 1.0)
	var logo_ease: float = 1.0 - pow(1.0 - logo_u, 3.0)
	if logo_u > 0.0:
		var cx: float = 640.0
		var cy: float = 266.0
		var sc: float = lerpf(0.74, 1.0, logo_ease)
		var door_w: float = 112.0 * sc
		var door_h: float = 160.0 * sc
		var door_r := Rect2(cx - door_w * 0.5, cy - door_h * 0.5, door_w, door_h)

		# Sorot cahaya di lantai dari balik pintu
		var crack_u: float = clampf((elapsed - 1.25) / 0.65, 0.0, 1.0)
		if crack_u > 0.0:
			var beam := PackedVector2Array([
				Vector2(door_r.position.x + 6.0, door_r.end.y),
				Vector2(door_r.end.x - 6.0, door_r.end.y),
				Vector2(cx + 150.0, door_r.end.y + 62.0),
				Vector2(cx - 150.0, door_r.end.y + 62.0)
			])
			draw_colored_polygon(beam, Color(1.0, 0.78, 0.28, 0.14 * crack_u * fade_out))

		# Kusen & daun pintu
		draw_rect(door_r.grow(5.0), Color(0.10, 0.06, 0.05, logo_ease * fade_out), true)
		draw_rect(door_r, Color(0.24, 0.14, 0.09, logo_ease * fade_out), true)
		# Panel kayu pintu
		draw_rect(Rect2(door_r.position.x + 14.0 * sc, door_r.position.y + 52.0 * sc, door_w - 28.0 * sc, 42.0 * sc), Color(0.18, 0.10, 0.06, logo_ease * fade_out), true)
		draw_rect(Rect2(door_r.position.x + 14.0 * sc, door_r.position.y + 104.0 * sc, door_w - 28.0 * sc, 42.0 * sc), Color(0.18, 0.10, 0.06, logo_ease * fade_out), true)
		draw_rect(door_r, Color(0.96, 0.76, 0.28, logo_ease * fade_out), false, 3.0)

		# Palang kayu barikade miring
		draw_line(Vector2(door_r.position.x - 6.0, door_r.end.y - 44.0 * sc), Vector2(door_r.end.x + 6.0, door_r.end.y - 58.0 * sc), Color(0.48, 0.30, 0.16, logo_ease * fade_out), 9.0 * sc)
		draw_line(Vector2(door_r.position.x - 6.0, door_r.end.y - 44.0 * sc), Vector2(door_r.end.x + 6.0, door_r.end.y - 58.0 * sc), Color(0.14, 0.08, 0.04, logo_ease * fade_out), 2.0)

		# Plakat angka 404
		var plate_r := Rect2(cx - 34.0 * sc, cy - 58.0 * sc, 68.0 * sc, 26.0 * sc)
		draw_rect(plate_r, Color(0.90, 0.70, 0.22, logo_ease * fade_out), true)
		if fnt != null:
			draw_string_outline(fnt, plate_r.position + Vector2(0.0, 20.0 * sc), "404", HORIZONTAL_ALIGNMENT_CENTER, plate_r.size.x, int(19.0 * sc), 2, Color(0.96, 0.80, 0.30, 0.55 * fade_out))
			draw_string(fnt, plate_r.position + Vector2(0.0, 20.0 * sc), "404", HORIZONTAL_ALIGNMENT_CENTER, plate_r.size.x, int(19.0 * sc), Color(0.10, 0.06, 0.04, logo_ease * fade_out))
		draw_circle(Vector2(door_r.end.x - 16.0 * sc, cy + 8.0 * sc), 5.0 * sc, Color(0.98, 0.84, 0.34, logo_ease * fade_out))

	# 6. Judul Utama ROOM 404 dengan bayangan & outline tebal
	var title_u: float = clampf((elapsed - 0.90) / 0.60, 0.0, 1.0)
	if title_u > 0.0 and fnt != null:
		draw_string_outline(fnt, Vector2(0.0, 422.0), "ROOM 404", HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 56, 6, Color(0.0, 0.0, 0.0, 0.88 * title_u * fade_out))
		draw_string(fnt, Vector2(0.0, 422.0), "ROOM 404", HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 56, Color(0.98, 0.86, 0.36, title_u * fade_out))
		var sub_splash := GameState.L("60 DETIK BERTAHAN HIDUP • LANTAI 4 LOCKDOWN", "60 SECONDS SURVIVAL • 4TH FLOOR LOCKDOWN")
		draw_string_outline(fnt, Vector2(0.0, 458.0), sub_splash, HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 17, 4, Color(0.0, 0.0, 0.0, 0.88 * title_u * fade_out))
		draw_string(fnt, Vector2(0.0, 458.0), sub_splash, HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 17, Color(0.94, 0.90, 0.82, title_u * fade_out))

	# 7. Peringatan darurat & progress bar
	var sub_u: float = clampf((elapsed - 1.55) / 0.55, 0.0, 1.0)
	if sub_u > 0.0 and fnt != null:
		var warn_splash := GameState.L("⚠️ JANGAN BUKA PINTU UNTUK SIAPA PUN.", "⚠️ DO NOT OPEN THE DOOR FOR ANYONE.")
		draw_string_outline(fnt, Vector2(0.0, 498.0), warn_splash, HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 15, 4, Color(0.0, 0.0, 0.0, 0.90 * sub_u * fade_out))
		draw_string(fnt, Vector2(0.0, 498.0), warn_splash, HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 15, Color(1.0, 0.46, 0.40, sub_u * fade_out))

	var bar_prog: float = clampf(elapsed / 3.4, 0.0, 1.0)
	draw_rect(Rect2(450.0, 528.0, 380.0, 7.0), Color(0.18, 0.14, 0.14, 0.85 * fade_out), true)
	draw_rect(Rect2(450.0, 528.0, 380.0 * bar_prog, 7.0), Color(0.96, 0.74, 0.24, 0.95 * fade_out), true)

	if elapsed >= 0.75 and fnt != null:
		var skip_splash := GameState.L("Klik atau tekan [SPASI] untuk lewati", "Click or press [SPACE] to skip")
		draw_string_outline(fnt, Vector2(0.0, 684.0), skip_splash, HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 13, 3, Color(0.0, 0.0, 0.0, 0.82 * fade_out))
		draw_string(fnt, Vector2(0.0, 684.0), skip_splash, HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 13, Color(0.84, 0.84, 0.88, 0.82 * fade_out))
