extends Control
@export var creditsScreen: Control
@export var controlsScreen: Control
var track = load("res://PROJECT_STAMPEDE_FILES/PREFABS/VEHICLES/RALLY/beachCircuit1backup2.tscn")
var track_inst = null
func _process(_delta):
	if (Input.is_action_just_pressed("open_credits")):
		creditsScreen.visible = not creditsScreen.visible
		controlsScreen.visible = false
	elif (Input.is_action_just_pressed("open_controls")):
		controlsScreen.visible = not controlsScreen.visible
		creditsScreen.visible = false
	if Input.is_action_just_pressed("back"):
		_on_Back_pressed()
func _load_scene(car):
	var tt = load(car).instantiate()
	tt.set_name("PlayerVehicle")
	track_inst = track.instantiate()
	get_parent().add_child(track_inst)
	var raceMnger = track_inst.get_node("RaceManager")
	raceMnger.add_child(tt)
	track_inst.get_node("GAME_HUD").targetVehicle = tt as VehicleController
	tt.transform.origin = Vector3(80, 1, 110)
	tt.transform.basis = Basis(Vector3(0, 1, 0), deg_to_rad(90)) * tt.transform.basis
	hide()
	pass
func _on_Back_pressed():
	if is_instance_valid(track):
		track_inst.queue_free()
		show()
	else:
		get_tree().quit()
func _on_Zenith_pressed():
	_load_scene("res://PROJECT_STAMPEDE_FILES/PREFABS/VEHICLES/RALLY/BigRig2.tscn")
func _on_aura_pressed():
	_load_scene("res://PROJECT_STAMPEDE_FILES/PREFABS/VEHICLES/RALLY/CorollaRally.tscn")
func _on_grayback_pressed():
	_load_scene("res://PROJECT_STAMPEDE_FILES/PREFABS/VEHICLES/RALLY/ovalRacer.tscn")
func _on_steed_pressed():
	_load_scene("res://PROJECT_STAMPEDE_FILES/PREFABS/VEHICLES/RALLY/RacingTruck1.tscn")
func _on_lowenherz_pressed():
	_load_scene("res://PROJECT_STAMPEDE_FILES/PREFABS/VEHICLES/RALLY/Rally7.tscn")
func _on_shindo_pressed():
	_load_scene("res://PROJECT_STAMPEDE_FILES/PREFABS/VEHICLES/RALLY/skyline.tscn")
func _on_lucienne_pressed():
	_load_scene("res://PROJECT_STAMPEDE_FILES/PREFABS/VEHICLES/RALLY/Mudblaster1.tscn")
func _on_keruvaty_pressed():
	_load_scene("res://PROJECT_STAMPEDE_FILES/PREFABS/VEHICLES/RALLY/BigRig1.tscn")
