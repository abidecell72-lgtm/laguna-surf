extends Node3D

# Laguna Surf: Riptide Edition (Godot 4.8 GL Compatibility)
# AAA Polish Upgrade:
# - 16 Racers (1 Player + 15 AI Bots with distinct archetypes & fair rubber-banding)
# - Dynamic Camera Juice (FOV kick, turn roll, landing micro-shake, 0.45s finish slow-mo)
# - Slipstream/Drafting, Clean Landing (+15% Boost), Near Miss (+10% Boost)
# - 3D V-Wake Ribbons, Contact Drop Shadow, Splash Burst, Speed Lines & Lens Droplets
# - Layered Water/Pack Audio (splash, hull slap, wind whoosh, rival proximity, BGM pulse, UI click)
# - Live Cinematic Main Menu + Persistent Settings Panel (LOW/MED/HIGH, Sens, SFX, BGM)

const TRACK_HALF_W: float = 15.8
const FINISH_DIST: float = 3600.0
const WAVE_AMP: float = 0.72
const SAVE_PATH: String = "user://laguna_surf_pro_save.cfg"

@onready var camera: Camera3D = $Camera3D
@onready var sun: DirectionalLight3D = $DirectionalLight3D
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var ocean: MeshInstance3D = $Ocean
@onready var boat: PlayerBoat = $PlayerBoat
@onready var boat_audio: AudioStreamPlayer = $BoatAudio
@onready var sfx_boost: AudioStreamPlayer = $SfxBoost
@onready var sfx_jump: AudioStreamPlayer = $SfxJump
@onready var sfx_stunt: AudioStreamPlayer = $SfxStunt
@onready var sfx_pickup: AudioStreamPlayer = $SfxPickup
@onready var sfx_hit: AudioStreamPlayer = $SfxHit
@onready var sfx_finish: AudioStreamPlayer = $SfxFinish
@onready var sfx_countdown: AudioStreamPlayer = $SfxCountdown
@onready var sfx_engine_start: AudioStreamPlayer = $SfxEngineStart
@onready var engine_audio: AudioStreamPlayer = $EngineAudio
@onready var rival_audio: AudioStreamPlayer = $RivalAudio
@onready var sfx_splash: AudioStreamPlayer = $SfxSplash
@onready var sfx_hull_slap: AudioStreamPlayer = $SfxHullSlap
@onready var air_whoosh_audio: AudioStreamPlayer = $AirWhooshAudio
@onready var sfx_ui_click: AudioStreamPlayer = $SfxUiClick
@onready var bgm_audio: AudioStreamPlayer = $BgmAudio
@onready var menu_bgm_audio: AudioStreamPlayer = $MenuBgmAudio

# HUD nodes
@onready var fx_overlay: Control = $HUD/FxOverlay
@onready var pos_label: Label = $HUD/TopLeft/VBox/PosLabel
@onready var speed_label: Label = $HUD/TopLeft/VBox/SpeedLabel
@onready var zone_label: Label = $HUD/TopCenter/VBox/ZoneLabel
@onready var progress_bar: ProgressBar = $HUD/TopCenter/VBox/ProgressBar
@onready var dist_label: Label = $HUD/TopCenter/VBox/DistLabel
@onready var time_label: Label = $HUD/TopRight/VBox/TimeLabel
@onready var best_label: Label = $HUD/TopRight/VBox/BestLabel
@onready var status_label: Label = $HUD/StatusLabel
@onready var boost_bar: ProgressBar = $HUD/BoostBar
@onready var boost_btn: Button = $HUD/BoostBtn
@onready var stunt_btn: Button = $HUD/StuntBtn
@onready var joystick: Control = $HUD/Joystick
@onready var start_panel: Control = $HUD/StartPanel
@onready var menu_scrim: TextureRect = $HUD/StartPanel/Scrim
@onready var start_btn: Button = $HUD/StartPanel/MenuStack/StartBtn
@onready var multi_btn: Button = $HUD/StartPanel/MenuStack/MultiBtn
@onready var settings_btn: Button = $HUD/StartPanel/MenuStack/SettingsBtn
@onready var quit_menu_btn: Button = $HUD/StartPanel/MenuStack/QuitMenuBtn
@onready var ingame_btns: Control = $HUD/InGameBtns
@onready var gear_btn: Button = $HUD/InGameBtns/GearBtn
@onready var menu_best_label: Label = $HUD/StartPanel/MenuBestLabel
@onready var settings_panel: Control = $HUD/SettingsPanel
@onready var settings_title: Label = $HUD/SettingsPanel/Panel/VBox/SettingsTitle
@onready var quality_btn: Button = $HUD/SettingsPanel/Panel/VBox/ToggleRow/QualityCol/QualityBtn
@onready var cam_shake_btn: Button = $HUD/SettingsPanel/Panel/VBox/ToggleRow/ShakeCol/CamShakeBtn
@onready var sens_label: Label = $HUD/SettingsPanel/Panel/VBox/SensLabel
@onready var sens_slider: HSlider = $HUD/SettingsPanel/Panel/VBox/SensSlider
@onready var sfx_label: Label = $HUD/SettingsPanel/Panel/VBox/SfxLabel
@onready var sfx_slider: HSlider = $HUD/SettingsPanel/Panel/VBox/SfxSlider
@onready var bgm_label: Label = $HUD/SettingsPanel/Panel/VBox/BgmLabel
@onready var bgm_slider: HSlider = $HUD/SettingsPanel/Panel/VBox/BgmSlider
@onready var pause_actions: VBoxContainer = $HUD/SettingsPanel/Panel/VBox/PauseActions
@onready var resume_btn: Button = $HUD/SettingsPanel/Panel/VBox/PauseActions/ResumeBtn
@onready var restart_btn: Button = $HUD/SettingsPanel/Panel/VBox/PauseActions/PauseBottomRow/RestartBtn
@onready var main_menu_btn: Button = $HUD/SettingsPanel/Panel/VBox/PauseActions/PauseBottomRow/MainMenuBtn
@onready var close_settings_btn: Button = $HUD/SettingsPanel/Panel/VBox/CloseSettingsBtn
@onready var mp_panel: Control = $HUD/MultiplayerPanel
@onready var mp_status: Label = $HUD/MultiplayerPanel/Panel/VBox/MpStatus
@onready var mp_name_input: LineEdit = $HUD/MultiplayerPanel/Panel/VBox/NameInput
@onready var mp_room_input: LineEdit = $HUD/MultiplayerPanel/Panel/VBox/RoomRow/RoomInput
@onready var mp_create_btn: Button = $HUD/MultiplayerPanel/Panel/VBox/RoomRow/MpCreateBtn
@onready var mp_join_btn: Button = $HUD/MultiplayerPanel/Panel/VBox/RoomRow/MpJoinBtn
@onready var mp_code_label: Label = $HUD/MultiplayerPanel/Panel/VBox/MpCodeLabel
@onready var mp_players_label: Label = $HUD/MultiplayerPanel/Panel/VBox/MpPlayersLabel
@onready var mp_start_btn: Button = $HUD/MultiplayerPanel/Panel/VBox/MpBtnRow/MpStartBtn
@onready var mp_leave_btn: Button = $HUD/MultiplayerPanel/Panel/VBox/MpBtnRow/MpLeaveBtn
@onready var end_panel: Control = $HUD/EndPanel
@onready var end_title: Label = $HUD/EndPanel/Panel/VBox/EndTitle
@onready var end_stats: Label = $HUD/EndPanel/Panel/VBox/EndStats
@onready var retry_btn: Button = $HUD/EndPanel/Panel/VBox/EndBtnRow/RetryBtn
@onready var end_menu_btn: Button = $HUD/EndPanel/Panel/VBox/EndBtnRow/EndMenuBtn

var ocean_mat: ShaderMaterial
var sky_mat: ProceduralSkyMaterial
var env_res: Environment
var map_builder: MapBuilder
var net: NetClient = NetClient.new()
var mp_mode: bool = false
var mp_remote_states: Dictionary = {} # peer_id -> {d, x, y, v, b, a}
var mp_peer_slot: Dictionary = {} # peer_id -> rival index
var mp_send_cd: float = 0.0
var victory_t: float = 0.0
var slowmo_timer: float = 0.0

# Settings
var gfx_quality: String = "HIGH" # LOW | MED | HIGH
var ai_difficulty: String = "LEGEND" # Locked to LEGEND for maximum challenge
var cam_shake_enabled: bool = false
var joy_sensitivity: float = 1.0
var sfx_volume: float = 0.85
var bgm_volume: float = 0.55

# Game state
var state: String = "menu" # menu | countdown | play | win
var is_paused: bool = false
var cur_portal_glow: float = 0.35
var countdown_t: float = 0.0
var last_cd_step: int = -1
var player_x: float = 0.0
var player_y: float = 0.0
var vel_x: float = 0.0
var vel_y: float = 0.0
var steer_input: float = 0.0
var joy_steer: float = 0.0

var speed: float = 34.0
var scroll_z: float = 0.0
var distance: float = 0.0
var race_time: float = 0.0
var stunt_count: int = 0
var best_score: int = 0
var boost_meter: float = 60.0 # 0..100
var boost_active: bool = false
var is_drafting: bool = false
var hit_invuln: float = 0.0
var shake_amt: float = 0.0
var status_timer: float = 0.0
var hull_slap_cd: float = 0.0
var near_miss_cd: float = 0.0
var peak_air_y: float = 0.0
var cam_roll: float = 0.0

# Stunt state
var airborne: bool = false
var stunt_spinning: bool = false
var stunt_angle: float = 0.0
var stunt_flips_this_air: int = 0

var sim_t: float = 0.0
var track_curve: float = 0.0
var cur_wave_amp: float = 0.72
var cur_stadium_glow: float = 0.55
var turn_hint_cd: float = 0.0
var next_spawn_z: float = -55.0
var race_rank: int = 16

# Entities
var entities: Array[Dictionary] = []
var cliff_props: Array[Node3D] = []
var sea_arches: Array[Node3D] = []
var gate_buoys: Array[Node3D] = []
var seagull_flocks: Array[Node3D] = []
var rivals: Array[Dictionary] = []
var finish_arch: Node3D

# Shared materials (clean, realistic, non-neon)
var rock_dark_mat: StandardMaterial3D = StandardMaterial3D.new()
var rock_mid_mat: StandardMaterial3D = StandardMaterial3D.new()
var steel_mat: StandardMaterial3D = StandardMaterial3D.new()
var ramp_deck_mat: StandardMaterial3D = StandardMaterial3D.new()
var white_trim_mat: StandardMaterial3D = StandardMaterial3D.new()
var amber_beacon_mat: StandardMaterial3D = StandardMaterial3D.new()
var mine_mat: StandardMaterial3D = StandardMaterial3D.new()
var pad_mat: StandardMaterial3D = StandardMaterial3D.new()

func _ready() -> void:
	randomize()
	ocean_mat = ocean.material_override as ShaderMaterial
	env_res = world_env.environment
	if env_res and env_res.sky and env_res.sky.sky_material is ProceduralSkyMaterial:
		sky_mat = env_res.sky.sky_material as ProceduralSkyMaterial

	_init_materials()
	map_builder = MapBuilder.new()
	map_builder.init_materials()
	add_child(map_builder)

	add_child(net)
	net.status_changed.connect(_on_net_status)
	net.lobby_updated.connect(_on_net_lobby)
	net.race_started.connect(_on_net_race_start)
	net.remote_state_received.connect(_on_net_remote_state)
	net.remote_finished.connect(_on_net_remote_finish)
	_style_hud()

	boat.setup_livery(Color(1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0), true)

	_build_rivals()
	_build_custom_map()
	_build_gate_buoys()
	_build_seagulls()
	finish_arch = map_builder.build_finish_arch()
	add_child(finish_arch)
	_set_race_hud_visible(false)

	if joystick:
		joystick.joystick_changed.connect(_on_joystick_changed)

	_load_settings_and_best()
	_apply_settings_to_ui_and_world()
	best_label.text = "BEST %d" % best_score
	menu_best_label.text = "BEST SCORE  •  %d" % best_score
	_update_hud()

	for p in [boat_audio, engine_audio, rival_audio, air_whoosh_audio, bgm_audio, menu_bgm_audio]:
		_enable_loop(p)
	if boat_audio.stream:
		boat_audio.play()
	if menu_bgm_audio.stream:
		menu_bgm_audio.volume_db = -60.0
		menu_bgm_audio.play()
	if air_whoosh_audio.stream:
		air_whoosh_audio.play()
	if rival_audio.stream:
		rival_audio.play()

func _enable_loop(p: AudioStreamPlayer) -> void:
	var st: AudioStream = p.stream
	if st is AudioStreamMP3:
		(st as AudioStreamMP3).loop = true
	elif st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = true
	elif st is AudioStreamWAV:
		var w := st as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * float(w.mix_rate))

func _vol_db(base_db: float, linear_scale: float) -> float:
	if linear_scale <= 0.01:
		return -60.0
	return base_db + linear_to_db(linear_scale)

func _init_materials() -> void:
	rock_dark_mat.albedo_color = Color(0.16, 0.19, 0.22)
	rock_dark_mat.roughness = 0.90

	rock_mid_mat.albedo_color = Color(0.27, 0.29, 0.30)
	rock_mid_mat.roughness = 0.88

	steel_mat.albedo_color = Color(0.18, 0.22, 0.27)
	steel_mat.metallic = 0.68
	steel_mat.roughness = 0.36

	ramp_deck_mat.albedo_color = Color(0.84, 0.56, 0.16)
	ramp_deck_mat.roughness = 0.38

	white_trim_mat.albedo_color = Color(0.94, 0.96, 0.98)
	white_trim_mat.roughness = 0.32

	amber_beacon_mat.albedo_color = Color(0.95, 0.44, 0.12)
	amber_beacon_mat.emission_enabled = true
	amber_beacon_mat.emission = Color(0.95, 0.36, 0.08)
	amber_beacon_mat.emission_energy_multiplier = 0.85

	mine_mat.albedo_color = Color(0.17, 0.19, 0.22)
	mine_mat.metallic = 0.65
	mine_mat.roughness = 0.40

	pad_mat.albedo_color = Color(0.92, 0.96, 1.0, 0.85)
	pad_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pad_mat.roughness = 0.25

func _style_hud() -> void:
	var pill_style: StyleBoxFlat = StyleBoxFlat.new()
	pill_style.bg_color = Color(0.025, 0.055, 0.10, 0.68)
	pill_style.border_color = Color(0.32, 0.84, 1.0, 0.42)
	pill_style.border_width_top = 1
	pill_style.border_width_left = 1
	pill_style.border_width_right = 1
	pill_style.border_width_bottom = 1
	pill_style.set_corner_radius_all(10)
	pill_style.content_margin_left = 14
	pill_style.content_margin_right = 14
	pill_style.content_margin_top = 5
	pill_style.content_margin_bottom = 5



	for p in [$HUD/TopLeft, $HUD/TopCenter, $HUD/TopRight]:
		if p is PanelContainer:
			(p as PanelContainer).add_theme_stylebox_override("panel", pill_style)

	var modal_style: StyleBoxFlat = StyleBoxFlat.new()
	modal_style.bg_color = Color(0.04, 0.07, 0.12, 0.90)
	modal_style.border_color = Color(0.26, 0.80, 1.0, 0.65)
	modal_style.border_width_top = 3
	modal_style.border_width_left = 1
	modal_style.border_width_right = 1
	modal_style.border_width_bottom = 1
	modal_style.set_corner_radius_all(14)
	modal_style.set_content_margin_all(24)
	# Procedural horizontal dark-slate gradient scrim (100% code, no static image)
	var scrim_grad: Gradient = Gradient.new()
	scrim_grad.colors = PackedColorArray([Color(0.02, 0.05, 0.10, 0.76), Color(0.02, 0.05, 0.10, 0.36), Color(0.02, 0.05, 0.10, 0.0)])
	scrim_grad.offsets = PackedFloat32Array([0.0, 0.38, 0.68])
	var scrim_tex: GradientTexture2D = GradientTexture2D.new()
	scrim_tex.gradient = scrim_grad
	scrim_tex.fill_from = Vector2(0.0, 0.5)
	scrim_tex.fill_to = Vector2(1.0, 0.5)
	scrim_tex.width = 256
	scrim_tex.height = 16
	menu_scrim.texture = scrim_tex

	var primary_btn: StyleBoxFlat = StyleBoxFlat.new()
	primary_btn.bg_color = Color(0.08, 0.64, 0.96, 0.96)
	primary_btn.border_color = Color(0.55, 0.92, 1.0, 0.90)
	primary_btn.set_border_width_all(1)
	primary_btn.set_corner_radius_all(8)
	primary_btn.set_content_margin_all(10)
	var primary_hover: StyleBoxFlat = primary_btn.duplicate() as StyleBoxFlat
	primary_hover.bg_color = Color(0.18, 0.74, 1.0, 1.0)

	var play_tex: Texture2D = load("res://assets/ui/btn_play_fade.png") as Texture2D
	var play_sb: StyleBoxTexture = StyleBoxTexture.new()
	play_sb.texture = play_tex
	play_sb.content_margin_left = 28
	play_sb.content_margin_right = 24
	var play_sb_hover: StyleBoxTexture = play_sb.duplicate() as StyleBoxTexture
	play_sb_hover.modulate_color = Color(1.12, 1.12, 1.12, 1.0)
	start_btn.add_theme_stylebox_override("normal", play_sb)
	start_btn.add_theme_stylebox_override("hover", play_sb_hover)
	start_btn.add_theme_stylebox_override("pressed", play_sb_hover)
	start_btn.add_theme_stylebox_override("focus", play_sb)
	start_btn.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	start_btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))

	var dark_tex: Texture2D = load("res://assets/ui/btn_dark_fade.png") as Texture2D
	var dark_sb: StyleBoxTexture = StyleBoxTexture.new()
	dark_sb.texture = dark_tex
	dark_sb.content_margin_left = 24
	dark_sb.content_margin_right = 24
	var dark_sb_hover: StyleBoxTexture = dark_sb.duplicate() as StyleBoxTexture
	dark_sb_hover.modulate_color = Color(1.25, 1.35, 1.55, 1.0)
	for mb in [multi_btn, settings_btn, quit_menu_btn]:
		mb.add_theme_stylebox_override("normal", dark_sb)
		mb.add_theme_stylebox_override("hover", dark_sb_hover)
		mb.add_theme_stylebox_override("pressed", dark_sb_hover)
		mb.add_theme_stylebox_override("focus", dark_sb)
		mb.add_theme_color_override("font_color", Color(0.94, 0.97, 1.0, 1.0))
		mb.add_theme_color_override("font_hover_color", Color(0.55, 0.88, 1.0, 1.0))

	var glass_btn: StyleBoxFlat = StyleBoxFlat.new()
	glass_btn.bg_color = Color(0.06, 0.10, 0.16, 0.68)
	glass_btn.border_color = Color(1.0, 1.0, 1.0, 0.28)
	glass_btn.set_border_width_all(1)
	glass_btn.set_corner_radius_all(8)
	glass_btn.set_content_margin_all(8)
	var glass_hover: StyleBoxFlat = glass_btn.duplicate() as StyleBoxFlat
	glass_hover.bg_color = Color(0.12, 0.18, 0.28, 0.82)
	($HUD/SettingsPanel/Panel as PanelContainer).add_theme_stylebox_override("panel", modal_style)
	($HUD/MultiplayerPanel/Panel as PanelContainer).add_theme_stylebox_override("panel", modal_style)
	($HUD/EndPanel/Panel as PanelContainer).add_theme_stylebox_override("panel", modal_style)

	var boost_style: StyleBoxFlat = StyleBoxFlat.new()
	boost_style.bg_color = Color(0.04, 0.16, 0.26, 0.80)
	boost_style.border_color = Color(0.28, 0.86, 1.0, 0.78)
	boost_style.border_width_left = 1
	boost_style.border_width_right = 1
	boost_style.border_width_top = 1
	boost_style.border_width_bottom = 3
	boost_style.set_corner_radius_all(12)
	var boost_pressed: StyleBoxFlat = boost_style.duplicate() as StyleBoxFlat
	boost_pressed.bg_color = Color(0.08, 0.42, 0.64, 0.94)

	var stunt_style: StyleBoxFlat = StyleBoxFlat.new()
	stunt_style.bg_color = Color(0.22, 0.11, 0.04, 0.80)
	stunt_style.border_color = Color(1.0, 0.66, 0.24, 0.78)
	stunt_style.border_width_left = 1
	stunt_style.border_width_right = 1
	stunt_style.border_width_top = 1
	stunt_style.border_width_bottom = 3
	stunt_style.set_corner_radius_all(12)
	var stunt_pressed: StyleBoxFlat = stunt_style.duplicate() as StyleBoxFlat
	stunt_pressed.bg_color = Color(0.56, 0.26, 0.06, 0.94)

	boost_btn.add_theme_stylebox_override("normal", boost_style)
	boost_btn.add_theme_stylebox_override("hover", boost_pressed)
	boost_btn.add_theme_stylebox_override("pressed", boost_pressed)
	boost_btn.add_theme_stylebox_override("focus", boost_style)
	boost_btn.add_theme_color_override("font_color", Color(0.86, 0.97, 1.0, 1.0))

	stunt_btn.add_theme_stylebox_override("normal", stunt_style)
	stunt_btn.add_theme_stylebox_override("hover", stunt_pressed)
	stunt_btn.add_theme_stylebox_override("pressed", stunt_pressed)
	stunt_btn.add_theme_stylebox_override("focus", stunt_style)
	stunt_btn.add_theme_color_override("font_color", Color(1.0, 0.93, 0.82, 1.0))

	var input_sb: StyleBoxFlat = StyleBoxFlat.new()
	input_sb.bg_color = Color(0.02, 0.045, 0.085, 0.82)
	input_sb.border_color = Color(0.28, 0.76, 1.0, 0.36)
	input_sb.set_border_width_all(1)
	input_sb.set_corner_radius_all(8)
	input_sb.content_margin_left = 12
	input_sb.content_margin_right = 12
	input_sb.content_margin_top = 6
	input_sb.content_margin_bottom = 6
	for inp in [mp_name_input, mp_room_input]:
		inp.add_theme_stylebox_override("normal", input_sb)
		inp.add_theme_stylebox_override("focus", input_sb)
		inp.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0, 1.0))
		inp.add_theme_color_override("font_placeholder_color", Color(0.56, 0.68, 0.80, 0.78))

	var disabled_btn: StyleBoxFlat = StyleBoxFlat.new()
	disabled_btn.bg_color = Color(0.08, 0.12, 0.18, 0.55)
	disabled_btn.border_color = Color(1.0, 1.0, 1.0, 0.12)
	disabled_btn.set_border_width_all(1)
	disabled_btn.set_corner_radius_all(8)
	disabled_btn.set_content_margin_all(10)

	for b in [gear_btn, quality_btn, cam_shake_btn, restart_btn, main_menu_btn, end_menu_btn, close_settings_btn, mp_create_btn, mp_join_btn, mp_leave_btn]:
		b.add_theme_stylebox_override("normal", glass_btn)
		b.add_theme_stylebox_override("hover", glass_hover)
		b.add_theme_stylebox_override("pressed", glass_hover)
		b.add_theme_stylebox_override("focus", glass_btn)
		b.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0, 1.0))

	for pb in [resume_btn, retry_btn, mp_start_btn]:
		pb.add_theme_stylebox_override("normal", primary_btn)
		pb.add_theme_stylebox_override("hover", primary_hover)
		pb.add_theme_stylebox_override("pressed", primary_hover)
		pb.add_theme_stylebox_override("disabled", disabled_btn)
		pb.add_theme_color_override("font_color", Color(0.04, 0.08, 0.13, 1.0))
		pb.add_theme_color_override("font_disabled_color", Color(0.62, 0.72, 0.82, 0.55))

	var pb_bg: StyleBoxFlat = StyleBoxFlat.new()
	pb_bg.bg_color = Color(0.06, 0.10, 0.16, 0.86)
	pb_bg.set_corner_radius_all(5)
	var pb_fill: StyleBoxFlat = StyleBoxFlat.new()
	pb_fill.bg_color = Color(0.24, 0.84, 1.0, 1.0)
	pb_fill.set_corner_radius_all(5)
	var boost_fill: StyleBoxFlat = StyleBoxFlat.new()
	boost_fill.bg_color = Color(0.32, 0.88, 1.0, 1.0)
	boost_fill.set_corner_radius_all(5)
	progress_bar.add_theme_stylebox_override("background", pb_bg)
	progress_bar.add_theme_stylebox_override("fill", pb_fill)
	boost_bar.add_theme_stylebox_override("background", pb_bg)
	boost_bar.add_theme_stylebox_override("fill", boost_fill)

# Shared wave height matching shaders/ocean.gdshader!
func get_curve_x(z_cam: float) -> float:
	var z_ahead: float = minf(0.0, z_cam)
	return track_curve * z_ahead * z_ahead * 0.00145

func get_curve_yaw(z_cam: float) -> float:
	var z_ahead: float = minf(0.0, z_cam)
	return clampf(-track_curve * z_ahead * 0.0029, -0.45, 0.45)

func get_wave_height(x: float, z_world: float, t: float) -> float:
	var p1: float = (x * 0.125 + z_world * 0.088) + t * 2.15
	var p2: float = (-x * 0.082 + z_world * 0.155) + t * 2.85
	var p3: float = (x * 0.235 - z_world * 0.195) + t * 3.45
	var p4: float = (x * 0.045 + z_world * 0.310) - t * 4.00
	var g1: float = (sin(p1) + 0.24 * sin(2.0 * p1)) * 0.46
	var g2: float = (sin(p2) + 0.20 * sin(2.0 * p2)) * 0.26
	var g3: float = sin(p3) * 0.16
	var g4: float = sin(p4) * 0.12
	return (g1 + g2 + g3 + g4) * cur_wave_amp

func _build_rivals() -> void:
	var liveries: Array[Dictionary] = [
		{"boat": Color(0.86, 0.22, 0.20), "rider": Color(0.92, 0.30, 0.24)},
		{"boat": Color(0.18, 0.42, 0.78), "rider": Color(0.32, 0.56, 0.88)},
		{"boat": Color(0.92, 0.58, 0.16), "rider": Color(0.96, 0.68, 0.26)},
		{"boat": Color(0.18, 0.54, 0.30), "rider": Color(0.32, 0.66, 0.40)},
		{"boat": Color(0.88, 0.88, 0.90), "rider": Color(0.30, 0.34, 0.40)},
		{"boat": Color(0.24, 0.26, 0.30), "rider": Color(0.75, 0.28, 0.24)},
		{"boat": Color(0.74, 0.34, 0.14), "rider": Color(0.86, 0.48, 0.22)},
		{"boat": Color(0.16, 0.32, 0.46), "rider": Color(0.88, 0.88, 0.90)},
		{"boat": Color(0.56, 0.18, 0.26), "rider": Color(0.82, 0.72, 0.64)},
		{"boat": Color(0.18, 0.52, 0.54), "rider": Color(0.28, 0.66, 0.66)},
		{"boat": Color(0.46, 0.48, 0.22), "rider": Color(0.62, 0.64, 0.32)},
		{"boat": Color(0.82, 0.74, 0.56), "rider": Color(0.22, 0.24, 0.28)},
		{"boat": Color(0.38, 0.22, 0.48), "rider": Color(0.62, 0.42, 0.72)},
		{"boat": Color(0.68, 0.24, 0.22), "rider": Color(0.90, 0.82, 0.72)},
		{"boat": Color(0.22, 0.28, 0.34), "rider": Color(0.84, 0.64, 0.22)},
	]
	var bot_names: Array[String] = [
		"M. Tanaka", "R. Silva", "L. Vance", "K. Sato", "A. Novak",
		"D. Brooks", "S. Rossi", "T. Weber", "J. Mercer", "N. Chen",
		"E. Lind", "C. Ortiz", "F. Moreau", "B. Hayes", "H. Park"
	]
	var archetypes: Array[String] = ["aggressor", "apex", "consistent"]
	for i in range(15):
		var liv: Dictionary = liveries[i % liveries.size()]
		var r: PlayerBoat = PlayerBoat.new()
		r.setup_livery(liv["boat"] as Color, liv["rider"] as Color, false)
		add_child(r)
		var start_x: float = clampf((float(i % 4) - 1.5) * 4.8 + randf_range(-1.2, 1.2), -13.0, 13.0)
		var start_d: float = 6.0 + float(i) * 4.8
		rivals.append({
			"node": r,
			"name": bot_names[i % bot_names.size()],
			"archetype": archetypes[i % archetypes.size()],
			"x": start_x,
			"target_x": start_x,
			"dist": start_d,
			"base_spd": randf_range(31.5, 42.5),
			"ai_timer": randf_range(0.5, 1.6),
			"burst_timer": 0.0,
			"air_y": 0.0,
			"air_vy": 0.0,
			"ramp_cd": 0.0,
			"avoid_x": 0.0,
			"smooth_steer": 0.0,
			"smooth_y": 0.0,
			"smooth_pitch": 0.0,
			"smooth_yaw": 0.0,
			"smooth_roll": 0.0,
		})

func _build_custom_map() -> void:
	for i in range(18):
		var z_pos: float = -float(i) * 22.0 + 16.0
		for s in [-1.0, 1.0]:
			var side: float = float(s)
			var prop: Node3D
			if (i == 4 and side > 0.0) or (i == 11 and side < 0.0):
				prop = map_builder.build_marina_pier(side)
				prop.position = Vector3(side * 24.8, 0.0, z_pos)
			else:
				prop = map_builder.build_cliff_cluster(side, i % 3 == 0)
				prop.position = Vector3(side * 31.0, 0.0, z_pos)
			prop.set_meta("base_x", prop.position.x)
			add_child(prop)
			cliff_props.append(prop)

	for ai in range(3):
		var arch: Node3D = map_builder.build_sea_arch()
		arch.position = Vector3(0.0, 0.0, -90.0 - float(ai) * 145.0)
		add_child(arch)
		sea_arches.append(arch)

func _build_gate_buoys() -> void:
	for i in range(14):
		var pair: Node3D = map_builder.build_gate_buoy_pair()
		pair.position.z = -float(i) * 26.0 - 12.0
		add_child(pair)
		gate_buoys.append(pair)

func _build_seagulls() -> void:
	for fi in range(3):
		var flock: Node3D = map_builder.build_seagull_flock()
		flock.position = Vector3(0.0, 0.0, -90.0 - float(fi) * 145.0)
		add_child(flock)
		seagull_flocks.append(flock)

func _set_race_hud_visible(show_hud: bool) -> void:
	$HUD/TopLeft.visible = show_hud
	$HUD/TopCenter.visible = show_hud
	$HUD/TopRight.visible = show_hud
	joystick.visible = show_hud
	boost_bar.visible = show_hud
	boost_btn.visible = show_hud
	stunt_btn.visible = show_hud
	ingame_btns.visible = show_hud

func _ordinal(n: int) -> String:
	if n == 1: return "1ST"
	if n == 2: return "2ND"
	if n == 3: return "3RD"
	return "%dTH" % n

func start_game() -> void:
	Engine.time_scale = 1.0
	_clear_entities()
	is_paused = false
	state = "countdown"
	countdown_t = 0.0
	last_cd_step = -1
	slowmo_timer = 0.0
	player_x = 0.0
	player_y = 0.0
	vel_x = 0.0
	vel_y = 0.0
	steer_input = 0.0
	joy_steer = 0.0
	speed = 34.0
	scroll_z = 0.0
	distance = 0.0
	race_time = 0.0
	stunt_count = 0
	boost_meter = 60.0
	boost_active = false
	is_drafting = false
	hit_invuln = 0.0
	shake_amt = 0.0
	hull_slap_cd = 0.0
	near_miss_cd = 0.0
	track_curve = 0.0
	cur_wave_amp = 0.68
	cur_stadium_glow = 0.18
	turn_hint_cd = 0.0
	peak_air_y = 0.0
	cam_roll = 0.0
	airborne = false
	stunt_spinning = false
	stunt_angle = 0.0
	stunt_flips_this_air = 0
	finish_arch.visible = false
	boat.visible = true
	_set_race_hud_visible(true)
	next_spawn_z = -56.0

	for i in range(rivals.size()):
		var sx: float = clampf((float(i % 4) - 1.5) * 4.8 + randf_range(-1.0, 1.0), -13.0, 13.0)
		rivals[i]["x"] = sx
		rivals[i]["target_x"] = sx
		rivals[i]["dist"] = 6.0 + float(i) * 4.8
		rivals[i]["burst_timer"] = 0.0
		rivals[i]["air_y"] = 0.0
		rivals[i]["air_vy"] = 0.0
		rivals[i]["ramp_cd"] = 0.0
		(rivals[i]["node"] as Node3D).visible = true

	for _k in range(7):
		_spawn_row(next_spawn_z)
		next_spawn_z -= 34.0

	start_panel.visible = false
	settings_panel.visible = false
	end_panel.visible = false
	if bgm_audio.stream:
		bgm_audio.volume_db = -40.0
		bgm_audio.play()
	if sfx_engine_start.stream:
		sfx_engine_start.play()
	if sfx_countdown.stream:
		sfx_countdown.play()
	_show_status("3", 1.2)
	_update_hud()

func _finish_race() -> void:
	if mp_mode and net.connected:
		net.send_finish(race_time)
	state = "win"
	boost_active = false
	is_drafting = false
	victory_t = 0.0
	slowmo_timer = 0.45
	Engine.time_scale = 0.35
	sfx_finish.play()
	var rank_bonus: int = maxi(0, (17 - race_rank) * 120)
	var total: int = int(round(distance + float(stunt_count * 180) + float(rank_bonus)))
	if total > best_score:
		best_score = total
		_save_settings_and_best()
		best_label.text = "BEST %d" % best_score
	menu_best_label.text = "BEST SCORE  •  %d" % best_score

	var standings: Array[Dictionary] = [{"name": "YOU", "dist": distance, "is_you": true}]
	for r in rivals:
		standings.append({"name": r["name"], "dist": r["dist"], "is_you": false})
	standings.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["dist"]) > float(b["dist"]))

	var lines: Array[String] = []
	lines.append("Time: %.1fs   |   Flips: %d   |   Score: %d" % [race_time, stunt_count, total])
	lines.append("")
	for k in range(mini(5, standings.size())):
		var st: Dictionary = standings[k]
		var est_gap: float = (float(standings[0]["dist"]) - float(st["dist"])) / 18.0
		var time_str: String = "%.1fs" % (race_time + est_gap) if not bool(st["is_you"]) else "%.1fs" % race_time
		var tag: String = "  ◀" if bool(st["is_you"]) else ""
		lines.append("%d.  %-12s   %s%s" % [k + 1, str(st["name"]), time_str, tag])

	_clear_entities()
	finish_arch.visible = false
	for r in rivals:
		(r["node"] as Node3D).visible = false
	_set_race_hud_visible(false)
	boat.visible = true

	end_title.text = "%s PLACE  •  FINISH" % _ordinal(race_rank)
	end_stats.text = "\n".join(lines)
	end_panel.visible = true

func _clear_entities() -> void:
	for e in entities:
		(e["node"] as Node3D).queue_free()
	entities.clear()

func _spawn_row(z: float) -> void:
	var open_x: float = randf_range(-8.0, 8.0)
	var pat: float = randf()

	if pat < 0.38:
		_spawn_ramp(open_x, z)
		var haz_x: float = -open_x * 0.85 if absf(open_x) > 3.5 else (8.5 if randf() < 0.5 else -8.5)
		_spawn_mine_or_rock(haz_x, z - 2.0)
	elif pat < 0.68:
		_spawn_boost_pad(open_x, z)
		var other_x: float = clampf(open_x + (9.0 if open_x < 0.0 else -9.0), -13.0, 13.0)
		_spawn_mine_or_rock(other_x, z)
	else:
		for hx in [-8.6, 0.0, 8.6]:
			if absf(float(hx) - open_x) > 4.6:
				_spawn_mine_or_rock(float(hx) + randf_range(-1.1, 1.1), z + randf_range(-3.0, 3.0))

func _spawn_ramp(x: float, z: float) -> void:
	var g: Node3D = Node3D.new()
	var base: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(4.6, 0.8, 6.2)
	base.mesh = bm
	base.position = Vector3(0, 0.1, 0)
	base.material_override = steel_mat
	g.add_child(base)

	var deck: MeshInstance3D = MeshInstance3D.new()
	var dm: BoxMesh = BoxMesh.new()
	dm.size = Vector3(4.5, 0.28, 6.8)
	deck.mesh = dm
	deck.rotation_degrees = Vector3(17.5, 0, 0)
	deck.position = Vector3(0, 0.95, 0)
	deck.material_override = ramp_deck_mat
	g.add_child(deck)

	for sx in [-2.3, 2.3]:
		var rail: MeshInstance3D = MeshInstance3D.new()
		var rm: BoxMesh = BoxMesh.new()
		rm.size = Vector3(0.22, 0.26, 7.0)
		rail.mesh = rm
		rail.rotation_degrees = Vector3(17.5, 0, 0)
		rail.position = Vector3(float(sx), 1.12, 0)
		rail.material_override = white_trim_mat
		g.add_child(rail)

	g.position = Vector3(x, 0.0, z)
	add_child(g)
	entities.append({"node": g, "type": "ramp", "x": x, "z": z, "radius": 2.9, "y": 0.0, "near_missed": false})

func _spawn_boost_pad(x: float, z: float) -> void:
	var g: Node3D = Node3D.new()
	var pad: MeshInstance3D = MeshInstance3D.new()
	var pm: BoxMesh = BoxMesh.new()
	pm.size = Vector3(3.8, 0.12, 6.5)
	pad.mesh = pm
	pad.material_override = pad_mat
	g.add_child(pad)

	for i in range(3):
		var chev: MeshInstance3D = MeshInstance3D.new()
		var cm: BoxMesh = BoxMesh.new()
		cm.size = Vector3(2.4, 0.18, 0.45)
		chev.mesh = cm
		chev.position = Vector3(0, 0.08, -2.0 + float(i) * 2.0)
		chev.material_override = amber_beacon_mat
		g.add_child(chev)

	g.position = Vector3(x, 0.28, z)
	add_child(g)
	entities.append({"node": g, "type": "boost_pad", "x": x, "z": z, "radius": 2.6, "y": 0.0, "near_missed": false})

func _spawn_mine_or_rock(x: float, z: float) -> void:
	var g: Node3D = Node3D.new()
	if randf() < 0.55:
		var main_r: MeshInstance3D = MeshInstance3D.new()
		var sm: CylinderMesh = CylinderMesh.new()
		sm.top_radius = 0.75
		sm.bottom_radius = 1.95
		sm.height = 3.2
		sm.radial_segments = 7
		main_r.mesh = sm
		main_r.position.y = 0.9
		main_r.rotation.y = randf_range(0, TAU)
		main_r.material_override = rock_dark_mat
		g.add_child(main_r)

		var sub_r: MeshInstance3D = MeshInstance3D.new()
		var sm2: CylinderMesh = CylinderMesh.new()
		sm2.top_radius = 0.45
		sm2.bottom_radius = 1.2
		sm2.height = 2.0
		sm2.radial_segments = 6
		sub_r.mesh = sm2
		sub_r.position = Vector3(1.1, 0.4, 0.5)
		sub_r.material_override = rock_mid_mat
		g.add_child(sub_r)
	else:
		var body: MeshInstance3D = MeshInstance3D.new()
		var sp: SphereMesh = SphereMesh.new()
		sp.radius = 1.35
		body.mesh = sp
		body.position.y = 0.75
		body.material_override = mine_mat
		g.add_child(body)

		var stem: MeshInstance3D = MeshInstance3D.new()
		var stm: CylinderMesh = CylinderMesh.new()
		stm.top_radius = 0.14
		stm.bottom_radius = 0.20
		stm.height = 0.65
		stem.mesh = stm
		stem.position.y = 1.95
		stem.material_override = steel_mat
		g.add_child(stem)

		var beacon: MeshInstance3D = MeshInstance3D.new()
		var bp: SphereMesh = SphereMesh.new()
		bp.radius = 0.34
		beacon.mesh = bp
		beacon.position.y = 2.38
		beacon.material_override = amber_beacon_mat
		g.add_child(beacon)

	g.position = Vector3(x, 0.0, z)
	add_child(g)
	entities.append({"node": g, "type": "hazard", "x": x, "z": z, "radius": 2.05, "y": 0.0, "near_missed": false})

func _on_joystick_changed(val: Vector2) -> void:
	joy_steer = clampf(val.x * joy_sensitivity, -1.0, 1.0)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_SHIFT]:
			if state == "play":
				_trigger_boost()
			elif not settings_panel.visible:
				start_game()
		elif event.keycode in [KEY_W, KEY_UP]:
			if state == "play" and not is_paused:
				_trigger_stunt_or_jump()
		elif event.keycode == KEY_ESCAPE:
			if state in ["play", "countdown"]:
				if is_paused:
					_on_resume_pressed()
				else:
					_open_pause_settings("PAUSED")

func _trigger_boost() -> void:
	if state == "play" and boost_meter >= 18.0:
		if not boost_active:
			sfx_boost.play()
		boost_active = true
		_show_status("BOOST", 0.8)

func _trigger_stunt_or_jump() -> void:
	if state != "play":
		return
	if airborne and not stunt_spinning:
		stunt_spinning = true
		stunt_angle = 0.0
		_show_status("BACKFLIP", 0.8)
	elif not airborne:
		vel_y = 17.5
		airborne = true
		peak_air_y = player_y
		sfx_jump.play()

func _show_status(msg: String, duration: float) -> void:
	status_label.text = msg
	status_timer = duration

func _process(delta: float) -> void:
	# Handle finish slow-mo hitstop smoothly in real time
	if slowmo_timer > 0.0:
		var real_dt: float = delta / maxf(0.1, Engine.time_scale)
		slowmo_timer -= real_dt
		if slowmo_timer <= 0.0:
			Engine.time_scale = 1.0

	var dt: float = minf(delta, 0.05)
	if net != null:
		net.poll(dt)

	if is_paused:
		return

	sim_t += dt

	if status_timer > 0.0:
		status_timer -= dt
		if status_timer <= 0.0:
			status_label.text = ""
	if hull_slap_cd > 0.0:
		hull_slap_cd -= dt
	if near_miss_cd > 0.0:
		near_miss_cd -= dt

	# Analog joystick + keyboard steering
	var kb_steer: float = 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		kb_steer -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		kb_steer += 1.0
	steer_input = clampf(kb_steer + joy_steer, -1.0, 1.0)

	var active_speed: float = 12.0
	if state == "play":
		if boost_active:
			boost_meter -= dt * 26.0
			if boost_meter <= 0.0:
				boost_meter = 0.0
				boost_active = false
		else:
			boost_meter = minf(100.0, boost_meter + dt * 3.8)
		if is_drafting:
			boost_meter = minf(100.0, boost_meter + dt * 7.0)

		if hit_invuln > 0.0:
			hit_invuln -= dt

		var target_spd: float = minf(58.0, 34.0 + distance * 0.008)
		if boost_active:
			target_spd *= 1.46
		elif is_drafting:
			target_spd *= 1.15
		speed = lerpf(speed, target_spd, minf(1.0, dt * 4.5))
		active_speed = speed
	elif state == "countdown":
		active_speed = 2.0
	elif state == "win":
		active_speed = 11.0

	scroll_z += active_speed * dt

	if ocean_mat:
		ocean_mat.set_shader_parameter("scroll_z", scroll_z)
		ocean_mat.set_shader_parameter("wave_time", sim_t)
		ocean_mat.set_shader_parameter("wave_amp", cur_wave_amp)
		ocean_mat.set_shader_parameter("track_curve", track_curve)
		var p_target: float = 0.85 if state == "countdown" else (0.95 if (state == "play" and FINISH_DIST - distance < 260.0) else 0.34)
		cur_portal_glow = lerpf(cur_portal_glow, p_target, minf(1.0, dt * 1.6))
		ocean_mat.set_shader_parameter("stadium_glow", cur_stadium_glow)
		ocean_mat.set_shader_parameter("portal_glow", cur_portal_glow)
		ocean_mat.set_shader_parameter("boat_x", boat.position.x)
		ocean_mat.set_shader_parameter("boat_y", maxf(0.0, player_y - get_wave_height(boat.position.x, -scroll_z, sim_t)))
		ocean_mat.set_shader_parameter("boost_amount", 1.0 if boost_active else (0.45 if is_drafting else 0.0))

	# Dynamic layered audio mix
	if boat_audio.playing:
		if state == "win" or state == "menu":
			boat_audio.volume_db = lerpf(boat_audio.volume_db, _vol_db(-20.0, sfx_volume), minf(1.0, dt * 2.5))
			boat_audio.pitch_scale = lerpf(boat_audio.pitch_scale, 0.88, minf(1.0, dt * 2.5))
		elif state == "countdown":
			boat_audio.volume_db = lerpf(boat_audio.volume_db, _vol_db(-18.0, sfx_volume), minf(1.0, dt * 3.0))
			boat_audio.pitch_scale = 0.88
		elif airborne:
			boat_audio.volume_db = lerpf(boat_audio.volume_db, _vol_db(-26.0, sfx_volume), minf(1.0, dt * 8.0))
		else:
			var sr: float = clampf(active_speed / 60.0, 0.0, 1.0)
			boat_audio.volume_db = _vol_db(lerpf(-18.0, -4.5, sr), sfx_volume)
			boat_audio.pitch_scale = lerpf(0.92, 1.20 if boost_active else 1.10, sr)

	if state == "play":
		if not engine_audio.playing and engine_audio.stream:
			engine_audio.play()
		var esr: float = clampf((active_speed - 18.0) / 48.0, 0.0, 1.0)
		var target_pitch: float = lerpf(0.76, 1.38, esr) + (0.24 if boost_active else 0.0) + (0.14 if airborne else 0.0)
		var target_vol: float = lerpf(-16.0, -6.5, esr) + (2.5 if boost_active else 0.0)
		engine_audio.pitch_scale = lerpf(engine_audio.pitch_scale, target_pitch, minf(1.0, dt * 6.5))
		engine_audio.volume_db = lerpf(engine_audio.volume_db, _vol_db(target_vol, sfx_volume), minf(1.0, dt * 6.0))
	elif state == "win" or state == "menu":
		if engine_audio.playing:
			engine_audio.volume_db = lerpf(engine_audio.volume_db, _vol_db(-30.0, sfx_volume), minf(1.0, dt * 2.5))
			engine_audio.pitch_scale = lerpf(engine_audio.pitch_scale, 0.68, minf(1.0, dt * 2.5))

	if air_whoosh_audio.playing:
		var w_target: float = -36.0
		if state == "play":
			if airborne:
				w_target = -8.5
			elif boost_active:
				w_target = -12.0
			elif is_drafting:
				w_target = -16.0
			else:
				w_target = lerpf(-32.0, -21.0, clampf(active_speed / 65.0, 0.0, 1.0))
		air_whoosh_audio.volume_db = lerpf(air_whoosh_audio.volume_db, _vol_db(w_target, sfx_volume), minf(1.0, dt * 5.0))
		air_whoosh_audio.pitch_scale = lerpf(air_whoosh_audio.pitch_scale, 1.25 if airborne else (1.15 if boost_active else 0.92), minf(1.0, dt * 4.0))

	# Music: main-menu theme <-> race theme crossfade
	var menu_t: float = -60.0
	var race_t: float = -60.0
	if state == "menu":
		menu_t = -11.0
	elif state == "countdown":
		race_t = -16.0
	elif state == "play":
		race_t = -11.5
	elif state == "win":
		race_t = -19.0
	if state == "menu" and menu_bgm_audio.stream and not menu_bgm_audio.playing:
		menu_bgm_audio.play()
	if menu_bgm_audio.playing:
		menu_bgm_audio.volume_db = lerpf(menu_bgm_audio.volume_db, _vol_db(menu_t, bgm_volume), minf(1.0, dt * (1.1 if state == "menu" else 4.0)))
		if state != "menu" and menu_bgm_audio.volume_db < -50.0:
			menu_bgm_audio.stop()
	if bgm_audio.playing:
		bgm_audio.volume_db = lerpf(bgm_audio.volume_db, _vol_db(race_t, bgm_volume), minf(1.0, dt * 2.5))
		if state == "menu" and bgm_audio.volume_db < -50.0:
			bgm_audio.stop()

	# Steady straight track during gameplay (no dizzying swaying walls or forced drift!)
	var target_curve: float = 0.0
	if state == "menu":
		target_curve = sin(sim_t * 0.14) * 0.18
	track_curve = lerpf(track_curve, target_curve, minf(1.0, dt * 2.5))

	# Scenery scrolling + curving around the stadium track
	for grp in cliff_props:
		grp.position.z += active_speed * dt
		if grp.position.z > 34.0:
			grp.position.z -= 396.0
		var bx: float = float(grp.get_meta("base_x", grp.position.x))
		grp.position.x = bx + get_curve_x(grp.position.z)
		grp.rotation.y = get_curve_yaw(grp.position.z)

	for arch in sea_arches:
		arch.position.z += active_speed * dt
		if arch.position.z > 36.0:
			arch.position.z -= 435.0
		arch.position.x = get_curve_x(arch.position.z)
		arch.rotation.y = get_curve_yaw(arch.position.z)

	for pair in gate_buoys:
		pair.position.z += active_speed * dt
		if pair.position.z > 24.0:
			pair.position.z -= 364.0
		pair.position.x = get_curve_x(pair.position.z)
		var zw: float = pair.position.z - scroll_z
		pair.position.y = get_wave_height(0.0, zw, sim_t) * 0.55

	# Animated seagulls circling above sea arches
	for fi in range(seagull_flocks.size()):
		var flock: Node3D = seagull_flocks[fi]
		flock.position.z += active_speed * dt
		if flock.position.z > 40.0:
			flock.position.z -= 435.0
		flock.position.x = sin(sim_t * 0.35 + float(fi) * 2.1) * 18.0
		var b_idx: int = 0
		for child in flock.get_children():
			if child is Node3D:
				var bird: Node3D = child as Node3D
				var flap: float = sin(sim_t * 7.5 + float(b_idx) * 1.4 + float(fi)) * 0.35
				if bird.get_child_count() >= 2:
					(bird.get_child(0) as Node3D).rotation.z = flap
					(bird.get_child(1) as Node3D).rotation.z = -flap
				b_idx += 1

	# State updates
	if state == "countdown":
		countdown_t += dt
		var step: int = int(floor(countdown_t))
		if step != last_cd_step:
			last_cd_step = step
			if step == 0: _show_status("3", 1.0)
			elif step == 1: _show_status("2", 1.0)
			elif step == 2: _show_status("1", 1.0)
			elif step >= 3:
				state = "play"
				_show_status("GO!", 0.9)
				if engine_audio.stream and not engine_audio.playing:
					engine_audio.play()
		var wy_cd: float = get_wave_height(0.0, -scroll_z, sim_t)
		boat.position = Vector3(0.0, wy_cd, 0.0)
		boat.rotation = Vector3(0.02 * sin(sim_t * 3.0), 0.0, 0.02 * cos(sim_t * 2.5))
		boat.update_visuals(0.0, false, false, 0.0, sim_t, dt, 0.0)
		_update_rivals(dt)
		if mp_mode and net.connected:
			mp_send_cd -= dt
			if mp_send_cd <= 0.0:
				mp_send_cd = 0.08
				net.send_state(distance, player_x, player_y, active_speed, boost_active, airborne)
		_update_hud()
		if fx_overlay:
			fx_overlay.update_fx(0.0, false, dt)
	elif state == "play":
		race_time += dt
		distance += active_speed * dt * 0.55

		_update_biome(dt)

		var drift_pull: float = -track_curve * (active_speed * 0.14) if not airborne else 0.0
		var target_vx: float = steer_input * (22.0 if boost_active else 18.0) + drift_pull
		vel_x = lerpf(vel_x, target_vx, minf(1.0, dt * 11.5))
		player_x = clampf(player_x + vel_x * dt, -TRACK_HALF_W, TRACK_HALF_W)

		var wave_y: float = get_wave_height(player_x, -scroll_z, sim_t)
		var height_above: float = maxf(0.0, player_y - wave_y)
		if airborne or vel_y > 0.0:
			vel_y -= 40.0 * dt
			player_y += vel_y * dt
			peak_air_y = maxf(peak_air_y, player_y - wave_y)
			if stunt_spinning:
				stunt_angle -= TAU * 1.65 * dt
				if stunt_angle <= -TAU:
					stunt_angle = 0.0
					stunt_spinning = false
					stunt_flips_this_air += 1
			if player_y <= wave_y:
				player_y = wave_y
				vel_y = 0.0
				airborne = false
				var big_jump: bool = peak_air_y > 1.8
				if big_jump:
					shake_amt = maxf(shake_amt, 0.36)
					boat.trigger_splash_burst()
					if sfx_splash.stream:
						sfx_splash.play()
					if fx_overlay and gfx_quality != "LOW":
						fx_overlay.trigger_splash_droplets(10 if gfx_quality == "MED" else 14)
				if stunt_flips_this_air > 0:
					stunt_count += stunt_flips_this_air
					boost_meter = minf(100.0, boost_meter + float(stunt_flips_this_air) * 35.0)
					sfx_stunt.play()
					_show_status("CLEAN FLIP! +%d%% BOOST" % (stunt_flips_this_air * 35), 1.15)
					stunt_flips_this_air = 0
				elif big_jump:
					boost_meter = minf(100.0, boost_meter + 15.0)
					_show_status("CLEAN LANDING +15%", 0.9)
				peak_air_y = 0.0
				stunt_spinning = false
				stunt_angle = 0.0
		else:
			player_y = lerpf(player_y, wave_y, minf(1.0, dt * 14.0))
			# Subtle hull slap audio & micro-shake on tall wave crests at high speed
			if wave_y > WAVE_AMP * 0.62 and active_speed > 38.0 and hull_slap_cd <= 0.0:
				hull_slap_cd = randf_range(0.55, 1.15)
				if sfx_hull_slap.stream:
					sfx_hull_slap.play()
				shake_amt = maxf(shake_amt, 0.12)

		# 4-point Gerstner hull buoyancy (bow, stern, port, starboard)
		var h_bow: float = get_wave_height(player_x, -scroll_z - 2.6, sim_t)
		var h_stern: float = get_wave_height(player_x, -scroll_z + 2.6, sim_t)
		var h_port: float = get_wave_height(player_x - 1.45, -scroll_z, sim_t)
		var h_stbd: float = get_wave_height(player_x + 1.45, -scroll_z, sim_t)
		var slope_pitch: float = clampf(atan2(h_bow - h_stern, 5.2) * 1.15, -0.28, 0.28)
		var wave_roll: float = clampf(atan2(h_port - h_stbd, 2.9) * 0.65, -0.18, 0.18)
		var accel_lift: float = 0.065 if boost_active else 0.02
		var target_pitch: float = clampf(vel_y * 0.020, -0.35, 0.45) if airborne else (slope_pitch + accel_lift)
		var target_roll: float = -vel_x * 0.032 + (0.0 if airborne else wave_roll)

		boat.position = Vector3(player_x, player_y, 0.0)
		boat.rotation = Vector3(
			lerpf(boat.rotation.x, target_pitch, minf(1.0, dt * 10.0)),
			-vel_x * 0.016,
			lerpf(boat.rotation.z, target_roll, minf(1.0, dt * 10.0))
		)
		boat.update_visuals(steer_input, boost_active, airborne, stunt_angle, sim_t, dt, height_above)
		boat.set_shield_visible(hit_invuln > 0.0, sim_t)

		next_spawn_z += active_speed * dt
		while next_spawn_z > -205.0:
			if FINISH_DIST - distance > 110.0:
				_spawn_row(next_spawn_z)
			next_spawn_z -= maxf(25.0, 34.0 - distance * 0.002)

		var m_to_finish: float = (FINISH_DIST - distance) / 0.55
		if m_to_finish < 240.0:
			finish_arch.visible = true
			finish_arch.position = Vector3(get_curve_x(-m_to_finish), 0, -m_to_finish)
			finish_arch.rotation.y = get_curve_yaw(-m_to_finish)
		if distance >= FINISH_DIST:
			_finish_race()

		_update_entities(active_speed, dt)
		_update_rivals(dt)
		_update_hud()
		if fx_overlay:
			var fx_spd: float = (1.0 if boost_active else clampf((active_speed - 44.0) / 28.0, 0.0, 0.55))
			if gfx_quality == "LOW":
				fx_spd *= 0.45
			fx_overlay.update_fx(fx_spd, is_drafting, dt)
	elif state == "win":
		victory_t += dt
		var wx: float = sin(victory_t * 0.45) * 1.4
		var wy: float = get_wave_height(wx, -scroll_z, sim_t)
		boat.position = Vector3(wx, wy, 0.0)
		boat.rotation = Vector3(0.03 * sin(victory_t * 2.2), 0.0, -cos(victory_t * 0.45) * 0.12)
		boat.update_visuals(cos(victory_t * 0.45) * 0.3, false, false, 0.0, sim_t, dt, 0.0)
		var ang: float = -0.65 + sin(victory_t * 0.35) * 0.55
		camera.fov = lerpf(camera.fov, 52.0, minf(1.0, dt * 3.0))
		camera.position = Vector3(wx + sin(ang) * 9.5, 3.6 + sin(victory_t * 0.5) * 0.25, cos(ang) * 9.5)
		camera.look_at(Vector3(wx, 0.9, -0.8), Vector3.UP)
		if fx_overlay:
			fx_overlay.update_fx(0.0, false, dt)
		return
	else:
		# Live AAA showcase menu camera: hydroplane framed on right third, left clear for typography
		var mx: float = 2.6 + sin(sim_t * 0.52) * 1.15
		var wy: float = get_wave_height(mx, -scroll_z, sim_t)
		boat.position = Vector3(mx, wy, 0.0)
		boat.rotation = Vector3(0.04 + 0.025 * sin(sim_t * 2.6), -0.18 + sin(sim_t * 0.4) * 0.06, -cos(sim_t * 0.52) * 0.14)
		boat.update_visuals(cos(sim_t * 0.52) * 0.5, false, false, 0.0, sim_t, dt, 0.0)
		_update_rivals(dt)
		var sway: float = sin(sim_t * 0.26) * 1.2
		camera.fov = lerpf(camera.fov, 52.0, minf(1.0, dt * 2.5))
		camera.position = Vector3(-4.6 + sway * 0.6, 3.25 + sin(sim_t * 0.45) * 0.25, 9.6 + sin(sim_t * 0.22) * 0.8)
		camera.look_at(Vector3(0.6, 2.15, -5.5), Vector3.UP)
		if fx_overlay:
			fx_overlay.update_fx(0.0, false, dt)
		return

	# Comfort-steady chase camera: zero turn roll, level horizon, straight forward look
	var target_fov: float = 65.0 if boost_active else 60.0
	camera.fov = lerpf(camera.fov, target_fov, minf(1.0, dt * 4.0))
	var cam_back: float = 10.6 if boost_active else 9.6
	shake_amt = maxf(0.0, shake_amt - dt * 2.8)
	var active_shake: float = shake_amt if cam_shake_enabled else 0.0
	var sx: float = (randf() - 0.5) * active_shake
	var sy: float = (randf() - 0.5) * active_shake
	var track_x: float = boat.position.x * 0.58
	camera.position.x = lerpf(camera.position.x, track_x, minf(1.0, dt * 6.0)) + sx
	camera.position.y = lerpf(camera.position.y, 4.8 + maxf(0.0, player_y) * 0.25, minf(1.0, dt * 5.0)) + sy
	camera.position.z = lerpf(camera.position.z, cam_back, minf(1.0, dt * 4.5))
	camera.look_at(Vector3(camera.position.x, 1.2 + maxf(0.0, player_y) * 0.18, -22.0), Vector3.UP)
	cam_roll = 0.0
	camera.rotation.z = 0.0

func _update_biome(dt: float) -> void:
	var deep_c: Color
	var mid_c: Color
	var crest_c: Color
	var hor_c: Color
	var top_c: Color
	var fog_c: Color
	var sun_c: Color
	var sun_d: Vector3
	var light_e: float

	zone_label.text = "ARENA HEAT"
	deep_c = Color(0.045, 0.145, 0.255)
	mid_c = Color(0.075, 0.285, 0.440)
	crest_c = Color(0.240, 0.540, 0.680)
	hor_c = Color(0.560, 0.740, 0.900)
	top_c = Color(0.140, 0.360, 0.680)
	fog_c = Color(0.460, 0.640, 0.800)
	sun_c = Color(1.0, 0.94, 0.82)
	sun_d = Vector3(0.32, 0.52, -0.79)
	light_e = 1.25
	cur_wave_amp = lerpf(cur_wave_amp, 0.72, minf(1.0, dt * 0.5))
	cur_stadium_glow = lerpf(cur_stadium_glow, 0.95, minf(1.0, dt * 0.6))

	var lerp_t: float = minf(1.0, dt * 0.9)
	if ocean_mat:
		_lerp_shader_color("deep_color", deep_c, lerp_t)
		_lerp_shader_color("mid_color", mid_c, lerp_t)
		_lerp_shader_color("crest_color", crest_c, lerp_t)
		_lerp_shader_color("sky_horizon", hor_c, lerp_t)
		_lerp_shader_color("sky_top", top_c, lerp_t)
		_lerp_shader_color("fog_color", fog_c, lerp_t)
		_lerp_shader_color("sun_color", sun_c, lerp_t)
		var cur_sd: Variant = ocean_mat.get_shader_parameter("sun_dir")
		if cur_sd is Vector3:
			ocean_mat.set_shader_parameter("sun_dir", (cur_sd as Vector3).lerp(sun_d, lerp_t))
	if sky_mat:
		sky_mat.sky_horizon_color = sky_mat.sky_horizon_color.lerp(hor_c, lerp_t)
		sky_mat.sky_top_color = sky_mat.sky_top_color.lerp(top_c, lerp_t)
	if env_res:
		env_res.fog_light_color = env_res.fog_light_color.lerp(fog_c, lerp_t)
	sun.light_color = sun.light_color.lerp(sun_c, lerp_t)
	sun.light_energy = lerpf(sun.light_energy, light_e, lerp_t)

func _lerp_shader_color(param: String, target: Color, t: float) -> void:
	var cur: Variant = ocean_mat.get_shader_parameter(param)
	if cur is Color:
		ocean_mat.set_shader_parameter(param, (cur as Color).lerp(target, t))
	else:
		ocean_mat.set_shader_parameter(param, target)

func _update_entities(active_speed: float, dt: float) -> void:
	for i in range(entities.size() - 1, -1, -1):
		var e: Dictionary = entities[i]
		e["z"] = float(e["z"]) + active_speed * dt
		var ez: float = float(e["z"])
		var ex: float = float(e["x"])
		var er: float = float(e["radius"])
		var node: Node3D = e["node"] as Node3D
		node.position.z = ez
		node.position.x = ex + get_curve_x(ez)

		var etype: String = str(e["type"])
		if etype == "ramp" or etype == "boost_pad" or etype == "hazard":
			node.position.y = get_wave_height(ex, ez - scroll_z, sim_t) * 0.45 + (0.25 if etype == "boost_pad" else 0.0)

		var dx: float = absf(player_x - ex)
		if absf(ez) < 2.9 and dx < er:
			if etype == "ramp":
				if player_y < 2.2:
					vel_y = 24.5
					airborne = true
					peak_air_y = 0.0
					sfx_jump.play()
					_show_status("AIRTIME! TAP FLIP", 1.1)
			elif etype == "boost_pad":
				boost_meter = minf(100.0, boost_meter + 24.0)
				boost_active = true
				speed = maxf(speed, 56.0)
				sfx_boost.play()
				_show_status("SPEED PAD", 0.9)
				node.queue_free()
				entities.remove_at(i)
				continue
			elif etype == "hazard":
				if not boost_active and hit_invuln <= 0.0 and player_y < 1.65:
					speed = maxf(20.0, speed * 0.56)
					vel_y = 9.5
					airborne = true
					peak_air_y = 0.0
					hit_invuln = 1.35
					shake_amt = 0.55
					boat.trigger_hit_recoil()
					sfx_hit.play()
					_show_status("IMPACT!", 0.9)
		elif etype == "hazard" and not bool(e["near_missed"]) and ez > 1.2 and ez < 4.5 and dx >= er and dx < er + 1.85 and near_miss_cd <= 0.0:
			e["near_missed"] = true
			near_miss_cd = 1.2
			boost_meter = minf(100.0, boost_meter + 10.0)
			sfx_pickup.play()
			_show_status("NEAR MISS +10%", 0.85)

		if ez > 24.0:
			node.queue_free()
			entities.remove_at(i)

func _update_rivals(dt: float) -> void:
	var ahead_count: int = 0
	var drafting_now: bool = false
	var nearest_dist: float = 999.0

	var diff_spd: float = 1.0
	var dodge_strength: float = 1.0
	var boost_chance: float = 0.008
	if ai_difficulty == "NORMAL":
		diff_spd = 0.91
		dodge_strength = 0.78
		boost_chance = 0.004
	elif ai_difficulty == "LEGEND":
		diff_spd = 1.13
		dodge_strength = 1.25
		boost_chance = 0.016
	else:
		diff_spd = 1.04
		dodge_strength = 1.05
		boost_chance = 0.010

	for i in range(rivals.size()):
		var r: Dictionary = rivals[i]
		if mp_mode and mp_remote_states.size() > 0:
			var matched_pid: int = -1
			for pid in mp_peer_slot.keys():
				if int(mp_peer_slot[pid]) == i:
					matched_pid = int(pid)
					break
			if matched_pid >= 0 and mp_remote_states.has(matched_pid):
				var rs: Dictionary = mp_remote_states[matched_pid]
				var rnode: Node3D = r["node"] as Node3D
				var target_dist: float = float(rs["d"])
				var target_x: float = float(rs["x"])
				var target_y: float = float(rs["y"])
				r["dist"] = lerpf(float(r["dist"]), target_dist, minf(1.0, dt * 8.0))
				r["x"] = lerpf(float(r["x"]), target_x, minf(1.0, dt * 8.0))
				var dz: float = (distance - float(r["dist"])) / 0.55
				rnode.visible = (dz > -240.0 and dz < 42.0)
				rnode.position = Vector3(float(r["x"]) + get_curve_x(dz), lerpf(rnode.position.y, target_y, minf(1.0, dt * 8.0)), dz)
				if float(r["dist"]) > distance:
					ahead_count += 1
				continue
		var arch: String = str(r["archetype"])
		var rx: float = float(r["x"])
		var r_dist: float = float(r["dist"])
		var rel_z: float = -(r_dist - distance) / 0.55

		var apex_x: float = clampf(track_curve * 5.6, -8.0, 8.0)
		r["ai_timer"] = float(r["ai_timer"]) - dt
		if float(r["ai_timer"]) <= 0.0:
			if arch == "apex":
				r["target_x"] = clampf(apex_x + randf_range(-2.6, 2.6), -9.4, 9.4)
				r["ai_timer"] = randf_range(1.8, 3.2)
			elif arch == "aggressor":
				r["target_x"] = clampf(apex_x + randf_range(-5.8, 5.8), -13.0, 13.0)
				r["ai_timer"] = randf_range(1.2, 2.4)
			else:
				r["target_x"] = randf_range(-8.2, 8.2)
				r["ai_timer"] = randf_range(1.6, 3.0)

		var desired_x: float = float(r["target_x"])
		var ramp_cd: float = maxf(0.0, float(r["ramp_cd"]) - dt)
		r["ramp_cd"] = ramp_cd
		var raw_avoid: float = 0.0

		if state == "play":
			var best_bonus_score: float = 999.0
			var bonus_x: float = desired_x
			var has_bonus: bool = false
			for e in entities:
				var ez: float = float(e["z"])
				var ex: float = float(e["x"])
				var ahead_m: float = rel_z - ez
				if ahead_m > -1.0 and ahead_m < 54.0:
					var etype: String = str(e["type"])
					var dx_e: float = rx - ex
					if etype == "hazard" and absf(dx_e) < 3.6:
						var side_dir: float = 1.0 if dx_e > 0.15 else (-1.0 if dx_e < -0.15 else (1.0 if i % 2 == 0 else -1.0))
						if rx > 7.8:
							side_dir = -1.0
						elif rx < -7.8:
							side_dir = 1.0
						var urgency: float = clampf(1.0 - ahead_m / 54.0, 0.25, 1.0)
						raw_avoid += side_dir * urgency * 6.2 * dodge_strength
					elif (etype == "boost_pad" or etype == "ramp") and ahead_m > 4.0 and ahead_m < 42.0 and absf(dx_e) < 6.8:
						if ahead_m < best_bonus_score and (arch != "consistent" or etype == "boost_pad"):
							best_bonus_score = ahead_m
							bonus_x = ex
							has_bonus = true
					if absf(ahead_m) < 2.6 and absf(dx_e) < 2.8:
						if etype == "boost_pad":
							r["burst_timer"] = maxf(float(r["burst_timer"]), 1.8)
						elif etype == "ramp" and ramp_cd <= 0.0 and float(r["air_y"]) < 0.8:
							r["air_vy"] = 19.5
							r["ramp_cd"] = 2.0
							r["burst_timer"] = maxf(float(r["burst_timer"]), 0.9)

			# Stable non-oscillating separation between nearby bots (deadzone + bot index tie-breaker!)
			var ai_drafting: bool = false
			for j in range(rivals.size()):
				if i == j:
					continue
				var other: Dictionary = rivals[j]
				var odz: float = rel_z - (-(float(other["dist"]) - distance) / 0.55)
				var odx: float = rx - float(other["x"])
				if absf(odz) < 7.0 and absf(odx) < 3.4:
					var sep_dir: float = 1.0 if odx > 0.25 else (-1.0 if odx < -0.25 else (1.0 if i > j else -1.0))
					raw_avoid += sep_dir * 2.8
				if odz > 4.0 and odz < 24.0 and absf(odx) < 2.8:
					ai_drafting = true

			if has_bonus and absf(raw_avoid) < 1.2:
				desired_x = bonus_x

			if float(r["burst_timer"]) <= 0.0 and randf() < boost_chance and (r_dist < distance + 35.0 or absf(track_curve) < 0.35):
				r["burst_timer"] = randf_range(1.2, 2.2)

			var r_burst: float = float(r["burst_timer"])
			if r_burst > 0.0:
				r["burst_timer"] = r_burst - dt

			var r_spd: float = float(r["base_spd"]) * diff_spd
			if r_burst > 0.0:
				r_spd *= 1.24
			elif ai_drafting:
				r_spd *= 1.11

			var gap: float = r_dist - distance
			if gap > 135.0:
				r_spd *= 0.87
			elif gap < -105.0:
				r_spd *= 1.18
			r["dist"] = r_dist + r_spd * dt * 0.55
			if float(r["dist"]) > distance:
				ahead_count += 1
		else:
			var rb: float = float(r["burst_timer"])
			if rb > 0.0:
				r["burst_timer"] = rb - dt

		# Low-pass filter avoidance offset so bots NEVER twitch or vibrate!
		var smooth_avoid: float = lerpf(float(r["avoid_x"]), clampf(raw_avoid, -6.5, 6.5), minf(1.0, dt * 3.2))
		r["avoid_x"] = smooth_avoid
		var final_target_x: float = clampf(desired_x + smooth_avoid, -13.6, 13.6)

		var steer_rate: float = 3.2 if arch == "aggressor" else (2.7 if arch == "apex" else 2.3)
		rx = lerpf(rx, final_target_x, minf(1.0, dt * steer_rate))
		r["x"] = rx

		var raw_steer: float = clampf((final_target_x - rx) * 0.22, -1.0, 1.0)
		var smooth_steer: float = lerpf(float(r["smooth_steer"]), raw_steer, minf(1.0, dt * 5.0))
		r["smooth_steer"] = smooth_steer

		var air_y: float = float(r["air_y"])
		var air_vy: float = float(r["air_vy"])
		if air_y > 0.0 or air_vy > 0.0:
			air_vy -= 38.0 * dt
			air_y += air_vy * dt
			if air_y <= 0.0:
				air_y = 0.0
				air_vy = 0.0
			r["air_y"] = air_y
			r["air_vy"] = air_vy

		rel_z = -(float(r["dist"]) - distance) / 0.55
		var rn: PlayerBoat = r["node"] as PlayerBoat
		rn.visible = rel_z > -155.0 and rel_z < 24.0
		if rn.visible:
			var wy_raw: float = get_wave_height(rx, rel_z - scroll_z, sim_t)
			var smooth_y: float = lerpf(float(r["smooth_y"]), wy_raw, minf(1.0, dt * 8.0))
			r["smooth_y"] = smooth_y
			rn.position = Vector3(rx + get_curve_x(rel_z), smooth_y + air_y, rel_z)

			var t_pitch: float = clampf(air_vy * 0.018, -0.22, 0.30) if air_y > 0.05 else 0.0
			var t_yaw: float = -smooth_steer * 0.14
			var t_roll: float = -smooth_steer * 0.24
			var sp: float = lerpf(float(r["smooth_pitch"]), t_pitch, minf(1.0, dt * 6.0))
			var sy: float = lerpf(float(r["smooth_yaw"]), t_yaw, minf(1.0, dt * 6.0))
			var sr: float = lerpf(float(r["smooth_roll"]), t_roll, minf(1.0, dt * 6.0))
			r["smooth_pitch"] = sp
			r["smooth_yaw"] = sy
			r["smooth_roll"] = sr
			rn.rotation = Vector3(sp, sy, sr)
			rn.update_visuals(smooth_steer, float(r["burst_timer"]) > 0.0, air_y > 0.25, 0.0, sim_t, dt, air_y)

			var d2: float = Vector2(rx - player_x, rel_z).length()
			nearest_dist = minf(nearest_dist, d2)

			if state == "play" and not airborne and rel_z < -5.0 and rel_z > -28.0 and absf(rx - player_x) < 3.4:
				drafting_now = true

	if state == "play" and drafting_now and not is_drafting:
		_show_status("DRAFTING!", 0.7)
	is_drafting = drafting_now if state == "play" else false

	if rival_audio.playing:
		var prox: float = clampf(1.0 - (nearest_dist - 4.0) / 38.0, 0.0, 1.0)
		var r_vol: float = lerpf(-42.0, -13.5, prox) if state == "play" else -44.0
		rival_audio.volume_db = lerpf(rival_audio.volume_db, _vol_db(r_vol, sfx_volume), minf(1.0, dt * 6.0))
		rival_audio.pitch_scale = lerpf(0.84, 1.18, prox)

	race_rank = ahead_count + 1

func _update_hud() -> void:
	pos_label.text = "POS %d / 16" % race_rank
	speed_label.text = "%d km/h" % int(round(speed * 2.2))
	dist_label.text = "%d m" % maxi(0, int(round(FINISH_DIST - distance)))
	progress_bar.value = clampf((distance / FINISH_DIST) * 100.0, 0.0, 100.0)
	var mins: int = int(race_time / 60.0)
	var secs: float = fmod(race_time, 60.0)
	time_label.text = "%02d:%04.1f" % [mins, secs]
	boost_bar.value = boost_meter
	boost_btn.disabled = boost_meter < 18.0 and not boost_active

func _apply_settings_to_ui_and_world() -> void:
	quality_btn.text = gfx_quality
	if cam_shake_btn:
		cam_shake_btn.text = "ON" if cam_shake_enabled else "OFF"
	sens_slider.value = joy_sensitivity
	sens_label.text = "Joystick Sensitivity: %.1fx" % joy_sensitivity
	sfx_slider.value = sfx_volume
	sfx_label.text = "SFX & Engine Volume: %d%%" % int(round(sfx_volume * 100.0))
	bgm_slider.value = bgm_volume
	bgm_label.text = "Music Volume: %d%%" % int(round(bgm_volume * 100.0))

	if ocean and ocean.mesh is PlaneMesh:
		var pm: PlaneMesh = ocean.mesh as PlaneMesh
		if gfx_quality == "LOW":
			pm.subdivide_width = 52
			pm.subdivide_depth = 60
		elif gfx_quality == "MED":
			pm.subdivide_width = 72
			pm.subdivide_depth = 84
		else:
			pm.subdivide_width = 96
			pm.subdivide_depth = 108

	for sfx_node in [sfx_boost, sfx_jump, sfx_stunt, sfx_pickup, sfx_hit, sfx_finish, sfx_ui_click]:
		(sfx_node as AudioStreamPlayer).volume_db = _vol_db(-11.0, sfx_volume)
	sfx_splash.volume_db = _vol_db(-6.0, sfx_volume)
	sfx_hull_slap.volume_db = _vol_db(-12.0, sfx_volume)
	sfx_countdown.volume_db = _vol_db(-2.0, sfx_volume)
	sfx_engine_start.volume_db = _vol_db(-3.0, sfx_volume)

func _load_settings_and_best() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		best_score = int(cfg.get_value("stats", "best", 0))
		gfx_quality = str(cfg.get_value("settings", "quality", "HIGH"))
		ai_difficulty = "LEGEND"
		cam_shake_enabled = bool(cfg.get_value("settings", "cam_shake", false))
		joy_sensitivity = float(cfg.get_value("settings", "sens", 1.0))
		sfx_volume = float(cfg.get_value("settings", "sfx_vol", 0.85))
		bgm_volume = float(cfg.get_value("settings", "bgm_vol", 0.55))

func _save_settings_and_best() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("stats", "best", best_score)
	cfg.set_value("settings", "quality", gfx_quality)
	cfg.set_value("settings", "ai_diff", ai_difficulty)
	cfg.set_value("settings", "cam_shake", cam_shake_enabled)
	cfg.set_value("settings", "sens", joy_sensitivity)
	cfg.set_value("settings", "sfx_vol", sfx_volume)
	cfg.set_value("settings", "bgm_vol", bgm_volume)
	cfg.save(SAVE_PATH)

func _play_click() -> void:
	if sfx_ui_click.stream:
		sfx_ui_click.play()

func _on_start_button_pressed() -> void:
	_play_click()
	mp_mode = false
	start_game()

func _open_pause_settings(title_txt: String) -> void:
	is_paused = true
	Engine.time_scale = 1.0
	settings_title.text = title_txt
	pause_actions.visible = true
	close_settings_btn.visible = false
	_set_race_hud_visible(false)
	settings_panel.visible = true

func _on_settings_pressed() -> void:
	_play_click()
	is_paused = false
	settings_title.text = "SETTINGS"
	pause_actions.visible = false
	close_settings_btn.visible = true
	start_panel.visible = false
	settings_panel.visible = true

func _on_ingame_gear_pressed() -> void:
	_play_click()
	if state in ["play", "countdown"]:
		_open_pause_settings("PAUSED & SETTINGS")

func _on_resume_pressed() -> void:
	_play_click()
	_save_settings_and_best()
	is_paused = false
	settings_panel.visible = false
	_set_race_hud_visible(true)

func _on_quit_to_menu_pressed() -> void:
	_play_click()
	_save_settings_and_best()
	Engine.time_scale = 1.0
	is_paused = false
	state = "menu"
	_clear_entities()
	finish_arch.visible = false
	for r in rivals:
		(r["node"] as Node3D).visible = true
	_set_race_hud_visible(false)
	settings_panel.visible = false
	end_panel.visible = false
	start_panel.visible = true
	if bgm_audio.playing:
		bgm_audio.stop()
	if menu_bgm_audio.stream and not menu_bgm_audio.playing:
		menu_bgm_audio.play()

func _on_quit_app_pressed() -> void:
	_play_click()
	get_tree().quit()

func _on_close_settings_pressed() -> void:
	_play_click()
	_save_settings_and_best()
	settings_panel.visible = false
	start_panel.visible = true

func _on_cam_shake_pressed() -> void:
	_play_click()
	cam_shake_enabled = not cam_shake_enabled
	if cam_shake_btn:
		cam_shake_btn.text = "ON" if cam_shake_enabled else "OFF"

func _on_quality_pressed() -> void:
	_play_click()
	if gfx_quality == "HIGH":
		gfx_quality = "MED"
	elif gfx_quality == "MED":
		gfx_quality = "LOW"
	else:
		gfx_quality = "HIGH"
	_apply_settings_to_ui_and_world()

func _on_sens_changed(val: float) -> void:
	joy_sensitivity = val
	sens_label.text = "Joystick Sensitivity: %.1fx" % joy_sensitivity

func _on_sfx_vol_changed(val: float) -> void:
	sfx_volume = val
	_apply_settings_to_ui_and_world()

func _on_bgm_vol_changed(val: float) -> void:
	bgm_volume = val
	bgm_label.text = "Music Volume: %d%%" % int(round(bgm_volume * 100.0))

func _on_boost_pressed() -> void:
	_trigger_boost()

func _on_stunt_pressed() -> void:
	_trigger_stunt_or_jump()

func _make_room_code() -> String:
	var chars: String = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	var code: String = ""
	for _i in range(4):
		code += chars[randi() % chars.length()]
	return code

func _on_multiplayer_pressed() -> void:
	_play_click()
	start_panel.visible = false
	mp_panel.visible = true

func _on_mp_create_pressed() -> void:
	_play_click()
	var code: String = _make_room_code()
	mp_room_input.text = code
	net.connect_room(code, mp_name_input.text)

func _on_mp_join_pressed() -> void:
	_play_click()
	var code: String = mp_room_input.text.strip_edges().to_upper()
	if code.is_empty():
		mp_status.text = "Enter a code first"
		return
	net.connect_room(code, mp_name_input.text)

func _on_mp_start_pressed() -> void:
	_play_click()
	net.send_start_race()

func _on_mp_leave_pressed() -> void:
	_play_click()
	net.disconnect_room()
	mp_mode = false
	mp_panel.visible = false
	start_panel.visible = true

func _on_net_status(msg: String) -> void:
	if mp_status:
		mp_status.text = msg

func _on_net_lobby(code: String, my_id: int, is_host: bool, players: Array) -> void:
	mp_code_label.text = ("CODE  %s" % code) if not code.is_empty() else "CODE  —"
	mp_start_btn.disabled = not (is_host and players.size() >= 1)
	if players.is_empty():
		mp_players_label.text = "Waiting for players"
		return
	var lines: Array[String] = []
	for p in players:
		var pd: Dictionary = p as Dictionary
		var tag: String = " [HOST]" if bool(pd.get("is_host", false)) else ""
		var you: String = " (YOU)" if int(pd.get("id", -1)) == my_id else ""
		lines.append("%s%s%s" % [str(pd.get("name", "RACER")), tag, you])
	mp_players_label.text = "\n".join(lines)

func _on_net_race_start(players: Array) -> void:
	mp_mode = true
	mp_remote_states.clear()
	mp_peer_slot.clear()
	var s_idx: int = 0
	for p in players:
		var pd: Dictionary = p as Dictionary
		var pid: int = int(pd.get("id", -1))
		if pid != net.my_id and pid >= 0:
			mp_peer_slot[pid] = s_idx
			s_idx += 1
	mp_panel.visible = false
	start_game()

func _on_net_remote_state(peer_id: int, dist: float, x: float, y: float, speed: float, boost: bool, air: bool) -> void:
	mp_remote_states[peer_id] = {"d": dist, "x": x, "y": y, "v": speed, "b": boost, "a": air}

func _on_net_remote_finish(_peer_id: int, p_name: String, finish_time: float) -> void:
	_show_status("%s FINISHED %.1fs!" % [p_name, finish_time], 2.2)
