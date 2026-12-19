extends AnimatedUIController
@export var next_menu_transition_name: String = "main menu"
func _open_main_menu():
	request_transition.emit(next_menu_transition_name)
