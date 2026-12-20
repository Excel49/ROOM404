extends Control
## RoomEventActionScene.gd
## Adegan Aksi Langsung di Dalam Scene Ruangan (tanpa pop-up kotak cokelat terpisah).
## Menyorot langsung objek/furnitur yang bermasalah (Lemari, Kasur, Pipa, Ventilasi, Meja/Panel, Dinding/Tenda)
## dan membiarkan pemain menyemprot, menaruh umpan, menggebuk pipa, menambal, menyiram, atau membersihkan P3K di tempat!

signal action_anim_finished(ev_id: String, choice_idx: int)

const SynthAudio = preload("res://scripts/interactive/SynthAudio.gd")

var sfx_player: AudioStreamPlayer = null
var title_lbl: Label = null
var hint_lbl: Label = null

var cur_ev_id: String = ""
var cur_choice_idx: int = 1
var action_kind: String = "rat_pipe" # "rat_pipe" | "poison_spray" | "rat_bait" | "toolkit_repair" | "water_flush" | "medkit_sanitize" | "console_calm"
var anim_t: float = 0.0
var duration: float = 1.85
var progress_ratio: float = 0.0
var tap_count: int = 0
var required_taps: int = 3
var hit_triggered: bool = false
var hit_t: float = -1.0
var pipe_swing_angle: float = -0.85
var finishing_delay: float = -1.0

var target_rect: Rect2 = Rect2(214.0, 162.0, 180.0, 344.0)
var target_center: Vector2 = Vector2(304.0, 326.0)
var focus_rect: Rect2 = Rect2(186.0, 134.0, 236.0, 400.0)
var banner_rect: Rect2 = Rect2(310.0, 62.0, 660.0, 92.0)
var banner_top: bool = true

var aim_pos: Vector2 = Vector2(304.0, 326.0)
var is_pointer_inside: bool = false
var is_spraying_active: bool = false

var particles: Array[Dictionary] = []
var critters: Array[Dictionary] = []

static func get_hazard_zone(ev_id: String, ch: int, kind: String = "") -> Dictionary:
	var c: int = clampi(ch, 1, 5)
	if kind == "console_calm":
		var cr := Rect2(685.0, 355.0, 180.0, 196.0)
		return {
			"rect": cr,
			"center": Vector2(775.0, 445.0),
			"badge_pos": Vector2(750.0, 352.0),
			"banner_top": true,
			"char_x": 775.0
		}
	match ev_id:
		"rat_shelf", "rat_pack", "mutant_rat":
			if c == 4:
				var r4 := Rect2(204.0, 150.0, 198.0, 232.0)
				return {
					"rect": r4,
					"center": Vector2(303.0, 260.0),
					"badge_pos": Vector2(278.0, 212.0),
					"banner_top": true,
					"char_x": 460.0
				}
			var r_sh := Rect2(214.0, 162.0, 180.0, 344.0)
			return {
				"rect": r_sh,
				"center": Vector2(304.0, 322.0),
				"badge_pos": Vector2(278.0, 268.0),
				"banner_top": true,
				"char_x": 460.0
			}
		"roach_bed":
			if c == 4:
				var r4b := Rect2(908.0, 356.0, 330.0, 174.0)
				return {
					"rect": r4b,
					"center": Vector2(1068.0, 448.0),
					"badge_pos": Vector2(1018.0, 386.0),
					"banner_top": true,
					"char_x": 840.0
				}
			var rb := Rect2(912.0, 360.0, 336.0, 156.0)
			return {
				"rect": rb,
				"center": Vector2(1080.0, 438.0),
				"badge_pos": Vector2(1024.0, 380.0),
				"banner_top": true,
				"char_x": 840.0
			}
		"green_pipe":
			if c == 4:
				var r4p := Rect2(920.0, 256.0, 290.0, 252.0)
				return {
					"rect": r4p,
					"center": Vector2(1050.0, 345.0),
					"badge_pos": Vector2(1018.0, 272.0),
					"banner_top": true,
					"char_x": 845.0
				}
			var rp := Rect2(290.0, 74.0, 168.0, 448.0)
			return {
				"rect": rp,
				"center": Vector2(372.0, 240.0),
				"badge_pos": Vector2(346.0, 108.0),
				"banner_top": false,
				"char_x": 490.0
			}
		"toxic_mold":
			var rm := Rect2(226.0, 96.0, 184.0, 160.0)
			return {
				"rect": rm,
				"center": Vector2(330.0, 168.0),
				"badge_pos": Vector2(318.0, 120.0),
				"banner_top": false,
				"char_x": 465.0
			}
		"gas_vent":
			var rg := Rect2(458.0, 74.0, 206.0, 140.0)
			return {
				"rect": rg,
				"center": Vector2(560.0, 132.0),
				"badge_pos": Vector2(534.0, 96.0),
				"banner_top": false,
				"char_x": 710.0
			}
		"short_circuit":
			if c == 2:
				var r2s := Rect2(922.0, 124.0, 140.0, 152.0)
				return {
					"rect": r2s,
					"center": Vector2(992.0, 198.0),
					"badge_pos": Vector2(966.0, 148.0),
					"banner_top": false,
					"char_x": 860.0
				}
			var rs := Rect2(442.0, 336.0, 230.0, 162.0)
			return {
				"rect": rs,
				"center": Vector2(560.0, 412.0),
				"badge_pos": Vector2(582.0, 368.0),
				"banner_top": true,
				"char_x": 720.0
			}
		"final_quake":
			if c == 4:
				var r4q := Rect2(916.0, 250.0, 310.0, 260.0)
				return {
					"rect": r4q,
					"center": Vector2(1078.0, 345.0),
					"badge_pos": Vector2(1046.0, 266.0),
					"banner_top": true,
					"char_x": 845.0
				}
			var rq := Rect2(416.0, 58.0, 224.0, 136.0)
			return {
				"rect": rq,
				"center": Vector2(520.0, 118.0),
				"badge_pos": Vector2(494.0, 78.0),
				"banner_top": false,
				"char_x": 670.0
			}
	var def_r := Rect2(214.0, 162.0, 180.0, 344.0)
	return {
		"rect": def_r,
		"center": Vector2(304.0, 322.0),
		"badge_pos": Vector2(278.0, 268.0),
		"banner_top": true,
		"char_x": 460.0
	}

func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = Vector2(1280.0, 720.0)
	custom_minimum_size = Vector2(1280.0, 720.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	sfx_player = AudioStreamPlayer.new()
	sfx_player.bus = &"SFX"
	add_child(sfx_player)

	title_lbl = Label.new()
	title_lbl.position = Vector2(328.0, 68.0)
	title_lbl.size = Vector2(624.0, 28.0)
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.add_theme_font_size_override("font_size", 18)
	title_lbl.add_theme_color_override("font_color", Color(0.99, 0.86, 0.34, 1.0))
	title_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.04, 1.0))
	title_lbl.add_theme_constant_override("outline_size", 3)
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title_lbl)

	hint_lbl = Label.new()
	hint_lbl.position = Vector2(328.0, 96.0)
	hint_lbl.size = Vector2(624.0, 40.0)
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_lbl.add_theme_font_size_override("font_size", 13)
	hint_lbl.add_theme_color_override("font_color", Color(0.95, 0.94, 0.88, 1.0))
	hint_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.04, 1.0))
	hint_lbl.add_theme_constant_override("outline_size", 2)
	hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint_lbl)

func _resolve_action_kind(ev_id: String, choice_idx: int) -> String:
	if choice_idx == 1:
		if ev_id in ["rat_shelf", "rat_pack", "mutant_rat"]:
			return "rat_bait"
		if ev_id in ["roach_bed", "toxic_mold", "final_quake"]:
			return "poison_spray"
		return "toolkit_repair"
	else:
		if ev_id in ["rat_shelf", "rat_pack", "mutant_rat"]:
			return "rat_pipe"
		elif ev_id in ["roach_bed", "final_quake"]:
			return "toolkit_repair"
		elif ev_id == "green_pipe":
			return "water_flush"
		elif ev_id == "gas_vent":
			return "console_calm"
		elif ev_id == "toxic_mold":
			return "medkit_sanitize"
		elif ev_id == "short_circuit":
			return "rat_bait"
		return "poison_spray"

func _layout_banner() -> void:
	var by: float = 60.0 if banner_top else 562.0
	banner_rect = Rect2(290.0, by, 700.0, 96.0)
	if title_lbl != null:
		title_lbl.position = Vector2(308.0, by + 8.0)
		title_lbl.size = Vector2(664.0, 28.0)
	if hint_lbl != null:
		hint_lbl.position = Vector2(308.0, by + 35.0)
		hint_lbl.size = Vector2(664.0, 38.0)

func _target_spot_label(ev_id: String, ch: int) -> String:
	match ev_id:
		"rat_shelf", "rat_pack", "mutant_rat":
			return GameState.L("Tas Ekspedisi" if ch == 4 else "Rak Penyimpanan", "Expedition Pack" if ch == 4 else "Supply Rack")
		"roach_bed":
			return GameState.L("Tenda Atap" if ch == 4 else "Area Kasur", "Rooftop Tent" if ch == 4 else "Sleeping Area")
		"green_pipe":
			return GameState.L("Terpal Tenda" if ch == 4 else "Pipa Langit-Langit", "Tent Tarp Seam" if ch == 4 else "Ceiling Pipe")
		"toxic_mold":
			return GameState.L("Atas Rak", "Upper Rack")
		"gas_vent":
			return GameState.L("Udara Atap" if ch == 4 else "Ventilasi Atas", "Rooftop Air" if ch == 4 else "Ceiling Vent")
		"short_circuit":
			return GameState.L("Panel Sekring Lobi" if ch == 2 else "Kabel Meja", "Lobby Breaker Panel" if ch == 2 else "Desk Wiring")
		"final_quake":
			return GameState.L("Rangka Tenda" if ch == 4 else "Retakan Dinding", "Tent Frame" if ch == 4 else "Wall Crack")
	return GameState.get_home_name()

func play_event_action(ev_id: String, choice_idx: int) -> void:
	cur_ev_id = ev_id
	cur_choice_idx = choice_idx
	action_kind = _resolve_action_kind(ev_id, choice_idx)
	var ch: int = clampi(GameState.current_chapter, 1, 5)
	var zone := get_hazard_zone(ev_id, ch, action_kind)
	target_rect = zone["rect"] as Rect2
	target_center = zone["center"] as Vector2
	focus_rect = target_rect.grow(26.0)
	banner_top = bool(zone["banner_top"])
	_layout_banner()

	anim_t = 0.0
	progress_ratio = 0.0
	tap_count = 0
	required_taps = 3
	hit_triggered = false
	hit_t = -1.0
	pipe_swing_angle = -0.92
	finishing_delay = -1.0
	aim_pos = target_center
	is_pointer_inside = false
	is_spraying_active = false
	particles.clear()
	critters.clear()

	if action_kind in ["poison_spray", "medkit_sanitize"]:
		var cnt: int = 5
		for i in range(cnt):
			var tx: float = lerpf(target_rect.position.x + 28.0, target_rect.end.x - 28.0, float(i) / float(maxi(1, cnt - 1)))
			var ty: float = target_center.y + randf_range(-28.0, 28.0)
			if ev_id == "roach_bed":
				ty = lerpf(target_rect.position.y + 42.0, target_rect.end.y - 26.0, float(i % 3) * 0.42)
			critters.append({
				"x": tx,
				"y": ty,
				"vx": 78.0 if (i % 2 == 0) else -78.0,
				"vy": 26.0 if (i % 3 == 0) else -26.0,
				"alive": true,
				"hp": 1.0
			})
	elif action_kind in ["rat_pipe", "rat_bait"]:
		var r_cnt: int = 3 if ev_id == "rat_pack" else (1 if ev_id == "short_circuit" else 2)
		for i in range(r_cnt):
			var rx: float = lerpf(target_rect.position.x + 26.0, target_rect.end.x - 26.0, 0.25 + 0.5 * float(i % 2))
			var ry: float = target_rect.position.y + 62.0 + float(i % 3) * 84.0
			if ry > target_rect.end.y - 26.0:
				ry = target_rect.end.y - 30.0
			critters.append({
				"x": rx,
				"y": ry,
				"vx": 120.0 if (i % 2 == 0) else -120.0,
				"vy": 0.0,
				"alive": true,
				"dizzy": 0.0
			})

	_apply_action_labels()
	match action_kind:
		"rat_pipe":
			duration = 2.05
		"poison_spray":
			duration = 2.05
			_spawn_burst(target_center, Color(0.45, 0.94, 0.35, 0.95), 18)
			SynthAudio.play(sfx_player, "lamp_buzz", GameState.sfx_volume * 0.45)
		"rat_bait":
			duration = 1.65
			_spawn_burst(target_center, Color(0.32, 0.92, 0.64, 0.95), 14)
			SynthAudio.play(sfx_player, "snap_part", GameState.sfx_volume * 0.85)
		"toolkit_repair":
			duration = 1.75
			SynthAudio.play(sfx_player, "snap_part", GameState.sfx_volume)
		"water_flush":
			duration = 1.65
			_spawn_burst(Vector2(target_center.x, target_rect.position.y + 45.0), Color(0.32, 0.80, 1.0, 0.95), 18)
			SynthAudio.play(sfx_player, "water_glug", GameState.sfx_volume)
		"medkit_sanitize":
			duration = 1.95
			_spawn_burst(target_center, Color(0.70, 0.96, 1.0, 0.95), 14)
			SynthAudio.play(sfx_player, "snap_part", GameState.sfx_volume * 0.8)
		_:
			duration = 1.50
			SynthAudio.play(sfx_player, "powerup_8bit", GameState.sfx_volume * 0.8)

	visible = true
	queue_redraw()

func _apply_action_labels() -> void:
	if title_lbl == null or hint_lbl == null:
		return
	var ch: int = clampi(GameState.current_chapter, 1, 5)
	var spot_lbl: String = _target_spot_label(cur_ev_id, ch)
	match action_kind:
		"rat_pipe":
			title_lbl.text = GameState.L("🔨 GEBUK TIKUS DI %s!", "🔨 SMASH RATS AT %s!") % spot_lbl.to_upper()
			hint_lbl.text = GameState.L("Arahkan kursor & Klik / Spasi ke tikus di lemari untuk mengayunkan pipa!", "Aim cursor & Click / Space on the rats at the shelf to swing the pipe!")
		"poison_spray":
			title_lbl.text = GameState.L("☠️ SEMPROT RACUN KE %s!", "☠️ SPRAYING POISON ON %s!") % spot_lbl.to_upper()
			hint_lbl.text = GameState.L("Gerakkan kursor / Klik di atas area hama untuk menyemprot kabut pembasmi!", "Move cursor / Click across the pest zone to spray neutralizing mist!")
		"rat_bait":
			title_lbl.text = GameState.L("🧪 PASANG UMPAN RACUN DI %s", "🧪 PLACING RAT BAIT AT %s") % spot_lbl.to_upper()
			hint_lbl.text = GameState.L("Menebar butiran racun tikus di celah akses; klik area untuk mempercepat...", "Scattering poison bait in rat entry gaps; click target zone to hurry...")
		"toolkit_repair":
			title_lbl.text = GameState.L("🧰 PERBAIKI %s LANGSUNG", "🧰 REPAIRING %s ON-SITE") % spot_lbl.to_upper()
			hint_lbl.text = GameState.L("Klik area target (%d×) untuk mengencangkan & menutup kerusakan!", "Click target zone (%d×) to tighten bolts & seal damage!") % required_taps
		"water_flush":
			title_lbl.text = GameState.L("💧 SIRAM & BILAS %s", "💧 FLUSHING %s WITH WATER") % spot_lbl.to_upper()
			hint_lbl.text = GameState.L("Mengguyurkan air bersih dari titik bocor hingga cairan kimia hilang...", "Pouring clean water from the leak point down until fumes clear...")
		"medkit_sanitize":
			title_lbl.text = GameState.L("➕ BERSIHKAN SPORA PAKAI P3K (%s)", "➕ SANITIZING MOLD WITH MEDKIT (%s)") % spot_lbl.to_upper()
			hint_lbl.text = GameState.L("Gerakkan kursor / Klik pada bercak jamur di rak untuk menyeka dengan antiseptik!", "Move cursor / Click over the mold spores on the rack to wipe with antiseptic!")
		_:
			title_lbl.text = GameState.L("🎮 ALIHKAN FOKUS DI TEMPAT", "🎮 CALMING NERVES ON THE SPOT")
			hint_lbl.text = GameState.L("Menyalakan konsol sejenak untuk menenangkan pikiran dari bau pengap...", "Booting the handheld to steady nerves against the vent fumes...")

func refresh_labels() -> void:
	if cur_ev_id.is_empty():
		title_lbl.text = GameState.L("🧰 TANGANI GANGGUAN DI LOKASI", "🧰 HANDLE IN-ROOM HAZARD")
		hint_lbl.text = GameState.L("Arahkan kursor / Klik langsung ke objek ruangan untuk menangani gangguan!", "Aim cursor / Click directly on the room prop to resolve the hazard!")
		return
	_apply_action_labels()
	queue_redraw()

func _spawn_burst(origin: Vector2, col: Color, count: int) -> void:
	for _i in range(count):
		var a: float = randf() * TAU
		var sp: float = randf_range(45.0, 185.0)
		particles.append({
			"pos": origin + Vector2(randf_range(-20.0, 20.0), randf_range(-16.0, 16.0)),
			"vel": Vector2(cos(a), sin(a)) * sp,
			"col": col,
			"life": randf_range(0.42, 0.90)
		})

func _trigger_pipe_hit(hit_at: Vector2 = Vector2.ZERO) -> void:
	if hit_triggered:
		return
	hit_triggered = true
	hit_t = anim_t
	pipe_swing_angle = 0.35
	var impact_pt: Vector2 = hit_at if hit_at != Vector2.ZERO else aim_pos
	impact_pt.x = clampf(impact_pt.x, target_rect.position.x + 12.0, target_rect.end.x - 12.0)
	impact_pt.y = clampf(impact_pt.y, target_rect.position.y + 12.0, target_rect.end.y - 12.0)
	for c in critters:
		c["alive"] = false
	_spawn_burst(impact_pt, Color(1.0, 0.88, 0.32, 1.0), 26)
	SynthAudio.play(sfx_player, "hammer_hit", GameState.sfx_volume)
	progress_ratio = 1.0
	hint_lbl.text = GameState.L("💥 BONK! Tepat menghantam tikus di tempat!", "💥 BONK! Direct smash right on target!")

func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		aim_pos = mm.position
		is_pointer_inside = focus_rect.has_point(mm.position)
		if (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			is_spraying_active = true
		accept_event()
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		aim_pos = mb.position
		is_pointer_inside = focus_rect.has_point(mb.position)
		if mb.button_index == MOUSE_BUTTON_LEFT:
			is_spraying_active = mb.pressed
			if mb.pressed:
				_handle_pointer_click(mb.position)
		accept_event()

func _handle_pointer_click(pos: Vector2) -> void:
	var clamped := Vector2(
		clampf(pos.x, target_rect.position.x + 12.0, target_rect.end.x - 12.0),
		clampf(pos.y, target_rect.position.y + 12.0, target_rect.end.y - 12.0)
	)
	aim_pos = clamped
	if action_kind == "rat_pipe":
		if not hit_triggered:
			_trigger_pipe_hit(clamped)
		elif anim_t - hit_t >= 0.35:
			_finish_now()
		return
	if action_kind == "toolkit_repair":
		tap_count = mini(required_taps, tap_count + 1)
		progress_ratio = clampf(float(tap_count) / float(required_taps), 0.0, 1.0)
		SynthAudio.play(sfx_player, "hammer_hit", GameState.sfx_volume * 0.72)
		_spawn_burst(clamped, Color(1.0, 0.86, 0.35, 1.0), 12)
		if tap_count >= required_taps and finishing_delay < 0.0:
			finishing_delay = 0.28
			hint_lbl.text = GameState.L("✓ Terpasang rapat & tersegel rapi!", "✓ Tightened & sealed cleanly!")
		return
	if action_kind in ["poison_spray", "medkit_sanitize"]:
		var col := Color(0.42, 0.96, 0.36, 0.95) if action_kind == "poison_spray" else Color(0.68, 0.96, 1.0, 0.95)
		_spawn_burst(clamped, col, 14)
		SynthAudio.play(sfx_player, "snap_part" if action_kind == "medkit_sanitize" else "lamp_buzz", GameState.sfx_volume * 0.45)
		_hit_critters_near(clamped, 86.0)
		return
	if action_kind == "rat_bait":
		_spawn_burst(clamped, Color(0.32, 0.94, 0.65, 0.95), 14)
		SynthAudio.play(sfx_player, "snap_part", GameState.sfx_volume * 0.8)
		anim_t = maxf(anim_t, duration - 0.50)
		return
	if action_kind == "water_flush":
		_spawn_burst(Vector2(target_center.x, target_rect.end.y - 26.0), Color(0.35, 0.82, 1.0, 0.95), 16)
		SynthAudio.play(sfx_player, "water_glug", GameState.sfx_volume * 0.8)
		anim_t = maxf(anim_t, duration - 0.45)
		return
	if anim_t >= 0.40:
		_finish_now()

func _hit_critters_near(pt: Vector2, radius: float) -> void:
	var alive_left: int = 0
	for c in critters:
		if not bool(c["alive"]):
			continue
		var cpos := Vector2(float(c["x"]), float(c["y"]))
		if cpos.distance_to(pt) <= radius:
			c["alive"] = false
			_spawn_burst(cpos, Color(0.48, 0.96, 0.40, 0.92), 6)
		else:
			alive_left += 1
	var cleared: int = critters.size() - alive_left
	progress_ratio = float(cleared) / float(maxi(1, critters.size()))
	if alive_left == 0 and finishing_delay < 0.0:
		finishing_delay = 0.30
		hint_lbl.text = GameState.L("✓ Semua target bersih dari lokasi!", "✓ Target area completely cleared!")

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo:
			if action_kind == "rat_pipe" and not hit_triggered and k.keycode in [KEY_SPACE, KEY_ENTER]:
				_trigger_pipe_hit(aim_pos)
			elif action_kind == "toolkit_repair" and k.keycode in [KEY_SPACE, KEY_ENTER]:
				_handle_pointer_click(target_center)
			get_viewport().set_input_as_handled()

func _finish_now() -> void:
	if not visible:
		return
	visible = false
	is_spraying_active = false
	action_anim_finished.emit(cur_ev_id, cur_choice_idx)

func _process(delta: float) -> void:
	if not visible:
		return
	anim_t += delta

	if finishing_delay >= 0.0:
		finishing_delay -= delta
		if finishing_delay <= 0.0:
			_finish_now()
			return

	# Gerakkan target aktif di dalam furnitur nyata
	for c in critters:
		if bool(c["alive"]):
			var nx: float = float(c["x"]) + float(c["vx"]) * delta
			var ny: float = float(c["y"]) + float(c["vy"]) * delta
			if nx < target_rect.position.x + 20.0 or nx > target_rect.end.x - 20.0:
				c["vx"] = -float(c["vx"])
				nx = clampf(nx, target_rect.position.x + 20.0, target_rect.end.x - 20.0)
			if ny < target_rect.position.y + 24.0 or ny > target_rect.end.y - 24.0:
				c["vy"] = -float(c["vy"])
				ny = clampf(ny, target_rect.position.y + 24.0, target_rect.end.y - 24.0)
			c["x"] = nx
			c["y"] = ny

	if action_kind in ["poison_spray", "medkit_sanitize"]:
		if is_spraying_active or is_pointer_inside:
			_hit_critters_near(aim_pos, 58.0)
		# Auto-assist menyapu sisa target mendekati akhir agar tidak pernah macet
		if anim_t >= duration * 0.62:
			for c in critters:
				if bool(c["alive"]):
					c["alive"] = false
					_spawn_burst(Vector2(float(c["x"]), float(c["y"])), Color(0.55, 0.96, 0.45, 0.85), 5)
					break
		if is_spraying_active and randf() < 0.45:
			var scol := Color(0.40, 0.94, 0.35, 0.80) if action_kind == "poison_spray" else Color(0.75, 0.96, 1.0, 0.85)
			particles.append({
				"pos": aim_pos + Vector2(randf_range(-10.0, 10.0), randf_range(-10.0, 10.0)),
				"vel": Vector2(randf_range(-40.0, 40.0), randf_range(-35.0, 35.0)),
				"col": scol,
				"life": 0.38
			})
	elif action_kind == "rat_pipe":
		if not hit_triggered and anim_t >= 1.25:
			_trigger_pipe_hit(aim_pos)
		elif hit_triggered:
			pipe_swing_angle = lerpf(pipe_swing_angle, 0.15, clampf(delta * 10.0, 0.0, 1.0))
	elif action_kind == "toolkit_repair":
		progress_ratio = maxf(progress_ratio, clampf(anim_t / duration, 0.0, 1.0))
		if int(floor(anim_t * 3.5)) != int(floor((anim_t - delta) * 3.5)):
			SynthAudio.play(sfx_player, "hammer_hit", GameState.sfx_volume * 0.42)
			_spawn_burst(target_center, Color(1.0, 0.85, 0.35, 1.0), 6)
	elif action_kind in ["rat_bait", "water_flush", "console_calm"]:
		progress_ratio = clampf(anim_t / duration, 0.0, 1.0)
		if action_kind == "water_flush" and randf() < 0.55:
			particles.append({
				"pos": Vector2(target_center.x + randf_range(-18.0, 18.0), target_rect.end.y - 24.0),
				"vel": Vector2(randf_range(-65.0, 65.0), randf_range(-50.0, -15.0)),
				"col": Color(0.45, 0.88, 1.0, 0.88),
				"life": 0.40
			})

	for i in range(particles.size() - 1, -1, -1):
		var p: Dictionary = particles[i]
		p["life"] = float(p["life"]) - delta
		p["pos"] = (p["pos"] as Vector2) + (p["vel"] as Vector2) * delta
		if float(p["life"]) <= 0.0:
			particles.remove_at(i)

	if anim_t >= duration:
		_finish_now()
		return
	queue_redraw()

func _draw_spotlight_mask(hole: Rect2) -> void:
	var dim := Color(0.01, 0.01, 0.02, 0.52)
	var x0: float = clampf(hole.position.x, 0.0, 1280.0)
	var y0: float = clampf(hole.position.y, 0.0, 720.0)
	var x1: float = clampf(hole.end.x, 0.0, 1280.0)
	var y1: float = clampf(hole.end.y, 0.0, 720.0)
	if y0 > 0.0:
		draw_rect(Rect2(0.0, 0.0, 1280.0, y0), dim, true)
	if y1 < 720.0:
		draw_rect(Rect2(0.0, y1, 1280.0, 720.0 - y1), dim, true)
	if x0 > 0.0 and y1 > y0:
		draw_rect(Rect2(0.0, y0, x0, y1 - y0), dim, true)
	if x1 < 1280.0 and y1 > y0:
		draw_rect(Rect2(x1, y0, 1280.0 - x1, y1 - y0), dim, true)

	# Sudut sorotan emas di sekitar furnitur target
	var glow_a: float = 0.65 + 0.30 * absf(sin(anim_t * 6.0))
	var gc := Color(0.98, 0.80, 0.24, glow_a)
	var cl: float = 22.0
	draw_polyline(PackedVector2Array([Vector2(x0, y0 + cl), Vector2(x0, y0), Vector2(x0 + cl, y0)]), gc, 3.0)
	draw_polyline(PackedVector2Array([Vector2(x1 - cl, y0), Vector2(x1, y0), Vector2(x1, y0 + cl)]), gc, 3.0)
	draw_polyline(PackedVector2Array([Vector2(x0, y1 - cl), Vector2(x0, y1), Vector2(x0 + cl, y1)]), gc, 3.0)
	draw_polyline(PackedVector2Array([Vector2(x1 - cl, y1), Vector2(x1, y1), Vector2(x1, y1 - cl)]), gc, 3.0)

func _draw_rat(pos: Vector2, dir_x: float, mutant: bool, alive: bool, dizzy: bool = false) -> void:
	var sgn: float = 1.0 if dir_x >= 0.0 else -1.0
	var sz: float = 1.28 if mutant else 1.0
	var col := Color(0.46, 0.16, 0.18, 1.0) if mutant else Color(0.40, 0.38, 0.36, 1.0)
	if not alive:
		draw_circle(pos + Vector2(0.0, 5.0), 11.0 * sz, Color(0.32, 0.30, 0.28, 0.65))
		return
	draw_circle(pos, 13.0 * sz, col)
	draw_circle(pos + Vector2(sgn * 11.0 * sz, -2.0), 7.5 * sz, col)
	draw_circle(pos + Vector2(sgn * 14.0 * sz, -4.0), 2.2, Color(1.0, 0.20, 0.20, 1.0) if mutant else Color(0.10, 0.10, 0.10, 1.0))
	draw_line(pos - Vector2(sgn * 12.0 * sz, -2.0), pos - Vector2(sgn * 28.0 * sz, 4.0), Color(0.72, 0.52, 0.52, 1.0), 2.6)
	if dizzy:
		var ang: float = anim_t * 7.0
		draw_circle(pos + Vector2(cos(ang) * 10.0, -18.0 + sin(ang) * 4.0), 3.0, Color(0.55, 0.96, 0.45, 0.95))

func _draw_roach(pos: Vector2, dir_x: float, alive: bool) -> void:
	if not alive:
		return
	var ca: float = 0.95
	draw_circle(pos, 7.5, Color(0.26, 0.14, 0.07, ca))
	draw_circle(pos + Vector2(5.5 * (1.0 if dir_x >= 0.0 else -1.0), -1.0), 4.5, Color(0.18, 0.10, 0.05, ca))
	draw_line(pos + Vector2(-6.0, -5.0), pos + Vector2(-10.0, -9.0), Color(0.22, 0.12, 0.06, ca), 1.5)
	draw_line(pos + Vector2(-6.0, 5.0), pos + Vector2(-10.0, 9.0), Color(0.22, 0.12, 0.06, ca), 1.5)

func _draw() -> void:
	_draw_spotlight_mask(focus_rect)
	var fnt: Font = ThemeDB.fallback_font
	var ch: int = clampi(GameState.current_chapter, 1, 5)
	var ptr := Vector2(
		clampf(aim_pos.x, focus_rect.position.x + 12.0, focus_rect.end.x - 12.0),
		clampf(aim_pos.y, focus_rect.position.y + 12.0, focus_rect.end.y - 12.0)
	)

	if action_kind == "rat_pipe":
		for c in critters:
			_draw_rat(Vector2(float(c["x"]), float(c["y"])), float(c["vx"]), cur_ev_id == "mutant_rat", bool(c["alive"]))
		# Pipa besi mengayun langsung menuju titik tikus di rak lemari / tas
		var pivot := Vector2(clampf(target_rect.end.x + 74.0, 260.0, 1180.0), clampf(ptr.y - 88.0, 110.0, 560.0))
		var tip := ptr if hit_triggered else (pivot + Vector2(-cos(pipe_swing_angle), sin(pipe_swing_angle)) * 135.0)
		draw_line(pivot, tip, Color(0.68, 0.76, 0.84, 1.0), 14.0)
		draw_line(pivot, pivot + (tip - pivot) * 0.28, Color(0.80, 0.18, 0.18, 1.0), 16.0)
		if not hit_triggered:
			draw_circle(ptr, 18.0, Color(1.0, 0.84, 0.22, 0.55))
		if hit_triggered and (anim_t - hit_t) < 0.55 and fnt != null:
			draw_string(fnt, ptr + Vector2(-110.0, -34.0), "💥 BONK!", HORIZONTAL_ALIGNMENT_CENTER, 220.0, 28, Color(1.0, 0.90, 0.28, 1.0))

	elif action_kind == "poison_spray":
		for c in critters:
			if not bool(c["alive"]):
				continue
			var cp := Vector2(float(c["x"]), float(c["y"]))
			if cur_ev_id == "toxic_mold":
				draw_circle(cp, 15.0, Color(0.14, 0.12, 0.18, 0.92))
				draw_circle(cp + Vector2(6.0, -5.0), 8.0, Color(0.24, 0.18, 0.30, 0.85))
			elif cur_ev_id == "roach_bed":
				_draw_roach(cp, float(c["vx"]), true)
			else:
				_draw_rat(cp, float(c["vx"]), false, true)
		# Kaleng semprotan mengikuti kursor langsung di atas kasur/rak/dinding
		var nozzle := ptr + Vector2(-38.0, 14.0)
		draw_rect(Rect2(nozzle.x - 14.0, nozzle.y - 10.0, 28.0, 54.0), Color(0.22, 0.64, 0.28, 1.0), true)
		draw_rect(Rect2(nozzle.x - 14.0, nozzle.y - 10.0, 28.0, 54.0), Color(0.08, 0.12, 0.08, 1.0), false, 2.0)
		draw_rect(Rect2(nozzle.x - 5.0, nozzle.y - 20.0, 10.0, 10.0), Color(0.88, 0.90, 0.92, 1.0), true)
		var spray_r: float = 38.0 + 16.0 * absf(sin(anim_t * 10.0))
		draw_circle(ptr + Vector2(18.0, -6.0), spray_r, Color(0.40, 0.94, 0.34, 0.38))

	elif action_kind == "rat_bait":
		for c in critters:
			var cp := Vector2(float(c["x"]), float(c["y"]))
			_draw_rat(cp, float(c["vx"]), cur_ev_id == "mutant_rat", true, anim_t >= 0.65)
		var tray := Vector2(target_center.x, clampf(target_center.y + 18.0, target_rect.position.y + 40.0, target_rect.end.y - 24.0))
		draw_rect(Rect2(tray.x - 24.0, tray.y, 48.0, 14.0), Color(0.76, 0.78, 0.82, 1.0), true)
		for bi in range(4):
			draw_circle(tray + Vector2(-14.0 + float(bi) * 9.0, -2.0), 4.5, Color(0.28, 0.92, 0.56, 0.95))

	elif action_kind == "toolkit_repair":
		var spot := target_center
		if cur_ev_id == "short_circuit":
			draw_line(spot + Vector2(-48.0, 0.0), spot + Vector2(-3.0, 0.0), Color(0.90, 0.24, 0.22, 1.0), 6.0)
			draw_line(spot + Vector2(3.0, 0.0), spot + Vector2(48.0, 0.0), Color(0.24, 0.62, 0.94, 1.0), 6.0)
			var sa: float = clampf(1.0 - progress_ratio, 0.0, 1.0)
			if sa > 0.05 and fmod(anim_t, 0.20) < 0.11:
				draw_circle(spot, 16.0 * sa, Color(1.0, 0.88, 0.30, sa * 0.85))
		elif cur_ev_id == "gas_vent":
			var plate_h: float = clampf(maxf(progress_ratio, anim_t / duration), 0.0, 1.0) * 62.0
			draw_rect(Rect2(spot.x - 58.0, spot.y - 30.0, 116.0, plate_h), Color(0.36, 0.42, 0.48, 0.88), true)
		elif cur_ev_id == "green_pipe" and ch == 4:
			var pw: float = clampf(maxf(progress_ratio, anim_t / duration), 0.0, 1.0) * 140.0
			draw_rect(Rect2(spot.x - 70.0, spot.y - 12.0, pw, 22.0), Color(0.84, 0.58, 0.20, 0.94), true)
		elif cur_ev_id == "roach_bed":
			var seal_y: float = target_rect.end.y - 12.0
			var sw: float = clampf(maxf(progress_ratio, anim_t / duration), 0.0, 1.0) * 210.0
			draw_rect(Rect2(spot.x - sw * 0.5, seal_y - 8.0, sw, 14.0), Color(0.66, 0.46, 0.24, 0.92), true)
			spot = Vector2(spot.x, seal_y)
		# Kunci pas / palu bekerja langsung pada titik kerusakan
		var wr_ang: float = sin(anim_t * 14.0) * 0.55
		draw_line(spot, spot + Vector2(cos(wr_ang), sin(wr_ang)) * 62.0, Color(0.88, 0.90, 0.94, 1.0), 8.5)
		draw_circle(spot, 11.0, Color(0.75, 0.78, 0.82, 1.0))

	elif action_kind == "water_flush":
		var pour_y: float = target_rect.position.y + 38.0
		var floor_y: float = target_rect.end.y - 24.0
		var clean_r: float = clampf(anim_t / duration, 0.0, 1.0)
		draw_rect(Rect2(target_center.x - 66.0, floor_y, 132.0, 18.0), Color(0.22, 0.74, 0.34, clampf(0.85 - clean_r * 0.75, 0.08, 0.85)), true)
		draw_rect(Rect2(target_center.x - 16.0, pour_y, 32.0, 52.0), Color(0.24, 0.62, 0.94, 1.0), true)
		draw_line(Vector2(target_center.x, pour_y + 52.0), Vector2(target_center.x, floor_y + 8.0), Color(0.55, 0.88, 1.0, 0.88), 8.0)

	elif action_kind == "medkit_sanitize":
		for c in critters:
			if bool(c["alive"]):
				var cp := Vector2(float(c["x"]), float(c["y"]))
				draw_circle(cp, 14.0, Color(0.14, 0.12, 0.18, 0.90))
		# Kasa antiseptik P3K menyeka langsung di rak
		draw_rect(Rect2(ptr.x - 22.0, ptr.y - 16.0, 44.0, 32.0), Color(0.96, 0.98, 1.0, 0.95), true)
		draw_rect(Rect2(ptr.x - 22.0, ptr.y - 16.0, 44.0, 32.0), Color(0.22, 0.72, 0.88, 0.95), false, 2.5)
		draw_rect(Rect2(ptr.x - 3.0, ptr.y - 10.0, 6.0, 20.0), Color(0.88, 0.18, 0.18, 1.0), true)
		draw_rect(Rect2(ptr.x - 10.0, ptr.y - 3.0, 20.0, 6.0), Color(0.88, 0.18, 0.18, 1.0), true)

	else:
		# Console calm di atas penyintas berdiri
		var sc_pos := Vector2(target_center.x, target_center.y - 42.0)
		draw_rect(Rect2(sc_pos.x - 36.0, sc_pos.y - 22.0, 72.0, 44.0), Color(0.18, 0.22, 0.30, 0.95), true)
		draw_rect(Rect2(sc_pos.x - 26.0, sc_pos.y - 14.0, 52.0, 28.0), Color(0.24, 0.76, 0.52, 0.75 + 0.25 * sin(anim_t * 10.0)), true)
		draw_circle(sc_pos + Vector2(0.0, -48.0), 18.0 + 6.0 * sin(anim_t * 6.0), Color(0.45, 0.88, 1.0, 0.26))

	for p in particles:
		draw_circle(p["pos"] as Vector2, 4.5, p["col"] as Color)

	# Banner sinematik tipis (tidak menutupi objek target)
	draw_rect(banner_rect, Color(0.06, 0.05, 0.06, 0.90), true)
	draw_rect(banner_rect, Color(0.92, 0.68, 0.26, 0.94), false, 2.0)
	var bar_bg := Rect2(banner_rect.position.x + 28.0, banner_rect.end.y - 16.0, banner_rect.size.x - 56.0, 8.0)
	var pct: float = maxf(progress_ratio, clampf(anim_t / maxf(duration, 0.1), 0.0, 1.0))
	draw_rect(bar_bg, Color(0.16, 0.14, 0.14, 1.0), true)
	draw_rect(Rect2(bar_bg.position.x, bar_bg.position.y, bar_bg.size.x * pct, bar_bg.size.y), Color(0.32, 0.88, 0.46, 0.95), true)
