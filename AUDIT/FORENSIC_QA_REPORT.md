# FORENSIC QA REPORT — ROOM 404 (Godot 4.8)

**Proyek:** `ROOM 404 — 60 Seconds! Apartment Survival`  
**Branch / Commit:** `V2` (`4b3acde`)  
**Mode Audit:** Full Game Forensic Audit & Extreme QA (Phases 0–18, **100% Read-Only**)  
**Tanggal:** 2026-12-20

---

## 1. Ringkasan Eksekutif

Audit forensik dilakukan secara statis (`forensic_static_audit.py`, `forensic_script_scan.py`, `check_tscn_mouse_filter.py`) maupun eksekusi runtime headless terisolasi (`forensic_qa_suite.gd`, `forensic_qa_suite_2.gd`, `forensic_qa_exhaustive.gd`) terhadap seluruh proyek Godot `4.8.stable`, termasuk fitur-fitur terbaru di branch `V2` (2-stage Midnight/Morning Knock, 2-Way Radio/Char Chat, In-Scene `RoomEventActionScene` + `LivingHazardOverlay`, dan 11-tema `BgmComposer`).

### Kesimpulan Utama
- **Stabilitas Inti & Regresi Baseline:** Sangat baik. Seluruh `15` temuan yang sebelumnya berstatus `Resolved` (`F-001`–`F-018`) **terverifikasi tidak mengalami regresi (`0` regresi)**, seluruh `5` chapter dapat diselesaikan ke masing-masing ending (`Day 10`, `Tunnel`, `Helicopter`, `Hazmat`), seluruh `10` kaset konsol & `9` gangguan ruangan berjalan tanpa crash, dan stres test `50` siklus menunjukkan `0` UI node leak.
- **Temuan Kritis / Fungsional Baru (`8` temuan: `F-019`–`F-026`):** Ditemukan **1 error runtime P0** (`F-019`: string formatting error aktif pada event bawah pintu di Day 1–4), **2 bug P1** terkait Z-order overlay / pembersihan transisi (`F-021`) dan kebocoran hotkey `1`/`2` di balik modal konfirmasi (`F-023`), **4 bug polish/lokalisasi P2** (`F-020`, `F-022`, `F-024`, `F-025`), serta **1 warning cleanup P3** saat aplikasi ditutup (`F-026`).

---

## 2. Distribusi Temuan Baru (`F-019` s/d `F-026`)

| ID | Prioritas | Kategori | Ringkasan Masalah | Bukti Lokasi |
| --- | --- | --- | --- | --- |
| **`F-019`** | **P0 (Critical)** | Technical / Dialogue | Error runtime `String formatting error: not all arguments converted` pada `night_under_door` saat `stage < 5` (Day 1–4), karena `% get_home_name()` diterapkan ke cabang `else` tanpa placeholder `%s`. | `GameState.gd:4233–4250` (L4242) |
| **`F-021`** | **P1 (High)** | UI/UX / State Cleanup | `RoomEventActionScene` berada di index `23 > EndGameModal (22)` dan tidak disembunyikan oleh `_hide_all_interactive_scenes()`/`_on_game_ended()`, sehingga menutupi Game Over; `LivingHazardOverlay` tetap tampil saat kembali ke Menu Utama; `_launch_chapter_intro_and_start()` tidak membersihkan overlay & posisi karakter. | `MainRoom404.gd:928, 966, 1434, 2394, 2743, 4928` |
| **`F-023`** | **P1 (High)** | Input / UI/UX | Menekan `KEY_1`/`KEY_2` saat `ConfirmActionModal` atau `OptionsModal` terbuka di atas `NotebookModal` Tab 3 tetap memicu aksi gangguan ruangan & meluncurkan `RoomEventActionScene` di belakang modal. | `MainRoom404.gd:2358–2372` |
| **`F-020`** | **P2 (Medium)** | Localization / Narrative | `reinforce_door_with_hammer()`, `reinforce_door_today()`, `finish_room_exploration()`, dan `advance_to_next_morning()` menyisipkan string satu-bahasa (`L(...)`, `custom_prefix`, `night_summary`) ke kedua slot `morning_diary_bilingual`, menimbulkan campur-bahasa ID/EN saat toggle bahasa. | `GameState.gd:3086–3089, 3113–3128, 3146–3157, 5275–5276` |
| **`F-022`** | **P2 (Medium)** | UI/UX / State Sync | `_start_gameplay_room()` dan `_launch_chapter_intro_and_start()` hanya menyinkronkan `last_known_health`, tidak menyinkronkan `last_known_level` / `last_known_night`, sehingga *Continue* save Day 3–10 / Malam memicu toast & floating-text `"ANCAMAN NAIK"` palsu + efek malam palsu. | `MainRoom404.gd:2489, 2753, 3264–3282` |
| **`F-024`** | **P2 (Medium)** | Localization / UI/UX | `BtnTitleEndings`, `RoomEventActionScene`, `ChapterSelectScene`, dan `WindowViewScene` tidak ikut diperbarui saat pengguna mengganti bahasa di tengah layar terkait. | `MainRoom404.gd:1531–1685` (`L1682`), `WindowViewScene.gd` |
| **`F-025`** | **P2 (Medium)** | UI/UX / Gameplay | Mengklik Replay di layar hasil `HandheldConsoleScene` saat baterai `< 20%` hanya berbunyi `hammer_miss` tanpa pesan terlihat (karena teks warning ditulis ke `menu_hint_lbl` yang tersembunyi). | `HandheldConsoleScene.gd:450–454` |
| **`F-026`** | **P3 (Low)** | Technical / Memory | `SynthAudio._cache` dan `BgmComposer._cache` menahan `AudioStreamWAV` statis melewati shutdown `SceneTree`, memicu `WARNING: 2..12 ObjectDB instances were leaked at exit` di mode `--verbose`. | `SynthAudio.gd:7`, `BgmComposer.gd` |

Detail reproduksi lengkap dan acceptance criteria tiap temuan tercatat di [`AUDIT/AUDIT_FINDINGS_REGISTER.md`](./AUDIT_FINDINGS_REGISTER.md).

---

## 3. Penilaian Stabilitas Sistem & Audio/Visual

1. **Integritas Scene & Resource:** `MainRoom404.tscn` (`285` node) bersih dari missing `$NodePath`, broken signal, atau broken static `res://`. Seluruh `300/300` frame JPG opening & audio `.wav` termuat normal via `ResourceLoader`.
2. **Audio & Mixing:** Bus `Master` (Limiter `-0.3 dB`), `BGM`, `Ambience`, dan `SFX` terpasang sesuai `default_bus_layout.tres`; seluruh player utama & pool 4-channel diarahkan ke bus masing-masing. Di mode headless tidak terdengar keluaran speaker nyata, sehingga keseimbangan loudness 11 tema `BgmComposer` tetap memerlukan *listening test* manual di GUI Windows.
3. **Kesiapan Rilis (.exe Export):** `export_presets.cfg` sudah lengkap, namun kompilasi/uji `.exe` terblokir secara eksternal (`F-011`) karena Export Templates Godot `4.8.stable` belum terpasang di mesin ini.

---

## 4. Area yang Belum Dapat Diverifikasi (Limitations)

1. Eksekusi & rendering FPS aktual di desktop GUI (Vulkan Forward+ / shader / mouse drag langsung di viewport).
2. *Listening test* telinga manusia untuk balance BGM, ambien chapter, SFX overlap, dan blip dialog.
3. Build & jalankan `.exe` + `.pck` hasil export (`F-003` & `F-011` — terblokir ketiadaan template ekspor `4.8.stable`).
4. *Playtesting* keseimbangan subjektif Day 9–10 Chapter 5 oleh pemain manusia (`F-006`).
