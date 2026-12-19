class_name AnimatedUIController extends Control
@export var screen_ID: String = "main menu"
@export var animatedChildrenControls: Array[AnimationComponent]
@export var main_camera_transform_reference: Node3D
@export var initialFocusCaptureElement: Control
signal request_transition(target_menu: String)
signal main_menu_camera_position(target_pos: Vector3, targ_rot: Vector3)
signal toggle_free_orbit_camera
signal ready_to_transition_to_new_screen
signal play_livery_spray_sound
signal play_button_hover_sound
signal play_button_click_sound
signal play_button_cancel_sound
func find_animated_child():
	for child in get_children():
		if child is AnimationComponent:
			animatedChildrenControls.append(child as AnimationComponent)
var disable_trigger_flag: bool
func _physics_process(_delta) -> void:
	if disable_trigger_flag:
		if all_children_finished_animating():
			ready_to_transition_to_new_screen.emit()
			visible = false
			disable_trigger_flag = false
func enable_visibility_animated() -> void:
	visible = true
	if main_camera_transform_reference:
		set_camera_transform(main_camera_transform_reference.global_position, main_camera_transform_reference.rotation)
	await get_tree().process_frame
	if initialFocusCaptureElement and visible:
		grab_ui_focus()
func grab_ui_focus() -> void:
	if !initialFocusCaptureElement: return
	initialFocusCaptureElement.call_deferred("grab_focus")
	print("%s grabbed UI focus!" %initialFocusCaptureElement.name)
func all_children_finished_animating() -> bool:
	if animatedChildrenControls.size() <= 0: return true
	for animated_child: AnimationComponent in animatedChildrenControls:
		if animated_child == null: continue
		if animated_child.is_animating:
			return false
	return true
func disable_visibility_animated() -> void:
	disable_trigger_flag = true
	for animated_child: AnimationComponent in animatedChildrenControls:
		if animated_child:
			animated_child.hide_with_animation()
		else:
			continue
func set_camera_transform(targ_pos: Vector3, targ_rot: Vector3) -> void:
	main_menu_camera_position.emit(targ_pos, targ_rot)
func _play_button_hover_sound():
	play_button_hover_sound.emit()
func _play_button_click_sound():
	play_button_click_sound.emit()
func _play_button_cancel_sound():
	play_button_cancel_sound.emit()
func _play_livery_spray_sound():
	play_livery_spray_sound.emit()
func _on_gameplay_options_pressed() -> void:
	pass
