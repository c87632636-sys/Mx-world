extends Node3D
class_name SuspensionPartMovement
@export var targetWheel: Node3D
@export var linkage: bool
@export var shockAbsorber: bool
@export var solidAxle: bool
var linkageTransform: Node3D
var solidAxleTransform: Node3D
@export var linkageOffset: Vector3
@export var shockSpringTransform: Node3D
@export var shockShaftTransform: Node3D
@export var wheel1: Node3D
@export var wheel2: Node3D
func _process(delta):
	pass
