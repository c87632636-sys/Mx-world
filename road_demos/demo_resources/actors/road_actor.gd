extends Node3D
enum DriveState {PARK, AUTO, PLAYER}
@export var drive_state: DriveState = DriveState.AUTO
@export var acceleration:= 1
@export var target_speed:= 30
@export var visualize_lane:= false
@export var seek_ahead:= 5.0
@export var auto_register: bool = true
@onready var agent: RoadLaneAgent = get_node("%road_lane_agent")
var lane_change_tolerance = 3
var velocity:= Vector3.ZERO
const transition_time_close:= 0.05
const DEBUG_OUT: bool = false
func _ready() -> void:
	agent.visualize_lane = visualize_lane
	agent.auto_register = auto_register
	if DEBUG_OUT:
		print("Agent state: %s par, %s lane, %s manager" % [agent.actor, agent.current_lane, agent.road_manager])
	if not visible:
		set_process(false)
		set_physics_process(false)
func get_signed_speed() -> float:
	return -velocity.z
func get_input() -> Vector3:
	match drive_state:
		DriveState.AUTO:
			return _get_auto_input()
		DriveState.PLAYER:
			return _get_player_input()
		_:
			return Vector3.ZERO
func _get_auto_input() -> Vector3:
	if !is_instance_valid(agent.current_lane):
		return Vector3.ZERO
	var lane_move: int = 0
	var speed = get_signed_speed()
	if agent.current_lane.transition && agent.close_to_lane_end(abs(speed * transition_time_close), sign(speed)):
		lane_move = agent.find_continued_lane(agent.LaneChangeDir.LEFT, sign(speed))
	else:
		var cur_cars: int = agent.cars_in_lane(RoadLaneAgent.LaneChangeDir.CURRENT)
		if (cur_cars > 1):
			var cur_cars_l: int = agent.cars_in_lane(agent.LaneChangeDir.LEFT)
			var cur_cars_r: int = agent.cars_in_lane(agent.LaneChangeDir.RIGHT)
			if (cur_cars_l >= 0) && (cur_cars - cur_cars_l > lane_change_tolerance):
				lane_move -= 1
			elif (cur_cars_r >= 0) && (cur_cars - cur_cars_r > lane_change_tolerance):
				lane_move += 1
	return Vector3(lane_move, 0, -1)
func _get_player_input() -> Vector3:
	if !is_instance_valid(agent.current_lane):
		return Vector3.ZERO
	var dir: float = 0
	var lane_move: int = 0
	if Input.is_action_pressed("ui_up"):
		dir += 1
	if Input.is_action_pressed("ui_down"):
		dir -= 1
	var speed = get_signed_speed()
	if agent.current_lane.transition && agent.close_to_lane_end(abs(speed * transition_time_close), sign(speed)):
		lane_move = agent.find_continued_lane(agent.LaneChangeDir.LEFT, sign(speed))
	else:
		if Input.is_action_just_pressed("ui_left"):
			lane_move -= 1
		if Input.is_action_just_pressed("ui_right"):
			lane_move += 1
	return Vector3(lane_move, 0, -dir)
func _physics_process(delta: float) -> void:
	velocity.y = 0
	var target_dir: Vector3 = get_input()
	var target_velz = lerp(velocity.z, target_dir.z * target_speed, delta * acceleration)
	velocity.z = target_velz
	agent.change_lane(int(target_dir.x))
	if not is_instance_valid(agent.current_lane):
		var res = agent.assign_nearest_lane()
		if not res == OK:
			print("Failed to find new lane")
			queue_free()
			return
	var move_dist: float = get_signed_speed() * delta
	var next_pos: Vector3 = agent.move_along_lane(move_dist)
	global_transform.origin = next_pos
	var orientation: Vector3 = agent.test_move_along_lane(0.05)
	if !global_transform.origin.is_equal_approx(orientation):
		look_at(orientation, Vector3.UP)
