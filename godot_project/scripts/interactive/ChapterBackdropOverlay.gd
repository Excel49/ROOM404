extends Control
## ChapterBackdropOverlay.gd
## Arsitektur & Suasana Ruangan Penuh untuk Chapter 2-5
## Ditempatkan tepat di atas RoomBackground & di belakang ShelfProps/SurvivorCharacter
## agar tiap Chapter memiliki desain ruangan yang jauh berbeda dari Kamar 404.

var anim_t: float = 0.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = Vector2(1280.0, 720.0)
	custom_minimum_size = Vector2(1280.0, 720.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	if not visible:
		return
	if GameState.current_chapter >= 2:
		anim_t += delta
		queue_redraw()

func _draw() -> void:
	var ch: int = GameState.current_chapter
	if ch <= 1:
		return

	var night: bool = GameState.is_night_time
	var dusk: bool = (not night) and (GameState.action_points == 1)
	var fnt: Font = ThemeDB.fallback_font

	if ch == 2:
		# CHAPTER 2: POS LOBI BAWAH — Keramik Lobi, Layar CCTV Keamanan, Tanda EXIT, & Panel Sekring
		var wall_c := Color(0.10, 0.13, 0.19, 1.0) if night else (Color(0.24, 0.22, 0.25, 1.0) if dusk else Color(0.20, 0.25, 0.33, 1.0))
		var floor_c := Color(0.06, 0.08, 0.12, 1.0) if night else (Color(0.16, 0.14, 0.16, 1.0) if dusk else Color(0.14, 0.16, 0.21, 1.0))
		draw_rect(Rect2(0.0, 0.0, 1280.0, 530.0), wall_c, true)
		draw_rect(Rect2(0.0, 530.0, 1280.0, 190.0), floor_c, true)
		draw_line(Vector2(0.0, 530.0), Vector2(1280.0, 530.0), Color(0.06, 0.07, 0.10, 1.0), 5.0)
		for tx in range(120, 1280, 120):
			draw_line(Vector2(float(tx), 0.0), Vector2(float(tx), 530.0), Color(0.08, 0.10, 0.14, 0.45), 2.0)

		# Papan Lampu EXIT Lobi di atas pintu kiri
		draw_rect(Rect2(72.0, 82.0, 84.0, 28.0), Color(0.08, 0.48, 0.22, 1.0), true)
		draw_rect(Rect2(72.0, 82.0, 84.0, 28.0), Color(0.32, 0.92, 0.48, 0.85), false, 2.0)
		if fnt != null:
			draw_string(fnt, Vector2(72.0, 102.0), "EXIT", HORIZONTAL_ALIGNMENT_CENTER, 84.0, 14, Color(0.88, 1.0, 0.90, 1.0))

		# Jendela Kaca Lobi Besar (pemandangan jalanan depan)
		var win2_sky := Color(0.09, 0.15, 0.24, 1.0) if night else (Color(0.34, 0.22, 0.19, 1.0) if dusk else Color(0.16, 0.26, 0.38, 1.0))
		draw_rect(Rect2(435.0, 125.0, 235.0, 187.0), win2_sky, true)
		draw_rect(Rect2(435.0, 240.0, 235.0, 72.0), Color(0.05, 0.07, 0.10, 1.0), true)
		if night:
			# Pantulan cahaya sirene merah-biru tipis dari jalanan luar
			var sr_a: float = 0.08 + 0.10 * maxf(0.0, sin(anim_t * 3.8))
			var sb_a: float = 0.08 + 0.10 * maxf(0.0, -sin(anim_t * 3.8))
			draw_rect(Rect2(435.0, 125.0, 118.0, 115.0), Color(0.95, 0.20, 0.20, sr_a), true)
			draw_rect(Rect2(553.0, 125.0, 117.0, 115.0), Color(0.20, 0.52, 1.0, sb_a), true)
			# Siluet zombie berjalan perlahan di balik kaca lobi saat malam
			var zx: float = 460.0 + fmod(anim_t * 22.0, 185.0)
			var zbob: float = absf(sin(anim_t * 4.5)) * 4.0
			draw_circle(Vector2(zx, 224.0 - zbob), 10.0, Color(0.03, 0.05, 0.08, 0.88))
			draw_rect(Rect2(zx - 11.0, 235.0 - zbob, 22.0, 44.0 + zbob), Color(0.03, 0.05, 0.08, 0.88), true)
			draw_circle(Vector2(zx - 3.0, 223.0 - zbob), 1.8, Color(0.95, 0.25, 0.25, 0.85))
		draw_rect(Rect2(435.0, 125.0, 235.0, 187.0), Color(0.08, 0.10, 0.14, 1.0), false, 5.0)

		# Monitor CCTV Ganda di Dinding Kanan + Panel Sekring Berkedip
		draw_rect(Rect2(745.0, 124.0, 176.0, 78.0), Color(0.11, 0.12, 0.15, 1.0), true)
		var cctv_linked: bool = GameState.cctv_scouted_today
		var has_divert: bool = (not GameState.cctv_diverted_room.is_empty())
		var bezel_col := Color(0.32, 0.84, 0.96, 1.0) if cctv_linked else Color(0.30, 0.36, 0.44, 1.0)
		draw_rect(Rect2(745.0, 124.0, 176.0, 78.0), bezel_col, false, 2.5)
		for ci in range(2):
			var mx: float = 758.0 + float(ci) * 80.0
			var cam_flick: float = (0.86 + 0.14 * sin(anim_t * (5.0 + float(ci) * 2.5))) if cctv_linked else (0.72 + 0.28 * sin(anim_t * (4.0 + float(ci) * 3.0)))
			var scr_col := Color(0.10, 0.34, 0.28, cam_flick) if cctv_linked else Color(0.08, 0.22, 0.16, cam_flick)
			draw_rect(Rect2(mx, 134.0, 70.0, 52.0), scr_col, true)
			draw_line(Vector2(mx, 160.0), Vector2(mx + 70.0, 160.0), Color(0.38, 0.95, 0.65, 0.35 if cctv_linked else 0.22), 1.5)
			if cctv_linked:
				draw_line(Vector2(mx + 35.0, 134.0), Vector2(mx + 35.0, 186.0), Color(0.38, 0.95, 0.65, 0.26), 1.0)
				draw_circle(Vector2(mx + 61.0, 141.0), 3.0, Color(0.28, 1.0, 0.56, 0.9) if ci == 0 else (Color(0.98, 0.78, 0.24, 0.95) if has_divert else Color(0.95, 0.24, 0.24, 0.85)))
		if GameState.cctv_scanned_cams.size() > 0:
			for qi in range(mini(4, GameState.cctv_scanned_cams.size())):
				draw_circle(Vector2(760.0 + float(qi) * 10.0, 195.0), 2.5, Color(0.38, 0.96, 0.62, 0.95))

		draw_rect(Rect2(954.0, 148.0, 76.0, 102.0), Color(0.16, 0.19, 0.24, 1.0), true)
		draw_rect(Rect2(954.0, 148.0, 76.0, 102.0), Color(0.06, 0.07, 0.09, 1.0), false, 3.0)
		var ch2_short: bool = GameState.has_unresolved_room_event() and str(GameState.current_room_event.get("id", "")) == "short_circuit"
		var blink: bool = fmod(anim_t, 0.35 if ch2_short else 1.1) < (0.17 if ch2_short else 0.55)
		draw_circle(Vector2(976.0, 174.0), 5.0, Color(1.0, 0.25, 0.20, 1.0) if blink else Color(0.35, 0.10, 0.10, 1.0))
		draw_circle(Vector2(1002.0, 174.0), 5.0, Color(1.0, 0.85, 0.24, 1.0) if (not ch2_short or not blink) else Color(0.35, 0.20, 0.05, 1.0))
		if ch2_short and fmod(anim_t, 0.9) < 0.24:
			var spk_c := Vector2(992.0, 212.0)
			draw_circle(spk_c, 16.0, Color(1.0, 0.84, 0.28, 0.45))
			draw_line(spk_c, spk_c + Vector2(-14.0, 16.0), Color(1.0, 0.92, 0.45, 0.95), 2.5)
			draw_line(spk_c, spk_c + Vector2(12.0, 19.0), Color(1.0, 0.78, 0.28, 0.95), 2.5)

		_draw_chapter_furniture(2)
		# Garis Rolling Door pada pintu lobi kiri
		for ry in range(158, 515, 24):
			draw_line(Vector2(50.0, float(ry)), Vector2(180.0, float(ry)), Color(0.28, 0.32, 0.38, 0.65), 2.5)

	elif ch == 3:
		# CHAPTER 3: BASEMENT & TEROWONGAN — Pipa Industri Besar, Boiler Mesin, Kisi Drainase, & Uap Hijau
		var wall_c := Color(0.08, 0.13, 0.09, 1.0) if night else (Color(0.18, 0.20, 0.15, 1.0) if dusk else Color(0.15, 0.21, 0.16, 1.0))
		var floor_c := Color(0.05, 0.08, 0.06, 1.0) if night else (Color(0.12, 0.13, 0.10, 1.0) if dusk else Color(0.10, 0.14, 0.11, 1.0))
		draw_rect(Rect2(0.0, 0.0, 1280.0, 530.0), wall_c, true)
		draw_rect(Rect2(0.0, 530.0, 1280.0, 190.0), floor_c, true)

		# Deretan Pipa Industri Atas & Vertikal dengan Katup Merah
		draw_rect(Rect2(0.0, 42.0, 1280.0, 26.0), Color(0.24, 0.30, 0.25, 1.0), true)
		draw_rect(Rect2(0.0, 78.0, 1280.0, 16.0), Color(0.20, 0.25, 0.21, 1.0), true)
		draw_rect(Rect2(720.0, 68.0, 28.0, 462.0), Color(0.22, 0.28, 0.24, 1.0), true)
		draw_circle(Vector2(734.0, 220.0), 18.0, Color(0.75, 0.22, 0.18, 1.0))
		draw_circle(Vector2(734.0, 220.0), 18.0, Color(0.12, 0.10, 0.10, 1.0), false, 3.0)

		# Boiler / Mesin Tekanan Tinggi di Dinding Kanan + Uap Pipa Naik
		draw_rect(Rect2(835.0, 150.0, 148.0, 190.0), Color(0.16, 0.20, 0.18, 1.0), true)
		draw_rect(Rect2(835.0, 150.0, 148.0, 190.0), Color(0.07, 0.09, 0.08, 1.0), false, 3.0)
		for si in range(3):
			var sp_p: float = fmod(anim_t * 0.55 + float(si) * 0.33, 1.0)
			var sy: float = 144.0 - sp_p * 52.0
			var sx: float = 895.0 + sin(anim_t * 3.0 + float(si) * 2.1) * 8.0
			draw_circle(Vector2(sx, sy), 6.0 + sp_p * 10.0, Color(0.76, 0.88, 0.80, (1.0 - sp_p) * 0.28))
		var g_c := Vector2(909.0, 205.0)
		draw_circle(g_c, 26.0, Color(0.86, 0.86, 0.78, 1.0))
		var boiler_safe: bool = GameState.chapter_prop_used_today
		var nd_ang: float = (-2.3 + sin(anim_t * 2.0) * 0.14) if boiler_safe else (-0.6 + sin(anim_t * 6.0) * 0.45)
		var nd_col := Color(0.16, 0.72, 0.32, 1.0) if boiler_safe else Color(0.85, 0.18, 0.16, 1.0)
		draw_line(g_c, g_c + Vector2(cos(nd_ang), sin(nd_ang)) * 18.0, nd_col, 3.0)
		if boiler_safe:
			draw_circle(Vector2(909.0, 248.0), 5.0, Color(0.28, 0.95, 0.52, 0.95))

		# Kisi Ventilasi Drainase
		draw_rect(Rect2(435.0, 125.0, 235.0, 187.0), Color(0.04, 0.07, 0.05, 1.0), true)
		for vy in range(142, 305, 22):
			draw_line(Vector2(435.0, float(vy)), Vector2(670.0, float(vy)), Color(0.20, 0.26, 0.22, 1.0), 6.0)
		draw_rect(Rect2(435.0, 125.0, 235.0, 187.0), Color(0.08, 0.10, 0.08, 1.0), false, 5.0)

		var ma: float = 0.14 + 0.06 * sin(anim_t * 2.2)
		draw_rect(Rect2(0.0, 560.0, 1280.0, 160.0), Color(0.22, 0.82, 0.36, ma), true)
		# Tetesan air jatuh dari pipa atas ke lantai basement
		for di in range(2):
			var dp: float = fmod(anim_t * 0.85 + float(di) * 0.5, 1.0)
			var dx: float = 510.0 + float(di) * 185.0
			var dy: float = lerpf(94.0, 558.0, dp * dp)
			draw_circle(Vector2(dx, dy), 3.0, Color(0.55, 0.90, 0.72, 0.62))
		var ch3_leak: bool = GameState.has_unresolved_room_event() and str(GameState.current_room_event.get("id", "")) in ["green_pipe", "gas_vent"]
		if ch3_leak:
			for gi in range(4):
				var gp: float = fmod(anim_t * 0.65 + float(gi) * 0.25, 1.0)
				var gx: float = 734.0 + sin(anim_t * 3.0 + float(gi)) * 18.0
				var gy: float = 220.0 - gp * 95.0
				draw_circle(Vector2(gx, gy), 12.0 + gp * 16.0, Color(0.28, 0.92, 0.40, (1.0 - gp) * 0.34))
			draw_rect(Rect2(435.0, 125.0, 235.0, 187.0), Color(0.24, 0.88, 0.36, 0.16 + 0.10 * sin(anim_t * 4.0)), true)
		_draw_chapter_furniture(3)

	elif ch == 4:
		# CHAPTER 4: ATAP APARTEMEN (ROOFTOP) — Langit Badai Terbuka Penuh, Menara Antena, Tenda Tertutup, & Tas/Peti Airdrop!
		var sky_c := Color(0.04, 0.06, 0.14, 1.0) if night else (Color(0.22, 0.16, 0.22, 1.0) if dusk else Color(0.10, 0.16, 0.27, 1.0))
		draw_rect(Rect2(0.0, 0.0, 1280.0, 530.0), sky_c, true)
		if dusk:
			draw_rect(Rect2(0.0, 320.0, 1280.0, 210.0), Color(0.95, 0.48, 0.22, 0.22), true)
		if fmod(anim_t, 7.5) < 0.14:
			draw_rect(Rect2(0.0, 0.0, 1280.0, 530.0), Color(0.85, 0.92, 1.0, 0.32), true)
		for bx in range(40, 1260, 110):
			var bh: float = 120.0 + float((bx * 37) % 130)
			draw_rect(Rect2(float(bx), 530.0 - bh, 86.0, bh), Color(0.07, 0.09, 0.14, 1.0), true)

		# Menara Sinyal Radio Tinggi di Atap (Sisi Kanan Langit — Bebas Overlap Jendela!)
		draw_line(Vector2(746.0, 92.0), Vector2(702.0, 530.0), Color(0.28, 0.32, 0.40, 1.0), 5.0)
		draw_line(Vector2(746.0, 92.0), Vector2(790.0, 530.0), Color(0.28, 0.32, 0.40, 1.0), 5.0)
		draw_line(Vector2(728.0, 220.0), Vector2(764.0, 220.0), Color(0.28, 0.32, 0.40, 1.0), 3.0)
		draw_line(Vector2(716.0, 320.0), Vector2(776.0, 320.0), Color(0.28, 0.32, 0.40, 1.0), 3.0)
		var ba: float = 0.4 + 0.6 * absf(sin(anim_t * 3.8))
		draw_circle(Vector2(746.0, 92.0), 10.0, Color(1.0, 0.24, 0.20, ba))
		draw_circle(Vector2(746.0, 92.0), 32.0, Color(1.0, 0.24, 0.20, ba * 0.28))
		if GameState.radar_calibrated_today:
			var arc_r: float = 28.0 + fmod(anim_t * 42.0, 48.0)
			draw_arc(Vector2(746.0, 92.0), arc_r, -PI * 0.85, -PI * 0.15, 16, Color(0.32, 0.92, 1.0, 0.62), 2.5)
			draw_circle(Vector2(746.0, 92.0), 6.0, Color(0.32, 0.96, 1.0, 0.95))

		# Tetes Hujan Miring di Atas Atap
		for ri in range(42):
			var rx: float = fmod(float(ri * 67) + anim_t * 45.0, 1280.0)
			var ry: float = fmod(float(ri * 49) + anim_t * 420.0, 520.0)
			draw_line(Vector2(rx, ry), Vector2(rx - 5.0, ry + 16.0), Color(0.68, 0.86, 1.0, 0.34), 1.6)

		# Dak Beton Atap & Pagar Parapet Beton Rendah
		draw_rect(Rect2(0.0, 530.0, 1280.0, 190.0), Color(0.16, 0.18, 0.22, 1.0), true)
		draw_rect(Rect2(0.0, 444.0, 1280.0, 86.0), Color(0.12, 0.14, 0.18, 0.92), true)
		draw_line(Vector2(0.0, 444.0), Vector2(1280.0, 444.0), Color(0.28, 0.32, 0.38, 0.85), 4.0)

		_draw_chapter_furniture(4)

	else:
		# CHAPTER 5: ZONA KARANTINA MILITER — Panel Baja, Layar Analisa Vaksin, Tirai Biohazard, & Garis Hazard
		var wall_c := Color(0.12, 0.10, 0.12, 1.0) if night else (Color(0.22, 0.17, 0.18, 1.0) if dusk else Color(0.19, 0.17, 0.19, 1.0))
		draw_rect(Rect2(0.0, 0.0, 1280.0, 530.0), wall_c, true)
		draw_rect(Rect2(0.0, 530.0, 1280.0, 190.0), Color(0.10, 0.09, 0.10, 1.0), true)

		# Garis Peringatan Karantina Kuning-Hitam
		draw_rect(Rect2(0.0, 500.0, 1280.0, 30.0), Color(0.82, 0.64, 0.12, 0.85), true)
		for hx in range(0, 1280, 48):
			draw_colored_polygon(PackedVector2Array([
				Vector2(float(hx), 500.0), Vector2(float(hx) + 22.0, 500.0),
				Vector2(float(hx) + 10.0, 530.0), Vector2(float(hx) - 12.0, 530.0)
			]), Color(0.10, 0.10, 0.10, 0.92))

		# Jendela Pengawas Pos Militer (Siang vs Malam + Sapuan Sirene) + Layar Analisa Sampel Serum
		var win_ch5_c := Color(0.11, 0.04, 0.06, 1.0) if night else Color(0.24, 0.16, 0.17, 1.0)
		draw_rect(Rect2(435.0, 125.0, 235.0, 187.0), win_ch5_c, true)
		var w5_beam: float = 0.22 + 0.24 * absf(sin(anim_t * 3.5))
		draw_rect(Rect2(435.0, 125.0, 235.0, 187.0), Color(0.95, 0.18, 0.18, w5_beam if night else w5_beam * 0.45), true)
		draw_rect(Rect2(435.0, 125.0, 235.0, 187.0), Color(0.45, 0.48, 0.52, 1.0), false, 5.0)
		draw_rect(Rect2(790.0, 145.0, 170.0, 108.0), Color(0.08, 0.16, 0.22, 1.0), true)
		var bio_ok: bool = GameState.chapter_prop_used_today
		draw_rect(Rect2(790.0, 145.0, 170.0, 108.0), Color(0.28, 0.95, 0.65, 0.95) if bio_ok else Color(0.32, 0.78, 0.95, 0.90), false, 2.5)
		var pulse_b: float = (0.92 + 0.08 * sin(anim_t * 3.0)) if bio_ok else (0.55 + 0.45 * sin(anim_t * 6.0))
		draw_rect(Rect2(806.0, 175.0, 138.0 * pulse_b, 14.0), Color(0.28, 0.95, 0.65, 0.92 if bio_ok else 0.85), true)
		var scan_x: float = 804.0 + fmod(anim_t * 58.0, 142.0)
		draw_line(Vector2(scan_x, 152.0), Vector2(scan_x, 246.0), Color(0.45, 0.95, 1.0, 0.35), 2.0)
		if bio_ok:
			draw_circle(Vector2(944.0, 160.0), 4.5, Color(0.28, 0.98, 0.62, 0.95))

		for sx in [16.0, 38.0, 1222.0, 1244.0]:
			draw_rect(Rect2(sx, 0.0, 18.0, 580.0), Color(0.76, 0.86, 0.88, 0.16), true)
		var sa: float = 0.35 + 0.65 * absf(sin(anim_t * 5.0))
		draw_rect(Rect2(102.0, 104.0, 28.0, 18.0), Color(0.95, 0.18, 0.16, sa), true)
		draw_circle(Vector2(116.0, 113.0), 48.0, Color(1.0, 0.20, 0.18, sa * 0.24))
		_draw_chapter_furniture(5)

func _draw_chapter_furniture(ch: int) -> void:
	var fnt: Font = ThemeDB.fallback_font
	var hc: String = GameState.get_home_code()

	# 1. PINTU / GERBANG KELUAR KIRI (x=48..182, y=136..530)
	if ch == 3:
		# Pintu Palka Baja Terowongan + roda kunci
		draw_rect(Rect2(44.0, 132.0, 142.0, 398.0), Color(0.16, 0.22, 0.18, 1.0), true)
		draw_rect(Rect2(44.0, 132.0, 142.0, 398.0), Color(0.06, 0.08, 0.07, 1.0), false, 5.0)
		draw_circle(Vector2(115.0, 336.0), 22.0, Color(0.68, 0.24, 0.18, 1.0))
		draw_circle(Vector2(115.0, 336.0), 22.0, Color(0.08, 0.08, 0.09, 1.0), false, 3.0)
	elif ch == 4:
		# Rumah Tangga Beton & Pintu Besi Akses Atap (Roof Hatch)
		draw_rect(Rect2(32.0, 104.0, 168.0, 426.0), Color(0.18, 0.20, 0.24, 1.0), true)
		draw_rect(Rect2(32.0, 104.0, 168.0, 426.0), Color(0.08, 0.09, 0.12, 1.0), false, 4.0)
		draw_rect(Rect2(48.0, 140.0, 134.0, 390.0), Color(0.24, 0.27, 0.32, 1.0), true)
		draw_rect(Rect2(48.0, 140.0, 134.0, 390.0), Color(0.08, 0.08, 0.10, 1.0), false, 4.0)
		draw_rect(Rect2(62.0, 168.0, 106.0, 62.0), Color(0.14, 0.18, 0.22, 1.0), true)
		draw_line(Vector2(162.0, 315.0), Vector2(162.0, 355.0), Color(0.86, 0.70, 0.24, 1.0), 6.0)
	elif ch == 5:
		# Pintu Bunker Karantina Ber-strip Hazard
		draw_rect(Rect2(46.0, 134.0, 138.0, 396.0), Color(0.22, 0.24, 0.26, 1.0), true)
		draw_rect(Rect2(46.0, 134.0, 138.0, 396.0), Color(0.07, 0.07, 0.08, 1.0), false, 5.0)
		draw_rect(Rect2(50.0, 468.0, 130.0, 56.0), Color(0.76, 0.58, 0.12, 0.85), true)
		draw_rect(Rect2(152.0, 316.0, 16.0, 48.0), Color(0.78, 0.82, 0.88, 1.0), true)
	else:
		# Pintu Lobi Metal
		draw_rect(Rect2(48.0, 136.0, 134.0, 394.0), Color(0.16, 0.18, 0.22, 1.0), true)
		draw_rect(Rect2(48.0, 136.0, 134.0, 394.0), Color(0.06, 0.06, 0.07, 1.0), false, 4.0)
		draw_circle(Vector2(164.0, 340.0), 8.0, Color(0.88, 0.68, 0.22, 1.0))

	# Pelat Kode Lokasi di atas pintu/gerbang
	draw_rect(Rect2(76.0, 154.0, 78.0, 24.0), Color(0.86, 0.70, 0.22, 0.94), true)
	draw_rect(Rect2(76.0, 154.0, 78.0, 24.0), Color(0.08, 0.08, 0.09, 1.0), false, 2.0)
	if fnt != null:
		draw_string(fnt, Vector2(76.0, 171.0), hc, HORIZONTAL_ALIGNMENT_CENTER, 78.0, 13, Color(0.06, 0.06, 0.08, 1.0))

	# 2. PENYIMPANAN LOGISTIK KIRI (x=226..380, y=152..530) — BUKAN LEMARI KAYU DI ATAP!
	if ch == 4:
		# CHAPTER 4 ATAP: Tas Ransel Ekspedisi Terbuka (Sup & Air) + Peti Airdrop di bawah (P3K & Utilitas)!
		draw_rect(Rect2(218.0, 174.0, 170.0, 184.0), Color(0.24, 0.30, 0.22, 1.0), true)
		draw_rect(Rect2(218.0, 174.0, 170.0, 184.0), Color(0.10, 0.13, 0.09, 1.0), false, 4.0)
		draw_colored_polygon(PackedVector2Array([
			Vector2(216.0, 178.0), Vector2(240.0, 146.0), Vector2(366.0, 146.0), Vector2(390.0, 178.0)
		]), Color(0.30, 0.38, 0.26, 1.0))
		draw_rect(Rect2(248.0, 172.0, 14.0, 42.0), Color(0.84, 0.62, 0.20, 0.92), true)
		draw_rect(Rect2(344.0, 172.0, 14.0, 42.0), Color(0.84, 0.62, 0.20, 0.92), true)
		draw_rect(Rect2(226.0, 260.0, 154.0, 8.0), Color(0.14, 0.16, 0.12, 1.0), true)
		# Peti Airdrop Kayu-Besi untuk P3K & Utilitas (dengan ruang kompartemen dalam agar P3K & Racun rapi)
		draw_rect(Rect2(216.0, 358.0, 174.0, 172.0), Color(0.32, 0.26, 0.18, 1.0), true)
		draw_rect(Rect2(228.0, 368.0, 72.0, 70.0), Color(0.18, 0.14, 0.10, 0.92), true)
		draw_rect(Rect2(304.0, 368.0, 74.0, 70.0), Color(0.18, 0.14, 0.10, 0.92), true)
		draw_rect(Rect2(216.0, 358.0, 174.0, 172.0), Color(0.12, 0.10, 0.08, 1.0), false, 4.0)
		draw_rect(Rect2(216.0, 444.0, 174.0, 14.0), Color(0.20, 0.22, 0.24, 1.0), true)
		draw_rect(Rect2(222.0, 362.0, 14.0, 16.0), Color(0.76, 0.60, 0.22, 0.92), true)
		draw_rect(Rect2(370.0, 362.0, 14.0, 16.0), Color(0.76, 0.60, 0.22, 0.92), true)
	elif ch == 2:
		# Loker Keamanan Besi Lobi
		draw_rect(Rect2(226.0, 152.0, 154.0, 378.0), Color(0.20, 0.24, 0.30, 1.0), true)
		draw_rect(Rect2(226.0, 152.0, 154.0, 378.0), Color(0.08, 0.10, 0.12, 1.0), false, 4.0)
		for sy in [264.0, 354.0, 444.0]:
			draw_line(Vector2(228.0, sy), Vector2(378.0, sy), Color(0.08, 0.10, 0.14, 1.0), 4.0)
	elif ch == 3:
		# Rak Siku Baja Industri Basement
		draw_rect(Rect2(226.0, 152.0, 154.0, 378.0), Color(0.14, 0.20, 0.16, 1.0), true)
		draw_rect(Rect2(226.0, 152.0, 154.0, 378.0), Color(0.26, 0.34, 0.28, 1.0), false, 5.0)
		for sy in [264.0, 354.0, 444.0]:
			draw_rect(Rect2(226.0, sy - 3.0, 154.0, 7.0), Color(0.26, 0.34, 0.28, 1.0), true)
	else:
		# Ch.5 Loker Taktis Militer Olive-Baja
		draw_rect(Rect2(224.0, 152.0, 158.0, 378.0), Color(0.18, 0.21, 0.17, 1.0), true)
		draw_rect(Rect2(224.0, 152.0, 158.0, 378.0), Color(0.76, 0.60, 0.14, 0.85), false, 4.0)
		for sy in [264.0, 354.0, 444.0]:
			draw_line(Vector2(226.0, sy), Vector2(380.0, sy), Color(0.10, 0.12, 0.10, 1.0), 4.0)

	# 3. MEJA RAKIT & KONSOL (x=432..678, y=384..530)
	if ch == 4:
		# Meja Lipat Lapangan Aluminium di Atap
		draw_rect(Rect2(432.0, 384.0, 246.0, 22.0), Color(0.32, 0.36, 0.42, 1.0), true)
		draw_rect(Rect2(432.0, 384.0, 246.0, 22.0), Color(0.12, 0.14, 0.16, 1.0), false, 3.0)
		draw_line(Vector2(452.0, 406.0), Vector2(510.0, 530.0), Color(0.45, 0.48, 0.54, 1.0), 8.0)
		draw_line(Vector2(658.0, 406.0), Vector2(600.0, 530.0), Color(0.45, 0.48, 0.54, 1.0), 8.0)
	else:
		var tbl_c := Color(0.20, 0.24, 0.30, 1.0) if ch == 2 else (Color(0.20, 0.26, 0.22, 1.0) if ch == 3 else Color(0.24, 0.24, 0.22, 1.0))
		draw_rect(Rect2(432.0, 384.0, 246.0, 18.0), tbl_c, true)
		draw_rect(Rect2(452.0, 402.0, 16.0, 128.0), tbl_c.darkened(0.15), true)
		draw_rect(Rect2(642.0, 402.0, 16.0, 128.0), tbl_c.darkened(0.15), true)

	# 4. AREA ISTIRAHAT KANAN (x=918..1242, y=350..505) — TANPA KASUR APARTEMEN DI ATAP!
	if ch == 4:
		# CHAPTER 4 ATAP: Tenda Dome / Shelter Terpal Tertutup Penuh (Ganti Kasur Total + Goyang Angin Badai!)
		var sway: float = sin(anim_t * 3.4) * 4.5
		var flash_tent: bool = fmod(anim_t, 7.5) < 0.14
		draw_colored_polygon(PackedVector2Array([
			Vector2(898.0, 526.0), Vector2(936.0 + sway * 0.5, 312.0), Vector2(1078.0 + sway, 258.0), Vector2(1224.0 + sway * 0.5, 312.0), Vector2(1258.0, 526.0)
		]), Color(0.18, 0.28, 0.20, 1.0))
		draw_colored_polygon(PackedVector2Array([
			Vector2(936.0 + sway * 0.5, 312.0), Vector2(1078.0 + sway, 258.0), Vector2(1224.0 + sway * 0.5, 312.0), Vector2(1078.0 + sway * 0.6, 344.0)
		]), Color(0.84, 0.56, 0.16, 0.92))
		var tent_line_col := Color(0.85, 0.92, 1.0, 0.9) if flash_tent else Color(0.08, 0.10, 0.08, 1.0)
		draw_polyline(PackedVector2Array([Vector2(898.0, 526.0), Vector2(936.0 + sway * 0.5, 312.0), Vector2(1078.0 + sway, 258.0), Vector2(1224.0 + sway * 0.5, 312.0), Vector2(1258.0, 526.0)]), tent_line_col, 4.0)
		draw_colored_polygon(PackedVector2Array([
			Vector2(944.0, 524.0), Vector2(1008.0 + sway * 0.45, 356.0), Vector2(1074.0, 524.0)
		]), Color(0.07, 0.10, 0.08, 1.0))
		draw_rect(Rect2(964.0, 486.0, 88.0, 34.0), Color(0.82, 0.42, 0.16, 0.95), true)
	elif ch == 2:
		# Ch.2 Velbed Lipat Satpam
		draw_rect(Rect2(920.0, 434.0, 320.0, 28.0), Color(0.18, 0.24, 0.34, 1.0), true)
		draw_line(Vector2(946.0, 462.0), Vector2(1006.0, 526.0), Color(0.36, 0.40, 0.46, 1.0), 7.0)
		draw_line(Vector2(1006.0, 462.0), Vector2(946.0, 526.0), Color(0.36, 0.40, 0.46, 1.0), 7.0)
		draw_line(Vector2(1152.0, 462.0), Vector2(1212.0, 526.0), Color(0.36, 0.40, 0.46, 1.0), 7.0)
		draw_line(Vector2(1212.0, 462.0), Vector2(1152.0, 526.0), Color(0.36, 0.40, 0.46, 1.0), 7.0)
	elif ch == 3:
		# Ch.3 Alas Palet Kayu Industri + Matras Lipat Teknisi
		draw_rect(Rect2(920.0, 464.0, 320.0, 32.0), Color(0.28, 0.22, 0.14, 1.0), true)
		draw_rect(Rect2(924.0, 436.0, 312.0, 28.0), Color(0.22, 0.32, 0.24, 1.0), true)
		draw_rect(Rect2(934.0, 412.0, 68.0, 24.0), Color(0.56, 0.58, 0.54, 1.0), true)
	else:
		# Ch.5 Velbed Militer Hijau Olive
		draw_rect(Rect2(920.0, 434.0, 320.0, 30.0), Color(0.22, 0.28, 0.18, 1.0), true)
		draw_rect(Rect2(924.0, 412.0, 68.0, 24.0), Color(0.30, 0.34, 0.24, 1.0), true)
		draw_rect(Rect2(944.0, 464.0, 14.0, 62.0), Color(0.34, 0.36, 0.34, 1.0), true)
		draw_rect(Rect2(1200.0, 464.0, 14.0, 62.0), Color(0.34, 0.36, 0.34, 1.0), true)
