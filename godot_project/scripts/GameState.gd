extends Node
## GameState.gd (Autoload Singleton)
## Mengatur seluruh state, balancing, percakapan bercabang, save/load, & progresi hari ROOM 404:
## - Balancing Lapar & Haus wajar (+55% per konsumsi, terkuras bertahap, stok awal seimbang 3 Sup & 3 Air)
## - Donasi/Barter adil (bisa menggunakan Makanan ATAU Minuman)
## - Ketukan Pintu Malam Anonymous (identitas tamu baru ketahuan saat pintu dibuka)
## - Percakapan Visual Novel Bercabang 2 Tahap (obrolan natural sebelum keputusan/barter)
## - Lompatan Hari (Time-Skip) di minggu ke-2 hingga Hari ke-30
## - Auto-Save & Continue/Load Game (user://room404_save.json) + Penguncian Penuh saat Game Over / Victory

signal state_updated
signal notification_triggered(msg: String)
signal game_ended(is_win: bool, title: String, summary: String)
signal language_changed(new_lang: String)

const SAVE_PATH: String = "user://room404_save.json"
const META_PATH: String = "user://room404_meta.json"
const LocaleData = preload("res://scripts/LocaleData.gd")

var language: String = "id" # Default 100% Indonesia; bisa diubah ke "en" di Menu Awal / Options

# stage (1..10) = Hari ke-1..10 per Chapter (Day 1-2=LVL1, 3-4=LVL2, 5-6=LVL3, 7-8=LVL4, 9-10=LVL5)
var stage: int = 1
var max_stages: int = 10
var day: int = 1
var current_chapter: int = 1
var highest_unlocked_chapter: int = 1
var last_time_skip_note: String = ""
var diary_mode: String = "stage"

const CHAPTER_CATALOG: Dictionary = {
	1: {
		"num": 1,
		"title": "CHAPTER 1: KAMAR 404 — AWAL LOCKDOWN",
		"title_en": "CHAPTER 1: ROOM 404 — INITIAL LOCKDOWN",
		"location": "Apartemen Lantai 4",
		"location_en": "4th Floor Apartment",
		"desc": "Bertahan 10 hari di Kamar 404, rakit perlengkapan darurat, & tembus kepungan lantai 4.",
		"desc_en": "Survive 10 days in Room 404, craft survival gear, & break out of the 4th floor.",
		"tint": Color(1.0, 1.0, 1.0, 1.0),
		"diff_mult": 1.0
	},
	2: {
		"num": 2,
		"title": "CHAPTER 2: POS LOBI BAWAH — PEMADAMAN TOTAL",
		"title_en": "CHAPTER 2: GROUND LOBBY — TOTAL BLACKOUT",
		"location": "Pos Keamanan Lobi Lt. 1",
		"location_en": "1st Floor Security Lobby",
		"desc": "Listrik gedung padam total. Jaga panel daya & tahan serbuan pelari malam menuju gerbang utama.",
		"desc_en": "Building power failed. Guard the lobby grid & hold off fast night runners at the main gate.",
		"tint": Color(0.76, 0.84, 0.98, 1.0),
		"diff_mult": 1.12
	},
	3: {
		"num": 3,
		"title": "CHAPTER 3: BASEMENT & TEROWONGAN — SUMBER WABAH",
		"title_en": "CHAPTER 3: BASEMENT & TUNNEL — OUTBREAK SOURCE",
		"location": "Ruang Mesin Basement",
		"location_en": "Basement Pump Room",
		"desc": "Uap kimia & spora memenuhi ruang bawah tanah. Filter udara & pemotong baja jadi kunci lolos.",
		"desc_en": "Toxic fumes & spores fill the underground. Air filters & bolt cutters are key to escape.",
		"tint": Color(0.78, 0.94, 0.78, 1.0),
		"diff_mult": 1.24
	},
	4: {
		"num": 4,
		"title": "CHAPTER 4: ATAP APARTEMEN — SINYAL EVAKUASI",
		"title_en": "CHAPTER 4: APARTMENT ROOFTOP — EVAC SIGNAL",
		"location": "Shelter Atap & Menara Radio",
		"location_en": "Rooftop Shelter & Radio Tower",
		"desc": "Badai & kepungan pemanjat mengancam menara sinyal. Bertahan 10 hari demi helikopter militer.",
		"desc_en": "Storms & climbers threaten the beacon tower. Hold out 10 days for the rescue chopper.",
		"tint": Color(0.84, 0.90, 1.0, 1.0),
		"diff_mult": 1.35
	},
	5: {
		"num": 5,
		"title": "CHAPTER 5: ZONA KARANTINA MILITER — PELARIAN TERAKHIR",
		"title_en": "CHAPTER 5: MILITARY QUARANTINE — FINAL ESCAPE",
		"location": "Pos Lab Karantina Terakhir",
		"location_en": "Last Quarantine Field Lab",
		"desc": "Puncak wabah! Gabungkan semua keahlian bertahan hidup hingga fajar ke-10 untuk True Ending.",
		"desc_en": "Outbreak climax! Master every survival tool through Day 10's siege for the True Ending.",
		"tint": Color(0.96, 0.82, 0.82, 1.0),
		"diff_mult": 1.42
	}
}

func get_chapter_config(ch: int = -1) -> Dictionary:
	var target_ch: int = current_chapter if ch < 0 else clampi(ch, 1, 5)
	return CHAPTER_CATALOG.get(target_ch, CHAPTER_CATALOG[1])

const CHAPTER_LOCATIONS: Dictionary = {
	1: {
		"title": "LORONG APARTEMEN — LANTAI 4",
		"title_en": "APARTMENT CORRIDOR — FLOOR 4",
		"sub": "Klik langsung pintu kamar tetangga atau troli logistik di tengah lorong.",
		"sub_en": "Click a neighbor room door directly or inspect the hallway supply trolley.",
		"home_code": "404", "home": "Kamar 404", "home_en": "Room 404",
		"401_code": "401", "401": "Kamar 401", "401_en": "Room 401",
		"402_code": "402", "402": "Kamar 402", "402_en": "Room 402",
		"corridor_code": "TROLI LOGISTIK", "corridor": "Troli Logistik Koridor", "corridor_en": "Corridor Supply Trolley",
		"403_code": "403", "403": "Kamar 403", "403_en": "Room 403",
		"405_code": "405", "405": "Kamar 405 (Pos Karantina)", "405_en": "Room 405 (Quarantine Post)"
	},
	2: {
		"title": "AULA LOBI BAWAH — LANTAI 1",
		"title_en": "GROUND LOBBY HALL — FLOOR 1",
		"sub": "Pilih area lobi untuk dicari stok baterai & kabel, atau perkuat barikade gerbang.",
		"sub_en": "Choose a lobby sector to scavenge batteries & parts, or reinforce the gate barricade.",
		"home_code": "POS 1", "home": "Pos Lobi", "home_en": "Lobby Post",
		"401_code": "101", "401": "Ruang Satpam 101", "401_en": "Security Office 101",
		"402_code": "102", "402": "Meja Resepsionis 102", "402_en": "Front Desk 102",
		"corridor_code": "TROLI PAKET", "corridor": "Troli Paket Lobi", "corridor_en": "Lobby Parcel Trolley",
		"403_code": "103", "403": "Kantin Lobi 103", "403_en": "Lobby Cafe 103",
		"405_code": "105", "405": "Gerbang Utama 105", "405_en": "Main Lobby Gate 105"
	},
	3: {
		"title": "LORONG BASEMENT & PIPA BAWAH TANAH",
		"title_en": "BASEMENT & SEWER TUNNEL",
		"sub": "Jelajahi ruang mesin & gudang bawah tanah untuk mencari komponen & rute terowongan.",
		"sub_en": "Search pump bays and generator vaults for parts and tunnel access.",
		"home_code": "BS-0", "home": "Pos Basement", "home_en": "Basement Post",
		"401_code": "B1", "401": "Ruang Pompa B1", "401_en": "Pump Room B1",
		"402_code": "B2", "402": "Gudang Kabel B2", "402_en": "Cable Vault B2",
		"corridor_code": "RAK MESIN", "corridor": "Rak Suku Cadang", "corridor_en": "Spare Parts Rack",
		"403_code": "B3", "403": "Ruang Genset B3", "403_en": "Generator Bay B3",
		"405_code": "B5", "405": "Pintu Terowongan B5", "405_en": "Tunnel Gate B5"
	},
	4: {
		"title": "DEK ATAP TERBUKA & MENARA SINYAL",
		"title_en": "OPEN ROOFTOP & SIGNAL DECK",
		"sub": "Periksa tangki air, menara radio, & peti airdrop atap sebelum badai malam tiba.",
		"sub_en": "Check roof water tanks, radio tower, & airdrop crates before night storms hit.",
		"home_code": "ATAP", "home": "Shelter Atap", "home_en": "Roof Shelter",
		"401_code": "R1", "401": "Tangki Air R1", "401_en": "Water Tanks R1",
		"402_code": "R2", "402": "Menara Radio R2", "402_en": "Radio Tower R2",
		"corridor_code": "PETI SUPLAI", "corridor": "Peti Airdrop Atap", "corridor_en": "Roof Supply Crate",
		"403_code": "R3", "403": "Gudang Atap R3", "403_en": "Roof Shed R3",
		"405_code": "R5", "405": "Dek Helipad R5", "405_en": "Helipad Deck R5"
	},
	5: {
		"title": "ZONA KARANTINA MILITER — SEKTOR AKHIR",
		"title_en": "MILITARY QUARANTINE — FINAL SECTOR",
		"sub": "Geledah tenda medis, lab sampel, & kontainer militer demi serum penyelamatan.",
		"sub_en": "Search medical tents, sample labs, & military crates for final extraction.",
		"home_code": "KZ-0", "home": "Pos Karantina", "home_en": "Quarantine Post",
		"401_code": "Q1", "401": "Tenda Medis Q1", "401_en": "Medical Tent Q1",
		"402_code": "Q2", "402": "Pos Komando Q2", "402_en": "Command Tent Q2",
		"corridor_code": "KONTAINER", "corridor": "Kontainer Militer", "corridor_en": "Military Container",
		"403_code": "Q3", "403": "Gudang Senjata Q3", "403_en": "Armory Depot Q3",
		"405_code": "Q5", "405": "Gerbang Evakuasi Q5", "405_en": "Evac Gate Q5"
	}
}

func get_location_map(ch: int = -1) -> Dictionary:
	var target_ch: int = current_chapter if ch < 0 else clampi(ch, 1, 5)
	return CHAPTER_LOCATIONS.get(target_ch, CHAPTER_LOCATIONS[1])

func get_slot_code(slot_id: String) -> String:
	var lm := get_location_map()
	return str(lm.get("%s_code" % slot_id, slot_id))

func get_slot_name_lang(slot_id: String, lang_code: String) -> String:
	var lm := get_location_map()
	var key := "%s_en" % slot_id if lang_code == "en" else slot_id
	return str(lm.get(key, slot_id))

func get_slot_name(slot_id: String) -> String:
	return get_slot_name_lang(slot_id, language)

func get_home_name() -> String:
	return get_slot_name("home")

func get_home_code() -> String:
	return get_slot_code("home")

func is_chapter_completed(ch_num: int) -> bool:
	return bool(completed_chapters.get(str(clampi(ch_num, 1, 5)), false))

func _l2(lang_code: String, id_text: String, en_text: String) -> String:
	return en_text if lang_code == "en" else id_text

func adapt_text_for_chapter_lang(txt: String, lang_code: String) -> String:
	if txt.is_empty():
		return txt
	var home_n := get_slot_name_lang("home", lang_code)
	var home_c := get_slot_code("home")
	var cfg := get_chapter_config()
	var loc_n := str(cfg.get("location_en" if lang_code == "en" else "location", home_n))
	var out := txt
	if out.contains("{"):
		var door_lbl := _l2(lang_code, "Pintu 404", "Door 404") if current_chapter <= 1 else (_l2(lang_code, "Gerbang %s", "%s Gate") % home_c)
		out = out.replace("{home_up}", home_n.to_upper()).replace("{home}", home_n).replace("{door}", door_lbl).replace("{loc_up}", loc_n.to_upper())
	if current_chapter <= 1:
		return out
	var c401_n := get_slot_name_lang("401", lang_code)
	var c402_n := get_slot_name_lang("402", lang_code)
	var c403_n := get_slot_name_lang("403", lang_code)
	var c405_n := get_slot_name_lang("405", lang_code)
	var c401_c := get_slot_code("401")
	var c402_c := get_slot_code("402")
	var c403_c := get_slot_code("403")
	var c405_c := get_slot_code("405")
	out = out.replace("Pintu Kamar 404", _l2(lang_code, "Gerbang %s", "%s Gate") % home_n)
	out = out.replace("Pintu 404", _l2(lang_code, "Gerbang %s", "%s Gate") % home_c)
	out = out.replace("Door 404", "%s Gate" % home_c)
	out = out.replace("Kamar 404", home_n)
	out = out.replace("Room 404", home_n)
	out = out.replace("KAMAR 404", home_n.to_upper())
	out = out.replace("ROOM 404", home_n.to_upper())
	out = out.replace("Kamar 401", c401_n).replace("Room 401", c401_n)
	out = out.replace("Kamar 402", c402_n).replace("Room 402", c402_n)
	out = out.replace("Kamar 403", c403_n).replace("Room 403", c403_n)
	out = out.replace("Kamar 405", c405_n).replace("Room 405", c405_n)
	out = out.replace("Lab Kamar 405", c405_n).replace("Lab Pos Karantina 405", c405_n)
	out = out.replace("Pos Kamar 405", c405_n).replace("Pos 405", c405_n).replace("Post 405", c405_n).replace("Lab 405", c405_n)
	out = out.replace("401/405", "%s/%s" % [c401_c, c405_c])
	out = out.replace("Loker 401", c401_c).replace("Safe 401", "%s Safe" % c401_c).replace("401 Desk", "%s Desk" % c401_c)
	out = out.replace("Loker 403", c403_c).replace("Locker 403", c403_c)
	out = out.replace("Kartu Akses 405", "Kartu Akses %s" % c405_c).replace("Keycard 405", "Keycard %s" % c405_c)
	out = out.replace("405 Desk", "%s Desk" % c405_c)
	out = out.replace("atap Lantai 4", _l2(lang_code, "titik evakuasi atap", "rooftop extraction zone"))
	out = out.replace("4th-floor roof", _l2(lang_code, "titik evakuasi atap", "rooftop extraction zone"))
	out = out.replace("Lantai 4", loc_n).replace("4th-floor", loc_n).replace("4th floor", loc_n).replace("Floor 4", loc_n).replace("4th Floor", loc_n)
	out = out.replace("(401)", "(%s)" % c401_c).replace("(402)", "(%s)" % c402_c).replace("(403)", "(%s)" % c403_c).replace("(405)", "(%s)" % c405_c)
	out = out.replace("di 402", "di %s" % c402_c).replace("at 402", "at %s" % c402_c)
	out = out.replace("ke 405", "ke %s" % c405_c).replace("at 405", "at %s" % c405_c)
	if current_chapter == 4:
		out = out.replace("di balik pintu", _l2(lang_code, "di luar terpal tenda", "outside the tent flap"))
		out = out.replace("di depan pintu", _l2(lang_code, "di depan tenda atap", "outside the rooftop tent"))
		out = out.replace("celah bawah pintu", _l2(lang_code, "celah ritsleting tenda", "tent zipper gap"))
		out = out.replace("di celah pintu itu", _l2(lang_code, "di depan tenda itu", "outside the tent flap"))
		out = out.replace("Tempat Tidur", _l2(lang_code, "Tenda Atap", "Rooftop Tent")).replace("Use Bed", "Use Tent").replace("Click the Bed", "Click the Tent")
	elif current_chapter == 3:
		out = out.replace("di balik pintu", _l2(lang_code, "di balik palka besi", "behind the iron hatch"))
		out = out.replace("di depan pintu", _l2(lang_code, "di balik palka terowongan", "outside the tunnel hatch"))
		out = out.replace("celah bawah pintu", _l2(lang_code, "celah ventilasi palka", "hatch vent gap"))
		out = out.replace("di celah pintu itu", _l2(lang_code, "di celah palka itu", "at that hatch gap"))
	else:
		out = out.replace("di balik pintu", _l2(lang_code, "di balik gerbang", "behind the gate"))
		out = out.replace("di depan pintu", _l2(lang_code, "di depan gerbang", "outside the gate"))
		out = out.replace("celah bawah pintu", _l2(lang_code, "celah bawah gerbang", "under-gate gap"))
		out = out.replace("di celah pintu itu", _l2(lang_code, "di celah gerbang itu", "at that gate gap"))
	return out

func adapt_text_for_chapter(txt: String) -> String:
	return adapt_text_for_chapter_lang(txt, language)

func _adapt_vn_tree_for_chapter(tree: Dictionary) -> Dictionary:
	if current_chapter <= 1 or tree.is_empty():
		return tree
	tree["speaker"] = adapt_text_for_chapter(str(tree.get("speaker", "")))
	var nodes: Dictionary = tree.get("nodes", {})
	for nk in nodes.keys():
		var nd: Dictionary = nodes[nk]
		nd["text"] = adapt_text_for_chapter(str(nd.get("text", "")))
		var chs: Array = nd.get("choices", [])
		for ci in range(chs.size()):
			if typeof(chs[ci]) == TYPE_DICTIONARY:
				chs[ci]["label"] = adapt_text_for_chapter(str(chs[ci].get("label", "")))
	return tree

func get_corridor_title() -> String:
	var lm := get_location_map()
	return str(lm.get("title_en" if language == "en" else "title", ""))

func get_corridor_sub() -> String:
	var lm := get_location_map()
	return str(lm.get("sub_en" if language == "en" else "sub", ""))

# Tenaga Aktivitas Harian (Pagi 3 -> Siang 2 -> Sore 1 -> Malam 0)
var action_points: int = 3
var max_action_points: int = 3
var peeked_this_night: bool = false
var night_watch_active: bool = false
var console_battery: int = 85
var console_high_scores: Dictionary = {
	"sky_raid": 0,
	"zombie_hunt": 0,
	"dodge_404": 0,
	"brick_break": 0,
	"snake_404": 0,
	"meteor_dash": 0,
	"whack_rat": 0,
	"flappy_404": 0,
	"catch_drop": 0,
	"pong_404": 0
}
var half_soup_open: bool = false

var player_name: String = "Raka"
var selected_character: String = "raka"
var is_scavenge_mode: bool = false

const CHARACTER_PROFILES: Dictionary = {
	"raka": {
		"name": "RAKA",
		"role": "Teknisi",
		"role_en": "Technician",
		"bonus": "Mulai +1 Perkakas ekstra & Kebisingan jelajah -25%",
		"bonus_en": "Starts with +1 extra Toolkit & -25% Scavenge noise"
	},
	"siska": {
		"name": "SISKA",
		"role": "Perawat Darurat",
		"role_en": "Emergency Nurse",
		"bonus": "Mulai +1 P3K ekstra, P3K s.d. +85 HP & Air +22 Waras",
		"bonus_en": "Starts with +1 extra Medkit, Medkit up to +85 HP & Water +22 Sanity"
	},
	"bima": {
		"name": "BIMA",
		"role": "Mantan Sekuriti",
		"role_en": "Ex-Security Guard",
		"bonus": "Barikade awal 100%, Pipa Besi 4/4, & risiko luka bahaya -25%",
		"bonus_en": "Starts 100% Barricade, 4/4 Iron Pipe, & -25% hazard damage"
	}
}

func L(id_text: String, en_text: String) -> String:
	return en_text if language == "en" else id_text

func T(key: String) -> String:
	var table: Dictionary = LocaleData.UI.get(language, LocaleData.UI["id"])
	var res := str(table.get(key, LocaleData.UI["id"].get(key, key)))
	if res.contains("{"):
		return adapt_text_for_chapter_lang(res, language)
	return res

func set_language(lang_code: String) -> void:
	var norm := "en" if lang_code == "en" else "id"
	if language == norm:
		return
	language = norm
	_refresh_room_event_labels()
	if diary_mode == "stage":
		morning_diary_text = _build_stage_morning_diary(stage)
	elif diary_mode == "scavenge":
		morning_diary_text = _build_scavenge_morning_diary()
	elif diary_mode == "custom" and not str(morning_diary_bilingual.get("id", "")).is_empty():
		morning_diary_text = str(morning_diary_bilingual.get(language, morning_diary_text))
	if not str(last_action_bilingual.get("id", "")).is_empty():
		last_action_note = str(last_action_bilingual.get(language, last_action_note))
	if daily_item_changes_bi.size() == daily_item_changes.size() and not daily_item_changes_bi.is_empty():
		for i in range(daily_item_changes_bi.size()):
			daily_item_changes[i] = str(daily_item_changes_bi[i].get(language, daily_item_changes[i]))
	save_meta_data()
	language_changed.emit(language)
	state_updated.emit()

func get_character_profile(char_id: String) -> Dictionary:
	var base: Dictionary = CHARACTER_PROFILES.get(char_id, CHARACTER_PROFILES["raka"])
	if language == "en":
		return {
			"name": str(base["name"]),
			"role": str(base["role_en"]),
			"bonus": str(base["bonus_en"])
		}
	return {
		"name": str(base["name"]),
		"role": str(base["role"]),
		"bonus": str(base["bonus"])
	}

var run_stats: Dictionary = {
	"rooms_explored": 0,
	"enemies_defeated": 0,
	"items_crafted": 0,
	"peeks_used": 0,
	"scavenge_grabbed": 0
}

# Status Akhir Permainan (Mengunci seluruh interaksi kamar saat true)
var has_active_session: bool = false
var is_game_over: bool = false
var is_victory: bool = false
var end_id: String = "gameover"
var end_badge: String = ""
var end_steps_bb: String = ""
var end_title: String = ""
var end_summary: String = ""

# Siklus Waktu: false = ☀️ PAGI/SIANG, true = 🌙 MALAM
var is_night_time: bool = false
var room_lamp_on: bool = false
var lamp_comfort_used_today: bool = false

# Nilai internal (0 - 100)
var health: int = 100
var sanity: int = 100
var hunger: int = 75
var thirst: int = 75
var barricade: int = 80

# Ketahanan Senjata Pipa Besi (Default 0 - 3, atau 0 - 5 jika sudah dirakit Penguat Baja)
var weapon_durability: int = 3
var max_weapon_durability: int = 3

# Instalasi Hasil Rakit (Crafting Kotak Perkakas)
var crafted_upgrades: Dictionary = {
	"rain_catcher": false,
	"tin_alarm": false,
	"pipe_reinforced": false,
	"rat_trap": false,
	"vent_filter": false,
	"steel_barricade": false,
	"solar_booster": false
}

# Meta-Data Permanen: Galeri Ending, Progress Chapter, & Pengaturan Audio
var unlocked_endings: Dictionary = {}
var completed_chapters: Dictionary = {}
var chapter_best_endings: Dictionary = {}
var bgm_volume: float = 0.75
var sfx_volume: float = 0.85
var fullscreen_pref: bool = false

const ENDINGS_CATALOG: Array[Dictionary] = [
	{
		"id": "helicopter",
		"num": 1,
		"title": "EVAKUASI HELIKOPTER ATAP",
		"title_en": "ROOFTOP HELICOPTER EVACUATION",
		"badge": "ENDING 1/5 • GOOD ENDING",
		"badge_en": "ENDING 1/5 • GOOD ENDING",
		"svg": "res://assets/endings/ending_helicopter.svg",
		"desc": "Memancarkan frekuensi darurat lewat Radio dan menyalakan Suar Merah hingga dijemput helikopter penyelamat militer.",
		"desc_en": "Broadcast the emergency frequency via Radio and ignite the Red Flare to extract via military rescue helicopter.",
		"hint": "Tahap (Umum Ch.4 / Semua Sektor): Rakit Radio Darurat ➔ Ambil Suar & Kode (Slot 1 / Slot 5) ➔ Nyalakan Radio pada Day 5+ lalu tidur.",
		"hint_en": "Steps (Ch.4 / All Sectors): Build Radio ➔ Grab Flare & Codes (Slot 1 / Slot 5) ➔ Broadcast via Radio on Day 5+ and rest."
	},
	{
		"id": "hazmat",
		"num": 2,
		"title": "EKSTRAKSI SAMPEL VAKSIN HAZMAT",
		"title_en": "HAZMAT VACCINE EXTRACTION",
		"badge": "ENDING 2/5 • GOOD ENDING",
		"badge_en": "ENDING 2/5 • GOOD ENDING",
		"svg": "res://assets/endings/ending_hazmat.svg",
		"desc": "Membuka segel Pos Terkunci (405/105/B5/R5/Q5), mengamankan Koper Sampel Vaksin, dan dievakuasi dengan pengawalan kendaraan lapis baja Hazmat.",
		"desc_en": "Unseal the Locked Post (405/105/B5/R5/Q5), secure the Vaccine Sample Case, and evacuate under armored Hazmat APC escort.",
		"hint": "Tahap (Umum Ch.5 / Semua Sektor): Ambil Kartu Akses di Slot 1 (401/101/B1/R1/Q1) ➔ Ambil Koper Vaksin di Slot 5 ➔ Serahkan ke Komandan Hazmat / panggil via Radio.",
		"hint_en": "Steps (Ch.5 / All Sectors): Grab Keycard at Slot 1 (401/101/B1/R1/Q1) ➔ Secure Vaccine Case at Slot 5 ➔ Deliver to Hazmat Commander or call via Radio."
	},
	{
		"id": "tunnel",
		"num": 3,
		"title": "PELARIAN JALUR RAHASIA BERSAMA PENYINTAS",
		"title_en": "SECRET ROUTE ESCAPE WITH ALLY",
		"badge": "ENDING 3/5 • GOOD ENDING",
		"badge_en": "ENDING 3/5 • GOOD ENDING",
		"svg": "res://assets/endings/ending_tunnel.svg",
		"desc": "Memutus rantai jalur keluar rahasia dan melarikan diri menembus perbatasan kota saat fajar bersama sekutu penyintas.",
		"desc_en": "Cut through the chained secret exit and slip past the quarantined city perimeter at dawn with your survivor ally.",
		"hint": "Tahap (Umum Ch.3 / Semua Sektor): Bantu sekutu di Slot 2 (402/102/B2/R2/Q2) ➔ Ambil Pemotong Rantai Baja di Slot 3 (403/103/B3/R3/Q3) ➔ Ajak kabur bersama.",
		"hint_en": "Steps (Ch.3 / All Sectors): Help ally at Slot 2 (402/102/B2/R2/Q2) ➔ Grab Steel Bolt Cutter at Slot 3 (403/103/B3/R3/Q3) ➔ Escape together."
	},
	{
		"id": "day30",
		"num": 4,
		"title": "PENYINTAS HARI KE-10 (CHAPTER TAMAT)",
		"title_en": "DAY 10 SURVIVOR (CHAPTER CLEAR)",
		"badge": "ENDING 4/5 • SURVIVOR ENDING",
		"badge_en": "ENDING 4/5 • SURVIVOR ENDING",
		"svg": "res://assets/endings/ending_day30.svg",
		"desc": "Bertahan penuh melewati 10 hari kepungan zombie hingga berhasil menembus garis pertahanan menuju Chapter berikutnya.",
		"desc_en": "Outlast all 10 days of the zombie siege until you break through to the next Chapter.",
		"hint": "Tahap (Ch.1–5): Kelola makanan, air, barikade, dan kewarasan melewati Level 1–5 hingga mencapai Day 10.",
		"hint_en": "Steps (Ch.1–5): Balance food, water, barricade, and sanity through Levels 1–5 until you survive Day 10."
	},
	{
		"id": "gameover",
		"num": 5,
		"title": "GUGUR DALAM KARANTINA",
		"title_en": "FALLEN IN QUARANTINE",
		"badge": "ENDING 5/5 • BAD ENDING",
		"badge_en": "ENDING 5/5 • BAD ENDING",
		"svg": "res://assets/endings/ending_gameover.svg",
		"desc": "Kehabisan nyawa akibat serangan zombie, kelaparan, dehidrasi, atau pertahanan jebol sebelum pelarian berhasil diselesaikan.",
		"desc_en": "Perished from zombie attacks, starvation, dehydration, or a breached defense before completing an escape.",
		"hint": "Terbuka saat karakter gugur (HP mencapai 0) di Chapter mana pun.",
		"hint_en": "Unlocked when your survivor falls (HP reaches 0) in any Chapter."
	}
]

func get_ending_localized(entry: Dictionary) -> Dictionary:
	if language == "en":
		return {
			"id": entry["id"],
			"num": entry["num"],
			"title": str(entry.get("title_en", entry["title"])),
			"badge": str(entry.get("badge_en", entry["badge"])),
			"svg": entry["svg"],
			"desc": str(entry.get("desc_en", entry["desc"])),
			"hint": str(entry.get("hint_en", entry["hint"]))
		}
	return entry

# Simbol Status Aktif di Pojok Kiri Atas (Hanya muncul saat benar-benar butuh <= 50%)
var is_hungry: bool = false
var is_thirsty: bool = false
var is_injured: bool = false
var is_stressed: bool = false

# Pembatas Aksi Harian
var door_used_today: bool = false
var radio_used_today: bool = false
var game_played_today: bool = false
var use_weapon_on_loot: bool = true
var cctv_scouted_today: bool = false
var cctv_scanned_cams: Array[String] = []
var cctv_diverted_room: String = ""
var radar_calibrated_today: bool = false
var chapter_prop_used_today: bool = false
var window_recon_rewarded_today: bool = false
var char_chat_used_today: bool = false
var used_morning_event_ids: Array[String] = []

var inventory: Dictionary = {
	"food": 3,
	"water": 3,
	"medkit": 1,
	"weapon": true,
	"has_radio": false,
	"game_console": true,
	"rat_poison": 1,
	"toolkit": 1
}

# Catatan Buku Log (3 Tab: 0 = Log, 1 = Logistik, 2 = Event Kamar)
var notebook_page: int = 0
var morning_diary_text: String = ""
var morning_diary_bilingual: Dictionary = {"id": "", "en": ""}
var active_carryover_bi: Dictionary = {"id": "", "en": ""}
var last_action_note: String = ""
var last_action_bilingual: Dictionary = {"id": "", "en": ""}
var daily_item_changes: Array[String] = []
var daily_item_changes_bi: Array[Dictionary] = []
var last_night_summary_bi: Dictionary = {"id": "", "en": ""}
var visited_rooms: Dictionary = {}

# Event Dalam Kamar (Tab 3 Buku Catatan) — Muncul Random Setelah Hari ke-2
var current_room_event: Dictionary = {}
var room_event_resolved: bool = true
var room_event_result_text: String = ""
var last_room_event_id: String = ""
var last_room_event_stage: int = 0

# Anti-Loop Event Malam
var used_night_event_ids: Array[String] = []
var last_night_npc_id: String = ""

# Tahapan Multi-Ending & Evolusi Kamar Saling Terhubung
var quest_flags: Dictionary = {
	"has_keycard_405": false,
	"unlocked_405": false,
	"has_roof_flare": false,
	"heli_signal_sent": false,
	"has_vaccine_case": false,
	"hazmat_signal_sent": false,
	"siska_trust": 0,
	"has_sewer_map": false,
	"has_bolt_cutter": false
}
var room_visit_counts: Dictionary = {
	"401": 0,
	"402": 0,
	"403": 0,
	"405": 0,
	"corridor": 0
}
var active_explore: Dictionary = {}

# Pemetaan Stage (1..11) ke Hari Kalender (Time-Skip Minggu ke-2 menuju Day 30!)
const STAGE_PROGRESSION: Dictionary = {
	1: {
		"calendar_day": 1,
		"skip_label": "",
		"skip_label_en": "",
		"level": 1,
		"level_name": "☣ LVL 1",
		"loot_safe_chance": 0.52,
		"loot_rare_chance": 0.80,
		"ambush_damage": 20,
		"night_hunger_hit": 16,
		"night_thirst_hit": 18,
		"night_sanity_hit": 5,
		"night_barricade_decay": 5,
		"diary": "Wabah zombie melumpuhkan kota dan mengepung apartemen ini. Aku mengunci diri di Kamar 404 dengan stok makanan dan air yang seimbang di lemari.",
		"diary_en": "A zombie outbreak crippled the city and surrounded this apartment. I locked myself inside Room 404 with balanced rations and water on the shelf."
	},
	2: {
		"calendar_day": 2,
		"skip_label": "",
		"skip_label_en": "",
		"level": 1,
		"level_name": "☣ LVL 1",
		"loot_safe_chance": 0.48,
		"loot_rare_chance": 0.76,
		"ambush_damage": 20,
		"night_hunger_hit": 16,
		"night_thirst_hit": 18,
		"night_sanity_hit": 6,
		"night_barricade_decay": 6,
		"diary": "Erangan zombie mulai terdengar dari tangga lantai bawah. Asap kebakaran gedung sebelah memancing hama tikus keluar dari saluran pipa.",
		"diary_en": "Zombie groans echo up from the lower stairwell. Smoke from the neighboring building is driving sewer rats out of the wall pipes."
	},
	3: {
		"calendar_day": 3,
		"skip_label": "",
		"skip_label_en": "",
		"level": 2,
		"level_name": "☣ LVL 2",
		"loot_safe_chance": 0.44,
		"loot_rare_chance": 0.70,
		"ambush_damage": 22,
		"night_hunger_hit": 18,
		"night_thirst_hit": 20,
		"night_sanity_hit": 8,
		"night_barricade_decay": 8,
		"diary": "Pompa air utama apartemen mati total akibat zombie merusak ruang mesin bawah. Beberapa penghuni Lantai 4 yang tergigit kini berkeliaran di koridor.",
		"diary_en": "The main water pump failed after infected damaged the basement machinery. Several bitten 4th-floor tenants are now wandering the corridor."
	},
	4: {
		"calendar_day": 4,
		"skip_label": "",
		"skip_label_en": "",
		"level": 2,
		"level_name": "☣ LVL 2",
		"loot_safe_chance": 0.40,
		"loot_rare_chance": 0.66,
		"ambush_damage": 24,
		"night_hunger_hit": 18,
		"night_thirst_hit": 20,
		"night_sanity_hit": 9,
		"night_barricade_decay": 10,
		"diary": "Suara dobrakan pintu dan geraman zombie menggema dari ujung lorong Lantai 4. Pastikan selalu membawa Pipa Besi saat membuka pintu keluar.",
		"diary_en": "Bashing doors and zombie snarls echo down Floor 4's hallway. Always keep your Iron Pipe ready before stepping outside."
	},
	5: {
		"calendar_day": 5,
		"skip_label": "",
		"skip_label_en": "",
		"level": 3,
		"level_name": "☣ LVL 3",
		"loot_safe_chance": 0.36,
		"loot_rare_chance": 0.62,
		"ambush_damage": 26,
		"night_hunger_hit": 19,
		"night_thirst_hit": 21,
		"night_sanity_hit": 12,
		"night_barricade_decay": 12,
		"diary": "Uap pipa ventilasi bercampur bau bangkai dari koridor membuat pikiran tertekan. Mainkan konsol Game di meja atau nyalakan Radio agar tetap tenang.",
		"diary_en": "Stale vent fumes mixed with the stench from the hallway wear down your mind. Play the handheld console or tune the Radio to stay grounded."
	},
	6: {
		"calendar_day": 6,
		"skip_label": "",
		"skip_label_en": "",
		"level": 3,
		"level_name": "☣ LVL 3",
		"loot_safe_chance": 0.34,
		"loot_rare_chance": 0.58,
		"ambush_damage": 28,
		"night_hunger_hit": 20,
		"night_thirst_hit": 22,
		"night_sanity_hit": 12,
		"night_barricade_decay": 12,
		"diary": "Lampu koridor Lantai 4 padam sepenuhnya. Langkah kaki zombie terdengar menyeret tubuhnya melewati depan kamar sepanjang malam.",
		"diary_en": "The 4th-floor corridor lights died completely. Dragging footsteps scraped past Room 404 all night long."
	},
	7: {
		"calendar_day": 7,
		"skip_label": "",
		"skip_label_en": "",
		"level": 4,
		"level_name": "☣ LVL 4",
		"loot_safe_chance": 0.30,
		"loot_rare_chance": 0.54,
		"ambush_damage": 30,
		"night_hunger_hit": 20,
		"night_thirst_hit": 22,
		"night_sanity_hit": 14,
		"night_barricade_decay": 14,
		"diary": "Hari ke-7! Sirene Zona Merah meraung—zombie di luar mengalami mutasi dan bergerak jauh lebih agresif di lorong gelap.",
		"diary_en": "Day 7! Red Zone sirens wail—mutated infected outside are hunting much more aggressively in the dark."
	},
	8: {
		"calendar_day": 8,
		"skip_label": "",
		"skip_label_en": "",
		"level": 4,
		"level_name": "☣ LVL 4",
		"loot_safe_chance": 0.28,
		"loot_rare_chance": 0.52,
		"ambush_damage": 32,
		"night_hunger_hit": 21,
		"night_thirst_hit": 23,
		"night_sanity_hit": 15,
		"night_barricade_decay": 16,
		"diary": "Hari ke-8! Sebagian besar gedung telah dikuasai zombie, hanya segelintir penyintas yang masih bertahan dengan sisa logistik.",
		"diary_en": "Day 8! Most of the building has fallen to the horde, leaving only a handful of survivors rationing whatever remains."
	},
	9: {
		"calendar_day": 9,
		"skip_label": "",
		"skip_label_en": "",
		"level": 5,
		"level_name": "☣ LVL 5",
		"loot_safe_chance": 0.25,
		"loot_rare_chance": 0.48,
		"ambush_damage": 34,
		"night_hunger_hit": 22,
		"night_thirst_hit": 24,
		"night_sanity_hit": 17,
		"night_barricade_decay": 20,
		"diary": "Hari ke-9! Raungan ratusan zombie mengguncang jalur keluar. Malam ini kepungan puncak—perkuat barikade & senjatamu!",
		"diary_en": "Day 9! Hundreds of infected shake the exit corridor. Tonight is the peak siege—reinforce your barricade and weapon!"
	},
	10: {
		"calendar_day": 10,
		"skip_label": "",
		"skip_label_en": "",
		"level": 5,
		"level_name": "☣ LVL 5",
		"loot_safe_chance": 0.35,
		"loot_rare_chance": 0.65,
		"ambush_damage": 35,
		"night_hunger_hit": 22,
		"night_thirst_hit": 24,
		"night_sanity_hit": 18,
		"night_barricade_decay": 22,
		"diary": "Hari ke-10 — HARI PENENTUAN CHAPTER! Bertahanlah melewati malam terakhir ini atau aktifkan rute evakuasi untuk membuka Chapter berikutnya!",
		"diary_en": "Day 10 — CHAPTER FINALE! Survive this final night or trigger an evacuation route to unlock the next Chapter!"
	}
}

func _ready() -> void:
	load_meta_data()
	start_new_game("Raka", false)

# =========================================================================
# META DATA PERMANEN: GALERI KOLEKSI ENDING & PENGATURAN VOLUME AUDIO
# =========================================================================
func load_meta_data() -> void:
	if not FileAccess.file_exists(META_PATH):
		return
	var f := FileAccess.open(META_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	if typeof(parsed.get("unlocked_endings")) == TYPE_DICTIONARY:
		unlocked_endings = parsed["unlocked_endings"]
	if typeof(parsed.get("completed_chapters")) == TYPE_DICTIONARY:
		completed_chapters = parsed["completed_chapters"]
	if typeof(parsed.get("chapter_best_endings")) == TYPE_DICTIONARY:
		chapter_best_endings = parsed["chapter_best_endings"]
	bgm_volume = clampf(float(parsed.get("bgm_volume", 0.75)), 0.0, 1.0)
	sfx_volume = clampf(float(parsed.get("sfx_volume", 0.85)), 0.0, 1.0)
	fullscreen_pref = bool(parsed.get("fullscreen_pref", false))
	var saved_lang := str(parsed.get("language", "id"))
	language = "en" if saved_lang == "en" else "id"
	highest_unlocked_chapter = clampi(int(parsed.get("highest_unlocked_chapter", 1)), 1, 5)

func save_meta_data() -> void:
	var payload := {
		"unlocked_endings": unlocked_endings,
		"completed_chapters": completed_chapters,
		"chapter_best_endings": chapter_best_endings,
		"bgm_volume": bgm_volume,
		"sfx_volume": sfx_volume,
		"fullscreen_pref": fullscreen_pref,
		"language": language,
		"highest_unlocked_chapter": highest_unlocked_chapter
	}
	var f := FileAccess.open(META_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload))

func unlock_ending_in_gallery(ending_key: String) -> void:
	unlocked_endings[ending_key] = {
		"unlocked": true,
		"day": day
	}
	save_meta_data()

func is_ending_unlocked(ending_key: String) -> bool:
	if not unlocked_endings.has(ending_key):
		return false
	var entry = unlocked_endings[ending_key]
	if typeof(entry) == TYPE_DICTIONARY:
		return bool(entry.get("unlocked", false))
	return bool(entry)

func get_ending_unlocked_day(ending_key: String) -> int:
	if not unlocked_endings.has(ending_key):
		return 1
	var entry = unlocked_endings[ending_key]
	if typeof(entry) == TYPE_DICTIONARY:
		return int(entry.get("day", 1))
	return 1

func get_unlocked_endings_count() -> int:
	var cnt := 0
	for item in ENDINGS_CATALOG:
		if is_ending_unlocked(str(item["id"])):
			cnt += 1
	return cnt

func get_character_visual_state() -> String:
	if is_injured or health <= 55:
		return "injured"
	if is_stressed or sanity <= 45:
		return "stressed"
	if is_hungry or is_thirsty or hunger <= 50 or thirst <= 50:
		return "hungry"
	return "normal"

func is_in_critical_danger() -> bool:
	return (health <= 40) or (barricade <= 25) or (is_injured and (is_hungry or is_thirsty))

func get_neighbor_402_name() -> String:
	return "Dani" if selected_character == "siska" else "Siska"

func apply_combat_damage(raw_dmg: int) -> int:
	if selected_character == "bima":
		return maxi(5, int(round(float(raw_dmg) * 0.75)))
	return raw_dmg

func get_day_phase_label() -> String:
	if is_night_time or action_points <= 0:
		return L("🌙 MALAM • Waktunya Istirahat", "🌙 NIGHT • Time to Rest")
	if action_points >= max_action_points:
		return L("☀️ PAGI • ⚡ Aksi: %d/%d", "☀️ MORNING • ⚡ AP: %d/%d") % [action_points, max_action_points]
	if action_points == 2:
		return L("🌤️ SIANG • ⚡ Aksi: %d/%d", "🌤️ NOON • ⚡ AP: %d/%d") % [action_points, max_action_points]
	return L("🌆 SORE • ⚡ Aksi: %d/%d", "🌆 DUSK • ⚡ AP: %d/%d") % [action_points, max_action_points]

func get_qualitative_status_bb() -> String:
	var hp_lbl := "[color=#15803d]%s[/color]" % L("Prima", "Healthy") if health >= 80 else ("[color=#b45309]%s[/color]" % L("Terluka", "Injured") if health >= 45 else "[color=#b91c1c]%s[/color]" % L("Kritis!", "Critical!"))
	var hun_lbl := "[color=#15803d]%s[/color]" % L("Kenyang", "Full") if hunger > 60 else ("[color=#b45309]%s[/color]" % L("Mulai Lapar", "Peckish") if hunger > 30 else "[color=#b91c1c]%s[/color]" % L("Kelaparan!", "Starving!"))
	var thi_lbl := "[color=#15803d]%s[/color]" % L("Terhidrasi", "Hydrated") if thirst > 60 else ("[color=#b45309]%s[/color]" % L("Mulai Haus", "Parched") if thirst > 30 else "[color=#b91c1c]%s[/color]" % L("Dehidrasi!", "Dehydrated!"))
	var san_lbl := "[color=#15803d]%s[/color]" % L("Tenang", "Calm") if sanity > 60 else ("[color=#b45309]%s[/color]" % L("Tegang", "Tense") if sanity > 35 else "[color=#b91c1c]%s[/color]" % L("Panik!", "Panicked!"))
	return L("❤️ Tubuh: %s  |  🍲 Perut: %s  |  💧 Air: %s  |  🧠 Mental: %s", "❤️ Body: %s  |  🍲 Hunger: %s  |  💧 Thirst: %s  |  🧠 Sanity: %s") % [hp_lbl, hun_lbl, thi_lbl, san_lbl]

func get_survivor_speech_line() -> String:
	var ch: int = current_chapter
	if has_unresolved_room_event():
		return L("⚠️ Ada gangguan (%s) di %s! Sebaiknya bereskan sebelum tidur.", "⚠️ There's an issue (%s) at %s! Better handle it before sleeping.") % [str(current_room_event.get("title", L("hama", "hazard"))).capitalize(), get_home_name()]
	if is_injured or health <= 55:
		return L("Aduh... luka ini perih sekali. Butuh P3K secepatnya.", "Ow... these wounds hurt badly. I need a Medkit soon.")
	if is_thirsty or thirst <= 50:
		var water_spot: String = L("tas ekspedisi", "expedition pack") if ch == 4 else L("rak penyimpanan", "supply rack")
		return L("Tenggorokanku kering... Air bersih di %s masih ada?", "My throat is dry... Is there any clean water left in the %s?") % water_spot
	if is_hungry or hunger <= 50:
		return L("Perutku berbunyi keras. Sepertinya aku harus makan 1 kaleng sup.", "My stomach is growling. Maybe I should eat a can of soup.")
	if is_stressed or sanity <= 45:
		var vibe_s: String = L("Hujan badai di atap ini bikin tegang...", "This storm rattling the rooftop gives me chills...") if ch == 4 else (L("Dengung pipa gelap basement ini bikin merinding...", "These echoing basement pipes give me chills...") if ch == 3 else (L("Sirene zona karantina ini bikin stres...", "These nonstop quarantine sirens wear on my nerves...") if ch >= 5 else (L("Aula lobi gelap ini bikin merinding...", "This darkened lobby gives me chills...") if ch == 2 else L("Keheningan lorong ini bikin merinding...", "The silence in the hallway gives me chills..."))))
		return L("%s Main game atau nyalakan radio bisa membantu.", "%s Playing the console or tuning the radio might help.") % vibe_s
	if barricade <= 35:
		if ch == 4:
			return L("Pasak tenda & palka atap mulai goyah! Kita harus memperkuat pengaman hari ini.", "Tent anchors & roof hatch are loosening! We need to reinforce our defenses today.")
		return adapt_text_for_chapter(L("Pengaman Pintu 404 mulai goyah! Kita harus memperkuat barikade hari ini.", "Door 404's barricade is loosening! We need to reinforce it today."))
	if is_night_time:
		var rest_s: String = L("dalam tenda shelter", "inside the shelter tent") if ch == 4 else (L("velbed", "folding cot") if ch in [2, 5] else (L("matras basement", "utility bunk") if ch == 3 else L("kasur", "bed")))
		return L("Sudah malam di luar sana... Sebaiknya istirahat di %s.", "It's dark outside now... Better get some rest on the %s.") % rest_s
	if bool(quest_flags.get("has_vaccine_case", false)):
		return L("Koper Sampel Vaksin sudah aman! Serahkan ke %s atau panggil Hazmat lewat Radio!", "The Vaccine Case is secure! Deliver it to %s or hail Hazmat on the Radio!") % get_slot_code("405")
	if bool(quest_flags.get("has_sewer_map", false)) and bool(quest_flags.get("has_bolt_cutter", false)):
		return L("Peta & Pemotong Rantai sudah siap! Ayo jemput %s di %s!", "Map & Bolt Cutter ready! Let's meet %s at %s!") % [get_neighbor_402_name(), get_slot_code("402")]
	if bool(quest_flags.get("has_roof_flare", false)) and bool(inventory.get("has_radio", false)):
		return L("Radio & Suar Atap lengkap! Nyalakan Radio mulai Day 5 untuk evakuasi helikopter!", "Radio & Roof Flare complete! Tune the Radio from Day 5 onward for chopper rescue!")
	match selected_character:
		"siska":
			if ch >= 5:
				return L("Tetap tenang dan jaga kebersihan luka. Kita pasti lolos keluar zona karantina!", "Stay calm and keep wounds clean. We will escape this quarantine zone alive!")
			return L("Tetap tenang dan jaga kebersihan luka. Kita pasti selamat keluar dari tempat ini!", "Stay calm and keep wounds clean. We will make it out of here alive!")
		"bima":
			return adapt_text_for_chapter(L("Selama Pipa Besi ini di tanganku, tak ada yang bakal menembus Pintu 404 dengan mudah.", "As long as this Iron Pipe is in my hand, nobody is breaking through Door 404 easily."))
		_:
			return adapt_text_for_chapter(L("Kamar 404 masih aman untuk hari ini. Ayo cek akses keluar atau Buku Catatan!", "Room 404 is holding steady today. Let's check the exit or our Notebook!"))

func get_run_stats_summary() -> String:
	return L("Ruangan Dijelajahi: %d  •  Ancaman Dilumpuhkan: %d  •  Instalasi Dirakit: %d  •  Intip Pintu: %d", "Rooms Explored: %d  •  Threats Defeated: %d  •  Upgrades Crafted: %d  •  Door Peeks: %d") % [
		int(run_stats.get("rooms_explored", 0)),
		int(run_stats.get("enemies_defeated", 0)),
		int(run_stats.get("items_crafted", 0)),
		int(run_stats.get("peeks_used", 0))
	]

# Helper BBCode ikon SVG inline agar ikon TIDAK PERNAH HILANG di RichTextLabel Godot!
func ico(item_key: String, sz: int = 20) -> String:
	var path_map := {
		"food": ("res://assets/props/soup_en.svg" if language == "en" else "res://assets/props/soup.svg"),
		"water": "res://assets/props/water.svg",
		"medkit": "res://assets/props/medkit.svg",
		"poison": "res://assets/props/prop_poison.svg",
		"toolkit": "res://assets/props/prop_toolkit.svg",
		"pipe": "res://assets/props/prop_pipe.svg",
		"radio": "res://assets/props/prop_radio.svg",
		"game": "res://assets/props/prop_game.svg",
		"keycard": "res://assets/props/prop_keycard.svg",
		"flare": "res://assets/props/prop_flare.svg",
		"vaccine": "res://assets/props/prop_vaccine.svg",
		"cutter": "res://assets/props/prop_cutter.svg",
		"rain": "res://assets/props/prop_rain_catcher.svg",
		"alarm": "res://assets/props/prop_tin_alarm.svg"
	}
	if path_map.has(item_key):
		return "[img=%dx%d]%s[/img]" % [sz, sz, path_map[item_key]]
	return ""

func get_stage_config(target_stage: int = -1) -> Dictionary:
	var st := stage if target_stage < 0 else target_stage
	var clamped_st := clampi(st, 1, max_stages)
	return STAGE_PROGRESSION[clamped_st]

func get_current_level() -> int:
	return int(get_stage_config()["level"])

func get_level_name() -> String:
	return str(get_stage_config()["level_name"])

func get_level_color() -> Color:
	match get_current_level():
		1:
			return Color(0.29, 0.87, 0.50, 1.0)
		2:
			return Color(0.98, 0.80, 0.08, 1.0)
		3:
			return Color(0.98, 0.57, 0.24, 1.0)
		4:
			return Color(0.97, 0.44, 0.44, 1.0)
		_:
			return Color(0.94, 0.20, 0.20, 1.0)

func has_unresolved_room_event() -> bool:
	return (not current_room_event.is_empty()) and (not room_event_resolved)

func get_room_event_severity() -> String:
	if not has_unresolved_room_event():
		return "none"
	return str(current_room_event.get("severity", "warning"))

func _refresh_status_flags() -> void:
	is_hungry = (hunger <= 50)
	is_thirsty = (thirst <= 50)
	if health <= 65:
		is_injured = true
	elif health >= 90:
		is_injured = false
	if sanity <= 45:
		is_stressed = true
	elif sanity >= 60:
		is_stressed = false

func get_ending_scene_svg_path() -> String:
	match end_id:
		"helicopter":
			return "res://assets/endings/ending_helicopter.svg"
		"hazmat":
			return "res://assets/endings/ending_hazmat.svg"
		"tunnel":
			return "res://assets/endings/ending_tunnel.svg"
		"day30":
			return "res://assets/endings/ending_day30.svg"
		_:
			return "res://assets/endings/ending_gameover.svg"

func _check_immediate_death(cause_msg: String) -> bool:
	if health <= 0 and not is_game_over and not is_victory:
		health = 0
		has_active_session = false
		is_game_over = true
		end_id = "gameover"
		end_badge = adapt_text_for_chapter(L("BAD ENDING • GUGUR DALAM KARANTINA", "BAD ENDING • FALLEN IN QUARANTINE"))
		end_steps_bb = "[color=#f87171]%s[/color]" % L("✖ Nyawa habis sebelum rute pelarian selesai dijalankan", "✖ Lost all health before finishing an escape route")
		end_title = L("TEWAS DI %s (DAY %d)", "FALLEN AT %s (DAY %d)") % [get_home_name().to_upper(), day]
		end_summary = adapt_text_for_chapter(cause_msg)
		unlock_ending_in_gallery("gameover")
		clear_save_game()
		state_updated.emit()
		game_ended.emit(false, end_title, end_summary)
		return true
	return false

func trigger_victory_state(title_str: String, summary_str: String, ending_key: String = "helicopter", badge_str: String = "", steps_bb: String = "") -> void:
	if is_game_over or is_victory:
		return
	has_active_session = false
	is_victory = true
	end_id = ending_key
	end_badge = badge_str
	end_steps_bb = steps_bb
	end_title = title_str
	end_summary = summary_str
	if current_chapter < 5:
		highest_unlocked_chapter = maxi(highest_unlocked_chapter, current_chapter + 1)
	completed_chapters[str(current_chapter)] = true
	var ch_key := str(current_chapter)
	var prev_best := str(chapter_best_endings.get(ch_key, ""))
	if prev_best.is_empty() or prev_best == "day30":
		chapter_best_endings[ch_key] = ending_key
	unlock_ending_in_gallery(ending_key)
	clear_save_game()
	state_updated.emit()
	game_ended.emit(true, end_title, end_summary)

func trigger_game_over_state(summary_str: String) -> void:
	if is_game_over or is_victory:
		return
	health = 0
	has_active_session = false
	is_game_over = true
	end_id = "gameover"
	end_badge = L("BAD ENDING • GUGUR DI %s", "BAD ENDING • FALLEN AT %s") % get_home_name().to_upper()
	end_steps_bb = "[color=#f87171]%s[/color]" % L("✖ Gagal bertahan hidup hingga tahap evakuasi selesai", "✖ Failed to survive until evacuation was completed")
	end_title = L("TEWAS DI %s (DAY %d)", "FALLEN AT %s (DAY %d)") % [get_home_name().to_upper(), day]
	end_summary = adapt_text_for_chapter(summary_str)
	unlock_ending_in_gallery("gameover")
	clear_save_game()
	state_updated.emit()
	game_ended.emit(false, end_title, end_summary)

func _translate_item_change_tag(bb_entry: String, target_lang: String) -> String:
	var pairs := [
		["(Dibagi 2)", "(Split 1/2)"],
		["Penampung Air Hujan", "Rain Catcher"],
		["Alarm Kaleng", "Tin Alarm"],
		["Filter Uap", "Vent Filter"],
		["Perangkap Tikus", "Rat Trap"],
		["Tahan Ledakan", "Blast Armor"],
		["Panel Surya", "Solar Panel"],
		["Peta Jalur Atap", "Rooftop Escape Map"],
		["Peta Perimeter", "Perimeter Map"],
		["Peta Terowongan", "Tunnel Map"],
		["Komponen Radio", "Radio Parts"],
		["Sinyal Radio", "Radio Signal"],
		["Kartu Akses", "Keycard"],
		["Suar Atap", "Rooftop Flare"],
		["Sampel Vaksin", "Vaccine Case"],
		["Pemotong Rantai", "Bolt Cutter"],
		["Luka Sembuh", "Wounds Healed"],
		["Air Filter", "Filtered Water"],
		["Air Hujan", "Rainwater"],
		["Perkakas", "Toolkit"],
		["Terluka", "Injured"],
		["Pipa Baja", "Steel Pipe"],
		["Waras", "Sanity"],
		["Racun", "Poison"],
		["Baterai", "Cell"],
		["Sup", "Soup"],
		["Air", "Water"],
		["P3K", "Medkit"],
		["Pipa", "Pipe"]
	]
	var out := bb_entry
	for p in pairs:
		var a := str(p[0])
		var b := str(p[1])
		if target_lang == "en":
			out = out.replace(a, b)
		else:
			out = out.replace(b, a)
	return out

func record_item_change(bb_entry: String, en_entry: String = "") -> void:
	var id_e := _translate_item_change_tag(bb_entry, "id") if en_entry.is_empty() else bb_entry
	var en_e := _translate_item_change_tag(bb_entry, "en") if en_entry.is_empty() else en_entry
	daily_item_changes.append(en_e if language == "en" else id_e)
	daily_item_changes_bi.append({"id": id_e, "en": en_e})

func _set_custom_diary_bi(id_txt: String, en_txt: String) -> void:
	diary_mode = "custom"
	var id_a := adapt_text_for_chapter_lang(id_txt, "id")
	var en_a := adapt_text_for_chapter_lang(en_txt, "en")
	morning_diary_bilingual = {"id": id_a, "en": en_a}
	morning_diary_text = en_a if language == "en" else id_a

func _set_action_note_bi(id_txt: String, en_txt: String) -> void:
	var id_a := adapt_text_for_chapter_lang(id_txt, "id")
	var en_a := adapt_text_for_chapter_lang(en_txt, "en")
	last_action_bilingual = {"id": id_a, "en": en_a}
	last_action_note = en_a if language == "en" else id_a

func get_daily_changes_summary() -> String:
	if daily_item_changes.is_empty():
		return "—"
	return "   ".join(daily_item_changes)

# =========================================================================
# SAVE / LOAD / CONTINUE SYSTEM (user://room404_save.json)
# =========================================================================
func has_save_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	return not bool(parsed.get("is_game_over", false)) and not bool(parsed.get("is_victory", false))

func get_saved_day_number() -> int:
	if not has_save_game():
		return 1
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		return int(parsed.get("day", 1))
	return 1

func save_game() -> void:
	if is_game_over or is_victory or not has_active_session:
		return
	var data := {
		"stage": stage,
		"day": day,
		"current_chapter": current_chapter,
		"last_time_skip_note": last_time_skip_note,
		"player_name": player_name,
		"selected_character": selected_character,
		"is_night_time": is_night_time,
		"room_lamp_on": room_lamp_on,
		"lamp_comfort_used_today": lamp_comfort_used_today,
		"health": health,
		"sanity": sanity,
		"hunger": hunger,
		"thirst": thirst,
		"barricade": barricade,
		"weapon_durability": weapon_durability,
		"max_weapon_durability": max_weapon_durability,
		"crafted_upgrades": crafted_upgrades,
		"is_hungry": is_hungry,
		"is_thirsty": is_thirsty,
		"is_injured": is_injured,
		"is_stressed": is_stressed,
		"door_used_today": door_used_today,
		"radio_used_today": radio_used_today,
		"game_played_today": game_played_today,
		"use_weapon_on_loot": use_weapon_on_loot,
		"cctv_scouted_today": cctv_scouted_today,
		"cctv_scanned_cams": cctv_scanned_cams,
		"cctv_diverted_room": cctv_diverted_room,
		"radar_calibrated_today": radar_calibrated_today,
		"chapter_prop_used_today": chapter_prop_used_today,
		"window_recon_rewarded_today": window_recon_rewarded_today,
		"char_chat_used_today": char_chat_used_today,
		"used_morning_event_ids": used_morning_event_ids,
		"inventory": inventory,
		"morning_diary_text": morning_diary_text,
		"morning_diary_bilingual": morning_diary_bilingual,
		"active_carryover_bi": active_carryover_bi,
		"last_action_note": last_action_note,
		"last_action_bilingual": last_action_bilingual,
		"daily_item_changes": daily_item_changes,
		"daily_item_changes_bi": daily_item_changes_bi,
		"visited_rooms": visited_rooms,
		"current_room_event": current_room_event,
		"room_event_resolved": room_event_resolved,
		"room_event_result_text": room_event_result_text,
		"last_room_event_id": last_room_event_id,
		"last_room_event_stage": last_room_event_stage,
		"used_night_event_ids": used_night_event_ids,
		"last_night_npc_id": last_night_npc_id,
		"quest_flags": quest_flags,
		"room_visit_counts": room_visit_counts,
		"is_scavenge_mode": is_scavenge_mode,
		"action_points": action_points,
		"diary_mode": diary_mode,
		"console_battery": console_battery,
		"console_high_scores": console_high_scores,
		"half_soup_open": half_soup_open,
		"night_watch_active": night_watch_active,
		"run_stats": run_stats,
		"is_game_over": is_game_over,
		"is_victory": is_victory
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data))

func load_game() -> bool:
	if not has_save_game():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY:
		return false

	stage = clampi(int(d.get("stage", 1)), 1, max_stages)
	day = clampi(int(d.get("day", stage)), 1, 10)
	current_chapter = clampi(int(d.get("current_chapter", 1)), 1, 5)
	last_time_skip_note = str(d.get("last_time_skip_note", ""))
	player_name = str(d.get("player_name", "Raka"))
	selected_character = str(d.get("selected_character", "raka"))
	is_night_time = bool(d.get("is_night_time", false))
	room_lamp_on = bool(d.get("room_lamp_on", false))
	lamp_comfort_used_today = bool(d.get("lamp_comfort_used_today", false))
	health = int(d.get("health", 100))
	sanity = int(d.get("sanity", 100))
	hunger = int(d.get("hunger", 75))
	thirst = int(d.get("thirst", 75))
	barricade = int(d.get("barricade", 80))
	max_weapon_durability = int(d.get("max_weapon_durability", 3))
	weapon_durability = int(d.get("weapon_durability", 3))
	crafted_upgrades = {
		"rain_catcher": false,
		"tin_alarm": false,
		"pipe_reinforced": false,
		"rat_trap": false,
		"vent_filter": false,
		"steel_barricade": false,
		"solar_booster": false
	}
	if typeof(d.get("crafted_upgrades")) == TYPE_DICTIONARY:
		for ck in d["crafted_upgrades"].keys():
			crafted_upgrades[ck] = bool(d["crafted_upgrades"][ck])
	if bool(crafted_upgrades.get("pipe_reinforced", false)):
		max_weapon_durability = 5
	is_hungry = bool(d.get("is_hungry", false))
	is_thirsty = bool(d.get("is_thirsty", false))
	is_injured = bool(d.get("is_injured", false))
	is_stressed = bool(d.get("is_stressed", false))
	door_used_today = bool(d.get("door_used_today", false))
	radio_used_today = bool(d.get("radio_used_today", false))
	game_played_today = bool(d.get("game_played_today", false))
	use_weapon_on_loot = bool(d.get("use_weapon_on_loot", true))
	cctv_scouted_today = bool(d.get("cctv_scouted_today", false))
	cctv_scanned_cams.clear()
	if typeof(d.get("cctv_scanned_cams")) == TYPE_ARRAY:
		for cs in d["cctv_scanned_cams"]:
			cctv_scanned_cams.append(str(cs))
	cctv_diverted_room = str(d.get("cctv_diverted_room", ""))
	radar_calibrated_today = bool(d.get("radar_calibrated_today", false))
	chapter_prop_used_today = bool(d.get("chapter_prop_used_today", false))
	window_recon_rewarded_today = bool(d.get("window_recon_rewarded_today", false))
	char_chat_used_today = bool(d.get("char_chat_used_today", false))
	used_morning_event_ids.clear()
	if typeof(d.get("used_morning_event_ids")) == TYPE_ARRAY:
		for mid in d["used_morning_event_ids"]:
			used_morning_event_ids.append(str(mid))

	if typeof(d.get("inventory")) == TYPE_DICTIONARY:
		for k in d["inventory"].keys():
			inventory[k] = d["inventory"][k]
	if not inventory.has("radio_parts"):
		inventory["radio_parts"] = 0 if bool(inventory.get("has_radio", false)) else 1
	if not inventory.has("power_cell"):
		inventory["power_cell"] = 0

	morning_diary_text = str(d.get("morning_diary_text", ""))
	if typeof(d.get("morning_diary_bilingual")) == TYPE_DICTIONARY:
		var mdb: Dictionary = d["morning_diary_bilingual"]
		morning_diary_bilingual = {"id": str(mdb.get("id", "")), "en": str(mdb.get("en", ""))}
	else:
		morning_diary_bilingual = {"id": "", "en": ""}
	if typeof(d.get("active_carryover_bi")) == TYPE_DICTIONARY:
		var acb: Dictionary = d["active_carryover_bi"]
		active_carryover_bi = {"id": str(acb.get("id", "")), "en": str(acb.get("en", ""))}
	else:
		active_carryover_bi = {"id": "", "en": ""}
	last_action_note = str(d.get("last_action_note", ""))
	if typeof(d.get("last_action_bilingual")) == TYPE_DICTIONARY:
		var lab: Dictionary = d["last_action_bilingual"]
		last_action_bilingual = {"id": str(lab.get("id", "")), "en": str(lab.get("en", ""))}
	else:
		last_action_bilingual = {"id": "", "en": ""}

	daily_item_changes.clear()
	if typeof(d.get("daily_item_changes")) == TYPE_ARRAY:
		for item in d["daily_item_changes"]:
			daily_item_changes.append(str(item))
	daily_item_changes_bi.clear()
	if typeof(d.get("daily_item_changes_bi")) == TYPE_ARRAY:
		for bi in d["daily_item_changes_bi"]:
			if typeof(bi) == TYPE_DICTIONARY:
				daily_item_changes_bi.append({"id": str(bi.get("id", "")), "en": str(bi.get("en", ""))})
	elif not daily_item_changes.is_empty():
		for item in daily_item_changes:
			daily_item_changes_bi.append({
				"id": _translate_item_change_tag(item, "id"),
				"en": _translate_item_change_tag(item, "en")
			})

	visited_rooms = d.get("visited_rooms", {}) if typeof(d.get("visited_rooms")) == TYPE_DICTIONARY else {}
	current_room_event = d.get("current_room_event", {}) if typeof(d.get("current_room_event")) == TYPE_DICTIONARY else {}
	room_event_resolved = bool(d.get("room_event_resolved", true))
	room_event_result_text = str(d.get("room_event_result_text", ""))
	last_room_event_id = str(d.get("last_room_event_id", ""))
	last_room_event_stage = int(d.get("last_room_event_stage", 0))

	used_night_event_ids.clear()
	if typeof(d.get("used_night_event_ids")) == TYPE_ARRAY:
		for eid in d["used_night_event_ids"]:
			used_night_event_ids.append(str(eid))
	last_night_npc_id = str(d.get("last_night_npc_id", ""))

	if typeof(d.get("quest_flags")) == TYPE_DICTIONARY:
		for qk in d["quest_flags"].keys():
			quest_flags[qk] = d["quest_flags"][qk]
	if typeof(d.get("room_visit_counts")) == TYPE_DICTIONARY:
		for rk in d["room_visit_counts"].keys():
			room_visit_counts[rk] = int(d["room_visit_counts"][rk])
	active_explore.clear()

	is_scavenge_mode = bool(d.get("is_scavenge_mode", false))
	action_points = clampi(int(d.get("action_points", 0 if is_night_time else max_action_points)), 0, max_action_points)
	diary_mode = str(d.get("diary_mode", "stage"))
	console_battery = clampi(int(d.get("console_battery", 85)), 0, 100)
	half_soup_open = bool(d.get("half_soup_open", false))
	night_watch_active = bool(d.get("night_watch_active", false))
	console_high_scores = {
		"sky_raid": 0,
		"zombie_hunt": 0,
		"dodge_404": 0,
		"brick_break": 0,
		"snake_404": 0,
		"meteor_dash": 0,
		"whack_rat": 0,
		"flappy_404": 0,
		"catch_drop": 0,
		"pong_404": 0
	}
	if typeof(d.get("console_high_scores")) == TYPE_DICTIONARY:
		for gk in d["console_high_scores"].keys():
			console_high_scores[gk] = int(d["console_high_scores"][gk])
	run_stats = {
		"rooms_explored": 0,
		"enemies_defeated": 0,
		"items_crafted": 0,
		"peeks_used": 0,
		"scavenge_grabbed": 0
	}
	if typeof(d.get("run_stats")) == TYPE_DICTIONARY:
		for sk in d["run_stats"].keys():
			run_stats[sk] = int(d["run_stats"][sk])

	has_active_session = true
	is_game_over = false
	is_victory = false
	end_id = "gameover"
	end_badge = ""
	end_steps_bb = ""
	end_title = ""
	end_summary = ""
	_refresh_room_event_labels()
	if diary_mode == "stage":
		morning_diary_text = _build_stage_morning_diary(stage)
	elif diary_mode == "scavenge":
		morning_diary_text = _build_scavenge_morning_diary()
	elif diary_mode == "custom" and not str(morning_diary_bilingual.get("id", "")).is_empty():
		morning_diary_text = str(morning_diary_bilingual.get(language, morning_diary_text))
	if not str(last_action_bilingual.get("id", "")).is_empty():
		last_action_note = str(last_action_bilingual.get(language, last_action_note))
	if daily_item_changes_bi.size() == daily_item_changes.size() and not daily_item_changes_bi.is_empty():
		for i in range(daily_item_changes_bi.size()):
			daily_item_changes[i] = str(daily_item_changes_bi[i].get(language, daily_item_changes[i]))
	state_updated.emit()
	return true

func clear_save_game() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

# =========================================================================
# START NEW GAME (STOK AWAL TERUKUR: 2 SUP & 2 AIR AGAR KELAPARAN/HAUS KERASA SEJAK DAY 1-2)
# =========================================================================
func start_new_game(custom_name: String = "Raka", should_save: bool = true, char_id: String = "raka", scavenge_mode: bool = false, chapter_num: int = -1) -> void:
	if chapter_num >= 1:
		current_chapter = clampi(chapter_num, 1, 5)
	var clean_name := custom_name.strip_edges()
	var valid_char := char_id if CHARACTER_PROFILES.has(char_id) else "raka"
	if clean_name.is_empty():
		clean_name = str(CHARACTER_PROFILES[valid_char]["name"]).capitalize()
	player_name = clean_name
	selected_character = valid_char
	is_scavenge_mode = scavenge_mode
	has_active_session = should_save

	run_stats = {
		"rooms_explored": 0,
		"enemies_defeated": 0,
		"items_crafted": 0,
		"peeks_used": 0,
		"scavenge_grabbed": 0
	}

	is_game_over = false
	is_victory = false
	end_id = "gameover"
	end_badge = ""
	end_steps_bb = ""
	end_title = ""
	end_summary = ""

	stage = 1
	day = 1
	last_time_skip_note = ""
	diary_mode = "stage"
	morning_diary_bilingual = {"id": "", "en": ""}
	last_action_bilingual = {"id": "", "en": ""}
	daily_item_changes_bi.clear()
	last_night_summary_bi = {"id": "", "en": ""}
	action_points = max_action_points
	peeked_this_night = false
	night_watch_active = false
	console_battery = 85
	half_soup_open = false
	is_night_time = false
	room_lamp_on = false
	lamp_comfort_used_today = false

	health = 100
	sanity = 100
	# Mulai dalam keadaan cukup waspada (62%) agar perlu mencari makan/minum sebelum Day 3!
	hunger = 62
	thirst = 62
	barricade = 100 if valid_char == "bima" else 80
	max_weapon_durability = 4 if valid_char == "bima" else 3
	weapon_durability = max_weapon_durability
	crafted_upgrades = {
		"rain_catcher": false,
		"tin_alarm": false,
		"pipe_reinforced": false,
		"rat_trap": false,
		"vent_filter": false,
		"steel_barricade": false,
		"solar_booster": false
	}

	is_hungry = false
	is_thirsty = false
	is_injured = false
	is_stressed = false

	door_used_today = false
	radio_used_today = false
	game_played_today = false
	cctv_scouted_today = false
	cctv_scanned_cams.clear()
	cctv_diverted_room = ""
	radar_calibrated_today = false
	chapter_prop_used_today = false
	window_recon_rewarded_today = false
	char_chat_used_today = false
	used_morning_event_ids.clear()
	use_weapon_on_loot = true
	active_carryover_bi = {"id": "", "en": ""}
	visited_rooms.clear()
	active_explore.clear()

	quest_flags = {
		"has_keycard_405": false,
		"unlocked_405": false,
		"has_roof_flare": false,
		"heli_signal_sent": false,
		"has_vaccine_case": false,
		"hazmat_signal_sent": false,
		"siska_trust": 0,
		"has_sewer_map": false,
		"has_bolt_cutter": false
	}
	room_visit_counts = {
		"401": 0,
		"402": 0,
		"403": 0,
		"405": 0,
		"corridor": 0
	}

	# Mode Panik 15 Detik dimulai dari modal minimal (agar pemain menyambar barang sendiri),
	# sedangkan Mode Standar memakai stok awal seimbang + bonus karakter!
	var start_food := 1 if scavenge_mode else 2
	var start_water := 1 if scavenge_mode else 2
	var start_medkit := (1 if valid_char == "siska" else 0) if scavenge_mode else (2 if valid_char == "siska" else 1)
	var start_poison := 0 if scavenge_mode else 1
	var start_toolkit := (1 if valid_char == "raka" else 0) if scavenge_mode else (2 if valid_char == "raka" else 1)
	var start_radio_parts := 2 if valid_char == "raka" else 1
	var start_power_cell := 0 if scavenge_mode else 1
	if current_chapter == 2:
		start_power_cell += 1
	elif current_chapter == 3:
		start_poison += 1
	elif current_chapter == 4:
		start_water += 1
	elif current_chapter == 5:
		start_medkit += 1

	# Chapter Mastery & Campaign Carry-Over (Hanya dari Chapter yang benar-benar ditamatkan)
	var perk_tags_id: Array[String] = []
	var perk_tags_en: Array[String] = []
	if current_chapter >= 2 and is_chapter_completed(1):
		start_food += 1
		start_radio_parts = mini(3, start_radio_parts + 1)
		perk_tags_id.append("Lintas Ch.1: +1 Sup & +1 Part Radio")
		perk_tags_en.append("Ch.1 Carry-Over: +1 Soup & +1 Radio Part")
	if current_chapter >= 3 and is_chapter_completed(2):
		barricade = clampi(barricade + 10, 0, 100)
		console_battery = clampi(console_battery + 10, 0, 100)
		perk_tags_id.append("Lintas Ch.2: +10% Barikade & Baterai")
		perk_tags_en.append("Ch.2 Carry-Over: +10% Barricade & Battery")
	if current_chapter >= 4 and is_chapter_completed(3):
		start_medkit += 1
		perk_tags_id.append("Lintas Ch.3: +1 P3K")
		perk_tags_en.append("Ch.3 Carry-Over: +1 Medkit")
	if current_chapter >= 5 and is_chapter_completed(4):
		start_water += 1
		start_toolkit += 1
		perk_tags_id.append("Lintas Ch.4: +1 Air & +1 Perkakas")
		perk_tags_en.append("Ch.4 Carry-Over: +1 Water & +1 Toolkit")
	if not perk_tags_id.is_empty():
		var prev_end: String = str(chapter_best_endings.get(str(current_chapter - 1), ""))
		var route_id: String = ""
		var route_en: String = ""
		if current_chapter >= 2 and is_chapter_completed(current_chapter - 1) and not prev_end.is_empty():
			route_id = " [Rute Ch.%d: %s]" % [current_chapter - 1, prev_end.to_upper()]
			route_en = " [Ch.%d Route: %s]" % [current_chapter - 1, prev_end.to_upper()]
		active_carryover_bi = {
			"id": "\n\n[color=#15803d][b]🎖️ Bonus Lintas Chapter%s:[/b] %s[/color]" % [route_id, " • ".join(perk_tags_id)],
			"en": "\n\n[color=#15803d][b]🎖️ Campaign Carry-Over%s:[/b] %s[/color]" % [route_en, " • ".join(perk_tags_en)]
		}

	inventory = {
		"food": start_food,
		"water": start_water,
		"medkit": start_medkit,
		"weapon": true,
		"has_radio": false,
		"radio_parts": start_radio_parts,
		"power_cell": start_power_cell,
		"game_console": true,
		"rat_poison": start_poison,
		"toolkit": start_toolkit
	}

	_clear_daily_changes()
	record_item_change(L("%s Sup +%d", "%s Soup +%d") % [ico("food"), start_food])
	record_item_change(L("%s Air +%d", "%s Water +%d") % [ico("water"), start_water])
	if start_medkit > 0:
		record_item_change(L("%s P3K +%d", "%s Medkit +%d") % [ico("medkit"), start_medkit])
	record_item_change(L("%s Pipa %d/%d", "%s Pipe %d/%d") % [ico("pipe"), weapon_durability, max_weapon_durability])
	if start_poison > 0:
		record_item_change(L("%s Racun +%d", "%s Poison +%d") % [ico("poison"), start_poison])
	if start_toolkit > 0:
		record_item_change(L("%s Perkakas +%d", "%s Toolkit +%d") % [ico("toolkit"), start_toolkit])

	morning_diary_text = _build_stage_morning_diary(1)
	last_action_note = L("☀️ Pagi Hari ke-1.", "☀️ Morning of Day 1.")
	last_room_event_id = ""
	last_room_event_stage = 0
	used_night_event_ids.clear()
	last_night_npc_id = ""
	_generate_daily_room_event()
	if should_save:
		save_game()
	state_updated.emit()

func _clear_daily_changes() -> void:
	daily_item_changes.clear()
	daily_item_changes_bi.clear()

func _get_stage_diary_body_lang(target_st: int, lang_code: String) -> String:
	var st_i: int = clampi(target_st, 1, max_stages)
	if current_chapter == 2:
		var c2_id := [
			"Pemadaman total melanda apartemen. Aku mundur ke Pos Lobi Bawah dan mengunci rolling door sebelum gerombolan luar menerobos halaman depan.",
			"Layar CCTV Pos Lobi berkedip redup. Beberapa pelari cepat berkeliaran di jalanan depan kaca lobi sambil sesekali menabrak pagar besi.",
			"Sekring cadangan lobi mulai melemah. Periksa Ruang Satpam 101 atau Kantin Lobi 103 untuk mencari baterai, makanan, & komponen radio.",
			"Gedoran di Gerbang Utama 105 makin keras sore tadi. Jangan pernah menggeledah aula lobi tanpa membawa Pipa Besi!",
			"Lampu jalanan di depan kaca lobi padam sepenuhnya. Mainkan konsol atau pantau radio agar kewarasanmu tetap stabil di ruang gelap.",
			"Terdengar langkah kaki berlari cepat mengitari meja resepsionis 102 di luar. Periksa apakah barikade gerbang masih kokoh sebelum tidur.",
			"Hari ke-7 di Lobi! Sirene kendaraan darurat meraung di jalan raya depan, memancing kawanan zombie mutasi mendekati kaca lobi.",
			"Kaca depan lobi bergetar menahan tekanan angin dan kerumunan zombie malam. Hemat persediaan air & obati luka jika tergores.",
			"Hari ke-9! Kepungan di sekitar gerbang utama lobi mencapai puncaknya. Perkuat barikade & siapkan sinyal evakuasi malam ini!",
			"Hari ke-10 — PENENTUAN POS LOBI! Bertahanlah hingga fajar ke-10 untuk menembus kepungan menuju terowongan basement!"
		]
		var c2_en := [
			"A total blackout struck the building. I retreated to the Ground Lobby Post and bolted the rolling shutter before the street horde closed in.",
			"The lobby CCTV monitors flicker weakly. Fast infected prowl along the driveway outside the glass front, slamming into the iron gate.",
			"Backup lobby fuses are draining. Scavenge Security Office 101 or Lobby Cafe 103 for batteries, soup, and radio modules.",
			"Pounding at Main Lobby Gate 105 grew louder this afternoon. Never step out into the dark hall without your Iron Pipe!",
			"Streetlights outside the glass front have gone dead. Play the handheld console or tune the Radio to keep your sanity steady.",
			"Swift footsteps circle Front Desk 102 outside. Reinforce your gate barricade before nightfall.",
			"Day 7 in the Lobby! Distant emergency sirens echo down the avenue, drawing mutated runners toward the front glass.",
			"The lobby windows tremble under wind and infected claws. Ration clean water carefully and patch any wounds immediately.",
			"Day 9! Siege pressure at the main lobby gate is peaking. Fortify the barricade and prepare an extraction route tonight!",
			"Day 10 — GROUND LOBBY FINALE! Survive to the 10th dawn or clear an escape path to descend toward the basement!"
		]
		return c2_en[st_i - 1] if lang_code == "en" else c2_id[st_i - 1]
	elif current_chapter == 3:
		var c3_id := [
			"Aku turun ke Ruang Mesin Basement setelah jalur atas tertutup. Bau lembap pipa baja & uap kimia hijau menyelimuti lorong bawah tanah.",
			"Meteran tekanan boiler bergetar tak menentu. Tikus-tikus bawah tanah berkeliaran di dekat rak persediaan.",
			"Kisi drainase meneteskan air kotor dari jalanan di atas. Rakit Filter Ventilasi di meja kerja agar uap beracun tidak menguras kewarasanmu.",
			"Suara langkah berat terdengar dari Gudang Kabel B2 dan Ruang Genset B3. Selalu siapkan Pipa Besi sebelum menyusuri lorong pipa!",
			"Kabut spora dan uap kimia menebal di koridor basement. Gunakan Radio Darurat atau Konsol untuk meredam kepanikan.",
			"Salah satu pipa induk di koridor bawah tanah retak semalam. Hati-hati terhadap serangan mendadak saat menggeledah Ruang Pompa B1.",
			"Hari ke-7 di Basement! Getaran ledakan jauh membuat kawanan terinfeksi turun ke lorong bawah tanah mencari kehangatan mesin.",
			"Oksigen terasa berat di sekitar Pintu Terowongan B5. Pastikan P3K dan perangkap tikusmu siap sebelum tidur.",
			"Hari ke-9! Kerumunan zombie memenuhi lorong genset di balik sekat besi Pos Basement. Malam ini pertahanan harus maksimal!",
			"Hari ke-10 — PENENTUAN BASEMENT! Tahan gempuran terakhir bawah tanah ini untuk memanjat naik menuju dek atap!"
		]
		var c3_en := [
			"Forced underground after the upper stairs collapsed, I locked myself inside the Basement Post surrounded by steel pipes and green mist.",
			"The boiler pressure gauge trembles wildly. Underground rats prowl around the metal supply rack.",
			"Dirty water drips through the high drainage grate from the street above. Craft a Vent Filter before toxic fumes drain your sanity.",
			"Heavy dragging footsteps echo from Cable Vault B2 and Generator Bay B3. Keep your Iron Pipe drawn in the dark pipes!",
			"Chemical haze and spores thicken in the lower corridor. Tune the Radio or play your console to stay calm.",
			"A main conduit fractured down the hall last night. Stay alert for ambushes when sweeping Pump Room B1.",
			"Day 7 in the Basement! Distant tremors drove wandering hordes down into the service tunnels.",
			"The air feels heavy near Tunnel Gate B5. Keep Medkits and Rat Traps active before turning in for the night.",
			"Day 9! Infected pack the generator hall outside Basement Post's steel hatch. Tonight demands maximum barricade!",
			"Day 10 — BASEMENT FINALE! Outlast this final underground siege to climb all the way up toward the rooftop!"
		]
		return c3_en[st_i - 1] if lang_code == "en" else c3_id[st_i - 1]
	elif current_chapter == 4:
		var c4_id := [
			"Aku berhasil menembus tangga darurat hingga Atap Apartemen! Tenda terpal darurat dan menara radio tua kini jadi markasku.",
			"Angin malam bertiup kencang di tepi dak beton. Di bawah sana, blok-blok kota tampak terbakar dan berasap pekat.",
			"Hujan badai mengguyur shelter atap. Rakit Penampung Air Hujan atau Panel Surya untuk memanfaatkan cuaca terbuka di atas sini!",
			"Zombie pemanjat mulai menjangkau Dek Tangki Air R1 dan Gudang Atap R3. Selalu bawa Pipa Besi saat menyapu dek!",
			"Mulai Day 5, radar helikopter penyelamat mulai aktif melintas! Pantau Menara Radio R2 atau rakit Radio Darurat di meja kerja.",
			"Petir menyambar di cakrawala sambil membawa suara erangan dari tangga atap yang digembok.",
			"Hari ke-7 di Atap! Kepungan zombie pemanjat semakin rapat di sekitar Dek Helipad R5. Jaga kekuatan barikade akses tangga!",
			"Kilat menyorot kota yang porak-poranda di bawah kaki kita. Jaga kehangatan tubuh dengan sup hangat & jatah air bersih.",
			"Hari ke-9! Badai puncak & serbuan pemanjat menggempur tenda shelter atap malam ini. Bertahanlah dengan segala perlengkapanmu!",
			"Hari ke-10 — SINYAL EVAKUASI ATAP! Tahan kepungan terakhir ini atau pancarkan Suar Helikopter untuk menuntaskan Chapter 4!"
		]
		var c4_en := [
			"I broke through the stairwell onto the Open Apartment Rooftop! A tarp shelter and rusty signal tower are now my lifeline.",
			"Cold gusts whip across the concrete parapet. Far below, burning city blocks send thick smoke columns into the sky.",
			"A rainstorm sweeps over the roof shelter. Build a Rain Catcher or Solar Panel to turn this open sky into an advantage!",
			"Climber infected have reached Water Tanks R1 and Roof Shed R3. Never sweep the wet deck without your Iron Pipe!",
			"Starting Day 5, rescue chopper radar enters rooftop range! Inspect Radio Tower R2 or broadcast via your Emergency Radio.",
			"Distant lightning flashes across the skyline above moans rattling the chained stairwell hatch.",
			"Day 7 on the Roof! Climbing hordes gather near Helipad Deck R5. Reinforce the access gate before dusk!",
			"Storm flashes illuminate the ruined city far below. Keep hunger and hydration high against the chill.",
			"Day 9! Peak storm and climbing hordes batter the rooftop shelter tonight. Stand your ground with everything crafted!",
			"Day 10 — ROOFTOP FINALE! Survive tonight's storm siege or light the Chopper Flare to clear Chapter 4!"
		]
		return c4_en[st_i - 1] if lang_code == "en" else c4_id[st_i - 1]
	elif current_chapter == 5:
		var c5_id := [
			"Aku tiba di Pos Zona Karantina Militer — garis pertahanan terakhir sebelum perbatasan kota. Sirene merah terus menyala di balik tirai biohazard.",
			"Layar penganalisis serum di dinding terus memindai kondisi udara luar. Waspadai tikus mutan yang berkeliaran di sektor medis!",
			"Pagar kawat berduri sektor luar menerima benturan gelombang zombie tanpa henti. Kumpulkan perlengkapan dari Tenda Medis Q1 & Gudang Q3.",
			"Komunikasi militer mengabarkan adanya koper antivirus tersegel di dekat Gerbang Evakuasi Q5. Siapkan perkakas dan senjata besimu!",
			"Dengung sirene zona merah membuat kewarasan cepat terkuras. Gunakan Radio atau Konsol di antara giliran menggeledah.",
			"Gelombang terinfeksi paling ganas mulai merangsek masuk ke dekat Pos Komando Q2.",
			"Hari ke-7 — PUNCAK WABAH! Garis luar karantina jebol di beberapa titik. Seluruh instalasi pertahanan wajib berada di kondisi terbaik!",
			"Lampu merah darurat berkedip tiada henti di dalam bunker pos karantina. Pastikan barikade baja & stok P3K masih aman.",
			"Hari ke-9! Ratusan terinfeksi menggempur sektor akhir semalaman penuh. Ini ujian terakhir sebelum evakuasi fajar!",
			"Hari ke-10 — PELARIAN TERAKHIR! Bertahanlah melewati malam penentuan ini atau selesaikan ekstraksi untuk menamatkan ROOM 404!"
		]
		var c5_en := [
			"I reached the Military Quarantine Post—the city's final perimeter. Red sirens pulse behind translucent biohazard curtains.",
			"The serum analyzer display monitors contamination levels nonstop. Watch out for infected rats near the storage crates!",
			"Barbed-wire outer barriers strain against relentless waves. Scavenge Medical Tent Q1 and Armory Depot Q3 for gear.",
			"Military channels report a sealed antivirus case near Evac Gate Q5. Keep Toolkits and your Iron Pipe ready!",
			"Continuous red-zone alarms wear heavily on your nerves. Use the Radio or Console between sweeps.",
			"Aggressive mutated infected are closing in around Command Tent Q2.",
			"Day 7 — OUTBREAK CLIMAX! Outer perimeter fences are buckling. Keep every crafted defense online!",
			"Emergency beacons strobe across the quarantine bunker. Double-check steel barricades and Medkit reserves.",
			"Day 9! Hundreds of infected hammer the final sector tonight—one last stand before dawn extraction!",
			"Day 10 — FINAL ESCAPE! Survive this climactic night or trigger final extraction to conquer ROOM 404!"
		]
		return c5_en[st_i - 1] if lang_code == "en" else c5_id[st_i - 1]

	var cfg := get_stage_config(st_i)
	return str(cfg["diary_en"]) if (lang_code == "en" and cfg.has("diary_en")) else str(cfg["diary"])

func _get_stage_diary_body(target_st: int) -> String:
	return _get_stage_diary_body_lang(target_st, language)

func _build_stage_morning_diary(target_st: int) -> String:
	var base := _get_stage_diary_body(target_st)
	var cfg := get_stage_config(target_st)
	var skip_txt := str(cfg.get("skip_label_en", cfg.get("skip_label", ""))) if language == "en" else str(cfg.get("skip_label", ""))
	var co_txt := ""
	if target_st == 1:
		co_txt = str(active_carryover_bi.get(language, ""))
	if not skip_txt.is_empty():
		return "[color=#b45309][b]⏳ %s[/b] %s[/color]\n\n%s%s" % [
			skip_txt,
			L("Kamu menjatah logistik secara hemat selama hari-hari isolasi berlalu.", "You rationed supplies carefully as days of lockdown slipped by."),
			base,
			co_txt
		]
	return base + co_txt

func _build_scavenge_morning_diary() -> String:
	return "%s\n\n[b]%s[/b] %s" % [
		_build_stage_morning_diary(1),
		L("Hasil Fase Panik 15 Detik:", "15-Second Panic Scavenge:"),
		adapt_text_for_chapter(L("Kamu berhasil mengamankan Sup x%d, Air x%d, P3K x%d, Perkakas x%d, & Racun x%d sebelum pintu kamar terkunci rapat!", "You secured Soup x%d, Water x%d, Medkit x%d, Toolkit x%d, & Poison x%d before locking Door 404!") % [
			int(inventory["food"]),
			int(inventory["water"]),
			int(inventory["medkit"]),
			int(inventory["toolkit"]),
			int(inventory["rat_poison"])
		])
	]

func apply_scavenge_pickup(item_key: String, amount: int = 1) -> String:
	var note := ""
	match item_key:
		"food":
			inventory["food"] += amount
			record_item_change(L("%s Sup +%d", "%s Soup +%d") % [ico("food"), amount])
			note = L("🍲 Kaleng Sup +%d", "🍲 Canned Soup +%d") % amount
		"water":
			inventory["water"] += amount
			record_item_change(L("%s Air +%d", "%s Water +%d") % [ico("water"), amount])
			note = L("💧 Botol Air +%d", "💧 Clean Water +%d") % amount
		"medkit":
			inventory["medkit"] += amount
			record_item_change(L("%s P3K +%d", "%s Medkit +%d") % [ico("medkit"), amount])
			note = L("➕ Kotak P3K +%d", "➕ Medkit +%d") % amount
		"rat_poison":
			inventory["rat_poison"] += amount
			record_item_change(L("%s Racun +%d", "%s Poison +%d") % [ico("poison"), amount])
			note = L("🧪 Racun Hama +%d", "🧪 Pest Poison +%d") % amount
		"toolkit":
			inventory["toolkit"] += amount
			record_item_change(L("%s Perkakas +%d", "%s Toolkit +%d") % [ico("toolkit"), amount])
			note = L("🧰 Kotak Perkakas +%d", "🧰 Toolkit +%d") % amount
		"power_cell":
			inventory["power_cell"] = int(inventory.get("power_cell", 0)) + amount
			record_item_change(L("🔋 Baterai +%d", "🔋 Power Cell +%d") % amount)
			note = L("🔋 Baterai Cadangan +%d", "🔋 Spare Power Cell +%d") % amount
		"has_radio":
			inventory["radio_parts"] = mini(3, int(inventory.get("radio_parts", 1)) + 2)
			record_item_change(L("%s Part Radio (%d/3)", "%s Radio Parts (%d/3)") % [ico("radio"), int(inventory["radio_parts"])])
			note = L("📻 Komponen Radio ditemukan! (%d/3 Siap Dirakit di Meja Rakit)", "📻 Radio Modules found! (%d/3 Ready at Workbench)") % int(inventory["radio_parts"])
	run_stats["scavenge_grabbed"] = int(run_stats.get("scavenge_grabbed", 0)) + 1
	state_updated.emit()
	return note

func finish_scavenge_phase() -> void:
	diary_mode = "scavenge"
	morning_diary_text = _build_scavenge_morning_diary()
	save_game()
	state_updated.emit()

# Dipanggil ketika aksi pintu selesai (menggunakan 1 AP; pindah ke malam jika AP habis)
func consume_action_point(amount: int = 1) -> void:
	if not is_night_time:
		action_points = maxi(0, action_points - amount)
		if action_points <= 0:
			is_night_time = true
			room_lamp_on = true

func toggle_room_lamp() -> String:
	room_lamp_on = not room_lamp_on
	var lamp_id := "Lampu gantung"
	var lamp_en := "Hanging lamp"
	match current_chapter:
		2:
			lamp_id = "Lampu neon lobi"
			lamp_en = "Lobby neon lamp"
		3:
			lamp_id = "Lampu sangkar basement"
			lamp_en = "Basement cage light"
		4:
			lamp_id = "Lentera tenda"
			lamp_en = "Tent lantern"
		5:
			lamp_id = "Lampu strip karantina"
			lamp_en = "Quarantine strip light"
	var msg_id := ""
	var msg_en := ""
	if room_lamp_on:
		if is_night_time and not lamp_comfort_used_today:
			lamp_comfort_used_today = true
			sanity = clampi(sanity + 2, 0, 100)
			msg_id = "💡 %s dinyalakan! Cahaya hangat menenangkan pikiran (+2%% Waras), tapi jangan terlalu mencolok." % lamp_id
			msg_en = "💡 %s turned ON! Warm light calms your nerves (+2%% Sanity), though stay cautious of attention." % lamp_en
		elif is_night_time:
			msg_id = "💡 %s di Kamar 404 dinyalakan — menerangi meja rakit & sudut area." % lamp_id
			msg_en = "💡 %s in Room 404 turned ON — illuminating the workbench & corners." % lamp_en
		else:
			msg_id = "💡 %s di Kamar 404 dinyalakan (mode terang)." % lamp_id
			msg_en = "💡 %s in Room 404 turned ON (bright mode)." % lamp_en
	else:
		if is_night_time:
			msg_id = "🌑 %s dimatikan (Mode Senyap Malam) — ruangan lebih gelap & sulit terdeteksi dari luar." % lamp_id
			msg_en = "🌑 %s turned OFF (Night Stealth) — area is darker & harder to spot from outside." % lamp_en
		else:
			msg_id = "🌑 %s di Kamar 404 dimatikan untuk menghemat daya." % lamp_id
			msg_en = "🌑 %s in Room 404 turned OFF to save power." % lamp_en
	_set_action_note_bi(msg_id, msg_en)
	save_game()
	state_updated.emit()
	return last_action_note

func _transition_to_night_after_door() -> void:
	door_used_today = true
	consume_action_point(1)
	_clear_daily_changes()

# Dipanggil untuk pintu yang membuka obrolan VN siang hari agar tidak mendadak gelap di tengah dialog!
func _mark_door_used_keep_daytime_for_vn() -> void:
	door_used_today = true
	_clear_daily_changes()

func finish_daytime_vn_and_turn_night() -> void:
	consume_action_point(1)
	if is_night_time and not last_action_note.begins_with("🌙"):
		last_action_note = L("🌙 Hari beranjak malam! ", "🌙 Night falls! ") + last_action_note
	save_game()
	state_updated.emit()

func _consume_weapon_durability() -> String:
	if not inventory["weapon"]:
		return ""
	if get_current_level() >= 2:
		weapon_durability = maxi(0, weapon_durability - 1)
		record_item_change(L("%s Pipa -1", "%s Pipe -1") % ico("pipe"))
		if weapon_durability <= 0:
			inventory["weapon"] = false
			return L(" (Pipa Besi Patah!)", " (Iron Pipe Broke!)")
		return L(" (Pipa %d/%d)", " (Pipe %d/%d)") % [weapon_durability, max_weapon_durability]
	return L(" (Pipa %d/%d)", " (Pipe %d/%d)") % [weapon_durability, max_weapon_durability]

# =========================================================================
# SISTEM CRAFTING / RAKIT INSTALASI KAMAR 404 (KOTAK PERKAKAS)
# =========================================================================
func craft_room_upgrade(upgrade_id: String) -> Dictionary:
	if is_game_over or is_victory:
		return { "ok": false, "msg": "" }
	if bool(crafted_upgrades.get(upgrade_id, false)):
		return { "ok": false, "msg": L("Instalasi ini sudah terpasang di %s!", "This installation is already built at %s!") % get_home_name() }
	if int(inventory.get("toolkit", 0)) <= 0:
		var no_tool := L("Stok Kotak Perkakas habis! Cari Perkakas di sektor tetangga atau jalur tengah.", "Out of Toolkits! Search neighboring sectors or the center depot.")
		notification_triggered.emit(no_tool)
		return { "ok": false, "msg": no_tool }

	inventory["toolkit"] -= 1
	record_item_change(L("%s Perkakas -1", "%s Toolkit -1") % ico("toolkit"))
	crafted_upgrades[upgrade_id] = true
	run_stats["items_crafted"] = int(run_stats.get("items_crafted", 0)) + 1
	consume_action_point(1)
	var msg := ""

	match upgrade_id:
		"rain_catcher":
			inventory["water"] += 1
			record_item_change(L("%s Penampung Air", "%s Water Filter") % ico("rain"))
			record_item_change(L("%s Air +1", "%s Water +1") % ico("water"))
			if current_chapter == 3:
				msg = L("🧪 Penyaring Kondensasi Pipa basement aktif! (+1 Air langsung & +1 Air bersih tiap 2 hari!)", "🧪 Basement Pipe Condensation Filter installed! (+1 Water now & +1 clean Water every 2 days!)")
			elif current_chapter == 4:
				msg = L("🌧️ Penampung Air Hujan Atap terpasang! (+1 Air langsung & +1 Air gratis SETIAP pagi!)", "🌧️ Rooftop Rainwater Catcher installed! (+1 Water now & +1 free Water EVERY morning!)")
			else:
				msg = L("🌧️ Penampung Air Hujan terpasang! (+1 Air langsung & +1 Air gratis tiap 2 hari!)", "🌧️ Rainwater Catcher installed! (+1 Water now & +1 free Water every 2 days!)")
		"tin_alarm":
			barricade = clampi(barricade + 15, 0, 100)
			record_item_change(L("%s Alarm Kaleng", "%s Tin Alarm") % ico("alarm"))
			msg = L("🔔 Alarm Kaleng terpasang! (+15% Barikade, keropos malam berkurang 50%, & deteksi tamu malam!)", "🔔 Tin Can Alarm installed! (+15% Barricade, night decay halved, & detects night visitors!)")
		"pipe_reinforced":
			max_weapon_durability = 5
			inventory["weapon"] = true
			weapon_durability = 5
			record_item_change(L("%s Pipa Baja 5/5", "%s Steel Pipe 5/5") % ico("pipe"))
			msg = L("🔩 Pipa Besi Diperkuat Baut Baja! Ketahanan maksimum naik menjadi 5/5!", "🔩 Iron Pipe Reinforced with Steel! Max durability increased to 5/5!")
		"rat_trap":
			sanity = clampi(sanity + 10, 0, 100)
			record_item_change(L("🪤 Perangkap Tikus", "🪤 Rat Trap"))
			msg = L("🪤 Perangkap Tikus Mekanik terpasang! Menangkal hama tikus malam secara otomatis (+10% Waras).", "🪤 Mechanical Rat Trap installed! Automatically stops rat raids at night (+10% Sanity).")
		"vent_filter":
			sanity = clampi(sanity + 15, 0, 100)
			record_item_change(L("🌬️ Filter Udara", "🌬️ Air Filter"))
			msg = L("🌬️ Filter Udara aktif! Menangkal gas beracun, asap, & spora jamur (+15% Waras).", "🌬️ Air Filter active! Blocks toxic fumes, smoke, & spores (+15% Sanity).")
		"steel_barricade":
			barricade = clampi(barricade + 25, 0, 100)
			record_item_change(L("🛡️ Pengunci Baja", "🛡️ Steel Lock"))
			msg = L("🛡️ Pengunci Pintu/Palka Baja terpasang! (+25% Barikade & memangkas pelapukan malam).", "🛡️ Steel Hatch/Door Lock installed! (+25% Barricade & cuts nightly wear in half).")
		"solar_booster":
			console_battery = clampi(console_battery + 35, 0, 100)
			if current_chapter == 3:
				record_item_change(L("⚙️ Dinamo Pipa", "⚙️ Pipe Dynamo"))
				msg = L("⚙️ Dinamo Turbin Pipa basement aktif! (+35% Baterai Konsol sekarang & +50%/pagi +5% Waras).", "⚙️ Basement Pipe Dynamo online! (+35% Console Battery now & +50%/morning +5% Sanity).")
			elif current_chapter == 4:
				record_item_change(L("☀️ Panel Surya Atap", "☀️ Roof Solar"))
				msg = L("☀️ Panel Surya Atap aktif! (+35% Baterai Konsol sekarang & +65%/pagi +8% Waras).", "☀️ Rooftop Solar Panel online! (+35% Console Battery now & +65%/morning +8% Sanity).")
			else:
				record_item_change(L("☀️ Panel Surya", "☀️ Solar Panel"))
				msg = L("☀️ Panel Surya Mini terpasang! (+35% Baterai Konsol sekarang & +50%/pagi +5% Waras).", "☀️ Mini Solar Panel installed! (+35% Console Battery now & +50%/morning +5% Sanity).")

	last_action_note = msg
	_refresh_room_event_labels()
	save_game()
	state_updated.emit()
	notification_triggered.emit(msg)
	return { "ok": true, "msg": msg }

func craft_radio_from_parts() -> Dictionary:
	if is_game_over or is_victory:
		return { "ok": false, "msg": "" }
	if bool(inventory.get("has_radio", false)):
		return { "ok": false, "msg": adapt_text_for_chapter(L("Radio Darurat sudah terpasang di meja Kamar 404!", "Emergency Radio is already assembled on Room 404's desk!")) }
	var parts_have: int = int(inventory.get("radio_parts", 0))
	if parts_have < 3:
		var need_m: String = L("Komponen Radio belum lengkap (%d/3)! Cari sisa komponen di %s atau %s.", "Radio modules incomplete (%d/3)! Scavenge %s or %s.") % [parts_have, get_slot_name("403"), get_slot_name("corridor")]
		notification_triggered.emit(need_m)
		return { "ok": false, "msg": need_m }

	inventory["radio_parts"] = maxi(0, parts_have - 3)
	inventory["has_radio"] = true
	run_stats["items_crafted"] = int(run_stats.get("items_crafted", 0)) + 1
	sanity = clampi(sanity + 12, 0, 100)
	_refresh_status_flags()
	consume_action_point(1)
	record_item_change(L("%s Radio Dirakit!", "%s Radio Built!") % ico("radio"))
	var msg: String = adapt_text_for_chapter(L("📻 RADIO DARURAT BERHASIL DIRAKIT! (+12% Waras — Radio siap dipakai di meja Kamar 404!)", "📻 EMERGENCY RADIO ASSEMBLED! (+12% Sanity — Radio is now live on Room 404's desk!)"))
	last_action_note = msg
	_refresh_room_event_labels()
	save_game()
	state_updated.emit()
	notification_triggered.emit(msg)
	return { "ok": true, "msg": msg }

func get_cctv_sector_intel(slot_id: String) -> String:
	var has_kc: bool = bool(quest_flags.get("has_keycard_405", false))
	var has_fl: bool = bool(quest_flags.get("has_roof_flare", false))
	var has_cut: bool = bool(quest_flags.get("has_bolt_cutter", false))
	var has_vac: bool = bool(quest_flags.get("has_vaccine_case", false))
	var has_rad: bool = bool(inventory.get("has_radio", false))
	var r_parts: int = int(inventory.get("radio_parts", 0))
	var lvl: int = get_current_level()
	match slot_id:
		"401":
			if not has_kc:
				return L("Terdeteksi kilau Kartu Akses %s & Brankas • Ancaman: Rendah", "Detected %s Keycard glint & Safe • Threat: Low") % get_slot_code("405")
			if not has_fl:
				return L("Brankas menyimpan Suar Evakuasi • Ancaman: Sedang", "Safe holds Evac Flare • Threat: Moderate")
			return L("Laci ransum & sisa persediaan • Ancaman: Rendah", "Ration lockers & leftover supplies • Threat: Low")
		"402", "corridor":
			if not has_rad and r_parts < 3:
				return L("Troli & Meja Resepsionis (Part Radio %d/3) • %d Pelari di Ujung", "Trolley & Guard Desk (Radio %d/3) • %d Runners Nearby") % [r_parts, 2 + lvl]
			return L("Troli logistik & akses Ruang Staf %s • %d Terinfeksi", "Supply Trolley & Staff %s route • %d Infected") % [get_slot_code("402"), 2 + lvl]
		"403":
			if not has_cut:
				return L("Pemotong Rantai Baja di Meja Kantin! • ⚠️ %d Pelari Malam", "Bolt Cutter spotted on Cafe Bench! • ⚠️ %d Night Runners") % (3 + lvl)
			if not has_rad and r_parts < 3:
				return L("Loker berantai simpan Part Radio (%d/3) • ⚠️ Waspada", "Chained locker holds Radio Parts (%d/3) • ⚠️ Alert") % r_parts
			return L("Rak stok kaleng & P3K Kantin • ⚠️ %d Pelari Malam", "Canteen racks & Medkit • ⚠️ %d Night Runners") % (3 + lvl)
		"405":
			if not bool(quest_flags.get("unlocked_405", false)):
				return L("Segel magnetik terkunci — %d+ Pelari berkumpul di Gerbang!", "Magnetically sealed — %d+ Runners pacing at Gate!") % (4 + lvl * 2)
			if not has_vac:
				return L("Koper Vaksin & Terminal Evakuasi terlihat jelas • ⚠️ Padat!", "Vaccine Case & Evac Terminal visible • ⚠️ Heavy Activity!")
			return L("Area Gerbang Depan • Regu Ekstraksi siaga saat Koper dibawa", "Front Gate Clear — Extraction ready when Vaccine is delivered")
	return ""

func mark_cctv_cam_scanned(slot_id: String) -> Dictionary:
	var first_global: bool = not chapter_prop_used_today
	if not cctv_scanned_cams.has(slot_id):
		cctv_scanned_cams.append(slot_id)
	cctv_scouted_today = true
	var san_gain: int = 0
	if first_global:
		chapter_prop_used_today = true
		san_gain = 2
		sanity = clampi(sanity + san_gain, 0, 100)
		_refresh_status_flags()
	save_game()
	state_updated.emit()
	return {
		"first_global": first_global,
		"scanned_count": cctv_scanned_cams.size(),
		"san_gain": san_gain,
		"intel": get_cctv_sector_intel(slot_id)
	}

func trigger_cctv_intercom_divert(slot_id: String) -> bool:
	if current_chapter != 2 or not cctv_diverted_room.is_empty():
		return false
	var target: String = slot_id if slot_id in ["401", "403", "405", "corridor"] else "corridor"
	cctv_diverted_room = target
	cctv_scouted_today = true
	if not cctv_scanned_cams.has(target):
		cctv_scanned_cams.append(target)
	if not chapter_prop_used_today:
		chapter_prop_used_today = true
		sanity = clampi(sanity + 2, 0, 100)
		_refresh_status_flags()
	record_item_change(
		"🔊 Interkom CCTV: %s Steril" % get_slot_code(target),
		"🔊 CCTV Intercom: %s Cleared" % get_slot_code(target)
	)
	save_game()
	state_updated.emit()
	return true

func complete_chapter_prop_interaction(ch: int) -> Dictionary:
	var first_today: bool = not chapter_prop_used_today
	var bar_gain: int = 0
	var san_gain: int = 0
	match ch:
		2:
			cctv_scouted_today = true
		3:
			if first_today:
				bar_gain = 4
				barricade = clampi(barricade + bar_gain, 0, 100)
		4:
			radar_calibrated_today = true
			if first_today:
				san_gain = 3
				sanity = clampi(sanity + san_gain, 0, 100)
		5:
			if first_today:
				bar_gain = 5
				barricade = clampi(barricade + bar_gain, 0, 100)
	if first_today:
		chapter_prop_used_today = true
		if ch != 4:
			san_gain = 2
			sanity = clampi(sanity + san_gain, 0, 100)
		_refresh_status_flags()
	save_game()
	state_updated.emit()
	return { "first_today": first_today, "bar_gain": bar_gain, "san_gain": san_gain }

# =========================================================================
# INTERAKSI INFORMASI OBJEK KAMAR (JENDELA & EVENT)
# =========================================================================
func inspect_window() -> String:
	var time_icon := L("🌙 Malam", "🌙 Night") if is_night_time else L("☀️ Siang", "☀️ Day")
	if current_chapter == 2:
		return L("[%s] Dari kaca Lobi Lantai 1 terlihat jalanan depan tertutup mobil terbengkalai dan %d+ zombie berkerumun dekat gerbang.", "[%s] Through the 1st-floor lobby glass, abandoned cars block the road while %d+ infected crowd near the gate.") % [time_icon, 5 + get_current_level() * 2]
	elif current_chapter == 3:
		return L("[%s] Mengintip kisi ventilasi Basement: kabut racun hijau menyelimuti lorong drainase dan terdengar gemuruh zombie di atas.", "[%s] Peering through the Basement vent grate: green chemical mist coats the drainage hall under zombie footsteps above.") % time_icon
	elif current_chapter == 4:
		return L("[%s] Dari tepi Atap Gedung, kota tampak terbakar di bawah sana! Angin kencang membawa isyarat radar dan sorot helikopter.", "[%s] From the Rooftop edge, the burning city stretches below! Strong gusts sweep past as distant chopper lights scan the horizon.") % time_icon
	elif current_chapter == 5:
		return L("[%s] Dari pos pengawas Zona Karantina, sirene merah menyala di sepanjang kawat berduri sementara pasukan berusaha menahan kepungan!", "[%s] From the Quarantine tower, red sirens sweep across barbed-wire barriers while squads hold back the outer horde!") % time_icon

	var msg := ""
	match get_current_level():
		1:
			msg = L("[%s] Dari jendela Lantai 4 terlihat asap kebakaran dan beberapa zombie berjalan pincang di jalanan bawah.", "[%s] From the 4th-floor window, smoke rises above the street while a few infected limp down below.") % time_icon
		2:
			msg = L("[%s] Kerumunan zombie semakin padat di halaman apartemen. Lampu jalanan sudah padam.", "[%s] The crowd of infected thickens across the apartment courtyard. Streetlights have gone dead.") % time_icon
		3:
			msg = L("[%s] Kabut asap merah menyelimuti kota. Kawanan zombie berkumpul di pintu lobi bawah.", "[%s] Red haze blankets the city. A pack of infected is crowding around the main lobby below.") % time_icon
		4:
			msg = L("[%s] Zombie mutasi berlarian cepat di jalanan! Terdengar suara tembakan samar dari kejauhan.", "[%s] Mutated infected sprint across the streets! Faint gunfire echoes from blocks away.") % time_icon
		_:
			msg = L("[%s] Ratusan zombie mengepung gedung! Lampu sorot helikopter mulai terlihat di balik awan asap.", "[%s] Hundreds of infected surround the building! Helicopter searchlights pierce through the smoke.") % time_icon
	return msg

# =========================================================================
# GENERATOR & RESOLVER EVENT DALAM KAMAR (TAB 3 — IKON SVG ANTI-HILANG & GLOW SEVERITY)
# =========================================================================
func _generate_daily_room_event() -> void:
	if stage == 1 and is_scavenge_mode:
		current_room_event = {}
		room_event_resolved = true
		room_event_result_text = L("✓ %s aman terkendali hari ini.", "✓ %s is quiet and secure today.") % get_home_name()
		return

	var trigger_chance := 0.45 if stage == 1 else (0.65 if stage == 2 else (0.35 if (last_room_event_stage == stage - 1) else 0.78))
	if randf() > trigger_chance:
		current_room_event = {}
		room_event_resolved = true
		room_event_result_text = L("✓ Tidak ada gangguan hama atau kerusakan di %s hari ini.", "✓ No pests or shelter damage detected at %s today.") % get_home_name()
		return

	room_event_resolved = false
	room_event_result_text = ""
	var cur_lvl := get_current_level()

	var all_room_events: Array[Dictionary] = [
		{ "id": "rat_shelf", "severity": "warning", "min_level": 1, "max_level": 3 },
		{ "id": "roach_bed", "severity": "danger", "min_level": 1, "max_level": 3 },
		{ "id": "green_pipe", "severity": "danger", "min_level": 2, "max_level": 4 },
		{ "id": "rat_pack", "severity": "warning", "min_level": 2, "max_level": 4 },
		{ "id": "gas_vent", "severity": "warning", "min_level": 2, "max_level": 5 },
		{ "id": "short_circuit", "severity": "danger", "min_level": 3, "max_level": 5 },
		{ "id": "mutant_rat", "severity": "danger", "min_level": 4, "max_level": 5 },
		{ "id": "toxic_mold", "severity": "danger", "min_level": 4, "max_level": 5 },
		{ "id": "final_quake", "severity": "danger", "min_level": 5, "max_level": 5 }
	]

	var candidates: Array[Dictionary] = []
	for ev in all_room_events:
		if cur_lvl >= int(ev["min_level"]) and cur_lvl <= int(ev["max_level"]) and str(ev["id"]) != last_room_event_id:
			if stage == 1 and str(ev["id"]) != "rat_shelf":
				continue
			candidates.append(ev)
	if candidates.is_empty():
		candidates = [all_room_events[0]]

	var ch_pref: Array[String] = []
	if current_chapter == 2:
		ch_pref = ["short_circuit", "rat_pack", "roach_bed"]
	elif current_chapter == 3:
		ch_pref = ["green_pipe", "gas_vent", "toxic_mold"]
	elif current_chapter == 4:
		ch_pref = ["gas_vent", "final_quake", "short_circuit"]
	elif current_chapter == 5:
		ch_pref = ["mutant_rat", "toxic_mold", "final_quake"]

	var pref_pool: Array[Dictionary] = []
	for c_ev in candidates:
		if str(c_ev["id"]) in ch_pref:
			pref_pool.append(c_ev)
	var picked: Dictionary = pref_pool[randi() % pref_pool.size()] if not pref_pool.is_empty() else candidates[randi() % candidates.size()]
	current_room_event = picked.duplicate()
	last_room_event_id = str(current_room_event["id"])
	last_room_event_stage = stage
	_refresh_room_event_labels()

func _refresh_room_event_labels() -> void:
	if current_room_event.is_empty():
		if room_event_resolved and room_event_result_text.is_empty():
			room_event_result_text = L("✓ %s aman terkendali hari ini.", "✓ %s is quiet and secure today.") % get_home_name()
		return
	var ev_id: String = str(current_room_event.get("id", ""))
	match ev_id:
		"rat_shelf":
			if current_chapter == 4:
				current_room_event["title"] = L("TIKUS MENGGEROGOTI TAS EKSPEDISI", "ROOFTOP RAT IN EXPEDITION PACK")
				current_room_event["desc"] = L("Seekor tikus atap menyelinap dan menggerogoti tas suplai makanan di luar tenda!\n\n[b]Risiko Malam:[/b] %s [b]Sup -1[/b]", "A rooftop rat slipped in and is gnawing at your expedition food pack!\n\n[b]Night Risk:[/b] %s [b]Soup -1[/b]") % ico("food")
			else:
				current_room_event["title"] = L("TIKUS GOT DI PENYIMPANAN STOK", "SEWER RAT IN SUPPLY STORAGE")
				current_room_event["desc"] = L("Seekor tikus got menyelinap dan menggerogoti tempat penyimpanan makananmu!\n\n[b]Risiko Malam:[/b] %s [b]Sup -1[/b]", "A sewer rat slipped inside and is gnawing at your food stash!\n\n[b]Night Risk:[/b] %s [b]Soup -1[/b]") % ico("food")
			current_room_event["penalty_desc"] = L("%s Sup -1 (Dimakan Tikus)", "%s Soup -1 (Eaten by Rat)") % ico("food")
		"roach_bed":
			if current_chapter == 4:
				current_room_event["title"] = L("SERANGGA & KUTU DI KANTONG TIDUR", "PEST SWARM IN SLEEPING BAG")
				current_room_event["desc"] = L("Hama lembap menerobos celah alas terpal menuju tenda dan kantong tidurmu!\n\n[b]Risiko Malam:[/b] %s [b]Terluka & Cemas[/b]", "Damp rooftop pests crept under the tarp floor straight into your sleeping bag!\n\n[b]Night Risk:[/b] %s [b]Injured & Stressed[/b]") % ico("medkit")
			else:
				current_room_event["title"] = L("SARANG KECOAK DI KASUR", "COCKROACH NEST IN BED")
				current_room_event["desc"] = adapt_text_for_chapter(L("Puluhan kecoak keluar dari celah lantai yang lembap menuju kasurmu!\n\n[b]Risiko Malam:[/b] %s [b]Terluka & Cemas[/b]", "Swarms of cockroaches are crawling from floor cracks toward your bed!\n\n[b]Night Risk:[/b] %s [b]Injured & Stressed[/b]")) % ico("medkit")
			current_room_event["penalty_desc"] = L("%s Terluka & Cemas (Digigit Serangga)", "%s Injured & Stressed (Insect Bites)") % ico("medkit")
		"green_pipe":
			if current_chapter == 4:
				current_room_event["title"] = L("REMBESAN HUJAN ASAM ATAP", "ACIDIC ROOFTOP RAIN LEAK")
				current_room_event["desc"] = L("Air hujan bercampur limbah kimia menetes dari sambungan terpal tenda atap!\n\n[b]Risiko Malam:[/b] %s [b]Terluka (-15%% HP)[/b]", "Contaminated storm runoff drips through a torn seam in your rooftop tent tarp!\n\n[b]Night Risk:[/b] %s [b]Injured (-15%% HP)[/b]") % ico("medkit")
				current_room_event["penalty_desc"] = L("%s Terluka (Rembesan Asam)", "%s Injured (Acidic Leak)") % ico("medkit")
			else:
				current_room_event["title"] = L("PIPA CAIRAN KIMIA BOCOR", "LEAKING CHEMICAL PIPE")
				current_room_event["desc"] = adapt_text_for_chapter(L("Cairan kimia hijau menetes dari pipa langit-langit Kamar 404 dan mengeluarkan uap beracun!\n\n[b]Risiko Malam:[/b] %s [b]Terluka (-15%% HP)[/b]", "Green chemical fluid drips from Room 404's ceiling pipe with toxic fumes!\n\n[b]Night Risk:[/b] %s [b]Injured (-15%% HP)[/b]")) % ico("medkit")
				current_room_event["penalty_desc"] = L("%s Terluka (Uap Pipa Bocor)", "%s Injured (Toxic Pipe Leak)") % ico("medkit")
		"rat_pack":
			if current_chapter == 4:
				current_room_event["title"] = L("KAWANAN TIKUS MENYERBU PETI ATAP", "RATS RAIDING ROOF CRATE")
				current_room_event["desc"] = L("Tiga ekor tikus menyerbu peti airdrop dan menggigit botol air minum cadangan!\n\n[b]Risiko Malam:[/b] %s [b]Sup -1[/b]  &  %s [b]Air -1[/b]", "Three rats raid the airdrop crate and chew through your clean water bottles!\n\n[b]Night Risk:[/b] %s [b]Soup -1[/b]  &  %s [b]Water -1[/b]") % [ico("food"), ico("water")]
			else:
				current_room_event["title"] = L("KAWANAN TIKUS GOT LAPAR", "HUNGRY RAT PACK")
				current_room_event["desc"] = L("Tiga ekor tikus got menyerang tempat makanan dan menggigit botol air minummu!\n\n[b]Risiko Malam:[/b] %s [b]Sup -1[/b]  &  %s [b]Air -1[/b]", "Three sewer rats raid the food rack and chew through your water bottles!\n\n[b]Night Risk:[/b] %s [b]Soup -1[/b]  &  %s [b]Water -1[/b]") % [ico("food"), ico("water")]
			current_room_event["penalty_desc"] = L("%s Sup -1  &  %s Air -1 (Dirusak Tikus)", "%s Soup -1  &  %s Water -1 (Ruined by Rats)") % [ico("food"), ico("water")]
		"gas_vent":
			if current_chapter == 4:
				current_room_event["title"] = L("ASAP KEBAKARAN MENYAPU ATAP", "WILDFIRE SMOKE OVER ROOFTOP")
				current_room_event["desc"] = L("Angin malam membawa asap tebal dan abu pembakaran kota masuk ke dalam tenda!\n\n[b]Risiko Malam:[/b] [b]Kewarasan Turun (Cemas)[/b]", "Night wind drives thick wildfire smoke and ash straight into your tent!\n\n[b]Night Risk:[/b] [b]Heavy Sanity Loss (Stressed)[/b]")
				current_room_event["penalty_desc"] = L("Cemas Berat (Asap Kota)", "Severe Stress (City Smoke)")
			elif current_chapter == 3:
				current_room_event["title"] = L("GAS BERACUN DARI GORONG-GORONG", "TOXIC SEWER DRAIN FUMES")
				current_room_event["desc"] = L("Uap gas busuk dari saluran air basement merembes lewat kisi ventilasi!\n\n[b]Risiko Malam:[/b] [b]Kewarasan Turun (Cemas)[/b]", "Foul gas from underground basement drains seeps through the vent grate!\n\n[b]Night Risk:[/b] [b]Heavy Sanity Loss (Stressed)[/b]")
				current_room_event["penalty_desc"] = L("Cemas Berat (Gas Gorong-Gorong)", "Severe Stress (Drain Gas)")
			else:
				current_room_event["title"] = L("BAU BANGKAI DI VENTILASI", "TOXIC VENTILATION FUMES")
				current_room_event["desc"] = L("Udara beracun dari sektor luar merembes lewat lubang ventilasi atas pintu!\n\n[b]Risiko Malam:[/b] [b]Kewarasan Turun (Cemas)[/b]", "Foul air from outside seeps through the vent above the door!\n\n[b]Night Risk:[/b] [b]Heavy Sanity Loss (Stressed)[/b]")
				current_room_event["penalty_desc"] = L("Cemas Berat (Uap Ventilasi)", "Severe Stress (Vent Fumes)")
		"short_circuit":
			if current_chapter == 2:
				current_room_event["title"] = L("PANEL SEKRING LOBI KORSLET", "LOBBY BREAKER PANEL SHORTED")
				current_room_event["desc"] = L("Kabel utama di panel sekring Pos Lobi memercikkan api setelah pemadaman!\n\n[b]Risiko Malam:[/b] %s [b]Terluka[/b]  &  [b]Barikade -10%%[/b]", "Main wiring inside the Lobby Breaker Panel sparks violently during blackout!\n\n[b]Night Risk:[/b] %s [b]Injured[/b]  &  [b]Barricade -10%%[/b]") % ico("medkit")
			elif current_chapter == 4:
				current_room_event["title"] = L("KABEL PEMANCAR ATAP KORSLET", "ROOFTOP RELAY WIRING SHORT")
				current_room_event["desc"] = L("Air hujan merembes ke sambungan kabel aki di meja lipat atap hingga memercik!\n\n[b]Risiko Malam:[/b] %s [b]Terluka[/b]  &  [b]Barikade -10%%[/b]", "Rainwater leaked into the roof battery wiring on your folding table, throwing sparks!\n\n[b]Night Risk:[/b] %s [b]Injured[/b]  &  [b]Barricade -10%%[/b]") % ico("medkit")
			else:
				current_room_event["title"] = L("TIKUS MENGGIGIT KABEL MEJA", "RATS CHEWING DESK WIRING")
				current_room_event["desc"] = L("Tikus menggigit kabel listrik di belakang meja hingga memercikkan bunga api!\n\n[b]Risiko Malam:[/b] %s [b]Terluka[/b]  &  [b]Barikade -10%%[/b]", "A rat gnawed electrical wires behind the desk, throwing dangerous sparks!\n\n[b]Night Risk:[/b] %s [b]Injured[/b]  &  [b]Barricade -10%%[/b]") % ico("medkit")
			current_room_event["penalty_desc"] = L("%s Terluka & Barikade -10%%", "%s Injured & Barricade -10%%") % ico("medkit")
		"mutant_rat":
			if current_chapter >= 5:
				current_room_event["title"] = L("TIKUS EKSPERIMEN BIOHAZARD", "BIOHAZARD LAB RAT")
				current_room_event["desc"] = L("Tikus mutan dari sektor lab menerobos kontainer karantina & mencakar ransum!\n\n[b]Risiko Malam:[/b] %s [b]Terluka Parah[/b]  &  %s [b]Sup -1[/b]", "A mutated lab-sector rat broke into the quarantine container & claws at rations!\n\n[b]Night Risk:[/b] %s [b]Heavy Injury[/b]  &  %s [b]Soup -1[/b]") % [ico("medkit"), ico("food")]
			else:
				current_room_event["title"] = L("TIKUS TERINFEKSI VIRUS ZOMBIE", "INFECTED MUTANT RAT")
				current_room_event["desc"] = adapt_text_for_chapter(L("Tikus besar bermata merah pembawa virus zombie mencakar penyimpanan makananmu!\n\n[b]Risiko Malam:[/b] %s [b]Terluka Parah[/b]  &  %s [b]Sup -1[/b]", "A huge red-eyed infected rat claws at your food stash!\n\n[b]Night Risk:[/b] %s [b]Heavy Injury[/b]  &  %s [b]Soup -1[/b]")) % [ico("medkit"), ico("food")]
			current_room_event["penalty_desc"] = L("%s Terluka  &  %s Sup -1 (Tikus Zombie)", "%s Injured  &  %s Soup -1 (Mutant Rat)") % [ico("medkit"), ico("food")]
		"toxic_mold":
			if current_chapter == 3:
				current_room_event["title"] = L("JAMUR BASAH PIPA BASEMENT", "DAMP BASEMENT PIPE MOLD")
				current_room_event["desc"] = L("Spora hitam dari kebocoran air gorong-gorong menyebar cepat di rak besi bawah tanah!\n\n[b]Risiko Malam:[/b] %s [b]Sup -1[/b]  &  %s [b]Terluka[/b]", "Black spores from damp sewer runoff spread rapidly across your steel basement rack!\n\n[b]Night Risk:[/b] %s [b]Soup -1[/b]  &  %s [b]Injured[/b]") % [ico("food"), ico("medkit")]
			elif current_chapter == 4:
				current_room_event["title"] = L("LUMUT LEMBAP DI PETI AIRDROP", "DAMP MOLD ON AIRDROP CRATE")
				current_room_event["desc"] = L("Terpaan hujan badai memicu spora jamur wabah tumbuh di balik peti suplai atap!\n\n[b]Risiko Malam:[/b] %s [b]Sup -1[/b]  &  %s [b]Terluka[/b]", "Nonstop storm dampness bred toxic spores inside your rooftop supply crate!\n\n[b]Night Risk:[/b] %s [b]Soup -1[/b]  &  %s [b]Injured[/b]") % [ico("food"), ico("medkit")]
			else:
				current_room_event["title"] = L("SPORA JAMUR WABAH DI RAK", "PLAGUE SPORES ON STORAGE")
				current_room_event["desc"] = L("Spora jamur hitam dan kutu wabah tumbuh di dekat penyimpanan logistik!\n\n[b]Risiko Malam:[/b] %s [b]Sup -1[/b]  &  %s [b]Terluka[/b]", "Black plague mold and mites are spreading beside your supply stash!\n\n[b]Night Risk:[/b] %s [b]Soup -1[/b]  &  %s [b]Injured[/b]") % [ico("food"), ico("medkit")]
			current_room_event["penalty_desc"] = L("%s Sup -1  &  %s Terluka (Spora Wabah)", "%s Soup -1  &  %s Injured (Plague Spores)") % [ico("food"), ico("medkit")]
		"final_quake":
			if current_chapter == 4:
				current_room_event["title"] = L("BADAI ANGIN & HAMA ATAP", "STORM GUST & ROOFTOP RATS")
				current_room_event["desc"] = L("Hempasan badai kencang mengguncang tiang tenda atap dan memaksa kawanan tikus menerobos masuk!\n\n[b]Risiko Malam:[/b] %s [b]Terluka[/b]  &  [b]Barikade -15%%[/b]", "Violent storm gusts shake the tent poles and drive rooftop rats inside your shelter!\n\n[b]Night Risk:[/b] %s [b]Injured[/b]  &  [b]Barricade -15%%[/b]") % ico("medkit")
			else:
				current_room_event["title"] = L("DINDING RETAK & SERBUAN TIKUS", "CRACKED WALL & RAT SWARM")
				current_room_event["desc"] = L("Getaran kerumunan zombie di sekitar sektor meretakkan pengaman dan memicu tikus masuk!\n\n[b]Risiko Malam:[/b] %s [b]Terluka[/b]  &  [b]Barikade -15%%[/b]", "Shocks from the zombie horde cracked the seal and let rats slip inside!\n\n[b]Night Risk:[/b] %s [b]Injured[/b]  &  [b]Barricade -15%%[/b]") % ico("medkit")
			current_room_event["penalty_desc"] = L("%s Terluka & Barikade -15%%", "%s Injured & Barricade -15%%") % ico("medkit")

	var pipe_state: String = ("%d/%d" % [weapon_durability, max_weapon_durability]) if bool(inventory["weapon"]) else L("Patah", "Broken")
	match ev_id:
		"rat_shelf", "rat_pack", "mutant_rat":
			current_room_event["opt1_label"] = L("Pakai Racun Tikus (Stok: %d)", "Use Rat Poison (Stock: %d)") % inventory["rat_poison"]
			current_room_event["opt2_label"] = L("Gebuk Pakai Pipa Besi (%s)", "Smash with Iron Pipe (%s)") % pipe_state
		"roach_bed", "final_quake":
			current_room_event["opt1_label"] = L("Semprot Racun Hama (Stok: %d)", "Spray Pest Poison (Stock: %d)") % inventory["rat_poison"]
			current_room_event["opt2_label"] = L("Tutup Celah Pakai Perkakas (Stok: %d)", "Seal Cracks with Toolkit (Stock: %d)") % inventory["toolkit"]
		"green_pipe":
			current_room_event["opt1_label"] = L("Tambal Pipa Pakai Perkakas (Stok: %d)", "Patch Pipe with Toolkit (Stock: %d)") % inventory["toolkit"]
			current_room_event["opt2_label"] = L("Siram Pakai 1 Botol Air (Stok: %d)", "Flush with 1 Water Bottle (Stock: %d)") % inventory["water"]
		"gas_vent":
			current_room_event["opt1_label"] = L("Segel Ventilasi Pakai Perkakas (Stok: %d)", "Seal Vent with Toolkit (Stock: %d)") % inventory["toolkit"]
			current_room_event["opt2_label"] = L("Alihkan Pikiran dengan Konsol", "Clear Mind with Console Game")
		"short_circuit":
			current_room_event["opt1_label"] = L("Perbaiki Kabel Pakai Perkakas (Stok: %d)", "Repair Wires with Toolkit (Stock: %d)") % inventory["toolkit"]
			current_room_event["opt2_label"] = L("Pasang Racun Tikus (Stok: %d)", "Set Rat Poison Trap (Stock: %d)") % inventory["rat_poison"]
		"toxic_mold":
			current_room_event["opt1_label"] = L("Semprot Racun Hama (Stok: %d)", "Spray Pest Poison (Stock: %d)") % inventory["rat_poison"]
			current_room_event["opt2_label"] = L("Bersihkan Pakai P3K (Stok: %d)", "Sanitize with Medkit (Stock: %d)") % inventory["medkit"]

func resolve_room_event(choice_idx: int) -> String:
	if is_game_over or is_victory:
		return ""
	if room_event_resolved:
		return room_event_result_text

	var ev_id: String = str(current_room_event.get("id", "rat_shelf"))
	var msg := ""

	if choice_idx == 1:
		if ev_id in ["rat_shelf", "roach_bed", "rat_pack", "mutant_rat", "toxic_mold", "final_quake"]:
			if inventory["rat_poison"] <= 0:
				msg = L("Stok Racun Tikus habis!", "Out of Pest Poison!")
				notification_triggered.emit(msg)
				return msg
			inventory["rat_poison"] -= 1
			record_item_change(L("%s Racun -1", "%s Poison -1") % ico("poison"))
			sanity = clampi(sanity + 15, 0, 100)
			_refresh_status_flags()
			if ev_id == "rat_pack" or ev_id == "mutant_rat":
				inventory["food"] += 1
				record_item_change(L("%s Sup +1", "%s Soup +1") % ico("food"))
				msg = L("✓ Hama dibasmi dengan Racun Tikus! (+1 Kaleng Sup terselamatkan)", "✓ Pests eliminated with Rat Poison! (+1 Canned Soup saved)")
			else:
				msg = adapt_text_for_chapter(L("✓ Hama di Kamar 404 berhasil dibasmi dengan Racun Tikus!", "✓ Pests in Room 404 wiped out with Rat Poison!"))
		else:
			if inventory["toolkit"] <= 0:
				msg = L("Stok Perkakas habis!", "Out of Toolkits!")
				notification_triggered.emit(msg)
				return msg
			inventory["toolkit"] -= 1
			record_item_change(L("%s Perkakas -1", "%s Toolkit -1") % ico("toolkit"))
			barricade = clampi(barricade + 15, 0, 100)
			sanity = clampi(sanity + 12, 0, 100)
			_refresh_status_flags()
			msg = L("✓ Kerusakan kamar berhasil diperbaiki dengan Perkakas (+15% Barikade)!", "✓ Room hazard repaired using a Toolkit (+15% Barricade)!")
	else:
		if ev_id in ["rat_shelf", "rat_pack", "mutant_rat"]:
			if not inventory["weapon"]:
				msg = L("Pipa Besi sedang patah!", "Your Iron Pipe is broken!")
				notification_triggered.emit(msg)
				return msg
			var wear := _consume_weapon_durability()
			msg = L("✓ Tikus berhasil diusir dengan Pipa Besi!%s", "✓ Rats driven away using the Iron Pipe!%s") % wear
		elif ev_id in ["roach_bed", "final_quake"]:
			if inventory["toolkit"] <= 0:
				msg = L("Stok Perkakas habis!", "Out of Toolkits!")
				notification_triggered.emit(msg)
				return msg
			inventory["toolkit"] -= 1
			record_item_change(L("%s Perkakas -1", "%s Toolkit -1") % ico("toolkit"))
			barricade = clampi(barricade + 15, 0, 100)
			msg = L("✓ Celah lantai berhasil ditutup rapat dengan Perkakas (+15% Barikade)!", "✓ Floor cracks sealed tightly using a Toolkit (+15% Barricade)!")
		elif ev_id == "green_pipe":
			if inventory["water"] <= 0:
				msg = L("Stok Botol Air habis!", "Out of Clean Water!")
				notification_triggered.emit(msg)
				return msg
			inventory["water"] -= 1
			record_item_change(L("%s Air -1", "%s Water -1") % ico("water"))
			msg = L("✓ Cairan kimia pipa berhasil dibilas bersih dengan 1 Botol Air!", "✓ Chemical pipe residue washed clean with 1 Water bottle!")
		elif ev_id == "gas_vent":
			sanity = clampi(sanity + 15, 0, 100)
			_refresh_status_flags()
			msg = L("✓ Kamu menutup hidung dengan kain dan menenangkan diri dengan Konsol!", "✓ You covered the vent with cloth and stayed calm with your Console!")
		elif ev_id == "short_circuit":
			if inventory["rat_poison"] <= 0:
				msg = L("Stok Racun Tikus habis!", "Out of Pest Poison!")
				notification_triggered.emit(msg)
				return msg
			inventory["rat_poison"] -= 1
			record_item_change(L("%s Racun -1", "%s Poison -1") % ico("poison"))
			msg = L("✓ Tikus penggigit kabel berhasil dibasmi dengan Racun Tikus!", "✓ Wire-chewing rat neutralized with Rat Poison!")
		elif ev_id == "toxic_mold":
			if inventory["medkit"] <= 0:
				msg = L("Stok P3K habis!", "Out of Medkits!")
				notification_triggered.emit(msg)
				return msg
			inventory["medkit"] -= 1
			record_item_change(L("%s P3K -1", "%s Medkit -1") % ico("medkit"))
			health = clampi(health + 25, 0, 100)
			_refresh_status_flags()
			msg = L("✓ Rak lemari disterilkan dengan antiseptik P3K (+25% HP)!", "✓ Supply rack sanitized using Medkit antiseptic (+25% HP)!")

	room_event_resolved = true
	room_event_result_text = msg
	last_action_note = msg
	_refresh_room_event_labels()
	save_game()
	state_updated.emit()
	notification_triggered.emit(msg)
	return msg

# =========================================================================
# AKSI KONSUMSI & PERALATAN DI KAMAR (DIKUNCI SAAT GAME OVER / VICTORY)
# =========================================================================
func charge_console_battery(amount: int, use_power_cell: bool = false) -> int:
	if use_power_cell:
		if int(inventory.get("power_cell", 0)) <= 0:
			return console_battery
		inventory["power_cell"] = int(inventory["power_cell"]) - 1
	console_battery = clampi(console_battery + amount, 0, 100)
	save_game()
	state_updated.emit()
	return console_battery

func play_console_cartridge(game_id: String, score: int, bat_drain: int = 24) -> Dictionary:
	if is_game_over or is_victory:
		return { "san_gain": 0, "is_record": false, "battery": console_battery, "msg": "" }
	var prev_best: int = int(console_high_scores.get(game_id, 0))
	var is_rec: bool = score > prev_best
	if is_rec:
		console_high_scores[game_id] = score
	console_battery = clampi(console_battery - bat_drain, 0, 100)
	var san_gain: int = 0
	var msg: String = ""
	if not game_played_today:
		game_played_today = true
		consume_action_point(1)
		san_gain = clampi(20 + int(float(score) / 14.0), 20, 40)
		sanity = clampi(sanity + san_gain, 0, 100)
		_refresh_status_flags()
		record_item_change(L("%s +%d%% Waras", "%s +%d%% Sanity") % [ico("game"), san_gain])
		msg = L("🎮 Skor %d! Pikiran kembali segar (+%d%% Waras • Baterai %d%%)", "🎮 Score %d! Mind feels refreshed (+%d%% Sanity • Battery %d%%)") % [score, san_gain, console_battery]
		last_action_note = msg
		notification_triggered.emit(msg)
	else:
		if is_rec and score >= 40:
			san_gain = 4
			sanity = clampi(sanity + san_gain, 0, 100)
			_refresh_status_flags()
			msg = L("🏆 REKOR BARU (%d)! (+4%% Waras • 0 AP • Baterai %d%%)", "🏆 NEW HIGH SCORE (%d)! (+4%% Sanity • 0 AP • Battery %d%%)") % [score, console_battery]
		else:
			msg = L("🎮 Sesi latihan selesai! Skor: %d (0 AP • Baterai %d%%)", "🎮 Free-play session over! Score: %d (0 AP • Battery %d%%)") % [score, console_battery]
	save_game()
	state_updated.emit()
	return {
		"san_gain": san_gain,
		"is_record": is_rec,
		"battery": console_battery,
		"msg": msg
	}

func eat_food_interactive(half_portion: bool = false, hot_bonus: bool = true) -> String:
	if is_game_over or is_victory:
		return ""
	if not half_soup_open and int(inventory["food"]) <= 0:
		var m: String = L("Stok Kaleng Sup habis!", "Out of Canned Soup!")
		notification_triggered.emit(m)
		return m
	if half_portion:
		if half_soup_open:
			half_soup_open = false
		else:
			inventory["food"] -= 1
			half_soup_open = true
			record_item_change(L("%s Sup -1 (Dibagi 2)", "%s Soup -1 (Split 1/2)") % ico("food"))
		hunger = clampi(hunger + 32, 0, 100)
	else:
		if half_soup_open:
			half_soup_open = false
			hunger = clampi(hunger + 32, 0, 100)
		else:
			inventory["food"] -= 1
			record_item_change(L("%s Sup -1", "%s Soup -1") % ico("food"))
			hunger = clampi(hunger + 58, 0, 100)
	if hot_bonus:
		health = clampi(health + 6, 0, 100)
		sanity = clampi(sanity + 5, 0, 100)
	_refresh_status_flags()
	var msg: String = L("🍲 Sup hangat disantap! (%s)", "🍲 Warm soup eaten! (%s)") % (L("Setengah Porsi Hemat", "Half Ration Saved") if half_portion else L("Porsi Penuh +6 HP", "Full Portion +6 HP"))
	last_action_note = msg
	save_game()
	state_updated.emit()
	notification_triggered.emit(msg)
	return msg

func drink_water_interactive(perfect_sip: bool = true) -> String:
	if is_game_over or is_victory:
		return ""
	if int(inventory["water"]) <= 0:
		var m: String = L("Stok Botol Air habis!", "Out of Clean Water!")
		notification_triggered.emit(m)
		return m
	inventory["water"] -= 1
	var thirst_gain: int = 62 if perfect_sip else 48
	var san_gain: int = (22 if selected_character == "siska" else 14) if perfect_sip else (15 if selected_character == "siska" else 8)
	thirst = clampi(thirst + thirst_gain, 0, 100)
	sanity = clampi(sanity + san_gain, 0, 100)
	_refresh_status_flags()
	record_item_change(L("%s Air -1", "%s Water -1") % ico("water"))
	var msg: String = L("💧 Air bersih diminum! (+%d%% Segar, +%d%% Waras)", "💧 Clean water drunk! (+%d%% Hydration, +%d%% Sanity)") % [thirst_gain, san_gain]
	last_action_note = msg
	save_game()
	state_updated.emit()
	notification_triggered.emit(msg)
	return msg

func use_medkit_interactive(perfect_wrap: bool = true) -> String:
	if is_game_over or is_victory:
		return ""
	if int(inventory["medkit"]) <= 0:
		var m: String = L("Stok Kotak P3K habis!", "Out of Medkits!")
		notification_triggered.emit(m)
		return m
	inventory["medkit"] -= 1
	var base_heal: int = 85 if selected_character == "siska" else 68
	if not perfect_wrap:
		base_heal -= 10
	health = clampi(health + base_heal, 0, 100)
	sanity = clampi(sanity + 8, 0, 100)
	is_injured = false
	_refresh_status_flags()
	record_item_change(L("%s P3K -1", "%s Medkit -1") % ico("medkit"))
	var msg: String = L("➕ Luka diperban rapi! (+%d%% HP & Sembuh Total)", "➕ Wounds bandaged cleanly! (+%d%% HP & Injury Cured)") % base_heal
	last_action_note = msg
	save_game()
	state_updated.emit()
	notification_triggered.emit(msg)
	return msg

func has_dual_radio_routes() -> bool:
	return bool(quest_flags.get("has_vaccine_case", false)) and bool(quest_flags.get("has_roof_flare", false)) and stage >= 5

func _get_daily_radio_broadcast() -> String:
	var n401: String = get_slot_name("401")
	var n403: String = get_slot_name("403")
	var n405: String = get_slot_name("405")
	if not bool(quest_flags.get("has_keycard_405", false)):
		return L("Siaran taktis menyebut Kartu Akses %s tertinggal di area dokumen %s.", "Tactical broadcast reports %s Keycard was left inside %s's desk files.") % [get_slot_code("405"), n401]
	if not bool(quest_flags.get("has_roof_flare", false)):
		var flare_spot: String = L("Peti Terkunci %s", "%s Lockbox") % get_slot_code("401") if current_chapter == 4 else (L("Brankas %s", "%s Safe") % get_slot_code("401") if current_chapter >= 2 else L("Lemari Besi 401", "Safe 401"))
		return L("Frekuensi militer menyarankan mencari Suar & Kode Evakuasi di %s atau meja komando %s.", "Military band advises locating the Evac Flare & Codes inside %s or %s Desk.") % [flare_spot, n405]
	if not bool(quest_flags.get("has_bolt_cutter", false)):
		return L("Laporan teknisi menyebut Pemotong Rantai Baja berada di meja kerja %s.", "Technician log confirms a Steel Bolt Cutter sits at %s's workbench.") % n403
	if not bool(quest_flags.get("has_vaccine_case", false)):
		return L("Tim Hazmat masih mencari Koper Sampel Vaksin yang tersegel di %s.", "Hazmat squad is still searching for the sealed Vaccine Sample Case inside %s.") % n405
	if current_chapter == 3:
		return L("Seluruh kanal darurat memantau titik akses terowongan basement. Jaga palka hingga fajar ke-10 atau rute evakuasi!", "All emergency bands are tracking the basement tunnel exit. Hold the hatch until Day 10 or extraction!")
	elif current_chapter >= 5:
		return L("Seluruh kanal darurat memantau Gerbang Evakuasi Q5. Pertahankan pos karantina hingga evakuasi tiba!", "All emergency bands are tracking Evac Gate Q5. Hold the quarantine post until extraction arrives!")
	return adapt_text_for_chapter(L("Seluruh kanal darurat memantau titik evakuasi atap. Jaga barikade hingga evakuasi tiba!", "All emergency bands are tracking the rooftop zone. Hold the barricade until extraction arrives!"))

func send_radio_evac_signal(route_choice: String = "auto") -> String:
	if is_game_over or is_victory:
		return ""
	if not inventory.get("has_radio", false):
		var m := L("Kamu belum memiliki Radio.", "You don't have a Radio yet.")
		notification_triggered.emit(m)
		return m
	if radio_used_today:
		var m := L("Radio sudah dinyalakan hari ini.", "The Radio has already been used today.")
		notification_triggered.emit(m)
		return m

	radio_used_today = true
	consume_action_point(1)
	var rad_sanity := 35 if radar_calibrated_today else 25
	sanity = clampi(sanity + rad_sanity, 0, 100)
	_refresh_status_flags()
	record_item_change(L("%s Sinyal Radio", "%s Radio Signal") % ico("radio"))
	var msg := ""
	var use_hazmat := (route_choice == "hazmat") or (route_choice == "auto" and bool(quest_flags.get("has_vaccine_case", false)))
	var use_heli := (route_choice == "helicopter") or (route_choice == "auto" and not use_hazmat and bool(quest_flags.get("has_roof_flare", false)))

	var rest_hint: String = L("Klik Tenda Atap", "Use Tent") if current_chapter == 4 else (L("Klik Velbed", "Use Cot") if current_chapter in [2, 5] else (L("Klik Matras", "Use Bunk") if current_chapter == 3 else L("Klik Tempat Tidur", "Use Bed")))
	if use_hazmat and bool(quest_flags.get("has_vaccine_case", false)):
		quest_flags["hazmat_signal_sent"] = true
		msg = L("📻 KODE SAMPEL VAKSIN DITERIMA! Regu Ekstraksi Lapis Baja Hazmat menjemputmu malam ini (%s)!", "📻 VACCINE CODE CONFIRMED! Armored Hazmat Extraction Squad will extract you tonight (%s)!") % rest_hint
	elif use_heli and bool(quest_flags.get("has_roof_flare", false)):
		if stage >= 5:
			quest_flags["heli_signal_sent"] = true
			var land_spot: String = L("di titik ekstraksi", "at the extraction pad") if current_chapter >= 5 else L("di atap", "on the roof")
			msg = L("📻 FREKUENSI & SUAR TERHUBUNG! Helikopter Penyelamat mendarat %s malam ini (%s)!", "📻 CHOPPER SIGNAL LOCKED! Rescue Chopper arrives %s tonight (%s)!") % [land_spot, rest_hint]
		else:
			var range_spot: String = L("zona ekstraksi", "the extraction zone") if current_chapter >= 5 else L("jangkauan atap", "rooftop range")
			msg = L("📻 Frekuensi Helikopter tersimpan! Helikopter baru masuk %s mulai Day 5—bertahanlah!", "📻 Chopper frequency saved! Helicopter enters %s starting Day 5—hang in there!") % range_spot
	else:
		msg = L("📻 Info Radio: ", "📻 Radio Broadcast: ") + _get_daily_radio_broadcast()
	last_action_note = msg
	save_game()
	state_updated.emit()
	notification_triggered.emit(msg)
	return msg

func use_radio_on_table() -> String:
	return send_radio_evac_signal("auto")

func check_pending_victory_on_sleep() -> bool:
	if bool(quest_flags.get("hazmat_signal_sent", false)) and bool(quest_flags.get("has_vaccine_case", false)):
		var c405_code := get_slot_code("405")
		trigger_victory_state(
			L("EKSTRAKSI SAMPEL VAKSIN BERHASIL! (DAY %d)", "HAZMAT VACCINE EXTRACTION COMPLETE! (DAY %d)") % day,
			adapt_text_for_chapter(L("Sinyal verifikasi dari Radio Kamar 404 memandu kendaraan lapis baja Hazmat menerobos halaman gedung. Kamu dievakuasi dengan pengawalan ketat bersama Koper Sampel Vaksin yang menjadi harapan hidup seluruh kota!", "Your verified Radio signal guided armored Hazmat APCs through the courtyard. You were evacuated under armed escort with the Vaccine Case—humanity's last hope for the city!")),
			"hazmat",
			L("ENDING 2/5 • EKSTRAKSI MEDIS HAZMAT", "ENDING 2/5 • HAZMAT MEDICAL EXTRACTION"),
			"%s [color=#4ade80]✓ %s[/color]   ➔   %s [color=#4ade80]✓ %s[/color]   ➔   %s [color=#4ade80]✓ %s[/color]" % [
				ico("keycard", 18), L("Kartu Akses %s", "Keycard %s") % c405_code,
				ico("vaccine", 18), L("Sampel Vaksin %s", "Vaccine Case %s") % c405_code,
				ico("radio", 18), L("Sinyal Ekstraksi Hazmat", "Hazmat Signal Sent")
			]
		)
		return true
	if bool(quest_flags.get("heli_signal_sent", false)) and inventory.get("has_radio", false) and bool(quest_flags.get("has_roof_flare", false)):
		trigger_victory_state(
			L("EVAKUASI HELIKOPTER ATAP BERHASIL! (DAY %d)", "ROOFTOP HELICOPTER EVACUATION! (DAY %d)") % day,
			adapt_text_for_chapter(L("Kamu berlari ke atap Lantai 4 dan menyalakan Suar Merah tepat setelah memancarkan kode frekuensi Radio! Helikopter penyelamat militer menembus kepulan asap malam dan menarikmu naik meninggalkan kerumunan zombie di bawah!", "You sprinted to the 4th-floor roof and lit the Red Flare right after transmitting the Radio codes! A military chopper broke through the smoke and hoisted you out above the horde!")),
			"helicopter",
			L("ENDING 1/5 • EVAKUASI HELIKOPTER ATAP", "ENDING 1/5 • ROOFTOP CHOPPER RESCUE"),
			"%s [color=#4ade80]✓ %s[/color]   ➔   %s [color=#4ade80]✓ %s[/color]   ➔   %s [color=#4ade80]✓ %s[/color]" % [
				ico("radio", 18), L("Radio Darurat", "Emergency Radio"),
				ico("flare", 18), L("Suar & Frekuensi Atap", "Roof Flare & Codes"),
				ico("radio", 18), L("Pancaran Sinyal Atap", "Chopper Signal Sent")
			]
		)
		return true
	return false

func get_ending_routes_progress_bb() -> String:
	var c1 := get_slot_code("401")
	var c2 := get_slot_code("402")
	var c3 := get_slot_code("403")
	var c5 := get_slot_code("405")
	var r_parts: int = int(inventory.get("radio_parts", 0))
	var r1_s1: String = "[color=#15803d]✓ Radio[/color]" if inventory.get("has_radio", false) else ("[color=#92400e]○ %s[/color]" % (L("Rakit Radio (%d/3 Part)", "Build Radio (%d/3 Parts)") % r_parts))
	var r1_s2 := ("[color=#15803d]✓ %s[/color]" % L("Suar Atap", "Roof Flare")) if quest_flags.get("has_roof_flare", false) else ("[color=#92400e]○ %s (%s/%s)[/color]" % [L("Suar", "Flare"), c1, c5])
	var r1_s3 := ("[color=#15803d]✓ %s[/color]" % L("Sinyal Siap!", "Signal Ready!")) if quest_flags.get("heli_signal_sent", false) else ("[color=#92400e]○ Radio (Day 5+)[/color]")

	var r2_s1 := ("[color=#15803d]✓ %s %s[/color]" % [L("Kartu", "Keycard"), c5]) if quest_flags.get("has_keycard_405", false) else ("[color=#92400e]○ %s (%s)[/color]" % [L("Kartu", "Card"), c1])
	var r2_s2 := ("[color=#15803d]✓ %s[/color]" % L("Vaksin", "Vaccine")) if quest_flags.get("has_vaccine_case", false) else ("[color=#92400e]○ %s (%s)[/color]" % [L("Vaksin", "Case"), c5])
	var r2_s3 := ("[color=#15803d]✓ %s[/color]" % L("Jemputan Siap!", "Escort Ready!")) if quest_flags.get("hazmat_signal_sent", false) else ("[color=#92400e]○ %s %s/Radio[/color]" % [L("Lapor", "Deliver"), c5])

	var nb_map := get_neighbor_402_name()
	var r3_s1 := ("[color=#15803d]✓ %s %s[/color]" % [L("Peta", "Map"), nb_map]) if quest_flags.get("has_sewer_map", false) else ("[color=#92400e]○ %s %s[/color]" % [L("Bantu", "Help"), c2])
	var r3_s2 := ("[color=#15803d]✓ %s[/color]" % L("Pemotong", "Cutter")) if quest_flags.get("has_bolt_cutter", false) else ("[color=#92400e]○ %s (%s)[/color]" % [L("Alat", "Cutter"), c3])
	var r3_s3 := ("[color=#15803d]✓ %s[/color]" % L("Siap Kabur!", "Ready to Flee!")) if (quest_flags.get("has_sewer_map", false) and quest_flags.get("has_bolt_cutter", false)) else ("[color=#92400e]○ %s %s[/color]" % [L("Jemput di", "Meet at"), c2])

	var r3_label: String = L("Pagar Kawat", "Wire Fence") if current_chapter >= 5 else (L("Tangga Turun", "Roof Descent") if current_chapter == 4 else L("Terowongan", "Tunnel"))
	return (
		"[b]%s[/b]\n" % L("Tahapan Menuju Ending (4 Rute Keluar):", "Ending Route Progress (4 Escape Paths):") +
		"1. %s [b]%s:[/b] %s ➔ %s ➔ %s\n" % [ico("flare", 16), L("Helikopter", "Helicopter"), r1_s1, r1_s2, r1_s3] +
		"2. %s [b]%s:[/b] %s ➔ %s ➔ %s\n" % [ico("vaccine", 16), L("Vaksin Hazmat", "Hazmat Vaccine"), r2_s1, r2_s2, r2_s3] +
		"3. %s [b]%s %s:[/b] %s ➔ %s ➔ %s\n" % [ico("cutter", 16), r3_label, c2, r3_s1, r3_s2, r3_s3] +
		"4. %s [b]%s:[/b] %s" % [ico("pipe", 16), L("Bertahan Penuh", "Full Survival"), L("Bertahan hidup hingga [b]Day 10[/b] (Sekarang Day %d)", "Survive all the way to [b]Day 10[/b] (Now Day %d)") % day]
	)

# =========================================================================
# SISTEM EKSPLORASI INTERAKTIF DALAM RUANGAN, NOISE METER, & KAMAR BERKEMBANG
# =========================================================================
func get_corridor_door_badge(room_id: String) -> String:
	var cam_tag: String = ""
	if current_chapter == 2 and cctv_scouted_today:
		if room_id == cctv_diverted_room or (room_id == "402" and cctv_diverted_room == "corridor"):
			cam_tag = " 🔊"
		elif cctv_scanned_cams.has(room_id) or (room_id == "402" and cctv_scanned_cams.has("corridor")):
			cam_tag = " 📹"
	match room_id:
		"401":
			return ("✓" if int(room_visit_counts.get("401", 0)) > 0 else "") + cam_tag
		"402":
			if quest_flags.get("has_sewer_map", false) and quest_flags.get("has_bolt_cutter", false):
				return "❗" + cam_tag
			return ("✓" if int(room_visit_counts.get("402", 0)) > 0 else "") + cam_tag
		"403":
			return ("✓" if int(room_visit_counts.get("403", 0)) > 0 else "") + cam_tag
		"405":
			if not quest_flags.get("unlocked_405", false):
				return ("💳" if quest_flags.get("has_keycard_405", false) else "🔒") + cam_tag
			if quest_flags.get("has_vaccine_case", false):
				return "❗" + cam_tag
			return "🔓" + cam_tag
	return ""

func get_corridor_door_hint(room_id: String) -> String:
	var nb_n := get_neighbor_402_name()
	var nm := get_slot_name(room_id)
	var cctv_note := ""
	if current_chapter == 2 and cctv_scouted_today:
		var q_k := "corridor" if room_id == "402" else room_id
		if cctv_diverted_room == q_k:
			cctv_note = L("\n🔊 [CCTV Interkom]: Gerombolan dialihkan jauh — Kebisingan awal 0% & risiko sergapan sangat rendah!", "\n🔊 [CCTV Intercom]: Infected lured away — Starts at 0% Noise with drastically lower ambush risk!")
		elif cctv_scanned_cams.has(q_k) or cctv_scanned_cams.has(room_id):
			cctv_note = "\n📹 [CCTV]: " + get_cctv_sector_intel(q_k)
	match room_id:
		"401":
			var v401 := int(room_visit_counts.get("401", 0))
			if v401 == 0:
				return (L("🚪 %s — Pintu sedikit terbuka & gelap. Geledah persediaan, meja dokumen, & brankas terkunci.", "🚪 %s — Door slightly ajar & dark. Search supplies, document desk, & locked safe.") % nm) + cctv_note
			return (L("🚪 %s (Kunjungan #%d) — Area gelap penuh sisa perlengkapan & logistik darurat.", "🚪 %s (Visit #%d) — Dark sector holding leftover gear & emergency supplies.") % [nm, v401 + 1]) + cctv_note
		"402":
			if quest_flags.get("has_sewer_map", false) and quest_flags.get("has_bolt_cutter", false):
				return (L("🚪 %s — 🔓 RUTE LOLOS LENGKAP! Ketuk untuk mengajak %s kabur menembus sektor!", "🚪 %s — 🔓 ESCAPE ROUTE READY! Knock to break out with %s!") % [nm, nb_n]) + cctv_note
			elif quest_flags.get("has_sewer_map", false):
				return (L("🚪 %s — %s menunggu Pemotong Rantai dari %s (bisa barter / berobat).", "🚪 %s — %s waits for the Bolt Cutter from %s (can trade or heal).") % [nm, nb_n, get_slot_name("403")]) + cctv_note
			return (L("🚪 %s — Tampak cahaya lampu darurat penyintas dari balik pintu.", "🚪 %s — Warm emergency light shines faintly from inside.") % nm) + cctv_note
		"403":
			var v403 := int(room_visit_counts.get("403", 0))
			if not quest_flags.get("has_bolt_cutter", false):
				return (L("🚪 %s — Area teknisi gelap penuh bekas cakaran. Ada meja perkakas & loker dirantai.", "🚪 %s — Dark technical area covered in claw marks. Holds a workbench & chained locker.") % nm) + cctv_note
			return (L("🚪 %s (Kunjungan #%d) — Gelap & rawan sergapan zombie, menyimpan peti P3K & logistik.", "🚪 %s (Visit #%d) — Dark and ambush-prone, hiding medical crates & rations.") % [nm, v403 + 1]) + cctv_note
		"405":
			if not quest_flags.get("unlocked_405", false):
				if quest_flags.get("has_keycard_405", false):
					return (L("💳 %s — Kartu Akses siap! Klik untuk membuka segel magnetik.", "💳 %s — Keycard ready! Click to unseal magnetic lock.") % nm) + cctv_note
				return (L("🔒 %s — Disegel magnetik! Cari Kartu Akses di %s (atau bobol 2 Perkakas).", "🔒 %s — Magnetically sealed! Find Keycard in %s (or force with 2 Toolkits).") % [nm, get_slot_name("401")]) + cctv_note
			if quest_flags.get("has_vaccine_case", false):
				return (L("🚪 %s — 🧬 REGU EKSTRAKSI SIAGA! Serahkan Koper Vaksin untuk Evakuasi!", "🚪 %s — 🧬 EXTRACTION SQUAD READY! Deliver the Vaccine Case!") % nm) + cctv_note
			return (L("🔓 %s — Segel terbuka! Masuk untuk mencari Koper Vaksin & suar evakuasi.", "🔓 %s — Unsealed! Enter to locate the Vaccine Case & evac flares.") % nm) + cctv_note
		"corridor":
			return (L("📦 %s — Masuk untuk menggeledah troli/kontainer logistik, meja jaga, & loker.", "📦 %s — Search emergency cart/container, security desk, & wall locker.") % nm) + cctv_note
	return ""

func try_open_corridor_target(target_id: String, with_weapon: bool) -> Dictionary:
	if is_game_over or is_victory:
		return {}

	if target_id == "405" and not bool(quest_flags.get("unlocked_405", false)):
		if bool(quest_flags.get("has_keycard_405", false)):
			quest_flags["unlocked_405"] = true
			notification_triggered.emit(adapt_text_for_chapter(L("💳 Kartu Akses 405 diterima! Segel magnetik Pos Karantina terbuka!", "💳 Keycard 405 accepted! Quarantine Post magnetic lock disengaged!")))
			return start_room_exploration("405", with_weapon)
		else:
			return {
				"mode": "locked_405",
				"can_force": int(inventory.get("toolkit", 0)) >= 2,
				"msg": adapt_text_for_chapter(L("🔒 Pintu Kamar 405 disegel magnetik Karantina!\n• Cari Kartu Akses 405 di Laci Meja Kamar 401, ATAU\n• Bobol paksa segelnya menggunakan 2 Kotak Perkakas.", "🔒 Door 405 is magnetically sealed by Quarantine!\n• Find Keycard 405 inside Room 401's desk drawer, OR\n• Force the lock using 2 Toolkits."))
			}

	visited_rooms[target_id] = true

	if target_id == "402":
		room_visit_counts["402"] = int(room_visit_counts.get("402", 0)) + 1
		_mark_door_used_keep_daytime_for_vn()
		return {
			"mode": "vn",
			"vn_data": _build_vn_tree("day_room_402")
		}

	if target_id == "405" and bool(quest_flags.get("has_vaccine_case", false)):
		room_visit_counts["405"] = int(room_visit_counts.get("405", 0)) + 1
		_mark_door_used_keep_daytime_for_vn()
		return {
			"mode": "vn",
			"vn_data": _build_vn_tree("day_room_405_extract")
		}

	return start_room_exploration(target_id, with_weapon)

func force_unlock_405_with_toolkits(with_weapon: bool) -> Dictionary:
	if int(inventory.get("toolkit", 0)) < 2:
		notification_triggered.emit(L("Butuh minimal 2 Kotak Perkakas untuk membobol segel magnetik!", "Requires at least 2 Toolkits to breach the magnetic lock!"))
		return {}
	inventory["toolkit"] -= 2
	quest_flags["unlocked_405"] = true
	visited_rooms["405"] = true
	record_item_change(L("%s Perkakas -2", "%s Toolkit -2") % ico("toolkit"))
	notification_triggered.emit(adapt_text_for_chapter(L("🧰 Segel Kamar 405 berhasil dibobol paksa dengan 2 Perkakas!", "🧰 Door 405 lock breached using 2 Toolkits!")))
	return start_room_exploration("405", with_weapon)

func _get_chapter_explore_spots(room_id: String) -> Array[Dictionary]:
	if current_chapter == 2:
		match room_id:
			"401":
				return [
					{ "name": L("🗄️ Loker Bekal Satpam", "🗄️ Guard Ration Locker"), "hint": L("Sisa ransum kaleng & air minum (+22% Bising)", "Leftover soup cans & water (+22% Noise)"), "locked": false, "searched": false, "noise_add": 22, "pool": "kitchen" },
					{ "name": L("🗂️ Laci Meja Kunci 101", "🗂️ Desk 101 Key Drawer"), "hint": (L("Kartu akses biru-kuning tampak di laci (+20% Bising)", "A yellow access card peeks out (+20% Noise)") if not quest_flags.get("has_keycard_405", false) else L("Periksa catatan pos jaga (+20% Bising)", "Search guard desk drawers (+20% Noise)")), "locked": false, "searched": false, "noise_add": 20, "pool": "desk_401" },
					{ "name": L("🔒 Brankas Keamanan Lobi", "🔒 Lobby Security Safe"), "hint": L("Pakai 1 Perkakas (Senyap) atau Bongkar Paksa (+42% Bising)", "Use 1 Toolkit (Silent) or Pry Open (+42% Noise)"), "locked": true, "searched": false, "noise_add": 42, "pool": "safe_401" },
					{ "name": L("🎒 Tas Pengunjung Lobi", "🎒 Lobby Visitor Duffel"), "hint": L("Tas besar tertinggal di pojok gelap (+26% Bising)", "Heavy bag left in the dark corner (+26% Noise)"), "locked": false, "searched": false, "noise_add": 26, "pool": "bag_general" }
				]
			"403":
				return [
					{ "name": L("📦 Rak Stok Kantin 103", "📦 Cafe 103 Supply Rack"), "hint": L("Periksa kotak ransum di rak besi (+24% Bising)", "Check ration crates on the steel rack (+24% Noise)"), "locked": false, "searched": false, "noise_add": 24, "pool": "shelf_403" },
					{ "name": L("🧰 Meja Teknisi Lobi", "🧰 Lobby Maint. Bench"), "hint": (L("Ada Pemotong Rantai Baja di atas meja (+22% Bising)", "Steel Bolt Cutter atop the bench (+22% Noise)") if not quest_flags.get("has_bolt_cutter", false) else L("Cari perkakas & racun hama (+22% Bising)", "Search spare tools & poison (+22% Noise)")), "locked": false, "searched": false, "noise_add": 22, "pool": "bench_403" },
					{ "name": L("🔒 Loker Sekring Dirantai", "🔒 Chained Breaker Locker"), "hint": L("Pakai 1 Perkakas (Senyap) atau Bongkar Paksa (+44% Bising)", "Use 1 Toolkit (Silent) or Force Open (+44% Noise)"), "locked": true, "searched": false, "noise_add": 44, "pool": "locker_403" },
					{ "name": L("➕ Kotak P3K Dinding", "➕ Wall Medkit Box"), "hint": L("Kotak medis darurat di balik meja kasir (+26% Bising)", "Emergency crate behind the counter (+26% Noise)"), "locked": false, "searched": false, "noise_add": 26, "pool": "med_crate" }
				]
			"405":
				return [
					{ "name": L("🧪 Peti Medis Gerbang 105", "🧪 Gate 105 Med Fridge"), "hint": L("Ambil stok P3K & air steril (+20% Bising)", "Take Medkits & sterile water (+20% Noise)"), "locked": false, "searched": false, "noise_add": 20, "pool": "med_crate" },
					{ "name": L("💻 Terminal Kontrol Gerbang", "💻 Gate Control Terminal"), "hint": L("Catatan frekuensi evakuasi & suar (+20% Bising)", "Evac radio codes & flares (+20% Noise)"), "locked": false, "searched": false, "noise_add": 20, "pool": "desk_405" },
					{ "name": L("🔒 Koper Bio-Lab Tersegel", "🔒 Sealed Bio-Lab Case"), "hint": L("Koper Sampel Terkunci! (1 Perkakas / Bongkar Paksa)", "Locked Sample Case! (1 Toolkit / Force)"), "locked": true, "searched": false, "noise_add": 40, "pool": "vaccine_405" },
					{ "name": L("📦 Peti Darurat Pos Depan", "📦 Front Post Crate"), "hint": L("Ransum & disinfektan petugas (+24% Bising)", "Officer rations & disinfectant (+24% Noise)"), "locked": false, "searched": false, "noise_add": 24, "pool": "kitchen" }
				]
			_:
				return [
					{ "name": L("🛒 Troli Paket Lobi", "🛒 Lobby Parcel Trolley"), "hint": L("Sisa paket makanan, air, & obat (+22% Bising)", "Leftover parcels with rations & meds (+22% Noise)"), "locked": false, "searched": false, "noise_add": 22, "pool": "kitchen" },
					{ "name": L("📻 Meja Jaga Resepsionis", "📻 Reception Guard Desk"), "hint": L("Periksa laci penjaga & modul radio (+22% Bising)", "Check guard drawers & radio parts (+22% Noise)"), "locked": false, "searched": false, "noise_add": 22, "pool": "guard_desk" },
					{ "name": L("🔒 Loker Kaca Lobi", "🔒 Lobby Glass Locker"), "hint": L("Pakai 1 Perkakas (Senyap) atau Pecahkan Kaca (+42% Bising)", "Use 1 Toolkit (Silent) or Smash Glass (+42% Noise)"), "locked": true, "searched": false, "noise_add": 42, "pool": "locker_403" },
					{ "name": L("📦 Koper Pengunjung Dekat Tangga", "📦 Stairwell Luggage Stack"), "hint": L("Tumpukan koper dekat tangga lobi (+28% Bising)", "Luggage beside the infested lobby stairs (+28% Noise)"), "locked": false, "searched": false, "noise_add": 28, "pool": "bag_general" }
				]
	elif current_chapter == 3:
		match room_id:
			"401":
				return [
					{ "name": L("🗄️ Peti Ransum Ruang Pompa", "🗄️ Pump Room Ration Crate"), "hint": L("Kaleng makanan & botol air teknisi (+22% Bising)", "Technician soup cans & water (+22% Noise)"), "locked": false, "searched": false, "noise_add": 22, "pool": "kitchen" },
					{ "name": L("🗂️ Laci Panel Pompa B1", "🗂️ Pump B1 Control Drawer"), "hint": (L("Kartu akses menyembul di buku log (+20% Bising)", "Access card peeks from the logbook (+20% Noise)") if not quest_flags.get("has_keycard_405", false) else L("Periksa laci catatan tekanan pipa (+20% Bising)", "Check pipe pressure drawers (+20% Noise)")), "locked": false, "searched": false, "noise_add": 20, "pool": "desk_401" },
					{ "name": L("🔒 Brankas Katup Utama", "🔒 Main Valve Safe"), "hint": L("Pakai 1 Perkakas (Senyap) atau Bongkar Paksa (+42% Bising)", "Use 1 Toolkit (Silent) or Pry Open (+42% Noise)"), "locked": true, "searched": false, "noise_add": 42, "pool": "safe_401" },
					{ "name": L("🎒 Tas Kerja Mekanik", "🎒 Mechanic Toolbag"), "hint": L("Tas berat di dekat pipa drainase (+26% Bising)", "Heavy bag beside the drain pipes (+26% Noise)"), "locked": false, "searched": false, "noise_add": 26, "pool": "bag_general" }
				]
			"403":
				return [
					{ "name": L("📦 Rak Genset B3", "📦 Generator B3 Rack"), "hint": L("Periksa kotak cadangan di rak besi (+24% Bising)", "Check spare crates on steel rack (+24% Noise)"), "locked": false, "searched": false, "noise_add": 24, "pool": "shelf_403" },
					{ "name": L("🧰 Meja Kerja Pipa B3", "🧰 Basement Pipe Bench"), "hint": (L("Pemotong Rantai Baja ada di meja bengkel! (+22% Bising)", "Steel Bolt Cutter rests on the bench! (+22% Noise)") if not quest_flags.get("has_bolt_cutter", false) else L("Cari perkakas & racun hama (+22% Bising)", "Search tools & poison (+22% Noise)")), "locked": false, "searched": false, "noise_add": 22, "pool": "bench_403" },
					{ "name": L("🔒 Loker Oli Dirantai", "🔒 Chained Boiler Locker"), "hint": L("Pakai 1 Perkakas (Senyap) atau Bongkar Paksa (+44% Bising)", "Use 1 Toolkit (Silent) or Force Open (+44% Noise)"), "locked": true, "searched": false, "noise_add": 44, "pool": "locker_403" },
					{ "name": L("➕ Peti Medis Teknisi", "➕ Tech Med Crate"), "hint": L("Peti P3K di sudut ruang genset (+26% Bising)", "First-aid box in the generator corner (+26% Noise)"), "locked": false, "searched": false, "noise_add": 26, "pool": "med_crate" }
				]
			"405":
				return [
					{ "name": L("🧪 Pendingin Sampel B5", "🧪 Tunnel B5 Bio Cooler"), "hint": L("Ambil stok P3K & air steril (+20% Bising)", "Take Medkits & sterile water (+20% Noise)"), "locked": false, "searched": false, "noise_add": 20, "pool": "med_crate" },
					{ "name": L("💻 Panel Kontrol Terowongan", "💻 Tunnel Control Panel"), "hint": L("Frekuensi evakuasi & suar (+20% Bising)", "Evac frequencies & flares (+20% Noise)"), "locked": false, "searched": false, "noise_add": 20, "pool": "desk_405" },
					{ "name": L("🔒 Tabung Kontainmen Vaksin", "🔒 Containment Vaccine Pod"), "hint": L("Koper Bio-Riset Terkunci! (1 Perkakas / Bongkar Paksa)", "Locked Bio Case! (1 Toolkit / Force)"), "locked": true, "searched": false, "noise_add": 40, "pool": "vaccine_405" },
					{ "name": L("📦 Peti Suplai Bawah Tanah", "📦 Underground Crate"), "hint": L("Makanan & cairan disinfektan (+24% Bising)", "Rations & disinfectant (+24% Noise)"), "locked": false, "searched": false, "noise_add": 24, "pool": "kitchen" }
				]
			_:
				return [
					{ "name": L("⚙️ Rak Suku Cadang Lorong", "⚙️ Hall Spare Parts Rack"), "hint": L("Ambil ransum, air, & obat teknisi (+22% Bising)", "Grab rations, water & meds (+22% Noise)"), "locked": false, "searched": false, "noise_add": 22, "pool": "kitchen" },
					{ "name": L("📻 Pos Kontrol Katup", "📻 Valve Control Desk"), "hint": L("Periksa laci penjaga & komponen radio (+22% Bising)", "Check guard drawers & radio gear (+22% Noise)"), "locked": false, "searched": false, "noise_add": 22, "pool": "guard_desk" },
					{ "name": L("🔒 Loker Pipa Darurat", "🔒 Emergency Pipe Locker"), "hint": L("Pakai 1 Perkakas (Senyap) atau Congkel (+42% Bising)", "Use 1 Toolkit (Silent) or Pry Open (+42% Noise)"), "locked": true, "searched": false, "noise_add": 42, "pool": "locker_403" },
					{ "name": L("📦 Peti Saluran Drainase", "📦 Drainage Channel Boxes"), "hint": L("Kotak dekat terowongan berair (+28% Bising)", "Boxes near the flooded tunnel (+28% Noise)"), "locked": false, "searched": false, "noise_add": 28, "pool": "bag_general" }
				]
	elif current_chapter == 4:
		match room_id:
			"401":
				return [
					{ "name": L("💧 Katup Tangki Air R1", "💧 Water Tank R1 Valve"), "hint": L("Ransum & botol air cadangan di samping tangki (+22% Bising)", "Spare cans & clean water beside tanks (+22% Noise)"), "locked": false, "searched": false, "noise_add": 22, "pool": "kitchen" },
					{ "name": L("🗂️ Kotak Log Penjaga Atap", "🗂️ Roof Warden Logbox"), "hint": (L("Kartu akses menyembul di map tahan air (+20% Bising)", "Access card peeks from a waterproof folder (+20% Noise)") if not quest_flags.get("has_keycard_405", false) else L("Periksa log cuaca & catatan atap (+20% Bising)", "Search weather logs & rooftop notes (+20% Noise)")), "locked": false, "searched": false, "noise_add": 20, "pool": "desk_401" },
					{ "name": L("🔒 Peti Besi Pemeliharaan Atap", "🔒 Roof Maint. Lockbox"), "hint": L("Pakai 1 Perkakas (Senyap) atau Bongkar Paksa (+42% Bising)", "Use 1 Toolkit (Silent) or Pry Open (+42% Noise)"), "locked": true, "searched": false, "noise_add": 42, "pool": "safe_401" },
					{ "name": L("🎒 Ransel Pengamat Atap", "🎒 Lookout Duffel Bag"), "hint": L("Tas kanvas basah di balik tandon (+26% Bising)", "Canvas pack tucked behind the tank (+26% Noise)"), "locked": false, "searched": false, "noise_add": 26, "pool": "bag_general" }
				]
			"403":
				return [
					{ "name": L("📦 Rak Gudang Atap R3", "📦 Roof Shed R3 Rack"), "hint": L("Periksa peti cadangan gudang seng (+24% Bising)", "Check supply boxes inside the roof shed (+24% Noise)"), "locked": false, "searched": false, "noise_add": 24, "pool": "shelf_403" },
					{ "name": L("🧰 Meja Alat Pemancar R3", "🧰 Antenna Toolbench R3"), "hint": (L("Pemotong Rantai Baja tergeletak di meja! (+22% Bising)", "Steel Bolt Cutter sits on the bench! (+22% Noise)") if not quest_flags.get("has_bolt_cutter", false) else L("Cari perkakas & racun hama (+22% Bising)", "Search tools & poison (+22% Noise)")), "locked": false, "searched": false, "noise_add": 22, "pool": "bench_403" },
					{ "name": L("🔒 Loker Kabel Atap Dirantai", "🔒 Chained Roof Locker"), "hint": L("Pakai 1 Perkakas (Senyap) atau Bongkar Paksa (+44% Bising)", "Use 1 Toolkit (Silent) or Force Open (+44% Noise)"), "locked": true, "searched": false, "noise_add": 44, "pool": "locker_403" },
					{ "name": L("➕ Peti P3K Helipad", "➕ Helipad Med Crate"), "hint": L("Kotak medis darurat di pojok gudang (+26% Bising)", "Medical box in the shed corner (+26% Noise)"), "locked": false, "searched": false, "noise_add": 26, "pool": "med_crate" }
				]
			"405":
				return [
					{ "name": L("🧪 Peti Medis Dek Helipad", "🧪 Helipad Deck Medbox"), "hint": L("Ambil stok P3K & air steril (+20% Bising)", "Take Medkits & sterile water (+20% Noise)"), "locked": false, "searched": false, "noise_add": 20, "pool": "med_crate" },
					{ "name": L("💻 Pos Pemancar Helipad R5", "💻 Helipad R5 Beacon Console"), "hint": L("Frekuensi helikopter & suar merah (+20% Bising)", "Chopper frequency logs & flares (+20% Noise)"), "locked": false, "searched": false, "noise_add": 20, "pool": "desk_405" },
					{ "name": L("🔒 Pedestal Airdrop Vaksin", "🔒 Vaccine Airdrop Pod"), "hint": L("Koper Bio-Riset Terkunci! (1 Perkakas / Bongkar Paksa)", "Locked Bio Case! (1 Toolkit / Force)"), "locked": true, "searched": false, "noise_add": 40, "pool": "vaccine_405" },
					{ "name": L("📦 Peti Ransum Terpal R5", "📦 Tarp Ration Crate R5"), "hint": L("Persediaan makanan & disinfektan (+24% Bising)", "Emergency food & disinfectant (+24% Noise)"), "locked": false, "searched": false, "noise_add": 24, "pool": "kitchen" }
				]
			_:
				return [
					{ "name": L("🪂 Peti Airdrop Atap", "🪂 Rooftop Airdrop Crate"), "hint": L("Ambil ransum, air, & obat parasut (+22% Bising)", "Grab parachute rations, water & meds (+22% Noise)"), "locked": false, "searched": false, "noise_add": 22, "pool": "kitchen" },
					{ "name": L("📻 Kotak Relai Menara Sinyal", "📻 Signal Relay Box"), "hint": L("Periksa panel & modul radio atap (+22% Bising)", "Check panel & rooftop radio modules (+22% Noise)"), "locked": false, "searched": false, "noise_add": 22, "pool": "guard_desk" },
					{ "name": L("🔒 Kotak Suar Darurat Atap", "🔒 Locked Roof Flare Box"), "hint": L("Pakai 1 Perkakas (Senyap) atau Congkel (+42% Bising)", "Use 1 Toolkit (Silent) or Pry Open (+42% Noise)"), "locked": true, "searched": false, "noise_add": 42, "pool": "locker_403" },
					{ "name": L("📦 Kardus Pagar Tangga Atap", "📦 Roof Stairwell Boxes"), "hint": L("Tumpukan kardus dekat pintu tangga pemanjat (+28% Bising)", "Boxes near the climber stairwell (+28% Noise)"), "locked": false, "searched": false, "noise_add": 28, "pool": "bag_general" }
				]
	elif current_chapter == 5:
		match room_id:
			"401":
				return [
					{ "name": L("🗄️ Kulkas Steril Tenda Q1", "🗄️ Med Tent Q1 Cooler"), "hint": L("Ransum medis & air steril karantina (+22% Bising)", "Quarantine rations & sterile water (+22% Noise)"), "locked": false, "searched": false, "noise_add": 22, "pool": "kitchen" },
					{ "name": L("🗂️ Meja Rekam Karantina Q1", "🗂️ Triage Desk Q1 Drawer"), "hint": (L("Kartu Akses Q5 menyembul di map komando (+20% Bising)", "Q5 Keycard peeks from a triage folder (+20% Noise)") if not quest_flags.get("has_keycard_405", false) else L("Periksa laci arsip medis Q1 (+20% Bising)", "Search Q1 medical drawers (+20% Noise)")), "locked": false, "searched": false, "noise_add": 20, "pool": "desk_401" },
					{ "name": L("🔒 Brankas Vaksin Lapangan", "🔒 Field Safe Q1"), "hint": L("Pakai 1 Perkakas (Senyap) atau Bongkar Paksa (+42% Bising)", "Use 1 Toolkit (Silent) or Pry Open (+42% Noise)"), "locked": true, "searched": false, "noise_add": 42, "pool": "safe_401" },
					{ "name": L("🎒 Tas Medis Lapangan", "🎒 Field Medic Pack"), "hint": L("Tas taktis tertinggal di pojok tenda (+26% Bising)", "Tactical bag in the dark tent corner (+26% Noise)"), "locked": false, "searched": false, "noise_add": 26, "pool": "bag_general" }
				]
			"403":
				return [
					{ "name": L("📦 Rak Amunisi & Stok Q3", "📦 Armory Q3 Supply Rack"), "hint": L("Periksa peti ransum di rak baja (+24% Bising)", "Check ration boxes on steel rack (+24% Noise)"), "locked": false, "searched": false, "noise_add": 24, "pool": "shelf_403" },
					{ "name": L("🧰 Meja Zeni Militer Q3", "🧰 Combat Engineer Bench Q3"), "hint": (L("Pemotong Rantai Baja ada di meja zeni! (+22% Bising)", "Steel Bolt Cutter sits on the bench! (+22% Noise)") if not quest_flags.get("has_bolt_cutter", false) else L("Cari perkakas & racun hama (+22% Bising)", "Search tools & poison (+22% Noise)")), "locked": false, "searched": false, "noise_add": 22, "pool": "bench_403" },
					{ "name": L("🔒 Loker Persenjataan Dirantai", "🔒 Chained Armory Locker"), "hint": L("Pakai 1 Perkakas (Senyap) atau Bongkar Paksa (+44% Bising)", "Use 1 Toolkit (Silent) or Force Open (+44% Noise)"), "locked": true, "searched": false, "noise_add": 44, "pool": "locker_403" },
					{ "name": L("➕ Peti Trauma Militer", "➕ Military Trauma Crate"), "hint": L("Peti P3K di sudut gudang (+26% Bising)", "First-aid box in the armory corner (+26% Noise)"), "locked": false, "searched": false, "noise_add": 26, "pool": "med_crate" }
				]
			"405":
				return [
					{ "name": L("🧪 Kulkas Antivirus Q5", "🧪 Antivirus Fridge Q5"), "hint": L("Ambil stok P3K & air steril (+20% Bising)", "Take Medkits & sterile water (+20% Noise)"), "locked": false, "searched": false, "noise_add": 20, "pool": "med_crate" },
					{ "name": L("💻 Meja Komando Evakuasi Q5", "💻 Evac Command Desk Q5"), "hint": L("Kode ekstraksi & suar militer (+20% Bising)", "Extraction frequency & flares (+20% Noise)"), "locked": false, "searched": false, "noise_add": 20, "pool": "desk_405" },
					{ "name": L("🔒 Pedestal Kontainmen Vaksin", "🔒 Vaccine Containment Pod"), "hint": L("Koper Bio-Riset Terkunci! (1 Perkakas / Bongkar Paksa)", "Locked Bio Case! (1 Toolkit / Force)"), "locked": true, "searched": false, "noise_add": 40, "pool": "vaccine_405" },
					{ "name": L("📦 Peti Logistik Hazmat Q5", "📦 Hazmat Cargo Crate Q5"), "hint": L("Ransum & cairan disinfektan (+24% Bising)", "Rations & disinfectant (+24% Noise)"), "locked": false, "searched": false, "noise_add": 24, "pool": "kitchen" }
				]
			_:
				return [
					{ "name": L("📦 Kontainer Suplai Militer", "📦 Military Supply Container"), "hint": L("Ambil ransum tempur, air, & obat (+22% Bising)", "Grab field rations, water & meds (+22% Noise)"), "locked": false, "searched": false, "noise_add": 22, "pool": "kitchen" },
					{ "name": L("📻 Pos Komunikasi Karantina", "📻 Quarantine Comms Desk"), "hint": L("Periksa laci penjaga & komponen radio (+22% Bising)", "Check guard drawers & radio gear (+22% Noise)"), "locked": false, "searched": false, "noise_add": 22, "pool": "guard_desk" },
					{ "name": L("🔒 Loker Baja Sektor Akhir", "🔒 Final Sector Steel Locker"), "hint": L("Pakai 1 Perkakas (Senyap) atau Bongkar Paksa (+42% Bising)", "Use 1 Toolkit (Silent) or Force Open (+42% Noise)"), "locked": true, "searched": false, "noise_add": 42, "pool": "locker_403" },
					{ "name": L("📦 Peti Barikade Kawat Berduri", "📦 Perimeter Barrier Boxes"), "hint": L("Tumpukan peti dekat garis luar zombie (+28% Bising)", "Boxes near the outer fence (+28% Noise)"), "locked": false, "searched": false, "noise_add": 28, "pool": "bag_general" }
				]
	return []

func start_room_exploration(room_id: String, with_weapon: bool) -> Dictionary:
	_mark_door_used_keep_daytime_for_vn()
	visited_rooms[room_id] = true
	var v_count := int(room_visit_counts.get(room_id, 0))
	var base_noise := 0 if (current_chapter == 2 and room_id == cctv_diverted_room) else clampi(12 + v_count * 8 + (get_current_level() - 1) * 5, 10, 40)

	var title_str := ""
	var bg_svg := ""
	var spots: Array[Dictionary] = _get_chapter_explore_spots(room_id)

	match room_id:
		"401":
			title_str = "%s — %s" % [get_slot_name("401").to_upper(), L("AREA GELAP", "DARKENED SECTOR") if v_count == 0 else L("SARANG TERBENGKALAI", "ABANDONED SECTOR")]
			bg_svg = "res://assets/backgrounds/explore_room_401.svg"
			if spots.is_empty():
				spots = [
					{ "name": L("🗄️ Kulkas & Dapur", "🗄️ Fridge & Kitchen"), "hint": L("Cari sisa makanan kaleng & botol air (+22% Bising)", "Check for canned food & clean water (+22% Noise)"), "locked": false, "searched": false, "noise_add": 22, "pool": "kitchen" },
					{ "name": L("🗂️ Laci Meja Dokumen", "🗂️ Document Desk Drawer"), "hint": (L("Tampak kartu kuning menyembul di laci (+20% Bising)", "A yellow keycard peeks out of the drawer (+20% Noise)") if not quest_flags.get("has_keycard_405", false) else L("Geledah laci catatan & laci obat (+20% Bising)", "Search notes & medicine drawers (+20% Noise)")), "locked": false, "searched": false, "noise_add": 20, "pool": "desk_401" },
					{ "name": L("🔒 Lemari Besi Terkunci", "🔒 Locked Iron Safe"), "hint": L("Pakai 1 Perkakas (Senyap) atau Bongkar Paksa (+42% Bising)", "Use 1 Toolkit (Silent) or Pry Open (+42% Noise)"), "locked": true, "searched": false, "noise_add": 42, "pool": "safe_401" },
					{ "name": L("🎒 Ransel Pojok Gelap", "🎒 Dark Corner Backpack"), "hint": L("Tas besar di sudut tergelap (+26% Bising)", "Heavy pack in the dark corner (+26% Noise)"), "locked": false, "searched": false, "noise_add": 26, "pool": "bag_general" }
				]
		"403":
			title_str = "%s — %s" % [get_slot_name("403").to_upper(), L("AREA TEKNISI GELAP", "DARK WORKSHOP") if v_count == 0 else L("ZONA CAKARAN ZOMBIE", "CLAW-SCARRED ZONE")]
			bg_svg = "res://assets/backgrounds/explore_room_403.svg"
			if spots.is_empty():
				spots = [
					{ "name": L("📦 Rak Besi Logistik", "📦 Steel Supply Rack"), "hint": L("Periksa kotak ransum di rak besi (+24% Bising)", "Check ration boxes on the steel rack (+24% Noise)"), "locked": false, "searched": false, "noise_add": 24, "pool": "shelf_403" },
					{ "name": L("🧰 Meja Kerja Teknisi", "🧰 Technician Workbench"), "hint": (L("Ada alat Pemotong Rantai Baja di atas meja (+22% Bising)", "A Steel Bolt Cutter sits atop the bench (+22% Noise)") if not quest_flags.get("has_bolt_cutter", false) else L("Cari sisa perkakas & racun hama (+22% Bising)", "Search spare tools & pest poison (+22% Noise)")), "locked": false, "searched": false, "noise_add": 22, "pool": "bench_403" },
					{ "name": L("🔒 Loker Darurat Dirantai", "🔒 Chained Emergency Locker"), "hint": L("Pakai 1 Perkakas (Senyap) atau Bongkar Paksa (+44% Bising)", "Use 1 Toolkit (Silent) or Force Open (+44% Noise)"), "locked": true, "searched": false, "noise_add": 44, "pool": "locker_403" },
					{ "name": L("➕ Peti Medis Sudut", "➕ Corner Medical Crate"), "hint": L("Peti darurat di sudut tergelap ruangan (+26% Bising)", "Emergency crate in the darkest corner (+26% Noise)"), "locked": false, "searched": false, "noise_add": 26, "pool": "med_crate" }
				]
		"405":
			title_str = "%s — %s" % [get_slot_name("405").to_upper(), L("ZONA KEAMANAN", "RESTRICTED ZONE")]
			bg_svg = "res://assets/backgrounds/explore_room_405.svg"
			if spots.is_empty():
				spots = [
					{ "name": L("🧪 Kulkas Serum Medis", "🧪 Medical Serum Fridge"), "hint": L("Ambil stok P3K & air steril (+20% Bising)", "Take Medkits & sterile water (+20% Noise)"), "locked": false, "searched": false, "noise_add": 20, "pool": "med_crate" },
					{ "name": L("💻 Meja Komando Evakuasi", "💻 Evacuation Command Desk"), "hint": L("Dokumen frekuensi helikopter & suar (+20% Bising)", "Chopper frequency logs & flares (+20% Noise)"), "locked": false, "searched": false, "noise_add": 20, "pool": "desk_405" },
					{ "name": L("🔒 Pedestal Koper Vaksin", "🔒 Vaccine Case Pedestal"), "hint": L("Koper Bio-Riset Terkunci! (1 Perkakas / Bongkar Paksa)", "Locked Bio-Research Case! (1 Toolkit / Force)"), "locked": true, "searched": false, "noise_add": 40, "pool": "vaccine_405" },
					{ "name": L("📦 Peti Ransum Hazmat", "📦 Hazmat Ration Crate"), "hint": L("Persediaan makanan & disinfektan (+24% Bising)", "Emergency food & disinfectant crate (+24% Noise)"), "locked": false, "searched": false, "noise_add": 24, "pool": "kitchen" }
				]
		_:
			title_str = "%s — %s" % [get_slot_name("corridor").to_upper(), get_corridor_title()]
			bg_svg = "res://assets/backgrounds/explore_corridor_depot.svg"
			if spots.is_empty():
				spots = [
					{ "name": L("🛒 Troli Darurat Koridor", "🛒 Corridor Emergency Cart"), "hint": L("Ambil sisa makanan, air, & obat (+22% Bising)", "Grab leftover rations, water, & meds (+22% Noise)"), "locked": false, "searched": false, "noise_add": 22, "pool": "kitchen" },
					{ "name": L("📻 Meja Pos Sekuriti", "📻 Security Guard Desk"), "hint": L("Periksa laci penjaga & perangkat radio (+22% Bising)", "Check guard drawers & radio gear (+22% Noise)"), "locked": false, "searched": false, "noise_add": 22, "pool": "guard_desk" },
					{ "name": L("🔒 Loker Dinding Darurat", "🔒 Locked Wall Locker"), "hint": L("Pakai 1 Perkakas (Senyap) atau Pecahkan Kaca (+42% Bising)", "Use 1 Toolkit (Silent) or Smash Glass (+42% Noise)"), "locked": true, "searched": false, "noise_add": 42, "pool": "locker_403" },
					{ "name": L("📦 Kardus Tangga Darurat", "📦 Stairwell Supply Boxes"), "hint": L("Tumpukan kardus dekat tangga zombie (+28% Bising)", "Boxes stacked beside the infested stairs (+28% Noise)"), "locked": false, "searched": false, "noise_add": 28, "pool": "bag_general" }
				]

	active_explore = {
		"room_id": room_id,
		"title": title_str,
		"bg_path": bg_svg,
		"noise": base_noise,
		"with_weapon": with_weapon,
		"spots": spots,
		"spots_searched_count": 0,
		"bag": {
			"food": 0,
			"water": 0,
			"medkit": 0,
			"rat_poison": 0,
			"toolkit": 0
		},
		"quest_found": [],
		"last_find_text": L("Sorotkan senter ke objek di dalam ruangan untuk menggeledah. Pulang sebelum kebisingan memancing zombie!", "Shine your flashlight over spots to search. Leave before noise lures the infected!"),
		"encounter": {}
	}
	state_updated.emit()
	return { "mode": "explore", "data": active_explore }

func search_explore_spot(spot_idx: int, use_toolkit_silently: bool = false, flashlight_on: bool = true) -> Dictionary:
	if active_explore.is_empty():
		return {}
	var spots: Array = active_explore["spots"]
	if spot_idx < 0 or spot_idx >= spots.size():
		return {}
	var sp: Dictionary = spots[spot_idx]
	if bool(sp.get("searched", false)):
		return { "status": "already_searched" }

	var added_noise: int = int(sp.get("noise_add", 22))
	var tool_note := ""
	if bool(sp.get("locked", false)):
		if use_toolkit_silently and int(inventory.get("toolkit", 0)) > 0:
			inventory["toolkit"] -= 1
			record_item_change(L("%s Perkakas -1", "%s Toolkit -1") % ico("toolkit"))
			added_noise = 10
			tool_note = L(" (Dibuka senyap pakai Perkakas!)", " (Picked silently using Toolkit!)")
		else:
			added_noise = int(sp.get("noise_add", 42))
			tool_note = L(" (Dibongkar paksa — SUARA KERAS!)", " (Forced open — LOUD NOISE!)")

	if not flashlight_on:
		added_noise = maxi(4, int(round(float(added_noise) * 0.65)))
		tool_note += L(" [Mode Gelap -35% Bising]", " [Dark Stealth -35% Noise]")
	if selected_character == "raka":
		added_noise = maxi(4, int(round(float(added_noise) * 0.75)))

	sp["searched"] = true
	active_explore["spots_searched_count"] = int(active_explore.get("spots_searched_count", 0)) + 1
	active_explore["noise"] = clampi(int(active_explore["noise"]) + added_noise, 0, 100)

	var bag: Dictionary = active_explore["bag"]
	var q_list: Array = active_explore["quest_found"]
	var found_parts: Array[String] = []
	var pool: String = str(sp.get("pool", "kitchen"))

	var c5_code: String = get_slot_code("405")
	match pool:
		"desk_401":
			if not bool(quest_flags.get("has_keycard_405", false)):
				quest_flags["has_keycard_405"] = true
				q_list.append(L("💳 Kartu Akses %s", "💳 Keycard %s") % c5_code)
				record_item_change(L("%s Kartu %s", "%s Keycard %s") % [ico("keycard"), c5_code])
				found_parts.append(L("💳 KARTU AKSES %s (Tahap 1 Rute Vaksin!)", "💳 %s ACCESS KEYCARD (Vaccine Route Step 1!)") % c5_code)
			bag["rat_poison"] = int(bag["rat_poison"]) + 1
			found_parts.append(L("+1 Racun Hama", "+1 Pest Poison"))
		"safe_401":
			if not bool(quest_flags.get("has_roof_flare", false)):
				quest_flags["has_roof_flare"] = true
				q_list.append(L("🧨 Suar & Kode Atap", "🧨 Roof Flare & Codes"))
				record_item_change(L("%s Suar Atap", "%s Roof Flare") % ico("flare"))
				found_parts.append(L("🧨 SUAR & KODE FREKUENSI EVAKUASI (Tahap 2 Rute Helikopter!)", "🧨 EVAC FLARE & CODES (Chopper Route Step 2!)"))
			bag["medkit"] = int(bag["medkit"]) + 1
			bag["food"] = int(bag["food"]) + 1
			found_parts.append(L("+1 P3K & +1 Sup", "+1 Medkit & +1 Soup"))
		"bench_403":
			if not bool(quest_flags.get("has_bolt_cutter", false)):
				quest_flags["has_bolt_cutter"] = true
				q_list.append(L("⛓️ Pemotong Rantai", "⛓️ Bolt Cutter"))
				record_item_change(L("%s Pemotong Rantai", "%s Bolt Cutter") % ico("cutter"))
				found_parts.append(L("⛓️ PEMOTONG RANTAI BAJA (Tahap 2 Rute Keluar!)", "⛓️ STEEL BOLT CUTTER (Secret Exit Step 2!)"))
			bag["toolkit"] = int(bag["toolkit"]) + 1
			found_parts.append(L("+1 Perkakas", "+1 Toolkit"))
		"locker_403":
			if not bool(inventory.get("has_radio", false)) and int(inventory.get("radio_parts", 0)) < 3:
				inventory["radio_parts"] = mini(3, int(inventory.get("radio_parts", 0)) + 2)
				var rp_now: int = int(inventory["radio_parts"])
				q_list.append(L("📻 Komponen Radio (%d/3)", "📻 Radio Modules (%d/3)") % rp_now)
				record_item_change(L("%s Part Radio (%d/3)", "%s Radio Parts (%d/3)") % [ico("radio"), rp_now])
				found_parts.append(L("📻 PECAHAN MODUL RADIO (%d/3 — Rakit di Meja Kerja %s!)", "📻 RADIO CIRCUIT MODULES (%d/3 — Assemble at %s Workbench!)") % [rp_now, get_home_name()])
			else:
				bag["medkit"] = int(bag["medkit"]) + 1
				bag["toolkit"] = int(bag["toolkit"]) + 1
				found_parts.append(L("+1 P3K & +1 Perkakas", "+1 Medkit & +1 Toolkit"))
		"desk_405":
			if not bool(quest_flags.get("has_roof_flare", false)):
				quest_flags["has_roof_flare"] = true
				q_list.append(L("🧨 Suar & Kode Atap", "🧨 Roof Flare & Codes"))
				record_item_change(L("%s Suar Atap", "%s Roof Flare") % ico("flare"))
				found_parts.append(L("🧨 SUAR & KODE FREKUENSI EVAKUASI (Tahap 2 Rute Helikopter!)", "🧨 EVAC FLARE & CODES (Chopper Route Step 2!)"))
			bag["water"] = int(bag["water"]) + 1
			found_parts.append(L("+1 Air Steril", "+1 Sterile Water"))
		"vaccine_405":
			if not bool(quest_flags.get("has_vaccine_case", false)):
				quest_flags["has_vaccine_case"] = true
				q_list.append(L("🧬 Koper Sampel Vaksin", "🧬 Vaccine Sample Case"))
				record_item_change(L("%s Sampel Vaksin", "%s Vaccine Sample") % ico("vaccine"))
				found_parts.append(L("🧬 KOPER SAMPEL VAKSIN (Tahap 2 Rute Hazmat!)", "🧬 VACCINE SAMPLE CASE (Hazmat Route Step 2!)"))
			bag["medkit"] = int(bag["medkit"]) + 1
			found_parts.append(L("+1 P3K Serum", "+1 Serum Medkit"))
		"guard_desk":
			if not bool(inventory.get("has_radio", false)) and int(inventory.get("radio_parts", 0)) < 3:
				inventory["radio_parts"] = mini(3, int(inventory.get("radio_parts", 0)) + 2)
				var rp_now: int = int(inventory["radio_parts"])
				q_list.append(L("📻 Komponen Radio (%d/3)", "📻 Radio Modules (%d/3)") % rp_now)
				record_item_change(L("%s Part Radio (%d/3)", "%s Radio Parts (%d/3)") % [ico("radio"), rp_now])
				found_parts.append(L("📻 ANTENA & PAPAN SIRKUIT RADIO (%d/3 — Siap Dirakit di Meja Kerja!)", "📻 RADIO ANTENNA & PCB (%d/3 — Ready at Workbench!)") % rp_now)
			elif not bool(quest_flags.get("has_keycard_405", false)) and stage >= 3:
				quest_flags["has_keycard_405"] = true
				q_list.append(L("💳 Kartu Akses %s", "💳 Keycard %s") % c5_code)
				record_item_change(L("%s Kartu %s", "%s Keycard %s") % [ico("keycard"), c5_code])
				found_parts.append(L("💳 KARTU AKSES %s CADANGAN!", "💳 SPARE KEYCARD %s!") % c5_code)
			else:
				bag["toolkit"] = int(bag["toolkit"]) + 1
				bag["water"] = int(bag["water"]) + 1
				found_parts.append(L("+1 Perkakas & +1 Air", "+1 Toolkit & +1 Water"))
		"med_crate":
			bag["medkit"] = int(bag["medkit"]) + 1
			bag["water"] = int(bag["water"]) + 1
			found_parts.append(L("+1 P3K & +1 Air", "+1 Medkit & +1 Water"))
		"shelf_403":
			bag["food"] = int(bag["food"]) + 1
			bag["rat_poison"] = int(bag["rat_poison"]) + 1
			found_parts.append(L("+1 Sup & +1 Racun", "+1 Soup & +1 Poison"))
		"bag_general":
			if randf() < 0.35:
				inventory["power_cell"] = int(inventory.get("power_cell", 0)) + 1
				bag["food"] = int(bag["food"]) + 1
				record_item_change(L("%s Baterai +1", "%s Battery +1") % ico("game"))
				found_parts.append(L("+1 Sup & +1 Baterai Konsol", "+1 Soup & +1 Power Cell"))
			elif randf() < 0.5:
				bag["food"] = int(bag["food"]) + 1
				bag["toolkit"] = int(bag["toolkit"]) + 1
				found_parts.append(L("+1 Sup & +1 Perkakas", "+1 Soup & +1 Toolkit"))
			else:
				bag["water"] = int(bag["water"]) + 1
				bag["rat_poison"] = int(bag["rat_poison"]) + 1
				found_parts.append(L("+1 Air & +1 Racun", "+1 Water & +1 Poison"))
		_:
			bag["food"] = int(bag["food"]) + 1
			bag["water"] = int(bag["water"]) + 1
			found_parts.append(L("+1 Kaleng Sup & +1 Botol Air", "+1 Canned Soup & +1 Water Bottle"))

	var find_msg: String = L("✓ %s: Ditemukan %s%s", "✓ %s: Found %s%s") % [str(sp["name"]), ", ".join(found_parts), tool_note]
	active_explore["last_find_text"] = find_msg

	# Cek apakah Kebisingan memicu Encounter Interaktif (Zombie / Penjarah)!
	var cur_noise: int = int(active_explore["noise"])
	var ambush_prob := 0.0
	if cur_noise >= 88:
		ambush_prob = 0.92
	elif cur_noise >= 68:
		ambush_prob = 0.62
	elif cur_noise >= 50:
		ambush_prob = 0.30
	if not flashlight_on:
		ambush_prob *= 0.78
	if cctv_scouted_today:
		ambush_prob *= 0.65
	if current_chapter == 2 and str(active_explore.get("room_id", "")) == cctv_diverted_room:
		ambush_prob *= 0.40

	var triggered_encounter := false
	if ambush_prob > 0.0 and randf() < ambush_prob:
		triggered_encounter = true
		var is_bandit: bool = (randf() < 0.28 and str(active_explore["room_id"]) != "405")
		if is_bandit:
			active_explore["encounter"] = {
				"enemy": "bandit",
				"title": L("⚠️ PENJARAH LIAR MENYERGAP!", "⚠️ ARMED SCAVENGER AMBUSH!"),
				"desc": L("Suara gaduhmu menarik perhatian seorang Penjarah Bersenjata yang bersembunyi di koridor! Dia menghadang pintu keluar sambil mengincar tas jarahanmu!", "Your commotion alerted an Armed Scavenger lurking outside! They block the exit eyeing your loot bag!")
			}
		else:
			active_explore["encounter"] = {
				"enemy": "zombie",
				"title": L("🧟 ZOMBIE MENEROBOS MASUK!", "🧟 ZOMBIE BURSTS IN!"),
				"desc": L("Suara berisik (%d%%) memancing seekor Zombie ganas menerjang dari balik kegelapan ke arah sorot sentermu! Pilih tindakanmu cepat!", "Loud noise (%d%%) drew a ferocious Zombie lunging out of the dark toward your beam! Act fast!") % cur_noise
			}

	state_updated.emit()
	return {
		"status": "encounter" if triggered_encounter else "ok",
		"find_msg": find_msg,
		"encounter": active_explore["encounter"]
	}

func get_explore_bag_summary() -> String:
	if active_explore.is_empty():
		return L("Kosong", "Empty")
	var bag: Dictionary = active_explore["bag"]
	var parts: Array[String] = []
	for q in active_explore.get("quest_found", []):
		parts.append(str(q))
	if int(bag.get("food", 0)) > 0:
		parts.append(L("Sup +%d", "Soup +%d") % int(bag["food"]))
	if int(bag.get("water", 0)) > 0:
		parts.append(L("Air +%d", "Water +%d") % int(bag["water"]))
	if int(bag.get("medkit", 0)) > 0:
		parts.append(L("P3K +%d", "Medkit +%d") % int(bag["medkit"]))
	if int(bag.get("rat_poison", 0)) > 0:
		parts.append(L("Racun +%d", "Poison +%d") % int(bag["rat_poison"]))
	if int(bag.get("toolkit", 0)) > 0:
		parts.append(L("Alat +%d", "Tool +%d") % int(bag["toolkit"]))
	if parts.is_empty():
		return L("Belum ada barang", "No items yet")
	return "  •  ".join(parts)

func resolve_explore_encounter(tactic: String) -> Dictionary:
	if active_explore.is_empty():
		return {}
	var enc: Dictionary = active_explore.get("encounter", {})
	var enemy_name := L("Penjarah", "Looter") if str(enc.get("enemy", "zombie")) == "bandit" else "Zombie"
	var can_pipe: bool = bool(active_explore.get("with_weapon", true)) and bool(inventory.get("weapon", false))
	var ambush_dmg: int = int(get_stage_config()["ambush_damage"])
	var bag: Dictionary = active_explore["bag"]

	if tactic == "pipe":
		if not can_pipe:
			return { "exit_room": false, "msg": L("Kamu tidak membawa Pipa Besi yang utuh!", "You don't have an intact Iron Pipe!") }
		var wear := _consume_weapon_durability()
		bag["food"] = int(bag.get("food", 0)) + 1
		run_stats["enemies_defeated"] = int(run_stats.get("enemies_defeated", 0)) + 1
		active_explore["noise"] = maxi(20, int(active_explore["noise"]) - 35)
		active_explore["encounter"] = {}
		var win_msg := L("🔧 Kamu menghantam %s itu dengan Pipa Besi hingga tumbang (+1 Sup dari tasnya)%s! Kamu bisa lanjut menggeledah atau pulang.", "🔧 You struck the %s down with your Iron Pipe (+1 Soup from their pack)%s! Keep searching or head back.") % [enemy_name, wear]
		active_explore["last_find_text"] = win_msg
		state_updated.emit()
		return { "exit_room": false, "msg": win_msg }

	elif tactic == "distract_run":
		var dropped_note := ""
		if int(bag.get("food", 0)) > 0:
			bag["food"] = int(bag["food"]) - 1
			dropped_note = L(" (Melempar 1 Sup jarahan sebagai pengalih perhatian)", " (Tossed 1 looted Soup as a decoy)")
		elif int(bag.get("water", 0)) > 0:
			bag["water"] = int(bag["water"]) - 1
			dropped_note = L(" (Melempar 1 Botol Air jarahan sebagai umpan)", " (Tossed 1 looted Water as bait)")
		elif int(bag.get("rat_poison", 0)) > 0:
			bag["rat_poison"] = int(bag["rat_poison"]) - 1
			dropped_note = L(" (Melempar botol kaca racun untuk mengalihkan suara)", " (Tossed a glass poison bottle as a distraction)")
		active_explore["encounter"] = {}
		var esc_id := adapt_text_for_chapter_lang("Kamu mengecoh %s dengan gesit%s dan berlari selamat kembali ke Kamar 404!" % [enemy_name, dropped_note], "id")
		var esc_en := adapt_text_for_chapter_lang("You outsmarted the %s%s and sprinted safely back into Room 404!" % [enemy_name, dropped_note], "en")
		var summary := finish_room_exploration(esc_id, esc_en)
		return { "exit_room": true, "msg": summary }

	else:
		var final_dmg := apply_combat_damage(ambush_dmg)
		health = clampi(health - final_dmg, 0, 100)
		is_injured = true
		record_item_change(L("%s Terluka", "%s Injured") % ico("medkit"))
		active_explore["encounter"] = {}
		if _check_immediate_death(L("Kamu tewas akibat luka serangan %s saat menerobos keluar dari eksplorasi.", "You died from %s wounds while breaking free from exploration.") % enemy_name):
			active_explore.clear()
			return { "exit_room": true, "msg": L("Tewas dalam sergapan.", "Killed in ambush.") }
		var pfx_id := ("Kamu terlambat bereaksi saat %s menerjang dan terpaksa menerobos kabur (-%d%% HP)!" if tactic == "timeout" else "Kamu menerobos hadangan %s sambil memeluk seluruh jarahanmu, namun lenganmu terluka (-%d%% HP)!") % [enemy_name, final_dmg]
		var pfx_en := ("You reacted too slowly when the %s lunged and had to force your way out (-%d%% HP)!" if tactic == "timeout" else "You barged past the %s clutching all your loot, taking a deep wound (-%d%% HP)!") % [enemy_name, final_dmg]
		var summary := finish_room_exploration(pfx_id, pfx_en)
		return { "exit_room": true, "msg": summary }

func apply_corridor_chase_outcome(escaped: bool, hits_taken: int = 0) -> String:
	if active_explore.is_empty():
		return ""
	if escaped:
		return finish_room_exploration(
			adapt_text_for_chapter_lang("⚡ Waktu penggeledahan habis! Seekor zombie mengejarmu di lorong gelap, namun kamu berhasil mengelak dan mengunci Pintu 404 tepat waktu!", "id"),
			adapt_text_for_chapter_lang("⚡ Scavenge timer ran out! A zombie chased you down the dark hallway, but you dodged clear and bolted Door 404 just in time!", "en")
		)
	var raw_dmg: int = 14 + maxi(1, hits_taken) * 5
	var final_dmg: int = apply_combat_damage(raw_dmg)
	health = clampi(health - final_dmg, 0, 100)
	is_injured = true
	record_item_change(L("%s Terluka (-%d%% HP)", "%s Injured (-%d%% HP)") % [ico("medkit"), final_dmg])
	var bag: Dictionary = active_explore.get("bag", {})
	var dropped_id: String = ""
	var dropped_en: String = ""
	for k in ["food", "water", "rat_poison", "toolkit", "medkit"]:
		if int(bag.get(k, 0)) > 0:
			bag[k] = int(bag[k]) - 1
			dropped_id = " & 1 barang jarahan terjatuh"
			dropped_en = " & 1 looted item dropped"
			break
	if _check_immediate_death(adapt_text_for_chapter(L("Kamu tertangkap kejaran zombie di lorong Lantai 4 saat waktu eksplorasi habis.", "You were caught by a pursuing zombie in the 4th-floor corridor after staying too long."))):
		active_explore.clear()
		return ""
	return finish_room_exploration(
		adapt_text_for_chapter_lang("🧟 Waktu habis & zombie menerkammu di lorong (-%d%% HP%s) sebelum kamu membanting Pintu 404!" % [final_dmg, dropped_id], "id"),
		adapt_text_for_chapter_lang("🧟 Out of time—a zombie clawed you during the hallway chase (-%d%% HP%s) before you slammed Door 404!" % [final_dmg, dropped_en], "en")
	)

func finish_room_exploration(custom_prefix: String = "", custom_prefix_en: String = "") -> String:
	if active_explore.is_empty():
		consume_action_point(1)
		save_game()
		state_updated.emit()
		return ""

	var r_id: String = str(active_explore.get("room_id", "401"))
	room_visit_counts[r_id] = int(room_visit_counts.get(r_id, 0)) + 1
	run_stats["rooms_explored"] = int(run_stats.get("rooms_explored", 0)) + 1
	var bag: Dictionary = active_explore["bag"]

	var gained_labels_id: Array[String] = []
	var gained_labels_en: Array[String] = []
	for q in active_explore.get("quest_found", []):
		gained_labels_id.append(_translate_item_change_tag(str(q), "id"))
		gained_labels_en.append(_translate_item_change_tag(str(q), "en"))

	if int(bag.get("food", 0)) > 0:
		var c := int(bag["food"])
		inventory["food"] += c
		record_item_change(L("%s Sup +%d", "%s Soup +%d") % [ico("food"), c])
		gained_labels_id.append("Sup +%d" % c)
		gained_labels_en.append("Soup +%d" % c)
	if int(bag.get("water", 0)) > 0:
		var c := int(bag["water"])
		inventory["water"] += c
		record_item_change(L("%s Air +%d", "%s Water +%d") % [ico("water"), c])
		gained_labels_id.append("Air +%d" % c)
		gained_labels_en.append("Water +%d" % c)
	if int(bag.get("medkit", 0)) > 0:
		var c := int(bag["medkit"])
		inventory["medkit"] += c
		record_item_change(L("%s P3K +%d", "%s Medkit +%d") % [ico("medkit"), c])
		gained_labels_id.append("P3K +%d" % c)
		gained_labels_en.append("Medkit +%d" % c)
	if int(bag.get("rat_poison", 0)) > 0:
		var c := int(bag["rat_poison"])
		inventory["rat_poison"] += c
		record_item_change(L("%s Racun +%d", "%s Poison +%d") % [ico("poison"), c])
		gained_labels_id.append("Racun +%d" % c)
		gained_labels_en.append("Poison +%d" % c)
	if int(bag.get("toolkit", 0)) > 0:
		var c := int(bag["toolkit"])
		inventory["toolkit"] += c
		record_item_change(L("%s Perkakas +%d", "%s Toolkit +%d") % [ico("toolkit"), c])
		gained_labels_id.append("Alat +%d" % c)
		gained_labels_en.append("Tool +%d" % c)

	var loot_id := ("Membawa pulang: " + ", ".join(gained_labels_id)) if not gained_labels_id.is_empty() else "Pulang tanpa tambahan barang."
	var loot_en := ("Brought back: " + ", ".join(gained_labels_en)) if not gained_labels_en.is_empty() else "Returned empty-handed."
	var room_label_id := get_slot_name_lang(r_id, "id")
	var room_label_en := get_slot_name_lang(r_id, "en")
	var room_label := get_slot_name(r_id)
	var loot_txt := loot_en if language == "en" else loot_id
	if custom_prefix.is_empty():
		_set_custom_diary_bi(
			"Kamu menjelajahi %s dengan senter dan kembali aman ke Kamar 404. %s" % [room_label_id, _translate_item_change_tag(loot_id, "id")],
			"You swept %s by flashlight and made it back to Room 404. %s" % [room_label_en, _translate_item_change_tag(loot_en, "en")]
		)
	else:
		var pfx_id_f: String = custom_prefix
		var pfx_en_f: String = custom_prefix_en if not custom_prefix_en.is_empty() else _translate_item_change_tag(custom_prefix, "en")
		_set_custom_diary_bi(
			"%s (%s)" % [pfx_id_f, _translate_item_change_tag(loot_id, "id")],
			"%s (%s)" % [pfx_en_f, _translate_item_change_tag(loot_en, "en")]
		)

	consume_action_point(1)
	var time_prefix := "🌙 " if is_night_time else "🌤️ "
	var toast_msg := "%s%s: %s" % [time_prefix, room_label, loot_txt]
	_set_action_note_bi(
		"%s%s: %s" % [time_prefix, room_label_id, _translate_item_change_tag(loot_id, "id")],
		"%s%s: %s" % [time_prefix, room_label_en, _translate_item_change_tag(loot_en, "en")]
	)
	active_explore.clear()
	_refresh_room_event_labels()
	save_game()
	state_updated.emit()
	return toast_msg

func reinforce_door_with_hammer(bar_gain: int, thumb_hurt: bool = false) -> String:
	if is_game_over or is_victory:
		return ""
	_transition_to_night_after_door()
	var clean_gain: int = clampi(bar_gain, 15, 45)
	barricade = clampi(barricade + clean_gain, 0, 100)
	var thumb_id: String = ""
	var thumb_en: String = ""
	if thumb_hurt and health > 4:
		health = maxi(1, health - 3)
		thumb_id = " (Jari sempat terketuk palu -3% HP)"
		thumb_en = " (Thumb grazed by hammer -3% HP)"
	var weapon_id: String = ""
	var weapon_en: String = ""
	if not inventory["weapon"] or weapon_durability < max_weapon_durability:
		inventory["weapon"] = true
		weapon_durability = mini(max_weapon_durability, weapon_durability + 1)
		record_item_change(L("%s Pipa %d/%d", "%s Pipe %d/%d") % [ico("pipe"), weapon_durability, max_weapon_durability])
		weapon_id = " & Pipa %d/%d" % [weapon_durability, max_weapon_durability]
		weapon_en = " & Pipe %d/%d" % [weapon_durability, max_weapon_durability]
	_set_custom_diary_bi(
		"Kamu memasang papan barikade di Pintu 404 (+%d%% Barikade)%s dan merawat Pipa Besi." % [clean_gain, thumb_id],
		"You hammered barricade planks onto Door 404 (+%d%% Barricade)%s and serviced the Iron Pipe." % [clean_gain, thumb_en]
	)
	var icon_p := "🌙" if is_night_time else "🔨"
	_set_action_note_bi(
		"%s Barikade Pintu +%d%%%s%s" % [icon_p, clean_gain, weapon_id, thumb_id],
		"%s Door Barricade +%d%%%s%s" % [icon_p, clean_gain, weapon_en, thumb_en]
	)
	var msg: String = last_action_note
	_refresh_room_event_labels()
	save_game()
	state_updated.emit()
	notification_triggered.emit(msg)
	return msg

func reinforce_door_today() -> String:
	if is_game_over or is_victory:
		return ""
	_transition_to_night_after_door()
	barricade = clampi(barricade + 30, 0, 100)
	var weapon_id := ""
	var weapon_en := ""
	if not inventory["weapon"] or weapon_durability < max_weapon_durability:
		inventory["weapon"] = true
		weapon_durability = mini(max_weapon_durability, weapon_durability + 1)
		record_item_change(L("%s Pipa %d/%d", "%s Pipe %d/%d") % [ico("pipe"), weapon_durability, max_weapon_durability])
		weapon_id = " & Pipa %d/%d" % [weapon_durability, max_weapon_durability]
		weapon_en = " & Pipe %d/%d" % [weapon_durability, max_weapon_durability]
	_set_custom_diary_bi(
		"Kamu menguatkan pasak tenda & palka tangga atap (+30% Barikade) dan merawat Pipa Besi." if current_chapter == 4 else "Kamu memaku papan tambahan pada pintu Kamar 404 (+30% Barikade) dan merawat Pipa Besi.",
		"You secured the tent anchors & rooftop hatch (+30% Barricade) and reinforced the Iron Pipe." if current_chapter == 4 else "You nailed extra planks onto Door 404 (+30% Barricade) and reinforced the Iron Pipe."
	)
	var bar_name_id: String = "Pengaman Atap" if current_chapter == 4 else ("Barikade Palka" if current_chapter == 3 else ("Barikade Gerbang" if current_chapter >= 2 else "Barikade Pintu"))
	var bar_name_en: String = "Roof Defense" if current_chapter == 4 else ("Hatch Barricade" if current_chapter == 3 else ("Gate Barricade" if current_chapter >= 2 else "Door Barricade"))
	var icon_r := "🌙" if is_night_time else "🔨"
	_set_action_note_bi(
		"%s %s +30%%%s" % [icon_r, bar_name_id, weapon_id],
		"%s %s +30%%%s" % [icon_r, bar_name_en, weapon_en]
	)
	var msg := last_action_note
	_refresh_room_event_labels()
	save_game()
	state_updated.emit()
	notification_triggered.emit(msg)
	return msg

func claim_window_recon_bonus() -> bool:
	if window_recon_rewarded_today:
		return false
	window_recon_rewarded_today = true
	sanity = clampi(sanity + 3, 0, 100)
	_refresh_status_flags()
	record_item_change(
		"🔭 Pengintaian Jendela 4/4 (+3% Waras)",
		"🔭 Window Recon 4/4 (+3% Sanity)"
	)
	save_game()
	state_updated.emit()
	return true

func get_early_sleep_sanity_penalty() -> int:
	if is_night_time or action_points < 2:
		return 0
	return action_points * 6

func get_active_daily_objective_hint() -> String:
	if is_game_over or is_victory:
		return ""
	if has_unresolved_room_event():
		return L("🎯 Buka Buku Catatan (Tab 3) & tangani gangguan di %s!", "🎯 Open Notebook (Tab 3) & clear the %s disturbance!") % get_home_name()
	if bool(quest_flags.get("hazmat_signal_sent", false)) or bool(quest_flags.get("heli_signal_sent", false)):
		return L("🎯 Evakuasi aktif! Klik tempat istirahat malam ini untuk kabur!", "🎯 Rescue inbound! Rest tonight to complete your escape!")
	if (hunger <= 35 or thirst <= 35 or is_injured) and (int(inventory.get("food", 0)) > 0 or int(inventory.get("water", 0)) > 0 or int(inventory.get("medkit", 0)) > 0):
		return L("🎯 Kondisi melemah — buka Lemari/Tas Logistik (0 AP)!", "🎯 Condition low — open Supplies Storage (0 AP) to recover!")
	if barricade < 55 and not is_night_time and not door_used_today:
		return L("🎯 Barikade lemah (%d%%)! Perkuat Pintu sebelum malam tiba!", "🎯 Barricade weak (%d%%)! Reinforce defenses before nightfall!") % barricade
	if not is_night_time and action_points >= 2:
		if not door_used_today:
			return L("🎯 Sisa %d AP: Jelajah %s, Rakit, atau Radio sebelum tidur!", "🎯 %d AP left: Scavenge %s, Craft, or Radio before bed!") % [action_points, get_slot_code("corridor")]
		return L("🎯 Sisa %d AP: Rakit alat, Radio, atau Konsol sebelum tidur!", "🎯 %d AP left: Craft, Radio, or Console before bed!") % action_points
	if not is_night_time and action_points == 1:
		return L("🌆 Sore (1 AP): Selesaikan 1 aksi terakhir atau bersiap istirahat.", "🌆 Evening (1 AP): Take 1 final action or prepare to rest.")
	return L("🌙 Waktunya beristirahat! Klik tempat tidur untuk hadapi malam.", "🌙 Time to rest! Click your bed/cot to face the night.")

# =========================================================================
# PROSES TIDUR MALAM & EVENT KETUKAN PINTU ANONYMOUS (IDENTITAS RAHASIA!)
# =========================================================================
func prepare_sleep_night_event_mode(guard_mode: bool = false) -> Dictionary:
	var idle_san_cost: int = get_early_sleep_sanity_penalty()
	is_night_time = true
	peeked_this_night = false
	night_watch_active = guard_mode
	_clear_daily_changes()
	if idle_san_cost > 0:
		sanity = clampi(sanity - idle_san_cost, 0, 100)
		record_item_change(
			"🧠 Stres Mengurung Diri (-%d%% Waras)" % idle_san_cost,
			"🧠 Cabin-Fever Stress (-%d%% Sanity)" % idle_san_cost
		)
	var cfg := get_stage_config()
	var ch_mult: float = float(get_chapter_config(current_chapter).get("diff_mult", 1.0))
	var hunger_hit: int = mini(31, int(round(float(cfg["night_hunger_hit"]) * ch_mult)))
	var thirst_hit: int = mini(34, int(round(float(cfg["night_thirst_hit"]) * ch_mult)))
	var sanity_hit: int = int(round(float(cfg["night_sanity_hit"]) * ch_mult))
	var barricade_decay: int = mini(26, int(round(float(cfg["night_barricade_decay"]) * ch_mult)))
	if guard_mode:
		barricade_decay = maxi(1, int(round(float(barricade_decay) * 0.35)))
		sanity = clampi(sanity - 8, 0, 100)
	elif hunger >= 45 and thirst >= 45 and not is_injured:
		health = clampi(health + 8, 0, 100)

	# 0. Penalti jika Event Kamar (Tab 3) diabaikan sebelum tidur
	if not room_event_resolved and not current_room_event.is_empty():
		var ev_id: String = str(current_room_event.get("id", ""))
		var has_rat_trap: bool = bool(crafted_upgrades.get("rat_trap", false))
		var has_vent_filter: bool = bool(crafted_upgrades.get("vent_filter", false))
		if has_rat_trap and (ev_id in ["rat_shelf", "rat_pack", "mutant_rat"]):
			room_event_resolved = true
			room_event_result_text = L("✓ Perangkap Tikus Mekanik menangkap tikus semalam!", "✓ Your Mechanical Rat Trap caught the rats overnight!")
		elif has_vent_filter and (ev_id in ["gas_vent", "green_pipe", "toxic_mold"]):
			room_event_resolved = true
			room_event_result_text = L("✓ Filter Udara Ventilasi menyaring gas & spora beracun semalam!", "✓ Your Ventilation Air Filter neutralized toxic fumes & spores overnight!")
		else:
			match ev_id:
				"rat_shelf":
					if inventory["food"] > 0:
						inventory["food"] -= 1
						record_item_change(L("%s Sup -1 (Dimakan Tikus)", "%s Soup -1 (Eaten by Rat)") % ico("food"))
				"roach_bed":
					health = clampi(health - 14, 0, 100)
					sanity = clampi(sanity - 12, 0, 100)
					is_injured = true
					record_item_change(L("%s Terluka (Kecoak)", "%s Injured (Cockroaches)") % ico("medkit"))
				"green_pipe":
					health = clampi(health - 15, 0, 100)
					is_injured = true
					record_item_change(L("%s Terluka (Uap Pipa)", "%s Injured (Pipe Fumes)") % ico("medkit"))
				"rat_pack":
					if inventory["food"] > 0:
						inventory["food"] -= 1
						record_item_change(L("%s Sup -1", "%s Soup -1") % ico("food"))
					if inventory["water"] > 0:
						inventory["water"] -= 1
						record_item_change(L("%s Air -1", "%s Water -1") % ico("water"))
				"gas_vent":
					sanity = clampi(sanity - 18, 0, 100)
				"short_circuit":
					health = clampi(health - 15, 0, 100)
					barricade = clampi(barricade - 10, 0, 100)
					is_injured = true
					record_item_change(L("%s Terluka (Korsleting)", "%s Injured (Short Circuit)") % ico("medkit"))
				"mutant_rat", "toxic_mold":
					health = clampi(health - 18, 0, 100)
					is_injured = true
					if inventory["food"] > 0:
						inventory["food"] -= 1
						record_item_change(L("%s Sup -1", "%s Soup -1") % ico("food"))
					record_item_change(L("%s Terluka", "%s Injured") % ico("medkit"))
				"final_quake":
					health = clampi(health - 16, 0, 100)
					barricade = clampi(barricade - 15, 0, 100)
					is_injured = true
					record_item_change(L("%s Terluka", "%s Injured") % ico("medkit"))

	# 1. Pengurangan Lapar & Haus malam hari yang seimbang & bertahap
	var was_starving := (hunger <= 20)
	var was_dehydrated := (thirst <= 20)
	hunger = clampi(hunger - hunger_hit, 0, 100)
	thirst = clampi(thirst - thirst_hit, 0, 100)

	if was_starving or hunger <= 10:
		health = clampi(health - (10 + get_current_level() * 2), 0, 100)
		is_injured = true
	if was_dehydrated or thirst <= 10:
		health = clampi(health - (12 + get_current_level() * 2), 0, 100)
		sanity = clampi(sanity - sanity_hit, 0, 100)
		is_injured = true
	elif get_current_level() >= 3:
		sanity = clampi(sanity - maxi(4, int(float(sanity_hit) * 0.5)), 0, 100)

	if bool(crafted_upgrades.get("tin_alarm", false)):
		barricade_decay = maxi(2, int(float(barricade_decay) * 0.5))
	if bool(crafted_upgrades.get("steel_barricade", false)):
		barricade_decay = maxi(1, int(float(barricade_decay) * 0.5))
	if bool(crafted_upgrades.get("vent_filter", false)) and get_current_level() >= 3:
		sanity = clampi(sanity + 3, 0, 100)
	elif current_chapter == 3 and get_current_level() >= 3:
		sanity = clampi(sanity - 2, 0, 100)
	if current_chapter == 2 and not bool(crafted_upgrades.get("solar_booster", false)):
		console_battery = clampi(console_battery - 5, 0, 100)
	elif current_chapter == 3 and not bool(crafted_upgrades.get("vent_filter", false)) and not bool(crafted_upgrades.get("steel_barricade", false)):
		barricade_decay += 3
	elif current_chapter == 4:
		if barricade < 50:
			sanity = clampi(sanity - 4, 0, 100)
		elif barricade >= 75 and bool(crafted_upgrades.get("rain_catcher", false)):
			sanity = clampi(sanity + 3, 0, 100)
	elif current_chapter >= 5 and not bool(crafted_upgrades.get("tin_alarm", false)) and not bool(crafted_upgrades.get("solar_booster", false)):
		sanity = clampi(sanity - 3, 0, 100)
	barricade = clampi(barricade - barricade_decay, 0, 100)
	_refresh_status_flags()

	# 2. Event Ketukan Malam: 100% ANONYMOUS sebelum pintu dibuka/diintip!
	if stage >= 10 and not used_night_event_ids.has("boss_final_siege"):
		used_night_event_ids.append("boss_final_siege")
		last_night_npc_id = "bandit"
		var boss_ev: Dictionary = {
			"id": "boss_final_siege",
			"npc_tag": "bandit",
			"type": "knock_vn",
			"heavy_knock": true,
			"title": L("🌙 GEDORAN HEBAT DI PINTU KAMAR 404!", "🌙 VIOLENT POUNDING ON DOOR 404!"),
			"knock_desc": L("BRUAK! BRUAK! Pintu kamarmu digedor habis-habisan diiringi suara teriakan panik dan geraman dari ujung lorong yang gelap. Tidak jelas siapa yang berdiri tepat di depan pintumu saat ini.", "BAM! BAM! Someone slams furiously on Door 404 amid panicked shouts and distant snarls in the dark hallway."),
			"closed_outcome": L("🔒 Kamu menahan barikade pintu mati-matian dari dalam sepanjang malam (-18% Barikade).", "🔒 You braced the door barricade desperately all night (-18% Barricade)."),
			"vn_data": _build_vn_tree("night_boss_siege")
		}
		if current_chapter == 4:
			boss_ev["title"] = L("🌙 SERBUAN PUNCAK DI DEK ATAP!", "🌙 FINAL NIGHT ASSAULT ON ROOF DECK!")
			boss_ev["knock_desc"] = L("KLANK!! BRUAK!! Palka tangga atap & tiang terpal tenda diguncang hebat diiringi teriakan panik dan raungan gerombolan pemanjat di tengah badai!", "CLANG!! BAM!! The rooftop hatch and tent frame shake violently amid frantic shouts and roaring climbers in the storm!")
			boss_ev["closed_outcome"] = L("⛺ Kamu menahan rangka tenda & palka atap mati-matian sepanjang badai (-18% Barikade).", "⛺ You braced the tent frame and rooftop hatch all night long (-18% Barricade).")
		elif current_chapter == 3:
			boss_ev["title"] = L("🌙 GEDORAN BRUTAL DI PALKA BASEMENT!", "🌙 VIOLENT SLAMMING ON BASEMENT HATCH!")
			boss_ev["knock_desc"] = L("KLANK! BRUAK! Palka besi Ruang Mesin Basement digempur habis-habisan disertai teriakan dan raungan ratusan zombie dari terowongan!", "CLANG! BAM! Someone batters the Basement iron hatch amid panicked cries and hundreds of snarls from the tunnel!")
			boss_ev["closed_outcome"] = L("🔒 Kamu menahan roda pengunci palka baja mati-matian sepanjang malam (-18% Barikade).", "🔒 You held the steel hatch wheel shut desperately all night (-18% Barricade).")
		elif current_chapter == 2:
			boss_ev["title"] = L("🌙 SERBUAN PUNCAK DI GERBANG POS LOBI!", "🌙 FINAL SIEGE AT LOBBY POST GATE!")
			boss_ev["knock_desc"] = L("BRAK!! Rolling door & kaca depan Pos Lobi bergetar hebat oleh teriakan putus asa dan kepungan ratusan zombie di jalanan depan!", "CRASH!! The Lobby rolling gate and front glass shudder amid desperate shouts and a surging street horde!")
			boss_ev["closed_outcome"] = L("🔒 Kamu menahan barikade gerbang pos lobi mati-matian sepanjang malam (-18% Barikade).", "🔒 You braced the lobby gate barricade all night long (-18% Barricade).")
		elif current_chapter >= 5:
			boss_ev["title"] = L("🌙 SERANGAN TERAKHIR DI AIRLOCK KARANTINA!", "🌙 FINAL ASSAULT ON QUARANTINE AIRLOCK!")
			boss_ev["knock_desc"] = L("BRAK!! Pelat baja pintu airlock karantina dihantam bertubi-tubi di bawah sorot sirene merah dan raungan wabah puncak!", "CRASH!! The quarantine airlock steel door rattles violently beneath flashing red sirens and the peak horde!")
			boss_ev["closed_outcome"] = L("🔒 Kamu menahan segel airlock karantina mati-matian hingga fajar terakhir (-18% Barikade).", "🔒 You held the quarantine airlock seal desperately until final dawn (-18% Barricade).")
		return _finalize_night_event(boss_ev)

	var night_pool: Array[Dictionary] = [
		{
			"id": "hazmat_supply",
			"min_stage": 1,
			"max_stage": 4,
			"npc_tag": "hazmat",
			"type": "knock_vn",
			"heavy_knock": false,
			"title": L("🌙 SUARA KETUKAN DI TENGAH MALAM", "🌙 MIDNIGHT KNOCKING AT THE DOOR"),
			"knock_desc": L("TOK... TOK... TOK... Terdengar tiga ketukan berirama tegas pada pintu Kamar 404. Langkah sepatu berat berhenti tepat di depan ambang pintumu tanpa sepatah kata pun.", "KNOCK... KNOCK... KNOCK... Three firm rhythmic knocks echo on Door 404. Heavy boots pause right outside without a word."),
			"closed_outcome": L("🔒 Kamu memilih diam dan tidak membuka pintu hingga langkah kaki itu pergi.", "🔒 You stayed silent inside until the footsteps walked away."),
			"vn_data": _build_vn_tree("night_hazmat_supply")
		},
		{
			"id": "under_door_package",
			"min_stage": 1,
			"max_stage": 5,
			"npc_tag": "note",
			"type": "under_door_note",
			"heavy_knock": false,
			"title": L("🌙 BUNYI GESEKAN DI BAWAH PINTU", "🌙 SCRAPING SOUND UNDER THE DOOR"),
			"knock_desc": L("TOK, TOK! Terdengar ketukan singkat dua kali diikuti suara bungkusan kecil yang didorong mendekati celah bawah pintu Kamar 404, lalu langkah lari menjauh.", "TAP, TAP! Two quick knocks followed by a small parcel sliding beneath Room 404's door gap before footsteps sprint away."),
			"open_reward": "package_basic",
			"closed_outcome": L("🔒 Kamu tidak menyentuh pintu sama sekali hingga pagi.", "🔒 You left the door untouched until dawn.")
		},
		{
			"id": "siska_radio_barter",
			"min_stage": 2,
			"max_stage": 6,
			"npc_tag": "neighbor",
			"type": "knock_vn",
			"heavy_knock": false,
			"title": L("🌙 KETUKAN PELAN & TERGESA-GESA", "🌙 QUIET, HASTY KNOCKING"),
			"knock_desc": L("Tok-tok-tok... Seseorang mengetuk daun pintu Kamar 404 dengan pelan namun terburu-buru, seolah takut suaranya memancing sesuatu dari tangga darurat.", "Tap-tap-tap... Someone taps softly yet urgently on Door 404, afraid of alerting whatever lurks by the stairwell."),
			"closed_outcome": L("🔒 Kamu membiarkan pintu tetap terkunci rapat sepanjang malam.", "🔒 You kept the door tightly bolted all night long."),
			"vn_data": _build_vn_tree("night_siska_barter")
		},
		{
			"id": "bandit_raid",
			"min_stage": 3,
			"max_stage": 8,
			"npc_tag": "bandit",
			"type": "knock_vn",
			"heavy_knock": true,
			"title": L("🌙 HANTAMAN KERAS DI GAGANG PINTU!", "🌙 HEAVY SLAM ON THE DOOR HANDLE!"),
			"knock_desc": L("BRUAK! Gagang pintu Kamar 404 diguncang paksa dari luar! Seseorang mengetuk dengan benda keras sambil menunggu apakah ada penghuni di dalam.", "BANG! The doorknob of Room 404 is violently rattled! Someone strikes the frame with iron, testing if anyone is inside."),
			"closed_outcome": L("🔒 Kamu menahan kunci pintu sekuat tenaga hingga sosok di luar pergi (-15% Barikade).", "🔒 You held the lock shut with all your strength until they left (-15% Barricade)."),
			"vn_data": _build_vn_tree("night_bandit_raid")
		},
		{
			"id": "hazmat_infection_scan",
			"min_stage": 4,
			"max_stage": 9,
			"npc_tag": "hazmat",
			"type": "knock_vn",
			"heavy_knock": false,
			"title": L("🌙 CAHAYA SENTER DI CELAH PINTU", "🌙 FLASHLIGHT BEAM UNDER THE DOOR"),
			"knock_desc": L("TOK... TOK... Sorot cahaya redup tampak menyapu celah bawah pintu Kamar 404, diikuti suara ketukan pelan dan bunyi dengung alat elektronik.", "KNOCK... KNOCK... A pale beam sweeps across the floor beneath Door 404, followed by soft knocks and an electronic scanner hum."),
			"closed_outcome": L("🔒 Kamu menahan napas dalam gelap hingga cahaya di celah pintu menghilang.", "🔒 You held your breath in the dark until the beam vanished."),
			"vn_data": _build_vn_tree("night_hazmat_scan")
		},
		{
			"id": "bandit_blackmarket",
			"min_stage": 4,
			"max_stage": 9,
			"npc_tag": "bandit",
			"type": "knock_vn",
			"heavy_knock": false,
			"title": L("🌙 KETUKAN BERPOLA ANEH DI PINTU", "🌙 CODED KNOCKING PATTERN AT NIGHT"),
			"knock_desc": L("Tok-tok... tok! Seseorang mengetuk pintu dengan ketukan kode pelan diikuti bunyi gemerincing tas berat yang diletakkan di lantai koridor.", "Tap-tap... tap! Someone taps a deliberate code on your door, followed by the clink of a heavy pack set down on the corridor floor."),
			"closed_outcome": L("🔒 Kamu mengabaikan ketukan kode tersebut hingga lorong kembali sunyi.", "🔒 You ignored the coded knock until silence returned."),
			"vn_data": _build_vn_tree("night_blackmarket")
		},
		{
			"id": "siska_intel_vent",
			"min_stage": 4,
			"max_stage": 9,
			"npc_tag": "neighbor",
			"type": "knock_vn",
			"heavy_knock": false,
			"title": L("🌙 KETUKAN KUKU PELAN DI TENGAH MALAM", "🌙 GENTLE FINGER TAPPING OUTSIDE"),
			"knock_desc": L("Tok... tok... Terdengar ketukan ujung jari yang sangat hati-hati di pintu Kamar 404, disertai suara napas seseorang yang menunggu di kegelapan koridor.", "Tap... tap... Careful fingernail taps brush Door 404, with quiet breathing waiting outside in the dark hallway."),
			"closed_outcome": L("🔒 Kamu memilih tidak mengambil risiko membuka pintu malam ini.", "🔒 You decided not to risk opening the door tonight."),
			"vn_data": _build_vn_tree("night_siska_intel")
		},
		{
			"id": "zombie_blind_scratch",
			"min_stage": 3,
			"max_stage": 9,
			"npc_tag": "zombie",
			"type": "zombie_door",
			"heavy_knock": true,
			"title": L("🌙 SUARA BENTURAN & GARUKAN DI PINTU!", "🌙 THUDDING & CLAWING AGAINST DOOR 404!"),
			"knock_desc": L("DUG... KREEEK... Sesuatu yang berat menabrak papan pintu Kamar 404 dari luar, diikuti bunyi garukan kuku panjang di permukaan kayu.", "THUD... SCRATCH... Something heavy slams into Door 404, followed by jagged fingernails scraping down the wood."),
			"closed_outcome": L("🔒 Kamu berdiam diri tanpa suara hingga sosok di luar menjauh (-10% Barikade).", "🔒 You kept dead silent inside until the creature wandered away (-10% Barricade).")
		},
		{
			"id": "hazmat_wounded_courier",
			"min_stage": 5,
			"max_stage": 9,
			"npc_tag": "hazmat",
			"type": "knock_vn",
			"heavy_knock": false,
			"title": L("🌙 TUBUH BERSANDAR & KETUKAN LEMAH", "🌙 BODY SLUMPED & WEAK KNOCKING"),
			"knock_desc": L("Duk... tok... tok... Terdengar suara seseorang jatuh bersandar pada pintu Kamar 404 sambil mengetuk lemah meminta respons dari dalam.", "Thump... tap... tap... Someone slumps heavily against Door 404, knocking weakly for a response from inside."),
			"closed_outcome": L("🔒 Kamu membiarkan pintu terkunci hingga sosok itu menyeret langkahnya pergi.", "🔒 You kept the door locked until the figure dragged themselves away."),
			"vn_data": _build_vn_tree("night_hazmat_courier")
		},
		{
			"id": "survivor_floor3_refugee",
			"min_stage": 5,
			"max_stage": 9,
			"npc_tag": "neighbor",
			"type": "knock_vn",
			"heavy_knock": false,
			"title": L("🌙 KETUKAN GUGUP DARI KORIDOR", "🌙 TREMBLING KNOCK FROM THE HALLWAY"),
			"knock_desc": L("Tok-tok-tok... Seseorang mengetuk pintu Kamar 404 dengan tangan gemetar, sesekali berhenti seolah sedang mengawasi ujung lorong.", "Tap-tap-tap... Someone knocks with shaking hands, pausing nervously as if watching the dark end of the corridor."),
			"closed_outcome": L("🔒 Kamu menolak membuka kunci pintu di tengah malam yang rawan.", "🔒 You refused to unbolt the door in the dead of night."),
			"vn_data": _build_vn_tree("night_refugee_tech")
		},
		{
			"id": "under_door_military_leaflet",
			"min_stage": 5,
			"max_stage": 9,
			"npc_tag": "note",
			"type": "under_door_note",
			"heavy_knock": false,
			"title": L("🌙 KETUKAN SINGKAT & KERTAS DI LANTAI", "🌙 QUICK KNOCK & NOTE UNDER THE DOOR"),
			"knock_desc": L("TOK! Satu ketukan terdengar sebelum selembar kertas tebal dan kotak kecil tampak menyembul sedikit dari celah bawah pintumu.", "KNOCK! One crisp knock echoes before a thick military flyer and small box slide slightly under your door gap."),
			"open_reward": "package_medical",
			"closed_outcome": L("🔒 Kamu membiarkan benda di celah pintu itu sampai pagi.", "🔒 You left the items untouched by the door until morning.")
		}
	]

	var candidates: Array[Dictionary] = []
	for ev in night_pool:
		var eid: String = str(ev["id"])
		if not used_night_event_ids.has(eid) and stage >= int(ev["min_stage"]) and stage <= int(ev["max_stage"]):
			if str(ev["npc_tag"]) != last_night_npc_id:
				candidates.append(ev)

	if candidates.is_empty():
		for ev in night_pool:
			if not used_night_event_ids.has(str(ev["id"])):
				candidates.append(ev)
	if candidates.is_empty():
		used_night_event_ids.clear()
		candidates = night_pool

	var chosen: Dictionary = candidates[randi() % candidates.size()].duplicate(true)
	used_night_event_ids.append(str(chosen["id"]))
	last_night_npc_id = str(chosen["npc_tag"])
	return _finalize_night_event(chosen)

func generate_morning_knock_event() -> Dictionary:
	var ch: int = clampi(current_chapter, 1, 5)
	var home_n := get_home_name()
	var nb_n := get_neighbor_402_name()
	var c2_code := get_slot_code("402")
	var pool: Array[Dictionary] = [
		{
			"id": "morn_neighbor",
			"npc_tag": "neighbor",
			"type": "knock_vn",
			"heavy_knock": false,
			"is_morning": true,
			"title": L("☀️ KETUKAN PAGI DARI %s!", "☀️ MORNING KNOCK FROM %s!") % nb_n.to_upper(),
			"knock_desc": adapt_text_for_chapter(L(
				"TOK... TOK... Cahaya pagi baru saja masuk saat suara %s berbisik di balik pintu %s: \"Hei %s, kamu sudah bangun?\"",
				"TAP... TAP... Morning light barely filters in when %s whispers outside %s: \"Hey %s, are you awake?\""
			)) % [nb_n, home_n, player_name],
			"closed_outcome": L("🔒 Kamu memberi isyarat sibuk dan melanjutkan sarapan di dalam.", "🔒 You signaled you were busy and stayed inside."),
			"vn_data": _build_vn_tree("morning_neighbor_talk")
		},
		{
			"id": "morn_hazmat",
			"npc_tag": "hazmat",
			"type": "knock_vn",
			"heavy_knock": false,
			"is_morning": true,
			"title": L("☀️ PATROLI FAJAR HAZMAT DI LUAR!", "☀️ DAWN HAZMAT PATROL CHECK-IN!"),
			"knock_desc": adapt_text_for_chapter(L(
				"TOK, TOK! Petugas Hazmat berpatroli menyusuri sektor di pagi hari dan mengetuk %s untuk memperbarui info evakuasi.",
				"KNOCK, KNOCK! A Hazmat officer patrolling at dawn taps on %s with fresh extraction intel."
			)) % home_n,
			"closed_outcome": L("🔒 Kamu memilih tetap menjaga gerbang terkunci sepanjang pagi.", "🔒 You kept the entrance sealed for the morning."),
			"vn_data": _build_vn_tree("morning_hazmat_brief")
		},
		{
			"id": "morn_scav",
			"npc_tag": "bandit",
			"type": "knock_vn",
			"heavy_knock": false,
			"is_morning": true,
			"title": L("☀️ PEDAGANG KELILING PAGI!", "☀️ MORNING SCAVENGER TRADER!"),
			"knock_desc": adapt_text_for_chapter(L(
				"Tok-tok! Seorang pengumpul barang rongsok mengetuk %s sambil membawa tas baterai dan perkakas sebelum zombie siang aktif!",
				"Tap-tap! A passing scavenger taps on %s carrying power cells and tools before noon infected stir!"
			)) % home_n,
			"closed_outcome": L("🔒 Kamu menolak transaksi pagi agar posisi shelter tetap rahasia.", "🔒 You declined morning trade to keep your shelter discreet."),
			"vn_data": _build_vn_tree("morning_scav_barter")
		},
		{
			"id": "morn_rina",
			"npc_tag": "neighbor",
			"type": "knock_vn",
			"heavy_knock": false,
			"is_morning": true,
			"title": L("☀️ KUNJUNGAN PAGI TEKNISI RINA (%s)", "☀️ MORNING VISIT BY RINA (%s)") % c2_code,
			"knock_desc": adapt_text_for_chapter(L(
				"Tok... tok... Teknisi Rina mengetuk pelan %s sambil membawa kunci inggris dan menanyakan apakah pengaman pintu/pipamu perlu dicek pagi ini.",
				"Knock... knock... Technician Rina taps gently on %s with a wrench, offering a morning check on your barrier or pipe."
			)) % home_n,
			"closed_outcome": L("🔒 Kamu melambai lewat celah pintu dan meminta Rina langsung menuju %s.", "🔒 You waved through the crack and told Rina to head safely to %s.") % c2_code,
			"vn_data": _build_vn_tree("morning_rina_tip")
		}
	]
	if ch == 4:
		for pev in pool:
			pev["knock_desc"] = str(pev["knock_desc"]).replace("balik pintu ", "luar terpal tenda ").replace("celah pintu", "celah ritsleting")
	elif ch == 3:
		for pev in pool:
			pev["knock_desc"] = str(pev["knock_desc"]).replace("balik pintu ", "atas palka ")

	var candidates: Array[Dictionary] = []
	for ev in pool:
		if not used_morning_event_ids.has(str(ev["id"])):
			candidates.append(ev)
	if candidates.is_empty():
		used_morning_event_ids.clear()
		candidates = pool
	var chosen: Dictionary = candidates[randi() % candidates.size()].duplicate(true)
	used_morning_event_ids.append(str(chosen["id"]))
	return chosen

func build_radio_comms_vn() -> Dictionary:
	return _build_vn_tree("radio_comms")

func build_char_tactic_vn() -> Dictionary:
	return _build_vn_tree("char_tactic_chat")

func _finalize_night_event(chosen_in: Dictionary) -> Dictionary:
	var chosen: Dictionary = chosen_in
	var is_boss_ev: bool = (str(chosen.get("id", "")) == "boss_final_siege")
	if bool(crafted_upgrades.get("tin_alarm", false)):
		var ev_t: String = str(chosen.get("type", ""))
		var n_tag: String = str(chosen.get("npc_tag", ""))
		var alarm_clue := ""
		if ev_t == "zombie_door" or n_tag == "bandit":
			alarm_clue = "\n\n[color=#f87171][b]🔔 %s[/b] %s[/color]" % [L("ALARM KALENG:", "TIN ALARM:"), L("Kaleng bergetar kasar & agresif — ada ancaman berbahaya di luar!", "The tin cans rattle violently — dangerous threat outside!")]
		elif ev_t == "under_door_note":
			alarm_clue = "\n\n[color=#fde047][b]🔔 %s[/b] %s[/color]" % [L("ALARM KALENG:", "TIN ALARM:"), L("Kaleng hanya berdenting sekali, tidak ada orang berdiri di depan.", "The cans clinked once; nobody is standing outside.")]
		else:
			alarm_clue = "\n\n[color=#4ade80][b]🔔 %s[/b] %s[/color]" % [L("ALARM KALENG:", "TIN ALARM:"), L("Kaleng berdenting pelan & teratur — gerak-gerik seorang penyintas/petugas manusia.", "Gentle, steady rattle — movements of a human survivor or officer.")]
		chosen["knock_desc"] = str(chosen.get("knock_desc", "")) + alarm_clue

	if not is_boss_ev:
		if current_chapter == 4:
			var ev_kind: String = str(chosen.get("type", ""))
			if ev_kind == "under_door_note":
				chosen["title"] = L("🌙 BUNYI BUNGKUSAN DI LUAR TENDA", "🌙 PARCEL RUSTLING OUTSIDE THE TENT")
				chosen["knock_desc"] = L("KRESEK... Seseorang meletakkan bungkusan kecil & catatan di depan celah ritsleting tenda Shelter Atap, lalu bergegas turun menuju tangga darurat!", "RUSTLE... Someone slips a small parcel and note just outside your Rooftop Tent flap before hurrying back toward the stairwell!")
			elif ev_kind == "zombie_door":
				chosen["title"] = L("🌙 ZOMBIE PEMANJAT DI PAGAR ATAP!", "🌙 CLIMBER INFECTED ON ROOFTOP LEDGE!")
				chosen["knock_desc"] = L("KLANK... SRAAK... Sesuatu baru saja memanjat pagar pembatas atap dan menggaruk kain terpal tendamu dari luar!", "CLANG... SCRAPE... Something just scaled the rooftop ledge and claws right outside your tent tarp!")
			else:
				chosen["title"] = L("🌙 SUARA LANGKAH DI DEK ATAP!", "🌙 FOOTSTEPS ON THE ROOF DECK!")
				chosen["knock_desc"] = str(chosen.get("knock_desc", "")).replace("pintu Kamar 404", L("celah terpal Shelter Atap", "your Rooftop Tent flap")).replace("Door 404", L("the Rooftop Tent", "the Rooftop Tent")).replace("pintu kamarmu", L("tenda sheltermu", "your tent shelter"))
		elif current_chapter == 2:
			var ev_k2: String = str(chosen.get("type", ""))
			if ev_k2 == "zombie_door":
				chosen["title"] = L("🌙 BENTURAN DI ROLLING DOOR LOBI!", "🌙 SLAMMING AGAINST LOBBY SHUTTER!")
				chosen["knock_desc"] = L("BRUAK! Pelari malam menghantam tirai besi rolling door Pos Lobi, mengguncang kaca depan!", "BAM! Fast night runners slam into the Lobby Post shutter, rattling the front glass!")
			elif ev_k2 != "under_door_note":
				chosen["title"] = L("🌙 KETUKAN DI GERBANG POS LOBI!", "🌙 KNOCKING AT LOBBY POST GATE!")
		elif current_chapter == 3:
			var ev_k3: String = str(chosen.get("type", ""))
			if ev_k3 == "zombie_door":
				chosen["title"] = L("🌙 GARUKAN DI PALKA BESI BASEMENT!", "🌙 CLAWING ON BASEMENT IRON HATCH!")
				chosen["knock_desc"] = L("KLANK... SRAAK... Sesuatu menggedor palka baja Ruang Pompa dari dalam terowongan yang tergenang air!", "CLANG... SCRAPE... Something slams the Basement Pump iron hatch from the flooded tunnel!")
			elif ev_k3 != "under_door_note":
				chosen["title"] = L("🌙 GEMA KETUKAN DI PALKA BASEMENT!", "🌙 ECHOING KNOCKS ON BASEMENT HATCH!")
		elif current_chapter >= 5:
			var ev_k5: String = str(chosen.get("type", ""))
			if ev_k5 == "zombie_door":
				chosen["title"] = L("🌙 SERBUAN DI PINTU AIRLOCK KARANTINA!", "🌙 ASSAULT ON QUARANTINE AIRLOCK!")
				chosen["knock_desc"] = L("BRAK!! Gerombolan terinfeksi menabrak pelat baja pintu karantina di bawah kedipan sirene merah!", "CRASH!! Mutated infected slam the quarantine airlock beneath pulsing red sirens!")
			elif ev_k5 != "under_door_note":
				chosen["title"] = L("🌙 SINYAL KETUKAN DI POS KARANTINA!", "🌙 SIGNAL KNOCK AT QUARANTINE POST!")

	chosen["title"] = adapt_text_for_chapter(str(chosen.get("title", "")))
	chosen["knock_desc"] = adapt_text_for_chapter(str(chosen.get("knock_desc", "")))
	chosen["closed_outcome"] = adapt_text_for_chapter(str(chosen.get("closed_outcome", "")))
	return chosen

func peek_night_door(night_ev: Dictionary) -> Dictionary:
	var first_peek := not peeked_this_night
	if first_peek:
		peeked_this_night = true
		run_stats["peeks_used"] = int(run_stats.get("peeks_used", 0)) + 1
	var ev_t: String = str(night_ev.get("type", ""))
	var n_tag: String = str(night_ev.get("npc_tag", ""))
	var has_alarm: bool = bool(crafted_upgrades.get("tin_alarm", false))

	if ev_t == "under_door_note":
		return {
			"visual": "note",
			"msg": L("👁️ [b]Hasil Intip Lubang Pintu:[/b] Lorong depan tampak kosong—hanya terlihat ujung kertas/bungkusan kecil menyelip di lantai bawah pintu.", "👁️ [b]Peephole View:[/b] The hallway looks empty—only the corner of a flyer/small package rests at the bottom of your door."),
			"sanity_hit": 0
		}
	elif ev_t == "zombie_door" or n_tag == "zombie":
		var san_hit := (0 if (has_alarm or not first_peek) else 5)
		if san_hit > 0:
			sanity = clampi(sanity - san_hit, 0, 100)
			_refresh_status_flags()
		return {
			"visual": "zombie",
			"msg": "👁️ [color=#f87171][b]%s[/b] %s%s[/color]" % [
				L("Hasil Intip Lubang Pintu:", "Peephole View:"),
				L("Sosok pucat bermata merah membungkuk dan mengendus celah pintu! Pastikan kamu memegang Pipa Besi sebelum membuka.", "A pale red-eyed infected hunches right up against the lens! Make sure you're holding your Iron Pipe before opening."),
				("" if san_hit == 0 else L(" (-5% Kewarasan)", " (-5% Sanity)"))
			],
			"sanity_hit": san_hit
		}
	elif n_tag == "bandit":
		var is_morn_p: bool = bool(night_ev.get("is_morning", false))
		var san_hit_b := (0 if (has_alarm or not first_peek or is_morn_p) else 4)
		if san_hit_b > 0:
			sanity = clampi(sanity - san_hit_b, 0, 100)
			_refresh_status_flags()
		return {
			"visual": "bandit",
			"msg": "👁️ [color=#fb923c][b]%s[/b] %s%s[/color]" % [
				L("Hasil Intip Lubang Pintu:", "Peephole View:"),
				L("Seorang asing berjaket gelap membawa tas berat dan benda besi di lorong. Bisa jadi pemalak atau penyelundup!", "A stranger in a dark jacket stands holding a heavy bag and iron bar. Could be a raider or smuggler!"),
				("" if san_hit_b == 0 else L(" (-4% Kewarasan)", " (-4% Sanity)"))
			],
			"sanity_hit": san_hit_b
		}
	elif n_tag == "hazmat":
		return {
			"visual": "hazmat",
			"msg": "👁️ [color=#4ade80][b]%s[/b] %s[/color]" % [
				L("Hasil Intip Lubang Pintu:", "Peephole View:"),
				L("Terlihat pantulan helm pelindung kuning & perlengkapan medis Hazmat di balik pintu.", "You spot a bright yellow protective helmet & Hazmat gear standing outside the door.")
			],
			"sanity_hit": 0
		}
	else:
		return {
			"visual": "neighbor",
			"msg": "👁️ [color=#fde047][b]%s[/b] %s[/color]" % [
				L("Hasil Intip Lubang Pintu:", "Peephole View:"),
				L("Seorang warga penyintas manusia berdiri gugup di depan pintu sambil menoleh ke arah tangga.", "A nervous human survivor stands before your door, glancing anxiously down the stairwell.")
			],
			"sanity_hit": 0
		}

# =========================================================================
# POHON PERCAKAPAN VISUAL NOVEL BERCABANG (MULTI-TURN NATURAL DIALOGUE)
# =========================================================================
func _build_vn_tree(tree_id: String) -> Dictionary:
	return _adapt_vn_tree_for_chapter(_build_vn_tree_raw(tree_id))

func _build_vn_tree_raw(tree_id: String) -> Dictionary:
	match tree_id:
		"day_room_402":
			var nb_name := get_neighbor_402_name()
			var c2 := get_slot_code("402")
			var c3 := get_slot_code("403")
			var ready_escape: bool = bool(quest_flags.get("has_sewer_map", false)) and bool(quest_flags.get("has_bolt_cutter", false))
			var has_map: bool = bool(quest_flags.get("has_sewer_map", false))
			var start_choices: Array = []
			var r3_desc: String = L("Lewat tangga servis belakang ini kita bisa turun langsung ke pintu besi saluran air kota tanpa melewati kerumunan zombie! Kamu yakin kita berangkat sekarang?", "Through the rear service stairs we can slip straight down to the city sewer gate without crossing the main horde! Ready to move out now?")
			if current_chapter == 4:
				r3_desc = L("Lewat tali & tangga darurat belakang Menara Radio %s kita bisa turun menembus sisi luar gedung menuju gang aman! Kamu yakin kita turun sekarang?", "Using the emergency rope & exterior stairs behind Radio Tower %s we can rappel down outside the building into a safe alley! Ready to descend now?") % c2
			elif current_chapter >= 5:
				r3_desc = L("Di balik pos %s ada jalur pagar kawat perimeter yang jarang dijaga — cukup potong rantai gemboknya! Kamu yakin kita menerobos sekarang?", "Behind %s lies an unguarded perimeter fence path — just cut the padlock chain! Ready to break out now?") % c2
			if ready_escape:
				start_choices.append({ "label": L("🔓 \"%s! Peta & Pemotong Rantai sudah lengkap! Ayo kabur sekarang!\"", "🔓 \"%s! We have the Route Map & Bolt Cutter! Let's escape right now!\"") % nb_name, "next": "tunnel_ready" })
			start_choices.append({ "label": L("\"Bagaimana kondisimu hari ini, %s? (Barter & Rencana Keluar)\"", "\"How are you holding up today, %s? (Trade & Escape Plan)\"") % nb_name, "next": "ask_condition" })
			start_choices.append({ "label": L("\"Aku butuh bantuan medis atau peralatan, bisa bantu?\"", "\"I need medical aid or tools—can you help?\""), "next": "ask_help" })
			if not ready_escape:
				start_choices.append({ "label": L("\"Cuma ingin memastikan kamu masih aman di sini.\"", "\"Just checking in to make sure you're still safe.\""), "next": "chat_calm" })

			var map_hint := (L(" Ngomong-ngomong, aku menemukan Peta Jalur Keluar sektor ini—kalau kamu mau saling berbagi bekal, petanya kuserahkan padamu!", " By the way, I found an Escape Route Map for this sector—share a ration with me and it's yours!") if not has_map else L(" Jangan lupa cari Pemotong Rantai Baja di %s supaya kita bisa memotong gembok jalur keluar!", " Don't forget to grab the Steel Bolt Cutter from %s so we can cut the exit chain!") % c3)
			var stash_place: String = L("di tas suplai menara", "in my tower supply pack") if current_chapter == 4 else (L("di peti peralatan", "in my tool crate") if current_chapter in [3, 5] else L("di lemari", "in my cabinet"))
			var aid_place: String = L("di kotak medis darurat", "inside an emergency med crate") if current_chapter >= 3 else L("di bawah wastafel", "under the sink")
			var vent_rumor: String = L("Terima kasih sudah peduli, %s. Aku memeriksa jalur keluar sektor %s—kalau kita potong rantai gemboknya bersama, kita bisa lolos meninggalkan kawasan berbahaya ini!", "Thanks for checking on me, %s. I scouted the exit route near %s—if we cut the chained lock together, we can escape this danger zone!") % [player_name, c2] if current_chapter >= 2 else L("Terima kasih sudah peduli, %s. Aku sempat melihat dari ventilasi bahwa pintu terowongan drainase di bawah gedung hanya digembok rantai tua—kita bisa kabur lewat sana kalau bekerja sama!", "Thanks for checking on me, %s. I saw from the vent that the basement drainage tunnel is only locked with an old chain—we can escape if we team up!") % player_name
			return {
				"tree_id": "day_room_402",
				"npc_id": "neighbor",
				"speaker": "%s (%s)" % [nb_name, c2],
				"nodes": {
					"start": {
						"text": (L("Mata %s langsung berbinar melihat Pemotong Rantai Baja di tanganmu! \"%s! Kamu benar-benar menemukannya dari %s?! Tas daruratku sudah siap!\"", "%s's eyes light up seeing the Bolt Cutter in your hand! \"%s! You actually found it at %s?! My go-bag is packed!\"") % [nb_name, player_name, c3]) if ready_escape else (L("Syukurlah itu kamu, %s! Aku hampir mengira zombie yang datang ke %s. Ada perlu apa kemari?", "Thank goodness it's you, %s! I almost thought an infected found %s. What brings you here?") % [player_name, c2]),
						"choices": start_choices
					},
					"tunnel_ready": {
						"text": r3_desc,
						"choices": [
							{ "label": L("✓ \"Yakin! Potong rantainya dan ayo kita keluar dari kota ini bersama!\"", "✓ \"Let's do it! Cut the chain and let's escape this city together!\""), "action": "r402_escape_tunnel" },
							{ "label": L("\"Tunggu sebentar, aku mau bertukar perbekalan dulu di sini.\"", "\"Hold on, let's trade supplies here first.\""), "next": "ask_condition" }
						]
					},
					"ask_condition": {
						"text": (L("Persediaan makanan dan airku mulai tidak seimbang, tapi aku masih menyimpan stok berlebih %s.", "My food and water reserves are lopsided, though I still have extras %s.") % stash_place) + map_hint,
						"choices": [
							{ "label": L("\"Ini 1 Botol Air untukmu, ayo bertukar logistik (& Peta Rute)!\"", "\"Here's 1 Water Bottle—let's swap supplies (& Route Map)!\""), "action": "r402_give_water" },
							{ "label": L("\"Ini 1 Kaleng Sup untukmu, boleh minta air bersih (& Peta Rute)?\"", "\"Here's 1 Canned Soup—could I trade for Water (& Route Map)?\""), "action": "r402_give_food" },
							{ "label": L("\"Simpan saja dulu %s, kita mengobrol sebentar saja.\"", "\"Keep your supplies for now %s, let's just talk.\"") % nb_name, "action": "r402_calm" }
						]
					},
					"ask_help": {
						"text": L("Tentu saja! Aku masih punya perban antiseptik dan satu kotak perkakas cadangan %s. Mana yang paling kamu perlukan sekarang?", "Of course! I still have antiseptic bandages and a spare toolkit %s. Which do you need most?") % aid_place,
						"choices": [
							{ "label": L("\"Tolong obati lukaku dan pinjamkan perkakasnya.\"", "\"Please patch up my wounds and lend me the toolkit.\""), "action": "r402_heal_tool" },
							{ "label": L("\"Boleh minta racun hama untuk gangguan di tempatku?\"", "\"Could you spare pest poison for the pests at my shelter?\""), "action": "r402_poison" },
							{ "label": L("\"Tidak jadi, bicara denganmu saja sudah membuatku tenang.\"", "\"Never mind, just talking to you calmed my nerves.\"") , "action": "r402_calm" }
						]
					},
					"chat_calm": {
						"text": vent_rumor,
						"choices": [
							{ "label": L("\"Ide bagus! Ayo bertukar logistik dan pelajari petanya.\"", "\"Great plan! Let's trade supplies and check the map.\""), "next": "ask_condition" },
							{ "label": L("\"Jaga dirimu baik-baik, aku kembali ke %s dulu.\"", "\"Stay safe, I'm heading back to %s.\"") % get_home_name(), "action": "r402_calm" }
						]
					}
				}
			}

		"day_room_405_extract":
			return {
				"tree_id": "day_room_405_extract",
				"npc_id": "hazmat",
				"speaker": L("Komandan Ekstraksi Hazmat (Pos 405)", "Hazmat Extraction Commander (Post 405)"),
				"nodes": {
					"start": {
						"text": L("Tunggu... Koper perak bersegel biru di tanganmu itu—Koper Sampel Riset Vaksin dari Lab 405?! Tim kami dikerahkan khusus menembus Zona Merah untuk menyelamatkan sampel itu!", "Wait... that blue-sealed silver case in your hands—the Vaccine Research Sample Case from Lab 405?! Our unit pushed into the Red Zone just to recover it!"),
						"choices": [
							{ "label": L("🧬 \"Benar! Kuserahkan Sampel Vaksin ini—bawa aku keluar bersama tim kalian!\"", "🧬 \"That's right! Take this Vaccine Sample—evacuate me with your squad!\""), "next": "confirm_extract" },
							{ "label": L("\"Aku belum mau pergi sekarang, boleh minta suplai logistik saja dulu?\"", "\"Not leaving just yet—could I grab some emergency supplies first?\""), "next": "delay_extract" }
						]
					},
					"confirm_extract": {
						"text": (L("Helikopter angkut taktis & konvoi Hazmat kami sudah siaga di titik ekstraksi %s dengan pengawalan penuh. Begitu kamu menyerahkan sampel ini, kita langsung berangkat meninggalkan kota!", "Our tactical transport & Hazmat convoy are idling at %s's extraction zone with full escort. Hand over the case and we roll out immediately!") % get_home_name()) if current_chapter >= 3 else L("Kendaraan lapis baja APC kami sudah siaga di gerbang dekontaminasi bawah dengan pengawalan penuh. Begitu kamu menyerahkan sampel ini, kita langsung berangkat meninggalkan gedung!", "Our armored APC is idling at the lower decon gate with full escort. Hand over the case and we roll out immediately!"),
						"choices": [
							{ "label": L("✓ \"Serahkan Koper Vaksin & Ikut Evakuasi Lapis Baja Hazmat Sekarang!\"", "✓ \"Hand Over Vaccine Case & Evacuate with Hazmat APC Now!\""), "action": "r405_extract_vaccine" },
							{ "label": L("\"Tunggu, aku masih ada urusan di %s dulu.\"", "\"Hold on, I still have unfinished business at %s.\"") % get_home_name(), "action": "r405_supply" }
						]
					},
					"delay_extract": {
						"text": L("Baiklah, jaga Koper Sampel Vaksin itu dengan nyawamu! Kamu bisa menghubungi kami kapan saja lewat Radio Darurat di %s atau kembali ke %s. Ambillah suplai ini!", "Understood—guard that Vaccine Case with your life! Hail us via Emergency Radio at %s anytime or return to %s. Take these rations!") % [get_home_name(), get_slot_code("405")],
						"choices": [
							{ "label": L("\"Terima kasih, aku ambil paket makanan, air, dan P3K-nya.\"", "\"Thanks, I'll take the food, water, and medkit rations.\""), "action": "r405_supply" },
							{ "label": L("\"Berubah pikiran—ayo evakuasi sekarang juga bersama sampel ini!\"", "\"Changed my mind—let's evacuate right now with the sample!\""), "action": "r405_extract_vaccine" }
						]
					}
				}
			}

		"day_room_405":
			var has_rad: bool = bool(inventory.get("has_radio", false))
			var hm_n: String = get_home_name()
			var c5_n: String = get_slot_code("405")
			var evac_note: String = L("Titik ekstraksi resmi tetap terhubung ke jalur udara & konvoi darurat.", "Official extraction remains routed to airlift and armored convoys.") if current_chapter >= 2 else L("Jalan raya di bawah sudah tertutup ribuan zombie. Satu-satunya jalan keluar adalah evakuasi udara lewat atap Lantai 4.", "Streets below are swarmed by thousands of infected. Airlift from the 4th-floor roof is our only way out.")
			return {
				"tree_id": "day_room_405",
				"npc_id": "hazmat",
				"speaker": L("Petugas Hazmat (Pos %s)", "Hazmat Officer (%s Post)") % c5_n,
				"nodes": {
					"start": {
						"text": L("Berhenti di tempat! ...Oh, penyintas dari %s. Kami menjadikan %s ini pos dekontaminasi sementara karena banyak jejak serangan terinfeksi di luar.", "Freeze! ...Oh, survivor from %s. We turned %s into a forward decon post after sealing off perimeter scratches.") % [hm_n, c5_n],
						"choices": [
							{ "label": L("\"Bagaimana perkembangan tim penyelamat di luar?\"", "\"What's the rescue team status outside?\""), "next": "ask_evac" },
							{ "label": L("\"Apakah ada peralatan darurat atau senjata yang bisa kupakai?\"", "\"Do you have emergency gear or weapon repairs?\""), "next": "ask_gear" },
							{ "label": L("\"Persediaan di tempatku menipis, ada sisa logistik?\"", "\"My shelter rations are thin—any spare supplies?\""), "next": "ask_supply" }
						]
					},
					"ask_evac": {
						"text": "%s %s" % [evac_note, (L("Kalau kamu belum punya pemancar, ambil unit Radio cadangan kami ini!", "If you lack a transceiver, take our spare Radio unit!") if not has_rad else L("Pastikan kamu menyalakan Radio di %s agar tim penyelamat tahu posisimu!", "Make sure to broadcast from your Radio at %s so rescue teams lock onto you!") % hm_n)],
						"choices": [
							{ "label": (L("\"Terima kasih! Aku akan memasang Radio ini di tempatku.\"", "\"Thanks! I'll set this Radio up at my shelter.\"") if not has_rad else L("\"Baik! Boleh sekalian minta perlengkapan medis cadangan?\"", "\"Got it! Could I also grab extra medical gear?\"")), "action": "r405_radio_or_med" },
							{ "label": L("\"Bisa bantu las Pipa Besiku agar kuat menahan zombie?\"", "\"Can you weld my Iron Pipe stronger?\""), "action": "r405_repair_pipe" }
						]
					},
					"ask_gear": {
						"text": L("Di kotak inventaris pos ini masih ada las penguat pipa baja dan peralatan komunikasi darurat. Pilih satu yang paling mendesak untuk %s.", "We still have a steel pipe welder and emergency comms unit in this locker. Pick what %s needs most.") % hm_n,
						"choices": [
							{ "label": (L("\"Berikan unit Radio Darurat itu padaku.\"", "\"Give me that Emergency Radio unit.\"") if not has_rad else L("\"Aku butuh Kotak Perkakas dan P3K tambahan.\"", "\"I need extra Toolkits and Medkits.\"")), "action": "r405_radio_or_med" },
							{ "label": L("\"Tolong perbaiki dan perkuat Pipa Besi senjataku.\"", "\"Please repair and reinforce my Iron Pipe.\"") , "action": "r405_repair_pipe" }
						]
					},
					"ask_supply": {
						"text": L("Kami baru saja mengamankan sisa kotak ransum sebelum sektor %s terkunci penuh. Jangan lupa jaga kebersihan penyimpananmu dari tikus pembawa virus.", "We salvaged these ration cartons before sector %s locked down. Keep your stash clean of infected rats.") % c5_n,
						"choices": [
							{ "label": L("\"Terima kasih, aku ambil paket makanan, air, dan racunnya.\"", "\"Thanks, I'll take the food, water, and rat poison.\"") , "action": "r405_supply" },
							{ "label": L("\"Aku lebih butuh Radio / peralatan teknis saja.\"", "\"I actually need Radio or technical gear more.\"") , "next": "ask_gear" }
						]
					}
				}
			}

		"day_room_bandit":
			var db_sp: String = L("Penjarah Liar di Kamar Tetangga", "Armed Looter Next Door") if current_chapter == 1 else L("Penjarah Liar di Sektor Sebelah", "Armed Looter Nearby")
			var db_where: String = L("kamar ini untuk menghindari zombie di tangga", "this room while hiding from the stair horde") if current_chapter == 1 else (L("sektor ini sambil bersembunyi dari gerombolan atap", "this shed while hiding from roof climbers") if current_chapter == 4 else L("area ini untuk menghindari gerombolan zombie", "this spot while dodging infected packs"))
			var db_leave: String = L("\"Maaf salah kamar!\" (Segera mundur keluar)", "\"Wrong room, sorry!\" (Back out fast)") if current_chapter == 1 else L("\"Maaf, saya segera menyingkir!\" (Segera mundur keluar)", "\"Sorry, backing off!\" (Retreat fast)")
			var db_shut: String = L("Urungkan niat dan tutup pintu kamar dari luar.", "Back down and shut the door.") if current_chapter == 1 else L("Urungkan niat dan tutup akses lokasi itu dari luar.", "Back down and close the access behind you.")
			return {
				"tree_id": "day_room_bandit",
				"npc_id": "bandit",
				"speaker": db_sp,
				"nodes": {
					"start": {
						"text": L("Hei! Siapa yang menyuruhmu masuk?! Aku sudah lebih dulu mengobrak-abrik %s!", "Hey! Who let you in?! I was looting %s first!") % db_where,
						"choices": [
							{ "label": L("\"Tenang, aku tidak mencari ribut. Kita bisa bagi isinya.\"", "\"Easy, I don't want trouble. We can split the loot.\""), "next": "negotiate" },
							{ "label": L("\"Menyingkir sekarang atau kuhantam dengan Pipa Besi!\"", "\"Step aside or taste my Iron Pipe!\""), "next": "threaten" },
							{ "label": db_leave, "action": "day_bandit_retreat" }
						]
					},
					"negotiate": {
						"text": L("Hah, bagi dua katamu?! Aku kehausan dan kelaparan seharian! Kalau kamu mau menukar salah satu bekalmu, baru kuserahkan kotak perkakas dan obat yang kutemukan di sini.", "Split it?! I've been starving and parched all day! Trade me a meal or bottle of water and you can take the medkit and toolkit I found."),
						"choices": [
							{ "label": L("\"Ini, ambil 1 Kaleng Sup dan serahkan kotak itu.\"", "\"Here, take 1 Canned Soup and hand over the kit.\""), "action": "day_bandit_give_food" },
							{ "label": L("\"Ambil 1 Botol Air ini sebagai gantinya.\"", "\"Take 1 Water Bottle instead.\""), "action": "day_bandit_give_water" },
							{ "label": L("\"Lupakan, aku sambar perkakas di dekat pintu lalu lari!\"", "\"Forget it—I'll snatch the toolkit by the entrance and bolt!\""), "action": "day_bandit_grab_run" }
						]
					},
					"threaten": {
						"text": L("Oh, berani juga kamu menantangku di tengah kepungan zombie! Ayo maju kalau kamu benar-benar membawa senjata!", "Oh, tough talk during a zombie siege! Show me what you've got!"),
						"choices": [
							{ "label": L("Terjang dan hantam dengan Pipa Besi!", "Charge in and swing your Iron Pipe!"), "action": "day_bandit_fight" },
							{ "label": L("Sambar kotak perkakas di lantai lalu lari ke %s!", "Snatch the toolkit off the floor and bolt to %s!") % get_home_name(), "action": "day_bandit_grab_run" },
							{ "label": db_shut, "action": "day_bandit_retreat" }
						]
					}
				}
			}

		"night_hazmat_supply":
			var nh_leak: String = L("\"Kamar ini banyak celah pipa, ada alat perbaikan?\"", "\"My room has leaking pipes—got spare repair tools?\"") if current_chapter == 1 else (L("\"Tenda atapku diterpa angin & bocor, ada alat tambal?\"", "\"My rooftop tent is leaking in this storm—got repair tools?\"") if current_chapter == 4 else (L("\"Banyak pipa bocor & engsel longgar di sini, ada alat?\"", "\"Leaky pipes and loose bolts here—got spare repair tools?\"") if current_chapter == 3 else L("\"Pengaman gerbangku mulai goyah, ada alat perbaikan?\"", "\"My barrier lock is wearing down—got spare repair tools?\"")))
			var nh_evac: String = L("Infeksi menyebar terlalu cepat, tapi pusat komando sudah menjadwalkan penyisiran helikopter di atap gedung bertingkat. Tetap kunci pintumu dan jangan sampai digigit!", "The infection is spreading fast, but command scheduled rooftop chopper sweeps for high-rises. Keep your door bolted and avoid bites!")
			if current_chapter == 4:
				nh_evac = L("Badai membuat jarak pandang kacau, tapi tim helikopter tetap memantau sinyal suar dari atap apartemen. Rapatkan tendamu dan jangan sampai digigit!", "Storm winds cut visibility, yet chopper patrols still scan rooftop flare signals. Keep your tent zipped and avoid bites!")
			elif current_chapter >= 5:
				nh_evac = L("Perimeter luar mulai goyah, tapi konvoi lapis baja dan helikopter ekstraksi tetap menyisir Zona Karantina. Jaga pengaman airlock dan jangan sampai digigit!", "Outer fences are straining, yet armored convoys and choppers still sweep the Quarantine Zone. Keep your airlock sealed and avoid bites!")
			elif current_chapter >= 2:
				nh_evac = L("Infeksi menyebar cepat di seluruh sektor, tapi komando tetap menjadwalkan titik ekstraksi darurat bagi penyintas. Jaga pengaman posmu dan jangan sampai digigit!", "The outbreak is spreading across sectors, yet command still runs emergency evac sweeps. Keep your post sealed and avoid bites!")
			var nh_unit: String = L("setiap kamar yang masih dihuni manusia", "every occupied unit") if current_chapter == 1 else L("setiap pos penyintas yang masih bertahan", "every surviving shelter post")
			return {
				"tree_id": "night_hazmat_supply",
				"npc_id": "hazmat",
				"speaker": L("Petugas Patroli Hazmat", "Hazmat Patrol Officer"),
				"nodes": {
					"start": {
						"text": L("Syukurlah masih ada penyintas di %s. Kami sedang menyisir sektor ini diam-diam di malam hari agar tidak memancing kerumunan terinfeksi.", "Thank goodness someone is alive at %s. We're sweeping this sector quietly tonight so we don't draw the horde.") % get_home_name(),
						"choices": [
							{ "label": L("\"Apa yang sebenarnya terjadi di luar sana?\"", "\"What's really happening outside?\""), "next": "ask_news" },
							{ "label": L("\"Apakah kalian membawa bantuan logistik untuk penghuni?\"", "\"Are you carrying supply rations for survivors?\""), "next": "ask_ration" },
							{ "label": nh_leak, "next": "ask_tools" }
						]
					},
					"ask_news": {
						"text": nh_evac,
						"choices": [
							{ "label": L("\"Kabar itu sangat menenangkan. Boleh minta jatah logistiknya?\"", "\"That's reassuring. May I have my ration pack?\""), "action": "nh_supply_take" },
							{ "label": L("\"Terima kasih infonya, hati-hati saat berpatroli.\"", "\"Thanks for the intel, stay safe on patrol.\""), "action": "nh_supply_calm" }
						]
					},
					"ask_ration": {
						"text": L("Tentu, %s berhak mendapat satu paket ransum darurat dan cairan pembasmi tikus pembawa wabah.", "Of course—%s gets an emergency ration kit and pest poison against plague rats.") % nh_unit,
						"choices": [
							{ "label": L("\"Terima kasih banyak!\" (Terima paket ransum)", "\"Thank you very much!\" (Accept ration pack)"), "action": "nh_supply_take" },
							{ "label": L("\"Aku lebih butuh obat P3K dan perkakas, bisa tukar?\"", "\"I need Medkits and Toolkits more—can we trade?\""), "next": "ask_tools" }
						]
					},
					"ask_tools": {
						"text": L("Stok P3K dan perkakas kami terbatas untuk tim medis, tapi kalau kamu bersedia menyumbang sedikit makanan atau air untuk regu jaga kami, akan kuberikan satu set.", "Medkits and toolkits are reserved for medics, but if you donate food or water for our night watch, I'll swap a full set."),
						"choices": [
							{ "label": L("\"Ini 1 Kaleng Sup untuk regumu, minta P3K & Perkakasnya.\"", "\"Here's 1 Canned Soup for your squad—I'll take the Medkit & Toolkit.\""), "action": "nh_supply_trade_food" },
							{ "label": L("\"Ini 1 Botol Air untuk kalian, minta P3K & Perkakasnya.\"", "\"Here's 1 Water Bottle—I'll take the Medkit & Toolkit.\""), "action": "nh_supply_trade_water" },
							{ "label": L("\"Kalau begitu aku ambil jatah ransum gratisnya saja.\"", "\"I'll just take the standard free ration pack then.\""), "action": "nh_supply_take" }
						]
					}
				}
			}

		"night_siska_barter":
			var nb_b := get_neighbor_402_name()
			var nb_code := get_slot_code("402")
			var nb_spot := get_slot_name("402")
			var need_rad: bool = not bool(inventory.get("has_radio", false))
			var nsb_door_open: String = L("\"Maaf %s, malam ini terlalu bahaya membuka pintu lama-lama.\"", "\"Sorry %s, it's too dangerous keeping the door open tonight.\"") % nb_b
			var nsb_step: String = L("\"Merapatlah sebentar di ambang akses, kamu bawa apa itu?\"", "\"Stay close to the threshold—what did you bring?\"")
			var nsb_creak: String = L("Tadi ada satu zombie berkeliaran di dekat akses sektor, makanya aku merayap pelan ke sini. Rasanya lega sekali masih bisa melihat wajah manusia yang belum terinfeksi...", "An infected was lurking near the sector stairs earlier, so I crept over slowly. What a relief seeing a living face...")
			var nsb_salvage: String = L("Waktu mengungsi dari ruang pengelola gedung", "When fleeing the building office") if current_chapter == 1 else L("Waktu menyisir sektor sebelah tadi", "While scavenging the adjacent post earlier")
			var nsb_back: String = L("\"Tetap kuat ya, kembalilah ke %s dengan hati-hati.\"", "\"Stay strong, hurry safely back to %s.\"") % nb_spot
			if current_chapter == 4:
				nsb_door_open = L("\"Maaf %s, badai & pemanjat atap bahaya jika terpal dibuka lama-lama.\"", "\"Sorry %s, storms and climbers make opening the tent too long unsafe.\"") % nb_b
				nsb_creak = L("Tadi ada satu zombie merayap di dekat tangga darurat atap, makanya aku merunduk pelan ke sini. Rasanya lega sekali masih melihat wajah manusia...", "An infected was creeping by the rooftop stairs earlier, so I crouched over slowly. What a relief seeing a living face...")
			elif current_chapter == 3:
				nsb_door_open = L("\"Maaf %s, malam ini terlalu bahaya membuka palka lama-lama.\"", "\"Sorry %s, it's too dangerous keeping the hatch open tonight.\"") % nb_b
			return {
				"tree_id": "night_siska_barter",
				"npc_id": "neighbor",
				"speaker": "%s (%s)" % [nb_b, nb_code],
				"nodes": {
					"start": {
						"text": L("Ssst, %s! Maaf datang malam-malam... Listrik di %s mati total dan aku kelaparan sekaligus kehausan sejak sore tadi.", "Shhh, %s! Sorry to drop by at midnight... Power at %s died completely and I've been starving and thirsty since evening.") % [player_name, nb_spot],
						"choices": [
							{ "label": nsb_step, "next": "ask_item" },
							{ "label": L("\"Kamu tampak ketakutan, ada zombie berkeliaran di luar?\"", "\"You look terrified—are infected prowling outside?\""), "next": "ask_lorong" },
							{ "label": nsb_door_open, "action": "ns_close" }
						]
					},
					"ask_item": {
						"text": (L("%s, aku sempat menyelamatkan Radio Darurat ini. Kalau kamu bisa berbagi sedikit makanan atau minuman, Radio ini untukmu!", "%s, I salvaged this Emergency Radio. Trade me food or water and it's yours!") % nsb_salvage if need_rad else L("Aku masih punya kotak P3K dan racun hama cadangan. Kalau kamu bisa membantuku dengan sedikit makanan atau air minum, ambillah ini sebagai gantinya!", "I still have a spare Medkit and rat poison. Help me with some food or water and take them!")),
						"choices": [
							{ "label": L("\"Ini, ambillah 1 Kaleng Sup hangat untukmu.\"", "\"Here, take 1 warm Canned Soup.\""), "action": "ns_give_food" },
							{ "label": L("\"Ini, minumlah 1 Botol Air bersih milikku.\"", "\"Here, drink my 1 Clean Water Bottle.\""), "action": "ns_give_water" },
							{ "label": L("\"Stokku juga tipis, tapi ayo bicara sebentar agar tenang.\"", "\"My stock is low too, but let's talk to calm our nerves.\""), "action": "ns_calm" }
						]
					},
					"ask_lorong": {
						"text": nsb_creak,
						"choices": [
							{ "label": L("\"Tenanglah %s, kamu tadi bilang butuh makanan/minuman?\"", "\"Breathe %s—you needed food or water?\"") % nb_b, "next": "ask_item" },
							{ "label": nsb_back, "action": "ns_calm" }
						]
					}
				}
			}

		"night_bandit_raid":
			var nbr_home: String = get_home_name()
			var nbr_zone: String = L("Lantai 4", "Floor 4") if current_chapter == 1 else L("sektor ini", "this sector")
			var nbr_out: String = L("lantai bawah", "downstairs") if current_chapter == 1 else (L("jalanan lobi", "the street") if current_chapter == 2 else (L("terowongan gelap", "the lower tunnel") if current_chapter == 3 else (L("tangga akses atap", "the stairwell below") if current_chapter == 4 else L("blok luar karantina", "the outer block"))))
			var nbr_groan: String = L("lantai 3", "Floor 3") if current_chapter == 1 else (L("halaman depan", "the courtyard") if current_chapter == 2 else (L("lorong pipa sebelah", "the side pipe tunnel") if current_chapter == 3 else (L("anak tangga bawah", "the lower stairs") if current_chapter == 4 else L("pagar kawat luar", "the outer fence"))))
			var nbr_go_away: String = L("\"Ambil 1 Kaleng Sup ini dan cepat pergi dari sini!\"", "\"Take 1 Canned Soup and get away from here!\"")
			var nbr_slam: String = L("Dorong dan tutup rapat tenda sekarang juga!", "Shove back and zip the tent shut!") if current_chapter == 4 else (L("Dorong dan banting palka besi sekuat tenaga!", "Shove and slam the iron hatch shut!") if current_chapter == 3 else L("Dorong dan banting pintu sekuat tenaga!", "Shove and slam the barrier shut!"))
			return {
				"tree_id": "night_bandit_raid",
				"npc_id": "bandit",
				"speaker": L("Pemalak Bersenjata Linggis", "Crowbar Raider"),
				"nodes": {
					"start": {
						"text": L("Hahaha! Ternyata benar masih ada orang hidup di %s! Dengar, %s sudah penuh zombie dan perutku keroncongan!", "Hahaha! So someone really IS alive in %s! Listen, %s is crawling with deaders and I'm starving!") % [nbr_home, nbr_out],
						"choices": [
							{ "label": L("\"Jangan macam-macam! Apa sebenarnya maumu?!\"", "\"Back off! What do you want?!\""), "next": "ask_demand" },
							{ "label": L("\"Suara kerasmu bakal memancing zombie ke %s!\"", "\"Your shouting will draw the horde to %s!\"") % nbr_zone, "next": "warn_zombie" },
							{ "label": L("Langsung ayunkan Pipa Besi sebelum dia menyerang!", "Swing your Iron Pipe before they strike!"), "action": "nb_fight" }
						]
					},
					"ask_demand": {
						"text": L("Sederhana saja! Berikan aku makanan atau air minum sekarang juga, maka aku akan pergi tanpa menyentuhmu. Kalau menolak, linggis ini yang bicara!", "Simple! Toss me food or water right now and I walk away. Refuse, and this crowbar talks!"),
						"choices": [
							{ "label": nbr_go_away, "action": "nb_give_food" },
							{ "label": L("\"Ambil 1 Botol Air ini dan jangan kembali lagi!\"", "\"Take 1 Water Bottle and don't come back!\""), "action": "nb_give_water" },
							{ "label": L("\"Tidak akan kuberikan! Rasakan Pipa Besiku!\"", "\"Over my dead body! Taste my Iron Pipe!\""), "action": "nb_fight" }
						]
					},
					"warn_zombie": {
						"text": L("Ck, sialan... kamu benar, tadi aku dengar erangan dari %s! Cepat serahkan satu makanan atau minuman saja supaya aku segera angkat kaki!", "Tch, damn it... you're right, I heard groans from %s! Hand over one food or water so I split!") % nbr_groan,
						"choices": [
							{ "label": L("\"Ini 1 Kaleng Sup, cepat menyingkir!\"", "\"Here's 1 Soup, now move!\""), "action": "nb_give_food" },
							{ "label": L("\"Ini 1 Botol Air, pergi sana!\"", "\"Here's 1 Water, beat it!\""), "action": "nb_give_water" },
							{ "label": nbr_slam, "action": "nb_slam" }
						]
					}
				}
			}

		"night_hazmat_scan":
			return {
				"tree_id": "night_hazmat_scan",
				"npc_id": "hazmat",
				"speaker": L("Dokter Lapangan Hazmat", "Hazmat Field Medic"),
				"nodes": {
					"start": {
						"text": L("Selamat malam. Jangan panik, sorot lampu tadi adalah alat pemindai termal untuk mendeteksi infeksi virus zombie pada penghuni yang masih bertahan.", "Good evening. Don't panic—that beam was a thermal bio-scanner checking surviving residents for infection."),
						"choices": [
							{ "label": L("\"Silakan periksa kondisiku, Dok. Apakah aku aman?\"", "\"Go ahead and scan me, Doc. Am I clear?\""), "next": "do_scan" },
							{ "label": L("\"Bagaimana rencana evakuasi untuk penghuni lantai atas?\"", "\"What's the extraction plan for upper floors?\""), "next": "ask_helipad" }
						]
					},
					"do_scan": {
						"text": (L("Hasil pindaianmu negatif virus zombie, namun aku melihat ada luka fisik di tubuhmu. Biar kusuntikkan serum pemulih jaringan sekarang juga!", "Bio-scan reads negative for the virus, though I see untreated wounds. Let me administer tissue recovery serum right now!") if is_injured else L("Suhu tubuh dan pupil matamu normal—100% bebas virus zombie! Sebagai bentuk dukungan bagi penyintas yang sehat, kami berikan suplemen medis dan air bersih.", "Vitals and pupils look clean—100% virus-free! Take these medical kits and clean water for holding out!")),
						"choices": [
							{ "label": L("\"Terima kasih banyak atas bantuannya, Dok!\"", "\"Thank you so much for your help, Doc!\""), "action": "nscan_medical" },
							{ "label": L("\"Dok, boleh tanya soal titik penjemputan evakuasi?\"", "\"Doc, could you tell me about the evacuation pickup?\""), "next": "ask_helipad" }
						]
					},
					"ask_helipad": {
						"text": L("Catat baik-baik: jalan darat sudah mustahil ditembus. Tim evakuasi hanya merapat di titik pendaratan darurat atau saat menerima pancaran kode Radio!", "Take note: main roads are overrun. Rescue units only breach the sector at dawn or when locked onto your Radio codes!"),
						"choices": [
							{ "label": L("\"Informasi yang sangat berharga! Boleh minta cek medisku juga?\"", "\"Crucial intel! Could I get that medical check too?\""), "action": "nscan_medical" },
							{ "label": L("\"Mengerti Dok! Ada cairan disinfektan hama untukku?\"", "\"Understood Doc! Spare any pest disinfectant?\""), "action": "nscan_intel_poison" }
						]
					}
				}
			}

		"night_blackmarket":
			var salvage_src: String = L("gudang bawah tanah", "underground supply vaults") if current_chapter == 3 else (L("peti airdrop atap", "rooftop airdrop crates") if current_chapter == 4 else (L("kontainer pos luar", "outer checkpoint containers") if current_chapter >= 5 else L("toko lantai dasar", "ground-floor shops")))
			return {
				"tree_id": "night_blackmarket",
				"npc_id": "bandit",
				"speaker": L("Penyelundup Pasar Gelap", "Black Market Smuggler"),
				"nodes": {
					"start": {
						"text": L("Ssst! Turunkan senjatamu dulu, kawan. Aku bukan pemalak—aku mantan penjaga gudang yang berhasil mengamankan perkakas dari %s.", "Easy! Lower that pipe, friend. Not a mugger—I'm an ex-warehouse guard hauling salvaged tools from %s.") % salvage_src,
						"choices": [
							{ "label": L("\"Barang apa saja yang kamu tawarkan malam ini?\"", "\"What are you trading tonight?\""), "next": "show_wares" },
							{ "label": L("\"Kenapa kamu berkeliaran malam-malam di tengah zombie?\"", "\"Why roam outside at night?\""), "next": "ask_why" },
							{ "label": L("\"Aku tidak percaya orang asing. Pergilah.\"", "\"I don't trust strangers. Leave.\""), "action": "nbm_close" }
						]
					},
					"ask_why": {
						"text": L("Justru malam hari zombie di lorong bergerak lebih lambat kalau kita tidak menyalakan lampu! Tapi aku kehabisan bekal makan dan minum. Mau saling menguntungkan?", "Infected actually move slower in the dark if you keep lights off! Still, I'm out of food and water. Fair trade?"),
						"choices": [
							{ "label": L("\"Boleh, tunjukkan barang tukaranmu.\"", "\"Alright, show me your stock.\""), "next": "show_wares" },
							{ "label": L("\"Tidak dulu, aku harus menghemat stokku.\"", "\"Pass, I need to ration my supplies.\""), "action": "nbm_close" }
						]
					},
					"show_wares": {
						"text": L("Aku bisa mengelas Pipa Besimu sampai utuh plus memberimu 2 botol Racun Tikus, atau menukar 1 paket P3K & Perkakas. Kamu bebas bayar pakai 1 Makanan atau 1 Minuman!", "I can weld your Iron Pipe back to peak condition plus 2 Rat Poisons, or trade a Medkit & Toolkit bundle for just 1 Food or 1 Water!"),
						"choices": [
							{ "label": L("\"Bayar 1 Sup untuk Las Pipa Besi (Penuh) & +2 Racun Tikus.\"", "\"Pay 1 Soup for Pipe Weld (Full) & +2 Rat Poison.\""), "action": "nbm_pipe_food" },
							{ "label": L("\"Bayar 1 Air untuk +1 Kotak P3K & +1 Perkakas.\"", "\"Pay 1 Water for +1 Medkit & +1 Toolkit.\""), "action": "nbm_med_water" },
							{ "label": L("\"Bayar 1 Sup untuk +1 Kotak P3K & +1 Perkakas.\"", "\"Pay 1 Soup for +1 Medkit & +1 Toolkit.\""), "action": "nbm_med_food" }
						]
					}
				}
			}

		"night_siska_intel":
			var nb_i := get_neighbor_402_name()
			var vantage_s: String = L("kisi drainase atas basement", "upper basement drain grate") if current_chapter == 3 else (L("tepi pagar atap", "rooftop parapet") if current_chapter == 4 else L("kisi ventilasi dekat tangga darurat", "stairwell vent"))
			var water_src_s: String = L("Pipa kondensasi bawah tanahku meneteskan air bersih yang kusaring!", "My underground pipe condensation tray collects clean filtered water!") if current_chapter == 3 else L("Talang luar di tempatku menampung air hujan bersih yang sudah kusaring!", "The exterior rain gutter at my spot caught clean filtered rainwater!")
			return {
				"tree_id": "night_siska_intel",
				"npc_id": "neighbor",
				"speaker": "%s (%s)" % [nb_i, get_slot_code("402")],
				"nodes": {
					"start": {
						"text": L("%s, syukurlah kamu bangun! Aku baru saja mengintip dari %s dan menemukan dua hal penting!", "%s, glad you're awake! I peeked from the %s and discovered two crucial things!") % [player_name, vantage_s],
						"choices": [
							{ "label": L("\"Apa yang kamu lihat di luar sana, %s?\"", "\"What did you spot out there, %s?\"") % nb_i, "next": "tell_zombie_info" },
							{ "label": L("\"Hal penting apa lagi yang kamu temukan?\"", "\"What else did you find?\""), "next": "tell_rainwater" }
						]
					},
					"tell_zombie_info": {
						"text": L("Zombie-zombie di sektor ini penglihatannya terganggu asap, tapi pendengaran mereka sangat tajam! Selain itu aku menemukan botol racun hama di dekat sudut pipa.", "The infected around this sector have poor vision from haze, making their hearing razor-sharp! I also found a pest poison bottle near the pipes."),
						"choices": [
							{ "label": L("\"Info bagus! Bagaimana dengan temuanmu yang satu lagi?\"", "\"Good intel! What about your second discovery?\""), "next": "tell_rainwater" },
							{ "label": L("\"Terima kasih infonya %s, boleh kuminta racun hamanya?\"", "\"Thanks %s—could I take that rat poison?\"") % nb_i, "action": "nsi_intel_poison" }
						]
					},
					"tell_rainwater": {
						"text": water_src_s + L(" Aku juga sempat menyiapkan sup hangat, kalau kamu punya perkakas untuk menambal engsel pengamanku.", " I also prepared extra soup if you can spare a toolkit for my hatch latch."),
						"choices": [
							{ "label": L("\"Wah kebetulan sekali, boleh minta bagi air bersihnya?\"", "\"Great timing—could you share some clean water?\""), "action": "nsi_water" },
							{ "label": L("\"Pakai 1 Perkakasku ini, kita tukar dengan Sup!\"", "\"Take 1 Toolkit in exchange for Soup!\""), "action": "nsi_trade_tool" },
							{ "label": L("\"Simpan saja airmu, aku ambil racun hama & catat infonya saja.\"", "\"Keep your water—just give me the poison and intel.\""), "action": "nsi_intel_poison" }
						]
					}
				}
			}

		"night_hazmat_courier":
			var need_rad_c: bool = not bool(inventory.get("has_radio", false))
			var ambush_loc: String = L("jalan depan lobi", "the lobby street") if current_chapter == 2 else (L("lorong atas basement", "upper basement stairs") if current_chapter == 3 else (L("sektor luar karantina", "the outer quarantine perimeter") if current_chapter >= 5 else L("Lantai 2", "Floor 2")))
			return {
				"tree_id": "night_hazmat_courier",
				"npc_id": "hazmat",
				"speaker": L("Kurir Komunikasi Hazmat", "Hazmat Comms Courier"),
				"nodes": {
					"start": {
						"text": L("Hah... hah... tolong biarkan aku merapat sebentar! Aku bukan terinfeksi—reguku disergap zombie di %s dan aku berlari membawa tas komunikasi ini ke %s!", "Gasp... don't shut me out! Not bitten—my squad got ambushed at %s and I ran this comms pack to %s!") % [ambush_loc, get_home_name()],
						"choices": [
							{ "label": L("\"Kamu pucat sekali! Apa yang kamu butuhkan?\"", "\"You look exhausted! What do you need?\""), "next": "ask_need" },
							{ "label": L("\"Apakah jalur keluar evakuasi masih bisa dilewati?\"", "\"Is the main extraction route still clear?\""), "next": "ask_roof" }
						]
					},
					"ask_need": {
						"text": (L("Tenggorokanku kering dan energiku habis... Kalau kamu bisa memberiku 1 Botol Air atau 1 Kaleng Sup saja, ambil unit Radio Militer di tasku ini!", "My throat is dry and I'm spent... Give me just 1 Water or 1 Soup and take this Military Radio from my bag!") if need_rad_c else L("Aku hanya butuh sedikit air minum atau makanan untuk memulihkan tenaga sebelum lanjut menuju pos evakuasi. Sebagai gantinya kutinggalkan perlengkapan medisku!", "I just need water or food to recover strength before pushing to the evac point. Take my spare medical pack in return!")),
						"choices": [
							{ "label": L("\"Minumlah 1 Botol Air bersih ini!\"", "\"Drink this 1 Clean Water Bottle!\""), "action": "nhc_give_water" },
							{ "label": L("\"Makanlah 1 Kaleng Sup ini agar tenagamu pulih!\"", "\"Eat this 1 Canned Soup to regain strength!\""), "action": "nhc_give_food" },
							{ "label": L("\"Maaf bekalku habis, tapi ceritakan kondisi jalur evakuasi.\"", "\"I'm out of spares—tell me about the extraction route.\""), "next": "ask_roof" }
						]
					},
					"ask_roof": {
						"text": L("Pintu besi menuju titik evakuasi masih dikunci otomatis sampai hari penjemputan, kecuali ada penyintas yang memancarkan sinyal Radio darurat! Ini, kubantu pasang pengait baja di pertahananmu.", "The steel extraction gate stays sealed until pickup day, unless someone transmits an emergency Radio beacon! Here—let me bolt a steel latch onto your shelter."),
						"choices": [
							{ "label": L("\"Terima kasih! Sebelum pergi, ambillah 1 Air minumku ini.\"", "\"Thank you! Take 1 Water Bottle before you go.\""), "action": "nhc_give_water" },
							{ "label": L("\"Terima kasih pengait bajanya, semoga selamat sampai tujuan!\"", "\"Thanks for the latch, stay safe out there!\""), "action": "nhc_roof_barricade" }
						]
					}
				}
			}

		"night_refugee_tech":
			var prev_zone: String = L("Lantai 3", "Floor 3") if current_chapter == 1 else (L("sayap parkir", "the garage wing") if current_chapter == 2 else (L("pos lobi atas", "the upper lobby") if current_chapter == 3 else (L("lantai 4", "Floor 4") if current_chapter == 4 else L("blok luar karantina", "the outer quarantine block"))))
			var hide_spot: String = L("gudang seng R3", "roof shed R3") if current_chapter == 4 else (L("celah saluran pipa", "pipe alcove") if current_chapter == 3 else L("ruang panel", "utility room"))
			return {
				"tree_id": "night_refugee_tech",
				"npc_id": "neighbor",
				"speaker": L("Rina (Teknisi Gedung)", "Rina (Building Tech)"),
				"nodes": {
					"start": {
						"text": L("Tolong jangan takut! Aku Rina, teknisi pemeliharaan apartemen ini. Posku di %s baru saja dijebol zombie dan aku berhasil lolos ke %s!", "Please don't panic! I'm Rina, building maintenance. My post at %s got overrun and I barely escaped to %s!") % [prev_zone, get_home_name()],
						"choices": [
							{ "label": L("\"Apakah kamu tergigit? Kenapa berhenti di sini?\"", "\"Were you bitten? Why stop here?\""), "next": "check_bite" },
							{ "label": L("\"Kamu teknisi gedung? Tahu cara memperkuat pertahanan di sini?\"", "\"You're building tech? Know how to reinforce this shelter?\""), "next": "ask_tech" }
						]
					},
					"check_bite": {
						"text": L("Sama sekali tidak tergigit, lihat lenganku bersih! Aku hanya butuh menumpang istirahat lima menit dan sedikit makan atau minum sebelum bersembunyi di %s.", "Not a single bite—see my arms are clean! I just need a five-minute breather and a bite or sip before hiding in the %s.") % hide_spot,
						"choices": [
							{ "label": L("\"Silakan istirahat, ini 1 Botol Air dan bantu perkuat pengamanku ya.\"", "\"Catch your breath—take 1 Water and help brace my shelter.\""), "action": "nrt_give_water" },
							{ "label": L("\"Ini 1 Kaleng Sup untuk bekalmu, bantu cek pertahanan & pipaku.\"", "\"Here's 1 Canned Soup—could you check my barrier & pipe?\""), "action": "nrt_give_food" },
							{ "label": L("\"Bantu pasang pengunci saja, lalu berhati-hatilah.\"", "\"Just tighten my lock then be careful out there.\""), "action": "nrt_free_barricade" }
						]
					},
					"ask_tech": {
						"text": L("Tentu! Aku membawa kunci pas baja—aku bisa mengencangkan pengaman %s sekaligus memperbaiki Pipa Besimu. Kalau kamu punya makanan atau minuman untuk perjalananku, aku juga punya P3K lebih!", "Sure! I carry a steel wrench—I can reinforce %s's lock and fix your Iron Pipe. Spare food or water earns you my extra Medkit!") % get_home_name(),
						"choices": [
							{ "label": L("\"Ini 1 Air untukmu, tolong perkuat pengaman + bagi P3K-nya!\"", "\"Take 1 Water—brace the barrier & share that Medkit!\""), "action": "nrt_give_water" },
							{ "label": L("\"Ini 1 Sup untukmu, tolong perkuat pengaman + bagi P3K-nya!\"", "\"Take 1 Soup—brace the barrier & share that Medkit!\""), "action": "nrt_give_food" },
							{ "label": L("\"Tolong kencangkan barikade saja ya, terima kasih!\"", "\"Just tighten my barricade, thank you!\""), "action": "nrt_free_barricade" }
						]
					}
				}
			}

		"night_boss_siege":
			var hm_b: String = get_home_name()
			var breach_txt: String = L("MINGGIR! Puluhan zombie mutasi sudah menjebol pertahanan luar! Biarkan aku masuk ke %s ini atau kita semua tamat malam ini!", "MOVE! Mutated hordes broke through the outer barrier! Let me into %s or we both die tonight!") % hm_b
			return {
				"tree_id": "night_boss_siege",
				"npc_id": "bandit",
				"speaker": L("Penyintas Brutal yang Dikejar Zombie", "Desperate Marauder Chased by Horde"),
				"nodes": {
					"start": {
						"text": breach_txt,
						"choices": [
							{ "label": L("\"Tempat ini tidak muat jika kamu memancing zombie kemari!\"", "\"You'll drag the whole swarm right in here!\""), "next": "boss_argue" },
							{ "label": L("Siapkan Pipa Besi dan hadang dia di ambang akses!", "Raise your Iron Pipe and block the entrance!"), "action": "boss_fight" }
						]
					},
					"boss_argue": {
						"text": L("Aku tidak peduli! Kalau kamu tidak mau membukakan jalan, lempar makanan atau minumanmu jauh ke luar sekarang untuk mengalihkan perhatian, atau kuhancurkan pengamanmu!", "I don't care! Either toss food or water outside to draw them off, or I bash your barrier in!"),
						"choices": [
							{ "label": L("Hantam dia dengan Pipa Besi dan kunci pertahanan rapat-rapat!", "Strike him down with the Iron Pipe and lock it shut!"), "action": "boss_fight" },
							{ "label": L("Lempar 1 Kaleng Sup menjauh agar dia pergi!", "Throw 1 Canned Soup away to lure them off!"), "action": "boss_throw_food" },
							{ "label": L("Lempar 1 Botol Air menjauh & tutup rapat akses!", "Toss 1 Water Bottle away & seal the entrance!"), "action": "boss_throw_water" }
						]
					}
				}
			}

		"night_zombie_door":
			return {
				"tree_id": "night_zombie_door",
				"npc_id": "zombie",
				"speaker": L("Terinfeksi di Ambang Pintu", "Infected at the Door"),
				"nodes": {
					"start": {
						"text": L("GRAAHH!! Begitu kamu mengendurkan kunci %s, bayangan terinfeksi langsung menerjang ke arahmu! Apa tindakanmu?", "GRAAHH!! As you crack open %s, a lunging infected bursts forward! What do you do?") % get_home_name(),
						"choices": [
							{ "label": L("🔧 Hantam tepat di kepala dengan Pipa Besi!", "🔧 Swing your Iron Pipe straight at its head!"), "action": "nzd_pipe" },
							{ "label": L("🍲 Lempar 1 Kaleng Sup ke ujung lorong agar ia mengejar!", "🍲 Toss 1 Soup can down the hall as a decoy!"), "action": "nzd_bait" },
							{ "label": L("🚪 Tendang & banting kunci pintu sekuat tenaga (-8% Barikade)!", "🚪 Kick back & slam the lock shut (-8% Barricade)!"), "action": "nzd_slam" }
						]
					}
				}
			}

		"night_under_door":
			var is_med_p: bool = (stage >= 5)
			var act_suffix: String = "med" if is_med_p else "basic"
			return {
				"tree_id": "night_under_door",
				"npc_id": "hazmat",
				"speaker": L("Catatan & Bingkisan Misterius", "Anonymous Note & Parcel"),
				"nodes": {
					"start": {
						"text": (L("Di depan celah %s tergeletak kotak medis kecil & selebaran militer berisi rute aman.", "Outside %s sits a compact med parcel and military flyer noting patrol windows.") % get_home_name()) if is_med_p else L("Sepucuk kertas berbunyi: \"Bertahanlah. Jangan buka pintu untuk sembarang suara. -Penyintas Tetangga\" terikat pada bungkusan kecil.", "A scribbled note reads: \"Stay sharp. Never open blindly. -Neighbor\" tied to a small parcel."),
						"choices": [
							{ "label": L("✉️ Ambil bingkisan & selipkan balasan singkat (+Semangat!)", "✉️ Take parcel & slip a thank-you note (+Sanity!)"), "action": "nud_reply_" + act_suffix },
							{ "label": L("🤫 Ambil dalam diam & langsung rapatkan segel pintu (+3% Barikade)", "🤫 Grab silently & tighten entry seal (+3% Barricade)"), "action": "nud_quiet_" + act_suffix },
							{ "label": L("🚫 Curiga jebakan — tinggalkan di luar.", "🚫 Suspect a trap — leave it untouched."), "action": "nud_leave" }
						]
					}
				}
			}

		"morning_neighbor_talk":
			var mn_nb := get_neighbor_402_name()
			var mn_c2 := get_slot_code("402")
			return {
				"tree_id": "morning_neighbor_talk",
				"npc_id": "neighbor",
				"speaker": "%s (%s)" % [mn_nb, mn_c2],
				"nodes": {
					"start": {
						"text": L("Selamat pagi, %s! Tadi malam aku mendengar kegaduhan di sekitar blok ini. Bagaimana keadaanmu di %s pagi ini?", "Good morning, %s! I heard commotion around the block last night. How are you holding up at %s today?") % [player_name, get_home_name()],
						"choices": [
							{ "label": L("💧 \"Lumayan bertahan! Ini 1 Botol Air—ayo tukar dengan bekalmu.\"", "💧 \"Holding steady! Here's 1 Water—let's swap rations.\""), "action": "mn_share_water" },
							{ "label": L("🍲 \"Agak haus sih... Mau tukar 1 Sup punyaku dengan air bersih?\"", "🍲 \"Bit parched... Trade my 1 Soup for clean water?\""), "action": "mn_share_food" },
							{ "label": L("🗣️ \"Aku perlu hemat stok. Ceritakan apa yang aman dijelajahi hari ini!\"", "🗣️ \"Saving rations today. What sectors look safest to search?\""), "action": "mn_share_intel" }
						]
					}
				}
			}

		"morning_hazmat_brief":
			return {
				"tree_id": "morning_hazmat_brief",
				"npc_id": "hazmat",
				"speaker": L("Tim Pagi Hazmat", "Dawn Hazmat Squad"),
				"nodes": {
					"start": {
						"text": L("Pagi, penyintas! Kami sedang menandai sektor aman sebelum kabut siang menebal. Apa yang paling dibutuhkan posmu hari ini?", "Morning, survivor! We're marking sector routes before noon haze thickens. What does your post need today?"),
						"choices": [
							{ "label": L("📦 \"Persediaan medis/perkakas menipis—ada paket bantuan?\"", "📦 \"Medkits/tools are running low—any spare kit?\""), "action": "mh_ask_supply" },
							{ "label": L("📡 \"Kabari rute kunci & gelombang evakuasi terdekat!\"", "📡 \"Brief me on the nearest escape route & keys!\""), "action": "mh_ask_routes" },
							{ "label": L("🤝 \"Ambil 1 Sup dariku untuk petugas jaga, mohon perbaiki barikade!\"", "🤝 \"Give 1 Soup to your squad in exchange for barrier reinforcement!\""), "action": "mh_trade_barricade" }
						]
					}
				}
			}

		"morning_scav_barter":
			return {
				"tree_id": "morning_scav_barter",
				"npc_id": "bandit",
				"speaker": L("Pengumpul Rongsok Pagi", "Dawn Scavenger"),
				"nodes": {
					"start": {
						"text": L("Pagi, kawan! Aku menemukan sel baterai konsol & komponen logam sebelum matahari tinggi. Mau barter cepat?", "Morning, friend! Found spare power cells & scrap metal before sun-up. Quick swap?"),
						"choices": [
							{ "label": L("🔋 \"Tukar 1 Supku dengan +1 Sel Baterai & +1 Perkakas!\"", "🔋 \"Swap my 1 Soup for +1 Power Cell & +1 Toolkit!\""), "action": "ms_swap_soup" },
							{ "label": L("💧 \"Tukar 1 Airku dengan +1 Part Radio / +1 Racun Tikus!\"", "💧 \"Swap my 1 Water for +1 Radio Part / +1 Rat Poison!\""), "action": "ms_swap_water" },
							{ "label": L("🚪 \"Maaf, stokku ketat hari ini.\" (Tutup pintu)", "🚪 \"Sorry, tight rations today.\" (Close door)"), "action": "ms_decline" }
						]
					}
				}
			}

		"morning_rina_tip":
			return {
				"tree_id": "morning_rina_tip",
				"npc_id": "neighbor",
				"speaker": L("Rina (Teknisi Gedung)", "Rina (Building Tech)"),
				"nodes": {
					"start": {
						"text": L("Pagi %s! Aku mampir sebentar mengecek engsel lorong—mana yang ingin kubantu perbaiki cepat sebelum aku kembali bersembunyi?", "Morning %s! Stopped by while checking hallway hinges—what can I tune up quickly before hiding again?") % player_name,
						"choices": [
							{ "label": L("🛡️ \"Tolong kencangkan pengaman Barikade pagi ini (+14% Barikade)!\"", "🛡️ \"Please brace my Barricade locks this morning (+14% Barricade)!\""), "action": "mr_brace_barricade" },
							{ "label": L("🔧 \"Tolong perbaiki Pipa Besiku (+1 Ketahanan Pipa)!\"", "🔧 \"Please weld my Iron Pipe (+1 Pipe Durability)!\""), "action": "mr_repair_pipe" },
							{ "label": L("☕ \"Semuanya aman kok—tetap waspada ya, Rina (+6% Waras)!\"", "☕ \"All good—stay safe out there, Rina (+6% Sanity)!\""), "action": "mr_chat_only" }
						]
					}
				}
			}

		"radio_comms":
			var ch_b: String = L("Pos Evakuasi", "Evac Relay") if current_chapter >= 2 else L("Saluran Apartemen", "City Relay")
			return {
				"tree_id": "radio_comms",
				"npc_id": "hazmat",
				"speaker": "📻 %s" % ch_b,
				"nodes": {
					"start": {
						"text": L("Frekuensi terkunci! Di balik desis statis terdengar siaran militer serta suara samar penyintas lain meminta respons. Apa langkahmu lewat Radio?", "Frequency locked! Through the static you hear a military band and faint survivor chatter awaiting response. How do you respond?"),
						"choices": [
							{ "label": L("🎙️ \"Balas panggilan penyintas & kuatkan mental (+8% Waras, -4% Barikade karena suara)\"", "🎙️ \"Answer the survivor SOS call (+8% Sanity, -4% noise risk)\""), "action": "rc_sos_broadcast" },
							{ "label": L("🎧 \"Sadap saluran militer secara senyap (Info Item Kunci + Aman)\"", "🎧 \"Listen silently to military dispatch (Key Item Intel + Safe)\""), "action": "rc_decode_military" },
							{ "label": L("📦 \"Lacak koordinat peti darurat terdekat (+Suplai Acak Ringan)\"", "📦 \"Track nearby emergency cache signal (+Small Random Supply)\""), "action": "rc_scan_cache" }
						]
					}
				}
			}

		"char_tactic_chat":
			var c_prof := get_character_profile(selected_character)
			return {
				"tree_id": "char_tactic_chat",
				"npc_id": "neighbor",
				"speaker": "%s (%s)" % [player_name, str(c_prof.get("role", L("Penyintas", "Survivor")))],
				"nodes": {
					"start": {
						"text": get_survivor_speech_line() + L("\n\nApa fokus taktis kita selanjutnya?", "\n\nWhat should our next tactical focus be?"),
						"choices": [
							{ "label": L("🧭 \"Evaluasi rute keluar terdekat di Chapter ini!\"", "🧭 \"Evaluate the nearest escape route for this Chapter!\""), "action": "ct_routes" },
							{ "label": L("🧘 \"Tarik napas & tenangkan pikiran (%s)\"", "🧘 \"Catch your breath & steady nerves (%s)\"") % (L("+5% Waras", "+5% Sanity") if not char_chat_used_today else L("Sudah hari ini", "Done today")), "action": "ct_breathe" },
							{ "label": L("🛡️ \"Cek titik terlemah shelter & persiapan malam.\"", "🛡️ \"Check shelter weak spots & tonight's readiness.\""), "action": "ct_status" }
						]
					}
				}
			}
		_:
			return _build_vn_tree_raw("night_boss_siege")

func resolve_vn_action(action_id: String) -> String:
	var outcome := ""
	var nb_n := get_neighbor_402_name()
	match action_id:
		# --- DAYTIME ROOM 402 (SISKA/DANI + TAHAP RUTE TEROWONGAN) ---
		"r402_escape_tunnel":
			var c2 := get_slot_code("402")
			var c3 := get_slot_code("403")
			var esc_story := L("Dengan Peta Saluran Bawah Tanah dari %s dan Pemotong Rantai Baja dari %s, kalian berdua menyelinap turun dan memutus gembok pintu drainase! Saat fajar menyingsing, kamu dan %s berhasil keluar menembus perbatasan kota yang dikarantina dalam keadaan selamat!", "Using %s's Route Map and the Steel Bolt Cutter from %s, both of you slipped out and cut the drainage lock! At dawn, you and %s crossed the quarantine perimeter safely!") % [nb_n, c3, nb_n]
			if current_chapter == 4:
				esc_story = L("Dengan Peta Jalur Atap dari %s dan Pemotong Rantai dari %s, kalian berdua membuka pintu tangga darurat sisi belakang menara dan turun menyusuri sisi luar gedung! Saat fajar menyingsing, kamu dan %s berhasil keluar menembus batas kota!", "Using %s's Rooftop Escape Map and the Bolt Cutter from %s, both of you unchained the exterior fire escape by the radio tower and descended out of the block safely with %s!") % [nb_n, c3, nb_n]
			elif current_chapter >= 5:
				esc_story = L("Dengan Peta Perimeter dari %s dan Pemotong Rantai dari %s, kalian berdua menyelinap ke pagar belakang dan memutus rantai kawat berduri! Saat fajar menyingsing, kamu dan %s berhasil keluar dari zona karantina dalam keadaan selamat!", "Using %s's Perimeter Map and the Bolt Cutter from %s, both of you slipped to the rear fence and cut the barbed-wire padlock! At dawn, you and %s escaped the quarantine zone safely!") % [nb_n, c3, nb_n]
			trigger_victory_state(
				L("LOLOS BERSAMA %s LEWAT JALUR RAHASIA! (DAY %d)", "SECRET ROUTE ESCAPE WITH %s! (DAY %d)") % [nb_n.to_upper(), day],
				esc_story,
				"tunnel",
				L("ENDING 3/5 • PELARIAN JALUR RAHASIA PENYINTAS", "ENDING 3/5 • SECRET SURVIVOR ESCAPE"),
				"%s [color=#4ade80]✓ %s[/color]   ➔   %s [color=#4ade80]✓ %s[/color]   ➔   %s [color=#4ade80]✓ %s[/color]" % [
					ico("cutter", 18), L("Peta Keluar (%s)", "Escape Map (%s)") % c2,
					ico("toolkit", 18), L("Pemotong Rantai (%s)", "Bolt Cutter (%s)") % c3,
					ico("food", 18), L("Pelarian Bersama %s", "Escaped with %s") % nb_n
				]
			)
			return L("Kalian berdua berhasil memotong rantai jalur rahasia dan melarikan diri keluar kota!", "You both cut the secret route chains and escaped the quarantined city!")
		"r405_extract_vaccine":
			var c1 := get_slot_code("401")
			var c5 := get_slot_code("405")
			trigger_victory_state(
				L("EKSTRAKSI SAMPEL VAKSIN HAZMAT! (DAY %d)", "HAZMAT VACCINE EXTRACTION! (DAY %d)") % day,
				L("Komandan Hazmat di %s langsung mengamankan Koper Sampel Vaksin yang kamu temukan dan mengawalmu menuju kendaraan lapis baja APC! Berkat keberanianmu membuka akses %s, sampel antivirus berhasil diselamatkan dan kamu dievakuasi ke zona aman!", "Hazmat Commander at %s immediately secured the Vaccine Case you retrieved and escorted you to the armored APC! Thanks to unsealing %s, the antivirus sample survived and you reached the safe zone!") % [c5, c5],
				"hazmat",
				L("ENDING 2/5 • EKSTRAKSI MEDIS HAZMAT", "ENDING 2/5 • HAZMAT MEDICAL EXTRACTION"),
				"%s [color=#4ade80]✓ %s[/color]   ➔   %s [color=#4ade80]✓ %s[/color]   ➔   %s [color=#4ade80]✓ %s[/color]" % [
					ico("keycard", 18), L("Kartu Akses %s (%s)", "Keycard %s (%s)") % [c5, c1],
					ico("vaccine", 18), L("Sampel Vaksin (%s)", "Vaccine Case (%s)") % c5,
					ico("medkit", 18), L("Pengawalan APC Hazmat", "Hazmat APC Escort")
				]
			)
			return L("Regu Hazmat mengawalmu masuk ke kendaraan lapis baja bersama sampel vaksin!", "Hazmat squad escorted you into the armored APC alongside the vaccine sample!")
		"r402_give_water":
			var c2_a := get_slot_code("402")
			var c3_a := get_slot_code("403")
			var map_nm_a_id := "Peta Jalur Atap" if current_chapter == 4 else ("Peta Perimeter" if current_chapter >= 5 else "Peta Terowongan")
			var map_nm_a_en := "Rooftop Escape Map" if current_chapter == 4 else ("Perimeter Map" if current_chapter >= 5 else "Tunnel Map")
			var map_nm_a := map_nm_a_en if language == "en" else map_nm_a_id
			quest_flags["siska_trust"] = int(quest_flags.get("siska_trust", 0)) + 1
			var map_bonus := ""
			var map_bonus_id := ""
			var map_bonus_en := ""
			if not bool(quest_flags.get("has_sewer_map", false)):
				quest_flags["has_sewer_map"] = true
				record_item_change("%s %s" % [ico("cutter"), map_nm_a])
				map_bonus_id = " %s juga menyerahkan 🗺️ %s (Cari Pemotong Rantai di %s!)." % [nb_n, map_nm_a_id.to_upper(), c3_a]
				map_bonus_en = " %s also handed over the 🗺️ %s (Find Bolt Cutter at %s!)." % [nb_n, map_nm_a_en.to_upper(), c3_a]
				map_bonus = map_bonus_en if language == "en" else map_bonus_id
			if inventory["water"] > 0:
				inventory["water"] -= 1
				inventory["food"] += 2
				inventory["rat_poison"] += 1
				record_item_change(L("%s Air -1", "%s Water -1") % ico("water"))
				record_item_change(L("%s Sup +2", "%s Soup +2") % ico("food"))
				record_item_change(L("%s Racun +1", "%s Poison +1") % ico("poison"))
				_set_custom_diary_bi(
					"Kamu berbagi 1 Botol Air dengan %s di %s, menerima 2 Kaleng Sup & 1 Racun Tikus." % [nb_n, c2_a] + map_bonus_id,
					"You shared 1 Water Bottle with %s at %s, receiving 2 Canned Soups & 1 Rat Poison." % [nb_n, c2_a] + map_bonus_en
				)
				outcome = L("%s menerima airmu dan menyerahkan +2 Kaleng Sup & +1 Racun Tikus!", "%s accepted your water and handed over +2 Canned Soups & +1 Rat Poison!") % nb_n + map_bonus
			else:
				inventory["food"] += 1
				record_item_change(L("%s Sup +1", "%s Soup +1") % ico("food"))
				_set_custom_diary_bi(
					"Air minummu habis, namun %s tetap memberimu 1 Kaleng Sup." % nb_n + map_bonus_id,
					"Your water was out, yet %s still gave you 1 Canned Soup." % nb_n + map_bonus_en
				)
				outcome = L("Ternyata airmu habis, tetapi %s tetap memberimu +1 Kaleng Sup.", "You were out of water, yet %s still spared +1 Canned Soup.") % nb_n + map_bonus
		"r402_give_food":
			var c2_b := get_slot_code("402")
			var c3_b := get_slot_code("403")
			var map_nm_b_id := "Peta Jalur Atap" if current_chapter == 4 else ("Peta Perimeter" if current_chapter >= 5 else "Peta Terowongan")
			var map_nm_b_en := "Rooftop Escape Map" if current_chapter == 4 else ("Perimeter Map" if current_chapter >= 5 else "Tunnel Map")
			var map_nm_b := map_nm_b_en if language == "en" else map_nm_b_id
			quest_flags["siska_trust"] = int(quest_flags.get("siska_trust", 0)) + 1
			var map_bonus := ""
			var map_bonus_id := ""
			var map_bonus_en := ""
			if not bool(quest_flags.get("has_sewer_map", false)):
				quest_flags["has_sewer_map"] = true
				record_item_change("%s %s" % [ico("cutter"), map_nm_b])
				map_bonus_id = " %s juga menyerahkan 🗺️ %s (Cari Pemotong Rantai di %s!)." % [nb_n, map_nm_b_id.to_upper(), c3_b]
				map_bonus_en = " %s also handed over the 🗺️ %s (Find Bolt Cutter at %s!)." % [nb_n, map_nm_b_en.to_upper(), c3_b]
				map_bonus = map_bonus_en if language == "en" else map_bonus_id
			if inventory["food"] > 0:
				inventory["food"] -= 1
				inventory["water"] += 2
				inventory["rat_poison"] += 1
				record_item_change(L("%s Sup -1", "%s Soup -1") % ico("food"))
				record_item_change(L("%s Air +2", "%s Water +2") % ico("water"))
				record_item_change(L("%s Racun +1", "%s Poison +1") % ico("poison"))
				_set_custom_diary_bi(
					"Kamu memberikan 1 Kaleng Sup kepada %s di %s dan mendapatkan 2 Botol Air & 1 Racun Tikus." % [nb_n, c2_b] + map_bonus_id,
					"You gave 1 Canned Soup to %s at %s and got 2 Water Bottles & 1 Rat Poison." % [nb_n, c2_b] + map_bonus_en
				)
				outcome = L("%s menerima sup hangatmu dan menyerahkan +2 Botol Air & +1 Racun Tikus!", "%s took your warm soup and gave you +2 Water Bottles & +1 Rat Poison!") % nb_n + map_bonus
			else:
				inventory["water"] += 1
				record_item_change(L("%s Air +1", "%s Water +1") % ico("water"))
				_set_custom_diary_bi(
					"Stok supmu kosong, tetapi %s tetap membagi 1 Botol Air untukmu." % nb_n + map_bonus_id,
					"Your soup was gone, yet %s still shared 1 Water Bottle." % nb_n + map_bonus_en
				)
				outcome = L("Stok supmu kosong, namun %s tetap memberimu +1 Botol Air bersih.", "You had no soup left, yet %s still spared +1 Clean Water Bottle.") % nb_n + map_bonus
		"r402_heal_tool":
			var c2_c := get_slot_code("402")
			var map_nm_c_id := "Peta Jalur Atap" if current_chapter == 4 else ("Peta Perimeter" if current_chapter >= 5 else "Peta Terowongan")
			var map_nm_c_en := "Rooftop Escape Map" if current_chapter == 4 else ("Perimeter Map" if current_chapter >= 5 else "Tunnel Map")
			var map_nm_c := map_nm_c_en if language == "en" else map_nm_c_id
			health = clampi(health + 40, 0, 100)
			inventory["toolkit"] += 1
			is_injured = false
			var map_bonus := ""
			var map_bonus_id := ""
			var map_bonus_en := ""
			if not bool(quest_flags.get("has_sewer_map", false)):
				quest_flags["has_sewer_map"] = true
				record_item_change("%s %s" % [ico("cutter"), map_nm_c])
				map_bonus_id = " %s juga mempercayakan 🗺️ %s kepadamu!" % [nb_n, map_nm_c_id.to_upper()]
				map_bonus_en = " %s also entrusted the 🗺️ %s to you!" % [nb_n, map_nm_c_en.to_upper()]
				map_bonus = map_bonus_en if language == "en" else map_bonus_id
			record_item_change(L("%s Luka Sembuh", "%s Wounds Healed") % ico("medkit"))
			record_item_change(L("%s Perkakas +1", "%s Toolkit +1") % ico("toolkit"))
			_set_custom_diary_bi(
				"Di %s, %s mengobati lukamu dan meminjamkan 1 Kotak Perkakas." % [c2_c, nb_n] + map_bonus_id,
				"At %s, %s treated your wounds and lent you 1 Toolkit." % [c2_c, nb_n] + map_bonus_en
			)
			outcome = L("%s membalut lukamu hingga pulih dan menyerahkan +1 Kotak Perkakas!", "%s bandaged your wounds and handed over +1 Toolkit!") % nb_n + map_bonus
		"r402_poison":
			var c2_d := get_slot_code("402")
			inventory["rat_poison"] += 2
			record_item_change(L("%s Racun +2", "%s Poison +2") % ico("poison"))
			_set_custom_diary_bi(
				"%s membekalimu dengan 2 botol Racun Tikus dari %s untuk membasmi hama." % [nb_n, c2_d],
				"%s gave you 2 Rat Poison bottles from %s to handle pests." % [nb_n, c2_d]
			)
			outcome = L("%s memberikan 2 botol Racun Tikus agar penyimpananmu aman dari hama!", "%s handed you 2 Rat Poison bottles to protect your supplies!") % nb_n
		"r402_calm":
			var c2_e := get_slot_code("402")
			sanity = clampi(sanity + 25, 0, 100)
			_refresh_status_flags()
			_set_custom_diary_bi(
				"Kamu berbincang hangat dengan %s di %s hingga perasaan cemasmu menghilang." % [nb_n, c2_e],
				"You shared a reassuring talk with %s at %s until your anxiety faded." % [nb_n, c2_e]
			)
			outcome = L("Percakapan hangat dengan %s membuat pikiranmu kembali tenang dan fokus.", "Talking with %s left your mind clear and steady.") % nb_n

		# --- DAYTIME ROOM 405 (HAZMAT POS) ---
		"r405_radio_or_med":
			var c5_r := get_slot_code("405")
			var hm_r_id := get_slot_name_lang("home", "id")
			var hm_r_en := get_slot_name_lang("home", "en")
			var hm_r := get_home_name()
			if not inventory.get("has_radio", false):
				inventory["has_radio"] = true
				record_item_change("%s Radio +1" % ico("radio"))
				_set_custom_diary_bi(
					"Petugas Hazmat di %s menyerahkan 1 unit Radio Darurat utuh! Radio tersebut kini siap dipakai di %s." % [c5_r, hm_r_id],
					"The Hazmat Officer at %s handed over an intact Emergency Radio! It is now ready at %s." % [c5_r, hm_r_en]
				)
				outcome = L("Kamu menerima 1 unit Radio Darurat utuh! (Radio kini terpasang di meja %s)", "Received 1 working Emergency Radio! (Now placed on %s's desk)") % hm_r
			else:
				inventory["medkit"] += 1
				inventory["toolkit"] += 1
				record_item_change(L("%s P3K +1", "%s Medkit +1") % ico("medkit"))
				record_item_change(L("%s Perkakas +1", "%s Toolkit +1") % ico("toolkit"))
				_set_custom_diary_bi(
					"Petugas Hazmat di %s membekalimu dengan 1 Kotak P3K dan 1 Perkakas tambahan." % c5_r,
					"The Hazmat Officer at %s supplied you with +1 Medkit and +1 extra Toolkit." % c5_r
				)
				outcome = L("Petugas Hazmat menyerahkan 1 Kotak P3K dan 1 Kotak Perkakas!", "Hazmat Officer handed over 1 Medkit and 1 Toolkit!")
		"r405_repair_pipe":
			var c5_p := get_slot_code("405")
			inventory["weapon"] = true
			weapon_durability = max_weapon_durability
			barricade = clampi(barricade + 15, 0, 100)
			record_item_change(L("%s Pipa %d/%d", "%s Pipe %d/%d") % [ico("pipe"), weapon_durability, max_weapon_durability])
			_set_custom_diary_bi(
				"Petugas Hazmat di %s mengelas Pipa Besimu hingga kembali utuh (%d/%d) dan memberi baut penguat tambahan." % [c5_p, weapon_durability, max_weapon_durability],
				"The Hazmat Officer at %s welded your Iron Pipe back to %d/%d and added reinforcement bolts." % [c5_p, weapon_durability, max_weapon_durability]
			)
			outcome = L("Pipa Besimu selesai dilas kembali utuh (Ketahanan %d/%d) plus baut penguat barikade!", "Iron Pipe welded back to %d/%d durability plus extra barricade bolts!") % [weapon_durability, max_weapon_durability]
		"r405_supply":
			var c5_s := get_slot_code("405")
			inventory["food"] += 1
			inventory["water"] += 1
			inventory["rat_poison"] += 1
			record_item_change(L("%s Sup +1", "%s Soup +1") % ico("food"))
			record_item_change(L("%s Air +1", "%s Water +1") % ico("water"))
			record_item_change(L("%s Racun +1", "%s Poison +1") % ico("poison"))
			_set_custom_diary_bi(
				"Dari pos Hazmat di %s, kamu membawa pulang paket berisi makanan, air bersih, dan racun hama." % c5_s,
				"From Hazmat Post %s, you brought back food, clean water, and rat poison." % c5_s
			)
			outcome = L("Kamu menerima paket darurat: +1 Kaleng Sup, +1 Botol Air, dan +1 Racun Tikus!", "Received emergency crate: +1 Canned Soup, +1 Water Bottle, and +1 Rat Poison!")

		# --- DAYTIME ROOM BANDIT ---
		"day_bandit_give_food":
			var db_next_id := "kamar sebelah" if current_chapter == 1 else "sektor sebelah"
			var db_next_en := "next door" if current_chapter == 1 else "the adjacent sector"
			var db_ent_id := "pintu" if current_chapter == 1 else "akses masuk"
			var db_ent_en := "door" if current_chapter == 1 else "entrance"
			if inventory["food"] > 0:
				inventory["food"] -= 1
				inventory["medkit"] += 1
				inventory["toolkit"] += 1
				record_item_change(L("%s Sup -1", "%s Soup -1") % ico("food"))
				record_item_change(L("%s P3K +1", "%s Medkit +1") % ico("medkit"))
				record_item_change(L("%s Perkakas +1", "%s Toolkit +1") % ico("toolkit"))
				_set_custom_diary_bi(
					"Kamu bernegosiasi dengan penjarah di %s, menukar 1 Kaleng Sup dengan Kotak P3K dan Perkakas tanpa pertumpahan darah." % db_next_id,
					"You negotiated peacefully at %s, trading 1 Canned Soup for a Medkit and Toolkit." % db_next_en
				)
				outcome = L("Penjarah itu menerima 1 Kaleng Sup lalu menyerahkan +1 Kotak P3K dan +1 Perkakas sesuai janji!", "The looter took 1 Soup and handed over +1 Medkit and +1 Toolkit as promised!")
			else:
				inventory["toolkit"] += 1
				record_item_change(L("%s Perkakas +1", "%s Toolkit +1") % ico("toolkit"))
				_set_custom_diary_bi(
					"Karena supmu kosong, kamu segera menyambar 1 Perkakas di dekat %s lalu lari kembali ke %s." % [db_ent_id, get_slot_name_lang("home", "id")],
					"Out of soup, you snatched 1 Toolkit by the %s and dashed back into %s." % [db_ent_en, get_slot_name_lang("home", "en")]
				)
				outcome = L("Supmu habis! Kamu menyambar +1 Perkakas di lantai lalu segera mengamankan diri di %s!", "Out of soup! You grabbed +1 Toolkit off the floor and bolted back to %s!") % get_home_name()
		"day_bandit_give_water":
			var db_next_w_id := "kamar sebelah" if current_chapter == 1 else "sektor sebelah"
			var db_next_w_en := "next door" if current_chapter == 1 else "the adjacent sector"
			var db_ent_w_id := "pintu" if current_chapter == 1 else "akses masuk"
			var db_ent_w_en := "door" if current_chapter == 1 else "entrance"
			if inventory["water"] > 0:
				inventory["water"] -= 1
				inventory["medkit"] += 1
				inventory["toolkit"] += 1
				record_item_change(L("%s Air -1", "%s Water -1") % ico("water"))
				record_item_change(L("%s P3K +1", "%s Medkit +1") % ico("medkit"))
				record_item_change(L("%s Perkakas +1", "%s Toolkit +1") % ico("toolkit"))
				_set_custom_diary_bi(
					"Kamu menukar 1 Botol Air dengan penjarah di %s dan memperoleh Kotak P3K serta Perkakas." % db_next_w_id,
					"You traded 1 Water Bottle at %s for a Medkit and Toolkit." % db_next_w_en
				)
				outcome = L("Penjarah itu menenggak 1 Botol Airmu lalu melempar +1 Kotak P3K dan +1 Perkakas kepadamu!", "The looter gulped your Water and tossed over +1 Medkit and +1 Toolkit!")
			else:
				inventory["toolkit"] += 1
				record_item_change(L("%s Perkakas +1", "%s Toolkit +1") % ico("toolkit"))
				_set_custom_diary_bi(
					"Karena airmu habis, kamu menyambar 1 Perkakas di dekat %s lalu lari kembali ke %s." % [db_ent_w_id, get_slot_name_lang("home", "id")],
					"Out of water, you snatched 1 Toolkit by the %s and fled back to %s." % [db_ent_w_en, get_slot_name_lang("home", "en")]
				)
				outcome = L("Airmu habis! Kamu menyambar +1 Perkakas lalu bergegas kembali ke %s!", "Out of water! You snatched +1 Toolkit and rushed back to %s!") % get_home_name()
		"day_bandit_fight":
			var db_next_f_id := "kamar tetangga" if current_chapter == 1 else "sektor sebelah"
			var db_next_f_en := "next door" if current_chapter == 1 else "the adjacent sector"
			if use_weapon_on_loot and inventory["weapon"]:
				var wear := _consume_weapon_durability()
				inventory["food"] += 1
				inventory["water"] += 1
				run_stats["enemies_defeated"] = int(run_stats.get("enemies_defeated", 0)) + 1
				record_item_change(L("%s Sup +1", "%s Soup +1") % ico("food"))
				record_item_change(L("%s Air +1", "%s Water +1") % ico("water"))
				_set_custom_diary_bi(
					"Kamu menghantam penjarah di %s dengan Pipa Besi hingga ia kabur meninggalkan ransel makanan dan minumannya!" % db_next_f_id,
					"You struck the looter at %s with your Iron Pipe, driving him off and claiming his food & water pack!" % db_next_f_en
				)
				outcome = L("Pukulan Pipa Besimu membuatnya lari terbirit-birit! Kamu mendapatkan +1 Sup dan +1 Air!%s", "Your Iron Pipe sent him running! Gained +1 Soup and +1 Water!%s") % wear
			else:
				var dmg_b := apply_combat_damage(22)
				health = clampi(health - dmg_b, 0, 100)
				is_injured = true
				record_item_change(L("%s Terluka", "%s Injured") % ico("medkit"))
				_set_custom_diary_bi(
					"Kamu nekat menantang penjarah tanpa membawa Pipa Besi! Bahumu terluka terkena pukulan sebelum kamu berhasil kabur.",
					"You confronted the looter empty-handed! You took a brutal hit before retreating."
				)
				outcome = L("Kamu tidak membawa senjata! Penjarah itu melukaimu (-%d%% HP) sebelum kamu berhasil lari kembali ke %s!", "Unarmed! The looter wounded you (-%d%% HP) before you scrambled back to %s!") % [dmg_b, get_home_name()]
				_check_immediate_death(L("Kamu tewas akibat luka parah setelah bertarung tangan kosong melawan penjarah.", "You perished from heavy injuries after fighting an armed looter barehanded."))
		"day_bandit_grab_run":
			var db_next_g_id := "kamar sebelah" if current_chapter == 1 else "sektor sebelah"
			var db_next_g_en := "neighboring room" if current_chapter == 1 else "adjacent sector"
			inventory["toolkit"] += 1
			record_item_change(L("%s Perkakas +1", "%s Toolkit +1") % ico("toolkit"))
			_set_custom_diary_bi(
				"Dengan gerak cepat kamu menyambar kotak perkakas di %s lalu mengamankan diri kembali di %s." % [db_next_g_id, get_slot_name_lang("home", "id")],
				"Moving fast, you snatched a toolkit from the %s and bolted back inside %s." % [db_next_g_en, get_slot_name_lang("home", "en")]
			)
			outcome = L("Kamu berhasil menyambar +1 Kotak Perkakas dan kembali ke %s dengan selamat!", "Snatched +1 Toolkit and escaped safely back to %s!") % get_home_name()
		"day_bandit_retreat":
			var db_next_r_id := "kamar sebelah" if current_chapter == 1 else "sektor sebelah"
			var db_next_r_en := "next door" if current_chapter == 1 else "the adjacent spot"
			_set_custom_diary_bi(
				"Kamu memilih mundur dari %s untuk menghindari pertikaian yang bisa memancing zombie." % db_next_r_id,
				"You backed away quietly from %s to avoid noise that would attract infected." % db_next_r_en
			)
			outcome = L("Kamu mundur perlahan dan menutup akses lokasi tersebut dari luar.", "You backed off calmly and closed the access from outside.")

		# --- NIGHT: HAZMAT SUPPLY ---
		"nh_supply_take":
			inventory["food"] += 1
			inventory["water"] += 1
			inventory["rat_poison"] += 1
			record_item_change(L("%s Sup +1", "%s Soup +1") % ico("food"))
			record_item_change(L("%s Air +1", "%s Water +1") % ico("water"))
			record_item_change(L("%s Racun +1", "%s Poison +1") % ico("poison"))
			outcome = L("Petugas Hazmat menyerahkan paket berisi +1 Sup, +1 Air, dan +1 Racun Tikus!", "Hazmat Officer handed over +1 Soup, +1 Water, and +1 Rat Poison!")
		"nh_supply_trade_food":
			if inventory["food"] > 0:
				inventory["food"] -= 1
				inventory["medkit"] += 1
				inventory["toolkit"] += 1
				record_item_change(L("%s Sup -1", "%s Soup -1") % ico("food"))
				record_item_change(L("%s P3K +1", "%s Medkit +1") % ico("medkit"))
				record_item_change(L("%s Perkakas +1", "%s Toolkit +1") % ico("toolkit"))
				outcome = L("Kamu menyumbang 1 Sup dan menerima +1 Kotak P3K serta +1 Perkakas!", "You donated 1 Soup and received +1 Medkit and +1 Toolkit!")
			else:
				inventory["water"] += 1
				record_item_change(L("%s Air +1", "%s Water +1") % ico("water"))
				outcome = L("Supmu habis, jadi petugas memberimu +1 Botol Air darurat.", "Out of soup, so the officer spared +1 emergency Water Bottle.")
		"nh_supply_trade_water":
			if inventory["water"] > 0:
				inventory["water"] -= 1
				inventory["medkit"] += 1
				inventory["toolkit"] += 1
				record_item_change(L("%s Air -1", "%s Water -1") % ico("water"))
				record_item_change(L("%s P3K +1", "%s Medkit +1") % ico("medkit"))
				record_item_change(L("%s Perkakas +1", "%s Toolkit +1") % ico("toolkit"))
				outcome = L("Kamu menyumbang 1 Air dan menerima +1 Kotak P3K serta +1 Perkakas!", "You donated 1 Water and received +1 Medkit and +1 Toolkit!")
			else:
				inventory["food"] += 1
				record_item_change(L("%s Sup +1", "%s Soup +1") % ico("food"))
				outcome = L("Airmu habis, jadi petugas memberimu +1 Kaleng Sup darurat.", "Out of water, so the officer spared +1 emergency Canned Soup.")
		"nh_supply_calm":
			sanity = clampi(sanity + 25, 0, 100)
			_refresh_status_flags()
			outcome = L("Kabar patroli tersebut membuat pikiranmu jauh lebih tenang malam ini.", "Hearing about the patrol eased your mind tonight.")

		# --- NIGHT: SISKA/DANI BARTER (FAIR FOOD OR WATER) ---
		"ns_give_food":
			if inventory["food"] > 0:
				inventory["food"] -= 1
				record_item_change(L("%s Sup -1", "%s Soup -1") % ico("food"))
				if not inventory.get("has_radio", false):
					inventory["has_radio"] = true
					record_item_change("%s Radio +1" % ico("radio"))
					outcome = L("%s menerima 1 Kaleng Sup dan menyerahkan 1 unit Radio Darurat utuh kepadamu!", "%s accepted 1 Canned Soup and handed over 1 working Emergency Radio!") % nb_n
				else:
					inventory["medkit"] += 1
					inventory["rat_poison"] += 1
					record_item_change(L("%s P3K +1", "%s Medkit +1") % ico("medkit"))
					record_item_change(L("%s Racun +1", "%s Poison +1") % ico("poison"))
					outcome = L("%s menerima 1 Kaleng Sup dan menyerahkan +1 P3K serta +1 Racun Tikus!", "%s accepted 1 Soup and gave you +1 Medkit and +1 Rat Poison!") % nb_n
			else:
				outcome = L("Ternyata stok Supmu kosong, namun %s memahami keadaanmu.", "Your soup stock was empty, though %s understood completely.") % nb_n
		"ns_give_water":
			if inventory["water"] > 0:
				inventory["water"] -= 1
				record_item_change(L("%s Air -1", "%s Water -1") % ico("water"))
				if not inventory.get("has_radio", false):
					inventory["has_radio"] = true
					record_item_change("%s Radio +1" % ico("radio"))
					outcome = L("%s menerima 1 Botol Air dan menyerahkan 1 unit Radio Darurat utuh kepadamu!", "%s accepted 1 Water Bottle and handed over 1 working Emergency Radio!") % nb_n
				else:
					inventory["medkit"] += 1
					inventory["rat_poison"] += 1
					record_item_change(L("%s P3K +1", "%s Medkit +1") % ico("medkit"))
					record_item_change(L("%s Racun +1", "%s Poison +1") % ico("poison"))
					outcome = L("%s menerima 1 Botol Air dan menyerahkan +1 P3K serta +1 Racun Tikus!", "%s accepted 1 Water and gave you +1 Medkit and +1 Rat Poison!") % nb_n
			else:
				outcome = L("Ternyata stok Airmu kosong, namun %s memahami keadaanmu.", "Your water stock was empty, though %s understood completely.") % nb_n
		"ns_calm":
			sanity = clampi(sanity + 25, 0, 100)
			_refresh_status_flags()
			var lock_act: String = L("merapatkan tenda masing-masing", "securing your shelters") if current_chapter == 4 else L("mengunci akses masing-masing", "bolting your entries")
			outcome = L("Kalian saling menguatkan diri sebelum kembali %s.", "You reassured each other before %s for the night.") % lock_act
		"ns_close":
			var close_w: String = L("menutup ritsleting Tenda Shelter Atap", "zipped the Rooftop Tent shut") if current_chapter == 4 else (L("mengunci palka besi %s", "bolted %s's iron hatch") % get_home_name() if current_chapter == 3 else L("mengunci kembali akses %s", "shut and bolted %s") % get_home_name())
			outcome = L("Kamu %s dengan cepat.", "You %s quickly.") % close_w

		# --- NIGHT: BANDIT RAID (FAIR FOOD OR WATER) ---
		"nb_fight":
			if inventory["weapon"]:
				var wear := _consume_weapon_durability()
				inventory["food"] += 1
				inventory["rat_poison"] += 1
				run_stats["enemies_defeated"] = int(run_stats.get("enemies_defeated", 0)) + 1
				record_item_change(L("%s Sup +1", "%s Soup +1") % ico("food"))
				record_item_change(L("%s Racun +1", "%s Poison +1") % ico("poison"))
				outcome = L("Kamu menghantam Bandit itu dengan Pipa Besi hingga kabur dan menjatuhkan +1 Sup & +1 Racun!%s", "You smashed the Raider back with your Iron Pipe—he dropped +1 Soup & +1 Poison and fled!%s") % wear
			else:
				var dmg_nb := apply_combat_damage(25)
				health = clampi(health - dmg_nb, 0, 100)
				is_injured = true
				record_item_change(L("%s Terluka", "%s Injured") % ico("medkit"))
				var seal_nb: String = L("merapatkan terpal tenda!", "zipped the tent shut!") if current_chapter == 4 else L("mengunci pertahanan!", "slammed the barrier shut!")
				outcome = L("Pipa Besimu patah! Bandit itu melukaimu (-%d%% HP) sebelum kamu berhasil %s", "No intact pipe! The Raider wounded you (-%d%% HP) before you %s") % [dmg_nb, seal_nb]
		"nb_give_food":
			if inventory["food"] > 0:
				inventory["food"] -= 1
				record_item_change(L("%s Sup -1", "%s Soup -1") % ico("food"))
				outcome = L("Bandit itu menyambar 1 Kaleng Sup darimu lalu segera menjauh ke kegelapan.", "The Raider grabbed 1 Canned Soup and vanished into the dark.")
			else:
				var dmg_nf := apply_combat_damage(18)
				health = clampi(health - dmg_nf, 0, 100)
				is_injured = true
				record_item_change(L("%s Terluka", "%s Injured") % ico("medkit"))
				var bash_nf: String = L("menerjang penyanggamu", "bashed your shelter frame") if current_chapter == 4 else L("memukul pengamanmu", "bashed the barrier into you")
				outcome = L("Supmu habis! Bandit itu marah dan %s hingga melukaimu (-%d%% HP)!", "Out of soup! Enraged, the Raider %s (-%d%% HP)!") % [bash_nf, dmg_nf]
		"nb_give_water":
			if inventory["water"] > 0:
				inventory["water"] -= 1
				record_item_change(L("%s Air -1", "%s Water -1") % ico("water"))
				outcome = L("Bandit itu menyambar 1 Botol Air darimu lalu bergegas pergi menjauh.", "The Raider grabbed 1 Water Bottle and hurried away.")
			else:
				var dmg_nw := apply_combat_damage(18)
				health = clampi(health - dmg_nw, 0, 100)
				is_injured = true
				record_item_change(L("%s Terluka", "%s Injured") % ico("medkit"))
				var bash_nw: String = L("menerjang penyanggamu", "bashed your shelter frame") if current_chapter == 4 else L("memukul pengamanmu", "bashed the barrier into you")
				outcome = L("Airmu habis! Bandit itu marah dan %s hingga melukaimu (-%d%% HP)!", "Out of water! Enraged, the Raider %s (-%d%% HP)!") % [bash_nw, dmg_nw]
		"nb_slam":
			var dmg_ns := apply_combat_damage(18)
			health = clampi(health - dmg_ns, 0, 100)
			is_injured = true
			record_item_change(L("%s Terluka", "%s Injured") % ico("medkit"))
			var slam_act: String = L("Kamu mendorongnya mundur & merapatkan tenda! Lenganmu sedikit tergores (-%d%% HP), tapi aman!", "You shoved him back and zipped the tent! Scuffed your arm (-%d%% HP), but locked him out!") if current_chapter == 4 else L("Kamu membanting pertahanan sekuat tenaga! Lenganmu sedikit tergores (-%d%% HP), tapi akses berhasil terkunci!", "You slammed the barrier shut with everything you had! Scuffed your arm (-%d%% HP), but locked him out!")
			outcome = slam_act % dmg_ns

		# --- NIGHT: HAZMAT MEDICAL SCAN ---
		"nscan_medical":
			if is_injured or health < 85:
				health = 100
				is_injured = false
				record_item_change(L("%s Sembuh Total", "%s Fully Healed") % ico("medkit"))
				outcome = L("Serum medis bekerja cepat—seluruh lukamu pulih sepenuhnya!", "The medical serum worked fast—all wounds completely healed!")
			else:
				inventory["medkit"] += 1
				inventory["water"] += 1
				record_item_change(L("%s P3K +1", "%s Medkit +1") % ico("medkit"))
				record_item_change(L("%s Air +1", "%s Water +1") % ico("water"))
				outcome = L("Dokter Hazmat menyerahkan +1 Kotak P3K dan +1 Botol Air bersih!", "Hazmat Medic handed you +1 Medkit and +1 Clean Water Bottle!")
		"nscan_intel_poison":
			sanity = clampi(sanity + 25, 0, 100)
			inventory["rat_poison"] += 1
			_refresh_status_flags()
			record_item_change(L("%s Racun +1", "%s Poison +1") % ico("poison"))
			var intel_s: String = L("jalur konvoi karantina", "quarantine convoy route") if current_chapter >= 5 else (L("jadwal sapuan suar atap", "rooftop flare sweep schedule") if current_chapter == 4 else (L("titik evakuasi sektor", "sector evacuation intel") if current_chapter >= 2 else L("helipad atap", "rooftop helipad intel")))
			outcome = L("Kamu mencatat %s dan menerima +1 botol Racun Tikus!", "You logged the %s and received +1 Rat Poison!") % intel_s

		# --- NIGHT: BLACK MARKET ---
		"nbm_pipe_food":
			if inventory["food"] > 0:
				inventory["food"] -= 1
				inventory["weapon"] = true
				weapon_durability = max_weapon_durability
				inventory["rat_poison"] += 2
				record_item_change(L("%s Sup -1", "%s Soup -1") % ico("food"))
				record_item_change(L("%s Pipa %d/%d", "%s Pipe %d/%d") % [ico("pipe"), weapon_durability, max_weapon_durability])
				record_item_change(L("%s Racun +2", "%s Poison +2") % ico("poison"))
				outcome = L("Transaksi sukses! Pipa Besimu kembali utuh (%d/%d) ditambah +2 Racun Tikus!", "Deal done! Iron Pipe welded to %d/%d durability plus +2 Rat Poison!") % [weapon_durability, max_weapon_durability]
			else:
				outcome = L("Stok Supmu kosong, penyelundup itu pun membatalkan barter dan pergi.", "Out of soup—the smuggler called off the deal and vanished.")
		"nbm_med_water":
			if inventory["water"] > 0:
				inventory["water"] -= 1
				inventory["medkit"] += 1
				inventory["toolkit"] += 1
				record_item_change(L("%s Air -1", "%s Water -1") % ico("water"))
				record_item_change(L("%s P3K +1", "%s Medkit +1") % ico("medkit"))
				record_item_change(L("%s Perkakas +1", "%s Toolkit +1") % ico("toolkit"))
				outcome = L("Transaksi sukses! Kamu menukar 1 Air dengan +1 P3K dan +1 Perkakas!", "Deal done! Swapped 1 Water for +1 Medkit and +1 Toolkit!")
			else:
				outcome = L("Stok Airmu kosong, penyelundup itu pun membatalkan barter dan pergi.", "Out of water—the smuggler called off the deal and left.")
		"nbm_med_food":
			if inventory["food"] > 0:
				inventory["food"] -= 1
				inventory["medkit"] += 1
				inventory["toolkit"] += 1
				record_item_change(L("%s Sup -1", "%s Soup -1") % ico("food"))
				record_item_change(L("%s P3K +1", "%s Medkit +1") % ico("medkit"))
				record_item_change(L("%s Perkakas +1", "%s Toolkit +1") % ico("toolkit"))
				outcome = L("Transaksi sukses! Kamu menukar 1 Sup dengan +1 P3K dan +1 Perkakas!", "Deal done! Swapped 1 Soup for +1 Medkit and +1 Toolkit!")
			else:
				outcome = L("Stok Supmu kosong, penyelundup itu pun membatalkan barter dan pergi.", "Out of soup—the smuggler called off the deal and left.")
		"nbm_close":
			var bmc_area: String = L("ke kegelapan tangga atap", "toward the dark roof stairs") if current_chapter == 4 else (L("ke terowongan pipa gelap", "into the dark pipe tunnel") if current_chapter == 3 else L("ke ujung lorong gelap", "down the dark sector passage"))
			outcome = L("Penyelundup itu mengangkat bahu lalu menghilang %s.", "The smuggler shrugged and disappeared %s.") % bmc_area

		# --- NIGHT: SISKA/DANI INTEL ---
		"nsi_water":
			inventory["water"] += 2
			record_item_change(L("%s Air +2", "%s Water +2") % ico("water"))
			var water_desc: String = L("Air bersih hasil penyulingan pipanya", "filtered underground water bottles") if current_chapter == 3 else L("Botol Air hujan hasil saringannya", "filtered rainwater bottles")
			outcome = L("%s menyerahkan +2 %s kepadamu!", "%s handed over +2 %s!") % [nb_n, water_desc]
		"nsi_trade_tool":
			if inventory["toolkit"] > 0:
				inventory["toolkit"] -= 1
				inventory["food"] += 2
				record_item_change(L("%s Perkakas -1", "%s Toolkit -1") % ico("toolkit"))
				record_item_change(L("%s Sup +2", "%s Soup +2") % ico("food"))
				outcome = L("Kamu meminjamkan 1 Perkakas dan %s memberikan +2 Kaleng Sup hangat!", "You lent 1 Toolkit and %s gave you +2 warm Canned Soups!") % nb_n
			else:
				inventory["water"] += 1
				record_item_change(L("%s Air +1", "%s Water +1") % ico("water"))
				outcome = L("Perkakasmu sedang habis, tapi %s tetap membagi +1 Botol Air untukmu.", "Your toolkits were out, yet %s still shared +1 Water Bottle.") % nb_n
		"nsi_intel_poison":
			sanity = clampi(sanity + 25, 0, 100)
			inventory["rat_poison"] += 1
			_refresh_status_flags()
			record_item_change(L("%s Racun +1", "%s Poison +1") % ico("poison"))
			outcome = L("Informasi kelemahan zombie membuatmu lebih tenang, ditambah +1 Racun Tikus dari %s!", "Zombie weakness intel steadied your nerves, plus +1 Rat Poison from %s!") % nb_n

		# --- NIGHT: HAZMAT COURIER (FAIR FOOD OR WATER) ---
		"nhc_give_water":
			if inventory["water"] > 0:
				inventory["water"] -= 1
				record_item_change(L("%s Air -1", "%s Water -1") % ico("water"))
				if not inventory.get("has_radio", false):
					inventory["has_radio"] = true
					record_item_change("%s Radio +1" % ico("radio"))
					outcome = L("Kurir itu sangat berterima kasih atas airmu dan menyerahkan 1 Radio Militer utuh!", "The courier thanked you deeply and handed over 1 intact Military Radio!")
				else:
					inventory["medkit"] += 1
					inventory["toolkit"] += 1
					record_item_change(L("%s P3K +1", "%s Medkit +1") % ico("medkit"))
					record_item_change(L("%s Perkakas +1", "%s Toolkit +1") % ico("toolkit"))
					outcome = L("Kurir itu pulih setelah minum dan meninggalkan +1 P3K serta +1 Perkakas!", "Revived by the drink, the courier left you +1 Medkit and +1 Toolkit!")
			else:
				barricade = clampi(barricade + 15, 0, 100)
				var brace_nh1: String = L("pengait penahan tenda (+15% Barikade).", "a shelter anchor latch (+15% Barikade).") if current_chapter == 4 else L("pengait baja pengaman (+15% Barikade).", "a steel latch (+15% Barricade).")
				outcome = L("Airmu habis, namun kurir itu tetap memasangkan %s", "Out of water, yet the courier still fitted %s") % brace_nh1
		"nhc_give_food":
			if inventory["food"] > 0:
				inventory["food"] -= 1
				record_item_change(L("%s Sup -1", "%s Soup -1") % ico("food"))
				if not inventory.get("has_radio", false):
					inventory["has_radio"] = true
					record_item_change("%s Radio +1" % ico("radio"))
					outcome = L("Kurir itu memakan supmu dengan lega dan menyerahkan 1 Radio Militer utuh!", "Relieved by the soup, the courier handed you 1 intact Military Radio!")
				else:
					inventory["medkit"] += 1
					inventory["water"] += 1
					record_item_change(L("%s P3K +1", "%s Medkit +1") % ico("medkit"))
					record_item_change(L("%s Air +1", "%s Water +1") % ico("water"))
					outcome = L("Kurir itu berterima kasih dan menyerahkan +1 P3K serta +1 Botol Air cadangannya!", "Grateful, the courier handed over +1 Medkit and +1 spare Water Bottle!")
			else:
				barricade = clampi(barricade + 15, 0, 100)
				var brace_nh2: String = L("pengait penahan tenda (+15% Barikade).", "a shelter anchor latch (+15% Barricade).") if current_chapter == 4 else L("pengait baja pengaman (+15% Barikade).", "a steel latch (+15% Barricade).")
				outcome = L("Supmu habis, namun kurir itu tetap memasangkan %s", "Out of soup, yet the courier still fitted %s") % brace_nh2
		"nhc_roof_barricade":
			sanity = clampi(sanity + 20, 0, 100)
			barricade = clampi(barricade + 15, 0, 100)
			_refresh_status_flags()
			var nh_next: String = L("ke pos pemantau berikutnya", "toward the next outpost") if current_chapter >= 4 else L("ke titik evakuasi", "toward the evac zone")
			var nh_fix: String = L("menguatkan rangka sheltermu", "anchored your shelter frame") if current_chapter == 4 else L("memasang pengait baja di aksesmu", "bolted a steel latch onto your entry")
			outcome = L("Kurir itu %s (+15%% Barikade) lalu melanjutkan perjalanan %s.", "The courier %s (+15%% Barricade) and headed %s.") % [nh_fix, nh_next]

		# --- NIGHT: REFUGEE TECH RINA (FAIR FOOD OR WATER) ---
		"nrt_give_water":
			if inventory["water"] > 0:
				inventory["water"] -= 1
				record_item_change(L("%s Air -1", "%s Water -1") % ico("water"))
				barricade = clampi(barricade + 30, 0, 100)
				inventory["weapon"] = true
				weapon_durability = max_weapon_durability
				inventory["medkit"] += 1
				record_item_change(L("%s Pipa %d/%d", "%s Pipe %d/%d") % [ico("pipe"), weapon_durability, max_weapon_durability])
				record_item_change(L("%s P3K +1", "%s Medkit +1") % ico("medkit"))
				var nrt_fix_w: String = L("memperkuat shelter (+30%% Barikade)", "braced your shelter (+30%% Barricade)") if current_chapter == 4 else L("memperkuat pertahanan (+30%% Barikade)", "braced the barrier (+30%% Barricade)")
				outcome = L("Rina berterima kasih atas airmu, %s, memperbaiki Pipa (%d/%d), dan memberi +1 P3K!", "Rina thanked you for the water, %s, repaired your Pipe (%d/%d), and gave +1 Medkit!") % [nrt_fix_w, weapon_durability, max_weapon_durability]
			else:
				barricade = clampi(barricade + 25, 0, 100)
				var nrt_h1: String = L("mengencangkan pasak & pengait sheltermu (+25% Barikade).", "tightened your shelter anchors (+25% Barricade).") if current_chapter == 4 else L("mengencangkan baut & engsel pengamanmu (+25% Barikade).", "tightened your entry hinges (+25% Barricade).")
				outcome = L("Meski airmu habis, Rina tetap membantu %s", "Though you had no water, Rina still %s") % nrt_h1
		"nrt_give_food":
			if inventory["food"] > 0:
				inventory["food"] -= 1
				record_item_change(L("%s Sup -1", "%s Soup -1") % ico("food"))
				barricade = clampi(barricade + 30, 0, 100)
				inventory["weapon"] = true
				weapon_durability = max_weapon_durability
				inventory["medkit"] += 1
				record_item_change(L("%s Pipa %d/%d", "%s Pipe %d/%d") % [ico("pipe"), weapon_durability, max_weapon_durability])
				record_item_change(L("%s P3K +1", "%s Medkit +1") % ico("medkit"))
				var nrt_fix_f: String = L("memperkuat shelter (+30%% Barikade)", "braced your shelter (+30%% Barricade)") if current_chapter == 4 else L("memperkuat pertahanan (+30%% Barikade)", "braced the barrier (+30%% Barricade)")
				outcome = L("Rina berterima kasih atas supmu, %s, memperbaiki Pipa (%d/%d), dan memberi +1 P3K!", "Rina thanked you for the soup, %s, repaired your Pipe (%d/%d), and gave +1 Medkit!") % [nrt_fix_f, weapon_durability, max_weapon_durability]
			else:
				barricade = clampi(barricade + 25, 0, 100)
				var nrt_h2: String = L("mengencangkan pasak & pengait sheltermu (+25% Barikade).", "tightened your shelter anchors (+25% Barricade).") if current_chapter == 4 else L("mengencangkan baut & engsel pengamanmu (+25% Barikade).", "tightened your entry hinges (+25% Barricade).")
				outcome = L("Meski supmu habis, Rina tetap membantu %s", "Though you had no soup, Rina still %s") % nrt_h2
		"nrt_free_barricade":
			barricade = clampi(barricade + 25, 0, 100)
			inventory["weapon"] = true
			weapon_durability = max_weapon_durability
			record_item_change(L("%s Pipa %d/%d", "%s Pipe %d/%d") % [ico("pipe"), weapon_durability, max_weapon_durability])
			var nrt_h3: String = L("barikade sheltermu (+25%% Barikade)", "your shelter barricade (+25%% Barricade)") if current_chapter == 4 else L("barikade pengamanmu (+25%% Barikade)", "your entry barricade (+25%% Barricade)")
			outcome = L("Rina mengencangkan %s dan memperbaiki Pipa Besimu (%d/%d)!", "Rina reinforced %s and repaired your Iron Pipe (%d/%d)!") % [nrt_h3, weapon_durability, max_weapon_durability]

		# --- NIGHT: BOSS SIEGE ---
		"boss_fight":
			if inventory["weapon"]:
				var wear := _consume_weapon_durability()
				inventory["food"] += 1
				inventory["water"] += 1
				run_stats["enemies_defeated"] = int(run_stats.get("enemies_defeated", 0)) + 1
				record_item_change(L("%s Sup +1", "%s Soup +1") % ico("food"))
				record_item_change(L("%s Air +1", "%s Water +1") % ico("water"))
				var b_lock: String = L("merapatkan tenda rapat-rapat", "zipped the shelter tight") if current_chapter == 4 else L("mengunci pertahanan rapat-rapat", "bolted the barrier shut")
				outcome = L("Kamu memukul mundur penyerbu itu dengan Pipa Besi dan %s (+1 Sup & +1 Air)!%s", "You beat back the marauder with your Iron Pipe and %s (+1 Soup & +1 Water)!%s") % [b_lock, wear]
			else:
				var dmg_boss := apply_combat_damage(32)
				health = clampi(health - dmg_boss, 0, 100)
				is_injured = true
				record_item_change(L("%s Terluka", "%s Injured") % ico("medkit"))
				outcome = L("Tanpa Pipa Besi, kamu terluka cukup parah (-%d%% HP) saat menahan serbuan itu!", "Without an Iron Pipe, you suffered heavy injuries (-%d%% HP) holding back the assault!") % dmg_boss
		"boss_throw_food":
			if inventory["food"] > 0:
				inventory["food"] -= 1
				record_item_change(L("%s Sup -1", "%s Soup -1") % ico("food"))
				var b_away1: String = L("ke tepi dek atap—keributan menjauh dari %s!", "across the roof deck—the commotion moved away from %s!") if current_chapter == 4 else L("menjauh ke kegelapan—keributan menjauh dari %s!", "far into the dark—the commotion moved away from %s!")
				outcome = L("Kamu melempar 1 Kaleng Sup %s", "You hurled 1 Canned Soup %s") % (b_away1 % get_home_name())
			else:
				var dmg_bf := apply_combat_damage(24)
				health = clampi(health - dmg_bf, 0, 100)
				is_injured = true
				outcome = L("Supmu habis! Kamu terpaksa menahan terobosan dengan tubuhmu hingga terluka (-%d%% HP)!", "Out of soup! You braced the breach with your body and took injuries (-%d%% HP)!") % dmg_bf
		"boss_throw_water":
			if inventory["water"] > 0:
				inventory["water"] -= 1
				record_item_change(L("%s Air -1", "%s Water -1") % ico("water"))
				var b_away2: String = L("ke tepi dek atap dan berhasil mengamankan kembali %s!", "across the roof deck and re-sealed %s!") if current_chapter == 4 else L("menjauh ke kegelapan dan berhasil mengunci kembali %s!", "far into the dark and re-sealed %s!")
				outcome = L("Kamu melempar 1 Botol Air %s", "You hurled 1 Water Bottle %s") % (b_away2 % get_home_name())
			else:
				var dmg_bw := apply_combat_damage(24)
				health = clampi(health - dmg_bw, 0, 100)
				is_injured = true
				outcome = L("Airmu habis! Kamu terpaksa menahan terobosan dengan tubuhmu hingga terluka (-%d%% HP)!", "Out of water! You braced the breach with your body and took injuries (-%d%% HP)!") % dmg_bw

		# --- NIGHT: INTERACTIVE ZOMBIE & UNDER-DOOR CHOICES ---
		"nzd_pipe":
			if inventory.get("weapon", false):
				var wear_z := _consume_weapon_durability()
				run_stats["enemies_defeated"] = int(run_stats.get("enemies_defeated", 0)) + 1
				inventory["food"] += 1
				inventory["water"] += 1
				inventory["toolkit"] += 1
				record_item_change(L("%s Sup +1", "%s Soup +1") % ico("food"))
				record_item_change(L("%s Air +1", "%s Water +1") % ico("water"))
				record_item_change(L("%s Perkakas +1", "%s Toolkit +1") % ico("toolkit"))
				outcome = L("CRACK! Kamu melumpuhkan Zombie Kurir itu dengan Pipa Besi (+1 Sup, +1 Air, +1 Perkakas)%s!", "CRACK! You downed the Courier Zombie with your Iron Pipe (+1 Soup, +1 Water, +1 Toolkit)%s!") % wear_z
			else:
				var dmg_z := apply_combat_damage(26)
				health = clampi(health - dmg_z, 0, 100)
				is_injured = true
				record_item_change(L("%s Terluka", "%s Injured") % ico("medkit"))
				outcome = L("Pipa Besimu hilang/patah! Terinfeksi melukaimu (-%d%% HP) sebelum pintu terbanting!", "Without a pipe, the infected clawed you (-%d%% HP) before you slammed it shut!") % dmg_z
		"nzd_bait":
			if inventory["food"] > 0:
				inventory["food"] -= 1
				sanity = clampi(sanity + 5, 0, 100)
				record_item_change(L("%s Sup -1", "%s Soup -1") % ico("food"))
				outcome = L("Kamu melempar 1 Kaleng Sup ke ujung lorong! Terinfeksi langsung mengejarnya (+5% Waras, tanpa kerusakan!).", "You hurled 1 Canned Soup down the corridor! The infected chased it away (+5% Sanity, 0 damage!).")
			else:
				barricade = clampi(barricade - 12, 0, 100)
				outcome = L("Kaleng sup kosong! Kamu terpaksa mendorong paksa pintunya rapat (-12% Barikade).", "Out of soup! You shoved the barrier shut by force (-12% Barricade).")
		"nzd_slam":
			barricade = clampi(barricade - 8, 0, 100)
			outcome = L("BRAK! Kamu menendang zombie mundur & mengunci kembali akses (-8% Barikade, aman dari luka).", "SLAM! You shoved the infected back and bolted shut (-8% Barricade, zero injury).")

		"nud_reply_basic", "nud_quiet_basic", "nud_reply_med", "nud_quiet_med":
			var is_med_reward: bool = action_id.ends_with("_med")
			var is_reply_mode: bool = action_id.begins_with("nud_reply")
			if is_reply_mode:
				sanity = clampi(sanity + 15, 0, 100)
				quest_flags["siska_trust"] = int(quest_flags.get("siska_trust", 0)) + 1
			else:
				sanity = clampi(sanity + 8, 0, 100)
				barricade = clampi(barricade + 3, 0, 100)
			_refresh_status_flags()
			if is_med_reward:
				inventory["medkit"] += 1
				inventory["water"] += 1
				record_item_change(L("%s P3K +1", "%s Medkit +1") % ico("medkit"))
				record_item_change(L("%s Air +1", "%s Water +1") % ico("water"))
				outcome = L("Paket medis militer diamankan (+1 P3K & +1 Air)! %s", "Military med parcel secured (+1 Medkit & +1 Water)! %s") % (L("Balasan catatanmu memberi +15% Waras.", "Your reply note granted +15% Sanity.") if is_reply_mode else L("Segel akses dirapikan (+3% Barikade).", "Seal tightened (+3% Barricade)."))
			else:
				inventory["food"] += 1
				inventory["rat_poison"] += 1
				record_item_change(L("%s Sup +1", "%s Soup +1") % ico("food"))
				record_item_change(L("%s Racun +1", "%s Poison +1") % ico("poison"))
				outcome = L("Bingkisan darurat diamankan (+1 Sup & +1 Racun Tikus)! %s", "Emergency parcel secured (+1 Soup & +1 Rat Poison)! %s") % (L("Balasan catatanmu memberi +15% Waras.", "Your reply note granted +15% Sanity.") if is_reply_mode else L("Segel akses dirapikan (+3% Barikade).", "Seal tightened (+3% Barricade)."))
		"nud_leave":
			outcome = L("Kamu memilih berhati-hati dan membiarkan bungkusan itu di luar.", "You played it safe and left the mysterious parcel outside.")

		# --- MORNING KNOCK RESOLVERS ---
		"mn_share_water":
			if inventory["water"] > 0:
				inventory["water"] -= 1
				inventory["food"] += 1
				sanity = clampi(sanity + 8, 0, 100)
				quest_flags["siska_trust"] = int(quest_flags.get("siska_trust", 0)) + 1
				record_item_change(L("%s Air -1", "%s Water -1") % ico("water"))
				record_item_change(L("%s Sup +1", "%s Soup +1") % ico("food"))
				outcome = L("%s tersenyum lega & menukar 1 Botol Airmu dengan +1 Kaleng Sup hangat (+8%% Waras)!", "%s smiled gratefully & swapped your 1 Water for +1 warm Canned Soup (+8%% Sanity)!") % nb_n
			else:
				sanity = clampi(sanity + 5, 0, 100)
				outcome = L("Airmu sedang habis, tetapi mengobrol pagi dengan %s tetap menenangkan (+5%% Waras).", "You had no spare water, yet chatting with %s steadied your nerves (+5%% Sanity).") % nb_n
		"mn_share_food":
			if inventory["food"] > 0:
				inventory["food"] -= 1
				inventory["water"] += 1
				sanity = clampi(sanity + 8, 0, 100)
				quest_flags["siska_trust"] = int(quest_flags.get("siska_trust", 0)) + 1
				record_item_change(L("%s Sup -1", "%s Soup -1") % ico("food"))
				record_item_change(L("%s Air +1", "%s Water +1") % ico("water"))
				outcome = L("%s menukar 1 Kaleng Supmu dengan +1 Botol Air Bersih (+8%% Waras)!", "%s traded your 1 Canned Soup for +1 Clean Water Bottle (+8%% Sanity)!") % nb_n
			else:
				sanity = clampi(sanity + 5, 0, 100)
				outcome = L("Supmu habis, tapi %s mendoakan keselamatanmu sebelum kembali (+5%% Waras).", "Out of soup, yet %s wished you luck before slipping back (+5%% Sanity).") % nb_n
		"mn_share_intel":
			sanity = clampi(sanity + 6, 0, 100)
			outcome = L("%s membisikkan info pagi: %s (+6%% Waras)", "%s shared a morning tip: %s (+6%% Sanity)") % [nb_n, _get_daily_radio_broadcast()]

		"mh_ask_supply":
			inventory["medkit"] += 1
			record_item_change(L("%s P3K +1", "%s Medkit +1") % ico("medkit"))
			outcome = L("Petugas Hazmat menyerahkan +1 Kotak P3K pagi untuk persediaan darurat!", "Dawn Hazmat officer handed over +1 Medkit for emergency triage!")
		"mh_ask_routes":
			sanity = clampi(sanity + 10, 0, 100)
			outcome = L("Laporan pagi Hazmat: %s (+10%% Waras)", "Hazmat morning brief: %s (+10%% Sanity)") % _get_daily_radio_broadcast()
		"mh_trade_barricade":
			if inventory["food"] > 0:
				inventory["food"] -= 1
				barricade = clampi(barricade + 20, 0, 100)
				record_item_change(L("%s Sup -1", "%s Soup -1") % ico("food"))
				outcome = L("Regu Hazmat menerima 1 Sup dan mengelas penguat ekstra di pintumu (+20% Barikade)!", "Hazmat squad took 1 Soup and bolted extra braces onto your barrier (+20% Barricade)!")
			else:
				barricade = clampi(barricade + 8, 0, 100)
				outcome = L("Supmu kosong, tetapi mereka tetap membantu mengencangkan baut pengaman (+8% Barikade).", "Out of soup, yet they still tightened loose barrier bolts (+8% Barricade).")

		"ms_swap_soup":
			if inventory["food"] > 0:
				inventory["food"] -= 1
				inventory["power_cell"] = int(inventory.get("power_cell", 0)) + 1
				inventory["toolkit"] += 1
				record_item_change(L("%s Sup -1", "%s Soup -1") % ico("food"))
				record_item_change(L("%s Baterai +1", "%s Cell +1") % ico("cell"))
				record_item_change(L("%s Perkakas +1", "%s Toolkit +1") % ico("toolkit"))
				outcome = L("Deal! Kamu menukar 1 Sup dengan +1 Sel Baterai & +1 Perkakas!", "Deal! Swapped 1 Soup for +1 Power Cell & +1 Toolkit!")
			else:
				outcome = L("Supmu habis! Pedagang itu langsung pergi meninggalkan pintu.", "Out of soup! The scavenger packed up and left.")
		"ms_swap_water":
			if inventory["water"] > 0:
				inventory["water"] -= 1
				record_item_change(L("%s Air -1", "%s Water -1") % ico("water"))
				if not bool(inventory.get("has_radio", false)) and int(inventory.get("radio_parts", 0)) < 3:
					inventory["radio_parts"] = int(inventory.get("radio_parts", 0)) + 1
					record_item_change(L("%s Part Radio +1", "%s Radio Part +1") % ico("radio"))
					outcome = L("Deal! Kamu menukar 1 Air dengan +1 Komponen Radio!", "Deal! Swapped 1 Water for +1 Radio Module!")
				else:
					inventory["rat_poison"] += 1
					record_item_change(L("%s Racun +1", "%s Poison +1") % ico("poison"))
					outcome = L("Deal! Kamu menukar 1 Air dengan +1 Racun Hama!", "Deal! Swapped 1 Water for +1 Rat Poison!")
			else:
				outcome = L("Airmu habis! Pedagang itu langsung berlalu.", "Out of water! The scavenger walked away.")
		"ms_decline":
			outcome = L("Kamu menghemat logistik dan membiarkan pedagang itu berlalu.", "You conserved supplies and sent the scavenger on their way.")

		"mr_brace_barricade":
			barricade = clampi(barricade + 14, 0, 100)
			outcome = L("Rina mengencangkan sekrup dan engsel pintu dalam 2 menit (+14% Barikade)!", "Rina tightened hinges and barrier locks in two minutes (+14% Barricade)!")
		"mr_repair_pipe":
			inventory["weapon"] = true
			weapon_durability = mini(max_weapon_durability, weapon_durability + 1)
			record_item_change(L("%s Pipa %d/%d", "%s Pipe %d/%d") % [ico("pipe"), weapon_durability, max_weapon_durability])
			outcome = L("Rina memukul lurus bagian penyok Pipa Besimu (Ketahanan kini %d/%d)!", "Rina hammered out dents in your Iron Pipe (Durability now %d/%d)!") % [weapon_durability, max_weapon_durability]
		"mr_chat_only":
			sanity = clampi(sanity + 6, 0, 100)
			outcome = L("Sapaan singkat dengan Rina bikin pagi terasa lebih manusiawi (+6% Waras).", "A quick morning check-in with Rina made survival feel a little more human (+6% Sanity).")

		# --- 2-WAY RADIO COMMS CHOICES ---
		"rc_sos_broadcast":
			sanity = clampi(sanity + 8, 0, 100)
			barricade = clampi(barricade - 4, 0, 100)
			quest_flags["siska_trust"] = int(quest_flags.get("siska_trust", 0)) + 1
			outcome = L("Suaramu dijawab penyintas lain dari blok seberang! Mental terasa jauh lebih kuat (+8% Waras, meski suara memancing sedikit gedoran -4% Barikade).", "Another survivor answered your SOS across the block! Huge morale boost (+8% Sanity, though noise drew -4% Barricade wear).")
		"rc_decode_military":
			sanity = clampi(sanity + 3, 0, 100)
			outcome = L("Sandi Komando Militer terbaca (+3% Waras): ", "Military dispatch decoded (+3% Sanity): ") + _get_daily_radio_broadcast()
		"rc_scan_cache":
			if int(inventory.get("power_cell", 0)) < 1 and console_battery < 50:
				inventory["power_cell"] = int(inventory.get("power_cell", 0)) + 1
				record_item_change(L("%s Sel Baterai +1", "%s Power Cell +1") % ico("cell"))
				outcome = L("Kamu melacak loker kurir terdekat & mengamankan +1 Sel Baterai cadangan!", "You tracked a nearby courier drop and salvaged +1 Power Cell!")
			else:
				inventory["water"] += 1
				record_item_change(L("%s Air +1", "%s Water +1") % ico("water"))
				outcome = L("Koordinat airdrop kecil dekat celah luar berhasil ditemukan (+1 Air Bersih)!", "Coordinates led to a small exterior stash (+1 Clean Water)!")

		# --- CHARACTER TACTICAL CONSULTATION ---
		"ct_routes":
			var near_p := get_slot_code("405") if bool(quest_flags.get("has_keycard_405", false)) else get_slot_code("401")
			outcome = L("Saran Rute Tercepat: Periksa %s terlebih dulu, kumpulkan Kartu Akses / Peta / Part Radio, atau bertahan penuh sampai Day 10!", "Fastest Route Advice: Sweep %s next for Keycard / Map / Radio Parts, or hold out cleanly until Day 10!") % near_p
		"ct_breathe":
			if not char_chat_used_today:
				char_chat_used_today = true
				sanity = clampi(sanity + 5, 0, 100)
				_refresh_status_flags()
				outcome = L("Kamu menarik napas panjang & menata pikiran di %s (+5%% Waras).", "You took steady breaths and grounded yourself at %s (+5%% Sanity).") % get_home_name()
			else:
				outcome = L("Pikiranmu sudah cukup tenang untuk hari ini. Ayo lanjutkan aksi bertahan hidup!", "Your mind is already steadied for today. Keep pushing forward!")
		"ct_status":
			var bar_msg := L("Barikade Kritis (%d%%) — segera perkuat!", "Barricade Critical (%d%%) — reinforce soon!") % barricade if barricade < 55 else L("Barikade Cukup Aman (%d%%).", "Barricade Steady (%d%%).") % barricade
			var ev_msg := L("Ada Gangguan belum beres di Tab 3 Buku Catatan!", "Unresolved Disturbance waiting in Notebook Tab 3!") if has_unresolved_room_event() else L("Tidak ada gangguan aktif di dalam ruangan.", "No active interior disturbance right now.")
			outcome = "%s %s" % [bar_msg, ev_msg]

	outcome = adapt_text_for_chapter(outcome)
	morning_diary_text = adapt_text_for_chapter(morning_diary_text)
	last_action_note = outcome
	_refresh_room_event_labels()
	state_updated.emit()
	return outcome

func get_next_stage_skip_label() -> String:
	var next_st := mini(stage + 1, max_stages)
	var cfg := get_stage_config(next_st)
	if language == "en":
		return str(cfg.get("skip_label_en", cfg.get("skip_label", "")))
	return str(cfg.get("skip_label", ""))

func advance_to_next_morning(night_summary: String, night_summary_en: String = "") -> void:
	if stage >= max_stages:
		var ch_cfg := get_chapter_config(current_chapter)
		var ch_title: String = str(ch_cfg["title_en"] if language == "en" else ch_cfg["title"])
		var unlock_txt: String = L("\n\n🔓 CHAPTER %d KINI TERBUKA DI MENU UTAMA!", "\n\n🔓 CHAPTER %d IS NOW UNLOCKED IN THE MAIN MENU!") % (current_chapter + 1) if current_chapter < 5 else L("\n\n🏆 SELURUH 5 CHAPTER TELAH DITAKLUKKAN! TRUE SURVIVOR!", "\n\n🏆 ALL 5 CHAPTERS CONQUERED! TRUE SURVIVOR!")
		var end_k: String = "hazmat" if current_chapter == 5 else ("helicopter" if current_chapter == 4 else ("tunnel" if current_chapter == 3 else "day30"))
		# Bertahan 10 hari penuh juga selalu membuka koleksi Day 10 Survivor di Galeri Ending
		unlock_ending_in_gallery("day30")
		var win_badge: String = L("🏆 TRUE SURVIVOR • 5/5 CHAPTERS", "🏆 TRUE SURVIVOR • 5/5 CHAPTERS") if current_chapter >= 5 else (L("CHAPTER %d TAMAT", "CHAPTER %d CLEARED") % current_chapter)
		var win_steps: String = "%s [color=#4ade80]✓ %s[/color]   ➔   %s [color=#4ade80]✓ %s[/color]   ➔   %s [color=#4ade80]✓ %s[/color]" % [
			ico("food", 18), L("Bertahan 10 Hari", "Survived 10 Days"),
			ico("pipe", 18), L("Tahan Zona Merah", "Held Red Zone"),
			ico("medkit", 18), L("Chapter %d Tamat", "Chapter %d Cleared") % current_chapter
		]
		trigger_victory_state(
			L("✓ %s SELESAI!", "✓ %s CLEARED!") % ch_title,
			L("Kamu berhasil bertahan hidup penuh selama 10 hari di %s!\n\nRingkasan Malam Terakhir: %s%s", "You survived all 10 days in %s!\n\nFinal Night Summary: %s%s") % [
				str(ch_cfg["location_en"] if language == "en" else ch_cfg["location"]),
				night_summary,
				unlock_txt
			],
			end_k,
			win_badge,
			win_steps
		)
		return

	var unresolved_penalty_id := ""
	var unresolved_penalty_en := ""
	if not room_event_resolved and not current_room_event.is_empty():
		unresolved_penalty_id = "\n• Gangguan %s: " % get_slot_name_lang("home", "id") + str(current_room_event.get("penalty_desc", ""))
		unresolved_penalty_en = "\n• %s Hazard: " % get_slot_name_lang("home", "en") + str(current_room_event.get("penalty_desc_en", current_room_event.get("penalty_desc", "")))

	stage = mini(stage + 1, max_stages)
	var cfg := get_stage_config(stage)
	day = int(cfg["calendar_day"])
	last_time_skip_note = get_next_stage_skip_label() if stage == max_stages else (str(cfg.get("skip_label_en", cfg.get("skip_label", ""))) if language == "en" else str(cfg.get("skip_label", "")))

	is_night_time = false
	room_lamp_on = false
	lamp_comfort_used_today = false
	action_points = max_action_points
	peeked_this_night = false
	night_watch_active = false
	var solar_bonus_cap: int = 65 if (current_chapter == 4 and bool(crafted_upgrades.get("solar_booster", false))) else (50 if bool(crafted_upgrades.get("solar_booster", false)) else (32 if bool(crafted_upgrades.get("rain_catcher", false)) else 20))
	console_battery = clampi(console_battery + solar_bonus_cap, 0, 100)
	if bool(crafted_upgrades.get("solar_booster", false)):
		sanity = clampi(sanity + (8 if current_chapter == 4 else 5), 0, 100)
	_refresh_status_flags()
	door_used_today = false
	radio_used_today = false
	game_played_today = false
	cctv_scouted_today = false
	cctv_scanned_cams.clear()
	cctv_diverted_room = ""
	radar_calibrated_today = false
	chapter_prop_used_today = false
	window_recon_rewarded_today = false
	char_chat_used_today = false

	var rain_bonus_id := ""
	var rain_bonus_en := ""
	if bool(crafted_upgrades.get("rain_catcher", false)) and (current_chapter == 4 or (stage % 2 == 1)):
		inventory["water"] += 1
		if current_chapter == 3:
			record_item_change(L("%s Air Filter +1", "%s Filtered Water +1") % ico("water"))
			rain_bonus_id = "\n• 🧪 Penyaring Kondensasi Pipa basement menghasilkan +1 Botol Air Bersih pagi ini!"
			rain_bonus_en = "\n• 🧪 Your Basement Pipe Condensation Filter produced +1 Clean Water Bottle this morning!"
		elif current_chapter == 4:
			record_item_change(L("%s Air Hujan +1", "%s Rainwater +1") % ico("water"))
			rain_bonus_id = "\n• 🌧️ Penampung Hujan Atap mengumpulkan +1 Botol Air Bersih pagi ini!"
			rain_bonus_en = "\n• 🌧️ Your Rooftop Rain Catcher collected +1 Clean Water Bottle this morning!"
		else:
			record_item_change(L("%s Air Hujan +1", "%s Rainwater +1") % ico("water"))
			rain_bonus_id = "\n• 🌧️ Penampung Air Hujan jendela menghasilkan +1 Botol Air Bersih pagi ini!"
			rain_bonus_en = "\n• 🌧️ Your window Rainwater Catcher produced +1 Clean Water Bottle this morning!"

	var diary_body_id := _get_stage_diary_body_lang(stage, "id")
	var diary_body_en := _get_stage_diary_body_lang(stage, "en")
	var skip_id := str(cfg.get("skip_label", ""))
	var skip_en := str(cfg.get("skip_label_en", skip_id))
	var skip_prefix_id := ("[color=#b45309][b]⏳ %s[/b] Kamu menjatah logistik secara hemat selama hari-hari isolasi berlalu.[/color]\n\n" % skip_id) if not skip_id.is_empty() else ""
	var skip_prefix_en := ("[color=#b45309][b]⏳ %s[/b] You rationed supplies carefully as days of lockdown slipped by.[/color]\n\n" % skip_en) if not skip_en.is_empty() else ""

	var sum_id: String = night_summary
	var sum_en: String = night_summary_en
	if sum_en.is_empty():
		if not str(last_night_summary_bi.get("id", "")).is_empty() and (night_summary == str(last_night_summary_bi.get("id", "")) or night_summary == str(last_night_summary_bi.get("en", ""))):
			sum_id = str(last_night_summary_bi["id"])
			sum_en = str(last_night_summary_bi["en"])
		elif not str(last_action_bilingual.get("id", "")).is_empty() and (night_summary == str(last_action_bilingual.get("id", "")) or night_summary == str(last_action_bilingual.get("en", ""))):
			sum_id = str(last_action_bilingual["id"])
			sum_en = str(last_action_bilingual["en"])
		elif language == "id" and night_summary.contains(" "):
			sum_en = "Survived a tense night barricaded inside %s." % get_slot_name_lang("home", "en")
		elif language == "en" and night_summary.contains(" "):
			sum_id = "Bertahan melewati malam penuh ketegangan di dalam %s." % get_slot_name_lang("home", "id")
		else:
			sum_en = night_summary

	var full_id := "%s%s\n\n[b]Ringkasan Malam:[/b] %s%s%s" % [skip_prefix_id, diary_body_id, sum_id, unresolved_penalty_id, rain_bonus_id]
	var full_en := "%s%s\n\n[b]Night Summary:[/b] %s%s%s" % [skip_prefix_en, diary_body_en, sum_en, unresolved_penalty_en, rain_bonus_en]
	_set_custom_diary_bi(full_id, full_en)
	_set_action_note_bi("☀️ Pagi Hari ke-%d." % day, "☀️ Morning of Day %d." % day)
	_generate_daily_room_event()
	save_game()
	state_updated.emit()
