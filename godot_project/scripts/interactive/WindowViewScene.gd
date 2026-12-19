extends Control
## WindowViewScene.gd
## Pemandangan & Interaksi Jendela Lantai 4 Kamar 404:
## - Langit siang/sore/malam, kepulan asap kebakaran, gedung terbakar berapi bergerak
## - Jalanan aspal bawah dengan mobil terbengkalai (lampu hazard berkedip) & lampu jalan
## - Kerumunan 7..14 zombie berjalan pincang di jalanan bawah (bukan cuma 1!)
## - Interaktif: Geser kursor untuk parallax mengintip di sela teralis, & Klik/Tahan untuk
##   Teropong / Sorot Senter Pengintai yang memperbesar area & memberi laporan visual!

signal spot_reported(msg: String)

const SynthAudio = preload("res://scripts/interactive/SynthAudio.gd")

var sfx_player: AudioStreamPlayer = null
var zombie_tex: Texture2D = null

var anim_t: float = 0.0
var mouse_uv: Vector2 = Vector2(0.5, 0.5)
var mouse_local: Vector2 = Vector2(450.0, 210.0)
var is_zooming: bool = false
var street_zombies: Array[Dictionary] = []
var smoke_puffs: Array[Dictionary] = []
var rain_drops: Array[Dictionary] = []

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(900.0, 420.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_CROSS

	sfx_player = AudioStreamPlayer.new()
	add_child(sfx_player)
	zombie_tex = _load_tex_safe("res://assets/characters/npc_zombie.svg")

	for i in range(14):
		street_zombies.append({
			"x": randf_range(35.0, 865.0),
			"y": randf_range(316.0, 396.0),
			"dir": 1.0 if (i % 2 == 0) else -1.0,
			"spd": randf_range(12.0, 28.0),
			"phase": randf() * TAU,
			"sc": randf_range(0.52, 0.76)
		})
	for i in range(7):
		smoke_puffs.append({
			"x": randf_range(80.0, 820.0),
			"y": randf_range(65.0, 170.0),
			"r": randf_range(44.0, 76.0),
			"spd": randf_range(8.0, 16.0),
			"ph": randf() * TAU
		})
	for i in range(36):
		rain_drops.append({
			"x": randf_range(0.0, 900.0),
			"y": randf_range(0.0, 420.0),
			"spd": randf_range(290.0, 410.0)
		})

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

func _gui_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		mouse_local = Vector2(clampf(mm.position.x, 0.0, 900.0), clampf(mm.position.y, 0.0, 420.0))
		mouse_uv = Vector2(mouse_local.x / 900.0, mouse_local.y / 420.0)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			mouse_local = Vector2(clampf(mb.position.x, 0.0, 900.0), clampf(mb.position.y, 0.0, 420.0))
			is_zooming = mb.pressed
			if mb.pressed:
				SynthAudio.play(sfx_player, "light_click", GameState.sfx_volume * 0.75)
				_inspect_at_cursor(mouse_local)
			queue_redraw()

func _inspect_at_cursor(pt: Vector2) -> void:
	var lvl: int = GameState.get_current_level()
	var ch: int = GameState.current_chapter
	var z_count: int = clampi(6 + lvl * 2, 7, street_zombies.size())
	var msg := ""
	if ch == 2:
		if pt.y >= 270.0:
			msg = GameState.L("🔍 [Teropong] %d zombie mengerumuni parkiran depan persis di balik kaca Lobi!", "🔍 [Binoculars] %d infected crowd the driveway right outside the Lobby glass!") % z_count
		else:
			msg = GameState.L("🔍 [Teropong] Mobil terbengkalai & lampu hazard masih menyala di halaman Lobi Lantai 1.", "🔍 [Binoculars] Abandoned vehicles with blinking hazards block the 1st-floor lobby front.")
	elif ch == 3:
		if pt.y >= 290.0:
			SynthAudio.play(sfx_player, "water_glug", GameState.sfx_volume * 0.55, 0.95, 1.1)
			msg = GameState.L("🔍 [Teropong] Air limbah hijau beriak di dasar saluran Basement.", "🔍 [Binoculars] Green toxic runoff ripples along the Basement drainage channel.")
		else:
			msg = GameState.L("🔍 [Teropong] Dari kisi ventilasi tampak siluet kaki zombie melintas di trotoar atas!", "🔍 [Binoculars] Through the vent grate, zombie boots drag past along the sidewalk above!")
	elif ch == 4:
		if pt.y < 170.0:
			SynthAudio.play(sfx_player, "thunder_distant", GameState.sfx_volume * 0.65)
			msg = GameState.L("🔍 [Teropong] Hujan badai menyapu cakrawala—sorot lampu helikopter patroli tampak dari kejauhan!", "🔍 [Binoculars] Storm rain sweeps the horizon—distant rescue chopper searchlights scan the clouds!")
		else:
			msg = GameState.L("🔍 [Teropong] Dari Atap Gedung tampak blok-blok kota terbakar & kerumunan di bawah sana.", "🔍 [Binoculars] From the Rooftop edge, burning city blocks glow far beneath the storm.")
	elif ch == 5:
		if pt.y >= 260.0:
			msg = GameState.L("🔍 [Teropong] Kawat berduri perimeter Karantina bergetar diterjang %d zombie & truk militer rusak!", "🔍 [Binoculars] Quarantine barbed-wire fences shake under %d infected beside stalled APCs!") % z_count
		else:
			SynthAudio.play(sfx_player, "keycard_beep", GameState.sfx_volume * 0.45, 0.95, 1.05)
			msg = GameState.L("🔍 [Teropong] Sirene merah menara pengawas menyapu seluruh sektor karantina.", "🔍 [Binoculars] Watchtower red beacons sweep relentlessly across the quarantine sector.")
	else:
		if pt.y >= 292.0:
			var near_car: bool = (absf(pt.x - 245.0) < 85.0 or absf(pt.x - 690.0) < 85.0)
			if near_car:
				msg = GameState.L("🔍 [Teropong] Mobil terbengkalai dengan lampu hazard masih berkedip di tengah jalan.", "🔍 [Binoculars] Abandoned car with hazard blinkers still flashing in the street.")
			else:
				msg = GameState.L("🔍 [Teropong] Terlihat sekitar %d zombie berjalan pincang menyusuri aspal di bawah Lantai 4!", "🔍 [Binoculars] Spotted roughly %d zombies limping along the asphalt below Floor 4!") % z_count
		elif pt.y >= 170.0:
			msg = GameState.L("🔍 [Teropong] Blok bangunan seberang terbakar & beberapa jendela apartemen gelap gulita.", "🔍 [Binoculars] Neighboring city blocks are burning with darkened apartment windows.")
		else:
			if lvl >= 5 or bool(GameState.quest_flags.get("heli_signal_sent", false)):
				msg = GameState.L("🔍 [Teropong] Helikopter patroli menyapu langit dengan lampu sorot!", "🔍 [Binoculars] A patrol helicopter sweeps the night sky with its searchlight!")
			else:
				msg = GameState.L("🔍 [Teropong] Kepulan asap tebal membumbung di langit kota yang terisolasi.", "🔍 [Binoculars] Thick smoke plumes rise across the quarantined city skyline.")
	spot_reported.emit(msg)

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	anim_t += delta
	var lvl: int = GameState.get_current_level()
	var active_z: int = clampi(6 + lvl * 2, 7, street_zombies.size())
	for i in range(active_z):
		var zb: Dictionary = street_zombies[i]
		var nx: float = float(zb["x"]) + float(zb["dir"]) * float(zb["spd"]) * delta
		if nx < 22.0:
			nx = 22.0
			zb["dir"] = 1.0
		elif nx > 878.0:
			nx = 878.0
			zb["dir"] = -1.0
		zb["x"] = nx

	for sp in smoke_puffs:
		sp["x"] = float(sp["x"]) + float(sp["spd"]) * delta
		if float(sp["x"]) > 980.0:
			sp["x"] = -80.0

	if bool(GameState.crafted_upgrades.get("rain_catcher", false)) or GameState.current_chapter == 4:
		for rd in rain_drops:
			rd["y"] = float(rd["y"]) + float(rd["spd"]) * delta
			rd["x"] = float(rd["x"]) - 42.0 * delta
			if float(rd["y"]) > 420.0:
				rd["y"] = -12.0
				rd["x"] = randf_range(0.0, 940.0)
	queue_redraw()

func _draw() -> void:
	var w: float = 900.0
	var h: float = 420.0
	var lvl: int = GameState.get_current_level()
	var is_night: bool = GameState.is_night_time
	var is_dusk: bool = (not is_night and GameState.action_points == 1)
	var px_shift: Vector2 = (mouse_uv - Vector2(0.5, 0.5)) * Vector2(-28.0, -14.0)

	var ch: int = GameState.current_chapter
	var sky_top := Color(0.24, 0.34, 0.46, 1.0)
	var sky_bot := Color(0.46, 0.56, 0.66, 1.0)
	if is_night:
		sky_top = Color(0.04, 0.05, 0.12, 1.0)
		sky_bot = Color(0.14, 0.08, 0.14, 1.0)
	elif is_dusk:
		sky_top = Color(0.22, 0.11, 0.16, 1.0)
		sky_bot = Color(0.68, 0.32, 0.16, 1.0)
	draw_rect(Rect2(0.0, 0.0, w, 175.0), sky_top, true)
	draw_rect(Rect2(0.0, 175.0, w, 125.0), sky_bot, true)

	var has_rc: bool = bool(GameState.crafted_upgrades.get("rain_catcher", false))

	if ch == 3:
		# CHAPTER 3 BASEMENT: Kisi ventilasi rendah sejajar trotoar + genangan saluran bawah tanah!
		draw_rect(Rect2(0.0, 148.0, w, h - 148.0), Color(0.07, 0.11, 0.08, 1.0), true)
		draw_rect(Rect2(0.0, 126.0, w, 24.0), Color(0.22, 0.24, 0.22, 1.0), true)
		# Siluet zombie berjalan di trotoar atas kisi (terlihat setengah bawahnya!)
		var active_zb: int = clampi(4 + lvl, 4, 8)
		for bi in range(active_zb):
			var zb: Dictionary = street_zombies[bi]
			var bx: float = float(zb["x"]) + px_shift.x * 0.85
			var step: float = sin(anim_t * 5.0 + float(zb["phase"])) * 7.0
			draw_rect(Rect2(bx - 12.0, 22.0, 24.0, 96.0), Color(0.12, 0.16, 0.14, 0.95), true)
			draw_line(Vector2(bx - 5.0, 114.0), Vector2(bx - 6.0 - step, 134.0), Color(0.09, 0.12, 0.10, 1.0), 8.0)
			draw_line(Vector2(bx + 5.0, 114.0), Vector2(bx + 6.0 + step, 134.0), Color(0.09, 0.12, 0.10, 1.0), 8.0)
		# Pipa air menetes & filter kondensasi basement (jika rain_catcher aktif)
		if has_rc:
			draw_rect(Rect2(752.0, 152.0, 32.0, 138.0), Color(0.24, 0.32, 0.28, 1.0), true)
			draw_rect(Rect2(742.0, 278.0, 52.0, 62.0), Color(0.24, 0.64, 0.86, 0.90), true)
	else:
		# Matahari / Bulan (Ch.4 di atas langit badai dengan kilat petir!)
		var orb_pos := Vector2(150.0, 82.0) + px_shift * 0.25
		if is_night:
			draw_circle(orb_pos, 28.0, Color(0.92, 0.95, 1.0, 0.90))
			draw_circle(orb_pos + Vector2(10.0, -4.0), 24.0, sky_top)
		else:
			draw_circle(orb_pos, 46.0, Color(1.0, 0.84, 0.40, 0.18))
			draw_circle(orb_pos, 28.0, Color(0.98, 0.78, 0.26, 0.88))

		if ch == 4 and fmod(anim_t, 7.5) < 0.14:
			draw_rect(Rect2(0.0, 0.0, w, 260.0), Color(0.86, 0.92, 1.0, 0.28), true)

		# Asap Kebakaran Bergerak
		for sp in smoke_puffs:
			var s_pos := Vector2(float(sp["x"]), float(sp["y"]) + sin(anim_t * 1.4 + float(sp["ph"])) * 6.0) + px_shift * 0.4
			draw_circle(s_pos, float(sp["r"]), Color(0.12, 0.13, 0.16, 0.42))

		# 2. Siluet Gedung Kota & Api Kebakaran (Ch.4 dilihat jauh ke bawah dari puncak atap!)
		var roof_drop: float = 95.0 if ch == 4 else 0.0
		var bldgs := [
			Rect2(10.0, 145.0 + roof_drop, 130.0, 165.0),
			Rect2(130.0, 118.0 + roof_drop, 145.0, 192.0),
			Rect2(270.0, 165.0 + roof_drop, 120.0, 145.0),
			Rect2(385.0, 102.0 + roof_drop, 160.0, 208.0),
			Rect2(540.0, 152.0 + roof_drop, 135.0, 158.0),
			Rect2(670.0, 128.0 + roof_drop, 140.0, 182.0),
			Rect2(805.0, 158.0 + roof_drop, 125.0, 152.0)
		]
		for idx in range(bldgs.size()):
			var br: Rect2 = bldgs[idx]
			var sbr := Rect2(br.position + px_shift * 0.65, br.size)
			draw_rect(sbr, Color(0.10, 0.12, 0.17, 1.0), true)
			for wy in range(int(sbr.position.y) + 18, mini(int(h) - 20, int(sbr.end.y) - 22), 32):
				for wx in range(int(sbr.position.x) + 16, int(sbr.end.x) - 20, 28):
					var lit: bool = ((wx * 3 + wy + idx) % 5 == 0)
					draw_rect(Rect2(float(wx), float(wy), 12.0, 18.0), Color(0.95, 0.62, 0.20, 0.85) if lit else Color(0.05, 0.06, 0.09, 0.9), true)
			if idx in [1, 4]:
				_draw_flame(Vector2(sbr.position.x + sbr.size.x * 0.5, sbr.position.y + 8.0), 46.0, 38.0, float(idx))

		# Menara Sirene Jauh Berputar
		var sr_pt := Vector2(465.0, 100.0 + roof_drop * 0.65) + px_shift * 0.65
		var s_ang: float = anim_t * 2.2
		for k in range(2):
			var a0: float = s_ang + float(k) * PI
			draw_colored_polygon(PackedVector2Array([
				sr_pt,
				sr_pt + Vector2(cos(a0 - 0.18), sin(a0 - 0.18)) * 180.0,
				sr_pt + Vector2(cos(a0 + 0.18), sin(a0 + 0.18)) * 180.0
			]), Color(1.0, 0.20, 0.16, 0.16))
		draw_circle(sr_pt, 5.0, Color(1.0, 0.26, 0.20, 0.95))

		if ch != 4:
			# 3. Trotoar & Jalanan Aspal (Ch.2 Lobi jauh lebih dekat & besar daripada Ch.1/Ch.5!)
			var road_y: float = (242.0 if ch == 2 else 294.0) + px_shift.y * 0.8
			draw_rect(Rect2(0.0, road_y - 14.0, w, 16.0), Color(0.22, 0.23, 0.26, 1.0), true)
			draw_rect(Rect2(0.0, road_y, w, h - road_y + 20.0), Color(0.08, 0.09, 0.13, 1.0), true)
			var mid_y: float = road_y + 52.0
			for dx in range(18, 900, 56):
				draw_rect(Rect2(float(dx) + px_shift.x * 0.85, mid_y, 30.0, 4.0), Color(0.46, 0.48, 0.56, 0.65), true)

			for slx in [180.0, 720.0]:
				var lx: float = slx + px_shift.x * 0.85
				draw_line(Vector2(lx, road_y - 12.0), Vector2(lx, road_y - 64.0), Color(0.18, 0.20, 0.24, 1.0), 4.0)
				draw_circle(Vector2(lx, road_y - 66.0), 4.5, Color(1.0, 0.88, 0.50, 0.85))
				draw_colored_polygon(PackedVector2Array([
					Vector2(lx, road_y - 64.0),
					Vector2(lx - 38.0, road_y + 42.0),
					Vector2(lx + 38.0, road_y + 42.0)
				]), Color(1.0, 0.88, 0.52, 0.10 if is_night else 0.05))

			if ch >= 5:
				# Truk/APC Militer Pos Karantina
				_draw_abandoned_car(Vector2(245.0, road_y + 24.0) + px_shift * 0.9, Color(0.24, 0.30, 0.22, 1.0), 0.0)
				_draw_abandoned_car(Vector2(690.0, road_y + 68.0) + px_shift * 0.95, Color(0.22, 0.26, 0.20, 1.0), 1.4)
			else:
				_draw_abandoned_car(Vector2(245.0, road_y + 24.0) + px_shift * 0.9, Color(0.45, 0.18, 0.16, 1.0), 0.0)
				_draw_abandoned_car(Vector2(690.0, road_y + 68.0) + px_shift * 0.95, Color(0.20, 0.30, 0.42, 1.0), 1.4)

			var active_z: int = clampi(6 + lvl * 2, 7, street_zombies.size())
			var z_scale_ch: float = 1.42 if ch == 2 else 1.0
			for i in range(active_z):
				var zb: Dictionary = street_zombies[i]
				var zpos := Vector2(float(zb["x"]), float(zb["y"]) - (34.0 if ch == 2 else 0.0) + px_shift.y * 0.9) + Vector2(px_shift.x * 0.92, 0.0)
				var sc: float = float(zb["sc"]) * z_scale_ch
				var limp: float = absf(sin(anim_t * 4.5 + float(zb["phase"]))) * 3.0
				if zombie_tex != null:
					var zw: float = 42.0 * sc
					var zh: float = 64.0 * sc
					draw_texture_rect(zombie_tex, Rect2(zpos.x - zw * 0.5, zpos.y - zh - limp, zw, zh), false)
				else:
					draw_rect(Rect2(zpos.x - 10.0 * sc, zpos.y - 44.0 * sc - limp, 20.0 * sc, 44.0 * sc), Color(0.26, 0.48, 0.28, 1.0), true)
				draw_circle(Vector2(zpos.x - 3.0 * sc, zpos.y - 52.0 * sc - limp), 1.8 * sc, Color(1.0, 0.20, 0.18, 1.0))
				draw_circle(Vector2(zpos.x + 3.0 * sc, zpos.y - 52.0 * sc - limp), 1.8 * sc, Color(1.0, 0.20, 0.18, 1.0))

		# 5. Sorot Helikopter Patroli
		if lvl >= 5 or ch == 4 or bool(GameState.quest_flags.get("heli_signal_sent", false)):
			var bx: float = 450.0 + sin(anim_t * 1.5) * 260.0
			draw_colored_polygon(PackedVector2Array([
				Vector2(bx - 16.0, 0.0), Vector2(bx + 16.0, 0.0),
				Vector2(bx + 120.0, h), Vector2(bx - 120.0, h)
			]), Color(0.98, 0.96, 0.72, 0.14))

		# 6. Hujan & Corong Penampung Hujan (TIDAK muncul di Basement Ch.3!)
		if has_rc or ch == 4:
			for rd in rain_drops:
				var rp := Vector2(float(rd["x"]), float(rd["y"]))
				draw_line(rp, rp + Vector2(-4.0, 14.0), Color(0.55, 0.85, 1.0, 0.45), 1.4)
		if has_rc and ch == 3:
			# Ch.3 Basement: Kondensor & Saringan Pipa Bersih (Bukan Corong Hujan!)
			draw_rect(Rect2(752.0, 298.0, 96.0, 24.0), Color(0.28, 0.36, 0.32, 0.96), true)
			draw_rect(Rect2(768.0, 322.0, 64.0, 36.0), Color(0.22, 0.56, 0.78, 0.92), true)
			draw_rect(Rect2(780.0, 358.0, 40.0, 52.0), Color(0.20, 0.72, 0.92, 0.92), true)
		elif has_rc:
			draw_colored_polygon(PackedVector2Array([
				Vector2(760.0, 322.0), Vector2(855.0, 322.0), Vector2(822.0, 362.0), Vector2(793.0, 362.0)
			]), Color(0.28, 0.65, 0.92, 0.92))
			draw_rect(Rect2(792.0, 362.0, 32.0, 48.0), Color(0.22, 0.56, 0.82, 0.92), true)

	# 7. Bingkai Pengamatan Unik per Chapter!
	if ch == 2:
		# Kaca Lobi Lantai 1: Mullion aluminium lebar + pantulan kaca
		for mx in [225.0, 450.0, 675.0]:
			draw_rect(Rect2(mx - 8.0, 0.0, 16.0, h), Color(0.10, 0.13, 0.18, 0.96), true)
		draw_rect(Rect2(0.0, 0.0, w, 14.0), Color(0.08, 0.10, 0.14, 0.96), true)
		draw_rect(Rect2(0.0, h - 18.0, w, 18.0), Color(0.08, 0.10, 0.14, 0.96), true)
		draw_colored_polygon(PackedVector2Array([Vector2(40.0, 0.0), Vector2(180.0, 0.0), Vector2(80.0, h), Vector2(0.0, h)]), Color(0.75, 0.90, 1.0, 0.05))
	elif ch == 3:
		# Kisi Ventilasi Basement: Dinding beton gelap di atas + kisi horizontal + genangan hijau di bawah
		draw_rect(Rect2(0.0, 290.0, w, 130.0), Color(0.05, 0.13, 0.08, 0.92), true)
		draw_rect(Rect2(0.0, 345.0, w, 75.0), Color(0.14, 0.52, 0.24, 0.35 + 0.12 * sin(anim_t * 2.5)), true)
		for gy in range(28, 390, 48):
			draw_rect(Rect2(0.0, float(gy), w, 12.0), Color(0.06, 0.08, 0.06, 0.95), true)
	elif ch == 4:
		# Atap Terbuka: TANPA teralis besi! Hanya pagar parapet beton rendah di bawah
		draw_rect(Rect2(0.0, h - 54.0, w, 54.0), Color(0.15, 0.17, 0.21, 0.98), true)
		draw_line(Vector2(0.0, h - 54.0), Vector2(w, h - 54.0), Color(0.32, 0.36, 0.44, 0.95), 4.0)
	elif ch == 5:
		# Pos Karantina: Celah pengawas bunker + kawat berduri perimeter + lampu merah berkedip
		for px in [160.0, 450.0, 740.0]:
			draw_rect(Rect2(px - 6.0, 140.0, 12.0, 210.0), Color(0.14, 0.13, 0.14, 0.95), true)
		draw_line(Vector2(0.0, 175.0), Vector2(w, 175.0), Color(0.55, 0.56, 0.58, 0.80), 2.5)
		draw_line(Vector2(0.0, 215.0), Vector2(w, 215.0), Color(0.55, 0.56, 0.58, 0.80), 2.5)
		draw_rect(Rect2(0.0, 0.0, w, 92.0), Color(0.07, 0.06, 0.08, 0.98), true)
		draw_rect(Rect2(0.0, h - 78.0, w, 78.0), Color(0.07, 0.06, 0.08, 0.98), true)
	else:
		# Chapter 1: Teralis Besi Jendela Lantai 4 di Latar Depan
		for bx in [115.0, 290.0, 465.0, 640.0, 815.0]:
			draw_rect(Rect2(bx - 6.0, 0.0, 12.0, h), Color(0.06, 0.06, 0.07, 0.96), true)
		draw_rect(Rect2(0.0, 0.0, w, 10.0), Color(0.06, 0.06, 0.07, 0.96), true)
		draw_rect(Rect2(0.0, h - 12.0, w, 12.0), Color(0.06, 0.06, 0.07, 0.96), true)

	# 8. Lensa Teropong / Crosshair Pengintai Interaktif saat Klik/Tahan!
	if is_zooming:
		draw_circle(mouse_local, 78.0, Color(0.65, 0.92, 1.0, 0.14))
		draw_circle(mouse_local, 78.0, Color(0.45, 0.96, 0.68, 0.92), false, 3.0)
		draw_line(mouse_local + Vector2(-92.0, 0.0), mouse_local + Vector2(-58.0, 0.0), Color(0.45, 0.96, 0.68, 0.85), 2.0)
		draw_line(mouse_local + Vector2(58.0, 0.0), mouse_local + Vector2(92.0, 0.0), Color(0.45, 0.96, 0.68, 0.85), 2.0)
		draw_line(mouse_local + Vector2(0.0, -92.0), mouse_local + Vector2(0.0, -58.0), Color(0.45, 0.96, 0.68, 0.85), 2.0)
		draw_line(mouse_local + Vector2(0.0, 58.0), mouse_local + Vector2(0.0, 92.0), Color(0.45, 0.96, 0.68, 0.85), 2.0)
	else:
		var fnt: Font = ThemeDB.fallback_font
		if fnt != null:
			draw_rect(Rect2(14.0, 14.0, 390.0, 26.0), Color(0.04, 0.05, 0.07, 0.72), true)
			draw_string(fnt, Vector2(22.0, 32.0), GameState.L("🔭 Geser & Klik area luar untuk Teropong", "🔭 Move & Click outside to Binocular-Spot"), HORIZONTAL_ALIGNMENT_LEFT, 376.0, 12, Color(0.85, 0.94, 1.0, 0.95))

func _draw_abandoned_car(pos: Vector2, body_col: Color, phase: float) -> void:
	draw_rect(Rect2(pos.x - 38.0, pos.y - 16.0, 76.0, 24.0), body_col, true)
	draw_rect(Rect2(pos.x - 22.0, pos.y - 28.0, 44.0, 14.0), body_col.darkened(0.12), true)
	draw_circle(Vector2(pos.x - 22.0, pos.y + 8.0), 7.0, Color(0.08, 0.08, 0.10, 1.0))
	draw_circle(Vector2(pos.x + 22.0, pos.y + 8.0), 7.0, Color(0.08, 0.08, 0.10, 1.0))
	var blink: bool = sin(anim_t * 6.5 + phase) > 0.1
	if blink:
		draw_circle(Vector2(pos.x - 36.0, pos.y - 6.0), 4.5, Color(1.0, 0.65, 0.12, 0.95))
		draw_circle(Vector2(pos.x + 36.0, pos.y - 6.0), 4.5, Color(1.0, 0.65, 0.12, 0.95))

func _draw_flame(base_pos: Vector2, w: float, h: float, phase: float) -> void:
	var sway: float = sin(anim_t * 8.0 + phase) * 5.0
	draw_colored_polygon(PackedVector2Array([
		base_pos + Vector2(-w * 0.4, 0.0),
		base_pos + Vector2(sway, -h),
		base_pos + Vector2(w * 0.4, 0.0)
	]), Color(0.96, 0.30, 0.10, 0.92))
	draw_colored_polygon(PackedVector2Array([
		base_pos + Vector2(-w * 0.22, 0.0),
		base_pos + Vector2(sway * 0.5, -h * 0.65),
		base_pos + Vector2(w * 0.22, 0.0)
	]), Color(1.0, 0.84, 0.24, 0.96))
