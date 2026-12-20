extends Control
## TitleMenuBackdrop.gd
## Latar Belakang Animasi Menu Utama ROOM 404:
## - Apartemen 4 Lantai dengan Balkon Kamar 404 di lantai paling atas
## - Penyintas berdiri di balkon Lantai 4 menyorotkan senter ke bawah
## - Kerumunan Zombie di halaman & jalanan depan apartemen menatap ke atas
## - Rumah-rumah & gedung kota di kejauhan dengan api bergerak & asap mengepul
## - Lampu Hazard / Sirene Karantina berputar dengan sorot cahaya volumetrik

var anim_t: float = 0.0
var char_tex: Texture2D = null
var zombie_tex: Texture2D = null
var embers: Array[Dictionary] = []
var zombies: Array[Dictionary] = []

func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = Vector2(1280.0, 720.0)
	custom_minimum_size = Vector2(1280.0, 720.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	char_tex = _load_tex_safe("res://assets/characters/char_raka.svg")
	zombie_tex = _load_tex_safe("res://assets/characters/npc_zombie.svg")

	for i in range(28):
		embers.append({
			"x": randf_range(40.0, 1240.0),
			"y": randf_range(80.0, 620.0),
			"vy": randf_range(24.0, 58.0),
			"drift": randf_range(0.8, 2.4),
			"phase": randf() * TAU,
			"sz": randf_range(1.6, 3.4)
		})

	# 10 Zombie berkumpul di halaman & jalan depan apartemen (memandang ke balkon 404)
	var z_defs := [
		{"x": 545.0, "y": 545.0, "sc": 0.56, "spd": 2.4, "amp": 4.0, "ph": 0.2},
		{"x": 625.0, "y": 556.0, "sc": 0.62, "spd": 2.1, "amp": 5.0, "ph": 1.1},
		{"x": 698.0, "y": 542.0, "sc": 0.58, "spd": 2.6, "amp": 4.5, "ph": 2.3},
		{"x": 775.0, "y": 566.0, "sc": 0.66, "spd": 1.9, "amp": 5.5, "ph": 0.8},
		{"x": 850.0, "y": 548.0, "sc": 0.60, "spd": 2.3, "amp": 4.2, "ph": 3.1},
		{"x": 935.0, "y": 562.0, "sc": 0.68, "spd": 2.0, "amp": 5.0, "ph": 1.9},
		{"x": 1020.0, "y": 550.0, "sc": 0.61, "spd": 2.5, "amp": 4.8, "ph": 4.2},
		{"x": 595.0, "y": 608.0, "sc": 0.76, "spd": 1.8, "amp": 6.0, "ph": 2.7},
		{"x": 732.0, "y": 616.0, "sc": 0.80, "spd": 2.2, "amp": 5.5, "ph": 0.5},
		{"x": 895.0, "y": 612.0, "sc": 0.78, "spd": 1.9, "amp": 6.2, "ph": 3.8}
	]
	for zd in z_defs:
		zombies.append(zd)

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

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	anim_t += delta
	for em in embers:
		em["y"] = float(em["y"]) - float(em["vy"]) * delta
		if float(em["y"]) < 20.0:
			em["y"] = randf_range(440.0, 620.0)
			em["x"] = randf_range(40.0, 1240.0)
	queue_redraw()

func _draw() -> void:
	var fnt: Font = ThemeDB.fallback_font
	# 1. Langit Malam Wabah (Gradasi Merah Tua - Arang)
	draw_rect(Rect2(0.0, 0.0, 1280.0, 210.0), Color(0.08, 0.03, 0.04, 1.0), true)
	draw_rect(Rect2(0.0, 210.0, 1280.0, 145.0), Color(0.22, 0.05, 0.04, 1.0), true)
	draw_rect(Rect2(0.0, 355.0, 1280.0, 125.0), Color(0.46, 0.14, 0.04, 1.0), true)

	# Kepulan asap gelap bergerak pelan di belakang kota
	for s in range(6):
		var sx: float = 95.0 + float(s) * 195.0 + sin(anim_t * 0.45 + float(s)) * 22.0
		var sy: float = 190.0 + cos(anim_t * 0.38 + float(s) * 1.4) * 14.0
		draw_circle(Vector2(sx, sy), 96.0 + float(s % 3) * 24.0, Color(0.05, 0.04, 0.05, 0.46))

	# 2. Siluet Gedung Kota & Menara Sirene Hazard di Kejauhan (Lampu Hazard Berputar!)
	var tower_top := Vector2(446.0, 146.0)
	draw_line(Vector2(414.0, 360.0), tower_top, Color(0.07, 0.06, 0.07, 1.0), 5.0)
	draw_line(Vector2(478.0, 360.0), tower_top, Color(0.07, 0.06, 0.07, 1.0), 5.0)
	draw_line(Vector2(426.0, 275.0), Vector2(466.0, 275.0), Color(0.07, 0.06, 0.07, 1.0), 4.0)
	draw_line(Vector2(436.0, 210.0), Vector2(456.0, 210.0), Color(0.07, 0.06, 0.07, 1.0), 3.5)

	# Sorot Lampu Sirene Menara Berputar 360°
	_draw_rotating_siren_beams(tower_top, anim_t * 2.1, 290.0, Color(1.0, 0.16, 0.14, 0.24), Color(1.0, 0.56, 0.16, 0.18))
	draw_circle(tower_top, 10.0, Color(1.0, 0.24, 0.20, 0.78 + 0.22 * sin(anim_t * 9.0)))

	# Helikopter Patroli Jarak Jauh di Langit Saat Chapter 4 atau 5 Sudah Tamat
	if GameState.is_chapter_completed(4) or GameState.is_chapter_completed(5):
		var hx: float = fmod(anim_t * 36.0, 1460.0) - 90.0
		var hy: float = 82.0 + sin(anim_t * 2.2) * 8.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(hx, hy + 8.0), Vector2(hx - 64.0, hy + 190.0), Vector2(hx + 46.0, hy + 190.0)
		]), Color(0.98, 0.96, 0.72, 0.10))
		draw_rect(Rect2(hx - 20.0, hy - 8.0, 40.0, 14.0), Color(0.14, 0.16, 0.19, 1.0), true)
		draw_line(Vector2(hx + 18.0, hy - 2.0), Vector2(hx + 38.0, hy - 4.0), Color(0.14, 0.16, 0.19, 1.0), 4.0)
		var rot_w: float = 28.0 + absf(sin(anim_t * 28.0)) * 22.0
		draw_line(Vector2(hx - rot_w, hy - 12.0), Vector2(hx + rot_w, hy - 12.0), Color(0.75, 0.80, 0.86, 0.78), 2.5)
		draw_circle(Vector2(hx - 14.0, hy), 3.0, Color(0.32, 0.96, 0.56, 0.95))

	# Gedung-gedung kota jauh
	for b_def in [
		Rect2(345.0, 222.0, 74.0, 180.0),
		Rect2(486.0, 204.0, 88.0, 198.0),
		Rect2(578.0, 246.0, 70.0, 156.0),
		Rect2(1152.0, 214.0, 106.0, 188.0)
	]:
		draw_rect(b_def, Color(0.09, 0.07, 0.08, 1.0), true)
		for wy in range(int(b_def.position.y) + 22, int(b_def.end.y) - 24, 28):
			for wx in range(int(b_def.position.x) + 14, int(b_def.end.x) - 18, 22):
				var lit: bool = ((wx + wy) % 3 == 0)
				draw_rect(Rect2(float(wx), float(wy), 11.0, 15.0), Color(0.95, 0.52, 0.14, 0.72) if lit else Color(0.04, 0.04, 0.05, 0.9), true)

	# Rumah-rumah sekitar di kiri & tengah belakang yang terbakar (Apinya Bergerak!)
	_draw_burning_house(Rect2(18.0, 326.0, 162.0, 104.0), true, 0.0)
	_draw_burning_house(Rect2(196.0, 314.0, 154.0, 116.0), true, 1.4)
	_draw_burning_house(Rect2(368.0, 342.0, 136.0, 92.0), false, 2.5)
	_draw_burning_house(Rect2(516.0, 332.0, 118.0, 102.0), false, 3.8)

	# 3. Halaman Tanah, Jalan Aspal Depan & Pagar Apartemen
	draw_rect(Rect2(0.0, 430.0, 1280.0, 290.0), Color(0.18, 0.16, 0.09, 1.0), true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(0.0, 560.0), Vector2(1280.0, 616.0), Vector2(1280.0, 720.0), Vector2(0.0, 678.0)
	]), Color(0.24, 0.24, 0.25, 1.0))
	draw_colored_polygon(PackedVector2Array([
		Vector2(0.0, 608.0), Vector2(1280.0, 666.0), Vector2(1280.0, 720.0), Vector2(0.0, 720.0)
	]), Color(0.09, 0.09, 0.10, 1.0))

	# Batu pijakan menuju lobi apartemen
	for pi in range(5):
		var px: float = 490.0 + float(pi) * 62.0
		var py: float = 592.0 - float(pi) * 14.0
		draw_rect(Rect2(px, py, 44.0, 13.0), Color(0.38, 0.38, 0.40, 0.85), true)

	# 4. APARTEMEN 4 LANTAI UTAMA (KANAN) + BALKON KAMAR 404 DI LANTAI 4!
	_draw_4story_apartment(fnt)

	# 5. KERUMUNAN ZOMBIE DI BAWAH DEPAN APARTEMEN
	for zb in zombies:
		_draw_menu_zombie(zb)

	# 6. Tiang Kabel & Kotak Lampu Hazard Depan Kanan
	draw_line(Vector2(0.0, 165.0), Vector2(640.0, 195.0), Color(0.06, 0.06, 0.07, 0.88), 2.5)
	draw_line(Vector2(640.0, 195.0), Vector2(1196.0, 178.0), Color(0.06, 0.06, 0.07, 0.88), 2.5)
	draw_rect(Rect2(1188.0, 140.0, 22.0, 580.0), Color(0.24, 0.14, 0.08, 1.0), true)
	draw_rect(Rect2(1148.0, 446.0, 100.0, 128.0), Color(0.26, 0.30, 0.36, 1.0), true)
	draw_rect(Rect2(1148.0, 446.0, 100.0, 128.0), Color(0.08, 0.09, 0.11, 1.0), false, 3.0)
	var haz_pulse: float = 0.55 + 0.45 * sin(anim_t * 6.5)
	draw_colored_polygon(PackedVector2Array([
		Vector2(1198.0, 472.0), Vector2(1172.0, 524.0), Vector2(1224.0, 524.0)
	]), Color(0.96, 0.18, 0.16, haz_pulse))
	draw_circle(Vector2(1198.0, 434.0), 11.0, Color(1.0, 0.38, 0.16, haz_pulse))
	draw_circle(Vector2(1198.0, 434.0), 36.0, Color(1.0, 0.25, 0.12, 0.16 * haz_pulse))

	# 7. Bara Api & Abu Berterbangan
	for em in embers:
		var ex: float = float(em["x"]) + sin(anim_t * float(em["drift"]) + float(em["phase"])) * 16.0
		var ey: float = float(em["y"])
		draw_circle(Vector2(ex, ey), float(em["sz"]), Color(1.0, 0.72, 0.22, 0.78))

	# 8. BALIHO / BILLBOARD JALANAN UNTUK PANEL MENU UTAMA (KIRI)
	_draw_menu_baliho(fnt)

func _draw_menu_baliho(fnt: Font) -> void:
	var board_r := Rect2(20.0, 102.0, 300.0, 444.0)
	var pillar_cx: float = board_r.position.x + board_r.size.x * 0.5

	# Tiang Baja Utama & Pondasi Beton Menancap di Trotoar
	draw_rect(Rect2(pillar_cx - 28.0, 628.0, 56.0, 26.0), Color(0.28, 0.28, 0.30, 1.0), true)
	draw_rect(Rect2(pillar_cx - 28.0, 628.0, 56.0, 26.0), Color(0.10, 0.10, 0.12, 1.0), false, 2.5)
	draw_rect(Rect2(pillar_cx - 15.0, 548.0, 30.0, 84.0), Color(0.22, 0.24, 0.27, 1.0), true)
	draw_rect(Rect2(pillar_cx - 15.0, 548.0, 30.0, 84.0), Color(0.08, 0.09, 0.11, 1.0), false, 2.5)
	# Penyangga miring kiri-kanan tiang ke rangka bawah baliho
	draw_line(Vector2(pillar_cx, 582.0), Vector2(board_r.position.x + 28.0, 560.0), Color(0.20, 0.22, 0.25, 1.0), 6.0)
	draw_line(Vector2(pillar_cx, 582.0), Vector2(board_r.end.x - 28.0, 560.0), Color(0.20, 0.22, 0.25, 1.0), 6.0)

	# Rangka Besi Tralis Bawah Baliho
	var truss_r := Rect2(board_r.position.x - 6.0, board_r.end.y, board_r.size.x + 12.0, 18.0)
	draw_rect(truss_r, Color(0.14, 0.16, 0.18, 0.96), true)
	draw_rect(truss_r, Color(0.32, 0.36, 0.42, 1.0), false, 2.0)
	var step_w: float = truss_r.size.x / 8.0
	for ti in range(8):
		var tx: float = truss_r.position.x + float(ti) * step_w
		draw_line(Vector2(tx, truss_r.position.y), Vector2(tx + step_w, truss_r.end.y), Color(0.32, 0.36, 0.42, 0.9), 2.0)
		draw_line(Vector2(tx + step_w, truss_r.position.y), Vector2(tx, truss_r.end.y), Color(0.32, 0.36, 0.42, 0.9), 2.0)

	# Rangka Besi Samping Kanan (Efek Ketebalan 3D Baliho)
	var side_r := Rect2(board_r.end.x, board_r.position.y + 4.0, 12.0, board_r.size.y - 4.0)
	draw_rect(side_r, Color(0.14, 0.15, 0.17, 0.96), true)
	draw_rect(side_r, Color(0.30, 0.34, 0.40, 1.0), false, 2.0)
	for sy in range(int(side_r.position.y), int(side_r.end.y) - 20, 26):
		draw_line(Vector2(side_r.position.x, float(sy)), Vector2(side_r.end.x, float(sy + 24)), Color(0.30, 0.34, 0.40, 0.85), 1.8)

	# Papan Utama Baliho (Latar Gelap Terpasang Rapi di Belakang 6 Tombol Menu)
	draw_rect(board_r, Color(0.11, 0.10, 0.11, 0.95), true)
	draw_rect(board_r, Color(0.46, 0.48, 0.52, 1.0), false, 3.5)

	# Strip Header Atas Baliho ("ROOM 404")
	var hdr_r := Rect2(board_r.position.x + 6.0, board_r.position.y + 6.0, board_r.size.x - 12.0, 30.0)
	draw_rect(hdr_r, Color(0.55, 0.10, 0.10, 0.96), true)
	draw_rect(hdr_r, Color(0.95, 0.78, 0.24, 0.85), false, 1.5)
	if fnt != null:
		draw_string(fnt, hdr_r.position + Vector2(0.0, 21.0), "ROOM 404 • LOCKDOWN", HORIZONTAL_ALIGNMENT_CENTER, hdr_r.size.x, 15, Color(0.98, 0.92, 0.72, 1.0))
	# 5 Indikator LED Progres Chapter 1-5 di sisi kanan header baliho
	for ci in range(5):
		var cnum: int = ci + 1
		var pip_pos := Vector2(hdr_r.end.x - 52.0 + float(ci) * 10.0, hdr_r.position.y + 15.0)
		var pip_c := Color(0.28, 0.92, 0.48, 0.95) if GameState.is_chapter_completed(cnum) else (Color(0.96, 0.78, 0.24, 0.85) if cnum <= GameState.highest_unlocked_chapter else Color(0.24, 0.20, 0.20, 0.80))
		draw_circle(pip_pos, 3.2, pip_c)

	# Lampu Sorot Baliho di Bagian Atas (Menyorot Hangat ke Bawah)
	var spot_glow: float = 0.88 + 0.12 * sin(anim_t * 14.0)
	for li in range(5):
		var lx: float = board_r.position.x + 30.0 + float(li) * 55.0
		draw_line(Vector2(lx, board_r.position.y), Vector2(lx - 6.0, board_r.position.y - 20.0), Color(0.24, 0.26, 0.30, 1.0), 3.0)
		draw_rect(Rect2(lx - 13.0, board_r.position.y - 24.0, 14.0, 8.0), Color(0.16, 0.17, 0.20, 1.0), true)
		draw_circle(Vector2(lx - 6.0, board_r.position.y - 16.0), 3.5, Color(1.0, 0.92, 0.65, spot_glow))
		var cone := PackedVector2Array([
			Vector2(lx - 6.0, board_r.position.y - 14.0),
			Vector2(lx - 38.0, board_r.position.y + 92.0),
			Vector2(lx + 26.0, board_r.position.y + 92.0)
		])
		draw_colored_polygon(cone, Color(1.0, 0.90, 0.58, 0.07 * spot_glow))

func _draw_rotating_siren_beams(origin: Vector2, angle: float, radius: float, col_a: Color, col_b: Color) -> void:
	for k in range(2):
		var a0: float = angle + float(k) * PI
		var spread: float = 0.24
		var p1 := origin + Vector2(cos(a0 - spread), sin(a0 - spread)) * radius
		var p2 := origin + Vector2(cos(a0 + spread), sin(a0 + spread)) * radius
		draw_colored_polygon(PackedVector2Array([origin, p1, p2]), col_a if k == 0 else col_b)

func _draw_animated_flame(base_pos: Vector2, w: float, h: float, phase: float) -> void:
	var sway1: float = sin(anim_t * 7.5 + phase) * (w * 0.14)
	var sway2: float = cos(anim_t * 9.2 + phase * 1.3) * (w * 0.10)
	var rise: float = sin(anim_t * 11.0 + phase) * (h * 0.12)
	var outer := PackedVector2Array([
		base_pos + Vector2(-w * 0.48, 0.0),
		base_pos + Vector2(-w * 0.34, -h * 0.65 + rise * 0.5),
		base_pos + Vector2(-w * 0.10 + sway1, -h * 1.05 - rise),
		base_pos + Vector2(w * 0.16 + sway2, -h * 0.85),
		base_pos + Vector2(w * 0.38, -h * 0.58 - rise * 0.4),
		base_pos + Vector2(w * 0.48, 0.0)
	])
	draw_colored_polygon(outer, Color(0.95, 0.24, 0.10, 0.94))
	var mid := PackedVector2Array([
		base_pos + Vector2(-w * 0.30, 0.0),
		base_pos + Vector2(-w * 0.14 + sway2, -h * 0.72 - rise * 0.6),
		base_pos + Vector2(w * 0.10 + sway1, -h * 0.62),
		base_pos + Vector2(w * 0.30, 0.0)
	])
	draw_colored_polygon(mid, Color(1.0, 0.58, 0.12, 0.96))
	var core := PackedVector2Array([
		base_pos + Vector2(-w * 0.16, 0.0),
		base_pos + Vector2(sway1 * 0.5, -h * 0.40 - rise * 0.4),
		base_pos + Vector2(w * 0.16, 0.0)
	])
	draw_colored_polygon(core, Color(1.0, 0.92, 0.36, 0.98))

func _draw_burning_house(r: Rect2, has_roof_fire: bool, phase: float) -> void:
	draw_rect(r, Color(0.24, 0.23, 0.24, 1.0), true)
	draw_rect(r, Color(0.08, 0.07, 0.07, 1.0), false, 2.5)
	draw_colored_polygon(PackedVector2Array([
		r.position + Vector2(-8.0, 0.0),
		r.position + Vector2(r.size.x * 0.5, -28.0),
		r.position + Vector2(r.size.x + 8.0, 0.0)
	]), Color(0.18, 0.13, 0.12, 1.0))

	if has_roof_fire:
		_draw_animated_flame(r.position + Vector2(r.size.x * 0.52, -8.0), 86.0, 72.0, phase)

	# Jendela terbakar / berpapan kayu
	var win_r := Rect2(r.position.x + 28.0, r.position.y + 30.0, 48.0, 38.0)
	draw_rect(win_r, Color(0.95, 0.44, 0.10, 0.95), true)
	_draw_animated_flame(Vector2(win_r.position.x + win_r.size.x * 0.5, win_r.end.y), 38.0, 32.0, phase + 1.1)
	draw_rect(win_r, Color(0.08, 0.07, 0.07, 1.0), false, 2.5)
	if int(phase) % 2 == 0:
		draw_line(win_r.position, win_r.end, Color(0.32, 0.18, 0.08, 1.0), 4.0)

	# Pintu kecil
	draw_rect(Rect2(r.end.x - 46.0, r.end.y - 54.0, 28.0, 54.0), Color(0.12, 0.09, 0.08, 1.0), true)

func _draw_4story_apartment(fnt: Font) -> void:
	# Struktur Gedung Apartemen 4 Lantai (y = 104..528 -> 4 lantai x 106px)
	var bldg := Rect2(648.0, 104.0, 520.0, 424.0)
	draw_rect(bldg, Color(0.24, 0.22, 0.21, 1.0), true)
	draw_rect(bldg, Color(0.08, 0.07, 0.07, 1.0), false, 4.0)

	# Atap Datar Apartemen + Tangki Air + Lampu Hazard Sirene Atap Berputar!
	draw_rect(Rect2(636.0, 90.0, 544.0, 16.0), Color(0.15, 0.14, 0.14, 1.0), true)
	draw_rect(Rect2(1010.0, 50.0, 62.0, 40.0), Color(0.20, 0.22, 0.26, 1.0), true)
	draw_line(Vector2(1022.0, 90.0), Vector2(1022.0, 78.0), Color(0.10, 0.10, 0.12, 1.0), 4.0)
	draw_line(Vector2(1060.0, 90.0), Vector2(1060.0, 78.0), Color(0.10, 0.10, 0.12, 1.0), 4.0)

	var roof_siren := Vector2(1134.0, 76.0)
	draw_rect(Rect2(1126.0, 76.0, 16.0, 14.0), Color(0.26, 0.26, 0.30, 1.0), true)
	_draw_rotating_siren_beams(roof_siren, -anim_t * 2.8 + 1.2, 340.0, Color(1.0, 0.22, 0.14, 0.22), Color(1.0, 0.72, 0.18, 0.16))
	draw_circle(roof_siren, 9.0, Color(1.0, 0.28, 0.16, 0.8 + 0.2 * sin(anim_t * 11.0)))

	# Garis pemisah 4 Lantai + Label Lantai halus
	for fl in range(1, 4):
		var ly: float = bldg.position.y + float(fl) * 106.0
		draw_rect(Rect2(bldg.position.x - 6.0, ly - 5.0, bldg.size.x + 12.0, 10.0), Color(0.16, 0.15, 0.15, 1.0), true)

	# --- LANTAI 1 (Lobby Bawah, Pintu Utama Tersegel Pita Karantina + Jendela) ---
	var lobby_y: float = bldg.position.y + 318.0
	draw_rect(Rect2(852.0, lobby_y + 18.0, 96.0, 88.0), Color(0.16, 0.14, 0.14, 1.0), true)
	draw_rect(Rect2(852.0, lobby_y + 18.0, 96.0, 88.0), Color(0.06, 0.05, 0.05, 1.0), false, 3.0)
	draw_line(Vector2(842.0, lobby_y + 44.0), Vector2(958.0, lobby_y + 60.0), Color(0.95, 0.78, 0.12, 0.96), 8.0)
	draw_line(Vector2(842.0, lobby_y + 82.0), Vector2(958.0, lobby_y + 68.0), Color(0.95, 0.78, 0.12, 0.96), 8.0)
	_draw_apt_window(Rect2(704.0, lobby_y + 22.0, 88.0, 56.0), "boarded", 0.3)
	_draw_apt_window(Rect2(1018.0, lobby_y + 22.0, 88.0, 56.0), "dark_x", 0.8)

	# --- LANTAI 2 ---
	var f2_y: float = bldg.position.y + 212.0
	_draw_apt_window(Rect2(704.0, f2_y + 22.0, 88.0, 58.0), "fire", 0.5)
	_draw_apt_window(Rect2(856.0, f2_y + 22.0, 88.0, 58.0), "orange", 1.2)
	_draw_apt_window(Rect2(1018.0, f2_y + 22.0, 88.0, 58.0), "boarded", 2.0)

	# --- LANTAI 3 ---
	var f3_y: float = bldg.position.y + 106.0
	_draw_apt_window(Rect2(704.0, f3_y + 22.0, 88.0, 58.0), "boarded", 1.6)
	_draw_apt_window(Rect2(856.0, f3_y + 22.0, 88.0, 58.0), "fire", 2.8)
	_draw_apt_window(Rect2(1018.0, f3_y + 22.0, 88.0, 58.0), "yellow", 0.9)

	# --- LANTAI 4 (KAMAR 404 DENGAN BALKON & PENYINTAS KELUAR MELIHAT KE BAWAH!) ---
	var f4_y: float = bldg.position.y
	_draw_apt_window(Rect2(868.0, f4_y + 22.0, 84.0, 56.0), "warm_404", 0.0)
	_draw_apt_window(Rect2(1018.0, f4_y + 22.0, 88.0, 56.0), "dark_x", 1.9)

	# Pintu Balkon Kamar 404 Terbuka dengan Cahaya Hangat + Papan "404"
	var balc_door := Rect2(716.0, f4_y + 16.0, 52.0, 74.0)
	draw_rect(balc_door, Color(0.96, 0.78, 0.34, 0.92), true)
	draw_rect(balc_door, Color(0.14, 0.10, 0.08, 1.0), false, 3.0)
	# Daun pintu terbuka ke samping
	draw_rect(Rect2(balc_door.end.x, balc_door.position.y, 24.0, balc_door.size.y), Color(0.28, 0.18, 0.11, 1.0), true)

	# Pelat "ROOM 404" di samping pintu balkon
	draw_rect(Rect2(780.0, f4_y + 24.0, 52.0, 22.0), Color(0.90, 0.72, 0.22, 1.0), true)
	if fnt != null:
		draw_string(fnt, Vector2(780.0, f4_y + 40.0), "404", HORIZONTAL_ALIGNMENT_CENTER, 52.0, 14, Color(0.10, 0.08, 0.06, 1.0))

	# Karakter Penyintas Keluar ke Balkon Kamar 404 & Menyorot Senter ke Kerumunan Zombie di Bawah!
	var surv_bob: float = sin(anim_t * 2.2) * 1.8
	var surv_pos := Vector2(692.0, f4_y + 88.0 + surv_bob)
	# Sorot senter dari balkon mengarah ke kerumunan zombie di bawah
	var beam_sway: float = sin(anim_t * 1.35) * 70.0
	var flash_origin := surv_pos + Vector2(-8.0, -40.0)
	var beam_poly := PackedVector2Array([
		flash_origin,
		Vector2(630.0 + beam_sway, 560.0),
		Vector2(860.0 + beam_sway, 560.0)
	])
	draw_colored_polygon(beam_poly, Color(1.0, 0.94, 0.64, 0.13))

	if char_tex != null:
		draw_texture_rect(char_tex, Rect2(surv_pos.x - 24.0, surv_pos.y - 76.0, 48.0, 76.0), false)
	else:
		draw_circle(surv_pos + Vector2(0.0, -60.0), 11.0, Color(0.92, 0.76, 0.60, 1.0))
		draw_rect(Rect2(surv_pos.x - 10.0, surv_pos.y - 48.0, 20.0, 38.0), Color(0.24, 0.46, 0.68, 1.0), true)

	# Railing / Pagar Besi Balkon Lantai 4 (menggantung di depan penyintas!)
	var balc_floor := Rect2(606.0, f4_y + 88.0, 188.0, 12.0)
	draw_rect(balc_floor, Color(0.18, 0.17, 0.18, 1.0), true)
	draw_rect(Rect2(606.0, f4_y + 52.0, 188.0, 5.0), Color(0.12, 0.12, 0.14, 1.0), true)
	for rx in range(612, 792, 18):
		draw_line(Vector2(float(rx), f4_y + 55.0), Vector2(float(rx), f4_y + 88.0), Color(0.12, 0.12, 0.14, 1.0), 3.0)

func _draw_apt_window(wr: Rect2, style: String, phase: float) -> void:
	match style:
		"fire":
			draw_rect(wr, Color(0.92, 0.36, 0.08, 0.95), true)
			_draw_animated_flame(Vector2(wr.position.x + wr.size.x * 0.5, wr.end.y), wr.size.x * 0.78, wr.size.y * 0.92, phase)
		"orange":
			var glow: float = 0.80 + 0.18 * sin(anim_t * 5.0 + phase)
			draw_rect(wr, Color(0.94 * glow, 0.46 * glow, 0.12, 1.0), true)
		"yellow", "warm_404":
			var flick: float = 0.92 + 0.08 * sin(anim_t * 14.0 + phase)
			draw_rect(wr, Color(0.98 * flick, 0.80 * flick, 0.24, 1.0), true)
		_:
			draw_rect(wr, Color(0.16, 0.18, 0.22, 1.0), true)
	draw_rect(wr, Color(0.08, 0.07, 0.07, 1.0), false, 3.0)
	if style == "boarded":
		draw_line(wr.position + Vector2(-4, 12), wr.end - Vector2(-4, 12), Color(0.42, 0.22, 0.10, 1.0), 6.0)
	elif style == "dark_x":
		draw_line(wr.position, wr.end, Color(0.36, 0.20, 0.09, 1.0), 5.0)
		draw_line(Vector2(wr.end.x, wr.position.y), Vector2(wr.position.x, wr.end.y), Color(0.36, 0.20, 0.09, 1.0), 5.0)

func _draw_menu_zombie(zb: Dictionary) -> void:
	var zx: float = float(zb["x"]) + sin(anim_t * float(zb["spd"]) + float(zb["ph"])) * float(zb["amp"])
	var zy: float = float(zb["y"]) + absf(cos(anim_t * float(zb["spd"]) * 1.6 + float(zb["ph"]))) * 2.5
	var sc: float = float(zb["sc"])
	# Bayangan kaki
	draw_colored_polygon(PackedVector2Array([
		Vector2(zx - 18.0 * sc, zy + 2.0),
		Vector2(zx + 18.0 * sc, zy + 2.0),
		Vector2(zx + 12.0 * sc, zy + 8.0),
		Vector2(zx - 12.0 * sc, zy + 8.0)
	]), Color(0.0, 0.0, 0.0, 0.45))

	if zombie_tex != null:
		var zw: float = 54.0 * sc
		var zh: float = 84.0 * sc
		draw_texture_rect(zombie_tex, Rect2(zx - zw * 0.5, zy - zh, zw, zh), false)
	else:
		draw_rect(Rect2(zx - 12.0 * sc, zy - 56.0 * sc, 24.0 * sc, 56.0 * sc), Color(0.24, 0.42, 0.24, 1.0), true)

	# Mata merah menyala & tangan terangkat ke arah Balkon 404
	draw_circle(Vector2(zx - 4.0 * sc, zy - 68.0 * sc), 2.2 * sc, Color(1.0, 0.18, 0.16, 1.0))
	draw_circle(Vector2(zx + 4.0 * sc, zy - 68.0 * sc), 2.2 * sc, Color(1.0, 0.18, 0.16, 1.0))
	var wave: float = sin(anim_t * 4.5 + float(zb["ph"])) * 5.0 * sc
	draw_line(Vector2(zx - 8.0 * sc, zy - 48.0 * sc), Vector2(zx - 16.0 * sc, zy - 74.0 * sc + wave), Color(0.32, 0.48, 0.30, 1.0), 4.0 * sc)
