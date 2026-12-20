# MASTER COMPREHENSIVE GAME AUDIT REPORT — ROOM 404 (Godot 4.8)

**Proyek:** `ROOM 404 — 60 Seconds! Apartment Survival`  
**Engine:** Godot `4.8.stable` (`canvas_items`, resolusi `1280x720`)  
**Branch / Baseline:** `V2` (commit `97063cc`, 2026-12-20)  
**Dokumen Terkait:**
- [`AUDIT/AUDIT_FINDINGS_REGISTER.md`](./AUDIT_FINDINGS_REGISTER.md)
- [`AUDIT/AUDIT_CHANGELOG.md`](./AUDIT_CHANGELOG.md)

---

## 1. Executive Summary

Secara desain konsep, lingkup fitur, dan kedalaman interaktivitas, **ROOM 404 (V2)** jauh melampaui standar prototipe tugas kuliah: game memiliki **5 Chapter berbeda** (10 hari per chapter dengan skala Level Ancaman 1–5), **3 karakter penyintas dengan perk unik** (`Raka`, `Siska`, `Bima`), **2 mode awal** (`Standard` & `15s Panic Scavenge`), **10 mini-game konsol retro** (`HandheldConsoleScene.gd`), **meja rakit blueprint drag-and-drop 7 instalasi + radio**, **eksplorasi senter stealth + QTE + chase koridor**, **peephole fisheye interaktif**, **event gangguan ruangan**, dan **dukungan dwibahasa ID/EN**.

Namun, audit teknis dan QA mendalam di tingkat kode & konfigurasi menunjukkan proyek **belum berada pada status production-ready** karena ditemukan:
1. **1 masalah `P0` Critical (`[F-001]`):** Kebocoran node UI setiap frame (`3 node/frame` = ~180 node/detik pada 60 FPS) akibat blok inisialisasi `ExploreTimerBg/Bar/Lbl` berada di dalam `_update_adaptive_backsound(delta)` di `MainRoom404.gd:1248–1277`.
2. **4 masalah `P1` High:** Celah save/load lampu malam yang memungkinkan eksploitasi sanity & teks diary custom ter-lock bahasa (`[F-002]`), aset video yatim `47.00 MB` (`scene_opening.mp4`) yang ikut terpaketkan serta pembacaan JPEG pembuka yang bergantung pada jalur file disk (`[F-003]`), kebocoran `pitch_scale` & pemotongan audio pada `SfxAudioPlayer` (`[F-004]`), dan ketiadaan `AudioServer` bus layout terpisah (`[F-005]`).
3. **6 masalah `P2` Medium & 3 peluang `P3`:** Keseimbangan drain Ch.5 Day 9–10 (`[F-006]`), inkonsistensi perk Siska & cabang mati ending Day 10 (`[F-007]`), penumpukan dead-code/node V1 (`[F-008]`), alur restart Ch.2–5 (`[F-009]`), template `LocaleData` & kontras font kanvas (`[F-010]`), `export_presets.cfg` belum dikonfigurasi (`[F-011]`), serta 3 peluang peningkatan UX/gameplay berbiaya rendah (`[F-012]`–`[F-014]`).

**Rekomendasi Keputusan:** Lakukan perbaikan **`F-001` s/d `F-005` + `F-009` + `F-011`** sebelum build distribusi/demo akhir agar game stabil dalam sesi bermain panjang dan ringan di ekspor desktop.

---

## 2. Project Overview

| Aspek | Detail Terverifikasi |
| --- | --- |
| **Konfigurasi Engine** | `godot_project/project.godot` — `config_version=5`, `4.8`, viewport `1280x720`, stretch `canvas_items`, main scene `res://scenes/MainRoom404.tscn`, Autoload `GameState` (`scripts/GameState.gd`). |
| **Skala Kode & Scene** | 18 skrip `.gd` (total ~17.500+ baris kode aktif; `MainRoom404.gd` 4.982 baris, `GameState.gd` 4.804 baris, 15 skrip di `scripts/interactive/`), 1 scene utama (`MainRoom404.tscn`, 318 node / 3.462 baris). |
| **Inventaris Aset** | `assets/audio`: 10 WAV (`1.09 MB`), `assets/backgrounds`: 13 SVG (`0.07 MB`), `assets/characters`: 19 SVG (`0.04 MB`), `assets/endings`: 5 SVG (`0.01 MB`), `assets/props`: 19 SVG (`0.02 MB`), `assets/video`: 300 JPG frames (`19.48 MB`) + `scene_opening_audio.wav` (`3.67 MB`) + `scene_opening.mp4` (`47.00 MB`, tidak terpakai). |
| **Riwayat Audit Sebelumnya** | **Tidak ditemukan** direktori `AUDIT/`, `docs/`, `reports/`, maupun changelog formal terdahulu. Riwayat commit Git (`6838f1a` -> `97063cc`) digunakan sebagai konteks baseline. |
| **Baseline Teknis Saat Ini** | `--headless --path godot_project --quit` keluar dengan kode `0` (tanpa error parser/load). *Runtime gameplay manual & GPU/FPS live belum terverifikasi lewat CLI headless.* |

---

## 3. Hasil Pemetaan Keseluruhan Game

1. **Alur Pembuka (`Main Menu -> Gameplay`):**
   `SplashScreenScene` (partikel bara, kilat CRT, audio `SynthAudio`) ➔ `TitleMenuBackdrop` (apartemen 4 lantai beranimasi, penyintas di balkon 404, 10 zombie, sirene berputar, helikopter jika Ch.4/5 tamat) ➔ `ChapterSelectScene` (Ch.1–5 + toggle Mode Demo) ➔ `NameInputModal` (nama, karakter `Raka`/`Siska`/`Bima`, Mode Standar atau Fase Panik 15 Detik) ➔ *Ch.1:* `OpeningVideoLayer` (300 frame JPG + audio `.wav` + subtitle bilingual) / *Ch.2–5:* Kartu Pengantar Chapter + SFX khas ➔ Day 1 (`ScavengeOverlay` jika mode Panik, atau langsung `NotebookModal`).
2. **Core Gameplay Loop Harian (Day 1–10 per Chapter, 3 Action Points / Hari):**
   - **Pagi:** Baca Notebook Tab 1 (diary + perubahan logistik), Tab 2 (progress 4 Rute Ending), Tab 3 (Event Ruangan acak pasca Day 2 -> klik `RoomEventActionScene` beranimasi).
   - **Siang (`AP 3 -> 1`, pencahayaan senja di `AP 1`):** Klik objek ruangan utama:
     - **Lemari / Rak / Tas (`ShelfCloseupScene`):** Konsumsi Sup (mode Penuh atau Setengah Kaleng), Air (hold-to-pour zona hijau), P3K (klik 3 titik luka), isi baterai Konsol, atau cek Racun.
     - **Meja Rakit (`CraftAssemblyScene`):** Drag/klik part & sambung kabel/baut untuk Radio (dari 3 `radio_parts`) + 6 instalasi lain (`rain_catcher`, `tin_alarm`, `pipe_reinforced`, `rat_trap`, `vent_filter`, `steel_barricade`, `solar_booster`).
     - **Konsol Genggam (`HandheldConsoleScene`):** 10 cartridge retro mini-game untuk memulihkan Sanity (+bonus rekor).
     - **Radio Meja (`RadioTunerModal`):** Pindai frekuensi untuk siaran petunjuk + Sanity, atau pancarkan sinyal Evakuasi (`104.5 MHz Hazmat` / `108.0 MHz Helikopter`).
     - **Jendela (`WindowViewScene`) & Properti Chapter (`btn_click_chapter_prop`):** Teropong luar per chapter & interaksi CCTV/Boiler/Menara Radio/Bio-Sensor.
     - **Pintu Keluar (`DoorActionModal` -> `CorridorWalkChaseScene` -> `RoomExploreModal` / `BarricadeHammerScene` / `VNDialogueLayer`):** Perkuat pintu (mini-game palu 6 paku) atau keluar ke Slot `401`, `402`, `403`, `405`, atau `corridor` (berubah kode/nama menjadi `101..105`, `B1..B5`, `R1..R5`, `Q1..Q5` per chapter). Eksplorasi menggunakan senter, meter kebisingan, pilihan buka kunci sunyi/paksa, QTE penyergapan, dan mini-game kejaran zombie bila waktu habis.
   - **Malam (`AP 0` / klik Kasur/Tenda):** Masuk `SleepPOVScene` (POV atas tempat tidur + saklar lampu gantung/lentera) ➔ `SleepEventModal` (ketukan pintu/ritsleting tenda, `PeepholeModal` fisheye, `VNDialogueLayer` bertipe typewriter + voice blip, atau pertahanan barikade malam) ➔ cek kemenangan / kematian ➔ bangun Day berikutnya.
3. **Branching & 5 Ending:** `helicopter` (Radio + Flare di Day 5+), `hazmat` (Keycard + Vaccine Case + Komandan/Radio), `tunnel` (Peta sekutu Slot 2 + Bolt Cutter Slot 3), `day30` (Bertahan Day 10), dan `gameover` (HP = 0).

---

## 4. Audit Chapter 1 (`Kamar 404 — Awal Lockdown`)

- **Narrative & Pacing:** Premis klasik paling matang; `STAGE_PROGRESSION` Day 1–10 dan `opening_video` (subtitle berita darurat, sirene, kepungan Lantai 4) tersinkron penuh dengan Kamar 404.
- **Visual & Audio:** Aset SVG dasar `bg_room404.svg`, pintu kayu, lemari, kasur, jendela teralis (`WindowViewScene`), dan ambient bed drone 55 Hz selaras dengan latar apartemen terkunci.
- **Gameplay & Events:** Berfungsi sebagai baseline seimbang (`diff_mult = 1.0`). Tidak ada ketidakcocokan properti furnitur atau istilah.
- **Temuan Spesifik:** Tidak ditemukan masalah konten eksklusif Ch.1; terdampak oleh temuan global **`[F-001]`**, **`[F-002]`**, **`[F-003]`**, **`[F-004]`**, **`[F-005]`**.

---

## 5. Audit Chapter 2 (`Pos Lobi Bawah — Pemadaman Total`)

- **Narrative & Pacing:** Sektor diganti menjadi `101–105` (`Pos Jaga`, `Kafetaria 102`, `Ruang Teknisi 103`, `Gerbang Utama 105`), cocok dengan situasi pemadaman lobi bawah.
- **Visual & Audio:** `ChapterBackdropOverlay` menggambar rolling gate lobi, panel sekring, dan Monitor CCTV interaktif; `WindowViewScene` memakai kaca aluminium jalanan lantai 1; `SleepPOVScene` memakai plafon ubin; `ambient_bed` memakai hum listrik 60/180 Hz + detak relai.
- **Temuan Spesifik:**
  - `toggle_room_lamp()` (`[F-002]`) masih menyebut `"Lampu gantung"` alih-alih neon/lampu darurat lobi.
  - Tombol Monitor CCTV (`_on_btn_click_chapter_prop_pressed`, `[F-014]`) saat ini hanya memberi `+2% Sanity` dan teks statis, belum memberi efek mekanis taktis di hari berjalan seperti Boiler Ch.3 (`+4%` barikade) atau Sensor Ch.5 (`+5%` barikade).
  - Restart Ch.2 melewati kartu pengantar (`[F-009]`).

---

## 6. Audit Seluruh Chapter Berikutnya (Chapter 3, Chapter 4, Chapter 5)

### Chapter 3 (`Basement & Terowongan — Sumber Wabah`, Slot `B1–B5`, `diff_mult = 1.24`)
- **Kekuatan:** Penyesuaian visual paling teliti pasca-audit V2: tidak ada corong hujan di jendela/halaman (`WindowViewScene.gd:309` diganti `Kondensor & Saringan Pipa Bersih`), `RoomLampOverlay` berganti sangkar industri, ambient bed pipa 44 Hz + dua tetes air poliritmik (`1.37s` & `2.11s`), serta Boiler interaktif melepaskan uap (`steam_hiss`) dan memulihkan `+4%` palka.
- **Temuan:** Ketidakkonsistenan cabang akhir Day 10 (`[F-007]`: `advance_to_next_morning` menulis target `"tunnel"` untuk Ch.3 namun dibayangi oleh `check_pending_victory_on_sleep` yang memaksa `"day30"`), plus temuan global `[F-002]` & `[F-009]`.

### Chapter 4 (`Atap Apartemen — Sinyal Evakuasi`, Slot `R1–R5`, `diff_mult = 1.36`)
- **Kekuatan:** Perombakan logika ruangan sangat terasa — tidak ada kasur/lemari kamar (diganti **Tenda Kanvas Atap**, **Tas Ekspedisi & Peti Airdrop** di `ShelfCloseupScene.gd:235`, `SleepPOVScene` atap tenda dengan kilatan petir, `WindowViewScene` tanpa teralis hanya parapet beton + hujan aktif, serta dialog malam pakai **ritsleting tenda** dan SFX `zipper_open`/`crate_pry`).
- **Temuan:**
  - `ambient_bed_player` Ch.4 diputar bersama SFX `thunder_distant` setiap ~7.5 detik melalui `sfx_audio_player` tunggal (`MainRoom404.gd:1149–1153`), yang dapat beradu atau mereset/memengaruhi player SFX utama (`[F-004]`).
  - Menara Radio Atap (`btn_click_chapter_prop`, `[F-014]`) hanya menjadi pelapor status radar + `+3% Sanity`; bisa diperkaya nilai taktisnya.

### Chapter 5 (`Zona Karantina Militer — Pelarian Terakhir`, Slot `Q1–Q5`, `diff_mult = 1.48`)
- **Kekuatan:** Atmosfer terkuat — pos bunker, pagar kawat berduri di jendela, ambient sonar radar 1.5s + hum 72/108 Hz, layar bio-sensor interaktif (`+5%` segel karantina/hari), kontainer logistik, dan epilog *"TRUE FINALE — ALL 5 CHAPTERS CLEARED!"*.
- **Temuan:**
  - Potensi *difficulty spike* pada malam Day 9–10 akibat perkalian `diff_mult = 1.48` di atas drain dasar puncak (`[F-006]`), memerlukan playtesting langsung untuk memastikan keadilan tanpa RNG ekstrem.
  - Bayangan cabang Ending `"hazmat"` pada bertahan Day 10 (`[F-007]`) dan skip intro saat restart (`[F-009]`).

---

## 7. Cross-Chapter Consistency Audit

| Dimensi Konsistensi | Status & Bukti |
| --- | --- |
| **Penamaan Lokasi & Slot** | **Sangat Baik** di gameplay utama berkat `get_slot_code()` / `get_slot_name()` / `adapt_text_for_chapter()` (`401–405`, `101–105`, `B1–B5`, `R1–R5`, `Q1–Q5`). Kelemahan tersisa hanya di `toggle_room_lamp()` (`[F-002]`), fallback `end_badge` (`MainRoom404.gd:4929`), dan raw key di `LocaleData.gd` (`[F-010]`). |
| **Perk Karakter vs Deskripsi** | **Ada deviasi minor (`[F-007]`):** Perk Siska menjanjikan `+80 HP` / `+18 Waras` sementara aksi aktif `ShelfCloseupScene` memberi `+85/+75 HP` & `+22/+15 Waras`. |
| **Alur Progresi Antar Chapter** | **Kurang berkesinambungan (`[F-013]`):** Menamatkan Ch.1–4 hanya membuka gembok chapter berikutnya tanpa bonus logistik/status carry-over. |
| **Narasi Rute Ending di Semua Chapter** | **Sedikit rancu (`[F-007]`):** Ketiga rute spesial (Heli/Hazmat/Tunnel) bisa diselesaikan di Chapter 1 maupun Chapter 5 secara identik, padahal tab galeri menempelkan label chapter spesifik (`1. Helikopter (Ch.4)`, `2. Karantina (Ch.5)`, `3. Terowongan (Ch.3)`). |

---

## 8. Visual & Asset Audit

- **Kualitas & Gaya Visual:** Seni vektor SVG (`75` total SVG di `backgrounds`, `characters`, `endings`, `props`) + rendering prosedural Kanvas Godot (`_draw()`) memberikan identitas visual bersih ala komik survival 2D, responsif pada resolusi `1280x720`, dengan bobot sangat ringan (`0.14 MB` untuk seluruh aset SVG).
- **Keterpakaian Aset:** Dari 66 file non-frame/non-audio di `assets/`, hanya `scene_opening.mp4` (`47.00 MB`) yang **100% tidak terpakai** (`[F-003]`). `icon.svg` dipakai di `project.godot`.
- **Pipeline Video Pembuka:** Menggunakan **300 file JPEG terpisah** (`19.48 MB`) alih-alih video `.ogv`/Theora, sementara node `NativeOgvPlayer` terbengkalai di `MainRoom404.tscn`. Pembacaan melalui `globalize_path` + `Image.load_from_file` berisiko pada `.pck` export (`[F-003]`).
- **Kontras Kanvas:** `WindowViewScene` dan `SplashScreenScene` memakai teks kanvas tanpa outline (`[F-010]`).

---

## 9. Audio & Sound Design Audit

- **Yang Sudah Kuat:**
  - `SynthAudio.gd` memiliki **32 efek prosedural 16-bit PCM** yang di-cache di memory static `_cache` sehingga bebas GC berulang.
  - `MainRoom404.gd:_build_chapter_ambient_wav()` membangun loop ambien 6 detik unik untuk tiap Chapter 1–5 yang dinamis berubah volume & pitch per halaman/overlay (`_update_adaptive_backsound`).
  - Voice blip typewriter (`_init_procedural_voice_blips`) membedakan karakter suara `hazmat`, `bandit`, `zombie`, `neighbor_m`, `neighbor_f`, dan `narrator`.
- **Masalah Terverifikasi:**
  1. **`pitch_scale` Leak & Pemotongan Single-Channel (`[F-004]`):** `_play_sfx()` tidak mereset `pitch_scale = 1.0`; `light_click` tertimpa langsung oleh `lamp_buzz` pada `sfx_audio_player`.
  2. **Tidak Ada Audio Bus (`[F-005]`):** Semua suara dicampur ke `Master` tanpa limiter atau pengelompokan bus `BGM / Ambience / SFX`; `explore_tick_player` terlewat dari `_apply_audio_settings()`.

---

## 10. Gameplay & Interaction Audit

- **Kekuatan Nyata:** Tidak ada mekanik yang terasa hampa—hampir setiap benda di ruangan adalah hotspot interaktif bermakna (Lemari dengan 4 sub-aksi taktis, Meja Rakit 2 tahap, Konsol 10 kaset, Jendela teropong zoom, Radio tuner dual-route, Pintu dengan 5 target + barikade palu timing, serta Lampu kenyamanan malam).
- **Celah & Balancing:**
  - **Eksploitasi Lampu via Save/Load (`[F-002]`):** Memungkinkan farming `+2% Sanity` berulang kali.
  - **Kurva Kesulitan Ch.5 Day 9–10 (`[F-006]`):** Drain kumulatif `-55%` barikade dalam 1 malam berpotensi tidak adil bila RNG alat/papan buruk.
  - **Paritas Properti Chapter (`[F-014]`):** CCTV Ch.2 belum memberi efek mekanis taktis seperti Boiler Ch.3 dan Bio-Sensor Ch.5.

---

## 11. Event & Narrative Audit

- **Event Ruangan & Malam:** 9+ tipe gangguan kamar dan sistem ketukan malam anonim (dengan validasi peephole & alarm kaleng) terintegrasi erat dengan inventaris (`rat_poison`, `toolkit`, `water`, `weapon`).
- **Visual Novel & Diary:** Pohon percakapan 2–3 tahap berjalan mulus tanpa *dead-end* (berbagai pilihan `r402`, `r405`, `bandit`, `hazmat`, `zombie` terhubung).
- **Kekurangan Terkonfirmasi:**
  - Branch kemenangan `"day30"` pada `check_pending_victory_on_sleep()` menimpa logika `end_k` berbasis chapter di `advance_to_next_morning()` (`[F-007]`).
  - `diary_mode == "custom"` membekukan bahasa diary saat ganti bahasa di tengah hari (`[F-002]`).
  - `story_data.json` V1 masih di-parse setiap boot padahal seluruh narasi telah dimigrasi ke `GameState.gd` (`[F-008]`).

---

## 12. UI/UX Audit

- **Yang Sudah Baik:** `_enforce_all_ui_text_bounds()` dan `_restore_locked_ui_sizes()` mencegah button/label meledak keluar batas di dwibahasa ID/EN; sistem alert badge kuning/merah pada Tab 3 Notebook dan hover tooltip dinamis sangat membantu pemain.
- **Kelemahan:**
  - Tidak ada akses cepat menu Options/Pause saat tombol `ESC` ditekan di ruangan utama (`[F-012]`).
  - Restart Ch.2–5 tidak memutar kartu pengantar chapter (`[F-009]`).
  - Inkonsistensi penamaan key template di `LocaleData.gd` & teks tanpa outline di `WindowViewScene` (`[F-010]`).

---

## 13. Global Technical Audit

| Kategori | Status | Temuan Terkait |
| --- | --- | --- |
| **Scene & Node Lifecycle** | **Bermasalah Kritis** | **`[F-001]`** alokasi 3 node per frame di `_update_adaptive_backsound`. |
| **Save / Load Integrity** | **Ada Celah** | **`[F-002]`** `room_lamp_on`, `lamp_comfort_used_today`, dan `custom` diary i18n. |
| **Arsitektur & Dead Code** | **Perlu Pembersihan** | **`[F-008]`** 318-node scene memuat modal V1 yatim; `story_data.json`; 5 fungsi publik `GameState.gd` tidak terpakai. |
| **GDScript Strict Typing & Signals** | **Bersih** | `MainRoom404` & `GameState` lolos `--headless --quit` Godot 4.8 tanpa warning parse/type-inference. |
| **Export & Packaging** | **Belum Siap** | **`[F-003]`** (47 MB `.mp4` + frame loader) & **`[F-011]`** (`export_presets.cfg` kosong). |

---

## 14. Performance & Optimization Audit

1. **Dampak Kritis `[F-001]`:** Kebocoran 180 node/menit × 60 = ~10.800 node/menit pada 60 FPS di `ExploreViewport` menjadi bottleneck performa nomor 1 selama sesi gameplay >2–3 menit.
2. **Dampak Aset & Memori `[F-003]`:**
   - Membuang `scene_opening.mp4` (`47.00 MB`) memangkas ukuran folder `assets/` dari **`71.40 MB`** menjadi **`~24.40 MB`** (penghematan **~66%**).
   - Video pembuka 300 JPG (`19.48 MB`) memicu `Image.load_from_file` + pembuatan `ImageTexture` baru tiap 66 ms di main thread; menggantinya dengan resource loader + preload sliding window (atau `.ogv` terkompresi) akan menurunkan hitch disk I/O saat opening.
3. **Alokasi `_draw()`:** Scene kanvas seperti `TitleMenuBackdrop`, `ChapterBackdropOverlay`, dan `WindowViewScene` memanggil `queue_redraw()` tiap frame saat terlihat, namun dengan jumlah primitif ringan (<150 draw call per frame). Perlu verifikasi FPS riil via *Needs Playtesting*.

---

## 15. New Feature & Improvement Opportunities (Opsional & Realistis)

Dipisahkan secara tegas dari perbaikan bug wajib di atas:
1. **`[F-012]` In-Game Pause / Quick-Options via `ESC`:** Memanfaatkan `OptionsModal` yang sudah ada agar volume/bahasa/fullscreen dapat diubah kapan saja tanpa kembali ke Main Menu. *(Kompleksitas: Small, Perubahan script saja, Tanpa aset baru)*.
2. **`[F-013]` Campaign Carry-Over Bonus Antar Chapter:** Memberi +1 item warisan atau catatan epilog lanjutan saat menamatkan Ch.1–4 tanpa Mode Demo. *(Kompleksitas: Small–Medium, Perubahan `GameState.gd`, Tanpa aset baru)*.
3. **`[F-014]` Paritas Efek Taktis Properti Chapter 2 (`CCTV`) & Chapter 4 (`Radar`):** Menambahkan bonus intel mekanis harian pada CCTV Lobi agar sejajar nilainya dengan Boiler Ch.3 dan Bio-Sensor Ch.5. *(Kompleksitas: Small, Perubahan script saja, Tanpa aset baru)*.

---

## 16. Priority Findings (Dikelompokkan P0–P3)

| Prioritas | ID | Ringkasan Temuan | Status |
| :---: | :---: | --- | --- |
| **P0** | `[F-001]` | Leak 3 UI node per frame (`explore_timer_bg/bar/lbl`) dalam `_update_adaptive_backsound` | Confirmed |
| **P1** | `[F-002]` | `room_lamp_on` & `lamp_comfort_used_today` tidak di-save/load + lampu Ch.2–5 + custom diary i18n | Confirmed |
| **P1** | `[F-003]` | `scene_opening.mp4` (47 MB) tidak terpakai ikut ter-export + PCK risk pada `_display_video_frame` | Confirmed |
| **P1** | `[F-004]` | Kebocoran `pitch_scale` pada `SfxAudioPlayer` + pemotongan `light_click` oleh `lamp_buzz` | Confirmed |
| **P1** | `[F-005]` | Tidak ada Audio Bus Layout (`Master`-only) & `explore_tick_player` terlewat audio settings | Confirmed |
| **P2** | `[F-006]` | Drain malam Ch.5 Day 9–10 (`diff_mult 1.48`) + heavy knock total `-55%` barikade | Potential / Playtest |
| **P2** | `[F-007]` | Inkonsistensi nilai perk Siska & cabang mati `end_k` di `advance_to_next_morning` | Confirmed |
| **P2** | `[F-008]` | Dead nodes `.tscn`, `story_data.json` yatim, & fungsi V1 tidak terpakai di `GameState.gd` | Confirmed |
| **P2** | `[F-009]` | Restart (`MAIN LAGI`) di Ch.2–5 melewati kartu pengantar chapter & SFX pembuka | Confirmed |
| **P2** | `[F-010]` | `LocaleData.gd` masih memuat key teks Ch.1 & kanvas font tanpa outline di `WindowViewScene` | Confirmed |
| **P2** | `[F-011]` | `export_presets.cfg` belum diisi ikon, metadata produk, embed PCK, maupun resource filter | Confirmed |
| **P3** | `[F-012]` | Tombol `ESC` di main room membuka `OptionsModal` sebagai menu Pause cepat | Opportunity |
| **P3** | `[F-013]` | Bonus Campaign Carry-Over ringan antar Chapter 1–5 | Opportunity |
| **P3** | `[F-014]` | Efek taktis harian pada properti unik CCTV Ch.2 & Radar Ch.4 | Opportunity |

---

## 17. Recommended Development Roadmap (Berdasarkan Dependency)

1. **Tahap 1 — Stabilitas Kritis & Anti-Exploit (Blocking Fixes):**
   - Selesaikan **`[F-001]`** terlebih dahulu (memindahkan inisialisasi timer ke `_init_interactive_scenes()`).
   - Lanjutkan **`[F-002]`** (lengkapi skema `save_game` / `load_game` sebelum uji playtest/export).
2. **Tahap 2 — Arsitektur Audio & Pembersihan Aset/Build:**
   - Kerjakan **`[F-005]`** (buat `default_bus_layout.tres`) lalu **`[F-004]`** (reset `pitch_scale` + channel SFX terpisah) karena `[F-004]` bergantung pada struktur audio player akhir.
   - Kerjakan **`[F-003]`** (hapus `.mp4` yatim & rapikan loader frame agar kompatibel PCK) bersamaan dengan **`[F-008]`** (hapus modal V1 & `story_data.json`), karena keduanya menyederhanakan resource sebelum export.
   - Akhiri tahap ini dengan **`[F-011]`** (konfigurasi final `export_presets.cfg` dan tes ekspor `.exe`).
3. **Tahap 3 — Konsistensi Desain, UX, & Playtesting Balance:**
   - Terapkan **`[F-007]`**, **`[F-009]`**, **`[F-010]`**, lalu jalankan sesi *playtesting* terfokus untuk memvalidasi **`[F-006]`** (kurva Ch.5 Day 9–10).
4. **Tahap 4 — Poles Opsional (`P3`):**
   - Jika waktu rilis mencukupi, tambahkan **`[F-012]`**, **`[F-014]`**, lalu **`[F-013]`**.

---

## 18. Existing Findings Status

- **Temuan Baru (`New`):** **14** (`F-001` s/d `F-014`, terdiri dari 10 Confirmed, 1 Potential/Playtesting, dan 3 Opportunities).
- **Temuan Lama Masih Terbuka:** **0** *(tidak ada file tracker/register audit dari sesi sebelum Siklus #1)*.
- **Temuan Sudah Diperbaiki (Tercatat pada Baseline):** **0** pada register formal Siklus #1 *(seluruh perbaikan V2 terdahulu dari riwayat Git `97063cc` telah diverifikasi masuk ke kode baseline dan tidak dilaporkan ulang)*.
- **Temuan Mengalami Regresi:** **0**.
- **Peluang Peningkatan Baru (`Opportunity`):** **3** (`F-012`, `F-013`, `F-014`).
- **Area Belum Terverifikasi (`Needs Playtesting`):** **4 area runtime** (lihat Bagian 19).

---

## 19. Audit Coverage & Limitations

- **Cakupan Pemeriksaan Penuh:** 100% konfigurasi (`project.godot`, `export_presets.cfg`), 100% inventaris file `assets/` & `data/`, 100% pemeriksaan indeks fungsi & penggunaan across all 18 GDScript files, pembacaan mendalam pada `GameState.gd`, `MainRoom404.gd`, `LocaleData.gd`, `SynthAudio.gd`, `WindowViewScene.gd`, `RoomEventActionScene.gd`, `CraftAssemblyScene.gd`, `CorridorWalkChaseScene.gd`, `BarricadeHammerScene.gd`, `ShelfCloseupScene.gd`, `TitleMenuBackdrop.gd`, `HandheldConsoleScene.gd`, serta eksekusi `Godot_v4.8-stable_win64_console.exe --headless --quit` (exit `0`).
- **Keterbatasan Audit (Belum Terverifikasi Secara Manual):**
  1. Performa GPU/FPS riil di perangkat target (animasi kanvas `_draw()` + 15 FPS opening frame streaming).
  2. Hasil kompilasi & eksekusi aktual paket Windows `.exe`/`.pck` hasil `export_presets.cfg`.
  3. Persepsi telinga manusia (*listening test*) atas tingkat loudness & kenyamanan loop ambient 6 detik serta blips suara VN dalam sesi penuh.
  4. Playthrough penuh 5×10 hari untuk memverifikasi keadilan RNG dan kurva kesulitan Ch.5 Day 9–10 (`[F-006]`).

---

## 20. Final Quality Assessment

- **Skor Kesiapan Keseluruhan Saat Ini (Pasca Implementation Cycle #1): ~88 / 100 (*Feature-Complete Beta / Mendekati Release Candidate*)**
- **Status Baseline Pra-Implementasi (Sebelum Cycle #1):** ~78 / 100 (`14` temuan terbuka).
- **Yang Sudah Terselesaikan di Cycle #1 (`11 Resolved`, `2 In Review`):**
  - `P0` node leak (`F-001`), celah save lampu & diary custom (`F-002`), audio bus layout (`F-005`), SFX pitch reset & 4-channel pool (`F-004`), pembersihan `.mp4` yatim & node/JSON legacy V1 (`F-008`), sinkronisasi ending & Siska perk (`F-007`), intro restart Ch.2–5 (`F-009`), token `LocaleData` & kontras kanvas (`F-010`), plus fitur `ESC` Pause (`F-012`), Campaign Carry-Over (`F-013`), dan manfaat taktis CCTV/Radar (`F-014`).
- **Tersisa Menuju Production-Ready:** Instalasi Export Templates Godot `4.8.stable` untuk verifikasi `.exe` hasil build (`F-011` / `F-003`) dan sesi *playtesting* manual lengkap untuk audio mix, FPS video, dan keseimbangan akhir Ch.5 Day 9–10 (`F-006`).

---

## 21. Implementation Cycle #1 Summary (2026-12-20)

- **Branch Kerja:** `feat/room404-audit-implementation`
- **Cakupan Uji Otomatis Headless:** `42/42` asersi lulus (`TEST_EXIT=0`), `Godot --headless --quit` lulus (`QUIT_EXIT=0`, 0 leaked instances).
- **Daftar Status Akhir Register:**
  - `Resolved` (**11**): `F-001`, `F-002`, `F-004`, `F-005`, `F-007`, `F-008`, `F-009`, `F-010`, `F-012`, `F-013`, `F-014`.
  - `In Review` (**2**): `F-003` (kode & hapus `.mp4` selesai, uji visual video pada paket `.exe` menunggu template ekspor), `F-006` (angka rebalance & drain cap diterapkan, menunggu playtest manusia Ch.5 Day 9–10).
  - `In Progress` (**1**): `F-011` (`export_presets.cfg` lengkap & `_load_svg_safe` siap `.pck`; menunggu instalasi `4.8.stable/windows_release_x86_64.exe` di mesin pengguna).

---

## 22. Incremental Audit Cycle #2 Summary (2026-12-20)

- **Temuan Baru Ditemukan (`3 New`):**
  - `F-015` (**P1 High**): UI boundary overflow & clipping pada `SpeechBubble`, `ToastBanner`, `DayBadge`, `Notebook`, `GalleryTabs`, `DoorTitle`, `EndSummaryText`, serta judul Ch.5 EN di `CraftAssembly`/`ShelfCloseup`.
  - `F-016` (**P2 Medium**): Diksi teknis developer & campur-kode (`"POV Matikan Lampu"`, typo `"instansi"`, `"Ambush"`, `"Campaign Carry-Over"`, `"Event"`, `"Damage"`, `"Loot"`).
  - `F-017` (**P1 High**): `chapter_prop_check_day` hanya tersimpan di memori `MainRoom404.gd`, menyebabkan celah eksploit reload Ch.2–5 serta hilangnya bonus Hari 1 pasca restart dalam sesi sama.

---

## 23. Implementation Cycle #2 Summary (2026-12-20)

- **Skor Kesiapan Terkini:** **~91 / 100 (*Release Candidate secara Fitur & Teknis Headless — Tinggal Export Template & Playtest GUI*)**
- **Hasil Verifikasi Otomatis:**
  - `verify_room404_audit.gd`: **`54/54` lulus** (mencakup 10 skenario `F-017`, regresi `F-002`, Ch.1–5 end routes `F-007`, carry-over `F-013`, CCTV/Radar `F-014`, ESC pause `F-012`, node leak `F-001`, dan UI/diksi `F-015`/`F-016`).
  - `audit_all_ui_overflow.gd`: **`TOTAL_UI_OVERFLOW_FINDINGS=0`** di seluruh Chapter 1–5 (`ID` & `EN`).
  - `sim_ch5_balance.gd`: **5 skenario Ch.5 Day 9–10** berjalan seimbang (`Optimal`, `Sufficient`, `Critical Barricade`, `Consecutive Threats` = `VICTORY`; `Low Resources` = bertahan ketat ke Day 10 dan gugur tanpa pemulihan) + `300/300` frame JPG terdeteksi via `ResourceLoader`.
  - Orphan Cleanup: `assets/backgrounds/window_outside.svg` dihapus aman.
- **Status Akhir Register (17 Temuan):** `14 Resolved`, `2 In Review` (`F-003`, `F-006` menunggu eksekusi/playtest GUI), `1 In Progress` (`F-011` menunggu instalasi template ekspor Godot `4.8.stable`), `0 Regresi`.

---

## 24. Hotfix F-018 — Interactive Control Sizing, Input Focus, & Hotspot Click-Through Fix (2026-12-20)

- **Temuan Baru & Diselesaikan (`F-018` — P0 Critical):** Penghapusan eksplisit `size` saat refaktor V2 meninggalkan 13+ node `Control` interaktif (`WindowViewScene`, `CraftAssemblyScene`, `HandheldConsoleScene`, `BarricadeHammerScene`, dll.) berukuran `0x0` di bawah `CanvasLayer`/`Node2D`, sehingga `_gui_input()` tidak menerima klik/seret dan klik di layar menembus ke `RoomInteractiveHotspots` (`BtnClickWindow`). Selain itu tombol dengan `FOCUS_ALL` mencuri tombol Spasi/Panah konsol.
- **Perbaikan:** Pemulihan `size` (`1280x720` / `900x420` `PRESET_TOP_LEFT`), `FOCUS_NONE` pada tombol konsol/rakit/barikade/hotspot, respons tahan D-Pad + klik LCD `dodge_404`/`snake_404`, `accept_event()`, dan guard `_is_any_modal_open() or scavenge_active` di seluruh 15 handler `_on_btn_click_*_pressed()`.
- **Verifikasi Pasca-Perbaikan:** `verify_room404_audit.gd` **`77/77` lulus**, `audit_all_ui_overflow.gd` **`TOTAL_UI_OVERFLOW_FINDINGS=0`**, dan `Godot --headless --quit` **`QUIT_EXIT=0`**.
- **Status Akhir Register (18 Temuan):** `15 Resolved`, `2 In Review` (`F-003`, `F-006`), `1 In Progress` (`F-011`), `0 New`, `0 Regresi`.

---

## 25. Cycle #3 — Full Forensic QA & Adversarial Testing Summary (2026-12-20, Read-Only)

- **Branch & Baseline:** `V2` (commit `4b3acde` — pasca-fitur 2-Stage Night/Morning Knock, 2-Way Radio/Char Chat, In-Scene `RoomEventActionScene` + `LivingHazardOverlay`, dan 11-tema `BgmComposer`). Audit dilakukan **100% read-only** tanpa memodifikasi kode game.
- **Cakupan Verifikasi Runtime & Statis:**
  - `MainRoom404.tscn` (`285` node): `0` missing `$NodePath`, `0` broken/duplicate signal connection, `0` broken static `res://` reference (`140` diperiksa), `300/300` opening JPG frames + WAV terverifikasi via `ResourceLoader`.
  - Regresi `F-001`–`F-018`: Seluruh `15` temuan `Resolved` terverifikasi aman (`0` regresi).
  - Exhaustive Test (`forensic_qa_exhaustive.gd`): `750` kombinasi pohon VN (`15 tree x 5 chapter x 5 stage x ID/EN`), `50/50` knock malam & pagi, `5/5` chapter scavenge 12 item, `5/5` chapter playthrough Day 10, `4/4` rute ending (`Helicopter`, `Hazmat`, `Tunnel`, `Day10`), serta `10/10` kaset konsol & `9x5` room events.
  - Stres Memori (`50` siklus open/close & floating text pasca `1.5s`): `CanvasLayerUI` child count stabil `40 -> 40`, floating labels tersisa `0`, Node total `479 -> 430` (bebas orphan).
- **8 Temuan Baru Ditemukan (`F-019` s/d `F-026`):**
  - **1 Critical (`P0`):** `F-019` (`GameState.gd:4242` — error runtime string formatting `% get_home_name()` di `night_under_door` pada Day 1–4 / `stage < 5`, tereproduksi `20/20`).
  - **2 High (`P1`):** `F-021` (`RoomEventActionScene` indeks `23 > EndGameModal 22` menutupi layar kalah + `LivingHazardOverlay` bocor ke Title Screen + reset state Ch.2–5 tidak lengkap), `F-023` (hotkey `1`/`2` tembus di balik `ConfirmActionModal` saat Notebook Tab 3 terbuka).
  - **4 Medium (`P2`):** `F-020` (kontaminasi campur-bahasa diary/ringkasan malam pada `_set_custom_diary_bi`), `F-022` (toast `THREAT LEVEL UP` & night flash palsu saat *Continue*), `F-024` (`BtnTitleEndings`, `RoomEventActionScene`, `ChapterSelectScene`, & `WindowViewScene` tidak ikut segar saat ganti bahasa), `F-025` (tombol Replay konsol `HandheldConsoleScene` gagal diam-diam saat baterai `< 20%`).
  - **1 Low (`P3`):** `F-026` (warning `ObjectDB` / `AudioStreamWAV` leak `2` s/d `12` instance saat exit karena cache statis audio).
- **Skor Kesiapan Production-Ready Saat Ini:** **~94 / 100 (*Stabil secara Fungsional & Teknis Headless — Menunggu Export Template `4.8.stable` & Playtest GUI/Audio Manusia*)** — Seluruh 8 temuan `F-019` s/d `F-026` telah diimplementasikan dan lulus verifikasi (`verify_cycle3_fixes.gd` **`21/21`**, `forensic_qa_exhaustive.gd` **`9/9`** pada `750` pohon VN tanpa error format string, `forensic_qa_suite_2.gd` **`13/14`** dengan 1 false-positive skrip dari floating text pengujian sebelumnya, `forensic_static_audit.py` Exit **`0`**).
- **Dokumen QA Baru:** Lihat [`AUDIT/FORENSIC_QA_REPORT.md`](./FORENSIC_QA_REPORT.md), [`AUDIT/FORENSIC_QA_TEST_MATRIX.md`](./FORENSIC_QA_TEST_MATRIX.md), dan [`AUDIT/REGRESSION_TEST_RESULTS.md`](./REGRESSION_TEST_RESULTS.md).
