extends Node3D
class_name PunchController
signal punch_takedown_landed(_RIVAL: VehicleController)
@export var punch_length: float = 1.0
func fire_punch(from: Vector3, dir: Vector3):
	var intersection: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, dir)
	intersection.collide_with_areas = false
	intersection.collide_with_bodies = true
	intersection.collision_mask = GlobalVariables.dynamicRigidbodyLayer
	var hit_point: Dictionary = get_world_3d().direct_space_state.intersect_ray(intersection)
	if hit_point.is_empty(): return
	if hit_point["collider"] is VehicleController:
		var recipient_controller: VehicleController = hit_point["collider"]
		if recipient_controller == null or (!recipient_controller.bike_enabled and !recipient_controller.atv_enabled): return
		if !recipient_controller.vehicleWrecked:
			print("you punched %s" %recipient_controller.driverNickame)
			punch_takedown_landed.emit(recipient_controller)
	else:
		print("Your punch didn't land on a VehicleController")
