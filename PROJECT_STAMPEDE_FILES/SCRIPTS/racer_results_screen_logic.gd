extends AnimatedUIController
class_name RacerResultsScreenController
@export var previous_screen: String = "event rewards"
@export var NotificationBoxContainer: Control
@export var racer_result_notification_box: PackedScene
@export var player_results_color: Color = Color.GOLD
func create_new_racer_result_notification_box(finish_pos: int, racer_name: String, racer_clan: String, finishTime: float) -> void:
	var res: Resource = load(racer_result_notification_box.resource_path)
	var new_instance: Control = res.instantiate() as RacerFinishInfoBox
	await get_tree().process_frame
	NotificationBoxContainer.add_child(new_instance)
	await get_tree().process_frame
	if racer_name == GlobalVariables.playerName:
		new_instance.modulate = player_results_color
	new_instance.populate_racer_event_finish_info_text(finish_pos, racer_name, racer_clan, finishTime)
func _input(event: InputEvent) -> void:
	if not visible: return
	if event.is_action_pressed("ui_cancel"):
		show_event_rewards_screen()
func show_event_rewards_screen():
	request_transition.emit(previous_screen)
