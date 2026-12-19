extends Control
## HandheldConsoleScene.gd
## Fase 3: Perangkat Konsol Genggam Interaktif "ROOM-BOY 404" Lengkap dengan Indikator Baterai,
## LED Charger, Engkol Dinamo & Sel Baterai, Animasi Boot ROOM-OS, serta 3 Kaset Game Playable:
## 1. SKY RAID 404 (Tembak-Tembakan Pesawat Vertikal + Power-Up + Mini-Boss)
## 2. ZOMBIE HUNT (Tembak-Tembakan Zombie Crosshair + Headshot + Magazine Reload)
## 3. 404 DODGE DX (Arcade Hindar Rintangan 3 Jalur + Combo Bintang)

signal console_closed(last_sanity_gain: int)

const SynthAudio = preload("res://scripts/interactive/SynthAudio.gd")

const LCD_RECT := Rect2(350.0, 142.0, 580.0, 356.0)
const BODY_RECT := Rect2(165.0, 62.0, 950.0, 596.0)

var sfx_player: AudioStreamPlayer = null

var btn_crank: Button = null
var btn_cell: Button = null
var btn_menu_back: Button = null
var btn_power_off: Button = null
var btn_dpad_up: Button = null
var btn_dpad_down: Button = null
var btn_dpad_left: Button = null
var btn_dpad_right: Button = null
var btn_act_fire: Button = null
var btn_act_reload: Button = null

var menu_box: Control = null
var btn_cart_sky: Button = null
var btn_cart_zombie: Button = null
var btn_cart_dodge: Button = null
var menu_hint_lbl: Label = null

var result_box: Control = null
var result_title_lbl: Label = null
var result_body_lbl: Label = null
var btn_replay: Button = null
var btn_back_carts: Button = null

var screen_state: String = "boot" # "boot" | "menu" | "playing" | "result"
var active_game: String = "sky_raid"
var boot_t: float = 0.0
var charging_flash_t: float = 0.0
var last_san_gain: int = 0

var game_time_left: float = 18.0
var score: int = 0
var player_hp: int = 3
var hit_flash_t: float = 0.0
var particles: Array[Dictionary] = []

# --- State SKY RAID 404 ---
var jet_pos: Vector2 = Vector2(290.0, 295.0)
var jet_fire_cd: float = 0.0
var jet_burst_cd: float = 0.0
var jet_triple: bool = false
var sky_scroll: float = 0.0
var player_bullets: Array[Dictionary] = []
var enemy_ships: Array[Dictionary] = []
var enemy_bullets: Array[Dictionary] = []
var sky_powerups: Array[Dictionary] = []
var sky_spawn_cd: float = 0.0
var sky_boss_spawned: bool = false

# --- State ZOMBIE HUNT ---
var aim_pos: Vector2 = Vector2(290.0, 180.0)
var ammo: int = 6
const MAX_AMMO: int = 6
var reload_t: float = 0.0
var muzzle_flash_t: float = 0.0
var hunt_zombies: Array[Dictionary] = []
var hunt_spawn_cd: float = 0.0
var headshot_popup_t: float = 0.0
var headshot_popup_pos: Vector2 = Vector2.ZERO

# --- State 404 DODGE DX ---
var dodge_lane: int = 1
var dodge_hazards: Array[Dictionary] = []
var dodge_spawn_cd: float = 0.0
var dodge_combo: int = 0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280.0, 720.0)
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

func _setup_wrapped_btn(b: Button, fsize: int) -> void:
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", fsize)

func _build_ui() -> void:
	# D-Pad Fisik di Sisi Kiri Casing Konsol
	btn_dpad_up = _make_pad_btn(Rect2(226.0, 232.0, 56.0, 50.0), "▲")
	btn_dpad_up.pressed.connect(func(): _on_pad_dir(Vector2(0, -1)))
	btn_dpad_down = _make_pad_btn(Rect2(226.0, 334.0, 56.0, 50.0), "▼")
	btn_dpad_down.pressed.connect(func(): _on_pad_dir(Vector2(0, 1)))
	btn_dpad_left = _make_pad_btn(Rect2(178.0, 283.0, 52.0, 50.0), "◀")
	btn_dpad_left.pressed.connect(func(): _on_pad_dir(Vector2(-1, 0)))
	btn_dpad_right = _make_pad_btn(Rect2(278.0, 283.0, 52.0, 50.0), "▶")
	btn_dpad_right.pressed.connect(func(): _on_pad_dir(Vector2(1, 0)))

	# Tombol Aksi A / B di Sisi Kanan Casing Konsol (dalam batas casing x<=1105)
	btn_act_fire = Button.new()
	btn_act_fire.position = Vector2(948.0, 240.0)
	btn_act_fire.size = Vector2(146.0, 62.0)
	_setup_wrapped_btn(btn_act_fire, 13)
	btn_act_fire.add_theme_stylebox_override("normal", _make_style(Color(0.55, 0.14, 0.18, 0.96), Color(1.0, 0.46, 0.48, 0.95), 22))
	btn_act_fire.add_theme_stylebox_override("hover", _make_style(Color(0.70, 0.18, 0.22, 1.0), Color(1.0, 0.70, 0.70, 1.0), 22))
	btn_act_fire.pressed.connect(_on_btn_fire_pressed)
	add_child(btn_act_fire)

	btn_act_reload = Button.new()
	btn_act_reload.position = Vector2(948.0, 318.0)
	btn_act_reload.size = Vector2(146.0, 56.0)
	_setup_wrapped_btn(btn_act_reload, 13)
	btn_act_reload.add_theme_stylebox_override("normal", _make_style(Color(0.18, 0.25, 0.42, 0.96), Color(0.48, 0.76, 1.0, 0.95), 20))
	btn_act_reload.add_theme_stylebox_override("hover", _make_style(Color(0.24, 0.34, 0.56, 1.0), Color(0.72, 0.90, 1.0, 1.0), 20))
	btn_act_reload.pressed.connect(_on_btn_reload_pressed)
	add_child(btn_act_reload)

	# Panel Dock Charger & Power di Bagian Bawah Casing Konsol
	btn_crank = Button.new()
	btn_crank.position = Vector2(194.0, 578.0)
	btn_crank.size = Vector2(262.0, 54.0)
	_setup_wrapped_btn(btn_crank, 13)
	btn_crank.add_theme_stylebox_override("normal", _make_style(Color(0.26, 0.20, 0.08, 0.96), Color(0.98, 0.80, 0.26, 0.95)))
	btn_crank.add_theme_stylebox_override("hover", _make_style(Color(0.36, 0.28, 0.11, 1.0), Color(1.0, 0.92, 0.48, 1.0)))
	btn_crank.pressed.connect(_on_crank_charger_pressed)
	add_child(btn_crank)

	btn_cell = Button.new()
	btn_cell.position = Vector2(466.0, 578.0)
	btn_cell.size = Vector2(246.0, 54.0)
	_setup_wrapped_btn(btn_cell, 13)
	btn_cell.add_theme_stylebox_override("normal", _make_style(Color(0.11, 0.28, 0.20, 0.96), Color(0.38, 0.92, 0.60, 0.95)))
	btn_cell.add_theme_stylebox_override("hover", _make_style(Color(0.15, 0.38, 0.27, 1.0), Color(0.58, 1.0, 0.75, 1.0)))
	btn_cell.pressed.connect(_on_use_cell_pressed)
	add_child(btn_cell)

	btn_menu_back = Button.new()
	btn_menu_back.position = Vector2(722.0, 578.0)
	btn_menu_back.size = Vector2(174.0, 54.0)
	_setup_wrapped_btn(btn_menu_back, 13)
	btn_menu_back.add_theme_stylebox_override("normal", _make_style(Color(0.18, 0.20, 0.25, 0.96), Color(0.66, 0.72, 0.82, 0.92)))
	btn_menu_back.add_theme_stylebox_override("hover", _make_style(Color(0.26, 0.28, 0.35, 1.0), Color(0.86, 0.90, 0.98, 1.0)))
	btn_menu_back.pressed.connect(_return_to_cartridge_menu)
	add_child(btn_menu_back)

	btn_power_off = Button.new()
	btn_power_off.position = Vector2(906.0, 578.0)
	btn_power_off.size = Vector2(186.0, 54.0)
	_setup_wrapped_btn(btn_power_off, 13)
	btn_power_off.add_theme_stylebox_override("normal", _make_style(Color(0.45, 0.11, 0.12, 0.96), Color(0.98, 0.42, 0.42, 0.95)))
	btn_power_off.add_theme_stylebox_override("hover", _make_style(Color(0.60, 0.15, 0.16, 1.0), Color(1.0, 0.62, 0.62, 1.0)))
	btn_power_off.pressed.connect(_on_power_off_pressed)
	add_child(btn_power_off)

	# Menu Pilihan 3 Kaset di Dalam Layar LCD (clip_contents = true agar 0% bocor keluar layar LCD!)
	menu_box = Control.new()
	menu_box.position = LCD_RECT.position
	menu_box.size = LCD_RECT.size
	menu_box.clip_contents = true
	add_child(menu_box)

	btn_cart_sky = _make_cart_btn(Rect2(20.0, 54.0, 540.0, 72.0), Color(0.08, 0.22, 0.34, 0.95), Color(0.38, 0.85, 1.0, 0.95))
	btn_cart_sky.pressed.connect(func(): _launch_cartridge("sky_raid"))
	menu_box.add_child(btn_cart_sky)

	btn_cart_zombie = _make_cart_btn(Rect2(20.0, 134.0, 540.0, 72.0), Color(0.26, 0.11, 0.12, 0.95), Color(0.98, 0.45, 0.42, 0.95))
	btn_cart_zombie.pressed.connect(func(): _launch_cartridge("zombie_hunt"))
	menu_box.add_child(btn_cart_zombie)

	btn_cart_dodge = _make_cart_btn(Rect2(20.0, 214.0, 540.0, 72.0), Color(0.10, 0.26, 0.16, 0.95), Color(0.42, 0.95, 0.60, 0.95))
	btn_cart_dodge.pressed.connect(func(): _launch_cartridge("dodge_404"))
	menu_box.add_child(btn_cart_dodge)

	menu_hint_lbl = Label.new()
	menu_hint_lbl.position = Vector2(20.0, 294.0)
	menu_hint_lbl.size = Vector2(540.0, 52.0)
	menu_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_hint_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	menu_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_hint_lbl.add_theme_font_size_override("font_size", 13)
	menu_hint_lbl.add_theme_color_override("font_color", Color(0.75, 0.96, 0.80, 0.95))
	menu_box.add_child(menu_hint_lbl)

	# Layar Hasil Skor di Dalam Layar LCD
	result_box = Control.new()
	result_box.position = LCD_RECT.position
	result_box.size = LCD_RECT.size
	result_box.clip_contents = true
	result_box.visible = false
	add_child(result_box)

	result_title_lbl = Label.new()
	result_title_lbl.position = Vector2(20.0, 42.0)
	result_title_lbl.size = Vector2(540.0, 48.0)
	result_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_title_lbl.add_theme_font_size_override("font_size", 21)
	result_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.88, 0.34, 1.0))
	result_box.add_child(result_title_lbl)

	result_body_lbl = Label.new()
	result_body_lbl.position = Vector2(32.0, 96.0)
	result_body_lbl.size = Vector2(516.0, 146.0)
	result_body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_body_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_body_lbl.add_theme_font_size_override("font_size", 15)
	result_body_lbl.add_theme_color_override("font_color", Color(0.86, 0.96, 0.88, 1.0))
	result_box.add_child(result_body_lbl)

	btn_replay = _make_cart_btn(Rect2(58.0, 260.0, 220.0, 54.0), Color(0.12, 0.34, 0.20, 0.96), Color(0.45, 0.96, 0.62, 1.0))
	btn_replay.pressed.connect(func(): _launch_cartridge(active_game))
	result_box.add_child(btn_replay)

	btn_back_carts = _make_cart_btn(Rect2(302.0, 260.0, 220.0, 54.0), Color(0.18, 0.24, 0.34, 0.96), Color(0.56, 0.80, 1.0, 1.0))
	btn_back_carts.pressed.connect(_return_to_cartridge_menu)
	result_box.add_child(btn_back_carts)

func _make_pad_btn(r: Rect2, txt: String) -> Button:
	var b := Button.new()
	b.position = r.position
	b.size = r.size
	b.text = txt
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", 20)
	b.add_theme_stylebox_override("normal", _make_style(Color(0.14, 0.15, 0.18, 0.98), Color(0.42, 0.46, 0.54, 0.95), 6))
	b.add_theme_stylebox_override("hover", _make_style(Color(0.24, 0.26, 0.32, 1.0), Color(0.75, 0.82, 0.95, 1.0), 6))
	add_child(b)
	return b

func _make_cart_btn(r: Rect2, bg: Color, border: Color) -> Button:
	var b := Button.new()
	b.position = r.position
	b.size = r.size
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_stylebox_override("normal", _make_style(bg, border, 8))
	b.add_theme_stylebox_override("hover", _make_style(bg.lightened(0.12), border.lightened(0.18), 8))
	return b

func open_console() -> void:
	last_san_gain = 0
	screen_state = "boot"
	boot_t = 0.0
	charging_flash_t = 0.0
	menu_box.visible = false
	result_box.visible = false
	visible = true
	refresh_labels()
	SynthAudio.play(sfx_player, "powerup_8bit", GameState.sfx_volume * 0.75)
	queue_redraw()

func refresh_labels() -> void:
	if btn_crank == null:
		return
	btn_act_fire.text = GameState.L("🔴 TEMBAK [SPASI]", "🔴 FIRE [SPACE]")
	btn_act_reload.text = GameState.L("🔵 RELOAD [R]", "🔵 RELOAD [R]")
	btn_crank.text = GameState.L("⚡ ENGKOL DINAMO (+8% BAT)", "⚡ CRANK DYNAMO (+8% BAT)")
	var cells: int = int(GameState.inventory.get("power_cell", 0))
	btn_cell.disabled = (cells <= 0 or GameState.console_battery >= 100)
	btn_cell.text = GameState.L("🔋 SEL BATERAI (+45%%) [x%d]", "🔋 POWER CELL (+45%%) [x%d]") % cells
	btn_menu_back.text = GameState.L("📼 MENU KASET", "📼 CARTRIDGES")
	btn_power_off.text = GameState.L("✖ SIMPAN KONSOL", "✖ POWER OFF")
	btn_replay.text = GameState.L("🔄 MAIN LAGI", "🔄 PLAY AGAIN")
	btn_back_carts.text = GameState.L("📼 GANTI GAME", "📼 SWITCH GAME")

	var hi_sky: int = int(GameState.console_high_scores.get("sky_raid", 0))
	var hi_zom: int = int(GameState.console_high_scores.get("zombie_hunt", 0))
	var hi_dod: int = int(GameState.console_high_scores.get("dodge_404", 0))

	btn_cart_sky.text = GameState.L(
		"✈️  [KASET 1] SKY RAID 404 — Tembak Pesawat & Bos Udara   (Rekor: %d)\nGerak: WASD/Panah/Mouse  •  Laser Otomatis + Rudal [SPASI]",
		"✈️  [CART 1] SKY RAID 404 — Fighter Jet Shoot-'Em-Up   (Best: %d)\nMove: WASD/Arrows/Mouse  •  Auto-Laser + Missile Burst [SPACE]"
	) % hi_sky
	btn_cart_zombie.text = GameState.L(
		"🧟  [KASET 2] ZOMBIE HUNT — Tembak Crosshair & Headshot   (Rekor: %d)\nBidik: Kursor Mouse + Klik Kiri Tembak  •  Isi Peluru: [R] / Klik Kanan",
		"🧟  [CART 2] ZOMBIE HUNT — Crosshair Gallery Shooter   (Best: %d)\nAim: Mouse Cursor + Left-Click Shoot  •  Reload 6-Mag: [R] / Right-Click"
	) % hi_zom
	btn_cart_dodge.text = GameState.L(
		"🏃  [KASET 3] 404 DODGE DX — Lari Hindar Barikade 3 Jalur   (Rekor: %d)\nPindah Jalur: [W/S] atau Panah [▲/▼]  •  Kumpulkan ⭐ Combo!",
		"🏃  [CART 3] 404 DODGE DX — 3-Lane Survival Runner   (Best: %d)\nSwitch Lane: [W/S] or [▲/▼] Arrows  •  Collect ⭐ Combos!"
	) % hi_dod

	var ap_info: String = GameState.L("Sesi pertama hari ini: +20..+40% Waras (1 AP)", "First play today: +20..+40% Sanity (1 AP)") if not GameState.game_played_today else GameState.L("Bonus harian sudah diambil — Bebas main latihan / kejar Rekor (0 AP)!", "Daily bonus claimed — Free-play anytime to beat High Scores (0 AP)!")
	if GameState.console_battery < 20:
		menu_hint_lbl.text = GameState.L("⚠️ BATERAI LEMAH (<20%)! Klik [⚡ ENGKOL DINAMO] di bawah untuk mengisi daya sebelum bermain!", "⚠️ LOW BATTERY (<20%)! Click [⚡ CRANK DYNAMO] below to charge up before playing!")
	else:
		menu_hint_lbl.text = ap_info + GameState.L("  •  Tiap sesi memakai 24% Baterai.", "  •  Each game uses 24% Battery.")

	btn_act_fire.size = Vector2(146.0, 62.0)
	btn_act_reload.size = Vector2(146.0, 56.0)
	btn_crank.size = Vector2(262.0, 54.0)
	btn_cell.size = Vector2(246.0, 54.0)
	btn_menu_back.size = Vector2(174.0, 54.0)
	btn_power_off.size = Vector2(186.0, 54.0)
	btn_cart_sky.size = Vector2(540.0, 72.0)
	btn_cart_zombie.size = Vector2(540.0, 72.0)
	btn_cart_dodge.size = Vector2(540.0, 72.0)
	btn_replay.size = Vector2(220.0, 54.0)
	btn_back_carts.size = Vector2(220.0, 54.0)

func _on_crank_charger_pressed() -> void:
	charging_flash_t = 0.75
	GameState.charge_console_battery(8, false)
	SynthAudio.play(sfx_player, "dynamo_crank", GameState.sfx_volume)
	refresh_labels()
	queue_redraw()

func _on_use_cell_pressed() -> void:
	if int(GameState.inventory.get("power_cell", 0)) <= 0:
		return
	charging_flash_t = 1.1
	GameState.charge_console_battery(45, true)
	SynthAudio.play(sfx_player, "powerup_8bit", GameState.sfx_volume)
	refresh_labels()
	queue_redraw()

func _return_to_cartridge_menu() -> void:
	SynthAudio.play(sfx_player, "light_click", GameState.sfx_volume)
	screen_state = "menu"
	menu_box.visible = true
	result_box.visible = false
	refresh_labels()
	queue_redraw()

func _on_power_off_pressed() -> void:
	SynthAudio.play(sfx_player, "light_click", GameState.sfx_volume)
	visible = false
	screen_state = "boot"
	console_closed.emit(last_san_gain)

func _launch_cartridge(game_id: String) -> void:
	if GameState.console_battery < 20:
		SynthAudio.play(sfx_player, "hammer_miss", GameState.sfx_volume)
		refresh_labels()
		return
	active_game = game_id
	screen_state = "playing"
	menu_box.visible = false
	result_box.visible = false
	score = 0
	player_hp = 3
	hit_flash_t = 0.0
	particles.clear()
	game_time_left = 18.0
	SynthAudio.play(sfx_player, "powerup_8bit", GameState.sfx_volume * 0.8)

	if game_id == "sky_raid":
		jet_pos = Vector2(LCD_RECT.size.x * 0.5, LCD_RECT.size.y - 46.0)
		jet_fire_cd = 0.0
		jet_burst_cd = 0.0
		jet_triple = false
		player_bullets.clear()
		enemy_ships.clear()
		enemy_bullets.clear()
		sky_powerups.clear()
		sky_spawn_cd = 0.35
		sky_boss_spawned = false
	elif game_id == "zombie_hunt":
		aim_pos = LCD_RECT.size * 0.5
		ammo = MAX_AMMO
		reload_t = 0.0
		muzzle_flash_t = 0.0
		headshot_popup_t = 0.0
		hunt_zombies.clear()
		hunt_spawn_cd = 0.25
	else:
		game_time_left = 14.0
		dodge_lane = 1
		dodge_combo = 0
		dodge_hazards.clear()
		dodge_spawn_cd = 0.30
	queue_redraw()

func _finish_cartridge_run() -> void:
	screen_state = "result"
	menu_box.visible = false
	result_box.visible = true
	var res: Dictionary = GameState.play_console_cartridge(active_game, score, 24)
	var gained: int = int(res.get("san_gain", 0))
	if gained > 0:
		last_san_gain += gained
	var is_rec: bool = bool(res.get("is_record", false))
	result_title_lbl.text = GameState.L("🏆 REKOR BARU! SKOR: %d", "🏆 NEW HIGH SCORE: %d") % score if is_rec else (GameState.L("🎮 PERMAINAN SELESAI — SKOR: %d", "🎮 GAME OVER — SCORE: %d") % score)
	result_body_lbl.text = "%s\n%s: %d   |   %s: %d%%" % [
		str(res.get("msg", "")),
		GameState.L("Rekor Terbaik Kaset Ini", "Cartridge Best"),
		int(GameState.console_high_scores.get(active_game, score)),
		GameState.L("Sisa Baterai Konsol", "Battery Remaining"),
		GameState.console_battery
	]
	SynthAudio.play(sfx_player, "powerup_8bit" if score >= 60 else "light_click", GameState.sfx_volume)
	refresh_labels()
	queue_redraw()

func _on_pad_dir(dir: Vector2) -> void:
	if screen_state != "playing":
		return
	if active_game == "sky_raid":
		jet_pos.x = clampf(jet_pos.x + dir.x * 36.0, 28.0, LCD_RECT.size.x - 28.0)
		jet_pos.y = clampf(jet_pos.y + dir.y * 32.0, 56.0, LCD_RECT.size.y - 28.0)
	elif active_game == "dodge_404" and dir.y != 0.0:
		dodge_lane = clampi(dodge_lane + int(signf(dir.y)), 0, 2)
		SynthAudio.play(sfx_player, "light_click", GameState.sfx_volume * 0.6)
	elif active_game == "zombie_hunt":
		aim_pos.x = clampf(aim_pos.x + dir.x * 42.0, 24.0, LCD_RECT.size.x - 24.0)
		aim_pos.y = clampf(aim_pos.y + dir.y * 36.0, 44.0, LCD_RECT.size.y - 24.0)

func _on_btn_fire_pressed() -> void:
	if screen_state != "playing":
		return
	if active_game == "sky_raid":
		_fire_sky_missile_burst()
	elif active_game == "zombie_hunt":
		_shoot_zombie_hunt_at(aim_pos)

func _on_btn_reload_pressed() -> void:
	if screen_state == "playing" and active_game == "zombie_hunt" and reload_t <= 0.0 and ammo < MAX_AMMO:
		reload_t = 0.72
		SynthAudio.play(sfx_player, "gun_reload", GameState.sfx_volume)

func _fire_sky_missile_burst() -> void:
	if jet_burst_cd > 0.0:
		return
	jet_burst_cd = 0.75
	for vx in [-130.0, -55.0, 0.0, 55.0, 130.0]:
		player_bullets.append({"pos": jet_pos + Vector2(0, -16), "vel": Vector2(vx, -380.0), "dmg": 2})
	SynthAudio.play(sfx_player, "laser_pew", GameState.sfx_volume * 0.85, 0.82, 0.92)

func _shoot_zombie_hunt_at(local_pt: Vector2) -> void:
	if reload_t > 0.0:
		return
	if ammo <= 0:
		_on_btn_reload_pressed()
		return
	ammo -= 1
	muzzle_flash_t = 0.10
	SynthAudio.play(sfx_player, "gun_shot", GameState.sfx_volume * 0.85, 0.94, 1.06)

	# Cek zombie paling depan dulu
	var hit_any: bool = false
	for i in range(hunt_zombies.size() - 1, -1, -1):
		var hz: Dictionary = hunt_zombies[i]
		var zpos: Vector2 = hz["pos"]
		var zscale: float = float(hz["scale"])
		var head_center := zpos + Vector2(0.0, -34.0 * zscale)
		var body_rect := Rect2(zpos.x - 24.0 * zscale, zpos.y - 20.0 * zscale, 48.0 * zscale, 56.0 * zscale)
		if local_pt.distance_to(head_center) <= 19.0 * zscale:
			hz["hp"] = int(hz["hp"]) - 3
			score += 35
			headshot_popup_t = 0.65
			headshot_popup_pos = head_center
			_spawn_lcd_sparks(head_center, Color(1.0, 0.92, 0.30, 1.0), 8)
			hit_any = true
		elif body_rect.has_point(local_pt):
			hz["hp"] = int(hz["hp"]) - 1
			score += 15
			_spawn_lcd_sparks(local_pt, Color(0.98, 0.35, 0.28, 1.0), 5)
			hit_any = true
		if hit_any:
			if int(hz["hp"]) <= 0:
				_spawn_lcd_sparks(zpos, Color(0.45, 0.95, 0.45, 1.0), 10)
				hunt_zombies.remove_at(i)
			break
	if ammo == 0:
		_on_btn_reload_pressed()

func _spawn_lcd_sparks(pt: Vector2, col: Color, cnt: int) -> void:
	for _i in range(cnt):
		var ang: float = randf() * TAU
		var spd: float = randf_range(45.0, 155.0)
		particles.append({
			"pos": pt,
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"t": 0.32,
			"col": col
		})

func _gui_input(event: InputEvent) -> void:
	if not visible or screen_state != "playing":
		return
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if LCD_RECT.has_point(mm.position):
			var lp: Vector2 = mm.position - LCD_RECT.position
			if active_game == "zombie_hunt":
				aim_pos = Vector2(clampf(lp.x, 18.0, LCD_RECT.size.x - 18.0), clampf(lp.y, 40.0, LCD_RECT.size.y - 18.0))
			elif active_game == "sky_raid":
				jet_pos = jet_pos.lerp(Vector2(clampf(lp.x, 26.0, LCD_RECT.size.x - 26.0), clampf(lp.y, 56.0, LCD_RECT.size.y - 26.0)), 0.45)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and LCD_RECT.has_point(mb.position):
			var lp: Vector2 = mb.position - LCD_RECT.position
			if active_game == "zombie_hunt":
				if mb.button_index == MOUSE_BUTTON_LEFT:
					aim_pos = lp
					_shoot_zombie_hunt_at(lp)
				elif mb.button_index == MOUSE_BUTTON_RIGHT:
					_on_btn_reload_pressed()
			elif active_game == "sky_raid" and mb.button_index == MOUSE_BUTTON_LEFT:
				_fire_sky_missile_burst()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return
		if k.keycode == KEY_ESCAPE:
			if screen_state == "playing" or screen_state == "result":
				_return_to_cartridge_menu()
			else:
				_on_power_off_pressed()
			get_viewport().set_input_as_handled()
			return
		if screen_state == "playing":
			if active_game == "dodge_404":
				if k.keycode == KEY_W or k.keycode == KEY_UP:
					_on_pad_dir(Vector2(0, -1))
				elif k.keycode == KEY_S or k.keycode == KEY_DOWN:
					_on_pad_dir(Vector2(0, 1))
			elif active_game == "sky_raid" and k.keycode == KEY_SPACE:
				_fire_sky_missile_burst()
			elif active_game == "zombie_hunt":
				if k.keycode == KEY_R:
					_on_btn_reload_pressed()
				elif k.keycode == KEY_SPACE:
					_shoot_zombie_hunt_at(aim_pos)
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not visible:
		return
	if charging_flash_t > 0.0:
		charging_flash_t = maxf(0.0, charging_flash_t - delta)

	if screen_state == "boot":
		boot_t += delta
		if boot_t >= 0.72:
			_return_to_cartridge_menu()
		queue_redraw()
		return

	if screen_state != "playing":
		if charging_flash_t > 0.0:
			queue_redraw()
		return

	game_time_left = maxf(0.0, game_time_left - delta)
	if hit_flash_t > 0.0:
		hit_flash_t = maxf(0.0, hit_flash_t - delta)

	for i in range(particles.size() - 1, -1, -1):
		var pt: Dictionary = particles[i]
		pt["t"] = float(pt["t"]) - delta
		pt["pos"] = (pt["pos"] as Vector2) + (pt["vel"] as Vector2) * delta
		if float(pt["t"]) <= 0.0:
			particles.remove_at(i)

	if active_game == "sky_raid":
		_update_sky_raid(delta)
	elif active_game == "zombie_hunt":
		_update_zombie_hunt(delta)
	else:
		_update_dodge_404(delta)

	if player_hp <= 0 or game_time_left <= 0.0:
		_finish_cartridge_run()
		return
	queue_redraw()

func _update_sky_raid(delta: float) -> void:
	sky_scroll += delta * 140.0
	var mv := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		mv.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		mv.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		mv.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		mv.y += 1.0
	if mv.length_squared() > 0.01:
		jet_pos += mv.normalized() * 250.0 * delta
		jet_pos.x = clampf(jet_pos.x, 26.0, LCD_RECT.size.x - 26.0)
		jet_pos.y = clampf(jet_pos.y, 56.0, LCD_RECT.size.y - 26.0)

	if jet_burst_cd > 0.0:
		jet_burst_cd = maxf(0.0, jet_burst_cd - delta)

	jet_fire_cd -= delta
	if jet_fire_cd <= 0.0:
		jet_fire_cd = 0.19
		player_bullets.append({"pos": jet_pos + Vector2(-9, -14), "vel": Vector2(0, -420.0), "dmg": 1})
		player_bullets.append({"pos": jet_pos + Vector2(9, -14), "vel": Vector2(0, -420.0), "dmg": 1})
		if jet_triple:
			player_bullets.append({"pos": jet_pos + Vector2(0, -18), "vel": Vector2(0, -450.0), "dmg": 1})
		SynthAudio.play(sfx_player, "laser_pew", GameState.sfx_volume * 0.35, 0.96, 1.08)

	sky_spawn_cd -= delta
	if not sky_boss_spawned and game_time_left <= 9.0:
		sky_boss_spawned = true
		enemy_ships.append({
			"pos": Vector2(LCD_RECT.size.x * 0.5, 68.0),
			"hp": 18,
			"max_hp": 18,
			"boss": true,
			"phase": 0.0,
			"fire_cd": 0.7
		})
	elif sky_spawn_cd <= 0.0:
		sky_spawn_cd = randf_range(0.52, 0.82)
		enemy_ships.append({
			"pos": Vector2(randf_range(38.0, LCD_RECT.size.x - 38.0), 34.0),
			"hp": 2,
			"max_hp": 2,
			"boss": false,
			"phase": randf() * TAU,
			"fire_cd": randf_range(0.65, 1.35)
		})

	for i in range(player_bullets.size() - 1, -1, -1):
		var pb: Dictionary = player_bullets[i]
		var npos: Vector2 = (pb["pos"] as Vector2) + (pb["vel"] as Vector2) * delta
		pb["pos"] = npos
		if npos.y < 28.0 or npos.x < 0.0 or npos.x > LCD_RECT.size.x:
			player_bullets.remove_at(i)
			continue
		var hit_ship: bool = false
		for j in range(enemy_ships.size() - 1, -1, -1):
			var es: Dictionary = enemy_ships[j]
			var epos: Vector2 = es["pos"]
			var hit_r: float = 38.0 if bool(es["boss"]) else 20.0
			if npos.distance_to(epos) <= hit_r:
				es["hp"] = int(es["hp"]) - int(pb["dmg"])
				hit_ship = true
				_spawn_lcd_sparks(npos, Color(1.0, 0.85, 0.32, 1.0), 4)
				if int(es["hp"]) <= 0:
					var is_b: bool = bool(es["boss"])
					score += (120 if is_b else 22)
					_spawn_lcd_sparks(epos, Color(1.0, 0.45, 0.20, 1.0), 14 if is_b else 8)
					SynthAudio.play(sfx_player, "explosion_8bit", GameState.sfx_volume * 0.72)
					if not jet_triple and randf() < 0.35:
						sky_powerups.append({"pos": epos})
					enemy_ships.remove_at(j)
				break
		if hit_ship:
			player_bullets.remove_at(i)

	for i in range(enemy_ships.size() - 1, -1, -1):
		var es: Dictionary = enemy_ships[i]
		var epos: Vector2 = es["pos"]
		var is_b: bool = bool(es["boss"])
		es["phase"] = float(es["phase"]) + delta * (2.2 if is_b else 3.4)
		if is_b:
			epos.x = LCD_RECT.size.x * 0.5 + sin(float(es["phase"])) * 195.0
		else:
			epos.y += 96.0 * delta
			epos.x = clampf(epos.x + sin(float(es["phase"])) * 58.0 * delta, 28.0, LCD_RECT.size.x - 28.0)
		es["pos"] = epos
		es["fire_cd"] = float(es["fire_cd"]) - delta
		if float(es["fire_cd"]) <= 0.0:
			es["fire_cd"] = 0.78 if is_b else 1.35
			if is_b:
				for bx in [-75.0, 0.0, 75.0]:
					enemy_bullets.append({"pos": epos + Vector2(0, 22), "vel": Vector2(bx, 185.0)})
			else:
				var dir_to_p: Vector2 = (jet_pos - epos).normalized()
				enemy_bullets.append({"pos": epos + Vector2(0, 12), "vel": dir_to_p * 175.0})

		if not is_b and epos.distance_to(jet_pos) < 24.0:
			enemy_ships.remove_at(i)
			_damage_console_player()
			continue
		if epos.y > LCD_RECT.size.y + 20.0:
			enemy_ships.remove_at(i)

	for i in range(enemy_bullets.size() - 1, -1, -1):
		var eb: Dictionary = enemy_bullets[i]
		var bpos: Vector2 = (eb["pos"] as Vector2) + (eb["vel"] as Vector2) * delta
		eb["pos"] = bpos
		if bpos.distance_to(jet_pos) < 15.0:
			enemy_bullets.remove_at(i)
			_damage_console_player()
			continue
		if bpos.y > LCD_RECT.size.y or bpos.x < 0.0 or bpos.x > LCD_RECT.size.x:
			enemy_bullets.remove_at(i)

	for i in range(sky_powerups.size() - 1, -1, -1):
		var pu: Dictionary = sky_powerups[i]
		var ppos: Vector2 = (pu["pos"] as Vector2) + Vector2(0.0, 82.0 * delta)
		pu["pos"] = ppos
		if ppos.distance_to(jet_pos) < 24.0:
			jet_triple = true
			score += 30
			SynthAudio.play(sfx_player, "powerup_8bit", GameState.sfx_volume * 0.8)
			sky_powerups.remove_at(i)
		elif ppos.y > LCD_RECT.size.y:
			sky_powerups.remove_at(i)

func _update_zombie_hunt(delta: float) -> void:
	if muzzle_flash_t > 0.0:
		muzzle_flash_t = maxf(0.0, muzzle_flash_t - delta)
	if headshot_popup_t > 0.0:
		headshot_popup_t = maxf(0.0, headshot_popup_t - delta)
	if reload_t > 0.0:
		reload_t = maxf(0.0, reload_t - delta)
		if reload_t <= 0.0:
			ammo = MAX_AMMO

	hunt_spawn_cd -= delta
	if hunt_spawn_cd <= 0.0 and hunt_zombies.size() < 5:
		hunt_spawn_cd = randf_range(0.68, 1.05)
		hunt_zombies.append({
			"pos": Vector2(randf_range(68.0, LCD_RECT.size.x - 68.0), randf_range(128.0, 255.0)),
			"scale": 0.58,
			"hp": 2,
			"wobble": randf() * TAU
		})

	for i in range(hunt_zombies.size() - 1, -1, -1):
		var hz: Dictionary = hunt_zombies[i]
		hz["wobble"] = float(hz["wobble"]) + delta * 4.5
		var sc: float = float(hz["scale"]) + delta * 0.16
		hz["scale"] = sc
		var zpos: Vector2 = hz["pos"]
		zpos.x = clampf(zpos.x + sin(float(hz["wobble"])) * 24.0 * delta, 54.0, LCD_RECT.size.x - 54.0)
		zpos.y = clampf(zpos.y + delta * 14.0, 120.0, 315.0)
		hz["pos"] = zpos
		if sc >= 1.38:
			hunt_zombies.remove_at(i)
			_damage_console_player()

func _update_dodge_404(delta: float) -> void:
	dodge_spawn_cd -= delta
	if dodge_spawn_cd <= 0.0:
		dodge_spawn_cd = randf_range(0.46, 0.72)
		var is_star: bool = (randf() < 0.34)
		dodge_hazards.append({
			"lane": randi_range(0, 2),
			"x": LCD_RECT.size.x + 20.0,
			"star": is_star
		})

	for i in range(dodge_hazards.size() - 1, -1, -1):
		var dh: Dictionary = dodge_hazards[i]
		var nx: float = float(dh["x"]) - 285.0 * delta
		dh["x"] = nx
		if nx >= 46.0 and nx <= 86.0 and int(dh["lane"]) == dodge_lane:
			if bool(dh["star"]):
				dodge_combo += 1
				score += 20 + mini(30, dodge_combo * 5)
				_spawn_lcd_sparks(Vector2(66.0, 96.0 + float(dodge_lane) * 92.0), Color(1.0, 0.92, 0.32, 1.0), 7)
				SynthAudio.play(sfx_player, "powerup_8bit", GameState.sfx_volume * 0.7)
			else:
				dodge_combo = 0
				_damage_console_player()
			dodge_hazards.remove_at(i)
			continue
		if nx < -24.0:
			if not bool(dh["star"]):
				score += 8
			dodge_hazards.remove_at(i)

func _damage_console_player() -> void:
	if hit_flash_t > 0.05:
		return
	player_hp -= 1
	hit_flash_t = 0.45
	SynthAudio.play(sfx_player, "explosion_8bit", GameState.sfx_volume * 0.8)

func _draw() -> void:
	# Backdrop gelap di belakang konsol
	draw_rect(Rect2(0.0, 0.0, 1280.0, 720.0), Color(0.01, 0.01, 0.02, 0.88), true)

	# 1. Casing Perangkat Handheld "ROOM-BOY 404"
	draw_rect(BODY_RECT, Color(0.17, 0.19, 0.23, 1.0), true)
	draw_rect(BODY_RECT, Color(0.36, 0.41, 0.49, 1.0), false, 4.0)
	draw_rect(Rect2(BODY_RECT.position.x + 12.0, BODY_RECT.position.y + 12.0, BODY_RECT.size.x - 24.0, 56.0), Color(0.11, 0.12, 0.15, 1.0), true)

	var fnt: Font = ThemeDB.fallback_font
	if fnt != null:
		draw_string(fnt, Vector2(195.0, 98.0), "ROOM-BOY 404  •  SURVIVAL SYSTEM", HORIZONTAL_ALIGNMENT_LEFT, 360.0, 18, Color(0.75, 0.88, 0.98, 1.0))

	# Indikator LED Charger + Bar Persentase Baterai Real-Time
	var bat: int = GameState.console_battery
	var is_charging_now: bool = charging_flash_t > 0.0
	var led_col := Color(1.0, 0.86, 0.22, 1.0) if is_charging_now else (Color(0.28, 0.95, 0.52, 1.0) if bat >= 35 else Color(0.98, 0.24, 0.22, 1.0))
	draw_circle(Vector2(650.0, 91.0), 7.0, led_col)
	if fnt != null:
		var chg_txt: String = GameState.L("⚡ MENGISI DAYA...", "⚡ CHARGING...") if is_charging_now else (GameState.L("☀️ SURYA +20%/PAGI", "☀️ SOLAR +20%/DAWN") if bat < 100 else GameState.L("🟢 PENUH", "🟢 FULL"))
		draw_string(fnt, Vector2(666.0, 96.0), chg_txt, HORIZONTAL_ALIGNMENT_LEFT, 195.0, 13, led_col)

	var bat_box := Rect2(875.0, 78.0, 165.0, 24.0)
	draw_rect(bat_box, Color(0.06, 0.07, 0.09, 1.0), true)
	draw_rect(bat_box, Color(0.55, 0.62, 0.70, 1.0), false, 2.0)
	draw_rect(Rect2(bat_box.end.x, bat_box.position.y + 6.0, 6.0, 12.0), Color(0.55, 0.62, 0.70, 1.0), true)
	var bat_fill_col := Color(0.28, 0.94, 0.52, 1.0) if bat >= 45 else (Color(0.98, 0.78, 0.22, 1.0) if bat >= 20 else Color(0.98, 0.24, 0.22, 1.0))
	draw_rect(Rect2(bat_box.position.x + 3.0, bat_box.position.y + 3.0, 159.0 * (float(bat) / 100.0), 18.0), bat_fill_col, true)
	if fnt != null:
		draw_string(fnt, Vector2(880.0, 95.0), "BAT %d%%" % bat, HORIZONTAL_ALIGNMENT_CENTER, 155.0, 13, Color(0.98, 0.98, 0.98, 1.0))

	# Bezel Layar LCD & Grille Speaker
	draw_rect(Rect2(LCD_RECT.position.x - 16.0, LCD_RECT.position.y - 16.0, LCD_RECT.size.x + 32.0, LCD_RECT.size.y + 32.0), Color(0.08, 0.09, 0.11, 1.0), true)
	for sp_i in range(5):
		var sy: float = 435.0 + float(sp_i) * 12.0
		draw_line(Vector2(982.0, sy), Vector2(1062.0, sy), Color(0.09, 0.10, 0.12, 1.0), 4.0)

	# 2. Isi Layar LCD (Meredup Sedikit Bila Baterai < 25%)
	var lcd_bg := Color(0.04, 0.10, 0.08, 1.0)
	if screen_state == "playing" and active_game == "sky_raid":
		lcd_bg = Color(0.03, 0.05, 0.11, 1.0)
	elif screen_state == "playing" and active_game == "zombie_hunt":
		lcd_bg = Color(0.08, 0.06, 0.07, 1.0)
	draw_rect(LCD_RECT, lcd_bg, true)

	if screen_state == "boot" and fnt != null:
		draw_string(fnt, LCD_RECT.position + Vector2(0.0, 165.0), "ROOM-OS v4.04", HORIZONTAL_ALIGNMENT_CENTER, LCD_RECT.size.x, 28, Color(0.45, 0.98, 0.65, 1.0))
		var bar_w: float = 280.0 * clampf(boot_t / 0.68, 0.0, 1.0)
		draw_rect(Rect2(LCD_RECT.position.x + 150.0, LCD_RECT.position.y + 195.0, 280.0, 14.0), Color(0.12, 0.24, 0.18, 1.0), false, 2.0)
		draw_rect(Rect2(LCD_RECT.position.x + 152.0, LCD_RECT.position.y + 197.0, bar_w, 10.0), Color(0.45, 0.98, 0.65, 1.0), true)

	elif screen_state == "menu" and fnt != null:
		draw_string(fnt, LCD_RECT.position + Vector2(0.0, 36.0), GameState.L("📼 PILIH KASET PERMAINAN", "📼 SELECT GAME CARTRIDGE"), HORIZONTAL_ALIGNMENT_CENTER, LCD_RECT.size.x, 19, Color(0.48, 0.98, 0.68, 1.0))

	elif screen_state == "playing":
		if active_game == "sky_raid":
			_draw_sky_raid(fnt)
		elif active_game == "zombie_hunt":
			_draw_zombie_hunt(fnt)
		else:
			_draw_dodge_404(fnt)

		for pt in particles:
			var ppos: Vector2 = LCD_RECT.position + (pt["pos"] as Vector2)
			if LCD_RECT.has_point(ppos):
				draw_circle(ppos, 3.0, pt["col"] as Color)

		# Top HUD Bar di Dalam Layar LCD (HP, Skor, Timer)
		draw_rect(Rect2(LCD_RECT.position.x, LCD_RECT.position.y, LCD_RECT.size.x, 30.0), Color(0.0, 0.0, 0.0, 0.62), true)
		if fnt != null:
			var hearts: String = "♥".repeat(maxi(0, player_hp))
			draw_string(fnt, LCD_RECT.position + Vector2(12.0, 21.0), "HP: %s" % hearts, HORIZONTAL_ALIGNMENT_LEFT, 140.0, 15, Color(1.0, 0.42, 0.45, 1.0))
			draw_string(fnt, LCD_RECT.position + Vector2(190.0, 21.0), "SCORE: %d" % score, HORIZONTAL_ALIGNMENT_CENTER, 200.0, 15, Color(0.48, 0.98, 0.66, 1.0))
			draw_string(fnt, LCD_RECT.position + Vector2(420.0, 21.0), "%.1fs" % game_time_left, HORIZONTAL_ALIGNMENT_RIGHT, 146.0, 15, Color(0.98, 0.88, 0.34, 1.0))

		if hit_flash_t > 0.0:
			draw_rect(LCD_RECT, Color(0.98, 0.16, 0.16, hit_flash_t * 0.55), true)

	# Efek Garis Scanline LCD & Redup Baterai Lemah
	for sy in range(int(LCD_RECT.position.y), int(LCD_RECT.end.y), 6):
		draw_line(Vector2(LCD_RECT.position.x, float(sy)), Vector2(LCD_RECT.end.x, float(sy)), Color(0.0, 0.0, 0.0, 0.10), 1.0)
	if bat < 25:
		draw_rect(LCD_RECT, Color(0.0, 0.0, 0.0, 0.24), true)
	draw_rect(LCD_RECT, Color(0.28, 0.52, 0.40, 0.85), false, 2.0)

func _draw_sky_raid(fnt: Font) -> void:
	var ox: Vector2 = LCD_RECT.position
	# Bintang latar bergerak
	for s_i in range(22):
		var sx: float = float((s_i * 79 + 23) % int(LCD_RECT.size.x - 16)) + 8.0
		var sy: float = fmod(float(s_i * 47) + sky_scroll * (0.5 + float(s_i % 3) * 0.35), LCD_RECT.size.y - 34.0) + 32.0
		draw_circle(ox + Vector2(sx, sy), 1.5, Color(0.75, 0.88, 1.0, 0.55))

	# Powerup
	for pu in sky_powerups:
		var pp: Vector2 = ox + (pu["pos"] as Vector2)
		draw_circle(pp, 10.0, Color(0.25, 0.95, 1.0, 0.95))
		if fnt != null:
			draw_string(fnt, pp + Vector2(-5.0, 5.0), "P", HORIZONTAL_ALIGNMENT_LEFT, 16.0, 13, Color(0.04, 0.08, 0.12, 1.0))

	# Peluru pemain
	for pb in player_bullets:
		var bp: Vector2 = ox + (pb["pos"] as Vector2)
		draw_rect(Rect2(bp.x - 2.0, bp.y - 7.0, 4.0, 12.0), Color(0.38, 0.96, 1.0, 1.0), true)

	# Peluru musuh
	for eb in enemy_bullets:
		var ep: Vector2 = ox + (eb["pos"] as Vector2)
		draw_circle(ep, 4.0, Color(1.0, 0.32, 0.28, 1.0))

	# Pesawat musuh & Gunship Mini-Boss
	for es in enemy_ships:
		var ep: Vector2 = ox + (es["pos"] as Vector2)
		if bool(es["boss"]):
			var bw: float = 84.0
			draw_colored_polygon(PackedVector2Array([ep + Vector2(-bw * 0.5, -14), ep + Vector2(bw * 0.5, -14), ep + Vector2(26, 22), ep + Vector2(-26, 22)]), Color(0.78, 0.22, 0.24, 1.0))
			draw_rect(Rect2(ep.x - 36.0, ep.y - 26.0, 72.0, 6.0), Color(0.15, 0.15, 0.18, 1.0), true)
			draw_rect(Rect2(ep.x - 36.0, ep.y - 26.0, 72.0 * (float(es["hp"]) / float(es["max_hp"])), 6.0), Color(1.0, 0.36, 0.28, 1.0), true)
		else:
			draw_colored_polygon(PackedVector2Array([ep + Vector2(-16, -10), ep + Vector2(16, -10), ep + Vector2(0, 14)]), Color(0.95, 0.45, 0.24, 1.0))

	# Jet Tempur Pemain
	var jp: Vector2 = ox + jet_pos
	draw_colored_polygon(PackedVector2Array([jp + Vector2(0, -18), jp + Vector2(18, 14), jp + Vector2(0, 7), jp + Vector2(-18, 14)]), Color(0.38, 0.94, 0.68, 1.0))
	draw_circle(jp + Vector2(0, 14), 4.5, Color(1.0, 0.78, 0.24, 0.9))

func _draw_zombie_hunt(fnt: Font) -> void:
	var ox: Vector2 = LCD_RECT.position
	# Latar barikade lobi remang-remang
	draw_rect(Rect2(ox.x, ox.y + 225.0, LCD_RECT.size.x, 131.0), Color(0.12, 0.10, 0.09, 1.0), true)
	draw_line(ox + Vector2(0, 225), ox + Vector2(LCD_RECT.size.x, 225), Color(0.28, 0.22, 0.16, 1.0), 3.0)

	# Urutkan zombie dari jauh ke dekat
	for hz in hunt_zombies:
		var zp: Vector2 = ox + (hz["pos"] as Vector2)
		var sc: float = float(hz["scale"])
		var body_r := Rect2(zp.x - 22.0 * sc, zp.y - 18.0 * sc, 44.0 * sc, 54.0 * sc)
		draw_rect(body_r, Color(0.24, 0.30, 0.22, 1.0), true)
		var head_p := zp + Vector2(0.0, -34.0 * sc)
		draw_circle(head_p, 16.0 * sc, Color(0.42, 0.62, 0.36, 1.0))
		draw_circle(head_p + Vector2(-5.5 * sc, -2.0 * sc), maxf(2.0, 3.2 * sc), Color(1.0, 0.20, 0.20, 1.0))
		draw_circle(head_p + Vector2(5.5 * sc, -2.0 * sc), maxf(2.0, 3.2 * sc), Color(1.0, 0.20, 0.20, 1.0))

	if headshot_popup_t > 0.0 and fnt != null:
		draw_string(fnt, ox + headshot_popup_pos + Vector2(-48.0, -18.0), "HEADSHOT! +35", HORIZONTAL_ALIGNMENT_CENTER, 96.0, 13, Color(1.0, 0.92, 0.28, 1.0))

	# Crosshair Bidikan Taktis
	var cp: Vector2 = ox + aim_pos
	var ch_col := Color(1.0, 0.92, 0.30, 1.0) if muzzle_flash_t > 0.0 else Color(0.42, 1.0, 0.58, 0.95)
	draw_circle(cp, 16.0 if muzzle_flash_t <= 0.0 else 22.0, Color(1.0, 0.85, 0.30, 0.28) if muzzle_flash_t > 0.0 else Color(0, 0, 0, 0))
	draw_line(cp + Vector2(-18, 0), cp + Vector2(-5, 0), ch_col, 2.0)
	draw_line(cp + Vector2(5, 0), cp + Vector2(18, 0), ch_col, 2.0)
	draw_line(cp + Vector2(0, -18), cp + Vector2(0, -5), ch_col, 2.0)
	draw_line(cp + Vector2(0, 5), cp + Vector2(0, 18), ch_col, 2.0)
	draw_circle(cp, 2.5, Color(1.0, 0.28, 0.28, 1.0))

	# Indikator Peluru Magazine di Kiri Bawah LCD
	if fnt != null:
		if reload_t > 0.0:
			draw_string(fnt, ox + Vector2(14.0, 344.0), GameState.L("🔄 MENGISI PELURU...", "🔄 RELOADING..."), HORIZONTAL_ALIGNMENT_LEFT, 220.0, 14, Color(1.0, 0.82, 0.28, 1.0))
		else:
			var shells: String = "▮".repeat(ammo) + "▯".repeat(MAX_AMMO - ammo)
			draw_string(fnt, ox + Vector2(14.0, 344.0), "AMMO: %s  [R]" % shells, HORIZONTAL_ALIGNMENT_LEFT, 250.0, 14, Color(0.88, 0.96, 0.88, 1.0))

func _draw_dodge_404(fnt: Font) -> void:
	var ox: Vector2 = LCD_RECT.position
	for ln in range(3):
		var ly: float = ox.y + 96.0 + float(ln) * 92.0
		draw_line(Vector2(ox.x + 12.0, ly + 28.0), Vector2(ox.x + LCD_RECT.size.x - 12.0, ly + 28.0), Color(0.24, 0.48, 0.34, 0.45), 2.0)

	var py: float = ox.y + 96.0 + float(dodge_lane) * 92.0
	draw_circle(Vector2(ox.x + 66.0, py), 16.0, Color(0.42, 0.96, 0.66, 1.0))
	if fnt != null and dodge_combo >= 2:
		draw_string(fnt, ox + Vector2(14.0, 344.0), "COMBO x%d!" % dodge_combo, HORIZONTAL_ALIGNMENT_LEFT, 180.0, 14, Color(1.0, 0.88, 0.32, 1.0))

	for dh in dodge_hazards:
		var hx: float = ox.x + float(dh["x"])
		var hy: float = ox.y + 96.0 + float(int(dh["lane"])) * 92.0
		if hx < ox.x + 8.0 or hx > ox.x + LCD_RECT.size.x - 8.0:
			continue
		if bool(dh["star"]):
			draw_circle(Vector2(hx, hy), 13.0, Color(1.0, 0.88, 0.26, 1.0))
		else:
			draw_rect(Rect2(hx - 15.0, hy - 15.0, 30.0, 30.0), Color(0.95, 0.26, 0.24, 1.0), true)
