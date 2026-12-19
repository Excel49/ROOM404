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

# --- MENU AWAL, CONTINUE, OPTIONS, & VIDEO OPENING ---
@onready var title_screen_layer: Control = $CanvasLayerUI/TitleScreenLayer
@onready var btn_title_continue: Button = $CanvasLayerUI/TitleScreenLayer/SignpostContainer/BtnTitleContinue
@onready var name_input_modal: ColorRect = $CanvasLayerUI/NameInputModal
@onready var name_line_edit: LineEdit = $CanvasLayerUI/NameInputModal/NameBox/NameLineEdit
@onready var options_modal: Panel = $CanvasLayerUI/OptionsModal
@onready var btn_opt_fullscreen: Button = $CanvasLayerUI/OptionsModal/BtnOptFullscreen
@onready var opening_video_layer: ColorRect = $CanvasLayerUI/OpeningVideoLayer
@onready var video_frame_rect: TextureRect = $CanvasLayerUI/OpeningVideoLayer/VideoFrameRect
@onready var native_ogv_player: VideoStreamPlayer = $CanvasLayerUI/OpeningVideoLayer/NativeOgvPlayer
@onready var opening_audio_player: AudioStreamPlayer = $CanvasLayerUI/OpeningVideoLayer/OpeningAudioPlayer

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

var npc_textures: Dictionary = {}
var room_tex_morning: Texture2D = null
var room_tex_night: Texture2D = null
var pending_confirm_action: String = ""

var is_fullscreen: bool = false
var is_playing_frame_video: bool = false
var current_video_frame: int = 0
var total_video_frames: int = 300
var video_frame_timer: float = 0.0
const VIDEO_FPS: float = 15.0

var current_night_event: Dictionary = {}
var current_vn_tree: Dictionary = {}
var current_vn_choices: Array = []
var vn_from_sleep: bool = false
var vn_outcome_pending: bool = false
var flashlight_enabled: bool = true
var pending_locked_spot_idx: int = -1

var toast_tween: Tween = null
var day_intro_tween: Tween = null
var knock_visual_tween: Tween = null
var event_glow_tween: Tween = null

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
		return load(res_path)
	return null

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
	flashlight_cone.texture = _load_svg_safe("res://assets/backgrounds/flashlight_cone.svg")

	npc_textures = {
		"hazmat": _load_svg_safe("res://assets/characters/npc_hazmat.svg"),
		"neighbor": _load_svg_safe("res://assets/characters/npc_neighbor.svg"),
		"bandit": _load_svg_safe("res://assets/characters/npc_bandit.svg"),
		"zombie": _load_svg_safe("res://assets/characters/npc_zombie.svg")
	}

	GameState.state_updated.connect(_on_state_updated)
	GameState.notification_triggered.connect(_show_toast)
	GameState.game_ended.connect(_on_game_ended)
	_setup_hotspot_hover_effects()
	_start_character_breathing()
	_start_event_alert_pulse()
	_on_state_updated()
	_show_title_screen()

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

	_setup_corridor_door_hover_hints()

func _setup_corridor_door_hover_hints() -> void:
	var default_hint := "Klik langsung pintu kamar tetangga atau troli logistik di tengah lorong."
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
					door_sub_label.text = default_hint
			)

	if btn_toggle_weapon != null:
		btn_toggle_weapon.mouse_entered.connect(func():
			if door_sub_label != null:
				door_sub_label.text = "🔧 Klik untuk memilih apakah membawa Pipa Besi atau keluar tangan kosong."
		)
		btn_toggle_weapon.mouse_exited.connect(func():
			if door_sub_label != null:
				door_sub_label.text = default_hint
		)
	if btn_door_reinforce != null:
		btn_door_reinforce.mouse_entered.connect(func():
			if door_sub_label != null:
				door_sub_label.text = "🔨 Tidak keluar — Paku papan tambahan di Pintu 404 (+30% Barikade & perbaiki Pipa)."
		)
		btn_door_reinforce.mouse_exited.connect(func():
			if door_sub_label != null:
				door_sub_label.text = default_hint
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
	if room_explore_modal != null and room_explore_modal.visible and flashlight_cone != null:
		flashlight_cone.visible = flashlight_enabled and (not encounter_overlay.visible)
		if flashlight_cone.visible:
			var local_m := explore_viewport.get_local_mouse_position()
			var clamped_m := Vector2(clampf(local_m.x, 40.0, 980.0), clampf(local_m.y, 90.0, 485.0))
			var target_pos := clamped_m - Vector2(1280.0, 720.0)
			flashlight_cone.position = flashlight_cone.position.lerp(target_pos, clampf(delta * 16.0, 0.0, 1.0))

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

# =====================================================================
# 1. HALAMAN MENU AWAL & CONTINUE / LOAD GAME
# =====================================================================
func _refresh_continue_button() -> void:
	if btn_title_continue == null:
		return
	if GameState.has_save_game():
		var saved_day := GameState.get_saved_day_number()
		btn_title_continue.disabled = false
		btn_title_continue.text = "Continue (Day %d)" % saved_day
	else:
		btn_title_continue.disabled = true
		btn_title_continue.text = "Continue"

func _show_title_screen() -> void:
	is_playing_frame_video = false
	if native_ogv_player.is_playing():
		native_ogv_player.stop()
	if opening_audio_player.playing:
		opening_audio_player.stop()

	_refresh_continue_button()
	title_screen_layer.visible = true
	name_input_modal.visible = false
	options_modal.visible = false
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
	if day_transition_layer != null:
		day_transition_layer.visible = false

func _start_gameplay_room(show_intro: bool = true) -> void:
	title_screen_layer.visible = false
	name_input_modal.visible = false
	options_modal.visible = false
	opening_video_layer.visible = false
	confirm_action_modal.visible = false
	door_action_modal.visible = false
	if room_explore_modal != null:
		room_explore_modal.visible = false
	sleep_event_modal.visible = false
	vn_dialogue_layer.visible = false
	end_game_modal.visible = false

	room_hotspots.visible = true
	top_hud.visible = true
	btn_open_journal.visible = true
	notebook_modal.visible = false
	_on_state_updated()

	if show_intro:
		_play_day_intro_transition(GameState.day, "", func():
			GameState.notebook_page = 0
			_render_notebook_page()
			notebook_modal.visible = true
		)
	else:
		GameState.notebook_page = 0
		_render_notebook_page()
		notebook_modal.visible = true

func _play_day_intro_transition(day_num: int, _skip_subtitle: String = "", on_finished: Callable = Callable()) -> void:
	if day_transition_layer == null:
		if on_finished.is_valid():
			on_finished.call()
		return

	if day_intro_tween != null and day_intro_tween.is_valid():
		day_intro_tween.kill()

	day_intro_title.text = "Day %d" % day_num
	if day_intro_sub != null:
		day_intro_sub.text = ""
		day_intro_sub.visible = false

	day_transition_layer.visible = true
	day_transition_layer.modulate = Color(1, 1, 1, 1)
	day_intro_box.modulate = Color(1, 1, 1, 0)

	day_intro_tween = create_tween()
	day_intro_tween.tween_property(day_intro_box, "modulate:a", 1.0, 0.85).set_trans(Tween.TRANS_SINE)
	day_intro_tween.tween_interval(1.05)
	day_intro_tween.tween_property(day_intro_box, "modulate:a", 0.0, 0.75).set_trans(Tween.TRANS_SINE)
	day_intro_tween.tween_interval(0.2)
	day_intro_tween.tween_property(day_transition_layer, "modulate:a", 0.0, 0.45)
	day_intro_tween.tween_callback(func():
		day_transition_layer.visible = false
		if on_finished.is_valid():
			on_finished.call()
	)

func _on_btn_title_play_pressed() -> void:
	GameState.start_new_game("Raka", true)
	name_input_modal.visible = false
	title_screen_layer.visible = false
	_start_opening_video()

func _on_btn_title_continue_pressed() -> void:
	if GameState.load_game():
		_start_gameplay_room(false)
		_show_toast("📂 Melanjutkan permainan di DAY %d" % GameState.day)

func _on_btn_confirm_start_video_pressed() -> void:
	var chosen_name := name_line_edit.text.strip_edges()
	if chosen_name.is_empty():
		chosen_name = "Raka"
	GameState.start_new_game(chosen_name, true)
	name_input_modal.visible = false
	title_screen_layer.visible = false
	_start_opening_video()

func _on_btn_confirm_skip_video_pressed() -> void:
	var chosen_name := name_line_edit.text.strip_edges()
	if chosen_name.is_empty():
		chosen_name = "Raka"
	GameState.start_new_game(chosen_name, true)
	_start_gameplay_room(true)

func _on_btn_cancel_name_pressed() -> void:
	name_input_modal.visible = false

func _on_btn_title_options_pressed() -> void:
	options_modal.visible = true

func _on_btn_opt_fullscreen_pressed() -> void:
	is_fullscreen = not is_fullscreen
	if is_fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		btn_opt_fullscreen.text = "Layar Penuh (Fullscreen): ON"
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		btn_opt_fullscreen.text = "Layar Penuh (Fullscreen): OFF"

func _on_btn_close_options_pressed() -> void:
	options_modal.visible = false

func _on_btn_title_quit_pressed() -> void:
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
		"Yakin ingin kembali ke Main Menu?\n(Progress-mu otomatis tersimpan di menu Continue)"
	)

# =====================================================================
# 2. PEMUTAR VIDEO OPENING
# =====================================================================
func _start_opening_video() -> void:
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
	var wav_abs := ProjectSettings.globalize_path(wav_res)
	if FileAccess.file_exists(wav_abs):
		var stream := AudioStreamWAV.load_from_file(wav_abs)
		if stream != null:
			opening_audio_player.stream = stream
			opening_audio_player.play()
			return
	if ResourceLoader.exists(wav_res):
		opening_audio_player.stream = load(wav_res)
		opening_audio_player.play()

func _display_video_frame(frame_idx: int) -> void:
	var res_path := "res://assets/video/frames/f_%03d.jpg" % frame_idx
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null:
			video_frame_rect.texture = ImageTexture.create_from_image(img)

func _on_btn_skip_video_pressed() -> void:
	_on_opening_video_finished()

func _on_opening_video_finished() -> void:
	is_playing_frame_video = false
	if native_ogv_player.is_playing():
		native_ogv_player.stop()
	if opening_audio_player.playing:
		opening_audio_player.stop()
	opening_video_layer.visible = false
	_start_gameplay_room(true)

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
			btn_tab_3.tooltip_text = "3. EVENT DARURAT (BAHAYA MERAH — Cek Sekarang!)"
	elif sev == "warning":
		if journal_alert_badge != null:
			journal_alert_badge.visible = true
			journal_alert_badge.text = "!"
			journal_alert_badge.add_theme_color_override("font_color", Color(1.0, 0.85, 0.15, 1.0))
		if btn_tab_3 != null:
			btn_tab_3.add_theme_stylebox_override("normal", style_tab_warn)
			btn_tab_3.tooltip_text = "3. EVENT KAMAR (PERINGATAN KUNING — Cek Sebelum Tidur!)"
	else:
		if journal_alert_badge != null:
			journal_alert_badge.visible = false
		if btn_tab_3 != null:
			btn_tab_3.add_theme_stylebox_override("normal", style_tab_empty)
			btn_tab_3.tooltip_text = "3. Event Kamar (Aman)"

func _on_state_updated() -> void:
	var locked_end := GameState.is_game_over or GameState.is_victory
	room_hotspots.visible = (not title_screen_layer.visible) and (not opening_video_layer.visible) and (not locked_end)

	# 1. Visibilitas Aset Visual Logistik di Kamar (3 Sup & 3 Air Seimbang!)
	var f_count: int = int(GameState.inventory["food"])
	soup_sprite_1.visible = f_count >= 1
	soup_sprite_2.visible = f_count >= 2
	soup_sprite_3.visible = f_count >= 3
	btn_click_soup.disabled = (f_count <= 0) or locked_end

	var w_count: int = int(GameState.inventory["water"])
	water_sprite_1.visible = w_count >= 1
	water_sprite_2.visible = w_count >= 2
	if water_sprite_3 != null:
		water_sprite_3.visible = w_count >= 3
	btn_click_water.disabled = (w_count <= 0) or locked_end

	var m_count: int = int(GameState.inventory["medkit"])
	medkit_sprite.visible = m_count >= 1
	btn_click_medkit.disabled = (m_count <= 0) or locked_end

	var p_count: int = int(GameState.inventory.get("rat_poison", 0))
	poison_sprite.visible = p_count >= 1
	btn_click_poison.visible = (p_count >= 1) and (not locked_end)

	var t_count: int = int(GameState.inventory.get("toolkit", 0))
	toolkit_sprite.visible = t_count >= 1
	btn_click_toolkit.visible = (t_count >= 1) and (not locked_end)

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

	# 2. Simbol Status di Pojok Kiri Atas
	badge_injured.visible = GameState.is_injured
	badge_hungry.visible = GameState.is_hungry
	badge_thirsty.visible = GameState.is_thirsty
	badge_stressed.visible = GameState.is_stressed

	# 3. Indikator Waktu Pagi (☀️) / Malam (🌙) + Hari
	var time_symbol := "🌙" if GameState.is_night_time else "☀️"
	day_big_label.text = "%s DAY %d" % [time_symbol, GameState.day]
	if level_sub_label != null:
		level_sub_label.text = GameState.get_level_name()
		level_sub_label.add_theme_color_override("font_color", GameState.get_level_color())

	# 4. Situasi Ruangan Berbeda antara Pagi (☀️) dan Malam (🌙)
	if room_bg != null:
		if GameState.is_night_time and room_tex_night != null:
			room_bg.texture = room_tex_night
			room_bg.modulate = Color(1.0, 1.0, 1.0, 1.0)
		elif room_tex_morning != null:
			room_bg.texture = room_tex_morning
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
func _open_confirm_modal(action_id: String, icon_str: String, desc_str: String, is_info_only: bool = false) -> void:
	if (GameState.is_game_over or GameState.is_victory) and action_id != "back_to_menu":
		return
	pending_confirm_action = action_id
	confirm_icon_label.text = icon_str
	confirm_desc_label.text = desc_str
	if is_info_only:
		btn_confirm_yes.text = "✓ OK"
		btn_confirm_yes.position.x = 134.0
		btn_confirm_no.visible = false
	else:
		btn_confirm_yes.text = "✓ YA"
		btn_confirm_yes.position.x = 45.0
		btn_confirm_no.visible = true
		btn_confirm_no.text = "✖ TIDAK"
	confirm_action_modal.visible = true

func _on_btn_confirm_yes_pressed() -> void:
	confirm_action_modal.visible = false
	var act := pending_confirm_action
	pending_confirm_action = ""
	match act:
		"soup":
			GameState.eat_food_from_shelf()
		"water":
			GameState.drink_water_from_shelf()
		"medkit":
			GameState.use_medkit_from_shelf()
		"radio":
			GameState.use_radio_on_table()
		"game":
			GameState.play_game_console()
		"sleep":
			_execute_bed_sleep()
		"back_to_menu":
			GameState.save_game()
			_show_title_screen()
		"force_405":
			var res := GameState.force_unlock_405_with_toolkits(GameState.use_weapon_on_loot)
			if res.get("mode", "") == "explore":
				_open_room_explore_modal()
		"reopen_corridor":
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

func _on_btn_click_soup_pressed() -> void:
	var status_hint := "Perut sedang lapar" if GameState.is_hungry else "Perut masih cukup kenyang"
	_open_confirm_modal("soup", "🍲", "Makan 1 Kaleng Sup? (Stok: %d)\n[%s]" % [GameState.inventory["food"], status_hint])

func _on_btn_click_water_pressed() -> void:
	var status_hint := "Tenggorokan sedang haus" if GameState.is_thirsty else "Tubuh masih cukup terhidrasi"
	_open_confirm_modal("water", "💧", "Minum 1 Botol Air? (Stok: %d)\n[%s]" % [GameState.inventory["water"], status_hint])

func _on_btn_click_medkit_pressed() -> void:
	_open_confirm_modal("medkit", "➕", "Gunakan 1 Kotak P3K? (Stok: %d)" % GameState.inventory["medkit"])

func _on_btn_click_poison_pressed() -> void:
	_open_confirm_modal("info", "🧪", "Racun Tikus & Hama: x%d\n(Gunakan di Buku Catatan Tab 3 saat ada hama)" % GameState.inventory.get("rat_poison", 0), true)

func _on_btn_click_pipe_pressed() -> void:
	var pipe_txt := "Ketahanan Pipa Besi: %d/3" % GameState.weapon_durability if GameState.inventory["weapon"] else "Pipa Besi Patah (0/3)"
	_open_confirm_modal("info", "🔧", pipe_txt, true)

func _on_btn_click_window_pressed() -> void:
	_open_confirm_modal("info", "🪟", GameState.inspect_window(), true)

func _on_btn_click_radio_pressed() -> void:
	if GameState.radio_used_today:
		_open_confirm_modal("info", "📻", "Radio sudah dinyalakan hari ini.", true)
	else:
		_open_confirm_modal("radio", "📻", "Nyalakan Radio Darurat?")

func _on_btn_click_game_pressed() -> void:
	if GameState.game_played_today:
		_open_confirm_modal("info", "🎮", "Baterai Game sedang diisi ulang.", true)
	else:
		_open_confirm_modal("game", "🎮", "Mainkan Game Portabel?\n(Menenangkan pikiran)")

func _on_btn_click_toolkit_pressed() -> void:
	_open_confirm_modal("info", "🧰", "Kotak Perkakas: x%d\n(Gunakan di Buku Catatan Tab 3 saat ada kerusakan)" % GameState.inventory.get("toolkit", 0), true)

# =====================================================================
# 4. INTERAKSI PINTU KAMAR 404
# =====================================================================
func _on_btn_click_door_pressed() -> void:
	if GameState.is_game_over or GameState.is_victory:
		return
	if GameState.is_night_time or GameState.door_used_today:
		_show_toast("🌙 Sudah malam! Terlalu berbahaya keluar ke koridor zombie. Klik Tempat Tidur untuk beristirahat.")
		_shake_camera()
		return
	_update_weapon_toggle_button()
	_update_corridor_visited_badges()
	if door_sub_label != null:
		door_sub_label.text = "Klik langsung pintu kamar tetangga atau troli logistik di tengah lorong."
	door_action_modal.visible = true

func _update_corridor_visited_badges() -> void:
	btn_room_401.text = GameState.get_corridor_door_badge("401")
	btn_room_402.text = GameState.get_corridor_door_badge("402")
	btn_room_403.text = GameState.get_corridor_door_badge("403")
	btn_room_405.text = GameState.get_corridor_door_badge("405")

func _update_weapon_toggle_button() -> void:
	if not GameState.inventory["weapon"]:
		btn_toggle_weapon.text = "      ✖ PIPA BESI PATAH (Paku Barikade untuk Rakit)"
		btn_toggle_weapon.disabled = true
		btn_toggle_weapon.add_theme_stylebox_override("normal", style_weapon_off)
		weapon_card_icon.modulate = Color(0.45, 0.45, 0.45, 0.65)
	else:
		btn_toggle_weapon.disabled = false
		if GameState.use_weapon_on_loot:
			btn_toggle_weapon.text = "      ✓ BAWA PIPA BESI (Ketahanan: %d/3)" % GameState.weapon_durability
			btn_toggle_weapon.add_theme_stylebox_override("normal", style_weapon_on)
			btn_toggle_weapon.add_theme_stylebox_override("pressed", style_weapon_on)
			weapon_card_icon.modulate = Color(1.0, 1.0, 1.0, 1.0)
		else:
			btn_toggle_weapon.text = "      ○ TANGAN KOSONG (Simpan Pipa di Kamar)"
			btn_toggle_weapon.add_theme_stylebox_override("normal", style_weapon_off)
			btn_toggle_weapon.add_theme_stylebox_override("pressed", style_weapon_off)
			weapon_card_icon.modulate = Color(0.55, 0.55, 0.55, 0.75)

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
				"Pintu Kamar 405 disegel magnetik Karantina!\nBobol paksa pakai 2 Perkakas sekarang?\n(Atau klik TIDAK & cari Kartu Akses gratis di Kamar 401)"
			)
		else:
			_open_confirm_modal("reopen_corridor", "🔒", str(res.get("msg", "")), true)
	elif mode == "vn":
		vn_from_sleep = false
		_open_vn_dialogue(res["vn_data"])
	elif mode == "explore":
		_open_room_explore_modal()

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
	pending_locked_spot_idx = -1
	flashlight_enabled = true
	btn_flashlight_toggle.text = "🔦 ON"
	flashlight_cone.position = Vector2(510.0, 290.0) - Vector2(1280.0, 720.0)
	_refresh_explore_ui()
	room_explore_modal.visible = true

func _refresh_explore_ui() -> void:
	var exp_data: Dictionary = GameState.active_explore
	if exp_data.is_empty():
		return
	explore_title_lbl.text = str(exp_data.get("title", "EKSPLORASI RUANGAN"))
	explore_hint_lbl.text = str(exp_data.get("last_find_text", ""))
	explore_bag_lbl.text = "🎒 Jarahan: " + GameState.get_explore_bag_summary()

	var noise_val: int = clampi(int(exp_data.get("noise", 10)), 0, 100)
	noise_meter_lbl.text = "🔊 BISING: %d%%" % noise_val
	noise_meter_fill.size.x = maxf(6.0, 224.0 * (float(noise_val) / 100.0))
	if noise_val >= 75:
		noise_meter_fill.color = Color(0.95, 0.2, 0.2, 0.92)
	elif noise_val >= 50:
		noise_meter_fill.color = Color(0.95, 0.72, 0.15, 0.92)
	else:
		noise_meter_fill.color = Color(0.25, 0.82, 0.45, 0.88)

	var pipe_ready: bool = bool(exp_data.get("with_weapon", true)) and bool(GameState.inventory.get("weapon", false))
	var pipe_info := ("Siap (%d/3)" % GameState.weapon_durability) if pipe_ready else "Tidak Dibawa / Patah"
	explore_equip_lbl.text = "🔧 Pipa Besi: %s   |   🧰 Perkakas: x%d" % [pipe_info, int(GameState.inventory.get("toolkit", 0))]

	var spots: Array = exp_data.get("spots", [])
	var btns := [btn_explore_spot_1, btn_explore_spot_2, btn_explore_spot_3, btn_explore_spot_4]
	for i in range(btns.size()):
		if i >= spots.size():
			btns[i].visible = false
			continue
		var sp: Dictionary = spots[i]
		btns[i].visible = true
		if bool(sp.get("searched", false)):
			btns[i].disabled = true
			btns[i].text = "✓ Kosong"
		else:
			btns[i].disabled = false
			btns[i].text = ("🔒 " if bool(sp.get("locked", false)) else "🔍 ") + str(sp.get("name", "Geledah"))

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
			explore_hint_lbl.text = str(sp.get("name", "")) + " — Sudah selesai digeledah."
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
		lock_title_lbl.text = str(sp.get("name", "🔒 WADAH TERKUNCI"))
		var tools: int = int(GameState.inventory.get("toolkit", 0))
		btn_lock_use_tool.disabled = (tools <= 0)
		btn_lock_use_tool.text = "🧰 Buka Senyap Pakai 1 Perkakas (Stok: %d) [+10%% Bising]" % tools
		btn_lock_force.text = "💥 Bongkar Paksa Tanpa Alat [+%d%% Bising!]" % int(sp.get("noise_add", 42))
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
	var res := GameState.search_explore_spot(spot_idx, use_tool)
	_refresh_explore_ui()
	if str(res.get("status", "")) == "encounter":
		_show_explore_encounter(res.get("encounter", {}))

func _show_explore_encounter(enc: Dictionary) -> void:
	_shake_camera()
	var enemy_key: String = str(enc.get("enemy", "zombie"))
	encounter_sprite.texture = npc_textures.get(enemy_key, npc_textures.get("zombie"))
	encounter_title.text = str(enc.get("title", "🧟 ZOMBIE MENEROBOS MASUK!"))
	encounter_desc.text = str(enc.get("desc", ""))

	var exp_data: Dictionary = GameState.active_explore
	var can_pipe: bool = bool(exp_data.get("with_weapon", true)) and bool(GameState.inventory.get("weapon", false))
	btn_enc_pipe.disabled = not can_pipe
	if can_pipe:
		btn_enc_pipe.text = "🔧 Hantam Pakai Pipa Besi (%d/3) — Lumpuhkan & Lanjut Geledah" % GameState.weapon_durability
	else:
		btn_enc_pipe.text = "✖ Pipa Besi Tidak Dibawa / Patah"

	encounter_overlay.visible = true

func _on_btn_enc_pipe_pressed() -> void:
	var res := GameState.resolve_explore_encounter("pipe")
	encounter_overlay.visible = false
	_show_toast(str(res.get("msg", "")))
	_refresh_explore_ui()

func _on_btn_enc_distract_pressed() -> void:
	var res := GameState.resolve_explore_encounter("distract_run")
	encounter_overlay.visible = false
	room_explore_modal.visible = false
	if GameState.is_game_over:
		return
	_show_toast(str(res.get("msg", "")))
	GameState.notebook_page = 0
	_render_notebook_page()
	notebook_modal.visible = true

func _on_btn_enc_force_pressed() -> void:
	var res := GameState.resolve_explore_encounter("force_escape")
	encounter_overlay.visible = false
	room_explore_modal.visible = false
	if GameState.is_game_over:
		return
	_show_toast(str(res.get("msg", "")))
	GameState.notebook_page = 0
	_render_notebook_page()
	notebook_modal.visible = true

func _on_btn_flashlight_toggle_pressed() -> void:
	flashlight_enabled = not flashlight_enabled
	btn_flashlight_toggle.text = "🔦 ON" if flashlight_enabled else "🔦 OFF"

func _on_btn_explore_leave_pressed() -> void:
	if encounter_overlay.visible:
		return
	var summary := GameState.finish_room_exploration()
	room_explore_modal.visible = false
	_show_toast(summary)
	GameState.notebook_page = 0
	_render_notebook_page()
	notebook_modal.visible = true

func _on_btn_door_reinforce_pressed() -> void:
	door_action_modal.visible = false
	GameState.reinforce_door_today()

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
		GameState.resolve_room_event(1)
	_render_notebook_page()

func _on_btn_book_action_2_pressed() -> void:
	if GameState.is_game_over or GameState.is_victory:
		return
	if GameState.notebook_page == 2:
		GameState.resolve_room_event(2)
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

	var radio_icon_str := "Radio: ✓" if GameState.inventory.get("has_radio", false) else "Radio: ✖"
	book_bottom_icons.text = "Sup: %d  |  Air: %d  |  P3K: %d  |  Racun: %d  |  Alat: %d  |  %s" % [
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
		book_day_header.text = "%s DAY %d" % [time_sym, GameState.day]
		var alert_banner := ""
		if GameState.has_unresolved_room_event():
			var col := "#b91c1c" if GameState.get_room_event_severity() == "danger" else "#b45309"
			alert_banner = "\n\n[color=%s][b]⚠️ PERHATIAN: Ada gangguan di kamar! Buka Tab 3 (EVENT) di kanan![/b][/color]" % col
		var changes_str := GameState.get_daily_changes_summary()
		if changes_str.is_empty() or changes_str == "—":
			book_page_body.text = "%s%s" % [GameState.morning_diary_text, alert_banner]
		else:
			book_page_body.text = "%s\n\n[color=#5c2d0c][b]%s[/b][/color]%s" % [
				GameState.morning_diary_text,
				changes_str,
				alert_banner
			]
	elif page == 1:
		btn_book_action_1.visible = false
		btn_book_action_2.visible = false
		book_day_header.text = "LOGISTIK & RUTE"
		book_page_body.text = "[b]Logistik Kamar 404:[/b]\n• %s Pipa: [b]%s[/b]  |  %s Radio: [b]%s[/b]\n• %s Racun: [b]x%d[/b]  |  %s Alat: [b]x%d[/b]  |  Barikade: [b]%d%%[/b]\n• %s Sup: [b]x%d[/b]  |  %s Air: [b]x%d[/b]  |  %s P3K: [b]x%d[/b]\n\n%s" % [
			GameState.ico("pipe", 16), ("%d/3" % GameState.weapon_durability if GameState.inventory["weapon"] else "Patah"),
			GameState.ico("radio", 16), ("Siap" if GameState.inventory.get("has_radio", false) else "Belum Ada"),
			GameState.ico("poison", 16), GameState.inventory.get("rat_poison", 0),
			GameState.ico("toolkit", 16), GameState.inventory.get("toolkit", 0),
			GameState.barricade,
			GameState.ico("food", 16), GameState.inventory["food"],
			GameState.ico("water", 16), GameState.inventory["water"],
			GameState.ico("medkit", 16), GameState.inventory["medkit"],
			GameState.get_ending_routes_progress_bb()
		]
	else:
		var ev := GameState.current_room_event
		book_day_header.text = "EVENT"
		if ev.is_empty():
			btn_book_action_1.visible = false
			btn_book_action_2.visible = false
			book_page_body.text = "[color=#166534][b]✓ AMAN TERKENDALI[/b][/color]\n\n%s" % GameState.room_event_result_text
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
			btn_book_action_1.text = "▸ " + str(ev.get("opt1_label", "Opsi 1"))
			btn_book_action_2.text = "▸ " + str(ev.get("opt2_label", "Opsi 2"))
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
	var warn_ev := "\n(⚠️ Ada Event di Tab 3 Buku Catatan yang belum diselesaikan!)" if GameState.has_unresolved_room_event() else ""
	var time_note := ("Tidur sekarang dan lewati malam ini?" if GameState.is_night_time else "Hari masih ☀️ Siang. Langsung tidur sampai besok?") + warn_ev
	_open_confirm_modal("sleep", "🛏️", time_note)

func _execute_bed_sleep() -> void:
	if GameState.health <= 0:
		GameState.trigger_game_over_state("Luka parah dan kelelahan membuatmu tak sadarkan diri di Kamar 404.")
		return
	if GameState.check_pending_victory_on_sleep():
		return

	current_night_event = GameState.prepare_sleep_night_event()
	if GameState.health <= 0:
		GameState.trigger_game_over_state("Tubuhmu tidak kuat melewati malam akibat luka dan kekurangan logistik di Kamar 404.")
		return

	sleep_title_label.text = str(current_night_event.get("title", "🌙 SUARA DI PINTU KAMAR 404"))
	sleep_desc_label.text = str(current_night_event.get("knock_desc", ""))

	var ev_type: String = str(current_night_event.get("type", "knock_vn"))
	if ev_type == "under_door_note":
		btn_knock_open.text = "🚪 PERIKSA CELAH BAWAH PINTU"
	else:
		# Tetap anonymous! Pemain tidak diberitahu apakah di balik pintu itu manusia atau zombie
		btn_knock_open.text = "🚪 BUKA PINTU & PERIKSA"

	var next_cal_day := GameState.get_next_stage_calendar_day()
	var skip_sub := GameState.get_next_stage_skip_label()
	_play_day_intro_transition(next_cal_day, skip_sub, func():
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
			knock_visual_icon.text = "🚪💥  (( BRUAK!! BRUAK!! ))"
			knock_visual_icon.add_theme_color_override("font_color", Color(1.0, 0.32, 0.28, 1.0))
		else:
			knock_visual_icon.text = "🚪  (( TOK... TOK... TOK... ))"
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
	var wav_abs := ProjectSettings.globalize_path(wav_res)
	if FileAccess.file_exists(wav_abs):
		var stream := AudioStreamWAV.load_from_file(wav_abs)
		if stream != null:
			knock_audio_player.stream = stream
			knock_audio_player.play()
			return
	if ResourceLoader.exists(wav_res):
		knock_audio_player.stream = load(wav_res)
		knock_audio_player.play()

func _on_btn_knock_open_pressed() -> void:
	sleep_event_modal.visible = false
	var ev_type: String = str(current_night_event.get("type", "knock_vn"))
	if ev_type == "knock_vn":
		vn_from_sleep = true
		_open_vn_dialogue(current_night_event["vn_data"])
	elif ev_type == "zombie_door":
		if GameState.inventory.get("weapon", false):
			var wear := GameState._consume_weapon_durability()
			GameState.inventory["food"] += 1
			GameState.inventory["water"] += 1
			GameState.inventory["toolkit"] += 1
			GameState.record_item_change("%s Sup +1" % GameState.ico("food"))
			GameState.record_item_change("%s Air +1" % GameState.ico("water"))
			GameState.record_item_change("%s Perkakas +1" % GameState.ico("toolkit"))
			_finish_night_and_wake_up("Saat pintu dibuka ternyata seekor Zombie Kurir! Kamu melumpuhkannya dengan Pipa Besi (+1 Sup, +1 Air, +1 Perkakas)%s" % wear)
		else:
			GameState.health = clampi(GameState.health - 26, 0, 100)
			GameState.is_injured = true
			GameState.record_item_change("%s Terluka" % GameState.ico("medkit"))
			_finish_night_and_wake_up("Saat pintu dibuka ternyata Zombie! Kamu terluka karena tidak memegang Pipa Besi!")
	else:
		GameState.sanity = clampi(GameState.sanity + 15, 0, 100)
		GameState._refresh_status_flags()
		if str(current_night_event.get("open_reward", "")) == "package_medical":
			GameState.inventory["medkit"] += 1
			GameState.inventory["water"] += 1
			GameState.record_item_change("%s P3K +1" % GameState.ico("medkit"))
			GameState.record_item_change("%s Air +1" % GameState.ico("water"))
			_finish_night_and_wake_up("Selebaran militer & paket darurat diambil (+1 P3K & +1 Air).")
		else:
			GameState.inventory["food"] += 1
			GameState.inventory["rat_poison"] += 1
			GameState.record_item_change("%s Sup +1" % GameState.ico("food"))
			GameState.record_item_change("%s Racun +1" % GameState.ico("poison"))
			_finish_night_and_wake_up("Paket darurat di bawah pintu diambil (+1 Sup & +1 Racun Tikus).")

func _on_btn_knock_keep_closed_pressed() -> void:
	sleep_event_modal.visible = false
	var closed_msg: String = str(current_night_event.get("closed_outcome", "🔒 Pintu tetap dikunci."))
	var ev_type: String = str(current_night_event.get("type", ""))
	if ev_type == "zombie_door":
		GameState.barricade = clampi(GameState.barricade - 10, 0, 100)
	elif bool(current_night_event.get("heavy_knock", false)):
		var bar_hit := 22 if GameState.stage >= 10 else 15
		if GameState.barricade <= 20:
			GameState.barricade = 0
			GameState.health = clampi(GameState.health - 18, 0, 100)
			GameState.is_injured = true
			GameState.record_item_change("%s Terluka" % GameState.ico("medkit"))
			closed_msg += " (Barikade jebol sebagian! Kamu terluka)"
		else:
			GameState.barricade = clampi(GameState.barricade - bar_hit, 0, 100)
	_finish_night_and_wake_up(closed_msg)

# =====================================================================
# 7. LAYAR PERCAKAPAN VISUAL NOVEL BERCABANG (MULTI-STEP DIALOGUE)
# =====================================================================
func _open_vn_dialogue(vn_tree: Dictionary) -> void:
	vn_dialogue_layer.visible = true
	vn_outcome_pending = false
	current_vn_tree = vn_tree

	var npc_id: String = str(vn_tree.get("npc_id", "hazmat"))
	if npc_textures.has(npc_id):
		vn_visitor_sprite.texture = npc_textures[npc_id]

	vn_speaker_name.text = str(vn_tree.get("speaker", "Tamu"))
	_render_vn_node("start")

func _render_vn_node(node_key: String) -> void:
	var nodes_dict: Dictionary = current_vn_tree.get("nodes", {})
	if not nodes_dict.has(node_key):
		return
	var node_data: Dictionary = nodes_dict[node_key]
	vn_dialogue_text.text = "\"" + str(node_data.get("text", "...")) + "\""
	current_vn_choices = node_data.get("choices", [])

	var btns := [btn_vn_choice_1, btn_vn_choice_2, btn_vn_choice_3]
	for i in range(btns.size()):
		if i < current_vn_choices.size():
			btns[i].visible = true
			btns[i].text = "▸ " + str(current_vn_choices[i].get("label", "Lanjut"))
		else:
			btns[i].visible = false

func _on_btn_vn_choice_1_pressed() -> void:
	_handle_vn_choice(0)

func _on_btn_vn_choice_2_pressed() -> void:
	_handle_vn_choice(1)

func _on_btn_vn_choice_3_pressed() -> void:
	_handle_vn_choice(2)

func _handle_vn_choice(choice_idx: int) -> void:
	if vn_outcome_pending:
		vn_dialogue_layer.visible = false
		if GameState.is_game_over or GameState.is_victory:
			return
		if vn_from_sleep:
			_finish_night_and_wake_up(GameState.last_action_note)
		else:
			# Baru pindah ke malam SETELAH obrolan siang hari benar-benar selesai ditutup!
			GameState.finish_daytime_vn_and_turn_night()
			_show_toast("🌙 " + GameState.last_action_note)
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
		return

	vn_outcome_pending = true
	vn_dialogue_text.text = "[color=#fde047]" + outcome_text + "[/color]"
	btn_vn_choice_1.visible = true
	btn_vn_choice_1.text = ("▸ [TUTUP PINTU]" if vn_from_sleep else "▸ [KEMBALI KE KAMAR 404]")
	btn_vn_choice_2.visible = false
	btn_vn_choice_3.visible = false

func _finish_night_and_wake_up(night_summary: String) -> void:
	if GameState.health <= 0:
		GameState.trigger_game_over_state("Kamu tidak berhasil bertahan melewati malam di Kamar 404. (" + night_summary + ")")
		return
	if GameState.check_pending_victory_on_sleep():
		return

	GameState.advance_to_next_morning(night_summary)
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
	notebook_modal.visible = false
	sleep_event_modal.visible = false
	vn_dialogue_layer.visible = false
	room_hotspots.visible = false

	if end_scene_art != null:
		end_scene_art.texture = _load_svg_safe(GameState.get_ending_scene_svg_path())
	if end_badge_label != null:
		end_badge_label.text = GameState.end_badge if not GameState.end_badge.is_empty() else ("VICTORY • ROOM 404" if is_win else "BAD ENDING • ROOM 404")
	if end_steps_panel != null:
		end_steps_panel.text = "[center]" + GameState.end_steps_bb + "[/center]"

	end_title_label.text = title_str
	if is_win:
		end_title_label.add_theme_color_override("font_color", Color(0.35, 0.95, 0.55, 1.0))
	else:
		end_title_label.add_theme_color_override("font_color", Color(0.98, 0.35, 0.35, 1.0))

	end_summary_text.text = "[center]%s\n[color=#fde047][b]Hari Terakhir:[/b] Day %d   |   [b]Sisa Logistik:[/b] Sup x%d • Air x%d • P3K x%d[/color][/center]" % [
		summary_str,
		GameState.day,
		GameState.inventory["food"],
		GameState.inventory["water"],
		GameState.inventory["medkit"]
	]
	end_game_modal.visible = true
	if end_card_panel != null:
		end_card_panel.modulate = Color(1, 1, 1, 0)
		var tw := create_tween()
		tw.tween_property(end_card_panel, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE)

func _on_btn_end_restart_pressed() -> void:
	end_game_modal.visible = false
	GameState.start_new_game("Raka", true)
	_start_gameplay_room(true)

func _on_btn_end_menu_pressed() -> void:
	end_game_modal.visible = false
	_show_title_screen()

func _shake_camera() -> void:
	var orig := position
	var tw := create_tween()
	tw.tween_property(self, "position", orig + Vector2(-10, 4), 0.05)
	tw.tween_property(self, "position", orig + Vector2(10, -4), 0.05)
	tw.tween_property(self, "position", orig, 0.05)
