extends AnimatedUIController
@export var loadingScreenText: Label
@export_multiline var low_rank_flavor_texts: Array[String]
@export_multiline var medium_rank_flavor_texts: Array[String]
@export_multiline var high_rank_flavor_texts: Array[String]
var rng: int
func _show_loading_screen():
	if not visible: return
	var curr_rank: int = 10 - GlobalVariables.currentFestivalRank
	if (curr_rank >= 7):
		rng = randi_range(0, low_rank_flavor_texts.size() - 1)
		loadingScreenText.text = low_rank_flavor_texts[rng]
	elif (curr_rank < 7 and curr_rank >= 5):
		rng = randi_range(0, medium_rank_flavor_texts.size() - 1)
		loadingScreenText.text = medium_rank_flavor_texts[rng]
	elif (curr_rank < 5):
		rng = randi_range(0, high_rank_flavor_texts.size() - 1)
		loadingScreenText.text = high_rank_flavor_texts[rng]
	await get_tree().create_timer(1.0).timeout
	GlobalVariables.disable_new_game_profile = true
	GlobalVariables.save_game()
	await get_tree().create_timer(5.0).timeout
	call_deferred("load_level")
func load_level() -> void:
	get_tree().change_scene_to_file(GlobalVariables.current_scene_path)
