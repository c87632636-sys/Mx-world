extends CanvasLayer
class_name GameplayHUD
signal play_button_click_sound
signal play_button_cancel_sound
signal play_screenshot_sound
const SHAKE_HEADER: String = "[shake rate=35 level=15]"
const SHAKE_FOOTER: String = "[/shake]"
const WAVE_HEADER: String = "[wave amp=30 freq=10]"
const WAVE_FOOTER: String = "[/wave]"
enum LEVEL_AMBIENCE_TYPE {NONE, MESA, TROPICAL, TUNDRA, FOREST}
@export var max_ambience_volume_db: float = 1.0
@export var min_ambience_volume_db: float = -3.0
@export var level_ambience_type: LEVEL_AMBIENCE_TYPE = LEVEL_AMBIENCE_TYPE.NONE
@export var main_cinematic_camera_controller: CinematicCameraSettingsController
@export var targetVehicle: VehicleController
@export var raceManager: GameplayManager
@export var takedown_notification: RichTextLabel
@export var general_notification: RichTextLabel
@export var general_notification_animator: AnimationComponent
@export var rain_particles: RainManager
@export var lightning_flash_filter: splatterEffectRandomizer
@export var rain_catchup_factor: float = 3.0
@export_category ("General Setup Parameters")
@export var wrong_way_driving_allowed: bool = false
@export var mainMenuScene: String = "res://PROJECT_STAMPEDE_FILES/SCENES/GarageScene_BACKUP.tscn"
@export var pauseMenu: AnimatedUIController
@export var PhotoModeUI: AnimatedUIController
@export var GUI_Container: Control
@export var wrongwaytext: Label
@export var eventObjectivesContainer: AnimatedUIController
@export var eventObjectivesText: RichTextLabel
@export var DirtSplatterGUI: Control
@export var Vignette: Control
@export var RedVignette: Control
@export var DangerModeVignette: Control
@export var CinematicCameraUI: AnimatedUIController
@export var GameplayUI: AnimatedUIController
@export var WreckedScreen: AnimatedUIController
@export var eventRewardsScreen: AnimatedUIController
@export var RaceOverScreen: AnimatedUIController
@export var TakedownScreen: AnimatedUIController
@export var revengeTakedownMessageControl: Control
@export var revengeTakedownText: RichTextLabel
@export var drift_score_text_animator: AnimatedUIController
@export var drift_score_counter_text: RichTextLabel
@export var drift_score_multiplier_text_animator: AnimatedUIController
@export var drift_score_multiplier_text: Label
var drift_score_timer: float
@export var countdownText: Label
@export var countdownTextAnimator: AnimationComponent
@export var player_XP_counter: Label
@export var boostBarGraphic: AnimatedUIController
@export var eventPassFailText: Label
@export var eventFinishStatsText: Label
@export var can_respawn_notification: Control
@export var FPS_counter_label: Label
@export_category ("Race Mode Parameters")
@export var race_UI_container: AnimatedUIController
@export var racePos: Label
@export var lapCounter: Label
@export var nearestRivalText: Label
@export_category ("Eliminator Mode Parameters")
@export var elim_UI_container: AnimatedUIController
@export var elim_race_pos: Label
@export var timeLeft_eliminator: Label
@export var nextVictimName: Label
@export_category ("Destroyer Mode Parameters")
@export var dest_UI_container: AnimatedUIController
@export var takedown_target_counter: Label
@export var takedown_counter: Label
@export var timeLeft_destroyer: Label
@export var DEST_lives_counter: Label
@export_category ("Gate Chaser Mode Parameters")
@export var gatechase_UI_container: AnimatedUIController
@export var timeLeft_gateChase: Label
@export var gatesHitCount_gateChase: Label
@export var goalTime_gateChase: Label
@export_category ("Crush Hour Mode Parameters")
@export var crushhour_UI_container: AnimatedUIController
@export var timeLeft_crushhour: Label
@export var takedownCount_crushhour: Label
@export var lapsCompleted_text: Label
@export var CRUSHHOUR_lives_counter: Label
@export_category ("Boss Battle Mode Parameters")
@export var bossbattle_UI_container: AnimatedUIController
@export var bossRace_racePos: Label
@export var bossRace_lapCounter: Label
@export var timeLeft_bossRace: Label
@export var nearestBossRivalText: Label
@export_category ("General GUI and FX")
@export var GUI_impact_shake_curve: Curve
@export var GUI_boost_shake_curve: Curve
@export var GUI_canvas_material: ShaderMaterial
@export var GUI_boost_bar_material: ShaderMaterial
@export var commonGUI: AnimatedUIController
@export var photo_mode_picture_status_text: Label
@export var photo_mode_UI: Control
@export var game_watermark: Control
@export var opponentMarker1: Control
@export var opponentMarker2: Control
@export var opponentMarker3: Control
@export var opponentMarker4: Control
@export_category ("Boost Bar GFX")
@export var BoostBarNormal: ColorRect
var boostbarnormal_mat: ShaderMaterial
@export var BoostBarAirCool: ColorRect
var boostbaraircool_mat: ShaderMaterial
@export var BoostBarWaterCool: ColorRect
var boostbarwatercool_mat: ShaderMaterial
@export var BoostBarFireHeat: ColorRect
var boostbarfireheat_mat: ShaderMaterial
@export var BoostChargingBar: AnimatedUIController
@export var boostChargingBar: ColorRect
var boostchargingbar_mat: ShaderMaterial
var CrashAmbience: VehicleSoundEffect
var gateChaseGateHitSound: VehicleSoundEffect
var takedownUISound: VehicleSoundEffect
var eliminatorNextVictimAlarm: VehicleSoundEffect
var wreckedSound: VehicleSoundEffect
var button_click: VehicleSoundEffect
var camera_flash_sound: VehicleSoundEffect
var button_hover: VehicleSoundEffect
var button_cancel: VehicleSoundEffect
var race_countdown: VehicleSoundEffect
var race_go: VehicleSoundEffect
var event_passed_sound: VehicleSoundEffect
var event_failed_sound: VehicleSoundEffect
var event_dominated_sound: VehicleSoundEffect
var drift_sound_loop: VehicleSoundEffect
var rain_sound_loop: VehicleSoundEffect
var time_running_out_sound: VehicleSoundEffect
var time_up_sound: VehicleSoundEffect
var current_ambience_loop: VehicleSoundEffect
@export var skipCountdown: bool = false
@export_category ("In Game Music")
@export var currentMusicTrackNotification: AnimationComponent
@export var menuMusic: MusicManager
@export var currentSongNameText: Label
var total_event_time: float
var currentlyActiveUIpanel: AnimatedUIController
var splatterTextureCache: Array[Node]
@onready var ui_sounds_manager: UISoundsManager = $"UI Sounds Manager"
var uncomplete_objective_text_color_code: String = "[color=#ffffff]"
var completed_objective_text_color_code: String = "[color=#d000ff]"
var objective_HUD_text_header_color_code: String = "[color=#ffd000]"
var failed_objective_text_header_color_code: String = "[color=#b00000]"
var current_shake: float = 0.0
var currTween: Tween = null
var goal_time_target: float
var goal_td_target: int
var goal_crushhour_laps: int
var raining: bool = false
var default_event_criteria_dictionay: Dictionary
var current_event_progress: Dictionary
var current_pass: bool
var current_dom: bool
func initialize_level_ambience() -> void:
	match level_ambience_type:
		0:
			current_ambience_loop = null
		1:
			current_ambience_loop = ui_sounds_manager.get_audio_file_from_library("mesa_zone_ambience")
		2:
			current_ambience_loop = ui_sounds_manager.get_audio_file_from_library("tropical_zone_ambience")
		3:
			current_ambience_loop = ui_sounds_manager.get_audio_file_from_library("tundra_zone_ambience")
		4:
			current_ambience_loop = ui_sounds_manager.get_audio_file_from_library("forest_zone_ambience")
func cache_all_ui_audio() -> void:
	boostbarnormal_mat = BoostBarNormal.material as ShaderMaterial
	boostbaraircool_mat = BoostBarAirCool.material as ShaderMaterial
	boostbarwatercool_mat = BoostBarWaterCool.material as ShaderMaterial
	boostbarfireheat_mat = BoostBarFireHeat.material as ShaderMaterial
	boostchargingbar_mat = boostChargingBar.material as ShaderMaterial
	ui_sounds_manager._initialize_audio_player()
	CrashAmbience = ui_sounds_manager.get_audio_file_from_library("crash_ambience")
	gateChaseGateHitSound = ui_sounds_manager.get_audio_file_from_library("waypoint_sound")
	takedownUISound = ui_sounds_manager.get_audio_file_from_library("takedown_sound")
	eliminatorNextVictimAlarm = ui_sounds_manager.get_audio_file_from_library("danger_alarm")
	wreckedSound = ui_sounds_manager.get_audio_file_from_library("wrecked_sound")
	button_click = ui_sounds_manager.get_audio_file_from_library("button_click")
	camera_flash_sound = ui_sounds_manager.get_audio_file_from_library("camera_flash_sound")
	button_hover = ui_sounds_manager.get_audio_file_from_library("button_hover")
	button_cancel = ui_sounds_manager.get_audio_file_from_library("button_cancel")
	race_countdown = ui_sounds_manager.get_audio_file_from_library("race_countdown")
	race_go = ui_sounds_manager.get_audio_file_from_library("race_go")
	event_passed_sound = ui_sounds_manager.get_audio_file_from_library("event_passed_sound")
	event_failed_sound = ui_sounds_manager.get_audio_file_from_library("event_failed_sound")
	event_dominated_sound = ui_sounds_manager.get_audio_file_from_library("event_dominated_sound")
	drift_sound_loop = ui_sounds_manager.get_audio_file_from_library("drift_sound")
	rain_sound_loop = ui_sounds_manager.get_audio_file_from_library("rain_loop")
	time_running_out_sound = ui_sounds_manager.get_audio_file_from_library("time_running_out")
	time_up_sound = ui_sounds_manager.get_audio_file_from_library("time_up")
	initialize_level_ambience()
	ui_sounds_manager.intitialize_audio_file(CrashAmbience, -100.0)
	ui_sounds_manager.intitialize_audio_file(eliminatorNextVictimAlarm, -100.0)
	ui_sounds_manager.intitialize_audio_file(drift_sound_loop, -100.0)
	ui_sounds_manager.intitialize_audio_file(current_ambience_loop, max_ambience_volume_db)
	if rain_particles:
		raining = true
		ui_sounds_manager.intitialize_audio_file(rain_sound_loop, -100.0)
func set_boostbar_shake(speed: float, amp: float, _time: float) -> void:
	boostbarnormal_mat.set_shader_parameter("shake_amplitude", amp)
	boostbaraircool_mat.set_shader_parameter("shake_amplitude", amp)
	boostbarwatercool_mat.set_shader_parameter("shake_amplitude", amp)
	boostbarfireheat_mat.set_shader_parameter("shake_amplitude", amp)
	boostbarnormal_mat.set_shader_parameter("shake_speed", speed)
	boostbaraircool_mat.set_shader_parameter("shake_speed", speed)
	boostbarwatercool_mat.set_shader_parameter("shake_speed", speed)
	boostbarfireheat_mat.set_shader_parameter("shake_speed", speed)
	boostbarnormal_mat.set_shader_parameter("_synced_time", _time)
	boostbaraircool_mat.set_shader_parameter("_synced_time", _time)
	boostbarwatercool_mat.set_shader_parameter("_synced_time", _time)
	boostbarfireheat_mat.set_shader_parameter("_synced_time", _time)
func set_boostbar_visibility_states(normal_bar_visible: bool, aircool_bar_visible: bool, watercool_bar_visible: bool, fireheat_bar_visible: bool) -> void:
	BoostBarNormal.visible = normal_bar_visible and not aircool_bar_visible and not watercool_bar_visible and not fireheat_bar_visible
	BoostBarAirCool.visible = aircool_bar_visible and not normal_bar_visible and not watercool_bar_visible and not fireheat_bar_visible
	BoostBarWaterCool.visible = watercool_bar_visible and not normal_bar_visible and not aircool_bar_visible and not fireheat_bar_visible
	BoostBarFireHeat.visible = fireheat_bar_visible and not normal_bar_visible and not aircool_bar_visible and not watercool_bar_visible
func set_boostbar_fill_states(boosting: bool, boost_temp: float, wave_effect_strength: float, flash_strength: float, flash_frequency_factor: float = 1.0) -> void:
	boostbarnormal_mat.set_shader_parameter("pour_fill_amount", boost_temp / 100.0)
	boostbaraircool_mat.set_shader_parameter("pour_fill_amount", boost_temp / 100.0)
	boostbarwatercool_mat.set_shader_parameter("pour_fill_amount", boost_temp / 100.0)
	boostbarfireheat_mat.set_shader_parameter("pour_fill_amount", boost_temp / 100.0)
	var curr_flash_strength: float = flash_strength if (boosting and boost_temp >= 99.9) else 0.0
	boostbarnormal_mat.set_shader_parameter("flash_intensity", curr_flash_strength * sin(Time.get_ticks_msec() / 1000.0 * flash_frequency_factor))
	boostbaraircool_mat.set_shader_parameter("flash_intensity", curr_flash_strength * sin(Time.get_ticks_msec() / 1000.0 * flash_frequency_factor))
	boostbarwatercool_mat.set_shader_parameter("flash_intensity", curr_flash_strength * sin(Time.get_ticks_msec() / 1000.0 * flash_frequency_factor))
	boostbarfireheat_mat.set_shader_parameter("flash_intensity", curr_flash_strength * sin(Time.get_ticks_msec() / 1000.0 * flash_frequency_factor))
	var current_wave_strength: float = wave_effect_strength if boosting else 0.0
	boostbarnormal_mat.set_shader_parameter("effect_strength", current_wave_strength)
	boostbaraircool_mat.set_shader_parameter("effect_strength", current_wave_strength)
	boostbarwatercool_mat.set_shader_parameter("effect_strength", current_wave_strength)
	boostbarfireheat_mat.set_shader_parameter("effect_strength", current_wave_strength)
func _ready() -> void:
	set_boostbar_visibility_states(true, false, false, false)
	opponentMarker1.visible = false
	opponentMarker2.visible = false
	opponentMarker3.visible = false
	opponentMarker4.visible = false
	GameplayUI.visible = false
	currTween = null
	default_event_criteria_dictionay = GlobalVariables.DEFAULT_EVENT_CRITERIA_STRUCTURE
	cache_all_ui_audio()
	GlobalVariables.player_respawn_wait_complete = true
	call_deferred("initialize_game")
func update_opponent_compass_marker(desired_racer_pos: int, target_vehicle: Node3D, transform_to_update: Control, far_color: Color = Color.TRANSPARENT, near_color: Color = Color.CRIMSON) -> void:
	var new_rot: float = transform_to_update.rotation
	if Engine.get_physics_frames() % 1 == 0:
		var racer: VehicleController = raceManager.get_racer_from_position(desired_racer_pos)
		if racer == null:
			transform_to_update.visible = false
			return
		var player_to_target: Vector3 = (racer.global_position - target_vehicle.global_position)
		if player_to_target.length_squared() >= 625.0:
			transform_to_update.visible = false
			return
		var color_transition_delta: Color = lerp(near_color, far_color, player_to_target.length_squared() / 400.0)
		transform_to_update.visible = true
		transform_to_update.self_modulate = color_transition_delta
		var player_to_target_flattened = player_to_target.slide(Vector3.UP)
		var flattened_basis: Vector3 = target_vehicle.global_basis.z.slide(Vector3.UP)
		var target_angle: float = -flattened_basis.signed_angle_to(-player_to_target, Vector3.UP)
		new_rot = target_angle
	transform_to_update.rotation = lerp_angle(transform_to_update.rotation, new_rot, get_process_delta_time() * 10.0)
func play_critical_timer_sound() -> void:
	ui_sounds_manager.play_one_shot_audio(time_running_out_sound, 1.0, 1.0)
func play_timer_expired_sound() -> void:
	ui_sounds_manager.play_one_shot_audio(time_up_sound, 1.0, 1.0)
func initialize_game():
	print_orphan_nodes()
	CinematicCameraUI.enable_visibility_animated()
	game_watermark.visible = false
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SecondMaster"), -80.0)
	raceManager = GlobalVariables.current_race_manager
	GlobalVariables.currentEventFinishedSignal.connect(handle_event_logic)
	splatterTextureCache = DirtSplatterGUI.get_children()
	for splatter: Control in splatterTextureCache:
		splatter.self_modulate.a = 0.0
	targetVehicle = GlobalVariables.player_vehicle_in_scene
	if !targetVehicle: return
	targetVehicle.takedown_scored.connect(_on_show_takedown_notification)
	targetVehicle.seeking_revenge.connect(_on_show_revenge_encouragement_notification)
	raceManager.racer_eliminated.connect(_on_show_elimination_notification)
	targetVehicle.gate_chase_time_added.connect(_on_show_time_added_notification)
	targetVehicle.revenge_rival.connect(_on_show_revenge_rival_notification)
	targetVehicle.entered_boost_cooling.connect(_on_show_cooling_boost_bar)
	targetVehicle.entered_boost_heating.connect(_on_show_heated_boost_bar)
	targetVehicle.entered_air_cooling.connect(_on_show_aircooled_boost_bar)
	targetVehicle.exited_boost_temp_modifier_zone.connect(_restore_boost_bar_graphic_to_normal)
	targetVehicle.stopped_air_cooling.connect(_restore_boost_bar_graphic_to_normal)
	targetVehicle.drift_mode_active.connect(display_drift_score_text)
	targetVehicle.drift_mode_exited.connect(hide_drift_score_text)
	targetVehicle.vehicleWreckedSignal.connect(_handle_vehicle_wrecking_UI)
	targetVehicle.vehicleRespawnedSignal.connect(_handle_vehicle_wreck_reset_UI)
	targetVehicle.activate_takedown_cutscene.connect(_handle_takedown_cutscene_activation)
	targetVehicle.charging_boost.connect(show_boost_countdown_text_coroutine)
	targetVehicle.final_lap.connect(play_final_lap_notification)
	targetVehicle.trick_name_performed.connect(display_trick_score_text)
	raceManager.play_critical_timer_warning_sound.connect(play_critical_timer_sound)
	raceManager.play_critical_timer_expired_sound.connect(play_timer_expired_sound)
	current_event_progress = GlobalVariables.previously_saved_event_data
	if !current_event_progress.is_empty():
		current_pass = current_event_progress["passed"]
		current_dom = current_event_progress["dominated"]
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("UI_Sounds"), linear_to_db(GlobalVariables.UI_volume_db))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Vehicles"), linear_to_db(GlobalVariables.vehicle_volume_db))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Ambience"), linear_to_db(GlobalVariables.level_ambience_volume_db))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(GlobalVariables.music_volume_db))
	menuMusic.audio_player.stream_paused = false
	menuMusic.audio_player.finished.connect(change_song.bind(true))
	raceManager.racer_finished_race.connect(populate_racer_results_screen)
	eventRewardsScreen.play_event_pass_sound.connect(play_event_passed_sound)
	eventRewardsScreen.play_event_fail_sound.connect(play_event_failed_sound)
	eventRewardsScreen.play_event_dominate_sound.connect(play_event_dominated_sound)
	if VehicleRegistry.currentVehicleElement != null:
		VehicleRegistry.current_livery_dictionary.clear()
		print("applying livery %s to vehicle %s" % [VehicleRegistry.currentVehicleElement.last_stored_livery_key, VehicleRegistry.currentVehicleElement.vehicle_name])
		targetVehicle.call_deferred("_apply_custom_livery", VehicleRegistry.current_selected_livery)
	takedown_target_counter.text = "TARGET : " + str(raceManager.takedownTarget)
	DEST_lives_counter.text = "LIVES: " + str(raceManager.startingLives)
	pauseMenu.visible = false
	PhotoModeUI.visible = false
	RaceOverScreen.visible = false
	BoostChargingBar.visible = false
	race_UI_container.visible = GlobalVariables.current_gamemode == 0
	elim_UI_container.visible = GlobalVariables.current_gamemode == 1
	gatechase_UI_container.visible = GlobalVariables.current_gamemode == 2
	dest_UI_container.visible = GlobalVariables.current_gamemode == 3
	crushhour_UI_container.visible = GlobalVariables.current_gamemode == 4
	bossbattle_UI_container.visible = GlobalVariables.current_gamemode == 5
	targetVehicle.wrong_way_allowed = (GlobalVariables.current_gamemode != 2) and !wrong_way_driving_allowed
	print("the current gamemode is - " + str(GlobalVariables.current_gamemode))
	if race_UI_container.visible:
		currentlyActiveUIpanel = race_UI_container
	elif elim_UI_container.visible:
		currentlyActiveUIpanel = elim_UI_container
	elif gatechase_UI_container.visible:
		currentlyActiveUIpanel = gatechase_UI_container
	elif dest_UI_container.visible:
		currentlyActiveUIpanel = dest_UI_container
	elif crushhour_UI_container.visible:
		currentlyActiveUIpanel = crushhour_UI_container
	elif bossbattle_UI_container.visible:
		currentlyActiveUIpanel = bossbattle_UI_container
	RedVignette.visible = false
	DangerModeVignette.visible = false
	boostBarGraphic.visible = false
	eventRewardsScreen.proceed_to_event_conclusion_screen.connect(show_event_conclusion_screen)
	vehicle_wreck_state_handled = false
	goal_time_target = GlobalVariables.current_event_pass_criteria.get("min_time_left", -1.0)
	goal_td_target = GlobalVariables.current_event_pass_criteria.get("min_takedown_count", -1)
	goal_crushhour_laps = GlobalVariables.current_event_pass_criteria.get("min_laps_complete", -1)
	if raining:
		ui_sounds_manager.set_looping_audio_volume(rain_sound_loop, 0.0)
	targetVehicle.switch_driver_model_gender(GlobalVariables.current_driver_male)
	call_deferred("initialize_countdown")
	pass
func populate_racer_results_screen(finish_pos: int, racer_name: String, racer_clan: String, finish_time: float) -> void:
	eventRewardsScreen.populate_racer_results_screen(finish_pos, racer_name, racer_clan, finish_time)
func update_objectives_HUD_text() -> void:
	eventObjectivesText.text = evaluate_event_objective_criteria(GlobalVariables.current_event_pass_criteria, "PASS EVENT") + "\n" + evaluate_event_objective_criteria(GlobalVariables.current_event_domination_criteria, "DOMINATE EVENT")
func evaluate_event_objective_criteria(objectives_list: Dictionary, header: String) -> String:
	if objectives_list.is_empty() or default_event_criteria_dictionay.is_empty(): return "N/A"
	var time_to_beat: String = ""
	var wreck_limit: String = ""
	var min_time_left: String = ""
	var min_takedown_count: String = ""
	var min_finishing_position: String = ""
	var min_laps_complete: String = ""
	var min_distance_drifted: String = ""
	var result_text: String
	if default_event_criteria_dictionay["time_to_beat"] != objectives_list["time_to_beat"]:
		if total_event_time <= objectives_list["time_to_beat"]:
			time_to_beat = ("%sTARGET TIME - %s[/color]\n") % [completed_objective_text_color_code, GlobalVariables.convert_time_to_string_detailed(default_event_criteria_dictionay["time_to_beat"])]
		else:
			time_to_beat = ("%sTARGET TIME - %s[/color]\n") % [uncomplete_objective_text_color_code, GlobalVariables.convert_time_to_string_detailed(default_event_criteria_dictionay["time_to_beat"])]
	if default_event_criteria_dictionay["wreck_limit"] != objectives_list["wreck_limit"]:
		if targetVehicle.total_times_wrecked <= objectives_list["wreck_limit"]:
			wreck_limit = ("%sWRECK LIMIT %d/%d[/color]\n") % [uncomplete_objective_text_color_code, targetVehicle.total_times_wrecked, objectives_list["wreck_limit"]]
		else:
			wreck_limit = ("%sWRECK LIMIT %d/%d[/color]\n") % [failed_objective_text_header_color_code, targetVehicle.total_times_wrecked, objectives_list["wreck_limit"]]
	if default_event_criteria_dictionay["min_time_left"] != objectives_list["min_time_left"]:
		min_time_left = ("%sGOAL TIME - %.1f SECONDS\n") % [uncomplete_objective_text_color_code, objectives_list.get("min_time_left", -1.0)]
	if default_event_criteria_dictionay["min_takedown_count"] != objectives_list["min_takedown_count"]:
		if targetVehicle.takedowns < objectives_list["min_takedown_count"]:
			min_takedown_count = ("%sTAKEDOWN GOAL %d/%d[/color]\n") % [uncomplete_objective_text_color_code, targetVehicle.takedowns, objectives_list["min_takedown_count"]]
		else:
			min_takedown_count = ("%sTAKEDOWN GOAL %d/%d[/color]\n") % [completed_objective_text_color_code, targetVehicle.takedowns, objectives_list["min_takedown_count"]]
	if default_event_criteria_dictionay["min_finishing_position"] != objectives_list["min_finishing_position"]:
		var pos_text_formatted: String = ""
		match objectives_list["min_finishing_position"]:
			1:
				pos_text_formatted = "1st"
			2:
				pos_text_formatted = "2nd OR BETTER"
			3:
				pos_text_formatted = "3RD OR BETTER"
			_:
				pos_text_formatted = ("%d" + "th OR BETTER") %objectives_list["min_finishing_position"]
		if GlobalVariables.player_race_pos <= objectives_list["min_finishing_position"]:
			min_finishing_position = ("%sFINISH %s [/color]\n") % [completed_objective_text_color_code, pos_text_formatted]
		else:
			min_finishing_position = ("%sFINISH %s [/color]\n") % [uncomplete_objective_text_color_code, pos_text_formatted]
	if default_event_criteria_dictionay["min_laps_complete"] != objectives_list["min_laps_complete"]:
		if targetVehicle.curr_lap <= objectives_list["min_laps_complete"]:
			min_laps_complete = ("%sLAP GOAL %d/%d[/color]\n") % [uncomplete_objective_text_color_code, targetVehicle.curr_lap, objectives_list.get("min_laps_complete", -1)]
		else:
			min_laps_complete = ("%sLAP GOAL %d/%d[/color]\n") % [completed_objective_text_color_code, targetVehicle.curr_lap, objectives_list.get("min_laps_complete", -1)]
	if default_event_criteria_dictionay["min_distance_drifted"] != objectives_list["min_distance_drifted"]:
		if targetVehicle.total_distance_drifted <= objectives_list["min_distance_drifted"]:
			min_distance_drifted = ("%sDRIFT DIST %.1f/%.1f[/color]\n") % [uncomplete_objective_text_color_code, targetVehicle.total_distance_drifted, objectives_list.get("min_distance_drifted", -1.0)]
		else:
			min_distance_drifted = ("%sDRIFT DIST %.1f/%.1f[/color]\n") % [completed_objective_text_color_code, targetVehicle.total_distance_drifted, objectives_list.get("min_distance_drifted", -1.0)]
	result_text = ("%s%s[/color]\n" % [objective_HUD_text_header_color_code, header]) + min_finishing_position + time_to_beat + min_time_left + min_takedown_count + wreck_limit + min_laps_complete + min_distance_drifted
	return result_text
func change_song(display_song_notification: bool) -> void:
	if menuMusic.audio_streams.is_empty() or targetVehicle.vehicleWrecked: return
	if display_song_notification and not currentMusicTrackNotification.is_animating:
		currentMusicTrackNotification.target.visible = true
		currentMusicTrackNotification.play_forward()
	menuMusic.play_random()
	currentSongNameText.text = menuMusic.get_audio_file_name()
func initialize_countdown() -> void:
	if (countdownText and not skipCountdown):
		GlobalVariables.awaitingCountdown = true
		if main_cinematic_camera_controller:
			main_cinematic_camera_controller.manual_control_overrride = true
			main_cinematic_camera_controller.nextCinematicCameraTarget = targetVehicle.vehiclecountdowncameras
			main_cinematic_camera_controller.start_camera_animation(GlobalVariables.currentActiveCamera)
			await main_cinematic_camera_controller.ready_to_start_event
		CinematicCameraUI.disable_visibility_animated()
		await handle_event_countdown()
func _on_show_takedown_notification(text: String):
	if not GlobalVariables.current_event_finished:
		currentlyActiveUIpanel.disable_visibility_animated()
		TakedownScreen.enable_visibility_animated()
		commonGUI.disable_visibility_animated()
		boostBarGraphic.disable_visibility_animated()
		GlobalVariables.total_takedowns += 1
		ui_sounds_manager.play_one_shot_audio(takedownUISound, 1.0, 0.9)
		if (GlobalVariables.current_gamemode == 3):
			GlobalVariables.event_time_left += GlobalVariables.DEST_takedownTimeBonus
		if (GlobalVariables.current_gamemode == 4):
			GlobalVariables.event_time_left += GlobalVariables.CRUSHHOUR_takedownTimeBonus
		takedown_notification.text = SHAKE_HEADER + text + SHAKE_FOOTER
		if GlobalVariables.current_gamemode == 3 or GlobalVariables.current_gamemode == 4:
			general_notification_animator.play_forward()
			general_notification.text = WAVE_HEADER + "+%.0f SECONDS!" %GlobalVariables.DEST_takedownTimeBonus + WAVE_FOOTER
		await get_tree().create_timer(1.5, true, false, true).timeout
		general_notification_animator.play_backward()
		Engine.time_scale = 1.0
		takedown_notification.text = ""
		GlobalVariables.takedownCutsceneActive = false
		revengeTakedownMessageControl.visible = false
		revengeTakedownText.text = ""
		currentlyActiveUIpanel.enable_visibility_animated()
		commonGUI.enable_visibility_animated()
		if targetVehicle.boostChargingTimer <= 0.01: boostBarGraphic.enable_visibility_animated()
		TakedownScreen.disable_visibility_animated()
	pass
func _handle_takedown_cutscene_activation() -> void:
	if !GlobalVariables.takedown_camera_enabled or GlobalVariables.current_event_finished: return
	GlobalVariables.takedownCutsceneActive = true
	Engine.time_scale = 0.3
func _on_show_cooling_boost_bar() -> void:
	if BoostBarWaterCool == null: return
	set_boostbar_visibility_states(false, false, true, false)
func _on_show_heated_boost_bar() -> void:
	if BoostBarFireHeat == null: return
	set_boostbar_visibility_states(false, false, false, true)
func _on_show_aircooled_boost_bar() -> void:
	if BoostBarAirCool == null: return
	set_boostbar_visibility_states(false, true, false, false)
func _restore_boost_bar_graphic_to_normal() -> void:
	if BoostBarNormal == null: return
	set_boostbar_visibility_states(true, false, false, false)
func _on_show_revenge_encouragement_notification(text: String):
	revengeTakedownMessageControl.visible = targetVehicle.vehicleWrecked
	revengeTakedownText.text = SHAKE_HEADER + text + SHAKE_FOOTER
	await get_tree().create_timer(5.0, true, false, true).timeout
	revengeTakedownMessageControl.visible = false
	revengeTakedownText.text = ""
	pass
func _on_show_elimination_notification(text: String):
	ui_sounds_manager.play_one_shot_audio(takedownUISound, 1.0, 0.9)
	general_notification_animator.play_forward()
	general_notification.text = SHAKE_HEADER + text + SHAKE_FOOTER
	await get_tree().create_timer(3).timeout
	general_notification_animator.play_backward()
	pass
func _on_show_revenge_rival_notification(text: String):
	general_notification_animator.play_forward()
	general_notification.text = SHAKE_HEADER + text + SHAKE_FOOTER
	await get_tree().create_timer(3).timeout
	general_notification_animator.play_backward()
	pass
func _on_show_time_added_notification(time: float):
	ui_sounds_manager.play_one_shot_audio(takedownUISound, 1.0, 0.9)
	general_notification_animator.play_forward()
	general_notification.text = WAVE_HEADER + "+%.1f SECONDS!" %time + WAVE_FOOTER
	await get_tree().create_timer(2.0).timeout
	general_notification_animator.play_backward()
	pass
static func convert_time_to_string(time_in_seconds: float) -> String:
	var minutes: int = int(time_in_seconds / 60.0)
	var seconds: int = int(fmod(time_in_seconds, 60.0))
	var time_string: String = "%02d:%02d" % [minutes, seconds]
	return time_string
var boost_charge_text_initialized: bool
func handle_event_countdown() -> void:
	boost_charge_text_initialized = false
	countdownTextAnimator.play_forward()
	change_song(true)
	if GlobalVariables.current_gamemode == 0:
		countdownText.text = "GET READY TO RACE!"
	if GlobalVariables.current_gamemode == 1:
		countdownText.text = "STAY OUT OF LAST PLACE!"
	if GlobalVariables.current_gamemode == 2:
		countdownText.text = "CLEAR GATES TO ADD TIME!"
	if GlobalVariables.current_gamemode == 3:
		countdownText.text = "BEAT THE TAKEDOWN TARGET TO WIN!"
	if GlobalVariables.current_gamemode == 4:
		countdownText.text = "TAKEDOWNS FEED THE CLOCK!"
	if GlobalVariables.current_gamemode == 5:
		countdownText.text = "IT'S YOU AGAINST THEM..."
	raceManager.raceCountdownTime = 4.0
	await get_tree().create_timer(2).timeout
	play_race_countdown()
	countdownTextAnimator.play_forward()
	countdownText.text = "3"
	await get_tree().create_timer(1).timeout
	play_race_countdown()
	countdownTextAnimator.play_forward()
	countdownText.text = "2"
	await get_tree().create_timer(1).timeout
	play_race_countdown()
	countdownTextAnimator.play_forward()
	countdownText.text = "1"
	await get_tree().create_timer(1).timeout
	play_race_go()
	GlobalVariables.awaitingCountdown = false
	countdownTextAnimator.play_forward()
	GameplayUI.enable_visibility_animated()
	countdownText.text = "GO!"
	await get_tree().create_timer(1).timeout
	countdownTextAnimator.play_backward()
	revengeTakedownMessageControl.visible = false
	revengeTakedownText.text = ""
	await get_tree().create_timer(1.0).timeout
	countdownText.text = ""
	await _handle_boost_charging_text()
func show_boost_countdown_text_coroutine(charge_left: float) -> void:
	if not boost_charge_text_initialized:
		BoostChargingBar.call_deferred("enable_visibility_animated")
		boost_charge_text_initialized = true
	boostchargingbar_mat.set_shader_parameter("pour_fill_amount", clamp(charge_left / 10.0, 0.0, 1.0))
func _handle_boost_charging_text():
	await targetVehicle.boostAvailable
	countdownTextAnimator.play_forward()
	countdownText.text = "BOOST OK!"
	BoostChargingBar.disable_visibility_animated()
	boostBarGraphic.enable_visibility_animated()
	play_event_dominated_sound()
	await get_tree().create_timer(1.0).timeout
	countdownTextAnimator.play_backward()
var temp_timer: float = 0.0
var playCrashAudioOneShot: bool = false
var justedFinishedRace: bool = false
var targetVehicleRacePos: int
var targetVehicleInLastPlace: bool
var smoothed_shake: float
func _handle_gamemode_UI():
	if GlobalVariables.current_gamemode == 0:
		racePos.text = "POS " + str(targetVehicleRacePos) + "/" + str(raceManager.num_of_racers)
		lapCounter.text = "LAP " + str(targetVehicle.curr_lap + 1) + "/" + str(GlobalVariables.num_laps_race)
		nearestRivalText.text = "LEADER: " + raceManager.race_leader_name
	elif GlobalVariables.current_gamemode == 1:
		targetVehicleInLastPlace = targetVehicleRacePos == raceManager.currentRacerListSize
		elim_race_pos.text = "POS " + str(str(targetVehicleRacePos) + "/" + str(raceManager.currentRacerListSize))
		nextVictimName.text = "VICTIM: " + raceManager.nextVictimName
		timeLeft_eliminator.text = ("%.0f" %raceManager.current_elimination_timer)
	elif GlobalVariables.current_gamemode == 2:
		timeLeft_gateChase.text = convert_time_to_string(GlobalVariables.event_time_left)
		gatesHitCount_gateChase.text = "GATE " + str(targetVehicle.no_gates_passed) + "/" + str(raceManager.no_gates)
		goalTime_gateChase.text = ("GOAL: %.1f" %goal_time_target) + " SEC"
	elif GlobalVariables.current_gamemode == 3:
		timeLeft_destroyer.text = convert_time_to_string(GlobalVariables.event_time_left)
		DEST_lives_counter.text = "LIVES: " + str(targetVehicle.lives_left)
		takedown_counter.text = "TAKEDOWNS: " + str(targetVehicle.takedowns)
		takedown_target_counter.text = "TARGET : %d" %goal_td_target
	elif GlobalVariables.current_gamemode == 4:
		timeLeft_crushhour.text = convert_time_to_string(GlobalVariables.event_time_left)
		CRUSHHOUR_lives_counter.text = "LIVES: " + str(targetVehicle.lives_left)
		takedownCount_crushhour.text = "TAKEDOWNS: " + str(targetVehicle.takedowns)
		lapsCompleted_text.text = "LAPS: " + str(targetVehicle.curr_lap) + "/" + str(goal_crushhour_laps)
	elif GlobalVariables.current_gamemode == 5:
		bossRace_racePos.text = "POS " + str(targetVehicleRacePos) + "/" + str(raceManager.currentRacerListSize)
		timeLeft_bossRace.text = convert_time_to_string(GlobalVariables.event_time_left)
		bossRace_lapCounter.text = "LAP " + str(targetVehicle.curr_lap + 1) + "/" + str(GlobalVariables.num_laps_bossbattle)
		nearestBossRivalText.text = "LEADER: " + raceManager.race_leader_name
	pass
var inPhotoMode: bool
func _handle_game_pausing():
	if Input.is_action_just_pressed("debug_screenshot"):
		take_screenshot()
	if Input.is_action_just_pressed("ui_hide_gameplay_objectives") and !eventObjectivesContainer.visible:
		eventObjectivesContainer.enable_visibility_animated()
	elif Input.is_action_just_pressed("ui_hide_gameplay_objectives") and eventObjectivesContainer.visible:
		eventObjectivesContainer.disable_visibility_animated()
	if not GlobalVariables.current_event_finished and not targetVehicle.disabledForCountdown:
		if Input.is_action_just_pressed("Pause") and not GlobalVariables.game_paused:
			ui_sounds_manager.set_looping_audio_volume(drift_sound_loop, -100.0)
			if raining:
				ui_sounds_manager.set_looping_audio_volume(rain_sound_loop, -100.0)
			AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SecondMaster"), -80.0)
			pauseMenu.enable_visibility_animated()
			WreckedScreen.disable_visibility_animated()
			ui_sounds_manager.play_one_shot_audio(button_click, 1.0, 1.0)
			GameplayUI.disable_visibility_animated()
			inPhotoMode = false
			GlobalVariables.game_paused = true
		elif Input.is_action_just_pressed("ui_cancel") and GlobalVariables.game_paused and not inPhotoMode:
			if targetVehicle.drift_mode:
				ui_sounds_manager.set_looping_audio_volume(drift_sound_loop, -7.0)
			if raining:
				ui_sounds_manager.set_looping_audio_volume(rain_sound_loop, 0.0)
			play_button_cancel_sfx()
			AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SecondMaster"), GlobalVariables.master_sound_volume_db)
			_close_pause_menu()
		elif inPhotoMode and Input.is_action_just_pressed("ui_cancel"):
			play_button_cancel_sfx()
			pauseMenu.enable_visibility_animated()
			PhotoModeUI.disable_visibility_animated()
			inPhotoMode = false
		elif inPhotoMode and Input.is_action_just_pressed("ui_accept"):
			play_screenshot_sfx()
			take_screenshot()
		get_tree().paused = GlobalVariables.game_paused
		menuMusic.audio_player.stream_paused = (GlobalVariables.game_paused or targetVehicle.vehicleWrecked)
	pass
func play_button_click_sfx():
	ui_sounds_manager.play_one_shot_audio(button_click, 1.0, 1.0)
func play_button_cancel_sfx():
	ui_sounds_manager.play_one_shot_audio(button_cancel, 1.0, 1.0)
func play_button_hover_sfx():
	ui_sounds_manager.play_one_shot_audio(button_hover, 1.0, 1.0)
func play_screenshot_sfx():
	ui_sounds_manager.play_one_shot_audio(camera_flash_sound, 1.0, 1.0)
func play_race_countdown():
	ui_sounds_manager.play_one_shot_audio(race_countdown, 1.0, 1.0)
func play_race_go():
	ui_sounds_manager.play_one_shot_audio(race_go, 1.0, 1.0)
func play_event_passed_sound():
	ui_sounds_manager.play_one_shot_audio(event_passed_sound, 5.0, 0.95)
func play_event_failed_sound():
	ui_sounds_manager.play_one_shot_audio(event_failed_sound, 5.0, 1.0)
func play_event_dominated_sound():
	ui_sounds_manager.play_one_shot_audio(event_dominated_sound, 5.0, 1.0)
func play_final_lap_notification():
	if not GlobalVariables.current_gamemode == 0: return
	countdownText.text = "FINAL LAP!"
	countdownTextAnimator.play_forward()
	await get_tree().create_timer(2.0, true, false, true).timeout
	countdownTextAnimator.play_backward()
	await get_tree().create_timer(1.0, true, false, true).timeout
	countdownText.text = ""
func _open_photo_mode():
	GlobalVariables.game_paused = true
	inPhotoMode = true
	pauseMenu.disable_visibility_animated()
	PhotoModeUI.enable_visibility_animated()
	pass
func _close_pause_menu():
	pauseMenu.disable_visibility_animated()
	await pauseMenu.ready_to_transition_to_new_screen
	if targetVehicle.vehicleWrecked:
		WreckedScreen.enable_visibility_animated()
	else:
		GameplayUI.enable_visibility_animated()
	GlobalVariables.game_paused = false
	pass
func back_to_main_menu():
	GlobalVariables.save_game()
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SecondMaster"), -80.0)
	get_tree().change_scene_to_file(mainMenuScene)
	pass
func restart_event():
	get_tree().change_scene_to_file(GlobalVariables.current_scene_path)
	pass
var domination_check: bool
func _handle_event_finish_criteria():
	if GlobalVariables.current_event_finished: return
	var mode: int = GlobalVariables.current_gamemode
	match mode:
		0:
			GlobalVariables.current_event_finished = (targetVehicle.curr_lap + 1) > GlobalVariables.num_laps_race
		1:
			GlobalVariables.current_event_finished = targetVehicle.eliminated_from_race or raceManager.currentRacerListSize == 1
		2:
			GlobalVariables.current_event_finished = (targetVehicle.no_gates_passed == raceManager.no_gates or GlobalVariables.event_time_left <= 0.0)
		3:
			if Engine.get_physics_frames() % 20 == 0:
				domination_check = GlobalVariables.check_if_event_checklist_complete(GlobalVariables.current_event_domination_criteria, total_event_time, GlobalVariables.event_time_left, targetVehicle.takedowns, targetVehicleRacePos, targetVehicle.curr_lap, targetVehicle.total_distance_drifted)
			GlobalVariables.current_event_finished = (targetVehicle.lives_left <= 0 or GlobalVariables.event_time_left <= 0.0) or domination_check
		4:
			if Engine.get_physics_frames() % 20 == 0:
				domination_check = GlobalVariables.check_if_event_checklist_complete(GlobalVariables.current_event_domination_criteria, total_event_time, GlobalVariables.event_time_left, targetVehicle.takedowns, targetVehicleRacePos, targetVehicle.curr_lap, targetVehicle.total_distance_drifted)
			GlobalVariables.current_event_finished = (targetVehicle.lives_left <= 0 or GlobalVariables.event_time_left <= 0.0) or domination_check
		5:
			GlobalVariables.current_event_finished = ( (targetVehicle.curr_lap + 1) > GlobalVariables.num_laps_bossbattle or GlobalVariables.event_time_left <= 0.0)
	pass
var passed: bool
var dominated: bool
func _handle_event_passing_criteria(finishing_position: int):
	passed = GlobalVariables.check_if_event_checklist_complete(GlobalVariables.current_event_pass_criteria, total_event_time, GlobalVariables.event_time_left, targetVehicle.takedowns, finishing_position, targetVehicle.curr_lap, targetVehicle.total_distance_drifted)
	dominated = GlobalVariables.check_if_event_checklist_complete(GlobalVariables.current_event_domination_criteria, total_event_time, GlobalVariables.event_time_left, targetVehicle.takedowns, finishing_position, targetVehicle.curr_lap, targetVehicle.total_distance_drifted)
	print("player finishing position: %d" %finishing_position)
	print("event passed : %s | event dominated : %s" % [passed, dominated])
	GlobalVariables.most_recent_event_passed = passed
	GlobalVariables.most_recent_event_dominated = dominated
	pass
var dangerModeCriteria: bool
var wreckedSoundPlayed: bool
var timeScaleDelta: float
var counted_wreck_to_global_count: bool
func handle_dirt_splatter_effects() -> void:
	if splatterTextureCache.is_empty(): return
	for splatter: Control in splatterTextureCache:
		var speedDelta: float = targetVehicle.current_speed() / targetVehicle.topSpeed
		var randomizer_range: int = lerp(1000, 200, speedDelta)
		if not splatter.animating:
			var rng: int = randi_range(0, randomizer_range)
			if rng == 1:
				splatter.flash_splatter(speedDelta)
			else:
				continue
		else:
			continue
var drift_mode_active: bool
func display_trick_score_text(trick_name: String) -> void:
	if !targetVehicle.airborne: return
	print("%s is performing stunt %s" % [targetVehicle.driverNickame, trick_name])
	drift_score_text_animator.enable_visibility_animated()
	drift_score_counter_text.text = "%s! +500 XP\n" %trick_name
	await get_tree().create_timer(1.5).timeout
	if !drift_mode_active:
		drift_score_text_animator.disable_visibility_animated()
		await drift_score_text_animator.ready_to_transition_to_new_screen
		drift_score_counter_text.text = ""
	if !targetVehicle.vehicleWrecked:
		GlobalVariables.current_player_XP += 500
func display_drift_score_text() -> void:
	drift_mode_active = true
	if !drift_score_text_animator.visible:
		drift_score_text_animator.enable_visibility_animated()
	ui_sounds_manager.set_looping_audio_volume(drift_sound_loop, -7.0)
func hide_drift_score_text() -> void:
	ui_sounds_manager.set_looping_audio_volume(drift_sound_loop, -100.0)
	drift_score_text_animator.disable_visibility_animated()
	drift_mode_active = false
	await drift_score_text_animator.ready_to_transition_to_new_screen
	drift_score_multiplier_text_animator.disable_visibility_animated()
	currentDriftScore = 0
	drift_score_timer = 0.0
	drift_score_multiplier_text.text = ""
	drift_score_counter_text.text = ""
var currentDriftScore: int
var last_focused_UI_element: Control
var gui_hidden_flag: bool = false
var camera_velocity: Vector3
var camera_pos_last_frame: Vector3
var style_points_text: String
var current_screen_saturation: float
func _physics_process(delta: float) -> void:
	GlobalVariables.time_played += delta
	total_event_time += delta * Engine.time_scale
	if targetVehicle == null: return
	smoothed_shake = lerp(smoothed_shake, GUI_impact_shake_curve.sample(abs(targetVehicle.decel * 0.5)), delta * 5.0) * GlobalVariables.hud_shake_intensity
	targetVehicleRacePos = raceManager.get_a_sepcific_racer_positon(targetVehicle) + 1
	update_opponent_compass_marker(targetVehicleRacePos, GlobalVariables.currentActiveCamera, opponentMarker1)
	update_opponent_compass_marker(targetVehicleRacePos + 1, GlobalVariables.currentActiveCamera, opponentMarker2)
	update_opponent_compass_marker(targetVehicleRacePos + 2, GlobalVariables.currentActiveCamera, opponentMarker3)
	update_opponent_compass_marker(targetVehicleRacePos + 3, GlobalVariables.currentActiveCamera, opponentMarker4)
	wrongwaytext.visible = targetVehicle.wrong_way
	if targetVehicle.wrong_way:
		wrongwaytext.text = "WRONG WAY! \n %.1f" % (3.0 - targetVehicle.wrongway_timer)
	if Engine.get_physics_frames() % 2 == 0:
		if raining:
			camera_velocity = GlobalVariables.currentActiveCamera.global_position - camera_pos_last_frame
			rain_particles.global_position = GlobalVariables.currentActiveCamera.global_position + Vector3.UP * 3.5 + camera_velocity * rain_catchup_factor
			rain_particles.rain.visible = not rain_particles.rain_cast_checker.is_colliding()
			if lightning_flash_filter:
				if !lightning_flash_filter.animating:
					var rng: int = randi_range(0, 90)
					if rng == 1:
						lightning_flash_filter.flash_splatter(4.0, true)
		if Engine.get_physics_frames() % 2 == 0:
			update_objectives_HUD_text()
		var sync_time: float = Time.get_ticks_msec()
		var target_shake_speed: float = GlobalVariables.hud_shake_intensity * (5.0 * (pow(targetVehicle.boostTemp / 100.0, 2.0)) if targetVehicle.boosting else 0.0)
		var target_shake_amp: float = GlobalVariables.hud_shake_intensity * GUI_boost_shake_curve.sample( (pow(targetVehicle.boostTemp / 100.0, 2.0)) if targetVehicle.boosting else 0.0)
		GUI_canvas_material.set_shader_parameter("_synced_time", sync_time)
		GUI_canvas_material.set_shader_parameter("speed", smoothed_shake + target_shake_speed)
		GUI_canvas_material.set_shader_parameter("amplitude", smoothed_shake + target_shake_amp)
		set_boostbar_shake(smoothed_shake + target_shake_speed, smoothed_shake + target_shake_amp, sync_time)
		if !GlobalVariables.awaitingCountdown and !GlobalVariables.current_event_finished:
			dangerModeCriteria = ( (GlobalVariables.current_gamemode == 3 or GlobalVariables.current_gamemode == 4) and targetVehicle.lives_left == 1) or (GlobalVariables.current_gamemode == 1 and targetVehicleInLastPlace)
		else:
			dangerModeCriteria = false
		RedVignette.visible = (targetVehicle.overBoosting and not targetVehicle.vehicleWrecked)
		Vignette.visible = not targetVehicle.overBoosting or targetVehicle.vehicleWrecked
		DangerModeVignette.visible = dangerModeCriteria
		if lightning_flash_filter:
			current_screen_saturation = lerp(current_screen_saturation, 0.5, delta) if dangerModeCriteria else 1.0
			lightning_flash_filter.brightnessFilterMaterial.set_shader_parameter("saturation", current_screen_saturation)
		if (CrashAmbience):
			if (targetVehicle.vehicleWrecked):
				if not wreckedSoundPlayed:
					ui_sounds_manager.play_one_shot_audio(wreckedSound, 2.0, 0.65)
					wreckedSoundPlayed = true
				timeScaleDelta += delta * 2.0
				Engine.time_scale = pow(lerp(0.25, 1.0, timeScaleDelta), 2.0)
				Engine.time_scale = clamp(Engine.time_scale, 0.001, 1.0)
			else:
				timeScaleDelta = 0.0
				wreckedSoundPlayed = false
				if not GlobalVariables.takedownCutsceneActive:
					Engine.time_scale = 1.0
			if dangerModeCriteria:
				ui_sounds_manager.set_looping_audio_volume(eliminatorNextVictimAlarm, -1.0, 1.0)
				DEST_lives_counter.self_modulate = lerp(Color.WHITE, Color.CRIMSON, (0.5 * sin(2.0 * delta)) + 0.5)
				CRUSHHOUR_lives_counter.self_modulate = lerp(Color.WHITE, Color.CRIMSON, (0.5 * sin(2.0 * delta)) + 0.5)
				elim_race_pos.self_modulate = lerp(Color.WHITE, Color.CRIMSON, (0.5 * sin(2.0 * delta)) + 0.5)
			else:
				DEST_lives_counter.self_modulate = Color.WHITE
				CRUSHHOUR_lives_counter.self_modulate = Color.WHITE
				elim_race_pos.self_modulate = Color.WHITE
				ui_sounds_manager.set_looping_audio_volume(eliminatorNextVictimAlarm, -100.0, 1.0)
			camera_pos_last_frame = GlobalVariables.currentActiveCamera.global_position
		if player_XP_counter:
			player_XP_counter.text = "XP: " + str(GlobalVariables.current_player_XP)
	if drift_mode_active and not GlobalVariables.game_paused:
		drift_score_counter_text.text = "DRIFT! +%d XP\n" %currentDriftScore
		drift_score_timer += get_physics_process_delta_time() * Engine.time_scale
		currentDriftScore += 1
		if drift_score_timer >= 3.0 and drift_score_timer < 3.1:
			drift_score_multiplier_text_animator.enable_visibility_animated()
			drift_score_multiplier_text.text = "GOOD DRIFT!"
		elif drift_score_timer >= 6.0 and drift_score_timer < 6.1:
			drift_score_multiplier_text_animator.enable_visibility_animated()
			drift_score_multiplier_text.text = "GREAT DRIFT!"
		elif drift_score_timer >= 9.0 and drift_score_timer < 9.1:
			drift_score_multiplier_text_animator.enable_visibility_animated()
			drift_score_multiplier_text.text = "INCREDIBLE DRIFT!"
		elif drift_score_timer >= 12.0 and drift_score_timer < 12.1:
			drift_score_multiplier_text_animator.enable_visibility_animated()
			drift_score_multiplier_text.text = "INSANE DRIFTING!"
	if (Input.is_action_just_released("hide_gui") and not eventRewardsScreen.visible):
		if not gui_hidden_flag:
			last_focused_UI_element = get_viewport().gui_get_focus_owner()
		elif last_focused_UI_element:
			last_focused_UI_element.call_deferred("grab_focus")
		GUI_Container.visible = not GUI_Container.visible
		gui_hidden_flag = not gui_hidden_flag
	set_boostbar_fill_states(targetVehicle.boosting, clamp(targetVehicle.boostTemp, 0.0, 100.0), 1.0, 1.0, 10.0)
	handle_dirt_splatter_effects()
	if FPS_counter_label:
		var last_rival_name: String = targetVehicle.last_rival_racer.driverNickame if targetVehicle.last_rival_racer != null else "-"
		var current_rival_name: String = targetVehicle.rival_racer.driverNickame if targetVehicle.rival_racer != null else "-"
		var current_rival_vuln_forcing_time: String = ("%.2f" %targetVehicle.last_rival_racer.vulnerability_forcing_timer) if targetVehicle.last_rival_racer != null else "-"
		var current_rival_vuln_state: String = ("%s" %targetVehicle.rival_racer.vulnerable) if targetVehicle.rival_racer != null else "-"
		var string_format: String = ("FPS: %.1f" %Engine.get_frames_per_second()) + "\n" + ("MPH: %.0f" %targetVehicle.current_speed()) + "\n" + ("CURRENT RIVAL: %s" %current_rival_name) + "\n" + ("LAST RIVAL: %s" %last_rival_name) + "\n" + "-----------------------------------------------------" + "\n" + ("YOUR VULNERABLE FORCING TIME: %.2f" %targetVehicle.vulnerability_forcing_timer) + "\n" + ("CURRENT RIVAL VULNERABLE FORCING TIME: %s" %current_rival_vuln_forcing_time) + "\n" + "-----------------------------------------------------" + "\n" + ("YOUR VULNERABILITY: %s" %targetVehicle.vulnerable) + "\n" + ("CURRENT RIVAL VULNERABILITY: %s" %current_rival_vuln_state) + "\n" + ("YOUR RACE POSITION: %d" %GlobalVariables.player_race_pos) + "\n" + ("YOUR LAP SCORE: %.0f" %targetVehicle.lap_score) + "\n" + ("YOUR LAP PROGRESS: %.2f" %targetVehicle.my_pos) + "\n" + ("YOUR RACE PROGRESS: %.2f" % (targetVehicle.current_race_progress)) + "\n" + ("WRONG WAY TIMER: %.2f" % (targetVehicle.wrongway_timer)) + "\n" + ("WRONG WAY: %s" %targetVehicle.wrong_way) + "\n" + ("CURRENT TIME SCALE: %s" % (Engine.time_scale))
		FPS_counter_label.text = string_format
	if (AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SecondMaster")) <= 0.05 and not GlobalVariables.game_paused):
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SecondMaster"), lerp(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SecondMaster")), GlobalVariables.master_sound_volume_db, delta))
	_handle_game_pausing()
	_handle_gamemode_UI()
	_handle_event_finish_criteria()
	pass
var vehicle_wreck_state_handled: bool = false
func _handle_vehicle_wrecking_UI():
	GlobalVariables.player_respawn_wait_complete = false
	GlobalVariables.playerWrecked = true
	can_respawn_notification.visible = false
	if vehicle_wreck_state_handled: return
	GameplayUI.disable_visibility_animated()
	boostBarGraphic.disable_visibility_animated()
	if not GlobalVariables.current_event_finished and not GlobalVariables.game_paused:
		WreckedScreen.enable_visibility_animated()
	GlobalVariables.total_player_wrecks += 1
	vehicle_wreck_state_handled = true
	await get_tree().create_timer(3.0, true, false, true).timeout
	GlobalVariables.player_respawn_wait_complete = true
	can_respawn_notification.visible = true
	pass
func _handle_vehicle_wreck_reset_UI():
	GlobalVariables.playerWrecked = false
	if not vehicle_wreck_state_handled: return
	WreckedScreen.disable_visibility_animated()
	if !targetVehicle.boostChargingTimer > 0.01:
		BoostChargingBar.visible = false
	if not GlobalVariables.current_event_finished:
		GameplayUI.enable_visibility_animated()
		if targetVehicle.boostChargingTimer <= 0.01:
			boostBarGraphic.enable_visibility_animated()
		currentlyActiveUIpanel.enable_visibility_animated()
	vehicle_wreck_state_handled = false
	pass
func handle_event_logic():
	if not targetVehicle == null:
		eventRewardsScreen.populate_summary_text(eventObjectivesText.text)
		boostBarGraphic.disable_visibility_animated()
		GameplayUI.disable_visibility_animated()
		WreckedScreen.visible = false
		menuMusic.audio_player.stream_paused = false
		GUI_Container.visible = true
		eventRewardsScreen.populate_event_result_text(targetVehicleRacePos)
		update_player_event_stats_text(targetVehicleRacePos)
		_handle_event_passing_criteria(targetVehicleRacePos)
		await get_tree().process_frame
		eventRewardsScreen.visible = true
		if not GlobalVariables.current_gamemode == 3 and not GlobalVariables.current_gamemode == 4:
			targetVehicle.input_controller.inputType = 1
		elif (GlobalVariables.current_gamemode == 3 or GlobalVariables.current_gamemode == 4) and targetVehicle.lives_left > 0:
			targetVehicle.input_controller.inputType = 1
		else:
			targetVehicle.input_controller.inputType = 4
	pass
func show_event_conclusion_screen() -> void:
	eventRewardsScreen.disable_visibility_animated()
	RaceOverScreen.enable_visibility_animated()
	if (not current_pass or not current_dom) and (passed or dominated):
		if passed and not dominated and not current_pass and not current_dom:
			GlobalVariables.current_player_XP += GlobalVariables.current_event_pass_criteria["XP_reward"]
			GlobalVariables.set_state(GlobalVariables.current_event_ID, GlobalVariables.current_zone, true, true, false)
		elif dominated and not current_dom and not current_pass:
			GlobalVariables.current_player_XP += GlobalVariables.current_event_domination_criteria["XP_reward"]
			GlobalVariables.set_state(GlobalVariables.current_event_ID, GlobalVariables.current_zone, true, true, true)
		elif dominated and not current_dom and current_pass:
			GlobalVariables.current_player_XP += 20000
			GlobalVariables.set_state(GlobalVariables.current_event_ID, GlobalVariables.current_zone, true, true, true)
		else:
			print("You dominated this event before, but now you only PASSED; your progress for this event will not be overwritten")
	else:
		if current_pass and not current_dom:
			print("You failed this event, but passed before, without dominating. Your progress will not be overwritten")
		elif current_dom:
			print("You failed this event, but dominated it before. Your progress will not be overwritten")
		else:
			print("You failed this event, try again!")
func update_player_event_stats_text(playerFinishPos: int) -> void:
	if (GlobalVariables.current_gamemode == 0 or GlobalVariables.current_gamemode == 1):
		if (playerFinishPos == 1):
			eventFinishStatsText.text = "1st PLACE"
		elif (playerFinishPos == 2):
			eventFinishStatsText.text = "2nd PLACE"
		elif (playerFinishPos == 3):
			eventFinishStatsText.text = "3rd PLACE"
		elif playerFinishPos != 0:
			eventFinishStatsText.text = str(playerFinishPos) + "th PLACE"
		elif playerFinishPos == 0:
			eventFinishStatsText.text = "ELIMINATED"
		if passed or dominated:
			if playerFinishPos == 1:
				eventPassFailText.text = "YOU WON!"
			elif playerFinishPos > 1 and passed:
				eventPassFailText.text = "EVENT PASSED!"
			else:
				eventPassFailText.text = "EVENT FAILED!"
		else:
			eventPassFailText.text = "EVENT FAILED!"
	elif (GlobalVariables.current_gamemode == 2):
		if (targetVehicle.no_gates_passed >= raceManager.no_gates):
			if (passed or dominated):
				eventPassFailText.text = "EVENT PASSED!"
			else:
				eventPassFailText.text = "EVENT FAILED!"
		else:
			eventPassFailText.text = "EVENT FAILED!"
		eventFinishStatsText.text = "TIME: " + ("%.1f" %GlobalVariables.event_time_left)
	elif (GlobalVariables.current_gamemode == 3):
		if (targetVehicle.lives_left <= 0):
			eventPassFailText.text = "TOTALLED!"
		elif ( (passed or dominated) and targetVehicle.lives_left >= 1):
			eventPassFailText.text = "EVENT PASSED!"
		else:
			eventPassFailText.text = "EVENT FAILED!"
		eventFinishStatsText.text = str(targetVehicle.takedowns) + " TAKEDOWNS"
	elif (GlobalVariables.current_gamemode == 4):
		if (targetVehicle.lives_left <= 0):
			eventPassFailText.text = "TOTALLED!"
		elif ( (passed or dominated) and targetVehicle.lives_left >= 1):
			eventPassFailText.text = "EVENT PASSED!"
		else:
			eventPassFailText.text = "EVENT FAILED!"
		eventFinishStatsText.text = str(targetVehicle.curr_lap) + " LAPS"
	elif (GlobalVariables.current_gamemode == 5):
		if (playerFinishPos == 1 and not passed and not dominated):
			eventPassFailText.text = "TIME EXCEEDED"
			eventFinishStatsText.text = "1st PLACE"
		elif (playerFinishPos == 1 and (passed or dominated)):
			eventPassFailText.text = "RIVAL DOMINATED!"
			eventFinishStatsText.text = "1st PLACE"
		else:
			eventPassFailText.text = "YOU LOST!"
			eventFinishStatsText.text = "2nd PLACE"
func take_screenshot():
	photo_mode_UI.visible = false
	game_watermark.visible = true
	await get_tree().create_timer(0.25, true, false, true).timeout
	var image: Image = get_viewport().get_texture().get_image()
	var timestamp = Time.get_datetime_string_from_system().replace(":", "_")
	var storage_folder = DirAccess.make_dir_recursive_absolute(GlobalVariables.SCREENSHOT_FILE_PATH)
	if storage_folder == OK:
		var path = GlobalVariables.SCREENSHOT_FILE_PATH + "screenshot_" + timestamp + ".png"
		var err = image.save_png(path)
		if err == OK:
			photo_mode_picture_status_text.text = "PHOTO SAVED SUCCESSFULLY!"
			await get_tree().create_timer(2.0, true, false, true).timeout
			photo_mode_picture_status_text.text = ""
		else:
			photo_mode_picture_status_text.text = "FAILED TO SAVE PHOTO"
			await get_tree().create_timer(2.0, true, false, true).timeout
			photo_mode_picture_status_text.text = ""
		photo_mode_UI.visible = true
		game_watermark.visible = false
		print("Screenshot saved to: ", path)
	else:
		photo_mode_picture_status_text.text = "DIRECTORY ERROR - COULDN'T SAVE PHOTO"
		await get_tree().create_timer(2.0, true, false, true).timeout
		photo_mode_picture_status_text.text = ""
		return
func _on_retry_button_pressed() -> void:
	pass
