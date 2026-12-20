# AUDIT FINDINGS REGISTER — ROOM 404 (Godot 4.8)

**Project:** `ROOM 404 — 60 Seconds! Apartment Survival`  
**Branch Baseline:** `V2` (commit `97063cc` and preceding commits `1c36f50`, `6b7e533`, `6838f1a`)  
**Engine:** Godot `4.8.stable` (`canvas_items`, `1280x720`)  
**Audit & Implementation Cycle #2 + Hotfix F-018 Date:** 2026-12-20  
**Branch:** `feat/room404-audit-implementation` (branched from `V2` `97063cc`)  
**Audit Mode:** Cycle #2 + Input Leak/Sizing Hotfix (`F-018`) + Full UI Sweep (`TOTAL_UI_OVERFLOW_FINDINGS=0`) + 77-Check Headless Regression Suite (`77/77` passed, `--quit` exit `0`)

---

## Ringkasan Register Saat Ini

| Kategori Status | Jumlah | Detail ID |
| --- | ---: | --- |
| **Total Temuan Register** | **18** | `F-001` s/d `F-018` |
| **Resolved (Terimplementasi & Terverifikasi Headless)** | **15** | `F-001`, `F-002`, `F-004`, `F-005`, `F-007`, `F-008`, `F-009`, `F-010`, `F-012`, `F-013`, `F-014`, `F-015`, `F-016`, `F-017`, `F-018` |
| **In Review (Implementasi & Simulasi Selesai, Menunggu Uji Export/Playtest GUI)** | **2** | `F-003`, `F-006` |
| **In Progress (Konfigurasi Selesai, Blocker Template Export)** | **1** | `F-011` |
| **Temuan Baru Aktif (`New`)** | **0** | *(Seluruh `F-015` s/d `F-018` telah diselesaikan)* |
| **Deferred / Rejected / Reopened** | **0** | — |
| **Regresi** | **0** | — |
| **Area Membutuhkan Verifikasi Manual (`Needs Playtesting`)** | **4 area** | GPU/FPS & video opening, listening test Audio/Mix, playtest manual Ch.5 Day 9–10, build & run `.exe` pasca instalasi export template |

---

## Daftar Temuan Lengkap (`PHASE 6` Format)

### `[F-001]` Per-Frame UI Node Leak (`ExploreTimerBg/Bar/Lbl`) di Dalam `_update_adaptive_backsound`
- **Fingerprint:** `perf|node-leak|MainRoom404.gd:_update_adaptive_backsound:1248`
- **Kategori:** Performance / Technical
- **Lokasi:** Global Gameplay (`ExploreViewport` / `_process`)
- **File terkait:** `godot_project/scripts/MainRoom404.gd`
- **Node/function:** `_update_adaptive_backsound(delta)` & `_init_interactive_scenes()` (`MainRoom404.gd`)
- **Status:** `Resolved` *(Cycle #1)*
- **Resolution Note (2026-12-20):** Pembuatan `explore_timer_bg`, `explore_timer_bar`, dan `explore_timer_lbl` dipindahkan ke `_init_interactive_scenes()` dengan guard `if explore_viewport != null and explore_timer_bg == null:`. Hasil headless regression (`120` tick `_update_adaptive_backsound`): `ExploreViewport` child count tetap konstan `13 == 13`.
- **Prioritas:** Critical (`P0`)
- **Deskripsi:** Blok pembuatan UI bar timer eksplorasi (`Panel.new()`, `ColorRect.new()`, `Label.new()`) berada di akhir fungsi `_update_adaptive_backsound(delta)` tanpa guard inisialisasi sekali jalan (`if explore_timer_bg == null:`). Karena `_update_adaptive_backsound` dipanggil setiap frame di `_process(delta)`, setiap frame non-cutscene saat `bgm_volume > 0.001` akan mengalokasikan dan menempelkan 3 node baru ke `ExploreViewport`.
- **Bukti:** `MainRoom404.gd:1248–1277` membuat `explore_timer_bg = Panel.new()`, `explore_timer_bar = ColorRect.new()`, `explore_timer_lbl = Label.new()`, memanggil `explore_viewport.add_child(explore_timer_bg)` dan `explore_viewport.move_child(...)` di dalam `_update_adaptive_backsound(delta)`, sementara fungsi tersebut dipanggil setiap frame pada `MainRoom404.gd:2060`.
- **Dampak:** Kebocoran memori dan pertumbuhan SceneTree tak terbatas (~180 node bocor per detik pada 60 FPS atau ~10.800 node per menit), penurunan FPS progresif, serta penumpukan visual ratusan bar timer di `ExploreViewport`.
- **Rekomendasi:** Pindahkan blok L1248–1277 keluar dari `_update_adaptive_backsound(delta)` ke `_init_interactive_scenes()` dengan guard `if explore_timer_bg == null:`.
- **Kompleksitas:** Small
- **Estimasi risiko:** Rendah
- **Acceptance criteria:**
  1. `explore_timer_bg`, `explore_timer_bar`, dan `explore_timer_lbl` hanya diinstansiasi 1 kali di `_init_interactive_scenes()`.
  2. Jumlah child `ExploreViewport` tetap konstan selama gameplay idle dan selama eksplorasi ruangan.

---

### `[F-002]` Celah Save/Load Status Lampu & Eksploitasi Sanity + Inkonsistensi Bahasa Diary Custom
- **Fingerprint:** `tech|save-load-lamp-diary|GameState.gd:save_game:1023`
- **Kategori:** Technical / Gameplay / Localization
- **Lokasi:** Global Save System & Room Lamp & Notebook Tab 1 (Ch.1–5)
- **File terkait:** `godot_project/scripts/GameState.gd`
- **Node/function:** `save_game()`, `load_game()`, `toggle_room_lamp()`, `set_language()`, `_set_custom_diary_bi()`, `_translate_item_change_tag()`
- **Status:** `Resolved` *(Cycle #1)*
- **Resolution Note (2026-12-20):** `room_lamp_on`, `lamp_comfort_used_today`, `morning_diary_bilingual`, `last_action_bilingual`, dan `daily_item_changes_bi` kini disimpan & dipulihkan di JSON save (kompatibel save lama), `toggle_room_lamp()` memanggil `save_game()` serta memakai nama lampu per chapter, dan `set_language()` me-render ulang diary `"custom"`, note aksi, serta log harian. Terverifikasi di headless regression suite.
- **Prioritas:** High (`P1`)
- **Deskripsi:**
  1. `room_lamp_on` dan `lamp_comfort_used_today` (`GameState.gd:361–362`) tidak disimpan ke JSON `save_game()` maupun dimuat di `load_game()`. Saat player menyimpan game malam hari lalu *Continue*, status lampu dan jatah `+2% Sanity` harian ter-reset menjadi `false`.
  2. `toggle_room_lamp()` (`L1574`) masih menampilkan teks statis `"Lampu gantung dinyalakan!"` untuk semua chapter (termasuk Ch.2 Neon Lobi, Ch.3 Lampu Sangkar Basement, Ch.4 Lentera Tenda Atap, dan Ch.5 Strip Karantina).
  3. `set_language()` (`L319–322`) hanya me-rebuild `morning_diary_text` bila `diary_mode` bernilai `"stage"` atau `"scavenge"`, sedangkan log eksplorasi/event siang menyetel `diary_mode = "custom"` (L2981) sehingga pergantian bahasa `ID <-> EN` menyisakan diary dan `daily_item_changes` dalam bahasa lama.
- **Bukti:** `GameState.gd:1023–1074` tidak mencantumkan key `"room_lamp_on"` maupun `"lamp_comfort_used_today"`; `GameState.gd:1574` tidak memanggil helper chapter atau branch chapter; `GameState.gd:319–322` tidak menangani `diary_mode == "custom"`.
- **Dampak:** Eksploitasi infinite `+2% Sanity` melalui *Save -> Main Menu -> Continue*; ketidaksesuaian narasi lampu di Ch.2–5; teks diary campuran ID/EN setelah ganti bahasa mid-day.
- **Rekomendasi:**
  1. Simpan dan pulihkan `room_lamp_on` serta `lamp_comfort_used_today` di `save_game()` / `load_game()`.
  2. Adaptasikan teks `toggle_room_lamp()` per `current_chapter`.
  3. Simpan metadata structured diary event (atau kunci + argumen) saat `diary_mode == "custom"` agar `set_language()` dapat me-render ulang diary ke bahasa baru.
- **Kompleksitas:** Small–Medium
- **Estimasi risiko:** Rendah
- **Acceptance criteria:**
  1. Reload *Continue* pada malam hari mempertahankan status ON/OFF lampu dan status `lamp_comfort_used_today`.
  2. Teks notifikasi lampu sesuai dengan jenis lampu Ch.1–5.
  3. Toggle bahasa di hari dengan `diary_mode == "custom"` memperbarui catatan Notebook ke bahasa target.

---

### `[F-003]` Aset Video 47 MB Tidak Terpakai (`scene_opening.mp4`) & Metode Load Frame Rentan pada Build Export PCK
- **Fingerprint:** `perf|unused-mp4-and-pck-frame-io|export_presets.cfg:11`
- **Kategori:** Performance / Technical
- **Lokasi:** Opening Video & Export Pipeline (Ch.1 Intro & Package Size)
- **File terkait:** `godot_project/assets/video/scene_opening.mp4`, `godot_project/assets/video/frames/`, `godot_project/export_presets.cfg`, `godot_project/scripts/MainRoom404.gd`, `godot_project/scenes/MainRoom404.tscn`
- **Node/function:** `_display_video_frame(frame_idx)`, `_preload_video_window(center_idx)`, `NativeOgvPlayer` (dihapus)
- **Status:** `In Review` *(Implementasi kode & bersih aset selesai; uji visual export `.pck` menunggu export template)*
- **Resolution Note (2026-12-20):** `scene_opening.mp4` (47.00 MB) telah dihapus; `_display_video_frame()` memakai `ResourceLoader.load` + prefetch buffer 8-frame (`video_frame_cache`) yang kompatibel `.pck`. Uji visual video di paket `.exe` tertunda oleh ketiadaan template ekspor (`F-011`).
- **Prioritas:** High (`P1`)
- **Deskripsi:**
  1. File `scene_opening.mp4` berukuran **47.00 MB** (`48,132.7 KB`, ~65% dari total ~71 MB direktori `assets/`) tidak direferensikan di script atau scene mana pun, namun `export_presets.cfg:11` menggunakan `export_filter="all_resources"` sehingga ikut dipaketkan ke rilis bersama 300 JPG frame (`19.48 MB`).
  2. `_display_video_frame()` (`MainRoom404.gd:2782–2792`) memakai `ProjectSettings.globalize_path(res_path)` + `Image.load_from_file(abs_path)` untuk memuat JPEG 15 FPS secara sinkron di main thread pada tiap pergantian frame, yang di editor memicu disk decode + upload GPU sinkron, dan pada export `.pck` gagal pada `FileAccess.file_exists(abs_path)` lalu fallback ke `load(res_path)` sinkron tanpa cache/preload buffer.
- **Bukti:** Scan aset menunjukkan 0 referensi ke `scene_opening.mp4`; `assets/video` = `70.15 MB` total; `export_presets.cfg:11` tertulis `export_filter="all_resources"`; `MainRoom404.gd:2783–2787` memanggil `Image.load_from_file(abs_path)`.
- **Dampak:** Ukuran build membengkak >3x lipat dari kebutuhan riil; potensi stutter frame video pembuka & risiko perbedaan perilaku antara Editor vs Export `.exe`/`.pck`.
- **Rekomendasi:**
  1. Hapus atau pindahkan `scene_opening.mp4` keluar dari `godot_project/assets/` (atau kecualikan di `export_presets.cfg` dengan `export_filter="scenes"` / exclude filter).
  2. Gunakan `ResourceLoader.exists(res_path)` + `load(res_path)` (dengan prefetch window 3–5 frame ke depan dan pelepasan texture frame sebelumnya, bukan `globalize_path` + `Image.load_from_file`) atau konversi ke `.ogv` streaming untuk `NativeOgvPlayer`.
- **Kompleksitas:** Small–Medium
- **Estimasi risiko:** Sedang (perlu uji visual video pembuka pada hasil export)
- **Acceptance criteria:**
  1. `scene_opening.mp4` tidak ikut ter-pack di build export sehingga ukuran `assets/` turun ~47 MB.
  2. Video pembuka berjalan mulus di Windows Desktop export (`.pck`) maupun di Editor tanpa disk hitch.

---

### `[F-004]` State `pitch_scale` Bocor pada `SfxAudioPlayer` & Pemotongan SFX Seketika di Single-Channel Player
- **Fingerprint:** `audio|sfx-pitch-leak-clipping|MainRoom404.gd:_play_sfx:481`
- **Kategori:** Audio
- **Lokasi:** Global SFX Mixing (`MainRoom404.gd`)
- **File terkait:** `godot_project/scripts/MainRoom404.gd`, `godot_project/scripts/interactive/SynthAudio.gd`
- **Node/function:** `_play_sfx(sfx_key)`, `_acquire_sfx_player()`, `_on_btn_click_lamp_pressed()`, `SynthAudio.play()`
- **Status:** `Resolved` *(Cycle #1)*
- **Resolution Note (2026-12-20):** `sfx_pool` 4-channel ditambahkan, `_play_sfx()` mereset `target_player.pitch_scale = 1.0`, dan SFX berlapis (`light_click` + `lamp_buzz`, petir Ch.4, ketukan) memakai player pool terpisah. Headless test mengonfirmasi pool 4 channel aktif & reset `pitch_scale = 1.0`. *(Kualitas persepsi telinga dicatat di manual listening test).*
- **Prioritas:** High (`P1`)
- **Deskripsi:** `SynthAudio.play(sfx_audio_player, ...)` menulis `player.pitch_scale = randf_range(pitch_min, pitch_max)` secara langsung pada `sfx_audio_player` (misalnya `1.05–1.20` pada `water_glug` L3840 atau `0.86–0.94` pada `keycard_beep` L4634). Sebaliknya, `_play_sfx()` (`L481–488`) tidak mereset `sfx_audio_player.pitch_scale = 1.0`, sehingga `.wav` berikutnya (`click`, `consume`, `gameover`, `victory`, `zombie`) terputar dengan pitch melenceng. Selain itu, `_on_btn_click_lamp_pressed()` memanggil `SynthAudio.play(sfx_audio_player, "light_click", ...)` lalu langsung menimpa `sfx_audio_player` di baris berikutnya dengan `"lamp_buzz"`, memutus suara klik saklar sebelum terdengar.
- **Bukti:** `MainRoom404.gd:481–488`, `1761–1763`, `3840`, `4632–4634`; `SynthAudio.gd:33`.
- **Dampak:** Perubahan nada tak sengaja pada SFX penting (`victory`, `gameover`, UI click) dan terpotongnya audio saklar lampu / thunder / klik yang bertumpuk pada 1 player.
- **Rekomendasi:**
  1. Tambahkan `sfx_audio_player.pitch_scale = 1.0` di awal `_play_sfx()`.
  2. Gunakan pool kecil 3–4 `AudioStreamPlayer` untuk `MainRoom404.gd` (atau pisahkan channel UI vs World/Foley SFX) agar suara simultan tidak saling memotong.
- **Kompleksitas:** Small
- **Estimasi risiko:** Rendah
- **Acceptance criteria:**
  1. Seluruh aset `.wav` yang diputar lewat `_play_sfx()` selalu berputar pada `pitch_scale = 1.0`.
  2. Menyalakan lampu memainkan `light_click` dan `lamp_buzz` secara berurutan/simultan tanpa saling memutus.

---

### `[F-005]` Ketiadaan Audio Bus Layout (`Master`-Only Mixing) & Sinkronisasi Volume Sub-Scene
- **Fingerprint:** `audio|no-audio-bus-layout|project.godot:1`
- **Kategori:** Audio / Technical
- **Lokasi:** Global Audio System
- **File terkait:** `godot_project/project.godot`, `godot_project/scripts/MainRoom404.gd`, seluruh `scripts/interactive/*.gd`
- **Node/function:** `default_bus_layout.tres`, `_init_audio_buses_and_pools()`, `_apply_audio_settings()`, `AudioStreamPlayer` buses
- **Status:** `Resolved` *(Cycle #1)*
- **Resolution Note (2026-12-20):** `godot_project/default_bus_layout.tres` dibuat (`Master` dengan `AudioEffectLimiter`, `BGM`, `Ambience`, `SFX`) dan didaftarkan di `project.godot`. `MainRoom404.gd` dan `SynthAudio.gd` me-route seluruh player (termasuk `explore_tick_player`) ke bus masing-masing dan mengontrol volume lewat `AudioServer`. Terverifikasi di headless test.
- **Prioritas:** High (`P1`)
- **Deskripsi:** Proyek tidak memiliki `default_bus_layout.tres` maupun konfigurasi `[audio]` di `project.godot`. Ke-14+ `AudioStreamPlayer` tersebar di `MainRoom404.tscn`, `MainRoom404.gd` (`ambient_bed_player`, `explore_tick_player`), dan 10 scene interaktif, semuanya me-route ke `"Master"` dan menghitung `volume_db` secara manual di kode. Akibatnya, `explore_tick_player` tidak termasuk dalam `_apply_audio_settings()` (L461–479), dan perubahan slider Volume BGM/SFX di Options tidak otomatis memengaruhi bus engine secara terpusat.
- **Bukti:** `project.godot:1–27` tanpa `[audio]`; scan skrip menunjukkan `Bus:False` di 15/15 script di `scripts/interactive/`; `MainRoom404.gd:461–479` tidak menyentuh `explore_tick_player`.
- **Dampak:** Risiko desinkronisasi volume antar scene dan sulitnya melakukan *ducking*, kompresi/limiter, atau pengaturan EQ/Reverb per lokasi (misalnya gema basement Ch.3).
- **Rekomendasi:** Buat `default_bus_layout.tres` dengan bus `Master -> BGM`, `Master -> Ambience`, dan `Master -> SFX` (opsional dengan `AudioEffectLimiter` di `Master` dan subtle Reverb/LowPass pada bus/ambience), lalu atur volume di level `AudioServer.set_bus_volume_db()`.
- **Kompleksitas:** Medium
- **Estimasi risiko:** Rendah
- **Acceptance criteria:**
  1. Seluruh player BGM, Ambient Bed, Voice, dan SFX terhubung ke bus masing-masing (`BGM`/`Ambience`/`SFX`).
  2. Slider Options mengontrol `AudioServer` bus secara instan dan konsisten pada seluruh interactive sub-scene.

---

### `[F-006]` Lonjakan Drain Malam Chapter 5 Day 9–10 & Akumulasi Kerusakan Barikade
- **Fingerprint:** `gameplay|ch5-day9-10-drain-spike|GameState.gd:85`
- **Kategori:** Gameplay / Balancing
- **Lokasi:** Chapter 5 (Zona Karantina Militer), Day 9–10
- **File terkait:** `godot_project/scripts/GameState.gd`, `godot_project/scripts/MainRoom404.gd`
- **Node/function:** `CHAPTER_CATALOG[5]` (`diff_mult = 1.42`), `prepare_sleep_night_event_mode()` drain cap, `_on_btn_knock_keep_closed_pressed()` (`MainRoom404.gd`)
- **Status:** `In Review` *(Rebalance terimplementasi & tervalidasi matematis; menunggu playtest manual penuh Ch.5 Day 9–10)*
- **Resolution Note (2026-12-20):** `CHAPTER_CATALOG[5]["diff_mult"]` diturunkan dari `1.48` -> `1.42`, drain malam dicap (`hunger <= 31`, `thirst <= 34`, `barricade_decay <= 26`), dan penalti tolak pintu Day 10 diturunkan `22` -> `18` (maks `-44%` barikade alih-alih `-55%`). Membutuhkan playtest manual sesi penuh oleh pemain.
- **Prioritas:** Medium (`P2`)
- **Deskripsi:** Pada Chapter 5 (`diff_mult = 1.48`), drain dasar malam Day 9–10 (`night_hunger_hit = 22`, `night_thirst_hit = 24`, `night_barricade_decay = 20..22`) dikalikan `1.48` menghasilkan kurasan per malam sekitar **-33 Hunger**, **-36 Thirst**, dan **-33% Barikade** (dikurangi 50% jika ada `tin_alarm`). Jika malam Day 10 memicu ketukan berat (`heavy_knock` & memilih tetap kunci pintu), `_on_btn_knock_keep_closed_pressed()` (`L4710`) menambah penalti `-22%` barikade, mencapai total **-55% Barikade dalam 1 malam** tanpa steel_barricade/tin_alarm.
- **Bukti:** `GameState.gd:85`, `667–698`; `MainRoom404.gd:4709–4720`.
- **Dampak:** Potensi lonjakan tingkat kesulitan curam (*difficulty spike*) di akhir Chapter 5 apabila RNG loot Day 8–9 kurang bersahabat atau pemain belum merakit `tin_alarm`/`steel_barricade`.
- **Rekomendasi:** Lakukan playtest terstruktur khusus Ch.5 Day 7–10 dengan karakter non-Bima; pertimbangkan capping `round(night_barricade_decay * diff_mult)` atau memberi indikasi peringatan dini ketahanan barikade minimum di HUD/Notebook.
- **Kompleksitas:** Small
- **Estimasi risiko:** Rendah
- **Acceptance criteria:**
  1. Playtest Ch.5 Day 1–10 dapat diselesaikan secara adil oleh Raka, Siska, dan Bima tanpa bergantung penuh pada RNG ekstrem.

---

### `[F-007]` Inkonsistensi Nilai Perk Siska, Reachability Ending Day 10, & Syarat Waktu Ending
- **Fingerprint:** `gameplay|siska-perk-and-ending-shadow|GameState.gd:2328`
- **Kategori:** Narrative / Gameplay
- **Lokasi:** Global Character Perks & Ending Triggers
- **File terkait:** `godot_project/scripts/GameState.gd`, `godot_project/scripts/MainRoom404.gd`
- **Node/function:** `CHARACTER_PROFILES["siska"]`, `check_pending_victory_on_sleep()`, `advance_to_next_morning()`
- **Status:** `Resolved` *(Cycle #1)*
- **Resolution Note (2026-12-20):** Deskripsi perk Siska di `GameState.gd` & `MainRoom404.gd` disinkronkan (`s.d. +85 HP & Air +22 Waras`); blok pembanding mati `if stage >= max_stages` di `check_pending_victory_on_sleep()` dihapus sehingga Day 10 clear di Ch.1–5 mengeksekusi `end_k` (`tunnel` Ch.3, `helicopter` Ch.4, `hazmat` Ch.5, `day30` Ch.1–2) sekaligus membuka `"day30"` di Galeri. Seluruh 5 chapter lulus headless test.
- **Prioritas:** Medium (`P2`)
- **Deskripsi:**
  1. Profil Siska menulis `P3K +80 HP & Air +18 Waras` (`L294`), yang hanya cocok dengan fungsi legacy `*_from_shelf` (`L2200, L2223`), sedangkan interaksi aktif `ShelfCloseupScene` memakai `*_interactive` yang memberi `+85/+75 HP` dan `+22/+15 Waras`.
  2. `check_pending_victory_on_sleep()` (`GameState.gd:2328`) langsung memicu Ending `"day30"` saat `stage >= max_stages` lebih dulu sebelum `advance_to_next_morning()` (`MainRoom404.gd:4864–4868`), sehingga logika `end_k` berbasis chapter di `advance_to_next_morning()` (`L4727`: Ch.3 -> `tunnel`, Ch.4 -> `helicopter`, Ch.5 -> `hazmat`) tidak pernah tereksekusi (*dead branch*).
  3. Ending Helikopter mensyaratkan `stage >= 5` (`L2282`), sedangkan Ending Hazmat (`L2278`) dan Tunnel (`L4147`) dapat dicapai lebih awal di Day 1–3 bahkan di luar chapter bertemanya.
- **Bukti:** Baris `294, 2104, 2124, 2278–2288, 2328–2343, 4727` di `GameState.gd` serta `4864–4868` di `MainRoom404.gd`.
- **Dampak:** Deskripsi karakter tidak akurat 100% terhadap gameplay aktual; pemetaan akhir Day 10 di Ch.3–5 selalu masuk ke slot `"day30"` alih-alih membuka/mengaitkan ending khas chapter sebagaimana disiratkan di `LocaleData.gd:70` & `GameState.gd:4727`.
- **Rekomendasi:**
  1. Selaraskan angka deskripsi Siska dengan nilai real `*_interactive` (`+85 HP` / `+22 Waras` optimal).
  2. Putuskan secara eksplisit apakah bertahan 10 hari di Ch.3/4/5 tetap dihitung sebagai Ending 4 (`day30`) atau memicu `end_k` di `L4727`, lalu hapus cabang yang terbayangi agar konsisten dengan label tab Galeri Ending.
- **Kompleksitas:** Small
- **Estimasi risiko:** Rendah
- **Acceptance criteria:**
  1. Angka bonus di layar pilih karakter cocok dengan efek aktual di `ShelfCloseupScene`.
  2. Tidak ada percabangan ending kemenangan yang mati/terbayangi di alur tidur Day 10.

---

### `[F-008]` Akumulasi Node, Script, & JSON Legacy V1 yang Tidak Terpakai (*Dead Code Bloat*)
- **Fingerprint:** `tech|legacy-v1-dead-nodes-json|GameState.gd:876`
- **Kategori:** Technical (Architecture & Cleanup)
- **Lokasi:** Global Project (`MainRoom404.tscn`, `MainRoom404.gd`, `GameState.gd`, `data/story_data.json`)
- **File terkait:** `godot_project/data/story_data.json`, `godot_project/scenes/MainRoom404.tscn`, `godot_project/scripts/GameState.gd`, `godot_project/scripts/MainRoom404.gd`
- **Node/function:** `CraftingModal`, `GameConsoleModal`, `NativeOgvPlayer`, `story_data.json`, fungsi V1 di `GameState.gd`
- **Status:** `Resolved` *(Cycle #1)*
- **Resolution Note (2026-12-20):** Node UI legacy dihapus dari `MainRoom404.tscn` (`-348` baris), referensi di `MainRoom404.gd` & fungsi dead V1 di `GameState.gd` dibersihkan, `story_data.json` dihapus. Lolos `--headless --quit` dan headless regression (`passed=42, failed=0`).
- **Prioritas:** Medium (`P2`)
- **Deskripsi:** Proyek V2 mengganti sejumlah modal V1 dengan scene interaktif prosedural (`CraftAssemblyScene`, `HandheldConsoleScene`, `WindowViewScene`, `StartRoomExploration`) serta mengganti JSON eksternal menjadi tabel terstruktur di `GameState.gd`. Namun seluruh UI lama di `MainRoom404.tscn` (total 318 node / 132 KB), `story_data.json` (tetap diparse tiap boot di `GameState.gd:703`), dan fungsi-fungsi V1 masih tertinggal di codebase—termasuk fungsi mati `perform_corridor_loot` (`L3020–3042`) yang masih berisi teks `"Lantai 4"` / `"Kamar 404"`.
- **Bukti:** Hasil audit skrip mengonfirmasi 0 pemanggilan aktif terhadap 5 fungsi publik `GameState.gd` + `load_story_json()`, dan 4 modal/elemen `.tscn` selalu disembunyikan atau di-override oleh `_init_interactive_scenes()`.
- **Dampak:** Menambah beban pemeliharaan kode, memicu false-positive saat pencarian string, dan menghabiskan waktu inisialisasi node/JSON sia-sia di `_ready()`.
- **Rekomendasi:** Bersihkan node modal/player yang sepenuhnya digantikan, hapus `story_data.json` (beserta `load_story_json()`), dan rapikan fungsi legacy di `GameState.gd` dan `MainRoom404.gd` setelah verifikasi akhir.
- **Kompleksitas:** Medium
- **Estimasi risiko:** Sedang (pastikan tidak ada `@onready` reference tersisa di `MainRoom404.gd` saat node `.tscn` dihapus)
- **Acceptance criteria:**
  1. Scene `MainRoom404.tscn` bebas node UI V1 yatim dan script lolos headless check (`--quit` exit `0`) tanpa null-ref warning.

---

### `[F-009]` Restart (`MAIN LAGI`) di Chapter 2–5 Melewati Kartu Pengantar Chapter & SFX Khas Chapter
- **Fingerprint:** `ux|restart-skips-chapter-intro|MainRoom404.gd:4965`
- **Kategori:** UI/UX / Narrative
- **Lokasi:** Chapter 2, 3, 4, 5 (Victory / Game Over -> Play Again)
- **File terkait:** `godot_project/scripts/MainRoom404.gd`
- **Node/function:** `_launch_chapter_intro_and_start()`, `_on_btn_end_restart_pressed()` (`MainRoom404.gd`)
- **Status:** `Resolved` *(Cycle #1)*
- **Resolution Note (2026-12-20):** Helper `_launch_chapter_intro_and_start()` diekstrak dan dipanggil baik pada fresh start maupun `_on_btn_end_restart_pressed()` untuk Chapter 2–5 tanpa mengganggu video opening Chapter 1.
- **Prioritas:** Medium (`P2`)
- **Deskripsi:** Ketika memulai Chapter 2–5 dari layar persiapan karakter (`_on_btn_confirm_start_video_pressed`), game menampilkan tirai transisi berisikan judul chapter, lokasi, hook naratif, dan memutar SFX khas (`keycard_beep` / `steam_hiss` / `thunder_distant`). Sebaliknya, menekan `MAIN LAGI / PLAY AGAIN` dari layar Victory/Game Over langsung memanggil `_start_gameplay_room(true, ...)` sehingga hanya memunculkan `"☀️ Day 1"` generik tanpa kartu pengantar dan SFX pembuka chapter.
- **Bukti:** `MainRoom404.gd:4965–4970` tidak menjalankan logika kartu pengantar chapter seperti pada `MainRoom404.gd:2683–2698`.
- **Dampak:** Mengurangi nuansa sinematik transisi saat mencoba ulang Chapter 2–5.
- **Rekomendasi:** Ekstrak helper `_launch_chapter_intro_and_start()` dari `L2660–2698` dan panggil di kedua jalur (Fresh Start Ch.2–5 maupun Restart Ch.2–5).
- **Kompleksitas:** Small
- **Estimasi risiko:** Rendah
- **Acceptance criteria:**
  1. Menekan `MAIN LAGI` di Chapter 2–5 menampilkan kartu pengantar chapter dan SFX pengiring yang identik dengan start baru.

---

### `[F-010]` Ketergantungan `LocaleData.gd` pada Penggantian String Runtime & Konsistensi Font Sub-Scene
- **Fingerprint:** `ux|localedata-runtime-adapt-and-fonts|LocaleData.gd:95`
- **Kategori:** UI/UX / Localization
- **Lokasi:** Global UI & `WindowViewScene` / `SplashScreenScene`
- **File terkait:** `godot_project/scripts/LocaleData.gd`, `godot_project/scripts/interactive/WindowViewScene.gd`, `godot_project/scripts/interactive/SplashScreenScene.gd`
- **Node/function:** `LocaleData.UI`, `GameState.T()`, `adapt_text_for_chapter_lang()`, `WindowViewScene._draw()`, `SplashScreenScene._draw()`
- **Status:** `Resolved` *(Cycle #1)*
- **Resolution Note (2026-12-20):** Key lokasi di `LocaleData.gd` diganti token dinamis `{home_up}`, `{home}`, `{door}`, `{loc_up}` yang di-expand di `GameState.T()`; teks kanvas `WindowViewScene` dan `SplashScreenScene` diberi `draw_string_outline` gelap untuk kontras. Terverifikasi headless untuk Ch.4 ID/EN.
- **Prioritas:** Medium (`P2`)
- **Deskripsi:**
  1. `LocaleData.gd` masih menyimpan string UI bernuansa Chapter 1 (`"KAMAR 404"`, `"LANTAI 4"`, `"PINTU 404"`) yang bergantung penuh pada fungsi `adapt_text_for_chapter()` saat dirender—apabila suatu panggilan UI lupa memanggil `adapt_text_for_chapter()`, teks Ch.1 bocor ke Ch.2–5.
  2. `WindowViewScene.gd` dan `SplashScreenScene.gd` menggambar string langsung dengan `ThemeDB.fallback_font` tanpa `outline` atau kustomisasi ukuran/kontras sebagaimana diterapkan pada label HUD utama atau scene interaktif lainnya (`CustomFont:False`).
- **Bukti:** `LocaleData.gd:43, 77, 95, 106, 130, 134, 156, 171, 205, 223, 234, 258, 262, 284`; `WindowViewScene.gd:362–365`; output audit script `CustomFont:False`.
- **Dampak:** Risiko kebocoran istilah 404 jika ada update UI di masa depan; keterbacaan teks instruksi teropong di `WindowViewScene` bisa menurun pada latar terang/hujan.
- **Rekomendasi:** Pertahankan `adapt_text_for_chapter()` sebagai jaring pengaman, namun ubah key di `LocaleData.gd` untuk label lokasi menjadi template eksplisit berbasis slot/chapter; tambahkan `draw_string_outline` tipis pada teks kanvas `WindowViewScene` dan `SplashScreenScene`.
- **Kompleksitas:** Small
- **Estimasi risiko:** Rendah
- **Acceptance criteria:**
  1. Tidak ada label UI Chapter 2–5 yang berpotensi menampilkan `"404"` tanpa niat judul game.
  2. Teks instruksi di `WindowViewScene` memiliki outline kontras di seluruh latar chapter.

---

### `[F-011]` Konfigurasi `export_presets.cfg` Belum Siap Distribusi Produksi
- **Fingerprint:** `tech|export-presets-unconfigured|export_presets.cfg:1`
- **Kategori:** Technical (Build & Release)
- **Lokasi:** Global Release Build (`Windows Desktop`)
- **File terkait:** `godot_project/export_presets.cfg`
- **Node/function:** `[preset.0]` & `[preset.0.options]`, `_load_svg_safe()`
- **Status:** `In Progress` *(Preset & loader `.pck`-safe selesai; build `.exe` terblokir ketiadaan template ekspor Godot 4.8.stable)*
- **Resolution Note (2026-12-20):** `export_presets.cfg` diperbarui (`export_path="build/ROOM404.exe"`, `icon.svg`, metadata v2.0.0, `embed_pck=true`, `exclude_filter="*.mp4,*.py,*.md,*.tmp,AUDIT/*"`) dan `_load_svg_safe()` memprioritaskan `ResourceLoader.exists`. Eksekusi `--export-release` belum dapat dilakukan karena `%APPDATA%\Godot\export_templates\4.8.stable\windows_release_x86_64.exe` tidak terpasang di sistem (`Test-Path == False`).
- **Prioritas:** Medium (`P2`)
- **Deskripsi:** Preset ekspor `"Windows Desktop"` masih kosong di metadata distribusi (`export_path=""`, `application/icon=""`, `application/company_name=""`, `application/product_name=""`), `embed_pck=false`, dan `export_filter="all_resources"`.
- **Bukti:** `godot_project/export_presets.cfg:1–74`.
- **Dampak:** Hasil build executable tidak memiliki ikon aplikasi kustom, metadata EXE kosong, membutuhkan `.pck` terpisah, dan menyertakan file non-produksi yang tidak diperlukan.
- **Rekomendasi:** Isi `application/product_name="ROOM 404"`, `company_name`, `application/icon`, atur `embed_pck=true` untuk distribusi 1 file `.exe` yang rapi, serta ganti `export_filter` agar file yatim (seperti `.mp4` lama) tidak ikut terpaketkan.
- **Kompleksitas:** Small
- **Estimasi risiko:** Rendah
- **Acceptance criteria:**
  1. Build Windows `.exe` via Godot CLI menghasilkan executable mandiri ber-ikon dengan ukuran paket minimal dan lolos uji jalan manual.

---

### `[F-012]` Tidak Ada Menu Pause / Pengaturan Cepat Saat Gameplay Berlangsung (`ESC` Tidak Membuka Options)
- **Fingerprint:** `opp|in-game-esc-pause-options|MainRoom404.gd:2208`
- **Kategori:** UI/UX
- **Lokasi:** Global Gameplay (`_unhandled_input`)
- **File terkait:** `godot_project/scripts/MainRoom404.gd`
- **Node/function:** `_unhandled_input(event)`, `_process(delta)`, `_is_any_modal_open()` (`MainRoom404.gd`)
- **Status:** `Resolved` *(Cycle #1)*
- **Resolution Note (2026-12-20):** `ESC` di ruangan utama membuka/menutup `OptionsModal` + `OptionsBackdrop`, memperluas `_is_any_modal_open()`, serta menghentikan sementara `scavenge_time_left`, `encounter_time_left`, dan `explore_time_left` selama modal terbuka. Lulus headless `_unhandled_input` ESC test.
- **Prioritas:** Low (`P3`)
- **Deskripsi:** Tombol `ESC` saat ini hanya menutup modal yang sedang terbuka. Bila pemain berada di ruangan utama dan ingin mengubah volume BGM/SFX, toggle Fullscreen, atau ganti bahasa ID/EN, pemain harus menekan ikon Rumah (keluar ke Main Menu -> masuk Options -> Continue).
- **Bukti:** `MainRoom404.gd:2208–2248` langsung `return` setelah mengecek modal yang terbuka, tanpa cabang pembuka `options_modal` ketika `_is_any_modal_open()` bernilai `false`.
- **Dampak:** Mempercepat akses pengaturan dan memberi kenyamanan kontrol pause standar game PC tanpa membuat modal baru (cukup pakai ulang `OptionsModal` + `OptionsBackdrop` yang sudah ada).
- **Rekomendasi:** Saat tidak ada modal terbuka di gameplay utama (bukan title, video, atau scavenge), menekan `ESC` membuka `options_backdrop` + `options_modal`.
- **Kompleksitas:** Small
- **Estimasi risiko:** Rendah
- **Acceptance criteria:**
  1. Menekan `ESC` di ruangan utama membuka dan menutup `OptionsModal` tanpa memengaruhi state hari atau AP.

---

### `[F-013]` Kesinambungan Lintas Chapter (*Campaign Carry-Over* Ringan) & Narasi Transisi Antar Chapter
- **Fingerprint:** `opp|campaign-carryover-continuity|GameState.gd:968`
- **Kategori:** Gameplay / Narrative
- **Lokasi:** Cross-Chapter Progression (Ch.1 -> Ch.5)
- **File terkait:** `godot_project/scripts/GameState.gd`, `godot_project/scripts/interactive/ChapterSelectScene.gd`
- **Node/function:** `trigger_victory_state()`, `start_new_game()`, `_build_stage_morning_diary()`, `save_meta_data()`
- **Status:** `Resolved` *(Cycle #1)*
- **Resolution Note (2026-12-20):** `chapter_best_endings` disimpan ke meta; tamat Ch.1–4 sah memberi bonus carry-over ringan (termasuk `+1 Sup & +1 Part Radio` dari Ch.1 + catatan epilog rute di diary Hari 1 yang mendukung toggle `ID <-> EN`), dan terisolasi dari Mode Demo. Lulus headless test.
- **Prioritas:** Low (`P3`)
- **Deskripsi:** Saat pemain menamatkan Chapter `N` lalu memulai Chapter `N+1`, permainan dimulai dari awal dengan stok standar tanpa bonus pengakuan atas keberhasilan chapter sebelumnya (kecuali badge selesai). Demikian juga 5 ilustrasi Ending masih memakai 5 SVG dasar yang sama untuk semua chapter (hanya dibedakan overlay sudut dari `ChapterSectorOverlay`).
- **Bukti:** `GameState.gd:968–972`, `1218–1379`; `assets/endings/` berjumlah 5 file SVG.
- **Dampak:** Memberikan insentif nyata untuk memainkan Campaign Ch.1 -> Ch.5 secara berurutan (misal: "+1 Perkakas/Air Warisan" bila chapter sebelumnya tamat tanpa mode demo, atau teks penutup epilog penghubung yang merujuk ending sebelumnya).
- **Rekomendasi:** Simpan `last_clear_bonus` ringan di `completed_chapters` (misal +1 Toolkit atau +1 Sup/Air awal di Chapter berikutnya jika chapter sebelumnya ditamatkan sah) agar terasa kesinambungan perjalanan penyintas.
- **Kompleksitas:** Small–Medium
- **Estimasi risiko:** Rendah
- **Acceptance criteria:**
  1. Pemain yang menamatkan Ch.1–4 sah mendapat bonus logistik pembuka ringan dan catatan epilog pembuka di chapter berikutnya; Mode Demo tetap adil tanpa eksploitasi.

---

### `[F-014]` Keseimbangan Nilai Mekanis Properti Unik Chapter 2–5 (`btn_click_chapter_prop`)
- **Fingerprint:** `opp|chapter-prop-mechanical-parity|MainRoom404.gd:1714`
- **Kategori:** Gameplay
- **Lokasi:** Chapter 2 (CCTV Lobi) & Chapter 4 (Menara Radio Atap) vs Chapter 3 & 5
- **File terkait:** `godot_project/scripts/MainRoom404.gd`
- **Node/function:** `_on_btn_click_chapter_prop_pressed()`, `_update_radio_tuner_readout()`, `search_explore_spot()`, `send_radio_evac_signal()`
- **Status:** `Resolved` *(Cycle #1)*
- **Resolution Note (2026-12-20):** Ch.2 CCTV menyetel `cctv_scouted_today = true` (`ambush_prob *= 0.65`, reduksi ambush `-35%`); Ch.4 Menara Radar menyetel `radar_calibrated_today = true` (kunci tuner Radio `2x` lebih lebar `<= 1.35` & bonus Waras Radio `+25% -> +35%`). Kedua flag masuk save/load dan tooltip dinamis. Lulus headless test.
- **Prioritas:** Low (`P3`)
- **Deskripsi:** Interaksi properti unik Ch.3 (Boiler) dan Ch.5 (Bio-Sensor) memberikan `+4%`/`+5% Barikade` + `+2% Sanity` 1x/hari, serta Ch.4 memberi `+3% Sanity` + status radar. Sementara itu Ch.2 (CCTV Lobi) hanya memberi `+2% Sanity` + teks ancaman statis berdasarkan barikade saat ini.
- **Bukti:** `MainRoom404.gd:1722–1755`.
- **Dampak:** Jika Monitor CCTV Ch.2 memberi *free intel* nyata (misalnya mengintip/menurunkan probabilitas ambush eksplorasi hari itu sebesar -5% atau membocorkan tipe pengetuk malam secara dini), keempat properti unik Ch.2–5 akan sama-sama bermakna secara taktis.
- **Rekomendasi:** Tambahkan efek pasif taktis ringan harian pada CCTV Ch.2 (misal flag `cctv_scouted_today` yang menurunkan `ambush_prob` sedikit saat keluar lobi hari itu).
- **Kompleksitas:** Small
- **Estimasi risiko:** Rendah
- **Acceptance criteria:**
  1. Setiap properti unik Ch.2–5 memberikan manfaat taktis harian yang unik selain teks narasi.

---

### `[F-015]` UI Boundary Overflow & Clipping Lintas Halaman (`SpeechBubble`, `ToastBanner`, `DayBadge`, `Notebook`, `GalleryTabs`, `DoorTitle`, `EndSummaryText`, & Header Ch.5)
- **Fingerprint:** `ux|ui-boundary-overflow-clipping|MainRoom404.tscn:299`
- **Kategori:** UI/UX
- **Lokasi:** Global UI & Chapter 1–5 (`ID` & `EN`)
- **File terkait:** `godot_project/scenes/MainRoom404.tscn`, `godot_project/scripts/MainRoom404.gd`, `godot_project/scripts/interactive/CraftAssemblyScene.gd`, `godot_project/scripts/interactive/ShelfCloseupScene.gd`
- **Node/function:** `SpeechBubble/SpeechLabel`, `ToastBanner/ToastLabel`, `TopHUD/DayBadge/DayBigLabel`, `TopHUD/DayBadge/TimePhaseLabel`, `NotebookModal/BookGraphic/BottomIconsLabel`, `EndingsGalleryModal/GalleryCard/BtnGalTab1..5`, `DoorActionModal/DoorCard/DoorTitle`, `EndGameModal/EndCard/EndSummaryText`, `CraftAssemblyScene.title_lbl`, `ShelfCloseupScene.title_lbl`
- **Status:** `Resolved` *(Cycle #2)*
- **Resolution Note (2026-12-20):** `SpeechBubble` dan `ToastBanner` kini menghitung ukuran dinamis berdasarkan tinggi wrap font dengan clamp viewport + durasi adaptif (`MainRoom404.gd`); `DayBadge` diperlebar ke `248 px` (`1018..1266`); `DoorTitle` ke `740 px`; `BtnGalTab1..5` ke `184 px` (`fs=14`); `EndSummaryText` ke `160 px` (`408..568`); `PageBodyText` dinamis `310 px` pada Page 0–1; billboard `SignpostContainer` diperlebar (`300 px`); dan judul sub-scene `CraftAssemblyScene` (`640 px`) & `ShelfCloseupScene` (`620 px`) diperluas. Hasil headless `audit_all_ui_overflow.gd` (Ch.1–5, ID/EN): **`TOTAL_UI_OVERFLOW_FINDINGS=0`**.
- **Prioritas:** High (`P1`)
- **Deskripsi:** Sejumlah container teks berukuran tetap (*fixed size*) tidak membesar maupun membungkus teks (*autowrap*), atau tingginya lebih kecil dari teks aktual sehingga tulisan keluar meluber (*offside*) dari batas panel maupun terpotong ellipsis. Masalah pada `SpeechBubble` dan `ToastBanner` juga teramplifikasi setelah laporan taktis `F-014` memperpanjang kalimat umpan balik.
- **Bukti (Pengukuran Font Godot `ThemeDB.fallback_font` + Screenshot Pemain):**
  1. `SpeechBubble` (`MainRoom404.tscn:299–326`): `Panel` tetap `290x100 px`, `SpeechLabel` (ruang dalam `270x84 px`) membungkus laporan CCTV Ch.2 (`155` kar) & Radar Ch.4 (`146` kar) ke **`100 px > 84 px`**, meluber keluar batas atas & bawah (terbukti di screenshot pemain).
  2. `ToastBanner` (`MainRoom404.tscn:2958–2977`): `Panel` tetap `700x50 px`, `ToastLabel` ber-`autowrap_mode = 0`. Tip AP harian mencapai **`851 px` (ID) / `767 px` (EN)**, laporan CCTV Ch.2 **`1235 px` (ID) / `1154 px` (EN)**, laporan Menara Ch.4 **`1244 px` (ID) / `1020 px` (EN)** > `700 px` (terbukti di 2 screenshot pemain).
  3. `TopHUD/DayBadge` (`196x94 px`, label `184 px`): `DayBigLabel` (`fs=22`) butuh **`194 px`** pada `"☀️ CH3 • DAY 1/10"` dan **`207 px`** pada `"☀️ CH1..5 • DAY 10/10"` > `184 px` (terbukti di screenshot pemain); `TimePhaseLabel` (`fs=12`) butuh **`186 px`** > `184 px`.
  4. `NotebookModal/BookGraphic`: `BottomIconsLabel` (`430x34 px`) membutuhkan **`440 px > 430 px`** di semua chapter; `PageBodyText` Tab 1 berukuran `420x226 px` dengan konten **`368 px`**.
  5. `EndingsGalleryModal`: `BtnGalTab3` (`176x42 px`, efektif `160 px`) membutuhkan **`177 px`** untuk `"🔒 3. Terowongan (Ch.3)"`.
  6. `DoorActionModal/DoorCard/DoorTitle` (`440x36 px`, `fs=21`): Ch.5 `"ZONA KARANTINA MILITER — SEKTOR AKHIR"` butuh **`448 px > 440 px`**.
  7. `EndGameModal/EndCard/EndSummaryText` (`890x108 px`): ringkasan Ch.1–5 mencapai **`161 px > 108 px`**.
  8. Sub-scene Ch.5 Inggris: `CraftAssemblyScene` title **`570 px > 560 px`**, `ShelfCloseupScene` title **`526 px > 510 px`**.
- **Dampak:** Teks meluber keluar kotak/kartu di HUD utama, toast, gelembung bicara karakter, serta terpotong pada modal lintas chapter.
- **Rekomendasi:** Jadikan `SpeechBubble` & `ToastBanner` dinamis (`PanelContainer`/resize otomatis berdasar tinggi wrap dengan batas max-width layar); perlebar `DayBadge` menjadi `>= 232 px` (atau kecilkan font `22 -> 18` & `12 -> 11`); tambah lebar `DoorTitle` (`620 px`), perkecil/wrap `BottomIconsLabel` (`fs=12`), rapikan label tab Galeri (`fs=13`), perluas tinggi `EndSummaryText` (`134 px`), dan kecilkan ukuran font judul `CraftAssembly`/`ShelfCloseup` bila panjang > 38 kar.
- **Kompleksitas:** Medium
- **Estimasi risiko:** Rendah
- **Acceptance criteria:**
  1. Audit pengukuran font headless di Ch.1–5 (ID & EN) menghasilkan **0 temuan overflow** pada seluruh label/tombol yang diaudit.
  2. `SpeechBubble`, `ToastBanner`, dan `DayBadge` tampil pas di dalam border pada gameplay GUI.

---

### `[F-016]` Inkonsistensi Diksi & Istilah Teknis Developer di UI Pemain (`"POV Matikan Lampu"`, Typo `"instansi pertahanan"`, `"Ambush"`, `"Event"`, `"Carry-Over"`)
- **Fingerprint:** `ux|diction-dev-jargon-typo|MainRoom404.gd:1676`
- **Kategori:** Narrative / UI/UX / Localization
- **Lokasi:** Global Tooltip, Diary Harian, HUD, & Menu Persiapan (Chapter 1–5, ID & EN)
- **File terkait:** `godot_project/scripts/MainRoom404.gd`, `godot_project/scripts/GameState.gd`, `godot_project/scripts/LocaleData.gd`, `godot_project/scripts/interactive/SleepPOVScene.gd`, `godot_project/scripts/interactive/ChapterSelectScene.gd`
- **Node/function:** `_setup_room_tooltips()` (`MainRoom404.gd`), `_on_btn_click_chapter_prop_pressed()`, `GameState.gd`, `LocaleData.gd`, `SleepPOVScene.gd`, `ShelfCloseupScene.gd`
- **Status:** `Resolved` *(Cycle #2)*
- **Resolution Note (2026-12-20):** Menghapus jargon `"POV Matikan Lampu"` / `"Lamp-Off POV"` menjadi `"(Akses Sakelar Lampu)"` / `"(Rest & Light Switch)"`; memperbaiki typo `"instansi pertahanan"` -> `"instalasi pertahanan"` (`GameState.gd`); mengganti istilah campur-kode mode ID ke padanan alami (`Risiko Sergapan`, `Bonus Lintas Chapter`, `Gangguan`, `Risiko Luka`, `Persediaan`, `Kebisingan Jelajah`, `Pengatur`, `Nyawa`). Scan `audit_f016_terms.py`: **0 sisa istilah campur-kode/jargon**.
- **Prioritas:** Medium (`P2`)
- **Deskripsi:** Sejumlah teks antarmuka pemain memakai jargon teknis pengembangan game/kamera atau campur-kode Inggris yang merusak imersi, serta terdapat satu salah ketik kosakata pada narasi Bahasa Indonesia Chapter 5.
- **Bukti Eksak:**
  1. Tooltip kasur/tenda/velbed (`MainRoom404.gd:1676`, terlihat di screenshot pemain): `"Pilih Istirahat Lelap atau Berjaga Semalaman (POV Matikan Lampu)"` / `"(Lamp-Off POV)"` — istilah produksi `"POV"` tidak relevan untuk pemain.
  2. Salah kata pada narasi Day 7 Chapter 5 (`GameState.gd:1626`): `"Seluruh instansi pertahanan wajib berada di kondisi terbaik!"` — seharusnya `"instalasi pertahanan"`.
  3. Istilah campur-kode/gamey pada mode Bahasa Indonesia: `"Ambush Jelajah -35%"` (`MainRoom404.gd:1702, 1727`), `"Campaign Carry-Over"` (`GameState.gd:1471–1496`), `"Event Kamar"` / `"Event belum diselesaikan"` (`MainRoom404.gd:1674, 1684, 2881`; `SleepPOVScene.gd:196`), `"Damage Bahaya"` (`GameState.gd:315`; `MainRoom404.gd:1441`), dan `"loot lebih langka"` (`MainRoom404.gd:3102`).
- **Dampak:** Mengurangi imersi cerita survival, membingungkan pemain awam yang membaca istilah `"POV"` / `"Ambush"` / `"Carry-Over"`, serta menimbulkan kesan kurang rapi pada naskah Bahasa Indonesia.
- **Rekomendasi:** Hapus penyebutan `(POV ...)` dan ganti dengan konteks fungsi nyata (mis. `(Akses Istirahat & Sakelar Lampu)` / `(Rest & Light Switch)`), perbaiki `"instansi"` -> `"instalasi"`, serta ubah istilah teknis mode ID menjadi bahasa Indonesia alami (`Risiko Sergapan`, `Bonus Lintas Chapter`, `Gangguan` / `Kejadian`, `Risiko Luka`, `Pasokan`).
- **Kompleksitas:** Small
- **Estimasi risiko:** Rendah
- **Acceptance criteria:**
  1. Tidak ada lagi kata `"POV"`, typo `"instansi"`, maupun campur-kode `"Ambush"` / `"Campaign Carry-Over"` / `"Damage"` / `"Event"` pada teks Bahasa Indonesia yang tampil ke pemain.

---

### `[F-017]` State `chapter_prop_check_day` Tidak Disimpan ke Save JSON & Tidak Di-Reset Saat Game Baru/Restart
- **Fingerprint:** `tech|chapter-prop-day-state-desync|MainRoom404.gd:319`
- **Kategori:** Technical / Gameplay
- **Lokasi:** Chapter 2 (CCTV), Chapter 3 (Boiler), Chapter 4 (Menara Atap), Chapter 5 (Bio-Sensor)
- **File terkait:** `godot_project/scripts/MainRoom404.gd`, `godot_project/scripts/GameState.gd`
- **Node/function:** `GameState.chapter_prop_used_today`, `_on_btn_click_chapter_prop_pressed()`, `save_game()`, `load_game()`, `start_new_game()`, `advance_to_next_morning()`
- **Status:** `Resolved` *(Cycle #2)*
- **Resolution Note (2026-12-20):** Pelacakan dipindahkan ke `GameState.chapter_prop_used_today: bool` (disimpan/dimuat JSON dengan default aman `false` untuk save lama, dan di-reset di `start_new_game()` serta `advance_to_next_morning()`), menggantikan variabel lokal `chapter_prop_check_day` di `MainRoom404.gd`. Seluruh **10 skenario uji** lulus di `verify_room404_audit.gd` (`54/54` passed).
- **Prioritas:** High (`P1`)
- **Deskripsi:** Pembatas bonus harian properti unik Chapter 2–5 (`+4%` Barikade Boiler, `+5%` Segel Bio-Sensor, `+2–3%` Sanity harian) dilacak di variabel lokal `MainRoom404.gd` (`chapter_prop_check_day`) alih-alih di `GameState`. Akibatnya ada 2 bug berlawanan: (a) Restart/New Game di Hari 1 setelah memakai properti di run sebelumnya tetap melihat `chapter_prop_check_day == 1 == GameState.day`, sehingga bonus Hari 1 hilang; (b) Save lalu Restart App & Continue me-reset variabel ke `0`, sehingga pemain bisa memanen bonus barikade/segel/sanity berulang kali per reload.
- **Bukti:** `MainRoom404.gd:319, 1722, 1754`; variabel `chapter_prop_check_day` tidak muncul di `GameState.gd` (`save_game()`, `load_game()`, `start_new_game()`).
- **Dampak:** Celah eksploitasi barikade/segel/sanity tak terbatas lewat save-reload pada Ch.2–5 sekaligus hilangnya bonus Hari ke-1 saat berpindah/mengulang chapter dalam 1 sesi.
- **Rekomendasi:** Pindahkan pelacakan ke `GameState.gd` (`var chapter_prop_used_today: bool = false`), simpan & muat di `save_game()`/`load_game()`, dan reset di `start_new_game()` serta `advance_to_next_morning()`.
- **Kompleksitas:** Small
- **Estimasi risiko:** Rendah
- **Acceptance criteria:**
  1. Bonus properti Ch.2–5 tidak dapat dipanen ulang setelah save/load di hari yang sama.
  2. Memulai game baru atau restart selalu mengizinkan klaim bonus properti di Hari ke-1.

---

### `[F-018]` Zero-Sized Interactive `Control` Roots (`0x0`), Keyboard Focus Steal, & Kebocoran Klik ke Hotspot Ruangan (`WindowViewScene`, `CraftAssemblyScene`, `HandheldConsoleScene`, dkk.)
- **Fingerprint:** `input|zero-size-control-hotspot-leak|scripts/interactive/*.gd`
- **Kategori:** Technical / Gameplay / UI/UX
- **Lokasi:** Seluruh 14 Scene/Overlay Interaktif (`WindowViewScene`, `CraftAssemblyScene`, `HandheldConsoleScene`, `BarricadeHammerScene`, `ShelfCloseupScene`, `SleepPOVScene`, `CorridorWalkChaseScene`, `RoomEventActionScene`, `ChapterSelectScene`, `SplashScreenScene`, `ChapterBackdropOverlay`, `RoomLampOverlay`, `TitleMenuBackdrop`, `ChapterSectorOverlay`) & `MainRoom404.gd` (`RoomInteractiveHotspots`)
- **File terkait:** `godot_project/scripts/interactive/*.gd`, `godot_project/scripts/MainRoom404.gd`
- **Node/function:** `_ready()`, `_gui_input()`, `_sync_viewport_bounds()`, `_setup_hotspot_hover_effects()`, seluruh 15 handler `_on_btn_click_*_pressed()`
- **Status:** `Resolved` *(Cycle #2 Hotfix)*
- **Resolution Note (2026-12-20):** Mengembalikan eksplisit `size` (`1280x720` dengan `PRESET_TOP_LEFT` untuk overlay di `CanvasLayer`/`Node2D`, `900x420` + sync resize/visibility untuk `WindowViewScene`, serta sync parent untuk `ChapterSectorOverlay`); menetapkan `focus_mode = FOCUS_NONE` pada tombol `HandheldConsoleScene`, `CraftAssemblyScene`, `BarricadeHammerScene`, & `RoomInteractiveHotspots`; menambah dukungan D-Pad tahan & klik LCD untuk `dodge_404`/`snake_404`; serta menambahkan guard `if _is_any_modal_open() or scavenge_active: return` pada seluruh 15 handler `_on_btn_click_*_pressed()`. Diverifikasi via simulasi input viewport `verify_room404_audit.gd` (`77/77` passed, termasuk uji zoom teropong `WindowViewScene`, drag-and-drop `CraftAssemblyScene` & `BarricadeHammerScene`, tembak/gerak/anti-bocor `HandheldConsoleScene`, dan uji blokir hotspot).
- **Prioritas:** Critical (`P0`)
- **Deskripsi:** Penghapusan baris `size = Vector2(...)` pasca commit `97063cc` yang hanya menyisakan `set_anchors_preset(PRESET_FULL_RECT)` menyebabkan seluruh 13+ node `Control` yang menempel pada `CanvasLayer`/`Node2D` atau parent tersembunyi memiliki `size = Vector2(0.0, 0.0)` saat runtime. Akibatnya `_gui_input()` pada `WindowViewScene` (Teropong), `CraftAssemblyScene` (Drag & Drop Meja Rakit), `BarricadeHammerScene`, dan `HandheldConsoleScene` tidak menerima event mouse sama sekali, serta `mouse_filter = MOUSE_FILTER_STOP` hanya memblokir area `0x0` piksel sehingga klik di dalam layar konsol/overlay tembus ke `RoomInteractiveHotspots` (mis. `BtnClickWindow`) di belakangnya. Selain itu, tombol dengan `focus_mode = FOCUS_ALL` mencuri tombol panah/Spasi sebelum `_unhandled_input()` konsol.
- **Bukti Eksak:** Pengukuran runtime `probe_sizes.gd` sebelumnya melaporkan `size=(0.0, 0.0)` dan `global_rect` `S: (0.0, 0.0)` pada seluruh 13 node interaktif; `MainRoom404.gd:3312–4365` belum memiliki guard `_is_any_modal_open()` pada `_on_btn_click_*_pressed()`.
- **Dampak:** Fitur teropong jendela mati total, seluruh perakitan drag-and-drop Meja Rakit & Papan Barikade macet, game LCD konsol ROOM-BOY 404 tidak merespons klik/keyboard penuh, dan klik saat bermain konsol membuka modal Jendela secara bocor.
- **Rekomendasi:** Tetapkan `PRESET_TOP_LEFT` + eksplisit `size = Vector2(1280, 720)` (atau ukuran parent `900x420` pada `WindowViewScene`), pakai `FOCUS_NONE` pada tombol konsol/workbench/hotspot, tambah `accept_event()` di `_gui_input()`, dan pasang guard `_is_any_modal_open() or scavenge_active` di seluruh 15 handler hotspot ruangan.
- **Kompleksitas:** Medium
- **Estimasi risiko:** Rendah
- **Acceptance criteria:**
  1. Seluruh 13 node interaktif terukur memiliki `size` non-nol (`1280x720` atau `900x420` pada `WindowViewScene`) saat runtime tanpa warning anchor Godot.
  2. Teropong `WindowViewScene`, drag-and-drop `CraftAssemblyScene` & `BarricadeHammerScene`, dan klik/keyboard mini-game `HandheldConsoleScene` berfungsi melalui event input viewport.
  3. Klik di atas koordinat `BtnClickWindow` saat `HandheldConsoleScene` terbuka tidak membuka `WindowModal`.
