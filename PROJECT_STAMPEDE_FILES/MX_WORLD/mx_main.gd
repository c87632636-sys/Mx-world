extends Node
## Real (editable) start scene. The original game's main scene is a compiled
## scene with no .tscn on disk, which made the Godot editor complain. This
## just hands over to it at runtime.
func _ready() -> void:
	get_tree().change_scene_to_file.call_deferred("res://PROJECT_STAMPEDE_FILES/SCENES/GarageScene_BACKUP.tscn")
