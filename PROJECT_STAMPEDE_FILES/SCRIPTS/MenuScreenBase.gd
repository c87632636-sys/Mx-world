extends Control
class_name MenuScreenBase
signal request_transition(target_menu: String)
func enter(data: Dictionary):
	visible = true
	play_enter_animation(data)
func exit():
	await play_exit_animation()
	visible = false
func play_enter_animation(data):
	pass
func play_exit_animation():
	pass
