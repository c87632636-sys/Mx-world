@tool
class_name AI_Waypoint
extends Area3D
enum WaypointType
{Regular, OffThrottle, Boost, Handbrake}
@export var nextNode: AI_Waypoint:
	set(value):
		nextNode = value
		assign_previous_node()
var lastNode: AI_Waypoint
@export var reference_node: bool = false
@export var lastNodeForced: AI_Waypoint
@export var nextNodeAlt: AI_Waypoint
@export var targetSpeed = 100.0
@export var AI_slingshotForce: float = 15.0
@export var AI_STEERING_SENSITIVITY: float = 1.0
@export var AI_STEERING_INTENSITY_FACTOR: float = 1.0
@export var waypoint_type: WaypointType = WaypointType.Regular
@export var repoToThisPoint: bool = false
@export var AI_repoTo_ThisPoint: bool = false
@export var reverse_node_direction: bool:
	set(value):
		reverse_node_direction = value
		if value:
			if !lastNode:
				assign_previous_node()
			var og_self_last_node: AI_Waypoint = lastNode
			if !nextNode.lastNode:
				nextNode.assign_previous_node()
			var originalnextnode: AI_Waypoint = nextNode.nextNode
			nextNode.nextNode = self
			nextNode.lastNode = originalnextnode
			og_self_last_node.nextNode = self
			print("AI node path direction reversed on %s" %name)
			reverse_node_direction = false
func assign_previous_node() -> void:
	if repoToThisPoint:
		AI_repoTo_ThisPoint = true
	if lastNodeForced:
		lastNode = lastNodeForced
	if not nextNode.lastNodeForced:
		nextNode.lastNode = self
	if nextNodeAlt:
		nextNodeAlt.lastNode = self
func _ready():
	assign_previous_node()
	pass
func _process(_delta):
	if (Engine.is_editor_hint() and (nextNode or nextNodeAlt)):
		DebugDraw3D.draw_arrow(global_transform.origin, nextNode.global_transform.origin, Color.GREEN_YELLOW, 1.5, true)
		if nextNodeAlt:
			DebugDraw3D.draw_arrow(global_transform.origin, nextNodeAlt.global_transform.origin, Color.DARK_VIOLET, 1.5, true)
	pass
