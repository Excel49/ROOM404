# FORENSIC QA TEST MATRIX — ROOM 404 (Cycle #3)

**Engine:** Godot `4.8.stable` | **Branch:** `V2` (`4b3acde`) | **Date:** 2026-12-20  
**Environment:** Headless CLI (`Godot_v4.8-stable_win64_console.exe --headless`) dengan `$env:APPDATA` terisolasi + inspeksi statis Python pada seluruh `20` file `.gd`, `MainRoom404.tscn`, `default_bus_layout.tres`, `project.godot`, dan `export_presets.cfg`.

---

## 1. Cakupan Sistem & Skenario Uji

| ID Skenario | Domain / Sistem | Metode Uji | Hasil | Temuan Terkait |
| --- | --- | --- | --- | --- |
| `QA-STAT-01` | Integritas `.tscn` (`285` node), `$NodePath`, signals, `140` path `res://` | `forensic_static_audit.py` | **PASS** (`0` missing node, `0` broken static path, `0` broken/dup signal) | — |
| `QA-STAT-02` | Opening `300` JPG frames (`f_000..f_299`) & `.wav` via `ResourceLoader` | `forensic_qa_suite.gd` | **PASS** (`missing=0`, valid `Texture2D` & `AudioStream`) | `F-003` (head-only; `.exe` build menunggu template) |
| `QA-AUD-01` | Audio Bus Layout (`Master`/`BGM`/`Ambience`/`SFX`) & 4-channel `sfx_pool` | `forensic_qa_suite.gd` | **PASS** (`BGM=true`, `Amb=true`, `SFX=true`, `pool=4`) | `F-004`, `F-005` |
| `QA-AUD-02` | Shutdown clean memory/audio cache (`--verbose --quit`) | CLI + `forensic_qa_suite.gd` | **ISSUE** (`2` s/d `12` `ObjectDB` AudioStreamWAV leaked on exit) | `F-026` *(New)* |
| `QA-CH-01..05` | Playthrough Day 1–10 seluruh Chapter 1–5 (`day30`, `tunnel`, `helicopter`, `hazmat`) | `forensic_qa_suite.gd` | **PASS** (`5/5` tamat ke `end_id` yang benar) | — |
| `QA-END-01..04` | Jalur khusus `Tunnel` (`r402_escape_tunnel`), `Hazmat` (`has_vaccine_case` + radio), `Helicopter` (`has_roof_flare` + radio Day 5+) | `forensic_qa_suite_2.gd`, `forensic_qa_suite.gd` | **PASS** (`4/4` jalur ending terpicu bersih) | `F-007` |
| `QA-CH5-BAL` | Simulasi survivability Ch.5 Day 9–10 stok menengah (`hp=78`, `food/water=65`, `bar=68`) | `forensic_qa_suite.gd` | **PASS** (`end_hp=44`, `bar=33`, bertahan penuh) | `F-006` (menunggu playtest GUI manusia) |
| `QA-VN-750` | Exhaustive `15` pohon VN × `5` chapter × `5` stage × `2` bahasa (`750` kombinasi) | `forensic_qa_exhaustive.gd` | **ISSUE** (`20/20` format error di `GameState.gd:4242` saat `night_under_door` & `stage < 5`; `730/750` lainnya bersih, `0` dead choice/next) | `F-019` *(New P0)* |
| `QA-KNOCK-50` | Generator ketukan tengah malam & ketukan pagi (`5` chapter × `10` hari = `50` pasang) | `forensic_qa_exhaustive.gd` | **PASS** (`50/50` non-empty) | — |
| `QA-SCAV-05` | Fase Panik 15 Detik (`12` pickup item) di Chapter 1–5 | `forensic_qa_exhaustive.gd` | **PASS** (`5/5` chapter selesai tanpa crash) | — |
| `QA-EXPL-01` | Encounter & kejaran koridor (`distract`, `pipe`, chase outcome) | `forensic_qa_exhaustive.gd` | **PASS** | — |
| `QA-MINI-CON` | Semua `10` kaset `HandheldConsoleScene` (`sky_raid`..`pong_404`) + uji `<20%` baterai di layar hasil | `forensic_qa_suite_2.gd`, `forensic_qa_suite.gd` | **PARTIAL** (`10/10` kaset tick 45 frame & selesai tanpa crash; tombol Replay saat `<20%` baterai gagal diam-diam) | `F-025` *(New P2)* |
| `QA-MINI-CFT` | Seluruh `8` resep `CraftAssemblyScene` (`radio` + `7` upgrade) | `forensic_qa_suite.gd` | **PASS** | — |
| `QA-MINI-BAR` | Anti double-strike pasca 6 paku pada `BarricadeHammerScene` | `forensic_qa_suite.gd` | **PASS** (`phase == "done"`) | — |
| `QA-MINI-EVT` | Semua `9` Room Events × `5` Chapter di `RoomEventActionScene` | `forensic_qa_suite_2.gd` | **PASS** (`45/45` animasi selesai aman) | — |
| `QA-SAVE-01` | Save/Load anti-farm Lampu (`F-002`) & Properti Chapter (`F-017`) + Reset Pagi + Campaign Carry-Over (`F-013`) + CCTV/Radar (`F-014`) | `forensic_qa_suite_2.gd`, `forensic_qa_suite.gd` | **PASS** | `F-002`, `F-013`, `F-014`, `F-017` |
| `QA-SAVE-02` | Continue save Day 9 Malam dari fresh state tracker UI | `forensic_qa_suite_2.gd` | **ISSUE** (Toast `THREAT LEVEL UP 5/5`, 3 floating text, & flash/swing malam palsu) | `F-022` *(New P2)* |
| `QA-INP-01` | Hotkey `KEY_1`/`KEY_2` saat `ConfirmActionModal` terbuka di atas `NotebookModal` Tab 3 | `forensic_qa_suite.gd` | **ISSUE** (`RoomEventActionScene` terpicu di balik dialog konfirmasi) | `F-023` *(New P1)* |
| `QA-ZORD-01` | Game Over saat `RoomEventActionScene` aktif & kembali ke Title Screen saat `LivingHazardOverlay` aktif | `forensic_qa_suite.gd` | **ISSUE** (`rea idx 23 > EndGameModal 22` tetap terlihat; `lho.visible` tetap `true` di Menu Utama) | `F-021` *(New P1)* |
| `QA-I18N-01` | Toggle bahasa `ID <-> EN` pada Diary/Action Log, `BtnTitleEndings`, `RoomEventActionScene`, `ChapterSelectScene` | `forensic_qa_suite.gd`, `forensic_qa_suite_2.gd` | **ISSUE** (Kontaminasi ID/EN di diary/ringkasan malam; 3 UI + `WindowViewScene` tidak segar) | `F-020`, `F-024` *(New P2)* |
| `QA-I18N-02` | Kebocoran teks `"404"` / `"Lantai 4"` / `"Floor 4"` pada VN, Door Hints, Explore Spots Ch.2–5 | `forensic_qa_suite_2.gd` | **PASS** (`0` hits) | `F-010`, `F-016` |
| `QA-UI-01` | Pengukuran single-line overflow label utama Ch.1/4/5 ID & EN | `forensic_qa_suite_2.gd` | **PASS** (`hits=[]`) | `F-015` |
| `QA-MEM-01` | Stres `50` siklus open/close & `30` FloatingText pasca `1.5s` | `forensic_qa_suite.gd`, `forensic_qa_suite_2.gd` | **PASS** (`CanvasLayerUI` `40->40`, `0` orphan floating text, total nodes `479->430`) | `F-001` |
| `QA-EXP-01` | Verifikasi build & run `.exe`/`.pck` dari `export_presets.cfg` | Filesystem check | **BLOCKED** (Export templates Godot `4.8.stable` belum terpasang) | `F-011` |
