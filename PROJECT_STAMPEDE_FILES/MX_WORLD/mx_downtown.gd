extends "res://PROJECT_STAMPEDE_FILES/MX_WORLD/mx_city.gd"
## FREEPLAY: downtown city built from the Quaternius "Downtown City MegaKit" (CC0)
## in city_kit/. Irregular blob-shaped city: streets, sidewalks, buildings, parks, street lights, benches, bins, trees.
## Models you put in drop_in/ are added next to the start.

const KIT := "res://PROJECT_STAMPEDE_FILES/MX_WORLD/city_kit/"
const DROP_DIR := "res://PROJECT_STAMPEDE_FILES/MX_WORLD/drop_in"
var LOTS := 9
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

func _lot_active(i: int, j: int) -> bool:
	if i < 0 or j < 0 or i >= LOTS or j >= LOTS:
		return false
	var c := (LOTS - 1) * 0.5
	var h := float(abs(hash(Vector2i(i * 7 + 3, j * 13 + 5))) % 1000) / 1000.0
	var d := Vector2(i - c, j - c)
	d.y *= 1.12
	return d.length() + (h - 0.5) * 1.6 < LOTS * 0.5 + 0.1

func _build_city() -> void:
	var rng2 := RandomNumberGenerator.new(); rng2.seed = 99
	var n := LOTS + 1
	var o := -LOTS * P * 0.5
	origin = Vector2(o, o)
	var buildings := ["Building_Large_2", "Building_Medium_2_001", "Building_Small_1"]
	var light_scene: PackedScene = load("res://PROJECT_STAMPEDE_FILES/MX_WORLD/props/streetlight.glb")
	var bench_scene: PackedScene = load("res://PROJECT_STAMPEDE_FILES/MX_WORLD/props/bench.glb")
	var tree_scene: PackedScene = load("res://PROJECT_STAMPEDE_FILES/MX_WORLD/props/tree.fbx")
	var light_mesh: Mesh = null
	if light_scene:
		var lt: Node = light_scene.instantiate()
		var lm := lt.find_children("*", "MeshInstance3D", true, false)
		if lm.size() > 0: light_mesh = lm[0].mesh
		lt.free()
	var tree_off := Vector3.ZERO
	if tree_scene:
		var tt: Node3D = tree_scene.instantiate()
		var tb := AABB(); var first := true
		add_child(tt)
		for mi in tt.find_children("*", "MeshInstance3D", true, false):
			var a: AABB = mi.global_transform * mi.get_aabb()
			tb = a if first else tb.merge(a); first = false
		tree_off = Vector3(-(tb.position.x + tb.size.x * 0.5), -tb.position.y, -(tb.position.z + tb.size.z * 0.5))
		tt.queue_free()
	var can_mesh := CylinderMesh.new(); can_mesh.top_radius = 0.28; can_mesh.bottom_radius = 0.25; can_mesh.height = 0.9
	var can_mat := _mat(Color(0.18, 0.2, 0.2), 0.5)
	var bench_mat := _mat(Color(0.4, 0.26, 0.14), 0.8)
	# which intersections / street segments exist (anything touching an active lot)
	var inter := {}
	for j in n:
		for i in n:
			for di in [-1, 0]:
				for dj in [-1, 0]:
					if _lot_active(i + di, j + dj):
						inter[Vector2i(i, j)] = true
	for k in inter.keys():
		_put("Street_4WayIntersection", Vector3(o + k.x * P, 0, o + k.y * P))
	for j in n:
		for i in LOTS:
			if not (_lot_active(i, j) or _lot_active(i, j - 1)):
				continue
			for t in 6:
				_put("Street_4Lane", Vector3(o + i * P + HALF_X + TILE * 0.5 + t * TILE, 0, o + j * P))
	for i in n:
		for j in LOTS:
			if not (_lot_active(i, j) or _lot_active(i - 1, j)):
				continue
			for t in 6:
				_put("Street_4Lane", Vector3(o + i * P, 0, o + j * P + HALF_X + TILE * 0.5 + t * TILE), PI * 0.5)
	var lot_body_cache := {}
	for j in LOTS:
		for i in LOTS:
			if not _lot_active(i, j):
				continue
			var lx := o + i * P + HALF_X
			var lz := o + j * P + HALF_X
			var centre := Vector3(lx + 18.0, 0, lz + 18.0)
			var dist_c := Vector2(i - (LOTS - 1) * 0.5, j - (LOTS - 1) * 0.5).length() / (LOTS * 0.5)
			var lot_root := Node3D.new(); add_child(lot_root)
			var body := StaticBody3D.new()
			body.collision_layer = ENV_LAYER_BIT | DUST_LAYER_BIT; body.collision_mask = 0
			lot_root.add_child(body)
			for t in 12:
				var a := 1.5 + t * 3.0
				_put("Sidewalk_Straight_3m", Vector3(lx + a, 0, lz + 1.5), 0.0)
				_put("Sidewalk_Straight_3m", Vector3(lx + a, 0, lz + 36.0 - 1.5), PI)
				_put("Sidewalk_Straight_3m", Vector3(lx + 1.5, 0, lz + a), PI * 0.5)
				_put("Sidewalk_Straight_3m", Vector3(lx + 36.0 - 1.5, 0, lz + a), -PI * 0.5)
			var is_park := rng2.randf() < 0.14 and dist_c < 0.85
			# street lights along the kerb, a few per side
			var lights: Array = []
			for side in 4:
				for q in [6.0, 18.0, 30.0]:
					var p := Vector3.ZERO; var yaw := 0.0
					match side:
						0: p = Vector3(lx + q, 0, lz + 0.6)
						1: p = Vector3(lx + q, 0, lz + 35.4); yaw = PI
						2: p = Vector3(lx + 0.6, 0, lz + q); yaw = PI * 0.5
						3: p = Vector3(lx + 35.4, 0, lz + q); yaw = -PI * 0.5
					if (side + int(q)) % 2 == 0 or rng2.randf() < 0.3:
						lights.append(Transform3D(Basis(Vector3.UP, yaw), p))
			if light_mesh and not lights.is_empty():
				var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = light_mesh
				mm.instance_count = lights.size()
				for k in lights.size():
					mm.set_instance_transform(k, lights[k])
					var cs := CollisionShape3D.new(); var sh := CylinderShape3D.new(); sh.radius = 0.2; sh.height = 6.0
					cs.shape = sh; cs.position = lights[k].origin + Vector3(0, 3.0, 0); body.add_child(cs)
				var mmi := MultiMeshInstance3D.new(); mmi.multimesh = mm
				mmi.visibility_range_end = 380.0
				lot_root.add_child(mmi)
			# bins at the corners, benches mid-block
			var cans := []
			for cp in [Vector3(lx + 2.0, 0.45, lz + 2.0), Vector3(lx + 34.0, 0.45, lz + 2.0), Vector3(lx + 2.0, 0.45, lz + 34.0), Vector3(lx + 34.0, 0.45, lz + 34.0)]:
				cans.append(cp)
			for cp in cans:
				var mi := MeshInstance3D.new(); mi.mesh = can_mesh; mi.material_override = can_mat
				mi.position = cp; mi.visibility_range_end = 160.0
				lot_root.add_child(mi)
				var cs := CollisionShape3D.new(); var sh := CylinderShape3D.new(); sh.radius = 0.3; sh.height = 0.9
				cs.shape = sh; cs.position = cp; body.add_child(cs)
			if bench_scene:
				for bp in [[Vector3(lx + 12.0, 0, lz + 1.4), PI * 0.5], [Vector3(lx + 24.0, 0, lz + 34.6), -PI * 0.5]]:
					var b: Node3D = bench_scene.instantiate()
					lot_root.add_child(b)
					b.position = bp[0]; b.rotation.y = bp[1]
					for mi in b.find_children("*", "MeshInstance3D", true, false):
						mi.material_override = bench_mat
						mi.visibility_range_end = 160.0
					var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(1.8, 0.8, 0.6)
					cs.shape = sh; cs.position = bp[0] + Vector3(0, 0.4, 0); cs.rotation.y = bp[1] + PI * 0.5; body.add_child(cs)
			if is_park:
				var gm := BoxMesh.new(); gm.size = Vector3(30.0, 0.2, 30.0)
				var g := MeshInstance3D.new(); g.mesh = gm; g.material_override = _mat(Color(0.25, 0.45, 0.2), 1.0)
				g.position = centre + Vector3(0, -0.05, 0); lot_root.add_child(g)
				for k in 9:
					var tp := centre + Vector3(rng2.randf_range(-12, 12), 0, rng2.randf_range(-12, 12))
					_tree_at(lot_root, body, tree_scene, tree_off, tp, rng2)
			else:
				# buildings: two rows of two, inside the sidewalk ring
				var big := dist_c < 0.5
				var rows := [[lz + 3.0, 0.0], [lz + 36.0 - 3.0, PI]]
				for r in rows:
					var x := lx + 3.0
					var cnt := 0
					while cnt < 2:
						var bn: String = buildings[rng2.randi() % buildings.size()]
						if not big and bn == "Building_Large_2" and rng2.randf() < 0.6:
							bn = "Building_Medium_2_001"
						var bb := _bounds(bn)
						var w: float = bb.size.x
						if x + w > lx + 36.0 - 3.0 + 0.5:
							bn = "Building_Small_1"; bb = _bounds(bn); w = bb.size.x
						_place_building(bn, bb, x, r[0], r[1], lx, lz)
						x += w + 0.5
						cnt += 1
				# street trees on the sidewalk corners
				for tp in [Vector3(lx + 7.0, 0, lz + 2.2), Vector3(lx + 29.0, 0, lz + 33.8), Vector3(lx + 2.2, 0, lz + 29.0), Vector3(lx + 33.8, 0, lz + 7.0)]:
					if rng2.randf() < 0.7:
						_tree_at(lot_root, body, tree_scene, tree_off, tp, rng2, 0.55)
	# spawn: near the middle intersection, on an existing street
	var ci := LOTS / 2
	spawn_pos = Vector3(o + ci * P + 18.0, 1.4, o + ci * P + 3.0)

func _tree_at(parent: Node3D, body: StaticBody3D, tree_scene: PackedScene, off: Vector3, p: Vector3, r: RandomNumberGenerator, base_scale := 0.9) -> void:
	if tree_scene == null:
		return
	var t: Node3D = tree_scene.instantiate()
	parent.add_child(t)
	var sc := base_scale * (0.8 + r.randf() * 0.4)
	t.scale = Vector3.ONE * sc
	t.rotation.y = r.randf() * TAU
	t.position = p + Basis(Vector3.UP, t.rotation.y) * (off * sc)
	for mi in t.find_children("*", "MeshInstance3D", true, false):
		mi.visibility_range_end = 220.0
	var cs := CollisionShape3D.new(); var sh := CylinderShape3D.new(); sh.radius = 0.35; sh.height = 3.0
	cs.shape = sh; cs.position = p + Vector3(0, 1.5, 0); body.add_child(cs)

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
	for mi in s.find_children("*", "MeshInstance3D", true, false):
		mi.visibility_range_end = 420.0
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
