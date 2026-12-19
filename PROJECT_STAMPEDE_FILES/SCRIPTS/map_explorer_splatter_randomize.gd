extends Control
class_name splatterEffectRandomizer
@export var fade_speed: float = 3.0
var animating: bool
@export var brightnessFilterMaterial: ShaderMaterial
func flash_splatter(alpha_multiplier: float, brightness_flash_modulate: bool = false) -> void:
	animating = true
	var fade_tween: Tween = create_tween()
	if !brightness_flash_modulate:
		fade_tween.tween_method(update_alpha, alpha_multiplier, 0.0, fade_speed)
	else:
		fade_tween.tween_method(update_brightness, alpha_multiplier, 1.0, fade_speed)
	await fade_tween.finished
	animating = false
func update_alpha(value: float):
	self_modulate.a = value
func update_brightness(value: float):
	brightnessFilterMaterial.set_shader_parameter("brightness", value)
