class_name vehicle_class_library
extends Resource
@export_category ("Vehicle Data")
@export var vehicleData: Array[vehicle_class] = []:
	set(value):
		# MX WORLD: keep only the dirt bike class
		var kept: Array[vehicle_class] = []
		for c: vehicle_class in value:
			if c != null and c._name.to_lower().contains("dirt"):
				kept.append(c)
		vehicleData = kept
@export var vehicleClassesLockedByDefault: Array[String]
@export var vehicle_unlockable_content_dictionary: Dictionary
