extends AnimatedUIController
class_name EventObjectivesSummaryScreenController
@export var previous_screen: String = "event rewards"
@export var objectives_summary_text: RichTextLabel
func populate_summary_text(desired_text: String) -> void:
	objectives_summary_text.text = desired_text
func _input(event: InputEvent) -> void:
	if not visible: return
	if event.is_action_pressed("ui_cancel"):
		show_event_rewards_screen()
func show_event_rewards_screen():
	request_transition.emit(previous_screen)
