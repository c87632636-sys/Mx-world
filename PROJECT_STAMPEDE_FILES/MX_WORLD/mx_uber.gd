extends Node
## MX WORLD UBER mode: drive passengers between pickup and drop-off spots on the original track
## terrain, through a scatter of little shacks. Added as autoload "MXUber".

const PICKUP_RADIUS := 10.0
const MAX_SPEED_AT_STOP := 20.0   # km/h-ish (current_speed units of the vehicle script)
const NAMES := ["Alex", "Sam", "Jordan", "Riley", "Casey", "Morgan", "Taylor", "Jamie", "Drew", "Robin", "Avery", "Quinn"]

var active := false
var in_city := false
var seed_value: int = 1
var points: Array[Vector3] = []
var job_index := 0
var state := 0                       # 0 = going to pickup, 1 = carrying passenger
var pickup := Vector3.ZERO
var drop := Vector3.ZERO
var pax_name := ""
var time_left := 0.0
var job_wrecks := 0
var earned := 0
var jobs_done := 0
var _was_wrecked := false
var _root: Node3D
var _beacon: Node3D
var _beacon_label: Label3D
var _layer: CanvasLayer
var _hud: Label
var _scores: Label
var _banner: Label
var _banner_t := 0.0
var _won_bonus: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.layer = 119
	add_child(_layer)
	_hud = _mk(26, HORIZONTAL_ALIGNMENT_CENTER)
	_hud.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_hud.offset_left = -500; _hud.offset_right = 500; _hud.offset_top = 14
	_scores = _mk(20, HORIZONTAL_ALIGNMENT_RIGHT)
	_scores.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_scores.offset_left = -420; _scores.offset_right = -14; _scores.offset_top = 76
	_banner = _mk(44, HORIZONTAL_ALIGNMENT_CENTER)
	_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_banner.offset_left = -600; _banner.offset_right = 600; _banner.offset_top = -200; _banner.offset_bottom = -120
	_banner.add_theme_color_override("font_color", Color(1, 0.9, 0.2))
	_hud.visible = false; _scores.visible = false; _banner.visible = false

func _mk(size: int, align: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 7)
	l.horizontal_alignment = align
	_layer.add_child(l)
	return l

func banner(t: String, secs: float = 3.0) -> void:
	_banner.text = t
	_banner.visible = true
	_banner_t = secs

# ------------------------------------------------------------------ world
func _terrain() -> Object:
	return get_tree().root.find_child("Terrain3D", true, false)

func ground_y(p: Vector3, fallback: float) -> float:
	var t = _terrain()
	if t != null and t.get("data") != null:
		var h: float = t.data.get_height(p)
		if not is_nan(h):
			return h
	return fallback

func begin(vehicle: Node, new_seed: int) -> void:
	end()
	active = true
	seed_value = new_seed
	points.clear()
	for w in get_tree().root.find_children("*", "AI_Waypoint", true, false):
		points.append(w.global_position)
	if points.size() < 4:
		# no waypoint track in this scene: scatter points around the start
		var rng0 := RandomNumberGenerator.new(); rng0.seed = new_seed
		for i in 24:
			var a := rng0.randf() * TAU
			var r := rng0.randf_range(60.0, 500.0)
			var p: Vector3 = vehicle.global_position + Vector3(cos(a) * r, 0, sin(a) * r)
			p.y = ground_y(p, vehicle.global_position.y)
			points.append(p)
	_root = Node3D.new()
	_root.name = "MXUberWorld"
	get_tree().current_scene.add_child(_root)
	_build_shacks()
	job_index = 0; earned = 0; jobs_done = 0
	_next_job()
	_hud.visible = true; _scores.visible = true
	banner("UBER MODE - pick up the glowing passenger!", 4.0)

func begin_city(vehicle: Node, new_seed: int, pts: Array, parent: Node, shack_spots: Array) -> void:
	end()
	active = true
	in_city = true
	seed_value = new_seed
	points.clear()
	for p in pts:
		points.append(p)
	_root = Node3D.new()
	_root.name = "MXUberWorld"
	parent.add_child(_root)
	var rng := RandomNumberGenerator.new()
	rng.seed = new_seed + 99
	var palette := [Color(0.55, 0.38, 0.22), Color(0.62, 0.5, 0.35), Color(0.45, 0.45, 0.5), Color(0.6, 0.3, 0.25), Color(0.35, 0.5, 0.45), Color(0.7, 0.62, 0.4)]
	var roofs := [Color(0.3, 0.15, 0.1), Color(0.25, 0.25, 0.28), Color(0.5, 0.2, 0.15), Color(0.2, 0.3, 0.25)]
	for sp in shack_spots:
		_shack(sp, rng.randf() * TAU, rng.randf_range(0.8, 1.3), palette[rng.randi() % palette.size()], roofs[rng.randi() % roofs.size()])
		for i in rng.randi_range(1, 3):
			var o := Vector3(rng.randf_range(-9, 9), 0, rng.randf_range(-9, 9))
			if o.length() > 5.0:
				_crate(sp + o, rng.randf() * TAU)
	job_index = 0; earned = 0; jobs_done = 0
	_next_job()
	_hud.visible = true; _scores.visible = true
	banner("UBER - pick up the glowing passenger!", 4.0)

func end() -> void:
	active = false
	in_city = false
	if is_instance_valid(_root):
		_root.queue_free()
	_root = null; _beacon = null
	_hud.visible = false; _scores.visible = false

func _build_shacks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 7919 + 13
	var palette := [Color(0.55, 0.38, 0.22), Color(0.62, 0.5, 0.35), Color(0.45, 0.45, 0.5), Color(0.6, 0.3, 0.25), Color(0.35, 0.5, 0.45), Color(0.7, 0.62, 0.4)]
	var roofs := [Color(0.3, 0.15, 0.1), Color(0.25, 0.25, 0.28), Color(0.5, 0.2, 0.15), Color(0.2, 0.3, 0.25)]
	var clusters := mini(points.size(), 14)
	for c in clusters:
		var centre: Vector3 = points[rng.randi() % points.size()]
		var count := rng.randi_range(3, 6)
		for i in count:
			var off := Vector3(rng.randf_range(-45, 45), 0, rng.randf_range(-45, 45))
			if off.length() < 14.0:
				off = off.normalized() * 14.0   # keep the racing line clear
			var p := centre + off
			p.y = ground_y(p, centre.y)
			_shack(p, rng.randf() * TAU, rng.randf_range(0.8, 1.3), palette[rng.randi() % palette.size()], roofs[rng.randi() % roofs.size()])
		# a few crates / barrels around each cluster
		for i in rng.randi_range(2, 5):
			var o2 := Vector3(rng.randf_range(-30, 30), 0, rng.randf_range(-30, 30))
			if o2.length() < 12.0:
				continue
			var p2 := centre + o2
			p2.y = ground_y(p2, centre.y)
			_crate(p2, rng.randf() * TAU)

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	return m

func _shack(pos: Vector3, yaw: float, s: float, wall: Color, roof: Color) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = yaw
	body.scale = Vector3.ONE * s
	var w := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(4.0, 2.6, 3.6)
	w.mesh = bm; w.position.y = 1.3; w.material_override = _mat(wall)
	body.add_child(w)
	var r := MeshInstance3D.new()
	var pm := PrismMesh.new(); pm.size = Vector3(4.6, 1.3, 4.2)
	r.mesh = pm; r.position.y = 2.6 + 0.65; r.material_override = _mat(roof)
	body.add_child(r)
	var d := MeshInstance3D.new()
	var dm := BoxMesh.new(); dm.size = Vector3(0.9, 1.7, 0.1)
	d.mesh = dm; d.position = Vector3(0.6, 0.85, 1.83); d.material_override = _mat(wall.darkened(0.5))
	body.add_child(d)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new(); bs.size = Vector3(4.0, 3.2, 3.6)
	cs.shape = bs; cs.position.y = 1.6
	body.add_child(cs)
	_root.add_child(body)

func _crate(pos: Vector3, yaw: float) -> void:
	var body := StaticBody3D.new()
	body.position = pos + Vector3(0, 0.45, 0)
	body.rotation.y = yaw
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(0.9, 0.9, 0.9)
	m.mesh = bm; m.material_override = _mat(Color(0.5, 0.36, 0.2))
	body.add_child(m)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new(); bs.size = Vector3(0.9, 0.9, 0.9)
	cs.shape = bs
	body.add_child(cs)
	_root.add_child(body)

# ------------------------------------------------------------------ jobs
func _job_points(k: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 1000003 + k * 7919
	var a: Vector3 = points[rng.randi() % points.size()]
	var b: Vector3 = a
	for i in 20:
		b = points[rng.randi() % points.size()]
		if a.distance_to(b) > 150.0:
			break
	if not in_city:
		a += Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-6, 6))
		b += Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-6, 6))
		a.y = ground_y(a, a.y); b.y = ground_y(b, b.y)
	return [a, b, NAMES[rng.randi() % NAMES.size()]]

func _next_job() -> void:
	var j := _job_points(job_index)
	pickup = j[0]; drop = j[1]; pax_name = j[2]
	state = 0; job_wrecks = 0
	time_left = 0.0
	_place_beacon(pickup, Color(1, 0.85, 0.1), "PICK UP %s" % pax_name)

func _place_beacon(pos: Vector3, col: Color, text: String) -> void:
	if is_instance_valid(_beacon):
		_beacon.queue_free()
	_beacon = Node3D.new()
	_beacon.position = pos
	var m := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = 4.0; cm.bottom_radius = 4.0; cm.height = 60.0
	m.mesh = cm; m.position.y = 30.0
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(col.r, col.g, col.b, 0.28)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true; mat.emission = col
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	_beacon.add_child(m)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new(); tm.inner_radius = PICKUP_RADIUS - 0.6; tm.outer_radius = PICKUP_RADIUS
	ring.mesh = tm; ring.position.y = 0.4
	var rm := StandardMaterial3D.new()
	rm.albedo_color = col; rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = rm
	_beacon.add_child(ring)
	_beacon_label = Label3D.new()
	_beacon_label.text = text
	_beacon_label.font_size = 96
	_beacon_label.pixel_size = 0.02
	_beacon_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_beacon_label.no_depth_test = true
	_beacon_label.position.y = 9.0
	_beacon_label.modulate = col
	_beacon.add_child(_beacon_label)
	_root.add_child(_beacon)

func _target() -> Vector3:
	return pickup if state == 0 else drop

func _arrow(v: Node3D, target: Vector3) -> String:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return ""
	var to := target - cam.global_position
	var f := -cam.global_transform.basis.z
	var ang := rad_to_deg(atan2(to.x * f.z - to.z * f.x, to.x * f.x + to.z * f.z))
	# ang > 0 : target is to the right (screen), < 0: left
	if absf(ang) < 25.0: return "UP"
	if absf(ang) > 150.0: return "BEHIND YOU"
	return "RIGHT" if ang > 0.0 else "LEFT"

func _process(delta: float) -> void:
	if _banner_t > 0.0:
		_banner_t -= delta
		if _banner_t <= 0.0:
			_banner.visible = false
	if not active:
		return
	var v = GlobalVariables.player_vehicle_in_scene
	if not is_instance_valid(v) or not is_instance_valid(_root) or not _root.is_inside_tree():
		if not is_instance_valid(_root):
			end()
		return
	if GlobalVariables.game_paused:
		return
	var wr: bool = v.vehicleWrecked
	if wr and not _was_wrecked:
		job_wrecks += 1
	_was_wrecked = wr
	var vp: Vector3 = v.global_position
	var tgt := _target()
	var dist := Vector2(vp.x - tgt.x, vp.z - tgt.z).length()
	var spd: float = v.current_speed()
	if state == 1:
		time_left -= delta
		if time_left <= 0.0:
			banner("TOO SLOW - %s LEFT!" % pax_name, 3.0)
			job_index += 1
			_next_job()
			return
	if dist < PICKUP_RADIUS and spd < MAX_SPEED_AT_STOP:
		if state == 0:
			state = 1
			var trip := Vector2(pickup.x - drop.x, pickup.z - drop.z).length()
			time_left = 25.0 + trip / 13.0
			_place_beacon(drop, Color(0.3, 1, 0.4), "DROP OFF %s" % pax_name)
			banner("%s IS ON BOARD!" % pax_name, 2.0)
		else:
			_complete(vp)
			return
	var arrow := _arrow(v, tgt)
	var stat := "PICK UP %s" % pax_name if state == 0 else "DROP %s OFF   %0.0fs" % [pax_name, time_left]
	_hud.text = "%s\n%dm  -  %s   |   JOB %d   $%d" % [stat, int(dist), arrow, job_index + 1, earned]
	_hud.add_theme_color_override("font_color", Color(1, 0.9, 0.3) if state == 0 else Color(0.4, 1, 0.5))
	_scores.text = _score_text()

func _score_text() -> String:
	var t := "YOU  $%d  (%d fares)" % [earned, jobs_done]
	var p = get_node_or_null("/root/MXParty")
	if p != null:
		t += p.scoreboard_text()
	return t

func _complete(vp: Vector3) -> void:
	var trip := Vector2(pickup.x - drop.x, pickup.z - drop.z).length()
	var fare := int(25.0 + trip * 0.12 + maxf(time_left, 0.0) * 0.6)
	var note := ""
	if job_wrecks > 0:
		fare = fare / 2
		note = " (bumpy ride!)"
	var k := job_index
	var bonus := 0
	var p = get_node_or_null("/root/MXParty")
	if p != null and p.in_party():
		p.report_done(k, fare)
	earned += fare
	jobs_done += 1
	MXGarage.add_money(fare)
	MXGarage.add_xp(fare)
	banner("FARE  +$%d%s" % [fare, note], 2.5)
	job_index += 1
	_next_job()

## host told us we were the first to finish job k
func on_first_to_finish(k: int, fare: int) -> void:
	var bonus := fare / 2
	earned += bonus
	MXGarage.add_money(bonus)
	banner("FIRST TO FINISH! BONUS +$%d" % bonus, 2.5)
