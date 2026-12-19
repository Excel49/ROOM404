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

@onready var room_bg: Sprite2D = $RoomBackground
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
@onready var crafting_modal: ColorRect = $CanvasLayerUI/CraftingModal
@onready var craft_toolkit_count: Label = $CanvasLayerUI/CraftingModal/CraftCard/CraftToolkitCount
@onready var btn_craft_rain: Button = $CanvasLayerUI/CraftingModal/CraftCard/BtnCraftRain
@onready var btn_craft_alarm: Button = $CanvasLayerUI/CraftingModal/CraftCard/BtnCraftAlarm
@onready var btn_craft_pipe: Button = $CanvasLayerUI/CraftingModal/CraftCard/BtnCraftPipe
@onready var opening_video_layer: ColorRect = $CanvasLayerUI/OpeningVideoLayer
@onready var video_frame_rect: TextureRect = $CanvasLayerUI/OpeningVideoLayer/VideoFrameRect
@onready var native_ogv_player: VideoStreamPlayer = $CanvasLayerUI/OpeningVideoLayer/NativeOgvPlayer
@onready var opening_audio_player: AudioStreamPlayer = $CanvasLayerUI/OpeningVideoLayer/OpeningAudioPlayer
@onready var btn_skip_video: Button = $CanvasLayerUI/OpeningVideoLayer/BtnSkipVideo
@onready var opening_subtitle_lbl: Label = $CanvasLayerUI/OpeningVideoLayer/OpeningSubtitleLbl
@onready var voice_blip_player: AudioStreamPlayer = $VoiceBlipPlayer
@onready var time_phase_label: Label = $CanvasLayerUI/TopHUD/DayBadge/TimePhaseLabel
@onready var btn_title_lang: Button = $CanvasLayerUI/TitleScreenLayer/BtnTitleLang
@onready var btn_opt_lang: Button = $CanvasLayerUI/OptionsModal/BtnOptLang
@onready var floating_text_layer: Control = $CanvasLayerUI/FloatingTextLayer

# --- MICRO-SCENES INTERAKTIF: LUBANG INTIP, JENDELA, RADIO TUNER, KONSOL 404 DODGE ---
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
@onready var win_outside_bg: TextureRect = $CanvasLayerUI/WindowModal/WindowCard/WindowViewport/WinOutsideBg
@onready var win_chopper_beam: ColorRect = $CanvasLayerUI/WindowModal/WindowCard/WindowViewport/WinChopperBeam
@onready var win_zombie_1: Label = $CanvasLayerUI/WindowModal/WindowCard/WindowViewport/WinZombie1
@onready var win_zombie_2: Label = $CanvasLayerUI/WindowModal/WindowCard/WindowViewport/WinZombie2
@onready var win_zombie_3: Label = $CanvasLayerUI/WindowModal/WindowCard/WindowViewport/WinZombie3
@onready var win_zombie_4: Label = $CanvasLayerUI/WindowModal/WindowCard/WindowViewport/WinZombie4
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

@onready var game_console_modal: ColorRect = $CanvasLayerUI/GameConsoleModal
@onready var console_title: Label = $CanvasLayerUI/GameConsoleModal/ConsoleBody/ConsoleTitle
@onready var console_sub: Label = $CanvasLayerUI/GameConsoleModal/ConsoleBody/ConsoleSub
@onready var con_score_lbl: Label = $CanvasLayerUI/GameConsoleModal/ConsoleBody/ConsoleScreen/ConScoreLbl
@onready var con_timer_lbl: Label = $CanvasLayerUI/GameConsoleModal/ConsoleBody/ConsoleScreen/ConTimerLbl
@onready var con_player: Label = $CanvasLayerUI/GameConsoleModal/ConsoleBody/ConsoleScreen/ConPlayer
@onready var con_obs_1: Label = $CanvasLayerUI/GameConsoleModal/ConsoleBody/ConsoleScreen/ConObs1
@onready var con_obs_2: Label = $CanvasLayerUI/GameConsoleModal/ConsoleBody/ConsoleScreen/ConObs2
@onready var con_star: Label = $CanvasLayerUI/GameConsoleModal/ConsoleBody/ConsoleScreen/ConStar
@onready var con_result_lbl: Label = $CanvasLayerUI/GameConsoleModal/ConsoleBody/ConResultLbl
@onready var btn_con_up: Button = $CanvasLayerUI/GameConsoleModal/ConsoleBody/BtnConUp
@onready var btn_con_down: Button = $CanvasLayerUI/GameConsoleModal/ConsoleBody/BtnConDown
@onready var btn_close_console: Button = $CanvasLayerUI/GameConsoleModal/ConsoleBody/BtnCloseConsole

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
var win_outside_tex: Texture2D = null
var voice_blip_streams: Dictionary = {}
var current_vn_voice_key: String = "hazmat"
var last_vn_vis_chars: int = 0
var voice_blip_cooldown: float = 0.0
var speech_blip_left: int = 0
var speech_blip_cooldown: float = 0.0
var radio_target_freq: float = 102.4
var radio_scanning: bool = false
var radio_scan_dir: float = 1.0
var con_running: bool = false
var con_finished: bool = false
var con_lane: int = 1
var con_score: int = 0
var con_time_left: float = 8.0
var con_obs1_lane: int = 0
var con_obs2_lane: int = 2
var con_star_lane: int = 1
var con_hit_flash: float = 0.0
const CON_LANE_Y: Array[float] = [72.0, 146.0, 220.0]
var win_zombie_dirs: Array[float] = [1.0, -1.0, 1.0, -1.0]
var win_beam_time: float = 0.0
var active_peep_visual: String = "hazmat"
var peep_tremble_t: float = 0.0
var sleep_pov_scene: Control = null
var corridor_walk_scene: Control = null
var handheld_console_scene: Control = null
var craft_assembly_scene: Control = null
var barricade_hammer_scene: Control = null
var shelf_closeup_scene: Control = null
var explore_time_left: float = 26.0
const EXPLORE_MAX_TIME: float = 26.0
var explore_timer_active: bool = false
var explore_tick_cd: float = 0.0
var explore_timer_bg: Panel = null
var explore_timer_bar: ColorRect = null
var explore_timer_lbl: Label = null
var explore_tick_player: AudioStreamPlayer = null
var pending_walk_visit_res: Dictionary = {}
var npc_textures: Dictionary = {}
var char_state_textures: Dictionary = {}
var ending_textures: Dictionary = {}
var sfx_streams: Dictionary = {}
var bgm_stream: AudioStream = null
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
var last_known_health: int = 100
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
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var svg_str := FileAccess.get_file_as_string(abs_path)
		var img := Image.new()
		if img.load_svg_from_string(svg_str) == OK:
			return ImageTexture.create_from_image(img)
	if ResourceLoader.exists(res_path):
		return load(res_path) as Texture2D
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

func _apply_audio_settings() -> void:
	var bgm_db := _vol_to_db(GameState.bgm_volume)
	var sfx_db := _vol_to_db(GameState.sfx_volume)
	if bgm_audio_player != null:
		bgm_audio_player.volume_db = bgm_db
	if opening_audio_player != null:
		opening_audio_player.volume_db = bgm_db
	if sfx_audio_player != null:
		sfx_audio_player.volume_db = sfx_db
	if knock_audio_player != null:
		knock_audio_player.volume_db = sfx_db
	if bgm_vol_label != null:
		bgm_vol_label.text = GameState.T("opt_bgm") % int(round(GameState.bgm_volume * 100.0))
	if sfx_vol_label != null:
		sfx_vol_label.text = GameState.T("opt_sfx") % int(round(GameState.sfx_volume * 100.0))
	if voice_blip_player != null:
		voice_blip_player.volume_db = _vol_to_db(GameState.sfx_volume * 0.48)

func _play_sfx(sfx_key: String) -> void:
	if sfx_audio_player == null or GameState.sfx_volume <= 0.001:
		return
	var stream: AudioStream = sfx_streams.get(sfx_key, null)
	if stream != null:
		sfx_audio_player.stream = stream
		sfx_audio_player.volume_db = _vol_to_db(GameState.sfx_volume)
		sfx_audio_player.play()

func _ensure_bgm_playing() -> void:
	if bgm_audio_player == null or bgm_stream == null:
		return
	if is_playing_frame_video or (opening_video_layer != null and opening_video_layer.visible):
		return
	bgm_audio_player.volume_db = _vol_to_db(GameState.bgm_volume)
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
		"bima": _load_svg_safe("res://assets/characters/char_bima.svg")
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
	win_outside_tex = _load_svg_safe("res://assets/backgrounds/window_outside.svg")
	if peep_bezel_mask != null and peep_bezel_tex != null:
		peep_bezel_mask.texture = peep_bezel_tex
	if win_outside_bg != null and win_outside_tex != null:
		win_outside_bg.texture = win_outside_tex
	_init_procedural_voice_blips()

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
		"CanvasLayerUI/CraftingModal/CraftCard",
		"CanvasLayerUI/SleepEventModal/SleepBox",
		"CanvasLayerUI/WindowModal/WindowCard",
		"CanvasLayerUI/RadioTunerModal/RadioCard",
		"CanvasLayerUI/GameConsoleModal/ConsoleBody",
		"CanvasLayerUI/RoomExploreModal/ExploreViewport/LockChoicePopup",
		"CanvasLayerUI/RoomExploreModal/ExploreViewport/EncounterOverlay/EncounterBox"
	]
	for pp in clip_panel_paths:
		var pn := get_node_or_null(pp)
		if pn is Control:
			(pn as Control).clip_contents = true

	# 2. Lebarkan KnockVisualIcon & BottomIconsLabel agar tidak sesak di bahasa Inggris/Indonesia
	if knock_visual_icon != null:
		knock_visual_icon.position.x = 30.0
		knock_visual_icon.size.x = 700.0
		knock_visual_icon.pivot_offset = Vector2(350.0, 28.0)
	if book_bottom_icons != null:
		book_bottom_icons.add_theme_font_size_override("font_size", 12)
		book_bottom_icons.clip_text = true
	if book_day_header != null:
		book_day_header.add_theme_font_size_override("font_size", 21)
		book_day_header.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		book_day_header.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		book_day_header.clip_text = true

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
		"CanvasLayerUI/CraftingModal/CraftCard/BtnCraftRain",
		"CanvasLayerUI/CraftingModal/CraftCard/BtnCraftAlarm",
		"CanvasLayerUI/CraftingModal/CraftCard/BtnCraftPipe",
		"CanvasLayerUI/CraftingModal/CraftCard/BtnCloseCrafting",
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
		"CanvasLayerUI/GameConsoleModal/ConsoleBody/BtnCloseConsole",
		"CanvasLayerUI/GameConsoleModal/ConsoleBody/BtnConUp",
		"CanvasLayerUI/GameConsoleModal/ConsoleBody/BtnConDown",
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
			sb.set_meta("_locked_sz", sb.size)
			sb.clip_text = true
			sb.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			locked_ui_controls.append(sb)

	var wrap_label_paths := [
		"CanvasLayerUI/DoorActionModal/DoorCard/DoorSub",
		"CanvasLayerUI/GameConsoleModal/ConsoleBody/ConsoleSub",
		"CanvasLayerUI/GameConsoleModal/ConsoleBody/ConResultLbl",
		"CanvasLayerUI/CraftingModal/CraftCard/CraftToolkitCount",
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

	# Pastikan ConfirmActionModal selalu tampil di atas seluruh modal & scene interaktif!
	if confirm_action_modal != null and floating_text_layer != null:
		canvas_ui.move_child(confirm_action_modal, floating_text_layer.get_index())

	explore_tick_player = AudioStreamPlayer.new()
	add_child(explore_tick_player)

	if explore_viewport != null:
		explore_timer_bg = Panel.new()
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

func _hide_all_interactive_scenes() -> void:
	explore_timer_active = false
	for sc in [sleep_pov_scene, corridor_walk_scene, handheld_console_scene, craft_assembly_scene, barricade_hammer_scene, shelf_closeup_scene]:
		if sc != null:
			sc.visible = false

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
	voice_blip_player.stream = stream
	voice_blip_player.pitch_scale = randf_range(0.94, 1.08)
	voice_blip_player.volume_db = _vol_to_db(GameState.sfx_volume * 0.48)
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
	_set_node_text("CanvasLayerUI/TitleScreenLayer/SignpostContainer/BtnTitleOptions", GameState.T("menu_options"))
	_set_node_text("CanvasLayerUI/TitleScreenLayer/SignpostContainer/BtnTitleCredits", GameState.T("menu_credits"))
	_set_node_text("CanvasLayerUI/TitleScreenLayer/SignpostContainer/BtnTitleQuit", GameState.T("menu_exit"))
	_set_node_text("CanvasLayerUI/NameInputModal/NameBox/Title", GameState.T("prep_title"))
	_set_node_text("CanvasLayerUI/NameInputModal/NameBox/Sub", GameState.T("prep_sub"))
	_set_node_text("CanvasLayerUI/NameInputModal/NameBox/CharSelectLabel", GameState.T("prep_choose_char"))
	if name_line_edit != null:
		name_line_edit.placeholder_text = GameState.T("prep_name_ph")
	_set_node_text("CanvasLayerUI/NameInputModal/NameBox/BtnConfirmStartVideo", GameState.T("prep_start"))
	_set_node_text("CanvasLayerUI/NameInputModal/NameBox/BtnCancelName", GameState.T("prep_cancel"))
	if btn_char_raka != null:
		btn_char_raka.text = GameState.L("🔧 RAKA (Teknisi)\n+1 Perkakas Awal\nNoise Eksplorasi -25%", "🔧 RAKA (Technician)\n+1 Starting Toolkit\nExplore Noise -25%")
	if btn_char_siska != null:
		btn_char_siska.text = GameState.L("➕ SISKA (Perawat)\n+1 P3K Awal Ekstra\nP3K +80 HP & Air +18 Waras", "➕ SISKA (Nurse)\n+1 Extra Medkit\nMedkit +80 HP & Water +18 Sanity")
	if btn_char_bima != null:
		btn_char_bima.text = GameState.L("🛡️ BIMA (Sekuriti)\nBarikade 100% & Pipa 4/4\nDamage Bahaya -25%", "🛡️ BIMA (Security)\n100% Barricade & 4/4 Pipe\nHazard Damage -25%")

	_set_node_text("CanvasLayerUI/OptionsModal/OptionsTitle", GameState.T("opt_title"))
	_set_node_text("CanvasLayerUI/OptionsModal/BtnTestAudio", GameState.T("opt_test_sfx"))
	_set_node_text("CanvasLayerUI/OptionsModal/BtnCloseOptions", GameState.T("opt_close"))

	_set_node_tooltip("CanvasLayerUI/TopHUD/StatusSymbolsBox/BadgeInjured", GameState.T("hud_injured"))
	_set_node_tooltip("CanvasLayerUI/TopHUD/StatusSymbolsBox/BadgeHungry", GameState.T("hud_hungry"))
	_set_node_tooltip("CanvasLayerUI/TopHUD/StatusSymbolsBox/BadgeThirsty", GameState.T("hud_thirsty"))
	_set_node_tooltip("CanvasLayerUI/TopHUD/StatusSymbolsBox/BadgeStressed", GameState.T("hud_stressed"))
	_set_node_tooltip("CanvasLayerUI/TopHUD/BtnBackToTitle", GameState.T("hud_home_tip"))
	_set_node_tooltip("CanvasLayerUI/BtnOpenJournal", GameState.T("hud_book_tip"))

	_set_node_text("CanvasLayerUI/DoorActionModal/DoorCard/DoorTitle", GameState.T("door_title"))
	_set_node_text("CanvasLayerUI/DoorActionModal/DoorCard/DoorSub", GameState.T("door_sub"))
	_set_node_tooltip("CanvasLayerUI/DoorActionModal/DoorCard/BtnCloseDoorModal", GameState.T("door_close_tip"))
	_set_node_text("CanvasLayerUI/DoorActionModal/DoorCard/BtnDoorLoot/LootBadgeLbl", GameState.T("door_corridor_btn"))
	_set_node_text("CanvasLayerUI/DoorActionModal/DoorCard/BtnDoorReinforce", GameState.T("door_reinforce"))

	if btn_flashlight_toggle != null:
		btn_flashlight_toggle.text = GameState.T("exp_flash_on") if flashlight_enabled else GameState.T("exp_flash_off")
	_set_node_text("CanvasLayerUI/RoomExploreModal/ExploreViewport/ExploreBottomBar/BtnExploreLeave", GameState.T("exp_leave"))
	_set_node_text("CanvasLayerUI/RoomExploreModal/ExploreViewport/LockChoicePopup/LockDescLbl", GameState.T("exp_lock_desc"))
	_set_node_text("CanvasLayerUI/RoomExploreModal/ExploreViewport/LockChoicePopup/BtnLockCancel", GameState.T("exp_lock_cancel"))
	_set_node_text("CanvasLayerUI/RoomExploreModal/ExploreViewport/EncounterOverlay/EncounterBox/BtnEncDistract", GameState.T("exp_enc_distract"))
	_set_node_text("CanvasLayerUI/RoomExploreModal/ExploreViewport/EncounterOverlay/EncounterBox/BtnEncForce", GameState.T("exp_enc_force"))

	_set_node_tooltip("CanvasLayerUI/NotebookModal/BookGraphic/BtnTab1", GameState.L("1. Catatan Harian & Kondisi", "1. Daily Notes & Status"))
	_set_node_tooltip("CanvasLayerUI/NotebookModal/BookGraphic/BtnTab2", GameState.L("2. Logistik (Game, Radio, Senjata, Stok)", "2. Supplies (Game, Radio, Weapon, Stock)"))
	_set_node_text("CanvasLayerUI/NotebookModal/BtnCloseJournal", GameState.T("book_close"))
	_set_node_text("CanvasLayerUI/SleepEventModal/SleepBox/BtnKnockKeepClosed", GameState.T("sleep_keep_closed"))
	_set_node_text("CanvasLayerUI/ScavengeOverlay/ScavengeBanner/ScavengeSubLbl", GameState.T("scav_sub"))

	_set_node_text("CanvasLayerUI/CraftingModal/CraftCard/CraftTitle", GameState.T("craft_title"))
	_set_node_text("CanvasLayerUI/CraftingModal/CraftCard/BtnCloseCrafting", GameState.T("craft_close"))
	_set_node_text("CanvasLayerUI/CreditsModal/CreditsCard/CreditsTitle", GameState.T("cred_title"))
	_set_node_text("CanvasLayerUI/CreditsModal/CreditsCard/CreditsBody", GameState.T("cred_body"))
	_set_node_text("CanvasLayerUI/CreditsModal/CreditsCard/BtnCloseCredits", GameState.T("cred_close"))
	_set_node_text("CanvasLayerUI/EndingsGalleryModal/GalleryCard/GalleryArtFrame/GalleryLockStamp", GameState.L("🔒 ENDING BELUM TERBUKA", "🔒 ENDING LOCKED"))
	_set_node_text("CanvasLayerUI/EndingsGalleryModal/GalleryCard/BtnCloseGallery", GameState.T("gal_close"))
	_set_node_text("CanvasLayerUI/EndGameModal/EndCard/BtnEndRestart", GameState.T("end_restart"))
	_set_node_text("CanvasLayerUI/EndGameModal/EndCard/BtnEndMenu", GameState.T("end_menu"))

	if peep_title != null:
		peep_title.text = GameState.T("peep_title")
	if peep_sub_label != null and (peephole_modal == null or not peephole_modal.visible):
		peep_sub_label.text = GameState.T("peep_sub")
	if btn_close_peephole != null:
		btn_close_peephole.text = GameState.T("peep_close")
	if window_title != null:
		window_title.text = GameState.T("win_title")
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
	if console_title != null:
		console_title.text = GameState.T("con_title")
	if console_sub != null:
		console_sub.text = GameState.T("con_sub")
	if btn_con_up != null:
		btn_con_up.text = GameState.T("con_up")
	if btn_con_down != null:
		btn_con_down.text = GameState.T("con_down")
	if btn_close_console != null:
		btn_close_console.text = GameState.T("con_close")

	if btn_skip_video != null:
		btn_skip_video.text = GameState.T("video_continue")
	_refresh_continue_button()
	_select_start_character(pending_char_id, false)
	_refresh_scavenge_toggle_btn()
	if endings_gallery_modal != null and endings_gallery_modal.visible:
		_render_gallery_tab(active_gallery_tab)
	if crafting_modal != null and crafting_modal.visible:
		_refresh_crafting_modal()
	if notebook_modal != null and notebook_modal.visible:
		_render_notebook_page()
	if room_explore_modal != null and room_explore_modal.visible:
		_refresh_explore_ui()
	for sc in [sleep_pov_scene, corridor_walk_scene, handheld_console_scene, craft_assembly_scene, barricade_hammer_scene, shelf_closeup_scene]:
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
		return GameState.L("🍲 Lemari Makanan — Kaleng Sup (x%d%s)\nKlik untuk buka Pintu Lemari & atur Jatah Porsi (0 AP)", "🍲 Supply Cabinet — Soup Cans (x%d%s)\nClick to open Cabinet & pick Full/Half Ration (0 AP)") % [n, half_s]
	)
	_bind_room_tooltip(btn_click_water, func() -> String:
		var n: int = int(GameState.inventory["water"])
		var bonus := GameState.L(" (+Bonus Medis Siska!)", " (+Siska Nurse Bonus!)") if GameState.selected_character == "siska" else ""
		return GameState.L("💧 Lemari Minuman — Air Bersih (x%d)\nKlik untuk buka Lemari & teguk air terukur%s (0 AP)", "💧 Supply Cabinet — Clean Water (x%d)\nClick to open Cabinet & drink carefully%s (0 AP)") % [n, bonus]
	)
	_bind_room_tooltip(btn_click_medkit, func() -> String:
		var n: int = int(GameState.inventory["medkit"])
		var bonus := GameState.L(" (+Bonus Medis Siska!)", " (+Siska Nurse Bonus!)") if GameState.selected_character == "siska" else ""
		return GameState.L("➕ Lemari Medis — Kotak P3K (x%d)\nKlik untuk buka Lemari & perban luka%s (0 AP)", "➕ Medical Shelf — First-Aid Kit (x%d)\nClick to open Cabinet & bandage wounds%s (0 AP)") % [n, bonus]
	)
	_bind_room_tooltip(btn_click_poison, func() -> String:
		return GameState.L("🧪 Rak Utilitas — Racun Hama (x%d) & Baterai (x%d)\nKlik untuk buka Rak Bawah Lemari Logistik", "🧪 Utility Shelf — Rat Poison (x%d) & Cells (x%d)\nClick to inspect Bottom Cabinet Shelf") % [int(GameState.inventory.get("rat_poison", 0)), int(GameState.inventory.get("power_cell", 0))]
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
		return GameState.L("🎮 Konsol ROOM-BOY 404 (Baterai: %d%%)\n3 Kaset: SKY RAID, ZOMBIE HUNT, 404 DODGE (%s)", "🎮 ROOM-BOY 404 Console (Battery: %d%%)\n3 Games: SKY RAID, ZOMBIE HUNT, 404 DODGE (%s)") % [bat, ap_tag]
	)
	_bind_room_tooltip(btn_click_toolkit, func() -> String:
		var tl: int = int(GameState.inventory.get("toolkit", 0))
		var rp: int = int(GameState.inventory.get("radio_parts", 0))
		var rad_note: String = GameState.L("Radio Terpasang", "Radio Built") if bool(GameState.inventory.get("has_radio", false)) else (GameState.L("Part Radio %d/3", "Radio Parts %d/3") % rp)
		return GameState.L("🧰 Meja Rakit & Cetak Biru (Alat: x%d • %s)\nKlik untuk merakit Radio & Instalasi Kamar 404 (1 AP)", "🧰 Workbench & Blueprints (Tools: x%d • %s)\nClick to assemble Radio & Room 404 Upgrades (1 AP)") % [tl, rad_note]
	)
	_bind_room_tooltip(btn_click_door, func() -> String:
		var status := ""
		if GameState.is_night_time:
			status = GameState.L("Sudah malam (Terlalu berbahaya keluar) — klik Kasur untuk tidur", "Night has fallen (Too dangerous outside) — click Bed to sleep")
		elif GameState.door_used_today:
			status = GameState.L("Sudah dipakai hari ini — tunggu besok", "Already used today — wait until tomorrow")
		else:
			status = GameState.L("Klik untuk Jelajah Lorong Berwaktu atau Paku Papan Barikade (1 AP)", "Click for Timed Hallway Scavenging or Hammer Barricade (1 AP)")
		return GameState.L("🚪 Pintu Kamar 404 (Barikade: %d%%)\n%s", "🚪 Room 404 Door (Barricade: %d%%)\n%s") % [GameState.barricade, status]
	)
	_bind_room_tooltip(btn_click_window, func() -> String:
		return GameState.L("🪟 Jendela Lantai 4\nKlik untuk mengintip kondisi kota & cuaca luar (0 AP)", "🪟 4th Floor Window\nClick to look outside at the street & weather (0 AP)")
	)
	_bind_room_tooltip(btn_click_bed, func() -> String:
		var warn := GameState.L("\n⚠️ Masih ada Event Kamar belum diselesaikan!", "\n⚠️ Unresolved Room Event in Tab 3!") if GameState.has_unresolved_room_event() else ""
		return GameState.L("🛏️ Kasur Kamar 404\nPilih Tidur Lelap atau Berjaga Semalaman (POV Matikan Lampu)%s", "🛏️ Room 404 Bed\nChoose Deep Sleep or Night Watch (Lamp-Off Ceiling POV)%s") % warn
	)
	_bind_room_tooltip(btn_click_character, func() -> String:
		var prof := GameState.get_character_profile(GameState.selected_character)
		return GameState.L("👤 %s (%s)\nKlik untuk mendengar kondisi & keluhannya (0 AP)", "👤 %s (%s)\nClick to hear how they are holding up (0 AP)") % [GameState.player_name, str(prof.get("role", "Survivor"))]
	)
	_bind_room_tooltip(btn_click_hazard, func() -> String:
		var ev_title := str(GameState.current_room_event.get("title", GameState.L("Gangguan Kamar", "Room Hazard")))
		return GameState.L("⚠️ %s\nKlik langsung untuk menangani Event di Buku Catatan!", "⚠️ %s\nClick to handle this Event in the Notebook!") % ev_title
	)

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
		or (crafting_modal != null and crafting_modal.visible)
		or (notebook_modal != null and notebook_modal.visible)
		or (sleep_event_modal != null and sleep_event_modal.visible)
		or (peephole_modal != null and peephole_modal.visible)
		or (window_modal != null and window_modal.visible)
		or (radio_tuner_modal != null and radio_tuner_modal.visible)
		or (game_console_modal != null and game_console_modal.visible)
		or (sleep_pov_scene != null and sleep_pov_scene.visible)
		or (corridor_walk_scene != null and corridor_walk_scene.visible)
		or (handheld_console_scene != null and handheld_console_scene.visible)
		or (craft_assembly_scene != null and craft_assembly_scene.visible)
		or (barricade_hammer_scene != null and barricade_hammer_scene.visible)
		or (shelf_closeup_scene != null and shelf_closeup_scene.visible)
		or (vn_dialogue_layer != null and vn_dialogue_layer.visible)
		or (end_game_modal != null and end_game_modal.visible)
		or (options_modal != null and options_modal.visible)
		or (credits_modal != null and credits_modal.visible)
		or (endings_gallery_modal != null and endings_gallery_modal.visible)
		or (name_input_modal != null and name_input_modal.visible)
		or (title_screen_layer != null and title_screen_layer.visible)
		or (opening_video_layer != null and opening_video_layer.visible)
	)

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
	speech_label.text = msg
	speech_bubble.visible = true
	speech_bubble.modulate = Color(1.0, 1.0, 1.0, 0.0)
	speech_bubble.scale = Vector2(0.88, 0.88)
	speech_blip_left = 4
	speech_blip_cooldown = 0.0
	speech_tween = create_tween()
	speech_tween.tween_property(speech_bubble, "modulate:a", 1.0, 0.16)
	speech_tween.parallel().tween_property(speech_bubble, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)
	speech_tween.tween_interval(3.4)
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
					door_sub_label.text = GameState.T("door_sub")
			)

	if btn_toggle_weapon != null:
		btn_toggle_weapon.mouse_entered.connect(func():
			if door_sub_label != null:
				door_sub_label.text = GameState.L("🔧 Klik untuk memilih apakah membawa Pipa Besi atau keluar tangan kosong.", "🔧 Click to choose whether to bring the Iron Pipe or go empty-handed.")
		)
		btn_toggle_weapon.mouse_exited.connect(func():
			if door_sub_label != null:
				door_sub_label.text = GameState.T("door_sub")
		)
	if btn_door_reinforce != null:
		btn_door_reinforce.mouse_entered.connect(func():
			if door_sub_label != null:
				door_sub_label.text = GameState.L("🔨 Tidak keluar — Paku papan tambahan di Pintu 404 (+30% Barikade & perbaiki Pipa).", "🔨 Stay inside — Board up Door 404 (+30% Barricade & repair Pipe).")
		)
		btn_door_reinforce.mouse_exited.connect(func():
			if door_sub_label != null:
				door_sub_label.text = GameState.T("door_sub")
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
	if scavenge_active and scavenge_overlay != null and scavenge_overlay.visible:
		scavenge_time_left = maxf(0.0, scavenge_time_left - delta)
		if scavenge_timer_lbl != null:
			scavenge_timer_lbl.text = GameState.T("scav_banner") % scavenge_time_left
		if scavenge_time_left <= 0.0:
			_finish_scavenge_phase()

	if room_explore_modal != null and room_explore_modal.visible:
		if encounter_overlay != null and encounter_overlay.visible and not encounter_timer_resolved:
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
			var paused_by_confirm: bool = (confirm_action_modal != null and confirm_action_modal.visible)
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
						explore_timer_lbl.text = GameState.L("⚠️ ZOMBIE MENDEKATI RUANGAN: %.1fs! SEGERA KLIK [KEMBALI KE KAMAR 404]!", "⚠️ ZOMBIES CLOSING IN: %.1fs! CLICK [RETURN TO ROOM 404] IMMEDIATELY!") % explore_time_left
					else:
						explore_timer_lbl.text = GameState.L("⏱️ BATAS WAKTU AMAN MENGGELEDAH: %.1fs", "⏱️ SAFE SCAVENGE TIME LIMIT: %.1fs") % explore_time_left
				if btn_explore_leave != null:
					if explore_time_left <= 8.0:
						btn_explore_leave.text = GameState.L("🏃 KEMBALI SEGERA SEBELUM TERKEPUNG! (%.0fs)", "🏃 RETURN IMMEDIATELY BEFORE AMBUSH! (%.0fs)") % ceil(explore_time_left)
					else:
						btn_explore_leave.text = GameState.T("exp_leave")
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

	# Gerakan Zombie & Sorot Helikopter Jendela Lantai 4
	if window_modal != null and window_modal.visible:
		win_beam_time += delta
		var z_nodes := [win_zombie_1, win_zombie_2, win_zombie_3, win_zombie_4]
		var z_speeds := [24.0, 32.0, 20.0, 36.0]
		for i in range(z_nodes.size()):
			var zn: Label = z_nodes[i]
			if zn != null and zn.visible:
				zn.position.x += win_zombie_dirs[i] * z_speeds[i] * delta
				if zn.position.x < 55.0:
					zn.position.x = 55.0
					win_zombie_dirs[i] = 1.0
				elif zn.position.x > 800.0:
					zn.position.x = 800.0
					win_zombie_dirs[i] = -1.0
		if win_chopper_beam != null and win_chopper_beam.visible:
			win_chopper_beam.position.x = 360.0 + sin(win_beam_time * 1.65) * 250.0
			win_chopper_beam.rotation = sin(win_beam_time * 1.65) * 0.28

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

	# Mini-game Konsol Genggam "404 DODGE"
	if game_console_modal != null and game_console_modal.visible and con_running and not con_finished:
		con_time_left = maxf(0.0, con_time_left - delta)
		if con_timer_lbl != null:
			con_timer_lbl.text = "%s: %.1fs" % [GameState.L("WAKTU", "TIME"), con_time_left]
		if con_hit_flash > 0.0:
			con_hit_flash = maxf(0.0, con_hit_flash - delta)
			if con_hit_flash <= 0.0 and con_player != null:
				con_player.modulate = Color(1.0, 1.0, 1.0, 1.0)
		if con_obs_1 != null:
			con_obs_1.position.x -= 260.0 * delta
			if con_obs_1.position.x < -38.0:
				con_obs_1.position.x = 610.0
				con_obs1_lane = randi_range(0, 2)
				con_obs_1.position.y = CON_LANE_Y[con_obs1_lane]
				con_score += 10
		if con_obs_2 != null:
			con_obs_2.position.x -= 315.0 * delta
			if con_obs_2.position.x < -38.0:
				con_obs_2.position.x = 630.0
				con_obs2_lane = (con_obs1_lane + randi_range(1, 2)) % 3
				con_obs_2.position.y = CON_LANE_Y[con_obs2_lane]
				con_score += 10
		if con_star != null:
			con_star.position.x -= 225.0 * delta
			if con_star.position.x < -38.0:
				con_star.position.x = 650.0
				con_star_lane = randi_range(0, 2)
				con_star.position.y = CON_LANE_Y[con_star_lane]
		if con_player != null:
			if con_obs_1 != null and absf(con_obs_1.position.x - con_player.position.x) < 34.0 and con_obs1_lane == con_lane and con_hit_flash <= 0.0:
				con_score = maxi(0, con_score - 15)
				con_hit_flash = 0.65
				con_obs_1.position.x = 640.0
				con_player.modulate = Color(1.0, 0.25, 0.25, 1.0)
				_play_sfx("click")
			if con_obs_2 != null and absf(con_obs_2.position.x - con_player.position.x) < 34.0 and con_obs2_lane == con_lane and con_hit_flash <= 0.0:
				con_score = maxi(0, con_score - 15)
				con_hit_flash = 0.65
				con_obs_2.position.x = 650.0
				con_player.modulate = Color(1.0, 0.25, 0.25, 1.0)
				_play_sfx("click")
			if con_star != null and absf(con_star.position.x - con_player.position.x) < 36.0 and con_star_lane == con_lane:
				con_score += 25
				con_star.position.x = 665.0
				con_star_lane = randi_range(0, 2)
				con_star.position.y = CON_LANE_Y[con_star_lane]
				_play_sfx("unlock")
		if con_score_lbl != null:
			con_score_lbl.text = "%s: %d" % [GameState.L("SKOR", "SCORE"), con_score]
		if con_time_left <= 0.0:
			_finish_game_console_minigame()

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

	if game_console_modal != null and game_console_modal.visible and con_running and not con_finished:
		if k.keycode == KEY_W or k.keycode == KEY_UP:
			_move_console_player(-1)
			get_viewport().set_input_as_handled()
			return
		elif k.keycode == KEY_S or k.keycode == KEY_DOWN:
			_move_console_player(1)
			get_viewport().set_input_as_handled()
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
		elif game_console_modal != null and game_console_modal.visible:
			_on_btn_close_console_pressed()
			get_viewport().set_input_as_handled()
		elif lock_choice_popup != null and lock_choice_popup.visible:
			_on_btn_lock_cancel_pressed()
			get_viewport().set_input_as_handled()
		elif crafting_modal != null and crafting_modal.visible:
			_on_btn_close_crafting_pressed()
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
func _refresh_continue_button() -> void:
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
	if native_ogv_player.is_playing():
		native_ogv_player.stop()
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
	if crafting_modal != null:
		crafting_modal.visible = false
	if peephole_modal != null:
		peephole_modal.visible = false
	if window_modal != null:
		window_modal.visible = false
	if radio_tuner_modal != null:
		radio_tuner_modal.visible = false
	if game_console_modal != null:
		game_console_modal.visible = false
	con_running = false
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
	if screen_flash_overlay != null:
		screen_flash_overlay.visible = false
	if day_transition_layer != null:
		day_transition_layer.visible = false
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
	if crafting_modal != null:
		crafting_modal.visible = false
	if peephole_modal != null:
		peephole_modal.visible = false
	if window_modal != null:
		window_modal.visible = false
	if radio_tuner_modal != null:
		radio_tuner_modal.visible = false
	if game_console_modal != null:
		game_console_modal.visible = false
	con_running = false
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
	end_game_modal.visible = false

	day1_onboarding_shown = (not show_intro) or (GameState.day > 1)
	last_known_health = GameState.health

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
	day_intro_title.add_theme_color_override("font_color", title_col)
	if day_intro_sub != null:
		var clean_sub := sub_str.strip_edges()
		day_intro_sub.text = clean_sub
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
	if name_input_modal != null:
		pending_char_id = GameState.selected_character if GameState.CHARACTER_PROFILES.has(GameState.selected_character) else "raka"
		_select_start_character(pending_char_id, false)
		var cur_name: String = GameState.player_name if not GameState.player_name.is_empty() else "Raka"
		name_line_edit.text = cur_name
		_refresh_scavenge_toggle_btn()
		name_input_modal.visible = true
		name_line_edit.grab_focus()
		return
	GameState.start_new_game("Raka", true, "raka", false)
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
	var short_names: Array = ui_tbl.get("gal_tabs", ["1. Helikopter", "2. Vaksin Hazmat", "3. Terowongan", "4. Day 30", "5. Bad Ending"])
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
		if is_unlocked:
			gallery_ending_desc.text = "%s\n\n[color=#fde047][b]%s:[/b] %s[/color]" % [str(entry["desc"]), GameState.T("gal_route_label"), str(entry["hint"])]
		else:
			gallery_ending_desc.text = "[color=#9ca3af]%s[/color]\n\n[color=#fde047][b]%s:[/b] %s[/color]" % [GameState.L("Capai akhir cerita ini dalam permainan untuk membuka ilustrasinya.", "Reach this ending in a playthrough to unlock its artwork."), GameState.T("gal_hint_label"), str(entry["hint"])]

func _on_btn_title_credits_pressed() -> void:
	_play_sfx("click")
	if credits_modal != null:
		credits_modal.visible = true

func _on_btn_close_credits_pressed() -> void:
	_play_sfx("click")
	if credits_modal != null:
		credits_modal.visible = false

func _on_btn_confirm_start_video_pressed() -> void:
	_play_sfx("click")
	var chosen_name := name_line_edit.text.strip_edges()
	if chosen_name.is_empty():
		chosen_name = str(GameState.CHARACTER_PROFILES.get(pending_char_id, {}).get("name", "Raka"))
	GameState.start_new_game(chosen_name, true, pending_char_id, pending_scavenge_mode)
	name_input_modal.visible = false
	title_screen_layer.visible = false
	_start_opening_video()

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
	if btn_skip_video != null:
		btn_skip_video.visible = false
	opening_video_layer.visible = true
	if ResourceLoader.exists("res://assets/video/opening_404.ogv"):
		video_frame_rect.visible = false
		native_ogv_player.visible = true
		native_ogv_player.stream = load("res://assets/video/opening_404.ogv")
		native_ogv_player.play()
		return

	native_ogv_player.visible = false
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
		opening_audio_player.volume_db = _vol_to_db(GameState.bgm_volume)
		opening_audio_player.play()

func _display_video_frame(frame_idx: int) -> void:
	var res_path := "res://assets/video/frames/f_%03d.jpg" % frame_idx
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null:
			video_frame_rect.texture = ImageTexture.create_from_image(img)
			return
	if ResourceLoader.exists(res_path):
		var tex = load(res_path)
		if tex is Texture2D:
			video_frame_rect.texture = tex

func _on_btn_skip_video_pressed() -> void:
	_on_opening_video_finished()

func _on_opening_video_finished() -> void:
	is_playing_frame_video = false
	if native_ogv_player.is_playing():
		native_ogv_player.stop()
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
		"has_radio": "res://assets/props/prop_radio.svg"
	}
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
	scavenge_overlay.visible = true
	_play_sfx("unlock")
	_show_toast(GameState.L("⚡ FASE PANIK 15 DETIK! Klik barang berkilau untuk diamankan ke Kamar 404!", "⚡ 15-SECOND PANIC RUSH! Click shining items to secure them for Room 404!"))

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
			btn_tab_3.tooltip_text = GameState.L("3. EVENT DARURAT (BAHAYA MERAH — Cek Sekarang!)", "3. CRITICAL EVENT (RED ALERT — Check Now!)")
	elif sev == "warning":
		if journal_alert_badge != null:
			journal_alert_badge.visible = true
			journal_alert_badge.text = "!"
			journal_alert_badge.add_theme_color_override("font_color", Color(1.0, 0.85, 0.15, 1.0))
		if btn_tab_3 != null:
			btn_tab_3.add_theme_stylebox_override("normal", style_tab_warn)
			btn_tab_3.tooltip_text = GameState.L("3. EVENT KAMAR (PERINGATAN KUNING — Cek Sebelum Tidur!)", "3. ROOM EVENT (YELLOW WARNING — Handle Before Sleep!)")
	else:
		if journal_alert_badge != null:
			journal_alert_badge.visible = false
		if btn_tab_3 != null:
			btn_tab_3.add_theme_stylebox_override("normal", style_tab_empty)
			btn_tab_3.tooltip_text = GameState.L("3. Event Kamar (Aman)", "3. Room Events (All Clear)")

func _update_room_hazard_visual() -> void:
	if room_hazard_visual == null or hazard_icon_lbl == null or btn_click_hazard == null:
		return
	var in_vn := vn_dialogue_layer != null and vn_dialogue_layer.visible
	var show_haz := room_hotspots.visible and GameState.has_unresolved_room_event() and (not in_vn)
	if not show_haz:
		if hazard_tween != null and hazard_tween.is_valid():
			hazard_tween.kill()
		room_hazard_visual.visible = false
		btn_click_hazard.visible = false
		return
	var ev := GameState.current_room_event
	var ev_id := str(ev.get("id", ""))
	var target_pos := Vector2(265.0, 360.0)
	var icon_str := "⚠️"
	match ev_id:
		"rat_shelf", "rat_pack":
			target_pos = Vector2(265.0, 360.0)
			icon_str = "🐀"
		"mutant_rat":
			target_pos = Vector2(275.0, 375.0)
			icon_str = "🐀💥"
		"roach_bed":
			target_pos = Vector2(1010.0, 375.0)
			icon_str = "🪳"
		"green_pipe":
			target_pos = Vector2(368.0, 120.0)
			icon_str = "🧪"
		"toxic_mold":
			target_pos = Vector2(365.0, 130.0)
			icon_str = "🍄"
		"gas_vent":
			target_pos = Vector2(560.0, 108.0)
			icon_str = "💨"
		"short_circuit":
			target_pos = Vector2(615.0, 405.0)
			icon_str = "⚡"
		"final_quake":
			target_pos = Vector2(505.0, 88.0)
			icon_str = "🧱"
	room_hazard_visual.position = target_pos
	btn_click_hazard.position = target_pos - Vector2(4.0, 4.0)
	hazard_icon_lbl.text = icon_str
	var panel_st := style_tab_danger if GameState.get_room_event_severity() == "danger" else style_tab_warn
	room_hazard_visual.add_theme_stylebox_override("panel", panel_st)
	var was_vis := room_hazard_visual.visible
	room_hazard_visual.visible = true
	btn_click_hazard.visible = true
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

	if barricade_strong_sprite != null:
		barricade_strong_sprite.visible = (GameState.barricade >= 55)
	if barricade_broken_sprite != null:
		barricade_broken_sprite.visible = (GameState.barricade < 55)
	if tin_alarm_sprite != null:
		tin_alarm_sprite.visible = bool(GameState.crafted_upgrades.get("tin_alarm", false))
	if rain_catcher_sprite != null:
		rain_catcher_sprite.visible = bool(GameState.crafted_upgrades.get("rain_catcher", false))

	if survivor_sprite != null:
		survivor_sprite.visible = (not in_vn)
		var char_id := GameState.selected_character
		var vis_state := GameState.get_character_visual_state()
		var char_tex: Texture2D = null
		if char_id == "siska":
			char_tex = char_state_textures.get("siska", char_state_textures.get("normal"))
		elif char_id == "bima":
			char_tex = char_state_textures.get("bima", char_state_textures.get("normal"))
		else:
			char_tex = char_state_textures.get(vis_state, char_state_textures.get("normal"))
		if char_tex != null:
			survivor_sprite.texture = char_tex
		match vis_state:
			"injured":
				survivor_sprite.modulate = Color(1.0, 0.72, 0.72, 1.0) if char_id != "raka" else Color(1.0, 0.9, 0.9, 1.0)
			"stressed":
				survivor_sprite.modulate = Color(0.78, 0.85, 1.0, 1.0) if char_id != "raka" else Color(0.92, 0.94, 1.0, 1.0)
			"hungry":
				survivor_sprite.modulate = Color(0.95, 0.92, 0.76, 1.0) if char_id != "raka" else Color(1.0, 1.0, 1.0, 1.0)
			_:
				survivor_sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)

	if not title_screen_layer.visible and not opening_video_layer.visible and GameState.stage > 0 and GameState.health < last_known_health:
		_flash_screen(Color(0.95, 0.14, 0.14, 1.0), 0.34, 0.42)
		_shake_camera()
	last_known_health = GameState.health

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
	day_big_label.text = "%s DAY %d" % [time_symbol, GameState.day]
	if level_sub_label != null:
		level_sub_label.text = GameState.get_level_name()
		level_sub_label.add_theme_color_override("font_color", GameState.get_level_color())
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
	if crafting_modal != null and crafting_modal.visible:
		_refresh_crafting_modal()

func _show_toast(msg: String) -> void:
	toast_banner.visible = true
	toast_label.text = msg
	if toast_tween != null and toast_tween.is_valid():
		toast_tween.kill()
	toast_banner.modulate = Color(1, 1, 1, 1)
	toast_tween = create_tween()
	toast_tween.tween_interval(3.0)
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
		btn_confirm_yes.position.x = 134.0
		btn_confirm_no.visible = false
	else:
		btn_confirm_yes.text = yes_label if not yes_label.is_empty() else GameState.T("confirm_yes")
		btn_confirm_yes.position.x = 45.0
		btn_confirm_no.visible = true
		btn_confirm_no.text = no_label if not no_label.is_empty() else GameState.T("confirm_no")
	confirm_action_modal.visible = true

func _on_btn_confirm_yes_pressed() -> void:
	confirm_action_modal.visible = false
	var act := pending_confirm_action
	pending_confirm_action = ""
	match act:
		"soup":
			_play_sfx("consume")
			_flash_screen(Color(1.0, 0.78, 0.25, 1.0), 0.18, 0.28)
			GameState.eat_food_from_shelf()
			_spawn_floating_text(GameState.L("+35% KENYANG 🍲", "+35% FULLNESS 🍲"), Vector2(360, 220), Color(1.0, 0.85, 0.35, 1.0))
		"water":
			_play_sfx("consume")
			_flash_screen(Color(0.28, 0.78, 1.0, 1.0), 0.18, 0.28)
			GameState.drink_water_from_shelf()
			_spawn_floating_text(GameState.L("+40% HIDRASI 💧", "+40% HYDRATION 💧"), Vector2(360, 280), Color(0.45, 0.88, 1.0, 1.0))
		"medkit":
			_play_sfx("consume")
			_flash_screen(Color(0.22, 0.92, 0.45, 1.0), 0.22, 0.34)
			GameState.use_medkit_from_shelf()
			_spawn_floating_text(GameState.L("+HP & SEMBUH ➕", "+HP & HEALED ➕"), Vector2(360, 355), Color(0.42, 0.96, 0.55, 1.0))
		"radio":
			_play_sfx("radio")
			_flash_screen(Color(0.35, 0.85, 0.98, 1.0), 0.18, 0.3)
			GameState.use_radio_on_table()
		"radio_dual":
			_play_sfx("radio")
			_flash_screen(Color(0.25, 0.92, 0.65, 1.0), 0.24, 0.35)
			GameState.send_radio_evac_signal("hazmat")
		"game":
			_play_sfx("radio")
			_flash_screen(Color(0.65, 0.82, 1.0, 1.0), 0.16, 0.28)
			GameState.play_game_console()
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
	if GameState.is_game_over or GameState.is_victory:
		return
	if shelf_closeup_scene != null:
		shelf_closeup_scene.open_shelf("food")

func _on_btn_click_water_pressed() -> void:
	if GameState.is_game_over or GameState.is_victory:
		return
	if shelf_closeup_scene != null:
		shelf_closeup_scene.open_shelf("water")

func _on_btn_click_medkit_pressed() -> void:
	if GameState.is_game_over or GameState.is_victory:
		return
	if shelf_closeup_scene != null:
		shelf_closeup_scene.open_shelf("medkit")

func _on_btn_click_poison_pressed() -> void:
	if GameState.is_game_over or GameState.is_victory:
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
	_play_sfx("click")
	var pipe_txt: String = (GameState.L("Ketahanan Pipa Besi: %d/%d", "Iron Pipe Durability: %d/%d") % [GameState.weapon_durability, GameState.max_weapon_durability]) if GameState.inventory["weapon"] else (GameState.L("Pipa Besi Patah (0/%d)", "Iron Pipe Broken (0/%d)") % GameState.max_weapon_durability)
	_open_confirm_modal("info", "🔧", pipe_txt, true)

func _on_btn_click_window_pressed() -> void:
	_play_sfx("click")
	_open_window_scene()

func _on_btn_click_radio_pressed() -> void:
	_play_sfx("click")
	if GameState.radio_used_today:
		_open_confirm_modal("info", "📻", GameState.L("Radio sudah dinyalakan hari ini.", "Radio has already been used today."), true)
		return
	_open_radio_tuner()

func _on_btn_click_character_pressed() -> void:
	if GameState.is_game_over or GameState.is_victory:
		return
	_play_sfx("click")
	if survivor_sprite != null:
		var tw := create_tween()
		tw.tween_property(survivor_sprite, "scale", Vector2(1.06, 0.96), 0.08)
		tw.tween_property(survivor_sprite, "scale", Vector2(1.0, 1.0), 0.14).set_trans(Tween.TRANS_BACK)
	_show_speech_bubble(GameState.get_survivor_speech_line())

func _on_btn_click_hazard_pressed() -> void:
	if GameState.is_game_over or GameState.is_victory:
		return
	_play_sfx("click")
	GameState.notebook_page = 2
	_render_notebook_page()
	notebook_modal.visible = true

func _on_btn_click_game_pressed() -> void:
	if GameState.is_game_over or GameState.is_victory:
		return
	_play_sfx("click")
	if handheld_console_scene != null:
		handheld_console_scene.open_console()
	else:
		_open_game_console_minigame()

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
	var ctex: Texture2D = corridor_textures.get("en" if GameState.language == "en" else "id", corridor_textures.get("id"))
	if peep_corridor_bg != null and ctex != null:
		peep_corridor_bg.texture = ctex
	if active_peep_visual == "note":
		if peep_npc_sprite != null:
			peep_npc_sprite.visible = false
		if peep_floor_note != null:
			peep_floor_note.visible = true
		if peep_corridor_bg != null:
			peep_corridor_bg.modulate = Color(0.62, 0.68, 0.84, 1.0)
	else:
		if peep_floor_note != null:
			peep_floor_note.visible = false
		if peep_npc_sprite != null:
			peep_npc_sprite.texture = npc_textures.get(active_peep_visual, npc_textures.get("hazmat"))
			peep_npc_sprite.modulate = Color(0.95, 0.97, 1.0, 1.0)
			peep_npc_sprite.visible = true
		if peep_corridor_bg != null:
			peep_corridor_bg.modulate = Color(0.74, 0.36, 0.36, 1.0) if active_peep_visual == "zombie" else Color(0.62, 0.68, 0.84, 1.0)
	if peep_sub_label != null:
		var clean_msg: String = _strip_bbcode(str(peek_res.get("msg", "")))
		peep_sub_label.text = clean_msg if not clean_msg.is_empty() else GameState.L("Geser kursor untuk menggerakkan sudut pandang lensa lubang intip...", "Move cursor to tilt the peephole fisheye lens...")
	_restore_locked_ui_sizes()
	peephole_modal.visible = true

func _on_btn_close_peephole_pressed() -> void:
	_play_sfx("click")
	if peephole_modal != null:
		peephole_modal.visible = false

func _open_window_scene() -> void:
	if window_modal == null:
		return
	var lvl: int = GameState.get_current_level()
	win_beam_time = 0.0
	if win_outside_bg != null:
		if GameState.is_night_time:
			win_outside_bg.modulate = Color(0.28, 0.34, 0.56, 1.0)
		elif lvl <= 2:
			win_outside_bg.modulate = Color(0.88, 0.94, 1.0, 1.0)
		elif lvl == 3:
			win_outside_bg.modulate = Color(0.95, 0.78, 0.62, 1.0)
		elif lvl == 4:
			win_outside_bg.modulate = Color(0.86, 0.42, 0.35, 1.0)
		else:
			win_outside_bg.modulate = Color(0.58, 0.78, 0.96, 1.0)
	var z_nodes := [win_zombie_1, win_zombie_2, win_zombie_3, win_zombie_4]
	for i in range(z_nodes.size()):
		var zn: Label = z_nodes[i]
		if zn != null:
			zn.visible = (i < lvl)
	if win_chopper_beam != null:
		win_chopper_beam.visible = (lvl >= 5) or bool(GameState.quest_flags.get("roof_chopper_called", false))
	if win_rain_badge != null:
		win_rain_badge.visible = bool(GameState.crafted_upgrades.get("rain_catcher", false))
	if window_obs_label != null:
		window_obs_label.text = GameState.inspect_window()
	window_modal.visible = true

func _on_btn_close_window_pressed() -> void:
	_play_sfx("click")
	if window_modal != null:
		window_modal.visible = false

func _open_radio_tuner() -> void:
	if radio_tuner_modal == null:
		return
	radio_target_freq = snappedf(randf_range(89.2, 107.2), 0.2)
	radio_scanning = false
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
			radio_target_lbl.text = GameState.L("104.5 MHz (Regu Hazmat)   |   108.0 MHz (Helikopter Atap)", "104.5 MHz (Hazmat Squad)   |   108.0 MHz (Rooftop Chopper)")
		if radio_signal_fill != null:
			radio_signal_fill.size.x = 574.0
			radio_signal_fill.color = Color(0.28, 0.94, 0.56, 0.98)
		if radio_info_text != null:
			radio_info_text.text = GameState.L("[color=#4ade80]Dua tim penyelamat merespons! Pilih regu evakuasi di bawah untuk dipanggil malam ini.[/color]", "[color=#4ade80]Both rescue frequencies are open! Pick which extraction team to call tonight below.[/color]")
		return

	var dist := absf(cur - radio_target_freq)
	var strength := clampf(1.0 - (dist / 8.0), 0.05, 1.0)
	var locked := dist <= 0.65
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
		radio_target_lbl.text = GameState.L("🎯 Gelombang Siaran Darurat: %.1f MHz", "🎯 Emergency Broadcast Target: %.1f MHz") % radio_target_freq
	if btn_radio_lock != null:
		btn_radio_lock.disabled = (not locked) or GameState.radio_used_today
	if radio_info_text != null:
		if locked:
			radio_info_text.text = GameState.L("[color=#4ade80][b]Sinyal Terkunci![/b] Klik [KUNCI SINYAL & KIRIM] untuk mendengarkan siaran & memulihkan Kewarasan (+1 AP).[/color]", "[color=#4ade80][b]Signal Locked![/b] Click [LOCK SIGNAL & TRANSMIT] to tune in & restore Sanity (1 AP).[/color]")
		else:
			radio_info_text.text = GameState.L("Geser slider atau tekan PINDAI FREKUENSI mendekati %.1f MHz hingga bar sinyal hijau penuh.", "Drag the slider or hit SCAN FREQUENCY close to %.1f MHz until the green signal bar locks.") % radio_target_freq

func _on_radio_slider_value_changed(_val: float) -> void:
	radio_scanning = false
	_update_radio_tuner_readout()

func _on_btn_radio_scan_pressed() -> void:
	_play_sfx("radio")
	radio_scanning = true

func _on_btn_radio_lock_pressed() -> void:
	if radio_tuner_modal != null:
		radio_tuner_modal.visible = false
	_play_sfx("radio")
	_flash_screen(Color(0.35, 0.85, 0.98, 1.0), 0.18, 0.3)
	GameState.use_radio_on_table()
	_spawn_floating_text("+25% WARAS 📻" if GameState.language == "id" else "+25% SANITY 📻", Vector2(740, 260), Color(0.45, 0.92, 1.0, 1.0))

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

func _open_game_console_minigame() -> void:
	if game_console_modal == null:
		return
	con_running = true
	con_finished = false
	con_lane = 1
	con_score = 0
	con_time_left = 8.0
	con_hit_flash = 0.0
	con_obs1_lane = 0
	con_obs2_lane = 2
	con_star_lane = 1
	if con_player != null:
		con_player.position = Vector2(48.0, CON_LANE_Y[con_lane])
		con_player.modulate = Color(1.0, 1.0, 1.0, 1.0)
	if con_obs_1 != null:
		con_obs_1.position = Vector2(540.0, CON_LANE_Y[con_obs1_lane])
	if con_obs_2 != null:
		con_obs_2.position = Vector2(740.0, CON_LANE_Y[con_obs2_lane])
	if con_star != null:
		con_star.position = Vector2(640.0, CON_LANE_Y[con_star_lane])
	if con_score_lbl != null:
		con_score_lbl.text = "%s: 0" % GameState.L("SKOR", "SCORE")
	if con_timer_lbl != null:
		con_timer_lbl.text = "%s: 8.0s" % GameState.L("WAKTU", "TIME")
	if con_result_lbl != null:
		con_result_lbl.text = GameState.L("Ambil ⭐ (+25) & hindari 🧟/☣️! Tekan [W/S] atau Panah.", "Grab ⭐ (+25) & dodge 🧟/☣️! Press [W/S] or Arrows.")
	if btn_con_up != null:
		btn_con_up.disabled = false
	if btn_con_down != null:
		btn_con_down.disabled = false
	game_console_modal.visible = true

func _move_console_player(dir: int) -> void:
	if not con_running or con_finished:
		return
	con_lane = clampi(con_lane + dir, 0, 2)
	if con_player != null:
		con_player.position.y = CON_LANE_Y[con_lane]
	_play_sfx("click")

func _on_btn_con_up_pressed() -> void:
	_move_console_player(-1)

func _on_btn_con_down_pressed() -> void:
	_move_console_player(1)

func _finish_game_console_minigame() -> void:
	if con_finished:
		return
	con_running = false
	con_finished = true
	if btn_con_up != null:
		btn_con_up.disabled = true
	if btn_con_down != null:
		btn_con_down.disabled = true
	_play_sfx("unlock")
	_flash_screen(Color(0.45, 0.85, 1.0, 1.0), 0.18, 0.3)
	GameState.play_game_console_with_score(con_score)
	if con_result_lbl != null:
		con_result_lbl.text = GameState.L("🎮 SELESAI! Skor Akhir: %d — %s\n(Klik SIMPAN KONSOL atau tekan [Esc])", "🎮 FINISH! Final Score: %d — %s\n(Click PUT CONSOLE AWAY or press [Esc])") % [con_score, GameState.last_action_note]
	_spawn_floating_text("+SANITY 🎮 (%d PTS)" % con_score, Vector2(640, 280), Color(0.55, 0.96, 0.72, 1.0))

func _on_btn_close_console_pressed() -> void:
	_play_sfx("click")
	con_running = false
	if game_console_modal != null:
		game_console_modal.visible = false

func _on_btn_click_toolkit_pressed() -> void:
	if GameState.is_game_over or GameState.is_victory:
		return
	_play_sfx("click")
	if craft_assembly_scene != null:
		craft_assembly_scene.open_workbench("")
	else:
		_open_crafting_modal()

func _on_craft_workbench_closed(crafted_any: bool) -> void:
	if crafted_any:
		_spawn_floating_text(GameState.L("🧰 RAKITAN AKTIF!", "🧰 GEAR ASSEMBLED!"), Vector2(540, 340), Color(0.45, 0.96, 0.62, 1.0))
	_on_state_updated()

func _open_crafting_modal() -> void:
	if GameState.is_game_over or GameState.is_victory:
		return
	_refresh_crafting_modal()
	if crafting_modal != null:
		crafting_modal.visible = true

func _update_craft_button(btn: Button, is_crafted: bool, tools_left: int, installed_label: String, ready_label: String) -> void:
	if btn == null:
		return
	if is_crafted:
		btn.disabled = true
		btn.text = installed_label
		btn.modulate = Color(1.0, 1.0, 1.0, 1.0)
	elif tools_left <= 0:
		btn.disabled = true
		btn.text = GameState.L("✖ PERKAKAS HABIS — ", "✖ NO TOOLKIT — ") + ready_label
		btn.modulate = Color(0.65, 0.65, 0.68, 0.9)
	else:
		btn.disabled = false
		btn.text = ready_label
		btn.modulate = Color(1.0, 1.0, 1.0, 1.0)

func _refresh_crafting_modal() -> void:
	var tools := int(GameState.inventory.get("toolkit", 0))
	if craft_toolkit_count != null:
		craft_toolkit_count.text = GameState.T("craft_count") % tools
	_update_craft_button(
		btn_craft_rain,
		bool(GameState.crafted_upgrades.get("rain_catcher", false)),
		tools,
		GameState.T("craft_rain_done"),
		GameState.T("craft_rain_ready")
	)
	_update_craft_button(
		btn_craft_alarm,
		bool(GameState.crafted_upgrades.get("tin_alarm", false)),
		tools,
		GameState.T("craft_alarm_done"),
		GameState.T("craft_alarm_ready")
	)
	_update_craft_button(
		btn_craft_pipe,
		bool(GameState.crafted_upgrades.get("pipe_reinforced", false)),
		tools,
		GameState.T("craft_pipe_done"),
		GameState.T("craft_pipe_ready")
	)
	_restore_locked_ui_sizes()

func _execute_craft_upgrade(upgrade_id: String) -> void:
	var res := GameState.craft_room_upgrade(upgrade_id)
	if bool(res.get("ok", false)):
		_play_sfx("unlock")
		_spawn_floating_text(GameState.L("🧰 RAKIT SUKSES!", "🧰 UPGRADE BUILT!"), Vector2(640, 180), Color(0.45, 0.96, 0.62, 1.0))
	else:
		_play_sfx("click")
	_refresh_crafting_modal()

func _on_btn_craft_rain_pressed() -> void:
	_execute_craft_upgrade("rain_catcher")

func _on_btn_craft_alarm_pressed() -> void:
	_execute_craft_upgrade("tin_alarm")

func _on_btn_craft_pipe_pressed() -> void:
	_execute_craft_upgrade("pipe_reinforced")

func _on_btn_close_crafting_pressed() -> void:
	_play_sfx("click")
	if crafting_modal != null:
		crafting_modal.visible = false

# =====================================================================
# 4. INTERAKSI PINTU KAMAR 404
# =====================================================================
func _on_btn_click_door_pressed() -> void:
	if GameState.is_game_over or GameState.is_victory:
		return
	if GameState.is_night_time or GameState.door_used_today:
		_show_toast(GameState.L("🌙 Sudah malam / Pintu sudah dipakai! Klik Tempat Tidur untuk melewati malam.", "🌙 It's night / Door already used today! Click the Bed to sleep."))
		_shake_camera()
		return
	_update_weapon_toggle_button()
	_update_corridor_visited_badges()
	if door_sub_label != null:
		door_sub_label.text = GameState.T("door_sub")
	door_action_modal.visible = true

func _update_corridor_visited_badges() -> void:
	btn_room_401.text = GameState.get_corridor_door_badge("401")
	btn_room_402.text = GameState.get_corridor_door_badge("402")
	btn_room_403.text = GameState.get_corridor_door_badge("403")
	btn_room_405.text = GameState.get_corridor_door_badge("405")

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
			btn_toggle_weapon.text = GameState.L("      ○ TANGAN KOSONG (Simpan Pipa di Kamar)", "      ○ EMPTY-HANDED (Leave Pipe in Room)")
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
	var res := GameState.try_open_corridor_target(room_no, GameState.use_weapon_on_loot)
	if GameState.is_game_over or GameState.is_victory:
		return
	var mode: String = str(res.get("mode", ""))
	if mode == "locked_405":
		if bool(res.get("can_force", false)):
			_open_confirm_modal(
				"force_405",
				"🔒",
				GameState.L("Pintu Kamar 405 disegel magnetik Karantina!\nBobol paksa pakai 2 Perkakas sekarang?\n(Atau klik TIDAK & cari Kartu Akses gratis di Kamar 401)", "Room 405 is Quarantine Mag-Locked!\nBreak in using 2 Toolkits right now?\n(Or click NO & search Room 401 for a free Keycard)")
			)
		else:
			_open_confirm_modal("reopen_corridor", "🔒", str(res.get("msg", "")), true)
	elif mode == "vn" or mode == "explore":
		pending_walk_visit_res = res
		if corridor_walk_scene != null:
			corridor_walk_scene.play_walk_to_target(room_no, GameState.use_weapon_on_loot)
		elif mode == "vn":
			vn_from_sleep = false
			_open_vn_dialogue(res["vn_data"])
		else:
			_open_room_explore_modal()

func _on_corridor_walk_in_finished(_target_id: String) -> void:
	var mode: String = str(pending_walk_visit_res.get("mode", ""))
	if mode == "vn":
		vn_from_sleep = false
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
	lock_choice_popup.visible = false
	encounter_overlay.visible = false
	encounter_timer_resolved = true
	pending_locked_spot_idx = -1
	flashlight_enabled = true
	explore_time_left = EXPLORE_MAX_TIME
	explore_timer_active = true
	explore_tick_cd = 0.0
	if btn_explore_leave != null:
		btn_explore_leave.text = GameState.T("exp_leave")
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
			btn.text = GameState.L("🌒 ??? (Raba)", "🌒 ??? (Feel)")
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
	explore_equip_lbl.text = GameState.L("🔧 Pipa Besi: %s   |   🧰 Perkakas: x%d", "🔧 Iron Pipe: %s   |   🧰 Toolkits: x%d") % [pipe_info, int(GameState.inventory.get("toolkit", 0))]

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
	_resolve_explore_encounter_action("pipe")

func _on_btn_enc_distract_pressed() -> void:
	_resolve_explore_encounter_action("distract_run")

func _on_btn_enc_force_pressed() -> void:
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
	_render_notebook_page()
	notebook_modal.visible = true

func _on_btn_close_journal_pressed() -> void:
	notebook_modal.visible = false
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
	GameState.notebook_page = maxi(0, GameState.notebook_page - 1)
	_render_notebook_page()

func _on_btn_next_page_pressed() -> void:
	if GameState.notebook_page < 2:
		GameState.notebook_page += 1
		_render_notebook_page()
	else:
		notebook_modal.visible = false

func _on_btn_tab_1_pressed() -> void:
	GameState.notebook_page = 0
	_animate_book_tab_click(btn_tab_1)
	_render_notebook_page()

func _on_btn_tab_2_pressed() -> void:
	GameState.notebook_page = 1
	_animate_book_tab_click(btn_tab_2)
	_render_notebook_page()

func _on_btn_tab_3_pressed() -> void:
	GameState.notebook_page = 2
	_animate_book_tab_click(btn_tab_3)
	_render_notebook_page()

func _on_btn_book_action_1_pressed() -> void:
	if GameState.is_game_over or GameState.is_victory:
		return
	if GameState.notebook_page == 2:
		_play_sfx("unlock")
		GameState.resolve_room_event(1)
		_spawn_floating_text(GameState.L("✓ EVENT DITANGANI!", "✓ EVENT HANDLED!"), Vector2(640, 220), Color(0.45, 0.96, 0.58, 1.0))
	_render_notebook_page()

func _on_btn_book_action_2_pressed() -> void:
	if GameState.is_game_over or GameState.is_victory:
		return
	if GameState.notebook_page == 2:
		_play_sfx("unlock")
		GameState.resolve_room_event(2)
		_spawn_floating_text(GameState.L("✓ EVENT DITANGANI!", "✓ EVENT HANDLED!"), Vector2(640, 220), Color(0.98, 0.85, 0.35, 1.0))
	_render_notebook_page()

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
	book_bottom_icons.text = GameState.L("Sup: %d  |  Air: %d  |  P3K: %d  |  Racun: %d  |  Alat: %d  |  %s", "Soup: %d  |  Water: %d  |  Med: %d  |  Poison: %d  |  Tools: %d  |  %s") % [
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
		book_day_header.text = "%s DAY %d  (%s)" % [time_sym, GameState.day, GameState.get_day_phase_label()]
		var qual_status := GameState.get_qualitative_status_bb()
		var alert_banner := ""
		if GameState.has_unresolved_room_event():
			var col := "#b91c1c" if GameState.get_room_event_severity() == "danger" else "#b45309"
			alert_banner = GameState.L("\n\n[color=%s][b]⚠️ PERHATIAN: Ada gangguan di kamar! Buka Tab 3 (EVENT) di kanan![/b][/color]", "\n\n[color=%s][b]⚠️ WARNING: Active room hazard! Open Tab 3 (EVENTS) on the right![/b][/color]") % col
		var changes_str := GameState.get_daily_changes_summary()
		if changes_str.is_empty() or changes_str == "—":
			book_page_body.text = "%s\n\n%s%s" % [GameState.morning_diary_text, qual_status, alert_banner]
		else:
			book_page_body.text = "%s\n\n%s\n\n[color=#5c2d0c][b]%s[/b][/color]%s" % [
				GameState.morning_diary_text,
				qual_status,
				changes_str,
				alert_banner
			]
	elif page == 1:
		btn_book_action_1.visible = false
		btn_book_action_2.visible = false
		book_day_header.text = GameState.L("LOGISTIK & RUTE", "SUPPLIES & ROUTES")
		var prof := GameState.get_character_profile(GameState.selected_character)
		var char_header := "[color=#475569][b]%s: %s (%s)[/b][/color]\n" % [GameState.L("Penyintas", "Survivor"), GameState.player_name, str(prof.get("role", GameState.L("Penyintas", "Survivor")))]
		var pipe_lbl: String = ("%d/%d" % [GameState.weapon_durability, GameState.max_weapon_durability]) if GameState.inventory["weapon"] else GameState.L("Patah", "Broken")
		var rad_lbl: String = GameState.L("Siap", "Ready") if GameState.inventory.get("has_radio", false) else (GameState.L("Part %d/3", "Parts %d/3") % int(GameState.inventory.get("radio_parts", 0)))
		var soup_extra: String = " (+1/2)" if GameState.half_soup_open else ""
		book_page_body.text = GameState.L("%s[b]Logistik Kamar 404:[/b]  (🎮 Baterai: [b]%d%%[/b])\n• %s Pipa: [b]%s[/b]  |  %s Radio: [b]%s[/b]\n• %s Racun: [b]x%d[/b]  |  %s Alat: [b]x%d[/b]  |  Barikade: [b]%d%%[/b]\n• %s Sup: [b]x%d%s[/b]  |  %s Air: [b]x%d[/b]  |  %s P3K: [b]x%d[/b]\n\n%s", "%s[b]Room 404 Supplies:[/b]  (🎮 Battery: [b]%d%%[/b])\n• %s Pipe: [b]%s[/b]  |  %s Radio: [b]%s[/b]\n• %s Poison: [b]x%d[/b]  |  %s Tools: [b]x%d[/b]  |  Barricade: [b]%d%%[/b]\n• %s Soup: [b]x%d%s[/b]  |  %s Water: [b]x%d[/b]  |  %s Medkit: [b]x%d[/b]\n\n%s") % [
			char_header,
			GameState.console_battery,
			GameState.ico("pipe", 16), pipe_lbl,
			GameState.ico("radio", 16), rad_lbl,
			GameState.ico("poison", 16), GameState.inventory.get("rat_poison", 0),
			GameState.ico("toolkit", 16), GameState.inventory.get("toolkit", 0),
			GameState.barricade,
			GameState.ico("food", 16), GameState.inventory["food"], soup_extra,
			GameState.ico("water", 16), GameState.inventory["water"],
			GameState.ico("medkit", 16), GameState.inventory["medkit"],
			GameState.get_ending_routes_progress_bb()
		]
	else:
		var ev := GameState.current_room_event
		book_day_header.text = GameState.L("EVENT", "EVENTS")
		if ev.is_empty():
			btn_book_action_1.visible = false
			btn_book_action_2.visible = false
			book_page_body.text = "[color=#166534][b]%s[/b][/color]\n\n%s" % [GameState.L("✓ AMAN TERKENDALI", "✓ ALL CLEAR"), GameState.room_event_result_text]
		elif GameState.room_event_resolved:
			btn_book_action_1.visible = false
			btn_book_action_2.visible = false
			book_page_body.text = "[b]%s[/b]\n\n[color=#166534][b]%s[/b][/color]" % [
				str(ev.get("title", "EVENT")),
				GameState.room_event_result_text
			]
		else:
			btn_book_action_1.visible = true
			btn_book_action_2.visible = true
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
	if GameState.is_game_over or GameState.is_victory:
		return
	_play_sfx("click")
	if sleep_pov_scene != null:
		sleep_pov_scene.open_bed_choice()
		return
	_execute_bed_sleep(false)

func _execute_bed_sleep(guard_mode: bool = false) -> void:
	if GameState.health <= 0:
		GameState.trigger_game_over_state(GameState.L("Luka parah dan kelelahan membuatmu tak sadarkan diri di Kamar 404.", "Severe wounds and exhaustion knocked you unconscious in Room 404."))
		return
	if GameState.check_pending_victory_on_sleep():
		return

	current_night_event = GameState.prepare_sleep_night_event_mode(guard_mode)
	if GameState.health <= 0:
		GameState.trigger_game_over_state(GameState.L("Tubuhmu tidak kuat melewati malam akibat luka dan kekurangan logistik di Kamar 404.", "Your body couldn't survive the night from injuries and lack of supplies in Room 404."))
		return

	sleep_title_label.text = str(current_night_event.get("title", GameState.L("🌙 SUARA DI PINTU KAMAR 404", "🌙 SOUND AT ROOM 404 DOOR")))
	sleep_desc_label.text = str(current_night_event.get("knock_desc", ""))

	var ev_type: String = str(current_night_event.get("type", "knock_vn"))
	if ev_type == "under_door_note":
		btn_knock_open.text = GameState.T("sleep_open_note")
	else:
		btn_knock_open.text = GameState.T("sleep_open_door")

	if btn_knock_peek != null:
		btn_knock_peek.disabled = false
		btn_knock_peek.visible = true
		btn_knock_peek.text = GameState.T("sleep_peek_ready")

	# Masuk Malam Hari N lebih dulu sebelum ketukan tengah malam; baru Transisi Dawn Day N+1 saat bangun pagi!
	_play_phase_transition(
		GameState.L("🌙 Malam Hari ke-%d", "🌙 Night of Day %d") % GameState.day,
		GameState.L("Mengunci pintu Kamar 404 & mencoba terlelap...", "Locking Room 404 & trying to fall asleep..."),
		Color(0.58, 0.78, 1.0, 1.0),
		func():
			sleep_event_modal.visible = true
			_play_door_knock_sound_and_visual()
	)

func _play_door_knock_sound_and_visual() -> void:
	var is_heavy: bool = bool(current_night_event.get("heavy_knock", false))

	# 1. Visual Animasi Ketukan Pintu
	if knock_visual_icon != null:
		if knock_visual_tween != null and knock_visual_tween.is_valid():
			knock_visual_tween.kill()
		if is_heavy:
			knock_visual_icon.text = GameState.L("🚪💥  (( BRUAK!! BRUAK!! ))", "🚪💥  (( BAM!! BAM!! ))")
			knock_visual_icon.add_theme_color_override("font_color", Color(1.0, 0.32, 0.28, 1.0))
		else:
			knock_visual_icon.text = GameState.L("🚪  (( TOK... TOK... TOK... ))", "🚪  (( KNOCK... KNOCK... KNOCK... ))")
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

	# 2. Backsound Audio Ketukan
	if knock_audio_player == null:
		return
	var wav_res := "res://assets/audio/door_pound.wav" if is_heavy else "res://assets/audio/door_knock.wav"
	var stream := _load_audio_safe(wav_res)
	if stream != null:
		knock_audio_player.stream = stream
		knock_audio_player.volume_db = _vol_to_db(GameState.sfx_volume)
		knock_audio_player.play()

func _on_btn_knock_peek_pressed() -> void:
	if btn_knock_peek == null:
		return
	_play_sfx("click")
	var was_first := not GameState.peeked_this_night
	var peek_res := GameState.peek_night_door(current_night_event)
	btn_knock_peek.disabled = false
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
	if ev_type == "knock_vn":
		_play_sfx("unlock")
		vn_from_sleep = true
		_open_vn_dialogue(current_night_event["vn_data"])
	elif ev_type == "zombie_door":
		_play_sfx("zombie")
		if GameState.inventory.get("weapon", false):
			var wear := GameState._consume_weapon_durability()
			GameState.run_stats["enemies_defeated"] = int(GameState.run_stats.get("enemies_defeated", 0)) + 1
			GameState.inventory["food"] += 1
			GameState.inventory["water"] += 1
			GameState.inventory["toolkit"] += 1
			GameState.record_item_change("%s %s +1" % [GameState.ico("food"), GameState.L("Sup", "Soup")])
			GameState.record_item_change("%s %s +1" % [GameState.ico("water"), GameState.L("Air", "Water")])
			GameState.record_item_change("%s %s +1" % [GameState.ico("toolkit"), GameState.L("Perkakas", "Toolkit")])
			_finish_night_and_wake_up(GameState.L("Saat pintu dibuka ternyata seekor Zombie Kurir! Kamu melumpuhkannya dengan Pipa Besi (+1 Sup, +1 Air, +1 Perkakas)%s", "A Courier Zombie lurked behind the door! You downed it with the Iron Pipe (+1 Soup, +1 Water, +1 Toolkit)%s") % wear)
		else:
			var final_dmg := GameState.apply_combat_damage(26)
			_flash_screen(Color(0.95, 0.15, 0.15, 1.0), 0.36, 0.42)
			GameState.health = clampi(GameState.health - final_dmg, 0, 100)
			GameState.is_injured = true
			GameState.record_item_change("%s %s (-%d%% HP)" % [GameState.ico("medkit"), GameState.L("Terluka", "Injured"), final_dmg])
			_finish_night_and_wake_up(GameState.L("Saat pintu dibuka ternyata Zombie! Kamu terluka (-%d%% HP) karena tidak memegang Pipa Besi!", "A Zombie attacked when you opened the door! Injured (-%d%% HP) without the Iron Pipe!") % final_dmg)
	else:
		GameState.sanity = clampi(GameState.sanity + 15, 0, 100)
		GameState._refresh_status_flags()
		if str(current_night_event.get("open_reward", "")) == "package_medical":
			GameState.inventory["medkit"] += 1
			GameState.inventory["water"] += 1
			GameState.record_item_change("%s P3K +1" % GameState.ico("medkit"))
			GameState.record_item_change("%s %s +1" % [GameState.ico("water"), GameState.L("Air", "Water")])
			_finish_night_and_wake_up(GameState.L("Selebaran militer & paket darurat diambil (+1 P3K & +1 Air).", "Retrieved military leaflet & emergency kit (+1 Medkit & +1 Water)."))
		else:
			GameState.inventory["food"] += 1
			GameState.inventory["rat_poison"] += 1
			GameState.record_item_change("%s %s +1" % [GameState.ico("food"), GameState.L("Sup", "Soup")])
			GameState.record_item_change("%s %s +1" % [GameState.ico("poison"), GameState.L("Racun", "Poison")])
			_finish_night_and_wake_up(GameState.L("Paket darurat di bawah pintu diambil (+1 Sup & +1 Racun Tikus).", "Retrieved parcel under the door (+1 Soup & +1 Rat Poison)."))

func _on_btn_knock_keep_closed_pressed() -> void:
	sleep_event_modal.visible = false
	if peephole_modal != null:
		peephole_modal.visible = false
	var closed_msg: String = str(current_night_event.get("closed_outcome", GameState.L("🔒 Pintu tetap dikunci.", "🔒 Door kept locked.")))
	var ev_type: String = str(current_night_event.get("type", ""))
	if ev_type == "zombie_door":
		GameState.barricade = clampi(GameState.barricade - 10, 0, 100)
	elif bool(current_night_event.get("heavy_knock", false)):
		var bar_hit := 22 if GameState.stage >= 10 else 15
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
	if sp_l.contains("rina") or sp_l.contains("sari") or sp_l.contains("ibu") or sp_l.contains("mrs") or sp_l.contains("bu "):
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
		if vn_from_sleep:
			_finish_night_and_wake_up(GameState.last_action_note)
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
	btn_vn_choice_1.text = GameState.T("vn_close_door") if vn_from_sleep else GameState.T("vn_back_room")
	btn_vn_choice_2.visible = false
	btn_vn_choice_3.visible = false

func _finish_night_and_wake_up(night_summary: String) -> void:
	if GameState.health <= 0:
		GameState.trigger_game_over_state(GameState.L("Kamu tidak berhasil bertahan melewati malam di Kamar 404. (", "You didn't survive the night in Room 404. (") + night_summary + ")")
		return
	if GameState.check_pending_victory_on_sleep():
		return

	var skip_sub := GameState.get_next_stage_skip_label()
	GameState.advance_to_next_morning(night_summary)
	_play_day_intro_transition(GameState.day, skip_sub, func():
		if GameState.is_game_over or GameState.is_victory:
			return
		if sleep_pov_scene != null:
			sleep_pov_scene.play_wake_up(GameState.day)
		else:
			_on_morning_wake_pov_finished()
	)

func _on_morning_wake_pov_finished() -> void:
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
	if crafting_modal != null:
		crafting_modal.visible = false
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
	if screen_flash_overlay != null:
		screen_flash_overlay.visible = false
	notebook_modal.visible = false
	sleep_event_modal.visible = false
	vn_dialogue_layer.visible = false
	room_hotspots.visible = false
	_play_sfx("victory" if is_win else "gameover")

	if end_scene_art != null:
		end_scene_art.texture = _load_svg_safe(GameState.get_ending_scene_svg_path())
	if end_badge_label != null:
		end_badge_label.text = GameState.end_badge if not GameState.end_badge.is_empty() else (GameState.L("VICTORY • ROOM 404", "VICTORY • ROOM 404") if is_win else GameState.L("BAD ENDING • ROOM 404", "BAD ENDING • ROOM 404"))
	if end_steps_panel != null:
		end_steps_panel.text = "[center]" + GameState.end_steps_bb + "[/center]"

	end_title_label.text = title_str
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
	if game_console_modal != null:
		game_console_modal.visible = false
	con_running = false
	_hide_all_interactive_scenes()
	end_game_modal.visible = true
	if end_card_panel != null:
		end_card_panel.modulate = Color(1, 1, 1, 0)
		var tw := create_tween()
		tw.tween_property(end_card_panel, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE)

func _on_btn_end_restart_pressed() -> void:
	_play_sfx("click")
	end_game_modal.visible = false
	GameState.start_new_game(GameState.player_name, true, GameState.selected_character, GameState.is_scavenge_mode)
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
