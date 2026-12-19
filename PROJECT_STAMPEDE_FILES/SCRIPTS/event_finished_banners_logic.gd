extends AnimatedUIController
@export var event_rewards_screen_name: String = "event rewards"
@export var event_rewards_screen_container: Control
@export var event_rewards_screen: AnimatedUIController
@export var event_finish_banner_positive: Control
@export var event_finish_banner_positive_text: RichTextLabel
@export var event_finish_banner_neagtive: Control
@export var event_finish_banner_negative_text: RichTextLabel
func _ready() -> void:
	event_rewards_screen_container.visible = false
	call_deferred("setup_signals")
func setup_signals() -> void:
	visibility_changed.connect(on_visibility_changed)
func on_visibility_changed() -> void:
	if visible:
		print("%s is now playing a UI entry animation" %name)
		play_banner_animation()
func play_banner_animation():
	if GlobalVariables.most_recent_event_passed or GlobalVariables.most_recent_event_dominated:
		event_finish_banner_positive.visible = true
		event_finish_banner_neagtive.visible = false
		event_finish_banner_positive_text.text = "FINISHED!"
	else:
		event_finish_banner_positive.visible = false
		event_finish_banner_neagtive.visible = true
		match GlobalVariables.current_gamemode:
			0:
				event_finish_banner_negative_text.text = "RACE OVER!"
			1:
				event_finish_banner_negative_text.text = "ELIMINATED!"
			2:
				event_finish_banner_negative_text.text = "RUN OVER!"
			3:
				event_finish_banner_negative_text.text = "GAME OVER!"
			4:
				event_finish_banner_negative_text.text = "GAME OVER!"
			_:
				event_finish_banner_negative_text.text = "RACE OVER!"
	await get_tree().create_timer(1.5).timeout
	disable_visibility_animated()
	await get_tree().create_timer(1.0).timeout
	await get_tree().process_frame
	event_rewards_screen_container.visible = true
	request_transition.emit(event_rewards_screen_name)
	print("%s is requesting transition to screen %s" % [name, event_rewards_screen_name])
