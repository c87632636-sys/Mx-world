extends AnimatedUIController
@export var previous_screen: String = "options"
func open_previous_screen():
	request_transition.emit(previous_screen)
func _input(event: InputEvent) -> void:
	if not visible:
		return
	elif Input.is_action_just_pressed("ui_cancel"):
		request_transition.emit(previous_screen)
		play_button_cancel_sound.emit()
