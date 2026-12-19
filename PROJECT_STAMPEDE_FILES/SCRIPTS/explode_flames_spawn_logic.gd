extends GPUParticles3D
@onready var smoke: GPUParticles3D = $Smoke
func _ready() -> void:
	visibility_changed.connect(toggle_smoke_visibility)
func toggle_smoke_visibility() -> void:
	smoke.visible = visible
	smoke.emitting = visible
