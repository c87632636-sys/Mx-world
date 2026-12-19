extends AnimatedUIController
@export var previous_screen: String = "event rewards"
@export var NotificationBoxContainer: Control
@export var racer_result_notification_box: PackedScene
func create_new_racer_result_notification_box(finish_pos: int, racer_name: String, racer_clan: String, finishTime: float) -> void:
	var res: Resource = load(racer_result_notification_box.resource_path)
	var new_instance: Control = res.instantiate() as RacerFinishInfoBox
	NotificationBoxContainer.add_child(new_instance)
	new_instance.populate_racer_event_finish_info_text(finish_pos, racer_name, racer_clan, finishTime)
func _input(event: InputEvent) -> void:
	if not visible: return
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		show_event_rewards_screen()
func show_event_rewards_screen():
	request_transition.emit(previous_screen)
