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

# stage (1..11) adalah tahapan bermain internal; day adalah Hari Kalender yang tampil (1..30 dengan time-skip di minggu ke-2)
var stage: int = 1
var max_stages: int = 11
var day: int = 1
var last_time_skip_note: String = ""
var diary_mode: String = "stage"

# Tenaga Aktivitas Harian (Pagi 3 -> Siang 2 -> Sore 1 -> Malam 0)
var action_points: int = 3
var max_action_points: int = 3
var peeked_this_night: bool = false
var night_watch_active: bool = false
var console_battery: int = 85
var console_high_scores: Dictionary = {
	"sky_raid": 0,
	"zombie_hunt": 0,
	"dodge_404": 0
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
		"bonus": "Mulai +1 P3K ekstra, P3K +80 HP & Minum Air +18 Waras",
		"bonus_en": "Starts with +1 extra Medkit, Medkit +80 HP & Water +18 Sanity"
	},
	"bima": {
		"name": "BIMA",
		"role": "Mantan Sekuriti",
		"role_en": "Ex-Security Guard",
		"bonus": "Barikade awal 100%, Pipa Besi 4/4, & damage bahaya -25%",
		"bonus_en": "Starts 100% Barricade, 4/4 Iron Pipe, & -25% hazard damage"
	}
}

func L(id_text: String, en_text: String) -> String:
	return en_text if language == "en" else id_text

func T(key: String) -> String:
	var table: Dictionary = LocaleData.UI.get(language, LocaleData.UI["id"])
	return str(table.get(key, LocaleData.UI["id"].get(key, key)))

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
	"pipe_reinforced": false
}

# Meta-Data Permanen: Galeri Ending & Pengaturan Audio
var unlocked_endings: Dictionary = {}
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
		"desc": "Memancarkan frekuensi darurat lewat Radio dan menyalakan Suar Merah di atap Lantai 4 hingga dijemput helikopter penyelamat militer.",
		"desc_en": "Broadcast the emergency frequency via Radio and ignite the Red Flare on the 4th-floor roof to extract via military rescue helicopter.",
		"hint": "Tahap: Temukan Radio Darurat ➔ Temukan Suar & Kode Atap (Loker 401 / Pos 405) ➔ Nyalakan Radio di Meja pada Day 5+ lalu tidur.",
		"hint_en": "Steps: Find Emergency Radio ➔ Find Roof Flare & Codes (401 Safe / 405 Desk) ➔ Broadcast via Radio on Day 5+ and rest."
	},
	{
		"id": "hazmat",
		"num": 2,
		"title": "EKSTRAKSI SAMPEL VAKSIN HAZMAT",
		"title_en": "HAZMAT VACCINE EXTRACTION",
		"badge": "ENDING 2/5 • GOOD ENDING",
		"badge_en": "ENDING 2/5 • GOOD ENDING",
		"svg": "res://assets/endings/ending_hazmat.svg",
		"desc": "Membuka segel Lab Pos Karantina 405, mengamankan Koper Sampel Vaksin, dan dievakuasi dengan pengawalan kendaraan lapis baja Hazmat.",
		"desc_en": "Unseal Quarantine Lab 405, secure the Vaccine Sample Case, and evacuate under armored Hazmat APC escort.",
		"hint": "Tahap: Ambil Kartu Akses 405 (Meja Kamar 401) ➔ Ambil Koper Sampel Vaksin di Lab 405 ➔ Serahkan ke Komandan Hazmat di 405 atau panggil via Radio.",
		"hint_en": "Steps: Grab Keycard 405 (Room 401 Desk) ➔ Secure Vaccine Case inside Lab 405 ➔ Deliver to Hazmat Commander at 405 or call via Radio."
	},
	{
		"id": "tunnel",
		"num": 3,
		"title": "PELARIAN TEROWONGAN BERSAMA SISKA",
		"title_en": "UNDERGROUND TUNNEL ESCAPE WITH ALLY",
		"badge": "ENDING 3/5 • GOOD ENDING",
		"badge_en": "ENDING 3/5 • GOOD ENDING",
		"svg": "res://assets/endings/ending_tunnel.svg",
		"desc": "Memutus rantai gerbang drainase bawah tanah dan melarikan diri menembus perbatasan kota saat fajar bersama tetangga penyintas.",
		"desc_en": "Cut through the chained underground drainage gate and slip past the quarantined city perimeter at dawn with your neighbor.",
		"hint": "Tahap: Bantu tetangga di Kamar 402 (Dapat Peta Terowongan) ➔ Ambil Pemotong Rantai Baja di Meja Kamar 403 ➔ Ajak kabur di Kamar 402.",
		"hint_en": "Steps: Help neighbor in Room 402 (Get Tunnel Map) ➔ Find Steel Bolt Cutter at Room 403 Workbench ➔ Escape together via Room 402."
	},
	{
		"id": "day30",
		"num": 4,
		"title": "PENYINTAS TERAKHIR HARI KE-30",
		"title_en": "LAST SURVIVOR OF DAY 30",
		"badge": "ENDING 4/5 • SURVIVOR ENDING",
		"badge_en": "ENDING 4/5 • SURVIVOR ENDING",
		"svg": "res://assets/endings/ending_day30.svg",
		"desc": "Bertahan hidup sebulan penuh di balik barikade Kamar 404 hingga pasukan operasi pembersihan militer menyapu bersih seluruh gedung.",
		"desc_en": "Outlast an entire month behind Room 404's barricade until military cleanup squads clear the apartment building and rescue you.",
		"hint": "Tahap: Kelola makanan, air, barikade, dan kewarasan melewati seluruh gelombang pengepungan hingga mencapai Day 30.",
		"hint_en": "Steps: Balance food, water, barricade, and sanity through every siege wave until you survive to Day 30."
	},
	{
		"id": "gameover",
		"num": 5,
		"title": "GUGUR DI KAMAR 404",
		"title_en": "FALLEN IN ROOM 404",
		"badge": "ENDING 5/5 • BAD ENDING",
		"badge_en": "ENDING 5/5 • BAD ENDING",
		"svg": "res://assets/endings/ending_gameover.svg",
		"desc": "Kehabisan nyawa akibat serangan zombie, kelaparan, dehidrasi, atau barikade jebol di tengah isolasi Kamar 404.",
		"desc_en": "Perished from zombie attacks, starvation, dehydration, or a breached door barricade during the Room 404 lockdown.",
		"hint": "Terbuka saat karakter gugur (HP mencapai 0) di tengah kepungan wabah.",
		"hint_en": "Unlocked when your survivor falls (HP reaches 0) during the outbreak siege."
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
var last_action_note: String = ""
var daily_item_changes: Array[String] = []
var visited_rooms: Dictionary = {}
var story_data: Dictionary = {}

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
		"calendar_day": 8,
		"skip_label": "2 HARI KEMUDIAN...",
		"skip_label_en": "2 DAYS LATER...",
		"level": 4,
		"level_name": "☣ LVL 4",
		"loot_safe_chance": 0.30,
		"loot_rare_chance": 0.54,
		"ambush_damage": 30,
		"night_hunger_hit": 20,
		"night_thirst_hit": 22,
		"night_sanity_hit": 14,
		"night_barricade_decay": 14,
		"diary": "Memasuki minggu kedua wabah. Sirene Zona Merah meraung—zombie di luar mengalami mutasi dan bergerak jauh lebih agresif di lorong gelap.",
		"diary_en": "Entering week two of the outbreak. Red Zone sirens wail—mutated infected outside are hunting much more aggressively in the dark."
	},
	8: {
		"calendar_day": 14,
		"skip_label": "SEMINGGU BERLALU DALAM KARANTINA...",
		"skip_label_en": "A WEEK PASSES IN QUARANTINE...",
		"level": 4,
		"level_name": "☣ LVL 4",
		"loot_safe_chance": 0.28,
		"loot_rare_chance": 0.52,
		"ambush_damage": 32,
		"night_hunger_hit": 21,
		"night_thirst_hit": 23,
		"night_sanity_hit": 15,
		"night_barricade_decay": 16,
		"diary": "Dua minggu terjebak di Kamar 404. Sebagian besar lantai bawah telah dikuasai zombie, hanya segelintir penyintas yang masih bertahan dengan sisa logistik.",
		"diary_en": "Two weeks trapped inside Room 404. Most lower floors have fallen to the horde, leaving only a handful of survivors rationing whatever remains."
	},
	9: {
		"calendar_day": 21,
		"skip_label": "MINGGU KETIGA WABAH ZOMBIE...",
		"skip_label_en": "WEEK THREE OF THE OUTBREAK...",
		"level": 4,
		"level_name": "☣ LVL 4",
		"loot_safe_chance": 0.26,
		"loot_rare_chance": 0.50,
		"ambush_damage": 33,
		"night_hunger_hit": 22,
		"night_thirst_hit": 24,
		"night_sanity_hit": 16,
		"night_barricade_decay": 18,
		"diary": "Hari ke-21. Persediaan di seluruh gedung semakin langka. Suara dengung pesawat intai militer mulai terdengar melintas di balik kabut asap.",
		"diary_en": "Day 21. Supplies across the entire complex are running dry. The hum of military recon aircraft echoes faintly above the smoke clouds."
	},
	10: {
		"calendar_day": 29,
		"skip_label": "MENDEKATI SEBULAN KEPUNGAN...",
		"skip_label_en": "NEARING A FULL MONTH UNDER SIEGE...",
		"level": 5,
		"level_name": "☣ LVL 5",
		"loot_safe_chance": 0.24,
		"loot_rare_chance": 0.48,
		"ambush_damage": 35,
		"night_hunger_hit": 22,
		"night_thirst_hit": 24,
		"night_sanity_hit": 18,
		"night_barricade_decay": 22,
		"diary": "Hari ke-29! Raungan ratusan zombie mengguncang tangga darurat Lantai 4. Malam ini akan menjadi pengepungan paling berbahaya—perkuat barikade dan senjatamu!",
		"diary_en": "Day 29! Hundreds of infected shake the 4th-floor stairwell. Tonight will be the deadliest siege yet—reinforce your barricade and weapon!"
	},
	11: {
		"calendar_day": 30,
		"skip_label": "HARI KE-30 • OPERASI PEMBERSIHAN",
		"skip_label_en": "DAY 30 • CLEANUP OPERATION",
		"level": 5,
		"level_name": "☣ LVL 5",
		"loot_safe_chance": 0.35,
		"loot_rare_chance": 0.65,
		"ambush_damage": 30,
		"night_hunger_hit": 18,
		"night_thirst_hit": 18,
		"night_sanity_hit": 10,
		"night_barricade_decay": 10,
		"diary": "Sebulan penuh bertahan di Kamar 404! Suara baling-baling Helikopter Evakuasi Militer akhirnya menderu tepat di atas atap Lantai 4!",
		"diary_en": "One full month survived in Room 404! The roar of military evacuation chopper rotors finally thunders right above the 4th-floor rooftop!"
	}
}

func _ready() -> void:
	load_meta_data()
	load_story_json()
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
	bgm_volume = clampf(float(parsed.get("bgm_volume", 0.75)), 0.0, 1.0)
	sfx_volume = clampf(float(parsed.get("sfx_volume", 0.85)), 0.0, 1.0)
	fullscreen_pref = bool(parsed.get("fullscreen_pref", false))
	var saved_lang := str(parsed.get("language", "id"))
	language = "en" if saved_lang == "en" else "id"

func save_meta_data() -> void:
	var payload := {
		"unlocked_endings": unlocked_endings,
		"bgm_volume": bgm_volume,
		"sfx_volume": sfx_volume,
		"fullscreen_pref": fullscreen_pref,
		"language": language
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
	if has_unresolved_room_event():
		return L("⚠️ Ada gangguan (%s) di kamar! Sebaiknya bereskan sebelum tidur.", "⚠️ There's an issue (%s) inside! Better handle it before sleeping.") % str(current_room_event.get("title", L("hama", "hazard"))).capitalize()
	if is_injured or health <= 55:
		return L("Aduh... luka ini perih sekali. Butuh P3K secepatnya.", "Ow... these wounds hurt badly. I need a Medkit soon.")
	if is_thirsty or thirst <= 50:
		return L("Tenggorokanku kering... Air bersih di rak masih ada?", "My throat is dry... Is there any clean water left on the shelf?")
	if is_hungry or hunger <= 50:
		return L("Perutku berbunyi keras. Sepertinya aku harus makan 1 kaleng sup.", "My stomach is growling. Maybe I should eat a can of soup.")
	if is_stressed or sanity <= 45:
		return L("Keheningan lorong ini bikin merinding... Main game atau nyalakan radio bisa membantu.", "The silence in the hallway gives me chills... Playing the console or tuning the radio might help.")
	if barricade <= 35:
		return L("Papan pintu 404 mulai goyah! Kita harus memaku barikade hari ini.", "Door 404's planks are loosening! We need to reinforce the barricade today.")
	if is_night_time:
		return L("Sudah malam di luar sana... Sebaiknya istirahat di kasur.", "It's dark outside now... Better get some rest on the bed.")
	if bool(quest_flags.get("has_vaccine_case", false)):
		return L("Koper Sampel Vaksin sudah aman! Serahkan ke Pos 405 atau panggil Hazmat lewat Radio!", "The Vaccine Case is secure! Deliver it to Post 405 or hail Hazmat on the Radio!")
	if bool(quest_flags.get("has_sewer_map", false)) and bool(quest_flags.get("has_bolt_cutter", false)):
		return L("Peta & Pemotong Rantai sudah siap! Ayo jemput %s di Kamar 402!", "Map & Bolt Cutter ready! Let's get %s in Room 402!") % get_neighbor_402_name()
	if bool(quest_flags.get("has_roof_flare", false)) and bool(inventory.get("has_radio", false)):
		return L("Radio & Suar Atap lengkap! Nyalakan Radio mulai Day 5 untuk evakuasi helikopter!", "Radio & Roof Flare complete! Tune the Radio from Day 5 onward for chopper rescue!")
	match selected_character:
		"siska":
			return L("Tetap tenang dan jaga kebersihan luka. Kita pasti selamat keluar dari gedung ini!", "Stay calm and keep wounds clean. We will make it out of this building alive!")
		"bima":
			return L("Selama Pipa Besi ini di tanganku, tak ada yang bakal menembus Pintu 404 dengan mudah.", "As long as this Iron Pipe is in my hand, nobody is breaking through Door 404 easily.")
		_:
			return L("Kamar 404 masih aman untuk hari ini. Ayo cek Pintu atau Buku Catatan!", "Room 404 is holding steady today. Let's check the Door or our Notebook!")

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

func load_story_json() -> void:
	var path := "res://data/story_data.json"
	if FileAccess.file_exists(path):
		var file := FileAccess.open(path, FileAccess.READ)
		var parsed = JSON.parse_string(file.get_as_text())
		if typeof(parsed) == TYPE_DICTIONARY:
			story_data = parsed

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
		end_badge = L("BAD ENDING • GUGUR DALAM KARANTINA", "BAD ENDING • FALLEN IN QUARANTINE")
		end_steps_bb = "[color=#f87171]%s[/color]" % L("✖ Nyawa habis sebelum rute pelarian selesai dijalankan", "✖ Lost all health before finishing an escape route")
		end_title = L("TEWAS DI KAMAR 404 (DAY %d)", "FALLEN IN ROOM 404 (DAY %d)") % day
		end_summary = cause_msg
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
	end_badge = L("BAD ENDING • GUGUR DI KAMAR 404", "BAD ENDING • FALLEN IN ROOM 404")
	end_steps_bb = "[color=#f87171]%s[/color]" % L("✖ Gagal bertahan hidup hingga tahap evakuasi selesai", "✖ Failed to survive until evacuation was completed")
	end_title = L("TEWAS DI KAMAR 404 (DAY %d)", "FALLEN IN ROOM 404 (DAY %d)") % day
	end_summary = summary_str
	unlock_ending_in_gallery("gameover")
	clear_save_game()
	state_updated.emit()
	game_ended.emit(false, end_title, end_summary)

func record_item_change(bb_entry: String) -> void:
	daily_item_changes.append(bb_entry)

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
		"last_time_skip_note": last_time_skip_note,
		"player_name": player_name,
		"selected_character": selected_character,
		"is_night_time": is_night_time,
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
		"inventory": inventory,
		"morning_diary_text": morning_diary_text,
		"last_action_note": last_action_note,
		"daily_item_changes": daily_item_changes,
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

	stage = int(d.get("stage", 1))
	day = int(d.get("day", 1))
	last_time_skip_note = str(d.get("last_time_skip_note", ""))
	player_name = str(d.get("player_name", "Raka"))
	selected_character = str(d.get("selected_character", "raka"))
	is_night_time = bool(d.get("is_night_time", false))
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
		"pipe_reinforced": false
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

	if typeof(d.get("inventory")) == TYPE_DICTIONARY:
		for k in d["inventory"].keys():
			inventory[k] = d["inventory"][k]
	if not inventory.has("radio_parts"):
		inventory["radio_parts"] = 0 if bool(inventory.get("has_radio", false)) else 1
	if not inventory.has("power_cell"):
		inventory["power_cell"] = 0

	morning_diary_text = str(d.get("morning_diary_text", ""))
	last_action_note = str(d.get("last_action_note", ""))

	daily_item_changes.clear()
	if typeof(d.get("daily_item_changes")) == TYPE_ARRAY:
		for item in d["daily_item_changes"]:
			daily_item_changes.append(str(item))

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
		"dodge_404": 0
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
	state_updated.emit()
	return true

func clear_save_game() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

# =========================================================================
# START NEW GAME (STOK SEIMBANG: 3 SUP & 3 AIR, BALANCING LAPAR/HAUS WAJAR)
# =========================================================================
func start_new_game(custom_name: String = "Raka", should_save: bool = true, char_id: String = "raka", scavenge_mode: bool = false) -> void:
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
	action_points = max_action_points
	peeked_this_night = false
	night_watch_active = false
	console_battery = 85
	half_soup_open = false
	is_night_time = false

	health = 100
	sanity = 100
	# Mulai dalam keadaan cukup kenyang & terhidrasi (72%) sehingga tidak langsung boros di menit pertama!
	hunger = 72
	thirst = 72
	barricade = 100 if valid_char == "bima" else 80
	max_weapon_durability = 4 if valid_char == "bima" else 3
	weapon_durability = max_weapon_durability
	crafted_upgrades = {
		"rain_catcher": false,
		"tin_alarm": false,
		"pipe_reinforced": false
	}

	is_hungry = false
	is_thirsty = false
	is_injured = false
	is_stressed = false

	door_used_today = false
	radio_used_today = false
	game_played_today = false
	use_weapon_on_loot = true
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
	var start_food := 1 if scavenge_mode else 3
	var start_water := 1 if scavenge_mode else 3
	var start_medkit := (1 if valid_char == "siska" else 0) if scavenge_mode else (2 if valid_char == "siska" else 1)
	var start_poison := 0 if scavenge_mode else 1
	var start_toolkit := (1 if valid_char == "raka" else 0) if scavenge_mode else (2 if valid_char == "raka" else 1)
	var start_radio_parts := 2 if valid_char == "raka" else 1
	var start_power_cell := 0 if scavenge_mode else 1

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

	daily_item_changes.clear()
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

func _build_stage_morning_diary(target_st: int) -> String:
	var cfg := get_stage_config(target_st)
	var base := str(cfg["diary_en"]) if (language == "en" and cfg.has("diary_en")) else str(cfg["diary"])
	var skip_txt := str(cfg.get("skip_label_en", cfg.get("skip_label", ""))) if language == "en" else str(cfg.get("skip_label", ""))
	if not skip_txt.is_empty():
		return "[color=#b45309][b]⏳ %s[/b] %s[/color]\n\n%s" % [
			skip_txt,
			L("Kamu menjatah logistik secara hemat selama hari-hari isolasi berlalu.", "You rationed supplies carefully as days of lockdown slipped by."),
			base
		]
	return base

func _build_scavenge_morning_diary() -> String:
	return "%s\n\n[b]%s[/b] %s" % [
		_build_stage_morning_diary(1),
		L("Hasil Fase Panik 15 Detik:", "15-Second Panic Scavenge:"),
		L("Kamu berhasil mengamankan Sup x%d, Air x%d, P3K x%d, Perkakas x%d, & Racun x%d sebelum pintu kamar terkunci rapat!", "You secured Soup x%d, Water x%d, Medkit x%d, Toolkit x%d, & Poison x%d before locking Door 404!") % [
			int(inventory["food"]),
			int(inventory["water"]),
			int(inventory["medkit"]),
			int(inventory["toolkit"]),
			int(inventory["rat_poison"])
		]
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

func reset_for_character(char_id: String) -> void:
	start_new_game(player_name, true, char_id, false)

# Dipanggil ketika aksi pintu selesai (menggunakan 1 AP; pindah ke malam jika AP habis)
func consume_action_point(amount: int = 1) -> void:
	if not is_night_time:
		action_points = maxi(0, action_points - amount)
		if action_points <= 0:
			is_night_time = true

func _transition_to_night_after_door() -> void:
	door_used_today = true
	consume_action_point(1)
	daily_item_changes.clear()

# Dipanggil untuk pintu yang membuka obrolan VN siang hari agar tidak mendadak gelap di tengah dialog!
func _mark_door_used_keep_daytime_for_vn() -> void:
	door_used_today = true
	daily_item_changes.clear()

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
		return { "ok": false, "msg": L("Instalasi ini sudah terpasang di Kamar 404!", "This installation is already built in Room 404!") }
	if int(inventory.get("toolkit", 0)) <= 0:
		var no_tool := L("Stok Kotak Perkakas habis! Cari Perkakas di kamar tetangga atau koridor.", "Out of Toolkits! Search neighboring rooms or the corridor.")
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
			record_item_change(L("%s Penampung Air", "%s Rain Catcher") % ico("rain"))
			record_item_change(L("%s Air +1", "%s Water +1") % ico("water"))
			msg = L("🌧️ Penampung Air Hujan terpasang di jendela! (+1 Air langsung & +1 Air gratis tiap 2 hari!)", "🌧️ Window Rainwater Catcher installed! (+1 Water now & +1 free Water every 2 days!)")
		"tin_alarm":
			barricade = clampi(barricade + 15, 0, 100)
			record_item_change(L("%s Alarm Kaleng", "%s Tin Alarm") % ico("alarm"))
			msg = L("🔔 Alarm Kaleng Pintu terpasang! (+15% Barikade, keropos malam berkurang 50%, & deteksi tamu malam!)", "🔔 Door Tin Alarm installed! (+15% Barricade, night decay halved, & detects night visitors!)")
		"pipe_reinforced":
			max_weapon_durability = 5
			inventory["weapon"] = true
			weapon_durability = 5
			record_item_change(L("%s Pipa Baja 5/5", "%s Steel Pipe 5/5") % ico("pipe"))
			msg = L("🔩 Pipa Besi Diperkuat Baut Baja! Ketahanan maksimum naik menjadi 5/5!", "🔩 Iron Pipe Reinforced with Steel! Max durability increased to 5/5!")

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
		return { "ok": false, "msg": L("Radio Darurat sudah terpasang di meja Kamar 404!", "Emergency Radio is already assembled on Room 404's desk!") }
	var parts_have: int = int(inventory.get("radio_parts", 0))
	if parts_have < 3:
		var need_m: String = L("Komponen Radio belum lengkap (%d/3)! Cari sisa komponen di Loker 403 atau Meja Pos Koridor.", "Radio modules incomplete (%d/3)! Scavenge Locker 403 or the Corridor Guard Desk.") % parts_have
		notification_triggered.emit(need_m)
		return { "ok": false, "msg": need_m }

	inventory["radio_parts"] = maxi(0, parts_have - 3)
	inventory["has_radio"] = true
	run_stats["items_crafted"] = int(run_stats.get("items_crafted", 0)) + 1
	sanity = clampi(sanity + 12, 0, 100)
	_refresh_status_flags()
	consume_action_point(1)
	record_item_change(L("%s Radio Dirakit!", "%s Radio Built!") % ico("radio"))
	var msg: String = L("📻 RADIO DARURAT BERHASIL DIRAKIT! (+12% Waras — Radio siap dipakai di meja Kamar 404!)", "📻 EMERGENCY RADIO ASSEMBLED! (+12% Sanity — Radio is now live on Room 404's desk!)")
	last_action_note = msg
	_refresh_room_event_labels()
	save_game()
	state_updated.emit()
	notification_triggered.emit(msg)
	return { "ok": true, "msg": msg }

# =========================================================================
# INTERAKSI INFORMASI OBJEK KAMAR (JENDELA & EVENT)
# =========================================================================
func inspect_window() -> String:
	var time_icon := L("🌙 Malam", "🌙 Night") if is_night_time else L("☀️ Siang", "☀️ Day")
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
		room_event_result_text = L("✓ Kamar 404 aman terkendali hari ini.", "✓ Room 404 is quiet and secure today.")
		return

	var trigger_chance := 0.45 if stage == 1 else (0.65 if stage == 2 else (0.35 if (last_room_event_stage == stage - 1) else 0.78))
	if randf() > trigger_chance:
		current_room_event = {}
		room_event_resolved = true
		room_event_result_text = L("✓ Tidak ada gangguan hama atau kerusakan di dalam kamar hari ini.", "✓ No pests or room damage detected today.")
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

	var picked: Dictionary = candidates[randi() % candidates.size()]
	current_room_event = picked.duplicate()
	last_room_event_id = str(current_room_event["id"])
	last_room_event_stage = stage
	_refresh_room_event_labels()

func _refresh_room_event_labels() -> void:
	if current_room_event.is_empty():
		if room_event_resolved and room_event_result_text.is_empty():
			room_event_result_text = L("✓ Kamar 404 aman terkendali hari ini.", "✓ Room 404 is quiet and secure today.")
		return
	var ev_id: String = str(current_room_event.get("id", ""))
	match ev_id:
		"rat_shelf":
			current_room_event["title"] = L("TIKUS GOT DI LEMARI STOK", "SEWER RAT IN SUPPLY SHELF")
			current_room_event["desc"] = L("Seekor tikus got menyelinap dan menggerogoti rak penyimpanan makanan!\n\n[b]Risiko Malam:[/b] %s [b]Sup -1[/b]", "A sewer rat slipped inside and is gnawing at your food shelf!\n\n[b]Night Risk:[/b] %s [b]Soup -1[/b]") % ico("food")
			current_room_event["penalty_desc"] = L("%s Sup -1 (Dimakan Tikus)", "%s Soup -1 (Eaten by Rat)") % ico("food")
		"roach_bed":
			current_room_event["title"] = L("SARANG KECOAK DI KASUR", "COCKROACH NEST IN BED")
			current_room_event["desc"] = L("Puluhan kecoak keluar dari celah lantai yang lembap menuju kasurmu!\n\n[b]Risiko Malam:[/b] %s [b]Terluka & Cemas[/b]", "Swarms of cockroaches are crawling from floor cracks toward your bed!\n\n[b]Night Risk:[/b] %s [b]Injured & Stressed[/b]") % ico("medkit")
			current_room_event["penalty_desc"] = L("%s Terluka & Cemas (Digigit Serangga)", "%s Injured & Stressed (Insect Bites)") % ico("medkit")
		"green_pipe":
			current_room_event["title"] = L("PIPA CAIRAN KIMIA BOCOR", "LEAKING CHEMICAL PIPE")
			current_room_event["desc"] = L("Cairan kimia hijau menetes dari pipa langit-langit Kamar 404 dan mengeluarkan uap beracun!\n\n[b]Risiko Malam:[/b] %s [b]Terluka (-15%% HP)[/b]", "Green chemical fluid drips from Room 404's ceiling pipe with toxic fumes!\n\n[b]Night Risk:[/b] %s [b]Injured (-15%% HP)[/b]") % ico("medkit")
			current_room_event["penalty_desc"] = L("%s Terluka (Uap Pipa Bocor)", "%s Injured (Toxic Pipe Leak)") % ico("medkit")
		"rat_pack":
			current_room_event["title"] = L("KAWANAN TIKUS GOT LAPAR", "HUNGRY RAT PACK")
			current_room_event["desc"] = L("Tiga ekor tikus got menyerang rak makanan dan menggigit botol air minum di lemari!\n\n[b]Risiko Malam:[/b] %s [b]Sup -1[/b]  &  %s [b]Air -1[/b]", "Three sewer rats raid the food rack and chew through your water bottles!\n\n[b]Night Risk:[/b] %s [b]Soup -1[/b]  &  %s [b]Water -1[/b]") % [ico("food"), ico("water")]
			current_room_event["penalty_desc"] = L("%s Sup -1  &  %s Air -1 (Dirusak Tikus)", "%s Soup -1  &  %s Water -1 (Ruined by Rats)") % [ico("food"), ico("water")]
		"gas_vent":
			current_room_event["title"] = L("BAU BANGKAI DI VENTILASI", "TOXIC VENTILATION FUMES")
			current_room_event["desc"] = L("Udara beracun dari lorong zombie merembes lewat lubang ventilasi atas pintu!\n\n[b]Risiko Malam:[/b] [b]Kewarasan Turun (Cemas)[/b]", "Foul air from the zombie hallway seeps through the vent above the door!\n\n[b]Night Risk:[/b] [b]Heavy Sanity Loss (Stressed)[/b]")
			current_room_event["penalty_desc"] = L("Cemas Berat (Uap Ventilasi)", "Severe Stress (Vent Fumes)")
		"short_circuit":
			current_room_event["title"] = L("TIKUS MENGGIGIT KABEL MEJA", "RATS CHEWING DESK WIRING")
			current_room_event["desc"] = L("Tikus menggigit kabel listrik di belakang meja hingga memercikkan bunga api!\n\n[b]Risiko Malam:[/b] %s [b]Terluka[/b]  &  [b]Barikade -10%%[/b]", "A rat gnawed electrical wires behind the desk, throwing dangerous sparks!\n\n[b]Night Risk:[/b] %s [b]Injured[/b]  &  [b]Barricade -10%%[/b]") % ico("medkit")
			current_room_event["penalty_desc"] = L("%s Terluka & Barikade -10%%", "%s Injured & Barricade -10%%") % ico("medkit")
		"mutant_rat":
			current_room_event["title"] = L("TIKUS TERINFEKSI VIRUS ZOMBIE", "INFECTED MUTANT RAT")
			current_room_event["desc"] = L("Tikus besar bermata merah pembawa virus zombie mencakar lemari makananmu!\n\n[b]Risiko Malam:[/b] %s [b]Terluka Parah[/b]  &  %s [b]Sup -1[/b]", "A huge red-eyed infected rat claws at your food cabinet!\n\n[b]Night Risk:[/b] %s [b]Heavy Injury[/b]  &  %s [b]Soup -1[/b]") % [ico("medkit"), ico("food")]
			current_room_event["penalty_desc"] = L("%s Terluka  &  %s Sup -1 (Tikus Zombie)", "%s Injured  &  %s Soup -1 (Mutant Rat)") % [ico("medkit"), ico("food")]
		"toxic_mold":
			current_room_event["title"] = L("SPORA JAMUR WABAH DI RAK", "PLAGUE SPORES ON SHELF")
			current_room_event["desc"] = L("Spora jamur hitam dan kutu wabah tumbuh di dekat penyimpanan logistik!\n\n[b]Risiko Malam:[/b] %s [b]Sup -1[/b]  &  %s [b]Terluka[/b]", "Black plague mold and mites are spreading beside your supply shelf!\n\n[b]Night Risk:[/b] %s [b]Soup -1[/b]  &  %s [b]Injured[/b]") % [ico("food"), ico("medkit")]
			current_room_event["penalty_desc"] = L("%s Sup -1  &  %s Terluka (Spora Wabah)", "%s Soup -1  &  %s Injured (Plague Spores)") % [ico("food"), ico("medkit")]
		"final_quake":
			current_room_event["title"] = L("DINDING RETAK & SERBUAN TIKUS", "CRACKED WALL & RAT SWARM")
			current_room_event["desc"] = L("Getaran kerumunan zombie di lantai bawah meretakkan dinding pipa dan memicu tikus masuk!\n\n[b]Risiko Malam:[/b] %s [b]Terluka[/b]  &  [b]Barikade -15%%[/b]", "Shocks from the zombie horde downstairs cracked the pipe wall and let rats inside!\n\n[b]Night Risk:[/b] %s [b]Injured[/b]  &  [b]Barricade -15%%[/b]") % ico("medkit")
			current_room_event["penalty_desc"] = L("%s Terluka & Barikade -15%%", "%s Injured & Barricade -15%%") % ico("medkit")

	var pipe_state := ("%d/%d" % [weapon_durability, max_weapon_durability]) if inventory["weapon"] else L("Patah", "Broken")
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
				msg = L("✓ Hama di Kamar 404 berhasil dibasmi dengan Racun Tikus!", "✓ Pests in Room 404 wiped out with Rat Poison!")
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

func play_game_console_with_score(score: int = 10) -> String:
	if is_game_over or is_victory:
		return ""
	if not inventory.get("game_console", true):
		return ""
	if game_played_today:
		var m := L("Baterai Game Portabel habis hari ini. Mainkan lagi besok!", "Handheld Console battery is empty today. Play again tomorrow!")
		notification_triggered.emit(m)
		return m
	game_played_today = true
	consume_action_point(1)
	var san_gain := clampi(20 + score * 2, 20, 38)
	sanity = clampi(sanity + san_gain, 0, 100)
	_refresh_status_flags()
	record_item_change(L("%s +%d%% Waras", "%s +%d%% Sanity") % [ico("game"), san_gain])
	var msg := L("🎮 Skor Konsol %d! Pikiran terasa jauh lebih tenang (+%d%% Waras)", "🎮 Console Score %d! Mind feels much steadier (+%d%% Sanity)") % [score, san_gain]
	last_action_note = msg
	save_game()
	state_updated.emit()
	notification_triggered.emit(msg)
	return msg

func play_game_console() -> String:
	return play_game_console_with_score(5)

func eat_food_from_shelf() -> String:
	if is_game_over or is_victory:
		return ""
	if inventory["food"] <= 0:
		var m := L("Stok Kaleng Sup habis!", "Out of Canned Soup!")
		notification_triggered.emit(m)
		return m
	if hunger >= 92 and not is_hungry:
		var m := L("Perutmu masih sangat kenyang, hemat makananmu!", "You're already full—save your food!")
		notification_triggered.emit(m)
		return m

	inventory["food"] -= 1
	hunger = clampi(hunger + 55, 0, 100)
	_refresh_status_flags()
	record_item_change(L("%s Sup -1", "%s Soup -1") % ico("food"))
	last_action_note = L("Makan 1 Kaleng Sup", "Ate 1 Can of Soup")
	save_game()
	state_updated.emit()
	notification_triggered.emit(L("🍲 Makan 1 Kaleng Sup (Kenyang)", "🍲 Ate 1 Can of Soup (Fed)"))
	return last_action_note

func drink_water_from_shelf() -> String:
	if is_game_over or is_victory:
		return ""
	if inventory["water"] <= 0:
		var m := L("Stok Botol Air habis!", "Out of Clean Water!")
		notification_triggered.emit(m)
		return m
	if thirst >= 92 and not is_thirsty:
		var m := L("Kamu belum haus, hemat persediaan airmu!", "You're not thirsty yet—save your water!")
		notification_triggered.emit(m)
		return m

	inventory["water"] -= 1
	thirst = clampi(thirst + 55, 0, 100)
	var sanity_gain := 18 if selected_character == "siska" else 10
	sanity = clampi(sanity + sanity_gain, 0, 100)
	_refresh_status_flags()
	record_item_change(L("%s Air -1", "%s Water -1") % ico("water"))
	last_action_note = L("Minum 1 Botol Air", "Drank 1 Water Bottle")
	save_game()
	state_updated.emit()
	notification_triggered.emit(L("💧 Minum 1 Botol Air (Segar, +%d Waras)", "💧 Drank 1 Water Bottle (Refreshed, +%d Sanity)") % sanity_gain)
	return last_action_note

func use_medkit_from_shelf() -> String:
	if is_game_over or is_victory:
		return ""
	if inventory["medkit"] <= 0:
		var m := L("Stok Kotak P3K habis!", "Out of Medkits!")
		notification_triggered.emit(m)
		return m
	if not is_injured and health >= 92:
		var m := L("Kondisi fisikmu sehat, simpan P3K untuk saat terluka.", "You're healthy—save the Medkit for injuries.")
		notification_triggered.emit(m)
		return m

	inventory["medkit"] -= 1
	var heal_amt := 80 if selected_character == "siska" else 60
	health = clampi(health + heal_amt, 0, 100)
	is_injured = false
	_refresh_status_flags()
	record_item_change(L("%s P3K -1", "%s Medkit -1") % ico("medkit"))
	last_action_note = L("Mengobati luka dengan P3K (+%d HP)", "Treated wounds with Medkit (+%d HP)") % heal_amt
	save_game()
	state_updated.emit()
	notification_triggered.emit(L("➕ Luka diobati dengan P3K (+%d HP)", "➕ Wounds treated with Medkit (+%d HP)") % heal_amt)
	return last_action_note

func has_dual_radio_routes() -> bool:
	return bool(quest_flags.get("has_vaccine_case", false)) and bool(quest_flags.get("has_roof_flare", false)) and stage >= 5

func _get_daily_radio_broadcast() -> String:
	if not bool(quest_flags.get("has_keycard_405", false)):
		return L("Siaran taktis menyebut Kartu Akses Lab 405 tertinggal di Laci Meja Kamar 401.", "Tactical broadcast reports Lab 405 Keycard was left inside Room 401's desk drawer.")
	if not bool(quest_flags.get("has_roof_flare", false)):
		return L("Frekuensi militer menyarankan mencari Suar & Kode Atap di Lemari Besi 401 atau Meja Lab 405.", "Military band advises locating the Roof Flare & Codes inside Safe 401 or Lab 405 Desk.")
	if not bool(quest_flags.get("has_bolt_cutter", false)):
		return L("Laporan teknisi menyebut Pemotong Rantai Baja berada di Ruang Teknisi Kamar 403.", "Technician log confirms a Steel Bolt Cutter sits in Room 403's Workshop.")
	if not bool(quest_flags.get("has_vaccine_case", false)):
		return L("Tim Hazmat masih mencari Koper Sampel Vaksin yang tersegel di Lab Kamar 405.", "Hazmat squad is still searching for the sealed Vaccine Sample Case inside Lab 405.")
	return L("Seluruh kanal darurat memantau atap apartemen. Jaga barikade hingga evakuasi tiba!", "All emergency bands are tracking the rooftop. Hold the barricade until extraction arrives!")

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
	sanity = clampi(sanity + 25, 0, 100)
	_refresh_status_flags()
	record_item_change(L("%s Sinyal Radio", "%s Radio Signal") % ico("radio"))
	var msg := ""
	var use_hazmat := (route_choice == "hazmat") or (route_choice == "auto" and bool(quest_flags.get("has_vaccine_case", false)))
	var use_heli := (route_choice == "helicopter") or (route_choice == "auto" and not use_hazmat and bool(quest_flags.get("has_roof_flare", false)))

	if use_hazmat and bool(quest_flags.get("has_vaccine_case", false)):
		quest_flags["hazmat_signal_sent"] = true
		msg = L("📻 KODE SAMPEL VAKSIN DITERIMA! Regu Ekstraksi Lapis Baja Hazmat menjemputmu malam ini (Klik Tempat Tidur)!", "📻 VACCINE CODE CONFIRMED! Armored Hazmat Extraction Squad will extract you tonight (Use Bed)!")
	elif use_heli and bool(quest_flags.get("has_roof_flare", false)):
		if stage >= 5:
			quest_flags["heli_signal_sent"] = true
			msg = L("📻 FREKUENSI & SUAR ATAP TERHUBUNG! Helikopter Penyelamat mendarat di atap malam ini (Klik Tempat Tidur)!", "📻 ROOFTOP CHOPPER LOCKED ON! Rescue Chopper lands on the roof tonight (Use Bed)!")
		else:
			msg = L("📻 Frekuensi Helikopter tersimpan! Helikopter baru masuk jangkauan atap mulai Day 5—bertahanlah!", "📻 Chopper frequency saved! Helicopter enters rooftop range starting Day 5—hang in there!")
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
		trigger_victory_state(
			L("EKSTRAKSI SAMPEL VAKSIN BERHASIL! (DAY %d)", "HAZMAT VACCINE EXTRACTION COMPLETE! (DAY %d)") % day,
			L("Sinyal verifikasi dari Radio Kamar 404 memandu kendaraan lapis baja Hazmat menerobos halaman gedung. Kamu dievakuasi dengan pengawalan ketat bersama Koper Sampel Vaksin yang menjadi harapan hidup seluruh kota!", "Your verified Radio signal guided armored Hazmat APCs through the courtyard. You were evacuated under armed escort with the Vaccine Case—humanity's last hope for the city!"),
			"hazmat",
			L("ENDING 2/5 • EKSTRAKSI MEDIS HAZMAT", "ENDING 2/5 • HAZMAT MEDICAL EXTRACTION"),
			"%s [color=#4ade80]✓ %s[/color]   ➔   %s [color=#4ade80]✓ %s[/color]   ➔   %s [color=#4ade80]✓ %s[/color]" % [
				ico("keycard", 18), L("Kartu Akses 405", "Keycard 405"),
				ico("vaccine", 18), L("Sampel Vaksin 405", "Vaccine Case 405"),
				ico("radio", 18), L("Sinyal Ekstraksi Hazmat", "Hazmat Signal Sent")
			]
		)
		return true
	if bool(quest_flags.get("heli_signal_sent", false)) and inventory.get("has_radio", false) and bool(quest_flags.get("has_roof_flare", false)):
		trigger_victory_state(
			L("EVAKUASI HELIKOPTER ATAP BERHASIL! (DAY %d)", "ROOFTOP HELICOPTER EVACUATION! (DAY %d)") % day,
			L("Kamu berlari ke atap Lantai 4 dan menyalakan Suar Merah tepat setelah memancarkan kode frekuensi Radio! Helikopter penyelamat militer menembus kepulan asap malam dan menarikmu naik meninggalkan kerumunan zombie di bawah!", "You sprinted to the 4th-floor roof and lit the Red Flare right after transmitting the Radio codes! A military chopper broke through the smoke and hoisted you out above the horde!"),
			"helicopter",
			L("ENDING 1/5 • EVAKUASI HELIKOPTER ATAP", "ENDING 1/5 • ROOFTOP CHOPPER RESCUE"),
			"%s [color=#4ade80]✓ %s[/color]   ➔   %s [color=#4ade80]✓ %s[/color]   ➔   %s [color=#4ade80]✓ %s[/color]" % [
				ico("radio", 18), L("Radio Darurat", "Emergency Radio"),
				ico("flare", 18), L("Suar & Frekuensi Atap", "Roof Flare & Codes"),
				ico("radio", 18), L("Pancaran Sinyal Atap", "Chopper Signal Sent")
			]
		)
		return true
	if stage >= max_stages:
		trigger_victory_state(
			L("PENYINTAS TERAKHIR HARI KE-30! (DAY %d)", "LAST SURVIVOR OF DAY 30! (DAY %d)") % day,
			L("Satu bulan penuh bertahan di balik barikade Kamar 404! Saat matahari pagi Hari ke-30 terbit, pasukan operasi pembersihan militer menyapu bersih seluruh lantai gedung dan menyambutmu keluar hidup-hidup!", "A full month survived behind Room 404's barricade! As dawn broke on Day 30, military cleanup squads swept the apartment building and brought you out alive!"),
			"day30",
			L("ENDING 4/5 • PENYINTAS LOCKDOWN 30 HARI", "ENDING 4/5 • 30-DAY LOCKDOWN SURVIVOR"),
			"%s [color=#4ade80]✓ %s[/color]   ➔   %s [color=#4ade80]✓ %s[/color]   ➔   %s [color=#4ade80]✓ %s[/color]" % [
				ico("food", 18), L("Bertahan Minggu 1", "Survived Week 1"),
				ico("pipe", 18), L("Bertahan Zona Merah", "Survived Red Zone"),
				ico("medkit", 18), L("Selamat Hingga Day 30", "Survived to Day 30")
			]
		)
		return true
	return false

func get_ending_routes_progress_bb() -> String:
	var r_parts: int = int(inventory.get("radio_parts", 0))
	var r1_s1: String = "[color=#15803d]✓ Radio[/color]" if inventory.get("has_radio", false) else ("[color=#92400e]○ %s[/color]" % (L("Rakit Radio (%d/3 Part)", "Build Radio (%d/3 Parts)") % r_parts))
	var r1_s2 := ("[color=#15803d]✓ %s[/color]" % L("Suar Atap", "Roof Flare")) if quest_flags.get("has_roof_flare", false) else ("[color=#92400e]○ %s[/color]" % L("Suar (401/405)", "Flare (401/405)"))
	var r1_s3 := ("[color=#15803d]✓ %s[/color]" % L("Sinyal Siap!", "Signal Ready!")) if quest_flags.get("heli_signal_sent", false) else ("[color=#92400e]○ Radio (Day 5+)[/color]")

	var r2_s1 := ("[color=#15803d]✓ %s[/color]" % L("Kartu 405", "Keycard 405")) if quest_flags.get("has_keycard_405", false) else ("[color=#92400e]○ %s[/color]" % L("Kartu (Meja 401)", "Card (401 Desk)"))
	var r2_s2 := ("[color=#15803d]✓ %s[/color]" % L("Vaksin", "Vaccine")) if quest_flags.get("has_vaccine_case", false) else ("[color=#92400e]○ %s[/color]" % L("Vaksin (Lab 405)", "Case (Lab 405)"))
	var r2_s3 := ("[color=#15803d]✓ %s[/color]" % L("Jemputan Siap!", "Escort Ready!")) if quest_flags.get("hazmat_signal_sent", false) else ("[color=#92400e]○ %s[/color]" % L("Lapor 405/Radio", "Deliver 405/Radio"))

	var nb_map := get_neighbor_402_name()
	var r3_s1 := ("[color=#15803d]✓ %s %s[/color]" % [L("Peta", "Map"), nb_map]) if quest_flags.get("has_sewer_map", false) else ("[color=#92400e]○ %s[/color]" % L("Bantu 402", "Help 402"))
	var r3_s2 := ("[color=#15803d]✓ %s[/color]" % L("Pemotong", "Cutter")) if quest_flags.get("has_bolt_cutter", false) else ("[color=#92400e]○ %s[/color]" % L("Alat (Kamar 403)", "Cutter (Room 403)"))
	var r3_s3 := ("[color=#15803d]✓ %s[/color]" % L("Siap Kabur!", "Ready to Flee!")) if (quest_flags.get("has_sewer_map", false) and quest_flags.get("has_bolt_cutter", false)) else ("[color=#92400e]○ %s[/color]" % L("Jemput di 402", "Meet at 402"))

	return (
		"[b]%s[/b]\n" % L("Tahapan Menuju Ending (4 Rute Keluar):", "Ending Route Progress (4 Escape Paths):") +
		"1. %s [b]%s:[/b] %s ➔ %s ➔ %s\n" % [ico("flare", 16), L("Helikopter", "Helicopter"), r1_s1, r1_s2, r1_s3] +
		"2. %s [b]%s:[/b] %s ➔ %s ➔ %s\n" % [ico("vaccine", 16), L("Vaksin Hazmat", "Hazmat Vaccine"), r2_s1, r2_s2, r2_s3] +
		"3. %s [b]%s:[/b] %s ➔ %s ➔ %s\n" % [ico("cutter", 16), L("Terowongan 402", "Tunnel 402"), r3_s1, r3_s2, r3_s3] +
		"4. %s [b]%s:[/b] %s" % [ico("pipe", 16), L("Lockdown Penuh", "Full Lockdown"), L("Bertahan hidup hingga [b]Day 30[/b] (Sekarang Day %d)", "Survive all the way to [b]Day 30[/b] (Now Day %d)") % day]
	)

# =========================================================================
# SISTEM EKSPLORASI INTERAKTIF DALAM RUANGAN, NOISE METER, & KAMAR BERKEMBANG
# =========================================================================
func get_corridor_door_badge(room_id: String) -> String:
	match room_id:
		"401":
			return "✓" if int(room_visit_counts.get("401", 0)) > 0 else ""
		"402":
			if quest_flags.get("has_sewer_map", false) and quest_flags.get("has_bolt_cutter", false):
				return "❗"
			return "✓" if int(room_visit_counts.get("402", 0)) > 0 else ""
		"403":
			return "✓" if int(room_visit_counts.get("403", 0)) > 0 else ""
		"405":
			if not quest_flags.get("unlocked_405", false):
				return "💳" if quest_flags.get("has_keycard_405", false) else "🔒"
			if quest_flags.get("has_vaccine_case", false):
				return "❗"
			return "🔓"
	return ""

func get_corridor_door_hint(room_id: String) -> String:
	var nb_n := get_neighbor_402_name()
	match room_id:
		"401":
			var v401 := int(room_visit_counts.get("401", 0))
			if v401 == 0:
				return L("🚪 Kamar 401 — Pintu sedikit terbuka & gelap. Geledah dapur, meja dokumen, & loker terkunci.", "🚪 Room 401 — Door slightly ajar & dark. Search kitchen, document desk, & locked safe.")
			return L("🚪 Kamar 401 (Kunjungan #%d) — Ruangan berubah menjadi tempat persembunyian gelap dengan sisa barang baru.", "🚪 Room 401 (Visit #%d) — Turned into a dark hideout holding fresh leftover loot.") % (v401 + 1)
		"402":
			if quest_flags.get("has_sewer_map", false) and quest_flags.get("has_bolt_cutter", false):
				return L("🚪 Kamar 402 — 🔓 RUTE TEROWONGAN LENGKAP! Ketuk untuk mengajak %s kabur keluar gedung!", "🚪 Room 402 — 🔓 TUNNEL ROUTE READY! Knock to escape the building with %s!") % nb_n
			elif quest_flags.get("has_sewer_map", false):
				return L("🚪 Kamar 402 — %s menunggu Pemotong Rantai dari Kamar 403 (bisa barter / berobat).", "🚪 Room 402 — %s waits for the Bolt Cutter from Room 403 (can trade or heal).") % nb_n
			return L("🚪 Kamar 402 — Tampak celah cahaya lampu darurat penghuni dari bawah pintu.", "🚪 Room 402 — Warm emergency light shines faintly beneath the door crack.")
		"403":
			var v403 := int(room_visit_counts.get("403", 0))
			if not quest_flags.get("has_bolt_cutter", false):
				return L("🚪 Kamar 403 — Ruang teknisi gelap penuh bekas cakaran. Ada meja perkakas berat & loker dirantai.", "🚪 Room 403 — Dark workshop covered in claw marks. Holds a workbench & chained locker.")
			return L("🚪 Kamar 403 (Kunjungan #%d) — Gelap & rawan sergapan zombie, menyimpan peti P3K & logistik.", "🚪 Room 403 (Visit #%d) — Dark and ambush-prone, hiding medical crates & rations.") % (v403 + 1)
		"405":
			if not quest_flags.get("unlocked_405", false):
				if quest_flags.get("has_keycard_405", false):
					return L("💳 Kamar 405 — Kartu Akses 405 siap! Klik untuk membuka segel Lab Pos Karantina.", "💳 Room 405 — Keycard 405 ready! Click to unseal Quarantine Lab Post.")
				return L("🔒 Kamar 405 — Disegel magnetik Karantina! Cari Kartu Akses 405 di Kamar 401 (atau bobol 2 Perkakas).", "🔒 Room 405 — Magnetically sealed! Find Keycard 405 in Room 401 (or force with 2 Toolkits).")
			if quest_flags.get("has_vaccine_case", false):
				return L("🚪 Kamar 405 — 🧬 REGU EKSTRAKSI HAZMAT SIAGA! Serahkan Koper Sampel Vaksin untuk Evakuasi!", "🚪 Room 405 — 🧬 HAZMAT SQUAD STANDING BY! Deliver the Vaccine Sample Case for Evacuation!")
			return L("🔓 Kamar 405 — Lab Pos Karantina terbuka! Masuk untuk mencari Koper Sampel Vaksin.", "🔓 Room 405 — Quarantine Lab is open! Enter to locate the Vaccine Sample Case.")
		"corridor":
			return L("📦 Pos Jaga & Troli Logistik Koridor — Masuk untuk menggeledah troli medis, meja jaga, & loker.", "📦 Guard Post & Hallway Supply Trolley — Search medical cart, security desk, & locker.")
	return ""

func try_open_corridor_target(target_id: String, with_weapon: bool) -> Dictionary:
	if is_game_over or is_victory:
		return {}

	if target_id == "405" and not bool(quest_flags.get("unlocked_405", false)):
		if bool(quest_flags.get("has_keycard_405", false)):
			quest_flags["unlocked_405"] = true
			notification_triggered.emit(L("💳 Kartu Akses 405 diterima! Segel magnetik Pos Karantina terbuka!", "💳 Keycard 405 accepted! Quarantine Post magnetic lock disengaged!"))
			return start_room_exploration("405", with_weapon)
		else:
			return {
				"mode": "locked_405",
				"can_force": int(inventory.get("toolkit", 0)) >= 2,
				"msg": L("🔒 Pintu Kamar 405 disegel magnetik Karantina!\n• Cari Kartu Akses 405 di Laci Meja Kamar 401, ATAU\n• Bobol paksa segelnya menggunakan 2 Kotak Perkakas.", "🔒 Door 405 is magnetically sealed by Quarantine!\n• Find Keycard 405 inside Room 401's desk drawer, OR\n• Force the lock using 2 Toolkits.")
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
	notification_triggered.emit(L("🧰 Segel Kamar 405 berhasil dibobol paksa dengan 2 Perkakas!", "🧰 Door 405 lock breached using 2 Toolkits!"))
	return start_room_exploration("405", with_weapon)

func start_room_exploration(room_id: String, with_weapon: bool) -> Dictionary:
	_mark_door_used_keep_daytime_for_vn()
	visited_rooms[room_id] = true
	var v_count := int(room_visit_counts.get(room_id, 0))
	var base_noise := clampi(12 + v_count * 8 + (get_current_level() - 1) * 5, 10, 40)

	var title_str := ""
	var bg_svg := ""
	var spots: Array[Dictionary] = []

	match room_id:
		"401":
			title_str = L("KAMAR 401 — APARTEMEN GELAP", "ROOM 401 — DARKENED APARTMENT") if v_count == 0 else L("KAMAR 401 — SARANG PENGUNGSI LAMA", "ROOM 401 — ABANDONED HIDEOUT")
			bg_svg = "res://assets/backgrounds/explore_room_401.svg"
			spots = [
				{ "name": L("🗄️ Kulkas & Dapur", "🗄️ Fridge & Kitchen"), "hint": L("Cari sisa makanan kaleng & botol air (+22% Bising)", "Check for canned food & clean water (+22% Noise)"), "locked": false, "searched": false, "noise_add": 22, "pool": "kitchen" },
				{ "name": L("🗂️ Laci Meja Dokumen", "🗂️ Document Desk Drawer"), "hint": (L("Tampak kartu kuning menyembul di laci (+20% Bising)", "A yellow keycard peeks out of the drawer (+20% Noise)") if not quest_flags.get("has_keycard_405", false) else L("Geledah laci catatan & laci obat (+20% Bising)", "Search notes & medicine drawers (+20% Noise)")), "locked": false, "searched": false, "noise_add": 20, "pool": "desk_401" },
				{ "name": L("🔒 Lemari Besi Terkunci", "🔒 Locked Iron Safe"), "hint": L("Pakai 1 Perkakas (Senyap) atau Bongkar Paksa (+42% Bising)", "Use 1 Toolkit (Silent) or Pry Open (+42% Noise)"), "locked": true, "searched": false, "noise_add": 42, "pool": "safe_401" },
				{ "name": L("🎒 Ransel Pojok Gelap", "🎒 Dark Corner Backpack"), "hint": L("Tas besar di dekat pintu kamar mandi (+26% Bising)", "Heavy pack near the bathroom door (+26% Noise)"), "locked": false, "searched": false, "noise_add": 26, "pool": "bag_general" }
			]
		"403":
			title_str = L("KAMAR 403 — RUANG TEKNISI GELAP", "ROOM 403 — DARK WORKSHOP") if v_count == 0 else L("KAMAR 403 — ZONA CAKARAN ZOMBIE", "ROOM 403 — CLAW-SCARRED ZONE")
			bg_svg = "res://assets/backgrounds/explore_room_403.svg"
			spots = [
				{ "name": L("📦 Rak Besi Logistik", "📦 Steel Supply Rack"), "hint": L("Periksa kotak ransum di rak besi (+24% Bising)", "Check ration boxes on the steel rack (+24% Noise)"), "locked": false, "searched": false, "noise_add": 24, "pool": "shelf_403" },
				{ "name": L("🧰 Meja Kerja Teknisi", "🧰 Technician Workbench"), "hint": (L("Ada alat Pemotong Rantai Baja di atas meja (+22% Bising)", "A Steel Bolt Cutter sits atop the bench (+22% Noise)") if not quest_flags.get("has_bolt_cutter", false) else L("Cari sisa perkakas & racun hama (+22% Bising)", "Search spare tools & pest poison (+22% Noise)")), "locked": false, "searched": false, "noise_add": 22, "pool": "bench_403" },
				{ "name": L("🔒 Loker Darurat Dirantai", "🔒 Chained Emergency Locker"), "hint": L("Pakai 1 Perkakas (Senyap) atau Bongkar Paksa (+44% Bising)", "Use 1 Toolkit (Silent) or Force Open (+44% Noise)"), "locked": true, "searched": false, "noise_add": 44, "pool": "locker_403" },
				{ "name": L("➕ Peti Medis Sudut", "➕ Corner Medical Crate"), "hint": L("Peti darurat di sudut tergelap ruangan (+26% Bising)", "Emergency crate in the darkest corner (+26% Noise)"), "locked": false, "searched": false, "noise_add": 26, "pool": "med_crate" }
			]
		"405":
			title_str = L("KAMAR 405 — LAB POS KARANTINA", "ROOM 405 — QUARANTINE LAB POST")
			bg_svg = "res://assets/backgrounds/explore_room_405.svg"
			spots = [
				{ "name": L("🧪 Kulkas Serum Medis", "🧪 Medical Serum Fridge"), "hint": L("Ambil stok P3K & air steril (+20% Bising)", "Take Medkits & sterile water (+20% Noise)"), "locked": false, "searched": false, "noise_add": 20, "pool": "med_crate" },
				{ "name": L("💻 Meja Komando Evakuasi", "💻 Evacuation Command Desk"), "hint": L("Dokumen frekuensi helikopter & suar (+20% Bising)", "Chopper frequency logs & flares (+20% Noise)"), "locked": false, "searched": false, "noise_add": 20, "pool": "desk_405" },
				{ "name": L("🔒 Pedestal Koper Vaksin", "🔒 Vaccine Case Pedestal"), "hint": L("Koper Bio-Riset Terkunci! (1 Perkakas / Bongkar Paksa)", "Locked Bio-Research Case! (1 Toolkit / Force)"), "locked": true, "searched": false, "noise_add": 40, "pool": "vaccine_405" },
				{ "name": L("📦 Peti Ransum Hazmat", "📦 Hazmat Ration Crate"), "hint": L("Persediaan makanan & disinfektan (+24% Bising)", "Emergency food & disinfectant crate (+24% Noise)"), "locked": false, "searched": false, "noise_add": 24, "pool": "kitchen" }
			]
		_:
			title_str = L("POS JAGA & TROLI KORIDOR LANTAI 4", "4TH FLOOR GUARD POST & TROLLEY")
			bg_svg = "res://assets/backgrounds/explore_corridor_depot.svg"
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

	match pool:
		"desk_401":
			if not bool(quest_flags.get("has_keycard_405", false)):
				quest_flags["has_keycard_405"] = true
				q_list.append(L("💳 Kartu Akses 405", "💳 Keycard 405"))
				record_item_change(L("%s Kartu 405", "%s Keycard 405") % ico("keycard"))
				found_parts.append(L("💳 KARTU AKSES KAMAR 405 (Tahap 1 Rute Vaksin!)", "💳 ROOM 405 ACCESS KEYCARD (Vaccine Route Step 1!)"))
			bag["rat_poison"] = int(bag["rat_poison"]) + 1
			found_parts.append(L("+1 Racun Hama", "+1 Pest Poison"))
		"safe_401":
			if not bool(quest_flags.get("has_roof_flare", false)):
				quest_flags["has_roof_flare"] = true
				q_list.append(L("🧨 Suar & Kode Atap", "🧨 Roof Flare & Codes"))
				record_item_change(L("%s Suar Atap", "%s Roof Flare") % ico("flare"))
				found_parts.append(L("🧨 SUAR & KODE FREKUENSI ATAP (Tahap 2 Rute Helikopter!)", "🧨 ROOFTOP FLARE & CODES (Chopper Route Step 2!)"))
			bag["medkit"] = int(bag["medkit"]) + 1
			bag["food"] = int(bag["food"]) + 1
			found_parts.append(L("+1 P3K & +1 Sup", "+1 Medkit & +1 Soup"))
		"bench_403":
			if not bool(quest_flags.get("has_bolt_cutter", false)):
				quest_flags["has_bolt_cutter"] = true
				q_list.append(L("⛓️ Pemotong Rantai", "⛓️ Bolt Cutter"))
				record_item_change(L("%s Pemotong Rantai", "%s Bolt Cutter") % ico("cutter"))
				found_parts.append(L("⛓️ PEMOTONG RANTAI BAJA (Tahap 2 Rute Terowongan!)", "⛓️ STEEL BOLT CUTTER (Tunnel Route Step 2!)"))
			bag["toolkit"] = int(bag["toolkit"]) + 1
			found_parts.append(L("+1 Perkakas", "+1 Toolkit"))
		"locker_403":
			if not bool(inventory.get("has_radio", false)) and int(inventory.get("radio_parts", 0)) < 3:
				inventory["radio_parts"] = mini(3, int(inventory.get("radio_parts", 0)) + 2)
				var rp_now: int = int(inventory["radio_parts"])
				q_list.append(L("📻 Komponen Radio (%d/3)", "📻 Radio Modules (%d/3)") % rp_now)
				record_item_change(L("%s Part Radio (%d/3)", "%s Radio Parts (%d/3)") % [ico("radio"), rp_now])
				found_parts.append(L("📻 PECAHAN MODUL RADIO (%d/3 — Rakit di Meja Rakit Kamar 404!)", "📻 RADIO CIRCUIT MODULES (%d/3 — Assemble at Room 404 Workbench!)") % rp_now)
			else:
				bag["medkit"] = int(bag["medkit"]) + 1
				bag["toolkit"] = int(bag["toolkit"]) + 1
				found_parts.append(L("+1 P3K & +1 Perkakas", "+1 Medkit & +1 Toolkit"))
		"desk_405":
			if not bool(quest_flags.get("has_roof_flare", false)):
				quest_flags["has_roof_flare"] = true
				q_list.append(L("🧨 Suar & Kode Atap", "🧨 Roof Flare & Codes"))
				record_item_change(L("%s Suar Atap", "%s Roof Flare") % ico("flare"))
				found_parts.append(L("🧨 SUAR & KODE FREKUENSI ATAP (Tahap 2 Rute Helikopter!)", "🧨 ROOFTOP FLARE & CODES (Chopper Route Step 2!)"))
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
				found_parts.append(L("📻 ANTENA & PAPAN SIRKUIT RADIO (%d/3 — Siap Dirakit di Meja Rakit!)", "📻 RADIO ANTENNA & PCB (%d/3 — Ready at Workbench!)") % rp_now)
			elif not bool(quest_flags.get("has_keycard_405", false)) and stage >= 3:
				quest_flags["has_keycard_405"] = true
				q_list.append(L("💳 Kartu Akses 405", "💳 Keycard 405"))
				record_item_change(L("%s Kartu 405", "%s Keycard 405") % ico("keycard"))
				found_parts.append(L("💳 KARTU AKSES 405 CADANGAN!", "💳 SPARE KEYCARD 405!"))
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

	var find_msg := L("✓ %s: Ditemukan %s%s", "✓ %s: Found %s%s") % [str(sp["name"]), ", ".join(found_parts), tool_note]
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

	var triggered_encounter := false
	if ambush_prob > 0.0 and randf() < ambush_prob:
		triggered_encounter = true
		var is_bandit := (randf() < 0.28 and str(active_explore["room_id"]) != "405")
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
		var summary := finish_room_exploration(L("Kamu mengecoh %s dengan gesit%s dan berlari selamat kembali ke Kamar 404!", "You outsmarted the %s%s and sprinted safely back into Room 404!") % [enemy_name, dropped_note])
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
		var prefix_txt := (L("Kamu terlambat bereaksi saat %s menerjang dan terpaksa menerobos kabur (-%d%% HP)!", "You reacted too slowly when the %s lunged and had to force your way out (-%d%% HP)!") if tactic == "timeout" else L("Kamu menerobos hadangan %s sambil memeluk seluruh jarahanmu, namun lenganmu terluka (-%d%% HP)!", "You barged past the %s clutching all your loot, taking a deep wound (-%d%% HP)!")) % [enemy_name, final_dmg]
		var summary := finish_room_exploration(prefix_txt)
		return { "exit_room": true, "msg": summary }

func apply_corridor_chase_outcome(escaped: bool, hits_taken: int = 0) -> String:
	if active_explore.is_empty():
		return ""
	if escaped:
		return finish_room_exploration(L("⚡ Waktu penggeledahan habis! Seekor zombie mengejarmu di lorong gelap, namun kamu berhasil mengelak dan mengunci Pintu 404 tepat waktu!", "⚡ Scavenge timer ran out! A zombie chased you down the dark hallway, but you dodged clear and bolted Door 404 just in time!"))
	var raw_dmg: int = 14 + maxi(1, hits_taken) * 5
	var final_dmg: int = apply_combat_damage(raw_dmg)
	health = clampi(health - final_dmg, 0, 100)
	is_injured = true
	record_item_change(L("%s Terluka (-%d%% HP)", "%s Injured (-%d%% HP)") % [ico("medkit"), final_dmg])
	var bag: Dictionary = active_explore.get("bag", {})
	var dropped_str: String = ""
	for k in ["food", "water", "rat_poison", "toolkit", "medkit"]:
		if int(bag.get(k, 0)) > 0:
			bag[k] = int(bag[k]) - 1
			dropped_str = L(" & 1 barang jarahan terjatuh", " & 1 looted item dropped")
			break
	if _check_immediate_death(L("Kamu tertangkap kejaran zombie di lorong Lantai 4 saat waktu eksplorasi habis.", "You were caught by a pursuing zombie in the 4th-floor corridor after staying too long.")):
		active_explore.clear()
		return ""
	return finish_room_exploration(L("🧟 Waktu habis & zombie menerkammu di lorong (-%d%% HP%s) sebelum kamu membanting Pintu 404!", "🧟 Out of time—a zombie clawed you during the hallway chase (-%d%% HP%s) before you slammed Door 404!") % [final_dmg, dropped_str])

func finish_room_exploration(custom_prefix: String = "") -> String:
	if active_explore.is_empty():
		consume_action_point(1)
		save_game()
		state_updated.emit()
		return ""

	var r_id: String = str(active_explore.get("room_id", "401"))
	room_visit_counts[r_id] = int(room_visit_counts.get(r_id, 0)) + 1
	run_stats["rooms_explored"] = int(run_stats.get("rooms_explored", 0)) + 1
	var bag: Dictionary = active_explore["bag"]

	var gained_labels: Array[String] = []
	for q in active_explore.get("quest_found", []):
		gained_labels.append(str(q))

	if int(bag.get("food", 0)) > 0:
		var c := int(bag["food"])
		inventory["food"] += c
		record_item_change(L("%s Sup +%d", "%s Soup +%d") % [ico("food"), c])
		gained_labels.append(L("Sup +%d", "Soup +%d") % c)
	if int(bag.get("water", 0)) > 0:
		var c := int(bag["water"])
		inventory["water"] += c
		record_item_change(L("%s Air +%d", "%s Water +%d") % [ico("water"), c])
		gained_labels.append(L("Air +%d", "Water +%d") % c)
	if int(bag.get("medkit", 0)) > 0:
		var c := int(bag["medkit"])
		inventory["medkit"] += c
		record_item_change(L("%s P3K +%d", "%s Medkit +%d") % [ico("medkit"), c])
		gained_labels.append(L("P3K +%d", "Medkit +%d") % c)
	if int(bag.get("rat_poison", 0)) > 0:
		var c := int(bag["rat_poison"])
		inventory["rat_poison"] += c
		record_item_change(L("%s Racun +%d", "%s Poison +%d") % [ico("poison"), c])
		gained_labels.append(L("Racun +%d", "Poison +%d") % c)
	if int(bag.get("toolkit", 0)) > 0:
		var c := int(bag["toolkit"])
		inventory["toolkit"] += c
		record_item_change(L("%s Perkakas +%d", "%s Toolkit +%d") % [ico("toolkit"), c])
		gained_labels.append(L("Alat +%d", "Tool +%d") % c)

	var loot_txt := (L("Membawa pulang: ", "Brought back: ") + ", ".join(gained_labels)) if not gained_labels.is_empty() else L("Pulang tanpa tambahan barang.", "Returned empty-handed.")
	var room_label := (L("Koridor Lantai 4", "Floor 4 Corridor") if r_id == "corridor" else L("Kamar ", "Room ") + r_id)
	diary_mode = "custom"
	if custom_prefix.is_empty():
		morning_diary_text = L("Kamu menjelajahi %s dengan senter dan kembali aman ke Kamar 404. %s", "You swept %s by flashlight and made it back to Room 404. %s") % [room_label, loot_txt]
	else:
		morning_diary_text = "%s (%s)" % [custom_prefix, loot_txt]

	consume_action_point(1)
	var time_prefix := "🌙 " if is_night_time else "🌤️ "
	var toast_msg := "%s%s: %s" % [time_prefix, room_label, loot_txt]
	last_action_note = toast_msg
	active_explore.clear()
	_refresh_room_event_labels()
	save_game()
	state_updated.emit()
	return toast_msg

# =========================================================================
# INTERAKSI PINTU SIANG HARI (PERCAKAPAN TETANGGA TETAP SIANG SAMPAI SELESAI!)
# =========================================================================
func perform_corridor_loot(with_weapon: bool) -> Dictionary:
	if is_game_over or is_victory:
		return {}
	_transition_to_night_after_door()
	var can_use_weapon: bool = with_weapon and bool(inventory["weapon"])
	var cfg := get_stage_config()
	var safe_chance: float = float(cfg["loot_safe_chance"])
	var rare_chance: float = float(cfg["loot_rare_chance"])
	var ambush_dmg: int = int(cfg["ambush_damage"])

	var roll := randf()
	var result := { "title": "LOOTING KORIDOR", "desc": "", "open_vn": false, "vn_data": {} }

	if roll < safe_chance:
		inventory["food"] += 1
		inventory["water"] += 1
		inventory["rat_poison"] += 1
		record_item_change("%s %s +1" % [ico("food"), L("Sup", "Soup")])
		record_item_change("%s %s +1" % [ico("water"), L("Air", "Water")])
		record_item_change("%s %s +1" % [ico("poison"), L("Racun", "Poison")])
		morning_diary_text = L("Kamu menyelinap ke koridor Lantai 4 hingga petang dan berhasil mengamankan makanan, air bersih, serta racun hama dari troli darurat.", "You crept into the 4th-floor corridor and secured soup, clean water, and rat poison from the emergency trolley.")
		result["desc"] = L("🌙 Looting Koridor: +1 Sup, +1 Air, +1 Racun", "🌙 Corridor Loot: +1 Soup, +1 Water, +1 Poison")
	elif roll < rare_chance:
		if not inventory.get("has_radio", false) and stage >= 2:
			inventory["has_radio"] = true
			inventory["toolkit"] += 1
			record_item_change("%s Radio +1" % ico("radio"))
			record_item_change("%s %s +1" % [ico("toolkit"), L("Perkakas", "Toolkit")])
			morning_diary_text = L("Di dekat pos jaga koridor yang ditinggalkan petugas, kamu menemukan 1 unit Radio Darurat utuh beserta kotak perkakas! Radio kini terpasang di meja Kamar 404.", "Near an abandoned guard desk in the corridor, you found an intact Emergency Radio and a toolkit! The radio is now set up on Room 404's table.")
			result["desc"] = L("🌙 Ditemukan Radio Darurat Utuh & +1 Perkakas!", "🌙 Found Intact Emergency Radio & +1 Toolkit!")
		else:
			inventory["medkit"] += 1
			inventory["water"] += 1
			record_item_change("%s P3K +1" % ico("medkit"))
			record_item_change("%s %s +1" % [ico("water"), L("Air", "Water")])
			morning_diary_text = L("Kamu membongkar loker darurat koridor Lantai 4 sebelum malam tiba dan membawa pulang kotak P3K serta botol air.", "You pried open a hallway emergency locker and brought back a first-aid kit and clean water.")
			result["desc"] = L("🌙 Looting Loker: +1 P3K & +1 Air", "🌙 Locker Loot: +1 Medkit & +1 Water")
	else:
		if can_use_weapon:
			var wear_note := _consume_weapon_durability()
			inventory["food"] += 1
			record_item_change("%s %s +1" % [ico("food"), L("Sup", "Soup")])
			morning_diary_text = L("Seekor zombie menerjang dari balik pilar koridor! Kamu menghantamnya dengan Pipa Besi hingga tumbang dan merebut tas ransum di dekatnya.", "A zombie lunged from behind a pillar! You downed it with the Iron Pipe and grabbed a supply pouch nearby.")
			result["desc"] = L("🌙 Zombie Koridor Dilumpuhkan: +1 Sup%s", "🌙 Hallway Zombie Downed: +1 Soup%s") % wear_note
		else:
			health = clampi(health - ambush_dmg, 0, 100)
			is_injured = true
			record_item_change("%s %s" % [ico("medkit"), L("Terluka", "Injured")])
			morning_diary_text = L("Kamu keluar ke koridor tanpa senjata! Seekor zombie menyergap dan mencakar lenganmu sebelum kamu berhasil lari masuk kembali ke Kamar 404.", "You stepped into the corridor unarmed! A zombie ambushed and clawed your arm before you bolted back into Room 404.")
			result["desc"] = L("🌙 Diserang Zombie di Koridor! (Terluka)", "🌙 Ambushed by Zombie in Corridor! (Injured)")
			if _check_immediate_death(L("Kamu kehabisan darah akibat serangan zombie di koridor Lantai 4.", "You bled out after a zombie ambush in the 4th-floor corridor.")):
				return result

	last_action_note = result["desc"]
	_refresh_room_event_labels()
	save_game()
	state_updated.emit()
	return result

func visit_neighbor_room(room_number: String, with_weapon: bool) -> Dictionary:
	if is_game_over or is_victory:
		return {}
	visited_rooms[room_number] = true
	var can_use_weapon: bool = with_weapon and bool(inventory["weapon"])
	var ambush_dmg: int = int(get_stage_config()["ambush_damage"])

	if room_number == "402":
		# Tetap siang selama mengobrol di Kamar 402!
		_mark_door_used_keep_daytime_for_vn()
		return {
			"open_vn": true,
			"vn_data": _build_vn_tree("day_room_402")
		}
	elif room_number == "405":
		# Tetap siang selama mengobrol di Kamar 405!
		_mark_door_used_keep_daytime_for_vn()
		return {
			"open_vn": true,
			"vn_data": _build_vn_tree("day_room_405")
		}
	elif room_number == "401":
		var r401 := randf()
		if r401 < 0.45:
			_transition_to_night_after_door()
			inventory["food"] += 1
			inventory["water"] += 1
			inventory["toolkit"] += 1
			record_item_change("%s %s +1" % [ico("food"), L("Sup", "Soup")])
			record_item_change("%s %s +1" % [ico("water"), L("Air", "Water")])
			record_item_change("%s %s +1" % [ico("toolkit"), L("Perkakas", "Toolkit")])
			morning_diary_text = L("Kamu memeriksa Kamar 401 hingga menjelang petang. Penghuninya sudah lama mengungsi, menyisakan makanan, air, dan perkakas di dapur.", "You searched Room 401. Its residents fled days ago, leaving soup, water, and tools behind in the kitchen.")
			var msg := L("🌙 Kamar 401: +1 Sup, +1 Air, +1 Perkakas", "🌙 Room 401: +1 Soup, +1 Water, +1 Toolkit")
			last_action_note = msg
			_refresh_room_event_labels()
			save_game()
			state_updated.emit()
			return { "open_vn": false, "title": L("KAMAR 401", "ROOM 401"), "desc": msg }
		elif r401 < 0.75:
			_transition_to_night_after_door()
			if can_use_weapon:
				var wear_note := _consume_weapon_durability()
				inventory["food"] += 1
				inventory["rat_poison"] += 1
				record_item_change("%s %s +1" % [ico("food"), L("Sup", "Soup")])
				record_item_change("%s %s +1" % [ico("poison"), L("Racun", "Poison")])
				morning_diary_text = L("Saat membuka Kamar 401, seekor zombie penghuni lama menerjang dari balik lemari! Kamu melumpuhkannya dengan Pipa Besi dan mengamankan isi kamar.", "Upon entering Room 401, an infected resident lunged from the closet! You downed it with your Iron Pipe and secured the supplies.")
				var msg := L("🌙 Zombie Kamar 401 Dilumpuhkan: +1 Sup & +1 Racun%s", "🌙 Room 401 Zombie Downed: +1 Soup & +1 Poison%s") % wear_note
				last_action_note = msg
				_refresh_room_event_labels()
				save_game()
				state_updated.emit()
				return { "open_vn": false, "title": L("KAMAR 401", "ROOM 401"), "desc": msg }
			else:
				health = clampi(health - ambush_dmg, 0, 100)
				is_injured = true
				record_item_change("%s %s" % [ico("medkit"), L("Terluka", "Injured")])
				morning_diary_text = L("Saat membuka Kamar 401 tanpa senjata, seekor zombie ganas menerjang dan mencakar lenganmu hingga terluka!", "You entered Room 401 unarmed and a vicious zombie lunged and clawed your arm!")
				var msg := L("🌙 Diserang Zombie di Kamar 401! (Terluka)", "🌙 Attacked by Zombie in Room 401! (Injured)")
				last_action_note = msg
				if _check_immediate_death(L("Kamu tewas akibat serangan zombie saat memeriksa Kamar 401 tanpa senjata.", "You died from a zombie attack while searching Room 401 unarmed.")):
					return { "open_vn": false, "title": L("KAMAR 401", "ROOM 401"), "desc": msg }
				save_game()
				state_updated.emit()
				return { "open_vn": false, "title": L("KAMAR 401", "ROOM 401"), "desc": msg }
		else:
			_mark_door_used_keep_daytime_for_vn()
			return {
				"open_vn": true,
				"vn_data": _build_vn_tree("day_room_bandit")
			}
	else:
		if randf() < 0.60:
			_transition_to_night_after_door()
			if can_use_weapon:
				var wear_note := _consume_weapon_durability()
				inventory["medkit"] += 1
				inventory["water"] += 1
				record_item_change("%s P3K +1" % ico("medkit"))
				record_item_change("%s %s +1" % [ico("water"), L("Air", "Water")])
				morning_diary_text = L("Seekor zombie terkurung di Kamar 403 yang gelap! Kamu menghantamnya dengan Pipa Besi dan mengambil kotak P3K serta air bersih.", "A zombie was trapped inside dark Room 403! You struck it down with the Iron Pipe and retrieved a first-aid kit and water.")
				var msg := L("🌙 Zombie Kamar 403 Dilumpuhkan: +1 P3K & +1 Air%s", "🌙 Room 403 Zombie Downed: +1 Medkit & +1 Water%s") % wear_note
				last_action_note = msg
				_refresh_room_event_labels()
				save_game()
				state_updated.emit()
				return { "open_vn": false, "title": L("KAMAR 403", "ROOM 403"), "desc": msg }
			else:
				health = clampi(health - ambush_dmg, 0, 100)
				is_injured = true
				record_item_change("%s %s" % [ico("medkit"), L("Terluka", "Injured")])
				morning_diary_text = L("Kamu membuka Kamar 403 dengan tangan kosong! Seekor zombie di balik pintu langsung mencakar bahumu sebelum kamu kabur ke Kamar 404.", "You opened Room 403 empty-handed! A lurking zombie slashed your shoulder before you escaped back into Room 404.")
				var msg := L("🌙 Diserang Zombie di Kamar 403! (Terluka)", "🌙 Attacked by Zombie in Room 403! (Injured)")
				last_action_note = msg
				if _check_immediate_death(L("Luka gigitan zombie di Kamar 403 merenggut nyawamu.", "A zombie bite inside Room 403 ended your life.")):
					return { "open_vn": false, "title": L("KAMAR 403", "ROOM 403"), "desc": msg }
				save_game()
				state_updated.emit()
				return { "open_vn": false, "title": L("KAMAR 403", "ROOM 403"), "desc": msg }
		else:
			_mark_door_used_keep_daytime_for_vn()
			return {
				"open_vn": true,
				"vn_data": _build_vn_tree("day_room_bandit")
			}

func reinforce_door_with_hammer(bar_gain: int, thumb_hurt: bool = false) -> String:
	if is_game_over or is_victory:
		return ""
	_transition_to_night_after_door()
	var clean_gain: int = clampi(bar_gain, 15, 45)
	barricade = clampi(barricade + clean_gain, 0, 100)
	var thumb_msg: String = ""
	if thumb_hurt and health > 4:
		health = maxi(1, health - 3)
		thumb_msg = L(" (Jari sempat terketuk palu -3% HP)", " (Thumb grazed by hammer -3% HP)")
	var weapon_msg: String = ""
	if not inventory["weapon"] or weapon_durability < max_weapon_durability:
		inventory["weapon"] = true
		weapon_durability = mini(max_weapon_durability, weapon_durability + 1)
		record_item_change(L("%s Pipa %d/%d", "%s Pipe %d/%d") % [ico("pipe"), weapon_durability, max_weapon_durability])
		weapon_msg = L(" & Pipa %d/%d", " & Pipe %d/%d") % [weapon_durability, max_weapon_durability]
	diary_mode = "custom"
	morning_diary_text = L("Kamu memasang papan barikade di Pintu 404 (+%d%% Barikade)%s dan merawat Pipa Besi.", "You hammered barricade planks onto Door 404 (+%d%% Barricade)%s and serviced the Iron Pipe.") % [clean_gain, thumb_msg]
	var msg: String = L("%s Barikade Pintu +%d%%%s%s", "%s Door Barricade +%d%%%s%s") % ["🌙" if is_night_time else "🔨", clean_gain, weapon_msg, thumb_msg]
	last_action_note = msg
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
	var weapon_msg := ""
	if not inventory["weapon"] or weapon_durability < max_weapon_durability:
		inventory["weapon"] = true
		weapon_durability = mini(max_weapon_durability, weapon_durability + 1)
		record_item_change(L("%s Pipa %d/%d", "%s Pipe %d/%d") % [ico("pipe"), weapon_durability, max_weapon_durability])
		weapon_msg = L(" & Pipa %d/%d", " & Pipe %d/%d") % [weapon_durability, max_weapon_durability]
	diary_mode = "custom"
	morning_diary_text = L("Kamu memaku papan tambahan pada pintu Kamar 404 (+30% Barikade) dan merawat Pipa Besi.", "You nailed extra planks onto Door 404 (+30% Barricade) and reinforced the Iron Pipe.")
	var msg := L("%s Barikade Pintu +30%%%s", "%s Door Barricade +30%%%s") % ["🌙" if is_night_time else "🔨", weapon_msg]
	last_action_note = msg
	_refresh_room_event_labels()
	save_game()
	state_updated.emit()
	notification_triggered.emit(msg)
	return msg

# =========================================================================
# PROSES TIDUR MALAM & EVENT KETUKAN PINTU ANONYMOUS (IDENTITAS RAHASIA!)
# =========================================================================
func prepare_sleep_night_event() -> Dictionary:
	return prepare_sleep_night_event_mode(false)

func prepare_sleep_night_event_mode(guard_mode: bool = false) -> Dictionary:
	is_night_time = true
	peeked_this_night = false
	night_watch_active = guard_mode
	daily_item_changes.clear()
	var cfg := get_stage_config()
	var hunger_hit: int = int(cfg["night_hunger_hit"])
	var thirst_hit: int = int(cfg["night_thirst_hit"])
	var sanity_hit: int = int(cfg["night_sanity_hit"])
	var barricade_decay: int = int(cfg["night_barricade_decay"])
	if guard_mode:
		barricade_decay = maxi(1, int(round(float(barricade_decay) * 0.35)))
		sanity = clampi(sanity - 8, 0, 100)
	elif hunger >= 45 and thirst >= 45 and not is_injured:
		health = clampi(health + 8, 0, 100)

	# 0. Penalti jika Event Kamar (Tab 3) diabaikan sebelum tidur
	if not room_event_resolved and not current_room_event.is_empty():
		var ev_id: String = str(current_room_event.get("id", ""))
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
	barricade = clampi(barricade - barricade_decay, 0, 100)
	_refresh_status_flags()

	# 2. Event Ketukan Malam: 100% ANONYMOUS sebelum pintu dibuka/diintip!
	if stage >= 10 and not used_night_event_ids.has("boss_final_siege"):
		used_night_event_ids.append("boss_final_siege")
		last_night_npc_id = "bandit"
		return {
			"id": "boss_final_siege",
			"npc_tag": "bandit",
			"type": "knock_vn",
			"heavy_knock": true,
			"title": L("🌙 GEDORAN HEBAT DI PINTU KAMAR 404!", "🌙 VIOLENT POUNDING ON DOOR 404!"),
			"knock_desc": L("BRUAK! BRUAK! Pintu kamarmu digedor habis-habisan diiringi suara teriakan panik dan geraman dari ujung lorong yang gelap. Tidak jelas siapa yang berdiri tepat di depan pintumu saat ini.", "BAM! BAM! Someone slams furiously on Door 404 amid panicked shouts and distant snarls in the dark hallway."),
			"closed_outcome": L("🔒 Kamu menahan barikade pintu mati-matian dari dalam sepanjang malam (-22% Barikade).", "🔒 You braced the door barricade desperately all night (-22% Barricade)."),
			"vn_data": _build_vn_tree("night_boss_siege")
		}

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

	if bool(crafted_upgrades.get("tin_alarm", false)):
		var ev_t: String = str(chosen.get("type", ""))
		var n_tag: String = str(chosen.get("npc_tag", ""))
		var alarm_clue := ""
		if ev_t == "zombie_door" or n_tag == "bandit":
			alarm_clue = "\n\n[color=#f87171][b]🔔 %s[/b] %s[/color]" % [L("ALARM KALENG:", "TIN ALARM:"), L("Kaleng bergetar kasar & agresif — ada ancaman berbahaya di balik pintu!", "The tin cans rattle violently — dangerous threat outside!")]
		elif ev_t == "under_door_note":
			alarm_clue = "\n\n[color=#fde047][b]🔔 %s[/b] %s[/color]" % [L("ALARM KALENG:", "TIN ALARM:"), L("Kaleng hanya berdenting sekali, tidak ada orang berdiri di depan pintu.", "The cans clinked once; nobody is standing outside.")]
		else:
			alarm_clue = "\n\n[color=#4ade80][b]🔔 %s[/b] %s[/color]" % [L("ALARM KALENG:", "TIN ALARM:"), L("Kaleng berdenting pelan & teratur — gerak-gerik seorang penyintas/petugas manusia.", "Gentle, steady rattle — movements of a human survivor or officer.")]
		chosen["knock_desc"] = str(chosen.get("knock_desc", "")) + alarm_clue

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
		var san_hit_b := (0 if (has_alarm or not first_peek) else 4)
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
	match tree_id:
		"day_room_402":
			var nb_name := get_neighbor_402_name()
			var ready_escape: bool = bool(quest_flags.get("has_sewer_map", false)) and bool(quest_flags.get("has_bolt_cutter", false))
			var has_map: bool = bool(quest_flags.get("has_sewer_map", false))
			var start_choices: Array = []
			if ready_escape:
				start_choices.append({ "label": L("🔓 \"%s! Peta & Pemotong Rantai sudah lengkap! Ayo kabur lewat Terowongan sekarang!\"", "🔓 \"%s! We have the Map & Bolt Cutter! Let's escape via the Tunnel right now!\"") % nb_name, "next": "tunnel_ready" })
			start_choices.append({ "label": L("\"Bagaimana kondisimu hari ini, %s? (Barter & Rencana Keluar)\"", "\"How are you holding up today, %s? (Trade & Escape Plan)\"") % nb_name, "next": "ask_condition" })
			start_choices.append({ "label": L("\"Aku butuh bantuan medis atau peralatan, bisa bantu?\"", "\"I need medical aid or tools—can you help?\""), "next": "ask_help" })
			if not ready_escape:
				start_choices.append({ "label": L("\"Cuma ingin memastikan kamu masih aman di sini.\"", "\"Just checking in to make sure you're still safe.\""), "next": "chat_calm" })

			var map_hint := (L(" Ngomong-ngomong, aku menemukan Peta Saluran Bawah Tanah gedung ini—kalau kamu mau saling berbagi bekal, petanya kuserahkan padamu!", " By the way, I found a Sewer Tunnel Map for this building—share a ration with me and it's yours!") if not has_map else L(" Jangan lupa cari Pemotong Rantai Baja di Kamar 403 supaya kita bisa memotong gembok terowongan bawah tanah!", " Don't forget to grab the Steel Bolt Cutter from Room 403 so we can cut the tunnel gate chain!"))
			return {
				"tree_id": "day_room_402",
				"npc_id": "neighbor",
				"speaker": L("%s (Tetangga Kamar 402)", "%s (Room 402 Neighbor)") % nb_name,
				"nodes": {
					"start": {
						"text": (L("Mata %s langsung berbinar melihat Pemotong Rantai Baja di tanganmu! \"%s! Kamu benar-benar menemukannya dari Kamar 403?! Tas daruratku sudah siap!\"", "%s's eyes light up seeing the Bolt Cutter in your hand! \"%s! You actually found it in Room 403?! My go-bag is packed!\"") % [nb_name, player_name]) if ready_escape else (L("Syukurlah itu kamu, %s! Aku hampir mengira zombie yang mengetuk kamarku. Ada apa mampir ke Kamar 402?", "Thank goodness it's you, %s! I almost thought an infected was knocking. What brings you to Room 402?") % player_name),
						"choices": start_choices
					},
					"tunnel_ready": {
						"text": L("Lewat tangga servis belakang Lantai 4 ini kita bisa turun langsung ke pintu besi saluran air kota tanpa melewati kerumunan zombie di lobi utama! Kamu yakin kita berangkat sekarang?", "Through the 4th-floor rear service stairs we can slip straight down to the city sewer gate without crossing the lobby horde! Ready to move out now?"),
						"choices": [
							{ "label": L("✓ \"Yakin! Potong rantainya dan ayo kita keluar dari kota ini bersama!\"", "✓ \"Let's do it! Cut the chain and let's escape this city together!\""), "action": "r402_escape_tunnel" },
							{ "label": L("\"Tunggu sebentar, aku mau bertukar perbekalan dulu di sini.\"", "\"Hold on, let's trade supplies here first.\""), "next": "ask_condition" }
						]
					},
					"ask_condition": {
						"text": L("Persediaan makanan dan airku mulai tidak seimbang, tapi aku masih menyimpan stok berlebih di lemari.", "My food and water reserves are lopsided, though I still have extras tucked in my cabinet.") + map_hint,
						"choices": [
							{ "label": L("\"Ini 1 Botol Air untukmu, ayo bertukar logistik (& Peta Terowongan)!\"", "\"Here's 1 Water Bottle—let's swap supplies (& Tunnel Map)!\""), "action": "r402_give_water" },
							{ "label": L("\"Ini 1 Kaleng Sup untukmu, boleh minta air bersih (& Peta Terowongan)?\"", "\"Here's 1 Canned Soup—could I trade for Water (& Tunnel Map)?\""), "action": "r402_give_food" },
							{ "label": L("\"Simpan saja dulu %s, kita mengobrol sebentar saja.\"", "\"Keep your supplies for now %s, let's just talk.\"") % nb_name, "action": "r402_calm" }
						]
					},
					"ask_help": {
						"text": L("Tentu saja! Aku masih punya perban antiseptik dan satu kotak perkakas cadangan di bawah wastafel. Mana yang paling kamu perlukan sekarang?", "Of course! I still have antiseptic bandages and a spare toolkit under the sink. Which do you need most?"),
						"choices": [
							{ "label": L("\"Tolong obati lukaku dan pinjamkan perkakasnya.\"", "\"Please patch up my wounds and lend me the toolkit.\""), "action": "r402_heal_tool" },
							{ "label": L("\"Boleh minta racun hama untuk tikus di kamarku?\"", "\"Could you spare pest poison for the rats in my room?\""), "action": "r402_poison" },
							{ "label": L("\"Tidak jadi, bicara denganmu saja sudah membuatku tenang.\"", "\"Never mind, just talking to you calmed my nerves.\"") , "action": "r402_calm" }
						]
					},
					"chat_calm": {
						"text": L("Terima kasih sudah peduli, %s. Aku sempat melihat dari ventilasi bahwa pintu terowongan drainase di bawah gedung hanya digembok rantai tua—kita bisa kabur lewat sana kalau bekerja sama!", "Thanks for checking on me, %s. I saw from the vent that the basement drainage tunnel is only locked with an old chain—we can escape if we team up!") % player_name,
						"choices": [
							{ "label": L("\"Ide bagus! Ayo bertukar logistik dan pelajari petanya.\"", "\"Great plan! Let's trade supplies and check the map.\""), "next": "ask_condition" },
							{ "label": L("\"Jaga dirimu baik-baik, aku kembali ke Kamar 404 dulu.\"", "\"Stay safe, I'm heading back to Room 404.\""), "action": "r402_calm" }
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
						"text": L("Kendaraan lapis baja APC kami sudah siaga di gerbang dekontaminasi bawah dengan pengawalan penuh. Begitu kamu menyerahkan sampel ini, kita langsung berangkat meninggalkan gedung!", "Our armored APC is idling at the lower decon gate with full escort. Hand over the case and we roll out immediately!"),
						"choices": [
							{ "label": L("✓ \"Serahkan Koper Vaksin & Ikut Evakuasi Lapis Baja Hazmat Sekarang!\"", "✓ \"Hand Over Vaccine Case & Evacuate with Hazmat APC Now!\""), "action": "r405_extract_vaccine" },
							{ "label": L("\"Tunggu, aku ingin mengurus sesuatu di Lantai 4 dulu.\"", "\"Hold on, I still have unfinished business on Floor 4.\""), "action": "r405_supply" }
						]
					},
					"delay_extract": {
						"text": L("Baiklah, jaga Koper Sampel Vaksin itu dengan nyawamu! Kamu bisa menghubungi kami kapan saja lewat Radio Darurat di kamarmu atau kembali ke Pos 405 ini. Ambillah suplai ini!", "Understood—guard that Vaccine Case with your life! Hail us via Emergency Radio anytime or return to Post 405. Take these rations!"),
						"choices": [
							{ "label": L("\"Terima kasih, aku ambil paket makanan, air, dan P3K-nya.\"", "\"Thanks, I'll take the food, water, and medkit rations.\""), "action": "r405_supply" },
							{ "label": L("\"Berubah pikiran—ayo evakuasi sekarang juga bersama sampel ini!\"", "\"Changed my mind—let's evacuate right now with the sample!\""), "action": "r405_extract_vaccine" }
						]
					}
				}
			}

		"day_room_405":
			var has_rad: bool = bool(inventory.get("has_radio", false))
			return {
				"tree_id": "day_room_405",
				"npc_id": "hazmat",
				"speaker": L("Petugas Hazmat (Pos Kamar 405)", "Hazmat Officer (Room 405 Post)"),
				"nodes": {
					"start": {
						"text": L("Berhenti di tempat! ...Oh, penghuni Kamar 404. Kami menjadikan Kamar 405 ini pos dekontaminasi sementara karena banyak bekas cakaran zombie di dindingnya.", "Freeze! ...Oh, Room 404's resident. We turned 405 into a forward decon post after sealing off the corridor scratches."),
						"choices": [
							{ "label": L("\"Bagaimana perkembangan tim penyelamat di luar gedung?\"", "\"What's the rescue team status outside?\""), "next": "ask_evac" },
							{ "label": L("\"Apakah ada peralatan darurat atau senjata yang bisa kupakai?\"", "\"Do you have emergency gear or weapon repairs?\""), "next": "ask_gear" },
							{ "label": L("\"Persediaan di kamarku menipis, ada sisa logistik?\"", "\"My room rations are thin—any spare supplies?\""), "next": "ask_supply" }
						]
					},
					"ask_evac": {
						"text": L("Jalan raya di bawah sudah tertutup ribuan zombie. Satu-satunya jalan keluar adalah evakuasi udara lewat atap Lantai 4. %s", "Streets below are swarmed by thousands of infected. Airlift from the 4th-floor roof is our only way out. %s") % (L("Kalau kamu belum punya pemancar, ambil unit Radio cadangan kami ini!", "If you lack a transceiver, take our spare Radio unit!") if not has_rad else L("Pastikan kamu menyalakan Radio di kamarmu agar pilot tahu posisimu!", "Make sure to broadcast from your Room Radio so pilots lock onto you!")),
						"choices": [
							{ "label": (L("\"Terima kasih! Aku akan memasang Radio ini di kamarku.\"", "\"Thanks! I'll set this Radio up in my room.\"") if not has_rad else L("\"Baik! Boleh sekalian minta perlengkapan medis cadangan?\"", "\"Got it! Could I also grab extra medical gear?\"")), "action": "r405_radio_or_med" },
							{ "label": L("\"Bisa bantu las Pipa Besiku agar kuat menahan zombie?\"", "\"Can you weld my Iron Pipe stronger?\""), "action": "r405_repair_pipe" }
						]
					},
					"ask_gear": {
						"text": L("Di kotak inventaris pos ini masih ada las penguat pipa baja dan peralatan komunikasi darurat. Pilih satu yang paling mendesak untuk kamarmu.", "We still have a steel pipe welder and emergency comms unit in this locker. Pick what your room needs most."),
						"choices": [
							{ "label": (L("\"Berikan unit Radio Darurat itu padaku.\"", "\"Give me that Emergency Radio unit.\"") if not has_rad else L("\"Aku butuh Kotak Perkakas dan P3K tambahan.\"", "\"I need extra Toolkits and Medkits.\"")), "action": "r405_radio_or_med" },
							{ "label": L("\"Tolong perbaiki dan perkuat Pipa Besi senjataku.\"", "\"Please repair and reinforce my Iron Pipe.\""), "action": "r405_repair_pipe" }
						]
					},
					"ask_supply": {
						"text": L("Kami baru saja mengamankan sisa kardus dari minimarket bawah sebelum pintu lobi dikunci. Jangan lupa jaga kebersihan kamarmu dari tikus pembawa virus.", "We salvaged these cartons from the corner mart before the lobby lockdown. Keep your room clean of infected rats."),
						"choices": [
							{ "label": L("\"Terima kasih, aku ambil paket makanan, air, dan racunnya.\"", "\"Thanks, I'll take the food, water, and rat poison.\""), "action": "r405_supply" },
							{ "label": L("\"Aku lebih butuh Radio / peralatan teknis saja.\"", "\"I actually need Radio or technical gear more.\""), "next": "ask_gear" }
						]
					}
				}
			}

		"day_room_bandit":
			return {
				"tree_id": "day_room_bandit",
				"npc_id": "bandit",
				"speaker": L("Penjarah Liar di Kamar Tetangga", "Armed Looter Next Door"),
				"nodes": {
					"start": {
						"text": L("Hei! Siapa yang menyuruhmu masuk?! Aku sudah lebih dulu mengobrak-abrik kamar ini untuk menghindari zombie di tangga!", "Hey! Who let you in?! I was looting this place first while hiding from the stair horde!"),
						"choices": [
							{ "label": L("\"Tenang, aku tidak mencari ribut. Kita bisa bagi isinya.\"", "\"Easy, I don't want trouble. We can split the loot.\""), "next": "negotiate" },
							{ "label": L("\"Menyingkir sekarang atau kuhantam dengan Pipa Besi!\"", "\"Step aside or taste my Iron Pipe!\""), "next": "threaten" },
							{ "label": L("\"Maaf salah kamar!\" (Segera mundur keluar)", "\"Wrong room, sorry!\" (Back out fast)"), "action": "day_bandit_retreat" }
						]
					},
					"negotiate": {
						"text": L("Hah, bagi dua katamu?! Aku kehausan dan kelaparan seharian! Kalau kamu mau menukar salah satu bekalmu, baru kuserahkan kotak perkakas dan obat yang kutemukan di sini.", "Split it?! I've been starving and parched all day! Trade me a meal or bottle of water and you can take the medkit and toolkit I found."),
						"choices": [
							{ "label": L("\"Ini, ambil 1 Kaleng Sup dan serahkan kotak itu.\"", "\"Here, take 1 Canned Soup and hand over the kit.\""), "action": "day_bandit_give_food" },
							{ "label": L("\"Ambil 1 Botol Air ini sebagai gantinya.\"", "\"Take 1 Water Bottle instead.\""), "action": "day_bandit_give_water" },
							{ "label": L("\"Lupakan, aku sambar perkakas di dekat pintu lalu lari!\"", "\"Forget it—I'll snatch the toolkit by the door and bolt!\""), "action": "day_bandit_grab_run" }
						]
					},
					"threaten": {
						"text": L("Oh, berani juga kamu menantangku di tengah kepungan zombie! Ayo maju kalau kamu benar-benar membawa senjata!", "Oh, tough talk during a zombie siege! Show me what you've got!"),
						"choices": [
							{ "label": L("Terjang dan hantam dengan Pipa Besi!", "Charge in and swing your Iron Pipe!"), "action": "day_bandit_fight" },
							{ "label": L("Sambar kotak perkakas di lantai lalu lari ke Kamar 404!", "Snatch the toolkit off the floor and bolt to Room 404!"), "action": "day_bandit_grab_run" },
							{ "label": L("Urungkan niat dan tutup pintu kamar dari luar.", "Back down and shut the door."), "action": "day_bandit_retreat" }
						]
					}
				}
			}

		"night_hazmat_supply":
			return {
				"tree_id": "night_hazmat_supply",
				"npc_id": "hazmat",
				"speaker": L("Petugas Patroli Hazmat", "Hazmat Patrol Officer"),
				"nodes": {
					"start": {
						"text": L("Syukurlah masih ada penghuni yang selamat di Kamar 404. Kami sedang menyisir Lantai 4 secara diam-diam di malam hari agar tidak memancing kerumunan zombie di lobi.", "Thank goodness someone is alive in 404. We're sweeping Floor 4 quietly tonight so we don't draw the lobby horde."),
						"choices": [
							{ "label": L("\"Apa yang sebenarnya terjadi di luar gedung?\"", "\"What's really happening outside?\""), "next": "ask_news" },
							{ "label": L("\"Apakah kalian membawa bantuan logistik untuk penghuni?\"", "\"Are you carrying supply rations for residents?\""), "next": "ask_ration" },
							{ "label": L("\"Kamar ini banyak celah pipa, ada alat perbaikan?\"", "\"My room has leaking pipes—got spare repair tools?\""), "next": "ask_tools" }
						]
					},
					"ask_news": {
						"text": L("Infeksi menyebar terlalu cepat, tapi pusat komando sudah menjadwalkan penyisiran helikopter di atap gedung bertingkat. Tetap kunci pintumu dan jangan sampai digigit!", "The infection is spreading fast, but command scheduled rooftop chopper sweeps for high-rises. Keep your door bolted and avoid bites!"),
						"choices": [
							{ "label": L("\"Kabar itu sangat menenangkan. Boleh minta jatah logistiknya?\"", "\"That's reassuring. May I have my ration pack?\""), "action": "nh_supply_take" },
							{ "label": L("\"Terima kasih infonya, hati-hati saat berpatroli.\"", "\"Thanks for the intel, stay safe on patrol.\""), "action": "nh_supply_calm" }
						]
					},
					"ask_ration": {
						"text": L("Tentu, setiap kamar yang masih dihuni manusia berhak mendapat satu paket ransum darurat dan cairan pembasmi tikus pembawa wabah.", "Of course—every occupied unit gets an emergency ration kit and pest poison against plague rats."),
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
			var need_rad: bool = not bool(inventory.get("has_radio", false))
			return {
				"tree_id": "night_siska_barter",
				"npc_id": "neighbor",
				"speaker": L("%s (Tetangga Kamar 402)", "%s (Room 402 Neighbor)") % nb_b,
				"nodes": {
					"start": {
						"text": L("Ssst, %s! Maaf mengetuk malam-malam... Listrik di Kamar 402 mati total dan aku kelaparan sekaligus kehausan sejak sore tadi.", "Shhh, %s! Sorry to knock at midnight... Room 402's power died and I've been starving and thirsty since evening.") % player_name,
						"choices": [
							{ "label": L("\"Masuklah sebentar di ambang pintu, kamu bawa apa itu?\"", "\"Step near the threshold—what did you bring?\""), "next": "ask_item" },
							{ "label": L("\"Kamu tampak ketakutan, ada zombie di lorong?\"", "\"You look terrified—are infected in the hallway?\""), "next": "ask_lorong" },
							{ "label": L("\"Maaf %s, malam ini terlalu bahaya membuka pintu lama-lama.\"", "\"Sorry %s, it's too dangerous keeping the door open tonight.\"") % nb_b, "action": "ns_close" }
						]
					},
					"ask_item": {
						"text": (L("Waktu mengungsi dari ruang pengelola gedung, aku sempat menyelamatkan Radio Darurat ini. Kalau kamu bisa berbagi sedikit makanan atau minuman, Radio ini untukmu!", "When fleeing the building office, I salvaged this Emergency Radio. Trade me food or water and it's yours!") if need_rad else L("Aku masih punya kotak P3K dan racun hama cadangan. Kalau kamu bisa membantuku dengan sedikit makanan atau air minum, ambillah ini sebagai gantinya!", "I still have a spare Medkit and rat poison. Help me with some food or water and take them!")),
						"choices": [
							{ "label": L("\"Ini, ambillah 1 Kaleng Sup hangat untukmu.\"", "\"Here, take 1 warm Canned Soup.\""), "action": "ns_give_food" },
							{ "label": L("\"Ini, minumlah 1 Botol Air bersih milikku.\"", "\"Here, drink my 1 Clean Water Bottle.\""), "action": "ns_give_water" },
							{ "label": L("\"Stokku juga tipis, tapi ayo bicara sebentar agar tenang.\"", "\"My stock is low too, but let's talk to calm our nerves.\""), "action": "ns_calm" }
						]
					},
					"ask_lorong": {
						"text": L("Tadi ada satu zombie berdiri di dekat tangga, makanya aku merayap pelan ke sini. Rasanya lega sekali masih bisa melihat wajah manusia yang belum terinfeksi...", "An infected was standing near the stairs earlier, so I crept over slowly. What a relief seeing a living face..."),
						"choices": [
							{ "label": L("\"Tenanglah %s, kamu tadi bilang butuh makanan/minuman?\"", "\"Breathe %s—you needed food or water?\"") % nb_b, "next": "ask_item" },
							{ "label": L("\"Tetap kuat ya, kembalilah ke kamarmu dengan hati-hati.\"", "\"Stay strong, hurry back safely.\""), "action": "ns_calm" }
						]
					}
				}
			}

		"night_bandit_raid":
			return {
				"tree_id": "night_bandit_raid",
				"npc_id": "bandit",
				"speaker": L("Pemalak Bersenjata Linggis", "Crowbar Raider"),
				"nodes": {
					"start": {
						"text": L("Hahaha! Ternyata benar masih ada orang hidup di Kamar 404! Dengar, lantai bawah sudah penuh zombie dan perutku keroncongan!", "Hahaha! So someone really IS alive in 404! Listen, downstairs is crawling with deaders and I'm starving!"),
						"choices": [
							{ "label": L("\"Jangan macam-macam! Apa sebenarnya maumu?!\"", "\"Back off! What do you want?!\""), "next": "ask_demand" },
							{ "label": L("\"Suara kerasmu bakal memancing zombie naik ke Lantai 4!\"", "\"Your shouting will draw the horde up to Floor 4!\""), "next": "warn_zombie" },
							{ "label": L("Langsung ayunkan Pipa Besi sebelum dia menyerang!", "Swing your Iron Pipe before they strike!"), "action": "nb_fight" }
						]
					},
					"ask_demand": {
						"text": L("Sederhana saja! Berikan aku makanan atau air minum sekarang juga, maka aku akan pergi tanpa menyentuhmu. Kalau menolak, linggis ini yang bicara!", "Simple! Toss me food or water right now and I walk away. Refuse, and this crowbar talks!"),
						"choices": [
							{ "label": L("\"Ambil 1 Kaleng Sup ini dan cepat pergi dari pintuku!\"", "\"Take 1 Canned Soup and get away from my door!\""), "action": "nb_give_food" },
							{ "label": L("\"Ambil 1 Botol Air ini dan jangan kembali lagi!\"", "\"Take 1 Water Bottle and don't come back!\""), "action": "nb_give_water" },
							{ "label": L("\"Tidak akan kuberikan! Rasakan Pipa Besiku!\"", "\"Over my dead body! Taste my Iron Pipe!\""), "action": "nb_fight" }
						]
					},
					"warn_zombie": {
						"text": L("Ck, sialan... kamu benar, tadi aku dengar erangan dari lantai 3! Cepat serahkan satu makanan atau minuman saja supaya aku segera angkat kaki!", "Tch, damn it... you're right, I heard groans on Floor 3! Hand over one food or water so I split!"),
						"choices": [
							{ "label": L("\"Ini 1 Kaleng Sup, cepat menyingkir!\"", "\"Here's 1 Soup, now move!\""), "action": "nb_give_food" },
							{ "label": L("\"Ini 1 Botol Air, pergi sana!\"", "\"Here's 1 Water, beat it!\""), "action": "nb_give_water" },
							{ "label": L("Dorong dan banting pintu sekuat tenaga!", "Shove and slam the door shut!"), "action": "nb_slam" }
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
						"text": L("Catat baik-baik: jalan darat sudah mustahil ditembus. Helikopter militer hanya akan mendarat di helipad atap gedung ini saat operasi pembersihan akhir, atau lebih cepat jika menerima pancaran Radio dari lantai atas.", "Take note: ground roads are overrun. Choppers only land on this building's roof at final cleanup, or sooner if locked onto an upper-floor Radio signal."),
						"choices": [
							{ "label": L("\"Informasi yang sangat berharga! Boleh minta cek medisku juga?\"", "\"Crucial intel! Could I get that medical check too?\""), "action": "nscan_medical" },
							{ "label": L("\"Mengerti Dok! Ada cairan disinfektan hama untuk kamarku?\"", "\"Understood Doc! Spare any pest disinfectant?\""), "action": "nscan_intel_poison" }
						]
					}
				}
			}

		"night_blackmarket":
			return {
				"tree_id": "night_blackmarket",
				"npc_id": "bandit",
				"speaker": L("Penyelundup Pasar Gelap", "Black Market Smuggler"),
				"nodes": {
					"start": {
						"text": L("Ssst! Turunkan senjatamu dulu, kawan. Aku bukan pemalak—aku mantan penjaga gudang yang berhasil mengamankan perkakas dari toko lantai dasar.", "Easy! Lower that pipe, friend. Not a mugger—I'm an ex-warehouse guard hauling salvaged tools from downstairs."),
						"choices": [
							{ "label": L("\"Barang apa saja yang kamu tawarkan malam ini?\"", "\"What are you trading tonight?\""), "next": "show_wares" },
							{ "label": L("\"Kenapa kamu berkeliaran malam-malam di tengah zombie?\"", "\"Why roam the hallways at night?\""), "next": "ask_why" },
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
			return {
				"tree_id": "night_siska_intel",
				"npc_id": "neighbor",
				"speaker": L("%s (Tetangga Kamar 402)", "%s (Room 402 Neighbor)") % nb_i,
				"nodes": {
					"start": {
						"text": L("%s, syukurlah kamu bangun! Aku baru saja mengintip dari kisi ventilasi dekat tangga darurat dan menemukan dua hal penting!", "%s, glad you're awake! I peeked through the stairwell vent and discovered two crucial things!") % player_name,
						"choices": [
							{ "label": L("\"Apa yang kamu lihat di tangga darurat, %s?\"", "\"What did you spot by the stairs, %s?\"") % nb_i, "next": "tell_zombie_info" },
							{ "label": L("\"Hal penting apa lagi yang kamu temukan?\"", "\"What else did you find?\""), "next": "tell_rainwater" }
						]
					},
					"tell_zombie_info": {
						"text": L("Zombie-zombie yang naik ke lantai atas ternyata penglihatannya rusak akibat asap kebakaran, tapi pendengaran mereka sangat tajam! Selain itu aku menemukan botol racun hama di dekat pipa balkon.", "The infected upstairs had their eyesight burned by smoke, making their hearing razor-sharp! I also found a pest poison bottle near the balcony pipes."),
						"choices": [
							{ "label": L("\"Info bagus! Bagaimana dengan temuanmu yang satu lagi?\"", "\"Good intel! What about your second discovery?\""), "next": "tell_rainwater" },
							{ "label": L("\"Terima kasih infonya %s, boleh kuminta racun hamanya?\"", "\"Thanks %s—could I take that rat poison?\"") % nb_i, "action": "nsi_intel_poison" }
						]
					},
					"tell_rainwater": {
						"text": L("Talang balkon kamarku menampung air hujan bersih yang sudah kusaring! Aku juga sempat memasak sup lebih, kalau kamu punya perkakas untuk menambal engsel jendelaku.", "My balcony gutter caught clean filtered rainwater! I also cooked extra soup if you can spare a toolkit for my window latch."),
						"choices": [
							{ "label": L("\"Wah kebetulan sekali, boleh minta bagi air bersihnya?\"", "\"Great timing—could you share some clean water?\""), "action": "nsi_water" },
							{ "label": L("\"Pakai 1 Perkakasku ini untuk jendelamu, kita tukar dengan Sup!\"", "\"Take 1 Toolkit for your window latch in exchange for Soup!\""), "action": "nsi_trade_tool" },
							{ "label": L("\"Simpan saja airmu, aku ambil racun hama & catat infonya saja.\"", "\"Keep your water—just give me the poison and intel.\""), "action": "nsi_intel_poison" }
						]
					}
				}
			}

		"night_hazmat_courier":
			var need_rad_c: bool = not bool(inventory.get("has_radio", false))
			return {
				"tree_id": "night_hazmat_courier",
				"npc_id": "hazmat",
				"speaker": L("Kurir Komunikasi Hazmat", "Hazmat Comms Courier"),
				"nodes": {
					"start": {
						"text": L("Hah... hah... tolong jangan tutup pintunya! Aku bukan terinfeksi—reguku disergap zombie di Lantai 2 dan aku berlari membawa tas komunikasi ini ke atas!", "Gasp... don't shut the door! Not bitten—my squad got ambushed on Floor 2 and I ran this comms pack upstairs!"),
						"choices": [
							{ "label": L("\"Kamu pucat sekali! Apa yang kamu butuhkan?\"", "\"You look exhausted! What do you need?\""), "next": "ask_need" },
							{ "label": L("\"Apakah jalur menuju atap Lantai 4 masih bisa dilewati?\"", "\"Is the rooftop access above Floor 4 still clear?\""), "next": "ask_roof" }
						]
					},
					"ask_need": {
						"text": (L("Tenggorokanku kering dan energiku habis... Kalau kamu bisa memberiku 1 Botol Air atau 1 Kaleng Sup saja, ambil unit Radio Militer di tasku ini!", "My throat is dry and I'm spent... Give me just 1 Water or 1 Soup and take this Military Radio from my bag!") if need_rad_c else L("Aku hanya butuh sedikit air minum atau makanan untuk memulihkan tenaga sebelum lanjut naik ke pos atap. Sebagai gantinya kutinggalkan perlengkapan medisku!", "I just need water or food to recover strength before heading to the roof. Take my spare medical pack in return!")),
						"choices": [
							{ "label": L("\"Minumlah 1 Botol Air bersih ini!\"", "\"Drink this 1 Clean Water Bottle!\""), "action": "nhc_give_water" },
							{ "label": L("\"Makanlah 1 Kaleng Sup ini agar tenagamu pulih!\"", "\"Eat this 1 Canned Soup to regain strength!\""), "action": "nhc_give_food" },
							{ "label": L("\"Maaf bekalku habis, tapi ceritakan kondisi jalur atap.\"", "\"I'm out of spares—tell me about the roof hatch.\""), "next": "ask_roof" }
						]
					},
					"ask_roof": {
						"text": L("Pintu besi menuju atap masih dikunci otomatis dari luar sampai hari pendaratan helikopter, kecuali ada penyintas yang memancarkan sinyal Radio darurat dari Lantai 4! Ini, kubantu pasang pengait baja di pintumu.", "The steel rooftop door stays sealed until rescue day, unless someone transmits an emergency Radio beacon from Floor 4! Here—let me bolt a steel latch onto your door."),
						"choices": [
							{ "label": L("\"Terima kasih! Sebelum pergi, ambillah 1 Air minumku ini.\"", "\"Thank you! Take 1 Water Bottle before you go.\""), "action": "nhc_give_water" },
							{ "label": L("\"Terima kasih pengait bajanya, semoga selamat sampai atap!\"", "\"Thanks for the latch, stay safe heading up!\""), "action": "nhc_roof_barricade" }
						]
					}
				}
			}

		"night_refugee_tech":
			return {
				"tree_id": "night_refugee_tech",
				"npc_id": "neighbor",
				"speaker": L("Rina (Teknisi Gedung Lantai 3)", "Rina (3rd-Floor Building Tech)"),
				"nodes": {
					"start": {
						"text": L("Tolong jangan takut! Aku Rina, teknisi pemeliharaan apartemen ini. Pintu kamarku di Lantai 3 baru saja dijebol zombie dan aku berhasil lolos ke Lantai 4!", "Please don't panic! I'm Rina, building maintenance. Infected broke my 3rd-floor door and I barely escaped up here!"),
						"choices": [
							{ "label": L("\"Apakah kamu tergigit? Kenapa berhenti di kamarku?\"", "\"Were you bitten? Why stop at my door?\""), "next": "check_bite" },
							{ "label": L("\"Kamu teknisi gedung? Tahu cara memperkuat pintu kamar ini?\"", "\"You're building tech? Know how to reinforce this door?\""), "next": "ask_tech" }
						]
					},
					"check_bite": {
						"text": L("Sama sekali tidak tergigit, lihat lenganku bersih! Aku hanya butuh menumpang duduk lima menit di balik pintu dan sedikit makan atau minum sebelum bersembunyi di ruang panel atap.", "Not a single bite—see my arms are clean! I just need a five-minute breather and a bite or sip before hiding in the roof utility closet."),
						"choices": [
							{ "label": L("\"Silakan istirahat, ini 1 Botol Air dan bantu perkuat pintuku ya.\"", "\"Catch your breath—take 1 Water and help brace my door.\""), "action": "nrt_give_water" },
							{ "label": L("\"Ini 1 Kaleng Sup untuk bekalmu, bantu cek pintu & pipaku.\"", "\"Here's 1 Canned Soup—could you check my door & pipe?\""), "action": "nrt_give_food" },
							{ "label": L("\"Bantu pasang pengunci pintuku saja, lalu berhati-hatilah.\"", "\"Just tighten my door lock then be careful out there.\""), "action": "nrt_free_barricade" }
						]
					},
					"ask_tech": {
						"text": L("Tentu! Aku membawa kunci pas baja—aku bisa mengencangkan engsel pintu Kamar 404 sekaligus memperbaiki Pipa Besimu. Kalau kamu punya sedikit makanan atau minuman untuk perjalananku, aku juga punya P3K lebih!", "Sure! I carry a steel wrench—I can reinforce Room 404's hinges and fix your Iron Pipe. Spare food or water earns you my extra Medkit!"),
						"choices": [
							{ "label": L("\"Ini 1 Air untukmu, tolong perkuat pintu + bagi P3K-nya!\"", "\"Take 1 Water—brace the door & share that Medkit!\""), "action": "nrt_give_water" },
							{ "label": L("\"Ini 1 Sup untukmu, tolong perkuat pintu + bagi P3K-nya!\"", "\"Take 1 Soup—brace the door & share that Medkit!\""), "action": "nrt_give_food" },
							{ "label": L("\"Tolong kencangkan barikade pintuku saja ya, terima kasih!\"", "\"Just tighten my door barricade, thank you!\""), "action": "nrt_free_barricade" }
						]
					}
				}
			}

		_: # night_boss_siege
			return {
				"tree_id": "night_boss_siege",
				"npc_id": "bandit",
				"speaker": L("Penyintas Brutal yang Dikejar Zombie", "Desperate Marauder Chased by Horde"),
				"nodes": {
					"start": {
						"text": L("MINGGIR! Puluhan zombie mutasi sudah menjebol barikade tangga Lantai 4! Biarkan aku merebut Kamar 404 ini atau kita semua mati di lorong malam ini!", "MOVE! Mutated hordes broke through Floor 4's stairwell! Give me Room 404 or we both die tonight!"),
						"choices": [
							{ "label": L("\"Kamar ini tidak muat jika kamu memancing zombie kemari!\"", "\"You'll drag the whole swarm into this room!\""), "next": "boss_argue" },
							{ "label": L("Siapkan Pipa Besi dan hadang dia di ambang pintu!", "Raise your Iron Pipe and block the doorway!"), "action": "boss_fight" }
						]
					},
					"boss_argue": {
						"text": L("Aku tidak peduli! Kalau kamu tidak mau membukakan jalan, lempar makanan atau minumanmu ke ujung lorong sekarang untuk mengalihkan perhatian, atau kuhancurkan pintumu!", "I don't care! Either toss food or water down the hallway to draw them off, or I bash your door in!"),
						"choices": [
							{ "label": L("Hantam dia dengan Pipa Besi dan kunci pintu rapat-rapat!", "Strike him down with the Iron Pipe and bolt the door!"), "action": "boss_fight" },
							{ "label": L("Lempar 1 Kaleng Sup ke ujung lorong agar dia pergi!", "Throw 1 Canned Soup down the corridor to lure them away!"), "action": "boss_throw_food" },
							{ "label": L("Lempar 1 Botol Air ke ujung lorong & banting pintu!", "Toss 1 Water Bottle down the hall & slam the door!"), "action": "boss_throw_water" }
						]
					}
				}
			}

func resolve_vn_action(action_id: String) -> String:
	var outcome := ""
	var nb_n := get_neighbor_402_name()
	match action_id:
		# --- DAYTIME ROOM 402 (SISKA/DANI + TAHAP RUTE TEROWONGAN) ---
		"r402_escape_tunnel":
			trigger_victory_state(
				L("LOLOS LEWAT TEROWONGAN BERSAMA %s! (DAY %d)", "TUNNEL ESCAPE WITH %s! (DAY %d)") % [nb_n.to_upper(), day],
				L("Dengan Peta Saluran Bawah Tanah dari %s dan Pemotong Rantai Baja dari Kamar 403, kalian berdua menyelinap turun dan memutus gembok pintu drainase bawah gedung! Saat fajar menyingsing, kamu dan %s berhasil keluar menembus perbatasan kota yang dikarantina dalam keadaan selamat!", "Using %s's Underground Sewer Map and the Steel Bolt Cutter from Room 403, both of you slipped downstairs and cut through the drainage lock! At dawn, you and %s crossed the quarantine perimeter safely!") % [nb_n, nb_n],
				"tunnel",
				L("ENDING 3/5 • PELARIAN TEROWONGAN PENYINTAS", "ENDING 3/5 • SURVIVOR TUNNEL ESCAPE"),
				"%s [color=#4ade80]✓ %s[/color]   ➔   %s [color=#4ade80]✓ %s[/color]   ➔   %s [color=#4ade80]✓ %s[/color]" % [
					ico("cutter", 18), L("Peta Bawah Tanah (402)", "Sewer Map (402)"),
					ico("toolkit", 18), L("Pemotong Rantai (403)", "Bolt Cutter (403)"),
					ico("food", 18), L("Pelarian Bersama %s", "Escaped with %s") % nb_n
				]
			)
			return L("Kalian berdua berhasil memotong rantai terowongan dan melarikan diri keluar kota!", "You both cut the tunnel chains and escaped the quarantined city!")
		"r402_extract_noop":
			outcome = ""
		"r405_extract_vaccine":
			trigger_victory_state(
				L("EKSTRAKSI SAMPEL VAKSIN HAZMAT! (DAY %d)", "HAZMAT VACCINE EXTRACTION! (DAY %d)") % day,
				L("Komandan Hazmat di Pos 405 langsung mengamankan Koper Sampel Vaksin yang kamu temukan dan mengawalmu turun menuju kendaraan lapis baja APC! Berkat keberanianmu membuka Lab 405, sampel antivirus berhasil diselamatkan dan kamu dievakuasi ke zona aman!", "Hazmat Commander at Post 405 immediately secured the Vaccine Case you retrieved and escorted you down to the armored APC! Thanks to unsealing Lab 405, the antivirus sample survived and you reached the safe zone!"),
				"hazmat",
				L("ENDING 2/5 • EKSTRAKSI MEDIS HAZMAT", "ENDING 2/5 • HAZMAT MEDICAL EXTRACTION"),
				"%s [color=#4ade80]✓ %s[/color]   ➔   %s [color=#4ade80]✓ %s[/color]   ➔   %s [color=#4ade80]✓ %s[/color]" % [
					ico("keycard", 18), L("Kartu Akses 405 (401)", "Keycard 405 (401)"),
					ico("vaccine", 18), L("Sampel Vaksin (405)", "Vaccine Case (405)"),
					ico("medkit", 18), L("Pengawalan APC Hazmat", "Hazmat APC Escort")
				]
			)
			return L("Regu Hazmat mengawalmu masuk ke kendaraan lapis baja bersama sampel vaksin!", "Hazmat squad escorted you into the armored APC alongside the vaccine sample!")
		"r402_give_water":
			quest_flags["siska_trust"] = int(quest_flags.get("siska_trust", 0)) + 1
			diary_mode = "custom"
			var map_bonus := ""
			if not bool(quest_flags.get("has_sewer_map", false)):
				quest_flags["has_sewer_map"] = true
				record_item_change(L("%s Peta Terowongan", "%s Tunnel Map") % ico("cutter"))
				map_bonus = L(" %s juga menyerahkan 🗺️ PETA TEROWONGAN BAWAH TANAH (Cari Pemotong Rantai di Kamar 403!).", " %s also handed over the 🗺️ SEWER TUNNEL MAP (Find Bolt Cutter in Room 403!).") % nb_n
			if inventory["water"] > 0:
				inventory["water"] -= 1
				inventory["food"] += 2
				inventory["rat_poison"] += 1
				record_item_change(L("%s Air -1", "%s Water -1") % ico("water"))
				record_item_change(L("%s Sup +2", "%s Soup +2") % ico("food"))
				record_item_change(L("%s Racun +1", "%s Poison +1") % ico("poison"))
				morning_diary_text = L("Kamu berbagi 1 Botol Air dengan %s di Kamar 402, menerima 2 Kaleng Sup & 1 Racun Tikus.", "You shared 1 Water Bottle with %s in Room 402, receiving 2 Canned Soups & 1 Rat Poison.") % nb_n + map_bonus
				outcome = L("%s menerima airmu dan menyerahkan +2 Kaleng Sup & +1 Racun Tikus!", "%s accepted your water and handed over +2 Canned Soups & +1 Rat Poison!") % nb_n + map_bonus
			else:
				inventory["food"] += 1
				record_item_change(L("%s Sup +1", "%s Soup +1") % ico("food"))
				morning_diary_text = L("Air minummu habis, namun %s tetap memberimu 1 Kaleng Sup.", "Your water was out, yet %s still gave you 1 Canned Soup.") % nb_n + map_bonus
				outcome = L("Ternyata airmu habis, tetapi %s tetap memberimu +1 Kaleng Sup.", "You were out of water, yet %s still spared +1 Canned Soup.") % nb_n + map_bonus
		"r402_give_food":
			quest_flags["siska_trust"] = int(quest_flags.get("siska_trust", 0)) + 1
			diary_mode = "custom"
			var map_bonus := ""
			if not bool(quest_flags.get("has_sewer_map", false)):
				quest_flags["has_sewer_map"] = true
				record_item_change(L("%s Peta Terowongan", "%s Tunnel Map") % ico("cutter"))
				map_bonus = L(" %s juga menyerahkan 🗺️ PETA TEROWONGAN BAWAH TANAH (Cari Pemotong Rantai di Kamar 403!).", " %s also handed over the 🗺️ SEWER TUNNEL MAP (Find Bolt Cutter in Room 403!).") % nb_n
			if inventory["food"] > 0:
				inventory["food"] -= 1
				inventory["water"] += 2
				inventory["rat_poison"] += 1
				record_item_change(L("%s Sup -1", "%s Soup -1") % ico("food"))
				record_item_change(L("%s Air +2", "%s Water +2") % ico("water"))
				record_item_change(L("%s Racun +1", "%s Poison +1") % ico("poison"))
				morning_diary_text = L("Kamu memberikan 1 Kaleng Sup kepada %s di Kamar 402 dan mendapatkan 2 Botol Air & 1 Racun Tikus.", "You gave 1 Canned Soup to %s in Room 402 and got 2 Water Bottles & 1 Rat Poison.") % nb_n + map_bonus
				outcome = L("%s menerima sup hangatmu dan menyerahkan +2 Botol Air & +1 Racun Tikus!", "%s took your warm soup and gave you +2 Water Bottles & +1 Rat Poison!") % nb_n + map_bonus
			else:
				inventory["water"] += 1
				record_item_change(L("%s Air +1", "%s Water +1") % ico("water"))
				morning_diary_text = L("Stok supmu kosong, tetapi %s tetap membagi 1 Botol Air untukmu.", "Your soup was gone, yet %s still shared 1 Water Bottle.") % nb_n + map_bonus
				outcome = L("Stok supmu kosong, namun %s tetap memberimu +1 Botol Air bersih.", "You had no soup left, yet %s still spared +1 Clean Water Bottle.") % nb_n + map_bonus
		"r402_heal_tool":
			diary_mode = "custom"
			health = clampi(health + 40, 0, 100)
			inventory["toolkit"] += 1
			is_injured = false
			var map_bonus := ""
			if not bool(quest_flags.get("has_sewer_map", false)):
				quest_flags["has_sewer_map"] = true
				record_item_change(L("%s Peta Terowongan", "%s Tunnel Map") % ico("cutter"))
				map_bonus = L(" %s juga mempercayakan 🗺️ PETA TEROWONGAN BAWAH TANAH kepadamu!", " %s also entrusted the 🗺️ SEWER TUNNEL MAP to you!") % nb_n
			record_item_change(L("%s Luka Sembuh", "%s Wounds Healed") % ico("medkit"))
			record_item_change(L("%s Perkakas +1", "%s Toolkit +1") % ico("toolkit"))
			morning_diary_text = L("Di Kamar 402, %s mengobati lukamu dan meminjamkan 1 Kotak Perkakas.", "In Room 402, %s treated your wounds and lent you 1 Toolkit.") % nb_n + map_bonus
			outcome = L("%s membalut lukamu hingga pulih dan menyerahkan +1 Kotak Perkakas!", "%s bandaged your wounds and handed over +1 Toolkit!") % nb_n + map_bonus
		"r402_poison":
			diary_mode = "custom"
			inventory["rat_poison"] += 2
			record_item_change(L("%s Racun +2", "%s Poison +2") % ico("poison"))
			morning_diary_text = L("%s membekalimu dengan 2 botol Racun Tikus dari lemari Kamar 402 untuk membasmi hama.", "%s gave you 2 Rat Poison bottles from Room 402 to handle pests.") % nb_n
			outcome = L("%s memberikan 2 botol Racun Tikus agar lemari makanmu aman dari tikus got!", "%s handed you 2 Rat Poison bottles to protect your food rack!") % nb_n
		"r402_calm":
			diary_mode = "custom"
			sanity = clampi(sanity + 25, 0, 100)
			_refresh_status_flags()
			morning_diary_text = L("Kamu berbincang hangat dengan %s di Kamar 402 hingga perasaan cemasmu menghilang.", "You shared a reassuring talk with %s in Room 402 until your anxiety faded.") % nb_n
			outcome = L("Percakapan hangat dengan %s membuat pikiranmu kembali tenang dan fokus.", "Talking with %s left your mind clear and steady.") % nb_n

		# --- DAYTIME ROOM 405 (HAZMAT POS) ---
		"r405_radio_or_med":
			diary_mode = "custom"
			if not inventory.get("has_radio", false):
				inventory["has_radio"] = true
				record_item_change("%s Radio +1" % ico("radio"))
				morning_diary_text = L("Petugas Hazmat di Kamar 405 menyerahkan 1 unit Radio Darurat utuh! Radio tersebut kini sudah terpasang di meja Kamar 404.", "The Hazmat Officer in Room 405 handed over an intact Emergency Radio! It is now installed on Room 404's desk.")
				outcome = L("Kamu menerima 1 unit Radio Darurat utuh! (Radio kini muncul di atas meja Kamar 404)", "Received 1 working Emergency Radio! (Now placed on Room 404's desk)")
			else:
				inventory["medkit"] += 1
				inventory["toolkit"] += 1
				record_item_change(L("%s P3K +1", "%s Medkit +1") % ico("medkit"))
				record_item_change(L("%s Perkakas +1", "%s Toolkit +1") % ico("toolkit"))
				morning_diary_text = L("Petugas Hazmat di Kamar 405 membekalimu dengan 1 Kotak P3K dan 1 Perkakas tambahan.", "The Hazmat Officer in Room 405 supplied you with +1 Medkit and +1 extra Toolkit.")
				outcome = L("Petugas Hazmat menyerahkan 1 Kotak P3K dan 1 Kotak Perkakas!", "Hazmat Officer handed over 1 Medkit and 1 Toolkit!")
		"r405_repair_pipe":
			diary_mode = "custom"
			inventory["weapon"] = true
			weapon_durability = max_weapon_durability
			barricade = clampi(barricade + 15, 0, 100)
			record_item_change(L("%s Pipa %d/%d", "%s Pipe %d/%d") % [ico("pipe"), weapon_durability, max_weapon_durability])
			morning_diary_text = L("Petugas Hazmat di Kamar 405 mengelas Pipa Besimu hingga kembali utuh (%d/%d) dan memberi paku barikade tambahan.", "The Hazmat Officer in Room 405 welded your Iron Pipe back to %d/%d and added door bolts.") % [weapon_durability, max_weapon_durability]
			outcome = L("Pipa Besimu selesai dilas kembali utuh (Ketahanan %d/%d) plus baut penguat pintu!", "Iron Pipe welded back to %d/%d durability plus extra door bolts!") % [weapon_durability, max_weapon_durability]
		"r405_supply":
			diary_mode = "custom"
			inventory["food"] += 1
			inventory["water"] += 1
			inventory["rat_poison"] += 1
			record_item_change(L("%s Sup +1", "%s Soup +1") % ico("food"))
			record_item_change(L("%s Air +1", "%s Water +1") % ico("water"))
			record_item_change(L("%s Racun +1", "%s Poison +1") % ico("poison"))
			morning_diary_text = L("Dari pos Hazmat di Kamar 405, kamu membawa pulang paket berisi makanan, air bersih, dan racun hama.", "From Hazmat Post 405, you brought back food, clean water, and rat poison.")
			outcome = L("Kamu menerima paket darurat: +1 Kaleng Sup, +1 Botol Air, dan +1 Racun Tikus!", "Received emergency crate: +1 Canned Soup, +1 Water Bottle, and +1 Rat Poison!")

		# --- DAYTIME ROOM BANDIT ---
		"day_bandit_give_food":
			diary_mode = "custom"
			if inventory["food"] > 0:
				inventory["food"] -= 1
				inventory["medkit"] += 1
				inventory["toolkit"] += 1
				record_item_change(L("%s Sup -1", "%s Soup -1") % ico("food"))
				record_item_change(L("%s P3K +1", "%s Medkit +1") % ico("medkit"))
				record_item_change(L("%s Perkakas +1", "%s Toolkit +1") % ico("toolkit"))
				morning_diary_text = L("Kamu bernegosiasi dengan penjarah di kamar sebelah, menukar 1 Kaleng Sup dengan Kotak P3K dan Perkakas tanpa pertumpahan darah.", "You negotiated peacefully next door, trading 1 Canned Soup for a Medkit and Toolkit.")
				outcome = L("Penjarah itu menerima 1 Kaleng Sup lalu menyerahkan +1 Kotak P3K dan +1 Perkakas sesuai janji!", "The looter took 1 Soup and handed over +1 Medkit and +1 Toolkit as promised!")
			else:
				inventory["toolkit"] += 1
				record_item_change(L("%s Perkakas +1", "%s Toolkit +1") % ico("toolkit"))
				morning_diary_text = L("Karena supmu kosong, kamu segera menyambar 1 Perkakas di dekat pintu lalu lari kembali ke Kamar 404.", "Out of soup, you snatched 1 Toolkit by the door and dashed back into Room 404.")
				outcome = L("Supmu habis! Kamu menyambar +1 Perkakas di lantai lalu segera mengunci diri kembali di Kamar 404!", "Out of soup! You grabbed +1 Toolkit off the floor and bolted back to Room 404!")
		"day_bandit_give_water":
			diary_mode = "custom"
			if inventory["water"] > 0:
				inventory["water"] -= 1
				inventory["medkit"] += 1
				inventory["toolkit"] += 1
				record_item_change(L("%s Air -1", "%s Water -1") % ico("water"))
				record_item_change(L("%s P3K +1", "%s Medkit +1") % ico("medkit"))
				record_item_change(L("%s Perkakas +1", "%s Toolkit +1") % ico("toolkit"))
				morning_diary_text = L("Kamu menukar 1 Botol Air dengan penjarah di kamar sebelah dan memperoleh Kotak P3K serta Perkakas.", "You traded 1 Water Bottle next door for a Medkit and Toolkit.")
				outcome = L("Penjarah itu menenggak 1 Botol Airmu lalu melempar +1 Kotak P3K dan +1 Perkakas kepadamu!", "The looter gulped your Water and tossed over +1 Medkit and +1 Toolkit!")
			else:
				inventory["toolkit"] += 1
				record_item_change(L("%s Perkakas +1", "%s Toolkit +1") % ico("toolkit"))
				morning_diary_text = L("Karena airmu habis, kamu menyambar 1 Perkakas di dekat pintu lalu lari kembali ke Kamar 404.", "Out of water, you snatched 1 Toolkit by the door and fled back to Room 404.")
				outcome = L("Airmu habis! Kamu menyambar +1 Perkakas di dekat pintu lalu bergegas kembali ke Kamar 404!", "Out of water! You snatched +1 Toolkit by the door and rushed back to Room 404!")
		"day_bandit_fight":
			diary_mode = "custom"
			if use_weapon_on_loot and inventory["weapon"]:
				var wear := _consume_weapon_durability()
				inventory["food"] += 1
				inventory["water"] += 1
				run_stats["enemies_defeated"] = int(run_stats.get("enemies_defeated", 0)) + 1
				record_item_change(L("%s Sup +1", "%s Soup +1") % ico("food"))
				record_item_change(L("%s Air +1", "%s Water +1") % ico("water"))
				morning_diary_text = L("Kamu menghantam penjarah di kamar tetangga dengan Pipa Besi hingga ia kabur meninggalkan ransel makanan dan minumannya!", "You struck the looter next door with your Iron Pipe, driving him off and claiming his food & water pack!")
				outcome = L("Pukulan Pipa Besimu membuatnya lari terbirit-birit! Kamu mendapatkan +1 Sup dan +1 Air!%s", "Your Iron Pipe sent him running! Gained +1 Soup and +1 Water!%s") % wear
			else:
				var dmg_b := apply_combat_damage(22)
				health = clampi(health - dmg_b, 0, 100)
				is_injured = true
				record_item_change(L("%s Terluka", "%s Injured") % ico("medkit"))
				morning_diary_text = L("Kamu nekat menantang penjarah tanpa membawa Pipa Besi! Bahumu terluka terkena pukulan sebelum kamu berhasil kabur.", "You confronted the looter empty-handed! You took a brutal hit before retreating.")
				outcome = L("Kamu tidak membawa senjata! Penjarah itu melukaimu (-%d%% HP) sebelum kamu berhasil lari kembali ke Kamar 404!", "Unarmed! The looter wounded you (-%d%% HP) before you scrambled back to Room 404!") % dmg_b
				_check_immediate_death(L("Kamu tewas akibat luka parah setelah bertarung tangan kosong melawan penjarah.", "You perished from heavy injuries after fighting an armed looter barehanded."))
		"day_bandit_grab_run":
			diary_mode = "custom"
			inventory["toolkit"] += 1
			record_item_change(L("%s Perkakas +1", "%s Toolkit +1") % ico("toolkit"))
			morning_diary_text = L("Dengan gerak cepat kamu menyambar kotak perkakas di lantai kamar sebelah lalu mengunci diri kembali di Kamar 404.", "Moving fast, you snatched a toolkit off the neighboring floor and bolted back inside Room 404.")
			outcome = L("Kamu berhasil menyambar +1 Kotak Perkakas dan kembali ke Kamar 404 dengan selamat!", "Snatched +1 Toolkit and escaped safely back to Room 404!")
		"day_bandit_retreat":
			diary_mode = "custom"
			morning_diary_text = L("Kamu memilih mundur dari kamar sebelah untuk menghindari pertikaian yang bisa memancing zombie.", "You backed away quietly to avoid noise that would attract infected.")
			outcome = L("Kamu mundur perlahan dan menutup rapat pintu kamar tersebut dari luar.", "You backed off calmly and shut the neighbor's door from outside.")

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
			outcome = L("Kalian saling menguatkan diri sebelum kembali mengunci pintu masing-masing.", "You reassured each other before bolting your doors for the night.")
		"ns_close":
			outcome = L("Kamu menutup dan mengunci kembali pintu Kamar 404 dengan cepat.", "You shut and bolted Door 404 quickly.")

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
				outcome = L("Pipa Besimu patah! Bandit itu melukaimu (-%d%% HP) sebelum kamu berhasil mengunci pintu!", "No intact pipe! The Raider wounded you (-%d%% HP) before you slammed the door shut!") % dmg_nb
		"nb_give_food":
			if inventory["food"] > 0:
				inventory["food"] -= 1
				record_item_change(L("%s Sup -1", "%s Soup -1") % ico("food"))
				outcome = L("Bandit itu menyambar 1 Kaleng Sup darimu lalu segera pergi meninggalkan koridor.", "The Raider grabbed 1 Canned Soup and vanished down the hallway.")
			else:
				var dmg_nf := apply_combat_damage(18)
				health = clampi(health - dmg_nf, 0, 100)
				is_injured = true
				record_item_change(L("%s Terluka", "%s Injured") % ico("medkit"))
				outcome = L("Supmu habis! Bandit itu marah dan memukul pintu hingga melukaimu (-%d%% HP)!", "Out of soup! Enraged, the Raider bashed the door into you (-%d%% HP)!") % dmg_nf
		"nb_give_water":
			if inventory["water"] > 0:
				inventory["water"] -= 1
				record_item_change(L("%s Air -1", "%s Water -1") % ico("water"))
				outcome = L("Bandit itu menyambar 1 Botol Air darimu lalu bergegas pergi dari depan pintu.", "The Raider grabbed 1 Water Bottle and hurried away.")
			else:
				var dmg_nw := apply_combat_damage(18)
				health = clampi(health - dmg_nw, 0, 100)
				is_injured = true
				record_item_change(L("%s Terluka", "%s Injured") % ico("medkit"))
				outcome = L("Airmu habis! Bandit itu marah dan memukul pintu hingga melukaimu (-%d%% HP)!", "Out of water! Enraged, the Raider bashed the door into you (-%d%% HP)!") % dmg_nw
		"nb_slam":
			var dmg_ns := apply_combat_damage(18)
			health = clampi(health - dmg_ns, 0, 100)
			is_injured = true
			record_item_change(L("%s Terluka", "%s Injured") % ico("medkit"))
			outcome = L("Kamu membanting pintu sekuat tenaga! Lenganmu sedikit tergores (-%d%% HP), tapi pintu berhasil terkunci!", "You slammed the door shut with everything you had! Scuffed your arm (-%d%% HP), but locked him out!") % dmg_ns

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
			outcome = L("Kamu mencatat informasi helipad atap dan menerima +1 botol Racun Tikus!", "You logged the rooftop helipad intel and received +1 Rat Poison!")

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
			outcome = L("Penyelundup itu mengangkat bahu lalu menghilang ke ujung koridor.", "The smuggler shrugged and disappeared down the dark corridor.")

		# --- NIGHT: SISKA/DANI INTEL ---
		"nsi_water":
			inventory["water"] += 2
			record_item_change(L("%s Air +2", "%s Water +2") % ico("water"))
			outcome = L("%s menyerahkan +2 Botol Air hujan hasil saringannya kepadamu!", "%s handed over +2 filtered rainwater bottles!") % nb_n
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
				outcome = L("Airmu habis, namun kurir itu tetap memasangkan pengait pintu (+15% Barikade).", "Out of water, yet the courier still fitted a steel latch (+15% Barricade).")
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
				outcome = L("Supmu habis, namun kurir itu tetap memasangkan pengait pintu (+15% Barikade).", "Out of soup, yet the courier still fitted a steel door latch (+15% Barricade).")
		"nhc_roof_barricade":
			sanity = clampi(sanity + 20, 0, 100)
			barricade = clampi(barricade + 15, 0, 100)
			_refresh_status_flags()
			outcome = L("Kurir itu memasang pengait baja di pintumu (+15% Barikade) lalu melanjutkan perjalanan ke atap.", "The courier bolted a steel latch onto your door (+15% Barricade) and headed toward the roof.")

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
				outcome = L("Rina berterima kasih atas airmu, memperkuat pintu (+30%% Barikade), memperbaiki Pipa (%d/%d), dan memberi +1 P3K!", "Rina thanked you for the water, braced the door (+30%% Barricade), repaired your Pipe (%d/%d), and gave +1 Medkit!") % [weapon_durability, max_weapon_durability]
			else:
				barricade = clampi(barricade + 25, 0, 100)
				outcome = L("Meski airmu habis, Rina tetap membantu mengencangkan engsel pintumu (+25% Barikade).", "Though you had no water, Rina still tightened your door hinges (+25% Barricade).")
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
				outcome = L("Rina berterima kasih atas supmu, memperkuat pintu (+30%% Barikade), memperbaiki Pipa (%d/%d), dan memberi +1 P3K!", "Rina thanked you for the soup, braced the door (+30%% Barricade), repaired your Pipe (%d/%d), and gave +1 Medkit!") % [weapon_durability, max_weapon_durability]
			else:
				barricade = clampi(barricade + 25, 0, 100)
				outcome = L("Meski supmu habis, Rina tetap membantu mengencangkan engsel pintumu (+25% Barikade).", "Though you had no soup, Rina still tightened your door hinges (+25% Barricade).")
		"nrt_free_barricade":
			barricade = clampi(barricade + 25, 0, 100)
			inventory["weapon"] = true
			weapon_durability = max_weapon_durability
			record_item_change(L("%s Pipa %d/%d", "%s Pipe %d/%d") % [ico("pipe"), weapon_durability, max_weapon_durability])
			outcome = L("Rina mengencangkan barikade pintumu (+25%% Barikade) dan memperbaiki Pipa Besimu (%d/%d)!", "Rina reinforced your door barricade (+25%% Barricade) and repaired your Iron Pipe (%d/%d)!") % [weapon_durability, max_weapon_durability]

		# --- NIGHT: BOSS SIEGE ---
		"boss_fight":
			if inventory["weapon"]:
				var wear := _consume_weapon_durability()
				inventory["food"] += 1
				inventory["water"] += 1
				run_stats["enemies_defeated"] = int(run_stats.get("enemies_defeated", 0)) + 1
				record_item_change(L("%s Sup +1", "%s Soup +1") % ico("food"))
				record_item_change(L("%s Air +1", "%s Water +1") % ico("water"))
				outcome = L("Kamu memukul mundur penyerbu itu dengan Pipa Besi dan mengunci pintu rapat-rapat (+1 Sup & +1 Air)!%s", "You beat back the marauder with your Iron Pipe and bolted the door (+1 Soup & +1 Water)!%s") % wear
			else:
				var dmg_boss := apply_combat_damage(32)
				health = clampi(health - dmg_boss, 0, 100)
				is_injured = true
				record_item_change(L("%s Terluka", "%s Injured") % ico("medkit"))
				outcome = L("Tanpa Pipa Besi, kamu terluka cukup parah (-%d%% HP) saat menahan dobrakan pintu!", "Without an Iron Pipe, you suffered heavy injuries (-%d%% HP) holding back the door!") % dmg_boss
		"boss_throw_food":
			if inventory["food"] > 0:
				inventory["food"] -= 1
				record_item_change(L("%s Sup -1", "%s Soup -1") % ico("food"))
				outcome = L("Kamu melempar 1 Kaleng Sup ke ujung lorong—keributan menjauh dari pintu Kamar 404!", "You hurled 1 Canned Soup down the corridor—the commotion moved away from Door 404!")
			else:
				var dmg_bf := apply_combat_damage(24)
				health = clampi(health - dmg_bf, 0, 100)
				is_injured = true
				outcome = L("Supmu habis! Kamu terpaksa menahan pintu dengan tubuhmu hingga terluka (-%d%% HP)!", "Out of soup! You braced the door with your body and took injuries (-%d%% HP)!") % dmg_bf
		"boss_throw_water":
			if inventory["water"] > 0:
				inventory["water"] -= 1
				record_item_change(L("%s Air -1", "%s Water -1") % ico("water"))
				outcome = L("Kamu melempar 1 Botol Air ke ujung lorong dan berhasil mengunci kembali pintu Kamar 404!", "You hurled 1 Water Bottle down the corridor and slammed Door 404 locked!")
			else:
				var dmg_bw := apply_combat_damage(24)
				health = clampi(health - dmg_bw, 0, 100)
				is_injured = true
				outcome = L("Airmu habis! Kamu terpaksa menahan pintu dengan tubuhmu hingga terluka (-%d%% HP)!", "Out of water! You braced the door with your body and took injuries (-%d%% HP)!") % dmg_bw

	last_action_note = outcome
	_refresh_room_event_labels()
	state_updated.emit()
	return outcome

func get_next_stage_calendar_day() -> int:
	var next_st := mini(stage + 1, max_stages)
	return int(get_stage_config(next_st)["calendar_day"])

func get_next_stage_skip_label() -> String:
	var next_st := mini(stage + 1, max_stages)
	var cfg := get_stage_config(next_st)
	if language == "en":
		return str(cfg.get("skip_label_en", cfg.get("skip_label", "")))
	return str(cfg.get("skip_label", ""))

func advance_to_next_morning(night_summary: String) -> void:
	var unresolved_penalty_note := ""
	if not room_event_resolved and not current_room_event.is_empty():
		unresolved_penalty_note = L("\n• Gangguan Kamar: ", "\n• Room Hazard: ") + str(current_room_event.get("penalty_desc", ""))

	stage = mini(stage + 1, max_stages)
	var cfg := get_stage_config(stage)
	day = int(cfg["calendar_day"])
	last_time_skip_note = get_next_stage_skip_label() if stage == max_stages else (str(cfg.get("skip_label_en", cfg.get("skip_label", ""))) if language == "en" else str(cfg.get("skip_label", "")))

	is_night_time = false
	action_points = max_action_points
	peeked_this_night = false
	night_watch_active = false
	var solar_charge: int = 32 if bool(crafted_upgrades.get("rain_catcher", false)) else 20
	console_battery = clampi(console_battery + solar_charge, 0, 100)
	diary_mode = "custom"
	_refresh_status_flags()
	door_used_today = false
	radio_used_today = false
	game_played_today = false

	var rain_bonus_note := ""
	if bool(crafted_upgrades.get("rain_catcher", false)) and (stage % 2 == 1):
		inventory["water"] += 1
		record_item_change(L("%s Air Hujan +1", "%s Rainwater +1") % ico("water"))
		rain_bonus_note = L("\n• 🌧️ Penampung Air Hujan di jendela menghasilkan +1 Botol Air Bersih pagi ini!", "\n• 🌧️ Your window Rainwater Catcher produced +1 Clean Water Bottle this morning!")

	var diary_body := str(cfg["diary_en"]) if (language == "en" and cfg.has("diary_en")) else str(cfg["diary"])
	var skip_prefix := ""
	if not last_time_skip_note.is_empty():
		skip_prefix = "[color=#b45309][b]⏳ %s[/b] %s[/color]\n\n" % [
			last_time_skip_note,
			L("Kamu menjatah logistik secara hemat selama hari-hari isolasi berlalu.", "You rationed supplies carefully as days of lockdown slipped by.")
		]

	morning_diary_text = "%s%s\n\n[b]%s[/b] %s%s%s" % [
		skip_prefix,
		diary_body,
		L("Ringkasan Malam:", "Night Summary:"),
		night_summary,
		unresolved_penalty_note,
		rain_bonus_note
	]
	last_action_note = L("☀️ Pagi Hari ke-%d.", "☀️ Morning of Day %d.") % day
	_generate_daily_room_event()
	save_game()
	state_updated.emit()
