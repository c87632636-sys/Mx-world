extends AnimatedUIController
@export var zone_explorer_screen_name: String = "zone explorer"
@export var free_play_screen_name: String = "free play"
@export var options_menu_screen_name: String = "options"
@export var current_rank_text: Label
func _ready() -> void:
	call_deferred("initialize")
func initialize_music_filters():
	if not visible: return
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Music"), 0, false)
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Music"), 1, false)
func initialize() -> void:
	var _curr_xp_calc: String = GlobalVariables.calculate_festival_rank()
	current_rank_text.text = GlobalVariables.currentFestRank
	visibility_changed.connect(initialize_music_filters)
func _open_zone_explorer():
	GlobalVariables.save_game()
	request_transition.emit(zone_explorer_screen_name)
func _open_free_play_menu():
	request_transition.emit(free_play_screen_name)
func _open_options_menu():
	request_transition.emit(options_menu_screen_name)
func _quit_game():
	get_tree().paused = false
	get_tree().quit()
	pass
