@tool
extends EditorPlugin
var plugin_button: PluginButton
func selection_changed() -> void:
	var selection = get_editor_interface().get_selection().get_selected_nodes()
	var can_convert = selection.size() == 1 and selection[0] is CSGShape3D and selection[0].is_root_shape()
	if can_convert:
		var root = get_tree().get_edited_scene_root()
		plugin_button.show_button(root, selection[0])
	else:
		plugin_button.hide_button()
func _enter_tree():
	plugin_button = preload("res://addons/csgtomeshinstance/plugin_button.tscn").instantiate()
	add_control_to_container(EditorPlugin.CONTAINER_SPATIAL_EDITOR_MENU, plugin_button)
	plugin_button.hide()
	get_editor_interface().get_selection().selection_changed.connect(self.selection_changed)
func _exit_tree():
	remove_control_from_container(EditorPlugin.CONTAINER_SPATIAL_EDITOR_MENU, plugin_button)
	if plugin_button:
		plugin_button.free()
