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

const SAVE_PATH: String = "user://room404_save.json"
const META_PATH: String = "user://room404_meta.json"

# stage (1..11) adalah tahapan bermain internal; day adalah Hari Kalender yang tampil (1..30 dengan time-skip di minggu ke-2)
var stage: int = 1
var max_stages: int = 11
var day: int = 1
var last_time_skip_note: String = ""

var player_name: String = "Raka"
var selected_character: String = "raka"

# Status Akhir Permainan (Mengunci seluruh interaksi kamar saat true)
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
		"badge": "ENDING 1/5 • GOOD ENDING",
		"svg": "res://assets/endings/ending_helicopter.svg",
		"desc": "Memancarkan frekuensi darurat lewat Radio dan menyalakan Suar Merah di atap Lantai 4 hingga dijemput helikopter penyelamat militer.",
		"hint": "Tahap: Temukan Radio Darurat ➔ Temukan Suar & Kode Atap (Loker 401 / Pos 405) ➔ Nyalakan Radio di Meja pada Day 5+ lalu tidur."
	},
	{
		"id": "hazmat",
		"num": 2,
		"title": "EKSTRAKSI SAMPEL VAKSIN HAZMAT",
		"badge": "ENDING 2/5 • GOOD ENDING",
		"svg": "res://assets/endings/ending_hazmat.svg",
		"desc": "Membuka segel Lab Pos Karantina 405, mengamankan Koper Sampel Vaksin, dan dievakuasi dengan pengawalan kendaraan lapis baja Hazmat.",
		"hint": "Tahap: Ambil Kartu Akses 405 (Meja Kamar 401) ➔ Ambil Koper Sampel Vaksin di Lab 405 ➔ Serahkan ke Komandan Hazmat di 405 atau panggil via Radio."
	},
	{
		"id": "tunnel",
		"num": 3,
		"title": "PELARIAN TEROWONGAN BERSAMA SISKA",
		"badge": "ENDING 3/5 • GOOD ENDING",
		"svg": "res://assets/endings/ending_tunnel.svg",
		"desc": "Memutus rantai gerbang drainase bawah tanah dan melarikan diri menembus perbatasan kota saat fajar bersama tetangga penyintas, Siska.",
		"hint": "Tahap: Bantu Siska di Kamar 402 (Dapat Peta Terowongan) ➔ Ambil Pemotong Rantai Baja di Meja Kamar 403 ➔ Ajak Siska kabur di Kamar 402."
	},
	{
		"id": "day30",
		"num": 4,
		"title": "PENYINTAS TERAKHIR HARI KE-30",
		"badge": "ENDING 4/5 • SURVIVOR ENDING",
		"svg": "res://assets/endings/ending_day30.svg",
		"desc": "Bertahan hidup sebulan penuh di balik barikade Kamar 404 hingga pasukan operasi pembersihan militer menyapu bersih seluruh gedung.",
		"hint": "Tahap: Kelola makanan, air, barikade, dan kewarasan melewati seluruh gelombang pengepungan hingga mencapai Day 30."
	},
	{
		"id": "gameover",
		"num": 5,
		"title": "GUGUR DI KAMAR 404",
		"badge": "ENDING 5/5 • BAD ENDING",
		"svg": "res://assets/endings/ending_gameover.svg",
		"desc": "Kehabisan nyawa akibat serangan zombie, kelaparan, dehidrasi, atau barikade jebol di tengah isolasi Kamar 404.",
		"hint": "Terbuka saat karakter gugur (HP mencapai 0) di tengah kepungan wabah."
	}
]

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
		"level": 1,
		"level_name": "☣ LVL 1",
		"loot_safe_chance": 0.52,
		"loot_rare_chance": 0.80,
		"ambush_damage": 20,
		"night_hunger_hit": 16,
		"night_thirst_hit": 18,
		"night_sanity_hit": 5,
		"night_barricade_decay": 5,
		"diary": "Wabah zombie melumpuhkan kota dan mengepung apartemen ini. Aku mengunci diri di Kamar 404 dengan stok makanan dan air yang seimbang di lemari."
	},
	2: {
		"calendar_day": 2,
		"skip_label": "",
		"level": 1,
		"level_name": "☣ LVL 1",
		"loot_safe_chance": 0.48,
		"loot_rare_chance": 0.76,
		"ambush_damage": 20,
		"night_hunger_hit": 16,
		"night_thirst_hit": 18,
		"night_sanity_hit": 6,
		"night_barricade_decay": 6,
		"diary": "Erangan zombie mulai terdengar dari tangga lantai bawah. Asap kebakaran gedung sebelah memancing hama tikus keluar dari saluran pipa."
	},
	3: {
		"calendar_day": 3,
		"skip_label": "",
		"level": 2,
		"level_name": "☣ LVL 2",
		"loot_safe_chance": 0.44,
		"loot_rare_chance": 0.70,
		"ambush_damage": 22,
		"night_hunger_hit": 18,
		"night_thirst_hit": 20,
		"night_sanity_hit": 8,
		"night_barricade_decay": 8,
		"diary": "Pompa air utama apartemen mati total akibat zombie merusak ruang mesin bawah. Beberapa penghuni Lantai 4 yang tergigit kini berkeliaran di koridor."
	},
	4: {
		"calendar_day": 4,
		"skip_label": "",
		"level": 2,
		"level_name": "☣ LVL 2",
		"loot_safe_chance": 0.40,
		"loot_rare_chance": 0.66,
		"ambush_damage": 24,
		"night_hunger_hit": 18,
		"night_thirst_hit": 20,
		"night_sanity_hit": 9,
		"night_barricade_decay": 10,
		"diary": "Suara dobrakan pintu dan geraman zombie menggema dari ujung lorong Lantai 4. Pastikan selalu membawa Pipa Besi saat membuka pintu keluar."
	},
	5: {
		"calendar_day": 5,
		"skip_label": "",
		"level": 3,
		"level_name": "☣ LVL 3",
		"loot_safe_chance": 0.36,
		"loot_rare_chance": 0.62,
		"ambush_damage": 26,
		"night_hunger_hit": 19,
		"night_thirst_hit": 21,
		"night_sanity_hit": 12,
		"night_barricade_decay": 12,
		"diary": "Uap pipa ventilasi bercampur bau bangkai dari koridor membuat pikiran tertekan. Mainkan konsol Game di meja atau nyalakan Radio agar tetap tenang."
	},
	6: {
		"calendar_day": 6,
		"skip_label": "",
		"level": 3,
		"level_name": "☣ LVL 3",
		"loot_safe_chance": 0.34,
		"loot_rare_chance": 0.58,
		"ambush_damage": 28,
		"night_hunger_hit": 20,
		"night_thirst_hit": 22,
		"night_sanity_hit": 12,
		"night_barricade_decay": 12,
		"diary": "Lampu koridor Lantai 4 padam sepenuhnya. Langkah kaki zombie terdengar menyeret tubuhnya melewati depan kamar sepanjang malam."
	},
	7: {
		"calendar_day": 8,
		"skip_label": "2 HARI KEMUDIAN...",
		"level": 4,
		"level_name": "☣ LVL 4",
		"loot_safe_chance": 0.30,
		"loot_rare_chance": 0.54,
		"ambush_damage": 30,
		"night_hunger_hit": 20,
		"night_thirst_hit": 22,
		"night_sanity_hit": 14,
		"night_barricade_decay": 14,
		"diary": "Memasuki minggu kedua wabah. Sirene Zona Merah meraung—zombie di luar mengalami mutasi dan bergerak jauh lebih agresif di lorong gelap."
	},
	8: {
		"calendar_day": 14,
		"skip_label": "SEMINGGU BERLALU DALAM KARANTINA...",
		"level": 4,
		"level_name": "☣ LVL 4",
		"loot_safe_chance": 0.28,
		"loot_rare_chance": 0.52,
		"ambush_damage": 32,
		"night_hunger_hit": 21,
		"night_thirst_hit": 23,
		"night_sanity_hit": 15,
		"night_barricade_decay": 16,
		"diary": "Dua minggu terjebak di Kamar 404. Sebagian besar lantai bawah telah dikuasai zombie, hanya segelintir penyintas yang masih bertahan dengan sisa logistik."
	},
	9: {
		"calendar_day": 21,
		"skip_label": "MINGGU KETIGA WABAH ZOMBIE...",
		"level": 4,
		"level_name": "☣ LVL 4",
		"loot_safe_chance": 0.26,
		"loot_rare_chance": 0.50,
		"ambush_damage": 33,
		"night_hunger_hit": 22,
		"night_thirst_hit": 24,
		"night_sanity_hit": 16,
		"night_barricade_decay": 18,
		"diary": "Hari ke-21. Persediaan di seluruh gedung semakin langka. Suara dengung pesawat intai militer mulai terdengar melintas di balik kabut asap."
	},
	10: {
		"calendar_day": 29,
		"skip_label": "MENDEKATI SEBULAN KEPUNGAN...",
		"level": 5,
		"level_name": "☣ LVL 5",
		"loot_safe_chance": 0.24,
		"loot_rare_chance": 0.48,
		"ambush_damage": 35,
		"night_hunger_hit": 22,
		"night_thirst_hit": 24,
		"night_sanity_hit": 18,
		"night_barricade_decay": 22,
		"diary": "Hari ke-29! Raungan ratusan zombie mengguncang tangga darurat Lantai 4. Malam ini akan menjadi pengepungan paling berbahaya—perkuat barikade dan senjatamu!"
	},
	11: {
		"calendar_day": 30,
		"skip_label": "HARI KE-30 • OPERASI PEMBERSIHAN",
		"level": 5,
		"level_name": "☣ LVL 5",
		"loot_safe_chance": 0.35,
		"loot_rare_chance": 0.65,
		"ambush_damage": 30,
		"night_hunger_hit": 18,
		"night_thirst_hit": 18,
		"night_sanity_hit": 10,
		"night_barricade_decay": 10,
		"diary": "Sebulan penuh bertahan di Kamar 404! Suara baling-baling Helikopter Evakuasi Militer akhirnya menderu tepat di atas atap Lantai 4!"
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

func save_meta_data() -> void:
	var payload := {
		"unlocked_endings": unlocked_endings,
		"bgm_volume": bgm_volume,
		"sfx_volume": sfx_volume,
		"fullscreen_pref": fullscreen_pref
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

# Helper BBCode ikon SVG inline agar ikon TIDAK PERNAH HILANG di RichTextLabel Godot!
func ico(item_key: String, sz: int = 20) -> String:
	var path_map := {
		"food": "res://assets/props/soup.svg",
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
		is_game_over = true
		end_id = "gameover"
		end_badge = "BAD ENDING • GUGUR DALAM KARANTINA"
		end_steps_bb = "[color=#f87171]✖ Nyawa habis sebelum rute pelarian selesai dijalankan[/color]"
		end_title = "TEWAS DI KAMAR 404 (DAY %d)" % day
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
	is_game_over = true
	end_id = "gameover"
	end_badge = "BAD ENDING • GUGUR DI KAMAR 404"
	end_steps_bb = "[color=#f87171]✖ Gagal bertahan hidup hingga tahap evakuasi selesai[/color]"
	end_title = "TEWAS DI KAMAR 404 (DAY %d)" % day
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
	if is_game_over or is_victory:
		return
	var data := {
		"stage": stage,
		"day": day,
		"player_name": player_name,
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
	player_name = str(d.get("player_name", "Raka"))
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

	is_game_over = false
	is_victory = false
	_refresh_room_event_labels()
	state_updated.emit()
	return true

func clear_save_game() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

# =========================================================================
# START NEW GAME (STOK SEIMBANG: 3 SUP & 3 AIR, BALANCING LAPAR/HAUS WAJAR)
# =========================================================================
func start_new_game(custom_name: String = "Raka", should_save: bool = true) -> void:
	var clean_name := custom_name.strip_edges()
	if clean_name.is_empty():
		clean_name = "Raka"
	player_name = clean_name
	selected_character = "raka"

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
	is_night_time = false

	health = 100
	sanity = 100
	# Mulai dalam keadaan cukup kenyang & terhidrasi (72%) sehingga tidak langsung boros di menit pertama!
	hunger = 72
	thirst = 72
	barricade = 80
	max_weapon_durability = 3
	weapon_durability = 3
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

	# Stok Makanan & Air Seimbang (3 Kaleng Sup & 3 Botol Air)
	inventory = {
		"food": 3,
		"water": 3,
		"medkit": 1,
		"weapon": true,
		"has_radio": false,
		"game_console": true,
		"rat_poison": 1,
		"toolkit": 1
	}

	daily_item_changes.clear()
	record_item_change("%s Sup +3" % ico("food"))
	record_item_change("%s Air +3" % ico("water"))
	record_item_change("%s P3K +1" % ico("medkit"))
	record_item_change("%s Pipa 3/3" % ico("pipe"))
	record_item_change("%s Racun +1" % ico("poison"))
	record_item_change("%s Perkakas +1" % ico("toolkit"))

	var cfg := get_stage_config(1)
	morning_diary_text = str(cfg["diary"])
	last_action_note = "☀️ Pagi Hari ke-1."
	last_room_event_id = ""
	last_room_event_stage = 0
	used_night_event_ids.clear()
	last_night_npc_id = ""
	_generate_daily_room_event()
	if should_save:
		save_game()
	state_updated.emit()

func reset_for_character(_char_id: String) -> void:
	start_new_game(player_name, true)

# Dipanggil ketika aksi pintu langsung selesai (Looting / Kamar non-VN / Barikade)
func _transition_to_night_after_door() -> void:
	door_used_today = true
	is_night_time = true
	daily_item_changes.clear()

# Dipanggil untuk pintu yang membuka obrolan VN siang hari agar tidak mendadak gelap di tengah dialog!
func _mark_door_used_keep_daytime_for_vn() -> void:
	door_used_today = true
	daily_item_changes.clear()

func finish_daytime_vn_and_turn_night() -> void:
	is_night_time = true
	save_game()
	state_updated.emit()

func _consume_weapon_durability() -> String:
	if not inventory["weapon"]:
		return ""
	if get_current_level() >= 2:
		weapon_durability = maxi(0, weapon_durability - 1)
		record_item_change("%s Pipa -1" % ico("pipe"))
		if weapon_durability <= 0:
			inventory["weapon"] = false
			return " (Pipa Besi Patah!)"
		return " (Pipa %d/%d)" % [weapon_durability, max_weapon_durability]
	return " (Pipa %d/%d)" % [weapon_durability, max_weapon_durability]

# =========================================================================
# SISTEM CRAFTING / RAKIT INSTALASI KAMAR 404 (KOTAK PERKAKAS)
# =========================================================================
func craft_room_upgrade(upgrade_id: String) -> Dictionary:
	if is_game_over or is_victory:
		return { "ok": false, "msg": "" }
	if bool(crafted_upgrades.get(upgrade_id, false)):
		return { "ok": false, "msg": "Instalasi ini sudah terpasang di Kamar 404!" }
	if int(inventory.get("toolkit", 0)) <= 0:
		var no_tool := "Stok Kotak Perkakas habis! Cari Perkakas di kamar tetangga atau koridor."
		notification_triggered.emit(no_tool)
		return { "ok": false, "msg": no_tool }

	inventory["toolkit"] -= 1
	record_item_change("%s Perkakas -1" % ico("toolkit"))
	crafted_upgrades[upgrade_id] = true
	var msg := ""

	match upgrade_id:
		"rain_catcher":
			inventory["water"] += 1
			record_item_change("%s Penampung Air" % ico("rain"))
			record_item_change("%s Air +1" % ico("water"))
			msg = "🌧️ Penampung Air Hujan terpasang di jendela! (+1 Air langsung & +1 Air gratis tiap 2 hari!)"
		"tin_alarm":
			barricade = clampi(barricade + 15, 0, 100)
			record_item_change("%s Alarm Kaleng" % ico("alarm"))
			msg = "🔔 Alarm Kaleng Pintu terpasang! (+15% Barikade, keropos malam berkurang 50%, & deteksi tamu malam!)"
		"pipe_reinforced":
			max_weapon_durability = 5
			inventory["weapon"] = true
			weapon_durability = 5
			record_item_change("%s Pipa Baja 5/5" % ico("pipe"))
			msg = "🔩 Pipa Besi Diperkuat Baut Baja! Ketahanan maksimum naik menjadi 5/5!"

	last_action_note = msg
	_refresh_room_event_labels()
	save_game()
	state_updated.emit()
	notification_triggered.emit(msg)
	return { "ok": true, "msg": msg }

# =========================================================================
# INTERAKSI INFORMASI OBJEK KAMAR
# =========================================================================
func inspect_window() -> String:
	var time_icon := "🌙 Malam" if is_night_time else "☀️ Siang"
	var msg := ""
	match get_current_level():
		1:
			msg = "[%s] Dari jendela Lantai 4 terlihat asap kebakaran dan beberapa zombie berjalan pincang di jalanan bawah." % time_icon
		2:
			msg = "[%s] Kerumunan zombie semakin padat di halaman apartemen. Lampu jalanan sudah padam." % time_icon
		3:
			msg = "[%s] Kabut asap merah menyelimuti kota. Kawanan zombie berkumpul di pintu lobi bawah." % time_icon
		4:
			msg = "[%s] Zombie mutasi berlarian cepat di jalanan! Terdengar suara tembakan samar dari kejauhan." % time_icon
		_:
			msg = "[%s] Ratusan zombie mengepung gedung! Lampu sorot helikopter mulai terlihat di balik awan asap." % time_icon
	return msg

# =========================================================================
# GENERATOR & RESOLVER EVENT DALAM KAMAR (TAB 3 — IKON SVG ANTI-HILANG & GLOW SEVERITY)
# =========================================================================
func _generate_daily_room_event() -> void:
	if stage <= 2:
		current_room_event = {}
		room_event_resolved = true
		room_event_result_text = "✓ Kamar 404 aman terkendali hari ini."
		return

	var trigger_chance := 0.35 if (last_room_event_stage == stage - 1) else 0.75
	if randf() > trigger_chance:
		current_room_event = {}
		room_event_resolved = true
		room_event_result_text = "✓ Tidak ada gangguan hama atau kerusakan di dalam kamar hari ini."
		return

	room_event_resolved = false
	room_event_result_text = ""
	var cur_lvl := get_current_level()

	var all_room_events: Array[Dictionary] = [
		{
			"id": "rat_shelf",
			"severity": "warning",
			"min_level": 1,
			"max_level": 3,
			"title": "TIKUS GOT DI LEMARI STOK",
			"desc": "Seekor tikus got menyelinap dan menggerogoti rak penyimpanan makanan!\n\n[b]Risiko Malam:[/b] %s [b]Sup -1[/b]" % ico("food"),
			"penalty_desc": "%s Sup -1 (Dimakan Tikus)" % ico("food")
		},
		{
			"id": "roach_bed",
			"severity": "danger",
			"min_level": 1,
			"max_level": 3,
			"title": "SARANG KECOAK DI KASUR",
			"desc": "Puluhan kecoak keluar dari celah lantai yang lembap menuju kasurmu!\n\n[b]Risiko Malam:[/b] %s [b]Terluka & Cemas[/b]" % ico("medkit"),
			"penalty_desc": "%s Terluka & Cemas (Digigit Serangga)" % ico("medkit")
		},
		{
			"id": "green_pipe",
			"severity": "danger",
			"min_level": 2,
			"max_level": 4,
			"title": "PIPA CAIRAN KIMIA BOCOR",
			"desc": "Cairan kimia hijau menetes dari pipa langit-langit Kamar 404 dan mengeluarkan uap beracun!\n\n[b]Risiko Malam:[/b] %s [b]Terluka (-15%% HP)[/b]" % ico("medkit"),
			"penalty_desc": "%s Terluka (Uap Pipa Bocor)" % ico("medkit")
		},
		{
			"id": "rat_pack",
			"severity": "warning",
			"min_level": 2,
			"max_level": 4,
			"title": "KAWANAN TIKUS GOT LAPAR",
			"desc": "Tiga ekor tikus got menyerang rak makanan dan menggigit botol air minum di lemari!\n\n[b]Risiko Malam:[/b] %s [b]Sup -1[/b]  &  %s [b]Air -1[/b]" % [ico("food"), ico("water")],
			"penalty_desc": "%s Sup -1  &  %s Air -1 (Dirusak Tikus)" % [ico("food"), ico("water")]
		},
		{
			"id": "gas_vent",
			"severity": "warning",
			"min_level": 3,
			"max_level": 5,
			"title": "BAU BANGKAI DI VENTILASI",
			"desc": "Udara beracun dari lorong zombie merembes lewat lubang ventilasi atas pintu!\n\n[b]Risiko Malam:[/b] [b]Kewarasan Turun (Cemas)[/b]",
			"penalty_desc": "Cemas Berat (Uap Ventilasi)"
		},
		{
			"id": "short_circuit",
			"severity": "danger",
			"min_level": 3,
			"max_level": 5,
			"title": "TIKUS MENGGIGIT KABEL MEJA",
			"desc": "Tikus menggigit kabel listrik di belakang meja hingga memercikkan bunga api!\n\n[b]Risiko Malam:[/b] %s [b]Terluka[/b]  &  [b]Barikade -10%%[/b]" % ico("medkit"),
			"penalty_desc": "%s Terluka & Barikade -10%%" % ico("medkit")
		},
		{
			"id": "mutant_rat",
			"severity": "danger",
			"min_level": 4,
			"max_level": 5,
			"title": "TIKUS TERINFEKSI VIRUS ZOMBIE",
			"desc": "Tikus besar bermata merah pembawa virus zombie mencakar lemari makananmu!\n\n[b]Risiko Malam:[/b] %s [b]Terluka Parah[/b]  &  %s [b]Sup -1[/b]" % [ico("medkit"), ico("food")],
			"penalty_desc": "%s Terluka  &  %s Sup -1 (Tikus Zombie)" % [ico("medkit"), ico("food")]
		},
		{
			"id": "toxic_mold",
			"severity": "danger",
			"min_level": 4,
			"max_level": 5,
			"title": "SPORA JAMUR WABAH DI RAK",
			"desc": "Spora jamur hitam dan kutu wabah tumbuh di dekat penyimpanan logistik!\n\n[b]Risiko Malam:[/b] %s [b]Sup -1[/b]  &  %s [b]Terluka[/b]" % [ico("food"), ico("medkit")],
			"penalty_desc": "%s Sup -1  &  %s Terluka (Spora Wabah)" % [ico("food"), ico("medkit")]
		},
		{
			"id": "final_quake",
			"severity": "danger",
			"min_level": 5,
			"max_level": 5,
			"title": "DINDING RETAK & SERBUAN TIKUS",
			"desc": "Getaran kerumunan zombie di lantai bawah meretakkan dinding pipa dan memicu tikus masuk!\n\n[b]Risiko Malam:[/b] %s [b]Terluka[/b]  &  [b]Barikade -15%%[/b]" % ico("medkit"),
			"penalty_desc": "%s Terluka & Barikade -15%%" % ico("medkit")
		}
	]

	var candidates: Array[Dictionary] = []
	for ev in all_room_events:
		if cur_lvl >= int(ev["min_level"]) and cur_lvl <= int(ev["max_level"]) and str(ev["id"]) != last_room_event_id:
			candidates.append(ev)
	if candidates.is_empty():
		candidates = all_room_events

	var picked: Dictionary = candidates[randi() % candidates.size()]
	current_room_event = picked.duplicate()
	last_room_event_id = str(current_room_event["id"])
	last_room_event_stage = stage
	_refresh_room_event_labels()

func _refresh_room_event_labels() -> void:
	if current_room_event.is_empty():
		return
	var ev_id: String = str(current_room_event.get("id", ""))
	match ev_id:
		"rat_shelf", "rat_pack", "mutant_rat":
			current_room_event["opt1_label"] = "Pakai Racun Tikus (Stok: %d)" % inventory["rat_poison"]
			current_room_event["opt2_label"] = "Gebuk Pakai Pipa Besi (%s)" % ("%d/%d" % [weapon_durability, max_weapon_durability] if inventory["weapon"] else "Patah")
		"roach_bed", "final_quake":
			current_room_event["opt1_label"] = "Semprot Racun Hama (Stok: %d)" % inventory["rat_poison"]
			current_room_event["opt2_label"] = "Tutup Celah Pakai Perkakas (Stok: %d)" % inventory["toolkit"]
		"green_pipe":
			current_room_event["opt1_label"] = "Tambal Pipa Pakai Perkakas (Stok: %d)" % inventory["toolkit"]
			current_room_event["opt2_label"] = "Siram Pakai 1 Botol Air (Stok: %d)" % inventory["water"]
		"gas_vent":
			current_room_event["opt1_label"] = "Segel Ventilasi Pakai Perkakas (Stok: %d)" % inventory["toolkit"]
			current_room_event["opt2_label"] = "Alihkan Pikiran dengan Game"
		"short_circuit":
			current_room_event["opt1_label"] = "Perbaiki Kabel Pakai Perkakas (Stok: %d)" % inventory["toolkit"]
			current_room_event["opt2_label"] = "Pasang Racun Tikus (Stok: %d)" % inventory["rat_poison"]
		"toxic_mold":
			current_room_event["opt1_label"] = "Semprot Racun Hama (Stok: %d)" % inventory["rat_poison"]
			current_room_event["opt2_label"] = "Bersihkan Pakai P3K (Stok: %d)" % inventory["medkit"]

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
				msg = "Stok Racun Tikus habis!"
				notification_triggered.emit(msg)
				return msg
			inventory["rat_poison"] -= 1
			record_item_change("%s Racun -1" % ico("poison"))
			sanity = clampi(sanity + 15, 0, 100)
			_refresh_status_flags()
			if ev_id == "rat_pack" or ev_id == "mutant_rat":
				inventory["food"] += 1
				record_item_change("%s Sup +1" % ico("food"))
				msg = "✓ Hama dibasmi dengan Racun Tikus! (+1 Kaleng Sup terselamatkan)"
			else:
				msg = "✓ Hama di Kamar 404 berhasil dibasmi dengan Racun Tikus!"
		else:
			if inventory["toolkit"] <= 0:
				msg = "Stok Perkakas habis!"
				notification_triggered.emit(msg)
				return msg
			inventory["toolkit"] -= 1
			record_item_change("%s Perkakas -1" % ico("toolkit"))
			barricade = clampi(barricade + 15, 0, 100)
			sanity = clampi(sanity + 12, 0, 100)
			_refresh_status_flags()
			msg = "✓ Kerusakan kamar berhasil diperbaiki dengan Perkakas (+15% Barikade)!"
	else:
		if ev_id in ["rat_shelf", "rat_pack", "mutant_rat"]:
			if not inventory["weapon"]:
				msg = "Pipa Besi sedang patah!"
				notification_triggered.emit(msg)
				return msg
			var wear := _consume_weapon_durability()
			msg = "✓ Tikus berhasil diusir dengan Pipa Besi!%s" % wear
		elif ev_id in ["roach_bed", "final_quake"]:
			if inventory["toolkit"] <= 0:
				msg = "Stok Perkakas habis!"
				notification_triggered.emit(msg)
				return msg
			inventory["toolkit"] -= 1
			record_item_change("%s Perkakas -1" % ico("toolkit"))
			barricade = clampi(barricade + 15, 0, 100)
			msg = "✓ Celah lantai berhasil ditutup rapat dengan Perkakas (+15% Barikade)!"
		elif ev_id == "green_pipe":
			if inventory["water"] <= 0:
				msg = "Stok Botol Air habis!"
				notification_triggered.emit(msg)
				return msg
			inventory["water"] -= 1
			record_item_change("%s Air -1" % ico("water"))
			msg = "✓ Cairan kimia pipa berhasil dibilas bersih dengan 1 Botol Air!"
		elif ev_id == "gas_vent":
			sanity = clampi(sanity + 15, 0, 100)
			_refresh_status_flags()
			msg = "✓ Kamu menutup hidung dengan kain dan menenangkan diri dengan Game!"
		elif ev_id == "short_circuit":
			if inventory["rat_poison"] <= 0:
				msg = "Stok Racun Tikus habis!"
				notification_triggered.emit(msg)
				return msg
			inventory["rat_poison"] -= 1
			record_item_change("%s Racun -1" % ico("poison"))
			msg = "✓ Tikus penggigit kabel berhasil dibasmi dengan Racun Tikus!"
		elif ev_id == "toxic_mold":
			if inventory["medkit"] <= 0:
				msg = "Stok P3K habis!"
				notification_triggered.emit(msg)
				return msg
			inventory["medkit"] -= 1
			record_item_change("%s P3K -1" % ico("medkit"))
			health = clampi(health + 25, 0, 100)
			_refresh_status_flags()
			msg = "✓ Rak lemari disterilkan dengan antiseptik P3K (+25% HP)!"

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
func play_game_console() -> String:
	if is_game_over or is_victory:
		return ""
	if not inventory.get("game_console", true):
		return ""
	if game_played_today:
		var m := "Baterai Game Portabel habis hari ini. Mainkan lagi besok!"
		notification_triggered.emit(m)
		return m
	game_played_today = true
	sanity = clampi(sanity + 25, 0, 100)
	_refresh_status_flags()
	record_item_change("%s Pikiran Tenang" % ico("game"))
	var msg := "🎮 Bermain Game Portabel (Pikiran lebih tenang)"
	last_action_note = msg
	save_game()
	state_updated.emit()
	notification_triggered.emit(msg)
	return msg

func eat_food_from_shelf() -> String:
	if is_game_over or is_victory:
		return ""
	if inventory["food"] <= 0:
		var m := "Stok Kaleng Sup habis!"
		notification_triggered.emit(m)
		return m
	if hunger >= 92 and not is_hungry:
		var m := "Perutmu masih sangat kenyang, hemat makananmu!"
		notification_triggered.emit(m)
		return m

	inventory["food"] -= 1
	hunger = clampi(hunger + 55, 0, 100)
	_refresh_status_flags()
	record_item_change("%s Sup -1" % ico("food"))
	last_action_note = "Makan 1 Kaleng Sup"
	save_game()
	state_updated.emit()
	notification_triggered.emit("🍲 Makan 1 Kaleng Sup (Kenyang)")
	return last_action_note

func drink_water_from_shelf() -> String:
	if is_game_over or is_victory:
		return ""
	if inventory["water"] <= 0:
		var m := "Stok Botol Air habis!"
		notification_triggered.emit(m)
		return m
	if thirst >= 92 and not is_thirsty:
		var m := "Kamu belum haus, hemat persediaan airmu!"
		notification_triggered.emit(m)
		return m

	inventory["water"] -= 1
	thirst = clampi(thirst + 55, 0, 100)
	sanity = clampi(sanity + 10, 0, 100)
	_refresh_status_flags()
	record_item_change("%s Air -1" % ico("water"))
	last_action_note = "Minum 1 Botol Air"
	save_game()
	state_updated.emit()
	notification_triggered.emit("💧 Minum 1 Botol Air (Segar)")
	return last_action_note

func use_medkit_from_shelf() -> String:
	if is_game_over or is_victory:
		return ""
	if inventory["medkit"] <= 0:
		var m := "Stok Kotak P3K habis!"
		notification_triggered.emit(m)
		return m
	if not is_injured and health >= 92:
		var m := "Kondisi fisikmu sehat, simpan P3K untuk saat terluka."
		notification_triggered.emit(m)
		return m

	inventory["medkit"] -= 1
	health = clampi(health + 60, 0, 100)
	is_injured = false
	_refresh_status_flags()
	record_item_change("%s P3K -1" % ico("medkit"))
	last_action_note = "Mengobati luka dengan P3K"
	save_game()
	state_updated.emit()
	notification_triggered.emit("➕ Luka diobati dengan P3K")
	return last_action_note

func use_radio_on_table() -> String:
	if is_game_over or is_victory:
		return ""
	if not inventory.get("has_radio", false):
		var m := "Kamu belum memiliki Radio."
		notification_triggered.emit(m)
		return m
	if radio_used_today:
		var m := "Radio sudah dinyalakan hari ini."
		notification_triggered.emit(m)
		return m

	radio_used_today = true
	sanity = clampi(sanity + 25, 0, 100)
	_refresh_status_flags()
	record_item_change("%s Sinyal Radio" % ico("radio"))
	var msg := ""
	if bool(quest_flags.get("has_vaccine_case", false)):
		quest_flags["hazmat_signal_sent"] = true
		msg = "📻 KODE SAMPEL VAKSIN DITERIMA! Regu Ekstraksi Lapis Baja Hazmat menjemputmu malam ini (Klik Tempat Tidur)!"
	elif bool(quest_flags.get("has_roof_flare", false)):
		if stage >= 5:
			quest_flags["heli_signal_sent"] = true
			msg = "📻 FREKUENSI & SUAR ATAP TERHUBUNG! Helikopter Penyelamat mendarat di atap malam ini (Klik Tempat Tidur)!"
		else:
			msg = "📻 Frekuensi Helikopter tersimpan! Helikopter baru masuk jangkauan atap mulai Day 5—bertahanlah!"
	else:
		msg = "📻 Sinyal darurat lemah. Cari Suar & Kode Frekuensi Atap (Kamar 401/405) atau Sampel Vaksin agar bisa dievakuasi!"
	last_action_note = msg
	save_game()
	state_updated.emit()
	notification_triggered.emit(msg)
	return msg

func check_pending_victory_on_sleep() -> bool:
	if bool(quest_flags.get("hazmat_signal_sent", false)) and bool(quest_flags.get("has_vaccine_case", false)):
		trigger_victory_state(
			"EKSTRAKSI SAMPEL VAKSIN BERHASIL! (DAY %d)" % day,
			"Sinyal verifikasi dari Radio Kamar 404 memandu kendaraan lapis baja Hazmat menerobos halaman gedung. Kamu dievakuasi dengan pengawalan ketat bersama Koper Sampel Vaksin yang menjadi harapan hidup seluruh kota!",
			"hazmat",
			"ENDING 2/4 • EKSTRAKSI MEDIS HAZMAT",
			"%s [color=#4ade80]✓ Kartu Akses 405[/color]   ➔   %s [color=#4ade80]✓ Sampel Vaksin 405[/color]   ➔   %s [color=#4ade80]✓ Sinyal Ekstraksi Hazmat[/color]" % [ico("keycard", 18), ico("vaccine", 18), ico("radio", 18)]
		)
		return true
	if bool(quest_flags.get("heli_signal_sent", false)) and inventory.get("has_radio", false) and bool(quest_flags.get("has_roof_flare", false)):
		trigger_victory_state(
			"EVAKUASI HELIKOPTER ATAP BERHASIL! (DAY %d)" % day,
			"Kamu berlari ke atap Lantai 4 dan menyalakan Suar Merah tepat setelah memancarkan kode frekuensi Radio! Helikopter penyelamat militer menembus kepulan asap malam dan menarikmu naik meninggalkan kerumunan zombie di bawah!",
			"helicopter",
			"ENDING 1/4 • EVAKUASI HELIKOPTER ATAP",
			"%s [color=#4ade80]✓ Radio Darurat[/color]   ➔   %s [color=#4ade80]✓ Suar & Frekuensi Atap[/color]   ➔   %s [color=#4ade80]✓ Pancaran Sinyal Atap[/color]" % [ico("radio", 18), ico("flare", 18), ico("radio", 18)]
		)
		return true
	if stage >= max_stages:
		trigger_victory_state(
			"PENYINTAS TERAKHIR HARI KE-30! (DAY %d)" % day,
			"Satu bulan penuh bertahan di balik barikade Kamar 404! Saat matahari pagi Hari ke-30 terbit, pasukan operasi pembersihan militer menyapu bersih seluruh lantai gedung dan menyambutmu keluar hidup-hidup!",
			"day30",
			"ENDING 4/4 • PENYINTAS LOCKDOWN 30 HARI",
			"%s [color=#4ade80]✓ Bertahan Minggu 1[/color]   ➔   %s [color=#4ade80]✓ Bertahan Zona Merah[/color]   ➔   %s [color=#4ade80]✓ Selamat Hingga Day 30[/color]" % [ico("food", 18), ico("pipe", 18), ico("medkit", 18)]
		)
		return true
	return false

func get_ending_routes_progress_bb() -> String:
	var r1_s1 := "[color=#15803d]✓ Radio[/color]" if inventory.get("has_radio", false) else "[color=#92400e]○ Cari Radio[/color]"
	var r1_s2 := "[color=#15803d]✓ Suar Atap[/color]" if quest_flags.get("has_roof_flare", false) else "[color=#92400e]○ Suar (401/405)[/color]"
	var r1_s3 := "[color=#15803d]✓ Sinyal Siap![/color]" if quest_flags.get("heli_signal_sent", false) else "[color=#92400e]○ Radio (Day 5+)[/color]"

	var r2_s1 := "[color=#15803d]✓ Kartu 405[/color]" if quest_flags.get("has_keycard_405", false) else "[color=#92400e]○ Kartu (Meja 401)[/color]"
	var r2_s2 := "[color=#15803d]✓ Vaksin[/color]" if quest_flags.get("has_vaccine_case", false) else "[color=#92400e]○ Vaksin (Lab 405)[/color]"
	var r2_s3 := "[color=#15803d]✓ Jemputan Siap![/color]" if quest_flags.get("hazmat_signal_sent", false) else "[color=#92400e]○ Lapor 405/Radio[/color]"

	var r3_s1 := "[color=#15803d]✓ Peta Siska[/color]" if quest_flags.get("has_sewer_map", false) else "[color=#92400e]○ Bantu 402[/color]"
	var r3_s2 := "[color=#15803d]✓ Pemotong[/color]" if quest_flags.get("has_bolt_cutter", false) else "[color=#92400e]○ Alat (Kamar 403)[/color]"
	var r3_s3 := "[color=#15803d]✓ Siap Kabur![/color]" if (quest_flags.get("has_sewer_map", false) and quest_flags.get("has_bolt_cutter", false)) else "[color=#92400e]○ Jemput di 402[/color]"

	return (
		"[b]Tahapan Menuju Ending (4 Rute Keluar):[/b]\n" +
		"1. %s [b]Helikopter:[/b] %s ➔ %s ➔ %s\n" % [ico("flare", 16), r1_s1, r1_s2, r1_s3] +
		"2. %s [b]Vaksin Hazmat:[/b] %s ➔ %s ➔ %s\n" % [ico("vaccine", 16), r2_s1, r2_s2, r2_s3] +
		"3. %s [b]Terowongan 402:[/b] %s ➔ %s ➔ %s\n" % [ico("cutter", 16), r3_s1, r3_s2, r3_s3] +
		"4. %s [b]Lockdown Penuh:[/b] Bertahan hidup hingga [b]Day 30[/b] (Sekarang Day %d)" % [ico("pipe", 16), day]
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
	match room_id:
		"401":
			var v401 := int(room_visit_counts.get("401", 0))
			if v401 == 0:
				return "🚪 Kamar 401 — Pintu sedikit terbuka & gelap. Geledah dapur, meja dokumen, & loker terkunci."
			return "🚪 Kamar 401 (Kunjungan #%d) — Ruangan berubah menjadi tempat persembunyian gelap dengan sisa barang baru." % (v401 + 1)
		"402":
			if quest_flags.get("has_sewer_map", false) and quest_flags.get("has_bolt_cutter", false):
				return "🚪 Kamar 402 — 🔓 RUTE TEROWONGAN LENGKAP! Ketuk untuk mengajak Siska kabur keluar gedung!"
			elif quest_flags.get("has_sewer_map", false):
				return "🚪 Kamar 402 — Siska menunggu Pemotong Rantai dari Kamar 403 (bisa barter / berobat)."
			return "🚪 Kamar 402 — Tampak celah cahaya lampu darurat penghuni dari bawah pintu."
		"403":
			var v403 := int(room_visit_counts.get("403", 0))
			if not quest_flags.get("has_bolt_cutter", false):
				return "🚪 Kamar 403 — Ruang teknisi gelap penuh bekas cakaran. Ada meja perkakas berat & loker dirantai."
			return "🚪 Kamar 403 (Kunjungan #%d) — Gelap & rawan sergapan zombie, menyimpan peti P3K & logistik." % (v403 + 1)
		"405":
			if not quest_flags.get("unlocked_405", false):
				if quest_flags.get("has_keycard_405", false):
					return "💳 Kamar 405 — Kartu Akses 405 siap! Klik untuk membuka segel Lab Pos Karantina."
				return "🔒 Kamar 405 — Disegel magnetik Karantina! Cari Kartu Akses 405 di Kamar 401 (atau bobol 2 Perkakas)."
			if quest_flags.get("has_vaccine_case", false):
				return "🚪 Kamar 405 — 🧬 REGU EKSTRAKSI HAZMAT SIAGA! Serahkan Koper Sampel Vaksin untuk Evakuasi!"
			return "🔓 Kamar 405 — Lab Pos Karantina terbuka! Masuk untuk mencari Koper Sampel Vaksin."
		"corridor":
			return "📦 Pos Jaga & Troli Logistik Koridor — Masuk untuk menggeledah troli medis, meja jaga, & loker."
	return ""

func try_open_corridor_target(target_id: String, with_weapon: bool) -> Dictionary:
	if is_game_over or is_victory:
		return {}

	if target_id == "405" and not bool(quest_flags.get("unlocked_405", false)):
		if bool(quest_flags.get("has_keycard_405", false)):
			quest_flags["unlocked_405"] = true
			notification_triggered.emit("💳 Kartu Akses 405 diterima! Segel magnetik Pos Karantina terbuka!")
			return start_room_exploration("405", with_weapon)
		else:
			return {
				"mode": "locked_405",
				"can_force": int(inventory.get("toolkit", 0)) >= 2,
				"msg": "🔒 Pintu Kamar 405 disegel magnetik Karantina!\n• Cari Kartu Akses 405 di Laci Meja Kamar 401, ATAU\n• Bobol paksa segelnya menggunakan 2 Kotak Perkakas."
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
		notification_triggered.emit("Butuh minimal 2 Kotak Perkakas untuk membobol segel magnetik!")
		return {}
	inventory["toolkit"] -= 2
	quest_flags["unlocked_405"] = true
	visited_rooms["405"] = true
	record_item_change("%s Perkakas -2" % ico("toolkit"))
	notification_triggered.emit("🧰 Segel Kamar 405 berhasil dibobol paksa dengan 2 Perkakas!")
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
			title_str = "KAMAR 401 — APARTEMEN GELAP" if v_count == 0 else "KAMAR 401 — SARANG PENGUNGSI LAMA"
			bg_svg = "res://assets/backgrounds/explore_room_401.svg"
			spots = [
				{ "name": "🗄️ Kulkas & Dapur", "hint": "Cari sisa makanan kaleng & botol air (+22% Bising)", "locked": false, "searched": false, "noise_add": 22, "pool": "kitchen" },
				{ "name": "🗂️ Laci Meja Dokumen", "hint": ("Tampak kartu kuning menyembul di laci (+20% Bising)" if not quest_flags.get("has_keycard_405", false) else "Geledah laci catatan & laci obat (+20% Bising)"), "locked": false, "searched": false, "noise_add": 20, "pool": "desk_401" },
				{ "name": "🔒 Lemari Besi Terkunci", "hint": "Pakai 1 Perkakas (Senyap) atau Bongkar Paksa (+42% Bising)", "locked": true, "searched": false, "noise_add": 42, "pool": "safe_401" },
				{ "name": "🎒 Ransel Pojok Gelap", "hint": "Tas besar di dekat pintu kamar mandi (+26% Bising)", "locked": false, "searched": false, "noise_add": 26, "pool": "bag_general" }
			]
		"403":
			title_str = "KAMAR 403 — RUANG TEKNISI GELAP" if v_count == 0 else "KAMAR 403 — ZONA CAKARAN ZOMBIE"
			bg_svg = "res://assets/backgrounds/explore_room_403.svg"
			spots = [
				{ "name": "📦 Rak Besi Logistik", "hint": "Periksa kotak ransum di rak besi (+24% Bising)", "locked": false, "searched": false, "noise_add": 24, "pool": "shelf_403" },
				{ "name": "🧰 Meja Kerja Teknisi", "hint": ("Ada alat Pemotong Rantai Baja di atas meja (+22% Bising)" if not quest_flags.get("has_bolt_cutter", false) else "Cari sisa perkakas & racun hama (+22% Bising)"), "locked": false, "searched": false, "noise_add": 22, "pool": "bench_403" },
				{ "name": "🔒 Loker Darurat Dirantai", "hint": "Pakai 1 Perkakas (Senyap) atau Bongkar Paksa (+44% Bising)", "locked": true, "searched": false, "noise_add": 44, "pool": "locker_403" },
				{ "name": "➕ Peti Medis Sudut", "hint": "Peti darurat di sudut tergelap ruangan (+26% Bising)", "locked": false, "searched": false, "noise_add": 26, "pool": "med_crate" }
			]
		"405":
			title_str = "KAMAR 405 — LAB POS KARANTINA"
			bg_svg = "res://assets/backgrounds/explore_room_405.svg"
			spots = [
				{ "name": "🧪 Kulkas Serum Medis", "hint": "Ambil stok P3K & air steril (+20% Bising)", "locked": false, "searched": false, "noise_add": 20, "pool": "med_crate" },
				{ "name": "💻 Meja Komando Evakuasi", "hint": "Dokumen frekuensi helikopter & suar (+20% Bising)", "locked": false, "searched": false, "noise_add": 20, "pool": "desk_405" },
				{ "name": "🔒 Pedestal Koper Vaksin", "hint": "Koper Bio-Riset Terkunci! (1 Perkakas / Bongkar Paksa)", "locked": true, "searched": false, "noise_add": 40, "pool": "vaccine_405" },
				{ "name": "📦 Peti Ransum Hazmat", "hint": "Persediaan makanan & disinfektan (+24% Bising)", "locked": false, "searched": false, "noise_add": 24, "pool": "kitchen" }
			]
		_:
			title_str = "POS JAGA & TROLI KORIDOR LANTAI 4"
			bg_svg = "res://assets/backgrounds/explore_corridor_depot.svg"
			spots = [
				{ "name": "🛒 Troli Darurat Koridor", "hint": "Ambil sisa makanan, air, & obat (+22% Bising)", "locked": false, "searched": false, "noise_add": 22, "pool": "kitchen" },
				{ "name": "📻 Meja Pos Sekuriti", "hint": "Periksa laci penjaga & perangkat radio (+22% Bising)", "locked": false, "searched": false, "noise_add": 22, "pool": "guard_desk" },
				{ "name": "🔒 Loker Dinding Darurat", "hint": "Pakai 1 Perkakas (Senyap) atau Pecahkan Kaca (+42% Bising)", "locked": true, "searched": false, "noise_add": 42, "pool": "locker_403" },
				{ "name": "📦 Kardus Tangga Darurat", "hint": "Tumpukan kardus dekat tangga zombie (+28% Bising)", "locked": false, "searched": false, "noise_add": 28, "pool": "bag_general" }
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
		"last_find_text": "Sorotkan senter ke objek di dalam ruangan untuk menggeledah. Pulang sebelum kebisingan memancing zombie!",
		"encounter": {}
	}
	state_updated.emit()
	return { "mode": "explore", "data": active_explore }

func search_explore_spot(spot_idx: int, use_toolkit_silently: bool = false) -> Dictionary:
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
			record_item_change("%s Perkakas -1" % ico("toolkit"))
			added_noise = 10
			tool_note = " (Dibuka senyap pakai Perkakas!)"
		else:
			added_noise = int(sp.get("noise_add", 42))
			tool_note = " (Dibongkar paksa — SUARA KERAS!)"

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
				q_list.append("💳 Kartu Akses 405")
				record_item_change("%s Kartu 405" % ico("keycard"))
				found_parts.append("💳 KARTU AKSES KAMAR 405 (Tahap 1 Rute Vaksin!)")
			bag["rat_poison"] = int(bag["rat_poison"]) + 1
			found_parts.append("+1 Racun Hama")
		"safe_401":
			if not bool(quest_flags.get("has_roof_flare", false)):
				quest_flags["has_roof_flare"] = true
				q_list.append("🧨 Suar & Kode Atap")
				record_item_change("%s Suar Atap" % ico("flare"))
				found_parts.append("🧨 SUAR & KODE FREKUENSI ATAP (Tahap 2 Rute Helikopter!)")
			bag["medkit"] = int(bag["medkit"]) + 1
			bag["food"] = int(bag["food"]) + 1
			found_parts.append("+1 P3K & +1 Sup")
		"bench_403":
			if not bool(quest_flags.get("has_bolt_cutter", false)):
				quest_flags["has_bolt_cutter"] = true
				q_list.append("⛓️ Pemotong Rantai")
				record_item_change("%s Pemotong Rantai" % ico("cutter"))
				found_parts.append("⛓️ PEMOTONG RANTAI BAJA (Tahap 2 Rute Terowongan Siska!)")
			bag["toolkit"] = int(bag["toolkit"]) + 1
			found_parts.append("+1 Perkakas")
		"locker_403":
			if not bool(inventory.get("has_radio", false)):
				inventory["has_radio"] = true
				q_list.append("📻 Radio Darurat")
				record_item_change("%s Radio +1" % ico("radio"))
				found_parts.append("📻 RADIO DARURAT UTUH (Tahap 1 Rute Helikopter!)")
			else:
				bag["medkit"] = int(bag["medkit"]) + 1
				bag["toolkit"] = int(bag["toolkit"]) + 1
				found_parts.append("+1 P3K & +1 Perkakas")
		"desk_405":
			if not bool(quest_flags.get("has_roof_flare", false)):
				quest_flags["has_roof_flare"] = true
				q_list.append("🧨 Suar & Kode Atap")
				record_item_change("%s Suar Atap" % ico("flare"))
				found_parts.append("🧨 SUAR & KODE FREKUENSI ATAP (Tahap 2 Rute Helikopter!)")
			bag["water"] = int(bag["water"]) + 1
			found_parts.append("+1 Air Steril")
		"vaccine_405":
			if not bool(quest_flags.get("has_vaccine_case", false)):
				quest_flags["has_vaccine_case"] = true
				q_list.append("🧬 Koper Sampel Vaksin")
				record_item_change("%s Sampel Vaksin" % ico("vaccine"))
				found_parts.append("🧬 KOPER SAMPEL VAKSIN (Tahap 2 Rute Hazmat!)")
			bag["medkit"] = int(bag["medkit"]) + 1
			found_parts.append("+1 P3K Serum")
		"guard_desk":
			if not bool(inventory.get("has_radio", false)) and stage >= 2:
				inventory["has_radio"] = true
				q_list.append("📻 Radio Darurat")
				record_item_change("%s Radio +1" % ico("radio"))
				found_parts.append("📻 RADIO DARURAT UTUH!")
			elif not bool(quest_flags.get("has_keycard_405", false)) and stage >= 3:
				quest_flags["has_keycard_405"] = true
				q_list.append("💳 Kartu Akses 405")
				record_item_change("%s Kartu 405" % ico("keycard"))
				found_parts.append("💳 KARTU AKSES 405 CADANGAN!")
			else:
				bag["toolkit"] = int(bag["toolkit"]) + 1
				bag["water"] = int(bag["water"]) + 1
				found_parts.append("+1 Perkakas & +1 Air")
		"med_crate":
			bag["medkit"] = int(bag["medkit"]) + 1
			bag["water"] = int(bag["water"]) + 1
			found_parts.append("+1 P3K & +1 Air")
		"shelf_403":
			bag["food"] = int(bag["food"]) + 1
			bag["rat_poison"] = int(bag["rat_poison"]) + 1
			found_parts.append("+1 Sup & +1 Racun")
		"bag_general":
			if randf() < 0.5:
				bag["food"] = int(bag["food"]) + 1
				bag["toolkit"] = int(bag["toolkit"]) + 1
				found_parts.append("+1 Sup & +1 Perkakas")
			else:
				bag["water"] = int(bag["water"]) + 1
				bag["rat_poison"] = int(bag["rat_poison"]) + 1
				found_parts.append("+1 Air & +1 Racun")
		_:
			bag["food"] = int(bag["food"]) + 1
			bag["water"] = int(bag["water"]) + 1
			found_parts.append("+1 Kaleng Sup & +1 Botol Air")

	var find_msg := "✓ %s: Ditemukan %s%s" % [str(sp["name"]), ", ".join(found_parts), tool_note]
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

	var triggered_encounter := false
	if ambush_prob > 0.0 and randf() < ambush_prob:
		triggered_encounter = true
		var is_bandit := (randf() < 0.28 and str(active_explore["room_id"]) != "405")
		if is_bandit:
			active_explore["encounter"] = {
				"enemy": "bandit",
				"title": "⚠️ PENJARAH LIAR MENYERGAP!",
				"desc": "Suara gaduhmu menarik perhatian seorang Penjarah Bersenjata yang bersembunyi di koridor! Dia menghadang pintu keluar sambil mengincar tas jarahanmu!"
			}
		else:
			active_explore["encounter"] = {
				"enemy": "zombie",
				"title": "🧟 ZOMBIE MENEROBOS MASUK!",
				"desc": "Suara berisik (%d%%) memancing seekor Zombie ganas menerjang dari balik kegelapan ke arah sorot sentermu! Pilih tindakanmu cepat!" % cur_noise
			}

	state_updated.emit()
	return {
		"status": "encounter" if triggered_encounter else "ok",
		"find_msg": find_msg,
		"encounter": active_explore["encounter"]
	}

func get_explore_bag_summary() -> String:
	if active_explore.is_empty():
		return "Kosong"
	var bag: Dictionary = active_explore["bag"]
	var parts: Array[String] = []
	for q in active_explore.get("quest_found", []):
		parts.append(str(q))
	if int(bag.get("food", 0)) > 0:
		parts.append("Sup +%d" % int(bag["food"]))
	if int(bag.get("water", 0)) > 0:
		parts.append("Air +%d" % int(bag["water"]))
	if int(bag.get("medkit", 0)) > 0:
		parts.append("P3K +%d" % int(bag["medkit"]))
	if int(bag.get("rat_poison", 0)) > 0:
		parts.append("Racun +%d" % int(bag["rat_poison"]))
	if int(bag.get("toolkit", 0)) > 0:
		parts.append("Alat +%d" % int(bag["toolkit"]))
	if parts.is_empty():
		return "Belum ada barang"
	return "  •  ".join(parts)

func resolve_explore_encounter(tactic: String) -> Dictionary:
	if active_explore.is_empty():
		return {}
	var enc: Dictionary = active_explore.get("encounter", {})
	var enemy_name := "Penjarah" if str(enc.get("enemy", "zombie")) == "bandit" else "Zombie"
	var can_pipe: bool = bool(active_explore.get("with_weapon", true)) and bool(inventory.get("weapon", false))
	var ambush_dmg: int = int(get_stage_config()["ambush_damage"])
	var bag: Dictionary = active_explore["bag"]

	if tactic == "pipe":
		if not can_pipe:
			return { "exit_room": false, "msg": "Kamu tidak membawa Pipa Besi yang utuh!" }
		var wear := _consume_weapon_durability()
		bag["food"] = int(bag.get("food", 0)) + 1
		active_explore["noise"] = maxi(20, int(active_explore["noise"]) - 35)
		active_explore["encounter"] = {}
		var win_msg := "🔧 Kamu menghantam %s itu dengan Pipa Besi hingga tumbang (+1 Sup dari tasnya)%s! Kamu bisa lanjut menggeledah atau pulang." % [enemy_name, wear]
		active_explore["last_find_text"] = win_msg
		state_updated.emit()
		return { "exit_room": false, "msg": win_msg }

	elif tactic == "distract_run":
		var dropped_note := ""
		if int(bag.get("food", 0)) > 0:
			bag["food"] = int(bag["food"]) - 1
			dropped_note = " (Melempar 1 Sup jarahan sebagai pengalih perhatian)"
		elif int(bag.get("water", 0)) > 0:
			bag["water"] = int(bag["water"]) - 1
			dropped_note = " (Melempar 1 Botol Air jarahan sebagai umpan)"
		elif int(bag.get("rat_poison", 0)) > 0:
			bag["rat_poison"] = int(bag["rat_poison"]) - 1
			dropped_note = " (Melempar botol kaca racun untuk mengalihkan suara)"
		active_explore["encounter"] = {}
		var summary := finish_room_exploration("Kamu mengecoh %s dengan gesit%s dan berlari selamat kembali ke Kamar 404!" % [enemy_name, dropped_note])
		return { "exit_room": true, "msg": summary }

	else:
		health = clampi(health - ambush_dmg, 0, 100)
		is_injured = true
		record_item_change("%s Terluka" % ico("medkit"))
		active_explore["encounter"] = {}
		if _check_immediate_death("Kamu tewas akibat luka serangan %s saat menerobos keluar dari eksplorasi." % enemy_name):
			active_explore.clear()
			return { "exit_room": true, "msg": "Tewas dalam sergapan." }
		var summary := finish_room_exploration("Kamu menerobos hadangan %s sambil memeluk seluruh jarahanmu, namun lenganmu terluka (-%d%% HP)!" % [enemy_name, ambush_dmg])
		return { "exit_room": true, "msg": summary }

func finish_room_exploration(custom_prefix: String = "") -> String:
	if active_explore.is_empty():
		is_night_time = true
		save_game()
		state_updated.emit()
		return ""

	var r_id: String = str(active_explore.get("room_id", "401"))
	room_visit_counts[r_id] = int(room_visit_counts.get(r_id, 0)) + 1
	var bag: Dictionary = active_explore["bag"]

	var gained_labels: Array[String] = []
	for q in active_explore.get("quest_found", []):
		gained_labels.append(str(q))

	if int(bag.get("food", 0)) > 0:
		var c := int(bag["food"])
		inventory["food"] += c
		record_item_change("%s Sup +%d" % [ico("food"), c])
		gained_labels.append("Sup +%d" % c)
	if int(bag.get("water", 0)) > 0:
		var c := int(bag["water"])
		inventory["water"] += c
		record_item_change("%s Air +%d" % [ico("water"), c])
		gained_labels.append("Air +%d" % c)
	if int(bag.get("medkit", 0)) > 0:
		var c := int(bag["medkit"])
		inventory["medkit"] += c
		record_item_change("%s P3K +%d" % [ico("medkit"), c])
		gained_labels.append("P3K +%d" % c)
	if int(bag.get("rat_poison", 0)) > 0:
		var c := int(bag["rat_poison"])
		inventory["rat_poison"] += c
		record_item_change("%s Racun +%d" % [ico("poison"), c])
		gained_labels.append("Racun +%d" % c)
	if int(bag.get("toolkit", 0)) > 0:
		var c := int(bag["toolkit"])
		inventory["toolkit"] += c
		record_item_change("%s Perkakas +%d" % [ico("toolkit"), c])
		gained_labels.append("Alat +%d" % c)

	var loot_txt := ("Membawa pulang: " + ", ".join(gained_labels)) if not gained_labels.is_empty() else "Pulang tanpa tambahan barang."
	var room_label := ("Koridor Lantai 4" if r_id == "corridor" else "Kamar " + r_id)
	if custom_prefix.is_empty():
		morning_diary_text = "Kamu menjelajahi %s dengan senter hingga petang. %s" % [room_label, loot_txt]
	else:
		morning_diary_text = "%s (%s)" % [custom_prefix, loot_txt]

	var toast_msg := "🌙 %s: %s" % [room_label, loot_txt]
	last_action_note = toast_msg
	is_night_time = true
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
		record_item_change("%s Sup +1" % ico("food"))
		record_item_change("%s Air +1" % ico("water"))
		record_item_change("%s Racun +1" % ico("poison"))
		morning_diary_text = "Kamu menyelinap ke koridor Lantai 4 hingga petang dan berhasil mengamankan makanan, air bersih, serta racun hama dari troli darurat."
		result["desc"] = "🌙 Looting Koridor: +1 Sup, +1 Air, +1 Racun"
	elif roll < rare_chance:
		if not inventory.get("has_radio", false) and stage >= 2:
			inventory["has_radio"] = true
			inventory["toolkit"] += 1
			record_item_change("%s Radio +1" % ico("radio"))
			record_item_change("%s Perkakas +1" % ico("toolkit"))
			morning_diary_text = "Di dekat pos jaga koridor yang ditinggalkan petugas, kamu menemukan 1 unit Radio Darurat utuh beserta kotak perkakas! Radio kini terpasang di meja Kamar 404."
			result["desc"] = "🌙 Ditemukan Radio Darurat Utuh & +1 Perkakas!"
		else:
			inventory["medkit"] += 1
			inventory["water"] += 1
			record_item_change("%s P3K +1" % ico("medkit"))
			record_item_change("%s Air +1" % ico("water"))
			morning_diary_text = "Kamu membongkar loker darurat koridor Lantai 4 sebelum malam tiba dan membawa pulang kotak P3K serta botol air."
			result["desc"] = "🌙 Looting Loker: +1 P3K & +1 Air"
	else:
		if can_use_weapon:
			var wear_note := _consume_weapon_durability()
			inventory["food"] += 1
			record_item_change("%s Sup +1" % ico("food"))
			morning_diary_text = "Seekor zombie menerjang dari balik pilar koridor! Kamu menghantamnya dengan Pipa Besi hingga tumbang dan merebut tas ransum di dekatnya."
			result["desc"] = "🌙 Zombie Koridor Dilumpuhkan: +1 Sup%s" % wear_note
		else:
			health = clampi(health - ambush_dmg, 0, 100)
			is_injured = true
			record_item_change("%s Terluka" % ico("medkit"))
			morning_diary_text = "Kamu keluar ke koridor tanpa senjata! Seekor zombie menyergap dan mencakar lenganmu sebelum kamu berhasil lari masuk kembali ke Kamar 404."
			result["desc"] = "🌙 Diserang Zombie di Koridor! (Terluka)"
			if _check_immediate_death("Kamu kehabisan darah akibat serangan zombie di koridor Lantai 4."):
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
			record_item_change("%s Sup +1" % ico("food"))
			record_item_change("%s Air +1" % ico("water"))
			record_item_change("%s Perkakas +1" % ico("toolkit"))
			morning_diary_text = "Kamu memeriksa Kamar 401 hingga menjelang petang. Penghuninya sudah lama mengungsi, menyisakan makanan, air, dan perkakas di dapur."
			var msg := "🌙 Kamar 401: +1 Sup, +1 Air, +1 Perkakas"
			last_action_note = msg
			_refresh_room_event_labels()
			save_game()
			state_updated.emit()
			return { "open_vn": false, "title": "KAMAR 401", "desc": msg }
		elif r401 < 0.75:
			_transition_to_night_after_door()
			if can_use_weapon:
				var wear_note := _consume_weapon_durability()
				inventory["food"] += 1
				inventory["rat_poison"] += 1
				record_item_change("%s Sup +1" % ico("food"))
				record_item_change("%s Racun +1" % ico("poison"))
				morning_diary_text = "Saat membuka Kamar 401, seekor zombie penghuni lama menerjang dari balik lemari! Kamu melumpuhkannya dengan Pipa Besi dan mengamankan isi kamar."
				var msg := "🌙 Zombie Kamar 401 Dilumpuhkan: +1 Sup & +1 Racun%s" % wear_note
				last_action_note = msg
				_refresh_room_event_labels()
				save_game()
				state_updated.emit()
				return { "open_vn": false, "title": "KAMAR 401", "desc": msg }
			else:
				health = clampi(health - ambush_dmg, 0, 100)
				is_injured = true
				record_item_change("%s Terluka" % ico("medkit"))
				morning_diary_text = "Saat membuka Kamar 401 tanpa senjata, seekor zombie ganas menerjang dan mencakar lenganmu hingga terluka!"
				var msg := "🌙 Diserang Zombie di Kamar 401! (Terluka)"
				last_action_note = msg
				if _check_immediate_death("Kamu tewas akibat serangan zombie saat memeriksa Kamar 401 tanpa senjata."):
					return { "open_vn": false, "title": "KAMAR 401", "desc": msg }
				save_game()
				state_updated.emit()
				return { "open_vn": false, "title": "KAMAR 401", "desc": msg }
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
				record_item_change("%s Air +1" % ico("water"))
				morning_diary_text = "Seekor zombie terkurung di Kamar 403 yang gelap! Kamu menghantamnya dengan Pipa Besi dan mengambil kotak P3K serta air bersih."
				var msg := "🌙 Zombie Kamar 403 Dilumpuhkan: +1 P3K & +1 Air%s" % wear_note
				last_action_note = msg
				_refresh_room_event_labels()
				save_game()
				state_updated.emit()
				return { "open_vn": false, "title": "KAMAR 403", "desc": msg }
			else:
				health = clampi(health - ambush_dmg, 0, 100)
				is_injured = true
				record_item_change("%s Terluka" % ico("medkit"))
				morning_diary_text = "Kamu membuka Kamar 403 dengan tangan kosong! Seekor zombie di balik pintu langsung mencakar bahumu sebelum kamu kabur ke Kamar 404."
				var msg := "🌙 Diserang Zombie di Kamar 403! (Terluka)"
				last_action_note = msg
				if _check_immediate_death("Luka gigitan zombie di Kamar 403 merenggut nyawamu."):
					return { "open_vn": false, "title": "KAMAR 403", "desc": msg }
				save_game()
				state_updated.emit()
				return { "open_vn": false, "title": "KAMAR 403", "desc": msg }
		else:
			_mark_door_used_keep_daytime_for_vn()
			return {
				"open_vn": true,
				"vn_data": _build_vn_tree("day_room_bandit")
			}

func reinforce_door_today() -> String:
	if is_game_over or is_victory:
		return ""
	_transition_to_night_after_door()
	barricade = clampi(barricade + 30, 0, 100)
	var weapon_msg := ""
	if not inventory["weapon"] or weapon_durability < max_weapon_durability:
		inventory["weapon"] = true
		weapon_durability = mini(max_weapon_durability, weapon_durability + 1)
		record_item_change("%s Pipa %d/%d" % [ico("pipe"), weapon_durability, max_weapon_durability])
		weapon_msg = " & Pipa %d/%d" % [weapon_durability, max_weapon_durability]
	morning_diary_text = "Kamu menghabiskan waktu hingga malam memaku papan tambahan pada pintu Kamar 404 (+30% Barikade) dan memperkuat Pipa Besi."
	var msg := "🌙 Barikade Pintu +30%%%s" % weapon_msg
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
	is_night_time = true
	daily_item_changes.clear()
	var cfg := get_stage_config()
	var hunger_hit: int = int(cfg["night_hunger_hit"])
	var thirst_hit: int = int(cfg["night_thirst_hit"])
	var sanity_hit: int = int(cfg["night_sanity_hit"])
	var barricade_decay: int = int(cfg["night_barricade_decay"])

	# 0. Penalti jika Event Kamar (Tab 3) diabaikan sebelum tidur
	if not room_event_resolved and not current_room_event.is_empty():
		var ev_id: String = str(current_room_event.get("id", ""))
		match ev_id:
			"rat_shelf":
				if inventory["food"] > 0:
					inventory["food"] -= 1
					record_item_change("%s Sup -1 (Dimakan Tikus)" % ico("food"))
			"roach_bed":
				health = clampi(health - 14, 0, 100)
				sanity = clampi(sanity - 12, 0, 100)
				is_injured = true
				record_item_change("%s Terluka (Kecoak)" % ico("medkit"))
			"green_pipe":
				health = clampi(health - 15, 0, 100)
				is_injured = true
				record_item_change("%s Terluka (Uap Pipa)" % ico("medkit"))
			"rat_pack":
				if inventory["food"] > 0:
					inventory["food"] -= 1
					record_item_change("%s Sup -1" % ico("food"))
				if inventory["water"] > 0:
					inventory["water"] -= 1
					record_item_change("%s Air -1" % ico("water"))
			"gas_vent":
				sanity = clampi(sanity - 18, 0, 100)
			"short_circuit":
				health = clampi(health - 15, 0, 100)
				barricade = clampi(barricade - 10, 0, 100)
				is_injured = true
				record_item_change("%s Terluka (Korsleting)" % ico("medkit"))
			"mutant_rat", "toxic_mold":
				health = clampi(health - 18, 0, 100)
				is_injured = true
				if inventory["food"] > 0:
					inventory["food"] -= 1
					record_item_change("%s Sup -1" % ico("food"))
				record_item_change("%s Terluka" % ico("medkit"))
			"final_quake":
				health = clampi(health - 16, 0, 100)
				barricade = clampi(barricade - 15, 0, 100)
				is_injured = true
				record_item_change("%s Terluka" % ico("medkit"))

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

	# 2. Event Ketukan Malam: 100% ANONYMOUS sebelum pintu dibuka!
	if stage >= 10 and not used_night_event_ids.has("boss_final_siege"):
		used_night_event_ids.append("boss_final_siege")
		last_night_npc_id = "bandit"
		return {
			"id": "boss_final_siege",
			"type": "knock_vn",
			"heavy_knock": true,
			"title": "🌙 GEDORAN HEBAT DI PINTU KAMAR 404!",
			"knock_desc": "BRUAK! BRUAK! Pintu kamarmu digedor habis-habisan diiringi suara teriakan panik dan geraman dari ujung lorong yang gelap. Tidak jelas siapa yang berdiri tepat di depan pintumu saat ini.",
			"closed_outcome": "🔒 Kamu menahan barikade pintu mati-matian dari dalam sepanjang malam (-22% Barikade).",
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
			"title": "🌙 SUARA KETUKAN DI TENGAH MALAM",
			"knock_desc": "TOK... TOK... TOK... Terdengar tiga ketukan berirama tegas pada pintu Kamar 404. Langkah sepatu berat berhenti tepat di depan ambang pintumu tanpa sepatah kata pun.",
			"closed_outcome": "🔒 Kamu memilih diam dan tidak membuka pintu hingga langkah kaki itu pergi.",
			"vn_data": _build_vn_tree("night_hazmat_supply")
		},
		{
			"id": "under_door_package",
			"min_stage": 1,
			"max_stage": 5,
			"npc_tag": "note",
			"type": "under_door_note",
			"heavy_knock": false,
			"title": "🌙 BUNYI GESEKAN DI BAWAH PINTU",
			"knock_desc": "TOK, TOK! Terdengar ketukan singkat dua kali diikuti suara bungkusan kecil yang didorong mendekati celah bawah pintu Kamar 404, lalu langkah lari menjauh.",
			"open_reward": "package_basic",
			"closed_outcome": "🔒 Kamu tidak menyentuh pintu sama sekali hingga pagi."
		},
		{
			"id": "siska_radio_barter",
			"min_stage": 2,
			"max_stage": 6,
			"npc_tag": "neighbor",
			"type": "knock_vn",
			"heavy_knock": false,
			"title": "🌙 KETUKAN PELAN & TERGESA-GESA",
			"knock_desc": "Tok-tok-tok... Seseorang mengetuk daun pintu Kamar 404 dengan pelan namun terburu-buru, seolah takut suaranya memancing sesuatu dari tangga darurat.",
			"closed_outcome": "🔒 Kamu membiarkan pintu tetap terkunci rapat sepanjang malam.",
			"vn_data": _build_vn_tree("night_siska_barter")
		},
		{
			"id": "bandit_raid",
			"min_stage": 3,
			"max_stage": 8,
			"npc_tag": "bandit",
			"type": "knock_vn",
			"heavy_knock": true,
			"title": "🌙 HANTAMAN KERAS DI GAGANG PINTU!",
			"knock_desc": "BRUAK! Gagang pintu Kamar 404 diguncang paksa dari luar! Seseorang mengetuk dengan benda keras sambil menunggu apakah ada penghuni di dalam.",
			"closed_outcome": "🔒 Kamu menahan kunci pintu sekuat tenaga hingga sosok di luar pergi (-15% Barikade).",
			"vn_data": _build_vn_tree("night_bandit_raid")
		},
		{
			"id": "hazmat_infection_scan",
			"min_stage": 4,
			"max_stage": 9,
			"npc_tag": "hazmat",
			"type": "knock_vn",
			"heavy_knock": false,
			"title": "🌙 CAHAYA SENTER DI CELAH PINTU",
			"knock_desc": "TOK... TOK... Sorot cahaya redup tampak menyapu celah bawah pintu Kamar 404, diikuti suara ketukan pelan dan bunyi dengung alat elektronik.",
			"closed_outcome": "🔒 Kamu menahan napas dalam gelap hingga cahaya di celah pintu menghilang.",
			"vn_data": _build_vn_tree("night_hazmat_scan")
		},
		{
			"id": "bandit_blackmarket",
			"min_stage": 4,
			"max_stage": 9,
			"npc_tag": "bandit",
			"type": "knock_vn",
			"heavy_knock": false,
			"title": "🌙 KETUKAN BERPOLA ANEH DI PINTU",
			"knock_desc": "Tok-tok... tok! Seseorang mengetuk pintu dengan ketukan kode pelan diikuti bunyi gemerincing tas berat yang diletakkan di lantai koridor.",
			"closed_outcome": "🔒 Kamu mengabaikan ketukan kode tersebut hingga lorong kembali sunyi.",
			"vn_data": _build_vn_tree("night_blackmarket")
		},
		{
			"id": "siska_intel_vent",
			"min_stage": 4,
			"max_stage": 9,
			"npc_tag": "neighbor",
			"type": "knock_vn",
			"heavy_knock": false,
			"title": "🌙 KETUKAN KUKU PELAN DI TENGAH MALAM",
			"knock_desc": "Tok... tok... Terdengar ketukan ujung jari yang sangat hati-hati di pintu Kamar 404, disertai suara napas seseorang yang menunggu di kegelapan koridor.",
			"closed_outcome": "🔒 Kamu memilih tidak mengambil risiko membuka pintu malam ini.",
			"vn_data": _build_vn_tree("night_siska_intel")
		},
		{
			"id": "zombie_blind_scratch",
			"min_stage": 3,
			"max_stage": 9,
			"npc_tag": "zombie",
			"type": "zombie_door",
			"heavy_knock": true,
			"title": "🌙 SUARA BENTURAN & GARUKAN DI PINTU!",
			"knock_desc": "DUG... KREEEK... Sesuatu yang berat menabrak papan pintu Kamar 404 dari luar, diikuti bunyi garukan kuku panjang di permukaan kayu.",
			"closed_outcome": "🔒 Kamu berdiam diri tanpa suara hingga sosok di luar menjauh (-10% Barikade)."
		},
		{
			"id": "hazmat_wounded_courier",
			"min_stage": 5,
			"max_stage": 9,
			"npc_tag": "hazmat",
			"type": "knock_vn",
			"heavy_knock": false,
			"title": "🌙 TUBUH BERSANDAR & KETUKAN LEMAH",
			"knock_desc": "Duk... tok... tok... Terdengar suara seseorang jatuh bersandar pada pintu Kamar 404 sambil mengetuk lemah meminta respons dari dalam.",
			"closed_outcome": "🔒 Kamu membiarkan pintu terkunci hingga sosok itu menyeret langkahnya pergi.",
			"vn_data": _build_vn_tree("night_hazmat_courier")
		},
		{
			"id": "survivor_floor3_refugee",
			"min_stage": 5,
			"max_stage": 9,
			"npc_tag": "neighbor",
			"type": "knock_vn",
			"heavy_knock": false,
			"title": "🌙 KETUKAN GUGUP DARI KORIDOR",
			"knock_desc": "Tok-tok-tok... Seseorang mengetuk pintu Kamar 404 dengan tangan gemetar, sesekali berhenti seolah sedang mengawasi ujung lorong.",
			"closed_outcome": "🔒 Kamu menolak membuka kunci pintu di tengah malam yang rawan.",
			"vn_data": _build_vn_tree("night_refugee_tech")
		},
		{
			"id": "under_door_military_leaflet",
			"min_stage": 5,
			"max_stage": 9,
			"npc_tag": "note",
			"type": "under_door_note",
			"heavy_knock": false,
			"title": "🌙 KETUKAN SINGKAT & KERTAS DI LANTAI",
			"knock_desc": "TOK! Satu ketukan terdengar sebelum selembar kertas tebal dan kotak kecil tampak menyembul sedikit dari celah bawah pintumu.",
			"open_reward": "package_medical",
			"closed_outcome": "🔒 Kamu membiarkan benda di celah pintu itu sampai pagi."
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
			alarm_clue = "\n\n[color=#f87171][b]🔔 ALARM KALENG:[/b] Kaleng bergetar kasar & agresif — ada ancaman berbahaya di balik pintu![/color]"
		elif ev_t == "under_door_note":
			alarm_clue = "\n\n[color=#fde047][b]🔔 ALARM KALENG:[/b] Kaleng hanya berdenting sekali, tidak ada orang berdiri di depan pintu.[/color]"
		else:
			alarm_clue = "\n\n[color=#4ade80][b]🔔 ALARM KALENG:[/b] Kaleng berdenting pelan & teratur — gerak-gerik seorang penyintas/petugas manusia.[/color]"
		chosen["knock_desc"] = str(chosen.get("knock_desc", "")) + alarm_clue

	return chosen

# =========================================================================
# POHON PERCAKAPAN VISUAL NOVEL BERCABANG (MULTI-TURN NATURAL DIALOGUE)
# =========================================================================
func _build_vn_tree(tree_id: String) -> Dictionary:
	match tree_id:
		"day_room_402":
			var ready_escape: bool = bool(quest_flags.get("has_sewer_map", false)) and bool(quest_flags.get("has_bolt_cutter", false))
			var has_map: bool = bool(quest_flags.get("has_sewer_map", false))
			var start_choices: Array = []
			if ready_escape:
				start_choices.append({ "label": "🔓 \"Siska! Peta & Pemotong Rantai sudah lengkap! Ayo kabur lewat Terowongan sekarang!\"", "next": "tunnel_ready" })
			start_choices.append({ "label": "\"Bagaimana kondisimu hari ini, Siska? (Barter & Rencana Keluar)\"", "next": "ask_condition" })
			start_choices.append({ "label": "\"Aku butuh bantuan medis atau peralatan, bisa bantu?\"", "next": "ask_help" })
			if not ready_escape:
				start_choices.append({ "label": "\"Cuma ingin memastikan kamu masih aman di sini.\"", "next": "chat_calm" })

			var map_hint := (" Ngomong-ngomong, aku menemukan Peta Saluran Bawah Tanah gedung ini—kalau kamu mau saling berbagi bekal, petanya kuserahkan padamu!" if not has_map else " Jangan lupa cari Pemotong Rantai Baja di Kamar 403 supaya kita bisa memotong gembok terowongan bawah tanah!")
			return {
				"tree_id": "day_room_402",
				"npc_id": "neighbor",
				"speaker": "Siska (Tetangga Kamar 402)",
				"nodes": {
					"start": {
						"text": ("Mata Siska langsung berbinar melihat Pemotong Rantai Baja di tanganmu! \"%s! Kamu benar-benar menemukannya dari Kamar 403?! Tas daruratku sudah siap!\"" % player_name) if ready_escape else ("Syukurlah itu kamu, %s! Aku hampir mengira zombie yang mengetuk kamarku. Ada apa mampir ke Kamar 402?" % player_name),
						"choices": start_choices
					},
					"tunnel_ready": {
						"text": "Lewat tangga servis belakang Lantai 4 ini kita bisa turun langsung ke pintu besi saluran air kota tanpa melewati kerumunan zombie di lobi utama! Kamu yakin kita berangkat sekarang?",
						"choices": [
							{ "label": "✓ \"Yakin! Potong rantainya dan ayo kita keluar dari kota ini bersama!\"", "action": "r402_escape_tunnel" },
							{ "label": "\"Tunggu sebentar, aku mau bertukar perbekalan dulu di sini.\"", "next": "ask_condition" }
						]
					},
					"ask_condition": {
						"text": "Persediaan makanan dan airku mulai tidak seimbang, tapi aku masih menyimpan stok berlebih di lemari." + map_hint,
						"choices": [
							{ "label": "\"Ini 1 Botol Air untukmu, ayo bertukar logistik (& Peta Terowongan)!\"", "action": "r402_give_water" },
							{ "label": "\"Ini 1 Kaleng Sup untukmu, boleh minta air bersih (& Peta Terowongan)?\"", "action": "r402_give_food" },
							{ "label": "\"Simpan saja dulu Siska, kita mengobrol sebentar saja.\"", "action": "r402_calm" }
						]
					},
					"ask_help": {
						"text": "Tentu saja! Sebagai mantan perawat klinik, aku masih punya perban antiseptik dan satu kotak perkakas cadangan di bawah wastafel. Mana yang paling kamu perlukan sekarang?",
						"choices": [
							{ "label": "\"Tolong obati lukaku dan pinjamkan perkakasnya.\"", "action": "r402_heal_tool" },
							{ "label": "\"Boleh minta racun hama untuk tikus di kamarku?\"", "action": "r402_poison" },
							{ "label": "\"Tidak jadi, bicara denganmu saja sudah membuatku tenang.\"", "action": "r402_calm" }
						]
					},
					"chat_calm": {
						"text": "Terima kasih sudah peduli, %s. Aku sempat melihat dari ventilasi bahwa pintu terowongan drainase di bawah gedung hanya digembok rantai tua—kita bisa kabur lewat sana kalau bekerja sama!" % player_name,
						"choices": [
							{ "label": "\"Ide bagus! Ayo bertukar logistik dan pelajari petanya.\"", "next": "ask_condition" },
							{ "label": "\"Jaga dirimu baik-baik, aku kembali ke Kamar 404 dulu.\"", "action": "r402_calm" }
						]
					}
				}
			}

		"day_room_405_extract":
			return {
				"tree_id": "day_room_405_extract",
				"npc_id": "hazmat",
				"speaker": "Komandan Ekstraksi Hazmat (Pos 405)",
				"nodes": {
					"start": {
						"text": "Tunggu... Koper perak bersegel biru di tanganmu itu—Koper Sampel Riset Vaksin dari Lab 405?! Tim kami dikerahkan khusus menembus Zona Merah untuk menyelamatkan sampel itu!",
						"choices": [
							{ "label": "🧬 \"Benar! Kuserahkan Sampel Vaksin ini—bawa aku keluar bersama tim kalian!\"", "next": "confirm_extract" },
							{ "label": "\"Aku belum mau pergi sekarang, boleh minta suplai logistik saja dulu?\"", "next": "delay_extract" }
						]
					},
					"confirm_extract": {
						"text": "Kendaraan lapis baja APC kami sudah siaga di gerbang dekontaminasi bawah dengan pengawalan penuh. Begitu kamu menyerahkan sampel ini, kita langsung berangkat meninggalkan gedung!",
						"choices": [
							{ "label": "✓ \"Serahkan Koper Vaksin & Ikut Evakuasi Lapis Baja Hazmat Sekarang!\"", "action": "r405_extract_vaccine" },
							{ "label": "\"Tunggu, aku ingin mengurus sesuatu di Lantai 4 dulu.\"", "action": "r405_supply" }
						]
					},
					"delay_extract": {
						"text": "Baiklah, jaga Koper Sampel Vaksin itu dengan nyawamu! Kamu bisa menghubungi kami kapan saja lewat Radio Darurat di kamarmu atau kembali ke Pos 405 ini. Ambillah suplai ini!",
						"choices": [
							{ "label": "\"Terima kasih, aku ambil paket makanan, air, dan P3K-nya.\"", "action": "r405_supply" },
							{ "label": "\"Berubah pikiran—ayo evakuasi sekarang juga bersama sampel ini!\"", "action": "r405_extract_vaccine" }
						]
					}
				}
			}

		"day_room_405":
			var has_rad: bool = bool(inventory.get("has_radio", false))
			return {
				"tree_id": "day_room_405",
				"npc_id": "hazmat",
				"speaker": "Petugas Hazmat (Pos Kamar 405)",
				"nodes": {
					"start": {
						"text": "Berhenti di tempat! ...Oh, penghuni Kamar 404. Kami menjadikan Kamar 405 ini pos dekontaminasi sementara karena banyak bekas cakaran zombie di dindingnya.",
						"choices": [
							{ "label": "\"Bagaimana perkembangan tim penyelamat di luar gedung?\"", "next": "ask_evac" },
							{ "label": "\"Apakah ada peralatan darurat atau senjata yang bisa kupakai?\"", "next": "ask_gear" },
							{ "label": "\"Persediaan di kamarku menipis, ada sisa logistik?\"", "next": "ask_supply" }
						]
					},
					"ask_evac": {
						"text": "Jalan raya di bawah sudah tertutup ribuan zombie. Satu-satunya jalan keluar adalah evakuasi udara lewat atap Lantai 4. %s" % ("Kalau kamu belum punya pemancar, ambil unit Radio cadangan kami ini!" if not has_rad else "Pastikan kamu menyalakan Radio di kamarmu agar pilot tahu posisimu!"),
						"choices": [
							{ "label": ("\"Terima kasih! Aku akan memasang Radio ini di kamarku.\"" if not has_rad else "\"Baik! Boleh sekalian minta perlengkapan medis cadangan?\""), "action": "r405_radio_or_med" },
							{ "label": "\"Bisa bantu las Pipa Besiku agar kuat menahan zombie?\"", "action": "r405_repair_pipe" }
						]
					},
					"ask_gear": {
						"text": "Di kotak inventaris pos ini masih ada las penguat pipa baja dan peralatan komunikasi darurat. Pilih satu yang paling mendesak untuk kamarmu.",
						"choices": [
							{ "label": ("\"Berikan unit Radio Darurat itu padaku.\"" if not has_rad else "\"Aku butuh Kotak Perkakas dan P3K tambahan.\""), "action": "r405_radio_or_med" },
							{ "label": "\"Tolong perbaiki dan perkuat Pipa Besi senjataku.\"", "action": "r405_repair_pipe" }
						]
					},
					"ask_supply": {
						"text": "Kami baru saja mengamankan sisa kardus dari minimarket bawah sebelum pintu lobi dikunci. Jangan lupa jaga kebersihan kamarmu dari tikus pembawa virus.",
						"choices": [
							{ "label": "\"Terima kasih, aku ambil paket makanan, air, dan racunnya.\"", "action": "r405_supply" },
							{ "label": "\"Aku lebih butuh Radio / peralatan teknis saja.\"", "next": "ask_gear" }
						]
					}
				}
			}

		"day_room_bandit":
			return {
				"tree_id": "day_room_bandit",
				"npc_id": "bandit",
				"speaker": "Penjarah Liar di Kamar Tetangga",
				"nodes": {
					"start": {
						"text": "Hei! Siapa yang menyuruhmu masuk?! Aku sudah lebih dulu mengobrak-abrik kamar ini untuk menghindari zombie di tangga!",
						"choices": [
							{ "label": "\"Tenang, aku tidak mencari ribut. Kita bisa bagi isinya.\"", "next": "negotiate" },
							{ "label": "\"Menyingkir sekarang atau kuhantam dengan Pipa Besi!\"", "next": "threaten" },
							{ "label": "\"Maaf salah kamar!\" (Segera mundur keluar)", "action": "day_bandit_retreat" }
						]
					},
					"negotiate": {
						"text": "Hah, bagi dua katamu?! Aku kehausan dan kelaparan seharian! Kalau kamu mau menukar salah satu bekalmu, baru kuserahkan kotak perkakas dan obat yang kutemukan di sini.",
						"choices": [
							{ "label": "\"Ini, ambil 1 Kaleng Sup dan serahkan kotak itu.\"", "action": "day_bandit_give_food" },
							{ "label": "\"Ambil 1 Botol Air ini sebagai gantinya.\"", "action": "day_bandit_give_water" },
							{ "label": "\"Lupakan, aku sambar perkakas di dekat pintu lalu lari!\"", "action": "day_bandit_grab_run" }
						]
					},
					"threaten": {
						"text": "Oh, berani juga kamu menantangku di tengah kepungan zombie! Ayo maju kalau kamu benar-benar membawa senjata!",
						"choices": [
							{ "label": "Terjang dan hantam dengan Pipa Besi!", "action": "day_bandit_fight" },
							{ "label": "Sambar kotak perkakas di lantai lalu lari ke Kamar 404!", "action": "day_bandit_grab_run" },
							{ "label": "Urungkan niat dan tutup pintu kamar dari luar.", "action": "day_bandit_retreat" }
						]
					}
				}
			}

		"night_hazmat_supply":
			return {
				"tree_id": "night_hazmat_supply",
				"npc_id": "hazmat",
				"speaker": "Petugas Patroli Hazmat",
				"nodes": {
					"start": {
						"text": "Syukurlah masih ada penghuni yang selamat di Kamar 404. Kami sedang menyisir Lantai 4 secara diam-diam di malam hari agar tidak memancing kerumunan zombie di lobi.",
						"choices": [
							{ "label": "\"Apa yang sebenarnya terjadi di luar gedung?\"", "next": "ask_news" },
							{ "label": "\"Apakah kalian membawa bantuan logistik untuk penghuni?\"", "next": "ask_ration" },
							{ "label": "\"Kamar ini banyak celah pipa, ada alat perbaikan?\"", "next": "ask_tools" }
						]
					},
					"ask_news": {
						"text": "Infeksi menyebar terlalu cepat, tapi pusat komando sudah menjadwalkan penyisiran helikopter di atap gedung bertingkat. Tetap kunci pintumu dan jangan sampai digigit!",
						"choices": [
							{ "label": "\"Kabar itu sangat menenangkan. Boleh minta jatah logistiknya?\"", "action": "nh_supply_take" },
							{ "label": "\"Terima kasih infonya, hati-hati saat berpatroli.\"", "action": "nh_supply_calm" }
						]
					},
					"ask_ration": {
						"text": "Tentu, setiap kamar yang masih dihuni manusia berhak mendapat satu paket ransum darurat dan cairan pembasmi tikus pembawa wabah.",
						"choices": [
							{ "label": "\"Terima kasih banyak!\" (Terima paket ransum)", "action": "nh_supply_take" },
							{ "label": "\"Aku lebih butuh obat P3K dan perkakas, bisa tukar?\"", "next": "ask_tools" }
						]
					},
					"ask_tools": {
						"text": "Stok P3K dan perkakas kami terbatas untuk tim medis, tapi kalau kamu bersedia menyumbang sedikit makanan atau air untuk regu jaga kami, akan kuberikan satu set.",
						"choices": [
							{ "label": "\"Ini 1 Kaleng Sup untuk regumu, minta P3K & Perkakasnya.\"", "action": "nh_supply_trade_food" },
							{ "label": "\"Ini 1 Botol Air untuk kalian, minta P3K & Perkakasnya.\"", "action": "nh_supply_trade_water" },
							{ "label": "\"Kalau begitu aku ambil jatah ransum gratisnya saja.\"", "action": "nh_supply_take" }
						]
					}
				}
			}

		"night_siska_barter":
			var need_rad: bool = not bool(inventory.get("has_radio", false))
			return {
				"tree_id": "night_siska_barter",
				"npc_id": "neighbor",
				"speaker": "Siska (Tetangga Kamar 402)",
				"nodes": {
					"start": {
						"text": "Ssst, %s! Maaf mengetuk malam-malam... Listrik di Kamar 402 mati total dan aku kelaparan sekaligus kehausan sejak sore tadi." % player_name,
						"choices": [
							{ "label": "\"Masuklah sebentar di ambang pintu, kamu bawa apa itu?\"", "next": "ask_item" },
							{ "label": "\"Kamu tampak ketakutan, ada zombie di lorong?\"", "next": "ask_lorong" },
							{ "label": "\"Maaf Siska, malam ini terlalu bahaya membuka pintu lama-lama.\"", "action": "ns_close" }
						]
					},
					"ask_item": {
						"text": ("Waktu mengungsi dari ruang pengelola gedung, aku sempat menyelamatkan Radio Darurat ini. Kalau kamu bisa berbagi sedikit makanan atau minuman, Radio ini untukmu!" if need_rad else "Aku masih punya kotak P3K dan racun hama cadangan. Kalau kamu bisa membantuku dengan sedikit makanan atau air minum, ambillah ini sebagai gantinya!"),
						"choices": [
							{ "label": "\"Ini, ambillah 1 Kaleng Sup hangat untukmu.\"", "action": "ns_give_food" },
							{ "label": "\"Ini, minumlah 1 Botol Air bersih milikku.\"", "action": "ns_give_water" },
							{ "label": "\"Stokku juga tipis, tapi ayo bicara sebentar agar tenang.\"", "action": "ns_calm" }
						]
					},
					"ask_lorong": {
						"text": "Tadi ada satu zombie berdiri di dekat tangga, makanya aku merayap pelan ke sini. Rasanya lega sekali masih bisa melihat wajah manusia yang belum terinfeksi...",
						"choices": [
							{ "label": "\"Tenanglah Siska, kamu tadi bilang butuh makanan/minuman?\"", "next": "ask_item" },
							{ "label": "\"Tetap kuat ya, kembalilah ke kamarmu dengan hati-hati.\"", "action": "ns_calm" }
						]
					}
				}
			}

		"night_bandit_raid":
			return {
				"tree_id": "night_bandit_raid",
				"npc_id": "bandit",
				"speaker": "Pemalak Bersenjata Linggis",
				"nodes": {
					"start": {
						"text": "Hahaha! Ternyata benar masih ada orang hidup di Kamar 404! Dengar, lantai bawah sudah penuh zombie dan perutku keroncongan!",
						"choices": [
							{ "label": "\"Jangan macam-macam! Apa sebenarnya maumu?!\"", "next": "ask_demand" },
							{ "label": "\"Suara kerasmu bakal memancing zombie naik ke Lantai 4!\"", "next": "warn_zombie" },
							{ "label": "Langsung ayunkan Pipa Besi sebelum dia menyerang!", "action": "nb_fight" }
						]
					},
					"ask_demand": {
						"text": "Sederhana saja! Berikan aku makanan atau air minum sekarang juga, maka aku akan pergi tanpa menyentuhmu. Kalau menolak, linggis ini yang bicara!",
						"choices": [
							{ "label": "\"Ambil 1 Kaleng Sup ini dan cepat pergi dari pintuku!\"", "action": "nb_give_food" },
							{ "label": "\"Ambil 1 Botol Air ini dan jangan kembali lagi!\"", "action": "nb_give_water" },
							{ "label": "\"Tidak akan kuberikan! Rasakan Pipa Besiku!\"", "action": "nb_fight" }
						]
					},
					"warn_zombie": {
						"text": "Ck, sialan... kamu benar, tadi aku dengar erangan dari lantai 3! Cepat serahkan satu makanan atau minuman saja supaya aku segera angkat kaki!",
						"choices": [
							{ "label": "\"Ini 1 Kaleng Sup, cepat menyingkir!\"", "action": "nb_give_food" },
							{ "label": "\"Ini 1 Botol Air, pergi sana!\"", "action": "nb_give_water" },
							{ "label": "Dorong dan banting pintu sekuat tenaga!", "action": "nb_slam" }
						]
					}
				}
			}

		"night_hazmat_scan":
			return {
				"tree_id": "night_hazmat_scan",
				"npc_id": "hazmat",
				"speaker": "Dokter Lapangan Hazmat",
				"nodes": {
					"start": {
						"text": "Selamat malam. Jangan panik, sorot lampu tadi adalah alat pemindai termal untuk mendeteksi infeksi virus zombie pada penghuni yang masih bertahan.",
						"choices": [
							{ "label": "\"Silakan periksa kondisiku, Dok. Apakah aku aman?\"", "next": "do_scan" },
							{ "label": "\"Bagaimana rencana evakuasi untuk penghuni lantai atas?\"", "next": "ask_helipad" }
						]
					},
					"do_scan": {
						"text": ("Hasil pindaianmu negatif virus zombie, namun aku melihat ada luka fisik di tubuhmu. Biar kusuntikkan serum pemulih jaringan sekarang juga!" if is_injured else "Suhu tubuh dan pupil matamu normal—100% bebas virus zombie! Sebagai bentuk dukungan bagi penyintas yang sehat, kami berikan suplemen medis dan air bersih."),
						"choices": [
							{ "label": "\"Terima kasih banyak atas bantuannya, Dok!\"", "action": "nscan_medical" },
							{ "label": "\"Dok, boleh tanya soal titik penjemputan evakuasi?\"", "next": "ask_helipad" }
						]
					},
					"ask_helipad": {
						"text": "Catat baik-baik: jalan darat sudah mustahil ditembus. Helikopter militer hanya akan mendarat di helipad atap gedung ini saat operasi pembersihan akhir, atau lebih cepat jika menerima pancaran Radio dari lantai atas.",
						"choices": [
							{ "label": "\"Informasi yang sangat berharga! Boleh minta cek medisku juga?\"", "action": "nscan_medical" },
							{ "label": "\"Mengerti Dok! Ada cairan disinfektan hama untuk kamarku?\"", "action": "nscan_intel_poison" }
						]
					}
				}
			}

		"night_blackmarket":
			return {
				"tree_id": "night_blackmarket",
				"npc_id": "bandit",
				"speaker": "Penyelundup Pasar Gelap",
				"nodes": {
					"start": {
						"text": "Ssst! Turunkan senjatamu dulu, kawan. Aku bukan pemalak—aku mantan penjaga gudang yang berhasil mengamankan perkakas dari toko lantai dasar.",
						"choices": [
							{ "label": "\"Barang apa saja yang kamu tawarkan malam ini?\"", "next": "show_wares" },
							{ "label": "\"Kenapa kamu berkeliaran malam-malam di tengah zombie?\"", "next": "ask_why" },
							{ "label": "\"Aku tidak percaya orang asing. Pergilah.\"", "action": "nbm_close" }
						]
					},
					"ask_why": {
						"text": "Justru malam hari zombie di lorong bergerak lebih lambat kalau kita tidak menyalakan lampu! Tapi aku kehabisan bekal makan dan minum. Mau saling menguntungkan?",
						"choices": [
							{ "label": "\"Boleh, tunjukkan barang tukaranmu.\"", "next": "show_wares" },
							{ "label": "\"Tidak dulu, aku harus menghemat stokku.\"", "action": "nbm_close" }
						]
					},
					"show_wares": {
						"text": "Aku bisa mengelas Pipa Besimu sampai utuh plus memberimu 2 botol Racun Tikus, atau menukar 1 paket P3K & Perkakas. Kamu bebas bayar pakai 1 Makanan atau 1 Minuman!",
						"choices": [
							{ "label": "\"Bayar 1 Sup untuk Las Pipa Besi (3/3) & +2 Racun Tikus.\"", "action": "nbm_pipe_food" },
							{ "label": "\"Bayar 1 Air untuk +1 Kotak P3K & +1 Perkakas.\"", "action": "nbm_med_water" },
							{ "label": "\"Bayar 1 Sup untuk +1 Kotak P3K & +1 Perkakas.\"", "action": "nbm_med_food" }
						]
					}
				}
			}

		"night_siska_intel":
			return {
				"tree_id": "night_siska_intel",
				"npc_id": "neighbor",
				"speaker": "Siska (Tetangga Kamar 402)",
				"nodes": {
					"start": {
						"text": "%s, syukurlah kamu bangun! Aku baru saja mengintip dari kisi ventilasi dekat tangga darurat dan menemukan dua hal penting!" % player_name,
						"choices": [
							{ "label": "\"Apa yang kamu lihat di tangga darurat, Siska?\"", "next": "tell_zombie_info" },
							{ "label": "\"Hal penting apa lagi yang kamu temukan?\"", "next": "tell_rainwater" }
						]
					},
					"tell_zombie_info": {
						"text": "Zombie-zombie yang naik ke lantai atas ternyata penglihatannya rusak akibat asap kebakaran, tapi pendengaran mereka sangat tajam! Selain itu aku menemukan botol racun hama di dekat pipa balkon.",
						"choices": [
							{ "label": "\"Info bagus! Bagaimana dengan temuanmu yang satu lagi?\"", "next": "tell_rainwater" },
							{ "label": "\"Terima kasih infonya Siska, boleh kuminta racun hamanya?\"", "action": "nsi_intel_poison" }
						]
					},
					"tell_rainwater": {
						"text": "Talang balkon kamarku menampung air hujan bersih yang sudah kusaring! Aku juga sempat memasak sup lebih, kalau kamu punya perkakas untuk menambal engsel jendelaku.",
						"choices": [
							{ "label": "\"Wah kebetulan sekali, boleh minta bagi air bersihnya?\"", "action": "nsi_water" },
							{ "label": "\"Pakai 1 Perkakasku ini untuk jendelamu, kita tukar dengan Sup!\"", "action": "nsi_trade_tool" },
							{ "label": "\"Simpan saja airmu, aku ambil racun hama & catat infonya saja.\"", "action": "nsi_intel_poison" }
						]
					}
				}
			}

		"night_hazmat_courier":
			var need_rad_c: bool = not bool(inventory.get("has_radio", false))
			return {
				"tree_id": "night_hazmat_courier",
				"npc_id": "hazmat",
				"speaker": "Kurir Komunikasi Hazmat",
				"nodes": {
					"start": {
						"text": "Hah... hah... tolong jangan tutup pintunya! Aku bukan terinfeksi—reguku disergap zombie di Lantai 2 dan aku berlari membawa tas komunikasi ini ke atas!",
						"choices": [
							{ "label": "\"Kamu pucat sekali! Apa yang kamu butuhkan?\"", "next": "ask_need" },
							{ "label": "\"Apakah jalur menuju atap Lantai 4 masih bisa dilewati?\"", "next": "ask_roof" }
						]
					},
					"ask_need": {
						"text": ("Tenggorokanku kering dan energiku habis... Kalau kamu bisa memberiku 1 Botol Air atau 1 Kaleng Sup saja, ambil unit Radio Militer di tasku ini!" if need_rad_c else "Aku hanya butuh sedikit air minum atau makanan untuk memulihkan tenaga sebelum lanjut naik ke pos atap. Sebagai gantinya kutinggalkan perlengkapan medisku!"),
						"choices": [
							{ "label": "\"Minumlah 1 Botol Air bersih ini!\"", "action": "nhc_give_water" },
							{ "label": "\"Makanlah 1 Kaleng Sup ini agar tenagamu pulih!\"", "action": "nhc_give_food" },
							{ "label": "\"Maaf bekalku habis, tapi ceritakan kondisi jalur atap.\"", "next": "ask_roof" }
						]
					},
					"ask_roof": {
						"text": "Pintu besi menuju atap masih dikunci otomatis dari luar sampai hari pendaratan helikopter, kecuali ada penyintas yang memancarkan sinyal Radio darurat dari Lantai 4! Ini, kubantu pasang pengait baja di pintumu.",
						"choices": [
							{ "label": "\"Terima kasih! Sebelum pergi, ambillah 1 Air minumku ini.\"", "action": "nhc_give_water" },
							{ "label": "\"Terima kasih pengait bajanya, semoga selamat sampai atap!\"", "action": "nhc_roof_barricade" }
						]
					}
				}
			}

		"night_refugee_tech":
			return {
				"tree_id": "night_refugee_tech",
				"npc_id": "neighbor",
				"speaker": "Rina (Teknisi Gedung Lantai 3)",
				"nodes": {
					"start": {
						"text": "Tolong jangan takut! Aku Rina, teknisi pemeliharaan apartemen ini. Pintu kamarku di Lantai 3 baru saja dijebol zombie dan aku berhasil lolos ke Lantai 4!",
						"choices": [
							{ "label": "\"Apakah kamu tergigit? Kenapa berhenti di kamarku?\"", "next": "check_bite" },
							{ "label": "\"Kamu teknisi gedung? Tahu cara memperkuat pintu kamar ini?\"", "next": "ask_tech" }
						]
					},
					"check_bite": {
						"text": "Sama sekali tidak tergigit, lihat lenganku bersih! Aku hanya butuh menumpang duduk lima menit di balik pintu dan sedikit makan atau minum sebelum bersembunyi di ruang panel atap.",
						"choices": [
							{ "label": "\"Silakan istirahat, ini 1 Botol Air dan bantu perkuat pintuku ya.\"", "action": "nrt_give_water" },
							{ "label": "\"Ini 1 Kaleng Sup untuk bekalmu, bantu cek pintu & pipaku.\"", "action": "nrt_give_food" },
							{ "label": "\"Bantu pasang pengunci pintuku saja, lalu berhati-hatilah.\"", "action": "nrt_free_barricade" }
						]
					},
					"ask_tech": {
						"text": "Tentu! Aku membawa kunci pas baja—aku bisa mengencangkan engsel pintu Kamar 404 sekaligus memperbaiki Pipa Besimu. Kalau kamu punya sedikit makanan atau minuman untuk perjalananku, aku juga punya P3K lebih!",
						"choices": [
							{ "label": "\"Ini 1 Air untukmu, tolong perkuat pintu + bagi P3K-nya!\"", "action": "nrt_give_water" },
							{ "label": "\"Ini 1 Sup untukmu, tolong perkuat pintu + bagi P3K-nya!\"", "action": "nrt_give_food" },
							{ "label": "\"Tolong kencangkan barikade pintuku saja ya, terima kasih!\"", "action": "nrt_free_barricade" }
						]
					}
				}
			}

		_: # night_boss_siege
			return {
				"tree_id": "night_boss_siege",
				"npc_id": "bandit",
				"speaker": "Penyintas Brutal yang Dikejar Zombie",
				"nodes": {
					"start": {
						"text": "MINGGIR! Puluhan zombie mutasi sudah menjebol barikade tangga Lantai 4! Biarkan aku merebut Kamar 404 ini atau kita semua mati di lorong malam ini!",
						"choices": [
							{ "label": "\"Kamar ini tidak muat jika kamu memancing zombie kemari!\"", "next": "boss_argue" },
							{ "label": "Siapkan Pipa Besi dan hadang dia di ambang pintu!", "action": "boss_fight" }
						]
					},
					"boss_argue": {
						"text": "Aku tidak peduli! Kalau kamu tidak mau membukakan jalan, lempar makanan atau minumanmu ke ujung lorong sekarang untuk mengalihkan perhatian, atau kuhancurkan pintumu!",
						"choices": [
							{ "label": "Hantam dia dengan Pipa Besi dan kunci pintu rapat-rapat!", "action": "boss_fight" },
							{ "label": "Lempar 1 Kaleng Sup ke ujung lorong agar dia pergi!", "action": "boss_throw_food" },
							{ "label": "Lempar 1 Botol Air ke ujung lorong & banting pintu!", "action": "boss_throw_water" }
						]
					}
				}
			}

func resolve_vn_action(action_id: String) -> String:
	var outcome := ""
	match action_id:
		# --- DAYTIME ROOM 402 (SISKA + TAHAP RUTE TEROWONGAN) ---
		"r402_escape_tunnel":
			trigger_victory_state(
				"LOLOS LEWAT TEROWONGAN BERSAMA SISKA! (DAY %d)" % day,
				"Dengan Peta Saluran Bawah Tanah dari Siska dan Pemotong Rantai Baja dari Kamar 403, kalian berdua menyelinap turun dan memutus gembok pintu drainase bawah gedung! Saat fajar menyingsing, kamu dan Siska berhasil keluar menembus perbatasan kota yang dikarantina dalam keadaan selamat!",
				"tunnel",
				"ENDING 3/4 • PELARIAN TEROWONGAN PENYINTAS",
				"%s [color=#4ade80]✓ Peta Bawah Tanah (402)[/color]   ➔   %s [color=#4ade80]✓ Pemotong Rantai (403)[/color]   ➔   %s [color=#4ade80]✓ Pelarian Bersama Siska[/color]" % [ico("cutter", 18), ico("toolkit", 18), ico("food", 18)]
			)
			return "Kalian berdua berhasil memotong rantai terowongan dan melarikan diri keluar kota!"
		"r402_extract_noop":
			outcome = ""
		"r405_extract_vaccine":
			trigger_victory_state(
				"EKSTRAKSI SAMPEL VAKSIN HAZMAT! (DAY %d)" % day,
				"Komandan Hazmat di Pos 405 langsung mengamankan Koper Sampel Vaksin yang kamu temukan dan mengawalmu turun menuju kendaraan lapis baja APC! Berkat keberanianmu membuka Lab 405, sampel antivirus berhasil diselamatkan dan kamu dievakuasi ke zona aman!",
				"hazmat",
				"ENDING 2/4 • EKSTRAKSI MEDIS HAZMAT",
				"%s [color=#4ade80]✓ Kartu Akses 405 (401)[/color]   ➔   %s [color=#4ade80]✓ Sampel Vaksin (405)[/color]   ➔   %s [color=#4ade80]✓ Pengawalan APC Hazmat[/color]" % [ico("keycard", 18), ico("vaccine", 18), ico("medkit", 18)]
			)
			return "Regu Hazmat mengawalmu masuk ke kendaraan lapis baja bersama sampel vaksin!"
		"r402_give_water":
			quest_flags["siska_trust"] = int(quest_flags.get("siska_trust", 0)) + 1
			var map_bonus := ""
			if not bool(quest_flags.get("has_sewer_map", false)):
				quest_flags["has_sewer_map"] = true
				record_item_change("%s Peta Terowongan" % ico("cutter"))
				map_bonus = " Siska juga menyerahkan 🗺️ PETA TEROWONGAN BAWAH TANAH (Cari Pemotong Rantai di Kamar 403!)."
			if inventory["water"] > 0:
				inventory["water"] -= 1
				inventory["food"] += 2
				inventory["rat_poison"] += 1
				record_item_change("%s Air -1" % ico("water"))
				record_item_change("%s Sup +2" % ico("food"))
				record_item_change("%s Racun +1" % ico("poison"))
				morning_diary_text = "Kamu berbagi 1 Botol Air dengan Siska di Kamar 402, menerima 2 Kaleng Sup & 1 Racun Tikus." + map_bonus
				outcome = "Siska menerima airmu dan menyerahkan +2 Kaleng Sup & +1 Racun Tikus!" + map_bonus
			else:
				inventory["food"] += 1
				record_item_change("%s Sup +1" % ico("food"))
				morning_diary_text = "Air minummu habis, namun Siska tetap memberimu 1 Kaleng Sup." + map_bonus
				outcome = "Ternyata airmu habis, tetapi Siska tetap memberimu +1 Kaleng Sup." + map_bonus
		"r402_give_food":
			quest_flags["siska_trust"] = int(quest_flags.get("siska_trust", 0)) + 1
			var map_bonus := ""
			if not bool(quest_flags.get("has_sewer_map", false)):
				quest_flags["has_sewer_map"] = true
				record_item_change("%s Peta Terowongan" % ico("cutter"))
				map_bonus = " Siska juga menyerahkan 🗺️ PETA TEROWONGAN BAWAH TANAH (Cari Pemotong Rantai di Kamar 403!)."
			if inventory["food"] > 0:
				inventory["food"] -= 1
				inventory["water"] += 2
				inventory["rat_poison"] += 1
				record_item_change("%s Sup -1" % ico("food"))
				record_item_change("%s Air +2" % ico("water"))
				record_item_change("%s Racun +1" % ico("poison"))
				morning_diary_text = "Kamu memberikan 1 Kaleng Sup kepada Siska di Kamar 402 dan mendapatkan 2 Botol Air & 1 Racun Tikus." + map_bonus
				outcome = "Siska menerima sup hangatmu dan menyerahkan +2 Botol Air & +1 Racun Tikus!" + map_bonus
			else:
				inventory["water"] += 1
				record_item_change("%s Air +1" % ico("water"))
				morning_diary_text = "Stok supmu kosong, tetapi Siska tetap membagi 1 Botol Air untukmu." + map_bonus
				outcome = "Stok supmu kosong, namun Siska tetap memberimu +1 Botol Air bersih." + map_bonus
		"r402_heal_tool":
			health = clampi(health + 40, 0, 100)
			inventory["toolkit"] += 1
			is_injured = false
			var map_bonus := ""
			if not bool(quest_flags.get("has_sewer_map", false)):
				quest_flags["has_sewer_map"] = true
				record_item_change("%s Peta Terowongan" % ico("cutter"))
				map_bonus = " Siska juga mempercayakan 🗺️ PETA TEROWONGAN BAWAH TANAH kepadamu!"
			record_item_change("%s Luka Sembuh" % ico("medkit"))
			record_item_change("%s Perkakas +1" % ico("toolkit"))
			morning_diary_text = "Di Kamar 402, Siska mengobati lukamu dan meminjamkan 1 Kotak Perkakas." + map_bonus
			outcome = "Siska membalut lukamu hingga pulih dan menyerahkan +1 Kotak Perkakas!" + map_bonus
		"r402_poison":
			inventory["rat_poison"] += 2
			record_item_change("%s Racun +2" % ico("poison"))
			morning_diary_text = "Siska membekalimu dengan 2 botol Racun Tikus dari lemari Kamar 402 untuk membasmi hama."
			outcome = "Siska memberikan 2 botol Racun Tikus agar lemari makanmu aman dari tikus got!"
		"r402_calm":
			sanity = clampi(sanity + 25, 0, 100)
			_refresh_status_flags()
			morning_diary_text = "Kamu berbincang hangat dengan Siska di Kamar 402 hingga perasaan cemasmu menghilang."
			outcome = "Percakapan hangat dengan Siska membuat pikiranmu kembali tenang dan fokus."

		# --- DAYTIME ROOM 405 (HAZMAT POS) ---
		"r405_radio_or_med":
			if not inventory.get("has_radio", false):
				inventory["has_radio"] = true
				record_item_change("%s Radio +1" % ico("radio"))
				morning_diary_text = "Petugas Hazmat di Kamar 405 menyerahkan 1 unit Radio Darurat utuh! Radio tersebut kini sudah terpasang di meja Kamar 404."
				outcome = "Kamu menerima 1 unit Radio Darurat utuh! (Radio kini muncul di atas meja Kamar 404)"
			else:
				inventory["medkit"] += 1
				inventory["toolkit"] += 1
				record_item_change("%s P3K +1" % ico("medkit"))
				record_item_change("%s Perkakas +1" % ico("toolkit"))
				morning_diary_text = "Petugas Hazmat di Kamar 405 membekalimu dengan 1 Kotak P3K dan 1 Perkakas tambahan."
				outcome = "Petugas Hazmat menyerahkan 1 Kotak P3K dan 1 Kotak Perkakas!"
		"r405_repair_pipe":
			inventory["weapon"] = true
			weapon_durability = max_weapon_durability
			barricade = clampi(barricade + 15, 0, 100)
			record_item_change("%s Pipa %d/%d" % [ico("pipe"), weapon_durability, max_weapon_durability])
			morning_diary_text = "Petugas Hazmat di Kamar 405 mengelas Pipa Besimu hingga kembali utuh (%d/%d) dan memberi paku barikade tambahan." % [weapon_durability, max_weapon_durability]
			outcome = "Pipa Besimu selesai dilas kembali utuh (Ketahanan %d/%d) plus baut penguat pintu!" % [weapon_durability, max_weapon_durability]
		"r405_supply":
			inventory["food"] += 1
			inventory["water"] += 1
			inventory["rat_poison"] += 1
			record_item_change("%s Sup +1" % ico("food"))
			record_item_change("%s Air +1" % ico("water"))
			record_item_change("%s Racun +1" % ico("poison"))
			morning_diary_text = "Dari pos Hazmat di Kamar 405, kamu membawa pulang paket berisi makanan, air bersih, dan racun hama."
			outcome = "Kamu menerima paket darurat: +1 Kaleng Sup, +1 Botol Air, dan +1 Racun Tikus!"

		# --- DAYTIME ROOM BANDIT ---
		"day_bandit_give_food":
			if inventory["food"] > 0:
				inventory["food"] -= 1
				inventory["medkit"] += 1
				inventory["toolkit"] += 1
				record_item_change("%s Sup -1" % ico("food"))
				record_item_change("%s P3K +1" % ico("medkit"))
				record_item_change("%s Perkakas +1" % ico("toolkit"))
				morning_diary_text = "Kamu bernegosiasi dengan penjarah di kamar sebelah, menukar 1 Kaleng Sup dengan Kotak P3K dan Perkakas tanpa pertumpahan darah."
				outcome = "Penjarah itu menerima 1 Kaleng Sup lalu menyerahkan +1 Kotak P3K dan +1 Perkakas sesuai janji!"
			else:
				inventory["toolkit"] += 1
				record_item_change("%s Perkakas +1" % ico("toolkit"))
				morning_diary_text = "Karena supmu kosong, kamu segera menyambar 1 Perkakas di dekat pintu lalu lari kembali ke Kamar 404."
				outcome = "Supmu habis! Kamu menyambar +1 Perkakas di lantai lalu segera mengunci diri kembali di Kamar 404!"
		"day_bandit_give_water":
			if inventory["water"] > 0:
				inventory["water"] -= 1
				inventory["medkit"] += 1
				inventory["toolkit"] += 1
				record_item_change("%s Air -1" % ico("water"))
				record_item_change("%s P3K +1" % ico("medkit"))
				record_item_change("%s Perkakas +1" % ico("toolkit"))
				morning_diary_text = "Kamu menukar 1 Botol Air dengan penjarah di kamar sebelah dan memperoleh Kotak P3K serta Perkakas."
				outcome = "Penjarah itu menenggak 1 Botol Airmu lalu melempar +1 Kotak P3K dan +1 Perkakas kepadamu!"
			else:
				inventory["toolkit"] += 1
				record_item_change("%s Perkakas +1" % ico("toolkit"))
				morning_diary_text = "Karena airmu habis, kamu menyambar 1 Perkakas di dekat pintu lalu lari kembali ke Kamar 404."
				outcome = "Airmu habis! Kamu menyambar +1 Perkakas di dekat pintu lalu bergegas kembali ke Kamar 404!"
		"day_bandit_fight":
			if use_weapon_on_loot and inventory["weapon"]:
				var wear := _consume_weapon_durability()
				inventory["food"] += 1
				inventory["water"] += 1
				record_item_change("%s Sup +1" % ico("food"))
				record_item_change("%s Air +1" % ico("water"))
				morning_diary_text = "Kamu menghantam penjarah di kamar tetangga dengan Pipa Besi hingga ia kabur meninggalkan ransel makanan dan minumannya!"
				outcome = "Pukulan Pipa Besimu membuatnya lari terbirit-birit! Kamu mendapatkan +1 Sup dan +1 Air!%s" % wear
			else:
				health = clampi(health - 22, 0, 100)
				is_injured = true
				record_item_change("%s Terluka" % ico("medkit"))
				morning_diary_text = "Kamu nekat menantang penjarah tanpa membawa Pipa Besi! Bahumu terluka terkena pukulan sebelum kamu berhasil kabur."
				outcome = "Kamu tidak membawa senjata! Penjarah itu melukaimu sebelum kamu berhasil lari kembali ke Kamar 404!"
				_check_immediate_death("Kamu tewas akibat luka parah setelah bertarung tangan kosong melawan penjarah.")
		"day_bandit_grab_run":
			inventory["toolkit"] += 1
			record_item_change("%s Perkakas +1" % ico("toolkit"))
			morning_diary_text = "Dengan gerak cepat kamu menyambar kotak perkakas di lantai kamar sebelah lalu mengunci diri kembali di Kamar 404."
			outcome = "Kamu berhasil menyambar +1 Kotak Perkakas dan kembali ke Kamar 404 dengan selamat!"
		"day_bandit_retreat":
			morning_diary_text = "Kamu memilih mundur dari kamar sebelah untuk menghindari pertikaian yang bisa memancing zombie."
			outcome = "Kamu mundur perlahan dan menutup rapat pintu kamar tersebut dari luar."

		# --- NIGHT: HAZMAT SUPPLY ---
		"nh_supply_take":
			inventory["food"] += 1
			inventory["water"] += 1
			inventory["rat_poison"] += 1
			record_item_change("%s Sup +1" % ico("food"))
			record_item_change("%s Air +1" % ico("water"))
			record_item_change("%s Racun +1" % ico("poison"))
			outcome = "Petugas Hazmat menyerahkan paket berisi +1 Sup, +1 Air, dan +1 Racun Tikus!"
		"nh_supply_trade_food":
			if inventory["food"] > 0:
				inventory["food"] -= 1
				inventory["medkit"] += 1
				inventory["toolkit"] += 1
				record_item_change("%s Sup -1" % ico("food"))
				record_item_change("%s P3K +1" % ico("medkit"))
				record_item_change("%s Perkakas +1" % ico("toolkit"))
				outcome = "Kamu menyumbang 1 Sup dan menerima +1 Kotak P3K serta +1 Perkakas!"
			else:
				inventory["water"] += 1
				record_item_change("%s Air +1" % ico("water"))
				outcome = "Supmu habis, jadi petugas memberimu +1 Botol Air darurat."
		"nh_supply_trade_water":
			if inventory["water"] > 0:
				inventory["water"] -= 1
				inventory["medkit"] += 1
				inventory["toolkit"] += 1
				record_item_change("%s Air -1" % ico("water"))
				record_item_change("%s P3K +1" % ico("medkit"))
				record_item_change("%s Perkakas +1" % ico("toolkit"))
				outcome = "Kamu menyumbang 1 Air dan menerima +1 Kotak P3K serta +1 Perkakas!"
			else:
				inventory["food"] += 1
				record_item_change("%s Sup +1" % ico("food"))
				outcome = "Airmu habis, jadi petugas memberimu +1 Kaleng Sup darurat."
		"nh_supply_calm":
			sanity = clampi(sanity + 25, 0, 100)
			_refresh_status_flags()
			outcome = "Kabar patroli tersebut membuat pikiranmu jauh lebih tenang malam ini."

		# --- NIGHT: SISKA BARTER (FAIR FOOD OR WATER) ---
		"ns_give_food":
			if inventory["food"] > 0:
				inventory["food"] -= 1
				record_item_change("%s Sup -1" % ico("food"))
				if not inventory.get("has_radio", false):
					inventory["has_radio"] = true
					record_item_change("%s Radio +1" % ico("radio"))
					outcome = "Siska menerima 1 Kaleng Sup dan menyerahkan 1 unit Radio Darurat utuh kepadamu!"
				else:
					inventory["medkit"] += 1
					inventory["rat_poison"] += 1
					record_item_change("%s P3K +1" % ico("medkit"))
					record_item_change("%s Racun +1" % ico("poison"))
					outcome = "Siska menerima 1 Kaleng Sup dan menyerahkan +1 P3K serta +1 Racun Tikus!"
			else:
				outcome = "Ternyata stok Supmu kosong, namun Siska memahami keadaanmu."
		"ns_give_water":
			if inventory["water"] > 0:
				inventory["water"] -= 1
				record_item_change("%s Air -1" % ico("water"))
				if not inventory.get("has_radio", false):
					inventory["has_radio"] = true
					record_item_change("%s Radio +1" % ico("radio"))
					outcome = "Siska menerima 1 Botol Air dan menyerahkan 1 unit Radio Darurat utuh kepadamu!"
				else:
					inventory["medkit"] += 1
					inventory["rat_poison"] += 1
					record_item_change("%s P3K +1" % ico("medkit"))
					record_item_change("%s Racun +1" % ico("poison"))
					outcome = "Siska menerima 1 Botol Air dan menyerahkan +1 P3K serta +1 Racun Tikus!"
			else:
				outcome = "Ternyata stok Airmu kosong, namun Siska memahami keadaanmu."
		"ns_calm":
			sanity = clampi(sanity + 25, 0, 100)
			_refresh_status_flags()
			outcome = "Kalian saling menguatkan diri sebelum kembali mengunci pintu masing-masing."
		"ns_close":
			outcome = "Kamu menutup dan mengunci kembali pintu Kamar 404 dengan cepat."

		# --- NIGHT: BANDIT RAID (FAIR FOOD OR WATER) ---
		"nb_fight":
			if inventory["weapon"]:
				var wear := _consume_weapon_durability()
				inventory["food"] += 1
				inventory["rat_poison"] += 1
				record_item_change("%s Sup +1" % ico("food"))
				record_item_change("%s Racun +1" % ico("poison"))
				outcome = "Kamu menghantam Bandit itu dengan Pipa Besi hingga kabur dan menjatuhkan +1 Sup & +1 Racun!%s" % wear
			else:
				health = clampi(health - 25, 0, 100)
				is_injured = true
				record_item_change("%s Terluka" % ico("medkit"))
				outcome = "Pipa Besimu patah! Bandit itu melukaimu sebelum kamu berhasil mengunci pintu!"
		"nb_give_food":
			if inventory["food"] > 0:
				inventory["food"] -= 1
				record_item_change("%s Sup -1" % ico("food"))
				outcome = "Bandit itu menyambar 1 Kaleng Sup darimu lalu segera pergi meninggalkan koridor."
			else:
				health = clampi(health - 18, 0, 100)
				is_injured = true
				record_item_change("%s Terluka" % ico("medkit"))
				outcome = "Supmu habis! Bandit itu marah dan memukul pintu hingga melukaimu!"
		"nb_give_water":
			if inventory["water"] > 0:
				inventory["water"] -= 1
				record_item_change("%s Air -1" % ico("water"))
				outcome = "Bandit itu menyambar 1 Botol Air darimu lalu bergegas pergi dari depan pintu."
			else:
				health = clampi(health - 18, 0, 100)
				is_injured = true
				record_item_change("%s Terluka" % ico("medkit"))
				outcome = "Airmu habis! Bandit itu marah dan memukul pintu hingga melukaimu!"
		"nb_slam":
			health = clampi(health - 18, 0, 100)
			is_injured = true
			record_item_change("%s Terluka" % ico("medkit"))
			outcome = "Kamu membanting pintu sekuat tenaga! Lenganmu sedikit tergores, tapi pintu berhasil terkunci!"

		# --- NIGHT: HAZMAT MEDICAL SCAN ---
		"nscan_medical":
			if is_injured or health < 85:
				health = 100
				is_injured = false
				record_item_change("%s Sembuh Total" % ico("medkit"))
				outcome = "Serum medis bekerja cepat—seluruh lukamu pulih sepenuhnya!"
			else:
				inventory["medkit"] += 1
				inventory["water"] += 1
				record_item_change("%s P3K +1" % ico("medkit"))
				record_item_change("%s Air +1" % ico("water"))
				outcome = "Dokter Hazmat menyerahkan +1 Kotak P3K dan +1 Botol Air bersih!"
		"nscan_intel_poison":
			sanity = clampi(sanity + 25, 0, 100)
			inventory["rat_poison"] += 1
			_refresh_status_flags()
			record_item_change("%s Racun +1" % ico("poison"))
			outcome = "Kamu mencatat informasi helipad atap dan menerima +1 botol Racun Tikus!"

		# --- NIGHT: BLACK MARKET ---
		"nbm_pipe_food":
			if inventory["food"] > 0:
				inventory["food"] -= 1
				inventory["weapon"] = true
				weapon_durability = max_weapon_durability
				inventory["rat_poison"] += 2
				record_item_change("%s Sup -1" % ico("food"))
				record_item_change("%s Pipa %d/%d" % [ico("pipe"), weapon_durability, max_weapon_durability])
				record_item_change("%s Racun +2" % ico("poison"))
				outcome = "Transaksi sukses! Pipa Besimu kembali utuh (%d/%d) ditambah +2 Racun Tikus!" % [weapon_durability, max_weapon_durability]
			else:
				outcome = "Stok Supmu kosong, penyelundup itu pun membatalkan barter dan pergi."
		"nbm_med_water":
			if inventory["water"] > 0:
				inventory["water"] -= 1
				inventory["medkit"] += 1
				inventory["toolkit"] += 1
				record_item_change("%s Air -1" % ico("water"))
				record_item_change("%s P3K +1" % ico("medkit"))
				record_item_change("%s Perkakas +1" % ico("toolkit"))
				outcome = "Transaksi sukses! Kamu menukar 1 Air dengan +1 P3K dan +1 Perkakas!"
			else:
				outcome = "Stok Airmu kosong, penyelundup itu pun membatalkan barter dan pergi."
		"nbm_med_food":
			if inventory["food"] > 0:
				inventory["food"] -= 1
				inventory["medkit"] += 1
				inventory["toolkit"] += 1
				record_item_change("%s Sup -1" % ico("food"))
				record_item_change("%s P3K +1" % ico("medkit"))
				record_item_change("%s Perkakas +1" % ico("toolkit"))
				outcome = "Transaksi sukses! Kamu menukar 1 Sup dengan +1 P3K dan +1 Perkakas!"
			else:
				outcome = "Stok Supmu kosong, penyelundup itu pun membatalkan barter dan pergi."
		"nbm_close":
			outcome = "Penyelundup itu mengangkat bahu lalu menghilang ke ujung koridor."

		# --- NIGHT: SISKA INTEL ---
		"nsi_water":
			inventory["water"] += 2
			record_item_change("%s Air +2" % ico("water"))
			outcome = "Siska menyerahkan +2 Botol Air hujan hasil saringannya kepadamu!"
		"nsi_trade_tool":
			if inventory["toolkit"] > 0:
				inventory["toolkit"] -= 1
				inventory["food"] += 2
				record_item_change("%s Perkakas -1" % ico("toolkit"))
				record_item_change("%s Sup +2" % ico("food"))
				outcome = "Kamu meminjamkan 1 Perkakas dan Siska memberikan +2 Kaleng Sup hangat!"
			else:
				inventory["water"] += 1
				record_item_change("%s Air +1" % ico("water"))
				outcome = "Perkakasmu sedang habis, tapi Siska tetap membagi +1 Botol Air untukmu."
		"nsi_intel_poison":
			sanity = clampi(sanity + 25, 0, 100)
			inventory["rat_poison"] += 1
			_refresh_status_flags()
			record_item_change("%s Racun +1" % ico("poison"))
			outcome = "Informasi kelemahan zombie membuatmu lebih tenang, ditambah +1 Racun Tikus dari Siska!"

		# --- NIGHT: HAZMAT COURIER (FAIR FOOD OR WATER) ---
		"nhc_give_water":
			if inventory["water"] > 0:
				inventory["water"] -= 1
				record_item_change("%s Air -1" % ico("water"))
				if not inventory.get("has_radio", false):
					inventory["has_radio"] = true
					record_item_change("%s Radio +1" % ico("radio"))
					outcome = "Kurir itu sangat berterima kasih atas airmu dan menyerahkan 1 Radio Militer utuh!"
				else:
					inventory["medkit"] += 1
					inventory["toolkit"] += 1
					record_item_change("%s P3K +1" % ico("medkit"))
					record_item_change("%s Perkakas +1" % ico("toolkit"))
					outcome = "Kurir itu pulih setelah minum dan meninggalkan +1 P3K serta +1 Perkakas!"
			else:
				barricade = clampi(barricade + 15, 0, 100)
				outcome = "Airmu habis, namun kurir itu tetap memasangkan pengait pintu (+15% Barikade)."
		"nhc_give_food":
			if inventory["food"] > 0:
				inventory["food"] -= 1
				record_item_change("%s Sup -1" % ico("food"))
				if not inventory.get("has_radio", false):
					inventory["has_radio"] = true
					record_item_change("%s Radio +1" % ico("radio"))
					outcome = "Kurir itu memakan supmu dengan lega dan menyerahkan 1 Radio Militer utuh!"
				else:
					inventory["medkit"] += 1
					inventory["water"] += 1
					record_item_change("%s P3K +1" % ico("medkit"))
					record_item_change("%s Air +1" % ico("water"))
					outcome = "Kurir itu berterima kasih dan menyerahkan +1 P3K serta +1 Botol Air cadangannya!"
			else:
				barricade = clampi(barricade + 15, 0, 100)
				outcome = "Supmu habis, namun kurir itu tetap memasangkan pengait pintu (+15% Barikade)."
		"nhc_roof_barricade":
			sanity = clampi(sanity + 20, 0, 100)
			barricade = clampi(barricade + 15, 0, 100)
			_refresh_status_flags()
			outcome = "Kurir itu memasang pengait baja di pintumu (+15% Barikade) lalu melanjutkan perjalanan ke atap."

		# --- NIGHT: REFUGEE TECH RINA (FAIR FOOD OR WATER) ---
		"nrt_give_water":
			if inventory["water"] > 0:
				inventory["water"] -= 1
				record_item_change("%s Air -1" % ico("water"))
				barricade = clampi(barricade + 30, 0, 100)
				inventory["weapon"] = true
				weapon_durability = max_weapon_durability
				inventory["medkit"] += 1
				record_item_change("%s Pipa %d/%d" % [ico("pipe"), weapon_durability, max_weapon_durability])
				record_item_change("%s P3K +1" % ico("medkit"))
				outcome = "Rina berterima kasih atas airmu, memperkuat pintu (+30%% Barikade), memperbaiki Pipa (%d/%d), dan memberi +1 P3K!" % [weapon_durability, max_weapon_durability]
			else:
				barricade = clampi(barricade + 25, 0, 100)
				outcome = "Meski airmu habis, Rina tetap membantu mengencangkan engsel pintumu (+25% Barikade)."
		"nrt_give_food":
			if inventory["food"] > 0:
				inventory["food"] -= 1
				record_item_change("%s Sup -1" % ico("food"))
				barricade = clampi(barricade + 30, 0, 100)
				inventory["weapon"] = true
				weapon_durability = max_weapon_durability
				inventory["medkit"] += 1
				record_item_change("%s Pipa %d/%d" % [ico("pipe"), weapon_durability, max_weapon_durability])
				record_item_change("%s P3K +1" % ico("medkit"))
				outcome = "Rina berterima kasih atas supmu, memperkuat pintu (+30%% Barikade), memperbaiki Pipa (%d/%d), dan memberi +1 P3K!" % [weapon_durability, max_weapon_durability]
			else:
				barricade = clampi(barricade + 25, 0, 100)
				outcome = "Meski supmu habis, Rina tetap membantu mengencangkan engsel pintumu (+25% Barikade)."
		"nrt_free_barricade":
			barricade = clampi(barricade + 25, 0, 100)
			inventory["weapon"] = true
			weapon_durability = max_weapon_durability
			record_item_change("%s Pipa %d/%d" % [ico("pipe"), weapon_durability, max_weapon_durability])
			outcome = "Rina mengencangkan barikade pintumu (+25%% Barikade) dan memperbaiki Pipa Besimu (%d/%d)!" % [weapon_durability, max_weapon_durability]

		# --- NIGHT: BOSS SIEGE ---
		"boss_fight":
			if inventory["weapon"]:
				var wear := _consume_weapon_durability()
				inventory["food"] += 1
				inventory["water"] += 1
				record_item_change("%s Sup +1" % ico("food"))
				record_item_change("%s Air +1" % ico("water"))
				outcome = "Kamu memukul mundur penyerbu itu dengan Pipa Besi dan mengunci pintu rapat-rapat (+1 Sup & +1 Air)!%s" % wear
			else:
				health = clampi(health - 32, 0, 100)
				is_injured = true
				record_item_change("%s Terluka" % ico("medkit"))
				outcome = "Tanpa Pipa Besi, kamu terluka cukup parah saat menahan dobrakan pintu!"
		"boss_throw_food":
			if inventory["food"] > 0:
				inventory["food"] -= 1
				record_item_change("%s Sup -1" % ico("food"))
				outcome = "Kamu melempar 1 Kaleng Sup ke ujung lorong—keributan menjauh dari pintu Kamar 404!"
			else:
				health = clampi(health - 24, 0, 100)
				is_injured = true
				outcome = "Supmu habis! Kamu terpaksa menahan pintu dengan tubuhmu hingga terluka!"
		"boss_throw_water":
			if inventory["water"] > 0:
				inventory["water"] -= 1
				record_item_change("%s Air -1" % ico("water"))
				outcome = "Kamu melempar 1 Botol Air ke ujung lorong dan berhasil mengunci kembali pintu Kamar 404!"
			else:
				health = clampi(health - 24, 0, 100)
				is_injured = true
				outcome = "Airmu habis! Kamu terpaksa menahan pintu dengan tubuhmu hingga terluka!"

	last_action_note = outcome
	_refresh_room_event_labels()
	state_updated.emit()
	return outcome

func get_next_stage_calendar_day() -> int:
	var next_st := mini(stage + 1, max_stages)
	return int(get_stage_config(next_st)["calendar_day"])

func get_next_stage_skip_label() -> String:
	var next_st := mini(stage + 1, max_stages)
	return str(get_stage_config(next_st)["skip_label"])

func advance_to_next_morning(night_summary: String) -> void:
	var unresolved_penalty_note := ""
	if not room_event_resolved and not current_room_event.is_empty():
		unresolved_penalty_note = "\n• Gangguan Kamar: " + str(current_room_event.get("penalty_desc", ""))

	stage = mini(stage + 1, max_stages)
	var cfg := get_stage_config(stage)
	day = int(cfg["calendar_day"])
	last_time_skip_note = str(cfg["skip_label"])

	is_night_time = false
	_refresh_status_flags()
	door_used_today = false
	radio_used_today = false
	game_played_today = false

	var rain_bonus_note := ""
	if bool(crafted_upgrades.get("rain_catcher", false)) and (stage % 2 == 1):
		inventory["water"] += 1
		record_item_change("%s Air Hujan +1" % ico("water"))
		rain_bonus_note = "\n• 🌧️ Penampung Air Hujan di jendela menghasilkan +1 Botol Air Bersih pagi ini!"

	morning_diary_text = "%s\n\n[b]Ringkasan Malam:[/b] %s%s%s" % [
		str(cfg["diary"]),
		night_summary,
		unresolved_penalty_note,
		rain_bonus_note
	]
	last_action_note = "☀️ Pagi Hari ke-%d." % day
	_generate_daily_room_event()
	save_game()
	state_updated.emit()
