extends AnimatedUIController
signal proceed_to_event_conclusion_screen
signal play_event_pass_sound
signal play_event_fail_sound
signal play_event_dominate_sound
@export var screens: Dictionary
var current_screen: AnimatedUIController
@export var final_result_screen: EventRewardsScreen
@export var contender_results_screen: RacerResultsScreenController
@export var eventObjectivesSummaryScreen: EventObjectivesSummaryScreenController
@export var child_screens: Array[AnimatedUIController]
@export var default_screen_ID: String = "event finished banners"
@export var buttonCancelSound: AudioStreamPlayer
@export var buttonClickSound: AudioStreamPlayer
@export var buttonCursorEnterSound: AudioStreamPlayer
func _ready() -> void:
	current_screen = null
	call_deferred("setup_signals")
	for child: AnimatedUIController in child_screens:
		screens[child.screen_ID.to_lower()] = child
		child.visible = false
		child.request_transition.connect(change_screen)
		child.play_button_click_sound.connect(_play_button_click_sound)
		child.play_button_hover_sound.connect(play_cursor_enter_sound)
		child.play_button_cancel_sound.connect(_play_button_cancel_sound)
	final_result_screen.proceed_to_event_conclusion_screen.connect(request_transition_to_event_conclusion_screen)
	final_result_screen.event_passed.connect(propagate_event_passed_signal)
	final_result_screen.event_failed.connect(propagate_event_failed_signal)
	final_result_screen.event_dominated.connect(propagate_event_dominated_signal)
func propagate_event_passed_signal() -> void:
	play_event_pass_sound.emit()
func propagate_event_failed_signal() -> void:
	play_event_fail_sound.emit()
func propagate_event_dominated_signal() -> void:
	play_event_dominate_sound.emit()
func request_transition_to_event_conclusion_screen() -> void:
	proceed_to_event_conclusion_screen.emit()
func setup_signals() -> void:
	visibility_changed.connect(on_visibility_changed)
func populate_event_result_text(_playerFinishPos: int) -> void:
	final_result_screen.populate_event_result_text(_playerFinishPos)
func populate_summary_text(desired_text: String) -> void:
	eventObjectivesSummaryScreen.populate_summary_text(desired_text)
func on_visibility_changed() -> void:
	if visible:
		call_deferred("change_screen", default_screen_ID)
func populate_racer_results_screen(finish_pos: int, racer_name: String, racer_clan: String, finish_time: float) -> void:
	contender_results_screen.create_new_racer_result_notification_box(finish_pos, racer_name, racer_clan, finish_time)
func change_screen(target_name: String):
	if current_screen:
		current_screen.disable_visibility_animated()
		print("%s is ready to transition to a new screen" %current_screen.name)
		await current_screen.ready_to_transition_to_new_screen
	current_screen = screens.get(target_name)
	if current_screen:
		current_screen.enable_visibility_animated()
		current_screen.grab_ui_focus()
		print("switching screen to %s" %current_screen.name)
func play_cursor_enter_sound():
	buttonCursorEnterSound.play()
func _play_button_click_sound():
	buttonClickSound.play()
func _play_button_cancel_sound():
	buttonCancelSound.play()
