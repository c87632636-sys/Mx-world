extends Sprite3D
class_name driver_nametag
@onready var label: Label = $SubViewport/DRIVER_LABEL/Label
func initializeText(text: String, color: Color):
	label.text = text
	label.self_modulate = color
	pass
func toggleNametagVisibility(_visible: bool):
	pass
	visible = not _visible
