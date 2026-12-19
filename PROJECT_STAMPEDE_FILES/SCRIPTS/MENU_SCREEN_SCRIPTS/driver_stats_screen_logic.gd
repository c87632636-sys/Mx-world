extends AnimatedUIController
@export var options_screen_name: String = "options"
@export var TAKEDOWNS_STATS: Button
@export var EVENTS_PASS_STAT: Button
@export var EVENTS_DOMINATED_STAT: Button
@export var TIMES_CRASHED_STAT: Button
@export var DIST_BOOSTED_STAT: Button
@export var DIST_DRIFTED_STAT: Button
@export var TIME_PLAYED_STAT: Button
var driver_stats_text_format: String = " TAKEDOWNS : %d \n\n \t\t\t\t\t\t\t\tEVENTS WON : %d \n\n \t\t\t\t\t\t\t\tVEHICLES TRASHED : %d \n\n \t\t\t\t\t\t\t\tDISTANCE BOOSTED : %.1f MI \n\n \t\t\t\t\t\t\t\tDISTANCE DRIFTED : %.1f MI \n\n \t\t\t\t\t\t\t\tTIME PLAYED : %.1f HOURS"
func _ready() -> void:
	call_deferred("initialize_stats")
func initialize_stats():
	visibility_changed.connect(update_player_stats)
func update_player_stats() -> void:
	TAKEDOWNS_STATS.text = "%d" %GlobalVariables.total_takedowns
	TIMES_CRASHED_STAT.text = "%d" %GlobalVariables.total_player_wrecks
	DIST_BOOSTED_STAT.text = "%.1f MILES" %GlobalVariables.distance_boosted
	DIST_DRIFTED_STAT.text = "%.1f MILES" %GlobalVariables.distance_drifted
	TIME_PLAYED_STAT.text = "%.1f HOURS" % (GlobalVariables.time_played / 3600.0)
	EVENTS_PASS_STAT.text = "%d" %GlobalVariables.total_events_passed
	EVENTS_DOMINATED_STAT.text = "%d" %GlobalVariables.total_events_dominated
func _input(event: InputEvent) -> void:
	if not visible:
		return
	if Input.is_action_just_pressed("ui_cancel"):
		back_to_options_screen()
		play_button_cancel_sound.emit()
func back_to_options_screen() -> void:
	request_transition.emit(options_screen_name)
func _on_show_kb_controls_button_mouse_entered() -> void:
	pass
