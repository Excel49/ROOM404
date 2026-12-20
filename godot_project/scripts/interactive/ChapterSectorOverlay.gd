extends Control
## ChapterSectorOverlay.gd
## Menggambar latar sektor khusus Chapter 2-5 secara prosedural di atas latar Chapter 1
## pada DoorActionModal ("door_map"), RoomExploreModal ("explore_room"), & PeepholeModal ("peephole").

var overlay_mode: String = "door_map" # "door_map" | "explore_room" | "peephole"
var active_room_id: String = "401"
var anim_t: float = 0.0

func _sync_parent_bounds() -> void:
	var p_ctrl := get_parent() as Control
	if p_ctrl != null and p_ctrl.size.x > 10.0 and p_ctrl.size.y > 10.0:
		set_anchors_preset(Control.PRESET_TOP_LEFT)
		position = Vector2.ZERO
		size = p_ctrl.size

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_RESIZED or what == NOTIFICATION_PARENTED:
		_sync_parent_bounds()

func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	_sync_parent_bounds()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

func _process(delta: float) -> void:
	if not visible:
		return
	anim_t += delta
	if GameState.current_chapter >= 2:
		queue_redraw()

func _draw() -> void:
	var ch: int = GameState.current_chapter
	if ch <= 1:
		return
	if overlay_mode == "door_map":
		_draw_door_map(ch)
	elif overlay_mode == "explore_room":
		_draw_explore_room(ch)
	elif overlay_mode == "peephole":
		_draw_peephole_exterior(ch)
	elif overlay_mode == "end_overlay":
		_draw_end_overlay(ch)

func _draw_door_map(ch: int) -> void:
	var w: float = size.x if size.x > 10.0 else 1020.0
	var h: float = size.y if size.y > 10.0 else 600.0
	var fnt: Font = ThemeDB.fallback_font

	if ch == 2:
		# AULA LOBI LANTAI 1
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.08, 0.11, 0.16, 1.0), true)
		draw_rect(Rect2(0.0, 465.0, w, h - 465.0), Color(0.06, 0.08, 0.11, 1.0), true)
		draw_rect(Rect2(0.0, 108.0, w, 366.0), Color(0.11, 0.15, 0.22, 1.0), true)
		# 101 Booth Satpam (52,130,140,344)
		draw_rect(Rect2(52.0, 130.0, 140.0, 344.0), Color(0.15, 0.20, 0.28, 1.0), true)
		draw_rect(Rect2(66.0, 165.0, 112.0, 110.0), Color(0.07, 0.14, 0.22, 1.0), true)
		draw_rect(Rect2(52.0, 130.0, 140.0, 344.0), Color(0.32, 0.42, 0.56, 0.9), false, 3.0)
		# 102 Meja Resepsionis (226,166,110,258)
		draw_rect(Rect2(226.0, 290.0, 110.0, 134.0), Color(0.20, 0.24, 0.30, 1.0), true)
		draw_rect(Rect2(226.0, 166.0, 110.0, 258.0), Color(0.35, 0.46, 0.60, 0.8), false, 2.0)
		# Troli Paket Tengah (396,220,228,178)
		draw_rect(Rect2(444.0, 268.0, 132.0, 74.0), Color(0.28, 0.33, 0.40, 1.0), true)
		draw_rect(Rect2(458.0, 232.0, 44.0, 36.0), Color(0.72, 0.46, 0.20, 1.0), true)
		draw_rect(Rect2(512.0, 240.0, 44.0, 28.0), Color(0.26, 0.58, 0.82, 1.0), true)
		# 103 Kantin Lobi (684,166,110,258)
		draw_rect(Rect2(684.0, 166.0, 110.0, 258.0), Color(0.16, 0.21, 0.28, 1.0), true)
		draw_rect(Rect2(694.0, 190.0, 90.0, 82.0), Color(0.10, 0.16, 0.24, 1.0), true)
		# 105 Gerbang Rolling Door Utama (828,130,140,344)
		draw_rect(Rect2(828.0, 130.0, 140.0, 344.0), Color(0.18, 0.22, 0.28, 1.0), true)
		for ry in range(148, 466, 20):
			draw_line(Vector2(832.0, float(ry)), Vector2(964.0, float(ry)), Color(0.32, 0.38, 0.48, 0.8), 2.5)
	elif ch == 3:
		# LORONG PIPA BASEMENT
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.06, 0.10, 0.07, 1.0), true)
		draw_rect(Rect2(0.0, 108.0, w, 366.0), Color(0.09, 0.14, 0.10, 1.0), true)
		draw_rect(Rect2(0.0, 114.0, w, 20.0), Color(0.22, 0.30, 0.24, 1.0), true)
		draw_rect(Rect2(0.0, 465.0, w, h - 465.0), Color(0.04, 0.07, 0.05, 1.0), true)
		for pr in [Rect2(52, 130, 140, 344), Rect2(226, 166, 110, 258), Rect2(684, 166, 110, 258), Rect2(828, 130, 140, 344)]:
			draw_rect(pr, Color(0.14, 0.21, 0.16, 1.0), true)
			draw_rect(pr, Color(0.28, 0.42, 0.32, 0.9), false, 3.0)
			draw_circle(pr.get_center(), 16.0, Color(0.68, 0.24, 0.20, 1.0))
		# Rak Suku Cadang Tengah (396,220,228,178)
		draw_rect(Rect2(436.0, 226.0, 148.0, 116.0), Color(0.18, 0.25, 0.20, 1.0), true)
		draw_rect(Rect2(436.0, 226.0, 148.0, 116.0), Color(0.34, 0.48, 0.38, 1.0), false, 3.0)
		draw_line(Vector2(436.0, 284.0), Vector2(584.0, 284.0), Color(0.34, 0.48, 0.38, 1.0), 3.0)
	elif ch == 4:
		# DEK ATAP TERBUKA — BUKAN KORIDOR KAMAR!
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.05, 0.08, 0.15, 1.0), true)
		for ri in range(36):
			var rx: float = fmod(float(ri * 73) + anim_t * 35.0, w)
			var ry: float = fmod(float(ri * 53) + anim_t * 340.0, 420.0)
			draw_line(Vector2(rx, ry), Vector2(rx - 4.0, ry + 14.0), Color(0.68, 0.86, 1.0, 0.28), 1.5)
		draw_rect(Rect2(0.0, 444.0, w, h - 444.0), Color(0.14, 0.16, 0.20, 1.0), true)
		draw_line(Vector2(0.0, 444.0), Vector2(w, 444.0), Color(0.30, 0.36, 0.44, 0.9), 4.0)
		# R1: Tangki Air Silinder Besar (52,130,140,344)
		draw_rect(Rect2(64.0, 180.0, 116.0, 210.0), Color(0.24, 0.46, 0.64, 1.0), true)
		draw_rect(Rect2(64.0, 180.0, 116.0, 210.0), Color(0.45, 0.72, 0.92, 0.9), false, 3.0)
		draw_line(Vector2(82.0, 390.0), Vector2(82.0, 470.0), Color(0.32, 0.36, 0.42, 1.0), 8.0)
		draw_line(Vector2(162.0, 390.0), Vector2(162.0, 470.0), Color(0.32, 0.36, 0.42, 1.0), 8.0)
		# R2: Menara Radio R2 (226,166,110,258)
		draw_line(Vector2(281.0, 154.0), Vector2(236.0, 424.0), Color(0.40, 0.46, 0.54, 1.0), 5.0)
		draw_line(Vector2(281.0, 154.0), Vector2(326.0, 424.0), Color(0.40, 0.46, 0.54, 1.0), 5.0)
		draw_circle(Vector2(281.0, 154.0), 8.0, Color(1.0, 0.25, 0.20, 0.5 + 0.5 * absf(sin(anim_t * 4.0))))
		# PETI SUPLAI Airdrop Parasut Tengah (396,220,228,178)
		draw_rect(Rect2(448.0, 266.0, 124.0, 96.0), Color(0.42, 0.32, 0.18, 1.0), true)
		draw_rect(Rect2(448.0, 266.0, 124.0, 96.0), Color(0.86, 0.68, 0.26, 0.9), false, 3.0)
		# R3: Gudang Seng Atap (684,166,110,258)
		draw_rect(Rect2(684.0, 224.0, 110.0, 200.0), Color(0.24, 0.28, 0.32, 1.0), true)
		draw_colored_polygon(PackedVector2Array([Vector2(676.0, 224.0), Vector2(798.0, 198.0), Vector2(798.0, 224.0)]), Color(0.30, 0.34, 0.38, 1.0))
		# R5: Dek Helipad "H" (828,130,140,344)
		draw_rect(Rect2(828.0, 320.0, 140.0, 140.0), Color(0.18, 0.20, 0.24, 1.0), true)
		draw_circle(Vector2(898.0, 390.0), 56.0, Color(0.95, 0.78, 0.20, 0.9), false, 4.0)
		if fnt != null:
			draw_string(fnt, Vector2(828.0, 404.0), "H", HORIZONTAL_ALIGNMENT_CENTER, 140.0, 40, Color(0.95, 0.78, 0.20, 0.95))
	else:
		# SEKTOR KARANTINA MILITER (Ch.5)
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.10, 0.08, 0.10, 1.0), true)
		draw_rect(Rect2(0.0, 456.0, w, h - 456.0), Color(0.08, 0.08, 0.09, 1.0), true)
		# Q1: Tenda Medis Militer
		draw_colored_polygon(PackedVector2Array([Vector2(52, 460), Vector2(68, 220), Vector2(176, 220), Vector2(192, 460)]), Color(0.24, 0.28, 0.22, 1.0))
		draw_rect(Rect2(108.0, 270.0, 28.0, 28.0), Color(0.92, 0.94, 0.96, 1.0), true)
		draw_rect(Rect2(118.0, 274.0, 8.0, 20.0), Color(0.86, 0.16, 0.16, 1.0), true)
		draw_rect(Rect2(112.0, 280.0, 20.0, 8.0), Color(0.86, 0.16, 0.16, 1.0), true)
		# Q2: Pos Komando
		draw_colored_polygon(PackedVector2Array([Vector2(226, 424), Vector2(238, 232), Vector2(324, 232), Vector2(336, 424)]), Color(0.22, 0.26, 0.18, 1.0))
		# Kontainer Militer Tengah
		draw_rect(Rect2(432.0, 240.0, 156.0, 114.0), Color(0.24, 0.30, 0.20, 1.0), true)
		draw_rect(Rect2(432.0, 240.0, 156.0, 114.0), Color(0.84, 0.66, 0.18, 0.9), false, 3.0)
		# Q3: Gudang Senjata
		draw_rect(Rect2(684.0, 200.0, 110.0, 224.0), Color(0.20, 0.22, 0.24, 1.0), true)
		# Q5: Gerbang Evakuasi Kawat Berduri
		draw_rect(Rect2(828.0, 150.0, 140.0, 320.0), Color(0.18, 0.16, 0.18, 1.0), true)
		draw_rect(Rect2(828.0, 434.0, 140.0, 36.0), Color(0.82, 0.64, 0.14, 0.9), true)

	# Panel bawah gelap agar tombol Barikade & Pipa tetap terbaca jelas
	draw_rect(Rect2(0.0, 474.0, w, h - 474.0), Color(0.05, 0.05, 0.07, 0.92), true)

func _draw_explore_room(ch: int) -> void:
	var w: float = size.x if size.x > 10.0 else 1020.0
	var h: float = size.y if size.y > 10.0 else 600.0
	var bg_c := Color(0.11, 0.14, 0.20) if ch == 2 else (Color(0.08, 0.13, 0.09) if ch == 3 else (Color(0.05, 0.08, 0.15) if ch == 4 else Color(0.12, 0.10, 0.12)))
	draw_rect(Rect2(0.0, 0.0, w, h), bg_c, true)
	draw_rect(Rect2(0.0, 440.0, w, h - 440.0), bg_c.darkened(0.32), true)

	# Gambar 4 objek siluet sesuai posisi BtnExploreSpot1..4!
	var r1 := Rect2(72.0, 182.0, 166.0, 260.0)
	var r2 := Rect2(298.0, 262.0, 188.0, 184.0)
	var r3 := Rect2(548.0, 176.0, 178.0, 270.0)
	var r4 := Rect2(782.0, 246.0, 170.0, 198.0)

	if ch == 4:
		# ATAP: R1 Tangki Air / Kotak Airdrop / Pod Terkunci / Tas Ekspedisi (BUKAN KULKAS KAMAR!)
		draw_rect(r1, Color(0.22, 0.42, 0.58, 1.0), true)
		draw_rect(r1, Color(0.42, 0.72, 0.92, 0.85), false, 3.0)
		for ry in [236.0, 296.0, 356.0]:
			draw_line(Vector2(r1.position.x + 6.0, ry), Vector2(r1.end.x - 6.0, ry), Color(0.36, 0.62, 0.80, 0.85), 4.0)
		draw_circle(r1.get_center() + Vector2(34.0, 28.0), 14.0, Color(0.84, 0.26, 0.22, 1.0))
		draw_rect(r2, Color(0.24, 0.28, 0.36, 1.0), true)
		draw_rect(r2, Color(0.42, 0.50, 0.62, 0.85), false, 2.5)
		draw_rect(Rect2(r2.position.x + 22.0, r2.position.y + 18.0, 90.0, 48.0), Color(0.10, 0.26, 0.22, 1.0), true)
		draw_circle(Vector2(r2.end.x - 28.0, r2.position.y + 38.0), 8.0, Color(0.95, 0.28, 0.22, 0.7 + 0.3 * sin(anim_t * 5.0)))
		draw_rect(r3, Color(0.36, 0.28, 0.18, 1.0), true)
		draw_rect(r3, Color(0.92, 0.72, 0.24, 0.9), false, 3.0)
		draw_line(Vector2(r3.position.x + 18.0, r3.position.y + 6.0), Vector2(r3.position.x + 18.0, r3.end.y - 6.0), Color(0.88, 0.68, 0.22, 0.9), 6.0)
		draw_line(Vector2(r3.end.x - 18.0, r3.position.y + 6.0), Vector2(r3.end.x - 18.0, r3.end.y - 6.0), Color(0.88, 0.68, 0.22, 0.9), 6.0)
		draw_rect(r4, Color(0.22, 0.30, 0.20, 1.0), true)
		draw_rect(r4, Color(0.46, 0.58, 0.38, 0.85), false, 3.0)
		draw_rect(Rect2(r4.position.x + 24.0, r4.position.y + 22.0, r4.size.x - 48.0, 46.0), Color(0.30, 0.40, 0.26, 1.0), true)
	elif ch == 3:
		# BASEMENT: Pipa Pompa / Meja Katup / Loker Pipa / Peti Mekanik
		draw_rect(Rect2(0.0, 62.0, w, 24.0), Color(0.18, 0.25, 0.20, 1.0), true)
		draw_rect(r1, Color(0.18, 0.26, 0.20, 1.0), true)
		draw_rect(r1, Color(0.32, 0.46, 0.36, 0.85), false, 3.0)
		draw_circle(r1.get_center(), 26.0, Color(0.72, 0.22, 0.18, 1.0))
		draw_line(r1.get_center() - Vector2(20.0, 0.0), r1.get_center() + Vector2(20.0, 0.0), Color(0.92, 0.72, 0.68, 0.9), 3.0)
		draw_rect(r2, Color(0.22, 0.26, 0.22, 1.0), true)
		draw_rect(r2, Color(0.38, 0.48, 0.40, 0.85), false, 2.5)
		draw_rect(Rect2(r2.position.x + 26.0, r2.position.y + 26.0, r2.size.x - 52.0, 20.0), Color(0.36, 0.40, 0.44, 1.0), true)
		draw_rect(r3, Color(0.14, 0.20, 0.16, 1.0), true)
		draw_rect(r3, Color(0.35, 0.75, 0.42, 0.75), false, 3.0)
		draw_circle(r3.get_center(), 22.0, Color(0.24, 0.86, 0.44, 0.45 + 0.25 * sin(anim_t * 3.5)))
		draw_rect(r4, Color(0.24, 0.22, 0.16, 1.0), true)
		draw_rect(r4, Color(0.56, 0.46, 0.26, 0.85), false, 2.5)
	elif ch == 2:
		# LOBI: Loker Besi / Meja Resepsionis / Brankas Sekuriti / Koper Pengunjung
		draw_rect(r1, Color(0.20, 0.25, 0.34, 1.0), true)
		draw_rect(r1, Color(0.36, 0.46, 0.60, 0.85), false, 3.0)
		for ly in [210.0, 224.0, 238.0]:
			draw_line(Vector2(r1.position.x + 22.0, ly), Vector2(r1.end.x - 22.0, ly), Color(0.10, 0.14, 0.20, 1.0), 4.0)
		draw_rect(r2, Color(0.24, 0.28, 0.36, 1.0), true)
		draw_rect(r2, Color(0.40, 0.50, 0.64, 0.85), false, 2.5)
		draw_rect(Rect2(r2.position.x + 18.0, r2.position.y + 18.0, 68.0, 44.0), Color(0.10, 0.18, 0.24, 1.0), true)
		draw_rect(r3, Color(0.16, 0.20, 0.26, 1.0), true)
		draw_rect(r3, Color(0.40, 0.50, 0.64, 0.85), false, 3.0)
		draw_circle(r3.get_center(), 24.0, Color(0.84, 0.68, 0.24, 1.0))
		draw_circle(r3.get_center(), 10.0, Color(0.22, 0.24, 0.28, 1.0))
		draw_rect(r4, Color(0.28, 0.24, 0.20, 1.0), true)
		draw_rect(r4, Color(0.56, 0.46, 0.32, 0.85), false, 2.5)
	else:
		# KARANTINA Ch.5: Kulkas Steril / Meja Medis / Pod Vaksin / Tas Taktis
		draw_rect(r1, Color(0.22, 0.28, 0.22, 1.0), true)
		draw_rect(r1, Color(0.40, 0.52, 0.42, 0.85), false, 3.0)
		draw_rect(Rect2(r1.get_center().x - 6.0, r1.get_center().y - 18.0, 12.0, 36.0), Color(0.88, 0.20, 0.20, 0.9), true)
		draw_rect(Rect2(r1.get_center().x - 18.0, r1.get_center().y - 6.0, 36.0, 12.0), Color(0.88, 0.20, 0.20, 0.9), true)
		draw_rect(r2, Color(0.24, 0.24, 0.22, 1.0), true)
		draw_rect(r2, Color(0.46, 0.46, 0.40, 0.85), false, 2.5)
		draw_rect(r3, Color(0.16, 0.24, 0.28, 1.0), true)
		draw_rect(r3, Color(0.32, 0.84, 0.95, 0.85), false, 3.0)
		draw_circle(r3.get_center(), 24.0, Color(0.26, 0.88, 1.0, 0.40 + 0.25 * sin(anim_t * 4.0)))
		draw_rect(r4, Color(0.24, 0.28, 0.18, 1.0), true)
		draw_rect(r4, Color(0.76, 0.60, 0.18, 0.85), false, 3.0)

func _draw_peephole_exterior(ch: int) -> void:
	var w: float = size.x if size.x > 10.0 else 900.0
	var h: float = size.y if size.y > 10.0 else 520.0
	if ch == 2:
		draw_rect(Rect2(0, 0, w, h), Color(0.08, 0.12, 0.18, 1.0), true)
		draw_rect(Rect2(0, 340, w, h - 340), Color(0.05, 0.07, 0.10, 1.0), true)
		# Pilar aula lobi & lampu EXIT lobi
		draw_rect(Rect2(80, 0, 74, 340), Color(0.14, 0.18, 0.25, 1.0), true)
		draw_rect(Rect2(w - 154, 0, 74, 340), Color(0.14, 0.18, 0.25, 1.0), true)
		draw_rect(Rect2(w * 0.5 - 48, 42, 96, 30), Color(0.08, 0.52, 0.24, 0.75 + 0.25 * sin(anim_t * 3.0)), true)
	elif ch == 3:
		draw_rect(Rect2(0, 0, w, h), Color(0.05, 0.10, 0.06, 1.0), true)
		draw_rect(Rect2(0, 80, w, 34), Color(0.16, 0.22, 0.18, 1.0), true)
		draw_rect(Rect2(0, 128, w, 18), Color(0.13, 0.18, 0.15, 1.0), true)
		draw_rect(Rect2(0, 360, w, h - 360), Color(0.07, 0.16, 0.09, 0.85), true)
	elif ch == 4:
		# Mengintip celah terpal tenda ke arah dek atap terbuka berhujan!
		draw_rect(Rect2(0, 0, w, h), Color(0.04, 0.06, 0.13, 1.0), true)
		draw_rect(Rect2(0, 350, w, h - 350), Color(0.14, 0.16, 0.20, 1.0), true)
		for ri in range(28):
			var rx: float = fmod(float(ri * 63) + anim_t * 40.0, w)
			var ry: float = fmod(float(ri * 41) + anim_t * 360.0, h)
			draw_line(Vector2(rx, ry), Vector2(rx - 4.0, ry + 14.0), Color(0.68, 0.86, 1.0, 0.32), 1.4)
		# Siluet tepi kain terpal tenda di kiri & kanan celah intip
		draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(180, 0), Vector2(110, h), Vector2(0, h)]), Color(0.07, 0.10, 0.08, 0.96))
		draw_colored_polygon(PackedVector2Array([Vector2(w, 0), Vector2(w - 180, 0), Vector2(w - 110, h), Vector2(w, h)]), Color(0.07, 0.10, 0.08, 0.96))
	else:
		draw_rect(Rect2(0, 0, w, h), Color(0.10, 0.06, 0.08, 1.0), true)
		draw_rect(Rect2(0, 345, w, h - 345), Color(0.06, 0.05, 0.06, 1.0), true)
		draw_line(Vector2(0, 260), Vector2(w, 260), Color(0.50, 0.52, 0.54, 0.6), 2.5)
		draw_line(Vector2(0, 292), Vector2(w, 292), Color(0.50, 0.52, 0.54, 0.6), 2.5)
		draw_circle(Vector2(w * 0.5, 92), 26.0, Color(1.0, 0.18, 0.18, 0.35 + 0.35 * absf(sin(anim_t * 3.8))))

func _draw_end_overlay(ch: int) -> void:
	var w: float = size.x if size.x > 10.0 else 440.0
	var h: float = size.y if size.y > 10.0 else 230.0
	if ch == 2:
		draw_line(Vector2(w * 0.18, 0.0), Vector2(w * 0.34, h * 0.45), Color(0.76, 0.88, 1.0, 0.24), 2.0)
		draw_line(Vector2(w * 0.34, h * 0.45), Vector2(w * 0.26, h * 0.82), Color(0.76, 0.88, 1.0, 0.18), 1.5)
		var b_a: float = 0.08 + 0.08 * sin(anim_t * 3.5)
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.24, 0.55, 1.0, b_a), true)
	elif ch == 3:
		for si in range(5):
			var sp: float = fmod(anim_t * 0.45 + float(si) * 0.2, 1.0)
			var sx: float = w * (0.15 + float(si) * 0.18) + sin(anim_t * 2.2 + float(si)) * 12.0
			var sy: float = h - sp * h * 0.85
			draw_circle(Vector2(sx, sy), 14.0 + sp * 18.0, Color(0.24, 0.86, 0.40, (1.0 - sp) * 0.22))
	elif ch == 4:
		for ri in range(22):
			var rx: float = fmod(float(ri * 37) + anim_t * 32.0, w)
			var ry: float = fmod(float(ri * 29) + anim_t * 290.0, h)
			draw_line(Vector2(rx, ry), Vector2(rx - 3.0, ry + 11.0), Color(0.72, 0.88, 1.0, 0.36), 1.4)
		if fmod(anim_t, 6.2) < 0.12:
			draw_rect(Rect2(0.0, 0.0, w, h), Color(0.88, 0.94, 1.0, 0.26), true)
	elif ch >= 5:
		var s5_a: float = 0.06 + 0.14 * absf(sin(anim_t * 4.2))
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.95, 0.16, 0.16, s5_a), true)
		draw_rect(Rect2(0.0, h - 14.0, w, 14.0), Color(0.84, 0.66, 0.14, 0.42), true)
