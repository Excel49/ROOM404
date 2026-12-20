extends Control
## CraftAssemblyScene.gd
## Fase 4A (Overhauled): Meja Rakit Cetak Biru (Blueprint) Interaktif!
## - 3 Modul Fisik Radio Darurat sinkron 1:1 dengan Part Radio (0/3..3/3): modul yang sudah ditemukan
##   langsung bisa di-drag & drop ke cetak biru walau baru 1/3 atau 2/3!
## - Hitbox 100% presisi + mendukung Drag-and-Drop MAUPUN Klik-Pilih -> Klik-Slot (nyaman di touchpad laptop).
## - Visual gembok jelas + getar/bunyi peringatan instan saat mencoba menarik komponen yang belum dimiliki.

signal workbench_closed(crafted_any: bool)

const SynthAudio = preload("res://scripts/interactive/SynthAudio.gd")

const CARD_RECT := Rect2(96.0, 44.0, 1088.0, 632.0)
const TRAY_RECT := Rect2(124.0, 154.0, 296.0, 412.0)
const BP_RECT := Rect2(438.0, 154.0, 718.0, 412.0)

var sfx_player: AudioStreamPlayer = null

var title_lbl: Label = null
var stock_lbl: Label = null
var step_lbl: Label = null

var btn_tab_radio: Button = null
var btn_tab_rain: Button = null
var btn_tab_alarm: Button = null
var btn_tab_pipe: Button = null
var btn_tab_page: Button = null
var btn_close: Button = null
var tab_page: int = 0

var selected_recipe: String = "radio" # "radio" | "rain_catcher" | "tin_alarm" | "pipe_reinforced"
var stage_mode: String = "parts" # "locked" | "parts" | "wires" | "bolts" | "complete_anim" | "done"
var crafted_any_session: bool = false
var radio_placed_memory: Array[bool] = [false, false, false]

# Drag & Click-to-Place State
var parts: Array[Dictionary] = []
var dragging_part_idx: int = -1
var selected_part_idx: int = -1
var drag_offset: Vector2 = Vector2.ZERO
var drag_start_mouse: Vector2 = Vector2.ZERO

# Wires (Radio) & Bolts (Other 3 upgrades)
var wires: Array[Dictionary] = []
var dragging_wire_idx: int = -1
var selected_wire_idx: int = -1
var wire_mouse_pos: Vector2 = Vector2.ZERO

var bolts: Array[Dictionary] = []
var complete_anim_t: float = 0.0
var lock_flash_t: float = 0.0
var sparks: Array[Dictionary] = []

func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = Vector2(1280.0, 720.0)
	custom_minimum_size = Vector2(1280.0, 720.0)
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
	st.content_margin_left = 8.0
	st.content_margin_right = 8.0
	st.content_margin_top = 4.0
	st.content_margin_bottom = 4.0
	return st

func _build_ui() -> void:
	title_lbl = Label.new()
	title_lbl.position = Vector2(124.0, 55.0)
	title_lbl.size = Vector2(640.0, 42.0)
	title_lbl.clip_text = true
	title_lbl.add_theme_font_size_override("font_size", 22)
	title_lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.28, 1.0))
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title_lbl)

	stock_lbl = Label.new()
	stock_lbl.position = Vector2(768.0, 60.0)
	stock_lbl.size = Vector2(388.0, 34.0)
	stock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stock_lbl.clip_text = true
	stock_lbl.add_theme_font_size_override("font_size", 15)
	stock_lbl.add_theme_color_override("font_color", Color(0.72, 0.96, 0.78, 1.0))
	stock_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stock_lbl)

	btn_tab_radio = _make_tab_btn(Rect2(124.0, 102.0, 220.0, 42.0))
	btn_tab_radio.pressed.connect(func(): _on_tab_slot_pressed(0))
	btn_tab_rain = _make_tab_btn(Rect2(352.0, 102.0, 220.0, 42.0))
	btn_tab_rain.pressed.connect(func(): _on_tab_slot_pressed(1))
	btn_tab_alarm = _make_tab_btn(Rect2(580.0, 102.0, 220.0, 42.0))
	btn_tab_alarm.pressed.connect(func(): _on_tab_slot_pressed(2))
	btn_tab_pipe = _make_tab_btn(Rect2(808.0, 102.0, 220.0, 42.0))
	btn_tab_pipe.pressed.connect(func(): _on_tab_slot_pressed(3))
	btn_tab_page = _make_tab_btn(Rect2(1036.0, 102.0, 120.0, 42.0))
	btn_tab_page.pressed.connect(_on_toggle_tab_page)

	step_lbl = Label.new()
	step_lbl.position = Vector2(124.0, 578.0)
	step_lbl.size = Vector2(796.0, 82.0)
	step_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	step_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	step_lbl.add_theme_font_size_override("font_size", 15)
	step_lbl.add_theme_color_override("font_color", Color(0.94, 0.92, 0.84, 1.0))
	step_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(step_lbl)

	btn_close = Button.new()
	btn_close.position = Vector2(936.0, 592.0)
	btn_close.size = Vector2(220.0, 54.0)
	btn_close.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn_close.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_close.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_close.focus_mode = Control.FOCUS_NONE
	btn_close.add_theme_font_size_override("font_size", 15)
	btn_close.add_theme_stylebox_override("normal", _make_style(Color(0.46, 0.11, 0.12, 0.96), Color(0.98, 0.42, 0.42, 0.95)))
	btn_close.add_theme_stylebox_override("hover", _make_style(Color(0.60, 0.15, 0.16, 1.0), Color(1.0, 0.62, 0.62, 1.0)))
	btn_close.pressed.connect(_on_close_pressed)
	add_child(btn_close)

func _make_tab_btn(r: Rect2) -> Button:
	var b := Button.new()
	b.position = r.position
	b.size = r.size
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", 14)
	add_child(b)
	return b

func open_workbench(preferred_recipe: String = "") -> void:
	crafted_any_session = false
	dragging_part_idx = -1
	selected_part_idx = -1
	dragging_wire_idx = -1
	selected_wire_idx = -1
	lock_flash_t = 0.0
	sparks.clear()
	visible = true

	var start_rec: String = preferred_recipe
	if start_rec.is_empty():
		var rparts: int = int(GameState.inventory.get("radio_parts", 0))
		var tools: int = int(GameState.inventory.get("toolkit", 0))
		if not bool(GameState.inventory.get("has_radio", false)) and (rparts >= 3 or (rparts > 0 and tools <= 0)):
			start_rec = "radio"
		elif tools > 0 and not bool(GameState.crafted_upgrades.get("rain_catcher", false)):
			start_rec = "rain_catcher"
		elif tools > 0 and not bool(GameState.crafted_upgrades.get("tin_alarm", false)):
			start_rec = "tin_alarm"
		elif tools > 0 and not bool(GameState.crafted_upgrades.get("pipe_reinforced", false)):
			start_rec = "pipe_reinforced"
		elif not bool(GameState.inventory.get("has_radio", false)):
			start_rec = "radio"
		else:
			start_rec = "rain_catcher"
	_select_recipe(start_rec)

func _on_close_pressed() -> void:
	SynthAudio.play(sfx_player, "light_click", GameState.sfx_volume)
	visible = false
	workbench_closed.emit(crafted_any_session)

func _get_recipe_display_title(rec_id: String) -> String:
	match rec_id:
		"radio":
			return GameState.L("RADIO DARURAT FM (3 MODUL)", "FM EMERGENCY RADIO (3 MODULES)")
		"rain_catcher":
			if GameState.current_chapter == 3:
				return GameState.L("PENYARING KONDENSASI PIPA", "PIPE CONDENSATION FILTER")
			elif GameState.current_chapter == 4:
				return GameState.L("PENAMPUNG AIR HUJAN ATAP", "ROOFTOP RAINWATER CATCHER")
			return GameState.L("PENAMPUNG AIR HUJAN JENDELA", "WINDOW RAINWATER CATCHER")
		"tin_alarm":
			return GameState.L("ALARM KALENG %s", "%s TIN CAN ALARM") % GameState.get_home_code()
		"pipe_reinforced":
			return GameState.L("PENGUAT PIPA BESI BAJA (5/5)", "REINFORCED STEEL PIPE (5/5)")
		"rat_trap":
			return GameState.L("PERANGKAP TIKUS MEKANIK", "MECHANICAL RAT TRAP")
		"vent_filter":
			return GameState.L("FILTER UDARA & ASAP", "SMOKE & AIR FILTER") if GameState.current_chapter == 4 else GameState.L("FILTER UDARA VENTILASI", "VENTILATION AIR FILTER")
		"steel_barricade":
			return GameState.L("PENGUNCI PALKA BAJA %s", "%s STEEL HATCH LOCK") % GameState.get_home_code() if GameState.current_chapter >= 3 else GameState.L("PALANG PINTU BAJA", "STEEL DOOR LOCKBAR")
		_:
			if GameState.current_chapter == 3:
				return GameState.L("DINAMO TURBIN PIPA BASEMENT", "BASEMENT PIPE TURBINE DYNAMO")
			return GameState.L("PANEL SURYA ATAP", "ROOFTOP SOLAR PANEL") if GameState.current_chapter == 4 else GameState.L("PANEL SURYA MINI JENDELA", "MINI WINDOW SOLAR PANEL")

func _on_toggle_tab_page() -> void:
	tab_page = (tab_page + 1) % 2
	SynthAudio.play(sfx_player, "light_click", GameState.sfx_volume * 0.7)
	refresh_labels()

func _on_tab_slot_pressed(slot_idx: int) -> void:
	var page_ids: Array = ["radio", "rain_catcher", "tin_alarm", "pipe_reinforced"] if tab_page == 0 else ["rat_trap", "vent_filter", "steel_barricade", "solar_booster"]
	if slot_idx >= 0 and slot_idx < page_ids.size():
		_select_recipe(str(page_ids[slot_idx]))

func refresh_labels() -> void:
	if title_lbl == null:
		return
	title_lbl.text = GameState.L("🧰 MEJA RAKIT & CETAK BIRU — %s", "🧰 %s WORKBENCH & BLUEPRINTS") % GameState.get_home_name().to_upper()
	var tools: int = int(GameState.inventory.get("toolkit", 0))
	var rparts: int = int(GameState.inventory.get("radio_parts", 0))
	stock_lbl.text = GameState.L("🧰 Perkakas: x%d   |   📻 Modul Radio: %d/3", "🧰 Toolkits: x%d   |   📻 Radio Modules: %d/3") % [tools, 3 if bool(GameState.inventory.get("has_radio", false)) else rparts]
	btn_close.text = GameState.L("✖ TUTUP MEJA RAKIT", "✖ CLOSE WORKBENCH")
	btn_close.size = Vector2(220.0, 54.0)

	var has_rad: bool = bool(GameState.inventory.get("has_radio", false))
	var has_rain: bool = bool(GameState.crafted_upgrades.get("rain_catcher", false))
	var has_alm: bool = bool(GameState.crafted_upgrades.get("tin_alarm", false))
	var has_pip: bool = bool(GameState.crafted_upgrades.get("pipe_reinforced", false))
	var has_rat: bool = bool(GameState.crafted_upgrades.get("rat_trap", false))
	var has_vent: bool = bool(GameState.crafted_upgrades.get("vent_filter", false))
	var has_st: bool = bool(GameState.crafted_upgrades.get("steel_barricade", false))
	var has_sol: bool = bool(GameState.crafted_upgrades.get("solar_booster", false))

	var slot_btns: Array[Button] = [btn_tab_radio, btn_tab_rain, btn_tab_alarm, btn_tab_pipe]
	var slot_ids: Array = ["radio", "rain_catcher", "tin_alarm", "pipe_reinforced"] if tab_page == 0 else ["rat_trap", "vent_filter", "steel_barricade", "solar_booster"]
	var slot_labels: Array = [
		("✓ " if has_rad else "📻 ") + GameState.L("Radio (%d/3)" % (3 if has_rad else rparts), "Radio (%d/3)" % (3 if has_rad else rparts)),
		("✓ " if has_rain else ("🔒 " if tools <= 0 else ("🧪 " if GameState.current_chapter == 3 else "🌧️ "))) + (GameState.L("Filter Pipa", "Pipe Filter") if GameState.current_chapter == 3 else GameState.L("Penampung Hujan", "Rain Catcher")),
		("✓ " if has_alm else ("🔒 " if tools <= 0 else "🔔 ")) + GameState.L("Alarm Kaleng", "Door Tin Alarm"),
		("✓ " if has_pip else ("🔒 " if tools <= 0 else "🔩 ")) + GameState.L("Pipa Baja 5/5", "Steel Pipe 5/5")
	] if tab_page == 0 else [
		("✓ " if has_rat else ("🔒 " if tools <= 0 else "🪤 ")) + GameState.L("Perangkap Tikus", "Rat Trap"),
		("✓ " if has_vent else ("🔒 " if tools <= 0 else "🌬️ ")) + (GameState.L("Filter Asap", "Smoke Filter") if GameState.current_chapter == 4 else GameState.L("Filter Ventilasi", "Vent Filter")),
		("✓ " if has_st else ("🔒 " if tools <= 0 else "🛡️ ")) + (GameState.L("Kunci Palka", "Hatch Lock") if GameState.current_chapter >= 3 else GameState.L("Palang Baja", "Steel Lockbar")),
		("✓ " if has_sol else ("🔒 " if tools <= 0 else ("⚙️ " if GameState.current_chapter == 3 else "☀️ "))) + (GameState.L("Dinamo Pipa", "Pipe Dynamo") if GameState.current_chapter == 3 else GameState.L("Panel Surya", "Solar Panel"))
	]

	for i in range(4):
		var b: Button = slot_btns[i]
		b.text = str(slot_labels[i])
		var active: bool = (str(slot_ids[i]) == selected_recipe)
		var st := _make_style(
			Color(0.14, 0.32, 0.22, 0.98) if active else Color(0.14, 0.15, 0.18, 0.92),
			Color(0.45, 0.96, 0.62, 1.0) if active else Color(0.38, 0.42, 0.48, 0.85),
			6
		)
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", st)
		b.add_theme_stylebox_override("pressed", st)

	if btn_tab_page != null:
		btn_tab_page.text = GameState.L("ALAT 2/2 ▶", "GEAR 2/2 ▶") if tab_page == 0 else GameState.L("◀ ALAT 1/2", "◀ GEAR 1/2")
		var pst := _make_style(Color(0.20, 0.18, 0.28, 0.96), Color(0.75, 0.62, 0.98, 0.92), 6)
		btn_tab_page.add_theme_stylebox_override("normal", pst)
		btn_tab_page.add_theme_stylebox_override("hover", pst)

	_update_step_instruction()

func _select_recipe(rec_id: String) -> void:
	selected_recipe = rec_id
	dragging_part_idx = -1
	selected_part_idx = -1
	dragging_wire_idx = -1
	selected_wire_idx = -1
	parts.clear()
	wires.clear()
	bolts.clear()
	complete_anim_t = 0.0
	lock_flash_t = 0.0
	SynthAudio.play(sfx_player, "light_click", GameState.sfx_volume * 0.7)

	var is_already_done: bool = false
	if rec_id == "radio":
		is_already_done = bool(GameState.inventory.get("has_radio", false))
		var rparts: int = 3 if is_already_done else int(GameState.inventory.get("radio_parts", 0))
		if is_already_done:
			stage_mode = "done"
		elif rparts <= 0:
			stage_mode = "locked"
		else:
			stage_mode = "parts"
	else:
		is_already_done = bool(GameState.crafted_upgrades.get(rec_id, false))
		var has_tool: bool = int(GameState.inventory.get("toolkit", 0)) >= 1
		if is_already_done:
			stage_mode = "done"
		elif not has_tool:
			stage_mode = "locked"
		else:
			stage_mode = "parts"

	_setup_blueprint_pieces(rec_id, stage_mode == "done")
	if stage_mode == "parts":
		_check_all_parts_placed()
	refresh_labels()
	queue_redraw()

func _setup_blueprint_pieces(rec_id: String, pre_placed: bool) -> void:
	if rec_id == "radio":
		var rparts: int = 3 if pre_placed else int(GameState.inventory.get("radio_parts", 0))
		var defs := [
			{"name": GameState.L("1. Casing & Speaker", "1. Radio Chassis"), "slot": Vector2(780.0, 354.0), "size": Vector2(260.0, 152.0), "col": Color(0.24, 0.34, 0.27, 1.0), "tray": Vector2(272.0, 244.0)},
			{"name": GameState.L("2. PCB Tuner", "2. PCB Tuner"), "slot": Vector2(716.0, 344.0), "size": Vector2(124.0, 76.0), "col": Color(0.14, 0.52, 0.30, 1.0), "tray": Vector2(272.0, 358.0)},
			{"name": GameState.L("3. Antena & Bat", "3. Ant & Batt"), "slot": Vector2(878.0, 268.0), "size": Vector2(106.0, 118.0), "col": Color(0.84, 0.66, 0.22, 1.0), "tray": Vector2(272.0, 472.0)}
		]
		for idx in range(defs.size()):
			var d: Dictionary = defs[idx]
			var is_owned: bool = pre_placed or (idx < rparts)
			var is_placed: bool = pre_placed or (is_owned and radio_placed_memory[idx])
			parts.append({
				"idx": idx,
				"name": d["name"],
				"slot": d["slot"],
				"size": d["size"],
				"col": d["col"],
				"home": d["tray"],
				"pos": d["slot"] if is_placed else d["tray"],
				"placed": is_placed,
				"owned": is_owned
			})
		wires = [
			{"label": "+12V", "col": Color(0.96, 0.26, 0.26, 1.0), "from": Vector2(540.0, 474.0), "to": Vector2(1025.0, 474.0), "connected": pre_placed},
			{"label": "ANT", "col": Color(0.32, 0.75, 1.0, 1.0), "from": Vector2(540.0, 504.0), "to": Vector2(1025.0, 504.0), "connected": pre_placed},
			{"label": "SPK", "col": Color(0.98, 0.84, 0.24, 1.0), "from": Vector2(540.0, 534.0), "to": Vector2(1025.0, 534.0), "connected": pre_placed}
		]
	elif rec_id == "rain_catcher":
		var owned_t: bool = pre_placed or (int(GameState.inventory.get("toolkit", 0)) >= 1)
		_populate_3part_recipe([
			{"name": GameState.L("1. Corong Botol", "1. Bottle Funnel"), "slot": Vector2(795.0, 240.0), "size": Vector2(184.0, 78.0), "col": Color(0.32, 0.68, 0.92, 1.0), "tray": Vector2(272.0, 244.0)},
			{"name": GameState.L("2. Filter Kain", "2. Cloth Filter"), "slot": Vector2(795.0, 326.0), "size": Vector2(128.0, 68.0), "col": Color(0.76, 0.82, 0.86, 1.0), "tray": Vector2(272.0, 358.0)},
			{"name": GameState.L("3. Tampung & Klem", "3. Jar & Clamp"), "slot": Vector2(795.0, 442.0), "size": Vector2(168.0, 118.0), "col": Color(0.22, 0.50, 0.72, 1.0), "tray": Vector2(272.0, 472.0)}
		], [Vector2(725.0, 248.0), Vector2(865.0, 248.0), Vector2(795.0, 412.0)], pre_placed, owned_t)
	elif rec_id == "tin_alarm":
		var owned_t: bool = pre_placed or (int(GameState.inventory.get("toolkit", 0)) >= 1)
		_populate_3part_recipe([
			{"name": GameState.L("1. Pasak / Kait", "1. Peg / Hook") if GameState.current_chapter == 4 else GameState.L("1. Kait Kusen", "1. Door Hook"), "slot": Vector2(795.0, 234.0), "size": Vector2(184.0, 56.0), "col": Color(0.55, 0.42, 0.26, 1.0), "tray": Vector2(272.0, 244.0)},
			{"name": GameState.L("2. Kawat Pemicu", "2. Tripwire"), "slot": Vector2(795.0, 316.0), "size": Vector2(220.0, 54.0), "col": Color(0.74, 0.78, 0.82, 1.0), "tray": Vector2(272.0, 358.0)},
			{"name": GameState.L("3. Kaleng Alarm", "3. Tin Cans"), "slot": Vector2(795.0, 428.0), "size": Vector2(196.0, 114.0), "col": Color(0.78, 0.52, 0.28, 1.0), "tray": Vector2(272.0, 472.0)}
		], [Vector2(720.0, 234.0), Vector2(870.0, 234.0), Vector2(795.0, 316.0)], pre_placed, owned_t)
	elif rec_id == "pipe_reinforced":
		var owned_t: bool = pre_placed or (int(GameState.inventory.get("toolkit", 0)) >= 1)
		_populate_3part_recipe([
			{"name": GameState.L("1. Inti Pipa Besi", "1. Iron Pipe"), "slot": Vector2(795.0, 350.0), "size": Vector2(360.0, 52.0), "col": Color(0.48, 0.54, 0.62, 1.0), "tray": Vector2(272.0, 244.0)},
			{"name": GameState.L("2. Selongsong Baja", "2. Steel Sleeve"), "slot": Vector2(905.0, 350.0), "size": Vector2(150.0, 82.0), "col": Color(0.66, 0.74, 0.84, 1.0), "tray": Vector2(272.0, 358.0)},
			{"name": GameState.L("3. Grip Karet", "3. Rubber Grip"), "slot": Vector2(655.0, 350.0), "size": Vector2(126.0, 68.0), "col": Color(0.72, 0.18, 0.18, 1.0), "tray": Vector2(272.0, 472.0)}
		], [Vector2(848.0, 350.0), Vector2(905.0, 350.0), Vector2(958.0, 350.0)], pre_placed, owned_t)
	elif rec_id == "rat_trap":
		var owned_t: bool = pre_placed or (int(GameState.inventory.get("toolkit", 0)) >= 1)
		_populate_3part_recipe([
			{"name": GameState.L("1. Papan Dasar", "1. Base Plate"), "slot": Vector2(795.0, 390.0), "size": Vector2(250.0, 62.0), "col": Color(0.48, 0.34, 0.20, 1.0), "tray": Vector2(272.0, 244.0)},
			{"name": GameState.L("2. Pegas Penjepit", "2. Snap Spring"), "slot": Vector2(795.0, 326.0), "size": Vector2(170.0, 66.0), "col": Color(0.72, 0.76, 0.82, 1.0), "tray": Vector2(272.0, 358.0)},
			{"name": GameState.L("3. Pelat Umpan", "3. Bait Trigger"), "slot": Vector2(795.0, 260.0), "size": Vector2(130.0, 56.0), "col": Color(0.92, 0.76, 0.26, 1.0), "tray": Vector2(272.0, 472.0)}
		], [Vector2(725.0, 390.0), Vector2(865.0, 390.0), Vector2(795.0, 326.0)], pre_placed, owned_t)
	elif rec_id == "vent_filter":
		var owned_t: bool = pre_placed or (int(GameState.inventory.get("toolkit", 0)) >= 1)
		_populate_3part_recipe([
			{"name": GameState.L("1. Kisi Ventilasi", "1. Vent Frame"), "slot": Vector2(795.0, 344.0), "size": Vector2(240.0, 140.0), "col": Color(0.38, 0.44, 0.50, 1.0), "tray": Vector2(272.0, 244.0)},
			{"name": GameState.L("2. Saringan Arang", "2. Carbon Mesh"), "slot": Vector2(795.0, 344.0), "size": Vector2(180.0, 96.0), "col": Color(0.18, 0.20, 0.24, 1.0), "tray": Vector2(272.0, 358.0)},
			{"name": GameState.L("3. Kipas Mini", "3. Mini Fan"), "slot": Vector2(795.0, 244.0), "size": Vector2(124.0, 64.0), "col": Color(0.34, 0.72, 0.86, 1.0), "tray": Vector2(272.0, 472.0)}
		], [Vector2(695.0, 290.0), Vector2(895.0, 290.0), Vector2(795.0, 400.0)], pre_placed, owned_t)
	elif rec_id == "steel_barricade":
		var owned_t: bool = pre_placed or (int(GameState.inventory.get("toolkit", 0)) >= 1)
		_populate_3part_recipe([
			{"name": GameState.L("1. Palang Baja", "1. Steel Beam"), "slot": Vector2(795.0, 348.0), "size": Vector2(340.0, 54.0), "col": Color(0.45, 0.52, 0.62, 1.0), "tray": Vector2(272.0, 244.0)},
			{"name": GameState.L("2. Braket Kiri", "2. Left Bracket"), "slot": Vector2(640.0, 348.0), "size": Vector2(96.0, 96.0), "col": Color(0.62, 0.68, 0.76, 1.0), "tray": Vector2(272.0, 358.0)},
			{"name": GameState.L("3. Braket Kanan", "3. Right Bracket"), "slot": Vector2(950.0, 348.0), "size": Vector2(96.0, 96.0), "col": Color(0.62, 0.68, 0.76, 1.0), "tray": Vector2(272.0, 472.0)}
		], [Vector2(640.0, 348.0), Vector2(795.0, 348.0), Vector2(950.0, 348.0)], pre_placed, owned_t)
	else:
		var owned_t: bool = pre_placed or (int(GameState.inventory.get("toolkit", 0)) >= 1)
		var solar_part1: String = GameState.L("1. Turbin Pipa", "1. Pipe Turbine") if GameState.current_chapter == 3 else GameState.L("1. Sel Surya", "1. Solar Cells")
		_populate_3part_recipe([
			{"name": solar_part1, "slot": Vector2(795.0, 286.0), "size": Vector2(250.0, 112.0), "col": Color(0.14, 0.34, 0.66, 1.0), "tray": Vector2(272.0, 244.0)},
			{"name": GameState.L("2. Regulator Daya", "2. Regulator"), "slot": Vector2(795.0, 382.0), "size": Vector2(146.0, 62.0), "col": Color(0.24, 0.56, 0.34, 1.0), "tray": Vector2(272.0, 358.0)},
			{"name": GameState.L("3. Kabel & Klip", "3. Clips"), "slot": Vector2(795.0, 456.0), "size": Vector2(170.0, 58.0), "col": Color(0.88, 0.64, 0.22, 1.0), "tray": Vector2(272.0, 472.0)}
		], [Vector2(720.0, 382.0), Vector2(870.0, 382.0), Vector2(795.0, 456.0)], pre_placed, owned_t)

func _populate_3part_recipe(defs: Array, bolt_pts: Array, pre_placed: bool, owned_flag: bool) -> void:
	for idx in range(defs.size()):
		var d: Dictionary = defs[idx]
		parts.append({
			"idx": idx,
			"name": d["name"],
			"slot": d["slot"],
			"size": d["size"],
			"col": d["col"],
			"home": d["tray"],
			"pos": d["slot"] if pre_placed else d["tray"],
			"placed": pre_placed,
			"owned": owned_flag
		})
	for bp in bolt_pts:
		bolts.append({"pos": bp, "tight": pre_placed})

func _get_part_visual_rect(idx: int) -> Rect2:
	var p: Dictionary = parts[idx]
	var ppos: Vector2 = p["pos"]
	var raw_sz: Vector2 = p["size"]
	var draw_sz: Vector2 = raw_sz if dragging_part_idx == idx else Vector2(252.0, 100.0)
	return Rect2(ppos - draw_sz * 0.5, draw_sz)

func _trigger_locked_feedback() -> void:
	lock_flash_t = 0.55
	SynthAudio.play(sfx_player, "hammer_miss", GameState.sfx_volume * 0.8)
	_update_step_instruction()
	step_lbl.add_theme_color_override("font_color", Color(1.0, 0.45, 0.42, 1.0))
	queue_redraw()

func _update_step_instruction() -> void:
	if step_lbl == null:
		return
	step_lbl.add_theme_color_override("font_color", Color(0.94, 0.92, 0.84, 1.0))
	match stage_mode:
		"done":
			step_lbl.text = GameState.L(
				"✓ SUDAH TERPASANG DI %s! Pilih tab cetak biru lain di atas untuk merakit peralatan lainnya.",
				"✓ ALREADY BUILT AT %s! Select another blueprint tab above to craft more survival gear."
			) % GameState.get_home_name().to_upper()
		"locked":
			step_lbl.add_theme_color_override("font_color", Color(1.0, 0.72, 0.42, 1.0))
			if selected_recipe == "radio":
				step_lbl.text = GameState.L(
					"🔒 BELUM ADA MODUL RADIO (0/3) — Geledah %s atau %s untuk menemukan kepingan radio!",
					"🔒 NO RADIO MODULES YET (0/3) — Scavenge %s or %s to find radio modules!"
				) % [GameState.get_slot_name("403"), GameState.get_slot_name("corridor")]
			else:
				step_lbl.text = GameState.L(
					"🔒 TERKUNCI (PERKAKAS x0) — Kamu butuh 1 Kotak Perkakas untuk merakit instalasi ini! Geledah sektor luar dulu.",
					"🔒 LOCKED (TOOLKITS x0) — You need 1 Toolkit to assemble this upgrade! Scavenge outside sectors first."
				)
		"parts":
			if selected_recipe == "radio" and int(GameState.inventory.get("radio_parts", 0)) < 3:
				var have_rp: int = int(GameState.inventory.get("radio_parts", 0))
				var placed_cnt: int = 0
				for p in parts:
					if bool(p["placed"]):
						placed_cnt += 1
				if placed_cnt >= have_rp:
					step_lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.38, 1.0))
					step_lbl.text = GameState.L(
						"📻 %d/%d MODUL TERPASANG DI CETAK BIRU! Cari %d modul radio lagi di %s / %s untuk menyelesaikan radio!",
						"📻 %d/%d MODULES MOUNTED ON BLUEPRINT! Find %d more radio module(s) in %s / %s to finish!"
					) % [placed_cnt, have_rp, 3 - have_rp, GameState.get_slot_name("403"), GameState.get_slot_name("corridor")]
				else:
					step_lbl.text = GameState.L(
						"🔧 SUSUN MODUL RADIO (%d/3 ditemukan): Seret (atau Klik modul lalu Klik kotak Cetak Biru) untuk memasang modul yang sudah kamu punya!",
						"🔧 MOUNT RADIO MODULES (%d/3 found): Drag (or Click module then Click Blueprint box) to mount the modules you already found!"
					) % have_rp
			else:
				step_lbl.text = GameState.L(
					"🔧 TAHAP 1/2 (SUSUN KOMPONEN): Seret kepingan dari Baki Kiri ke Cetak Biru Kanan (atau Klik komponen lalu Klik kotak targetnya)!",
					"🔧 STEP 1/2 (MOUNT PARTS): Drag each part from the Left Tray onto the Right Blueprint (or Click a part then Click its target slot)!"
				)
		"wires":
			step_lbl.text = GameState.L(
				"⚡ TAHAP 2/2 (SAMBUNG 3 KABEL): Tarik (atau Klik) terminal kiri (+12V Merah, ANT Biru, SPK Kuning) ke terminal warna sama di kanan!",
				"⚡ STEP 2/2 (CONNECT 3 WIRES): Drag (or Click) each left terminal (+12V Red, ANT Blue, SPK Yellow) to its matching right terminal!"
			)
		"bolts":
			step_lbl.text = GameState.L(
				"🔩 TAHAP 2/2 (KENCANGKAN 3 BAUT): Klik langsung ketiga titik baut kuning pada rakitan untuk menguncinya rapat!",
				"🔩 STEP 2/2 (TIGHTEN 3 BOLTS): Click all three yellow bolt heads on the blueprint assembly to lock it tight!"
			)
		"complete_anim":
			step_lbl.add_theme_color_override("font_color", Color(0.45, 0.98, 0.65, 1.0))
			step_lbl.text = GameState.L(
				"✨ PERAKITAN SELESAI & BERFUNGSI SEMPURNA! Peralatan siap digunakan di %s!",
				"✨ ASSEMBLY COMPLETE & TESTED! Equipment is now active at %s!"
			) % GameState.get_home_name()

func _snap_part_into_slot(idx: int) -> void:
	var p: Dictionary = parts[idx]
	var slot_pos: Vector2 = p["slot"]
	p["pos"] = slot_pos
	p["placed"] = true
	if selected_recipe == "radio" and idx >= 0 and idx < radio_placed_memory.size():
		radio_placed_memory[idx] = true
	selected_part_idx = -1
	dragging_part_idx = -1
	_spawn_sparks(slot_pos, Color(0.45, 0.98, 0.65, 1.0))
	SynthAudio.play(sfx_player, "snap_part", GameState.sfx_volume)
	_check_all_parts_placed()
	_update_step_instruction()
	queue_redraw()

func _spawn_sparks(pt: Vector2, col: Color) -> void:
	for _i in range(10):
		var a: float = randf() * TAU
		var s: float = randf_range(40.0, 140.0)
		sparks.append({"pos": pt, "vel": Vector2(cos(a), sin(a)) * s, "t": 0.35, "col": col})

func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			if stage_mode == "locked":
				if TRAY_RECT.has_point(mb.position) or BP_RECT.has_point(mb.position):
					_trigger_locked_feedback()
				return

			if stage_mode == "parts":
				# 1. Jika ada part yang sudah dipilih lewat klik, cek apakah pemain mengklik kotak slot targetnya!
				if selected_part_idx >= 0 and selected_part_idx < parts.size():
					var sp_sel: Dictionary = parts[selected_part_idx]
					if not bool(sp_sel["placed"]) and bool(sp_sel["owned"]):
						var s_rect := Rect2((sp_sel["slot"] as Vector2) - (sp_sel["size"] as Vector2) * 0.5, sp_sel["size"] as Vector2).grow(24.0)
						if s_rect.has_point(mb.position):
							_snap_part_into_slot(selected_part_idx)
							return

				# 2. Cek apakah pemain menekan salah satu part di Baki Komponen
				for i in range(parts.size() - 1, -1, -1):
					var p: Dictionary = parts[i]
					if bool(p["placed"]):
						continue
					var prect := _get_part_visual_rect(i).grow(10.0)
					if prect.has_point(mb.position):
						if not bool(p["owned"]):
							_trigger_locked_feedback()
							return
						dragging_part_idx = i
						selected_part_idx = i
						drag_start_mouse = mb.position
						drag_offset = (p["pos"] as Vector2) - mb.position
						SynthAudio.play(sfx_player, "light_click", GameState.sfx_volume * 0.7)
						queue_redraw()
						return

			elif stage_mode == "wires":
				if selected_wire_idx >= 0 and selected_wire_idx < wires.size():
					var sw: Dictionary = wires[selected_wire_idx]
					if not bool(sw["connected"]) and mb.position.distance_to(sw["to"] as Vector2) <= 38.0:
						sw["connected"] = true
						selected_wire_idx = -1
						_spawn_sparks(sw["to"] as Vector2, sw["col"] as Color)
						SynthAudio.play(sfx_player, "wire_spark", GameState.sfx_volume)
						_check_wires_all_connected()
						queue_redraw()
						return
				for i in range(wires.size()):
					var w: Dictionary = wires[i]
					if not bool(w["connected"]) and mb.position.distance_to(w["from"] as Vector2) <= 30.0:
						dragging_wire_idx = i
						selected_wire_idx = i
						wire_mouse_pos = mb.position
						SynthAudio.play(sfx_player, "light_click", GameState.sfx_volume * 0.7)
						queue_redraw()
						break

			elif stage_mode == "bolts":
				for i in range(bolts.size()):
					var b: Dictionary = bolts[i]
					if not bool(b["tight"]) and mb.position.distance_to(b["pos"] as Vector2) <= 34.0:
						b["tight"] = true
						_spawn_sparks(b["pos"] as Vector2, Color(1.0, 0.88, 0.32, 1.0))
						SynthAudio.play(sfx_player, "snap_part", GameState.sfx_volume)
						_check_bolts_all_tight()
						queue_redraw()
						break
		else:
			if dragging_part_idx >= 0:
				var idx_p: int = dragging_part_idx
				var p: Dictionary = parts[idx_p]
				var slot_pos: Vector2 = p["slot"]
				var slot_rect := Rect2(slot_pos - (p["size"] as Vector2) * 0.5, p["size"] as Vector2).grow(34.0)
				if (p["pos"] as Vector2).distance_to(slot_pos) <= 95.0 or slot_rect.has_point(p["pos"] as Vector2):
					_snap_part_into_slot(idx_p)
					return
				else:
					p["pos"] = p["home"]
					# Jika hanya klik singkat (< 8px), pertahankan selected_part_idx agar bisa klik-pasang ke blueprint!
					if mb.position.distance_to(drag_start_mouse) > 10.0:
						SynthAudio.play(sfx_player, "hammer_miss", GameState.sfx_volume * 0.55)
				dragging_part_idx = -1
				queue_redraw()
			elif dragging_wire_idx >= 0:
				var w: Dictionary = wires[dragging_wire_idx]
				if mb.position.distance_to(w["to"] as Vector2) <= 40.0:
					w["connected"] = true
					selected_wire_idx = -1
					_spawn_sparks(w["to"] as Vector2, w["col"] as Color)
					SynthAudio.play(sfx_player, "wire_spark", GameState.sfx_volume)
					_check_wires_all_connected()
				dragging_wire_idx = -1
				queue_redraw()

	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if dragging_part_idx >= 0:
			parts[dragging_part_idx]["pos"] = mm.position + drag_offset
			queue_redraw()
		elif dragging_wire_idx >= 0:
			wire_mouse_pos = mm.position
			queue_redraw()

func _check_all_parts_placed() -> void:
	for p in parts:
		if not bool(p["placed"]):
			return
	stage_mode = "wires" if selected_recipe == "radio" else "bolts"
	_update_step_instruction()

func _check_wires_all_connected() -> void:
	for w in wires:
		if not bool(w["connected"]):
			return
	_finalize_craft()

func _check_bolts_all_tight() -> void:
	for b in bolts:
		if not bool(b["tight"]):
			return
	_finalize_craft()

func _finalize_craft() -> void:
	stage_mode = "complete_anim"
	complete_anim_t = 0.0
	crafted_any_session = true
	if selected_recipe == "radio":
		GameState.craft_radio_from_parts()
	else:
		GameState.craft_room_upgrade(selected_recipe)
	SynthAudio.play(sfx_player, "powerup_8bit", GameState.sfx_volume)
	refresh_labels()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo:
			if k.keycode == KEY_ESCAPE:
				_on_close_pressed()
			get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not visible:
		return
	var dirty: bool = false
	if lock_flash_t > 0.0:
		lock_flash_t = maxf(0.0, lock_flash_t - delta)
		dirty = true
	for i in range(sparks.size() - 1, -1, -1):
		var sp: Dictionary = sparks[i]
		sp["t"] = float(sp["t"]) - delta
		sp["pos"] = (sp["pos"] as Vector2) + (sp["vel"] as Vector2) * delta
		dirty = true
		if float(sp["t"]) <= 0.0:
			sparks.remove_at(i)
	if stage_mode == "complete_anim":
		complete_anim_t += delta
		dirty = true
		if complete_anim_t >= 1.35:
			stage_mode = "done"
			_update_step_instruction()
	if dirty:
		queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0.0, 0.0, 1280.0, 720.0), Color(0.01, 0.01, 0.02, 0.90), true)
	var shake_x: float = sin(lock_flash_t * 48.0) * 6.0 if lock_flash_t > 0.0 else 0.0
	var ch_c: int = clampi(GameState.current_chapter, 1, 5)
	var card_bgs: Array[Color] = [Color(0.11, 0.10, 0.09, 0.98), Color(0.11, 0.10, 0.09, 0.98), Color(0.09, 0.11, 0.15, 0.98), Color(0.09, 0.13, 0.10, 0.98), Color(0.10, 0.12, 0.16, 0.98), Color(0.14, 0.10, 0.11, 0.98)]
	var card_rims: Array[Color] = [Color(0.68, 0.48, 0.22, 0.95), Color(0.68, 0.48, 0.22, 0.95), Color(0.38, 0.62, 0.92, 0.95), Color(0.36, 0.76, 0.48, 0.95), Color(0.55, 0.78, 0.98, 0.95), Color(0.92, 0.36, 0.32, 0.95)]
	draw_rect(CARD_RECT, card_bgs[ch_c], true)
	draw_rect(CARD_RECT, Color(0.98, 0.32, 0.30, 0.98) if lock_flash_t > 0.0 else card_rims[ch_c], false, 3.0)

	# Baki Komponen Kiri
	var tr_shk := Rect2(TRAY_RECT.position + Vector2(shake_x, 0.0), TRAY_RECT.size)
	draw_rect(tr_shk, card_bgs[ch_c].lightened(0.05), true)
	draw_rect(tr_shk, Color(0.98, 0.35, 0.32, 1.0) if lock_flash_t > 0.0 else card_rims[ch_c].darkened(0.25), false, 2.0)

	# Kertas Cetak Biru (Blueprint) Kanan dengan Grid Teknis Biru
	draw_rect(BP_RECT, Color(0.07, 0.18, 0.30, 1.0), true)
	for gx in range(int(BP_RECT.position.x) + 28, int(BP_RECT.end.x), 28):
		draw_line(Vector2(float(gx), BP_RECT.position.y), Vector2(float(gx), BP_RECT.end.y), Color(0.22, 0.48, 0.72, 0.22), 1.0)
	for gy in range(int(BP_RECT.position.y) + 28, int(BP_RECT.end.y), 28):
		draw_line(Vector2(BP_RECT.position.x, float(gy)), Vector2(BP_RECT.end.x, float(gy)), Color(0.22, 0.48, 0.72, 0.22), 1.0)
	draw_rect(BP_RECT, Color(0.38, 0.72, 0.96, 0.90), false, 2.0)

	var fnt: Font = ThemeDB.fallback_font
	if fnt != null:
		draw_string(fnt, tr_shk.position + Vector2(12.0, 26.0), GameState.L("📦 BAKI KOMPONEN", "📦 PARTS TRAY"), HORIZONTAL_ALIGNMENT_CENTER, tr_shk.size.x - 24.0, 15, Color(0.96, 0.84, 0.46, 1.0))
		draw_string(fnt, BP_RECT.position + Vector2(16.0, 26.0), GameState.L("📐 CETAK BIRU — ", "📐 BLUEPRINT — ") + _get_recipe_display_title(selected_recipe), HORIZONTAL_ALIGNMENT_LEFT, BP_RECT.size.x - 32.0, 15, Color(0.68, 0.90, 1.0, 1.0))

	# 1. Siluet Blueprint (Cetak Biru) & Komponen yang Sudah Terpasang
	for i in range(parts.size()):
		var p: Dictionary = parts[i]
		var s_pos: Vector2 = p["slot"]
		var s_sz: Vector2 = p["size"]
		var s_rect := Rect2(s_pos - s_sz * 0.5, s_sz)
		var placed: bool = bool(p["placed"])
		var is_sel_target: bool = (selected_part_idx == i and not placed)
		if placed:
			_draw_part_artwork(selected_recipe, i, s_rect, false, true, stage_mode in ["complete_anim", "done"])
		else:
			_draw_part_artwork(selected_recipe, i, s_rect, true, false, false)
			var b_col := Color(1.0, 0.92, 0.36, 1.0) if is_sel_target else Color(0.50, 0.82, 1.0, 0.65)
			draw_rect(s_rect, b_col, false, 2.5 if is_sel_target else 1.5)
			if fnt != null:
				var slot_lbl: String = (GameState.L("▶ PASANG: ", "▶ MOUNT: ") if is_sel_target else "") + str(p["name"])
				draw_string(fnt, Vector2(s_rect.position.x + 4.0, s_rect.end.y - 6.0), slot_lbl, HORIZONTAL_ALIGNMENT_CENTER, s_rect.size.x - 8.0, 11, Color(1.0, 0.96, 0.72, 0.98) if is_sel_target else Color(0.75, 0.92, 1.0, 0.82))

	# Efek sinyal radio menyala saat Radio selesai dirakit!
	if selected_recipe == "radio" and (stage_mode in ["complete_anim", "done"]):
		var ant_tip := Vector2(896.0, 194.0)
		for w_i in range(3):
			var r_wave: float = 14.0 + float(w_i) * 11.0
			draw_arc(ant_tip, r_wave, -PI * 0.78, -PI * 0.22, 16, Color(0.38, 0.96, 0.72, 0.85 - float(w_i) * 0.22), 2.5)

	# 2. Kepingan di Baki Kiri (Mini Ilustrasi + Label Rapi) & Kepingan yang Sedang Diseret
	for i in range(parts.size()):
		var p: Dictionary = parts[i]
		if bool(p["placed"]):
			continue
		var pr := _get_part_visual_rect(i)
		if dragging_part_idx != i:
			pr.position.x += shake_x
		var is_owned: bool = bool(p["owned"])
		var is_sel: bool = (selected_part_idx == i)
		if dragging_part_idx == i:
			_draw_part_artwork(selected_recipe, i, pr, false, true, false)
			draw_rect(pr, Color(0.45, 1.0, 0.68, 0.92), false, 2.5)
			continue

		var card_bg := Color(0.18, 0.20, 0.22, 0.96) if is_owned else Color(0.13, 0.12, 0.14, 0.92)
		draw_rect(pr, card_bg, true)
		var border_c := Color(0.42, 1.0, 0.64, 1.0) if is_sel else (Color(0.95, 0.84, 0.45, 0.92) if is_owned else Color(0.62, 0.28, 0.28, 0.85))
		draw_rect(pr, border_c, false, 3.0 if is_sel else 2.0)

		var art_box := Rect2(pr.position.x + 18.0, pr.position.y + 6.0, pr.size.x - 36.0, 52.0)
		_draw_part_artwork(selected_recipe, i, art_box, false, is_owned, false)
		if not is_owned:
			draw_rect(art_box, Color(0.06, 0.06, 0.08, 0.52), true)

		if fnt != null:
			if is_owned:
				draw_string(fnt, Vector2(pr.position.x + 8.0, pr.position.y + 76.0), str(p["name"]), HORIZONTAL_ALIGNMENT_CENTER, pr.size.x - 16.0, 12, Color(1.0, 0.98, 0.92, 1.0))
				draw_string(fnt, Vector2(pr.position.x + 8.0, pr.position.y + 92.0), GameState.L("⇄ Seret / Klik Pasang", "⇄ Drag / Click to Mount"), HORIZONTAL_ALIGNMENT_CENTER, pr.size.x - 16.0, 11, Color(0.68, 0.96, 0.76, 0.92))
			else:
				draw_string(fnt, Vector2(pr.position.x + 8.0, pr.position.y + 76.0), "🔒 " + str(p["name"]), HORIZONTAL_ALIGNMENT_CENTER, pr.size.x - 16.0, 12, Color(0.80, 0.70, 0.70, 0.90))
				var miss_txt: String = GameState.L("Belum Ditemukan", "Not Found Yet") if selected_recipe == "radio" else GameState.L("Butuh 1 Perkakas", "Needs 1 Toolkit")
				draw_string(fnt, Vector2(pr.position.x + 8.0, pr.position.y + 92.0), miss_txt, HORIZONTAL_ALIGNMENT_CENTER, pr.size.x - 16.0, 11, Color(0.98, 0.48, 0.45, 0.95))

	# 3. Tahap Kabel Radio (+12V, ANT, SPK)
	if selected_recipe == "radio" and (stage_mode in ["wires", "complete_anim", "done"]):
		for i in range(wires.size()):
			var w: Dictionary = wires[i]
			var fp: Vector2 = w["from"]
			var tp: Vector2 = w["to"]
			var wc: Color = w["col"]
			draw_circle(fp, 13.0, wc)
			if selected_wire_idx == i and not bool(w["connected"]):
				draw_circle(fp, 17.0, Color(1, 1, 1, 0.95), false, 2.5)
				draw_circle(tp, 17.0, Color(1, 1, 1, 0.95), false, 2.5)
			draw_circle(tp, 13.0, wc if bool(w["connected"]) else wc.darkened(0.45))
			draw_circle(tp, 13.0, Color(1, 1, 1, 0.85), false, 2.0)
			if fnt != null:
				draw_string(fnt, fp + Vector2(-52.0, 5.0), str(w["label"]), HORIZONTAL_ALIGNMENT_RIGHT, 36.0, 13, wc)
				draw_string(fnt, tp + Vector2(18.0, 5.0), str(w["label"]), HORIZONTAL_ALIGNMENT_LEFT, 48.0, 13, wc)
			if bool(w["connected"]):
				draw_line(fp, tp, wc, 5.0)
			elif dragging_wire_idx == i:
				draw_line(fp, wire_mouse_pos, wc, 4.0)

	# 4. Tahap Pengencangan Baut Instalasi
	if selected_recipe != "radio" and (stage_mode in ["bolts", "complete_anim", "done"]):
		for b in bolts:
			var bp: Vector2 = b["pos"]
			var tight: bool = bool(b["tight"])
			draw_circle(bp, 17.0, Color(0.28, 0.94, 0.56, 1.0) if tight else Color(0.98, 0.80, 0.20, 1.0))
			draw_circle(bp, 17.0, Color(0.08, 0.08, 0.10, 1.0), false, 2.5)
			draw_line(bp + Vector2(-8, 0), bp + Vector2(8, 0), Color(0.10, 0.10, 0.12, 1.0), 3.0)
			if tight:
				draw_line(bp + Vector2(0, -8), bp + Vector2(0, 8), Color(0.10, 0.10, 0.12, 1.0), 3.0)

	if stage_mode == "complete_anim":
		var glow_a: float = 0.28 * sin(minf(1.0, complete_anim_t) * PI)
		draw_rect(BP_RECT, Color(0.38, 1.0, 0.62, glow_a), true)

	for sp in sparks:
		draw_circle(sp["pos"] as Vector2, 3.5, sp["col"] as Color)

func _draw_part_artwork(rec_id: String, idx: int, r: Rect2, ghost: bool, owned: bool, is_complete: bool) -> void:
	match rec_id:
		"radio":
			_draw_radio_part(idx, r, ghost, owned, is_complete)
		"rain_catcher":
			_draw_rain_part(idx, r, ghost, owned)
		"tin_alarm":
			_draw_alarm_part(idx, r, ghost, owned)
		"pipe_reinforced":
			_draw_pipe_part(idx, r, ghost, owned)
		"rat_trap":
			_draw_trap_part(idx, r, ghost, owned)
		"vent_filter":
			_draw_vent_part(idx, r, ghost, owned)
		"steel_barricade":
			_draw_barricade_part(idx, r, ghost, owned)
		_:
			_draw_solar_part(idx, r, ghost, owned)

func _draw_radio_part(idx: int, r: Rect2, ghost: bool, owned: bool, is_complete: bool) -> void:
	var a: float = 0.28 if ghost else (1.0 if owned else 0.42)
	var line_c := Color(0.45, 0.82, 1.0, 0.65) if ghost else Color(0.10, 0.12, 0.12, a)
	if idx == 0:
		# Casing Radio & Speaker Grille
		var body_c := Color(0.22, 0.52, 0.78, 0.24) if ghost else Color(0.24, 0.31, 0.25, a)
		draw_rect(r, body_c, true)
		draw_rect(r, line_c, false, 2.5)
		# Pegangan atas kecil
		var handle_r := Rect2(r.position.x + r.size.x * 0.18, r.position.y - r.size.y * 0.10, r.size.x * 0.44, r.size.y * 0.10)
		draw_rect(handle_r, Color(0.18, 0.20, 0.22, a), true)
		draw_rect(handle_r, line_c, false, 2.0)
		# Ruang PCB kiri (recessed bay)
		var bay_r := Rect2(r.position.x + r.size.x * 0.06, r.position.y + r.size.y * 0.16, r.size.x * 0.46, r.size.y * 0.50)
		draw_rect(bay_r, Color(0.08, 0.12, 0.14, 0.65 * a), true)
		draw_rect(bay_r, Color(0.42, 0.68, 0.84, 0.45 * a), false, 1.5)
		# Speaker bundar kanan
		var spk_c := Vector2(r.position.x + r.size.x * 0.76, r.position.y + r.size.y * 0.48)
		var spk_rad := minf(r.size.x * 0.18, r.size.y * 0.34)
		draw_circle(spk_c, spk_rad, Color(0.12, 0.14, 0.15, a))
		draw_arc(spk_c, spk_rad, 0.0, TAU, 24, Color(0.62, 0.66, 0.62, a), 2.0)
		for row in range(-2, 3):
			var hw := spk_rad * 0.65
			var yy := spk_c.y + float(row) * (spk_rad * 0.26)
			draw_line(Vector2(spk_c.x - hw, yy), Vector2(spk_c.x + hw, yy), Color(0.32, 0.36, 0.34, a), 2.0)
		# 2 Kenop putar di bawah
		draw_circle(Vector2(r.position.x + r.size.x * 0.18, r.position.y + r.size.y * 0.82), minf(10.0, r.size.y * 0.09), Color(0.76, 0.68, 0.45, a))
		draw_circle(Vector2(r.position.x + r.size.x * 0.36, r.position.y + r.size.y * 0.82), minf(10.0, r.size.y * 0.09), Color(0.76, 0.68, 0.45, a))
	elif idx == 1:
		# Sirkuit PCB Tuner
		var pcb_c := Color(0.22, 0.65, 0.45, 0.24) if ghost else Color(0.10, 0.48, 0.26, a)
		draw_rect(r, pcb_c, true)
		draw_rect(r, Color(0.35, 0.88, 0.52, a) if not ghost else line_c, false, 2.0)
		# Jalur tembaga
		draw_line(Vector2(r.position.x + r.size.x * 0.12, r.position.y + r.size.y * 0.30), Vector2(r.position.x + r.size.x * 0.88, r.position.y + r.size.y * 0.30), Color(0.88, 0.72, 0.26, a), 2.0)
		draw_line(Vector2(r.position.x + r.size.x * 0.12, r.position.y + r.size.y * 0.70), Vector2(r.position.x + r.size.x * 0.75, r.position.y + r.size.y * 0.70), Color(0.88, 0.72, 0.26, a), 2.0)
		# Chip IC hitam
		var ic_r := Rect2(r.position + r.size * Vector2(0.34, 0.36), r.size * Vector2(0.32, 0.34))
		draw_rect(ic_r, Color(0.10, 0.11, 0.13, a), true)
		# Skala frekuensi FM & LED
		var dial_r := Rect2(r.position + r.size * Vector2(0.10, 0.10), r.size * Vector2(0.66, 0.16))
		draw_rect(dial_r, Color(0.92, 0.88, 0.72, a), true)
		draw_line(Vector2(dial_r.position.x + dial_r.size.x * 0.55, dial_r.position.y), Vector2(dial_r.position.x + dial_r.size.x * 0.55, dial_r.end.y), Color(0.92, 0.20, 0.18, a), 2.5)
		var led_c := Color(0.28, 1.0, 0.45, a) if is_complete else Color(0.95, 0.28, 0.22, a)
		draw_circle(Vector2(r.position.x + r.size.x * 0.86, r.position.y + r.size.y * 0.20), minf(6.0, r.size.y * 0.08), led_c)
	else:
		# Antena Teleskopik & Baterai D-Cell
		var ant_x := r.position.x + r.size.x * 0.68
		draw_line(Vector2(ant_x, r.end.y - 6.0), Vector2(ant_x, r.position.y + 8.0), Color(0.80, 0.86, 0.92, a), 4.0)
		draw_line(Vector2(ant_x, r.position.y + 8.0), Vector2(ant_x, r.position.y + 2.0), Color(0.92, 0.95, 1.0, a), 2.5)
		draw_circle(Vector2(ant_x, r.position.y + 4.0), 4.5, Color(0.95, 0.28, 0.24, a))
		# Baterai kotak kuning-hitam
		var bat_r := Rect2(r.position.x + r.size.x * 0.12, r.position.y + r.size.y * 0.36, r.size.x * 0.40, r.size.y * 0.54)
		draw_rect(bat_r, Color(0.86, 0.64, 0.16, a), true)
		draw_rect(Rect2(bat_r.position.x, bat_r.position.y + bat_r.size.y * 0.42, bat_r.size.x, bat_r.size.y * 0.58), Color(0.14, 0.14, 0.16, a), true)
		draw_rect(Rect2(bat_r.position.x + bat_r.size.x * 0.28, bat_r.position.y - 5.0, bat_r.size.x * 0.44, 5.0), Color(0.76, 0.78, 0.82, a), true)
		draw_rect(bat_r, line_c, false, 1.8)

func _draw_rain_part(idx: int, r: Rect2, ghost: bool, owned: bool) -> void:
	var a: float = 0.28 if ghost else (1.0 if owned else 0.42)
	var line_c := Color(0.45, 0.82, 1.0, 0.65) if ghost else Color(0.10, 0.14, 0.18, a)
	var is_condenser: bool = (GameState.current_chapter == 3)
	if idx == 0:
		if is_condenser:
			# Koil Kondensor Pipa Basement
			draw_rect(Rect2(r.position.x + 8.0, r.position.y + 10.0, r.size.x - 16.0, r.size.y - 20.0), Color(0.32, 0.40, 0.36, a), true)
			draw_rect(Rect2(r.position.x + 8.0, r.position.y + 10.0, r.size.x - 16.0, r.size.y - 20.0), line_c, false, 2.2)
			draw_circle(r.get_center(), 11.0, Color(0.75, 0.24, 0.20, a))
		else:
			# Corong Penadah Air Hujan
			var pts := PackedVector2Array([
				Vector2(r.position.x + 6.0, r.position.y + 6.0),
				Vector2(r.end.x - 6.0, r.position.y + 6.0),
				Vector2(r.position.x + r.size.x * 0.60, r.end.y - 6.0),
				Vector2(r.position.x + r.size.x * 0.40, r.end.y - 6.0)
			])
			draw_colored_polygon(pts, Color(0.28, 0.62, 0.88, a))
			draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), line_c, 2.2)
			draw_line(pts[0] + Vector2(6, 5), pts[1] + Vector2(-6, 5), Color(0.75, 0.92, 1.0, 0.65 * a), 2.0)
	elif idx == 1:
		# Filter Kain & Selang
		var tube_r := Rect2(r.position.x + r.size.x * 0.28, r.position.y + 4.0, r.size.x * 0.44, r.size.y - 8.0)
		draw_rect(tube_r, Color(0.84, 0.88, 0.92, a), true)
		draw_rect(Rect2(tube_r.position.x, tube_r.position.y + tube_r.size.y * 0.35, tube_r.size.x, tube_r.size.y * 0.30), Color(0.28, 0.32, 0.38, a), true)
		draw_rect(tube_r, line_c, false, 2.0)
	else:
		# Jerigen Penampung + Klem
		var jar_r := Rect2(r.position.x + r.size.x * 0.20, r.position.y + 8.0, r.size.x * 0.60, r.size.y - 12.0)
		draw_rect(jar_r, Color(0.18, 0.46, 0.72, a), true)
		draw_rect(Rect2(jar_r.position.x + 6.0, jar_r.position.y + jar_r.size.y * 0.45, jar_r.size.x - 12.0, jar_r.size.y * 0.48), Color(0.32, 0.76, 0.96, 0.85 * a), true)
		draw_rect(jar_r, line_c, false, 2.2)
		draw_rect(Rect2(jar_r.position.x - 6.0, jar_r.position.y + 8.0, jar_r.size.x + 12.0, 8.0), Color(0.55, 0.58, 0.62, a), true)

func _draw_alarm_part(idx: int, r: Rect2, ghost: bool, owned: bool) -> void:
	var a: float = 0.28 if ghost else (1.0 if owned else 0.42)
	var line_c := Color(0.45, 0.82, 1.0, 0.65) if ghost else Color(0.12, 0.10, 0.08, a)
	if idx == 0:
		# Kait Kusen Pintu
		var bar_r := Rect2(r.position.x + 10.0, r.position.y + r.size.y * 0.32, r.size.x - 20.0, r.size.y * 0.36)
		draw_rect(bar_r, Color(0.52, 0.36, 0.20, a), true)
		draw_rect(bar_r, line_c, false, 2.0)
		draw_circle(Vector2(bar_r.position.x + 18.0, bar_r.position.y + bar_r.size.y * 0.5), 6.0, Color(0.88, 0.72, 0.28, a))
		draw_circle(Vector2(bar_r.end.x - 18.0, bar_r.position.y + bar_r.size.y * 0.5), 6.0, Color(0.88, 0.72, 0.28, a))
	elif idx == 1:
		# Kawat Pemicu
		var ym := r.position.y + r.size.y * 0.5
		draw_line(Vector2(r.position.x + 12.0, ym), Vector2(r.end.x - 12.0, ym), Color(0.84, 0.88, 0.94, a), 3.0)
		draw_circle(Vector2(r.position.x + 14.0, ym), 7.0, Color(0.75, 0.78, 0.82, a))
		draw_circle(Vector2(r.end.x - 14.0, ym), 7.0, Color(0.75, 0.78, 0.82, a))
	else:
		# 3 Kaleng Logam Menggantung
		var w_can := minf(42.0, r.size.x * 0.24)
		var h_can := r.size.y * 0.68
		for c_i in range(3):
			var cx := r.position.x + r.size.x * (0.24 + float(c_i) * 0.26)
			var cy := r.position.y + r.size.y * (0.22 if c_i != 1 else 0.14)
			var can_r := Rect2(cx - w_can * 0.5, cy, w_can, h_can)
			draw_line(Vector2(cx, r.position.y + 4.0), Vector2(cx, cy), Color(0.82, 0.84, 0.86, a), 2.0)
			draw_rect(can_r, Color(0.68, 0.70, 0.74, a), true)
			draw_rect(Rect2(can_r.position.x, can_r.position.y + h_can * 0.25, w_can, h_can * 0.45), Color(0.76, 0.22, 0.18, a), true)
			draw_rect(can_r, line_c, false, 1.8)

func _draw_pipe_part(idx: int, r: Rect2, ghost: bool, owned: bool) -> void:
	var a: float = 0.28 if ghost else (1.0 if owned else 0.42)
	var line_c := Color(0.45, 0.82, 1.0, 0.65) if ghost else Color(0.10, 0.12, 0.14, a)
	if idx == 0:
		# Batang Pipa Besi
		var bar_r := Rect2(r.position.x + 8.0, r.position.y + r.size.y * 0.28, r.size.x - 16.0, r.size.y * 0.44)
		draw_rect(bar_r, Color(0.52, 0.58, 0.66, a), true)
		draw_rect(Rect2(bar_r.position.x, bar_r.position.y + 4.0, bar_r.size.x, bar_r.size.y * 0.25), Color(0.78, 0.84, 0.90, 0.75 * a), true)
		draw_rect(bar_r, line_c, false, 2.2)
	elif idx == 1:
		# Selongsong Baja Penguat (Kanan)
		var slv_r := Rect2(r.position.x + 12.0, r.position.y + r.size.y * 0.16, r.size.x - 24.0, r.size.y * 0.68)
		draw_rect(slv_r, Color(0.66, 0.74, 0.82, a), true)
		draw_rect(slv_r, line_c, false, 2.5)
		for b_i in range(3):
			draw_circle(Vector2(slv_r.position.x + slv_r.size.x * (0.25 + float(b_i) * 0.25), slv_r.position.y + slv_r.size.y * 0.5), 4.5, Color(0.28, 0.30, 0.34, a))
	else:
		# Grip Karet Anti-Selip (Kiri)
		var grp_r := Rect2(r.position.x + 10.0, r.position.y + r.size.y * 0.22, r.size.x - 20.0, r.size.y * 0.56)
		draw_rect(grp_r, Color(0.72, 0.16, 0.16, a), true)
		for s_i in range(5):
			var sx := grp_r.position.x + grp_r.size.x * (0.15 + float(s_i) * 0.17)
			draw_line(Vector2(sx, grp_r.position.y), Vector2(sx, grp_r.end.y), Color(0.14, 0.12, 0.12, a), 3.0)
		draw_rect(grp_r, line_c, false, 2.2)

func _draw_trap_part(idx: int, r: Rect2, ghost: bool, owned: bool) -> void:
	var a: float = 0.28 if ghost else (1.0 if owned else 0.42)
	var line_c := Color(0.45, 0.82, 1.0, 0.65) if ghost else Color(0.12, 0.10, 0.08, a)
	if idx == 0:
		var base_r := Rect2(r.position.x + 8.0, r.position.y + r.size.y * 0.25, r.size.x - 16.0, r.size.y * 0.50)
		draw_rect(base_r, Color(0.52, 0.36, 0.20, a), true)
		draw_rect(base_r, line_c, false, 2.0)
	elif idx == 1:
		draw_arc(r.get_center(), minf(r.size.x, r.size.y) * 0.36, PI, TAU, 16, Color(0.76, 0.80, 0.86, a), 4.0)
		draw_line(Vector2(r.position.x + 14.0, r.end.y - 10.0), Vector2(r.end.x - 14.0, r.end.y - 10.0), Color(0.65, 0.68, 0.72, a), 4.0)
	else:
		var pan_r := Rect2(r.position.x + r.size.x * 0.24, r.position.y + r.size.y * 0.22, r.size.x * 0.52, r.size.y * 0.56)
		draw_rect(pan_r, Color(0.92, 0.76, 0.24, a), true)
		draw_rect(pan_r, line_c, false, 1.8)

func _draw_vent_part(idx: int, r: Rect2, ghost: bool, owned: bool) -> void:
	var a: float = 0.28 if ghost else (1.0 if owned else 0.42)
	var line_c := Color(0.45, 0.82, 1.0, 0.65) if ghost else Color(0.10, 0.12, 0.14, a)
	if idx == 0:
		draw_rect(r, Color(0.36, 0.42, 0.48, a), true)
		draw_rect(r, line_c, false, 2.5)
		for row in range(3):
			var yy := r.position.y + r.size.y * (0.25 + float(row) * 0.25)
			draw_line(Vector2(r.position.x + 10.0, yy), Vector2(r.end.x - 10.0, yy), Color(0.16, 0.18, 0.20, a), 3.0)
	elif idx == 1:
		draw_rect(r, Color(0.16, 0.18, 0.22, a), true)
		draw_rect(r, Color(0.45, 0.52, 0.58, a), false, 2.0)
	else:
		var c := r.get_center()
		var rad := minf(r.size.x, r.size.y) * 0.38
		draw_circle(c, rad, Color(0.26, 0.68, 0.84, a))
		draw_line(c - Vector2(rad * 0.7, 0), c + Vector2(rad * 0.7, 0), Color(0.1, 0.15, 0.2, a), 3.0)
		draw_line(c - Vector2(0, rad * 0.7), c + Vector2(0, rad * 0.7), Color(0.1, 0.15, 0.2, a), 3.0)

func _draw_barricade_part(idx: int, r: Rect2, ghost: bool, owned: bool) -> void:
	var a: float = 0.28 if ghost else (1.0 if owned else 0.42)
	var line_c := Color(0.45, 0.82, 1.0, 0.65) if ghost else Color(0.10, 0.12, 0.14, a)
	if idx == 0:
		var beam_r := Rect2(r.position.x + 8.0, r.position.y + r.size.y * 0.26, r.size.x - 16.0, r.size.y * 0.48)
		draw_rect(beam_r, Color(0.44, 0.52, 0.62, a), true)
		draw_rect(beam_r, line_c, false, 2.5)
	else:
		var br_r := Rect2(r.position.x + r.size.x * 0.26, r.position.y + 8.0, r.size.x * 0.48, r.size.y - 16.0)
		draw_rect(br_r, Color(0.62, 0.68, 0.76, a), true)
		draw_rect(br_r, line_c, false, 2.2)

func _draw_solar_part(idx: int, r: Rect2, ghost: bool, owned: bool) -> void:
	var a: float = 0.28 if ghost else (1.0 if owned else 0.42)
	var line_c := Color(0.45, 0.82, 1.0, 0.65) if ghost else Color(0.10, 0.14, 0.20, a)
	if idx == 0:
		draw_rect(r, Color(0.12, 0.30, 0.62, a), true)
		draw_rect(r, Color(0.75, 0.84, 0.96, a), false, 2.5)
		for gx in range(1, 4):
			var xx := r.position.x + r.size.x * (float(gx) / 4.0)
			draw_line(Vector2(xx, r.position.y), Vector2(xx, r.end.y), Color(0.55, 0.78, 0.96, 0.7 * a), 1.5)
	elif idx == 1:
		draw_rect(r, Color(0.18, 0.50, 0.30, a), true)
		draw_rect(r, line_c, false, 2.0)
		draw_circle(r.get_center(), 6.0, Color(0.32, 0.98, 0.55, a))
	else:
		draw_line(Vector2(r.position.x + 14.0, r.position.y + r.size.y * 0.35), Vector2(r.end.x - 14.0, r.position.y + r.size.y * 0.35), Color(0.92, 0.28, 0.26, a), 4.0)
		draw_line(Vector2(r.position.x + 14.0, r.position.y + r.size.y * 0.68), Vector2(r.end.x - 14.0, r.position.y + r.size.y * 0.68), Color(0.22, 0.22, 0.26, a), 4.0)
