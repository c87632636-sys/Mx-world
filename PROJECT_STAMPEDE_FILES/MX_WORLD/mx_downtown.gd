extends "res://PROJECT_STAMPEDE_FILES/MX_WORLD/mx_city.gd"
## FREEPLAY: downtown city built from the Quaternius "Downtown City MegaKit" (CC0)
## in city_kit/. Streets, sidewalks and buildings in a grid, with ramps for tricks.
## Models you put in drop_in/ are added next to the start.

const KIT := "res://PROJECT_STAMPEDE_FILES/MX_WORLD/city_kit/"
const DROP_DIR := "res://PROJECT_STAMPEDE_FILES/MX_WORLD/drop_in"
var LOTS := 5
const P := 60.67          # intersection to intersection
const HALF_X := 12.33     # half of the intersection piece
const TILE := 6.0         # street tile length
const ROAD_HALF := 9.4    # half of the asphalt width

var spawn_pos := Vector3.ZERO
var origin := Vector2.ZERO
var _cache := {}
var _ready_done := false

func _scene(n: String) -> PackedScene:
	if not _cache.has(n):
		var ps = load(KIT + n + ".gltf")
		_cache[n] = ps
		if ps != null:
			var tmp: Node = ps.instantiate()
			_fix_mats(tmp)   # shared meshes: fixes every copy
			tmp.free()
	return _cache[n]

func _fix_mats(n: Node) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var m = mi.mesh.surface_get_material(s)
			if m is BaseMaterial3D and m.vertex_color_use_as_albedo:
				m = m.duplicate()
				m.vertex_color_use_as_albedo = false
				mi.mesh.surface_set_material(s, m)

func _put(n: String, p: Vector3, yaw := 0.0) -> Node3D:
	var ps := _scene(n)
	if ps == null:
		return null
	var s: Node3D = ps.instantiate()
	add_child(s)
	s.position = p
	s.rotation.y = yaw
	return s

func _ready() -> void:
	if OS.get_environment("MX_LOTS") != "":
		LOTS = int(OS.get_environment("MX_LOTS"))
	_build_environment()
	_build_hud()
	_build_trackpath()
	_build_ground_plane()
	_build_city()
	_load_drop_ins()
	MXGarage.in_city = true
	_spawn_bike()
	await get_tree().physics_frame
	await get_tree().physics_frame
	_respawn()
	_ready_done = true

func _exit_tree() -> void:
	MXGarage.in_city = false

func _build_ground_plane() -> void:
	var size := LOTS * P + 1200.0
	var bm := BoxMesh.new(); bm.size = Vector3(size, 1.0, size)
	var sh := BoxShape3D.new(); sh.size = Vector3(size, 1.0, size)
	_solid(self, null, sh, Vector3(0, -0.5, 0), null)      # collision, top at y=0
	var vis := MeshInstance3D.new(); vis.mesh = bm
	vis.material_override = _mat(Color(0.2, 0.2, 0.19), 1.0)
	vis.position = Vector3(0, -0.72, 0)                     # visual top at y=-0.22, under the street tiles
	add_child(vis)
	for d in [Vector3(size * 0.5, 0, 0), Vector3(-size * 0.5, 0, 0), Vector3(0, 0, size * 0.5), Vector3(0, 0, -size * 0.5)]:
		var ws := BoxShape3D.new()
		ws.size = Vector3(4, 60, size) if absf(d.x) > 0.0 else Vector3(size, 60, 4)
		_solid(self, null, ws, d + Vector3(0, 30, 0), null)

func _build_city() -> void:
	var rng2 := RandomNumberGenerator.new(); rng2.seed = 99
	var n := LOTS + 1
	var o := -LOTS * P * 0.5
	origin = Vector2(o, o)
	var buildings := ["Building_Large_2", "Building_Medium_2_001", "Building_Small_1"]
	# intersections
	for j in n:
		for i in n:
			var c := Vector3(o + i * P, 0, o + j * P)
			var edge_x := i == 0 or i == n - 1
			var edge_z := j == 0 or j == n - 1
			_put("Street_4WayIntersection", c)
	# straight streets between intersections (tiles run along their local X)
	for j in n:
		for i in LOTS:
			for t in 6:
				var x := o + i * P + HALF_X + TILE * 0.5 + t * TILE
				_put("Street_4Lane", Vector3(x, 0, o + j * P))
	for i in n:
		for j in LOTS:
			for t in 6:
				var z := o + j * P + HALF_X + TILE * 0.5 + t * TILE
				_put("Street_4Lane", Vector3(o + i * P, 0, z), PI * 0.5)
	# sidewalks along the lots
	for j in LOTS:
		for i in LOTS:
			var lx := o + i * P + HALF_X
			var lz := o + j * P + HALF_X
			for t in 12:
				var a := 1.5 + t * 3.0
				_put("Sidewalk_Straight_3m", Vector3(lx + a, 0, lz + 1.5), 0.0)
				_put("Sidewalk_Straight_3m", Vector3(lx + a, 0, lz + 36.0 - 1.5), PI)
				_put("Sidewalk_Straight_3m", Vector3(lx + 1.5, 0, lz + a), PI * 0.5)
				_put("Sidewalk_Straight_3m", Vector3(lx + 36.0 - 1.5, 0, lz + a), -PI * 0.5)
			# buildings: two rows of two, inside the sidewalk ring
			var rows := [[lz + 3.0, 0.0], [lz + 36.0 - 3.0, PI]]
			for r in rows:
				var x := lx + 3.0
				var cnt := 0
				while cnt < 2:
					var bn: String = buildings[rng2.randi() % buildings.size()]
					var bb := _bounds(bn)
					var w: float = bb.size.x
					if x + w > lx + 36.0 - 3.0 + 0.5:
						bn = "Building_Small_1"; bb = _bounds(bn); w = bb.size.x
					_place_building(bn, bb, x, r[0], r[1], lx, lz)
					x += w + 0.5
					cnt += 1
	# a few ramps on the long streets
	var ramp_mat := _mat(Color(0.28, 0.28, 0.3))
	for k in 8:
		var i := rng2.randi() % LOTS
		var j := rng2.randi() % n
		_ramp_box(Vector3(o + i * P + HALF_X + 14.0, 0, o + j * P), 0.0, ramp_mat)
	# centre intersection spawn
	var ci := LOTS / 2
	spawn_pos = Vector3(o + ci * P + 18.0, 1.4, o + ci * P + 3.0)

var _bcache := {}
func _bounds(n: String) -> AABB:
	if _bcache.has(n):
		return _bcache[n]
	var s: Node3D = _scene(n).instantiate()
	var box := AABB(); var first := true
	for mi in s.find_children("*", "MeshInstance3D", true, false):
		var a: AABB = mi.get_aabb()
		a = mi.transform * a
		box = a if first else box.merge(a); first = false
	s.free()
	_bcache[n] = box
	return box

func _place_building(n: String, bb: AABB, x: float, z_edge: float, yaw: float, lx: float, lz: float) -> void:
	# put the footprint's near edge on the row line
	var s := _put(n, Vector3.ZERO, yaw)
	if s == null:
		return
	var cx := bb.position.x + bb.size.x * 0.5
	var cz := bb.position.z + bb.size.z * 0.5
	var depth := bb.size.z
	var centre := Vector3(x + bb.size.x * 0.5, 0, z_edge + (depth * 0.5 if yaw == 0.0 else -depth * 0.5))
	var local_c := Vector3(cx, 0, cz)
	s.position = centre - Basis(Vector3.UP, yaw) * local_c
	# box collider
	var body := StaticBody3D.new()
	body.collision_layer = ENV_LAYER_BIT | DUST_LAYER_BIT
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new(); bs.size = Vector3(bb.size.x, maxf(bb.size.y, 4.0), bb.size.z)
	cs.shape = bs
	body.add_child(cs)
	body.position = centre + Vector3(0, bs.size.y * 0.5, 0)
	body.rotation.y = 0.0
	add_child(body)

func _ramp_box(p: Vector3, yaw: float, mat: Material) -> void:
	var ang := deg_to_rad(16.0)
	var bm := BoxMesh.new(); bm.size = Vector3(10.0, 0.5, 6.0)
	var sh := BoxShape3D.new(); sh.size = bm.size
	var b := _solid(self, bm, sh, Vector3(p.x, sin(ang) * 3.0, p.z), mat)
	b.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.FORWARD, -ang)

func _load_drop_ins() -> void:
	var d := DirAccess.open(DROP_DIR)
	if d == null:
		return
	var i := 0
	for f in d.get_files():
		var fn := f.trim_suffix(".remap")
		if fn.get_extension().to_lower() in ["glb", "gltf", "fbx", "obj"]:
			var ps = load(DROP_DIR + "/" + fn)
			if ps is PackedScene:
				var node: Node3D = ps.instantiate()
				add_child(node)
				node.position = spawn_pos + Vector3(10.0 + i * 20.0, -1.4, 25.0)
				for mi in node.find_children("*", "MeshInstance3D", true, false):
					var body := StaticBody3D.new()
					body.collision_layer = ENV_LAYER_BIT | DUST_LAYER_BIT
					body.collision_mask = 0
					var cs := CollisionShape3D.new()
					cs.shape = mi.mesh.create_trimesh_shape()
					body.add_child(cs); mi.add_child(body)
				i += 1

func _spawn_bike() -> void:
	super._spawn_bike()
	PhysicsServer3D.body_set_state(bike.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis(Vector3.UP, PI * 0.5), spawn_pos))

func _build_trackpath() -> void:
	var path := Path3D.new(); path.name = "TrackPath"
	var cv := Curve3D.new()
	for p in [Vector3(-100, 1, -100), Vector3(100, 1, -100), Vector3(100, 1, 100), Vector3(-100, 1, 100), Vector3(-100, 1, -100)]:
		cv.add_point(p)
	path.curve = cv
	path.add_to_group("TrackPath")
	add_child(path)

func _process(delta: float) -> void:
	_clock += delta
	if not _ready_done or not is_instance_valid(bike):
		return
	var kmh := 0.0
	if bike.has_method("current_speed"): kmh = bike.current_speed()
	hud.text = "%d km/h   $%d   LEVEL %d\nFREEPLAY CITY   Q / LB: WHEELIE   H / X: STUNT   TAB: respawn   ESC: menu" % [int(kmh), MXGarage.money, MXGarage.level()]
	if bike.global_position.y < -20.0:
		_respawn()

func _respawn() -> void:
	bike.linear_velocity = Vector3.ZERO
	bike.angular_velocity = Vector3.ZERO
	bike.global_transform = Transform3D(Basis(Vector3.UP, PI * 0.5), spawn_pos)
	PhysicsServer3D.body_set_state(bike.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis(Vector3.UP, PI * 0.5), spawn_pos))
