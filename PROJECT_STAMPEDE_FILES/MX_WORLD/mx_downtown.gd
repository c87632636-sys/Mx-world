extends "res://PROJECT_STAMPEDE_FILES/MX_WORLD/mx_city.gd"
## MX WORLD OPEN WORLD: a huge streamed downtown city (Quaternius Downtown City MegaKit, CC0)
## with Forza-style street races, speed traps and wheelie challenges scattered around it.
## Lots are built around the player as you ride and freed behind you.

const KIT := "res://PROJECT_STAMPEDE_FILES/MX_WORLD/city_kit/"
const DROP_DIR := "res://PROJECT_STAMPEDE_FILES/MX_WORLD/drop_in"
const P := 60.67          # intersection to intersection
const HALF_X := 12.33     # half of the intersection piece
const TILE := 6.0
const CITY_R := 28.0      # city radius in lots (about 1.7 km)
var LOAD_R := 7
var UNLOAD_R := 9
const PEDS := ["fem_ped_2", "fem_ped_3", "fem_ped_4"]

var loaded := {}                 # Vector2i -> Node3D
var queue: Array = []
var noise := FastNoiseLite.new()
var _scene_cache := {}
var _mm_cache := {}
var _bcache := {}
var spawn_pos := Vector3(18, 1.4, 3)
var _ready_done := false
var _build_budget := 0.0
var markers := {}                # Vector2i -> Dictionary (event definitions that exist right now)
var done_until := {}             # Vector2i -> clock time when it can be played again
var ev = null                    # the active event (Dictionary) or null
var gates_root: Node3D = null
var rival: Node3D = null
var toast_line := ""
var _minimap: Control = null
var _ev_text := ""

func _ready() -> void:
	if OS.get_environment("MX_LOAD_R") != "":
		LOAD_R = int(OS.get_environment("MX_LOAD_R")); UNLOAD_R = LOAD_R + 2
	noise.seed = 4242; noise.frequency = 0.09; noise.fractal_octaves = 3
	_build_environment()
	_build_hud()
	_build_trackpath()
	_build_ground_plane()
	var mm := load("res://PROJECT_STAMPEDE_FILES/MX_WORLD/mx_minimap.gd")
	_minimap = Control.new(); _minimap.set_script(mm)
	_minimap.world = self
	_minimap.custom_minimum_size = Vector2(190, 190); _minimap.size = Vector2(190, 190)
	_minimap.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_minimap.offset_left = -214; _minimap.offset_top = -214; _minimap.offset_right = -24; _minimap.offset_bottom = -24
	hud.get_parent().add_child(_minimap)
	gates_root = Node3D.new(); add_child(gates_root)
	MXGarage.in_city = true
	_spawn_bike()
	# build the lots right around the start before the player drops in
	_update_stream(true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_respawn()
	_ready_done = true

func _exit_tree() -> void:
	MXGarage.in_city = false

# ------------------------------------------------------------------ world rules
func lot_active(i: int, j: int) -> bool:
	var d := Vector2(i, j).length()
	return d + noise.get_noise_2d(i, j) * 5.0 < CITY_R

func inter_exists(i: int, j: int) -> bool:
	return lot_active(i - 1, j - 1) or lot_active(i, j - 1) or lot_active(i - 1, j) or lot_active(i, j)

func _h(i: int, j: int, salt := 0) -> int:
	return abs(hash(Vector3i(i * 31 + salt, j * 17 + 7, salt * 13 + 5)))

func inter_pos(i: int, j: int) -> Vector3:
	return Vector3(i * P, 0.0, j * P)

func _build_ground_plane() -> void:
	var size := 40000.0
	var sh := BoxShape3D.new(); sh.size = Vector3(size, 1.0, size)
	_solid(self, null, sh, Vector3(0, -0.5, 0), null)
	var bm := PlaneMesh.new(); bm.size = Vector2(size, size)
	var vis := MeshInstance3D.new(); vis.mesh = bm
	vis.material_override = _mat(Color(0.22, 0.24, 0.2), 1.0)
	vis.position = Vector3(0, -0.22, 0)
	add_child(vis)

# ------------------------------------------------------------------ kit helpers
func _scene(n: String) -> PackedScene:
	if not _scene_cache.has(n):
		var ps = load(KIT + n + ".gltf")
		_scene_cache[n] = ps
		if ps != null:
			var tmp: Node = ps.instantiate()
			_fix_mats(tmp)
			tmp.free()
	return _scene_cache[n]

func _fix_mats(n: Node) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var m = mi.mesh.surface_get_material(s)
			if m is BaseMaterial3D and m.vertex_color_use_as_albedo:
				m = m.duplicate()
				m.vertex_color_use_as_albedo = false
				mi.mesh.surface_set_material(s, m)

# [Mesh, Transform3D] of the first mesh of a kit piece (for MultiMesh use)
func _kit_mesh(n: String) -> Array:
	if _mm_cache.has(n):
		return _mm_cache[n]
	var res := []
	var ps := _scene(n)
	if ps != null:
		var s: Node3D = ps.instantiate()
		var mis := s.find_children("*", "MeshInstance3D", true, false)
		if mis.size() > 0:
			var mi: MeshInstance3D = mis[0]
			var xf := Transform3D.IDENTITY
			var cur: Node = mi
			while cur != null and cur != s:
				if cur is Node3D: xf = cur.transform * xf
				cur = cur.get_parent()
			res = [mi.mesh, xf]
		s.free()
	_mm_cache[n] = res
	return res

func _bounds(n: String) -> AABB:
	if _bcache.has(n):
		return _bcache[n]
	var s: Node3D = _scene(n).instantiate()
	var box := AABB(); var first := true
	for mi in s.find_children("*", "MeshInstance3D", true, false):
		var a: AABB = mi.transform * mi.get_aabb()
		box = a if first else box.merge(a); first = false
	s.free()
	_bcache[n] = box
	return box

func _flush_mm(parent: Node3D, mmd: Dictionary) -> void:
	for n in mmd.keys():
		var km := _kit_mesh(n)
		if km.is_empty():
			continue
		var arr: Array = mmd[n]
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = km[0]
		mm.instance_count = arr.size()
		for k in arr.size():
			mm.set_instance_transform(k, arr[k] * km[1])
		var mmi := MultiMeshInstance3D.new(); mmi.multimesh = mm
		mmi.visibility_range_end = 520.0
		parent.add_child(mmi)

# ------------------------------------------------------------------ streaming
func _process(delta: float) -> void:
	_clock += delta
	if not _ready_done or not is_instance_valid(bike):
		return
	_update_stream(false)
	_update_events(delta)
	var kmh := 0.0
	if bike.has_method("current_speed"): kmh = bike.current_speed()
	hud.text = "%d km/h   $%d   LEVEL %d\n%s\nQ/LB wheelie   H/X stunt   TAB respawn   V garage   E cancel event   ESC menu" % [int(kmh), MXGarage.money, MXGarage.level(), _ev_text]
	if bike.global_position.y < -20.0:
		_respawn()

func _player_lot() -> Vector2i:
	var p: Vector3 = bike.global_position if is_instance_valid(bike) else spawn_pos
	return Vector2i(floori((p.x - HALF_X) / P + 0.5), floori((p.z - HALF_X) / P + 0.5))

func _update_stream(burst: bool) -> void:
	var c := _player_lot()
	# unload far lots
	for k in loaded.keys():
		if absi(k.x - c.x) > UNLOAD_R or absi(k.y - c.y) > UNLOAD_R:
			loaded[k].queue_free()
			loaded.erase(k)
			markers.erase(k)
	# queue near lots, closest first
	var want: Array = []
	for dj in range(-LOAD_R, LOAD_R + 1):
		for di in range(-LOAD_R, LOAD_R + 1):
			var k := Vector2i(c.x + di, c.y + dj)
			if loaded.has(k):
				continue
			if not (lot_active(k.x, k.y) or inter_exists(k.x, k.y)):
				loaded[k] = null  # mark empty so we do not retry; freed by distance below
				continue
			want.append([di * di + dj * dj, k])
	want.sort_custom(func(a, b): return a[0] < b[0])
	var n := 400 if burst else 1
	if burst:
		for w in want:
			if w[0] <= 8:
				_build_lot(w[1])
	else:
		for w in want.slice(0, n):
			_build_lot(w[1])
	for k in loaded.keys():
		if loaded[k] == null and (absi(k.x - c.x) > UNLOAD_R or absi(k.y - c.y) > UNLOAD_R):
			loaded.erase(k)

func _put_mm(mmd: Dictionary, n: String, p: Vector3, yaw := 0.0) -> void:
	if not mmd.has(n):
		mmd[n] = []
	mmd[n].append(Transform3D(Basis(Vector3.UP, yaw), p))

func _build_lot(k: Vector2i) -> void:
	var i := k.x; var j := k.y
	var root := Node3D.new(); add_child(root); loaded[k] = root
	var body := StaticBody3D.new()
	body.collision_layer = ENV_LAYER_BIT | DUST_LAYER_BIT; body.collision_mask = 0
	root.add_child(body)
	var mmd := {}
	var h := _h(i, j)
	var rng2 := RandomNumberGenerator.new(); rng2.seed = h
	var inter := inter_pos(i, j)
	# streets owned by this lot (the intersection at its corner and the two arms)
	if inter_exists(i, j):
		_put_mm(mmd, "Street_4WayIntersection", inter)
	if lot_active(i, j) or lot_active(i, j - 1):
		for t in 6:
			_put_mm(mmd, "Street_4Lane", Vector3(inter.x + HALF_X + TILE * 0.5 + t * TILE, 0, inter.z))
	if lot_active(i, j) or lot_active(i - 1, j):
		for t in 6:
			_put_mm(mmd, "Street_4Lane", Vector3(inter.x, 0, inter.z + HALF_X + TILE * 0.5 + t * TILE), PI * 0.5)
	if lot_active(i, j):
		var lx := inter.x + HALF_X
		var lz := inter.z + HALF_X
		var dist_c := Vector2(i, j).length() / CITY_R
		for t in 12:
			var a := 1.5 + t * 3.0
			_put_mm(mmd, "Sidewalk_Straight_3m", Vector3(lx + a, 0, lz + 1.5), 0.0)
			_put_mm(mmd, "Sidewalk_Straight_3m", Vector3(lx + a, 0, lz + 34.5), PI)
			_put_mm(mmd, "Sidewalk_Straight_3m", Vector3(lx + 1.5, 0, lz + a), PI * 0.5)
			_put_mm(mmd, "Sidewalk_Straight_3m", Vector3(lx + 34.5, 0, lz + a), -PI * 0.5)
		_lot_props(root, body, lx, lz, rng2)
		var park_chance := 0.08 + dist_c * 0.35
		var is_park := rng2.randf() < park_chance
		if is_park:
			_build_park(root, body, lx, lz, rng2)
		else:
			var rows := 2 if dist_c < 0.55 else 1
			_build_buildings(root, body, lx, lz, rng2, rows, dist_c < 0.25)
	_flush_mm(root, mmd)
	_maybe_event(root, i, j)

func _lot_props(root: Node3D, body: StaticBody3D, lx: float, lz: float, rng2: RandomNumberGenerator) -> void:
	var light_mesh := _prop_mesh("streetlight")
	if light_mesh != null:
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
		if not lights.is_empty():
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = light_mesh
			mm.instance_count = lights.size()
			for k in lights.size():
				mm.set_instance_transform(k, lights[k])
				var cs := CollisionShape3D.new(); var sh := CylinderShape3D.new(); sh.radius = 0.2; sh.height = 6.0
				cs.shape = sh; cs.position = lights[k].origin + Vector3(0, 3.0, 0); body.add_child(cs)
			var mmi := MultiMeshInstance3D.new(); mmi.multimesh = mm; mmi.visibility_range_end = 380.0
			root.add_child(mmi)
	# bins
	var can_mesh := _can_mesh()
	for cp in [Vector3(lx + 2.0, 0.45, lz + 2.0), Vector3(lx + 34.0, 0.45, lz + 34.0)]:
		var mi := MeshInstance3D.new(); mi.mesh = can_mesh; mi.material_override = _mat(Color(0.18, 0.2, 0.2), 0.5)
		mi.position = cp; mi.visibility_range_end = 160.0
		root.add_child(mi)
		var cs := CollisionShape3D.new(); var sh := CylinderShape3D.new(); sh.radius = 0.3; sh.height = 0.9
		cs.shape = sh; cs.position = cp; body.add_child(cs)
	# a bench
	var bench: PackedScene = _prop_scene("bench")
	if bench:
		var b: Node3D = bench.instantiate()
		root.add_child(b)
		b.position = Vector3(lx + 12.0, 0, lz + 1.4); b.rotation.y = PI * 0.5
		for mi in b.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = _mat(Color(0.4, 0.26, 0.14), 0.8)
			mi.visibility_range_end = 160.0
		var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(1.8, 0.8, 0.6)
		cs.shape = sh; cs.position = Vector3(lx + 12.0, 0.4, lz + 1.4); body.add_child(cs)

var _props := {}
func _prop_scene(n: String) -> PackedScene:
	if not _props.has(n):
		var path := "res://PROJECT_STAMPEDE_FILES/MX_WORLD/props/%s.%s" % [n, "fbx" if n == "tree" else "glb"]
		_props[n] = load(path) if ResourceLoader.exists(path) else null
	return _props[n]

var _pm := {}
func _prop_mesh(n: String) -> Mesh:
	if _pm.has(n):
		return _pm[n]
	var m: Mesh = null
	var ps := _prop_scene(n)
	if ps:
		var s: Node = ps.instantiate()
		var l := s.find_children("*", "MeshInstance3D", true, false)
		if l.size() > 0: m = l[0].mesh
		s.free()
	_pm[n] = m
	return m

var _can: CylinderMesh = null
func _can_mesh() -> Mesh:
	if _can == null:
		_can = CylinderMesh.new(); _can.top_radius = 0.28; _can.bottom_radius = 0.25; _can.height = 0.9
	return _can

var _tree_off := Vector3.ZERO
var _tree_off_done := false
func _tree_at(parent: Node3D, body: StaticBody3D, p: Vector3, r: RandomNumberGenerator, base_scale := 0.9) -> void:
	var ts := _prop_scene("tree")
	if ts == null:
		return
	var t: Node3D = ts.instantiate()
	parent.add_child(t)
	if not _tree_off_done:
		_tree_off_done = true
		var tb := AABB(); var first := true
		for mi in t.find_children("*", "MeshInstance3D", true, false):
			var a: AABB = mi.global_transform * mi.get_aabb()
			tb = a if first else tb.merge(a); first = false
		_tree_off = Vector3(-(tb.position.x + tb.size.x * 0.5), -tb.position.y, -(tb.position.z + tb.size.z * 0.5))
	var sc := base_scale * (0.8 + r.randf() * 0.4)
	t.scale = Vector3.ONE * sc
	t.rotation.y = r.randf() * TAU
	t.position = p + Basis(Vector3.UP, t.rotation.y) * (_tree_off * sc)
	for mi in t.find_children("*", "MeshInstance3D", true, false):
		mi.visibility_range_end = 200.0
	var cs := CollisionShape3D.new(); var sh := CylinderShape3D.new(); sh.radius = 0.35; sh.height = 3.0
	cs.shape = sh; cs.position = p + Vector3(0, 1.5, 0); body.add_child(cs)

func _build_park(root: Node3D, body: StaticBody3D, lx: float, lz: float, r: RandomNumberGenerator) -> void:
	var gm := BoxMesh.new(); gm.size = Vector3(30.0, 0.2, 30.0)
	var g := MeshInstance3D.new(); g.mesh = gm; g.material_override = _mat(Color(0.25, 0.45, 0.2), 1.0)
	g.position = Vector3(lx + 18.0, -0.05, lz + 18.0); root.add_child(g)
	for k in 6:
		_tree_at(root, body, Vector3(lx + 18.0 + r.randf_range(-12, 12), 0, lz + 18.0 + r.randf_range(-12, 12)), r)

func _build_buildings(root: Node3D, body: StaticBody3D, lx: float, lz: float, r: RandomNumberGenerator, rows: int, core: bool) -> void:
	var names := ["Building_Large_2", "Building_Medium_2_001", "Building_Small_1"]
	var row_defs := [[lz + 3.0, 0.0], [lz + 33.0, PI]]
	for ri in rows:
		var rd = row_defs[ri]
		var x := lx + 3.0
		var cnt := 0
		while cnt < 2:
			var bn: String = names[r.randi() % names.size()]
			if not core and bn == "Building_Large_2" and r.randf() < 0.6:
				bn = "Building_Medium_2_001"
			var bb := _bounds(bn)
			if x + bb.size.x > lx + 33.5:
				bn = "Building_Small_1"; bb = _bounds(bn)
			_place_building(root, body, bn, bb, x, rd[0], rd[1])
			x += bb.size.x + 0.5
			cnt += 1
	# a couple of street trees
	for tp in [Vector3(lx + 7.0, 0, lz + 2.2), Vector3(lx + 29.0, 0, lz + 33.8)]:
		if r.randf() < 0.6:
			_tree_at(root, body, tp, r, 0.55)

func _place_building(root: Node3D, body: StaticBody3D, n: String, bb: AABB, x: float, z_edge: float, yaw: float) -> void:
	var ps := _scene(n)
	if ps == null:
		return
	var s: Node3D = ps.instantiate()
	root.add_child(s)
	s.rotation.y = yaw
	for mi in s.find_children("*", "MeshInstance3D", true, false):
		mi.visibility_range_end = 430.0
	var depth := bb.size.z
	var centre := Vector3(x + bb.size.x * 0.5, 0, z_edge + (depth * 0.5 if yaw == 0.0 else -depth * 0.5))
	var local_c := Vector3(bb.position.x + bb.size.x * 0.5, 0, bb.position.z + bb.size.z * 0.5)
	s.position = centre - Basis(Vector3.UP, yaw) * local_c
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new(); bs.size = Vector3(bb.size.x, maxf(bb.size.y, 4.0), bb.size.z)
	cs.shape = bs
	cs.position = centre + Vector3(0, bs.size.y * 0.5, 0)
	body.add_child(cs)

# ------------------------------------------------------------------ events (Forza style)
const EV_COLORS := {"SPRINT": Color(0.2, 0.7, 1.0), "CIRCUIT": Color(0.6, 0.4, 1.0), "SPEED TRAP": Color(1.0, 0.45, 0.1), "WHEELIE": Color(0.2, 1.0, 0.4)}

func _maybe_event(root: Node3D, i: int, j: int) -> void:
	if not inter_exists(i, j):
		return
	var hh := _h(i, j, 9)
	if hh % 11 != 0:
		return
	if Vector2(i, j).length() < 1.5:
		return
	var types := ["SPRINT", "CIRCUIT", "SPEED TRAP", "WHEELIE"]
	var t: String = types[(hh / 11) % 4]
	var def := _make_event(t, i, j, hh)
	if def.is_empty():
		return
	markers[Vector2i(i, j)] = def
	var col: Color = EV_COLORS[t]
	var pos := inter_pos(i, j)
	var cm := CylinderMesh.new(); cm.top_radius = 3.0; cm.bottom_radius = 3.0; cm.height = 60.0; cm.cap_top = false; cm.cap_bottom = false
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(col.r, col.g, col.b, 0.28); mat.emission_enabled = true; mat.emission = col; mat.emission_energy_multiplier = 1.5
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new(); mi.mesh = cm; mi.material_override = mat
	mi.position = pos + Vector3(0, 30, 0); mi.visibility_range_end = 1200.0
	mi.set_meta("event_key", Vector2i(i, j))
	root.add_child(mi)
	var lb := Label3D.new(); lb.text = def.label; lb.font_size = 96; lb.pixel_size = 0.02
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED; lb.no_depth_test = true; lb.modulate = col
	lb.outline_size = 24; lb.position = pos + Vector3(0, 14, 0); lb.visibility_range_end = 1200.0
	root.add_child(lb)
	# a couple of the game's pedestrian characters hanging around the start
	var pb := StaticBody3D.new(); root.add_child(pb)
	for k in 3:
		var pn: String = PEDS[(hh + k) % PEDS.size()]
		var path := "res://PROJECT_STAMPEDE_FILES/MODELS/LEVELPROPS/%s.tscn" % pn
		if ResourceLoader.exists(path):
			var ps = load(path)
			if ps is PackedScene:
				var pe: Node3D = ps.instantiate()
				root.add_child(pe)
				pe.position = pos + Vector3(-11.0 + k * 1.6, 0.0, 11.0 + (k % 2) * 1.2)
				pe.rotation.y = randf() * TAU
				for ap in pe.find_children("*", "AnimationPlayer", true, false):
					ap.stop()
				for at in pe.find_children("*", "AnimationTree", true, false):
					at.active = false

func _make_event(t: String, i: int, j: int, hh: int) -> Dictionary:
	var d := {"type": t, "key": Vector2i(i, j), "hh": hh}
	var rng3 := RandomNumberGenerator.new(); rng3.seed = hh
	match t:
		"SPRINT":
			var path: Array = [Vector2i(i, j)]
			var dir := Vector2i([Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)][rng3.randi() % 4])
			var steps := 7 + rng3.randi() % 5
			while path.size() <= steps:
				var cur: Vector2i = path[path.size() - 1]
				var options: Array = []
				for dd in [dir, Vector2i(dir.y, dir.x), Vector2i(-dir.y, -dir.x)]:
					var nx: Vector2i = cur + dd
					if inter_exists(nx.x, nx.y) and not (path.size() > 1 and nx == path[path.size() - 2]):
						options.append(dd)
				if options.is_empty():
					break
				if options.has(dir) and rng3.randf() < 0.55:
					pass
				else:
					dir = options[rng3.randi() % options.size()]
				path.append(cur + dir)
			if path.size() < 4:
				return {}
			d.path = path
			d.label = "SPRINT  %d m" % int((path.size() - 1) * P)
		"CIRCUIT":
			var loop: Array = [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]
			for q in loop:
				if not inter_exists(q.x, q.y):
					return {}
			var path: Array = []
			for lap in 2:
				for q in loop:
					path.append(q)
			path.append(loop[0])
			d.path = path
			d.label = "CIRCUIT  2 LAPS"
		"SPEED TRAP":
			d.target = 90 + (hh % 5) * 10
			d.label = "SPEED TRAP  %d km/h" % d.target
		"WHEELIE":
			d.goal = 60 + (hh % 5) * 20
			d.label = "WHEELIE  %d m" % d.goal
	return d

func event_list() -> Array:
	var out: Array = []
	for k in markers.keys():
		var def = markers[k]
		var ok: bool = done_until.get(k, 0.0) <= _clock
		var c: Color = EV_COLORS[def.type] if ok else Color(0.5, 0.5, 0.5)
		out.append([inter_pos(k.x, k.y), c, ok])
	return out

func _update_events(delta: float) -> void:
	var bp: Vector3 = bike.global_position
	var kmh: float = bike.current_speed() if bike.has_method("current_speed") else 0.0
	if ev == null:
		var best := ""
		var bd := 1e9
		for k in markers.keys():
			var def = markers[k]
			if done_until.get(k, 0.0) > _clock:
				continue
			var ip: Vector3 = inter_pos(k.x, k.y)
			var d: float = Vector2(bp.x - ip.x, bp.z - ip.z).length()
			if d < bd:
				bd = d; best = def.label
			if d < 8.0 and bp.y < 5.0:
				_start_event(k, def)
				return
		_ev_text = ("NEAREST EVENT: %s  (%d m)" % [best, int(bd)]) if best != "" else "RIDE AROUND - events are marked on the map"
		return
	# running an event
	var tnow: float = _clock - ev.t0
	match ev.type:
		"SPRINT", "CIRCUIT":
			var path: Array = ev.path
			var gi: int = ev.gate
			var gp: Vector3 = inter_pos(path[gi].x, path[gi].y)
			if Vector2(bp.x - gp.x, bp.z - gp.z).length() < 11.0 and bp.y < 8.0:
				ev.gate += 1
				if ev.gate >= path.size():
					_finish_event(true, tnow)
					return
				_show_gate(ev.gate)
			# rival
			ev.rival_s += ev.rival_v * delta
			_move_rival()
			var my_s: float = _path_progress(bp)
			var diff: int = int(my_s - ev.rival_s)
			_ev_text = "%s  gate %d/%d   %.1fs   RIVAL %s%d m" % [ev.def.label, ev.gate, path.size() - 1, tnow, "+" if diff >= 0 else "", diff]
			if ev.rival_s >= ev.total_len + 40.0 and ev.gate < path.size():
				pass
			if tnow > ev.total_len / ev.rival_v * 1.9 + 25.0:
				_finish_event(false, tnow)
		"SPEED TRAP":
			var ip := inter_pos(ev.key.x, ev.key.y)
			# trap gate is just past the marker, on the road ahead; measure peak speed near it
			ev.peak = maxf(ev.peak, kmh)
			var d: float = Vector2(bp.x - ip.x, bp.z - ip.z).length()
			_ev_text = "SPEED TRAP  %d / %d km/h   %.0fs left" % [int(ev.peak), ev.def.target, maxf(0.0, 12.0 - tnow)]
			if ev.peak >= ev.def.target:
				_finish_event(true, tnow)
			elif tnow > 12.0 or d > 160.0:
				_finish_event(false, tnow)
		"WHEELIE":
			ev.best = maxf(ev.best, MXGarage._wheelie_d if MXGarage._wheelie_t > 0.5 else 0.0)
			_ev_text = "WHEELIE  %d / %d m   %.0fs left" % [int(ev.best), ev.def.goal, maxf(0.0, 40.0 - tnow)]
			if ev.best >= ev.def.goal:
				_finish_event(true, tnow)
			elif tnow > 40.0:
				_finish_event(false, tnow)

func _path_progress(bp: Vector3) -> float:
	var path: Array = ev.path
	var gi: int = clampi(ev.gate, 1, path.size() - 1)
	var a := inter_pos(path[gi - 1].x, path[gi - 1].y)
	var b := inter_pos(path[gi].x, path[gi].y)
	var seg := b - a
	var tt := clampf((bp - a).dot(seg) / seg.length_squared(), 0.0, 1.0)
	return (gi - 1) * P + tt * P

func _start_event(k: Vector2i, def: Dictionary) -> void:
	ev = {"type": def.type, "key": k, "def": def, "t0": _clock, "gate": 1, "peak": 0.0, "best": 0.0, "rival_s": 0.0}
	MXGarage.toast("%s - GO!" % def.label, 2.5)
	if def.has("path"):
		var path: Array = def.path
		ev.path = path
		ev.total_len = (path.size() - 1) * P
		ev.rival_v = 17.0 + float(def.hh % 8) * 1.2
		_show_gate(1)
		_make_rival(inter_pos(path[0].x, path[0].y))
	else:
		MXGarage._wheelie_d = 0.0
		MXGarage._wheelie_t = 0.0

func _show_gate(gi: int) -> void:
	for c in gates_root.get_children():
		c.queue_free()
	var path: Array = ev.path
	for q in range(gi, mini(gi + 2, path.size())):
		var gp := inter_pos(path[q].x, path[q].y)
		var tm := TorusMesh.new(); tm.inner_radius = 6.5; tm.outer_radius = 8.0
		var mat := StandardMaterial3D.new()
		var cur := q == gi
		mat.albedo_color = Color(1, 0.9, 0.1) if cur else Color(0.2, 0.7, 1.0)
		mat.emission_enabled = true; mat.emission = mat.albedo_color; mat.emission_energy_multiplier = 1.4 if cur else 0.6
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var mi := MeshInstance3D.new(); mi.mesh = tm; mi.material_override = mat
		mi.position = gp + Vector3(0, 7.0, 0)
		# stand the ring up, facing along the road we arrive on
		var prev := inter_pos(path[q - 1].x, path[q - 1].y)
		var dirv := (gp - prev).normalized()
		mi.basis = Basis.looking_at(dirv, Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5)
		gates_root.add_child(mi)
		var beam := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.5; cm.bottom_radius = 0.5; cm.height = 80.0
		beam.mesh = cm; beam.material_override = mat; beam.position = gp + Vector3(0, 40, 0)
		gates_root.add_child(beam)

func _make_rival(p: Vector3) -> void:
	if is_instance_valid(rival):
		rival.queue_free()
	rival = Node3D.new(); add_child(rival)
	var body := MeshInstance3D.new(); var cm := CapsuleMesh.new(); cm.radius = 0.5; cm.height = 2.0
	body.mesh = cm; body.rotation.x = PI * 0.5; body.position.y = 0.9
	body.material_override = _mat(Color(0.9, 0.1, 0.1), 0.4)
	rival.add_child(body)
	var lb := Label3D.new(); lb.text = "RIVAL"; lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED; lb.pixel_size = 0.012; lb.font_size = 64
	lb.no_depth_test = true; lb.modulate = Color(1, 0.3, 0.3); lb.position = Vector3(0, 3.2, 0)
	rival.add_child(lb)
	rival.position = p

func _move_rival() -> void:
	if not is_instance_valid(rival):
		return
	var path: Array = ev.path
	var s: float = minf(ev.rival_s, ev.total_len)
	var seg := mini(int(s / P), path.size() - 2)
	var a := inter_pos(path[seg].x, path[seg].y)
	var b := inter_pos(path[seg + 1].x, path[seg + 1].y)
	var tt := (s - seg * P) / P
	var pos := a.lerp(b, tt)
	# keep to the right-hand lane, a little to the side of the centre line
	var dirv := (b - a).normalized()
	rival.position = pos + dirv.cross(Vector3.UP) * 3.0 + Vector3(0, 0.1, 0)
	rival.look_at(rival.position + dirv, Vector3.UP)

func _finish_event(win: bool, tnow: float) -> void:
	var def: Dictionary = ev.def
	var reward := 0
	if win:
		match ev.type:
			"SPRINT", "CIRCUIT":
				var rival_t: float = ev.total_len / ev.rival_v
				win = tnow < rival_t
				reward = (500 + int(ev.total_len * 0.6)) if win else 150
				MXGarage.toast(("YOU WIN!  %.1fs vs %.1fs   +$%d" if win else "RIVAL WON  %.1fs vs %.1fs   +$%d") % [tnow, rival_t, reward], 5.0)
			"SPEED TRAP":
				reward = 300 + int(ev.peak - def.target) * 5
				MXGarage.toast("SPEED TRAP PASSED  %d km/h   +$%d" % [int(ev.peak), reward], 4.0)
			"WHEELIE":
				reward = 400 + int(ev.best - def.goal) * 4
				MXGarage.toast("WHEELIE COMPLETE  %d m   +$%d" % [int(ev.best), reward], 4.0)
	else:
		MXGarage.toast("EVENT FAILED", 3.0)
	if reward > 0:
		MXGarage.add_money(reward)
		MXGarage.add_xp(reward / 2)
	done_until[ev.key] = _clock + 90.0
	_end_event()

func _end_event() -> void:
	for c in gates_root.get_children():
		c.queue_free()
	if is_instance_valid(rival):
		rival.queue_free()
	ev = null
	_ev_text = ""

# ------------------------------------------------------------------ bike / input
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

func _respawn() -> void:
	bike.linear_velocity = Vector3.ZERO
	bike.angular_velocity = Vector3.ZERO
	var p := inter_pos(_player_lot().x, _player_lot().y)
	if not is_instance_valid(bike) or Vector2(bike.global_position.x, bike.global_position.z).length() < 1.0 or bike.global_position.y < -5.0:
		p = Vector3(18, 0, 3)
	else:
		p = Vector3(inter_pos(floori(bike.global_position.x / P + 0.5), floori(bike.global_position.z / P + 0.5)))
		p += Vector3(18, 0, 3)
	p.y = 1.4
	bike.global_transform = Transform3D(Basis(Vector3.UP, PI * 0.5), p)
	PhysicsServer3D.body_set_state(bike.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis(Vector3.UP, PI * 0.5), p))

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_E and ev != null:
			MXGarage.toast("EVENT CANCELLED", 2.0)
			_end_event()
		elif e.keycode == KEY_TAB:
			_respawn()
		elif e.keycode == KEY_V:
			MXGarage.go_garage()
			return
	super._unhandled_input(e)
