# AUDIT CHANGELOG — ROOM 404

Catatan riwayat audit profesional dan perubahan baseline proyek **ROOM 404** untuk pelacakan anti-repetisi antar siklus audit.

---

## `[2026-12-20]` Audit Cycle #1 — Deep Comprehensive Master Audit (Baseline V2)

- **Branch:** `V2` (HEAD `97063cc`)
- **Scope:** Seluruh proyek `godot_project/` (18 script GDScript, 1 scene `.tscn` dengan 318 node, 10 file audio WAV + audio prosedural `SynthAudio` & ambient bed, 56 file SVG non-video, 300 frame video JPG + 1 `.mp4` + 1 `.wav` opening, `project.godot`, `export_presets.cfg`, `data/story_data.json`).
- **Pemeriksaan Sebelumnya (Git History Baseline):**
  - `6838f1a` — Rilis awal proyek Godot 4 + Web prototype + laporan.
  - `6b7e533` — Pembaruan UI awal.
  - `1c36f50` — Implementasi scene interaktif V2 (`BarricadeHammerScene`, `CraftAssemblyScene`, `HandheldConsoleScene`, `ShelfCloseupScene`, `SleepPOVScene`, `CorridorWalkChaseScene`, `WindowViewScene`, `RoomEventActionScene`, `SplashScreenScene`), dwibahasa ID/EN, dan `SynthAudio`.
  - `97063cc` — Sinkronisasi narasi & visual Chapter 1–5 (`ChapterSelectScene`, `ChapterBackdropOverlay`, `ChapterSectorOverlay`), audio ambien adaptif per chapter, pencahayaan senja, penyesuaian prop Ch.4 atap, dan perbaikan parser error.
- **Hasil Audit Siklus #1:**
  - Tidak ada perubahan kode game pada sesi ini (sesuai `PHASE 10`).
  - Ditemukan **14 temuan baru** (`F-001` s/d `F-014`):
    - **1 P0 Critical:** `F-001` (per-frame node leak di `MainRoom404.gd:_update_adaptive_backsound`).
    - **4 P1 High:** `F-002` (celah save/load lampu + custom diary), `F-003` (`scene_opening.mp4` 47 MB yatim + video frame I/O vs `.pck`), `F-004` (`pitch_scale` leak & single-player clipping), `F-005` (ketiadaan audio bus layout).
    - **6 P2 Medium:** `F-006` s/d `F-011`.
    - **3 P3 Optional Opportunities:** `F-012` s/d `F-014`.
  - Baseline verifikasi teknis: `Godot_v4.8-stable_win64_console.exe --headless --path godot_project --quit` keluar dengan kode `0` (0 error skrip/scene).

---

## `[2026-12-20]` Implementation Cycle #1 — Eksekusi F-001 s/d F-014

- **Branch:** `feat/room404-audit-implementation` (branched dari `V2`)
- **Ringkasan Batch yang Dikerjakan:**
  - **Batch 1 (`F-001`, `F-002`):** Pindahkan `explore_timer_bg/bar/lbl` ke `_init_interactive_scenes()` (`MainRoom404.gd`); tambahkan persistensi `room_lamp_on`, `lamp_comfort_used_today`, serta dukungan dwibahasa diary custom & item log (`GameState.gd`).
  - **Batch 2 (`F-005`, `F-004`, `F-003`, `F-008`):** Buat `godot_project/default_bus_layout.tres` (`Master` + Limiter, `BGM`, `Ambience`, `SFX`), sambungkan di `project.godot` & `SynthAudio.gd`; tambah 4-channel `sfx_pool` & reset `pitch_scale = 1.0` di `MainRoom404.gd`; hapus `scene_opening.mp4` (47 MB) & ganti `_display_video_frame()` ke `ResourceLoader` prefetch buffer; hapus node legacy `CraftingModal`, `GameConsoleModal`, `NativeOgvPlayer` dari `MainRoom404.tscn`, hapus `story_data.json`, & bersihkan dead code V1 di `GameState.gd`/`MainRoom404.gd`.
  - **Batch 3 (`F-007`, `F-006`, `F-009`, `F-010`):** Sinkronkan teks perk Siska & cabangkan Day 10 victory `end_k` di `advance_to_next_morning()`; rebalance `CHAPTER_CATALOG[5].diff_mult` (`1.48 -> 1.42`), cap drain malam, dan ketukan Day 10 (`22 -> 18`); ekstrak `_launch_chapter_intro_and_start()` untuk restart Ch.2–5; tokenisasi `LocaleData.gd` & tambah kontras `draw_string_outline` di `WindowViewScene.gd` & `SplashScreenScene.gd`.
  - **Batch 4 (`F-011`):** Lengkapi `export_presets.cfg` (`build/ROOM404.exe`, `embed_pck=true`, `icon.svg`, metadata, filter) dan utamakan `ResourceLoader.exists` di `_load_svg_safe()`. *Blocker:* template ekspor Godot `4.8.stable` belum terinstal di `%APPDATA%\Godot\export_templates\4.8.stable\`.
  - **Batch 5 (`F-012`, `F-013`, `F-014`):** Implementasikan `ESC` Quick Pause (`OptionsModal`) beserta jeda timer aktif; tambahkan `chapter_best_endings` & carry-over epilog/logistik dwibahasa Ch.1–4; aktifkan efek taktis `cctv_scouted_today` (`-35%` ambush jelajah Ch.2) dan `radar_calibrated_today` (`2x` toleransi kunci tuner Radio & `+10%` ekstra Waras di Ch.4).
- **Verifikasi Regression (Batch 6):**
  - Headless script suite (`verify_room404_audit.gd`): **`passed=42, failed=0`** (`TEST_EXIT=0`).
  - Clean headless parse (`--headless --path godot_project --quit`): **`QUIT_EXIT=0`** dengan 0 error & 0 leaked ObjectDB warnings.
- **Status Akhir Register:** `11 Resolved`, `2 In Review` (`F-003`, `F-006`), `1 In Progress` (`F-011`), `0 Regresi`.

---

## `[2026-12-20]` Incremental Audit Cycle #2 — New Findings After Cycle #1 (Read-Only)

- **Branch:** `feat/room404-audit-implementation` (belum ada edit kode sejak akhir Cycle #1)
- **Fokus Pemeriksaan:** Diff `97063cc..working-tree` (23 file berubah + 1 `.tres` baru + 4 tangkapan layar playtest pengguna), pengukuran piksel font UI di seluruh halaman/chapter ID & EN, audit diksi/istilah pemain, serta audit integritas aset & state lintas-chapter.
- **Hasil Audit Siklus #2:**
  - Tidak ada perubahan source code/scene/aset game pada sesi ini (read-only audit).
  - Ditemukan **3 temuan baru** (`F-015`, `F-016`, `F-017`):
    - **2 P1 High:** `F-015` (UI boundary overflow & clipping terukur di 8 area: `SpeechBubble`, `ToastBanner`, `DayBadge`, `Notebook BottomIconsLabel`, `EndingsGallery` tabs, `DoorTitle`, `EndSummaryText`, & header Ch.5 EN), `F-017` (`chapter_prop_check_day` tidak masuk save/load maupun reset new game/restart).
    - **1 P2 Medium:** `F-016` (diksi teknis/developer `"POV Matikan Lampu"`, typo `"instansi pertahanan"`, campur-kode `"Ambush"`/`"Carry-Over"`/`"Event"`/`"Damage"`/`"Loot"`).
  - Amplifikasi/Regresi tercatat: Pemanjangan teks umpan balik laporan properti `F-014` memperjelas/memperparah overflow batas pada `SpeechBubble` dan `ToastBanner` (tergabung dalam `F-015`).
  - Catatan aset yatim minor baru pasca pembersihan V1 (`F-008`): `assets/backgrounds/window_outside.svg` (`1.85 KB`, 0 referensi).
- **Status Register Terbaru:** Total `17` (`11 Resolved`, `2 In Review`, `1 In Progress`, `3 New`).

---

## `[2026-12-20]` Implementation Cycle #2 — UI Responsive Fix, Text Polish, Property Save/Load, Balance Sim, & Orphan Cleanup

- **Branch:** `feat/room404-audit-implementation`
- **Batch yang Dikerjakan:**
  - **Batch 1 (`F-017`):** Memindahkan pelacakan bonus harian properti Ch.2–5 ke `GameState.chapter_prop_used_today` (`save_game()`, `load_game()`, `start_new_game()`, `advance_to_next_morning()`), menghapus `chapter_prop_check_day` di `MainRoom404.gd`.
  - **Batch 2 (`F-015`):** Memperbaiki seluruh UI overflow/clipping responsif: `SpeechBubble` & `ToastBanner` auto-sizing + `AUTOWRAP_WORD_SMART` + durasi adaptif; pelebaran `DayBadge` (`196 -> 248 px`), `DoorTitle` (`440 -> 740 px`), tab Galeri (`176 -> 184 px`, `fs=14`), `EndSummaryText` (`108 -> 160 px`), tinggi `PageBodyText` dinamis Page 0–1 (`310 px`), papan billboard `SignpostContainer` (`300 px`), serta judul `CraftAssemblyScene` (`640 px`) & `ShelfCloseupScene` (`620 px`).
  - **Batch 3 (`F-016`):** Menghapus `"POV Matikan Lampu"`, memperbaiki `"instansi"` -> `"instalasi"`, membersihkan campur-kode mode ID (`Ambush` -> `Risiko Sergapan`, `Campaign Carry-Over` -> `Bonus Lintas Chapter`, `Event` -> `Gangguan`, `Damage` -> `Risiko Luka`, `Loot` -> `Persediaan`, `Noise` -> `Kebisingan`, `Slider` -> `Pengatur`).
  - **Batch 4 (`F-003` & `F-011`):** Memverifikasi 300/300 JPG frames (`f_000..f_299.jpg`) + `.wav` lewat `ResourceLoader`; mengonfirmasi `export_templates/4.8.stable/windows_release_x86_64.exe` belum tersedia di mesin pengguna (`F-011` tetap `In Progress`).
  - **Batch 5 (`F-006`):** Menyelaraskan teks penalti Day 10 `-22% -> -18%` di `GameState.gd:3272–3290` agar cocok dengan mekanik `-18` di `MainRoom404.gd:4527`, serta menjalankan simulasi 5 skenario Ch.5 Day 9–10 (`sim_ch5_balance.gd`).
  - **Batch 6 (Orphan SVG & Regression):** Menghapus aset yatim terkonfirmasi `assets/backgrounds/window_outside.svg` (beserta `.import`).
- **Verifikasi Regression:**
  - `verify_room404_audit.gd`: **`passed=54, failed=0`** (`REG_EXIT=0`).
  - `audit_all_ui_overflow.gd`: **`TOTAL_UI_OVERFLOW_FINDINGS=0`** (`UI_EXIT=0`).
  - `Godot --headless --quit`: **`QUIT_EXIT=0`** (0 error).
- **Status Akhir Register:** Total `17` (`14 Resolved`, `2 In Review` [`F-003`, `F-006`], `1 In Progress` [`F-011`], `0 New`, `0 Regresi`).

---

## `[2026-12-20]` Hotfix F-018 — Interactive Control Sizing, Input Responsiveness, & Anti-Click-Through Shield

- **Branch:** `feat/room404-audit-implementation`
- **Temuan Ditangani:** `F-018` (**P0 Critical**) — Teropong `WindowViewScene` tidak merespons, drag-and-drop `CraftAssemblyScene`/`BarricadeHammerScene` macet, input `HandheldConsoleScene` terhambat focus tombol, dan klik pada overlay menembus ke `RoomInteractiveHotspots` (`BtnClickWindow`).
- **Perubahan Teknis:**
  - `scripts/interactive/WindowViewScene.gd`: Menambahkan `_sync_viewport_bounds()` (`900x420` / `parent.size`, `PRESET_TOP_LEFT`), `_notification` sync, dan `accept_event()` pada klik teropong.
  - `scripts/interactive/ChapterSectorOverlay.gd`: Menambahkan `_sync_parent_bounds()` + `_notification` sync terhadap ukuran container parent.
  - `scripts/interactive/{CraftAssemblyScene,HandheldConsoleScene,BarricadeHammerScene,ShelfCloseupScene,SleepPOVScene,CorridorWalkChaseScene,RoomEventActionScene,ChapterSelectScene,SplashScreenScene,ChapterBackdropOverlay,RoomLampOverlay,TitleMenuBackdrop}.gd`: Menetapkan `PRESET_TOP_LEFT`, `position = Vector2.ZERO`, `size = Vector2(1280.0, 720.0)`, dan `custom_minimum_size = Vector2(1280.0, 720.0)` agar tidak runtuh menjadi `0x0` di bawah `CanvasLayer`/`Node2D`.
  - `scripts/interactive/HandheldConsoleScene.gd`: Mengatur `focus_mode = FOCUS_NONE` pada seluruh tombol konsol (juga pada `CraftAssemblyScene.gd`, `BarricadeHammerScene.gd`, & `RoomInteractiveHotspots`), menambah gerakan berkelanjutan saat D-Pad ditahan (`_apply_held_pad_motion`), dukungan klik LCD pada `dodge_404` & `snake_404`, dan `accept_event()` pada `_gui_input()`.
  - `scripts/MainRoom404.gd`: Menambahkan guard `if _is_any_modal_open() or scavenge_active: return` pada seluruh 15 handler hotspot `_on_btn_click_*_pressed()`.
- **Verifikasi Regression:**
  - `verify_room404_audit.gd`: **`passed=77, failed=0`** (termasuk simulasi `root.push_input()` real untuk `WindowViewScene`, `CraftAssemblyScene`, `BarricadeHammerScene`, `HandheldConsoleScene` klik + Spasi + Panah, serta proteksi kebocoran `BtnClickWindow`).
  - `audit_all_ui_overflow.gd`: **`TOTAL_UI_OVERFLOW_FINDINGS=0`**.
  - `Godot --headless --quit`: **`QUIT_EXIT=0`**.
- **Status Akhir Register:** Total `18` (`15 Resolved`, `2 In Review` [`F-003`, `F-006`], `1 In Progress` [`F-011`], `0 New`, `0 Regresi`).

---

## `[2026-12-20]` Gameplay Flow & Early-Game Tension Polish (Post-F-018)

- **Perubahan Teknis:**
  - `scripts/GameState.gd`:
    - Pengetatan modal awal Mode Standar di `start_new_game()` (`hunger/thirst: 72 -> 62`, `start_food/water: 3 -> 2`) agar kebutuhan keluar pintu, menjatah makan/minum, dan merakit terasa sejak Day 1–2.
    - Penambahan `get_early_sleep_sanity_penalty()` dan penalti stres mengurung diri `-6% Waras` per sisa AP di `prepare_sleep_night_event_mode()` apabila tidur saat `not is_night_time and action_points >= 2` (diimbangi log perubahan dwibahasa).
    - Penambahan `get_active_daily_objective_hint()` sebagai pengarah tujuan taktis real-time (`ID`/`EN`).
  - `scripts/interactive/SleepPOVScene.gd`: Menambahkan peringatan oranye-merah di `warn_lbl` saat tidur terlalu cepat dengan sisa `>= 2 AP`, serta pesan aman untuk fase sore (`1 AP`) dan malam.
  - `scripts/MainRoom404.gd`: Menambahkan panel `GoalHintBanner` / `GoalHintLabel` (`MOUSE_FILTER_IGNORE`) di tengah `TopHUD` serta baris objektif aktif pada Tab 1 Buku Catatan (`_render_notebook_page()`).
- **Verifikasi Regression:**
  - `verify_room404_audit.gd`: **`passed=85, failed=0`** (termasuk uji kabut jarak jauh, kunci 4/4 target pengintaian Teropong `WindowViewScene`, & bonus `+3% Waras` 1×/hari).
  - `audit_all_ui_overflow.gd`: **`TOTAL_UI_OVERFLOW_FINDINGS=0`** (termasuk pengecekan `GoalHintLabel` & `SleepPOVScene.WarnLbl` Ch.1–5 ID/EN).
  - `sim_ch5_balance.gd`: 5 skenario Ch.5 Day 9–10 tetap lulus (`Optimal`, `Sufficient`, `Critical Barricade`, `Consecutive Threats` = `VICTORY`).
  - `Godot --headless --quit`: **`QUIT_EXIT=0`**.
- **Peningkatan Teropong Jendela (`scripts/interactive/WindowViewScene.gd`, `scripts/GameState.gd`):**
  - Menambahkan kabut jarak jauh saat melihat dengan mata telanjang, masking gelap luar lensa saat Teropong aktif (`_draw_binocular_vignette()`), scroll perbesaran **`2.0×–6.0×`**, klik kanan untuk mengunci mode Teropong, serta **4 Target Pengintaian Tersembunyi** per chapter (`auto-scan` tahan sorot `0.55` detik atau klik langsung) yang memberi laporan pengintaian khusus dan bonus `+3% Waras` sekali per hari (`window_recon_rewarded_today` tersimpan aman di JSON save).


---

## `[2026-12-20]` Interactive Comms, 2-Stage Midnight/Morning Knock Flow, & Dialogue Branching

- **Branch:** `feat/room404-audit-implementation`
- **Perubahan Utama:**
  - **2-Stage Sleep -> Midnight Startle -> Wake Up -> Morning Knock -> Morning VN -> Notebook:**
    - `scripts/interactive/SleepPOVScene.gd`: Menambahkan mode `"midnight_startle"`, `play_midnight_startle(is_heavy)`, sinyal `midnight_startle_finished`, `_finish_midnight_startle()`, serta dukungan klik/Space/Enter skip saat `midnight_startle` & `waking_up`.
    - `scripts/MainRoom404.gd`: Memisahkan fase malam & pagi via `is_morning_knock_phase` dan `_prepare_knock_modal_ui()`: Tidur -> Terbangun kaget oleh ketukan tengah malam (`play_midnight_startle`) -> `sleep_event_modal` & dialog interaktif -> Kembali tidur -> Transisi hari (`Day N+1`) -> Bangun membuka mata (`play_wake_up`) -> Ketukan pagi (`generate_morning_knock_event()`) & percakapan VN pagi -> Buku Catatan pagi.
  - **Percabangan Pilihan Pemain (A vs B vs C) pada Event Malam & Pagi:**
    - `scripts/GameState.gd`: Mengubah `zombie_door` (`night_zombie_door`) dan `under_door_note` (`night_under_door`) dari auto-resolve menjadi dialog VN bercabang (`_build_vn_tree_raw`), menambah event pagi (`morning_neighbor_talk`, `morning_hazmat_brief`, `morning_scav_barter`, `morning_rina_tip`) dengan riwayat anti-duplikasi `used_morning_event_ids`, serta membebaskan penalti Sanity `peek_night_door()` saat fase ketukan pagi (`is_morning`).
    - Memindahkan cabang fallback `_:` di `_build_vn_tree_raw()` ke paling bawah agar `"night_boss_siege"` tetap terjangkau.
  - **Komunikasi 2 Arah Radio (`radio_comms`) & Konsultasi Taktis Penyintas (`char_tactic_chat`):**
    - `scripts/GameState.gd` & `scripts/MainRoom404.gd`: Setelah mengunci frekuensi radio darurat (`_on_btn_radio_lock_pressed()`), membuka dialog VN 3 pilihan (`rc_sos_broadcast`, `rc_decode_military`, `rc_scan_cache`) dengan 0 AP tambahan saat menutup dialog. Klik penyintas (`_on_btn_click_character_pressed()`) membuka dialog konsultasi taktis (`ct_routes`, `ct_breathe` `+5% Waras` 1×/hari via `char_chat_used_today`, `ct_status`).
    - Memperluas container `VNDialogueBox` (`top=492, size=1000x216`) dan `BtnVNChoice1..3` (`custom_minimum_size=948x32`, `FOCUS_NONE`, `font_size=14`) serta memperbaiki 8 format string literal `%` -> `%%` di `GameState.gd`.
- **Verifikasi Regression:**
  - `verify_room404_audit.gd`: **`passed=102, failed=0`** (0 script/format error).
  - `audit_all_ui_overflow.gd`: **`TOTAL_UI_OVERFLOW_FINDINGS=0`**.
  - `sim_ch5_balance.gd`: Lulus (`1_Optimal`, `2_Sufficient`, `4_Critical_Barricade`, `5_Consecutive_Threats` = `VICTORY`; `F-003` frames `missing=0/300`, `opening_wav=true`).
  - `Godot --headless --quit`: Exit `0` (`0` parser/runtime error).


---

## `[2026-12-20]` In-Scene Room Hazard Overhaul & LivingHazardOverlay

- **Branch:** `feat/room404-audit-implementation`
- **Perubahan Utama:**
  - **Menghapus Pop-up Kotak Cokelat & Memindahkan Aksi Langsung ke Ruangan Asli:**
    - `scripts/interactive/RoomEventActionScene.gd`: Merombak ulang menjadi overlay transparan `1280x720` dengan efek sorotan (`_draw_spotlight_mask`), koordinat zona terpadu lintas Chapter 1–5 (`get_hazard_zone(ev_id, ch, action_kind)`), serta banner instruksi dinamis atas/bawah (`_layout_banner`) agar tidak pernah menutupi objek target (Lemari/Tas, Kasur/Tenda, Pipa/Terpal, Ventilasi, Meja/Panel Sekring Ch.2, Dinding).
    - Memisahkan 7 mekanisme visual & interaksi di lokasi nyata: `poison_spray` (semprot kursor di atas kasur/spora), `rat_bait` (umpan pelet di lemari/bawah kabel), `rat_pipe` (gebuk pipa besi tepat ke tikus di lemari/tas), `toolkit_repair` (klik ketuk/kencangkan baut di pipa/ventilasi/kabel/celah kasur), `water_flush` (kucuran air dari titik bocor ke lantai), `medkit_sanitize` (perbaikan bug lama untuk `toxic_mold` opsi 2 menggunakan kasa antiseptik P3K), dan `console_calm` (di posisi penyintas).
  - **Efek Gangguan Hidup di Ruangan & Proteksi Modal:**
    - `scripts/interactive/LivingHazardOverlay.gd` (baru): Menggambar kecoak merayap, tikus bergerak di rak, tetesan cairan hijau + genangan, percikan kabel, asap ventilasi, spora berdenyut, dan retakan langsung di atas furnitur ruangan yang terganggu.
    - `scripts/MainRoom404.gd`: Menghubungkan `LivingHazardOverlay`, menggeser `SurvivorCharacter` menghadap titik gangguan saat aksi berjalan (`_move_survivor_for_hazard()`), memperbaiki `_can_run_room_event_choice()` untuk `toxic_mold` opsi 2 (stok `medkit`), menampilkan hasil tepat di SpeechBubble & floating text objek tanpa membuka ulang modal buku secara paksa, serta menyembunyikan badge/overlay gangguan setiap kali modal terbuka.
- **Verifikasi Regression:**
  - `verify_room404_audit.gd`: **`passed=112, failed=0`** (termasuk verifikasi `LivingHazardOverlay`, tersembunyinya badge saat Notebook terbuka, koordinat Ch.1–4, `medkit_sanitize`, dan `rat_bait`).
  - `audit_all_ui_overflow.gd`: **`TOTAL_UI_OVERFLOW_FINDINGS=0`** (mencakup pengecekan banner `TitleLbl` & `HintLbl` seluruh jenis aksi `RoomEvent` di ID/EN Ch.1, Ch.4, Ch.5).
  - `sim_ch5_balance.gd` & `Godot --headless --quit`: Exit `0` (`0` parser/runtime error).


---

## `[2026-12-20]` Adaptive Multi-Theme Backsound (`BgmComposer`) & Ambience Mid-Range Overhaul

- **Branch:** `V2`
- **Perubahan Utama:**
  - `scripts/interactive/BgmComposer.gd` (baru): Menghasilkan 11 tema musik latar prosedural dengan `LOOP_FORWARD` tanpa klik di rentang *mid-range* (`196–880 Hz`) agar jernih terdengar di speaker laptop maupun headphone: `"menu"`, `"day_ch1"`..`"day_ch5"`, `"night"`, `"tension"`, `"workshop"`, `"console"`, dan `"calm_sleep"`.
  - `assets/audio/bgm_ambient.wav.import`: Mengubah `edit/loop_mode=0 -> 1` sebagai cadangan loop native.
  - `scripts/MainRoom404.gd`: Menambahkan `_pick_active_bgm_theme()`, menghubungkan `BgmComposer` ke `_update_adaptive_backsound()`, memulihkan pemutaran BGM secara otomatis apabila terhenti di luar cutscene/opening, dan memperkaya harmonik *mid-range* (`176–540 Hz`) pada `_build_chapter_ambient_wav()` per Chapter 1–5.
- **Verifikasi Regression:**
  - `verify_room404_audit.gd`: **`passed=120, failed=0`** (mencakup 11 tema `BgmComposer`, transisi tema otomatis antarlayar/chapter, dan auto-resume BGM + Ambience).
  - `audit_all_ui_overflow.gd`: **`TOTAL_UI_OVERFLOW_FINDINGS=0`**.
  - `sim_ch5_balance.gd` & `Godot --headless --quit`: Exit `0`.

---

## `[2026-12-20]` — Cycle #3: Full Game Forensic Audit & Extreme QA *(Read-Only Diagnostic Pass)*

- **Target:** Branch `V2` (commit `4b3acde`) — mencakup seluruh sistem inti + fitur pasca-Cycle #2 (2-Stage Midnight/Morning Knock, 2-Way Radio/Char Chat, `RoomEventActionScene`, `LivingHazardOverlay`, dan 11-tema `BgmComposer`).
- **Perubahan Source Code Game:** **TIDAK ADA** (`0` file `.gd`/`.tscn`/`.tres`/aset diubah sesuai aturan read-only QA).
- **Skrip Uji Isolasi (Disimpan di folder `scratch/` sistem, `$env:APPDATA` terisolasi):**
  - `forensic_static_audit.py`, `forensic_script_scan.py`, `check_tscn_mouse_filter.py`
  - `forensic_qa_suite.gd`, `forensic_qa_suite_2.gd`, `forensic_qa_exhaustive.gd`
- **Dokumentasi Audit Diperbarui / Dibuat:**
  - `AUDIT/AUDIT_FINDINGS_REGISTER.md` (menambah `F-019` s/d `F-026`; total 26 temuan)
  - `AUDIT/AUDIT_MASTER_REPORT.md` (menambah Seksi 25 Ringkasan Cycle #3)
  - `AUDIT/AUDIT_CHANGELOG.md` (catatan sesi QA read-only Cycle #3)
  - `AUDIT/FORENSIC_QA_TEST_MATRIX.md` *(Baru)*
  - `AUDIT/FORENSIC_QA_REPORT.md` *(Baru)*
  - `AUDIT/REGRESSION_TEST_RESULTS.md` *(Baru)*
- **Ringkasan Temuan Baru:** `1 P0` (`F-019`), `2 P1` (`F-021`, `F-023`), `4 P2` (`F-020`, `F-022`, `F-024`, `F-025`), `1 P3` (`F-026`); Regresi pada `F-001`–`F-018`: **0**.

---

## `[2026-12-20]` — Cycle #3 Fix Implementation: Resolve `F-019` to `F-026` & Push to `V2`

- **File Diubah:**
  - `godot_project/scripts/GameState.gd`: Fix `night_under_door` string format error di `stage < 5` (`F-019`); pisahkan builder ID/EN pada `reinforce_door_with_hammer()`, `reinforce_door_today()`, `resolve_explore_encounter()`, `apply_corridor_chase_outcome()`, `finish_room_exploration()`, dan `advance_to_next_morning()` (`F-020`).
  - `godot_project/scripts/MainRoom404.gd`: Lengkapi `_hide_all_interactive_scenes()`, `_reset_survivor_pose()`, cleanup transisi `_show_title_screen()`, `_launch_chapter_intro_and_start()`, dan `_on_game_ended()` (`F-021`); sinkronkan `last_known_level` / `last_known_night` / `last_locked_end` (`F-022`); tambahkan guard modal atas untuk `KEY_1`–`KEY_3` (`F-023`); perbarui `btn_title_endings`, `room_event_action_scene`, `chapter_select_scene`, dan `window_view_scene` di `_apply_language_ui()` (`F-024`); bersihkan cache & player audio pada `_exit_tree()` (`F-026`).
  - `godot_project/scripts/interactive/HandheldConsoleScene.gd`: Tampilkan peringatan baterai `< 20%` pada `result_box` saat Replay diklik (`F-025`).
  - `godot_project/scripts/interactive/RoomEventActionScene.gd` & `WindowViewScene.gd`: Implementasi `refresh_labels()` real-time (`F-024`).
  - `godot_project/scripts/interactive/SynthAudio.gd`, `BgmComposer.gd`, & `SplashScreenScene.gd`: `clear_cache()` & cleanup player `_exit_tree()` (`F-026`).
- **Hasil Verifikasi Pasca-Perbaikan:**
  - `verify_cycle3_fixes.gd`: **`21/21` PASS (`FAIL=0`)**.
  - `forensic_qa_exhaustive.gd`: **`9/9` PASS (`FAIL=0`)**, `750/750` VN trees + `50/50` knock events + `5/5` Scavenge runs dengan **`0` error Godot runtime**.
  - `forensic_static_audit.py`: Exit `0` (`0` broken node/signal/static resource).

---

## `[2026-12-20]` — Opsi B Enhancement: Interactive CCTV Terminal (Ch.2) & Chapter Prop Scenes (Ch.3–5)

- **Scope:** Mengganti respons teks pasif pada properti khas Chapter 2–5 menjadi scene visual interaktif penuh beserta efek taktis gameplay & visual dinding aktif.
- **File Baru & Diubah:**
  - `godot_project/scripts/interactive/CCTVMonitorScene.gd` *(Baru)*: Terminal CRT CCTV Pos Lobi Chapter 2 (`Quad 4-View` + `CAM-01..04`, geser kamera/Pan, mode malam `Infra-Merah (IR)`, `📡 Pindai & Tandai` dengan anti-farm bonus `+2%` Waras 1×/hari + `-35%` risiko sergapan, serta `🔊 Interkom 1x/hari` untuk memancing zombie menjauh dari sektor target).
  - `godot_project/scripts/interactive/ChapterPropScene.gd` *(Baru)*: Terminal interaktif untuk **Ch.3 Boiler** (putar/tahan katup merah untuk menurunkan tekanan uap ke 45–65 PSI → `+4%` Barikade), **Ch.4 Radar Atap** (kalibrasi azimuth piringan → `radar_calibrated_today = true`, 2× kunci Radio + `+10%` Waras radio), dan **Ch.5 Bio-Sensor** (pindai 3 sektor Q1/Q3/Q5 → `+5%` Segel Karantina).
  - `godot_project/scripts/GameState.gd`: Tambah state persisten `cctv_scanned_cams` & `cctv_diverted_room` (`save_game()`, `load_game()`, `start_new_game()`, `advance_to_next_morning()`), integrasikan keuntungan taktis interkom (`0%` kebisingan awal + `0.40×` sergapan), tag/intel `📹`/`🔊` di `DoorActionModal`, dan `complete_chapter_prop_interaction(ch)`.
  - `godot_project/scripts/MainRoom404.gd`: Hubungkan `CCTVMonitorScene` & `ChapterPropScene` (`_init_interactive_scenes()`, `_hide_all_interactive_scenes()`, `_is_any_modal_open()`, `_apply_language_ui()`, `_pick_active_bgm_theme()`, `_update_adaptive_backsound()`, tooltip Ch.2–5, dan `_on_btn_click_chapter_prop_pressed()`).
  - `godot_project/scripts/interactive/ChapterBackdropOverlay.gd`: Refleksi visual status aktif langsung pada properti dinding (layar CCTV menyala + LED cam, jarum boiler ke zona hijau, sapuan radar cyan, & lampu bio-sensor hijau).
- **Verifikasi QA:**
  - `verify_opsi_b_props.gd`: **`37/37` PASS (`failed=0`)** — mencakup Ch.2 CCTV Quad/Single/Pan/IR/Scan/Interkom/anti-farm/save-load, Ch.3 Boiler, Ch.4 Radar, Ch.5 Bio-Sensor, `ESC` close, dan dwibahasa ID/EN.
  - Regresi penuh: `verify_cycle3_fixes.gd` (**`21/21` PASS**), `forensic_qa_exhaustive.gd` (**`9/9` PASS**), dan `forensic_static_audit.py` (**Exit `0`**).
