extends Control
class_name options_screen
@export var screen_name: String
@export var first_focus_element: Control
func _ready() -> void:
	call_deferred("setup_signals")
func setup_signals() -> void:
	visibility_changed.connect(on_visibility_changed)
func on_visibility_changed() -> void:
	if visible:
		first_focus_element.grab_focus()
