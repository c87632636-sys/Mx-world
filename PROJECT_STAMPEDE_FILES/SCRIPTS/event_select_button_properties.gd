extends TextureButton
class_name event_select_button_properties
const EVENT_PASS_COLOR: Color = Color.DEEP_SKY_BLUE
const EVENT_UNLOCKED_COLOR: Color = Color.WHITE
const EVENT_DOMINATED_COLOR: Color = Color.MAGENTA
const EVENT_LOCKED_COLOR: Color = Color.WEB_GRAY
enum TrackDirection
{Forward = 0, Reverse = 1}
enum EventTypeSelection
{Race = 0, Eliminator = 1, GateChaser = 2, Destroyer = 3, CrushHour = 4, OneOnOne = 5}
var event_unlocked: bool = false
var event_passed: bool = false
var event_dominated: bool = false
@export var button_animation_control: AnimationComponent
@export var unlocked_by_default: bool = false
@export var current_zone: String = "mesa"
@export var event_ID: String
@export var scene_path: String
@export var event_name: String
@export var eventThumbnail: Texture2D
@export_multiline var event_domination_additional_requirements: String
@export_multiline var event_passing_additional_rewards: String
@export_multiline var event_domination_additional_rewards: String
@export var AI_difficulty: int = 0
@export var trackDirection: TrackDirection = TrackDirection.Forward
@export var chosenGamemode: EventTypeSelection = EventTypeSelection.Race
@export var numOpponentRacers: int = 11
@export_category ("EVENT UNLOCKABLES")
@export var banned_vehicle_classes: Array[String]
@export var unlockableVehicles: unlockableVehiclePackage
@export var unlockableLiveries: Array[unlockableVehicleLiveryTexture]
@export var unlockableBodykits: Array[UnlockableVehicleBodykitPreset]
@export var event_passing_requirements: Dictionary = {"time_to_beat": 100000000.0, "wreck_limit": 9999999, "min_time_left": -1.0, "min_takedown_count": -1, "min_finishing_position": 999, "min_laps_complete": -1, "min_distance_drifted": -1.0, "XP_reward": 80000,}
@export var event_domination_requirements: Dictionary = {"time_to_beat": 100000000.0, "wreck_limit": 9999999, "min_time_left": -1.0, "min_takedown_count": -1, "min_finishing_position": 999, "min_laps_complete": -1, "min_distance_drifted": -1.0, "XP_reward": 100000,}
@export var event_domination_reward_bag: Dictionary = {"retry_ticket_reward": 0, "upgrade_token_reward": 0}
@export_category ("RACE EVENT PARAMS")
var RACE_pos_pass: int = 3
@export var RACE_no_laps: int = 3
@export_category ("ELIMINATOR EVENT PARAMS")
var ELIM_pos_pass: int = 5
@export var ELIM_start_time: float = 15
@export var ELIM_time_increment: float = 10.0
@export_category ("GATE CHASER EVENT PARAMS")
@export var GATE_CHASE_start_time: float = 15
@export_category ("DESTROYER EVENT PARAMS")
var DEST_takedowns_pass: int = 10
@export var DEST_starting_lives: int = 3
@export var DEST_starting_time: float = 60
@export var DEST_takedown_time_bonus: float = 20
@export_category ("CRUSH HOUR EVENT PARAMS")
var CRUSHHOUR_laps_pass: int = 5
@export var CRUSHHOUR_starting_lives: int = 3
@export var CRUSHHOUR_starting_time: float = 30
@export var CRUSHHOUR_takedown_time_bonus: float = 20
@export_category ("BOSS BATTLE (SPEED/AGGRESSION) EVENT PARAMS")
@export var boss_name: String = "BOSS RACER"
var One_on_one_pass_lap_time: float = 70.0
@export var boss_battle_laps: int = 2
var aggression_boss_battle_target_laps: int = 5
@export var aggression_boss_battle_starting_time: float = 40.0
@export var aggression_boss_battle_lap_time_bonus: float = 30.0
@export var aggression_boss_battle_takedown_time_bonus: float = 10.0
@export var next_tier_events: Array[event_select_button_properties]
@export var prev_tier_events: Array[event_select_button_properties]
var TRACK_DIR_STR: String:
	get:
		match trackDirection:
			0:
				return "F"
			1:
				return "R"
			_:
				return "?"
var VENUE_TYPE_STRING_RACE: String:
	get:
		match chosenGamemode:
			0:
				return "[color=#ffd000]VENUE TYPE [/color]\nRACE (%s) / %d LAPS / %d OPPONENTS\n" % [TRACK_DIR_STR, RACE_no_laps, numOpponentRacers]
			1:
				return "[color=#ffd000]VENUE TYPE [/color]\nELIMINATOR (%s) / %.0f SECONDS / %d OPPONENTS\n" % [TRACK_DIR_STR, ELIM_time_increment, numOpponentRacers]
			2:
				return "[color=#ffd000]VENUE TYPE [/color]\nGATE CHASER (%s) / %.1f SECOND START TIME\n" % [TRACK_DIR_STR, GATE_CHASE_start_time]
			3:
				return "[color=#ffd000]VENUE TYPE [/color]\nDESTROYER (%s) / %.d LIVES / %d OPPONENTS\n" % [TRACK_DIR_STR, DEST_starting_lives, numOpponentRacers]
			4:
				return "[color=#ffd000]VENUE TYPE [/color]\nCRUSH HOUR (%s) / %.d LIVES / %d OPPONENTS\n" % [TRACK_DIR_STR, CRUSHHOUR_starting_lives, numOpponentRacers]
			4:
				return "[color=#ffd000]VENUE TYPE [/color]\n1 ON 1 RACE (%s) / RIVAL : %s / %d LAPS\n" % [TRACK_DIR_STR, boss_name, boss_battle_laps]
			5:
				return "[color=#ffd000]VENUE TYPE [/color]\nBATTLE RACE (%s) / RIVAL : %s / %.0f SECONDS STARTING\n" % [TRACK_DIR_STR, boss_name, aggression_boss_battle_starting_time]
			_:
				return "[color=#ffd000]VENUE TYPE [/color]\nUNKNOWN EVENT TYPE\n"
var PASSING_STRING: String:
	get:
		match chosenGamemode:
			0:
				match event_passing_requirements["min_finishing_position"]:
					1:
						return "[color=#ffd000]PASSING CRITERIA [/color]\n1st PLACE\n"
					2:
						return "[color=#ffd000]PASSING CRITERIA [/color]\n2nd PLACE OR BETTER\n"
					3:
						return "[color=#ffd000]PASSING CRITERIA [/color]\n3rd PLACE OR BETTER\n"
					_:
						return "[color=#ffd000]PASSING CRITERIA [/color]\nFINISH IN THE TOP %s\n" %event_passing_requirements["min_finishing_position"]
			1:
				match event_passing_requirements["min_finishing_position"]:
					1:
						return "[color=#ffd000]PASSING CRITERIA [/color]\n1st PLACE\n"
					2:
						return "[color=#ffd000]PASSING CRITERIA [/color]\n2nd PLACE OR BETTER\n"
					3:
						return "[color=#ffd000]PASSING CRITERIA [/color]\n3rd PLACE OR BETTER\n"
					_:
						return "[color=#ffd000]PASSING CRITERIA [/color]\nFINISH IN THE TOP %s\n" %event_passing_requirements["min_finishing_position"]
			2:
				return "[color=#ffd000]PASSING CRITERIA [/color]\n%.1f SECONDS OR BETTER\n" %event_passing_requirements["min_time_left"]
			3:
				return "[color=#ffd000]PASSING CRITERIA [/color]\n%d TAKEDOWNS OR HIGHER\n" %event_passing_requirements["min_takedown_count"]
			4:
				return "[color=#ffd000]PASSING CRITERIA [/color]\n%d LAPS OR HIGHER\n" %event_passing_requirements["min_laps_complete"]
			5:
				return "[color=#ffd000]PASSING CRITERIA [/color]\n%d 1st PLACE + %s (TIME TO BEAT) \n" %event_passing_requirements["time_to_beat"]
			6:
				return "[color=#ffd000]PASSING CRITERIA [/color]\n%d LAPS TO BEAT RIVAL\n" %event_passing_requirements["min_laps_complete"]
			_:
				return "[color=#ffd000]PASSING CRITERIA [/color]\nUNKNOWN PASSING CRITERIA\n"
var DOMINATION_STRING: String:
	get:
		match chosenGamemode:
			0:
				match event_domination_requirements["min_finishing_position"]:
					1:
						return "[color=#ffd000]DOMINATION CRITERIA [/color]\n1st PLACE " + event_domination_additional_requirements + "\n"
					2:
						return "[color=#ffd000]DOMINATION CRITERIA [/color]\n2nd PLACE OR BETTER " + event_domination_additional_requirements + "\n"
					3:
						return "[color=#ffd000]DOMINATION CRITERIA [/color]\n3rd PLACE OR BETTER " + event_domination_additional_requirements + "\n"
					_:
						return "[color=#ffd000]DOMINATION CRITERIA [/color]\nFINISH IN THE TOP %s " %event_domination_requirements["min_finishing_position"] + event_domination_additional_requirements + "\n"
			1:
				match event_domination_requirements["min_finishing_position"]:
					1:
						return "[color=#ffd000]DOMINATION CRITERIA [/color]\n1st PLACE " + event_domination_additional_requirements + "\n"
					2:
						return "[color=#ffd000]DOMINATION CRITERIA [/color]\n2nd PLACE OR BETTER " + event_domination_additional_requirements + "\n"
					3:
						return "[color=#ffd000]DOMINATION CRITERIA [/color]\n3rd PLACE OR BETTER " + event_domination_additional_requirements + "\n"
					_:
						return "[color=#ffd000]DOMINATION CRITERIA [/color]\nFINISH IN THE TOP %s " %event_domination_requirements["min_finishing_position"] + event_domination_additional_requirements + "\n"
			2:
				return "[color=#ffd000]DOMINATION CRITERIA [/color]\n%.1f SECONDS OR BETTER " %event_domination_requirements["min_time_left"] + event_domination_additional_requirements + "\n"
			3:
				return "[color=#ffd000]DOMINATION CRITERIA [/color]\n%d TAKEDOWNS OR HIGHER " %event_domination_requirements["min_takedown_count"] + event_domination_additional_requirements + "\n"
			4:
				return "[color=#ffd000]DOMINATION CRITERIA [/color]\n%d LAPS OR HIGHER " %event_domination_requirements["min_laps_complete"] + event_domination_additional_requirements + "\n"
			5:
				return "[color=#ffd000]DOMINATION CRITERIA [/color]\n%d 1st PLACE + %s (TIME TO BEAT) " %event_domination_requirements["time_to_beat"] + event_domination_additional_requirements + "\n"
			6:
				return "[color=#ffd000]DOMINATION CRITERIA [/color]\n%d LAPS TO BEAT RIVAL " %event_domination_requirements["min_laps_complete"] + event_domination_additional_requirements + "\n"
			_:
				return "[color=#ffd000]DOMINATION CRITERIA [/color]\nUNKNOWN DOMINATION CRITERIA " + event_domination_additional_requirements + "\n"
var REWARDS_STRING: String:
	get:
		return "[color=#ffd000]POTENTIAL REWARDS [/color]\n%d XP FOR PASSING %s\n%d XP FOR DOMINATING %s" % [event_passing_requirements["XP_reward"], event_passing_additional_rewards, event_domination_requirements["XP_reward"], event_domination_additional_rewards]
func update_button_visuals():
	if event_unlocked:
		if event_passed and not event_dominated:
			button_animation_control.initial_color = EVENT_PASS_COLOR
			button_animation_control.hover_color = EVENT_PASS_COLOR
			self_modulate = EVENT_PASS_COLOR
		elif event_dominated:
			button_animation_control.initial_color = EVENT_DOMINATED_COLOR
			button_animation_control.hover_color = EVENT_DOMINATED_COLOR
			self_modulate = EVENT_DOMINATED_COLOR
		else:
			button_animation_control.initial_color = EVENT_UNLOCKED_COLOR
			button_animation_control.hover_color = EVENT_UNLOCKED_COLOR
			self_modulate = EVENT_UNLOCKED_COLOR
	else:
		self_modulate = EVENT_LOCKED_COLOR
	pass
func _ready() -> void:
	button_animation_control = get_child(0) as AnimationComponent
	visibility_changed.connect(update_button_state)
	focus_entered.connect(on_hover_button)
	if event_ID == "":
		event_ID = name.strip_edges()
var initialized: bool = false
var previously_saved_event_data: Dictionary
func initialize_states():
	previously_saved_event_data = GlobalVariables.get_state(current_zone, event_ID)
	if not previously_saved_event_data.is_empty():
		event_unlocked = unlocked_by_default or previously_saved_event_data["unlocked"] or previously_saved_event_data["dominated"]
		event_passed = previously_saved_event_data["passed"] as bool
		event_dominated = previously_saved_event_data["dominated"] as bool
	else:
		event_unlocked = unlocked_by_default
		event_passed = false
		event_dominated = false
		print("no save state found for node: " + event_ID + ", new state created. ")
	pass
func update_button_state() -> void:
	initialize_states()
	mark_passed()
	disabled = not event_unlocked
	update_button_visuals()
	pass
func on_hover_button() -> void:
	GlobalVariables.currentEventTreeNodePos = global_position
func _on_pressed() -> void:
	GlobalVariables.previously_saved_event_data = previously_saved_event_data
	GlobalVariables.current_event_passing_unlockable_rewards = {}
	GlobalVariables.current_event_domination_unlockable_rewards = event_domination_reward_bag
	GlobalVariables.current_event_unlockable_vehicles = unlockableVehicles
	GlobalVariables.currentTrackThumbnail = eventThumbnail
	GlobalVariables.AI_difficulty = AI_difficulty
	GlobalVariables.most_recent_event_passed = false
	GlobalVariables.current_scene_path = scene_path
	GlobalVariables.current_gamemode = (chosenGamemode as int)
	GlobalVariables.current_zone = current_zone
	GlobalVariables.current_event_ID = event_ID
	GlobalVariables.current_event_title = event_name
	GlobalVariables.current_event_description = VENUE_TYPE_STRING_RACE + PASSING_STRING + DOMINATION_STRING + REWARDS_STRING
	GlobalVariables.current_event_pass_criteria = event_passing_requirements
	GlobalVariables.current_event_domination_criteria = event_domination_requirements
	match chosenGamemode:
		0:
			GlobalVariables.num_laps_race = RACE_no_laps
			GlobalVariables.RACE_pos_pass = RACE_pos_pass
		1:
			GlobalVariables.elimination_start_time = ELIM_start_time
			GlobalVariables.storedEventStartTime = ELIM_start_time
			GlobalVariables.ELIM_pos_pass = ELIM_pos_pass
		2:
			GlobalVariables.event_time_left = GATE_CHASE_start_time
			GlobalVariables.storedEventStartTime = GATE_CHASE_start_time
			GlobalVariables.GATECHASE_final_time_pass = event_passing_requirements["min_time_left"]
		3:
			GlobalVariables.DEST_takedowns_pass = DEST_takedowns_pass
			GlobalVariables.DEST_takedownTimeBonus = DEST_takedown_time_bonus
			GlobalVariables.event_time_left = DEST_starting_time
			GlobalVariables.storedEventStartTime = DEST_starting_time
			GlobalVariables.startingLives = DEST_starting_lives
		4:
			GlobalVariables.CRUSHHOUR_laps_pass = CRUSHHOUR_laps_pass
			GlobalVariables.CRUSHHOUR_takedownTimeBonus = CRUSHHOUR_takedown_time_bonus
			GlobalVariables.event_time_left = CRUSHHOUR_starting_time
			GlobalVariables.storedEventStartTime = CRUSHHOUR_starting_time
			GlobalVariables.startingLives = CRUSHHOUR_starting_lives
		5:
			GlobalVariables.event_time_left = One_on_one_pass_lap_time
			GlobalVariables.storedEventStartTime = One_on_one_pass_lap_time
			GlobalVariables.num_laps_bossbattle = boss_battle_laps
	pass
func all_children_passed() -> bool:
	for child: event_select_button_properties in prev_tier_events:
		if child.event_passed == false:
			return false
	return true
func mark_passed():
	for parent: event_select_button_properties in next_tier_events:
		var children_passed = parent.all_children_passed()
		if parent.event_unlocked == false and children_passed:
			parent.event_unlocked = true
