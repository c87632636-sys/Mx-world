class_name vehicle_class
extends Resource
var mod_folder_name: String
@export var _name: String
@export var vehicleClassLocked: bool
@export var vehicle_list: Array[vehicle_element]
@export_multiline var class_description: String
@export var mainMenuCameraDistance: float = 1.0
@export_range (0, 10, 1) var m_speed: int
@export_range (0, 10, 1) var m_accel: int
@export_range (0, 10, 1) var m_handling: int
@export_range (0, 10, 1) var m_boostSpeed: int
@export_range (0, 10, 1) var m_strength: int
func concat_vehicle_stats() -> String:
	return "SPEED : " + str(m_speed) + "/10 \n" + "ACCEL : " + str(m_accel) + "/10 \n" + "HANDLING : " + str(m_handling) + "/10 \n" + "BOOST : " + str(m_boostSpeed) + "/10 \n" + "STRENGTH : " + str(m_strength) + "/10"
