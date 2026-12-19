extends AnimatedUIController
class_name EventRewardsScreen
signal proceed_to_event_conclusion_screen
signal event_passed
signal event_failed
signal event_dominated
@export var contender_results_screen: String = "contender results"
@export var event_objectives_sumamry_screen: String = "objectives screen"
@export var festival_rank_progress_screen: String = "festival rank progress"
@export var rewardNotificationBoxContainer: Control
@export var player_event_result_text: Label
@export var pass_splatter_banner: Control
@export var fail_splatter_banner: Control
@export var dominate_splatter_banner: Control
@export var reward_notifications_display_delay_time: float = 1.0
@export var delay_between_each_reward_notification: float = 0.2
@export var event_reward_notification_box: PackedScene
func _ready() -> void:
	rewards_notifications_populated = false
	can_navigate_to_new_screen = false
	call_deferred("setup_signals")
func _input(event: InputEvent) -> void:
	if not visible: return
	if event.is_action_pressed("ui_toggle_race_results_screen"):
		show_contender_results()
	elif event.is_action_pressed("ui_accept"):
		transition_to_event_conclusion_screen()
	elif event.is_action_pressed("ui_hide_gameplay_objectives"):
		transition_to_event_objectives_summary_screen()
func transition_to_event_conclusion_screen() -> void:
	proceed_to_event_conclusion_screen.emit()
	disable_visibility_animated()
func transition_to_event_objectives_summary_screen() -> void:
	request_transition.emit(event_objectives_sumamry_screen)
func show_contender_results():
	request_transition.emit(contender_results_screen)
func show_festival_progress_screen():
	request_transition.emit(festival_rank_progress_screen)
func setup_signals() -> void:
	visibility_changed.connect(on_visibility_changed)
func populate_event_result_text(_playerFinishPos: int) -> void:
	player_event_result_text.text = generate_player_event_finish_stats_text(_playerFinishPos)
func on_visibility_changed() -> void:
	if visible:
		can_navigate_to_new_screen = false
		call_deferred("play_banner_animation")
var can_navigate_to_new_screen: bool
func play_banner_animation() -> void:
	if GlobalVariables.most_recent_event_passed and not GlobalVariables.most_recent_event_dominated:
		event_passed.emit()
		pass_splatter_banner.visible = true
		fail_splatter_banner.visible = false
		dominate_splatter_banner.visible = false
	elif GlobalVariables.most_recent_event_passed and GlobalVariables.most_recent_event_dominated:
		event_dominated.emit()
		pass_splatter_banner.visible = false
		fail_splatter_banner.visible = false
		dominate_splatter_banner.visible = true
	else:
		event_failed.emit()
		pass_splatter_banner.visible = false
		fail_splatter_banner.visible = true
		dominate_splatter_banner.visible = false
	populate_reward_notifcations()
var rewards_notifications_populated: bool
func generate_player_event_finish_stats_text(playerFinishPos: int) -> String:
	print("player finishing position: %d" %playerFinishPos)
	var final_text: String = ""
	var targetVehicle: VehicleController = GlobalVariables.player_vehicle_in_scene
	if (GlobalVariables.current_gamemode == 0 or GlobalVariables.current_gamemode == 1):
		if (playerFinishPos == 1):
			final_text = "1st PLACE!"
		elif (playerFinishPos == 2):
			final_text = "2nd PLACE"
		elif (playerFinishPos == 3):
			final_text = "3rd PLACE"
		elif playerFinishPos != 0:
			final_text = str(playerFinishPos) + "th PLACE"
		elif playerFinishPos == 0:
			final_text = "ELIMINATED"
	elif (GlobalVariables.current_gamemode == 2):
		final_text = "TIME: " + ("%.1f SEC" %GlobalVariables.event_time_left)
	elif (GlobalVariables.current_gamemode == 3):
		final_text = str(targetVehicle.takedowns) + " TAKEDOWNS"
	elif (GlobalVariables.current_gamemode == 4):
		final_text = str(targetVehicle.curr_lap) + " LAPS"
	elif (GlobalVariables.current_gamemode == 5):
		if (playerFinishPos == 1 and not GlobalVariables.most_recent_event_passed):
			final_text = "TIME EXCEEDED"
		elif (playerFinishPos == 1 and (GlobalVariables.most_recent_event_passed or GlobalVariables.most_recent_event_dominated)):
			final_text = "1st PLACE!"
		else:
			final_text = "BATTLE LOST!"
	else:
		final_text = "N/A"
	return final_text
func populate_reward_notifcations() -> void:
	var current_event_states: Dictionary = GlobalVariables.get_state(GlobalVariables.current_zone, GlobalVariables.current_event_ID)
	var passed: bool = current_event_states.get("passed", false)
	var dominated: bool = current_event_states.get("dominated", false)
	if current_event_states.is_empty():
		push_error("event %s in zone %s does not have any valid event storage data!" % [GlobalVariables.current_event_ID, GlobalVariables.current_zone])
	if not rewards_notifications_populated:
		if GlobalVariables.most_recent_event_passed and not GlobalVariables.most_recent_event_dominated:
			if GlobalVariables.current_event_pass_criteria.is_empty() or passed:
				create_new_event_reward_notification_box("NO NEW REWARDS EARNED", "")
				rewards_notifications_populated = true
				return
			create_new_event_reward_notification_box("XP BONUS", "%d" %GlobalVariables.current_event_pass_criteria["XP_reward"], delay_between_each_reward_notification)
		elif GlobalVariables.most_recent_event_dominated:
			if GlobalVariables.current_event_domination_criteria.is_empty() or dominated or GlobalVariables.current_event_domination_unlockable_rewards.is_empty():
				create_new_event_reward_notification_box("NO NEW REWARDS EARNED", "")
				rewards_notifications_populated = true
				return
			if !passed:
				create_new_event_reward_notification_box("XP BONUS", "%d" %GlobalVariables.current_event_domination_criteria["XP_reward"], delay_between_each_reward_notification)
			else:
				create_new_event_reward_notification_box("XP BONUS", "%d" % 20000)
			create_new_event_reward_notification_box("RETRY TICKETS EARNED", "%d" %GlobalVariables.current_event_domination_unlockable_rewards["retry_ticket_reward"], delay_between_each_reward_notification)
			create_new_event_reward_notification_box("UPGRADE TOKENS EARNED", "%d" %GlobalVariables.current_event_domination_unlockable_rewards["upgrade_token_reward"], delay_between_each_reward_notification)
			if GlobalVariables.current_event_unlockable_vehicles != null:
				var unlocked_vehicle_pack: unlockableVehiclePackage = GlobalVariables.current_event_unlockable_vehicles
				var working_dictionary: Dictionary = GlobalVariables.current_event_unlockable_vehicles.vehicle_unlock_keys
				for unlocked_vehicle_name: String in working_dictionary.keys():
					var vehicle_class_id: int = working_dictionary[unlocked_vehicle_name]
					if GlobalVariables.check_vehicle_unlocked_state(vehicle_class_id, unlocked_vehicle_name):
						continue
					create_new_event_reward_notification_box("NEW RIDE UNLOCKED!", "%s" %unlocked_vehicle_name, delay_between_each_reward_notification)
		else:
			create_new_event_reward_notification_box("NO REWARDS", "")
	rewards_notifications_populated = true
func create_new_event_reward_notification_box(reward_name: String, reward_qty: String, wait_time: float = 0.0) -> void:
	var res: Resource = load(event_reward_notification_box.resource_path)
	var new_instance: Control = res.instantiate() as PostRaceAwardsBox
	await get_tree().create_timer(wait_time).timeout
	rewardNotificationBoxContainer.add_child(new_instance)
	new_instance.populate_reward_text(reward_name, reward_qty)
