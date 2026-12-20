extends Control
## WindowViewScene.gd
## Pemandangan & Interaksi Jendela / Celah Pengawas Lintas Chapter (1–5):
## - Tanpa Teropong: kota, jalanan, dan target jauh tertutup kabut gelap jarak jauh.
## - Tahan Klik Kiri (atau Klik Kanan toggle): buka Lensa Teropong Optik (lampu/kabut tersingkap),
##   Scroll Roda Mouse mengatur perbesaran (2.0x - 6.0x), serta memindai 4 Titik Pengintaian Tersembunyi (+3% Waras 1x/hari)!

signal spot_reported(msg: String)

const SynthAudio = preload("res://scripts/interactive/SynthAudio.gd")

var sfx_player: AudioStreamPlayer = null
var zombie_tex: Texture2D = null

var anim_t: float = 0.0
var mouse_uv: Vector2 = Vector2(0.5, 0.5)
var mouse_local: Vector2 = Vector2(450.0, 210.0)
var is_zooming: bool = false
var scope_locked: bool = false
var scope_zoom: float = 3.5

var street_zombies: Array[Dictionary] = []
var smoke_puffs: Array[Dictionary] = []
var rain_drops: Array[Dictionary] = []
var recon_targets: Array[Dictionary] = []
var recon_chapter: int = -1
var recon_day: int = -1
var active_scan_idx: int = -1
var scan_progress: float = 0.0
var ping_flash_t: float = 0.0
var ping_flash_pos: Vector2 = Vector2.ZERO

func _ready() -> void:
	_sync_viewport_bounds()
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
	_ensure_recon_targets()

func _sync_viewport_bounds() -> void:
	var p_ctrl := get_parent() as Control
	var target_sz := p_ctrl.size if (p_ctrl != null and p_ctrl.size.x > 10.0 and p_ctrl.size.y > 10.0) else Vector2(900.0, 420.0)
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = target_sz
	custom_minimum_size = target_sz

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_RESIZED:
		_sync_viewport_bounds()
		if what == NOTIFICATION_VISIBILITY_CHANGED and visible:
			scope_locked = false
			is_zooming = false
			scan_progress = 0.0
			active_scan_idx = -1
			_ensure_recon_targets()

func _ensure_recon_targets() -> void:
	var ch: int = clampi(GameState.current_chapter, 1, 5)
	var cur_d: int = GameState.day
	if not GameState.window_recon_rewarded_today and _get_scanned_count() >= 4:
		recon_chapter = -1
	if recon_chapter == ch and recon_day == cur_d and recon_targets.size() == 4:
		return
	recon_chapter = ch
	recon_day = cur_d
	recon_targets.clear()
	match ch:
		2:
			recon_targets = [
				{"id": "car", "pos": Vector2(235.0, 272.0), "scanned": false, "icon": "🚗", "title_id": "Mobil Patroli Mogok", "title_en": "Stalled Patrol Cruiser", "desc_id": "Pintu mobil terbuka & kotak medis kosong terlihat jelas dari dekat.", "desc_en": "Door hangs open over an empty paramedic case."},
				{"id": "runners", "pos": Vector2(560.0, 315.0), "scanned": false, "icon": "🧟", "title_id": "Pelari Malam Lobi", "title_en": "Lobby Night Runners", "desc_id": "Beberapa terinfeksi berkumpul tepat di luar kaca lobi menunggu suara!", "desc_en": "Fast infected crouching just outside the lobby glass awaiting sound!"},
				{"id": "hazmat_mark", "pos": Vector2(180.0, 148.0), "scanned": false, "icon": "📡", "title_id": "Suar Relai Jalanan", "title_en": "Street Relay Beacon", "desc_id": "Lampu relai darurat masih berkedip lemah di seberang jalan raya.", "desc_en": "A weak emergency relay strobe still blinks across the avenue."},
				{"id": "crate", "pos": Vector2(720.0, 290.0), "scanned": false, "icon": "📦", "title_id": "Peti Logistik Jalan", "title_en": "Avenue Supply Crate", "desc_id": "Sisa peti suplai bersegel di dekat gerbang utama yang terkepung.", "desc_en": "A sealed supply box abandoned beside the overrun main gate."}
			]
		3:
			recon_targets = [
				{"id": "boots", "pos": Vector2(215.0, 96.0), "scanned": false, "icon": "🥾", "title_id": "Langkah Patroli Atas", "title_en": "Sidewalk Footsteps", "desc_id": "Sepasang siluet terseret pelan tepat di atas kisi trotoar.", "desc_en": "Heavy boots dragging directly across the street grate overhead."},
				{"id": "runoff", "pos": Vector2(510.0, 355.0), "scanned": false, "icon": "🧪", "title_id": "Aliran Limbah Kimia", "title_en": "Toxic Drain Stream", "desc_id": "Cairan hijau berpendar membawa spora dari sektor terowongan.", "desc_en": "Bioluminescent runoff carrying spores from the deep tunnel sector."},
				{"id": "valve", "pos": Vector2(775.0, 298.0), "scanned": false, "icon": "⚙️", "title_id": "Katup Saluran Luar", "title_en": "Outer Drain Valve", "desc_id": "Pipa luar berembun—jalur kondensasi air bersih masih mengalir.", "desc_en": "Outer steel pipe still condenses usable clean moisture."},
				{"id": "shadow", "pos": Vector2(680.0, 98.0), "scanned": false, "icon": "👁️", "title_id": "Pengintai Lubang Kisi", "title_en": "Grate Watcher", "desc_id": "Sosok membungkuk mengendus celah ventilasi dari luar!", "desc_en": "A hunched figure sniffs near the surface vent slit!"}
			]
		4:
			recon_targets = [
				{"id": "chopper", "pos": Vector2(465.0, 86.0), "scanned": false, "icon": "🚁", "title_id": "Koridor Helikopter", "title_en": "Chopper Corridor", "desc_id": "Jalur terbang malam melintas di utara menara—kode radio bisa menguncinya!", "desc_en": "Night flight corridor passes north—Radio codes can hail it from Day 5+!"},
				{"id": "tower_sos", "pos": Vector2(205.0, 185.0), "scanned": false, "icon": "🔦", "title_id": "Sinyal Senter Seberang", "title_en": "Distant Flashlight SOS", "desc_id": "Kedipan SOS dari atap blok sebelah—masih ada penyintas di luar sana!", "desc_en": "Rhythmic SOS beam from the neighboring roof—another survivor is out there!"},
				{"id": "blaze", "pos": Vector2(615.0, 225.0), "scanned": false, "icon": "🔥", "title_id": "Titik Api Blok Timur", "title_en": "East Block Wildfire", "desc_id": "Kebakaran memotong jalur jalanan timur menuju zona aman.", "desc_en": "Spreading rooftop fire has cut off the east avenue routes."},
				{"id": "street_swarm", "pos": Vector2(360.0, 315.0), "scanned": false, "icon": "☣️", "title_id": "Kerumunan Jalan Bawah", "title_en": "Street Horde Below", "desc_id": "Dari puncak atap tampak puluhan siluet berkumpul di halaman bawah.", "desc_en": "Dozens of infected silhouettes swarm the courtyard far below."}
			]
		5:
			recon_targets = [
				{"id": "apc", "pos": Vector2(245.0, 318.0), "scanned": false, "icon": "🚐", "title_id": "Konvoi APC Hazmat", "title_en": "Hazmat APC Convoy", "desc_id": "Kendaraan lapis baja terbengkalai di dekat sektor karantina.", "desc_en": "Stalled armored Hazmat carrier parked outside the quarantine barrier."},
				{"id": "wire", "pos": Vector2(465.0, 210.0), "scanned": false, "icon": "⛓️", "title_id": "Celah Kawat Berduri", "title_en": "Perimeter Wire Breach", "desc_id": "Pagar kawat berduri bergetar hebat oleh dorongan kerumunan.", "desc_en": "Barbed-wire fence shudders under relentless pressure from outside."},
				{"id": "siren_tw", "pos": Vector2(735.0, 125.0), "scanned": false, "icon": "🚨", "title_id": "Menara Sirene Sektor", "title_en": "Sector Siren Watchtower", "desc_id": "Lampu merah berputar menandai zona merah prioritas ekstraksi.", "desc_en": "Spinning red beacon marks the red-zone extraction perimeter."},
				{"id": "horde_q", "pos": Vector2(680.0, 326.0), "scanned": false, "icon": "🧬", "title_id": "Gelombang Wabah Puncak", "title_en": "Peak Outbreak Swarm", "desc_id": "Konsentrasi terinfeksi di luar pagar semakin padat!", "desc_en": "Infected density outside the perimeter wall keeps escalating!"}
			]
		_:
			recon_targets = [
				{"id": "sos_win", "pos": Vector2(205.0, 198.0), "scanned": false, "icon": "🔦", "title_id": "Kode Senter Blok Seberang", "title_en": "Opposite Block SOS Blink", "desc_id": "Kilatan senter berulang dari jendela lantai atas seberang—penyintas lain masih bertahan!", "desc_en": "Repeating SOS blink from a top-floor window opposite—someone else is holding out!"},
				{"id": "siren_hub", "pos": Vector2(465.0, 102.0), "scanned": false, "icon": "🚨", "title_id": "Menara Sirene Kota", "title_en": "City Siren Beacon", "desc_id": "Sorot merah menara memindai blok apartemen & jalur evakuasi helikopter.", "desc_en": "Watchtower red beacon sweeps the skyline and helicopter approach lane."},
				{"id": "car_hz", "pos": Vector2(245.0, 318.0), "scanned": false, "icon": "🚗", "title_id": "Mobil Hazard & Jalur Masuk", "title_en": "Hazard Sedan & Entryway", "desc_id": "Lampu hazard mobil terbengkalai menyorot sekumpulan zombie di aspal bawah.", "desc_en": "Flashing car hazards illuminate limping zombies along the street below."},
				{"id": "van_east", "pos": Vector2(690.0, 362.0), "scanned": false, "icon": "☣️", "title_id": "Bangkai Kendaraan Timur", "title_en": "East Curb Wreckage", "desc_id": "Gerakan terinfeksi berkumpul di sekitar kendaraan biru di sisi timur.", "desc_en": "Infected crowd tightly around the abandoned blue vehicle to the east."}
			]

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

func _get_scanned_count() -> int:
	var c: int = 0
	for rt in recon_targets:
		if bool(rt.get("scanned", false)):
			c += 1
	return c

func _gui_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		mouse_local = Vector2(clampf(mm.position.x, 0.0, 900.0), clampf(mm.position.y, 0.0, 420.0))
		mouse_uv = Vector2(mouse_local.x / 900.0, mouse_local.y / 420.0)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			scope_zoom = clampf(scope_zoom + 0.5, 2.0, 6.0)
			if is_zooming:
				SynthAudio.play(sfx_player, "light_click", GameState.sfx_volume * 0.45, 1.1, 1.2)
			accept_event()
			queue_redraw()
			return
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			scope_zoom = clampf(scope_zoom - 0.5, 2.0, 6.0)
			if is_zooming:
				SynthAudio.play(sfx_player, "light_click", GameState.sfx_volume * 0.45, 0.85, 0.95)
			accept_event()
			queue_redraw()
			return
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			mouse_local = Vector2(clampf(mb.position.x, 0.0, 900.0), clampf(mb.position.y, 0.0, 420.0))
			scope_locked = not scope_locked
			is_zooming = scope_locked
			SynthAudio.play(sfx_player, "light_click", GameState.sfx_volume * 0.7)
			if is_zooming:
				_inspect_at_cursor(mouse_local, true)
			accept_event()
			queue_redraw()
			return
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			mouse_local = Vector2(clampf(mb.position.x, 0.0, 900.0), clampf(mb.position.y, 0.0, 420.0))
			if mb.pressed:
				is_zooming = true
				SynthAudio.play(sfx_player, "light_click", GameState.sfx_volume * 0.75)
				_inspect_at_cursor(mouse_local, true)
			else:
				if not scope_locked:
					is_zooming = false
					active_scan_idx = -1
					scan_progress = 0.0
			accept_event()
			queue_redraw()

func _complete_recon_target(idx: int) -> void:
	if idx < 0 or idx >= recon_targets.size():
		return
	var rt: Dictionary = recon_targets[idx]
	var newly_found: bool = not bool(rt["scanned"])
	rt["scanned"] = true
	ping_flash_t = 0.85
	ping_flash_pos = rt["pos"] as Vector2
	var cnt: int = _get_scanned_count()
	var t_name: String = str(rt["title_en"] if GameState.language == "en" else rt["title_id"])
	var t_desc: String = str(rt["desc_en"] if GameState.language == "en" else rt["desc_id"])
	var header: String = "✓ [%d/4]" % cnt
	var bonus_txt: String = ""
	if cnt >= 4 and newly_found and GameState.claim_window_recon_bonus():
		SynthAudio.play(sfx_player, "powerup_8bit", GameState.sfx_volume * 0.85)
		bonus_txt = GameState.L(" • Semua titik terpetakan (+3% Waras)!", " • Full sector mapped (+3% Sanity)!")
	elif newly_found:
		SynthAudio.play(sfx_player, "keycard_beep", GameState.sfx_volume * 0.75, 0.95, 1.08)
	var msg: String = "%s %s %s — %s%s" % [header, str(rt["icon"]), t_name, t_desc, bonus_txt]
	spot_reported.emit(msg)

func _inspect_at_cursor(pt: Vector2, instant_lock: bool = false) -> void:
	_ensure_recon_targets()
	# Prioritaskan titik pengintaian tersembunyi di dekat lensa!
	var lens_hit_r: float = 52.0 + (scope_zoom - 2.0) * 6.0
	var best_idx: int = -1
	var best_d: float = lens_hit_r
	for i in range(recon_targets.size()):
		var rt: Dictionary = recon_targets[i]
		var d: float = pt.distance_to(rt["pos"] as Vector2)
		if d <= best_d:
			best_d = d
			best_idx = i
	if best_idx >= 0 and instant_lock:
		_complete_recon_target(best_idx)
		return

	var lvl: int = GameState.get_current_level()
	var ch: int = GameState.current_chapter
	var z_count: int = clampi(6 + lvl * 2, 7, street_zombies.size())
	var msg := ""
	if ch == 2:
		if pt.y >= 270.0:
			msg = GameState.L("🔭 [Teropong %.1fx] %d zombie mengerumuni parkiran persis di balik kaca Lobi!", "🔭 [Scope %.1fx] %d infected crowd the driveway right outside the Lobby glass!") % [scope_zoom, z_count]
		else:
			msg = GameState.L("🔭 [Teropong %.1fx] Mobil terbengkalai & suar jalan berkedip di halaman Lobi.", "🔭 [Scope %.1fx] Abandoned vehicles & street strobes blink outside Lobby Front.") % scope_zoom
	elif ch == 3:
		if pt.y >= 290.0:
			SynthAudio.play(sfx_player, "water_glug", GameState.sfx_volume * 0.55, 0.95, 1.1)
			msg = GameState.L("🔭 [Teropong %.1fx] Air limbah hijau beriak di dasar saluran Basement.", "🔭 [Scope %.1fx] Green toxic runoff ripples along the Basement drainage channel.") % scope_zoom
		else:
			msg = GameState.L("🔭 [Teropong %.1fx] Melalui kisi ventilasi tampak bayangan bergerak di trotoar atas!", "🔭 [Scope %.1fx] Through the vent grate, shadows shuffle along the sidewalk above!") % scope_zoom
	elif ch == 4:
		if pt.y < 170.0:
			SynthAudio.play(sfx_player, "thunder_distant", GameState.sfx_volume * 0.65)
			msg = GameState.L("🔭 [Teropong %.1fx] Langit badai disapu sorot lampu helikopter patroli dari kejauhan!", "🔭 [Scope %.1fx] Storm clouds split by distant rescue chopper searchlights!") % scope_zoom
		else:
			msg = GameState.L("🔭 [Teropong %.1fx] Arahkan lensa ke kilau target di atap & blok terbakar untuk memindai.", "🔭 [Scope %.1fx] Aim your lens at glints across the roofs & burning blocks to scan.") % scope_zoom
	elif ch == 5:
		if pt.y >= 260.0:
			msg = GameState.L("🔭 [Teropong %.1fx] Kawat berduri perimeter Karantina bergetar diterjang %d zombie!", "🔭 [Scope %.1fx] Quarantine barbed-wire fences shake under %d infected!") % [scope_zoom, z_count]
		else:
			SynthAudio.play(sfx_player, "keycard_beep", GameState.sfx_volume * 0.45, 0.95, 1.05)
			msg = GameState.L("🔭 [Teropong %.1fx] Sirene merah menara pengawas menyapu seluruh sektor karantina.", "🔭 [Scope %.1fx] Watchtower red beacons sweep across the quarantine sector.") % scope_zoom
	else:
		if pt.y >= 292.0:
			msg = GameState.L("🔭 [Teropong %.1fx] Sekitar %d zombie terlihat berjalan pincang di aspal bawah Lantai 4!", "🔭 [Scope %.1fx] Roughly %d zombies limp along the asphalt below Floor 4!") % [scope_zoom, z_count]
		elif pt.y >= 170.0:
			msg = GameState.L("🔭 [Teropong %.1fx] Periksa jendela blok seberang—cari kilau sinyal penyintas (4 titik)!", "🔭 [Scope %.1fx] Scan neighboring windows—look for subtle survivor glints (4 spots)!") % scope_zoom
		else:
			msg = GameState.L("🔭 [Teropong %.1fx] Kepulan asap tebal membumbung melintasi langit kota terisolasi.", "🔭 [Scope %.1fx] Thick smoke plumes rise across the quarantined city skyline.") % scope_zoom
	spot_reported.emit(msg)

func refresh_labels() -> void:
	_ensure_recon_targets()
	if is_visible_in_tree():
		spot_reported.emit(GameState.inspect_window())
	queue_redraw()

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	anim_t += delta
	if ping_flash_t > 0.0:
		ping_flash_t = maxf(0.0, ping_flash_t - delta)
	_ensure_recon_targets()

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

	# Auto-scan progresif jika pemain mengarahkan lensa teropong tepat di target selama 0.55 detik!
	if is_zooming:
		var hover_idx: int = -1
		var best_d: float = 54.0
		for i in range(recon_targets.size()):
			var rt: Dictionary = recon_targets[i]
			if not bool(rt["scanned"]):
				var d: float = mouse_local.distance_to(rt["pos"] as Vector2)
				if d <= best_d:
					best_d = d
					hover_idx = i
		if hover_idx >= 0:
			if active_scan_idx != hover_idx:
				active_scan_idx = hover_idx
				scan_progress = 0.0
			scan_progress += delta * 1.9
			if scan_progress >= 1.0:
				scan_progress = 0.0
				active_scan_idx = -1
				_complete_recon_target(hover_idx)
		else:
			active_scan_idx = -1
			scan_progress = 0.0
	queue_redraw()

func _draw() -> void:
	_ensure_recon_targets()
	var w: float = 900.0
	var h: float = 420.0
	var lvl: int = GameState.get_current_level()
	var is_night: bool = GameState.is_night_time
	var is_dusk: bool = (not is_night and GameState.action_points == 1)
	var ch: int = GameState.current_chapter

	# Parallax teropong lebih terasa saat lensa aktif
	var px_mult: float = 28.0 if is_zooming else 16.0
	var px_shift: Vector2 = (Vector2(0.5, 0.5) - mouse_uv) * Vector2(px_mult, px_mult * 0.65)

	# 1. Langit Kota
	var sky_top := Color(0.18, 0.30, 0.48, 1.0)
	var sky_bot := Color(0.45, 0.56, 0.72, 1.0)
	if ch == 3:
		sky_top = Color(0.03, 0.06, 0.05, 1.0)
		sky_bot = Color(0.09, 0.14, 0.10, 1.0)
	elif ch == 4:
		sky_top = Color(0.05, 0.08, 0.16, 1.0) if not is_night else Color(0.03, 0.04, 0.09, 1.0)
		sky_bot = Color(0.16, 0.24, 0.36, 1.0) if not is_night else Color(0.09, 0.12, 0.20, 1.0)
	elif ch >= 5:
		sky_top = Color(0.11, 0.06, 0.09, 1.0) if is_night else Color(0.20, 0.11, 0.12, 1.0)
		sky_bot = Color(0.28, 0.12, 0.14, 1.0)
	elif is_night:
		sky_top = Color(0.04, 0.05, 0.10, 1.0)
		sky_bot = Color(0.14, 0.08, 0.14, 1.0)
	elif is_dusk:
		sky_top = Color(0.22, 0.11, 0.16, 1.0)
		sky_bot = Color(0.68, 0.32, 0.16, 1.0)
	draw_rect(Rect2(0.0, 0.0, w, 175.0), sky_top, true)
	draw_rect(Rect2(0.0, 175.0, w, 125.0), sky_bot, true)

	var has_rc: bool = bool(GameState.crafted_upgrades.get("rain_catcher", false))

	if ch == 3:
		draw_rect(Rect2(0.0, 148.0, w, h - 148.0), Color(0.07, 0.11, 0.08, 1.0), true)
		draw_rect(Rect2(0.0, 126.0, w, 24.0), Color(0.22, 0.24, 0.22, 1.0), true)
		var active_zb: int = clampi(4 + lvl, 4, 8)
		for bi in range(active_zb):
			var zb: Dictionary = street_zombies[bi]
			var bx: float = float(zb["x"]) + px_shift.x * 0.85
			var step: float = sin(anim_t * 5.0 + float(zb["phase"])) * 7.0
			draw_rect(Rect2(bx - 12.0, 22.0, 24.0, 96.0), Color(0.12, 0.16, 0.14, 0.95), true)
			draw_line(Vector2(bx - 5.0, 114.0), Vector2(bx - 6.0 - step, 134.0), Color(0.09, 0.12, 0.10, 1.0), 8.0)
			draw_line(Vector2(bx + 5.0, 114.0), Vector2(bx + 6.0 + step, 134.0), Color(0.09, 0.12, 0.10, 1.0), 8.0)
		if has_rc:
			draw_rect(Rect2(752.0, 152.0, 32.0, 138.0), Color(0.24, 0.32, 0.28, 1.0), true)
			draw_rect(Rect2(742.0, 278.0, 52.0, 62.0), Color(0.24, 0.64, 0.86, 0.90), true)
	else:
		var orb_pos := Vector2(150.0, 82.0) + px_shift * 0.25
		if is_night:
			draw_circle(orb_pos, 28.0, Color(0.92, 0.95, 1.0, 0.90))
			draw_circle(orb_pos + Vector2(10.0, -4.0), 24.0, sky_top)
		else:
			draw_circle(orb_pos, 46.0, Color(1.0, 0.84, 0.40, 0.18))
			draw_circle(orb_pos, 28.0, Color(0.98, 0.78, 0.26, 0.88))

		if ch == 4 and fmod(anim_t, 7.5) < 0.14:
			draw_rect(Rect2(0.0, 0.0, w, 260.0), Color(0.86, 0.92, 1.0, 0.28), true)

		for sp in smoke_puffs:
			var s_pos := Vector2(float(sp["x"]), float(sp["y"]) + sin(anim_t * 1.4 + float(sp["ph"])) * 6.0) + px_shift * 0.4
			draw_circle(s_pos, float(sp["r"]), Color(0.12, 0.13, 0.16, 0.42))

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
				_draw_abandoned_car(Vector2(245.0, road_y + 24.0) + px_shift * 0.9, Color(0.24, 0.30, 0.22, 1.0), 0.0)
				_draw_abandoned_car(Vector2(690.0, road_y + 68.0) + px_shift * 0.95, Color(0.22, 0.26, 0.20, 1.0), 1.4)
			else:
				_draw_abandoned_car(Vector2(245.0, road_y + 24.0) + px_shift * 0.9, Color(0.45, 0.18, 0.16, 1.0), 0.0)
				_draw_abandoned_car(Vector2(690.0, road_y + 68.0) + px_shift * 0.95, Color(0.20, 0.30, 0.42, 1.0), 1.4)

			# Gambar Zombie: tanpa teropong terlihat jauh/samar di balik kabut; saat teropong terlihat tajam!
			var active_z: int = clampi(6 + lvl * 2, 7, street_zombies.size())
			var z_scale_ch: float = 1.42 if ch == 2 else 1.0
			for i in range(active_z):
				var zb: Dictionary = street_zombies[i]
				var zpos := Vector2(float(zb["x"]), float(zb["y"]) - (34.0 if ch == 2 else 0.0) + px_shift.y * 0.9) + Vector2(px_shift.x * 0.92, 0.0)
				var near_lens: bool = is_zooming and zpos.distance_to(mouse_local) <= 95.0
				var z_mul: float = lerpf(1.0, 1.38, clampf((scope_zoom - 2.0) / 4.0, 0.0, 1.0)) if near_lens else 1.0
				var sc: float = float(zb["sc"]) * z_scale_ch * z_mul
				var limp: float = absf(sin(anim_t * 4.5 + float(zb["phase"]))) * 3.0
				var z_mod: Color = Color(1.0, 1.0, 1.0, 1.0) if is_zooming else Color(0.42, 0.46, 0.56, 0.58)
				if zombie_tex != null:
					var zw: float = 42.0 * sc
					var zh: float = 64.0 * sc
					draw_texture_rect(zombie_tex, Rect2(zpos.x - zw * 0.5, zpos.y - zh - limp, zw, zh), false, z_mod)
				else:
					draw_rect(Rect2(zpos.x - 10.0 * sc, zpos.y - 44.0 * sc - limp, 20.0 * sc, 44.0 * sc), Color(0.26, 0.48, 0.28, 0.65 if not is_zooming else 1.0), true)
				if is_zooming:
					draw_circle(Vector2(zpos.x - 3.0 * sc, zpos.y - 52.0 * sc - limp), 1.8 * sc, Color(1.0, 0.20, 0.18, 1.0))
					draw_circle(Vector2(zpos.x + 3.0 * sc, zpos.y - 52.0 * sc - limp), 1.8 * sc, Color(1.0, 0.20, 0.18, 1.0))

		if lvl >= 5 or ch == 4 or bool(GameState.quest_flags.get("heli_signal_sent", false)):
			var bx: float = 450.0 + sin(anim_t * 1.5) * 260.0
			draw_colored_polygon(PackedVector2Array([
				Vector2(bx - 16.0, 0.0), Vector2(bx + 16.0, 0.0),
				Vector2(bx + 120.0, h), Vector2(bx - 120.0, h)
			]), Color(0.98, 0.96, 0.72, 0.14))

		if has_rc or ch == 4:
			for rd in rain_drops:
				var rp := Vector2(float(rd["x"]), float(rd["y"]))
				draw_line(rp, rp + Vector2(-4.0, 14.0), Color(0.55, 0.85, 1.0, 0.45), 1.4)
		if has_rc and ch == 3:
			draw_rect(Rect2(752.0, 298.0, 96.0, 24.0), Color(0.28, 0.36, 0.32, 0.96), true)
			draw_rect(Rect2(768.0, 322.0, 64.0, 36.0), Color(0.22, 0.56, 0.78, 0.92), true)
			draw_rect(Rect2(780.0, 358.0, 40.0, 52.0), Color(0.20, 0.72, 0.92, 0.92), true)
		elif has_rc:
			draw_colored_polygon(PackedVector2Array([
				Vector2(760.0, 322.0), Vector2(855.0, 322.0), Vector2(822.0, 362.0), Vector2(793.0, 362.0)
			]), Color(0.28, 0.65, 0.92, 0.92))

	# 6B. Kabut Gelap Jarak Jauh saat TANPA Teropong (membuat Teropong wajib untuk melihat detail & menemukan target!)
	if not is_zooming:
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.03, 0.04, 0.07, 0.58), true)
		# Kilau super tipis dari titik tersembunyi yang belum dipindai sebagai pancingan interaktif
		for rt in recon_targets:
			var rpos: Vector2 = (rt["pos"] as Vector2) + px_shift * 0.65
			var is_sc: bool = bool(rt["scanned"])
			if is_sc:
				draw_circle(rpos, 6.0, Color(0.32, 0.96, 0.56, 0.55))
			else:
				var twinkle: float = maxf(0.0, sin(anim_t * 3.8 + rpos.x * 0.02))
				if twinkle > 0.35:
					draw_circle(rpos, 3.2 + twinkle * 2.5, Color(0.98, 0.86, 0.36, twinkle * 0.45))

	# 7. Bingkai Pengamatan Unik per Chapter
	if ch == 2:
		for mx in [225.0, 450.0, 675.0]:
			draw_rect(Rect2(mx - 8.0, 0.0, 16.0, h), Color(0.10, 0.13, 0.18, 0.96), true)
		draw_rect(Rect2(0.0, 0.0, w, 14.0), Color(0.08, 0.10, 0.14, 0.96), true)
		draw_rect(Rect2(0.0, h - 18.0, w, 18.0), Color(0.08, 0.10, 0.14, 0.96), true)
		draw_colored_polygon(PackedVector2Array([Vector2(40.0, 0.0), Vector2(180.0, 0.0), Vector2(80.0, h), Vector2(0.0, h)]), Color(0.75, 0.90, 1.0, 0.05))
	elif ch == 3:
		draw_rect(Rect2(0.0, 290.0, w, 130.0), Color(0.05, 0.13, 0.08, 0.92), true)
		draw_rect(Rect2(0.0, 345.0, w, 75.0), Color(0.14, 0.52, 0.24, 0.35 + 0.12 * sin(anim_t * 2.5)), true)
		for gy in range(28, 390, 48):
			draw_rect(Rect2(0.0, float(gy), w, 12.0), Color(0.06, 0.08, 0.06, 0.95), true)
	elif ch == 4:
		draw_rect(Rect2(0.0, h - 54.0, w, 54.0), Color(0.15, 0.17, 0.21, 0.98), true)
		draw_line(Vector2(0.0, h - 54.0), Vector2(w, h - 54.0), Color(0.32, 0.36, 0.44, 0.95), 4.0)
	elif ch == 5:
		for px in [160.0, 450.0, 740.0]:
			draw_rect(Rect2(px - 6.0, 140.0, 12.0, 210.0), Color(0.14, 0.13, 0.14, 0.95), true)
		draw_line(Vector2(0.0, 175.0), Vector2(w, 175.0), Color(0.55, 0.56, 0.58, 0.80), 2.5)
		draw_line(Vector2(0.0, 215.0), Vector2(w, 215.0), Color(0.55, 0.56, 0.58, 0.80), 2.5)
		draw_rect(Rect2(0.0, 0.0, w, 92.0), Color(0.07, 0.06, 0.08, 0.98), true)
		draw_rect(Rect2(0.0, h - 78.0, w, 78.0), Color(0.07, 0.06, 0.08, 0.98), true)
	else:
		for bx in [115.0, 290.0, 465.0, 640.0, 815.0]:
			draw_rect(Rect2(bx - 6.0, 0.0, 12.0, h), Color(0.06, 0.06, 0.07, 0.96), true)
		draw_rect(Rect2(0.0, 0.0, w, 10.0), Color(0.06, 0.06, 0.07, 0.96), true)
		draw_rect(Rect2(0.0, h - 12.0, w, 12.0), Color(0.06, 0.06, 0.07, 0.96), true)

	# 8. Lensa Teropong Optik Nyata (Masking gelap luar lensa + target tersembunyi terungkap di dalam lensa!)
	var fnt: Font = ThemeDB.fallback_font
	if is_zooming:
		var lens_r: float = clampf(92.0 + (scope_zoom - 2.0) * 6.0, 88.0, 118.0)
		_draw_binocular_vignette(mouse_local, lens_r, w, h)
		# Tint penglihatan optik malam tipis di dalam lingkaran lensa
		draw_circle(mouse_local, lens_r, Color(0.28, 0.72, 0.56, 0.12))

		# Gambar detail target pengintaian yang berada di dalam jangkauan lensa!
		for i in range(recon_targets.size()):
			var rt: Dictionary = recon_targets[i]
			var rpos: Vector2 = rt["pos"] as Vector2
			var d: float = rpos.distance_to(mouse_local)
			if d <= lens_r + 18.0:
				var is_sc: bool = bool(rt["scanned"])
				var col_t := Color(0.35, 0.98, 0.58, 0.96) if is_sc else Color(1.0, 0.86, 0.28, 0.96)
				_draw_magnified_recon_badge(rpos, str(rt["icon"]), col_t, scope_zoom, is_sc, fnt)
				if active_scan_idx == i and scan_progress > 0.0:
					draw_arc(rpos, 28.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(scan_progress, 0.0, 1.0), 28, Color(0.35, 0.98, 0.65, 1.0), 4.0)

		if ping_flash_t > 0.0:
			var pr: float = 24.0 + (1.0 - ping_flash_t) * 44.0
			draw_arc(ping_flash_pos, pr, 0.0, TAU, 28, Color(0.42, 0.98, 0.64, ping_flash_t), 3.0)

		# Bingkai & Garis Bidik Lensa Teropong
		draw_arc(mouse_local, lens_r, 0.0, TAU, 48, Color(0.36, 0.96, 0.68, 0.94), 3.5)
		draw_arc(mouse_local, lens_r - 7.0, 0.0, TAU, 48, Color(0.20, 0.58, 0.44, 0.55), 1.5)
		draw_line(mouse_local + Vector2(-lens_r - 12.0, 0.0), mouse_local + Vector2(-22.0, 0.0), Color(0.45, 0.96, 0.68, 0.85), 2.0)
		draw_line(mouse_local + Vector2(22.0, 0.0), mouse_local + Vector2(lens_r + 12.0, 0.0), Color(0.45, 0.96, 0.68, 0.85), 2.0)
		draw_line(mouse_local + Vector2(0.0, -lens_r - 12.0), mouse_local + Vector2(0.0, -22.0), Color(0.45, 0.96, 0.68, 0.85), 2.0)
		draw_line(mouse_local + Vector2(0.0, 22.0), mouse_local + Vector2(0.0, lens_r + 12.0), Color(0.45, 0.96, 0.68, 0.85), 2.0)

		if fnt != null:
			var dist_m: int = clampi(int(round(290.0 - mouse_local.y * 0.45)), 35, 320)
			var tele_s: String = "ZOOM %.1fx  |  ~%dm  |  %d/4" % [scope_zoom, dist_m, _get_scanned_count()]
			var ty: float = mouse_local.y - lens_r - 14.0 if mouse_local.y > lens_r + 28.0 else mouse_local.y + lens_r + 24.0
			var tx: float = clampf(mouse_local.x - 120.0, 12.0, w - 252.0)
			draw_string_outline(fnt, Vector2(tx, ty), tele_s, HORIZONTAL_ALIGNMENT_CENTER, 240.0, 13, 4, Color(0.0, 0.0, 0.0, 0.95))
			draw_string(fnt, Vector2(tx, ty), tele_s, HORIZONTAL_ALIGNMENT_CENTER, 240.0, 13, Color(0.45, 0.98, 0.72, 1.0))

	# Banner Instruksi & Progres Terpindai di Kiri Atas (aman dari WinRainBadge di x>=540)
	if fnt != null:
		var sc_cnt: int = _get_scanned_count()
		var hint_str: String = GameState.L(
			"🔭 Terpindai: %d/4 • Tahan Kiri / Klik Kanan: Teropong • Scroll: Zoom",
			"🔭 Scanned: %d/4 • Hold Left / Right-Click: Scope • Scroll: Zoom"
		) % sc_cnt
		var col_rim := Color(0.32, 0.92, 0.56, 0.75) if sc_cnt >= 4 else Color(0.42, 0.68, 0.86, 0.62)
		draw_rect(Rect2(14.0, 14.0, 506.0, 28.0), Color(0.03, 0.04, 0.07, 0.88), true)
		draw_rect(Rect2(14.0, 14.0, 506.0, 28.0), col_rim, false, 1.5)
		draw_string_outline(fnt, Vector2(22.0, 33.0), hint_str, HORIZONTAL_ALIGNMENT_LEFT, 490.0, 13, 3, Color(0.0, 0.0, 0.0, 0.94))
		draw_string(fnt, Vector2(22.0, 33.0), hint_str, HORIZONTAL_ALIGNMENT_LEFT, 490.0, 13, Color(0.92, 0.98, 1.0, 0.98))

func _draw_binocular_vignette(center: Vector2, rad: float, w: float, h: float) -> void:
	# Menggelapkan seluruh area di luar lingkaran lensa teropong
	var segs: int = 36
	var mask_col := Color(0.01, 0.01, 0.02, 0.88)
	var far_r: float = maxf(w, h) * 1.6
	for i in range(segs):
		var a0: float = (float(i) / float(segs)) * TAU
		var a1: float = (float(i + 1) / float(segs)) * TAU
		var p_in0 := center + Vector2(cos(a0), sin(a0)) * rad
		var p_in1 := center + Vector2(cos(a1), sin(a1)) * rad
		var p_out0 := center + Vector2(cos(a0), sin(a0)) * far_r
		var p_out1 := center + Vector2(cos(a1), sin(a1)) * far_r
		draw_colored_polygon(PackedVector2Array([p_in0, p_out0, p_out1, p_in1]), mask_col)

func _draw_magnified_recon_badge(pos: Vector2, icon_s: String, col: Color, zoom_lvl: float, is_sc: bool, fnt: Font) -> void:
	var mag: float = clampf(1.0 + (zoom_lvl - 2.0) * 0.14, 1.0, 1.6)
	var br: float = 18.0 * mag
	draw_circle(pos, br, Color(col.r, col.g, col.b, 0.18))
	draw_arc(pos, br, 0.0, TAU, 24, col, 2.2)
	if not is_sc:
		var corner: float = br + 4.0
		draw_line(pos + Vector2(-corner, -corner + 6.0), pos + Vector2(-corner, -corner), col, 2.0)
		draw_line(pos + Vector2(-corner, -corner), pos + Vector2(-corner + 6.0, -corner), col, 2.0)
		draw_line(pos + Vector2(corner, corner - 6.0), pos + Vector2(corner, corner), col, 2.0)
		draw_line(pos + Vector2(corner, corner), pos + Vector2(corner - 6.0, corner), col, 2.0)
	if fnt != null:
		var fs: int = int(round(16.0 * mag))
		draw_string_outline(fnt, pos + Vector2(-12.0, float(fs) * 0.35), icon_s, HORIZONTAL_ALIGNMENT_CENTER, 24.0, fs, 3, Color(0.0, 0.0, 0.0, 0.92))
		draw_string(fnt, pos + Vector2(-12.0, float(fs) * 0.35), icon_s, HORIZONTAL_ALIGNMENT_CENTER, 24.0, fs, Color.WHITE)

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
