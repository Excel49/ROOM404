extends Control
## ShelfCloseupScene.gd
## Fase 5: Close-Up Lemari Logistik Kamar 404 — Pintu Kayu Berengsel Terbuka, Rak Berdebu Saat Kosong,
## Sistem Jatah Porsi Penuh / Setengah Kaleng, Pembuka Kaleng Tarik + Uap Panas, Teguk Air Optimal, & Perban Luka P3K.

signal shelf_closed(consumed_item: String)
signal open_pest_event_requested

const SynthAudio = preload("res://scripts/interactive/SynthAudio.gd")

const CARD_RECT := Rect2(110.0, 52.0, 1060.0, 616.0)
const CAB_RECT := Rect2(144.0, 132.0, 480.0, 456.0)
const STAGE_RECT := Rect2(652.0, 132.0, 484.0, 456.0)

var sfx_player: AudioStreamPlayer = null

var title_lbl: Label = null
var status_lbl: Label = null
var stage_title_lbl: Label = null
var stage_desc_lbl: Label = null

var btn_tab_food: Button = null
var btn_tab_water: Button = null
var btn_tab_medkit: Button = null
var btn_tab_misc: Button = null
var btn_close: Button = null

var btn_portion_toggle: Button = null
var can_slider: HSlider = null
var btn_hold_drink: Button = null
var btn_misc_action: Button = null

var active_tab: String = "food" # "food" | "water" | "medkit" | "misc"
var last_consumed: String = ""
var door_open_p: float = 0.0
var steam_t: float = 0.0

# State Sup Kaleng
var use_half_portion: bool = false
var can_opened_anim: float = 0.0

# State Minum Air
var is_pouring_water: bool = false
var pour_u: float = 0.0
var glug_cd: float = 0.0

# State Perban P3K
var wound_pts: Array[Dictionary] = []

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
	st.content_margin_left = 10.0
	st.content_margin_right = 10.0
	st.content_margin_top = 5.0
	st.content_margin_bottom = 5.0
	return st

func _build_ui() -> void:
	title_lbl = Label.new()
	title_lbl.position = Vector2(144.0, 62.0)
	title_lbl.size = Vector2(620.0, 42.0)
	title_lbl.clip_text = true
	title_lbl.add_theme_font_size_override("font_size", 22)
	title_lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.30, 1.0))
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title_lbl)

	status_lbl = Label.new()
	status_lbl.position = Vector2(768.0, 68.0)
	status_lbl.size = Vector2(368.0, 32.0)
	status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_lbl.clip_text = true
	status_lbl.add_theme_font_size_override("font_size", 14)
	status_lbl.add_theme_color_override("font_color", Color(0.84, 0.94, 0.86, 1.0))
	status_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(status_lbl)

	# Hotspot klik langsung pada 3 Rak Lemari Kiri
	btn_tab_food = _make_shelf_hotspot(Rect2(CAB_RECT.position.x + 12.0, CAB_RECT.position.y + 16.0, CAB_RECT.size.x - 24.0, 136.0))
	btn_tab_food.pressed.connect(func(): _select_tab("food"))
	btn_tab_water = _make_shelf_hotspot(Rect2(CAB_RECT.position.x + 12.0, CAB_RECT.position.y + 164.0, CAB_RECT.size.x - 24.0, 136.0))
	btn_tab_water.pressed.connect(func(): _select_tab("water"))
	btn_tab_medkit = _make_shelf_hotspot(Rect2(CAB_RECT.position.x + 12.0, CAB_RECT.position.y + 312.0, (CAB_RECT.size.x - 32.0) * 0.5, 130.0))
	btn_tab_medkit.pressed.connect(func(): _select_tab("medkit"))
	btn_tab_misc = _make_shelf_hotspot(Rect2(CAB_RECT.position.x + 20.0 + (CAB_RECT.size.x - 32.0) * 0.5, CAB_RECT.position.y + 312.0, (CAB_RECT.size.x - 32.0) * 0.5, 130.0))
	btn_tab_misc.pressed.connect(func(): _select_tab("misc"))

	# Stage Interaksi Kanan
	stage_title_lbl = Label.new()
	stage_title_lbl.position = STAGE_RECT.position + Vector2(18.0, 14.0)
	stage_title_lbl.size = Vector2(STAGE_RECT.size.x - 36.0, 38.0)
	stage_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stage_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stage_title_lbl.add_theme_font_size_override("font_size", 19)
	stage_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.86, 0.36, 1.0))
	stage_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage_title_lbl)

	stage_desc_lbl = Label.new()
	stage_desc_lbl.position = STAGE_RECT.position + Vector2(22.0, 54.0)
	stage_desc_lbl.size = Vector2(STAGE_RECT.size.x - 44.0, 72.0)
	stage_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage_desc_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stage_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stage_desc_lbl.add_theme_font_size_override("font_size", 14)
	stage_desc_lbl.add_theme_color_override("font_color", Color(0.90, 0.88, 0.82, 1.0))
	stage_desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage_desc_lbl)

	btn_portion_toggle = Button.new()
	btn_portion_toggle.position = STAGE_RECT.position + Vector2(28.0, 306.0)
	btn_portion_toggle.size = Vector2(428.0, 56.0)
	btn_portion_toggle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn_portion_toggle.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_portion_toggle.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_portion_toggle.add_theme_font_size_override("font_size", 13)
	btn_portion_toggle.add_theme_stylebox_override("normal", _make_style(Color(0.22, 0.18, 0.11, 0.95), Color(0.88, 0.72, 0.34, 0.95)))
	btn_portion_toggle.add_theme_stylebox_override("hover", _make_style(Color(0.30, 0.24, 0.14, 1.0), Color(1.0, 0.86, 0.46, 1.0)))
	btn_portion_toggle.pressed.connect(_on_toggle_portion)
	add_child(btn_portion_toggle)

	can_slider = HSlider.new()
	can_slider.position = STAGE_RECT.position + Vector2(44.0, 378.0)
	can_slider.size = Vector2(396.0, 42.0)
	can_slider.min_value = 0.0
	can_slider.max_value = 100.0
	can_slider.step = 1.0
	can_slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	can_slider.value_changed.connect(_on_can_slider_changed)
	add_child(can_slider)

	btn_hold_drink = Button.new()
	btn_hold_drink.position = STAGE_RECT.position + Vector2(28.0, 364.0)
	btn_hold_drink.size = Vector2(428.0, 64.0)
	btn_hold_drink.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn_hold_drink.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_hold_drink.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_hold_drink.add_theme_font_size_override("font_size", 15)
	btn_hold_drink.add_theme_stylebox_override("normal", _make_style(Color(0.10, 0.28, 0.44, 0.96), Color(0.38, 0.82, 1.0, 0.95)))
	btn_hold_drink.add_theme_stylebox_override("hover", _make_style(Color(0.14, 0.36, 0.56, 1.0), Color(0.62, 0.92, 1.0, 1.0)))
	btn_hold_drink.button_down.connect(_on_drink_hold_start)
	btn_hold_drink.button_up.connect(_on_drink_hold_release)
	add_child(btn_hold_drink)

	btn_misc_action = Button.new()
	btn_misc_action.position = STAGE_RECT.position + Vector2(28.0, 364.0)
	btn_misc_action.size = Vector2(428.0, 62.0)
	btn_misc_action.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn_misc_action.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_misc_action.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_misc_action.add_theme_font_size_override("font_size", 14)
	btn_misc_action.add_theme_stylebox_override("normal", _make_style(Color(0.14, 0.30, 0.20, 0.96), Color(0.45, 0.94, 0.60, 0.95)))
	btn_misc_action.add_theme_stylebox_override("hover", _make_style(Color(0.20, 0.40, 0.27, 1.0), Color(0.66, 1.0, 0.76, 1.0)))
	btn_misc_action.pressed.connect(_on_misc_action_pressed)
	add_child(btn_misc_action)

	btn_close = Button.new()
	btn_close.position = Vector2(490.0, 600.0)
	btn_close.size = Vector2(300.0, 52.0)
	btn_close.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn_close.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_close.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_close.add_theme_font_size_override("font_size", 16)
	btn_close.add_theme_stylebox_override("normal", _make_style(Color(0.44, 0.11, 0.12, 0.96), Color(0.98, 0.42, 0.42, 0.95)))
	btn_close.add_theme_stylebox_override("hover", _make_style(Color(0.58, 0.15, 0.16, 1.0), Color(1.0, 0.62, 0.62, 1.0)))
	btn_close.pressed.connect(_on_close_pressed)
	add_child(btn_close)

func _make_shelf_hotspot(r: Rect2) -> Button:
	var b := Button.new()
	b.position = r.position
	b.size = r.size
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", _make_style(Color(1.0, 0.92, 0.55, 0.08), Color(1.0, 0.88, 0.36, 0.65), 6))
	b.add_theme_stylebox_override("pressed", _make_style(Color(1.0, 0.92, 0.55, 0.14), Color(1.0, 0.90, 0.42, 0.90), 6))
	add_child(b)
	return b

func open_shelf(initial_tab: String = "food") -> void:
	last_consumed = ""
	door_open_p = 0.0
	steam_t = 0.0
	can_opened_anim = 0.0
	is_pouring_water = false
	pour_u = 0.0
	visible = true
	SynthAudio.play(sfx_player, "door_creak", GameState.sfx_volume * 0.72, 1.05, 1.15)
	_select_tab(initial_tab)

func _on_close_pressed() -> void:
	SynthAudio.play(sfx_player, "light_click", GameState.sfx_volume)
	is_pouring_water = false
	visible = false
	shelf_closed.emit(last_consumed)

func _select_tab(tab_id: String) -> void:
	active_tab = tab_id
	is_pouring_water = false
	pour_u = 0.0
	can_opened_anim = 0.0
	if can_slider != null:
		can_slider.set_value_no_signal(0.0)
	_reset_wounds()
	refresh_labels()
	queue_redraw()

func _reset_wounds() -> void:
	wound_pts = [
		{"pos": STAGE_RECT.position + Vector2(155.0, 248.0), "wrapped": false},
		{"pos": STAGE_RECT.position + Vector2(242.0, 232.0), "wrapped": false},
		{"pos": STAGE_RECT.position + Vector2(326.0, 252.0), "wrapped": false}
	]

func refresh_labels() -> void:
	if title_lbl == null:
		return
	var ch_s: int = GameState.current_chapter
	var home_up := GameState.get_home_name().to_upper()
	if ch_s == 4:
		title_lbl.text = GameState.L("🎒 TAS EKSPEDISI & PETI ATAP", "🎒 ROOFTOP EXPEDITION PACK & CRATE")
		btn_close.text = GameState.L("✖ TUTUP TAS & PETI SUPLAI", "✖ CLOSE PACK & SUPPLY CRATE")
	elif ch_s == 2:
		title_lbl.text = GameState.L("🗄️ LOKER LOGISTIK %s", "🗄️ %s SUPPLY LOCKER") % home_up
		btn_close.text = GameState.L("✖ TUTUP PINTU LOKER", "✖ CLOSE LOCKER DOORS")
	elif ch_s == 3:
		title_lbl.text = GameState.L("⚙️ RAK BAJA LOGISTIK %s", "⚙️ %s STEEL SUPPLY RACK") % home_up
		btn_close.text = GameState.L("✖ TUTUP RAK PENYIMPANAN", "✖ CLOSE SUPPLY RACK")
	elif ch_s == 5:
		title_lbl.text = GameState.L("📦 KONTAINER LOGISTIK %s", "📦 %s BIO-SUPPLY CONTAINER") % home_up
		btn_close.text = GameState.L("✖ SEGEL KONTAINER LOGISTIK", "✖ SEAL SUPPLY CONTAINER")
	else:
		title_lbl.text = GameState.L("🗄️ LEMARI LOGISTIK KAMAR 404", "🗄️ ROOM 404 SUPPLY CABINET")
		btn_close.text = GameState.L("✖ TUTUP PINTU LEMARI", "✖ CLOSE CABINET DOORS")

	var hun_txt: String = GameState.L("Lapar!", "Hungry!") if GameState.is_hungry else (GameState.L("Kenyang", "Full") if GameState.hunger >= 75 else GameState.L("Cukup", "Okay"))
	var thi_txt: String = GameState.L("Haus!", "Thirsty!") if GameState.is_thirsty else (GameState.L("Segar", "Hydrated") if GameState.thirst >= 75 else GameState.L("Cukup", "Okay"))
	var hp_txt: String = GameState.L("Terluka!", "Injured!") if GameState.is_injured else "%d%% HP" % GameState.health
	status_lbl.text = GameState.L("Kondisi: 🍲 %s  •  💧 %s  •  ➕ %s", "Status: 🍲 %s  •  💧 %s  •  ➕ %s") % [hun_txt, thi_txt, hp_txt]

	btn_portion_toggle.visible = (active_tab == "food")
	can_slider.visible = (active_tab == "food")
	btn_hold_drink.visible = (active_tab == "water")
	btn_misc_action.visible = (active_tab == "misc")

	if active_tab == "food":
		var f_cnt: int = int(GameState.inventory.get("food", 0))
		var half_note: String = GameState.L(" (+1/2 Kaleng Terbuka)", " (+1/2 Open Can)") if GameState.half_soup_open else ""
		var food_title := GameState.L("🍲 BEKAL SUP DI TAS ATAP (Stok: x%d%s)", "🍲 PACK SOUP RATIONS (Stock: x%d%s)") if ch_s == 4 else GameState.L("🍲 RAK SUP KALENG (Stok: x%d%s)", "🍲 CANNED SOUP RACK (Stock: x%d%s)")
		stage_title_lbl.text = food_title % [f_cnt, half_note]
		var can_eat: bool = (f_cnt > 0 or GameState.half_soup_open) and not (GameState.hunger >= 94 and not GameState.is_hungry)
		can_slider.editable = can_eat and (can_opened_anim <= 0.0)
		if GameState.half_soup_open:
			use_half_portion = true
			btn_portion_toggle.disabled = true
			btn_portion_toggle.text = GameState.L("🥄 Menghabiskan Sisa 1/2 Kaleng Terbuka (+32% Kenyang)", "🥄 Finishing Remaining 1/2 Open Can (+32% Fullness)")
		else:
			btn_portion_toggle.disabled = not can_eat
			btn_portion_toggle.text = GameState.L("🥄 Mode Jatah: SETENGAH KALENG HEMAT (+32% Kenyang, Simpan 1/2)", "🥄 Ration Mode: HALF CAN SAVER (+32% Fullness, Save 1/2)") if use_half_portion else GameState.L("🍽️ Mode Jatah: PORSI PENUH (+58% Kenyang & +6 HP Hangat)", "🍽️ Ration Mode: FULL CAN (+58% Fullness & +6 Warm HP)")
		if f_cnt <= 0 and not GameState.half_soup_open:
			stage_desc_lbl.text = GameState.L("Rak makanan kosong dan mulai berdebu. Geledah kamar tetangga untuk mencari kaleng sup!", "Food shelf is empty and gathering dust. Scavenge neighboring rooms for soup cans!")
		elif not can_eat:
			stage_desc_lbl.text = GameState.L("Perutmu masih sangat kenyang! Hemat persediaan sup untuk nanti.", "Your stomach is already full! Save your soup ration for later.")
		else:
			stage_desc_lbl.text = GameState.L("Geser cincin pembuka kaleng di bawah sampai ujung kanan (100%) untuk membuka & menyantap sup hangat!", "Slide the pull-tab ring below all the way right (100%) to pop the lid & eat warm soup!")

	elif active_tab == "water":
		var w_cnt: int = int(GameState.inventory.get("water", 0))
		var water_title := GameState.L("💧 BOTOL AIR DI TAS ATAP (Stok: x%d)", "💧 PACK WATER BOTTLES (Stock: x%d)") if ch_s == 4 else GameState.L("💧 RAK AIR BERSIH (Stok: x%d)", "💧 CLEAN WATER RACK (Stock: x%d)")
		stage_title_lbl.text = water_title % w_cnt
		var can_drink: bool = (w_cnt > 0) and not (GameState.thirst >= 94 and not GameState.is_thirsty)
		btn_hold_drink.disabled = not can_drink
		btn_hold_drink.text = GameState.L("💧 TAHAN UNTUK MENEGUK — LEPAS DI ZONA HIJAU!", "💧 HOLD TO DRINK — RELEASE IN GREEN ZONE!")
		if w_cnt <= 0:
			stage_desc_lbl.text = GameState.L("Persediaan air bersih habis! Rakit Penampung Air Hujan di jendela atau geledah lorong!", "Out of clean water! Build a Window Rain Catcher or scavenge the corridor!")
		elif not can_drink:
			stage_desc_lbl.text = GameState.L("Tubuhmu sudah terhidrasi penuh. Simpan botol air untuk besok.", "You are already well-hydrated. Save your water bottles for tomorrow.")
		else:
			stage_desc_lbl.text = GameState.L("Tahan tombol minum hingga air mengisi ZONA HIJAU OPTIMAL (62%–88%) lalu lepaskan agar tidak tumpah!", "Hold the drink button until the gauge reaches the OPTIMAL GREEN ZONE (62%–88%) and release without spilling!")

	elif active_tab == "medkit":
		var m_cnt: int = int(GameState.inventory.get("medkit", 0))
		stage_title_lbl.text = (GameState.L("➕ P3K DI PETI AIRDROP (Stok: x%d)", "➕ AIRDROP CRATE MEDKITS (Stock: x%d)") if ch_s == 4 else GameState.L("➕ KOTAK P3K DARURAT (Stok: x%d)", "➕ FIRST-AID MEDKIT (Stock: x%d)")) % m_cnt
		var can_heal: bool = (m_cnt > 0) and (GameState.is_injured or GameState.health < 92)
		if m_cnt <= 0:
			stage_desc_lbl.text = GameState.L("Kotak P3K kosong! Cari persediaan medis di %s, %s, atau %s.", "Out of First-Aid Kits! Search %s, %s, or %s for medical supplies.") % [GameState.get_slot_code("401"), GameState.get_slot_code("403"), GameState.get_slot_code("405")]
		elif not can_heal:
			stage_desc_lbl.text = GameState.L("Kondisi fisikmu sehat (%d%% Nyawa, tidak terluka). Simpan P3K untuk keadaan darurat!", "You are in good shape (%d%% HP, uninjured). Save the Medkit for emergencies!") % GameState.health
		else:
			stage_desc_lbl.text = GameState.L("Klik langsung ketiga titik luka merah (🩸) pada lengan di bawah untuk mengoles antiseptik & melilitkan perban!", "Click all three red wound markers (🩸) on the forearm below to apply antiseptic & wrap clean gauze!")

	else:
		var p_cnt: int = int(GameState.inventory.get("rat_poison", 0))
		var c_cnt: int = int(GameState.inventory.get("power_cell", 0))
		stage_title_lbl.text = GameState.L("🧪 RACUN HAMA (x%d) & 🔋 BATERAI (x%d)", "🧪 PEST POISON (x%d) & 🔋 CELLS (x%d)") % [p_cnt, c_cnt]
		if GameState.has_unresolved_room_event():
			stage_desc_lbl.text = GameState.L("⚠️ Ada gangguan aktif di %s! Buka Buku Catatan Tab 3 untuk memakai Racun Hama / Perkakas.", "⚠️ Active hazard at %s! Open Notebook Tab 3 to deploy Rat Poison or Toolkits.") % GameState.get_home_name()
			btn_misc_action.disabled = false
			btn_misc_action.text = GameState.L("📖 BUKA GANGGUAN KAMAR (TAB 3) SEKARANG", "📖 OPEN ROOM HAZARDS (TAB 3) NOW")
		elif c_cnt > 0 and GameState.console_battery < 100:
			stage_desc_lbl.text = GameState.L("Kamu punya Sel Baterai cadangan di rak bawah. Bisa langsung dipasang ke Konsol Genggam (+45% Baterai).", "You have spare Power Cells on the bottom rack. Insert one to charge your Handheld Console (+45% Battery).")
			btn_misc_action.disabled = false
			btn_misc_action.text = GameState.L("🔋 ISI BATERAI KONSOL (+45%%) [Sisa x%d]", "🔋 CHARGE CONSOLE (+45%%) [x%d Left]") % c_cnt
		else:
			stage_desc_lbl.text = GameState.L("Racun hama digunakan saat tikus/kecoak menyerang kamar. Sel baterai cadangan mengisi daya konsol.", "Rat poison protects your food during pest events. Spare power cells recharge the handheld console.")
			btn_misc_action.disabled = true
			btn_misc_action.text = GameState.L("✓ Rak Bawah Aman Terkendali", "✓ Utility Rack Ready")
	btn_portion_toggle.size = Vector2(428.0, 56.0)
	btn_hold_drink.size = Vector2(428.0, 64.0)
	btn_misc_action.size = Vector2(428.0, 62.0)
	btn_close.size = Vector2(300.0, 52.0)

func _on_toggle_portion() -> void:
	use_half_portion = not use_half_portion
	SynthAudio.play(sfx_player, "light_click", GameState.sfx_volume)
	refresh_labels()

func _on_can_slider_changed(val: float) -> void:
	if active_tab != "food" or can_opened_anim > 0.0:
		return
	queue_redraw()
	if val >= 96.0:
		can_slider.editable = false
		can_opened_anim = 1.15
		last_consumed = "food"
		SynthAudio.play(sfx_player, "can_open", GameState.sfx_volume)
		GameState.eat_food_interactive(use_half_portion, true)
		refresh_labels()

func _on_drink_hold_start() -> void:
	if active_tab != "water" or int(GameState.inventory.get("water", 0)) <= 0:
		return
	is_pouring_water = true
	pour_u = 0.0
	glug_cd = 0.0

func _on_drink_hold_release() -> void:
	if not is_pouring_water:
		return
	is_pouring_water = false
	if pour_u < 0.18:
		pour_u = 0.0
		queue_redraw()
		return
	var is_optimal: bool = (pour_u >= 0.60 and pour_u <= 0.90)
	last_consumed = "water"
	SynthAudio.play(sfx_player, "spoon_eat" if is_optimal else "water_glug", GameState.sfx_volume)
	GameState.drink_water_interactive(is_optimal)
	pour_u = 0.0
	refresh_labels()
	queue_redraw()

func _on_misc_action_pressed() -> void:
	if GameState.has_unresolved_room_event():
		visible = false
		open_pest_event_requested.emit()
	elif int(GameState.inventory.get("power_cell", 0)) > 0 and GameState.console_battery < 100:
		GameState.charge_console_battery(45, true)
		SynthAudio.play(sfx_player, "powerup_8bit", GameState.sfx_volume)
		refresh_labels()
		queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and active_tab == "medkit":
			var m_cnt: int = int(GameState.inventory.get("medkit", 0))
			if m_cnt <= 0 or (not GameState.is_injured and GameState.health >= 92):
				return
			for w in wound_pts:
				if not bool(w["wrapped"]) and mb.position.distance_to(w["pos"] as Vector2) <= 34.0:
					w["wrapped"] = true
					SynthAudio.play(sfx_player, "bandage_wrap", GameState.sfx_volume)
					_check_all_wounds_bandaged()
					queue_redraw()
					break

func _check_all_wounds_bandaged() -> void:
	for w in wound_pts:
		if not bool(w["wrapped"]):
			return
	last_consumed = "medkit"
	GameState.use_medkit_interactive(true)
	SynthAudio.play(sfx_player, "powerup_8bit", GameState.sfx_volume * 0.75)
	_reset_wounds()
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
	steam_t += delta
	if door_open_p < 1.0:
		door_open_p = minf(1.0, door_open_p + delta * 2.6)
		dirty = true
	if can_opened_anim > 0.0:
		can_opened_anim = maxf(0.0, can_opened_anim - delta)
		dirty = true
		if can_opened_anim <= 0.0:
			can_slider.set_value_no_signal(0.0)
			refresh_labels()
	if is_pouring_water:
		pour_u = minf(1.0, pour_u + delta * 0.68)
		glug_cd -= delta
		if glug_cd <= 0.0:
			glug_cd = 0.20
			SynthAudio.play(sfx_player, "water_glug", GameState.sfx_volume * 0.85, 0.94, 1.08)
		dirty = true
		if pour_u >= 1.0:
			_on_drink_hold_release()
	if active_tab == "food" and (can_opened_anim > 0.0 or GameState.half_soup_open):
		dirty = true
	if dirty:
		queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0.0, 0.0, 1280.0, 720.0), Color(0.01, 0.01, 0.02, 0.86), true)
	draw_rect(CARD_RECT, Color(0.10, 0.08, 0.07, 0.98), true)
	draw_rect(CARD_RECT, Color(0.62, 0.42, 0.20, 0.95), false, 3.0)

	# 1. Visual Wadah Penyimpanan Sesuai Tema Chapter (Tas & Peti di Atap, Loker di Lobi, Rak di Basement, Kontainer di Karantina!)
	var ch: int = clampi(GameState.current_chapter, 1, 5)
	var cab_fills: Array[Color] = [Color(0.18, 0.12, 0.08), Color(0.18, 0.12, 0.08), Color(0.15, 0.19, 0.25), Color(0.14, 0.20, 0.16), Color(0.16, 0.21, 0.15), Color(0.19, 0.16, 0.18)]
	var cab_rims: Array[Color] = [Color(0.46, 0.30, 0.16), Color(0.46, 0.30, 0.16), Color(0.32, 0.42, 0.54), Color(0.28, 0.46, 0.32), Color(0.34, 0.42, 0.26), Color(0.76, 0.58, 0.18)]
	if ch == 4:
		# Tas Ekspedisi Terbuka (atas: Sup & Air) + Peti Airdrop (bawah: P3K & Utilitas)
		var pack_r := Rect2(CAB_RECT.position.x, CAB_RECT.position.y, CAB_RECT.size.x, 304.0)
		var crate_r := Rect2(CAB_RECT.position.x, CAB_RECT.position.y + 312.0, CAB_RECT.size.x, CAB_RECT.size.y - 312.0)
		draw_rect(pack_r, Color(0.20, 0.26, 0.18, 1.0), true)
		draw_rect(pack_r, Color(0.10, 0.14, 0.09, 1.0), false, 4.0)
		draw_rect(Rect2(pack_r.position.x + 8.0, pack_r.position.y + 150.0, pack_r.size.x - 16.0, 10.0), Color(0.12, 0.15, 0.11, 1.0), true)
		draw_rect(crate_r, Color(0.28, 0.22, 0.15, 1.0), true)
		draw_rect(crate_r, Color(0.12, 0.09, 0.07, 1.0), false, 4.0)
	else:
		draw_rect(CAB_RECT, cab_fills[ch], true)
		draw_rect(CAB_RECT, cab_rims[ch], false, 4.0)
		for sy in [CAB_RECT.position.y + 154.0, CAB_RECT.position.y + 304.0]:
			draw_rect(Rect2(CAB_RECT.position.x + 4.0, sy, CAB_RECT.size.x - 8.0, 12.0), cab_rims[ch].darkened(0.22), true)

	# Sorot Rak Aktif
	var hl_rect := Rect2(CAB_RECT.position.x + 8.0, CAB_RECT.position.y + 8.0, CAB_RECT.size.x - 16.0, 144.0)
	if active_tab == "water":
		hl_rect = Rect2(CAB_RECT.position.x + 8.0, CAB_RECT.position.y + 166.0, CAB_RECT.size.x - 16.0, 136.0)
	elif active_tab == "medkit":
		hl_rect = Rect2(CAB_RECT.position.x + 8.0, CAB_RECT.position.y + 316.0, (CAB_RECT.size.x - 20.0) * 0.5, 132.0)
	elif active_tab == "misc":
		hl_rect = Rect2(CAB_RECT.position.x + 12.0 + (CAB_RECT.size.x - 20.0) * 0.5, CAB_RECT.position.y + 316.0, (CAB_RECT.size.x - 20.0) * 0.5, 132.0)
	draw_rect(hl_rect, Color(1.0, 0.88, 0.38, 0.10), true)
	draw_rect(hl_rect, Color(1.0, 0.86, 0.34, 0.72), false, 2.0)

	# Gambar Stok Aktual di Rak 1 (Sup Kaleng)
	var f_cnt: int = mini(8, int(GameState.inventory.get("food", 0)))
	if f_cnt == 0 and not GameState.half_soup_open:
		_draw_cobweb(CAB_RECT.position + Vector2(20.0, 20.0))
	for i in range(f_cnt):
		var cx: float = CAB_RECT.position.x + 36.0 + float(i) * 54.0
		var cy: float = CAB_RECT.position.y + 78.0
		draw_rect(Rect2(cx, cy, 40.0, 62.0), Color(0.76, 0.20, 0.18, 1.0), true)
		draw_rect(Rect2(cx + 2.0, cy + 18.0, 36.0, 22.0), Color(0.92, 0.82, 0.52, 1.0), true)
		draw_rect(Rect2(cx - 1.0, cy - 3.0, 42.0, 5.0), Color(0.75, 0.80, 0.86, 1.0), true)
	if GameState.half_soup_open:
		var hx: float = CAB_RECT.position.x + 38.0 + float(f_cnt) * 54.0
		draw_rect(Rect2(hx, CAB_RECT.position.y + 98.0, 38.0, 42.0), Color(0.84, 0.42, 0.20, 1.0), true)

	# Rak 2 (Botol Air Bersih)
	var w_cnt: int = mini(8, int(GameState.inventory.get("water", 0)))
	if w_cnt == 0:
		_draw_cobweb(CAB_RECT.position + Vector2(20.0, 172.0))
	for i in range(w_cnt):
		var wx: float = CAB_RECT.position.x + 38.0 + float(i) * 54.0
		var wy: float = CAB_RECT.position.y + 220.0
		draw_rect(Rect2(wx + 11.0, wy - 14.0, 16.0, 14.0), Color(0.20, 0.55, 0.88, 1.0), true)
		draw_rect(Rect2(wx, wy, 38.0, 72.0), Color(0.28, 0.74, 0.96, 0.92), true)
		draw_rect(Rect2(wx + 4.0, wy + 22.0, 30.0, 18.0), Color(0.88, 0.96, 1.0, 0.85), true)

	# Rak 3 Kiri (Kotak P3K) & Kanan (Racun + Baterai)
	var m_cnt: int = mini(3, int(GameState.inventory.get("medkit", 0)))
	for i in range(m_cnt):
		var mx: float = CAB_RECT.position.x + 30.0 + float(i) * 68.0
		var my: float = CAB_RECT.position.y + 375.0
		draw_rect(Rect2(mx, my, 56.0, 46.0), Color(0.94, 0.94, 0.96, 1.0), true)
		draw_rect(Rect2(mx + 23.0, my + 10.0, 10.0, 26.0), Color(0.86, 0.18, 0.18, 1.0), true)
		draw_rect(Rect2(mx + 15.0, my + 18.0, 26.0, 10.0), Color(0.86, 0.18, 0.18, 1.0), true)

	var p_cnt: int = mini(3, int(GameState.inventory.get("rat_poison", 0)))
	for i in range(p_cnt):
		var px: float = CAB_RECT.position.x + 266.0 + float(i) * 48.0
		var py: float = CAB_RECT.position.y + 370.0
		draw_rect(Rect2(px, py, 34.0, 54.0), Color(0.22, 0.62, 0.28, 1.0), true)
		draw_rect(Rect2(px + 5.0, py + 16.0, 24.0, 20.0), Color(0.96, 0.84, 0.24, 1.0), true)

	# Animasi Pembukaan Penutup Penyimpanan (Resleting/Penutup di Ch.4, Pintu Geser di Ch.3/5, Pintu Engsel di Ch.1/2)
	if door_open_p < 0.99:
		if ch == 4:
			var flap_h: float = CAB_RECT.size.y * (1.0 - door_open_p)
			draw_rect(Rect2(CAB_RECT.position.x, CAB_RECT.position.y, CAB_RECT.size.x, flap_h), Color(0.24, 0.32, 0.20, 0.98), true)
		else:
			var shut_w: float = (CAB_RECT.size.x * 0.5) * (1.0 - door_open_p)
			var shut_col := Color(0.32, 0.20, 0.11, 0.98) if ch == 1 else (Color(0.22, 0.26, 0.34, 0.98) if ch == 2 else (Color(0.18, 0.24, 0.19, 0.98) if ch == 3 else Color(0.24, 0.25, 0.22, 0.98)))
			draw_rect(Rect2(CAB_RECT.position.x, CAB_RECT.position.y, shut_w, CAB_RECT.size.y), shut_col, true)
			draw_rect(Rect2(CAB_RECT.end.x - shut_w, CAB_RECT.position.y, shut_w, CAB_RECT.size.y), shut_col, true)

	# 2. Panggung Interaksi Konsumsi Kanan
	draw_rect(STAGE_RECT, Color(0.14, 0.12, 0.11, 1.0), true)
	draw_rect(STAGE_RECT, Color(0.45, 0.34, 0.22, 1.0), false, 2.0)
	var sc_center := STAGE_RECT.position + Vector2(STAGE_RECT.size.x * 0.5, 222.0)

	if active_tab == "food":
		var open_u: float = 1.0 if can_opened_anim > 0.0 else (can_slider.value / 100.0 if can_slider != null else 0.0)
		draw_circle(sc_center, 74.0, Color(0.72, 0.76, 0.82, 1.0))
		draw_circle(sc_center, 64.0, Color(0.86, 0.46, 0.18, 1.0))
		# Tutup kaleng logam yang terkelupas sesuai tarikan slider
		var lid_shift: float = open_u * 92.0
		draw_circle(sc_center + Vector2(lid_shift, -open_u * 18.0), 64.0 * (1.0 - open_u * 0.35), Color(0.64, 0.68, 0.74, 0.96))
		if open_u >= 0.65 or can_opened_anim > 0.0:
			for sw in range(4):
				var sx: float = sc_center.x - 30.0 + float(sw) * 20.0 + sin(steam_t * 3.5 + float(sw)) * 8.0
				var sy: float = sc_center.y - 36.0 - fmod(steam_t * 36.0 + float(sw) * 18.0, 56.0)
				draw_circle(Vector2(sx, sy), 7.0, Color(1.0, 0.96, 0.88, 0.28))

	elif active_tab == "water":
		# Bar Pengukur Tegukan Air (Zona Hijau Optimal di 60%..90%)
		var g_rect := Rect2(STAGE_RECT.position.x + 48.0, STAGE_RECT.position.y + 215.0, 388.0, 40.0)
		draw_rect(g_rect, Color(0.08, 0.10, 0.14, 1.0), true)
		draw_rect(Rect2(g_rect.position.x + g_rect.size.x * 0.60, g_rect.position.y, g_rect.size.x * 0.30, g_rect.size.y), Color(0.16, 0.56, 0.32, 0.65), true)
		draw_rect(Rect2(g_rect.position.x + 3.0, g_rect.position.y + 3.0, (g_rect.size.x - 6.0) * pour_u, g_rect.size.y - 6.0), Color(0.28, 0.78, 1.0, 0.95), true)
		draw_rect(g_rect, Color(0.65, 0.88, 1.0, 0.90), false, 2.0)

	elif active_tab == "medkit":
		# Siluet Lengan & 3 Titik Luka Interaktif
		var arm_r := Rect2(STAGE_RECT.position.x + 92.0, STAGE_RECT.position.y + 206.0, 300.0, 74.0)
		draw_rect(arm_r, Color(0.78, 0.60, 0.46, 1.0), true)
		draw_rect(arm_r, Color(0.45, 0.32, 0.24, 1.0), false, 2.0)
		for w in wound_pts:
			var wp: Vector2 = w["pos"]
			if bool(w["wrapped"]):
				draw_rect(Rect2(wp.x - 18.0, arm_r.position.y - 3.0, 36.0, arm_r.size.y + 6.0), Color(0.95, 0.96, 0.98, 0.98), true)
				draw_circle(wp, 9.0, Color(0.26, 0.88, 0.48, 1.0))
			else:
				draw_circle(wp, 18.0, Color(0.92, 0.16, 0.18, 0.95))
				draw_circle(wp, 24.0, Color(1.0, 0.35, 0.35, 0.45), false, 2.0)

func _draw_cobweb(top_left: Vector2) -> void:
	var c := Color(0.75, 0.75, 0.78, 0.24)
	for i in range(4):
		var ang: float = float(i) * (PI * 0.5 / 3.0)
		draw_line(top_left, top_left + Vector2(cos(ang), sin(ang)) * 52.0, c, 1.2)
	draw_line(top_left + Vector2(28, 0), top_left + Vector2(0, 28), c, 1.0)
	draw_line(top_left + Vector2(44, 0), top_left + Vector2(0, 44), c, 1.0)
