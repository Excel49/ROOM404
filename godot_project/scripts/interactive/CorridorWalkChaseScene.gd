extends Control
## CorridorWalkChaseScene.gd
## Fase 2 (Overhauled): Animasi Karakter Penyintas (Raka/Siska/Bima) Berjalan Menyusuri
## Lorong Lantai 4 dari Pintu 404 Menuju Pintu Kamar / Troli Logistik, Lari Pulang,
## & Mini-Game Karakter Dikejar Kawanan Zombie Menuju Pintu 404!

signal walk_in_finished(target_id: String)
signal return_safe_finished
signal chase_finished(escaped: bool, hits_taken: int)

const SynthAudio = preload("res://scripts/interactive/SynthAudio.gd")

const STATION_X := {
	"404": 135.0,
	"401": 330.0,
	"402": 520.0,
	"corridor": 730.0,
	"403": 945.0,
	"405": 1135.0
}

const LANE_Y: Array[float] = [436.0, 502.0, 568.0]

var sfx_player: AudioStreamPlayer = null
var amb_player: AudioStreamPlayer = null

var char_textures: Dictionary = {}
var zombie_tex: Texture2D = null

var top_banner: Label = null
var sub_banner: Label = null
var btn_skip_walk: Button = null
var chase_hud: Control = null
var btn_dodge_up: Button = null
var btn_dodge_down: Button = null
var btn_swing_pipe: Button = null

var mode: String = "idle" # "walk_in" | "walk_back" | "chase"
var target_room_id: String = "401"
var last_visited_id: String = "corridor"
var carrying_pipe: bool = true
var pipe_swing_used: bool = false
var pipe_swing_anim: float = 0.0

var anim_t: float = 0.0
var scroll_x: float = 0.0
var step_accum: float = 0.0
var creak_played: bool = false
var slam_played: bool = false

# State Kejaran Zombie (Karakter berlari dari kanan menuju Pintu 404 di kiri!)
var chase_time_left: float = 8.0
const CHASE_DURATION: float = 8.0
var player_lane: int = 1 # 0=Jalur Atas, 1=Jalur Tengah, 2=Jalur Bawah
var player_y_cur: float = 502.0
var zombie_gap: float = 72.0 # 0..100 (0 = tertangkap!)
var hits_taken: int = 0
var hit_flash_t: float = 0.0
var heartbeat_accum: float = 0.0
var obstacles: Array[Dictionary] = []
var spawn_accum: float = 0.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280.0, 720.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	sfx_player = AudioStreamPlayer.new()
	add_child(sfx_player)
	amb_player = AudioStreamPlayer.new()
	add_child(amb_player)

	char_textures = {
		"raka": _load_tex_safe("res://assets/characters/char_raka.svg"),
		"siska": _load_tex_safe("res://assets/characters/char_siska.svg"),
		"bima": _load_tex_safe("res://assets/characters/char_bima.svg")
	}
	zombie_tex = _load_tex_safe("res://assets/characters/npc_zombie.svg")

	_build_ui()

func _load_tex_safe(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var res = load(res_path)
		if res is Texture2D:
			return res
	var abs_p := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_p):
		var img := Image.load_from_file(abs_p)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null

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

func _setup_safe_btn(b: Button, fsize: int) -> void:
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", fsize)

func _build_ui() -> void:
	top_banner = Label.new()
	top_banner.position = Vector2(60.0, 12.0)
	top_banner.size = Vector2(1160.0, 44.0)
	top_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top_banner.add_theme_font_size_override("font_size", 22)
	top_banner.add_theme_color_override("font_color", Color(0.98, 0.86, 0.34, 1.0))
	top_banner.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 1.0))
	top_banner.add_theme_constant_override("outline_size", 6)
	top_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_banner)

	sub_banner = Label.new()
	sub_banner.position = Vector2(60.0, 654.0)
	sub_banner.size = Vector2(940.0, 52.0)
	sub_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sub_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_banner.add_theme_font_size_override("font_size", 16)
	sub_banner.add_theme_color_override("font_color", Color(0.92, 0.90, 0.84, 0.96))
	sub_banner.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 1.0))
	sub_banner.add_theme_constant_override("outline_size", 5)
	sub_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sub_banner)

	btn_skip_walk = Button.new()
	btn_skip_walk.position = Vector2(1024.0, 656.0)
	btn_skip_walk.size = Vector2(224.0, 48.0)
	_setup_safe_btn(btn_skip_walk, 15)
	btn_skip_walk.add_theme_stylebox_override("normal", _make_style(Color(0.14, 0.20, 0.16, 0.94), Color(0.55, 0.90, 0.62, 0.92)))
	btn_skip_walk.add_theme_stylebox_override("hover", _make_style(Color(0.20, 0.30, 0.22, 0.98), Color(0.75, 1.0, 0.80, 1.0)))
	btn_skip_walk.pressed.connect(_finish_walk_immediately)
	add_child(btn_skip_walk)

	chase_hud = Control.new()
	chase_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	chase_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chase_hud.visible = false
	add_child(chase_hud)

	btn_dodge_up = Button.new()
	btn_dodge_up.position = Vector2(110.0, 650.0)
	btn_dodge_up.size = Vector2(290.0, 56.0)
	_setup_safe_btn(btn_dodge_up, 16)
	btn_dodge_up.add_theme_stylebox_override("normal", _make_style(Color(0.14, 0.24, 0.36, 0.94), Color(0.45, 0.82, 1.0, 0.95)))
	btn_dodge_up.add_theme_stylebox_override("hover", _make_style(Color(0.20, 0.34, 0.50, 0.98), Color(0.68, 0.92, 1.0, 1.0)))
	btn_dodge_up.pressed.connect(func(): _shift_chase_lane(-1))
	chase_hud.add_child(btn_dodge_up)

	btn_swing_pipe = Button.new()
	btn_swing_pipe.position = Vector2(440.0, 650.0)
	btn_swing_pipe.size = Vector2(400.0, 56.0)
	_setup_safe_btn(btn_swing_pipe, 16)
	btn_swing_pipe.add_theme_stylebox_override("normal", _make_style(Color(0.14, 0.34, 0.20, 0.95), Color(0.42, 0.95, 0.58, 0.95)))
	btn_swing_pipe.add_theme_stylebox_override("hover", _make_style(Color(0.20, 0.46, 0.28, 0.98), Color(0.62, 1.0, 0.72, 1.0)))
	btn_swing_pipe.pressed.connect(_on_swing_pipe_pressed)
	chase_hud.add_child(btn_swing_pipe)

	btn_dodge_down = Button.new()
	btn_dodge_down.position = Vector2(880.0, 650.0)
	btn_dodge_down.size = Vector2(290.0, 56.0)
	_setup_safe_btn(btn_dodge_down, 16)
	btn_dodge_down.add_theme_stylebox_override("normal", _make_style(Color(0.14, 0.24, 0.36, 0.94), Color(0.45, 0.82, 1.0, 0.95)))
	btn_dodge_down.add_theme_stylebox_override("hover", _make_style(Color(0.20, 0.34, 0.50, 0.98), Color(0.68, 0.92, 1.0, 1.0)))
	btn_dodge_down.pressed.connect(func(): _shift_chase_lane(1))
	chase_hud.add_child(btn_dodge_down)

func play_walk_to_target(target_id: String, with_pipe: bool) -> void:
	target_room_id = target_id
	last_visited_id = target_id
	carrying_pipe = with_pipe
	mode = "walk_in"
	anim_t = 0.0
	scroll_x = 0.0
	step_accum = 0.35
	creak_played = false
	slam_played = false
	pipe_swing_anim = 0.0
	chase_hud.visible = false
	btn_skip_walk.visible = false
	refresh_labels()

	var dest_name: String = GameState.L("TROLI LOGISTIK KORIDOR", "HALLWAY SUPPLY TROLLEY") if target_id == "corridor" else (GameState.L("PINTU KAMAR %s", "ROOM %s DOOR") % target_id)
	top_banner.text = GameState.L("🔦 %s MENYELINAP MENUJU %s...", "🔦 %s CREEPS TOWARD %s...") % [GameState.player_name.to_upper(), dest_name]
	top_banner.add_theme_color_override("font_color", Color(0.98, 0.86, 0.34, 1.0))
	sub_banner.text = GameState.L("Keluar dari Kamar 404 dan melangkah pelan menyusuri koridor Lantai 4...", "Stepping out of Room 404 and creeping quietly down Floor 4's hallway...")
	visible = true
	SynthAudio.play(sfx_player, "footstep", GameState.sfx_volume)
	queue_redraw()

func play_return_to_404(with_pipe: bool) -> void:
	target_room_id = "404"
	carrying_pipe = with_pipe
	mode = "walk_back"
	anim_t = 0.0
	scroll_x = 0.0
	step_accum = 0.18
	creak_played = false
	slam_played = false
	chase_hud.visible = false
	btn_skip_walk.visible = false
	refresh_labels()
	top_banner.text = GameState.L("🏃 %s BERLARI KEMBALI KE KAMAR 404!", "🏃 %s SPRINTS BACK TO ROOM 404!") % GameState.player_name.to_upper()
	top_banner.add_theme_color_override("font_color", Color(0.45, 0.96, 0.62, 1.0))
	sub_banner.text = GameState.L("Memeluk tas jarahan erat-erat dan segera mengunci gerendel Pintu 404 dari dalam...", "Clutching the loot bag tight and bolting Door 404 from the inside...")
	visible = true
	SynthAudio.play(sfx_player, "run_step", GameState.sfx_volume)
	queue_redraw()

func play_zombie_chase(with_pipe: bool) -> void:
	target_room_id = "404"
	carrying_pipe = with_pipe
	pipe_swing_used = false
	pipe_swing_anim = 0.0
	mode = "chase"
	anim_t = 0.0
	scroll_x = 0.0
	step_accum = 0.0
	heartbeat_accum = 0.0
	chase_time_left = CHASE_DURATION
	player_lane = 1
	player_y_cur = LANE_Y[1]
	zombie_gap = 72.0
	hits_taken = 0
	hit_flash_t = 0.28
	obstacles.clear()
	spawn_accum = 0.45

	btn_skip_walk.visible = false
	chase_hud.visible = true
	refresh_labels()

	top_banner.text = GameState.L("🧟 WAKTU HABIS — ZOMBIE MENGEJAR %s MENUJU KAMAR 404!", "🧟 TIME'S UP — ZOMBIES CHASING %s TO ROOM 404!") % GameState.player_name.to_upper()
	top_banner.add_theme_color_override("font_color", Color(1.0, 0.30, 0.28, 1.0))
	sub_banner.text = ""
	visible = true
	SynthAudio.play(amb_player, "zombie_chase", GameState.sfx_volume)
	queue_redraw()

func refresh_labels() -> void:
	if btn_skip_walk != null:
		btn_skip_walk.text = GameState.L("⏩ Langsung Masuk [Spasi]", "⏩ Enter Now [Space]")
		btn_skip_walk.size = Vector2(224.0, 48.0)
	if btn_dodge_up != null:
		btn_dodge_up.text = GameState.L("▲ JALUR ATAS [W / A]", "▲ UPPER LANE [W / A]")
		btn_dodge_up.size = Vector2(290.0, 56.0)
	if btn_dodge_down != null:
		btn_dodge_down.text = GameState.L("▼ JALUR BAWAH [S / D]", "▼ LOWER LANE [S / D]")
		btn_dodge_down.size = Vector2(290.0, 56.0)
	_refresh_pipe_btn()
	queue_redraw()

func _refresh_pipe_btn() -> void:
	if btn_swing_pipe == null:
		return
	var can_use: bool = carrying_pipe and (not pipe_swing_used) and bool(GameState.inventory.get("weapon", false))
	btn_swing_pipe.disabled = not can_use
	if can_use:
		btn_swing_pipe.text = GameState.L("🔧 PUKUL MUNDUR ZOMBIE [SPASI]", "🔧 BASH ZOMBIE BACK [SPACE]")
	elif pipe_swing_used:
		btn_swing_pipe.text = GameState.L("✓ PIPA SUDAH DIAYUNKAN", "✓ PIPE STRIKE USED")
	else:
		btn_swing_pipe.text = GameState.L("✖ TANPA PIPA BESI", "✖ NO IRON PIPE")
	btn_swing_pipe.size = Vector2(400.0, 56.0)

func _shift_chase_lane(delta_lane: int) -> void:
	if mode != "chase":
		return
	player_lane = clampi(player_lane + delta_lane, 0, 2)
	SynthAudio.play(sfx_player, "run_step", GameState.sfx_volume * 0.75, 1.02, 1.14)

func _on_swing_pipe_pressed() -> void:
	if mode != "chase" or pipe_swing_used or not carrying_pipe or not bool(GameState.inventory.get("weapon", false)):
		return
	pipe_swing_used = true
	pipe_swing_anim = 0.45
	zombie_gap = clampf(zombie_gap + 28.0, 0.0, 100.0)
	for i in range(obstacles.size() - 1, -1, -1):
		if float(obstacles[i]["x"]) > 260.0 and float(obstacles[i]["x"]) < 760.0:
			obstacles.remove_at(i)
	GameState._consume_weapon_durability()
	SynthAudio.play(sfx_player, "hammer_hit", GameState.sfx_volume)
	_refresh_pipe_btn()

func _finish_walk_immediately() -> void:
	if mode == "walk_in":
		var tid := target_room_id
		visible = false
		mode = "idle"
		walk_in_finished.emit(tid)
	elif mode == "walk_back":
		visible = false
		mode = "idle"
		return_safe_finished.emit()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return
		if mode == "walk_in" and btn_skip_walk.visible and (k.keycode == KEY_SPACE or k.keycode == KEY_ESCAPE or k.keycode == KEY_ENTER):
			_finish_walk_immediately()
		elif mode == "walk_back" and anim_t >= 0.45 and (k.keycode == KEY_SPACE or k.keycode == KEY_ESCAPE or k.keycode == KEY_ENTER):
			_finish_walk_immediately()
		elif mode == "chase":
			if k.keycode in [KEY_W, KEY_UP, KEY_A, KEY_LEFT]:
				_shift_chase_lane(-1)
			elif k.keycode in [KEY_S, KEY_DOWN, KEY_D, KEY_RIGHT]:
				_shift_chase_lane(1)
			elif k.keycode == KEY_SPACE:
				_on_swing_pipe_pressed()
		# Selalu blokir kebocoran tombol ke modal/kamar di belakang!
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not visible or mode == "idle":
		return
	anim_t += delta
	if pipe_swing_anim > 0.0:
		pipe_swing_anim = maxf(0.0, pipe_swing_anim - delta)

	if mode == "walk_in":
		if anim_t >= 0.55 and not btn_skip_walk.visible:
			btn_skip_walk.visible = true
		if anim_t < 2.10:
			step_accum += delta
			if step_accum >= 0.42:
				step_accum = 0.0
				SynthAudio.play(sfx_player, "footstep", GameState.sfx_volume * 0.85, 0.92, 1.06)
		else:
			if not creak_played:
				creak_played = true
				SynthAudio.play(sfx_player, "door_creak", GameState.sfx_volume * 0.85)
				if target_room_id == "corridor":
					sub_banner.text = GameState.L("*SRAAK...* Memeriksa tumpukan kotak di Troli Logistik & Loker Koridor...", "*RUSTLE...* Inspecting crates on the Corridor Supply Trolley & Locker...")
				else:
					sub_banner.text = GameState.L("*KREEEK...* Membuka handel pintu Kamar %s perlahan dengan senter..." % target_room_id, "*CREAAK...* Slowly pushing Room %s's door open with your flashlight..." % target_room_id)
		if anim_t >= 3.05:
			var tid := target_room_id
			visible = false
			mode = "idle"
			walk_in_finished.emit(tid)
			return
		queue_redraw()

	elif mode == "walk_back":
		step_accum += delta
		if anim_t < 1.25 and step_accum >= 0.23:
			step_accum = 0.0
			SynthAudio.play(sfx_player, "run_step", GameState.sfx_volume * 0.85, 0.96, 1.10)
		if anim_t >= 1.25 and not slam_played:
			slam_played = true
			SynthAudio.play(sfx_player, "door_slam", GameState.sfx_volume)
		if anim_t >= 1.72:
			visible = false
			mode = "idle"
			return_safe_finished.emit()
			return
		queue_redraw()

	elif mode == "chase":
		chase_time_left = maxf(0.0, chase_time_left - delta)
		scroll_x += delta * 430.0
		player_y_cur = lerpf(player_y_cur, LANE_Y[player_lane], clampf(delta * 15.0, 0.0, 1.0))

		if hit_flash_t > 0.0:
			hit_flash_t = maxf(0.0, hit_flash_t - delta)

		step_accum += delta
		if step_accum >= 0.20:
			step_accum = 0.0
			SynthAudio.play(sfx_player, "run_step", GameState.sfx_volume * 0.72, 0.98, 1.15)

		heartbeat_accum += delta
		if heartbeat_accum >= 0.65:
			heartbeat_accum = 0.0
			SynthAudio.play(amb_player, "heartbeat", GameState.sfx_volume * 0.85)

		zombie_gap = maxf(0.0, zombie_gap - delta * 2.6)

		# Rintangan muncul dari sisi kiri depan saat karakter berlari ke arah Pintu 404 (Kiri)!
		spawn_accum -= delta
		if spawn_accum <= 0.0 and chase_time_left > 1.2:
			spawn_accum = randf_range(0.70, 1.00)
			var ob_lane: int = randi_range(0, 2)
			var kinds: Array[String] = ["crate", "grabber", "trolley"]
			obstacles.append({
				"lane": ob_lane,
				"x": -40.0,
				"kind": kinds[randi_range(0, kinds.size() - 1)]
			})

		var player_x: float = 590.0
		for i in range(obstacles.size() - 1, -1, -1):
			var ob: Dictionary = obstacles[i]
			var nx: float = float(ob["x"]) + delta * 440.0
			ob["x"] = nx
			if absf(nx - player_x) <= 38.0 and int(ob["lane"]) == player_lane:
				obstacles.remove_at(i)
				hits_taken += 1
				hit_flash_t = 0.42
				zombie_gap = maxf(0.0, zombie_gap - 26.0)
				SynthAudio.play(amb_player, "zombie_chase", GameState.sfx_volume, 0.95, 1.08)
				continue
			if nx > 1340.0:
				obstacles.remove_at(i)

		if zombie_gap <= 0.5 or hits_taken >= 3:
			var h_cnt := maxi(1, hits_taken)
			visible = false
			mode = "idle"
			chase_finished.emit(false, h_cnt)
			return

		if chase_time_left <= 0.0:
			SynthAudio.play(sfx_player, "door_slam", GameState.sfx_volume)
			var h_cnt := hits_taken
			visible = false
			mode = "idle"
			chase_finished.emit(true, h_cnt)
			return
		queue_redraw()

func _draw() -> void:
	var fnt: Font = ThemeDB.fallback_font
	draw_rect(Rect2(0.0, 0.0, 1280.0, 720.0), Color(0.03, 0.03, 0.04, 1.0), true)

	if mode == "chase":
		_draw_corridor_chase_scene(fnt)
	else:
		_draw_corridor_sidewalk_scene(fnt)

	# Bar Sinematik Atas & Bawah agar Teks Banner 100% Bersih Tidak Tertabrak Lampu Plafon
	draw_rect(Rect2(0.0, 0.0, 1280.0, 66.0), Color(0.02, 0.02, 0.03, 0.94), true)
	draw_line(Vector2(0.0, 66.0), Vector2(1280.0, 66.0), Color(0.42, 0.34, 0.22, 0.75), 2.0)
	draw_rect(Rect2(0.0, 640.0, 1280.0, 80.0), Color(0.02, 0.02, 0.03, 0.94), true)
	draw_line(Vector2(0.0, 640.0), Vector2(1280.0, 640.0), Color(0.42, 0.34, 0.22, 0.75), 2.0)

	if mode == "chase":
		_draw_chase_meters(fnt)

func _draw_corridor_sidewalk_scene(fnt: Font) -> void:
	# Dinding Koridor Apartemen Lantai 4 (y = 66..455) & Lantai Keramik (y = 455..640)
	draw_rect(Rect2(0.0, 66.0, 1280.0, 52.0), Color(0.08, 0.07, 0.07, 1.0), true) # Plafon
	draw_rect(Rect2(0.0, 118.0, 1280.0, 338.0), Color(0.16, 0.13, 0.11, 1.0), true) # Dinding Utama
	draw_rect(Rect2(0.0, 396.0, 1280.0, 60.0), Color(0.12, 0.09, 0.07, 1.0), true) # Wainscoting kayu bawah
	draw_line(Vector2(0.0, 396.0), Vector2(1280.0, 396.0), Color(0.28, 0.21, 0.14, 1.0), 3.0)

	# Lantai Lorong Berubin
	draw_rect(Rect2(0.0, 456.0, 1280.0, 184.0), Color(0.10, 0.09, 0.10, 1.0), true)
	for ry in [496.0, 544.0, 596.0]:
		draw_line(Vector2(0.0, ry), Vector2(1280.0, ry), Color(0.17, 0.16, 0.17, 0.75), 1.5)
	for gx in range(0, 1320, 90):
		draw_line(Vector2(float(gx), 456.0), Vector2(float(gx) - 35.0, 640.0), Color(0.16, 0.15, 0.16, 0.65), 1.5)

	# 3 Lampu Plafon Lorong Berkedip & Sorot Cahaya Hangat
	for lx in [240.0, 640.0, 1040.0]:
		var flick: float = 0.85 + 0.15 * sin(anim_t * 11.0 + lx * 0.05)
		if lx == 1040.0 and fmod(anim_t, 1.7) > 1.45:
			flick = 0.22
		draw_rect(Rect2(lx - 38.0, 114.0, 76.0, 10.0), Color(0.22, 0.22, 0.24, 1.0), true)
		draw_rect(Rect2(lx - 30.0, 121.0, 60.0, 6.0), Color(1.0, 0.92, 0.62, flick), true)
		var cone := PackedVector2Array([
			Vector2(lx - 28.0, 127.0),
			Vector2(lx + 28.0, 127.0),
			Vector2(lx + 145.0, 465.0),
			Vector2(lx - 145.0, 465.0)
		])
		draw_colored_polygon(cone, Color(1.0, 0.88, 0.55, 0.045 * flick))

	# Hitung posisi karakter & bukaan pintu
	var start_x: float = float(STATION_X["404"])
	var dest_key: String = target_room_id if mode == "walk_in" else last_visited_id
	var end_x: float = float(STATION_X.get(dest_key, 330.0))
	var char_x: float = start_x
	var facing_dir: float = 1.0
	var is_walking: bool = true
	var door_open_id: String = ""
	var door_open_amt: float = 0.0

	if mode == "walk_in":
		var walk_u: float = clampf(anim_t / 2.05, 0.0, 1.0)
		var smooth_u: float = walk_u * walk_u * (3.0 - 2.0 * walk_u)
		char_x = lerpf(start_x, end_x, smooth_u)
		facing_dir = 1.0
		is_walking = (anim_t < 2.05)
		if anim_t < 0.45:
			door_open_id = "404"
			door_open_amt = 1.0 - (anim_t / 0.45)
		elif anim_t >= 2.05:
			door_open_id = target_room_id
			door_open_amt = clampf((anim_t - 2.05) / 0.75, 0.0, 1.0)
	else:
		var walk_u: float = clampf(anim_t / 1.25, 0.0, 1.0)
		char_x = lerpf(end_x, start_x, walk_u)
		facing_dir = -1.0
		is_walking = (anim_t < 1.25)
		if anim_t >= 0.95 and anim_t < 1.35:
			door_open_id = "404"
			door_open_amt = sin(((anim_t - 0.95) / 0.40) * PI)

	# Gambar 5 Pintu Kamar (404, 401, 402, 403, 405) + Troli Logistik Koridor di Tengah
	for st_id in ["404", "401", "402", "corridor", "403", "405"]:
		var sx: float = float(STATION_X[st_id])
		var is_target: bool = (st_id == target_room_id and mode == "walk_in") or (st_id == "404" and mode == "walk_back")
		var open_u: float = door_open_amt if door_open_id == st_id else 0.0
		if st_id == "corridor":
			_draw_corridor_depot(sx, is_target, fnt)
		else:
			_draw_corridor_door(st_id, sx, open_u, is_target, fnt)

	# Gambar Karakter Penyintas Berjalan / Berlari Menyusuri Koridor!
	var step_freq: float = 15.0 if mode == "walk_back" else 9.0
	var bob_y: float = absf(sin(anim_t * step_freq)) * (8.0 if mode == "walk_back" else 5.0) if is_walking else 0.0
	var enter_fade: float = 1.0
	if mode == "walk_in" and anim_t >= 2.45:
		enter_fade = clampf(1.0 - (anim_t - 2.45) / 0.55, 0.15, 1.0)
	elif mode == "walk_back" and anim_t >= 1.25:
		enter_fade = clampf(1.0 - (anim_t - 1.25) / 0.35, 0.0, 1.0)

	_draw_survivor_actor(Vector2(char_x, 515.0 - bob_y), facing_dir, is_walking, step_freq, enter_fade, mode == "walk_back", true)

func _draw_corridor_door(room_id: String, cx: float, open_u: float, is_target: bool, fnt: Font) -> void:
	var d_rect := Rect2(cx - 56.0, 212.0, 112.0, 244.0)
	# Kusen Pintu
	draw_rect(Rect2(d_rect.position.x - 6.0, d_rect.position.y - 6.0, d_rect.size.x + 12.0, d_rect.size.y + 6.0), Color(0.24, 0.17, 0.11, 1.0), true)
	# Interior gelap saat pintu mulai terbuka
	draw_rect(d_rect, Color(0.03, 0.03, 0.05, 1.0), true)
	if open_u > 0.05:
		draw_rect(Rect2(d_rect.position.x + 4.0, d_rect.position.y + 4.0, d_rect.size.x * 0.45 * open_u, d_rect.size.y - 8.0), Color(0.95, 0.80, 0.38, 0.14 * open_u), true)

	# Daun Pintu (menyempit perspektif saat berayun terbuka)
	var leaf_w: float = d_rect.size.x * (1.0 - open_u * 0.58)
	var leaf_col := Color(0.32, 0.35, 0.38, 1.0) if room_id == "405" else (Color(0.38, 0.24, 0.14, 1.0) if room_id == "404" else Color(0.33, 0.21, 0.13, 1.0))
	var leaf_r := Rect2(d_rect.position.x, d_rect.position.y, leaf_w, d_rect.size.y)
	draw_rect(leaf_r, leaf_col, true)
	draw_rect(leaf_r, Color(0.98, 0.86, 0.36, 0.95) if is_target else Color(0.14, 0.09, 0.06, 1.0), false, 3.0 if is_target else 2.0)

	# Pelat Nomor Kamar Emas
	var plate_r := Rect2(d_rect.position.x + leaf_w * 0.5 - 26.0, d_rect.position.y + 34.0, 52.0, 24.0)
	draw_rect(plate_r, Color(0.88, 0.70, 0.24, 1.0), true)
	if fnt != null:
		draw_string(fnt, Vector2(plate_r.position.x, plate_r.position.y + 18.0), room_id, HORIZONTAL_ALIGNMENT_CENTER, plate_r.size.x, 15, Color(0.12, 0.10, 0.08, 1.0))

	# Gagang Pintu
	draw_circle(Vector2(d_rect.position.x + leaf_w - 14.0, d_rect.position.y + 132.0), 5.0, Color(0.94, 0.78, 0.28, 1.0))

	# Detail unik tiap pintu
	if room_id == "404":
		# Papan barikade pintu kita
		draw_rect(Rect2(leaf_r.position.x + 6.0, leaf_r.position.y + 92.0, leaf_w - 12.0, 14.0), Color(0.50, 0.32, 0.16, 1.0), true)
		draw_rect(Rect2(leaf_r.position.x + 6.0, leaf_r.position.y + 162.0, leaf_w - 12.0, 14.0), Color(0.50, 0.32, 0.16, 1.0), true)
	elif room_id == "403":
		# Bekas cakaran merah di Kamar 403
		for ci in range(3):
			draw_line(leaf_r.position + Vector2(18.0, 108.0 + float(ci) * 12.0), leaf_r.position + Vector2(leaf_w - 22.0, 134.0 + float(ci) * 12.0), Color(0.75, 0.14, 0.14, 0.85), 2.5)
	elif room_id == "405":
		# Garis pita kuning karantina & pembaca kartu magnetik
		draw_line(Vector2(leaf_r.position.x + 4.0, leaf_r.position.y + 88.0), Vector2(leaf_r.end.x - 4.0, leaf_r.position.y + 72.0), Color(0.92, 0.76, 0.14, 0.92), 8.0)
		draw_line(Vector2(leaf_r.position.x + 4.0, leaf_r.position.y + 172.0), Vector2(leaf_r.end.x - 4.0, leaf_r.position.y + 188.0), Color(0.92, 0.76, 0.14, 0.92), 8.0)
		draw_rect(Rect2(leaf_r.end.x - 26.0, leaf_r.position.y + 108.0, 14.0, 18.0), Color(0.18, 0.68, 0.98, 0.95), true)

	if is_target and fnt != null:
		var pulse_y: float = sin(anim_t * 6.5) * 5.0
		var tag_txt: String = GameState.L("▼ KAMAR 404", "▼ ROOM 404") if room_id == "404" else (GameState.L("▼ TUJUAN", "▼ TARGET"))
		draw_string(fnt, Vector2(cx - 60.0, 194.0 + pulse_y), tag_txt, HORIZONTAL_ALIGNMENT_CENTER, 120.0, 14, Color(0.98, 0.88, 0.34, 1.0))

func _draw_corridor_depot(cx: float, is_target: bool, fnt: Font) -> void:
	# Loker Besi Darurat + Troli Logistik Beroda (Bukan Pintu!)
	var lk_r := Rect2(cx - 74.0, 244.0, 62.0, 212.0)
	draw_rect(lk_r, Color(0.26, 0.30, 0.36, 1.0), true)
	draw_rect(lk_r, Color(0.98, 0.86, 0.36, 0.95) if is_target else Color(0.14, 0.16, 0.20, 1.0), false, 2.5)
	draw_rect(Rect2(lk_r.position.x + 20.0, lk_r.position.y + 22.0, 22.0, 14.0), Color(0.88, 0.22, 0.22, 1.0), true)

	# Troli Logistik
	var tr_r := Rect2(cx - 4.0, 368.0, 92.0, 72.0)
	draw_rect(Rect2(tr_r.position.x + 6.0, tr_r.position.y - 34.0, 34.0, 34.0), Color(0.78, 0.42, 0.16, 1.0), true) # Kardus sup
	draw_rect(Rect2(tr_r.position.x + 44.0, tr_r.position.y - 38.0, 20.0, 38.0), Color(0.24, 0.68, 0.95, 1.0), true) # Galon air
	draw_rect(Rect2(tr_r.position.x + 66.0, tr_r.position.y - 26.0, 18.0, 26.0), Color(0.24, 0.72, 0.36, 1.0), true) # Kotak medis
	draw_rect(tr_r, Color(0.34, 0.36, 0.42, 1.0), true)
	draw_rect(tr_r, Color(0.98, 0.86, 0.36, 0.95) if is_target else Color(0.56, 0.60, 0.68, 1.0), false, 2.5)
	draw_line(Vector2(tr_r.end.x, tr_r.position.y - 28.0), Vector2(tr_r.end.x + 10.0, tr_r.end.y), Color(0.78, 0.82, 0.88, 1.0), 3.5)
	draw_circle(Vector2(tr_r.position.x + 18.0, tr_r.end.y + 8.0), 8.0, Color(0.16, 0.16, 0.18, 1.0))
	draw_circle(Vector2(tr_r.end.x - 16.0, tr_r.end.y + 8.0), 8.0, Color(0.16, 0.16, 0.18, 1.0))

	if fnt != null:
		draw_string(fnt, Vector2(cx - 80.0, 232.0), GameState.L("TROLI LOGISTIK", "SUPPLY DEPOT"), HORIZONTAL_ALIGNMENT_CENTER, 175.0, 13, Color(0.98, 0.88, 0.38, 1.0) if is_target else Color(0.76, 0.80, 0.86, 0.85))

func _draw_survivor_actor(feet_pos: Vector2, facing_dir: float, is_moving: bool, freq: float, alpha: float, has_loot_bag: bool, show_flashlight: bool) -> void:
	# Bayangan di Lantai
	draw_colored_polygon(PackedVector2Array([
		feet_pos + Vector2(-34.0, 4.0),
		feet_pos + Vector2(34.0, 4.0),
		feet_pos + Vector2(26.0, 14.0),
		feet_pos + Vector2(-26.0, 14.0)
	]), Color(0.0, 0.0, 0.0, 0.45 * alpha))

	# Sorot Senter Menyapu Lorong di Depan Karakter
	if show_flashlight:
		var hand_pt := feet_pos + Vector2(22.0 * facing_dir, -78.0)
		var beam_len: float = 250.0 * facing_dir
		var cone := PackedVector2Array([
			hand_pt,
			hand_pt + Vector2(beam_len, -58.0),
			hand_pt + Vector2(beam_len, 66.0)
		])
		draw_colored_polygon(cone, Color(1.0, 0.94, 0.68, 0.17 * alpha))

	# Ransel Jarahan di Punggung Saat Pulang / Dikejar
	if has_loot_bag:
		var bag_r := Rect2(feet_pos.x - (28.0 if facing_dir > 0.0 else -4.0), feet_pos.y - 104.0, 24.0, 38.0)
		draw_rect(bag_r, Color(0.52, 0.36, 0.18, alpha), true)
		draw_rect(bag_r, Color(0.88, 0.72, 0.38, alpha), false, 2.0)

	# Ayunan Kaki Berjalan / Berlari agar Terlihat Hidup
	var leg_swing: float = sin(anim_t * freq) * 14.0 if is_moving else 0.0
	draw_line(feet_pos + Vector2(-8.0, -32.0), feet_pos + Vector2(-8.0 - leg_swing, 2.0), Color(0.14, 0.20, 0.30, alpha), 9.0)
	draw_line(feet_pos + Vector2(8.0, -32.0), feet_pos + Vector2(8.0 + leg_swing, 2.0), Color(0.12, 0.17, 0.26, alpha), 9.0)

	# Sprite Karakter Asli (Raka / Siska / Bima)
	var ctex: Texture2D = char_textures.get(GameState.selected_character, char_textures.get("raka"))
	if ctex != null:
		var spr_w: float = 96.0
		var spr_h: float = 152.0
		var dst := Rect2(feet_pos.x - spr_w * 0.5, feet_pos.y - spr_h, spr_w, spr_h)
		draw_texture_rect(ctex, dst, false, Color(1.0, 1.0, 1.0, alpha))
	else:
		draw_circle(feet_pos + Vector2(0.0, -118.0), 22.0, Color(0.92, 0.76, 0.62, alpha))
		draw_rect(Rect2(feet_pos.x - 20.0, feet_pos.y - 96.0, 40.0, 64.0), Color(0.22, 0.46, 0.68, alpha), true)

	# Pipa Besi di Tangan Karakter (Ikut Mengayun Saat Pukul Mundur Zombie!)
	if carrying_pipe and bool(GameState.inventory.get("weapon", false)):
		var swing_ang: float = -sin((pipe_swing_anim / 0.45) * PI) * 1.65 if pipe_swing_anim > 0.0 else 0.25
		var grip := feet_pos + Vector2(18.0 * facing_dir, -72.0)
		var tip := grip + Vector2(cos(swing_ang) * 42.0 * (-facing_dir if pipe_swing_anim > 0.0 else facing_dir), -sin(swing_ang) * 44.0 - 24.0)
		draw_line(grip, tip, Color(0.66, 0.74, 0.84, alpha), 7.0)
		draw_line(grip, grip.lerp(tip, 0.30), Color(0.78, 0.18, 0.18, alpha), 9.0)

func _draw_corridor_chase_scene(fnt: Font) -> void:
	# Dinding Koridor Bergulir Cepat Saat Karakter Berlari Menuju Pintu 404 di Sisi Kiri!
	draw_rect(Rect2(0.0, 66.0, 1280.0, 326.0), Color(0.15, 0.08, 0.08, 1.0), true)
	var wall_mod: float = fmod(scroll_x, 260.0)
	for wx in range(-1, 7):
		var px: float = float(wx) * 260.0 + wall_mod
		draw_rect(Rect2(px, 195.0, 96.0, 197.0), Color(0.24, 0.14, 0.11, 1.0), true)
		draw_rect(Rect2(px, 195.0, 96.0, 197.0), Color(0.10, 0.05, 0.05, 1.0), false, 2.0)
		# Lampu darurat merah berkedip
		var alarm_a: float = 0.5 + 0.5 * sin(anim_t * 12.0 + float(wx))
		draw_circle(Vector2(px + 48.0, 120.0), 8.0, Color(1.0, 0.20, 0.18, alarm_a))
		draw_circle(Vector2(px + 48.0, 120.0), 42.0, Color(1.0, 0.18, 0.16, 0.08 * alarm_a))

	# 3 Jalur Lari di Lantai Koridor (Atas, Tengah, Bawah)
	draw_rect(Rect2(0.0, 392.0, 1280.0, 248.0), Color(0.11, 0.08, 0.09, 1.0), true)
	for ly in [468.0, 536.0]:
		draw_line(Vector2(0.0, ly), Vector2(1280.0, ly), Color(0.32, 0.22, 0.22, 0.75), 2.0)
	var tile_mod: float = fmod(scroll_x, 90.0)
	for tx in range(-1, 16):
		var fx: float = float(tx) * 90.0 + tile_mod
		draw_line(Vector2(fx, 392.0), Vector2(fx - 30.0, 640.0), Color(0.20, 0.14, 0.15, 0.55), 1.5)

	# Sorot Jalur Aktif Karakter
	var active_y: float = LANE_Y[player_lane]
	draw_rect(Rect2(0.0, active_y - 30.0, 1280.0, 56.0), Color(0.28, 0.78, 0.48, 0.08), true)

	# Pintu Kamar 404 Muncul Mendekat di Kiri Saat Sisa Waktu <= 2.4 Detik!
	if chase_time_left <= 2.4:
		var u_door: float = 1.0 - (chase_time_left / 2.4)
		var d404_x: float = lerpf(-80.0, 170.0, u_door)
		_draw_corridor_door("404", d404_x, 0.45, true, fnt)

	# Gambar Rintangan di 3 Jalur Lantai
	for ob in obstacles:
		var ox: float = float(ob["x"])
		var oy: float = LANE_Y[int(ob["lane"])]
		var kind: String = str(ob["kind"])
		if kind == "crate":
			draw_rect(Rect2(ox - 28.0, oy - 38.0, 56.0, 44.0), Color(0.55, 0.34, 0.16, 1.0), true)
			draw_rect(Rect2(ox - 28.0, oy - 38.0, 56.0, 44.0), Color(1.0, 0.40, 0.32, 0.95), false, 2.5)
		elif kind == "trolley":
			draw_rect(Rect2(ox - 34.0, oy - 44.0, 68.0, 48.0), Color(0.36, 0.42, 0.48, 1.0), true)
			draw_rect(Rect2(ox - 34.0, oy - 44.0, 68.0, 48.0), Color(1.0, 0.78, 0.26, 0.95), false, 2.5)
		else:
			draw_circle(Vector2(ox, oy - 16.0), 22.0, Color(0.26, 0.48, 0.26, 1.0))
			draw_circle(Vector2(ox - 6.0, oy - 20.0), 4.0, Color(1.0, 0.18, 0.18, 1.0))
			draw_circle(Vector2(ox + 6.0, oy - 20.0), 4.0, Color(1.0, 0.18, 0.18, 1.0))

	# Gambar Karakter Penyintas Berlari Kencang ke Kiri (Menuju Kamar 404!)
	var p_x: float = 590.0
	var run_bob: float = absf(sin(anim_t * 17.0)) * 9.0
	_draw_survivor_actor(Vector2(p_x, player_y_cur - run_bob), -1.0, true, 17.0, 1.0, true, true)

	# Gambar Kawanan Zombie Mengejar Tepat di Belakang Karakter (Sisi Kanan)!
	var z_dist_px: float = lerpf(64.0, 420.0, clampf(zombie_gap / 100.0, 0.0, 1.0))
	var z_lead_pos := Vector2(p_x + z_dist_px, player_y_cur - absf(cos(anim_t * 15.0)) * 8.0)
	_draw_chasing_zombie(z_lead_pos, 1.0)
	_draw_chasing_zombie(Vector2(p_x + z_dist_px + 95.0, LANE_Y[(player_lane + 1) % 3] - absf(sin(anim_t * 13.0)) * 7.0), 0.88)

	if hit_flash_t > 0.0:
		draw_rect(Rect2(0.0, 66.0, 1280.0, 574.0), Color(0.95, 0.10, 0.10, hit_flash_t * 0.72), true)

func _draw_chasing_zombie(feet_pos: Vector2, sc: float) -> void:
	draw_colored_polygon(PackedVector2Array([
		feet_pos + Vector2(-32.0 * sc, 4.0),
		feet_pos + Vector2(32.0 * sc, 4.0),
		feet_pos + Vector2(24.0 * sc, 13.0),
		feet_pos + Vector2(-24.0 * sc, 13.0)
	]), Color(0.0, 0.0, 0.0, 0.45))

	if zombie_tex != null:
		var zw: float = 104.0 * sc
		var zh: float = 158.0 * sc
		draw_texture_rect(zombie_tex, Rect2(feet_pos.x - zw * 0.5, feet_pos.y - zh, zw, zh), false)
	else:
		draw_rect(Rect2(feet_pos.x - 22.0 * sc, feet_pos.y - 110.0 * sc, 44.0 * sc, 80.0 * sc), Color(0.28, 0.48, 0.28, 1.0), true)
	# Mata merah menyala & tangan menerkam ke kiri
	var eye_y: float = feet_pos.y - 126.0 * sc
	draw_circle(Vector2(feet_pos.x - 10.0 * sc, eye_y), 3.8 * sc, Color(1.0, 0.16, 0.16, 1.0))
	draw_circle(Vector2(feet_pos.x + 4.0 * sc, eye_y), 3.8 * sc, Color(1.0, 0.16, 0.16, 1.0))
	var reach: float = sin(anim_t * 14.0) * 8.0
	draw_line(feet_pos + Vector2(-14.0 * sc, -86.0 * sc), feet_pos + Vector2(-52.0 * sc + reach, -92.0 * sc), Color(0.36, 0.54, 0.34, 1.0), 7.0 * sc)

func _draw_chase_meters(fnt: Font) -> void:
	var bar_r := Rect2(290.0, 78.0, 700.0, 26.0)
	draw_rect(bar_r, Color(0.08, 0.08, 0.10, 0.92), true)
	var prog: float = clampf(1.0 - (chase_time_left / CHASE_DURATION), 0.0, 1.0)
	draw_rect(Rect2(bar_r.position.x + 3.0, bar_r.position.y + 3.0, (bar_r.size.x - 6.0) * prog, bar_r.size.y - 6.0), Color(0.26, 0.90, 0.52, 0.95), true)
	draw_rect(bar_r, Color(0.85, 0.85, 0.85, 0.85), false, 2.0)

	var z_bar := Rect2(290.0, 110.0, 700.0, 16.0)
	draw_rect(z_bar, Color(0.12, 0.05, 0.05, 0.90), true)
	var gap_ratio: float = clampf(zombie_gap / 100.0, 0.0, 1.0)
	var gap_col := Color(0.32, 0.92, 0.55, 0.92) if gap_ratio > 0.4 else Color(0.98, 0.24, 0.22, 0.96)
	draw_rect(Rect2(z_bar.position.x + 2.0, z_bar.position.y + 2.0, (z_bar.size.x - 4.0) * gap_ratio, z_bar.size.y - 4.0), gap_col, true)

	if fnt != null:
		var dist_txt: String = GameState.L("🏃 JARAK PINTU KAMAR 404: %.1f dtk  |  JARAK ZOMBIE DI BELAKANG: %d%%", "🏃 DOOR 404 DISTANCE: %.1fs  |  ZOMBIE GAP BEHIND: %d%%") % [chase_time_left, int(round(zombie_gap))]
		draw_string(fnt, Vector2(300.0, 97.0), dist_txt, HORIZONTAL_ALIGNMENT_CENTER, 680.0, 14, Color(1.0, 0.98, 0.92, 1.0))
