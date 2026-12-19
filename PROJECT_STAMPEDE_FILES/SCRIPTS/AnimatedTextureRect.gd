class_name AnimatedTextureRect extends Node
@export var start_position: Vector2
@export var end_position: Vector2
@export var start_rotation: float = 0.0
@export var end_rotation: float = 0.0
@export var duration: float = 0.5
@export var delay: float = 0.2
@export var play_reverse_on_hide: bool = true
@export var transition: Tween.TransitionType = Tween.TRANS_SINE
@export var ease: Tween.EaseType = Tween.EASE_OUT
var tween: Tween
var is_animating: bool = false
var parent: Control
func _ready():
	parent = get_parent()
	parent.visibility_changed.connect(_on_visibility_changed)
func _on_visibility_changed():
	if parent.visible:
		play_forward()
func show_with_animation():
	parent.visible = true
	play_forward()
func hide_with_animation():
	if play_reverse_on_hide:
		play_backward()
	else:
		parent.visible = false
func play_forward():
	if is_animating:
		return
	is_animating = true
	parent.position = start_position
	parent.rotation = start_rotation
	_kill_existing_tween()
	tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "position", end_position, duration).set_trans(transition).set_ease(ease).set_delay(delay)
	tween.tween_property(self, "rotation", end_rotation, duration).set_trans(transition).set_ease(ease).set_delay(delay)
	tween.finished.connect(_on_tween_finished)
func play_backward():
	if is_animating:
		return
	is_animating = true
	_kill_existing_tween()
	tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "position", start_position, duration).set_trans(transition).set_ease(ease).set_delay(delay)
	tween.tween_property(self, "rotation", start_rotation, duration).set_trans(transition).set_ease(ease).set_delay(delay)
	tween.finished.connect(_on_reverse_finished)
func _kill_existing_tween():
	if tween:
		tween.kill()
func _on_tween_finished():
	is_animating = false
func _on_reverse_finished():
	is_animating = false
	parent.visible = false
