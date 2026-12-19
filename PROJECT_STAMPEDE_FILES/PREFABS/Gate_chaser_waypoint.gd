@tool
class_name Gate_chaser_waypoint
extends Area3D
@export var nextNode: Gate_chaser_waypoint
var lastNode: Gate_chaser_waypoint
@export var time_add: float = 3.0
@export var particleEffect1: Node3D
@export var particleEffect2: Node3D
@export var currentNodeIsActive: bool = false
@export var firstNode: bool = false
@export var finishingNode: bool = false
var thisWPCleared: bool
func _ready():
	if firstNode: GlobalVariables.gate_chase_first_waypoint_in_scene = self
	if (not Engine.is_editor_hint() and (nextNode or lastNode)):
		currentNodeIsActive = firstNode
		monitoring = currentNodeIsActive
		visible = currentNodeIsActive
		particleEffect1.visible = currentNodeIsActive
		particleEffect2.visible = currentNodeIsActive
		nextNode.lastNode = self
	pass
func _process(_delta):
	if (Engine.is_editor_hint() and nextNode):
		particleEffect1.visible = true
		particleEffect2.visible = true
	else:
		monitoring = currentNodeIsActive
		visible = currentNodeIsActive
		particleEffect1.visible = currentNodeIsActive
		particleEffect2.visible = currentNodeIsActive
	pass
func enableNextNode():
	if not finishingNode and not GlobalVariables.current_event_finished:
		GlobalVariables.event_time_left += time_add
	thisWPCleared = true
	currentNodeIsActive = false
	nextNode.currentNodeIsActive = true
