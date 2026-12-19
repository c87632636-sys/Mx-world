class_name AnimationComponent extends Node
signal forwardAnimFinished
@export_group ("Tween Animation Settings")
@export var autoplay: bool
@export var pivot_from_center: bool
@export var play_animations_in_parallel: bool = true
@export var anim_time: float = 0.1
@export var anim_time_reverse: float = 0.05
@export var trans_type: Tween.TransitionType
@export var ease_type: Tween.EaseType
@export_group ("Button Hover Settings")
@export var hover_offset: Vector2
@export var hover_rotation: float
@export var hover_size_multiplier: float = 1.0
@export var hover_color: Color = Color.WHITE:
	set(value):
		hover_color = value
		var updated_hover_states: Dictionary = hover_values
		updated_hover_states["self_modulate"] = hover_color
		updated_hover_states["modulate"] = hover_color
		default_values["self_modulate"] = initial_color
		default_values["modulate"] = initial_color
		final_movement_state_values["self_modulate"] = initial_color
		final_movement_state_values["modulate"] = initial_color
@export_group ("UI Animated Movement Settings")
@export var movement_enabled: bool = false
@export var initial_scale_multiplier: float = 1.0
@export var initial_color: Color = Color.WHITE:
	set(value):
		initial_color = value
		var updated_initial_states: Dictionary = initial_movement_state_values
		initial_movement_state_values["self_modulate"] = initial_color
		initial_movement_state_values["modulate"] = initial_color
		initial_movement_state_values = updated_initial_states
		default_values["self_modulate"] = initial_color
		default_values["modulate"] = initial_color
		final_movement_state_values["self_modulate"] = initial_color
		final_movement_state_values["modulate"] = initial_color
@export var initial_position: Vector2
@export var initial_rotation: float
@export var _forward_animation_delay: float = 0.0
@export var _reverse_animation_delay: float = 0.0
@export var play_reverse_on_hide: bool = true
@export var auto_reverse_when_finished: bool = false
var curr_tween: Tween
var is_animating: bool = false
@export var properties: Array = ["scale", "position", "rotation", "size", "modulate", "self_modulate",]
var target: Control
var default_scale: Vector2
var hover_values: Dictionary
var default_values: Dictionary
var initial_movement_state_values: Dictionary
var final_movement_state_values: Dictionary
func _ready() -> void:
	target = get_parent()
	call_deferred("setup")
	if not auto_reverse_when_finished:
		auto_playing_in_reverse = false
func setup_pivot():
	if pivot_from_center:
		target.pivot_offset = target.size / 2
func connect_signals() -> void:
	target.mouse_entered.connect(add_tween.bind(hover_values, play_animations_in_parallel, 0.0, anim_time, trans_type, ease_type,))
	target.focus_entered.connect(add_tween.bind(hover_values, play_animations_in_parallel, 0.0, anim_time, trans_type, ease_type,))
	target.mouse_exited.connect(add_tween.bind(default_values, play_animations_in_parallel, 0.0, anim_time, trans_type, ease_type,))
	target.focus_exited.connect(add_tween.bind(default_values, play_animations_in_parallel, 0.0, anim_time, trans_type, ease_type,))
	if movement_enabled:
		target.visibility_changed.connect(_on_visibility_changed)
	pass
func setup() -> void:
	setup_pivot()
	default_values = {"scale": target.scale, "position": target.position, "rotation": target.rotation, "size": target.size, "modulate": target.modulate, "self_modulate": target.self_modulate,}
	hover_values = {"scale": target.scale * hover_size_multiplier, "position": target.position + hover_offset, "rotation": target.rotation + deg_to_rad(hover_rotation), "size": target.size, "modulate": target.modulate, "self_modulate": hover_color,}
	initial_movement_state_values = {"scale": target.scale * initial_scale_multiplier, "position": initial_position, "rotation": deg_to_rad(initial_rotation), "size": target.size, "modulate": initial_color, "self_modulate": initial_color,}
	final_movement_state_values = default_values
	connect_signals()
	if autoplay:
		play_forward()
var auto_playing_in_reverse: bool = false
func add_tween(values: Dictionary, parallel: bool, _delay: float, seconds: float, transition: Tween.TransitionType, easing: Tween.EaseType) -> void:
	if not is_inside_tree(): return
	is_animating = true
	var tween: Tween = self.create_tween()
	tween.set_parallel(parallel)
	for property in properties:
		tween.tween_property(target, str(property), values[property], seconds).set_trans(transition).set_ease(easing).set_delay(_delay)
	tween.set_speed_scale(1.0 / (Engine.time_scale + 0.001))
	curr_tween = tween
	if not auto_playing_in_reverse:
		if auto_reverse_when_finished:
			curr_tween.finished.connect(_on_tween_finished_reverse_anim)
		else:
			curr_tween.finished.connect(_on_tween_finished)
	else:
		curr_tween.finished.connect(_on_forward_state_finished)
func _on_forward_state_finished() -> void:
	forwardAnimFinished.emit()
func _on_visibility_changed():
	if target.visible:
		play_forward()
func show_with_animation():
	target.visible = true
	play_forward()
func hide_with_animation():
	if play_reverse_on_hide:
		play_backward()
	else:
		target.visible = false
func play_forward():
	if pivot_from_center:
		target.pivot_offset = target.size / 2
	target.position = initial_position
	target.rotation = initial_rotation
	target.modulate = initial_color
	target.scale = Vector2.ONE * initial_scale_multiplier
	_kill_existing_tween()
	add_tween(final_movement_state_values, play_animations_in_parallel, _forward_animation_delay, anim_time, trans_type, ease_type,)
	is_animating = true
func play_backward():
	_kill_existing_tween()
	add_tween(initial_movement_state_values, play_animations_in_parallel, _reverse_animation_delay, anim_time_reverse, trans_type, ease_type,)
	is_animating = true
func _kill_existing_tween():
	if curr_tween:
		curr_tween.kill()
signal animation_finished
func _on_tween_finished():
	animation_finished.emit()
	is_animating = false
	auto_playing_in_reverse = false
func _on_tween_finished_reverse_anim():
	auto_playing_in_reverse = true
	play_backward()
	await forwardAnimFinished
	is_animating = false
	auto_playing_in_reverse = false
