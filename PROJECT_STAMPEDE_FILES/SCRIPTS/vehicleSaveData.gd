extends Resource
class_name VEHICLESAVEDATA
var default_unlocked_vehicles: Dictionary = {"KABUTO KMX500": false, "KABUTO BLAZE": false, "SULTAN JINN": false, "SHIMIZU AURA": false, "VETERAN SILVERBACK": false, "MARTIN EAGLE": false, "SENTARO STEED": false, "ROYAL LUCIENE 4X4": false, "CORVI KERUVATY": false, "SENILE CRUSHER": false}
@export var vehicle_class_library_instance: vehicle_class_library
@export var unlocked_vehicles: Dictionary = {}
func reset_vehicle_unlocks():
	unlocked_vehicles = default_unlocked_vehicles
