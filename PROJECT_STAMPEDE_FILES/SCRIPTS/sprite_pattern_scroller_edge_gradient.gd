@tool
extends Sprite2D
@export var mat: ShaderMaterial
@export var modifier: float
func _process(_delta):
	var rect: Rect2 = get_rect()
	material.set_shader_parameter("rect_size_px", rect.size * modifier)
	material.set_shader_parameter("rect_screen_pos", global_position)
