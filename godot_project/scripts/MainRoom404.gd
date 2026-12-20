extends Node2D
## MainRoom404.gd
## Mengatur visual & interaksi ROOM 404 dengan 12 peningkatan evaluasi playtest:
## 1. Ketukan pintu malam Anonymous + animasi visual pintu bergetar seirama suara ketukan
## 2. Percakapan Visual Novel Bercabang 2+ Tahap (obrolan natural, tidak langsung rumus barter)
## 3. Stok awal seimbang (3 Sup & 3 Air di lemari) + balancing lapar/haus tidak boros
## 4. Tab 3 (Event) & tombol Buku Catatan menyala Kuning/Merah (Glow) saat ada event aktif
## 5. Ikon SVG inline anti-hilang di RichTextLabel (memperbaiki bug "Risiko Malam: -1 & -1")
## 6. Konfirmasi "Yakin ingin kembali ke Main Menu?" pada tombol Rumah (🏠)
## 7. Fitur Continue / Load Game di Main Menu
## 8. Layar khusus Game Over & Victory yang mengunci seluruh aktivitas kamar
## 9. Transisi siang -> malam tidak lagi melompat mendadak di tengah percakapan siang hari
## 10. Dukungan tampilan Time-Skip minggu kedua menuju Day 30

const LocaleData = preload("res://scripts/LocaleData.gd")
const SynthAudio = preload("res://scripts/interactive/SynthAudio.gd")
const SleepPOVScene = preload("res://scripts/interactive/SleepPOVScene.gd")
const CorridorWalkChaseScene = preload("res://scripts/interactive/CorridorWalkChaseScene.gd")
const HandheldConsoleScene = preload("res://scripts/interactive/HandheldConsoleScene.gd")
const CraftAssemblyScene = preload("res://scripts/interactive/CraftAssemblyScene.gd")
const BarricadeHammerScene = preload("res://scripts/interactive/BarricadeHammerScene.gd")
const ShelfCloseupScene = preload("res://scripts/interactive/ShelfCloseupScene.gd")
const TitleMenuBackdrop = preload("res://scripts/interactive/TitleMenuBackdrop.gd")
const WindowViewScene = preload("res://scripts/interactive/WindowViewScene.gd")
const RoomLampOverlay = preload("res://scripts/interactive/RoomLampOverlay.gd")
const RoomEventActionScene = preload("res://scripts/interactive/RoomEventActionScene.gd")
const LivingHazardOverlay = preload("res://scripts/interactive/LivingHazardOverlay.gd")
const SplashScreenScene = preload("res://scripts/interactive/SplashScreenScene.gd")
const ChapterSelectScene = preload("res://scripts/interactive/ChapterSelectScene.gd")
const ChapterBackdropOverlay = preload("res://scripts/interactive/ChapterBackdropOverlay.gd")
const ChapterSectorOverlay = preload("res://scripts/interactive/ChapterSectorOverlay.gd")
const BgmComposer = preload("res://scripts/interactive/BgmComposer.gd")

@onready var room_bg: Sprite2D = $RoomBackground
@onready var survivor_character: Node2D = $SurvivorCharacter
@onready var survivor_sprite: Sprite2D = $SurvivorCharacter/CharSprite
@onready var soup_sprite_1: Sprite2D = $ShelfProps/Soup1
@onready var soup_sprite_2: Sprite2D = $ShelfProps/Soup2
@onready var soup_sprite_3: Sprite2D = $ShelfProps/Soup3
@onready var water_sprite_1: Sprite2D = $ShelfProps/Water1
@onready var water_sprite_2: Sprite2D = $ShelfProps/Water2
@onready var water_sprite_3: Sprite2D = $ShelfProps/Water3
@onready var medkit_sprite: Sprite2D = $ShelfProps/Medkit1
@onready var poison_sprite: Sprite2D = $ShelfProps/Poison1
@onready var pipe_sprite: Sprite2D = $ShelfProps/Pipe1
@onready var radio_sprite: Sprite2D = $ShelfProps/Radio1
@onready var game_sprite: Sprite2D = $ShelfProps/Game1
@onready var toolkit_sprite: Sprite2D = $ShelfProps/Toolkit1
@onready var keycard_sprite: Sprite2D = $ShelfProps/Keycard1
@onready var flare_sprite: Sprite2D = $ShelfProps/Flare1
@onready var vaccine_sprite: Sprite2D = $ShelfProps/Vaccine1
@onready var cutter_sprite: Sprite2D = $ShelfProps/Cutter1
@onready var barricade_strong_sprite: Sprite2D = $ShelfProps/BarricadeStrong1
@onready var barricade_broken_sprite: Sprite2D = $ShelfProps/BarricadeBroken1
@onready var tin_alarm_sprite: Sprite2D = $ShelfProps/TinAlarm1
@onready var rain_catcher_sprite: Sprite2D = $ShelfProps/RainCatcher1
@onready var bgm_audio_player: AudioStreamPlayer = $BgmAudioPlayer
@onready var sfx_audio_player: AudioStreamPlayer = $SfxAudioPlayer
@onready var critical_vignette: TextureRect = $CanvasLayerUI/CriticalVignette
@onready var screen_flash_overlay: ColorRect = $CanvasLayerUI/ScreenFlashOverlay
@onready var room_hazard_visual: Panel = $CanvasLayerUI/RoomHazardVisual
@onready var hazard_icon_lbl: Label = $CanvasLayerUI/RoomHazardVisual/HazardIconLbl
@onready var speech_bubble: Panel = $CanvasLayerUI/SpeechBubble
@onready var speech_label: Label = $CanvasLayerUI/SpeechBubble/SpeechLabel
@onready var room_tooltip: PanelContainer = $CanvasLayerUI/RoomTooltip
@onready var tooltip_label: Label = $CanvasLayerUI/RoomTooltip/TooltipLabel

# --- HOTSPOTS OBJEK DI DALAM KAMAR 404 ---
@onready var room_hotspots: Control = $CanvasLayerUI/RoomInteractiveHotspots
@onready var btn_click_door: Button = $CanvasLayerUI/RoomInteractiveHotspots/BtnClickDoor
@onready var btn_click_pipe: Button = $CanvasLayerUI/RoomInteractiveHotspots/BtnClickPipe
@onready var btn_click_soup: Button = $CanvasLayerUI/RoomInteractiveHotspots/BtnClickSoup
@onready var btn_click_water: Button = $CanvasLayerUI/RoomInteractiveHotspots/BtnClickWater
@onready var btn_click_medkit: Button = $CanvasLayerUI/RoomInteractiveHotspots/BtnClickMedkit
@onready var btn_click_poison: Button = $CanvasLayerUI/RoomInteractiveHotspots/BtnClickPoison
@onready var btn_click_window: Button = $CanvasLayerUI/RoomInteractiveHotspots/BtnClickWindow
@onready var btn_click_radio: Button = $CanvasLayerUI/RoomInteractiveHotspots/BtnClickRadio
@onready var btn_click_game: Button = $CanvasLayerUI/RoomInteractiveHotspots/BtnClickGame
@onready var btn_click_toolkit: Button = $CanvasLayerUI/RoomInteractiveHotspots/BtnClickToolkit
@onready var btn_click_bed: Button = $CanvasLayerUI/RoomInteractiveHotspots/BtnClickBed
@onready var btn_click_character: Button = $CanvasLayerUI/RoomInteractiveHotspots/BtnClickCharacter
@onready var btn_click_hazard: Button = $CanvasLayerUI/RoomInteractiveHotspots/BtnClickHazard

# --- FASE PANIK 15 DETIK (TIER 3 SCAVENGE) ---
@onready var scavenge_overlay: Control = $CanvasLayerUI/ScavengeOverlay
@onready var scavenge_timer_lbl: Label = $CanvasLayerUI/ScavengeOverlay/ScavengeBanner/ScavengeTimerLbl
@onready var btn_scav_1: Button = $CanvasLayerUI/ScavengeOverlay/BtnScav1
@onready var btn_scav_2: Button = $CanvasLayerUI/ScavengeOverlay/BtnScav2
@onready var btn_scav_3: Button = $CanvasLayerUI/ScavengeOverlay/BtnScav3
@onready var btn_scav_4: Button = $CanvasLayerUI/ScavengeOverlay/BtnScav4
@onready var btn_scav_5: Button = $CanvasLayerUI/ScavengeOverlay/BtnScav5
@onready var btn_scav_6: Button = $CanvasLayerUI/ScavengeOverlay/BtnScav6
@onready var btn_scav_7: Button = $CanvasLayerUI/ScavengeOverlay/BtnScav7
@onready var btn_scav_8: Button = $CanvasLayerUI/ScavengeOverlay/BtnScav8

# --- TOP HUD ---
@onready var top_hud: Control = $CanvasLayerUI/TopHUD
@onready var badge_injured: PanelContainer = $CanvasLayerUI/TopHUD/StatusSymbolsBox/BadgeInjured
@onready var badge_hungry: PanelContainer = $CanvasLayerUI/TopHUD/StatusSymbolsBox/BadgeHungry
@onready var badge_thirsty: PanelContainer = $CanvasLayerUI/TopHUD/StatusSymbolsBox/BadgeThirsty
@onready var badge_stressed: PanelContainer = $CanvasLayerUI/TopHUD/StatusSymbolsBox/BadgeStressed
@onready var day_big_label: Label = $CanvasLayerUI/TopHUD/DayBadge/DayBigLabel
@onready var level_sub_label: Label = $CanvasLayerUI/TopHUD/DayBadge/LevelSubLabel
@onready var btn_open_journal: Button = $CanvasLayerUI/BtnOpenJournal
@onready var journal_alert_badge: Label = $CanvasLayerUI/BtnOpenJournal/JournalAlertBadge
@onready var toast_banner: Panel = $CanvasLayerUI/ToastBanner
@onready var toast_label: Label = $CanvasLayerUI/ToastBanner/ToastLabel

# --- MODAL VALIDASI YES / NO ---
@onready var confirm_action_modal: ColorRect = $CanvasLayerUI/ConfirmActionModal
@onready var confirm_icon_label: Label = $CanvasLayerUI/ConfirmActionModal/ConfirmCard/ConfirmIconLabel
@onready var confirm_desc_label: Label = $CanvasLayerUI/ConfirmActionModal/ConfirmCard/ConfirmDescLabel
@onready var btn_confirm_yes: Button = $CanvasLayerUI/ConfirmActionModal/ConfirmCard/BtnConfirmYes
@onready var btn_confirm_no: Button = $CanvasLayerUI/ConfirmActionModal/ConfirmCard/BtnConfirmNo

# --- MODAL AKSI PINTU (VISUAL PERSPEKTIF LORONG LANTAI 4) ---
@onready var door_action_modal: ColorRect = $CanvasLayerUI/DoorActionModal
@onready var door_card_rect: TextureRect = $CanvasLayerUI/DoorActionModal/DoorCard
@onready var door_sub_label: Label = $CanvasLayerUI/DoorActionModal/DoorCard/DoorSub
@onready var btn_toggle_weapon: Button = $CanvasLayerUI/DoorActionModal/DoorCard/BtnToggleWeapon
@onready var weapon_card_icon: TextureRect = $CanvasLayerUI/DoorActionModal/DoorCard/BtnToggleWeapon/WeaponCardIcon
@onready var btn_door_loot: Button = $CanvasLayerUI/DoorActionModal/DoorCard/BtnDoorLoot
@onready var btn_room_401: Button = $CanvasLayerUI/DoorActionModal/DoorCard/BtnRoom401
@onready var btn_room_402: Button = $CanvasLayerUI/DoorActionModal/DoorCard/BtnRoom402
@onready var btn_room_403: Button = $CanvasLayerUI/DoorActionModal/DoorCard/BtnRoom403
@onready var btn_room_405: Button = $CanvasLayerUI/DoorActionModal/DoorCard/BtnRoom405
@onready var btn_door_reinforce: Button = $CanvasLayerUI/DoorActionModal/DoorCard/BtnDoorReinforce

# --- MODAL EKSPLORASI DALAM RUANGAN (POINT & CLICK + SENTER + NOISE + ENCOUNTER) ---
@onready var room_explore_modal: ColorRect = $CanvasLayerUI/RoomExploreModal
@onready var explore_viewport: Control = $CanvasLayerUI/RoomExploreModal/ExploreViewport
@onready var explore_room_bg: TextureRect = $CanvasLayerUI/RoomExploreModal/ExploreViewport/ExploreRoomBg
@onready var btn_explore_spot_1: Button = $CanvasLayerUI/RoomExploreModal/ExploreViewport/BtnExploreSpot1
@onready var btn_explore_spot_2: Button = $CanvasLayerUI/RoomExploreModal/ExploreViewport/BtnExploreSpot2
@onready var btn_explore_spot_3: Button = $CanvasLayerUI/RoomExploreModal/ExploreViewport/BtnExploreSpot3
@onready var btn_explore_spot_4: Button = $CanvasLayerUI/RoomExploreModal/ExploreViewport/BtnExploreSpot4
@onready var stealth_dark_mask: ColorRect = $CanvasLayerUI/RoomExploreModal/ExploreViewport/StealthDarkMask
@onready var flashlight_cone: TextureRect = $CanvasLayerUI/RoomExploreModal/ExploreViewport/FlashlightCone
@onready var explore_title_lbl: Label = $CanvasLayerUI/RoomExploreModal/ExploreViewport/ExploreTopBar/ExploreTitleLbl
@onready var explore_hint_lbl: Label = $CanvasLayerUI/RoomExploreModal/ExploreViewport/ExploreTopBar/ExploreHintLbl
@onready var noise_meter_fill: ColorRect = $CanvasLayerUI/RoomExploreModal/ExploreViewport/ExploreTopBar/NoiseMeterBg/NoiseMeterFill
@onready var noise_meter_lbl: Label = $CanvasLayerUI/RoomExploreModal/ExploreViewport/ExploreTopBar/NoiseMeterBg/NoiseMeterLbl
@onready var btn_flashlight_toggle: Button = $CanvasLayerUI/RoomExploreModal/ExploreViewport/ExploreTopBar/BtnFlashlightToggle
@onready var explore_bag_lbl: Label = $CanvasLayerUI/RoomExploreModal/ExploreViewport/ExploreTopBar/ExploreBagLbl
@onready var explore_equip_lbl: Label = $CanvasLayerUI/RoomExploreModal/ExploreViewport/ExploreBottomBar/ExploreEquipLbl
@onready var btn_explore_leave: Button = $CanvasLayerUI/RoomExploreModal/ExploreViewport/ExploreBottomBar/BtnExploreLeave
@onready var lock_choice_popup: Panel = $CanvasLayerUI/RoomExploreModal/ExploreViewport/LockChoicePopup
@onready var lock_title_lbl: Label = $CanvasLayerUI/RoomExploreModal/ExploreViewport/LockChoicePopup/LockTitleLbl
@onready var lock_desc_lbl: Label = $CanvasLayerUI/RoomExploreModal/ExploreViewport/LockChoicePopup/LockDescLbl
@onready var btn_lock_use_tool: Button = $CanvasLayerUI/RoomExploreModal/ExploreViewport/LockChoicePopup/BtnLockUseTool
@onready var btn_lock_force: Button = $CanvasLayerUI/RoomExploreModal/ExploreViewport/LockChoicePopup/BtnLockForce
@onready var encounter_overlay: ColorRect = $CanvasLayerUI/RoomExploreModal/ExploreViewport/EncounterOverlay
@onready var encounter_sprite: TextureRect = $CanvasLayerUI/RoomExploreModal/ExploreViewport/EncounterOverlay/EncounterSprite
@onready var encounter_title: Label = $CanvasLayerUI/RoomExploreModal/ExploreViewport/EncounterOverlay/EncounterBox/EncounterTitle
@onready var encounter_timer_fill: ColorRect = $CanvasLayerUI/RoomExploreModal/ExploreViewport/EncounterOverlay/EncounterBox/EncounterTimerBg/EncounterTimerFill
@onready var encounter_timer_lbl: Label = $CanvasLayerUI/RoomExploreModal/ExploreViewport/EncounterOverlay/EncounterBox/EncounterTimerBg/EncounterTimerLbl
@onready var encounter_desc: RichTextLabel = $CanvasLayerUI/RoomExploreModal/ExploreViewport/EncounterOverlay/EncounterBox/EncounterDesc
@onready var btn_enc_pipe: Button = $CanvasLayerUI/RoomExploreModal/ExploreViewport/EncounterOverlay/EncounterBox/BtnEncPipe
@onready var btn_enc_distract: Button = $CanvasLayerUI/RoomExploreModal/ExploreViewport/EncounterOverlay/EncounterBox/BtnEncDistract
@onready var btn_enc_force: Button = $CanvasLayerUI/RoomExploreModal/ExploreViewport/EncounterOverlay/EncounterBox/BtnEncForce

# --- MODAL BUKU CATATAN 60 SECONDS! (3 TAB) ---
@onready var notebook_modal: ColorRect = $CanvasLayerUI/NotebookModal
@onready var book_day_header: Label = $CanvasLayerUI/NotebookModal/BookGraphic/DayHeaderLabel
@onready var book_page_body: RichTextLabel = $CanvasLayerUI/NotebookModal/BookGraphic/PageBodyText
@onready var book_bottom_icons: Label = $CanvasLayerUI/NotebookModal/BookGraphic/BottomIconsLabel
@onready var btn_book_action_1: Button = $CanvasLayerUI/NotebookModal/BookGraphic/BtnBookAction1
@onready var btn_book_action_2: Button = $CanvasLayerUI/NotebookModal/BookGraphic/BtnBookAction2
@onready var btn_tab_1: Button = $CanvasLayerUI/NotebookModal/BookGraphic/BtnTab1
@onready var btn_tab_2: Button = $CanvasLayerUI/NotebookModal/BookGraphic/BtnTab2
@onready var btn_tab_3: Button = $CanvasLayerUI/NotebookModal/BookGraphic/BtnTab3

# --- MODAL EVENT TIDUR MALAM (ANONYMOUS + ANIMASI KETUKAN) ---
@onready var sleep_event_modal: ColorRect = $CanvasLayerUI/SleepEventModal
@onready var sleep_box: Panel = $CanvasLayerUI/SleepEventModal/SleepBox
@onready var sleep_title_label: Label = $CanvasLayerUI/SleepEventModal/SleepBox/SleepTitle
@onready var knock_visual_icon: Label = $CanvasLayerUI/SleepEventModal/SleepBox/KnockVisualIcon
@onready var sleep_desc_label: RichTextLabel = $CanvasLayerUI/SleepEventModal/SleepBox/SleepDesc
@onready var btn_knock_open: Button = $CanvasLayerUI/SleepEventModal/SleepBox/BtnKnockOpen
@onready var btn_knock_peek: Button = $CanvasLayerUI/SleepEventModal/SleepBox/BtnKnockPeek
@onready var btn_knock_keep_closed: Button = $CanvasLayerUI/SleepEventModal/SleepBox/BtnKnockKeepClosed
@onready var knock_audio_player: AudioStreamPlayer = $CanvasLayerUI/SleepEventModal/KnockAudioPlayer

# --- LAYER DIALOG VISUAL NOVEL BERCABANG ---
@onready var vn_dialogue_layer: Control = $CanvasLayerUI/VNDialogueLayer
@onready var vn_visitor_sprite: TextureRect = $CanvasLayerUI/VNDialogueLayer/VNVisitorSprite
@onready var vn_speaker_name: Label = $CanvasLayerUI/VNDialogueLayer/VNSpeakerName
@onready var vn_dialogue_text: RichTextLabel = $CanvasLayerUI/VNDialogueLayer/VNDialogueBox/VNDialogueText
@onready var btn_vn_choice_1: Button = $CanvasLayerUI/VNDialogueLayer/VNDialogueBox/VNChoicesBox/BtnVNChoice1
@onready var btn_vn_choice_2: Button = $CanvasLayerUI/VNDialogueLayer/VNDialogueBox/VNChoicesBox/BtnVNChoice2
@onready var btn_vn_choice_3: Button = $CanvasLayerUI/VNDialogueLayer/VNDialogueBox/VNChoicesBox/BtnVNChoice3

# --- MENU AWAL, CONTINUE, OPTIONS, CREDITS, GALERI, CRAFTING, & VIDEO OPENING ---
@onready var title_screen_layer: Control = $CanvasLayerUI/TitleScreenLayer
@onready var btn_title_continue: Button = $CanvasLayerUI/TitleScreenLayer/SignpostContainer/BtnTitleContinue
@onready var btn_title_endings: Button = $CanvasLayerUI/TitleScreenLayer/SignpostContainer/BtnTitleEndings
@onready var name_input_modal: ColorRect = $CanvasLayerUI/NameInputModal
@onready var name_line_edit: LineEdit = $CanvasLayerUI/NameInputModal/NameBox/NameLineEdit
@onready var btn_char_raka: Button = $CanvasLayerUI/NameInputModal/NameBox/BtnCharRaka
@onready var btn_char_siska: Button = $CanvasLayerUI/NameInputModal/NameBox/BtnCharSiska
@onready var btn_char_bima: Button = $CanvasLayerUI/NameInputModal/NameBox/BtnCharBima
@onready var char_bonus_desc: Label = $CanvasLayerUI/NameInputModal/NameBox/CharBonusDesc
@onready var btn_toggle_scavenge_mode: Button = $CanvasLayerUI/NameInputModal/NameBox/BtnToggleScavengeMode
@onready var options_backdrop: ColorRect = $CanvasLayerUI/OptionsBackdrop
@onready var options_modal: Panel = $CanvasLayerUI/OptionsModal
@onready var bgm_vol_label: Label = $CanvasLayerUI/OptionsModal/BgmVolLabel
@onready var bgm_slider: HSlider = $CanvasLayerUI/OptionsModal/BgmSlider
@onready var sfx_vol_label: Label = $CanvasLayerUI/OptionsModal/SfxVolLabel
@onready var sfx_slider: HSlider = $CanvasLayerUI/OptionsModal/SfxSlider
@onready var btn_opt_fullscreen: Button = $CanvasLayerUI/OptionsModal/BtnOptFullscreen
@onready var credits_modal: ColorRect = $CanvasLayerUI/CreditsModal
@onready var endings_gallery_modal: ColorRect = $CanvasLayerUI/EndingsGalleryModal
@onready var gallery_header: Label = $CanvasLayerUI/EndingsGalleryModal/GalleryCard/GalleryHeader
@onready var btn_gal_tab_1: Button = $CanvasLayerUI/EndingsGalleryModal/GalleryCard/BtnGalTab1
@onready var btn_gal_tab_2: Button = $CanvasLayerUI/EndingsGalleryModal/GalleryCard/BtnGalTab2
@onready var btn_gal_tab_3: Button = $CanvasLayerUI/EndingsGalleryModal/GalleryCard/BtnGalTab3
@onready var btn_gal_tab_4: Button = $CanvasLayerUI/EndingsGalleryModal/GalleryCard/BtnGalTab4
@onready var btn_gal_tab_5: Button = $CanvasLayerUI/EndingsGalleryModal/GalleryCard/BtnGalTab5
@onready var gallery_art_rect: TextureRect = $CanvasLayerUI/EndingsGalleryModal/GalleryCard/GalleryArtFrame/GalleryArtRect
@onready var gallery_lock_stamp: Label = $CanvasLayerUI/EndingsGalleryModal/GalleryCard/GalleryArtFrame/GalleryLockStamp
@onready var gallery_ending_title: Label = $CanvasLayerUI/EndingsGalleryModal/GalleryCard/GalleryEndingTitle
@onready var gallery_ending_desc: RichTextLabel = $CanvasLayerUI/EndingsGalleryModal/GalleryCard/GalleryEndingDesc
@onready var opening_video_layer: ColorRect = $CanvasLayerUI/OpeningVideoLayer
@onready var video_frame_rect: TextureRect = $CanvasLayerUI/OpeningVideoLayer/VideoFrameRect
@onready var opening_audio_player: AudioStreamPlayer = $CanvasLayerUI/OpeningVideoLayer/OpeningAudioPlayer
@onready var btn_skip_video: Button = $CanvasLayerUI/OpeningVideoLayer/BtnSkipVideo
@onready var opening_subtitle_lbl: Label = $CanvasLayerUI/OpeningVideoLayer/OpeningSubtitleLbl
@onready var voice_blip_player: AudioStreamPlayer = $VoiceBlipPlayer
@onready var time_phase_label: Label = $CanvasLayerUI/TopHUD/DayBadge/TimePhaseLabel
@onready var btn_title_lang: Button = $CanvasLayerUI/TitleScreenLayer/BtnTitleLang
@onready var btn_opt_lang: Button = $CanvasLayerUI/OptionsModal/BtnOptLang
@onready var floating_text_layer: Control = $CanvasLayerUI/FloatingTextLayer

# --- MICRO-SCENES INTERAKTIF: LUBANG INTIP, JENDELA, RADIO TUNER ---
@onready var peephole_modal: ColorRect = $CanvasLayerUI/PeepholeModal
@onready var peep_title: Label = $CanvasLayerUI/PeepholeModal/PeepTitle
@onready var peep_viewport: Control = $CanvasLayerUI/PeepholeModal/PeepViewport
@onready var peep_corridor_bg: TextureRect = $CanvasLayerUI/PeepholeModal/PeepViewport/PeepCorridorBg
@onready var peep_npc_sprite: TextureRect = $CanvasLayerUI/PeepholeModal/PeepViewport/PeepNpcSprite
@onready var peep_floor_note: Label = $CanvasLayerUI/PeepholeModal/PeepViewport/PeepFloorNote
@onready var peep_bezel_mask: TextureRect = $CanvasLayerUI/PeepholeModal/PeepViewport/PeepBezelMask
@onready var peep_sub_label: Label = $CanvasLayerUI/PeepholeModal/PeepSubLabel
@onready var btn_close_peephole: Button = $CanvasLayerUI/PeepholeModal/BtnClosePeephole

@onready var window_modal: ColorRect = $CanvasLayerUI/WindowModal
@onready var window_title: Label = $CanvasLayerUI/WindowModal/WindowCard/WindowTitle
@onready var window_viewport: Control = $CanvasLayerUI/WindowModal/WindowCard/WindowViewport
@onready var win_rain_badge: Label = $CanvasLayerUI/WindowModal/WindowCard/WindowViewport/WinRainBadge
@onready var window_obs_label: RichTextLabel = $CanvasLayerUI/WindowModal/WindowCard/WindowObsLabel
@onready var btn_close_window: Button = $CanvasLayerUI/WindowModal/WindowCard/BtnCloseWindow

@onready var radio_tuner_modal: ColorRect = $CanvasLayerUI/RadioTunerModal
@onready var radio_title: Label = $CanvasLayerUI/RadioTunerModal/RadioCard/RadioTitle
@onready var radio_freq_lcd: Label = $CanvasLayerUI/RadioTunerModal/RadioCard/RadioScreenPanel/RadioFreqLcd
@onready var radio_target_lbl: Label = $CanvasLayerUI/RadioTunerModal/RadioCard/RadioScreenPanel/RadioTargetLbl
@onready var radio_signal_fill: ColorRect = $CanvasLayerUI/RadioTunerModal/RadioCard/RadioScreenPanel/RadioSignalBg/RadioSignalFill
@onready var radio_info_text: RichTextLabel = $CanvasLayerUI/RadioTunerModal/RadioCard/RadioScreenPanel/RadioInfoText
@onready var radio_slider: HSlider = $CanvasLayerUI/RadioTunerModal/RadioCard/RadioSlider
@onready var btn_radio_scan: Button = $CanvasLayerUI/RadioTunerModal/RadioCard/BtnRadioScan
@onready var btn_radio_lock: Button = $CanvasLayerUI/RadioTunerModal/RadioCard/BtnRadioLock
@onready var btn_radio_route_a: Button = $CanvasLayerUI/RadioTunerModal/RadioCard/BtnRadioRouteA
@onready var btn_radio_route_b: Button = $CanvasLayerUI/RadioTunerModal/RadioCard/BtnRadioRouteB
@onready var btn_close_radio: Button = $CanvasLayerUI/RadioTunerModal/RadioCard/BtnCloseRadio

# --- LAYAR GAME OVER / VICTORY TERVISUALISASI & TRANSISI HARI ---
@onready var end_game_modal: ColorRect = $CanvasLayerUI/EndGameModal
@onready var end_card_panel: Panel = $CanvasLayerUI/EndGameModal/EndCard
@onready var end_icon_label: Label = $CanvasLayerUI/EndGameModal/EndCard/EndIconLabel
@onready var end_badge_label: Label = $CanvasLayerUI/EndGameModal/EndCard/EndBadgeLabel
@onready var end_title_label: Label = $CanvasLayerUI/EndGameModal/EndCard/EndTitleLabel
@onready var end_scene_art: TextureRect = $CanvasLayerUI/EndGameModal/EndCard/EndSceneArt
@onready var end_steps_panel: RichTextLabel = $CanvasLayerUI/EndGameModal/EndCard/EndStepsPanel
@onready var end_summary_text: RichTextLabel = $CanvasLayerUI/EndGameModal/EndCard/EndSummaryText
@onready var day_transition_layer: ColorRect = $CanvasLayerUI/DayTransitionLayer
@onready var day_intro_box: Control = $CanvasLayerUI/DayTransitionLayer/DayIntroBox
@onready var day_intro_title: Label = $CanvasLayerUI/DayTransitionLayer/DayIntroBox/DayIntroTitle
@onready var day_intro_sub: Label = $CanvasLayerUI/DayTransitionLayer/DayIntroBox/DayIntroSub

@onready var room_bg_sprite: Sprite2D = $RoomBackground
@onready var menu_bg_rect: TextureRect = $CanvasLayerUI/TitleScreenLayer/MenuBackground
@onready var book_graphic_rect: TextureRect = $CanvasLayerUI/NotebookModal/BookGraphic
@onready var vn_player_portrait_rect: TextureRect = $CanvasLayerUI/VNDialogueLayer/VNPlayerPortrait

var portrait_textures: Dictionary = {}
var soup_textures: Dictionary = {}
var book_textures: Dictionary = {}
var corridor_textures: Dictionary = {}
var peep_bezel_tex: Texture2D = null
var sfx_pool: Array[AudioStreamPlayer] = []
var sfx_pool_idx: int = 0
var video_frame_cache: Dictionary = {}
var voice_blip_streams: Dictionary = {}
var current_vn_voice_key: String = "hazmat"
var last_vn_vis_chars: int = 0
var voice_blip_cooldown: float = 0.0
var speech_blip_left: int = 0
var speech_blip_cooldown: float = 0.0
var radio_target_freq: float = 102.4
var radio_scanning: bool = false
var radio_scan_dir: float = 1.0
var active_peep_visual: String = "hazmat"
var peep_tremble_t: float = 0.0
var sleep_pov_scene: Control = null
var corridor_walk_scene: Control = null
var handheld_console_scene: Control = null
var craft_assembly_scene: Control = null
var barricade_hammer_scene: Control = null
var shelf_closeup_scene: Control = null
var title_menu_backdrop: Control = null
var window_view_scene: Control = null
var room_lamp_overlay: Control = null
var btn_click_lamp: Button = null
var room_event_action_scene: Control = null
var living_hazard_overlay: Control = null
var char_hazard_tween: Tween = null
var last_hazard_modal_block: bool = false
var splash_screen_scene: Control = null
var chapter_select_scene: Control = null
var chapter_backdrop_overlay: Control = null
var door_sector_overlay: Control = null
var explore_sector_overlay: Control = null
var peep_sector_overlay: Control = null
var end_sector_overlay: Control = null
var btn_click_chapter_prop: Button = null
var pending_chapter_num: int = 1
var btn_title_chapters: Button = null
var ambient_bed_player: AudioStreamPlayer = null
var ambient_bed_streams: Dictionary = {}
var ambient_bed_chapter: int = 0
var last_thunder_cycle: int = -1
var explore_time_left: float = 26.0
const EXPLORE_MAX_TIME: float = 26.0
var explore_timer_active: bool = false
var explore_tick_cd: float = 0.0
var explore_timer_bg: Panel = null
var explore_timer_bar: ColorRect = null
var explore_timer_lbl: Label = null
var explore_tick_player: AudioStreamPlayer = null
var goal_hint_banner: Panel = null
var goal_hint_label: Label = null
var pending_walk_visit_res: Dictionary = {}
var npc_textures: Dictionary = {}
var char_state_textures: Dictionary = {}
var ending_textures: Dictionary = {}
var sfx_streams: Dictionary = {}
var bgm_stream: AudioStream = null
var current_bgm_theme: String = ""
var active_gallery_tab: int = 0
var room_tex_morning: Texture2D = null
var room_tex_night: Texture2D = null
var pending_confirm_action: String = ""
var locked_ui_controls: Array[Control] = []

var is_fullscreen: bool = false
var is_playing_frame_video: bool = false
var current_video_frame: int = 0
var total_video_frames: int = 300
var video_frame_timer: float = 0.0
var opening_video_elapsed: float = 0.0
const VIDEO_FPS: float = 15.0

var current_night_event: Dictionary = {}
var current_vn_tree: Dictionary = {}
var current_vn_choices: Array = []
var vn_from_sleep: bool = false
var vn_mode: String = "day_explore" # "day_explore" | "night_knock" | "morning_knock" | "radio_comms" | "char_chat"
var is_morning_knock_phase: bool = false
var vn_outcome_pending: bool = false
var flashlight_enabled: bool = true
var pending_locked_spot_idx: int = -1
var pending_char_id: String = "raka"
var pending_scavenge_mode: bool = false
var day1_onboarding_shown: bool = false
var scavenge_active: bool = false
var scavenge_time_left: float = 15.0
var scavenge_slot_keys: Array[String] = []
var scav_buttons: Array[Button] = []
var encounter_time_left: float = 7.0
var encounter_timer_resolved: bool = false
var night_flicker_time: float = 0.0
var radio_was_locked: bool = false
var radio_last_static_ms: int = 0
var last_known_health: int = 100
var last_known_night: bool = false
var last_locked_end: bool = false
var last_known_level: int = 1
var active_tooltip_getter: Callable = Callable()

const SCAVENGE_DURATION: float = 15.0
const ENCOUNTER_QTE_DURATION: float = 7.0

var toast_tween: Tween = null
var day_intro_tween: Tween = null
var knock_visual_tween: Tween = null
var event_glow_tween: Tween = null
var flash_tween: Tween = null
var speech_tween: Tween = null
var hazard_tween: Tween = null
var vn_type_tween: Tween = null

var style_tab_empty: StyleBoxEmpty = StyleBoxEmpty.new()
var style_tab_warn: StyleBoxFlat = StyleBoxFlat.new()
var style_tab_danger: StyleBoxFlat = StyleBoxFlat.new()
var style_weapon_on: StyleBoxFlat = StyleBoxFlat.new()
var style_weapon_off: StyleBoxFlat = StyleBoxFlat.new()

func _load_svg_safe(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var res: Resource = load(res_path)
		if res is Texture2D:
			return res
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var svg_str := FileAccess.get_file_as_string(abs_path)
		var img := Image.new()
		if img.load_svg_from_string(svg_str) == OK:
			return ImageTexture.create_from_image(img)
	return null

func _load_audio_safe(res_path: String) -> AudioStream:
	if ResourceLoader.exists(res_path):
		var res: Resource = load(res_path)
		if res is AudioStream:
			return res
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var stream := AudioStreamWAV.load_from_file(abs_path)
		if stream != null:
			return stream
	return null

func _vol_to_db(linear_vol: float) -> float:
	if linear_vol <= 0.001:
		return -80.0
	return linear_to_db(clampf(linear_vol, 0.001, 1.0))

func _init_audio_buses_and_pools() -> void:
	var has_bgm := AudioServer.get_bus_index(&"BGM") >= 0
	var has_amb := AudioServer.get_bus_index(&"Ambience") >= 0
	var has_sfx := AudioServer.get_bus_index(&"SFX") >= 0
	if bgm_audio_player != null and has_bgm:
		bgm_audio_player.bus = &"BGM"
	if opening_audio_player != null and has_bgm:
		opening_audio_player.bus = &"BGM"
	if ambient_bed_player != null and has_amb:
		ambient_bed_player.bus = &"Ambience"
	if has_sfx:
		for p in [sfx_audio_player, knock_audio_player, voice_blip_player, explore_tick_player]:
			if p != null:
				p.bus = &"SFX"
	if sfx_pool.is_empty():
		for i in range(4):
			var sp := AudioStreamPlayer.new()
			sp.name = "SfxPoolPlayer%d" % i
			if has_sfx:
				sp.bus = &"SFX"
			add_child(sp)
			sfx_pool.append(sp)

func _acquire_sfx_player() -> AudioStreamPlayer:
	for p in sfx_pool:
		if p != null and not p.playing:
			return p
	if not sfx_pool.is_empty():
		sfx_pool_idx = (sfx_pool_idx + 1) % sfx_pool.size()
		return sfx_pool[sfx_pool_idx]
	return sfx_audio_player

func _apply_audio_settings() -> void:
	var bgm_db := _vol_to_db(GameState.bgm_volume)
	var sfx_db := _vol_to_db(GameState.sfx_volume)
	var bgm_idx := AudioServer.get_bus_index(&"BGM")
	var amb_idx := AudioServer.get_bus_index(&"Ambience")
	var sfx_idx := AudioServer.get_bus_index(&"SFX")
	if bgm_idx >= 0:
		AudioServer.set_bus_volume_db(bgm_idx, bgm_db)
		AudioServer.set_bus_mute(bgm_idx, GameState.bgm_volume <= 0.001)
	if amb_idx >= 0:
		AudioServer.set_bus_volume_db(amb_idx, bgm_db)
		AudioServer.set_bus_mute(amb_idx, GameState.bgm_volume <= 0.001)
	if sfx_idx >= 0:
		AudioServer.set_bus_volume_db(sfx_idx, sfx_db)
		AudioServer.set_bus_mute(sfx_idx, GameState.sfx_volume <= 0.001)

	if bgm_audio_player != null:
		bgm_audio_player.volume_db = 0.0 if bgm_idx >= 0 else bgm_db
	if ambient_bed_player != null:
		ambient_bed_player.volume_db = _vol_to_db(0.22) if amb_idx >= 0 else _vol_to_db(GameState.bgm_volume * 0.22)
	if opening_audio_player != null:
		opening_audio_player.volume_db = 0.0 if bgm_idx >= 0 else bgm_db
	if sfx_audio_player != null:
		sfx_audio_player.volume_db = 0.0 if sfx_idx >= 0 else sfx_db
	if knock_audio_player != null:
		knock_audio_player.volume_db = 0.0 if sfx_idx >= 0 else sfx_db
	if explore_tick_player != null:
		explore_tick_player.volume_db = 0.0 if sfx_idx >= 0 else sfx_db
	if bgm_vol_label != null:
		bgm_vol_label.text = GameState.T("opt_bgm") % int(round(GameState.bgm_volume * 100.0))
	if sfx_vol_label != null:
		sfx_vol_label.text = GameState.T("opt_sfx") % int(round(GameState.sfx_volume * 100.0))
	if voice_blip_player != null:
		voice_blip_player.volume_db = _vol_to_db(0.48) if sfx_idx >= 0 else _vol_to_db(GameState.sfx_volume * 0.48)

func _play_sfx(sfx_key: String) -> void:
	if GameState.sfx_volume <= 0.001:
		return
	var stream: AudioStream = sfx_streams.get(sfx_key, null)
	if stream == null:
		return
	var target_player := _acquire_sfx_player()
	if target_player == null:
		return
	target_player.pitch_scale = 1.0
	target_player.stream = stream
	var sfx_idx := AudioServer.get_bus_index(&"SFX")
	target_player.volume_db = 0.0 if sfx_idx >= 0 else _vol_to_db(GameState.sfx_volume)
	target_player.play()

func _ensure_bgm_playing() -> void:
	if bgm_audio_player == null or bgm_stream == null:
		return
	if is_playing_frame_video or (opening_video_layer != null and opening_video_layer.visible) or (splash_screen_scene != null and splash_screen_scene.visible):
		return
	var bgm_idx := AudioServer.get_bus_index(&"BGM")
	bgm_audio_player.volume_db = 0.0 if bgm_idx >= 0 else _vol_to_db(GameState.bgm_volume)
	if bgm_audio_player.stream != bgm_stream:
		bgm_audio_player.stream = bgm_stream
	if not bgm_audio_player.playing:
		bgm_audio_player.play()

func _stop_bgm() -> void:
	if bgm_audio_player != null and bgm_audio_player.playing:
		bgm_audio_player.stop()

func _on_bgm_finished() -> void:
	if not is_playing_frame_video and (opening_video_layer == null or not opening_video_layer.visible):
		if bgm_audio_player != null and bgm_stream != null:
			bgm_audio_player.play()

func _init_tab_alert_styles() -> void:
	style_tab_warn.bg_color = Color(1.0, 0.82, 0.12, 0.38)
	style_tab_warn.set_border_width_all(3)
	style_tab_warn.border_color = Color(1.0, 0.86, 0.15, 1.0)
	style_tab_warn.set_corner_radius_all(6)
	style_tab_warn.shadow_color = Color(1.0, 0.8, 0.1, 0.82)
	style_tab_warn.shadow_size = 14

	style_tab_danger.bg_color = Color(0.95, 0.16, 0.16, 0.44)
	style_tab_danger.set_border_width_all(3)
	style_tab_danger.border_color = Color(1.0, 0.25, 0.25, 1.0)
	style_tab_danger.set_corner_radius_all(6)
	style_tab_danger.shadow_color = Color(1.0, 0.15, 0.15, 0.88)
	style_tab_danger.shadow_size = 16

	style_weapon_on.bg_color = Color(0.11, 0.24, 0.17, 1.0)
	style_weapon_on.set_border_width_all(3)
	style_weapon_on.border_color = Color(0.3, 0.82, 0.48, 1.0)
	style_weapon_on.set_corner_radius_all(8)

	style_weapon_off.bg_color = Color(0.18, 0.16, 0.15, 1.0)
	style_weapon_off.set_border_width_all(3)
	style_weapon_off.border_color = Color(0.45, 0.4, 0.36, 1.0)
	style_weapon_off.set_corner_radius_all(8)

func _ready() -> void:
	_init_tab_alert_styles()
	room_tex_morning = _load_svg_safe("res://assets/backgrounds/bg_room404.svg")
	room_tex_night = _load_svg_safe("res://assets/backgrounds/bg_room404_night.svg")
	room_bg_sprite.texture = room_tex_morning
	menu_bg_rect.texture = _load_svg_safe("res://assets/backgrounds/bg_main_menu.svg")
	book_graphic_rect.texture = _load_svg_safe("res://assets/props/notebook_60s.svg")
	door_card_rect.texture = _load_svg_safe("res://assets/backgrounds/corridor_floor4.svg")
	weapon_card_icon.texture = _load_svg_safe("res://assets/props/prop_pipe.svg")
	vn_player_portrait_rect.texture = _load_svg_safe("res://assets/characters/player_portrait.svg")

	poison_sprite.texture = _load_svg_safe("res://assets/props/prop_poison.svg")
	pipe_sprite.texture = _load_svg_safe("res://assets/props/prop_pipe.svg")
	radio_sprite.texture = _load_svg_safe("res://assets/props/prop_radio.svg")
	game_sprite.texture = _load_svg_safe("res://assets/props/prop_game.svg")
	toolkit_sprite.texture = _load_svg_safe("res://assets/props/prop_toolkit.svg")
	keycard_sprite.texture = _load_svg_safe("res://assets/props/prop_keycard.svg")
	flare_sprite.texture = _load_svg_safe("res://assets/props/prop_flare.svg")
	vaccine_sprite.texture = _load_svg_safe("res://assets/props/prop_vaccine.svg")
	cutter_sprite.texture = _load_svg_safe("res://assets/props/prop_cutter.svg")
	barricade_strong_sprite.texture = _load_svg_safe("res://assets/props/prop_barricade_strong.svg")
	barricade_broken_sprite.texture = _load_svg_safe("res://assets/props/prop_barricade_broken.svg")
	tin_alarm_sprite.texture = _load_svg_safe("res://assets/props/prop_tin_alarm.svg")
	rain_catcher_sprite.texture = _load_svg_safe("res://assets/props/prop_rain_catcher.svg")
	critical_vignette.texture = _load_svg_safe("res://assets/backgrounds/critical_vignette.svg")
	flashlight_cone.texture = _load_svg_safe("res://assets/backgrounds/flashlight_cone.svg")

	char_state_textures = {
		"normal": _load_svg_safe("res://assets/characters/char_raka.svg"),
		"hungry": _load_svg_safe("res://assets/characters/char_raka_hungry.svg"),
		"stressed": _load_svg_safe("res://assets/characters/char_raka_stressed.svg"),
		"injured": _load_svg_safe("res://assets/characters/char_raka_injured.svg"),
		"siska": _load_svg_safe("res://assets/characters/char_siska.svg"),
		"siska_normal": _load_svg_safe("res://assets/characters/char_siska.svg"),
		"siska_hungry": _load_svg_safe("res://assets/characters/char_siska_hungry.svg"),
		"siska_stressed": _load_svg_safe("res://assets/characters/char_siska_stressed.svg"),
		"siska_injured": _load_svg_safe("res://assets/characters/char_siska_injured.svg"),
		"bima": _load_svg_safe("res://assets/characters/char_bima.svg"),
		"bima_normal": _load_svg_safe("res://assets/characters/char_bima.svg"),
		"bima_hungry": _load_svg_safe("res://assets/characters/char_bima_hungry.svg"),
		"bima_stressed": _load_svg_safe("res://assets/characters/char_bima_stressed.svg"),
		"bima_injured": _load_svg_safe("res://assets/characters/char_bima_injured.svg")
	}
	scav_buttons = [
		btn_scav_1, btn_scav_2, btn_scav_3, btn_scav_4,
		btn_scav_5, btn_scav_6, btn_scav_7, btn_scav_8
	]
	if stealth_dark_mask != null:
		stealth_dark_mask.color = Color(0.01, 0.01, 0.02, 0.62)

	for item in GameState.ENDINGS_CATALOG:
		var eid := str(item["id"])
		ending_textures[eid] = _load_svg_safe(str(item["svg"]))

	npc_textures = {
		"hazmat": _load_svg_safe("res://assets/characters/npc_hazmat.svg"),
		"neighbor": _load_svg_safe("res://assets/characters/npc_neighbor.svg"),
		"bandit": _load_svg_safe("res://assets/characters/npc_bandit.svg"),
		"zombie": _load_svg_safe("res://assets/characters/npc_zombie.svg")
	}
	portrait_textures = {
		"raka": _load_svg_safe("res://assets/characters/player_portrait.svg"),
		"siska": _load_svg_safe("res://assets/characters/portrait_siska.svg"),
		"bima": _load_svg_safe("res://assets/characters/portrait_bima.svg")
	}
	soup_textures = {
		"id": _load_svg_safe("res://assets/props/soup.svg"),
		"en": _load_svg_safe("res://assets/props/soup_en.svg")
	}
	book_textures = {
		"id": _load_svg_safe("res://assets/props/notebook_60s.svg"),
		"en": _load_svg_safe("res://assets/props/notebook_60s_en.svg")
	}
	corridor_textures = {
		"id": _load_svg_safe("res://assets/backgrounds/corridor_floor4.svg"),
		"en": _load_svg_safe("res://assets/backgrounds/corridor_floor4_en.svg")
	}
	peep_bezel_tex = _load_svg_safe("res://assets/backgrounds/peephole_frame.svg")
	if peep_bezel_mask != null and peep_bezel_tex != null:
		peep_bezel_mask.texture = peep_bezel_tex
	_init_procedural_voice_blips()
	_init_ambient_bed_player()

	bgm_stream = BgmComposer.get_theme_stream("menu")
	current_bgm_theme = "menu"
	if bgm_stream == null:
		bgm_stream = _load_audio_safe("res://assets/audio/bgm_ambient.wav")
	sfx_streams = {
		"click": _load_audio_safe("res://assets/audio/sfx_click.wav"),
		"consume": _load_audio_safe("res://assets/audio/sfx_consume.wav"),
		"gameover": _load_audio_safe("res://assets/audio/sfx_gameover.wav"),
		"radio": _load_audio_safe("res://assets/audio/sfx_radio.wav"),
		"unlock": _load_audio_safe("res://assets/audio/sfx_unlock.wav"),
		"victory": _load_audio_safe("res://assets/audio/sfx_victory.wav"),
		"zombie": _load_audio_safe("res://assets/audio/sfx_zombie.wav")
	}
	if bgm_audio_player != null:
		bgm_audio_player.finished.connect(_on_bgm_finished)

	if bgm_slider != null:
		bgm_slider.set_value_no_signal(GameState.bgm_volume * 100.0)
	if sfx_slider != null:
		sfx_slider.set_value_no_signal(GameState.sfx_volume * 100.0)
	is_fullscreen = GameState.fullscreen_pref
	if is_fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	_apply_audio_settings()

	GameState.state_updated.connect(_on_state_updated)
	GameState.notification_triggered.connect(_show_toast)
	GameState.game_ended.connect(_on_game_ended)
	GameState.language_changed.connect(_on_language_changed)
	_setup_hotspot_hover_effects()
	_start_character_breathing()
	_start_event_alert_pulse()
	_init_interactive_scenes()
	_init_audio_buses_and_pools()
	_apply_audio_settings()
	_enforce_all_ui_text_bounds()
	_apply_language_ui()
	_on_state_updated()
	_show_title_screen()

func _enforce_all_ui_text_bounds() -> void:
	locked_ui_controls.clear()
	# 1. Cegah panel modal bocor keluar batas (clip_contents = true)
	var clip_panel_paths := [
		"CanvasLayerUI/ConfirmActionModal/ConfirmCard",
		"CanvasLayerUI/NameInputModal/NameBox",
		"CanvasLayerUI/OptionsModal",
		"CanvasLayerUI/CreditsModal/CreditsCard",
		"CanvasLayerUI/EndingsGalleryModal/GalleryCard",
		"CanvasLayerUI/SleepEventModal/SleepBox",
		"CanvasLayerUI/WindowModal/WindowCard",
		"CanvasLayerUI/RadioTunerModal/RadioCard",
		"CanvasLayerUI/RoomExploreModal/ExploreViewport/LockChoicePopup",
		"CanvasLayerUI/RoomExploreModal/ExploreViewport/EncounterOverlay/EncounterBox"
	]
	for pp in clip_panel_paths:
		var pn := get_node_or_null(pp)
		if pn is Control:
			(pn as Control).clip_contents = true

	# 2. Lebarkan KnockVisualIcon, BottomIconsLabel, DayHeaderLabel & perbaiki tata letak modal agar 0% tumpang tindih
	var confirm_card := get_node_or_null("CanvasLayerUI/ConfirmActionModal/ConfirmCard") as Control
	if confirm_card != null:
		confirm_card.position = Vector2(380.0, 205.0)
		confirm_card.size = Vector2(520.0, 300.0)
		confirm_card.clip_contents = true
	if confirm_icon_label != null:
		confirm_icon_label.position = Vector2(20.0, 14.0)
		confirm_icon_label.size = Vector2(480.0, 56.0)
	if confirm_desc_label != null:
		confirm_desc_label.position = Vector2(28.0, 74.0)
		confirm_desc_label.size = Vector2(464.0, 140.0)
		confirm_desc_label.add_theme_font_size_override("font_size", 16)
		confirm_desc_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		confirm_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		confirm_desc_label.clip_text = true
	if btn_confirm_yes != null:
		btn_confirm_yes.position = Vector2(52.0, 228.0)
		btn_confirm_yes.size = Vector2(190.0, 50.0)
	if btn_confirm_no != null:
		btn_confirm_no.position = Vector2(278.0, 228.0)
		btn_confirm_no.size = Vector2(190.0, 50.0)

	if day_intro_title != null:
		day_intro_title.position = Vector2(80.0, 250.0)
		day_intro_title.size = Vector2(1120.0, 145.0)
		day_intro_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if day_intro_sub != null:
		day_intro_sub.position = Vector2(160.0, 398.0)
		day_intro_sub.size = Vector2(960.0, 74.0)
		day_intro_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	if peep_sub_label != null:
		peep_sub_label.position = Vector2(190.0, 590.0)
		peep_sub_label.size = Vector2(900.0, 48.0)
		peep_sub_label.add_theme_font_size_override("font_size", 14)
		peep_sub_label.clip_text = true
	if btn_close_peephole != null:
		btn_close_peephole.position = Vector2(470.0, 646.0)
		btn_close_peephole.size = Vector2(340.0, 52.0)

	if door_sub_label != null:
		door_sub_label.position = Vector2(170.0, 61.0)
		door_sub_label.size = Vector2(680.0, 26.0)
		door_sub_label.add_theme_font_size_override("font_size", 12)
		door_sub_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		door_sub_label.clip_text = true
		door_sub_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if btn_toggle_scavenge_mode != null:
		btn_toggle_scavenge_mode.add_theme_font_size_override("font_size", 14)
	if btn_lock_use_tool != null:
		btn_lock_use_tool.add_theme_font_size_override("font_size", 13)
	if btn_enc_pipe != null:
		btn_enc_pipe.add_theme_font_size_override("font_size", 14)
	if btn_title_endings != null:
		btn_title_endings.add_theme_font_size_override("font_size", 17)

	if lock_desc_lbl != null:
		lock_desc_lbl.position = Vector2(24.0, 54.0)
		lock_desc_lbl.size = Vector2(472.0, 52.0)
		lock_desc_lbl.add_theme_font_size_override("font_size", 14)
		lock_desc_lbl.clip_text = true
	if char_bonus_desc != null:
		char_bonus_desc.add_theme_font_size_override("font_size", 14)
		char_bonus_desc.clip_text = true
	if window_obs_label != null:
		window_obs_label.add_theme_font_size_override("normal_font_size", 15)

	if knock_visual_icon != null:
		knock_visual_icon.position.x = 30.0
		knock_visual_icon.size.x = 700.0
		knock_visual_icon.pivot_offset = Vector2(350.0, 28.0)
	if book_bottom_icons != null:
		book_bottom_icons.add_theme_font_size_override("font_size", 13)
		book_bottom_icons.clip_text = true
		book_bottom_icons.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if book_day_header != null:
		book_day_header.add_theme_font_size_override("font_size", 22)
		book_day_header.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		book_day_header.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		book_day_header.clip_text = false
	var d_title_lbl := get_node_or_null("CanvasLayerUI/DoorActionModal/DoorCard/DoorTitle") as Label
	if d_title_lbl != null:
		d_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if end_title_label != null:
		end_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var vn_accent := get_node_or_null("CanvasLayerUI/VNDialogueLayer/VNBloodAccent") as Control
	if vn_accent != null:
		vn_accent.position.y = 450.0
	var vn_spk := get_node_or_null("CanvasLayerUI/VNDialogueLayer/VNSpeakerName") as Control
	if vn_spk != null:
		vn_spk.position.y = 458.0
	var vn_box := get_node_or_null("CanvasLayerUI/VNDialogueLayer/VNDialogueBox") as Control
	if vn_box != null:
		vn_box.position = Vector2(245.0, 492.0)
		vn_box.size = Vector2(1000.0, 216.0)
		vn_box.clip_contents = true
	if vn_dialogue_text != null:
		vn_dialogue_text.position = Vector2(24.0, 12.0)
		vn_dialogue_text.size = Vector2(951.0, 72.0)
	var vn_choices_box := get_node_or_null("CanvasLayerUI/VNDialogueLayer/VNDialogueBox/VNChoicesBox") as Control
	if vn_choices_box != null:
		vn_choices_box.position = Vector2(24.0, 86.0)
		vn_choices_box.size = Vector2(951.0, 120.0)
	for vnb in [btn_vn_choice_1, btn_vn_choice_2, btn_vn_choice_3]:
		if vnb != null:
			vnb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vnb.custom_minimum_size = Vector2(948.0, 32.0)
			vnb.size = Vector2(948.0, 32.0)
			vnb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			vnb.focus_mode = Control.FOCUS_NONE
			vnb.add_theme_font_size_override("font_size", 14)

	# 3. Aktifkan autowrap + simpan ukuran asli semua Button teks panjang agar Godot 4 tidak memperlebar paksa!
	var wrap_left_paths := [
		"CanvasLayerUI/VNDialogueLayer/VNDialogueBox/VNChoicesBox/BtnVNChoice1",
		"CanvasLayerUI/VNDialogueLayer/VNDialogueBox/VNChoicesBox/BtnVNChoice2",
		"CanvasLayerUI/VNDialogueLayer/VNDialogueBox/VNChoicesBox/BtnVNChoice3",
		"CanvasLayerUI/NotebookModal/BookGraphic/BtnBookAction1",
		"CanvasLayerUI/NotebookModal/BookGraphic/BtnBookAction2"
	]
	for lp in wrap_left_paths:
		var lb := get_node_or_null(lp) as Button
		if lb != null:
			lb.set_meta("_locked_sz", lb.size)
			lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lb.alignment = HORIZONTAL_ALIGNMENT_LEFT
			locked_ui_controls.append(lb)

	var wrap_center_paths := [
		"CanvasLayerUI/NameInputModal/NameBox/BtnCharRaka",
		"CanvasLayerUI/NameInputModal/NameBox/BtnCharSiska",
		"CanvasLayerUI/NameInputModal/NameBox/BtnCharBima",
		"CanvasLayerUI/NameInputModal/NameBox/BtnToggleScavengeMode",
		"CanvasLayerUI/NameInputModal/NameBox/BtnConfirmStartVideo",
		"CanvasLayerUI/NameInputModal/NameBox/BtnCancelName",
		"CanvasLayerUI/DoorActionModal/DoorCard/BtnToggleWeapon",
		"CanvasLayerUI/DoorActionModal/DoorCard/BtnDoorReinforce",
		"CanvasLayerUI/RoomExploreModal/ExploreViewport/LockChoicePopup/BtnLockUseTool",
		"CanvasLayerUI/RoomExploreModal/ExploreViewport/LockChoicePopup/BtnLockForce",
		"CanvasLayerUI/RoomExploreModal/ExploreViewport/LockChoicePopup/BtnLockCancel",
		"CanvasLayerUI/RoomExploreModal/ExploreViewport/EncounterOverlay/EncounterBox/BtnEncPipe",
		"CanvasLayerUI/RoomExploreModal/ExploreViewport/EncounterOverlay/EncounterBox/BtnEncDistract",
		"CanvasLayerUI/RoomExploreModal/ExploreViewport/EncounterOverlay/EncounterBox/BtnEncForce",
		"CanvasLayerUI/RoomExploreModal/ExploreViewport/ExploreBottomBar/BtnExploreLeave",
		"CanvasLayerUI/SleepEventModal/SleepBox/BtnKnockOpen",
		"CanvasLayerUI/SleepEventModal/SleepBox/BtnKnockPeek",
		"CanvasLayerUI/SleepEventModal/SleepBox/BtnKnockKeepClosed",
		"CanvasLayerUI/RadioTunerModal/RadioCard/BtnRadioScan",
		"CanvasLayerUI/RadioTunerModal/RadioCard/BtnRadioLock",
		"CanvasLayerUI/RadioTunerModal/RadioCard/BtnRadioRouteA",
		"CanvasLayerUI/RadioTunerModal/RadioCard/BtnRadioRouteB",
		"CanvasLayerUI/RadioTunerModal/RadioCard/BtnCloseRadio",
		"CanvasLayerUI/PeepholeModal/BtnClosePeephole",
		"CanvasLayerUI/WindowModal/WindowCard/BtnCloseWindow",
		"CanvasLayerUI/ConfirmActionModal/ConfirmCard/BtnConfirmYes",
		"CanvasLayerUI/ConfirmActionModal/ConfirmCard/BtnConfirmNo"
	]
	for cp in wrap_center_paths:
		var cb := get_node_or_null(cp) as Button
		if cb != null:
			cb.set_meta("_locked_sz", cb.size)
			cb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cb.alignment = HORIZONTAL_ALIGNMENT_CENTER
			locked_ui_controls.append(cb)

	var clip_single_paths := [
		"CanvasLayerUI/TitleScreenLayer/SignpostContainer/BtnTitlePlay",
		"CanvasLayerUI/TitleScreenLayer/SignpostContainer/BtnTitleContinue",
		"CanvasLayerUI/TitleScreenLayer/SignpostContainer/BtnTitleEndings",
		"CanvasLayerUI/TitleScreenLayer/SignpostContainer/BtnTitleOptions",
		"CanvasLayerUI/TitleScreenLayer/SignpostContainer/BtnTitleCredits",
		"CanvasLayerUI/TitleScreenLayer/SignpostContainer/BtnTitleQuit",
		"CanvasLayerUI/TitleScreenLayer/BtnTitleLang",
		"CanvasLayerUI/OptionsModal/BtnOptLang",
		"CanvasLayerUI/OptionsModal/BtnOptFullscreen",
		"CanvasLayerUI/NotebookModal/BtnCloseJournal",
		"CanvasLayerUI/EndingsGalleryModal/GalleryCard/BtnGalTab1",
		"CanvasLayerUI/EndingsGalleryModal/GalleryCard/BtnGalTab2",
		"CanvasLayerUI/EndingsGalleryModal/GalleryCard/BtnGalTab3",
		"CanvasLayerUI/EndingsGalleryModal/GalleryCard/BtnGalTab4",
		"CanvasLayerUI/EndingsGalleryModal/GalleryCard/BtnGalTab5",
		"CanvasLayerUI/EndingsGalleryModal/GalleryCard/BtnCloseGallery"
	]
	for sp in clip_single_paths:
		var sb := get_node_or_null(sp) as Button
		if sb != null:
			if sp.ends_with("/BtnTitlePlay"):
				sb.add_theme_font_size_override("font_size", 21)
			elif sp.contains("/SignpostContainer/"):
				sb.add_theme_font_size_override("font_size", 17)
			elif sp.contains("/BtnGalTab"):
				sb.add_theme_font_size_override("font_size", 14)
			sb.set_meta("_locked_sz", sb.size)
			sb.clip_text = true
			sb.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			locked_ui_controls.append(sb)

	var wrap_label_paths := [
		"CanvasLayerUI/NameInputModal/NameBox/CharBonusDesc",
		"CanvasLayerUI/PeepholeModal/PeepSubLabel",
		"CanvasLayerUI/WindowModal/WindowCard/WindowViewport/WinRainBadge",
		"CanvasLayerUI/NameInputModal/NameBox/Sub"
	]
	for wp in wrap_label_paths:
		var wl := get_node_or_null(wp) as Label
		if wl != null:
			wl.set_meta("_locked_sz", wl.size)
			wl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			locked_ui_controls.append(wl)

func _restore_locked_ui_sizes() -> void:
	for c in locked_ui_controls:
		if c != null and c.has_meta("_locked_sz"):
			c.size = c.get_meta("_locked_sz") as Vector2

func _init_interactive_scenes() -> void:
	var canvas_ui := $CanvasLayerUI
	var insert_idx: int = floating_text_layer.get_index() if floating_text_layer != null else canvas_ui.get_child_count()

	sleep_pov_scene = SleepPOVScene.new()
	canvas_ui.add_child(sleep_pov_scene)
	canvas_ui.move_child(sleep_pov_scene, insert_idx)
	sleep_pov_scene.sleep_chosen.connect(func(guard_mode: bool): _execute_bed_sleep(guard_mode))
	sleep_pov_scene.midnight_startle_finished.connect(_on_midnight_startle_finished)
	sleep_pov_scene.wake_finished.connect(_on_morning_wake_pov_finished)

	corridor_walk_scene = CorridorWalkChaseScene.new()
	canvas_ui.add_child(corridor_walk_scene)
	canvas_ui.move_child(corridor_walk_scene, insert_idx)
	corridor_walk_scene.walk_in_finished.connect(_on_corridor_walk_in_finished)
	corridor_walk_scene.return_safe_finished.connect(_on_corridor_return_safe_finished)
	corridor_walk_scene.chase_finished.connect(_on_corridor_chase_finished)

	handheld_console_scene = HandheldConsoleScene.new()
	canvas_ui.add_child(handheld_console_scene)
	canvas_ui.move_child(handheld_console_scene, insert_idx)
	handheld_console_scene.console_closed.connect(_on_handheld_console_closed)

	craft_assembly_scene = CraftAssemblyScene.new()
	canvas_ui.add_child(craft_assembly_scene)
	canvas_ui.move_child(craft_assembly_scene, insert_idx)
	craft_assembly_scene.workbench_closed.connect(_on_craft_workbench_closed)

	barricade_hammer_scene = BarricadeHammerScene.new()
	canvas_ui.add_child(barricade_hammer_scene)
	canvas_ui.move_child(barricade_hammer_scene, insert_idx)
	barricade_hammer_scene.barricade_finished.connect(_on_barricade_hammer_finished)
	barricade_hammer_scene.barricade_cancelled.connect(_on_barricade_hammer_cancelled)

	shelf_closeup_scene = ShelfCloseupScene.new()
	canvas_ui.add_child(shelf_closeup_scene)
	canvas_ui.move_child(shelf_closeup_scene, insert_idx)
	shelf_closeup_scene.shelf_closed.connect(_on_shelf_closeup_closed)
	shelf_closeup_scene.open_pest_event_requested.connect(_on_btn_click_hazard_pressed)

	room_event_action_scene = RoomEventActionScene.new()
	canvas_ui.add_child(room_event_action_scene)
	canvas_ui.move_child(room_event_action_scene, insert_idx)
	room_event_action_scene.action_anim_finished.connect(_on_room_event_action_anim_finished)

	living_hazard_overlay = LivingHazardOverlay.new()
	canvas_ui.add_child(living_hazard_overlay)
	if room_hazard_visual != null:
		canvas_ui.move_child(living_hazard_overlay, room_hazard_visual.get_index())

	splash_screen_scene = SplashScreenScene.new()
	canvas_ui.add_child(splash_screen_scene)
	canvas_ui.move_child(splash_screen_scene, canvas_ui.get_child_count() - 1)
	splash_screen_scene.splash_finished.connect(_on_splash_finished)
	splash_screen_scene.play_splash()

	chapter_select_scene = ChapterSelectScene.new()
	canvas_ui.add_child(chapter_select_scene)
	canvas_ui.move_child(chapter_select_scene, insert_idx)
	chapter_select_scene.chapter_selected.connect(_on_chapter_selected)
	chapter_select_scene.cancelled.connect(func(): pass)

	# Pastikan ConfirmActionModal selalu tampil di atas seluruh modal & scene interaktif!
	if confirm_action_modal != null and floating_text_layer != null:
		canvas_ui.move_child(confirm_action_modal, floating_text_layer.get_index())

	if room_bg_sprite != null:
		chapter_backdrop_overlay = ChapterBackdropOverlay.new()
		chapter_backdrop_overlay.visible = false
		add_child(chapter_backdrop_overlay)
		move_child(chapter_backdrop_overlay, room_bg_sprite.get_index() + 1)

	if room_hotspots != null:
		room_lamp_overlay = RoomLampOverlay.new()
		room_lamp_overlay.visible = false
		canvas_ui.add_child(room_lamp_overlay)
		canvas_ui.move_child(room_lamp_overlay, room_hotspots.get_index())

		btn_click_lamp = Button.new()
		btn_click_lamp.name = "BtnClickLamp"
		btn_click_lamp.position = Vector2(576.0, 0.0)
		btn_click_lamp.size = Vector2(128.0, 126.0)
		btn_click_lamp.focus_mode = Control.FOCUS_NONE
		btn_click_lamp.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var lamp_empty := StyleBoxEmpty.new()
		var lamp_hover := StyleBoxFlat.new()
		lamp_hover.bg_color = Color(1.0, 0.90, 0.45, 0.16)
		lamp_hover.border_color = Color(1.0, 0.88, 0.40, 0.72)
		lamp_hover.set_border_width_all(2)
		lamp_hover.set_corner_radius_all(10)
		btn_click_lamp.add_theme_stylebox_override("normal", lamp_empty)
		btn_click_lamp.add_theme_stylebox_override("disabled", lamp_empty)
		btn_click_lamp.add_theme_stylebox_override("focus", lamp_empty)
		btn_click_lamp.add_theme_stylebox_override("hover", lamp_hover)
		btn_click_lamp.add_theme_stylebox_override("pressed", lamp_hover)
		btn_click_lamp.pressed.connect(_on_btn_click_lamp_pressed)
		room_hotspots.add_child(btn_click_lamp)

		btn_click_chapter_prop = Button.new()
		btn_click_chapter_prop.name = "BtnClickChapterProp"
		btn_click_chapter_prop.position = Vector2(745.0, 124.0)
		btn_click_chapter_prop.size = Vector2(176.0, 78.0)
		btn_click_chapter_prop.visible = false
		btn_click_chapter_prop.focus_mode = Control.FOCUS_NONE
		btn_click_chapter_prop.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn_click_chapter_prop.add_theme_stylebox_override("normal", lamp_empty)
		btn_click_chapter_prop.add_theme_stylebox_override("disabled", lamp_empty)
		btn_click_chapter_prop.add_theme_stylebox_override("focus", lamp_empty)
		btn_click_chapter_prop.add_theme_stylebox_override("hover", lamp_hover)
		btn_click_chapter_prop.add_theme_stylebox_override("pressed", lamp_hover)
		btn_click_chapter_prop.pressed.connect(_on_btn_click_chapter_prop_pressed)
		room_hotspots.add_child(btn_click_chapter_prop)

	if title_screen_layer != null:
		title_menu_backdrop = TitleMenuBackdrop.new()
		title_screen_layer.add_child(title_menu_backdrop)
		title_screen_layer.move_child(title_menu_backdrop, 1)

		var signpost := title_screen_layer.get_node_or_null("SignpostContainer") as Control
		if signpost != null:
			signpost.position = Vector2(26.0, 135.0)
			signpost.size = Vector2(288.0, 420.0)
			var b_play := signpost.get_node_or_null("BtnTitlePlay") as Button
			if b_play != null:
				b_play.position = Vector2(8.0, 6.0)
				b_play.size = Vector2(272.0, 80.0)
				b_play.set_meta("_locked_sz", b_play.size)
			if btn_title_continue != null:
				btn_title_continue.position = Vector2(14.0, 92.0)
				btn_title_continue.size = Vector2(258.0, 44.0)
				btn_title_continue.set_meta("_locked_sz", btn_title_continue.size)

			btn_title_chapters = Button.new()
			btn_title_chapters.name = "BtnTitleChapters"
			btn_title_chapters.position = Vector2(14.0, 142.0)
			btn_title_chapters.size = Vector2(258.0, 44.0)
			btn_title_chapters.alignment = HORIZONTAL_ALIGNMENT_CENTER
			btn_title_chapters.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			btn_title_chapters.clip_text = true
			btn_title_chapters.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			btn_title_chapters.add_theme_font_size_override("font_size", 17)
			if btn_title_endings != null:
				btn_title_chapters.add_theme_color_override("font_color", Color(0.12, 0.11, 0.10, 1.0))
				btn_title_chapters.add_theme_color_override("font_hover_color", Color(0.10, 0.42, 0.18, 1.0))
				var plank_st := btn_title_endings.get_theme_stylebox("normal")
				if plank_st != null:
					btn_title_chapters.add_theme_stylebox_override("normal", plank_st)
					btn_title_chapters.add_theme_stylebox_override("hover", plank_st)
					btn_title_chapters.add_theme_stylebox_override("pressed", plank_st)
			btn_title_chapters.pressed.connect(_on_btn_title_play_pressed)
			signpost.add_child(btn_title_chapters)

			var shifted_names := [
				["BtnTitleEndings", 194.0],
				["BtnTitleOptions", 246.0],
				["BtnTitleCredits", 298.0],
				["BtnTitleQuit", 350.0]
			]
			for sb_pair in shifted_names:
				var sb := signpost.get_node_or_null(str(sb_pair[0])) as Button
				if sb != null:
					sb.position = Vector2(14.0, float(sb_pair[1]))
					sb.size = Vector2(258.0, 44.0)
					sb.set_meta("_locked_sz", sb.size)
		_refresh_title_chapter_card()
	if window_viewport != null:
		window_view_scene = WindowViewScene.new()
		window_viewport.add_child(window_view_scene)
		if win_rain_badge != null:
			window_viewport.move_child(window_view_scene, win_rain_badge.get_index())
		window_view_scene.spot_reported.connect(func(msg: String) -> void:
			if window_obs_label != null:
				window_obs_label.text = msg
		)

	if door_card_rect != null:
		door_sector_overlay = ChapterSectorOverlay.new()
		door_sector_overlay.set("overlay_mode", "door_map")
		door_card_rect.add_child(door_sector_overlay)
		door_card_rect.move_child(door_sector_overlay, 0)

	if explore_viewport != null and explore_room_bg != null:
		explore_sector_overlay = ChapterSectorOverlay.new()
		explore_sector_overlay.set("overlay_mode", "explore_room")
		explore_viewport.add_child(explore_sector_overlay)
		explore_viewport.move_child(explore_sector_overlay, explore_room_bg.get_index() + 1)

	if peep_viewport != null and peep_corridor_bg != null:
		peep_sector_overlay = ChapterSectorOverlay.new()
		peep_sector_overlay.set("overlay_mode", "peephole")
		peep_viewport.add_child(peep_sector_overlay)
		peep_viewport.move_child(peep_sector_overlay, peep_corridor_bg.get_index() + 1)

	if end_scene_art != null:
		end_sector_overlay = ChapterSectorOverlay.new()
		end_sector_overlay.set("overlay_mode", "end_overlay")
		end_scene_art.add_child(end_sector_overlay)

	if explore_viewport != null and explore_timer_bg == null:
		explore_timer_bg = Panel.new()
		explore_timer_bg.name = "ExploreTimerBg"
		explore_timer_bg.position = Vector2(24.0, 462.0)
		explore_timer_bg.size = Vector2(972.0, 26.0)
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.06, 0.07, 0.09, 0.92)
		st.border_color = Color(0.55, 0.62, 0.72, 0.85)
		st.set_border_width_all(2)
		st.set_corner_radius_all(6)
		explore_timer_bg.add_theme_stylebox_override("panel", st)
		explore_viewport.add_child(explore_timer_bg)
		if lock_choice_popup != null:
			explore_viewport.move_child(explore_timer_bg, lock_choice_popup.get_index())

		explore_timer_bar = ColorRect.new()
		explore_timer_bar.position = Vector2(3.0, 3.0)
		explore_timer_bar.size = Vector2(966.0, 20.0)
		explore_timer_bar.color = Color(0.24, 0.86, 0.48, 0.92)
		explore_timer_bg.add_child(explore_timer_bar)

		explore_timer_lbl = Label.new()
		explore_timer_lbl.position = Vector2(0.0, 0.0)
		explore_timer_lbl.size = Vector2(972.0, 26.0)
		explore_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		explore_timer_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		explore_timer_lbl.add_theme_font_size_override("font_size", 13)
		explore_timer_lbl.add_theme_color_override("font_color", Color(1.0, 0.98, 0.92, 1.0))
		explore_timer_lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 1.0))
		explore_timer_lbl.add_theme_constant_override("outline_size", 4)
		explore_timer_bg.add_child(explore_timer_lbl)

	explore_tick_player = AudioStreamPlayer.new()
	add_child(explore_tick_player)

	if top_hud != null and goal_hint_banner == null:
		goal_hint_banner = Panel.new()
		goal_hint_banner.name = "GoalHintBanner"
		goal_hint_banner.position = Vector2(332.0, 12.0)
		goal_hint_banner.size = Vector2(604.0, 48.0)
		goal_hint_banner.clip_contents = true
		goal_hint_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var g_st := StyleBoxFlat.new()
		g_st.bg_color = Color(0.07, 0.08, 0.11, 0.84)
		g_st.border_color = Color(0.88, 0.72, 0.30, 0.72)
		g_st.set_border_width_all(1)
		g_st.set_corner_radius_all(8)
		goal_hint_banner.add_theme_stylebox_override("panel", g_st)
		top_hud.add_child(goal_hint_banner)

		goal_hint_label = Label.new()
		goal_hint_label.name = "GoalHintLabel"
		goal_hint_label.position = Vector2(12.0, 3.0)
		goal_hint_label.size = Vector2(580.0, 42.0)
		goal_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		goal_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		goal_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		goal_hint_label.clip_text = true
		goal_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		goal_hint_label.add_theme_font_size_override("font_size", 13)
		goal_hint_label.add_theme_color_override("font_color", Color(0.98, 0.92, 0.66, 0.98))
		goal_hint_banner.add_child(goal_hint_label)

func _build_chapter_ambient_wav(ch_num: int) -> AudioStreamWAV:
	var c: int = clampi(ch_num, 1, 5)
	if ambient_bed_streams.has(c):
		return ambient_bed_streams[c] as AudioStreamWAV
	var sr: int = 22050
	var count: int = sr * 6
	var pcm := PackedByteArray()
	pcm.resize(count * 2)
	var brown: float = 0.0
	var rng_s: int = 40499 + c * 173
	for i in range(count):
		var t: float = float(i) / float(sr)
		rng_s = (rng_s * 1103515245 + 12345) & 0x7fffffff
		var wn: float = (float(rng_s) / 1073741824.0) - 1.0
		var sig: float = 0.0
		if c == 2:
			# Lobi Bawah: dengung listrik 60Hz/180Hz/300Hz & detak relai CCTV ganda yang terdengar jelas
			brown = clampf(brown * 0.94 + wn * 0.06, -1.0, 1.0)
			var grid_hum: float = sin(TAU * 60.0 * t) * 0.20 + sin(TAU * 180.0 * t) * 0.14 + sin(TAU * 300.0 * t) * 0.07
			var cyc2: float = fmod(t, 1.5)
			var relay_tick: float = (exp(-pow((cyc2 - 0.15) * 42.0, 2.0)) + exp(-pow((cyc2 - 0.92) * 38.0, 2.0)) * 0.7) * 0.18
			sig = (brown * 0.44 + grid_hum + relay_tick) * 0.46
		elif c == 3:
			# Basement: resonansi pipa 88Hz/176Hz & tetesan air jelas di speaker laptop
			brown = clampf(brown * 0.96 + wn * 0.04, -1.0, 1.0)
			var pipe_drone: float = sin(TAU * 88.0 * t) * 0.20 + sin(TAU * 176.0 * t) * 0.12
			var drop_a: float = fmod(t, 1.37)
			var drop_b: float = fmod(t + 0.52, 2.11)
			var drip_a: float = sin(TAU * lerpf(620.0, 980.0, minf(drop_a * 14.0, 1.0)) * drop_a) * exp(-drop_a * 22.0) * 0.28
			var drip_b: float = sin(TAU * lerpf(760.0, 1140.0, minf(drop_b * 16.0, 1.0)) * drop_b) * exp(-drop_b * 26.0) * 0.20
			sig = (brown * 0.45 + pipe_drone + drip_a + drip_b) * 0.48
		elif c == 4:
			# Atap Terbuka: derau angin bertiup bergelombang & rintik hujan jelas
			brown = clampf(brown * 0.90 + wn * 0.10, -1.0, 1.0)
			var gust: float = 0.52 + 0.32 * sin(TAU * (1.0 / 6.0) * t) + 0.16 * sin(TAU * (2.0 / 6.0) * t + 1.1)
			var rain_tex: float = wn * 0.26 + brown * 0.58 + sin(TAU * 260.0 * t) * 0.05
			sig = (rain_tex * gust + sin(TAU * 136.0 * t) * 0.08) * 0.48
		elif c == 5:
			# Zona Karantina: bunker drone + ping sonar 540Hz yang jelas
			brown = clampf(brown * 0.95 + wn * 0.05, -1.0, 1.0)
			var b_hum: float = sin(TAU * 108.0 * t) * 0.18 + sin(TAU * 216.0 * t) * 0.11
			var sonar_t: float = fmod(t, 1.5)
			var ping: float = sin(TAU * 540.0 * sonar_t) * exp(-sonar_t * 9.0) * 0.24
			sig = (brown * 0.42 + b_hum + ping) * 0.46
		else:
			# Chapter 1: Kamar 404 malam/siang hangat dengan harmonik mid-range terdengar jelas
			brown = clampf(brown * 0.96 + wn * 0.04, -1.0, 1.0)
			var drone: float = sin(TAU * 110.0 * t) * 0.18 + sin(TAU * 220.0 * t) * 0.12 + sin(TAU * 330.0 * t) * 0.06
			var env: float = 0.85 + 0.15 * sin(TAU * (1.0 / 6.0) * t)
			sig = (brown * 0.50 + drone * 0.50) * env * 0.46
		var samp: int = clampi(int(round(sig * 32767.0)), -32767, 32767)
		pcm[i * 2] = samp & 0xFF
		pcm[i * 2 + 1] = (samp >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = count
	wav.data = pcm
	ambient_bed_streams[c] = wav
	return wav

func _init_ambient_bed_player() -> void:
	ambient_bed_player = AudioStreamPlayer.new()
	if AudioServer.get_bus_index(&"Ambience") >= 0:
		ambient_bed_player.bus = &"Ambience"
	add_child(ambient_bed_player)
	ambient_bed_chapter = clampi(GameState.current_chapter, 1, 5)
	ambient_bed_player.stream = _build_chapter_ambient_wav(ambient_bed_chapter)
	var amb_idx := AudioServer.get_bus_index(&"Ambience")
	ambient_bed_player.volume_db = _vol_to_db(0.22) if amb_idx >= 0 else _vol_to_db(GameState.bgm_volume * 0.22)

func _pick_active_bgm_theme() -> String:
	if title_screen_layer != null and title_screen_layer.visible:
		if chapter_select_scene != null and chapter_select_scene.visible:
			return "tension"
		if endings_gallery_modal != null and endings_gallery_modal.visible:
			return "calm_sleep"
		if credits_modal != null and credits_modal.visible:
			return "calm_sleep"
		return "menu"
	if corridor_walk_scene != null and corridor_walk_scene.visible:
		return "tension"
	if room_explore_modal != null and room_explore_modal.visible:
		return "tension"
	if window_modal != null and window_modal.visible:
		return "tension"
	if barricade_hammer_scene != null and barricade_hammer_scene.visible:
		return "tension"
	if room_event_action_scene != null and room_event_action_scene.visible:
		return "tension"
	if handheld_console_scene != null and handheld_console_scene.visible:
		return "console"
	if craft_assembly_scene != null and craft_assembly_scene.visible:
		return "workshop"
	if shelf_closeup_scene != null and shelf_closeup_scene.visible:
		return "workshop"
	if notebook_modal != null and notebook_modal.visible:
		return "workshop"
	if sleep_pov_scene != null and sleep_pov_scene.visible:
		return "calm_sleep"
	if sleep_event_modal != null and sleep_event_modal.visible:
		return "night"
	if peephole_modal != null and peephole_modal.visible:
		return "night"
	if vn_dialogue_layer != null and vn_dialogue_layer.visible:
		return "calm_sleep"
	if GameState.is_night_time:
		return "night"
	return "day_ch%d" % clampi(GameState.current_chapter, 1, 5)

func _update_adaptive_backsound(delta: float) -> void:
	var cur_haz_block: bool = _is_any_modal_open() or scavenge_active
	if cur_haz_block != last_hazard_modal_block:
		last_hazard_modal_block = cur_haz_block
		_update_room_hazard_visual()
	if ambient_bed_player == null:
		return
	var in_cutscene: bool = is_playing_frame_video or (opening_video_layer != null and opening_video_layer.visible) or (splash_screen_scene != null and splash_screen_scene.visible)
	if in_cutscene or GameState.bgm_volume <= 0.001:
		if ambient_bed_player.playing:
			ambient_bed_player.stop()
		if GameState.bgm_volume <= 0.001 and bgm_audio_player != null and bgm_audio_player.playing:
			bgm_audio_player.stop()
		return

	var want_theme: String = _pick_active_bgm_theme()
	if want_theme != current_bgm_theme:
		var theme_stream: AudioStream = BgmComposer.get_theme_stream(want_theme)
		if theme_stream != null:
			current_bgm_theme = want_theme
			bgm_stream = theme_stream
			if bgm_audio_player != null:
				bgm_audio_player.stream = bgm_stream
				bgm_audio_player.play()
	elif bgm_audio_player != null and not bgm_audio_player.playing:
		_ensure_bgm_playing()

	var tgt_ch: int = clampi(GameState.current_chapter, 1, 5)
	if ambient_bed_chapter != tgt_ch:
		ambient_bed_chapter = tgt_ch
		ambient_bed_player.stream = _build_chapter_ambient_wav(tgt_ch)
		ambient_bed_player.play()
	elif not ambient_bed_player.playing:
		ambient_bed_player.play()

	if tgt_ch == 4 and chapter_backdrop_overlay != null and chapter_backdrop_overlay.visible:
		var bk_t: float = float(chapter_backdrop_overlay.get("anim_t"))
		var th_cyc: int = int(floor(bk_t / 7.5))
		if th_cyc != last_thunder_cycle and fmod(bk_t, 7.5) < 0.28 and bk_t > 0.08:
			last_thunder_cycle = th_cyc
			var th_player := _acquire_sfx_player()
			if th_player != null and GameState.sfx_volume > 0.01:
				SynthAudio.play(th_player, "thunder_distant", GameState.sfx_volume * 0.58)
	else:
		last_thunder_cycle = -1

	var target_bgm_mul: float = 0.78
	var target_bgm_pitch: float = 1.0
	var target_bed_mul: float = 0.30
	var target_bed_pitch: float = 1.00

	if title_screen_layer != null and title_screen_layer.visible:
		if chapter_select_scene != null and chapter_select_scene.visible:
			target_bgm_mul = 0.80
			target_bed_mul = 0.34
			target_bed_pitch = 1.04
		elif endings_gallery_modal != null and endings_gallery_modal.visible:
			target_bgm_mul = 0.72
			target_bed_mul = 0.28
			target_bed_pitch = 0.94
		else:
			target_bgm_mul = 0.86
			target_bed_mul = 0.28
			target_bed_pitch = 0.98
	elif corridor_walk_scene != null and corridor_walk_scene.visible:
		target_bgm_mul = 0.74
		target_bgm_pitch = 1.03
		target_bed_mul = 0.40
		target_bed_pitch = 1.15
	elif room_explore_modal != null and room_explore_modal.visible:
		target_bgm_mul = 0.72
		target_bgm_pitch = 1.02
		target_bed_mul = 0.38
		target_bed_pitch = 1.10
	elif peephole_modal != null and peephole_modal.visible:
		target_bgm_mul = 0.64
		target_bgm_pitch = 0.97
		target_bed_mul = 0.40
		target_bed_pitch = 0.88
	elif window_modal != null and window_modal.visible:
		target_bgm_mul = 0.70
		target_bed_mul = 0.42
		target_bed_pitch = 1.18
	elif handheld_console_scene != null and handheld_console_scene.visible:
		target_bgm_mul = 0.56
		target_bed_mul = 0.16
		target_bed_pitch = 1.08
	elif craft_assembly_scene != null and craft_assembly_scene.visible:
		target_bgm_mul = 0.74
		target_bed_mul = 0.28
		target_bed_pitch = 1.02
	elif sleep_pov_scene != null and sleep_pov_scene.visible:
		target_bgm_mul = 0.58
		target_bgm_pitch = 0.96
		target_bed_mul = 0.26
		target_bed_pitch = 0.86
	elif vn_dialogue_layer != null and vn_dialogue_layer.visible:
		target_bgm_mul = 0.58
		target_bed_mul = 0.34
		target_bed_pitch = 0.96
	elif room_event_action_scene != null and room_event_action_scene.visible:
		target_bgm_mul = 0.72
		target_bgm_pitch = 1.02
		target_bed_mul = 0.38
		target_bed_pitch = 1.08
	elif notebook_modal != null and notebook_modal.visible:
		target_bgm_mul = 0.66
		target_bed_mul = 0.22
		target_bed_pitch = 0.96
	elif GameState.is_night_time:
		target_bgm_mul = 0.78
		target_bed_mul = 0.34
		target_bed_pitch = 0.90
	else:
		target_bgm_mul = 0.82
		target_bed_mul = 0.28
		target_bed_pitch = 1.00 if GameState.current_chapter != 4 else 1.14

	var sp: float = clampf(delta * 4.5, 0.0, 1.0)
	var amb_idx := AudioServer.get_bus_index(&"Ambience")
	var bgm_idx := AudioServer.get_bus_index(&"BGM")
	var target_bed_db: float = _vol_to_db(target_bed_mul) if amb_idx >= 0 else _vol_to_db(GameState.bgm_volume * target_bed_mul)
	var target_bgm_db: float = _vol_to_db(target_bgm_mul) if bgm_idx >= 0 else _vol_to_db(GameState.bgm_volume * target_bgm_mul)
	ambient_bed_player.volume_db = lerpf(ambient_bed_player.volume_db, target_bed_db, sp)
	ambient_bed_player.pitch_scale = lerpf(ambient_bed_player.pitch_scale, target_bed_pitch, sp)
	if bgm_audio_player != null and bgm_audio_player.playing:
		bgm_audio_player.volume_db = lerpf(bgm_audio_player.volume_db, target_bgm_db, sp)
		bgm_audio_player.pitch_scale = lerpf(bgm_audio_player.pitch_scale, target_bgm_pitch, sp)

func _on_splash_finished() -> void:
	_ensure_bgm_playing()
	if title_screen_layer != null:
		_animate_modal_open(title_screen_layer)

func _reset_survivor_pose() -> void:
	if char_hazard_tween != null and char_hazard_tween.is_valid():
		char_hazard_tween.kill()
	if survivor_character != null:
		survivor_character.position = Vector2(775.0, 455.0)
	if survivor_sprite != null:
		survivor_sprite.flip_h = false

func _hide_all_interactive_scenes() -> void:
	explore_timer_active = false
	for sc in [sleep_pov_scene, corridor_walk_scene, handheld_console_scene, craft_assembly_scene, barricade_hammer_scene, shelf_closeup_scene, room_event_action_scene, living_hazard_overlay, chapter_select_scene]:
		if sc != null:
			sc.visible = false
	_reset_survivor_pose()

func _make_blip_wav(freq_hz: float, dur_sec: float, mode: String) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	wav.stereo = false
	var num_samples: int = maxi(64, int(round(22050.0 * dur_sec)))
	var data := PackedByteArray()
	data.resize(num_samples * 2)
	for i in range(num_samples):
		var t: float = float(i) / 22050.0
		var frac: float = float(i) / maxf(1.0, float(num_samples - 1))
		var env: float = minf(1.0, frac / 0.12) * pow(maxf(0.0, 1.0 - frac), 1.35)
		var sample_f: float = 0.0
		match mode:
			"radio":
				sample_f = (clampf(sin(TAU * freq_hz * t) * 1.75, -0.78, 0.78) + 0.18 * sin(TAU * (freq_hz * 2.02) * t)) * 0.34
			"warm":
				sample_f = (2.0 / PI) * asin(sin(TAU * freq_hz * t)) * 0.42
			"raspy":
				sample_f = (2.0 * fmod(t * freq_hz, 1.0) - 1.0) * 0.28
			"growl":
				sample_f = sin(TAU * (freq_hz + 24.0 * sin(TAU * 18.0 * t)) * t) * 0.40
			_:
				sample_f = sin(TAU * freq_hz * t) * 0.38
		var sample_i: int = clampi(int(round(sample_f * env * 32767.0)), -32767, 32767)
		var u16: int = sample_i & 0xFFFF
		data[i * 2] = u16 & 0xFF
		data[i * 2 + 1] = (u16 >> 8) & 0xFF
	wav.data = data
	return wav

func _init_procedural_voice_blips() -> void:
	voice_blip_streams = {
		"hazmat": _make_blip_wav(560.0, 0.052, "radio"),
		"neighbor_f": _make_blip_wav(470.0, 0.048, "warm"),
		"neighbor_m": _make_blip_wav(290.0, 0.052, "warm"),
		"bandit": _make_blip_wav(235.0, 0.055, "raspy"),
		"zombie": _make_blip_wav(125.0, 0.068, "growl"),
		"narrator": _make_blip_wav(385.0, 0.042, "soft")
	}

func _play_voice_blip(speaker_key: String) -> void:
	if voice_blip_player == null or GameState.sfx_volume <= 0.001:
		return
	var stream: AudioStream = voice_blip_streams.get(speaker_key, voice_blip_streams.get("narrator"))
	if stream == null:
		return
	var sfx_idx := AudioServer.get_bus_index(&"SFX")
	voice_blip_player.stream = stream
	voice_blip_player.pitch_scale = randf_range(0.94, 1.08)
	voice_blip_player.volume_db = _vol_to_db(0.48) if sfx_idx >= 0 else _vol_to_db(GameState.sfx_volume * 0.48)
	voice_blip_player.play()

func _spawn_floating_text(msg: String, pos: Vector2, color: Color) -> void:
	if floating_text_layer == null:
		return
	var lbl := Label.new()
	lbl.text = msg
	lbl.position = pos - Vector2(110.0, 18.0)
	lbl.custom_minimum_size = Vector2(220.0, 32.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 1.0))
	lbl.add_theme_constant_override("outline_size", 5)
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	floating_text_layer.add_child(lbl)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 44.0, 1.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 1.15).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(lbl.queue_free)

func _set_node_text(node_path: String, txt: String) -> void:
	var n := get_node_or_null(node_path)
	if n != null and "text" in n:
		n.set("text", txt)

func _set_node_tooltip(node_path: String, txt: String) -> void:
	var n := get_node_or_null(node_path)
	if n is Control:
		(n as Control).tooltip_text = txt

func _on_btn_toggle_language_pressed() -> void:
	_play_sfx("click")
	var next_lang := "en" if GameState.language == "id" else "id"
	GameState.set_language(next_lang)

func _on_language_changed(_new_lang: String) -> void:
	_apply_language_ui()
	_on_state_updated()

func _apply_language_ui() -> void:
	if btn_title_lang != null:
		btn_title_lang.text = GameState.T("lang_btn_title")
	if btn_opt_lang != null:
		btn_opt_lang.text = GameState.T("lang_btn_opt")
	if btn_opt_fullscreen != null:
		btn_opt_fullscreen.text = GameState.T("opt_fs_on") if is_fullscreen else GameState.T("opt_fs_off")
	_apply_audio_settings()

	# Localized SVG sprites
	var lang_key := "en" if GameState.language == "en" else "id"
	var stex: Texture2D = soup_textures.get(lang_key, soup_textures.get("id"))
	if stex != null:
		for sp in [soup_sprite_1, soup_sprite_2, soup_sprite_3]:
			if sp != null:
				sp.texture = stex
	var btex: Texture2D = book_textures.get(lang_key, book_textures.get("id"))
	if btex != null and book_graphic_rect != null:
		book_graphic_rect.texture = btex
	var ctex: Texture2D = corridor_textures.get(lang_key, corridor_textures.get("id"))
	if ctex != null:
		if door_card_rect != null:
			door_card_rect.texture = ctex
		if peep_corridor_bg != null:
			peep_corridor_bg.texture = ctex

	# Title, Name Input, Options, HUD, Door, Explore, Notebook, Sleep, Crafting, Credits, Gallery, EndGame, Micro-scenes
	_set_node_text("CanvasLayerUI/TitleScreenLayer/SignpostContainer/BtnTitlePlay", GameState.T("menu_new_game"))
	if btn_title_endings != null:
		btn_title_endings.text = GameState.T("menu_endings") % GameState.get_unlocked_endings_count()
	_set_node_text("CanvasLayerUI/TitleScreenLayer/SignpostContainer/BtnTitleOptions", GameState.T("menu_options"))
	_set_node_text("CanvasLayerUI/TitleScreenLayer/SignpostContainer/BtnTitleCredits", GameState.T("menu_credits"))
	_set_node_text("CanvasLayerUI/TitleScreenLayer/SignpostContainer/BtnTitleQuit", GameState.T("menu_exit"))
	if pending_chapter_num >= 2 or (name_input_modal != null and name_input_modal.visible):
		var p_cfg: Dictionary = GameState.get_chapter_config(pending_chapter_num)
		var p_loc: String = str(p_cfg.get("location_en" if GameState.language == "en" else "location", "")).to_upper()
		_set_node_text("CanvasLayerUI/NameInputModal/NameBox/Title", GameState.L("PERSIAPAN CHAPTER %d — %s", "CHAPTER %d PREP — %s") % [pending_chapter_num, p_loc])
	else:
		_set_node_text("CanvasLayerUI/NameInputModal/NameBox/Title", GameState.adapt_text_for_chapter(GameState.T("prep_title")))
	_set_node_text("CanvasLayerUI/NameInputModal/NameBox/Sub", GameState.T("prep_sub"))
	_set_node_text("CanvasLayerUI/NameInputModal/NameBox/CharSelectLabel", GameState.T("prep_choose_char"))
	if name_line_edit != null:
		name_line_edit.placeholder_text = GameState.T("prep_name_ph")
	_set_node_text("CanvasLayerUI/NameInputModal/NameBox/BtnConfirmStartVideo", GameState.T("prep_start"))
	_set_node_text("CanvasLayerUI/NameInputModal/NameBox/BtnCancelName", GameState.T("prep_cancel"))
	if btn_char_raka != null:
		btn_char_raka.text = GameState.L("🔧 RAKA (Teknisi)\n+1 Perkakas Awal\nKebisingan Jelajah -25%", "🔧 RAKA (Technician)\n+1 Starting Toolkit\nScavenge Noise -25%")
	if btn_char_siska != null:
		btn_char_siska.text = GameState.L("➕ SISKA (Perawat)\n+1 P3K Awal Ekstra\nP3K s.d. +85 Nyawa & Air +22 Waras", "➕ SISKA (Nurse)\n+1 Extra Medkit\nMedkit up to +85 HP & Water +22 Sanity")
	if btn_char_bima != null:
		btn_char_bima.text = GameState.L("🛡️ BIMA (Sekuriti)\nBarikade 100% & Pipa 4/4\nRisiko Luka -25%", "🛡️ BIMA (Security)\n100% Barricade & 4/4 Pipe\nHazard Damage -25%")

	_set_node_text("CanvasLayerUI/OptionsModal/OptionsTitle", GameState.T("opt_title"))
	_set_node_text("CanvasLayerUI/OptionsModal/BtnTestAudio", GameState.T("opt_test_sfx"))
	_set_node_text("CanvasLayerUI/OptionsModal/BtnCloseOptions", GameState.T("opt_close"))

	_set_node_tooltip("CanvasLayerUI/TopHUD/StatusSymbolsBox/BadgeInjured", GameState.T("hud_injured"))
	_set_node_tooltip("CanvasLayerUI/TopHUD/StatusSymbolsBox/BadgeHungry", GameState.T("hud_hungry"))
	_set_node_tooltip("CanvasLayerUI/TopHUD/StatusSymbolsBox/BadgeThirsty", GameState.T("hud_thirsty"))
	_set_node_tooltip("CanvasLayerUI/TopHUD/StatusSymbolsBox/BadgeStressed", GameState.T("hud_stressed"))
	_set_node_tooltip("CanvasLayerUI/TopHUD/BtnBackToTitle", GameState.T("hud_home_tip"))
	_set_node_tooltip("CanvasLayerUI/BtnOpenJournal", GameState.T("hud_book_tip"))

	_set_node_text("CanvasLayerUI/DoorActionModal/DoorCard/DoorTitle", GameState.get_corridor_title())
	_set_node_text("CanvasLayerUI/DoorActionModal/DoorCard/DoorSub", GameState.get_corridor_sub())
	_set_node_tooltip("CanvasLayerUI/DoorActionModal/DoorCard/BtnCloseDoorModal", GameState.T("door_close_tip"))
	_set_node_text("CanvasLayerUI/DoorActionModal/DoorCard/BtnDoorLoot/LootBadgeLbl", GameState.get_slot_code("corridor"))
	_set_node_text("CanvasLayerUI/DoorActionModal/DoorCard/BtnDoorReinforce", GameState.adapt_text_for_chapter(GameState.T("door_reinforce")))

	if btn_flashlight_toggle != null:
		btn_flashlight_toggle.text = GameState.T("exp_flash_on") if flashlight_enabled else GameState.T("exp_flash_off")
	_set_node_text("CanvasLayerUI/RoomExploreModal/ExploreViewport/ExploreBottomBar/BtnExploreLeave", GameState.adapt_text_for_chapter(GameState.T("exp_leave")))
	_set_node_text("CanvasLayerUI/RoomExploreModal/ExploreViewport/LockChoicePopup/LockDescLbl", GameState.T("exp_lock_desc"))
	_set_node_text("CanvasLayerUI/RoomExploreModal/ExploreViewport/LockChoicePopup/BtnLockCancel", GameState.T("exp_lock_cancel"))
	_set_node_text("CanvasLayerUI/RoomExploreModal/ExploreViewport/EncounterOverlay/EncounterBox/BtnEncDistract", GameState.adapt_text_for_chapter(GameState.T("exp_enc_distract")))
	_set_node_text("CanvasLayerUI/RoomExploreModal/ExploreViewport/EncounterOverlay/EncounterBox/BtnEncForce", GameState.T("exp_enc_force"))

	_set_node_tooltip("CanvasLayerUI/NotebookModal/BookGraphic/BtnTab1", GameState.L("1. Catatan Harian & Kondisi", "1. Daily Notes & Status"))
	_set_node_tooltip("CanvasLayerUI/NotebookModal/BookGraphic/BtnTab2", GameState.L("2. Logistik (Game, Radio, Senjata, Stok)", "2. Supplies (Game, Radio, Weapon, Stock)"))
	_set_node_text("CanvasLayerUI/NotebookModal/BtnCloseJournal", GameState.T("book_close"))
	_set_node_text("CanvasLayerUI/SleepEventModal/SleepBox/BtnKnockKeepClosed", GameState.T("sleep_keep_closed"))
	_set_node_text("CanvasLayerUI/ScavengeOverlay/ScavengeBanner/ScavengeSubLbl", GameState.adapt_text_for_chapter(GameState.T("scav_sub")))

	_set_node_text("CanvasLayerUI/CreditsModal/CreditsCard/CreditsTitle", GameState.T("cred_title"))
	_set_node_text("CanvasLayerUI/CreditsModal/CreditsCard/CreditsBody", GameState.T("cred_body"))
	_set_node_text("CanvasLayerUI/CreditsModal/CreditsCard/BtnCloseCredits", GameState.T("cred_close"))
	_set_node_text("CanvasLayerUI/EndingsGalleryModal/GalleryCard/GalleryArtFrame/GalleryLockStamp", GameState.L("🔒 ENDING BELUM TERBUKA", "🔒 ENDING LOCKED"))
	_set_node_text("CanvasLayerUI/EndingsGalleryModal/GalleryCard/BtnCloseGallery", GameState.T("gal_close"))
	_set_node_text("CanvasLayerUI/EndGameModal/EndCard/BtnEndRestart", GameState.T("end_restart"))
	_set_node_text("CanvasLayerUI/EndGameModal/EndCard/BtnEndMenu", GameState.T("end_menu"))

	if peep_title != null:
		if GameState.current_chapter == 4:
			peep_title.text = GameState.L("👁️ MENGINTIP DARI CELAH TERPAL TENDA", "👁️ PEEKING THROUGH TENT TARP SLIT")
		elif GameState.current_chapter == 3:
			peep_title.text = GameState.L("👁️ MENGINTIP CELAH PALKA BASEMENT", "👁️ PEEKING THROUGH BASEMENT HATCH SLIT")
		elif GameState.current_chapter == 2:
			peep_title.text = GameState.L("👁️ MENGINTIP DARI PINTU POS LOBI", "👁️ PEEKING OUT LOBBY SECURITY DOOR")
		elif GameState.current_chapter >= 5:
			peep_title.text = GameState.L("👁️ MENGINTIP CELAH PINTU KARANTINA", "👁️ PEEKING THROUGH QUARANTINE SLIT")
		else:
			peep_title.text = GameState.adapt_text_for_chapter(GameState.T("peep_title"))
	if peep_sector_overlay != null:
		peep_sector_overlay.visible = (GameState.current_chapter >= 2)
		peep_sector_overlay.queue_redraw()
	if peep_bezel_mask != null:
		if GameState.current_chapter == 4:
			peep_bezel_mask.modulate = Color(0.25, 0.30, 0.25, 0.32)
		else:
			peep_bezel_mask.modulate = Color.WHITE
	if peep_sub_label != null and (peephole_modal == null or not peephole_modal.visible):
		peep_sub_label.text = GameState.T("peep_sub")
	if btn_close_peephole != null:
		btn_close_peephole.text = GameState.T("peep_close")
	if window_title != null:
		var w_titles := {
			1: GameState.adapt_text_for_chapter(GameState.T("win_title")),
			2: GameState.L("🪟 KACA DEPAN LOBI — LANTAI 1", "🪟 LOBBY GLASS FRONT — 1ST FLOOR"),
			3: GameState.L("🕳️ KISI VENTILASI BASEMENT", "🕳️ BASEMENT VENTILATION GRATE"),
			4: GameState.L("🗼 PENGAWASAN ATAP GEDUNG", "🗼 ROOFTOP LOOKOUT"),
			5: GameState.L("🚨 POS PENGAWAS KARANTINA", "🚨 QUARANTINE CHECKPOINT")
		}
		window_title.text = str(w_titles.get(GameState.current_chapter, GameState.adapt_text_for_chapter(GameState.T("win_title"))))
	if win_rain_badge != null:
		win_rain_badge.text = GameState.T("win_rain_active")
	if btn_close_window != null:
		btn_close_window.text = GameState.T("win_close")
	if radio_title != null:
		radio_title.text = GameState.T("rad_title")
	if radio_info_text != null and (radio_tuner_modal == null or not radio_tuner_modal.visible):
		radio_info_text.text = GameState.T("rad_hint")
	if btn_radio_scan != null:
		btn_radio_scan.text = GameState.T("rad_scan")
	if btn_radio_lock != null:
		btn_radio_lock.text = GameState.T("rad_lock")
	if btn_radio_route_a != null:
		btn_radio_route_a.text = GameState.T("rad_route_hazmat")
	if btn_radio_route_b != null:
		btn_radio_route_b.text = GameState.T("rad_route_heli")
	if btn_close_radio != null:
		btn_close_radio.text = GameState.T("rad_close")

	if btn_skip_video != null:
		btn_skip_video.text = GameState.T("video_continue")
	_refresh_continue_button()
	_select_start_character(pending_char_id, false)
	_refresh_scavenge_toggle_btn()
	if endings_gallery_modal != null and endings_gallery_modal.visible:
		_render_gallery_tab(active_gallery_tab)
	if notebook_modal != null and notebook_modal.visible:
		_render_notebook_page()
	if room_explore_modal != null and room_explore_modal.visible:
		_refresh_explore_ui()
	for sc in [sleep_pov_scene, corridor_walk_scene, handheld_console_scene, craft_assembly_scene, barricade_hammer_scene, shelf_closeup_scene, room_event_action_scene, chapter_select_scene, window_view_scene]:
		if sc != null and sc.has_method("refresh_labels"):
			sc.call("refresh_labels")
	_restore_locked_ui_sizes()

func _setup_hotspot_hover_effects() -> void:
	btn_click_soup.mouse_entered.connect(func(): _hover_shelf_sprites([soup_sprite_1, soup_sprite_2, soup_sprite_3], true))
	btn_click_soup.mouse_exited.connect(func(): _hover_shelf_sprites([soup_sprite_1, soup_sprite_2, soup_sprite_3], false))

	btn_click_water.mouse_entered.connect(func(): _hover_shelf_sprites([water_sprite_1, water_sprite_2, water_sprite_3], true))
	btn_click_water.mouse_exited.connect(func(): _hover_shelf_sprites([water_sprite_1, water_sprite_2, water_sprite_3], false))

	btn_click_medkit.mouse_entered.connect(func(): _hover_shelf_sprites([medkit_sprite], true))
	btn_click_medkit.mouse_exited.connect(func(): _hover_shelf_sprites([medkit_sprite], false))

	btn_click_poison.mouse_entered.connect(func(): _hover_shelf_sprites([poison_sprite], true))
	btn_click_poison.mouse_exited.connect(func(): _hover_shelf_sprites([poison_sprite], false))

	btn_click_pipe.mouse_entered.connect(func(): _hover_shelf_sprites([pipe_sprite], true))
	btn_click_pipe.mouse_exited.connect(func(): _hover_shelf_sprites([pipe_sprite], false))

	btn_click_radio.mouse_entered.connect(func(): _hover_shelf_sprites([radio_sprite], true))
	btn_click_radio.mouse_exited.connect(func(): _hover_shelf_sprites([radio_sprite], false))

	btn_click_game.mouse_entered.connect(func(): _hover_shelf_sprites([game_sprite], true))
	btn_click_game.mouse_exited.connect(func(): _hover_shelf_sprites([game_sprite], false))

	btn_click_toolkit.mouse_entered.connect(func(): _hover_shelf_sprites([toolkit_sprite], true))
	btn_click_toolkit.mouse_exited.connect(func(): _hover_shelf_sprites([toolkit_sprite], false))

	for hotspot in [btn_click_door, btn_click_window, btn_click_bed]:
		hotspot.mouse_entered.connect(func(): _pulse_hotspot_outline(hotspot, true))
		hotspot.mouse_exited.connect(func(): _pulse_hotspot_outline(hotspot, false))

	for tab_btn in [btn_tab_1, btn_tab_2, btn_tab_3]:
		if tab_btn != null:
			tab_btn.mouse_entered.connect(func(): _on_book_tab_hovered(tab_btn, true))
			tab_btn.mouse_exited.connect(func(): _on_book_tab_hovered(tab_btn, false))

	if room_hotspots != null:
		for child in room_hotspots.get_children():
			if child is BaseButton:
				(child as BaseButton).focus_mode = Control.FOCUS_NONE

	_setup_room_tooltips()
	_setup_corridor_door_hover_hints()

func _bind_room_tooltip(ctrl: Control, getter: Callable) -> void:
	if ctrl == null:
		return
	ctrl.mouse_entered.connect(func():
		if _is_any_modal_open() or scavenge_active:
			return
		active_tooltip_getter = getter
		_refresh_tooltip_content_and_pos()
		if room_tooltip != null:
			room_tooltip.visible = true
	)
	ctrl.mouse_exited.connect(func():
		if active_tooltip_getter == getter:
			active_tooltip_getter = Callable()
		if room_tooltip != null:
			room_tooltip.visible = false
	)

func _setup_room_tooltips() -> void:
	_bind_room_tooltip(btn_click_soup, func() -> String:
		var n: int = int(GameState.inventory["food"])
		var half_s: String = GameState.L(" + 1/2 Terbuka", " + 1/2 Open") if GameState.half_soup_open else ""
		var storage_word := GameState.L("Tas Ekspedisi Atas", "Upper Expedition Pack") if GameState.current_chapter == 4 else (GameState.L("Loker", "Locker") if GameState.current_chapter in [2, 5] else (GameState.L("Rak Besi", "Steel Rack") if GameState.current_chapter == 3 else GameState.L("Lemari", "Cabinet")))
		return GameState.L("🍲 %s — Kaleng Sup (x%d%s)\nKlik untuk buka & atur Jatah Porsi (0 AP)", "🍲 %s — Soup Cans (x%d%s)\nClick to open & pick Full/Half Ration (0 AP)") % [storage_word, n, half_s]
	)
	_bind_room_tooltip(btn_click_water, func() -> String:
		var n: int = int(GameState.inventory["water"])
		var bonus := GameState.L(" (+Bonus Medis Siska!)", " (+Siska Nurse Bonus!)") if GameState.selected_character == "siska" else ""
		var water_loc := GameState.L("Tas Ekspedisi Atas", "Upper Expedition Pack") if GameState.current_chapter == 4 else GameState.L("Penyimpanan Minuman", "Hydration Pack")
		return GameState.L("💧 %s — Air Bersih (x%d)\nKlik untuk teguk air terukur%s (0 AP)", "💧 %s — Clean Water (x%d)\nClick to open & drink carefully%s (0 AP)") % [water_loc, n, bonus]
	)
	_bind_room_tooltip(btn_click_medkit, func() -> String:
		var n: int = int(GameState.inventory["medkit"])
		var bonus := GameState.L(" (+Bonus Medis Siska!)", " (+Siska Nurse Bonus!)") if GameState.selected_character == "siska" else ""
		var med_loc := GameState.L("Peti Airdrop Bawah", "Lower Airdrop Crate") if GameState.current_chapter == 4 else GameState.L("Peti Medis", "Medical Compartment")
		return GameState.L("➕ %s — Kotak P3K (x%d)\nKlik untuk mengobati & perban luka%s (0 AP)", "➕ %s — First-Aid Kit (x%d)\nClick to open & bandage wounds%s (0 AP)") % [med_loc, n, bonus]
	)
	_bind_room_tooltip(btn_click_poison, func() -> String:
		var util_loc := GameState.L("Peti Airdrop Bawah", "Lower Airdrop Crate") if GameState.current_chapter == 4 else GameState.L("Slot Utilitas", "Utility Compartment")
		return GameState.L("🧪 %s — Racun Hama (x%d) & Baterai (x%d)\nKlik untuk cek kompartemen bawah", "🧪 %s — Rat Poison (x%d) & Cells (x%d)\nClick to inspect lower storage") % [util_loc, int(GameState.inventory.get("rat_poison", 0)), int(GameState.inventory.get("power_cell", 0))]
	)
	_bind_room_tooltip(btn_click_pipe, func() -> String:
		var dur_str: String = ("%d/%d" % [GameState.weapon_durability, GameState.max_weapon_durability]) if GameState.inventory["weapon"] else (GameState.L("Patah (0/%d)", "Broken (0/%d)") % GameState.max_weapon_durability)
		return GameState.L("🔧 Pipa Besi Pertahanan [%s]\nLindungi eksplorasi, kejaran koridor, & pengetuk zombie malam", "🔧 Defense Iron Pipe [%s]\nProtects during scavenge runs, hallway chases, & night knocks") % dur_str
	)
	_bind_room_tooltip(btn_click_radio, func() -> String:
		if GameState.radio_used_today:
			return GameState.L("📻 Radio Darurat (Sudah Dipakai Hari Ini)\nMenunggu baterai & gelombang baru besok", "📻 Emergency Radio (Used Today)\nRecharging battery until tomorrow")
		if GameState.has_dual_radio_routes():
			return GameState.L("📻 Radio Darurat [2 RUTE SIAP!]\nKlik untuk membuka Tuner & pilih Evakuasi Hazmat/Helikopter! (1 AP)", "📻 Emergency Radio [2 ROUTES READY!]\nClick to open Tuner & call Hazmat or Chopper! (1 AP)")
		return GameState.L("📻 Radio Darurat\nKlik untuk menyetel Tuner gelombang evakuasi (+25% Waras • 1 AP)", "📻 Emergency Radio\nClick to tune evacuation signal (+25% Sanity • 1 AP)")
	)
	_bind_room_tooltip(btn_click_game, func() -> String:
		var bat: int = GameState.console_battery
		var ap_tag: String = GameState.L("Latihan Bebas 0 AP", "Free-Play 0 AP") if GameState.game_played_today else GameState.L("+20..+40% Waras • 1 AP", "+20..+40% Sanity • 1 AP")
		return GameState.L("🎮 Konsol ROOM-BOY 404 (Baterai: %d%%)\n10 Kaset Game Retro (%s)", "🎮 ROOM-BOY 404 Console (Battery: %d%%)\n10 Retro Cartridge Games (%s)") % [bat, ap_tag]
	)
	_bind_room_tooltip(btn_click_toolkit, func() -> String:
		var tl: int = int(GameState.inventory.get("toolkit", 0))
		var rp: int = int(GameState.inventory.get("radio_parts", 0))
		var rad_note: String = GameState.L("Radio Terpasang", "Radio Built") if bool(GameState.inventory.get("has_radio", false)) else (GameState.L("Part Radio %d/3", "Radio Parts %d/3") % rp)
		var hm := GameState.get_home_name()
		return GameState.L("🧰 Meja Rakit & Cetak Biru — %s (Alat: x%d • %s)\nKlik untuk merakit Radio & 8 Instalasi Pertahanan (1 AP)", "🧰 Workbench & Blueprints — %s (Tools: x%d • %s)\nClick to assemble Radio & 8 Defense Upgrades (1 AP)") % [hm, tl, rad_note]
	)
	_bind_room_tooltip(btn_click_door, func() -> String:
		var status: String = ""
		if GameState.is_night_time:
			var rest_w := GameState.L("Tenda Atap", "Rooftop Tent") if GameState.current_chapter == 4 else (GameState.L("Velbed", "Cot") if GameState.current_chapter in [2, 5] else GameState.L("Kasur", "Bed"))
			status = GameState.L("Sudah malam (Terlalu berbahaya keluar) — klik %s untuk istirahat", "Night has fallen (Too dangerous outside) — click %s to rest") % rest_w
		elif GameState.door_used_today:
			status = GameState.L("Sudah dipakai hari ini — tunggu besok", "Already used today — wait until tomorrow")
		else:
			status = GameState.L("Klik untuk Jelajah %s atau Perkuat Barikade (1 AP)", "Click to Scavenge %s or Hammer Barricade (1 AP)") % GameState.get_corridor_title()
		var door_nm := GameState.L("Akses Tangga %s", "%s Access Hatch") % GameState.get_home_name() if GameState.current_chapter == 4 else (GameState.L("Gerbang %s", "%s Gate") % GameState.get_home_name() if GameState.current_chapter >= 2 else GameState.L("Pintu Kamar 404", "Room 404 Door"))
		return GameState.L("🚪 %s (Barikade: %d%%)\n%s", "🚪 %s (Barricade: %d%%)\n%s") % [door_nm, GameState.barricade, status]
	)
	_bind_room_tooltip(btn_click_window, func() -> String:
		var win_names := {
			1: GameState.L("🪟 Jendela Lantai 4", "🪟 4th Floor Window"),
			2: GameState.L("🪟 Kaca Depan Lobi (Lantai 1)", "🪟 Front Lobby Glass (1st Floor)"),
			3: GameState.L("🕳️ Kisi Ventilasi Basement", "🕳️ Basement Vent Grate"),
			4: GameState.L("🗼 Tepi Pengawasan Atap", "🗼 Rooftop Lookout Edge"),
			5: GameState.L("🚨 Celah Pengawas Karantina", "🚨 Quarantine Watch Slit")
		}
		var w_lbl: String = str(win_names.get(GameState.current_chapter, win_names[1]))
		return GameState.L("%s\nKlik untuk mengintip kondisi luar & cuaca (0 AP)", "%s\nClick to check outside conditions & weather (0 AP)") % w_lbl
	)
	_bind_room_tooltip(btn_click_bed, func() -> String:
		var warn := GameState.L("\n⚠️ Masih ada Gangguan di Buku Catatan!", "\n⚠️ Unresolved Disturbance in Notebook Tab 3!") if GameState.has_unresolved_room_event() else ""
		var bed_nm := GameState.L("Tenda Shelter Atap", "Rooftop Shelter Tent") if GameState.current_chapter == 4 else (GameState.L("Velbed %s", "%s Folding Cot") % GameState.get_home_name() if GameState.current_chapter in [2, 5] else (GameState.L("Matras %s", "%s Utility Bunk") % GameState.get_home_name() if GameState.current_chapter == 3 else GameState.L("Kasur Kamar 404", "Room 404 Bed")))
		return GameState.L("🛏️ %s\nPilih Istirahat Lelap atau Berjaga Semalaman (Akses Sakelar Lampu)%s", "🛏️ %s\nChoose Deep Sleep or Night Watch (Rest & Light Switch)%s") % [bed_nm, warn]
	)
	_bind_room_tooltip(btn_click_character, func() -> String:
		var prof := GameState.get_character_profile(GameState.selected_character)
		return GameState.L("👤 %s (%s)\nKlik untuk mendengar kondisi & keluhannya (0 AP)", "👤 %s (%s)\nClick to hear how they are holding up (0 AP)") % [GameState.player_name, str(prof.get("role", "Survivor"))]
	)
	_bind_room_tooltip(btn_click_hazard, func() -> String:
		var ev_title := str(GameState.current_room_event.get("title", GameState.L("Gangguan Lokasi", "Site Hazard")))
		return GameState.L("⚠️ %s\nKlik langsung untuk menangani gangguan ini di Buku Catatan!", "⚠️ %s\nClick to handle this disturbance in the Notebook!") % ev_title
	)
	_bind_room_tooltip(btn_click_lamp, func() -> String:
		var state_txt := GameState.L("MENYALA", "ON") if GameState.room_lamp_on else GameState.L("MATI (Mode Gelap)", "OFF (Dark Stealth)")
		var lamp_names := {
			1: GameState.L("💡 Lampu Gantung Kamar 404", "💡 Room 404 Hanging Lamp"),
			2: GameState.L("💡 Lampu Neon Lobi", "💡 Lobby Fluorescent Tube"),
			3: GameState.L("💡 Lampu Sangkar Basement", "💡 Basement Cage Lamp"),
			4: GameState.L("🏮 Lentera Tenda Atap", "🏮 Rooftop Tent Lantern"),
			5: GameState.L("🚨 Lampu Darurat Karantina", "🚨 Quarantine Emergency Strip")
		}
		var l_lbl: String = str(lamp_names.get(GameState.current_chapter, lamp_names[1]))
		return GameState.L("%s [%s]\nKlik untuk menyalakan / mematikan lampu & mengayunkan sakelar (0 AP)", "%s [%s]\nClick to toggle light & switch (0 AP)") % [l_lbl, state_txt]
	)
	if btn_click_chapter_prop != null:
		_bind_room_tooltip(btn_click_chapter_prop, func() -> String:
			match GameState.current_chapter:
				2:
					var cctv_st: String = GameState.L("✓ AKTIF: Risiko Sergapan -35% hari ini", "✓ LINKED: -35% Scavenge Ambush today") if GameState.cctv_scouted_today else GameState.L("Aktifkan pantauan untuk tekan risiko sergapan -35%", "Activate surveillance to cut ambush risk -35%")
					return GameState.L("📹 Monitor CCTV Keamanan Lobi\n%s (0 AP)", "📹 Lobby Security CCTV\n%s (0 AP)") % cctv_st
				3:
					return GameState.L("⚙️ Boiler & Katup Pipa Basement\nKlik untuk melepas uap (+4%% Barikade) & cek lorong (0 AP)", "⚙️ Basement Boiler & Pipe Valve\nClick to vent steam (+4%% Barricade) & check tunnels (0 AP)")
				4:
					var rad_st: String = GameState.L("✓ DIKALIBRASI: Kunci Radio 2x & +10%% Waras", "✓ CALIBRATED: 2x Radio Lock & +10%% Sanity") if GameState.radar_calibrated_today else GameState.L("Kalibrasi antena (+Kunci Radio 2x & +10%% Waras)", "Calibrate dish (2x Radio lock & +10%% Sanity)")
					return GameState.L("🗼 Menara Sinyal & Radar Atap\n%s (0 AP)", "🗼 Rooftop Signal Tower\n%s (0 AP)") % rad_st
				5:
					return GameState.L("🧬 Layar Penganalisis Serum Karantina\nKlik untuk kalibrasi segel (+5%%) & cek progres vaksin (0 AP)", "🧬 Quarantine Serum Analyzer\nClick to boost seal (+5%%) & check vaccine status (0 AP)")
				_:
					return ""
		)

func _on_btn_click_chapter_prop_pressed() -> void:
	if _is_any_modal_open() or scavenge_active:
		return
	if GameState.is_game_over or GameState.is_victory or GameState.current_chapter <= 1:
		return
	var ch: int = GameState.current_chapter
	var report := ""
	var pop_txt := ""
	var pop_col := Color(0.45, 0.92, 1.0, 1.0)
	var first_today: bool = (not GameState.chapter_prop_used_today)
	match ch:
		2:
			SynthAudio.play(sfx_audio_player, "keycard_beep", GameState.sfx_volume * 0.7)
			GameState.cctv_scouted_today = true
			pop_txt = GameState.L("📹 CCTV: Sergapan -35%", "📹 CCTV: -35% Ambush")
			var threat_lv: String = GameState.L("TINGGI (Waspadai Pelari Malam!)", "HIGH (Watch for Fast Runners!)") if GameState.barricade < 70 else GameState.L("Terkendali", "Steady")
			report = GameState.L("📹 [CCTV Lobi Aktif] %d+ pelari malam terpantau di sekitar %s & %s (%s). Risiko penyergapan jelajah hari ini turun -35%%!", "📹 [Lobby CCTV Linked] %d+ fast infected spotted near %s & %s (%s). Today's scavenge ambush risk cut by -35%%!") % [5 + GameState.get_current_level() * 2, GameState.get_slot_name("405"), GameState.get_slot_name("401"), threat_lv]
		3:
			SynthAudio.play(sfx_audio_player, "steam_hiss", GameState.sfx_volume * 0.70)
			pop_txt = GameState.L("⚙️ Lepas Uap Boiler", "⚙️ Steam Venting")
			pop_col = Color(0.45, 0.96, 0.58, 1.0)
			if first_today:
				GameState.barricade = clampi(GameState.barricade + 4, 0, 100)
			var filt_txt: String = GameState.L("Filter Ventilasi AKTIF!", "Vent Filter ACTIVE!") if bool(GameState.crafted_upgrades.get("vent_filter", false)) else GameState.L("Rakit Filter Ventilasi agar aman dari gas.", "Craft a Vent Filter against fumes.")
			report = GameState.L("⚙️ [Boiler] Tekanan uap dilepas! Palka Basement kini %d%%. %s", "⚙️ [Boiler] Steam vented! Hatch integrity now %d%%. %s") % [GameState.barricade, filt_txt]
		4:
			SynthAudio.play(sfx_audio_player, "radio_static", GameState.sfx_volume * 0.65)
			GameState.radar_calibrated_today = true
			pop_txt = GameState.L("🗼 Radar: Radio +10%", "🗼 Radar: Radio +10%")
			pop_col = Color(0.98, 0.85, 0.34, 1.0)
			var roof_st: String = GameState.L("Sinyal helikopter SIAP dipancarkan lewat Radio!", "Chopper signal READY on Radio!") if GameState.stage >= 5 else GameState.L("Helikopter masuk radar mulai Day 5!", "Chopper enters radar Day 5+!")
			report = GameState.L("🗼 [Menara Atap Terkalibrasi] %s (Day %d) — Toleransi kunci tuner Radio 2x lebih lebar & bonus +10%% Waras hari ini!", "🗼 [Roof Tower Calibrated] %s (Day %d) — Radio tuner lock window doubled & +10%% extra Sanity today!") % [roof_st, GameState.day]
		5:
			SynthAudio.play(sfx_audio_player, "keycard_beep", GameState.sfx_volume * 0.75)
			pop_txt = GameState.L("🧬 Kalibrasi Sensor", "🧬 Bio-Sensor Scan")
			pop_col = Color(0.98, 0.45, 0.45, 1.0)
			if first_today:
				GameState.barricade = clampi(GameState.barricade + 5, 0, 100)
			var vac_ok: bool = bool(GameState.quest_flags.get("has_vaccine_case", false))
			report = GameState.L("🧬 [Sensor Karantina] Segel +%d%%! Koper Vaksin %s!", "🧬 [Bio-Sensor] Seal at %d%%! Vaccine Case %s!") % [GameState.barricade, GameState.L("SUDAH DIAMANKAN", "SECURED") if vac_ok else GameState.L("belum ditemukan di %s", "still inside %s") % GameState.get_slot_name("405")]
	if first_today:
		GameState.chapter_prop_used_today = true
		GameState.sanity = clampi(GameState.sanity + (3 if ch == 4 else 2), 0, 100)
		GameState.state_updated.emit()
		pop_txt += (" (+3%)" if ch == 4 else " (+2%)")
	GameState.save_game()
	_refresh_tooltip_content_and_pos()
	_spawn_floating_text(pop_txt, btn_click_chapter_prop.position + btn_click_chapter_prop.size * 0.5, pop_col)
	_show_toast(report)
	_show_speech_bubble(report)

func _on_btn_click_lamp_pressed() -> void:
	if _is_any_modal_open() or scavenge_active:
		return
	var msg: String = GameState.toggle_room_lamp()
	var p_click := _acquire_sfx_player()
	if p_click != null:
		SynthAudio.play(p_click, "light_click", GameState.sfx_volume)
	if GameState.room_lamp_on:
		var p_buzz := _acquire_sfx_player()
		if p_buzz == p_click and sfx_audio_player != null:
			p_buzz = sfx_audio_player
		if p_buzz != null:
			SynthAudio.play(p_buzz, "lamp_buzz", GameState.sfx_volume * 0.35)
	if room_lamp_overlay != null:
		room_lamp_overlay.trigger_swing(0.18)
	_spawn_floating_text(
		GameState.L("💡 LAMPU ON" if GameState.room_lamp_on else "🌑 LAMPU OFF", "💡 LAMP ON" if GameState.room_lamp_on else "🌑 LAMP OFF"),
		Vector2(640.0, 128.0),
		Color(1.0, 0.92, 0.45, 1.0) if GameState.room_lamp_on else Color(0.66, 0.78, 0.96, 1.0)
	)
	_show_toast(msg)
	_refresh_tooltip_content_and_pos()

func _refresh_tooltip_content_and_pos() -> void:
	if room_tooltip == null or tooltip_label == null or not active_tooltip_getter.is_valid():
		return
	tooltip_label.text = str(active_tooltip_getter.call())
	room_tooltip.reset_size()
	var mp := get_viewport().get_mouse_position()
	var tip_sz := room_tooltip.size
	var tx := clampf(mp.x + 18.0, 12.0, 1268.0 - maxf(tip_sz.x, 140.0))
	var ty := clampf(mp.y - tip_sz.y - 14.0, 12.0, 708.0 - maxf(tip_sz.y, 40.0))
	room_tooltip.position = Vector2(tx, ty)

func _is_any_modal_open() -> bool:
	return (
		(confirm_action_modal != null and confirm_action_modal.visible)
		or (door_action_modal != null and door_action_modal.visible)
		or (room_explore_modal != null and room_explore_modal.visible)
		or (notebook_modal != null and notebook_modal.visible)
		or (sleep_event_modal != null and sleep_event_modal.visible)
		or (peephole_modal != null and peephole_modal.visible)
		or (window_modal != null and window_modal.visible)
		or (radio_tuner_modal != null and radio_tuner_modal.visible)
		or (lock_choice_popup != null and lock_choice_popup.visible)
		or (sleep_pov_scene != null and sleep_pov_scene.visible)
		or (corridor_walk_scene != null and corridor_walk_scene.visible)
		or (handheld_console_scene != null and handheld_console_scene.visible)
		or (craft_assembly_scene != null and craft_assembly_scene.visible)
		or (barricade_hammer_scene != null and barricade_hammer_scene.visible)
		or (shelf_closeup_scene != null and shelf_closeup_scene.visible)
		or (room_event_action_scene != null and room_event_action_scene.visible)
		or (chapter_select_scene != null and chapter_select_scene.visible)
		or (splash_screen_scene != null and splash_screen_scene.visible)
		or (vn_dialogue_layer != null and vn_dialogue_layer.visible)
		or (end_game_modal != null and end_game_modal.visible)
		or (options_modal != null and options_modal.visible)
		or (credits_modal != null and credits_modal.visible)
		or (endings_gallery_modal != null and endings_gallery_modal.visible)
		or (name_input_modal != null and name_input_modal.visible)
		or (title_screen_layer != null and title_screen_layer.visible)
		or (opening_video_layer != null and opening_video_layer.visible)
	)

func _animate_modal_open(ctrl: Control) -> void:
	if ctrl == null:
		return
	ctrl.visible = true
	ctrl.pivot_offset = ctrl.size * 0.5
	ctrl.modulate = Color(1.0, 1.0, 1.0, 0.0)
	ctrl.scale = Vector2(0.94, 0.94)
	var tw := create_tween()
	tw.tween_property(ctrl, "modulate:a", 1.0, 0.16)
	tw.parallel().tween_property(ctrl, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _flash_screen(flash_color: Color, peak_alpha: float = 0.28, duration: float = 0.35) -> void:
	if screen_flash_overlay == null:
		return
	if flash_tween != null and flash_tween.is_valid():
		flash_tween.kill()
	screen_flash_overlay.visible = true
	screen_flash_overlay.color = Color(flash_color.r, flash_color.g, flash_color.b, peak_alpha)
	flash_tween = create_tween()
	flash_tween.tween_property(screen_flash_overlay, "color:a", 0.0, duration).set_trans(Tween.TRANS_SINE)
	flash_tween.tween_callback(func(): screen_flash_overlay.visible = false)

func _show_speech_bubble(msg: String) -> void:
	if speech_bubble == null or speech_label == null:
		return
	if speech_tween != null and speech_tween.is_valid():
		speech_tween.kill()
	var fs: int = 14
	var fnt: Font = ThemeDB.fallback_font
	var box_w: float = clampf(fnt.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 36.0, 260.0, 420.0)
	var inner_w: float = maxf(180.0, box_w - 28.0)
	var wrapped_sz: Vector2 = fnt.get_multiline_string_size(msg, HORIZONTAL_ALIGNMENT_CENTER, inner_w, fs)
	var box_h: float = clampf(ceilf(wrapped_sz.y) + 22.0, 68.0, 178.0)
	speech_bubble.size = Vector2(box_w, box_h)
	var bx: float = clampf(775.0 - box_w * 0.5, 420.0, 1256.0 - box_w)
	var by: float = clampf(292.0 - box_h, 114.0, 310.0 - box_h)
	speech_bubble.position = Vector2(bx, by)
	speech_bubble.pivot_offset = speech_bubble.size * 0.5
	speech_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech_label.text = msg
	speech_bubble.visible = true
	speech_bubble.modulate = Color(1.0, 1.0, 1.0, 0.0)
	speech_bubble.scale = Vector2(0.88, 0.88)
	speech_blip_left = 4
	speech_blip_cooldown = 0.0
	var hold_t: float = clampf(3.0 + float(msg.length()) * 0.018, 3.2, 5.4)
	speech_tween = create_tween()
	speech_tween.tween_property(speech_bubble, "modulate:a", 1.0, 0.16)
	speech_tween.parallel().tween_property(speech_bubble, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)
	speech_tween.tween_interval(hold_t)
	speech_tween.tween_property(speech_bubble, "modulate:a", 0.0, 0.35)
	speech_tween.tween_callback(func(): speech_bubble.visible = false)

func _setup_corridor_door_hover_hints() -> void:
	var room_btns := [
		[btn_room_401, "401"],
		[btn_room_402, "402"],
		[btn_room_403, "403"],
		[btn_room_405, "405"],
		[btn_door_loot, "corridor"]
	]
	for pair in room_btns:
		var b: Button = pair[0]
		var r_id: String = pair[1]
		if b != null:
			b.mouse_entered.connect(func():
				if door_sub_label != null:
					door_sub_label.text = GameState.get_corridor_door_hint(r_id)
			)
			b.mouse_exited.connect(func():
				if door_sub_label != null:
					door_sub_label.text = GameState.get_corridor_sub()
			)

	if btn_toggle_weapon != null:
		btn_toggle_weapon.mouse_entered.connect(func():
			if door_sub_label != null:
				door_sub_label.text = GameState.L("🔧 Klik untuk memilih apakah membawa Pipa Besi atau keluar tangan kosong.", "🔧 Click to choose whether to bring the Iron Pipe or go empty-handed.")
		)
		btn_toggle_weapon.mouse_exited.connect(func():
			if door_sub_label != null:
				door_sub_label.text = GameState.get_corridor_sub()
		)
	if btn_door_reinforce != null:
		btn_door_reinforce.mouse_entered.connect(func():
			if door_sub_label != null:
				var home_nm := GameState.get_slot_name("404")
				door_sub_label.text = GameState.L("🔨 Tidak keluar — Paku papan tambahan di %s (+30%% Barikade & perbaiki Pipa).", "🔨 Stay inside — Board up %s (+30%% Barricade & repair Pipe).") % home_nm
		)
		btn_door_reinforce.mouse_exited.connect(func():
			if door_sub_label != null:
				door_sub_label.text = GameState.get_corridor_sub()
		)

	var spot_btns := [btn_explore_spot_1, btn_explore_spot_2, btn_explore_spot_3, btn_explore_spot_4]
	for idx in range(spot_btns.size()):
		var sb: Button = spot_btns[idx]
		if sb != null:
			sb.mouse_entered.connect(func(): _on_explore_spot_hovered(idx, true))
			sb.mouse_exited.connect(func(): _on_explore_spot_hovered(idx, false))

func _start_event_alert_pulse() -> void:
	event_glow_tween = create_tween().set_loops()
	event_glow_tween.tween_callback(func():
		if GameState.has_unresolved_room_event():
			if btn_tab_3 != null:
				var tw1 := create_tween()
				tw1.tween_property(btn_tab_3, "scale", Vector2(1.08, 1.05), 0.45).set_trans(Tween.TRANS_SINE)
				tw1.tween_property(btn_tab_3, "scale", Vector2(1.0, 1.0), 0.45).set_trans(Tween.TRANS_SINE)
			if journal_alert_badge != null and journal_alert_badge.visible:
				var tw2 := create_tween()
				tw2.tween_property(btn_open_journal, "scale", Vector2(1.10, 1.10), 0.45).set_trans(Tween.TRANS_SINE)
				tw2.tween_property(btn_open_journal, "scale", Vector2(1.0, 1.0), 0.45).set_trans(Tween.TRANS_SINE)
	)
	event_glow_tween.tween_interval(0.95)

func _on_book_tab_hovered(tab_btn: Button, is_hovered: bool) -> void:
	var target_scale := Vector2(1.10, 1.04) if is_hovered else Vector2(1.0, 1.0)
	var tw := create_tween()
	tw.tween_property(tab_btn, "scale", target_scale, 0.12).set_trans(Tween.TRANS_BACK)

func _animate_book_tab_click(tab_btn: Button) -> void:
	if tab_btn == null:
		return
	var tw := create_tween()
	tw.tween_property(tab_btn, "scale", Vector2(1.16, 0.94), 0.07)
	tw.tween_property(tab_btn, "scale", Vector2(1.05, 1.02), 0.10).set_trans(Tween.TRANS_BACK)

func _hover_shelf_sprites(sprites: Array, is_hovered: bool) -> void:
	var target_scale := Vector2(1.16, 1.16) if is_hovered else Vector2(1.0, 1.0)
	var target_mod := Color(1.45, 1.38, 0.9, 1.0) if is_hovered else Color(1.0, 1.0, 1.0, 1.0)
	var tw := create_tween().set_parallel(true)
	for sp in sprites:
		if sp is Sprite2D:
			tw.tween_property(sp, "scale", target_scale, 0.14).set_trans(Tween.TRANS_BACK)
			tw.tween_property(sp, "modulate", target_mod, 0.14)

func _pulse_hotspot_outline(btn: Button, is_hovered: bool) -> void:
	if is_hovered:
		if btn == btn_click_door and GameState.is_night_time:
			btn.modulate = Color(1.0, 0.45, 0.45, 0.9)
		else:
			btn.modulate = Color(1.15, 1.1, 0.95, 1.0)
	else:
		btn.modulate = Color(1.0, 1.0, 1.0, 1.0)

func _process(delta: float) -> void:
	var paused_by_options: bool = (options_modal != null and options_modal.visible)
	if scavenge_active and scavenge_overlay != null and scavenge_overlay.visible and not paused_by_options:
		scavenge_time_left = maxf(0.0, scavenge_time_left - delta)
		if scavenge_timer_lbl != null:
			scavenge_timer_lbl.text = GameState.T("scav_banner") % scavenge_time_left
		if scavenge_time_left <= 0.0:
			_finish_scavenge_phase()

	if room_explore_modal != null and room_explore_modal.visible:
		if encounter_overlay != null and encounter_overlay.visible and not encounter_timer_resolved and not paused_by_options:
			encounter_time_left = maxf(0.0, encounter_time_left - delta)
			if encounter_timer_fill != null:
				var ratio := clampf(encounter_time_left / ENCOUNTER_QTE_DURATION, 0.0, 1.0)
				encounter_timer_fill.size.x = maxf(0.0, 548.0 * ratio)
				if encounter_time_left <= 2.3:
					encounter_timer_fill.color = Color(1.0, 0.15, 0.15, 0.98)
				else:
					encounter_timer_fill.color = Color(0.95, 0.32, 0.22, 0.95)
			if encounter_timer_lbl != null:
				encounter_timer_lbl.text = GameState.L("⏱️ REAKSI CEPAT: %.1fs!", "⏱️ QUICK REACTION: %.1fs!") % encounter_time_left
			if encounter_time_left <= 0.0:
				encounter_timer_resolved = true
				_resolve_explore_encounter_action("timeout")

		if stealth_dark_mask != null:
			stealth_dark_mask.visible = (not flashlight_enabled) and (encounter_overlay == null or not encounter_overlay.visible)
		if flashlight_cone != null:
			flashlight_cone.visible = flashlight_enabled and (encounter_overlay == null or not encounter_overlay.visible)
			if flashlight_cone.visible:
				var local_m := explore_viewport.get_local_mouse_position()
				var clamped_m := Vector2(clampf(local_m.x, 40.0, 980.0), clampf(local_m.y, 90.0, 485.0))
				var target_pos := clamped_m - Vector2(1280.0, 720.0)
				flashlight_cone.position = flashlight_cone.position.lerp(target_pos, clampf(delta * 16.0, 0.0, 1.0))
		if encounter_overlay == null or not encounter_overlay.visible:
			_update_explore_stealth_spots()
			var paused_by_confirm: bool = (confirm_action_modal != null and confirm_action_modal.visible) or paused_by_options
			if explore_timer_active and not paused_by_confirm:
				explore_time_left = maxf(0.0, explore_time_left - delta)
				var t_ratio: float = clampf(explore_time_left / EXPLORE_MAX_TIME, 0.0, 1.0)
				if explore_timer_bar != null:
					explore_timer_bar.size.x = 966.0 * t_ratio
					if explore_time_left <= 8.0:
						var pulse_r: float = 0.78 + 0.22 * sin(explore_time_left * 10.0)
						explore_timer_bar.color = Color(pulse_r, 0.16, 0.16, 0.96)
					elif explore_time_left <= 14.0:
						explore_timer_bar.color = Color(0.95, 0.72, 0.18, 0.94)
					else:
						explore_timer_bar.color = Color(0.24, 0.86, 0.48, 0.92)
				if explore_timer_lbl != null:
					if explore_time_left <= 8.0:
						explore_timer_lbl.text = GameState.L("⚠️ ZOMBIE MENDEKATI RUANGAN: %.1fs! SEGERA KLIK [KEMBALI KE %s]!", "⚠️ ZOMBIES CLOSING IN: %.1fs! CLICK [RETURN TO %s] IMMEDIATELY!") % [explore_time_left, GameState.get_home_name().to_upper()]
					else:
						explore_timer_lbl.text = GameState.L("⏱️ BATAS WAKTU AMAN MENGGELEDAH: %.1fs", "⏱️ SAFE SCAVENGE TIME LIMIT: %.1fs") % explore_time_left
				if btn_explore_leave != null:
					if explore_time_left <= 8.0:
						btn_explore_leave.text = GameState.L("🏃 KEMBALI SEGERA SEBELUM TERKEPUNG! (%.0fs)", "🏃 RETURN IMMEDIATELY BEFORE AMBUSH! (%.0fs)") % ceil(explore_time_left)
					else:
						btn_explore_leave.text = GameState.adapt_text_for_chapter(GameState.T("exp_leave"))
				if explore_time_left <= 8.0:
					explore_tick_cd -= delta
					if explore_tick_cd <= 0.0:
						explore_tick_cd = 0.85
						SynthAudio.play(explore_tick_player, "heartbeat", GameState.sfx_volume * 0.78)
				if explore_time_left <= 0.0:
					_trigger_explore_timeout_chase()

	# Parallax Lensa Lubang Intip Pintu + Getar Zombie
	if peephole_modal != null and peephole_modal.visible and peep_viewport != null:
		var mp_peep: Vector2 = peep_viewport.get_local_mouse_position()
		var norm_x: float = clampf((mp_peep.x / 900.0) - 0.5, -0.5, 0.5)
		var norm_y: float = clampf((mp_peep.y / 520.0) - 0.5, -0.5, 0.5)
		var bg_target := Vector2(-60.0 - norm_x * 46.0, -35.0 - norm_y * 28.0)
		if peep_corridor_bg != null:
			peep_corridor_bg.position = peep_corridor_bg.position.lerp(bg_target, clampf(delta * 10.0, 0.0, 1.0))
		var jitter := Vector2.ZERO
		if active_peep_visual == "zombie":
			peep_tremble_t += delta * 28.0
			jitter = Vector2(sin(peep_tremble_t) * 2.5, cos(peep_tremble_t * 1.3) * 1.8)
		if peep_npc_sprite != null:
			var npc_target := Vector2(270.0 - norm_x * 26.0, 48.0 - norm_y * 16.0) + jitter
			peep_npc_sprite.position = peep_npc_sprite.position.lerp(npc_target, clampf(delta * 12.0, 0.0, 1.0))

	# Scan Frekuensi Otomatis Radio Tuner
	if radio_tuner_modal != null and radio_tuner_modal.visible and radio_scanning and radio_slider != null:
		var step_move := delta * 14.0
		var diff := radio_target_freq - radio_slider.value
		if absf(diff) <= 0.22:
			radio_slider.value = radio_target_freq
			radio_scanning = false
			_play_sfx("click")
		else:
			radio_slider.value = radio_slider.value + signf(diff) * minf(absf(diff), step_move)
		_update_radio_tuner_readout()

	_update_adaptive_backsound(delta)

	# Audio Teks Gelembung Bicara Karakter
	if speech_bubble != null and speech_bubble.visible and speech_blip_left > 0:
		speech_blip_cooldown -= delta
		if speech_blip_cooldown <= 0.0:
			_play_voice_blip("narrator")
			speech_blip_left -= 1
			speech_blip_cooldown = 0.08

	# Audio Suara Teks Sinkron Per Karakter Visual Novel
	if vn_dialogue_layer != null and vn_dialogue_layer.visible and vn_dialogue_text != null:
		if voice_blip_cooldown > 0.0:
			voice_blip_cooldown = maxf(0.0, voice_blip_cooldown - delta)
		var total_c: int = vn_dialogue_text.get_total_character_count()
		var vis_c: int = int(floor(float(total_c) * clampf(vn_dialogue_text.visible_ratio, 0.0, 1.0)))
		if vis_c > last_vn_vis_chars and vn_dialogue_text.visible_ratio < 0.995:
			var parsed_t: String = vn_dialogue_text.get_parsed_text()
			if vis_c >= 1 and vis_c <= parsed_t.length() and voice_blip_cooldown <= 0.0:
				var ch: String = parsed_t.substr(vis_c - 1, 1)
				if ch not in [" ", "\t", "\n", ",", ".", "!", "?", ":", ";", "\"", "'"]:
					var voice_k: String = "narrator" if vn_outcome_pending else current_vn_voice_key
					_play_voice_blip(voice_k)
					voice_blip_cooldown = 0.072 if voice_k == "zombie" else 0.055
			last_vn_vis_chars = vis_c

	if room_tooltip != null and room_tooltip.visible:
		if _is_any_modal_open() or scavenge_active or not active_tooltip_getter.is_valid():
			room_tooltip.visible = false
		else:
			_refresh_tooltip_content_and_pos()

	if room_bg != null and GameState.is_night_time and not title_screen_layer.visible and not opening_video_layer.visible and not GameState.is_game_over and not GameState.is_victory:
		night_flicker_time += delta
		var pulse := 0.94 + 0.045 * sin(night_flicker_time * 3.1) + 0.015 * sin(night_flicker_time * 17.0)
		room_bg.modulate = Color(pulse, pulse * 0.98, clampf(pulse + 0.03, 0.0, 1.0), 1.0)

	if opening_video_layer != null and opening_video_layer.visible:
		opening_video_elapsed += delta
		if btn_skip_video != null and not btn_skip_video.visible and opening_video_elapsed >= 5.0:
			btn_skip_video.visible = true
		if opening_subtitle_lbl != null:
			var sub_txt := ""
			for cue in LocaleData.VIDEO_SUBTITLES:
				var t0: float = float(cue.get("t0", 0.0))
				var t1: float = float(cue.get("t1", 0.0))
				if opening_video_elapsed >= t0 and opening_video_elapsed < t1:
					sub_txt = str(cue.get(GameState.language, cue.get("id", "")))
					break
			opening_subtitle_lbl.text = sub_txt
			opening_subtitle_lbl.visible = not sub_txt.is_empty()

	if is_playing_frame_video:
		if opening_audio_player.playing:
			var pos := opening_audio_player.get_playback_position()
			var target_frame := int(pos * VIDEO_FPS)
			if target_frame >= total_video_frames:
				_on_opening_video_finished()
				return
			if target_frame != current_video_frame:
				current_video_frame = target_frame
				_display_video_frame(current_video_frame)
		else:
			video_frame_timer += delta
			var frame_step := 1.0 / VIDEO_FPS
			if video_frame_timer >= frame_step:
				video_frame_timer -= frame_step
				current_video_frame += 1
				if current_video_frame >= total_video_frames:
					_on_opening_video_finished()
				else:
					_display_video_frame(current_video_frame)

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var k := event as InputEventKey
	if not k.pressed or k.echo:
		return
	if opening_video_layer != null and opening_video_layer.visible:
		if (k.keycode == KEY_ESCAPE or k.keycode == KEY_SPACE) and btn_skip_video != null and btn_skip_video.visible:
			_on_btn_skip_video_pressed()
			get_viewport().set_input_as_handled()
		return
	if day_transition_layer != null and day_transition_layer.visible:
		return

	if k.keycode == KEY_ESCAPE:
		if confirm_action_modal != null and confirm_action_modal.visible:
			_on_btn_confirm_no_pressed()
			get_viewport().set_input_as_handled()
		elif peephole_modal != null and peephole_modal.visible:
			_on_btn_close_peephole_pressed()
			get_viewport().set_input_as_handled()
		elif window_modal != null and window_modal.visible:
			_on_btn_close_window_pressed()
			get_viewport().set_input_as_handled()
		elif radio_tuner_modal != null and radio_tuner_modal.visible:
			_on_btn_close_radio_pressed()
			get_viewport().set_input_as_handled()
		elif lock_choice_popup != null and lock_choice_popup.visible:
			_on_btn_lock_cancel_pressed()
			get_viewport().set_input_as_handled()
		elif door_action_modal != null and door_action_modal.visible:
			_on_btn_close_door_modal_pressed()
			get_viewport().set_input_as_handled()
		elif notebook_modal != null and notebook_modal.visible:
			_on_btn_close_journal_pressed()
			get_viewport().set_input_as_handled()
		elif options_modal != null and options_modal.visible:
			_on_btn_close_options_pressed()
			get_viewport().set_input_as_handled()
		elif credits_modal != null and credits_modal.visible:
			_on_btn_close_credits_pressed()
			get_viewport().set_input_as_handled()
		elif endings_gallery_modal != null and endings_gallery_modal.visible:
			_on_btn_close_gallery_pressed()
			get_viewport().set_input_as_handled()
		elif name_input_modal != null and name_input_modal.visible:
			_on_btn_cancel_name_pressed()
			get_viewport().set_input_as_handled()
		elif not _is_any_modal_open() and not scavenge_active and not GameState.is_game_over and not GameState.is_victory:
			_on_btn_title_options_pressed()
			get_viewport().set_input_as_handled()
		return

	if k.keycode == KEY_SPACE or k.keycode == KEY_ENTER:
		if vn_dialogue_layer != null and vn_dialogue_layer.visible and vn_type_tween != null and vn_type_tween.is_valid() and vn_type_tween.is_running():
			vn_type_tween.kill()
			vn_dialogue_text.visible_ratio = 1.0
			get_viewport().set_input_as_handled()
			return

	if k.keycode == KEY_TAB or k.keycode == KEY_J:
		if title_screen_layer.visible or scavenge_active or GameState.is_game_over or GameState.is_victory:
			return
		if notebook_modal != null and notebook_modal.visible:
			_on_btn_close_journal_pressed()
			get_viewport().set_input_as_handled()
		elif not _is_any_modal_open():
			_on_btn_open_journal_pressed()
			get_viewport().set_input_as_handled()
		return

	if k.keycode == KEY_1 or k.keycode == KEY_2 or k.keycode == KEY_3:
		var idx := 0 if k.keycode == KEY_1 else (1 if k.keycode == KEY_2 else 2)
		var top_overlay_open: bool = (
			(confirm_action_modal != null and confirm_action_modal.visible)
			or (options_modal != null and options_modal.visible)
			or (credits_modal != null and credits_modal.visible)
			or (endings_gallery_modal != null and endings_gallery_modal.visible)
			or (end_game_modal != null and end_game_modal.visible)
			or (name_input_modal != null and name_input_modal.visible)
			or (title_screen_layer != null and title_screen_layer.visible)
		)
		if top_overlay_open:
			return
		if vn_dialogue_layer != null and vn_dialogue_layer.visible:
			var vn_btns := [btn_vn_choice_1, btn_vn_choice_2, btn_vn_choice_3]
			if idx < vn_btns.size() and vn_btns[idx] != null and vn_btns[idx].visible:
				_handle_vn_choice(idx)
				get_viewport().set_input_as_handled()
			return
		if notebook_modal != null and notebook_modal.visible and GameState.notebook_page == 2:
			if idx == 0 and btn_book_action_1 != null and btn_book_action_1.visible and not btn_book_action_1.disabled:
				_on_btn_book_action_1_pressed()
				get_viewport().set_input_as_handled()
			elif idx == 1 and btn_book_action_2 != null and btn_book_action_2.visible and not btn_book_action_2.disabled:
				_on_btn_book_action_2_pressed()
				get_viewport().set_input_as_handled()

# =====================================================================
# 1. HALAMAN MENU AWAL & CONTINUE / LOAD GAME
# =====================================================================
func _refresh_title_chapter_card() -> void:
	if btn_title_chapters == null:
		return
	btn_title_chapters.text = GameState.L("Chapter (%d/5)", "Chapter (%d/5)") % GameState.highest_unlocked_chapter

func _refresh_continue_button() -> void:
	_refresh_title_chapter_card()
	if btn_title_continue == null:
		return
	if GameState.has_save_game():
		var saved_day := GameState.get_saved_day_number()
		btn_title_continue.disabled = false
		btn_title_continue.text = GameState.T("menu_continue_day") % saved_day
	else:
		btn_title_continue.disabled = true
		btn_title_continue.text = GameState.T("menu_continue")

func _show_title_screen() -> void:
	is_playing_frame_video = false
	video_frame_cache.clear()
	if opening_audio_player.playing:
		opening_audio_player.stop()

	_refresh_continue_button()
	if btn_title_endings != null:
		btn_title_endings.text = GameState.T("menu_endings") % GameState.get_unlocked_endings_count()
	title_screen_layer.visible = true
	name_input_modal.visible = false
	if options_backdrop != null:
		options_backdrop.visible = false
	options_modal.visible = false
	if credits_modal != null:
		credits_modal.visible = false
	if endings_gallery_modal != null:
		endings_gallery_modal.visible = false
	if peephole_modal != null:
		peephole_modal.visible = false
	if window_modal != null:
		window_modal.visible = false
	if radio_tuner_modal != null:
		radio_tuner_modal.visible = false
	_hide_all_interactive_scenes()
	if critical_vignette != null:
		critical_vignette.visible = false
	opening_video_layer.visible = false
	room_hotspots.visible = false
	top_hud.visible = false
	btn_open_journal.visible = false
	confirm_action_modal.visible = false
	door_action_modal.visible = false
	if room_explore_modal != null:
		room_explore_modal.visible = false
	notebook_modal.visible = false
	sleep_event_modal.visible = false
	vn_dialogue_layer.visible = false
	is_morning_knock_phase = false
	vn_mode = "day_explore"
	end_game_modal.visible = false
	toast_banner.visible = false
	if scavenge_overlay != null:
		scavenge_overlay.visible = false
	scavenge_active = false
	if room_tooltip != null:
		room_tooltip.visible = false
	if speech_bubble != null:
		speech_bubble.visible = false
	if room_hazard_visual != null:
		room_hazard_visual.visible = false
	if living_hazard_overlay != null:
		living_hazard_overlay.visible = false
	if screen_flash_overlay != null:
		screen_flash_overlay.visible = false
	if day_transition_layer != null:
		day_transition_layer.visible = false
	_hide_all_interactive_scenes()
	_ensure_bgm_playing()

func _start_gameplay_room(show_intro: bool = true, launch_scavenge: bool = false) -> void:
	title_screen_layer.visible = false
	name_input_modal.visible = false
	if options_backdrop != null:
		options_backdrop.visible = false
	options_modal.visible = false
	if credits_modal != null:
		credits_modal.visible = false
	if endings_gallery_modal != null:
		endings_gallery_modal.visible = false
	if peephole_modal != null:
		peephole_modal.visible = false
	if window_modal != null:
		window_modal.visible = false
	if radio_tuner_modal != null:
		radio_tuner_modal.visible = false
	_hide_all_interactive_scenes()
	opening_video_layer.visible = false
	confirm_action_modal.visible = false
	door_action_modal.visible = false
	if room_explore_modal != null:
		room_explore_modal.visible = false
	if scavenge_overlay != null:
		scavenge_overlay.visible = false
	scavenge_active = false
	if room_tooltip != null:
		room_tooltip.visible = false
	if speech_bubble != null:
		speech_bubble.visible = false
	if screen_flash_overlay != null:
		screen_flash_overlay.visible = false
	sleep_event_modal.visible = false
	vn_dialogue_layer.visible = false
	is_morning_knock_phase = false
	vn_mode = "day_explore"
	end_game_modal.visible = false

	day1_onboarding_shown = (not show_intro) or (GameState.day > 1)
	last_known_health = GameState.health
	last_known_level = GameState.get_current_level()
	last_known_night = GameState.is_night_time
	last_locked_end = GameState.is_game_over or GameState.is_victory
	pending_walk_visit_res.clear()

	room_hotspots.visible = true
	top_hud.visible = true
	btn_open_journal.visible = true
	notebook_modal.visible = false
	_ensure_bgm_playing()
	_on_state_updated()

	if show_intro:
		_play_day_intro_transition(GameState.day, "", func():
			if launch_scavenge and GameState.is_scavenge_mode and GameState.stage == 1:
				_start_scavenge_phase()
			else:
				GameState.notebook_page = 0
				_render_notebook_page()
				notebook_modal.visible = true
		)
	else:
		GameState.notebook_page = 0
		_render_notebook_page()
		notebook_modal.visible = true

func _play_phase_transition(title_str: String, sub_str: String = "", title_col: Color = Color(0.98, 0.94, 0.85, 1.0), on_finished: Callable = Callable()) -> void:
	if day_transition_layer == null:
		if on_finished.is_valid():
			on_finished.call()
		return

	if day_intro_tween != null and day_intro_tween.is_valid():
		day_intro_tween.kill()

	day_intro_title.text = title_str
	day_intro_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	day_intro_title.position = Vector2(80.0, 250.0)
	day_intro_title.size = Vector2(1120.0, 145.0)
	var intro_fnt: Font = ThemeDB.fallback_font
	var intro_fs: int = 54
	for cand_fs in [54, 42, 34, 28]:
		intro_fs = cand_fs
		var m_sz: Vector2 = intro_fnt.get_multiline_string_size(title_str, HORIZONTAL_ALIGNMENT_CENTER, 1100.0, cand_fs)
		if m_sz.y <= 136.0:
			break
	day_intro_title.add_theme_font_size_override("font_size", intro_fs)
	day_intro_title.add_theme_color_override("font_color", title_col)
	if day_intro_sub != null:
		var clean_sub := sub_str.strip_edges()
		day_intro_sub.text = clean_sub
		day_intro_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		day_intro_sub.position = Vector2(160.0, 400.0)
		day_intro_sub.size = Vector2(960.0, 74.0)
		day_intro_sub.visible = not clean_sub.is_empty()

	day_transition_layer.visible = true
	day_transition_layer.modulate = Color(1, 1, 1, 1)
	day_intro_box.modulate = Color(1, 1, 1, 0)

	day_intro_tween = create_tween()
	day_intro_tween.tween_property(day_intro_box, "modulate:a", 1.0, 0.72).set_trans(Tween.TRANS_SINE)
	day_intro_tween.tween_interval(0.95)
	day_intro_tween.tween_property(day_intro_box, "modulate:a", 0.0, 0.65).set_trans(Tween.TRANS_SINE)
	day_intro_tween.tween_interval(0.15)
	day_intro_tween.tween_property(day_transition_layer, "modulate:a", 0.0, 0.38)
	day_intro_tween.tween_callback(func():
		day_transition_layer.visible = false
		if on_finished.is_valid():
			on_finished.call()
	)

func _play_day_intro_transition(day_num: int, skip_subtitle: String = "", on_finished: Callable = Callable()) -> void:
	_play_phase_transition("☀️ Day %d" % day_num, skip_subtitle, Color(0.98, 0.92, 0.68, 1.0), on_finished)

func _on_btn_title_play_pressed() -> void:
	_play_sfx("click")
	if chapter_select_scene != null:
		chapter_select_scene.open_chapter_select()
		return
	_on_chapter_selected(1)

func _on_chapter_selected(ch_num: int) -> void:
	pending_chapter_num = clampi(ch_num, 1, 5)
	if name_input_modal != null:
		var ch_cfg: Dictionary = GameState.get_chapter_config(pending_chapter_num)
		var loc_s: String = str(ch_cfg["location_en"] if GameState.language == "en" else ch_cfg["location"]).to_upper()
		_set_node_text("CanvasLayerUI/NameInputModal/NameBox/Title", GameState.L("PERSIAPAN CHAPTER %d — %s", "CHAPTER %d PREP — %s") % [pending_chapter_num, loc_s])
		pending_char_id = GameState.selected_character if GameState.CHARACTER_PROFILES.has(GameState.selected_character) else "raka"
		_select_start_character(pending_char_id, false)
		var cur_name: String = GameState.player_name if not GameState.player_name.is_empty() else "Raka"
		name_line_edit.text = cur_name
		_refresh_scavenge_toggle_btn()
		name_input_modal.visible = true
		name_line_edit.grab_focus()
		return
	GameState.start_new_game("Raka", true, "raka", false, pending_chapter_num)
	title_screen_layer.visible = false
	_start_opening_video()

func _select_start_character(char_id: String, sync_default_name: bool = true) -> void:
	pending_char_id = char_id if GameState.CHARACTER_PROFILES.has(char_id) else "raka"
	if sync_default_name and name_line_edit != null:
		var cur := name_line_edit.text.strip_edges()
		if cur.is_empty() or cur == "Raka" or cur == "Siska" or cur == "Bima":
			name_line_edit.text = str(GameState.CHARACTER_PROFILES[pending_char_id]["name"])
	var card_map := {
		"raka": btn_char_raka,
		"siska": btn_char_siska,
		"bima": btn_char_bima
	}
	for cid in card_map.keys():
		var btn: Button = card_map[cid]
		if btn == null:
			continue
		var st := style_weapon_on if cid == pending_char_id else style_weapon_off
		btn.add_theme_stylebox_override("normal", st)
		btn.add_theme_stylebox_override("pressed", st)
	if char_bonus_desc != null:
		var prof := GameState.get_character_profile(pending_char_id)
		char_bonus_desc.text = "%s (%s) — %s" % [
			str(prof.get("name", "Raka")),
			str(prof.get("role", GameState.L("Penyintas", "Survivor"))),
			str(prof.get("bonus", ""))
		]

func _on_btn_char_raka_pressed() -> void:
	_play_sfx("click")
	_select_start_character("raka", true)

func _on_btn_char_siska_pressed() -> void:
	_play_sfx("click")
	_select_start_character("siska", true)

func _on_btn_char_bima_pressed() -> void:
	_play_sfx("click")
	_select_start_character("bima", true)

func _refresh_scavenge_toggle_btn() -> void:
	if btn_toggle_scavenge_mode == null:
		return
	if pending_scavenge_mode:
		btn_toggle_scavenge_mode.text = GameState.T("prep_mode_scav")
		btn_toggle_scavenge_mode.add_theme_stylebox_override("normal", style_weapon_on)
		btn_toggle_scavenge_mode.add_theme_stylebox_override("pressed", style_weapon_on)
	else:
		btn_toggle_scavenge_mode.text = GameState.T("prep_mode_std")
		btn_toggle_scavenge_mode.add_theme_stylebox_override("normal", style_weapon_off)
		btn_toggle_scavenge_mode.add_theme_stylebox_override("pressed", style_weapon_off)

func _on_btn_toggle_scavenge_mode_pressed() -> void:
	_play_sfx("click")
	pending_scavenge_mode = not pending_scavenge_mode
	_refresh_scavenge_toggle_btn()

func _on_btn_title_continue_pressed() -> void:
	_play_sfx("click")
	if GameState.load_game():
		_start_gameplay_room(false)
		_show_toast(GameState.L("📂 Melanjutkan permainan di DAY %d", "📂 Continuing save at DAY %d") % GameState.day)

func _on_btn_title_endings_pressed() -> void:
	_play_sfx("click")
	active_gallery_tab = 0
	_render_gallery_tab(0)
	if endings_gallery_modal != null:
		endings_gallery_modal.visible = true

func _on_btn_gal_tab_1_pressed() -> void:
	_play_sfx("click")
	_render_gallery_tab(0)

func _on_btn_gal_tab_2_pressed() -> void:
	_play_sfx("click")
	_render_gallery_tab(1)

func _on_btn_gal_tab_3_pressed() -> void:
	_play_sfx("click")
	_render_gallery_tab(2)

func _on_btn_gal_tab_4_pressed() -> void:
	_play_sfx("click")
	_render_gallery_tab(3)

func _on_btn_gal_tab_5_pressed() -> void:
	_play_sfx("click")
	_render_gallery_tab(4)

func _on_btn_close_gallery_pressed() -> void:
	_play_sfx("click")
	if endings_gallery_modal != null:
		endings_gallery_modal.visible = false

func _render_gallery_tab(tab_idx: int) -> void:
	var catalog: Array[Dictionary] = GameState.ENDINGS_CATALOG
	if catalog.is_empty():
		return
	active_gallery_tab = clampi(tab_idx, 0, catalog.size() - 1)
	if gallery_header != null:
		gallery_header.text = GameState.T("gal_header") % [GameState.get_unlocked_endings_count(), catalog.size()]

	var tab_btns := [btn_gal_tab_1, btn_gal_tab_2, btn_gal_tab_3, btn_gal_tab_4, btn_gal_tab_5]
	var ui_tbl: Dictionary = LocaleData.UI.get(GameState.language, LocaleData.UI["id"])
	var short_names: Array = ui_tbl.get("gal_tabs", ["1. Helikopter (Ch.4)", "2. Karantina (Ch.5)", "3. Terowongan (Ch.3)", "4. Day 10 (Ch.1–2)", "5. Bad Ending"])
	for i in range(tab_btns.size()):
		var tb: Button = tab_btns[i]
		if tb == null:
			continue
		var item_id := str(catalog[i]["id"]) if i < catalog.size() else ""
		var unlocked_i := GameState.is_ending_unlocked(item_id)
		var mark := "✓ " if unlocked_i else "🔒 "
		tb.text = mark + str(short_names[i])
		var tab_style := style_weapon_on if i == active_gallery_tab else style_weapon_off
		tb.add_theme_stylebox_override("normal", tab_style)
		tb.add_theme_stylebox_override("pressed", tab_style)

	var entry: Dictionary = GameState.get_ending_localized(catalog[active_gallery_tab])
	var eid := str(entry["id"])
	var is_unlocked := GameState.is_ending_unlocked(eid)
	if gallery_art_rect != null:
		var tex: Texture2D = ending_textures.get(eid, null)
		if tex == null:
			tex = _load_svg_safe(str(entry["svg"]))
		gallery_art_rect.texture = tex
		gallery_art_rect.modulate = Color(1.0, 1.0, 1.0, 1.0) if is_unlocked else Color(0.12, 0.12, 0.14, 0.42)
	if gallery_lock_stamp != null:
		gallery_lock_stamp.visible = not is_unlocked
	if gallery_ending_title != null:
		if is_unlocked:
			gallery_ending_title.text = GameState.L("%s • TERBUKA (DAY %d)", "%s • UNLOCKED (DAY %d)") % [str(entry["title"]), GameState.get_ending_unlocked_day(eid)]
			var title_col := Color(0.98, 0.38, 0.38, 1.0) if eid == "gameover" else Color(0.45, 0.96, 0.62, 1.0)
			gallery_ending_title.add_theme_color_override("font_color", title_col)
		else:
			gallery_ending_title.text = GameState.L("%s — BELUM TERBUKA", "%s — LOCKED") % str(entry["badge"])
			gallery_ending_title.add_theme_color_override("font_color", Color(0.98, 0.82, 0.28, 1.0))
	if gallery_ending_desc != null:
		var ch_badges: Array[String] = []
		for ci in range(1, 6):
			var c_mark: String = "✓" if GameState.is_chapter_completed(ci) else "○"
			var c_col: String = "#4ade80" if GameState.is_chapter_completed(ci) else "#94a3b8"
			ch_badges.append("[color=%s]%s Ch.%d[/color]" % [c_col, c_mark, ci])
		var ch_summary_bb: String = "\n[color=#cbd5e1][b]%s:[/b][/color] %s" % [GameState.L("Status Chapter", "Chapter Mastery"), "  •  ".join(ch_badges)]
		if is_unlocked:
			gallery_ending_desc.text = "%s\n\n[color=#fde047][b]%s:[/b] %s[/color]%s" % [str(entry["desc"]), GameState.T("gal_route_label"), str(entry["hint"]), ch_summary_bb]
		else:
			gallery_ending_desc.text = "[color=#9ca3af]%s[/color]\n\n[color=#fde047][b]%s:[/b] %s[/color]%s" % [GameState.L("Capai akhir cerita ini dalam permainan untuk membuka ilustrasinya.", "Reach this ending in a playthrough to unlock its artwork."), GameState.T("gal_hint_label"), str(entry["hint"]), ch_summary_bb]

func _on_btn_title_credits_pressed() -> void:
	_play_sfx("click")
	if credits_modal != null:
		credits_modal.visible = true

func _on_btn_close_credits_pressed() -> void:
	_play_sfx("click")
	if credits_modal != null:
		credits_modal.visible = false

func _launch_chapter_intro_and_start() -> void:
	# Tutup layar dulu dengan tirai hitam penuh sebelum melepas TitleScreenLayer agar visual Chapter 1 tidak pernah bocor 1 frame pun!
	if day_transition_layer != null:
		day_transition_layer.visible = true
		day_transition_layer.modulate = Color(1.0, 1.0, 1.0, 1.0)
	name_input_modal.visible = false
	title_screen_layer.visible = false
	opening_video_layer.visible = false
	end_game_modal.visible = false
	if confirm_action_modal != null:
		confirm_action_modal.visible = false
	if door_action_modal != null:
		door_action_modal.visible = false
	if room_explore_modal != null:
		room_explore_modal.visible = false
	if peephole_modal != null:
		peephole_modal.visible = false
	if window_modal != null:
		window_modal.visible = false
	if radio_tuner_modal != null:
		radio_tuner_modal.visible = false
	if options_backdrop != null:
		options_backdrop.visible = false
	if options_modal != null:
		options_modal.visible = false
	if credits_modal != null:
		credits_modal.visible = false
	if endings_gallery_modal != null:
		endings_gallery_modal.visible = false
	if scavenge_overlay != null:
		scavenge_overlay.visible = false
	scavenge_active = false
	if critical_vignette != null:
		critical_vignette.visible = false
	if room_tooltip != null:
		room_tooltip.visible = false
	if speech_bubble != null:
		speech_bubble.visible = false
	if toast_banner != null:
		toast_banner.visible = false
	if screen_flash_overlay != null:
		screen_flash_overlay.visible = false
	sleep_event_modal.visible = false
	vn_dialogue_layer.visible = false
	is_morning_knock_phase = false
	vn_mode = "day_explore"
	vn_outcome_pending = false
	pending_walk_visit_res.clear()
	_hide_all_interactive_scenes()
	day1_onboarding_shown = false
	last_known_health = GameState.health
	last_known_level = GameState.get_current_level()
	last_known_night = GameState.is_night_time
	last_locked_end = GameState.is_game_over or GameState.is_victory
	room_hotspots.visible = true
	top_hud.visible = true
	btn_open_journal.visible = true
	notebook_modal.visible = false
	_ensure_bgm_playing()
	_on_state_updated()
	if chapter_backdrop_overlay != null:
		chapter_backdrop_overlay.visible = true
		chapter_backdrop_overlay.queue_redraw()
	if room_lamp_overlay != null:
		room_lamp_overlay.visible = true
		room_lamp_overlay.queue_redraw()

	var ch_cfg: Dictionary = GameState.get_chapter_config(GameState.current_chapter)
	var ch_title: String = str(ch_cfg["title_en"] if GameState.language == "en" else ch_cfg["title"])
	var ch_loc_only: String = str(ch_cfg["location_en"] if GameState.language == "en" else ch_cfg["location"])
	var ch_hook: String = str(ch_cfg["desc_en"] if GameState.language == "en" else ch_cfg["desc"])
	var ch_loc: String = "%s • Day 1\n%s" % [ch_loc_only, ch_hook]
	var intro_sfx: String = "thunder_distant" if GameState.current_chapter == 4 else ("steam_hiss" if GameState.current_chapter == 3 else "keycard_beep")
	var sp_intro := _acquire_sfx_player()
	if sp_intro != null:
		SynthAudio.play(sp_intro, intro_sfx, GameState.sfx_volume * 0.85)
	_play_phase_transition(ch_title, ch_loc, Color(0.98, 0.85, 0.34, 1.0), func():
		if GameState.is_scavenge_mode and GameState.stage == 1:
			_start_scavenge_phase()
		else:
			GameState.notebook_page = 0
			_render_notebook_page()
			notebook_modal.visible = true
	)

func _on_btn_confirm_start_video_pressed() -> void:
	_play_sfx("click")
	var chosen_name := name_line_edit.text.strip_edges()
	if chosen_name.is_empty():
		chosen_name = str(GameState.CHARACTER_PROFILES.get(pending_char_id, {}).get("name", "Raka"))
	GameState.start_new_game(chosen_name, true, pending_char_id, pending_scavenge_mode, pending_chapter_num)
	if GameState.current_chapter <= 1:
		name_input_modal.visible = false
		title_screen_layer.visible = false
		_start_opening_video()
	else:
		_launch_chapter_intro_and_start()

func _on_btn_cancel_name_pressed() -> void:
	_play_sfx("click")
	name_input_modal.visible = false

func _on_btn_title_options_pressed() -> void:
	_play_sfx("click")
	_apply_audio_settings()
	if options_backdrop != null:
		options_backdrop.visible = true
	options_modal.visible = true

func _on_bgm_slider_value_changed(val: float) -> void:
	GameState.bgm_volume = clampf(val / 100.0, 0.0, 1.0)
	_apply_audio_settings()

func _on_sfx_slider_value_changed(val: float) -> void:
	GameState.sfx_volume = clampf(val / 100.0, 0.0, 1.0)
	_apply_audio_settings()

func _on_btn_test_audio_pressed() -> void:
	_play_sfx("unlock")

func _on_btn_opt_fullscreen_pressed() -> void:
	_play_sfx("click")
	is_fullscreen = not is_fullscreen
	GameState.fullscreen_pref = is_fullscreen
	if is_fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	btn_opt_fullscreen.text = GameState.T("opt_fs_on") if is_fullscreen else GameState.T("opt_fs_off")
	GameState.save_meta_data()

func _on_btn_close_options_pressed() -> void:
	_play_sfx("click")
	GameState.save_meta_data()
	if options_backdrop != null:
		options_backdrop.visible = false
	options_modal.visible = false

func _on_btn_title_quit_pressed() -> void:
	if GameState.has_active_session:
		GameState.save_game()
	get_tree().quit()

# KONFIRMASI TOMBOL RUMAH (🏠) DI KANAN ATAS AGAR TIDAK TIDAK SENGAJA KELUAR!
func _on_btn_back_to_title_pressed() -> void:
	if GameState.is_game_over or GameState.is_victory:
		_show_title_screen()
		return
	_open_confirm_modal(
		"back_to_menu",
		"🏠",
		GameState.L("Yakin ingin kembali ke Main Menu?\n(Progress-mu otomatis tersimpan di menu Continue)", "Return to Main Menu?\n(Your progress is auto-saved for Continue)")
	)

# =====================================================================
# 2. PEMUTAR VIDEO OPENING
# =====================================================================
func _start_opening_video() -> void:
	_stop_bgm()
	opening_video_elapsed = 0.0
	video_frame_cache.clear()
	if btn_skip_video != null:
		btn_skip_video.visible = false
	opening_video_layer.visible = true
	video_frame_rect.visible = true
	current_video_frame = 0
	video_frame_timer = 0.0
	is_playing_frame_video = true
	_display_video_frame(0)
	_play_opening_audio()

func _play_opening_audio() -> void:
	var wav_res := "res://assets/video/scene_opening_audio.wav"
	var stream := _load_audio_safe(wav_res)
	if stream != null:
		opening_audio_player.stream = stream
		var bgm_idx := AudioServer.get_bus_index(&"BGM")
		opening_audio_player.volume_db = 0.0 if bgm_idx >= 0 else _vol_to_db(GameState.bgm_volume)
		opening_audio_player.play()

func _prefetch_video_frame(frame_idx: int) -> void:
	if frame_idx < 0 or frame_idx >= total_video_frames or video_frame_cache.has(frame_idx):
		return
	var res_path := "res://assets/video/frames/f_%03d.jpg" % frame_idx
	if ResourceLoader.exists(res_path):
		ResourceLoader.load_threaded_request(res_path, "Texture2D")

func _display_video_frame(frame_idx: int) -> void:
	var tex: Texture2D = video_frame_cache.get(frame_idx, null) as Texture2D
	if tex == null:
		var res_path := "res://assets/video/frames/f_%03d.jpg" % frame_idx
		if ResourceLoader.load_threaded_get_status(res_path) == ResourceLoader.THREAD_LOAD_LOADED:
			tex = ResourceLoader.load_threaded_get(res_path) as Texture2D
		elif ResourceLoader.exists(res_path):
			tex = ResourceLoader.load(res_path) as Texture2D
		if tex != null:
			video_frame_cache[frame_idx] = tex
	if tex != null:
		video_frame_rect.texture = tex
	for ahead in range(1, 5):
		_prefetch_video_frame(frame_idx + ahead)
	var evict_keys: Array = []
	for k in video_frame_cache.keys():
		if int(k) < frame_idx - 2:
			evict_keys.append(k)
	for ek in evict_keys:
		video_frame_cache.erase(ek)

func _on_btn_skip_video_pressed() -> void:
	_on_opening_video_finished()

func _on_opening_video_finished() -> void:
	is_playing_frame_video = false
	video_frame_cache.clear()
	if opening_audio_player.playing:
		opening_audio_player.stop()
	opening_video_layer.visible = false
	_start_gameplay_room(true, GameState.is_scavenge_mode)

func _start_scavenge_phase() -> void:
	if scavenge_overlay == null:
		GameState.finish_scavenge_phase()
		GameState.notebook_page = 0
		_render_notebook_page()
		notebook_modal.visible = true
		return
	var food_svg := "res://assets/props/soup_en.svg" if GameState.language == "en" else "res://assets/props/soup.svg"
	var icon_map := {
		"food": food_svg,
		"water": "res://assets/props/water.svg",
		"medkit": "res://assets/props/medkit.svg",
		"rat_poison": "res://assets/props/prop_poison.svg",
		"toolkit": "res://assets/props/prop_toolkit.svg",
		"power_cell": "res://assets/props/prop_game.svg",
		"has_radio": "res://assets/props/prop_radio.svg"
	}
	if GameState.current_chapter == 2:
		scavenge_slot_keys = ["food", "water", "toolkit", "power_cell", "toolkit", "medkit", "power_cell", "has_radio"]
	elif GameState.current_chapter == 3:
		scavenge_slot_keys = ["food", "water", "rat_poison", "toolkit", "water", "medkit", "rat_poison", "has_radio"]
	elif GameState.current_chapter == 4:
		scavenge_slot_keys = ["food", "water", "toolkit", "power_cell", "medkit", "toolkit", "water", "has_radio"]
	elif GameState.current_chapter >= 5:
		scavenge_slot_keys = ["food", "water", "medkit", "medkit", "toolkit", "rat_poison", "power_cell", "has_radio"]
	else:
		scavenge_slot_keys = ["food", "water", "medkit", "rat_poison", "toolkit", "food", "water", "has_radio"]
	scavenge_slot_keys.shuffle()
	for i in range(scav_buttons.size()):
		var btn: Button = scav_buttons[i]
		if btn == null or i >= scavenge_slot_keys.size():
			continue
		btn.visible = true
		btn.disabled = false
		var icon_rect := btn.get_node_or_null("Icon") as TextureRect
		if icon_rect != null:
			icon_rect.texture = _load_svg_safe(str(icon_map.get(scavenge_slot_keys[i], food_svg)))
	scavenge_time_left = SCAVENGE_DURATION
	scavenge_active = true
	room_hotspots.visible = false
	btn_open_journal.visible = false
	_set_node_text("CanvasLayerUI/ScavengeOverlay/ScavengeBanner/ScavengeSubLbl", GameState.adapt_text_for_chapter(GameState.T("scav_sub")))
	scavenge_overlay.visible = true
	_play_sfx("unlock")
	_show_toast(GameState.L("⚡ FASE PANIK 15 DETIK! Klik barang berkilau untuk diamankan ke %s!", "⚡ 15-SECOND PANIC RUSH! Click shining items to secure them for %s!") % GameState.get_home_name())

func _collect_scavenge_item(slot_idx: int) -> void:
	if not scavenge_active or slot_idx < 0 or slot_idx >= scav_buttons.size():
		return
	var btn: Button = scav_buttons[slot_idx]
	if btn == null or not btn.visible:
		return
	btn.visible = false
	btn.disabled = true
	var item_key: String = scavenge_slot_keys[slot_idx] if slot_idx < scavenge_slot_keys.size() else "food"
	_play_sfx("consume")
	_flash_screen(Color(1.0, 0.85, 0.25, 1.0), 0.16, 0.2)
	var note := GameState.apply_scavenge_pickup(item_key, 1)
	if not note.is_empty():
		_show_toast(GameState.L("✓ Diamankan: ", "✓ Secured: ") + note)
	var remaining := 0
	for b in scav_buttons:
		if b != null and b.visible:
			remaining += 1
	if remaining == 0:
		_finish_scavenge_phase()

func _finish_scavenge_phase() -> void:
	if not scavenge_active:
		return
	scavenge_active = false
	if scavenge_overlay != null:
		scavenge_overlay.visible = false
	btn_open_journal.visible = true
	GameState.finish_scavenge_phase()
	_play_sfx("unlock")
	_flash_screen(Color(0.25, 0.85, 0.5, 1.0), 0.22, 0.3)
	GameState.notebook_page = 0
	_render_notebook_page()
	notebook_modal.visible = true

func _on_btn_scav_1_pressed() -> void:
	_collect_scavenge_item(0)

func _on_btn_scav_2_pressed() -> void:
	_collect_scavenge_item(1)

func _on_btn_scav_3_pressed() -> void:
	_collect_scavenge_item(2)

func _on_btn_scav_4_pressed() -> void:
	_collect_scavenge_item(3)

func _on_btn_scav_5_pressed() -> void:
	_collect_scavenge_item(4)

func _on_btn_scav_6_pressed() -> void:
	_collect_scavenge_item(5)

func _on_btn_scav_7_pressed() -> void:
	_collect_scavenge_item(6)

func _on_btn_scav_8_pressed() -> void:
	_collect_scavenge_item(7)

# =====================================================================
# 3. UPDATE SIMBOL STATUS, STOK SEIMBANG (3 SUP & 3 AIR), & GLOW EVENT TAB 3
# =====================================================================
func _start_character_breathing() -> void:
	var tween := create_tween().set_loops()
	tween.tween_property(survivor_sprite, "scale", Vector2(1.0, 1.03), 1.6).set_trans(Tween.TRANS_SINE)
	tween.tween_property(survivor_sprite, "scale", Vector2(1.0, 1.0), 1.6).set_trans(Tween.TRANS_SINE)

func _update_event_tab_glow() -> void:
	var sev := GameState.get_room_event_severity()
	if sev == "danger":
		if journal_alert_badge != null:
			journal_alert_badge.visible = true
			journal_alert_badge.text = "!"
			journal_alert_badge.add_theme_color_override("font_color", Color(1.0, 0.22, 0.22, 1.0))
		if btn_tab_3 != null:
			btn_tab_3.add_theme_stylebox_override("normal", style_tab_danger)
			btn_tab_3.tooltip_text = GameState.L("3. GANGGUAN DARURAT (BAHAYA MERAH — Cek Sekarang!)", "3. CRITICAL HAZARD (RED ALERT — Check Now!)")
	elif sev == "warning":
		if journal_alert_badge != null:
			journal_alert_badge.visible = true
			journal_alert_badge.text = "!"
			journal_alert_badge.add_theme_color_override("font_color", Color(1.0, 0.85, 0.15, 1.0))
		if btn_tab_3 != null:
			btn_tab_3.add_theme_stylebox_override("normal", style_tab_warn)
			btn_tab_3.tooltip_text = GameState.L("3. GANGGUAN KAMAR (PERINGATAN KUNING — Cek Sebelum Tidur!)", "3. ROOM DISTURBANCE (YELLOW WARNING — Handle Before Sleep!)")
	else:
		if journal_alert_badge != null:
			journal_alert_badge.visible = false
		if btn_tab_3 != null:
			btn_tab_3.add_theme_stylebox_override("normal", style_tab_empty)
			btn_tab_3.tooltip_text = GameState.L("3. Gangguan Kamar (Aman)", "3. Room Disturbances (All Clear)")

func _update_room_hazard_visual() -> void:
	if room_hazard_visual == null or hazard_icon_lbl == null or btn_click_hazard == null:
		return
	var in_vn := vn_dialogue_layer != null and vn_dialogue_layer.visible
	var any_blocking := _is_any_modal_open() or scavenge_active or in_vn or GameState.is_game_over or GameState.is_victory
	var show_haz := GameState.has_unresolved_room_event() and (not any_blocking) and (title_screen_layer == null or not title_screen_layer.visible) and (opening_video_layer == null or not opening_video_layer.visible)
	if not show_haz:
		if hazard_tween != null and hazard_tween.is_valid():
			hazard_tween.kill()
		room_hazard_visual.visible = false
		btn_click_hazard.visible = false
		if living_hazard_overlay != null:
			living_hazard_overlay.visible = false
		return
	var ev := GameState.current_room_event
	var ev_id := str(ev.get("id", ""))
	var zone := RoomEventActionScene.get_hazard_zone(ev_id, GameState.current_chapter)
	var target_pos: Vector2 = zone["badge_pos"] as Vector2
	var icon_str := "⚠️"
	match ev_id:
		"rat_shelf", "rat_pack":
			icon_str = "🐀"
		"mutant_rat":
			icon_str = "🐀"
		"roach_bed":
			icon_str = "🪳"
		"green_pipe":
			icon_str = "🧪"
		"toxic_mold":
			icon_str = "🍄"
		"gas_vent":
			icon_str = "💨"
		"short_circuit":
			icon_str = "⚡"
		"final_quake":
			icon_str = "🧱"
	room_hazard_visual.size = Vector2(54.0, 44.0)
	room_hazard_visual.pivot_offset = Vector2(27.0, 22.0)
	room_hazard_visual.position = target_pos
	btn_click_hazard.size = Vector2(60.0, 50.0)
	btn_click_hazard.position = target_pos - Vector2(3.0, 3.0)
	hazard_icon_lbl.add_theme_font_size_override("font_size", 22)
	hazard_icon_lbl.text = icon_str
	var panel_st := style_tab_danger if GameState.get_room_event_severity() == "danger" else style_tab_warn
	room_hazard_visual.add_theme_stylebox_override("panel", panel_st)
	var was_vis := room_hazard_visual.visible
	room_hazard_visual.visible = true
	btn_click_hazard.visible = true
	if living_hazard_overlay != null:
		living_hazard_overlay.visible = true
		living_hazard_overlay.queue_redraw()
	if not was_vis:
		if hazard_tween != null and hazard_tween.is_valid():
			hazard_tween.kill()
		room_hazard_visual.scale = Vector2.ONE
		hazard_tween = create_tween().set_loops()
		hazard_tween.tween_property(room_hazard_visual, "scale", Vector2(1.08, 1.08), 0.7).set_trans(Tween.TRANS_SINE)
		hazard_tween.tween_property(room_hazard_visual, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)

func _on_state_updated() -> void:
	var locked_end := GameState.is_game_over or GameState.is_victory
	var in_vn := vn_dialogue_layer != null and vn_dialogue_layer.visible
	room_hotspots.visible = (not title_screen_layer.visible) and (not opening_video_layer.visible) and (not locked_end) and (not scavenge_active) and (not in_vn)
	if room_lamp_overlay != null:
		room_lamp_overlay.visible = (not title_screen_layer.visible) and (not opening_video_layer.visible)
		if room_lamp_overlay.visible:
			room_lamp_overlay.queue_redraw()
	if chapter_backdrop_overlay != null:
		chapter_backdrop_overlay.visible = (not title_screen_layer.visible) and (not opening_video_layer.visible)
		if chapter_backdrop_overlay.visible:
			var bk_dusk: Color = Color(0.97, 0.89, 0.82, 1.0) if (not GameState.is_night_time and GameState.action_points == 1) else Color(1.0, 1.0, 1.0, 1.0)
			chapter_backdrop_overlay.modulate = bk_dusk
			chapter_backdrop_overlay.queue_redraw()
	var is_ch4_props: bool = (GameState.current_chapter == 4)
	if soup_sprite_1 != null and soup_sprite_2 != null and soup_sprite_3 != null:
		var sy_p: float = 220.0 if is_ch4_props else 224.0
		soup_sprite_1.position = Vector2(258.0 if is_ch4_props else 256.0, sy_p)
		soup_sprite_2.position = Vector2(303.0 if is_ch4_props else 302.0, sy_p)
		soup_sprite_3.position = Vector2(348.0, sy_p)
	if water_sprite_1 != null and water_sprite_2 != null:
		var wy_p: float = 314.0 if is_ch4_props else 312.0
		water_sprite_1.position = Vector2(258.0 if is_ch4_props else 256.0, wy_p)
		water_sprite_2.position = Vector2(303.0 if is_ch4_props else 302.0, wy_p)
		if water_sprite_3 != null:
			water_sprite_3.position = Vector2(348.0, wy_p)
	if medkit_sprite != null:
		medkit_sprite.position = Vector2(264.0, 404.0) if is_ch4_props else Vector2(272.0, 402.0)
	if poison_sprite != null:
		poison_sprite.position = Vector2(341.0, 404.0) if is_ch4_props else Vector2(342.0, 402.0)
	if btn_click_medkit != null:
		btn_click_medkit.position = Vector2(226.0, 366.0) if is_ch4_props else Vector2(228.0, 362.0)
		btn_click_medkit.size = Vector2(76.0, 74.0) if is_ch4_props else Vector2(80.0, 78.0)
	if btn_click_poison != null:
		btn_click_poison.position = Vector2(304.0, 366.0) if is_ch4_props else Vector2(312.0, 362.0)
		btn_click_poison.size = Vector2(76.0, 74.0) if is_ch4_props else Vector2(64.0, 78.0)
	if btn_click_bed != null:
		btn_click_bed.position = Vector2(898.0, 260.0) if is_ch4_props else Vector2(918.0, 350.0)
		btn_click_bed.size = Vector2(358.0, 266.0) if is_ch4_props else Vector2(324.0, 155.0)
	if btn_click_chapter_prop != null:
		var ch_p: int = GameState.current_chapter
		btn_click_chapter_prop.visible = (ch_p >= 2) and (not locked_end)
		if ch_p == 2:
			btn_click_chapter_prop.position = Vector2(745.0, 124.0)
			btn_click_chapter_prop.size = Vector2(176.0, 78.0)
		elif ch_p == 3:
			btn_click_chapter_prop.position = Vector2(835.0, 150.0)
			btn_click_chapter_prop.size = Vector2(148.0, 190.0)
		elif ch_p == 4:
			btn_click_chapter_prop.position = Vector2(692.0, 86.0)
			btn_click_chapter_prop.size = Vector2(108.0, 224.0)
		elif ch_p == 5:
			btn_click_chapter_prop.position = Vector2(790.0, 145.0)
			btn_click_chapter_prop.size = Vector2(170.0, 108.0)
	if room_tooltip != null and room_tooltip.visible:
		_refresh_tooltip_content_and_pos()
	_set_node_text("CanvasLayerUI/DoorActionModal/DoorCard/BtnDoorReinforce", GameState.adapt_text_for_chapter(GameState.T("door_reinforce")))
	if bgm_audio_player != null:
		bgm_audio_player.pitch_scale = 1.0

	# 1. Visibilitas Aset Visual Logistik di Kamar (3 Sup & 3 Air Seimbang!)
	var lang_key := "en" if GameState.language == "en" else "id"
	var stex: Texture2D = soup_textures.get(lang_key, soup_textures.get("id"))
	if stex != null:
		for sp in [soup_sprite_1, soup_sprite_2, soup_sprite_3]:
			if sp != null and sp.texture != stex:
				sp.texture = stex
	var f_count: int = int(GameState.inventory["food"])
	soup_sprite_1.visible = (f_count >= 1) or GameState.half_soup_open
	soup_sprite_2.visible = f_count >= 2
	soup_sprite_3.visible = f_count >= 3
	btn_click_soup.disabled = locked_end

	var w_count: int = int(GameState.inventory["water"])
	water_sprite_1.visible = w_count >= 1
	water_sprite_2.visible = w_count >= 2
	if water_sprite_3 != null:
		water_sprite_3.visible = w_count >= 3
	btn_click_water.disabled = locked_end

	var m_count: int = int(GameState.inventory["medkit"])
	medkit_sprite.visible = m_count >= 1
	btn_click_medkit.disabled = locked_end

	var p_count: int = int(GameState.inventory.get("rat_poison", 0))
	poison_sprite.visible = p_count >= 1
	btn_click_poison.visible = not locked_end

	var t_count: int = int(GameState.inventory.get("toolkit", 0))
	var rp_count: int = int(GameState.inventory.get("radio_parts", 0))
	toolkit_sprite.visible = (t_count >= 1) or (rp_count >= 1 and not bool(GameState.inventory.get("has_radio", false)))
	btn_click_toolkit.visible = not locked_end

	var has_pipe: bool = bool(GameState.inventory.get("weapon", false))
	pipe_sprite.visible = has_pipe

	var has_game: bool = bool(GameState.inventory.get("game_console", true))
	game_sprite.visible = has_game
	btn_click_game.visible = has_game and (not locked_end)

	var has_radio: bool = bool(GameState.inventory.get("has_radio", false))
	radio_sprite.visible = has_radio
	btn_click_radio.visible = has_radio and (not locked_end)

	# Visibilitas Properti Tahapan Ending di Kamar 404!
	if keycard_sprite != null:
		keycard_sprite.visible = bool(GameState.quest_flags.get("has_keycard_405", false))
	if flare_sprite != null:
		flare_sprite.visible = bool(GameState.quest_flags.get("has_roof_flare", false))
	if vaccine_sprite != null:
		vaccine_sprite.visible = bool(GameState.quest_flags.get("has_vaccine_case", false))
	if cutter_sprite != null:
		cutter_sprite.visible = bool(GameState.quest_flags.get("has_bolt_cutter", false))

	var bar_tint: Color = Color(0.55, 0.64, 0.74, 1.0) if GameState.current_chapter >= 2 else Color(1.0, 1.0, 1.0, 1.0)
	if barricade_strong_sprite != null:
		barricade_strong_sprite.visible = (GameState.barricade >= 55)
		barricade_strong_sprite.modulate = bar_tint
	if barricade_broken_sprite != null:
		barricade_broken_sprite.visible = (GameState.barricade < 55)
		barricade_broken_sprite.modulate = bar_tint
	if tin_alarm_sprite != null:
		tin_alarm_sprite.visible = bool(GameState.crafted_upgrades.get("tin_alarm", false))
	if rain_catcher_sprite != null:
		rain_catcher_sprite.visible = bool(GameState.crafted_upgrades.get("rain_catcher", false)) and (GameState.current_chapter != 3)
		rain_catcher_sprite.position = Vector2(705.0, 412.0) if GameState.current_chapter == 4 else Vector2(656.0, 282.0)

	if survivor_sprite != null:
		survivor_sprite.visible = (not in_vn)
		var char_id := GameState.selected_character
		var vis_state := GameState.get_character_visual_state()
		var char_tex: Texture2D = null
		if char_id == "siska":
			char_tex = char_state_textures.get("siska_%s" % vis_state, char_state_textures.get("siska"))
		elif char_id == "bima":
			char_tex = char_state_textures.get("bima_%s" % vis_state, char_state_textures.get("bima"))
		else:
			char_tex = char_state_textures.get(vis_state, char_state_textures.get("normal"))
		if char_tex != null:
			survivor_sprite.texture = char_tex
		match vis_state:
			"injured":
				survivor_sprite.modulate = Color(1.0, 0.90, 0.90, 1.0)
			"stressed":
				survivor_sprite.modulate = Color(0.92, 0.94, 1.0, 1.0)
			_:
				survivor_sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)

	if not title_screen_layer.visible and not opening_video_layer.visible and GameState.stage > 0:
		if GameState.health < last_known_health:
			_flash_screen(Color(0.95, 0.14, 0.14, 1.0), 0.34, 0.42)
			_shake_camera()
		if GameState.is_night_time and not last_known_night:
			_flash_screen(Color(0.95, 0.48, 0.18, 1.0), 0.26, 0.65)
			SynthAudio.play(sfx_audio_player, "light_click", GameState.sfx_volume)
			if room_lamp_overlay != null:
				room_lamp_overlay.trigger_swing(0.12)
		if locked_end and not last_locked_end:
			_flash_screen(Color(0.85, 0.08, 0.08, 1.0) if GameState.is_game_over else Color(1.0, 0.96, 0.80, 1.0), 0.46, 0.60)
		var cur_lvl: int = GameState.get_current_level()
		if cur_lvl > last_known_level:
			_spawn_floating_text(GameState.L("⬆️ ANCAMAN NAIK: TINGKAT %d/5!", "⬆️ THREAT LEVEL UP: LVL %d/5!") % cur_lvl, Vector2(640.0, 148.0), GameState.get_level_color())
			_show_toast(GameState.L("☣ Tingkat Ancaman naik ke %d/5! Zombie lebih ganas dan persediaan lebih langka.", "☣ Threat Level increased to LVL %d/5! Zombies are fiercer and supplies are scarcer.") % cur_lvl)
		last_known_level = cur_lvl
	last_known_health = GameState.health
	last_known_night = GameState.is_night_time
	last_locked_end = locked_end

	_update_room_hazard_visual()

	if critical_vignette != null:
		critical_vignette.visible = GameState.is_in_critical_danger() and (not title_screen_layer.visible) and (not opening_video_layer.visible) and (not locked_end)

	# 2. Simbol Status di Pojok Kiri Atas
	badge_injured.visible = GameState.is_injured
	badge_hungry.visible = GameState.is_hungry
	badge_thirsty.visible = GameState.is_thirsty
	badge_stressed.visible = GameState.is_stressed

	# 3. Indikator Waktu Pagi/Siang/Sore/Malam + Sisa Action Points (AP) + Hari
	var time_symbol := "🌙" if GameState.is_night_time else ("🌆" if GameState.action_points == 1 else "☀️")
	day_big_label.text = "%s CH%d • DAY %d/10" % [time_symbol, GameState.current_chapter, GameState.day]
	if room_bg_sprite != null:
		room_bg_sprite.modulate = GameState.get_chapter_config().get("tint", Color(1.0, 1.0, 1.0, 1.0))
	if level_sub_label != null:
		var cur_l: int = GameState.get_current_level()
		var tier_tag: String = ""
		match cur_l:
			1:
				tier_tag = GameState.L("AMAN", "SAFE")
			2:
				tier_tag = GameState.L("WASPADA", "ALERT")
			3:
				tier_tag = GameState.L("BAHAYA", "DANGER")
			4:
				tier_tag = GameState.L("KRITIS", "CRITICAL")
			_:
				tier_tag = GameState.L("PUNCAK", "PEAK")
		level_sub_label.text = "%s/5 • %s" % [GameState.get_level_name(), tier_tag]
		level_sub_label.add_theme_color_override("font_color", GameState.get_level_color())
		level_sub_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 1.0))
		level_sub_label.add_theme_constant_override("outline_size", 4)
	if time_phase_label != null:
		time_phase_label.text = GameState.get_day_phase_label()
		if GameState.is_night_time or GameState.action_points <= 0:
			time_phase_label.add_theme_color_override("font_color", Color(0.55, 0.78, 1.0, 1.0))
		elif GameState.action_points == 1:
			time_phase_label.add_theme_color_override("font_color", Color(1.0, 0.56, 0.32, 1.0))
		elif GameState.action_points == 2:
			time_phase_label.add_theme_color_override("font_color", Color(1.0, 0.80, 0.32, 1.0))
		else:
			time_phase_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.48, 1.0))

	if goal_hint_banner != null and goal_hint_label != null:
		var obj_txt := GameState.get_active_daily_objective_hint()
		goal_hint_banner.visible = (not obj_txt.is_empty()) and (not in_vn) and (not locked_end)
		if goal_hint_banner.visible:
			goal_hint_label.text = obj_txt
			var urgent_col: bool = GameState.has_unresolved_room_event() or GameState.hunger <= 35 or GameState.thirst <= 35 or GameState.is_injured
			goal_hint_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.48, 1.0) if urgent_col else Color(0.98, 0.92, 0.66, 0.98))

	# 4. Situasi Ruangan Berbeda antara Pagi/Siang/Sore/Malam
	if room_bg != null:
		if GameState.is_night_time and room_tex_night != null:
			room_bg.texture = room_tex_night
			room_bg.modulate = Color(1.0, 1.0, 1.0, 1.0)
		elif room_tex_morning != null:
			room_bg.texture = room_tex_morning
			if GameState.action_points == 1:
				room_bg.modulate = Color(0.95, 0.83, 0.72, 1.0)
			else:
				match GameState.get_current_level():
					1, 2:
						room_bg.modulate = Color(1.0, 1.0, 1.0, 1.0)
					3:
						room_bg.modulate = Color(0.98, 0.94, 0.90, 1.0)
					_:
						room_bg.modulate = Color(0.97, 0.90, 0.88, 1.0)

	# 5. Update Glow Kuning / Merah pada Tab 3 (Event) & Tombol Buku Catatan
	_update_event_tab_glow()

	if notebook_modal.visible:
		_render_notebook_page()

func _show_toast(msg: String) -> void:
	if toast_banner == null or toast_label == null:
		return
	var fnt: Font = ThemeDB.fallback_font
	var fs: int = 15
	toast_label.add_theme_font_size_override("font_size", fs)
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var single_w: float = fnt.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var box_w: float = clampf(single_w + 46.0, 380.0, 920.0)
	var inner_w: float = maxf(240.0, box_w - 32.0)
	var wrapped_sz: Vector2 = fnt.get_multiline_string_size(msg, HORIZONTAL_ALIGNMENT_CENTER, inner_w, fs)
	var box_h: float = clampf(ceilf(wrapped_sz.y) + 20.0, 44.0, 128.0)
	toast_banner.size = Vector2(box_w, box_h)
	toast_banner.position = Vector2((1280.0 - box_w) * 0.5, 700.0 - box_h)
	toast_banner.visible = true
	toast_label.text = msg
	if toast_tween != null and toast_tween.is_valid():
		toast_tween.kill()
	toast_banner.modulate = Color(1, 1, 1, 1)
	var hold_t: float = clampf(2.8 + float(msg.length()) * 0.022, 3.0, 5.4)
	toast_tween = create_tween()
	toast_tween.tween_interval(hold_t)
	toast_tween.tween_property(toast_banner, "modulate:a", 0.0, 0.4)
	toast_tween.tween_callback(func(): toast_banner.visible = false)

# --- POPUP VALIDASI YES / NO SEBELUM EKSEKUSI AKSI OBJEK ---
func _open_confirm_modal(action_id: String, icon_str: String, desc_str: String, is_info_only: bool = false, yes_label: String = "", no_label: String = "") -> void:
	if (GameState.is_game_over or GameState.is_victory) and action_id != "back_to_menu":
		return
	pending_confirm_action = action_id
	confirm_icon_label.text = icon_str
	confirm_desc_label.text = desc_str
	if is_info_only:
		btn_confirm_yes.text = GameState.T("confirm_ok")
		btn_confirm_yes.position.x = 165.0
		btn_confirm_no.visible = false
	else:
		btn_confirm_yes.text = yes_label if not yes_label.is_empty() else GameState.T("confirm_yes")
		btn_confirm_yes.position.x = 52.0
		btn_confirm_no.visible = true
		btn_confirm_no.position.x = 278.0
		btn_confirm_no.text = no_label if not no_label.is_empty() else GameState.T("confirm_no")
	_restore_locked_ui_sizes()
	confirm_action_modal.visible = true

func _on_btn_confirm_yes_pressed() -> void:
	confirm_action_modal.visible = false
	var act := pending_confirm_action
	pending_confirm_action = ""
	match act:
		"radio":
			_play_sfx("radio")
			_flash_screen(Color(0.35, 0.85, 0.98, 1.0), 0.18, 0.3)
			GameState.use_radio_on_table()
		"radio_dual":
			_play_sfx("radio")
			_flash_screen(Color(0.25, 0.92, 0.65, 1.0), 0.24, 0.35)
			GameState.send_radio_evac_signal("hazmat")
		"sleep":
			_play_sfx("click")
			_execute_bed_sleep()
		"back_to_menu":
			_play_sfx("click")
			GameState.save_game()
			GameState.has_active_session = false
			_show_title_screen()
		"force_405":
			_play_sfx("unlock")
			var res := GameState.force_unlock_405_with_toolkits(GameState.use_weapon_on_loot)
			if res.get("mode", "") == "explore":
				pending_walk_visit_res = res
				if corridor_walk_scene != null:
					corridor_walk_scene.play_walk_to_target("405", GameState.use_weapon_on_loot)
				else:
					_open_room_explore_modal()
		"reopen_corridor":
			_play_sfx("click")
			_update_weapon_toggle_button()
			_update_corridor_visited_badges()
			door_action_modal.visible = true
		_:
			pass

func _on_btn_confirm_no_pressed() -> void:
	var prev_act := pending_confirm_action
	confirm_action_modal.visible = false
	pending_confirm_action = ""
	if prev_act == "force_405":
		_update_weapon_toggle_button()
		_update_corridor_visited_badges()
		door_action_modal.visible = true
	elif prev_act == "radio_dual":
		_play_sfx("radio")
		_flash_screen(Color(0.95, 0.85, 0.25, 1.0), 0.24, 0.35)
		GameState.send_radio_evac_signal("helicopter")

func _on_btn_click_soup_pressed() -> void:
	if _is_any_modal_open() or scavenge_active or GameState.is_game_over or GameState.is_victory:
		return
	if shelf_closeup_scene != null:
		shelf_closeup_scene.open_shelf("food")

func _on_btn_click_water_pressed() -> void:
	if _is_any_modal_open() or scavenge_active or GameState.is_game_over or GameState.is_victory:
		return
	if shelf_closeup_scene != null:
		shelf_closeup_scene.open_shelf("water")

func _on_btn_click_medkit_pressed() -> void:
	if _is_any_modal_open() or scavenge_active or GameState.is_game_over or GameState.is_victory:
		return
	if shelf_closeup_scene != null:
		shelf_closeup_scene.open_shelf("medkit")

func _on_btn_click_poison_pressed() -> void:
	if _is_any_modal_open() or scavenge_active or GameState.is_game_over or GameState.is_victory:
		return
	if shelf_closeup_scene != null:
		shelf_closeup_scene.open_shelf("misc")

func _on_shelf_closeup_closed(consumed_item: String) -> void:
	if consumed_item == "food":
		_spawn_floating_text(GameState.L("+KENYANG 🍲", "+FED 🍲"), Vector2(360, 220), Color(1.0, 0.85, 0.35, 1.0))
	elif consumed_item == "water":
		_spawn_floating_text(GameState.L("+SEGAR 💧", "+HYDRATED 💧"), Vector2(360, 280), Color(0.45, 0.88, 1.0, 1.0))
	elif consumed_item == "medkit":
		_spawn_floating_text(GameState.L("+SEMBUH ➕", "+HEALED ➕"), Vector2(360, 355), Color(0.42, 0.96, 0.55, 1.0))
	_on_state_updated()

func _on_btn_click_pipe_pressed() -> void:
	if _is_any_modal_open() or scavenge_active:
		return
	_play_sfx("click")
	if pipe_sprite != null:
		var tw := create_tween()
		tw.tween_property(pipe_sprite, "rotation_degrees", -18.0, 0.08)
		tw.tween_property(pipe_sprite, "rotation_degrees", 14.0, 0.10)
		tw.tween_property(pipe_sprite, "rotation_degrees", 0.0, 0.12).set_trans(Tween.TRANS_BACK)
	var pipe_txt: String = (GameState.L("Ketahanan Pipa Besi: %d/%d", "Iron Pipe Durability: %d/%d") % [GameState.weapon_durability, GameState.max_weapon_durability]) if GameState.inventory["weapon"] else (GameState.L("Pipa Besi Patah (0/%d)", "Iron Pipe Broken (0/%d)") % GameState.max_weapon_durability)
	_open_confirm_modal("info", "🔧", pipe_txt, true)

func _on_btn_click_window_pressed() -> void:
	if _is_any_modal_open() or scavenge_active:
		return
	_play_sfx("click")
	_open_window_scene()

func _on_btn_click_radio_pressed() -> void:
	if _is_any_modal_open() or scavenge_active:
		return
	_play_sfx("click")
	if GameState.radio_used_today:
		_open_confirm_modal("info", "📻", GameState.L("Radio sudah dinyalakan hari ini.", "Radio has already been used today."), true)
		return
	_open_radio_tuner()

func _on_btn_click_character_pressed() -> void:
	if _is_any_modal_open() or scavenge_active or GameState.is_game_over or GameState.is_victory:
		return
	_play_sfx("click")
	if survivor_sprite != null:
		var tw := create_tween()
		tw.tween_property(survivor_sprite, "scale", Vector2(1.06, 0.96), 0.08)
		tw.tween_property(survivor_sprite, "scale", Vector2(1.0, 1.0), 0.14).set_trans(Tween.TRANS_BACK)
	vn_from_sleep = false
	vn_mode = "char_chat"
	_open_vn_dialogue(GameState.build_char_tactic_vn())

func _on_btn_click_hazard_pressed() -> void:
	if _is_any_modal_open() or scavenge_active or GameState.is_game_over or GameState.is_victory:
		return
	var hz_id: String = str(GameState.current_room_event.get("id", ""))
	if GameState.current_chapter == 3 and hz_id in ["green_pipe", "gas_vent"]:
		SynthAudio.play(sfx_audio_player, "steam_hiss", GameState.sfx_volume * 0.45)
	elif GameState.current_chapter == 2 and hz_id == "short_circuit":
		SynthAudio.play(sfx_audio_player, "wire_spark", GameState.sfx_volume * 0.50)
	else:
		_play_sfx("click")
	GameState.notebook_page = 2
	_render_notebook_page()
	notebook_modal.visible = true
	_update_room_hazard_visual()

func _on_btn_click_game_pressed() -> void:
	if _is_any_modal_open() or scavenge_active or GameState.is_game_over or GameState.is_victory:
		return
	_play_sfx("click")
	if handheld_console_scene != null:
		handheld_console_scene.open_console()

func _on_handheld_console_closed(san_gain: int) -> void:
	if san_gain > 0:
		_spawn_floating_text("+%d%% %s 🎮" % [san_gain, GameState.L("WARAS", "SANITY")], Vector2(640, 280), Color(0.55, 0.96, 0.72, 1.0))
	_on_state_updated()

# =====================================================================
# 3B. 4 MICRO-SCENES INTERAKTIF: PEEPHOLE, WINDOW, RADIO TUNER, 404 DODGE
# =====================================================================
func _strip_bbcode(bb: String) -> String:
	var rx := RegEx.new()
	rx.compile("\\[/?[^\\]]+\\]")
	return rx.sub(bb, "", true)

func _open_peephole_scene(peek_res: Dictionary) -> void:
	if peephole_modal == null:
		return
	active_peep_visual = str(peek_res.get("visual", "hazmat"))
	peep_tremble_t = 0.0
	if active_peep_visual != "note":
		SynthAudio.play(sfx_audio_player, "breath_slow", GameState.sfx_volume * 0.48)
	var ctex: Texture2D = corridor_textures.get("en" if GameState.language == "en" else "id", corridor_textures.get("id"))
	if peep_corridor_bg != null and ctex != null:
		peep_corridor_bg.texture = ctex
	if peep_title != null:
		if GameState.current_chapter == 4:
			peep_title.text = GameState.L("👁️ MENGINTIP DARI CELAH TERPAL TENDA", "👁️ PEEKING THROUGH TENT TARP SLIT")
		elif GameState.current_chapter == 3:
			peep_title.text = GameState.L("👁️ MENGINTIP CELAH PALKA BASEMENT", "👁️ PEEKING THROUGH BASEMENT HATCH SLIT")
		elif GameState.current_chapter == 2:
			peep_title.text = GameState.L("👁️ MENGINTIP DARI PINTU POS LOBI", "👁️ PEEKING OUT LOBBY SECURITY DOOR")
		elif GameState.current_chapter >= 5:
			peep_title.text = GameState.L("👁️ MENGINTIP CELAH PINTU KARANTINA", "👁️ PEEKING THROUGH QUARANTINE SLIT")
		else:
			peep_title.text = GameState.adapt_text_for_chapter(GameState.T("peep_title"))
	if peep_sector_overlay != null:
		peep_sector_overlay.visible = (GameState.current_chapter >= 2)
		peep_sector_overlay.queue_redraw()
	if peep_bezel_mask != null:
		if GameState.current_chapter == 4:
			peep_bezel_mask.modulate = Color(0.25, 0.30, 0.25, 0.32)
		else:
			peep_bezel_mask.modulate = Color.WHITE
	if active_peep_visual == "note":
		if peep_npc_sprite != null:
			peep_npc_sprite.visible = false
		if peep_floor_note != null:
			peep_floor_note.visible = true
		if peep_corridor_bg != null:
			var ch_t: Color = GameState.get_chapter_config().get("tint", Color.WHITE) as Color
			peep_corridor_bg.modulate = Color(0.62, 0.68, 0.84, 1.0) * ch_t
	else:
		if peep_floor_note != null:
			peep_floor_note.visible = false
		if peep_npc_sprite != null:
			peep_npc_sprite.texture = npc_textures.get(active_peep_visual, npc_textures.get("hazmat"))
			peep_npc_sprite.modulate = Color(0.95, 0.97, 1.0, 1.0)
			peep_npc_sprite.visible = true
		if peep_corridor_bg != null:
			var ch_t2: Color = GameState.get_chapter_config().get("tint", Color.WHITE) as Color
			peep_corridor_bg.modulate = (Color(0.74, 0.36, 0.36, 1.0) if active_peep_visual == "zombie" else Color(0.62, 0.68, 0.84, 1.0)) * ch_t2
	if peep_sub_label != null:
		var clean_msg: String = GameState.adapt_text_for_chapter(_strip_bbcode(str(peek_res.get("msg", ""))))
		peep_sub_label.text = clean_msg if not clean_msg.is_empty() else GameState.L("Geser kursor untuk menggerakkan sudut pandang lensa pengintai...", "Move cursor to tilt the viewing lens angle...")
	_restore_locked_ui_sizes()
	_animate_modal_open(peephole_modal)
	if active_peep_visual in ["zombie", "bandit"]:
		_flash_screen(Color(0.85, 0.15, 0.15, 1.0), 0.16, 0.25)
		_shake_camera()

func _on_btn_close_peephole_pressed() -> void:
	_play_sfx("click")
	if peephole_modal != null:
		peephole_modal.visible = false

func _open_window_scene() -> void:
	if window_modal == null:
		return
	if win_rain_badge != null:
		win_rain_badge.visible = bool(GameState.crafted_upgrades.get("rain_catcher", false))
		if GameState.current_chapter == 3:
			win_rain_badge.text = GameState.L("🧪 FILTER KONDENSASI PIPA AKTIF", "🧪 PIPE CONDENSER FILTER ACTIVE")
		else:
			win_rain_badge.text = GameState.T("win_rain_active")
	if window_obs_label != null:
		window_obs_label.text = GameState.inspect_window()
	var win_titles := {
		1: GameState.L("🪟 JENDELA KAMAR 404 — LANTAI 4", "🪟 ROOM 404 WINDOW — 4TH FLOOR"),
		2: GameState.L("🪟 KACA DEPAN LOBI — LANTAI 1", "🪟 LOBBY GLASS FRONT — 1ST FLOOR"),
		3: GameState.L("🕳️ KISI VENTILASI BASEMENT", "🕳️ BASEMENT VENTILATION GRATE"),
		4: GameState.L("🗼 PENGAWASAN ATAP GEDUNG", "🗼 ROOFTOP LOOKOUT"),
		5: GameState.L("🚨 POS PENGAWAS KARANTINA", "🚨 QUARANTINE CHECKPOINT")
	}
	_set_node_text("CanvasLayerUI/WindowModal/WindowCard/WindowTitle", str(win_titles.get(GameState.current_chapter, win_titles[1])))
	_animate_modal_open(window_modal)

func _on_btn_close_window_pressed() -> void:
	_play_sfx("click")
	if window_modal != null:
		window_modal.visible = false

func _open_radio_tuner() -> void:
	if radio_tuner_modal == null:
		return
	radio_target_freq = snappedf(randf_range(89.2, 107.2), 0.2)
	radio_scanning = false
	radio_was_locked = false
	radio_last_static_ms = 0
	var dual := GameState.has_dual_radio_routes()
	if btn_radio_route_a != null:
		btn_radio_route_a.visible = dual
	if btn_radio_route_b != null:
		btn_radio_route_b.visible = dual
	if btn_radio_lock != null:
		btn_radio_lock.visible = not dual
	if btn_radio_scan != null:
		btn_radio_scan.visible = not dual
	if radio_slider != null:
		radio_slider.set_value_no_signal(94.2)
	_update_radio_tuner_readout()
	radio_tuner_modal.visible = true

func _update_radio_tuner_readout() -> void:
	if radio_slider == null:
		return
	var cur := radio_slider.value
	var dual := GameState.has_dual_radio_routes()
	if dual:
		if radio_freq_lcd != null:
			radio_freq_lcd.text = GameState.L("📻 DUA GELOMBANG EVAKUASI AKTIF!", "📻 DUAL EVACUATION CHANNELS READY!")
		if radio_target_lbl != null:
			var air_dest: String = GameState.L("Titik Udara Karantina", "Quarantine Airlift") if GameState.current_chapter >= 5 else GameState.L("Helikopter Atap", "Rooftop Chopper")
			radio_target_lbl.text = "104.5 MHz (%s)   |   108.0 MHz (%s)" % [GameState.L("Regu Hazmat", "Hazmat Squad"), air_dest]
		if radio_signal_fill != null:
			radio_signal_fill.size.x = 574.0
			radio_signal_fill.color = Color(0.28, 0.94, 0.56, 0.98)
		if radio_info_text != null:
			radio_info_text.text = GameState.L("[color=#4ade80]Dua tim penyelamat merespons! Pilih regu evakuasi di bawah untuk dipanggil malam ini.[/color]", "[color=#4ade80]Both rescue frequencies are open! Pick which extraction team to call tonight below.[/color]")
		return

	var dist := absf(cur - radio_target_freq)
	var strength := clampf(1.0 - (dist / 8.0), 0.05, 1.0)
	var lock_tol := 1.35 if GameState.radar_calibrated_today else 0.65
	var locked := dist <= lock_tol
	if locked and not radio_was_locked and sfx_audio_player != null:
		SynthAudio.play(sfx_audio_player, "keycard_beep", GameState.sfx_volume * 0.65)
	radio_was_locked = locked
	var ch_band: String = GameState.L("Relai Lobi", "Lobby Relay") if GameState.current_chapter == 2 else (GameState.L("Saluran Basement", "Basement Band") if GameState.current_chapter == 3 else (GameState.L("Menara Atap", "Roof Tower") if GameState.current_chapter == 4 else (GameState.L("Kanal Karantina", "Quarantine Band") if GameState.current_chapter >= 5 else GameState.L("Gelombang Darurat", "Emergency Band"))))
	if radio_signal_fill != null:
		radio_signal_fill.size.x = maxf(16.0, 574.0 * strength)
		if locked:
			radio_signal_fill.color = Color(0.28, 0.95, 0.55, 0.98)
		elif strength >= 0.55:
			radio_signal_fill.color = Color(0.98, 0.78, 0.22, 0.96)
		else:
			radio_signal_fill.color = Color(0.92, 0.28, 0.24, 0.95)
	if radio_freq_lcd != null:
		var state_txt := GameState.L("SINYAL JELAS!", "SIGNAL LOCKED!") if locked else GameState.L("MENCARI...", "SEARCHING...")
		radio_freq_lcd.text = "📻 %.1f MHz  •  %s" % [cur, state_txt]
	if radio_target_lbl != null:
		var boost_tag := GameState.L(" [RADAR 2x +10%]", " [RADAR 2x +10%]") if GameState.radar_calibrated_today else ""
		radio_target_lbl.text = (GameState.L("🎯 Target %s: %.1f MHz", "🎯 %s Target: %.1f MHz") % [ch_band, radio_target_freq]) + boost_tag
	if btn_radio_lock != null:
		btn_radio_lock.disabled = (not locked) or GameState.radio_used_today
	if radio_info_text != null:
		var bonus_s: int = 35 if GameState.radar_calibrated_today else 25
		if locked:
			radio_info_text.text = GameState.L("[color=#4ade80][b]Sinyal Terkunci![/b] Klik [KUNCI SINYAL & KIRIM] untuk mendengarkan siaran & memulihkan +%d%% Kewarasan (1 AP).[/color]", "[color=#4ade80][b]Signal Locked![/b] Click [LOCK SIGNAL & TRANSMIT] to tune in & restore +%d%% Sanity (1 AP).[/color]") % bonus_s
		else:
			radio_info_text.text = GameState.L("Geser pengatur frekuensi atau tekan PINDAI FREKUENSI mendekati %.1f MHz hingga bilah sinyal hijau penuh.", "Drag the frequency slider or hit SCAN FREQUENCY close to %.1f MHz until the green signal bar locks.") % radio_target_freq

func _on_radio_slider_value_changed(_val: float) -> void:
	radio_scanning = false
	var now_ms: int = Time.get_ticks_msec()
	if now_ms - radio_last_static_ms >= 135:
		radio_last_static_ms = now_ms
		if sfx_audio_player != null:
			SynthAudio.play(sfx_audio_player, "radio_static", GameState.sfx_volume * 0.28, 0.92, 1.12)
	_update_radio_tuner_readout()

func _on_btn_radio_scan_pressed() -> void:
	SynthAudio.play(sfx_audio_player, "radio_static", GameState.sfx_volume * 0.72)
	radio_scanning = true

func _on_btn_radio_lock_pressed() -> void:
	if radio_tuner_modal != null:
		radio_tuner_modal.visible = false
	_play_sfx("radio")
	_flash_screen(Color(0.35, 0.85, 0.98, 1.0), 0.18, 0.3)
	GameState.use_radio_on_table()
	var gain_txt := "+35% WARAS 📻" if (GameState.language == "id" and GameState.radar_calibrated_today) else ("+35% SANITY 📻" if GameState.radar_calibrated_today else ("+25% WARAS 📻" if GameState.language == "id" else "+25% SANITY 📻"))
	_spawn_floating_text(gain_txt, Vector2(740, 260), Color(0.45, 0.92, 1.0, 1.0))
	var evac_queued: bool = bool(GameState.quest_flags.get("hazmat_signal_sent", false)) or bool(GameState.quest_flags.get("heli_signal_sent", false))
	if not evac_queued and not GameState.is_game_over and not GameState.is_victory:
		vn_from_sleep = false
		vn_mode = "radio_comms"
		_open_vn_dialogue(GameState.build_radio_comms_vn())

func _on_btn_radio_route_a_pressed() -> void:
	if radio_tuner_modal != null:
		radio_tuner_modal.visible = false
	_play_sfx("radio")
	_flash_screen(Color(0.25, 0.92, 0.65, 1.0), 0.24, 0.35)
	GameState.send_radio_evac_signal("hazmat")

func _on_btn_radio_route_b_pressed() -> void:
	if radio_tuner_modal != null:
		radio_tuner_modal.visible = false
	_play_sfx("radio")
	_flash_screen(Color(0.95, 0.85, 0.25, 1.0), 0.24, 0.35)
	GameState.send_radio_evac_signal("helicopter")

func _on_btn_close_radio_pressed() -> void:
	_play_sfx("click")
	radio_scanning = false
	if radio_tuner_modal != null:
		radio_tuner_modal.visible = false

func _on_btn_click_toolkit_pressed() -> void:
	if _is_any_modal_open() or scavenge_active or GameState.is_game_over or GameState.is_victory:
		return
	_play_sfx("click")
	if craft_assembly_scene != null:
		craft_assembly_scene.open_workbench("")

func _on_craft_workbench_closed(crafted_any: bool) -> void:
	if crafted_any:
		_spawn_floating_text(GameState.L("🧰 RAKITAN AKTIF!", "🧰 GEAR ASSEMBLED!"), Vector2(540, 340), Color(0.45, 0.96, 0.62, 1.0))
	_on_state_updated()

# =====================================================================
# 4. INTERAKSI PINTU KAMAR 404
# =====================================================================
func _on_btn_click_door_pressed() -> void:
	if _is_any_modal_open() or scavenge_active or GameState.is_game_over or GameState.is_victory:
		return
	if GameState.is_night_time or GameState.door_used_today:
		var rest_word: String = GameState.L("Tenda Atap", "Rooftop Tent") if GameState.current_chapter == 4 else (GameState.L("Velbed", "Cot") if GameState.current_chapter in [2, 5] else GameState.L("Tempat Tidur", "Bed"))
		var exit_word: String = GameState.L("Akses Atap", "Roof Deck") if GameState.current_chapter == 4 else (GameState.L("Palka Basement", "Basement Hatch") if GameState.current_chapter == 3 else (GameState.L("Pintu", "Door") if GameState.current_chapter == 1 else GameState.L("Gerbang", "Gate")))
		_show_toast(GameState.L("🌙 Sudah malam / %s sudah dipakai! Klik %s untuk melewati malam.", "🌙 It's night / %s already used today! Click the %s to sleep.") % [exit_word, rest_word])
		_shake_camera()
		return
	_update_weapon_toggle_button()
	_update_corridor_visited_badges()
	_set_node_text("CanvasLayerUI/DoorActionModal/DoorCard/DoorTitle", GameState.get_corridor_title())
	_set_node_text("CanvasLayerUI/DoorActionModal/DoorCard/BtnDoorLoot/LootBadgeLbl", GameState.get_slot_code("corridor"))
	if door_card_rect != null:
		door_card_rect.modulate = GameState.get_chapter_config().get("tint", Color(1.0, 1.0, 1.0, 1.0))
	if door_sector_overlay != null:
		door_sector_overlay.visible = (GameState.current_chapter >= 2)
		door_sector_overlay.queue_redraw()
	if door_sub_label != null:
		door_sub_label.text = GameState.get_corridor_sub()
	if sfx_audio_player != null:
		if GameState.current_chapter == 3:
			SynthAudio.play(sfx_audio_player, "water_glug", GameState.sfx_volume * 0.28, 1.05, 1.2)
		elif GameState.current_chapter == 4:
			SynthAudio.play(sfx_audio_player, "radio_static", GameState.sfx_volume * 0.22, 0.9, 1.05)
		elif GameState.current_chapter >= 5:
			SynthAudio.play(sfx_audio_player, "keycard_beep", GameState.sfx_volume * 0.26)
	_animate_modal_open(door_action_modal)

func _ensure_door_plate_tag(btn: Button, slot_id: String) -> void:
	if btn == null:
		return
	var plate := btn.get_node_or_null("ChapterPlateTag") as ColorRect
	if plate == null:
		plate = ColorRect.new()
		plate.name = "ChapterPlateTag"
		plate.position = Vector2(btn.size.x * 0.5 - 32.0, 32.0)
		plate.size = Vector2(64.0, 24.0)
		plate.color = Color(0.88, 0.70, 0.24, 1.0)
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(plate)

		var lbl := Label.new()
		lbl.name = "PlateTxt"
		lbl.position = Vector2.ZERO
		lbl.size = Vector2(64.0, 24.0)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_color_override("font_color", Color(0.10, 0.08, 0.06, 1.0))
		lbl.add_theme_font_size_override("font_size", 14)
		plate.add_child(lbl)
	plate.visible = (GameState.current_chapter >= 2)
	var t_lbl := plate.get_node_or_null("PlateTxt") as Label
	if t_lbl != null:
		t_lbl.text = GameState.get_slot_code(slot_id)

func _update_corridor_visited_badges() -> void:
	btn_room_401.text = GameState.get_corridor_door_badge("401")
	btn_room_402.text = GameState.get_corridor_door_badge("402")
	btn_room_403.text = GameState.get_corridor_door_badge("403")
	btn_room_405.text = GameState.get_corridor_door_badge("405")
	_ensure_door_plate_tag(btn_room_401, "401")
	_ensure_door_plate_tag(btn_room_402, "402")
	_ensure_door_plate_tag(btn_room_403, "403")
	_ensure_door_plate_tag(btn_room_405, "405")

func _update_weapon_toggle_button() -> void:
	if not GameState.inventory["weapon"]:
		btn_toggle_weapon.text = GameState.L("      ✖ PIPA BESI PATAH (Paku Barikade untuk Rakit)", "      ✖ IRON PIPE BROKEN (Reinforce Door to Craft)")
		btn_toggle_weapon.disabled = true
		btn_toggle_weapon.add_theme_stylebox_override("normal", style_weapon_off)
		weapon_card_icon.modulate = Color(0.45, 0.45, 0.45, 0.65)
	else:
		btn_toggle_weapon.disabled = false
		if GameState.use_weapon_on_loot:
			btn_toggle_weapon.text = GameState.L("      ✓ BAWA PIPA BESI (Ketahanan: %d/%d)", "      ✓ CARRY IRON PIPE (Durability: %d/%d)") % [GameState.weapon_durability, GameState.max_weapon_durability]
			btn_toggle_weapon.add_theme_stylebox_override("normal", style_weapon_on)
			btn_toggle_weapon.add_theme_stylebox_override("pressed", style_weapon_on)
			weapon_card_icon.modulate = Color(1.0, 1.0, 1.0, 1.0)
		else:
			btn_toggle_weapon.text = GameState.L("      ○ TANGAN KOSONG (Simpan di %s)", "      ○ EMPTY-HANDED (Leave at %s)") % GameState.get_home_name()
			btn_toggle_weapon.add_theme_stylebox_override("normal", style_weapon_off)
			btn_toggle_weapon.add_theme_stylebox_override("pressed", style_weapon_off)
			weapon_card_icon.modulate = Color(0.55, 0.55, 0.55, 0.75)
	_restore_locked_ui_sizes()

func _on_btn_toggle_weapon_pressed() -> void:
	GameState.use_weapon_on_loot = not GameState.use_weapon_on_loot
	_update_weapon_toggle_button()

func _on_btn_door_loot_pressed() -> void:
	_handle_neighbor_room_visit("corridor")

func _on_btn_room_401_pressed() -> void:
	_handle_neighbor_room_visit("401")

func _on_btn_room_402_pressed() -> void:
	_handle_neighbor_room_visit("402")

func _on_btn_room_403_pressed() -> void:
	_handle_neighbor_room_visit("403")

func _on_btn_room_405_pressed() -> void:
	_handle_neighbor_room_visit("405")

func _handle_neighbor_room_visit(room_no: String) -> void:
	door_action_modal.visible = false
	var had_405_lock: bool = (room_no == "405" and not bool(GameState.quest_flags.get("unlocked_405", false)))
	var res := GameState.try_open_corridor_target(room_no, GameState.use_weapon_on_loot)
	if GameState.is_game_over or GameState.is_victory:
		return
	var mode: String = str(res.get("mode", ""))
	if had_405_lock and mode != "locked_405":
		SynthAudio.play(sfx_audio_player, "keycard_beep", GameState.sfx_volume * 0.85)
	if mode == "locked_405":
		if bool(res.get("can_force", false)):
			_open_confirm_modal(
				"force_405",
				"🔒",
				GameState.L("Pintu %s disegel magnetik!\nBobol paksa pakai 2 Perkakas sekarang?\n(Atau klik TIDAK & cari Kartu Akses gratis di %s)", "%s Gate is Mag-Locked!\nBreak in using 2 Toolkits right now?\n(Or click NO & search %s for a free Keycard)") % [GameState.get_slot_name("405"), GameState.get_slot_name("401")]
			)
		else:
			_open_confirm_modal("reopen_corridor", "🔒", str(res.get("msg", "")), true)
	elif mode == "vn" or mode == "explore":
		pending_walk_visit_res = res
		if corridor_walk_scene != null:
			corridor_walk_scene.play_walk_to_target(room_no, GameState.use_weapon_on_loot)
		elif mode == "vn":
			vn_from_sleep = false
			vn_mode = "day_explore"
			_open_vn_dialogue(res["vn_data"])
		else:
			_open_room_explore_modal()

func _on_corridor_walk_in_finished(_target_id: String) -> void:
	var mode: String = str(pending_walk_visit_res.get("mode", ""))
	if mode == "vn":
		vn_from_sleep = false
		vn_mode = "day_explore"
		_open_vn_dialogue(pending_walk_visit_res.get("vn_data", {}))
	elif mode == "explore":
		_open_room_explore_modal()
	pending_walk_visit_res = {}

func _trigger_explore_timeout_chase() -> void:
	explore_timer_active = false
	if lock_choice_popup != null:
		lock_choice_popup.visible = false
	if encounter_overlay != null:
		encounter_overlay.visible = false
	if room_explore_modal != null:
		room_explore_modal.visible = false
	var has_wpn: bool = bool(GameState.active_explore.get("with_weapon", true)) and bool(GameState.inventory.get("weapon", false))
	if corridor_walk_scene != null:
		corridor_walk_scene.play_zombie_chase(has_wpn)
	else:
		_on_corridor_chase_finished(false, 1)

func _on_corridor_return_safe_finished() -> void:
	var summary := GameState.finish_room_exploration()
	if GameState.is_game_over or GameState.is_victory:
		return
	_show_toast(summary)
	GameState.notebook_page = 0
	_render_notebook_page()
	notebook_modal.visible = true

func _on_corridor_chase_finished(escaped: bool, hits_taken: int) -> void:
	if not escaped:
		_flash_screen(Color(0.95, 0.14, 0.14, 1.0), 0.38, 0.45)
		_shake_camera()
	var msg := GameState.apply_corridor_chase_outcome(escaped, hits_taken)
	if GameState.is_game_over or GameState.is_victory:
		return
	if not msg.is_empty():
		_show_toast(msg)
	GameState.notebook_page = 0
	_render_notebook_page()
	notebook_modal.visible = true

# =====================================================================
# 4B. EKSPLORASI INTERAKTIF DALAM RUANGAN (SENTER, SPOT LOOT, NOISE, ENCOUNTER)
# =====================================================================
func _open_room_explore_modal() -> void:
	var exp_data: Dictionary = GameState.active_explore
	if exp_data.is_empty():
		return
	explore_room_bg.texture = _load_svg_safe(str(exp_data.get("bg_path", "res://assets/backgrounds/explore_room_401.svg")))
	var ch_tint: Color = GameState.get_chapter_config().get("tint", Color.WHITE) as Color
	explore_room_bg.modulate = ch_tint
	if explore_sector_overlay != null:
		explore_sector_overlay.visible = (GameState.current_chapter >= 2)
		explore_sector_overlay.set("active_room_id", str(exp_data.get("room_id", "401")))
		explore_sector_overlay.queue_redraw()
	lock_choice_popup.visible = false
	encounter_overlay.visible = false
	encounter_timer_resolved = true
	pending_locked_spot_idx = -1
	flashlight_enabled = true
	explore_time_left = EXPLORE_MAX_TIME
	explore_timer_active = true
	explore_tick_cd = 0.0
	if btn_explore_leave != null:
		btn_explore_leave.text = GameState.adapt_text_for_chapter(GameState.T("exp_leave"))
	btn_flashlight_toggle.text = GameState.T("exp_flash_on") if flashlight_enabled else GameState.T("exp_flash_off")
	if stealth_dark_mask != null:
		stealth_dark_mask.visible = false
	flashlight_cone.position = Vector2(510.0, 290.0) - Vector2(1280.0, 720.0)
	_refresh_explore_ui()
	room_explore_modal.visible = true

func _update_explore_stealth_spots() -> void:
	var exp_data: Dictionary = GameState.active_explore
	if exp_data.is_empty():
		return
	var spots: Array = exp_data.get("spots", [])
	var btns := [btn_explore_spot_1, btn_explore_spot_2, btn_explore_spot_3, btn_explore_spot_4]
	var local_m: Vector2 = explore_viewport.get_local_mouse_position() if explore_viewport != null else Vector2.ZERO
	for i in range(btns.size()):
		var btn: Button = btns[i]
		if btn == null:
			continue
		if i >= spots.size():
			btn.visible = false
			continue
		var sp: Dictionary = spots[i]
		btn.visible = true
		var is_searched := bool(sp.get("searched", false))
		if is_searched:
			btn.disabled = true
			btn.text = GameState.L("✓ Kosong", "✓ Empty")
			btn.modulate = Color(1.0, 1.0, 1.0, 0.85)
			continue
		btn.disabled = false
		var center := btn.position + btn.size * 0.5
		if flashlight_enabled or local_m.distance_to(center) <= 170.0:
			btn.text = ("🔒 " if bool(sp.get("locked", false)) else "🔍 ") + str(sp.get("name", GameState.L("Geledah", "Search")))
			btn.modulate = Color(1.0, 1.0, 1.0, 1.0)
		else:
			var dark_feel := GameState.L("🌒 ??? (Raba Terpal/Peti)", "🌒 ??? (Feel Tarp/Crate)") if GameState.current_chapter == 4 else (GameState.L("🌒 ??? (Raba Pipa/Rak)", "🌒 ??? (Feel Pipe/Rack)") if GameState.current_chapter == 3 else GameState.L("🌒 ??? (Raba)", "🌒 ??? (Feel)"))
			btn.text = dark_feel
			btn.modulate = Color(0.68, 0.72, 0.82, 0.45)

func _refresh_explore_ui() -> void:
	var exp_data: Dictionary = GameState.active_explore
	if exp_data.is_empty():
		return
	explore_title_lbl.text = str(exp_data.get("title", GameState.L("EKSPLORASI RUANGAN", "ROOM EXPLORATION")))
	explore_hint_lbl.text = str(exp_data.get("last_find_text", ""))
	explore_bag_lbl.text = GameState.L("🎒 Jarahan: ", "🎒 Loot: ") + GameState.get_explore_bag_summary()

	var noise_val: int = clampi(int(exp_data.get("noise", 10)), 0, 100)
	noise_meter_lbl.text = GameState.L("🔊 BISING: %d%%", "🔊 NOISE: %d%%") % noise_val
	noise_meter_fill.size.x = maxf(6.0, 224.0 * (float(noise_val) / 100.0))
	if noise_val >= 75:
		noise_meter_fill.color = Color(0.95, 0.2, 0.2, 0.92)
	elif noise_val >= 50:
		noise_meter_fill.color = Color(0.95, 0.72, 0.15, 0.92)
	else:
		noise_meter_fill.color = Color(0.25, 0.82, 0.45, 0.88)

	var pipe_ready: bool = bool(exp_data.get("with_weapon", true)) and bool(GameState.inventory.get("weapon", false))
	var pipe_info: String = (GameState.L("Siap (%d/%d)", "Ready (%d/%d)") % [GameState.weapon_durability, GameState.max_weapon_durability]) if pipe_ready else GameState.L("Tidak Dibawa / Patah", "Not Carried / Broken")
	var perk_tag: String = GameState.L("  [🤫 Raka: Bising -25%]", "  [🤫 Raka: -25% Noise]") if GameState.selected_character == "raka" else (GameState.L("  [🛡️ Bima: Dmg -25%]", "  [🛡️ Bima: -25% Dmg]") if GameState.selected_character == "bima" else GameState.L("  [➕ Siska: P3K+]", "  [➕ Siska: Medkit+]"))
	explore_equip_lbl.text = (GameState.L("🔧 Pipa Besi: %s   |   🧰 Perkakas: x%d", "🔧 Iron Pipe: %s   |   🧰 Toolkits: x%d") % [pipe_info, int(GameState.inventory.get("toolkit", 0))]) + perk_tag

	_update_explore_stealth_spots()

func _on_explore_spot_hovered(spot_idx: int, is_hovered: bool) -> void:
	var exp_data: Dictionary = GameState.active_explore
	if exp_data.is_empty():
		return
	if not is_hovered:
		explore_hint_lbl.text = str(exp_data.get("last_find_text", ""))
		return
	var spots: Array = exp_data.get("spots", [])
	if spot_idx >= 0 and spot_idx < spots.size():
		var sp: Dictionary = spots[spot_idx]
		if bool(sp.get("searched", false)):
			explore_hint_lbl.text = str(sp.get("name", "")) + GameState.L(" — Sudah selesai digeledah.", " — Already searched.")
		else:
			explore_hint_lbl.text = str(sp.get("name", "")) + " — " + str(sp.get("hint", ""))

func _on_btn_explore_spot_1_pressed() -> void:
	_handle_explore_spot_click(0)

func _on_btn_explore_spot_2_pressed() -> void:
	_handle_explore_spot_click(1)

func _on_btn_explore_spot_3_pressed() -> void:
	_handle_explore_spot_click(2)

func _on_btn_explore_spot_4_pressed() -> void:
	_handle_explore_spot_click(3)

func _handle_explore_spot_click(spot_idx: int) -> void:
	if encounter_overlay.visible or lock_choice_popup.visible:
		return
	var exp_data: Dictionary = GameState.active_explore
	if exp_data.is_empty():
		return
	var spots: Array = exp_data.get("spots", [])
	if spot_idx < 0 or spot_idx >= spots.size():
		return
	var sp: Dictionary = spots[spot_idx]
	if bool(sp.get("searched", false)):
		return

	if bool(sp.get("locked", false)):
		pending_locked_spot_idx = spot_idx
		lock_title_lbl.text = str(sp.get("name", GameState.L("🔒 WADAH TERKUNCI", "🔒 LOCKED CONTAINER")))
		var tools: int = int(GameState.inventory.get("toolkit", 0))
		btn_lock_use_tool.disabled = (tools <= 0)
		btn_lock_use_tool.text = GameState.L("🧰 Buka Senyap Pakai 1 Perkakas (Stok: %d) [+10%% Bising]", "🧰 Pick Quietly with 1 Toolkit (Stock: %d) [+10%% Noise]") % tools
		btn_lock_force.text = GameState.L("💥 Bongkar Paksa Tanpa Alat [+%d%% Bising!]", "💥 Force Open Without Tools [+%d%% Noise!]") % int(sp.get("noise_add", 42))
		_restore_locked_ui_sizes()
		lock_choice_popup.visible = true
		return

	_execute_explore_spot_search(spot_idx, false)

func _on_btn_lock_use_tool_pressed() -> void:
	var idx := pending_locked_spot_idx
	lock_choice_popup.visible = false
	pending_locked_spot_idx = -1
	if idx >= 0:
		_execute_explore_spot_search(idx, true)

func _on_btn_lock_force_pressed() -> void:
	var idx := pending_locked_spot_idx
	lock_choice_popup.visible = false
	pending_locked_spot_idx = -1
	if idx >= 0:
		_execute_explore_spot_search(idx, false)

func _on_btn_lock_cancel_pressed() -> void:
	lock_choice_popup.visible = false
	pending_locked_spot_idx = -1

func _execute_explore_spot_search(spot_idx: int, use_tool: bool) -> void:
	var exp_before: Dictionary = GameState.active_explore
	var spots_before: Array = exp_before.get("spots", [])
	var was_locked: bool = (spot_idx >= 0 and spot_idx < spots_before.size() and bool((spots_before[spot_idx] as Dictionary).get("locked", false)))
	if was_locked and not use_tool:
		if sfx_audio_player != null:
			SynthAudio.play(sfx_audio_player, "crate_pry", GameState.sfx_volume)
		_shake_camera()
	else:
		_play_sfx("unlock" if use_tool else "click")
	var res := GameState.search_explore_spot(spot_idx, use_tool, flashlight_enabled)
	_refresh_explore_ui()
	if str(res.get("status", "")) == "encounter":
		_show_explore_encounter(res.get("encounter", {}))

func _show_explore_encounter(enc: Dictionary) -> void:
	_shake_camera()
	_flash_screen(Color(0.95, 0.16, 0.16, 1.0), 0.3, 0.38)
	_play_sfx("zombie")
	var enemy_key: String = str(enc.get("enemy", "zombie"))
	encounter_sprite.texture = npc_textures.get(enemy_key, npc_textures.get("zombie"))
	encounter_title.text = str(enc.get("title", GameState.L("🧟 ZOMBIE MENEROBOS MASUK!", "🧟 ZOMBIE BREAKS IN!")))
	encounter_desc.text = str(enc.get("desc", ""))

	var exp_data: Dictionary = GameState.active_explore
	var can_pipe: bool = bool(exp_data.get("with_weapon", true)) and bool(GameState.inventory.get("weapon", false))
	btn_enc_pipe.disabled = not can_pipe
	if can_pipe:
		btn_enc_pipe.text = GameState.L("🔧 Hantam Pakai Pipa Besi (%d/%d) — Lumpuhkan & Lanjut Geledah", "🔧 Strike with Iron Pipe (%d/%d) — Knock Out & Keep Looting") % [GameState.weapon_durability, GameState.max_weapon_durability]
	else:
		btn_enc_pipe.text = GameState.L("✖ Pipa Besi Tidak Dibawa / Patah", "✖ Iron Pipe Not Carried / Broken")

	encounter_time_left = ENCOUNTER_QTE_DURATION
	encounter_timer_resolved = false
	if encounter_timer_fill != null:
		encounter_timer_fill.size.x = 548.0
		encounter_timer_fill.color = Color(0.95, 0.32, 0.22, 0.95)
	if encounter_timer_lbl != null:
		encounter_timer_lbl.text = GameState.L("⏱️ REAKSI CEPAT: %.1fs!", "⏱️ QUICK REACTION: %.1fs!") % encounter_time_left
	_restore_locked_ui_sizes()
	encounter_overlay.visible = true

func _resolve_explore_encounter_action(tactic: String) -> void:
	encounter_timer_resolved = true
	var res := GameState.resolve_explore_encounter(tactic)
	encounter_overlay.visible = false
	if tactic == "force_escape" or tactic == "timeout":
		_flash_screen(Color(0.95, 0.15, 0.15, 1.0), 0.38, 0.45)
		_shake_camera()
		_play_sfx("zombie")
	if bool(res.get("exit_room", false)):
		room_explore_modal.visible = false
		if GameState.is_game_over:
			return
		_show_toast(str(res.get("msg", "")))
		GameState.notebook_page = 0
		_render_notebook_page()
		notebook_modal.visible = true
	else:
		_play_sfx("unlock")
		_show_toast(str(res.get("msg", "")))
		_refresh_explore_ui()

func _on_btn_enc_pipe_pressed() -> void:
	SynthAudio.play(sfx_audio_player, "hammer_hit", GameState.sfx_volume)
	_flash_screen(Color(0.98, 0.84, 0.32, 1.0), 0.22, 0.24)
	_shake_camera()
	_resolve_explore_encounter_action("pipe")

func _on_btn_enc_distract_pressed() -> void:
	SynthAudio.play(sfx_audio_player, "snap_part", GameState.sfx_volume)
	_flash_screen(Color(0.42, 0.86, 1.0, 1.0), 0.16, 0.22)
	_resolve_explore_encounter_action("distract_run")

func _on_btn_enc_force_pressed() -> void:
	_flash_screen(Color(0.95, 0.25, 0.22, 1.0), 0.22, 0.25)
	_shake_camera()
	_resolve_explore_encounter_action("force_escape")

func _on_btn_flashlight_toggle_pressed() -> void:
	_play_sfx("click")
	flashlight_enabled = not flashlight_enabled
	btn_flashlight_toggle.text = GameState.T("exp_flash_on") if flashlight_enabled else GameState.T("exp_flash_off")
	if explore_hint_lbl != null:
		explore_hint_lbl.text = GameState.L("🔦 Senter MENYALA: Spot terlihat jelas, kebisingan normal.", "🔦 Flashlight ON: Spots clearly visible, normal noise.") if flashlight_enabled else GameState.L("🌑 Mode Gelap (-35% Bising): Arahkan kursor untuk meraba wadah!", "🌑 Stealth Dark Mode (-35% Noise): Sweep cursor to feel for containers!")
	_update_explore_stealth_spots()

func _on_btn_explore_leave_pressed() -> void:
	if encounter_overlay.visible:
		return
	explore_timer_active = false
	var with_wpn: bool = bool(GameState.active_explore.get("with_weapon", true)) and bool(GameState.inventory.get("weapon", false))
	room_explore_modal.visible = false
	if corridor_walk_scene != null:
		corridor_walk_scene.play_return_to_404(with_wpn)
	else:
		_on_corridor_return_safe_finished()

func _on_btn_door_reinforce_pressed() -> void:
	door_action_modal.visible = false
	if barricade_hammer_scene != null:
		barricade_hammer_scene.open_barricade_game()
	else:
		_play_sfx("unlock")
		_shake_camera()
		GameState.reinforce_door_today()

func _on_barricade_hammer_finished(gain: int) -> void:
	_flash_screen(Color(1.0, 0.78, 0.32, 1.0), 0.16, 0.25)
	_spawn_floating_text(GameState.L("+%d%% BARIKADE 🔨", "+%d%% BARRICADE 🔨") % gain, Vector2(180, 320), Color(1.0, 0.85, 0.35, 1.0))
	_on_state_updated()

func _on_barricade_hammer_cancelled() -> void:
	_update_weapon_toggle_button()
	_update_corridor_visited_badges()
	door_action_modal.visible = true

func _on_btn_close_door_modal_pressed() -> void:
	door_action_modal.visible = false

# =====================================================================
# 5. BUKU CATATAN 60 SECONDS! (3 TAB + GLOW NOTIFIKASI TAB 3)
# =====================================================================
func _on_btn_open_journal_pressed() -> void:
	if GameState.is_game_over or GameState.is_victory:
		return
	SynthAudio.play(sfx_audio_player, "page_flip", GameState.sfx_volume * 0.75)
	_render_notebook_page()
	notebook_modal.visible = true
	_update_room_hazard_visual()

func _on_btn_close_journal_pressed() -> void:
	notebook_modal.visible = false
	_update_room_hazard_visual()
	if not day1_onboarding_shown and GameState.day == 1 and not scavenge_active and not GameState.is_game_over and not GameState.is_victory:
		day1_onboarding_shown = true
		_show_toast(GameState.L("💡 Tip: Kamu punya 3 Action Point (AP) per hari! Gunakan untuk Pintu, Radio, Game, atau Rakit sebelum tidur.", "💡 Tip: You have 3 Action Points (AP) per day! Spend them on Door, Radio, Console, or Crafting before bed."))

func _on_notebook_modal_gui_input(event: InputEvent) -> void:
	if not notebook_modal.visible:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if book_graphic_rect != null and not book_graphic_rect.get_global_rect().has_point(mb.global_position):
				_on_btn_close_journal_pressed()

func _on_btn_prev_page_pressed() -> void:
	SynthAudio.play(sfx_audio_player, "page_flip", GameState.sfx_volume * 0.75)
	GameState.notebook_page = maxi(0, GameState.notebook_page - 1)
	_render_notebook_page()

func _on_btn_next_page_pressed() -> void:
	SynthAudio.play(sfx_audio_player, "page_flip", GameState.sfx_volume * 0.75)
	if GameState.notebook_page < 2:
		GameState.notebook_page += 1
		_render_notebook_page()
	else:
		notebook_modal.visible = false
		_update_room_hazard_visual()

func _on_btn_tab_1_pressed() -> void:
	SynthAudio.play(sfx_audio_player, "page_flip", GameState.sfx_volume * 0.75)
	GameState.notebook_page = 0
	_animate_book_tab_click(btn_tab_1)
	_render_notebook_page()

func _on_btn_tab_2_pressed() -> void:
	SynthAudio.play(sfx_audio_player, "page_flip", GameState.sfx_volume * 0.75)
	GameState.notebook_page = 1
	_animate_book_tab_click(btn_tab_2)
	_render_notebook_page()

func _on_btn_tab_3_pressed() -> void:
	SynthAudio.play(sfx_audio_player, "page_flip", GameState.sfx_volume * 0.75)
	GameState.notebook_page = 2
	_animate_book_tab_click(btn_tab_3)
	_render_notebook_page()

func _can_run_room_event_choice(ev_id: String, choice_idx: int) -> bool:
	if choice_idx == 1:
		if ev_id in ["rat_shelf", "roach_bed", "rat_pack", "mutant_rat", "toxic_mold", "final_quake"]:
			return int(GameState.inventory.get("rat_poison", 0)) > 0
		return int(GameState.inventory.get("toolkit", 0)) > 0
	else:
		if ev_id in ["rat_shelf", "rat_pack", "mutant_rat"]:
			return bool(GameState.inventory.get("weapon", false))
		elif ev_id in ["roach_bed", "final_quake"]:
			return int(GameState.inventory.get("toolkit", 0)) > 0
		elif ev_id == "green_pipe":
			return int(GameState.inventory.get("water", 0)) > 0
		elif ev_id == "gas_vent":
			return true
		elif ev_id == "toxic_mold":
			return int(GameState.inventory.get("medkit", 0)) > 0
		return int(GameState.inventory.get("rat_poison", 0)) > 0

func _move_survivor_for_hazard(ev_id: String, entering: bool) -> void:
	if survivor_character == null:
		return
	if char_hazard_tween != null and char_hazard_tween.is_valid():
		char_hazard_tween.kill()
	if not entering:
		if survivor_sprite != null:
			survivor_sprite.flip_h = false
		char_hazard_tween = create_tween()
		char_hazard_tween.tween_property(survivor_character, "position", Vector2(775.0, 455.0), 0.24).set_trans(Tween.TRANS_SINE)
		return
	var zone: Dictionary = RoomEventActionScene.get_hazard_zone(ev_id, GameState.current_chapter)
	var tgt_x: float = float(zone.get("char_x", 775.0))
	var focus_center: Vector2 = zone["center"] as Vector2
	if survivor_sprite != null:
		survivor_sprite.flip_h = (focus_center.x < tgt_x)
	char_hazard_tween = create_tween()
	char_hazard_tween.tween_property(survivor_character, "position", Vector2(tgt_x, 455.0), 0.22).set_trans(Tween.TRANS_SINE)

func _on_room_event_action_anim_finished(ev_id: String, choice_idx: int) -> void:
	_play_sfx("unlock")
	_move_survivor_for_hazard(ev_id, false)
	var res_txt: String = GameState.resolve_room_event(choice_idx)
	if choice_idx == 2:
		_shake_camera()
	var zone: Dictionary = RoomEventActionScene.get_hazard_zone(ev_id, GameState.current_chapter)
	var f_pos: Vector2 = (zone["center"] as Vector2) + Vector2(0.0, -28.0)
	_spawn_floating_text(
		GameState.L("✓ GANGGUAN DITANGANI!", "✓ HAZARD HANDLED!"),
		Vector2(clampf(f_pos.x, 180.0, 1100.0), clampf(f_pos.y, 120.0, 520.0)),
		Color(0.45, 0.96, 0.58, 1.0) if choice_idx == 1 else Color(0.98, 0.85, 0.35, 1.0)
	)
	_update_room_hazard_visual()
	if not res_txt.is_empty():
		_show_speech_bubble(res_txt)

func _trigger_notebook_room_event_action(choice_idx: int) -> void:
	if GameState.is_game_over or GameState.is_victory:
		return
	if GameState.notebook_page == 2:
		var ev_id: String = str(GameState.current_room_event.get("id", "rat_shelf"))
		if not GameState.room_event_resolved and room_event_action_scene != null and _can_run_room_event_choice(ev_id, choice_idx):
			if notebook_modal != null:
				notebook_modal.visible = false
			room_event_action_scene.play_event_action(ev_id, choice_idx)
			if str(room_event_action_scene.action_kind) != "console_calm":
				_move_survivor_for_hazard(ev_id, true)
			_update_room_hazard_visual()
			return
		_play_sfx("unlock")
		GameState.resolve_room_event(choice_idx)
		_spawn_floating_text(
			GameState.L("✓ GANGGUAN DITANGANI!", "✓ HAZARD HANDLED!"),
			Vector2(640, 220),
			Color(0.45, 0.96, 0.58, 1.0) if choice_idx == 1 else Color(0.98, 0.85, 0.35, 1.0)
		)
	_render_notebook_page()

func _on_btn_book_action_1_pressed() -> void:
	_trigger_notebook_room_event_action(1)

func _on_btn_book_action_2_pressed() -> void:
	_trigger_notebook_room_event_action(2)

func _update_active_tab_visuals(active_page: int) -> void:
	var tabs := [btn_tab_1, btn_tab_2, btn_tab_3]
	var has_alert := GameState.has_unresolved_room_event()
	for i in range(tabs.size()):
		var tb: Button = tabs[i]
		if tb == null:
			continue
		if i == 2 and has_alert:
			tb.text = "❗" if active_page != 2 else "❗◄"
			tb.alignment = HORIZONTAL_ALIGNMENT_RIGHT
			tb.add_theme_color_override("font_color", Color(1.0, 0.96, 0.85, 1.0))
			tb.add_theme_font_size_override("font_size", 20)
		elif i == active_page:
			tb.text = "◄"
			tb.alignment = HORIZONTAL_ALIGNMENT_RIGHT
			tb.add_theme_color_override("font_color", Color(0.75, 0.12, 0.12, 1.0))
			tb.add_theme_font_size_override("font_size", 22)
			tb.modulate = Color(1.15, 1.08, 0.85, 1.0)
		else:
			tb.text = ""
			tb.modulate = Color(1.0, 1.0, 1.0, 1.0)

func _render_notebook_page() -> void:
	var page := clampi(GameState.notebook_page, 0, 2)
	GameState.notebook_page = page
	_update_active_tab_visuals(page)

	var radio_icon_str: String = ("Radio: ✓" if GameState.inventory.get("has_radio", false) else "Radio: ✖")
	book_bottom_icons.text = GameState.L("Sup: %d | Air: %d | P3K: %d | Racun: %d | Alat: %d | %s", "Soup: %d | Water: %d | Med: %d | Poison: %d | Tools: %d | %s") % [
		GameState.inventory["food"],
		GameState.inventory["water"],
		GameState.inventory["medkit"],
		GameState.inventory.get("rat_poison", 0),
		GameState.inventory.get("toolkit", 0),
		radio_icon_str
	]

	var time_sym := "🌙" if GameState.is_night_time else "☀️"
	if page == 0:
		btn_book_action_1.visible = false
		btn_book_action_2.visible = false
		book_page_body.size.y = 310.0
		book_day_header.add_theme_font_size_override("font_size", 21)
		book_day_header.text = "%s CH.%d • DAY %d  (%s • LVL %d/5)" % [time_sym, GameState.current_chapter, GameState.day, GameState.get_day_phase_label(), GameState.get_current_level()]
		var qual_status := GameState.get_qualitative_status_bb()
		var obj_line := GameState.get_active_daily_objective_hint()
		var obj_bb := ("\n\n[color=#1e3a8a][b]%s[/b][/color]" % obj_line) if not obj_line.is_empty() else ""
		var alert_banner := ""
		if GameState.has_unresolved_room_event():
			var col := "#b91c1c" if GameState.get_room_event_severity() == "danger" else "#b45309"
			alert_banner = GameState.L("\n\n[color=%s][b]⚠️ PERHATIAN: Ada gangguan di %s! Buka Tab 3 (GANGGUAN) di kanan![/b][/color]", "\n\n[color=%s][b]⚠️ WARNING: Active disturbance at %s! Open Tab 3 (HAZARDS) on the right![/b][/color]") % [col, GameState.get_home_name()]
		var changes_str := GameState.get_daily_changes_summary()
		if changes_str.is_empty() or changes_str == "—":
			book_page_body.text = "%s\n\n%s%s%s" % [GameState.morning_diary_text, qual_status, obj_bb, alert_banner]
		else:
			book_page_body.text = "%s\n\n%s%s\n\n[color=#5c2d0c][b]%s[/b][/color]%s" % [
				GameState.morning_diary_text,
				qual_status,
				obj_bb,
				changes_str,
				alert_banner
			]
	elif page == 1:
		btn_book_action_1.visible = false
		btn_book_action_2.visible = false
		book_page_body.size.y = 310.0
		book_day_header.add_theme_font_size_override("font_size", 24)
		book_day_header.text = GameState.L("LOGISTIK & RUTE", "SUPPLIES & ROUTES")
		var prof := GameState.get_character_profile(GameState.selected_character)
		var char_header := "[color=#475569][b]%s: %s (%s)[/b][/color]\n" % [GameState.L("Penyintas", "Survivor"), GameState.player_name, str(prof.get("role", GameState.L("Penyintas", "Survivor")))]
		var pipe_lbl: String = ("%d/%d" % [GameState.weapon_durability, GameState.max_weapon_durability]) if GameState.inventory["weapon"] else GameState.L("Patah", "Broken")
		var rad_lbl: String = GameState.L("Siap", "Ready") if GameState.inventory.get("has_radio", false) else (GameState.L("Part %d/3", "Parts %d/3") % int(GameState.inventory.get("radio_parts", 0)))
		var soup_extra: String = " (+1/2)" if GameState.half_soup_open else ""
		var active_upg: Array[String] = []
		if bool(GameState.crafted_upgrades.get("rain_catcher", false)):
			active_upg.append(GameState.L("Kondensor Air" if GameState.current_chapter == 3 else "Penadah Hujan", "Pipe Condenser" if GameState.current_chapter == 3 else "Rain Catcher"))
		if bool(GameState.crafted_upgrades.get("tin_alarm", false)):
			active_upg.append(GameState.L("Alarm", "Alarm"))
		if bool(GameState.crafted_upgrades.get("pipe_reinforced", false)):
			active_upg.append(GameState.L("Pipa 5/5", "5/5 Pipe"))
		if bool(GameState.crafted_upgrades.get("rat_trap", false)):
			active_upg.append(GameState.L("Perangkap", "Rat Trap"))
		if bool(GameState.crafted_upgrades.get("vent_filter", false)):
			active_upg.append(GameState.L("Filter Udara", "Air Filter"))
		if bool(GameState.crafted_upgrades.get("steel_barricade", false)):
			active_upg.append(GameState.L("Kunci Baja", "Steel Lock"))
		if bool(GameState.crafted_upgrades.get("solar_booster", false)):
			active_upg.append(GameState.L("Dinamo" if GameState.current_chapter == 3 else "Panel Surya", "Dynamo" if GameState.current_chapter == 3 else "Solar"))
		var upg_line: String = GameState.L("• Terakit: [color=#15803d][b]%s[/b][/color]\n\n", "• Crafted: [color=#15803d][b]%s[/b][/color]\n\n") % (", ".join(active_upg) if not active_upg.is_empty() else GameState.L("Belum ada", "None yet"))
		book_page_body.text = GameState.L("%s[b]Logistik %s:[/b]  (🎮 Baterai: [b]%d%%[/b])\n• %s Pipa: [b]%s[/b]  |  %s Radio: [b]%s[/b]\n• %s Racun: [b]x%d[/b]  |  %s Alat: [b]x%d[/b]  |  Barikade: [b]%d%%[/b]\n• %s Sup: [b]x%d%s[/b]  |  %s Air: [b]x%d[/b]  |  %s P3K: [b]x%d[/b]\n%s%s", "%s[b]%s Supplies:[/b]  (🎮 Battery: [b]%d%%[/b])\n• %s Pipe: [b]%s[/b]  |  %s Radio: [b]%s[/b]\n• %s Poison: [b]x%d[/b]  |  %s Tools: [b]x%d[/b]  |  Barricade: [b]%d%%[/b]\n• %s Soup: [b]x%d%s[/b]  |  %s Water: [b]x%d[/b]  |  %s Medkit: [b]x%d[/b]\n%s%s") % [
			char_header,
			GameState.get_home_name(),
			GameState.console_battery,
			GameState.ico("pipe", 16), pipe_lbl,
			GameState.ico("radio", 16), rad_lbl,
			GameState.ico("poison", 16), GameState.inventory.get("rat_poison", 0),
			GameState.ico("toolkit", 16), GameState.inventory.get("toolkit", 0),
			GameState.barricade,
			GameState.ico("food", 16), GameState.inventory["food"], soup_extra,
			GameState.ico("water", 16), GameState.inventory["water"],
			GameState.ico("medkit", 16), GameState.inventory["medkit"],
			upg_line,
			GameState.get_ending_routes_progress_bb()
		]
	else:
		var ev := GameState.current_room_event
		book_day_header.add_theme_font_size_override("font_size", 24)
		book_day_header.text = GameState.L("GANGGUAN", "DISTURBANCES")
		if ev.is_empty():
			btn_book_action_1.visible = false
			btn_book_action_2.visible = false
			book_page_body.size.y = 310.0
			book_page_body.text = "[color=#166534][b]%s[/b][/color]\n\n%s" % [GameState.L("✓ AMAN TERKENDALI", "✓ ALL CLEAR"), GameState.room_event_result_text]
		elif GameState.room_event_resolved:
			btn_book_action_1.visible = false
			btn_book_action_2.visible = false
			book_page_body.size.y = 310.0
			book_page_body.text = "[b]%s[/b]\n\n[color=#166534][b]%s[/b][/color]" % [
				str(ev.get("title", "EVENT")),
				GameState.room_event_result_text
			]
		else:
			btn_book_action_1.visible = true
			btn_book_action_2.visible = true
			book_page_body.size.y = 226.0
			btn_book_action_1.disabled = false
			btn_book_action_2.disabled = false
			btn_book_action_1.text = "▸ " + str(ev.get("opt1_label", GameState.L("Opsi 1", "Option 1")))
			btn_book_action_2.text = "▸ " + str(ev.get("opt2_label", GameState.L("Opsi 2", "Option 2")))
			var header_col := "#991b1b" if str(ev.get("severity", "warning")) == "danger" else "#92400e"
			book_page_body.text = "[color=%s][b]⚠️ %s[/b][/color]\n\n%s" % [
				header_col,
				str(ev.get("title", "EVENT")),
				str(ev.get("desc", ""))
			]

# =====================================================================
# 6. TIDUR MALAM -> TRANSISI HARI (DENGAN TIME-SKIP) -> KETUKAN ANONYMOUS BERANIMASI
# =====================================================================
func _on_btn_click_bed_pressed() -> void:
	if _is_any_modal_open() or scavenge_active or GameState.is_game_over or GameState.is_victory:
		return
	_play_sfx("click")
	if sleep_pov_scene != null:
		sleep_pov_scene.open_bed_choice()
		return
	_execute_bed_sleep(false)

func _prepare_knock_modal_ui(ev_dict: Dictionary, morning_phase: bool) -> void:
	is_morning_knock_phase = morning_phase
	var ch: int = GameState.current_chapter
	var ev_type: String = str(ev_dict.get("type", "knock_vn"))
	var def_title: String = (GameState.L("☀️ KETUKAN PAGI DI %s", "☀️ MORNING KNOCK AT %s") % GameState.get_home_code()) if morning_phase else (GameState.L("🌙 SUARA DI GERBANG %s", "🌙 SOUND AT %s GATE") % GameState.get_home_code())
	sleep_title_label.text = str(ev_dict.get("title", def_title))
	sleep_desc_label.text = str(ev_dict.get("knock_desc", ""))

	if not morning_phase and ev_type == "under_door_note":
		btn_knock_open.text = GameState.L("⛺ Buka Ritsleting & Ambil Bingkisan", "⛺ Unzip & Grab Parcel") if ch == 4 else GameState.T("sleep_open_note")
	else:
		if ch == 4:
			btn_knock_open.text = GameState.L("⛺ Buka Ritsleting Tenda & Cek", "⛺ Unzip Tent Flap & Check")
		elif ch == 3:
			btn_knock_open.text = GameState.L("🔓 Buka Palka Besi & Cek", "🔓 Open Iron Hatch & Check")
		else:
			btn_knock_open.text = GameState.T("sleep_open_door")

	if btn_knock_peek != null:
		btn_knock_peek.disabled = false
		btn_knock_peek.visible = true
		if ch == 4:
			btn_knock_peek.text = GameState.L("👁️ Mengintip Lewat Celah Terpal", "👁️ Peek Through Tarp Slit")
		elif ch == 3:
			btn_knock_peek.text = GameState.L("👁️ Mengintip Lewat Celah Palka", "👁️ Peek Through Hatch Slit")
		else:
			btn_knock_peek.text = GameState.T("sleep_peek_ready")
	if btn_knock_keep_closed != null:
		if morning_phase:
			btn_knock_keep_closed.text = GameState.L("🔒 Abaikan & Lanjut Aktivitas Pagi", "🔒 Ignore & Start Morning")
		elif ch == 4:
			btn_knock_keep_closed.text = GameState.L("⛺ Rapatkan & Kunci Ritsleting Tenda", "⛺ Zip & Seal Tent Shut")
		elif ch == 3:
			btn_knock_keep_closed.text = GameState.L("🔒 Kunci Rapat Palka Besi", "🔒 Keep Iron Hatch Bolted")
		else:
			btn_knock_keep_closed.text = GameState.T("sleep_keep_closed")

func _execute_bed_sleep(guard_mode: bool = false) -> void:
	if GameState.health <= 0:
		GameState.trigger_game_over_state(GameState.L("Luka parah dan kelelahan membuatmu tak sadarkan diri di %s.", "Severe wounds and exhaustion knocked you unconscious in %s.") % GameState.get_home_name())
		return
	if GameState.check_pending_victory_on_sleep():
		return

	current_night_event = GameState.prepare_sleep_night_event_mode(guard_mode)
	if GameState.health <= 0:
		GameState.trigger_game_over_state(GameState.L("Tubuhmu tidak kuat melewati malam akibat luka dan kekurangan logistik di %s.", "Your body couldn't survive the night from injuries and lack of supplies in %s.") % GameState.get_home_name())
		return

	_prepare_knock_modal_ui(current_night_event, false)

	# 1. Malam Hari -> Terbangun Kaget saat Ketukan Tengah Malam -> Komunikasi / Kunci -> Kembali Tidur!
	_play_phase_transition(
		GameState.L("🌙 Malam Hari ke-%d", "🌙 Night of Day %d") % GameState.day,
		GameState.L("Mengunci %s & mencoba terlelap...", "Securing %s & trying to fall asleep...") % GameState.get_home_name(),
		Color(0.58, 0.78, 1.0, 1.0),
		func():
			if sleep_pov_scene != null:
				sleep_pov_scene.play_midnight_startle(bool(current_night_event.get("heavy_knock", false)))
			else:
				_on_midnight_startle_finished()
	)

func _on_midnight_startle_finished() -> void:
	sleep_event_modal.visible = true
	_play_door_knock_sound_and_visual()

func _play_door_knock_sound_and_visual() -> void:
	var is_heavy: bool = bool(current_night_event.get("heavy_knock", false))
	var ch: int = GameState.current_chapter

	# 1. Visual Animasi Ketukan Pintu / Guncangan Tenda
	if knock_visual_icon != null:
		if knock_visual_tween != null and knock_visual_tween.is_valid():
			knock_visual_tween.kill()
		if ch == 4:
			if is_heavy:
				knock_visual_icon.text = GameState.L("⛺⚠️  (( KRESEK!! / KLANK!! ))", "⛺⚠️  (( RUSTLE!! / CLANG!! ))")
				knock_visual_icon.add_theme_color_override("font_color", Color(1.0, 0.32, 0.28, 1.0))
			else:
				knock_visual_icon.text = GameState.L("⛺☀️  (( SSSS... PAGI! ))", "⛺☀️  (( ZIPPER... MORNING! ))") if is_morning_knock_phase else GameState.L("⛺  (( SSSS... KRESEK... ))", "⛺  (( SHHH... ZIPPER... ))")
				knock_visual_icon.add_theme_color_override("font_color", Color(1.0, 0.85, 0.32, 1.0))
		elif is_heavy:
			knock_visual_icon.text = GameState.L("🚪💥  (( BRUAK!! BRUAK!! ))", "🚪💥  (( BAM!! BAM!! ))")
			knock_visual_icon.add_theme_color_override("font_color", Color(1.0, 0.32, 0.28, 1.0))
		else:
			knock_visual_icon.text = GameState.L("☀️🚪  (( TOK... TOK... ))", "☀️🚪  (( TAP... TAP... ))") if is_morning_knock_phase else GameState.L("🚪  (( TOK... TOK... TOK... ))", "🚪  (( KNOCK... KNOCK... KNOCK... ))")
			knock_visual_icon.add_theme_color_override("font_color", Color(1.0, 0.85, 0.32, 1.0))

		var orig_box_pos := Vector2(260, 115)
		sleep_box.position = orig_box_pos
		knock_visual_icon.scale = Vector2.ONE
		knock_visual_tween = create_tween()
		var beats := 4 if is_heavy else 3
		var shake_px := 12.0 if is_heavy else 5.0
		for _b in range(beats):
			knock_visual_tween.tween_property(knock_visual_icon, "scale", Vector2(1.22 if is_heavy else 1.12, 1.22 if is_heavy else 1.12), 0.08)
			knock_visual_tween.parallel().tween_property(sleep_box, "position", orig_box_pos + Vector2(-shake_px, 2), 0.05)
			knock_visual_tween.tween_property(sleep_box, "position", orig_box_pos + Vector2(shake_px, -2), 0.05)
			knock_visual_tween.tween_property(knock_visual_icon, "scale", Vector2.ONE, 0.14)
			knock_visual_tween.parallel().tween_property(sleep_box, "position", orig_box_pos, 0.06)
			knock_visual_tween.tween_interval(0.10)

	# 2. Backsound Audio Ketukan / Ritsleting Tenda
	if knock_audio_player == null:
		return
	if ch == 4:
		SynthAudio.play(knock_audio_player, "crate_pry" if is_heavy else "zipper_open", GameState.sfx_volume, 0.90, 1.05)
		return
	var wav_res := "res://assets/audio/door_pound.wav" if is_heavy else "res://assets/audio/door_knock.wav"
	var stream := _load_audio_safe(wav_res)
	if stream != null:
		knock_audio_player.stream = stream
		knock_audio_player.pitch_scale = 1.0
		var sfx_idx := AudioServer.get_bus_index(&"SFX")
		knock_audio_player.volume_db = 0.0 if sfx_idx >= 0 else _vol_to_db(GameState.sfx_volume)
		knock_audio_player.play()
	var sp_extra := _acquire_sfx_player()
	if ch == 2 and sp_extra != null:
		SynthAudio.play(sp_extra, "glass_rattle", GameState.sfx_volume * 0.72, 0.94, 1.08)
	elif ch >= 5 and is_heavy and sp_extra != null:
		SynthAudio.play(sp_extra, "keycard_beep", GameState.sfx_volume * 0.60, 0.86, 0.94)

func _on_btn_knock_peek_pressed() -> void:
	if btn_knock_peek == null:
		return
	_play_sfx("click")
	var was_first := not GameState.peeked_this_night
	var peek_res := GameState.peek_night_door(current_night_event)
	btn_knock_peek.disabled = false
	if GameState.current_chapter == 4:
		btn_knock_peek.text = GameState.L("👁️ Celah Terpal Sudah Diintip", "👁️ Tarp Slit Checked")
	elif GameState.current_chapter == 3:
		btn_knock_peek.text = GameState.L("👁️ Celah Palka Sudah Diintip", "👁️ Hatch Slit Checked")
	else:
		btn_knock_peek.text = GameState.T("sleep_peek_done")
	var peek_msg := str(peek_res.get("msg", ""))
	if int(peek_res.get("sanity_hit", 0)) > 0:
		_flash_screen(Color(0.65, 0.18, 0.82, 1.0), 0.22, 0.3)
	if was_first and not peek_msg.is_empty():
		sleep_desc_label.text = sleep_desc_label.text + "\n\n" + peek_msg
	_open_peephole_scene(peek_res)

func _on_btn_knock_open_pressed() -> void:
	sleep_event_modal.visible = false
	if peephole_modal != null:
		peephole_modal.visible = false
	var ev_type: String = str(current_night_event.get("type", "knock_vn"))
	if is_morning_knock_phase:
		_play_sfx("unlock")
		vn_from_sleep = false
		vn_mode = "morning_knock"
		_open_vn_dialogue(current_night_event["vn_data"])
		return
	if ev_type == "knock_vn":
		_play_sfx("unlock")
		vn_from_sleep = true
		vn_mode = "night_knock"
		_open_vn_dialogue(current_night_event["vn_data"])
	elif ev_type == "zombie_door":
		_play_sfx("zombie")
		vn_from_sleep = true
		vn_mode = "night_knock"
		_open_vn_dialogue(GameState._build_vn_tree("night_zombie_door"))
	else:
		_play_sfx("unlock")
		vn_from_sleep = true
		vn_mode = "night_knock"
		_open_vn_dialogue(GameState._build_vn_tree("night_under_door"))

func _on_btn_knock_keep_closed_pressed() -> void:
	sleep_event_modal.visible = false
	if peephole_modal != null:
		peephole_modal.visible = false
	var fallback_closed := GameState.L("⛺ Tenda tetap dirapatkan.", "⛺ Tent kept zipped shut.") if GameState.current_chapter == 4 else (GameState.L("🔒 Palka tetap dikunci.", "🔒 Hatch kept bolted.") if GameState.current_chapter == 3 else (GameState.L("🔒 Pintu tetap dikunci.", "🔒 Door kept locked.") if GameState.current_chapter == 1 else GameState.L("🔒 Gerbang tetap dikunci.", "🔒 Gate kept locked.")))
	var closed_msg: String = GameState.adapt_text_for_chapter(str(current_night_event.get("closed_outcome", fallback_closed)))
	if is_morning_knock_phase:
		_finish_morning_knock(closed_msg)
		return
	var ev_type: String = str(current_night_event.get("type", ""))
	if ev_type == "zombie_door":
		GameState.barricade = clampi(GameState.barricade - 10, 0, 100)
	elif bool(current_night_event.get("heavy_knock", false)):
		var bar_hit := 18 if GameState.stage >= 10 else 15
		if GameState.barricade <= 20:
			GameState.barricade = 0
			var final_dmg := GameState.apply_combat_damage(18)
			GameState.health = clampi(GameState.health - final_dmg, 0, 100)
			GameState.is_injured = true
			GameState.record_item_change("%s %s (-%d%% HP)" % [GameState.ico("medkit"), GameState.L("Terluka", "Injured"), final_dmg])
			closed_msg += GameState.L(" (Barikade jebol sebagian! Kamu terluka -%d%% HP)", " (Barricade breached! You took -%d%% HP)") % final_dmg
		else:
			GameState.barricade = clampi(GameState.barricade - bar_hit, 0, 100)
	_finish_night_and_wake_up(closed_msg)

# =====================================================================
# 7. LAYAR PERCAKAPAN VISUAL NOVEL BERCABANG (MULTI-STEP DIALOGUE)
# =====================================================================
func _start_vn_typewriter(bb_text: String) -> void:
	if vn_dialogue_text == null:
		return
	if vn_type_tween != null and vn_type_tween.is_valid():
		vn_type_tween.kill()
	last_vn_vis_chars = 0
	voice_blip_cooldown = 0.0
	vn_dialogue_text.text = bb_text
	vn_dialogue_text.visible_ratio = 0.0
	var plain_len: int = maxi(1, _strip_bbcode(bb_text).length())
	var dur := clampf(float(plain_len) * 0.020, 0.36, 1.85)
	vn_type_tween = create_tween()
	vn_type_tween.tween_property(vn_dialogue_text, "visible_ratio", 1.0, dur)

func _resolve_vn_voice_key(npc_id: String, speaker_str: String) -> String:
	if npc_id == "hazmat":
		return "hazmat"
	elif npc_id == "bandit":
		return "bandit"
	elif npc_id == "zombie":
		return "zombie"
	var sp_l := speaker_str.to_lower()
	if sp_l.contains("rina") or sp_l.contains("sari") or sp_l.contains("siska") or sp_l.contains("dina") or sp_l.contains("ratna") or sp_l.contains("nadia") or sp_l.contains("ibu") or sp_l.contains("mrs") or sp_l.contains("bu ") or sp_l.contains("perawat") or sp_l.contains("nurse"):
		return "neighbor_f"
	return "neighbor_m"

func _open_vn_dialogue(vn_tree: Dictionary) -> void:
	vn_dialogue_layer.visible = true
	vn_outcome_pending = false
	current_vn_tree = vn_tree

	var npc_id: String = str(vn_tree.get("npc_id", "hazmat"))
	if npc_textures.has(npc_id):
		vn_visitor_sprite.texture = npc_textures[npc_id]

	if vn_player_portrait_rect != null:
		var ptex: Texture2D = portrait_textures.get(GameState.selected_character, portrait_textures.get("raka"))
		if ptex != null:
			vn_player_portrait_rect.texture = ptex
		if GameState.is_injured:
			vn_player_portrait_rect.modulate = Color(1.0, 0.72, 0.72, 1.0)
		elif GameState.is_stressed:
			vn_player_portrait_rect.modulate = Color(0.75, 0.84, 1.0, 1.0)
		else:
			vn_player_portrait_rect.modulate = Color(1.0, 1.0, 1.0, 1.0)

	if vn_visitor_sprite != null:
		vn_visitor_sprite.position = Vector2(540.0, 45.0)
		vn_visitor_sprite.modulate = Color(1.0, 1.0, 1.0, 0.0)
		var vtw := create_tween()
		vtw.tween_property(vn_visitor_sprite, "position", Vector2(410.0, 45.0), 0.28).set_trans(Tween.TRANS_CUBIC)
		vtw.parallel().tween_property(vn_visitor_sprite, "modulate:a", 1.0, 0.26)
		if npc_id == "bandit" or npc_id == "zombie":
			vtw.tween_property(vn_visitor_sprite, "position:x", 402.0, 0.05)
			vtw.tween_property(vn_visitor_sprite, "position:x", 418.0, 0.05)
			vtw.tween_property(vn_visitor_sprite, "position:x", 410.0, 0.05)

	var speaker_txt := str(vn_tree.get("speaker", GameState.L("Tamu", "Visitor")))
	vn_speaker_name.text = speaker_txt
	current_vn_voice_key = _resolve_vn_voice_key(npc_id, speaker_txt)
	_on_state_updated()
	_render_vn_node("start")

func _render_vn_node(node_key: String) -> void:
	var nodes_dict: Dictionary = current_vn_tree.get("nodes", {})
	if not nodes_dict.has(node_key):
		return
	var node_data: Dictionary = nodes_dict[node_key]
	_start_vn_typewriter("\"" + str(node_data.get("text", "...")) + "\"")
	current_vn_choices = node_data.get("choices", [])

	var btns := [btn_vn_choice_1, btn_vn_choice_2, btn_vn_choice_3]
	for i in range(btns.size()):
		if i < current_vn_choices.size():
			btns[i].visible = true
			btns[i].text = "▸ " + str(current_vn_choices[i].get("label", GameState.L("Lanjut", "Continue")))
		else:
			btns[i].visible = false
	_restore_locked_ui_sizes()

func _on_btn_vn_choice_1_pressed() -> void:
	_handle_vn_choice(0)

func _on_btn_vn_choice_2_pressed() -> void:
	_handle_vn_choice(1)

func _on_btn_vn_choice_3_pressed() -> void:
	_handle_vn_choice(2)

func _handle_vn_choice(choice_idx: int) -> void:
	if vn_type_tween != null and vn_type_tween.is_valid():
		vn_type_tween.kill()
		if vn_dialogue_text != null:
			vn_dialogue_text.visible_ratio = 1.0
	if vn_outcome_pending:
		vn_dialogue_layer.visible = false
		_on_state_updated()
		if GameState.is_game_over or GameState.is_victory:
			return
		if vn_mode == "night_knock" or vn_from_sleep:
			vn_mode = "day_explore"
			vn_from_sleep = false
			_finish_night_and_wake_up(GameState.last_action_note)
		elif vn_mode == "morning_knock":
			vn_mode = "day_explore"
			_finish_morning_knock(GameState.last_action_note)
		elif vn_mode in ["radio_comms", "char_chat"]:
			vn_mode = "day_explore"
			GameState.save_game()
			if not GameState.last_action_note.is_empty():
				_show_toast(GameState.last_action_note)
			_on_state_updated()
		else:
			# Baru pindah ke malam jika AP habis SETELAH obrolan siang hari benar-benar selesai ditutup!
			GameState.finish_daytime_vn_and_turn_night()
			var prefix := "🌙 " if GameState.is_night_time else "☀️ "
			_show_toast(prefix + GameState.last_action_note)
			GameState.notebook_page = 0
			_render_notebook_page()
			notebook_modal.visible = true
		return

	if choice_idx < 0 or choice_idx >= current_vn_choices.size():
		return

	var picked: Dictionary = current_vn_choices[choice_idx]
	if picked.has("next"):
		# Lanjut ke cabang dialog berikutnya tanpa menutup atau memicu malam!
		_render_vn_node(str(picked["next"]))
		return

	var action_id: String = str(picked.get("action", ""))
	var outcome_text := GameState.resolve_vn_action(action_id)
	if GameState.is_game_over or GameState.is_victory:
		vn_dialogue_layer.visible = false
		_on_state_updated()
		return

	vn_outcome_pending = true
	_start_vn_typewriter("[color=#fde047]" + outcome_text + "[/color]")
	btn_vn_choice_1.visible = true
	var vn_close_lbl: String = GameState.L("▸ [TUTUP TERPAL TENDA]", "▸ [ZIP TENT SHUT]") if GameState.current_chapter == 4 else (GameState.L("▸ [TUTUP PALKA BESI]", "▸ [CLOSE IRON HATCH]") if GameState.current_chapter == 3 else (GameState.L("▸ [TUTUP GERBANG]", "▸ [CLOSE GATE]") if GameState.current_chapter >= 2 else GameState.T("vn_close_door")))
	if vn_mode == "night_knock" or vn_mode == "morning_knock":
		btn_vn_choice_1.text = vn_close_lbl
	elif vn_mode == "radio_comms":
		btn_vn_choice_1.text = GameState.L("▸ [MATIKAN RADIO]", "▸ [SIGN OFF RADIO]")
	elif vn_mode == "char_chat":
		btn_vn_choice_1.text = GameState.L("▸ [KEMBALI BERSIAP]", "▸ [BACK TO ROOM]")
	else:
		btn_vn_choice_1.text = GameState.adapt_text_for_chapter(GameState.T("vn_back_room"))
	btn_vn_choice_2.visible = false
	btn_vn_choice_3.visible = false

func _finish_night_and_wake_up(night_summary: String) -> void:
	if GameState.health <= 0:
		GameState.trigger_game_over_state(GameState.L("Kamu tidak berhasil bertahan melewati malam di %s. (", "You didn't survive the night at %s. (") % GameState.get_home_name() + night_summary + ")")
		return
	if GameState.check_pending_victory_on_sleep():
		return

	var skip_sub := GameState.get_next_stage_skip_label()
	GameState.advance_to_next_morning(night_summary)
	if GameState.is_game_over or GameState.is_victory:
		return
	# Kembali tidur setelah urusan malam -> Pindah Hari -> Buka Mata Pagi -> Ketukan Pagi Hari!
	var sleep_back_txt: String = skip_sub if not skip_sub.is_empty() else GameState.L("Kembali terlelap hingga fajar menyingsing...", "Going back to sleep until dawn breaks...")
	_play_day_intro_transition(GameState.day, sleep_back_txt, func():
		if GameState.is_game_over or GameState.is_victory:
			return
		if sleep_pov_scene != null:
			sleep_pov_scene.play_wake_up(GameState.day)
		else:
			_on_morning_wake_pov_finished()
	)

func _on_morning_wake_pov_finished() -> void:
	if GameState.is_game_over or GameState.is_victory:
		return
	# Setelah membuka mata saat fajar, picu ketukan & komunikasi pagi hari!
	current_night_event = GameState.generate_morning_knock_event()
	_prepare_knock_modal_ui(current_night_event, true)
	sleep_event_modal.visible = true
	_play_door_knock_sound_and_visual()

func _finish_morning_knock(morning_msg: String) -> void:
	is_morning_knock_phase = false
	if not morning_msg.is_empty():
		_show_toast("☀️ " + morning_msg)
	GameState.save_game()
	_on_state_updated()
	if not (GameState.is_game_over or GameState.is_victory):
		GameState.notebook_page = 0
		_render_notebook_page()
		notebook_modal.visible = true

# =====================================================================
# 8. LAYAR VISUALISASI ENDING & GAME OVER (ILUSTRASI ADEGAN + TAHAPAN ENDING!)
# =====================================================================
func _on_game_ended(is_win: bool, title_str: String, summary_str: String) -> void:
	confirm_action_modal.visible = false
	door_action_modal.visible = false
	if room_explore_modal != null:
		room_explore_modal.visible = false
	explore_timer_active = false
	if options_backdrop != null:
		options_backdrop.visible = false
	options_modal.visible = false
	if credits_modal != null:
		credits_modal.visible = false
	if endings_gallery_modal != null:
		endings_gallery_modal.visible = false
	if critical_vignette != null:
		critical_vignette.visible = false
	if scavenge_overlay != null:
		scavenge_overlay.visible = false
	scavenge_active = false
	if room_tooltip != null:
		room_tooltip.visible = false
	if speech_bubble != null:
		speech_bubble.visible = false
	if room_hazard_visual != null:
		room_hazard_visual.visible = false
	if living_hazard_overlay != null:
		living_hazard_overlay.visible = false
	if day_transition_layer != null:
		day_transition_layer.visible = false
	if screen_flash_overlay != null:
		screen_flash_overlay.visible = false
	notebook_modal.visible = false
	sleep_event_modal.visible = false
	vn_dialogue_layer.visible = false
	room_hotspots.visible = false
	_play_sfx("victory" if is_win else "gameover")

	var ch_info: Dictionary = GameState.get_chapter_config()
	if end_scene_art != null:
		end_scene_art.texture = _load_svg_safe(GameState.get_ending_scene_svg_path())
		end_scene_art.modulate = ch_info.get("tint", Color.WHITE) as Color
	if end_sector_overlay != null:
		end_sector_overlay.visible = (GameState.current_chapter >= 2)
		end_sector_overlay.queue_redraw()
	if end_badge_label != null:
		var ch_tag: String = "CHAPTER %d — %s" % [GameState.current_chapter, str(ch_info.get("location_en" if GameState.language == "en" else "location", "ROOM 404")).to_upper()]
		var base_badge: String = GameState.end_badge if not GameState.end_badge.is_empty() else (GameState.L("VICTORY • ROOM 404", "VICTORY • ROOM 404") if is_win else GameState.L("BAD ENDING • ROOM 404", "BAD ENDING • ROOM 404"))
		end_badge_label.text = "%s  |  %s" % [ch_tag, base_badge]
	if end_steps_panel != null:
		var finale_prefix := GameState.L("[color=#fde047][b]🏆 TRUE FINALE (5/5):[/b][/color]  ", "[color=#fde047][b]🏆 TRUE FINALE (5/5):[/b][/color]  ") if (is_win and GameState.current_chapter >= 5) else ""
		end_steps_panel.text = "[center]" + finale_prefix + GameState.end_steps_bb + "[/center]"

	end_title_label.text = title_str
	end_title_label.add_theme_font_size_override("font_size", 21 if title_str.length() > 42 else 25)
	if is_win:
		end_title_label.add_theme_color_override("font_color", Color(0.35, 0.95, 0.55, 1.0))
	else:
		end_title_label.add_theme_color_override("font_color", Color(0.98, 0.35, 0.35, 1.0))

	end_summary_text.text = GameState.L("[center]%s\n[color=#fde047][b]Hari Terakhir:[/b] Day %d   |   [b]Sisa Logistik:[/b] Sup x%d • Air x%d • P3K x%d[/color]\n[color=#cbd5e1]%s[/color][/center]", "[center]%s\n[color=#fde047][b]Final Day:[/b] Day %d   |   [b]Remaining Stock:[/b] Soup x%d • Water x%d • Medkit x%d[/color]\n[color=#cbd5e1]%s[/color][/center]") % [
		summary_str,
		GameState.day,
		GameState.inventory["food"],
		GameState.inventory["water"],
		GameState.inventory["medkit"],
		GameState.get_run_stats_summary()
	]
	if peephole_modal != null:
		peephole_modal.visible = false
	if window_modal != null:
		window_modal.visible = false
	if radio_tuner_modal != null:
		radio_tuner_modal.visible = false
	_hide_all_interactive_scenes()
	end_game_modal.visible = true
	if end_card_panel != null:
		end_card_panel.modulate = Color(1, 1, 1, 0)
		var tw := create_tween()
		tw.tween_property(end_card_panel, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE)

func _on_btn_end_restart_pressed() -> void:
	_play_sfx("click")
	end_game_modal.visible = false
	var restart_ch: int = clampi(GameState.current_chapter, 1, 5)
	GameState.start_new_game(GameState.player_name, true, GameState.selected_character, GameState.is_scavenge_mode, restart_ch)
	if restart_ch >= 2:
		_launch_chapter_intro_and_start()
	else:
		_start_gameplay_room(true, GameState.is_scavenge_mode)

func _on_btn_end_menu_pressed() -> void:
	_play_sfx("click")
	end_game_modal.visible = false
	_show_title_screen()

func _shake_camera() -> void:
	var orig := position
	var tw := create_tween()
	tw.tween_property(self, "position", orig + Vector2(-10, 4), 0.05)
	tw.tween_property(self, "position", orig + Vector2(10, -4), 0.05)
	tw.tween_property(self, "position", orig, 0.05)

func _exit_tree() -> void:
	for p in [bgm_audio_player, ambient_bed_player, opening_audio_player, sfx_audio_player, knock_audio_player, voice_blip_player, explore_tick_player]:
		if p != null and p.playing:
			p.stop()
	for p_sp in sfx_pool:
		if p_sp != null and p_sp.playing:
			p_sp.stop()
	ambient_bed_streams.clear()
	voice_blip_streams.clear()
	sfx_streams.clear()
	SynthAudio.clear_cache()
	BgmComposer.clear_cache()
