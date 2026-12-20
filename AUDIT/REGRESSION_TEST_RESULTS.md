# REGRESSION TEST RESULTS — ROOM 404 (Cycle #3)

**Tanggal Uji:** 2026-12-20 | **Commit Baseline:** `V2` (`4b3acde`) | **Status Uji:** Read-Only Headless QA

---

## 1. Hasil Verifikasi Regresi Register Lama (`F-001` s/d `F-018`)

| ID | Deskripsi Singkat | Hasil Cycle #3 | Bukti Pengujian |
| --- | --- | --- | --- |
| `F-001` | Per-frame node leak `ExploreTimer` di `ExploreViewport` | **PASS (0 regresi)** | `before=13 after=13` selama 30 frame; 50-cycle `CanvasLayerUI` stabil `40 -> 40`; `FloatingText` ter-free 100% pasca `1.5s` (`479 -> 430` total nodes). |
| `F-002` | Save/load `room_lamp_on` & `lamp_comfort_used_today` | **PASS (0 regresi)** | Disimpan & dipulihkan via `save_game()`/`load_game()`, ter-reset pada `advance_to_next_morning()`. *(Catatan: kontaminasi bahasa diary custom ditemukan pada jalur spesifik lain -> dicatat sebagai `F-020`)*. |
| `F-003` | Opening `300` frame JPG & `.wav` via `ResourceLoader` | **PASS (Headless)** / `In Review` (Export `.exe`) | `300/300` `f_000..f_299.jpg` & `scene_opening_audio.wav` valid via `ResourceLoader`. Uji paket `.exe` menunggu export template. |
| `F-004` | SFX 4-channel pool & `pitch_scale` konsisten | **PASS (0 regresi)** | `sfx_pool.size() == 4`, tidak ada pemotongan/kebocoran pitch. |
| `F-005` | `default_bus_layout.tres` (`BGM`, `Ambience`, `SFX`) | **PASS (0 regresi)** | Semua 3 bus terdeteksi `>= 0` pada `AudioServer`. |
| `F-006` | Rebalance Ch.5 Day 9–10 survivability | **PASS (Simulasi)** / `In Review` (Playtest GUI) | Simulasi medium-stock Ch.5 D9–D10 selesai hidup (`end_hp=44`, `bar=33`). |
| `F-007` | Perk Siska (`+85` HP & `+22` Sanity) + jangkauan 4 ending | **PASS (0 regresi)** | Siska menyembuhkan `10 -> 95` (`+85` HP) & minum air `+22` Sanity; `Tunnel`, `Hazmat`, `Helicopter`, & `Day 10` seluruhnya dapat dicapai. |
| `F-008` | Pembersihan komponen V1 & static integrity | **PASS (0 regresi)** | `0` broken path, `0` broken/duplicate `.tscn` signal. |
| `F-009` | Intro restart Ch.2–5 (`_launch_chapter_intro_and_start`) | **PASS (Alur)** | Intro chapter tetap terpanggil pada restart Ch.2–5 *(cleanup state minor dicatat di `F-021`)*. |
| `F-010` | Template lokalisasi Ch.2–5 (0 kebocoran `"404"`/`"Lantai 4"`) | **PASS (0 regresi)** | Uji VN/DoorHints/Explore Ch.2–5 ID/EN mencatat `0` kebocoran `"404"`/`"Lantai 4"`/`"Floor 4"`. |
| `F-011` | Konfigurasi `export_presets.cfg` & build `.exe` | **BLOCKED Eksternal** | `export_presets.cfg` tervalidasi lengkap, namun folder `export_templates\4.8.stable` belum ada di sistem. |
| `F-012` | `ESC` Quick Pause / tutup modal | **PASS (Inspeksi & Uji)** | Guard modal berjenjang berfungsi *(bleed hotkey angka `1`/`2` di Notebook ditemukan sebagai `F-023`)*. |
| `F-013` | Campaign Carry-Over Ch.1 -> Ch.2..5 | **PASS (0 regresi)** | Selesai Ch.1 memberi `+1` Sup & `+1` Part Radio (`carry=(3,3)` vs `base=(2,2)`). |
| `F-014` | Manfaat taktis CCTV Ch.2 & Radar Ch.4 | **PASS (0 regresi)** | CCTV menyetel `cctv_scouted_today=true` (`-35%` ambush); Radar Ch.4 menaikkan Sanity radio `40 -> 75` (`+35`). |
| `F-015` | UI overflow check pada label utama Ch.1/4/5 ID & EN | **PASS (0 regresi)** | Single-line measurement check: `hits=[]`. |
| `F-016` | Konsistensi diksi ID/EN & penghapusan jargon `"POV"` / `"instansi"` | **PASS (0 regresi)** | Scan teks Ch.2–5 & `LocaleData` bersih. |
| `F-017` | State `chapter_prop_used_today` & anti-farm reload | **PASS (0 regresi)** | Reload mempertahankan `chapter_prop_used_today=true`; sanity sebelum & sesudah re-klik tetap `100 == 100`. |
| `F-018` | Sizing Control `1280x720`/`900x420`, fokus & blokir hotspot | **PASS (0 regresi)** | Semua `10` kaset konsol, `8` resep `CraftAssembly`, `6` paku `BarricadeHammer`, dan `9`×`5` `RoomEventActionScene` berjalan bersih. |

---

## 2. Log Eksekusi Harness Pengujian Cycle #3

1. `forensic_static_audit.py`: Exit `0` — `MainRoom404.tscn` (`285` nodes), `0` missing `$NodePath`, `0` broken/duplicate signals, `0` broken static `res://`.
2. `forensic_qa_suite.gd`: `PASS=24, FAIL=5`*(penyebab 5 fail awal pada v1 skrip: asersi `F-007` ter-clamp ke `100`, `F-013` menguji air bukan part radio, `F-014` terhalang splash screen aktif di awal boot, dan test tunnel salah pakai key `"has_tunnel_map"` vs `"has_sewer_map"`)*; **10 probe positif** membuktikan bug baru `F-019c`, `F-021` (`rea_vis=true`, `lho.visible=true`), `F-023` (`KEY_1` bleed), dan `F-025` (console low battery silent fail).
3. `forensic_qa_suite_2.gd`: `PASS=10, FAIL=4` (setelah perbaikan skrip test) — seluruh regresi `F-007`, `F-013`, `F-014`, `Tunnel VN`, `10/10` Handheld Console, `9x5` Room Events, `0` Ch.2–5 leakage, `0` UI overflow, & `0` FloatingText leak **PASS**, sedangkan **4** `[FAIL]` mengonfirmasi secara eksak:
   - `F-020` / `F-024`: `BtnTitleEndings` stale saat ganti bahasa (`Endings (5/5)` vs `PERMAINAN BARU`), `RoomEventActionScene` & `ChapterSelectScene` stale saat ganti bahasa.
   - `F-022`: False `THREAT LEVEL UP 5/5` toast & `3` floating text saat Continue Day 9 Night.
   - Tambahan error console mesin: `GameState.gd:4236` (`F-019`).
4. `forensic_qa_exhaustive.gd`: `PASS=9, FAIL=0` pada asersi struktur (`750/750` VN trees, `50/50` knock events, `5/5` Scavenge 12 item, Explore encounter/chase), sekaligus mengonfirmasi `20/20` kemunculan runtime `ERROR: String formatting error` di `GameState.gd:4236` pada `night_under_door` ketika `stage < 5`.
5. `Godot --headless --verbose --quit`: Pasca-fix mencatat `0` parse/script error dan `0 resources still in use`; `2` handle playback audio WASAPI internal tersisa saat keluar seketika di frame 0.
6. **Verifikasi Pasca-Perbaikan (`verify_cycle3_fixes.gd` & `forensic_qa_exhaustive.gd` — 2026-12-20):**
   - `verify_cycle3_fixes.gd`: **`21/21` PASS (`FAIL=0`)** — memverifikasi penuh `F-019` (`10/10` stage=2 ID/EN), `F-020` (`F-020a` hammer & `F-020b` morning EN purity), `F-021` (`EndGameModal` & Title cleanup), `F-022` (`0` false Threat Level-Up/flash on Continue), `F-023` (`KEY_1` blocked behind `ConfirmActionModal`), `F-024` (`BtnTitleEndings`, `RoomEventActionScene`, `ChapterSelectScene`, & `WindowViewScene` live i18n), dan `F-025` (Console low-battery warning on Replay).
   - `forensic_qa_exhaustive.gd`: **`9/9` PASS (`FAIL=0`)**, **`0` error formatting string** di seluruh `750` VN trees.
   - `forensic_static_audit.py`: Exit **`0`**.
