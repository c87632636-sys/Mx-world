extends "res://PROJECT_STAMPEDE_FILES/MX_WORLD/mx_city.gd"
## FREEPLAY open world: a big hilly dirt-bike playground (trails, jumps,
## rollers, shacks, trees). Generated at load time from noise, so it stays tiny.

const CELLS := 256
const STEP := 8.0
const AMP := 55.0
const HALF := CELLS * STEP * 0.5

var noise := FastNoiseLite.new()
var ridge := FastNoiseLite.new()
var kickers: Array = []   # [Vector2, radius, height]
var heights := PackedFloat32Array()

func _ready() -> void:
	rng.seed = 424242
	noise.seed = 7; noise.frequency = 0.0016; noise.fractal_octaves = 4
	ridge.seed = 21; ridge.frequency = 0.0045
	for i in 14:
		var a := rng.randf() * TAU
		var d := 220.0 + rng.randf() * 700.0
		kickers.append([Vector2(cos(a), sin(a)) * d, 9.0 + rng.randf() * 8.0, 4.0 + rng.randf() * 6.0])
	_build_environment()
	_build_terrain()
	_build_walls()
	_build_props()
	_build_trackpath()
	_build_hud()
	_spawn_bike()
	MXGarage.in_city = true

func _exit_tree() -> void:
	MXGarage.in_city = false

# ---------------------------------------------------------------- height field
func height_at(x: float, z: float) -> float:
	var h := (noise.get_noise_2d(x, z) * 0.5 + 0.5) * AMP
	var r := absf(ridge.get_noise_2d(x, z))
	h += (1.0 - smoothstep(0.0, 0.25, r)) * 6.0
	for k in kickers:
		var d: float = Vector2(x, z).distance_to(k[0])
		if d < k[1] * 2.2:
			h += k[2] * exp(-pow(d / k[1], 2.0))
	# roller field east of the start
	if x > 70.0 and x < 330.0 and absf(z) < 7.0:
		var edge := smoothstep(0.0, 1.0, minf((x - 70.0) / 12.0, (330.0 - x) / 12.0)) * (1.0 - smoothstep(4.0, 7.0, absf(z)))
		h += (0.5 + 0.5 * sin(x / 9.0 * TAU)) * 1.6 * edge
	# flat start area
	var d0 := Vector2(x, z).length()
	var flat := 1.0 - smoothstep(110.0, 300.0, d0)
	var base := 4.0
	return lerpf(h, base, flat)

func _build_terrain() -> void:
	var n := CELLS + 1
	heights.resize(n * n)
	for j in n:
		for i in n:
			heights[j * n + i] = height_at(-HALF + i * STEP, -HALF + j * STEP)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grass := Color(0.30, 0.45, 0.2)
	var dirt := Color(0.55, 0.4, 0.24)
	var rock := Color(0.45, 0.42, 0.4)
	var cols := PackedColorArray(); cols.resize(n * n)
	var verts := PackedVector3Array(); verts.resize(n * n)
	for j in n:
		for i in n:
			var x := -HALF + i * STEP
			var z := -HALF + j * STEP
			var h: float = heights[j * n + i]
			verts[j * n + i] = Vector3(x, h, z)
			var hx: float = heights[j * n + mini(i + 1, n - 1)] - heights[j * n + maxi(i - 1, 0)]
			var hz: float = heights[mini(j + 1, n - 1) * n + i] - heights[maxi(j - 1, 0) * n + i]
			var slope := Vector2(hx, hz).length() / (2.0 * STEP)
			var c := grass.lerp(Color(0.38, 0.5, 0.22), noise.get_noise_2d(x * 3.0, z * 3.0) * 0.5 + 0.5)
			var tr := absf(ridge.get_noise_2d(x + 900.0, z - 400.0))
			c = c.lerp(dirt, 1.0 - smoothstep(0.0, 0.05, tr))
			if x > 70.0 and x < 330.0 and absf(z) < 7.0:
				c = dirt
			if Vector2(x, z).length() < 130.0:
				c = c.lerp(dirt, 0.5)
			c = c.lerp(rock, smoothstep(0.45, 0.9, slope))
			if h > AMP * 0.8:
				c = c.lerp(Color(0.85, 0.85, 0.88), smoothstep(0.8, 1.0, h / AMP))
			cols[j * n + i] = c
	for j in CELLS:
		for i in CELLS:
			for t in [[0, 0, 1, 0, 0, 1], [1, 0, 1, 1, 0, 1]]:
				for k in 3:
					var idx: int = (j + t[k * 2 + 1]) * n + (i + t[k * 2])
					st.set_color(cols[idx])
					st.add_vertex(verts[idx])
	st.generate_normals()
	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	var body := StaticBody3D.new()
	body.collision_layer = ENV_LAYER_BIT | DUST_LAYER_BIT
	body.collision_mask = 0
	var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = mat
	body.add_child(mi)
	var hs := HeightMapShape3D.new()
	hs.map_width = n; hs.map_depth = n
	hs.map_data = heights
	var cs := CollisionShape3D.new(); cs.shape = hs
	cs.scale = Vector3(STEP, 1.0, STEP)
	body.add_child(cs)
	add_child(body)

func _build_walls() -> void:
	for d in [Vector3(HALF, 0, 0), Vector3(-HALF, 0, 0), Vector3(0, 0, HALF), Vector3(0, 0, -HALF)]:
		var ws := BoxShape3D.new()
		ws.size = Vector3(4, 200, HALF * 2) if absf(d.x) > 0.0 else Vector3(HALF * 2, 200, 4)
		_solid(self, null, ws, d + Vector3(0, 60, 0), null)

# ---------------------------------------------------------------- props
func _ground(x: float, z: float) -> float:
	return height_at(x, z)

func _build_props() -> void:
	var shack_cols := [Color(0.62, 0.45, 0.3), Color(0.5, 0.52, 0.55), Color(0.65, 0.3, 0.25), Color(0.3, 0.5, 0.6), Color(0.7, 0.62, 0.35)]
	# shacks around the start
	for i in 16:
		var a := rng.randf() * TAU
		var d := 45.0 + rng.randf() * 80.0
		var p := Vector3(cos(a) * d, 0, sin(a) * d)
		if absf(p.z) < 20.0 and p.x > 0.0:
			continue
		var s := Vector3(5 + rng.randf() * 3, 3.0, 5 + rng.randf() * 3)
		var y := _ground(p.x, p.z)
		var col: Color = shack_cols[rng.randi() % shack_cols.size()]
		var bm := BoxMesh.new(); bm.size = s
		var sh := BoxShape3D.new(); sh.size = s
		var yaw := rng.randf() * TAU
		_solid(self, bm, sh, Vector3(p.x, y + s.y * 0.5, p.z), _mat(col), yaw)
		var roof := PrismMesh.new(); roof.size = Vector3(s.x + 1.0, 1.6, s.z + 1.0)
		var rm := MeshInstance3D.new(); rm.mesh = roof; rm.material_override = _mat(Color(0.3, 0.2, 0.18))
		rm.position = Vector3(p.x, y + s.y + 0.8, p.z); rm.rotation.y = yaw
		add_child(rm)
	# jump ramps
	var ramp_mat := _mat(Color(0.6, 0.45, 0.28))
	for i in 36:
		var a := rng.randf() * TAU
		var d := 140.0 + rng.randf() * 900.0
		var p := Vector3(cos(a) * d, 0, sin(a) * d)
		_ramp(p, rng.randf() * TAU, 5.0 + rng.randf() * 4.0, 12.0 + rng.randf() * 8.0, 16.0 + rng.randf() * 10.0, ramp_mat)
	# stunt park by the start: ramps in a row
	for i in 6:
		_ramp(Vector3(-40.0 - i * 28.0, 0, 30.0), -PI * 0.5, 7.0, 10.0 + i * 2.0, 14.0 + i * 3.0, ramp_mat)
	# sign
	var sm := BoxMesh.new(); sm.size = Vector3(10, 3, 0.4)
	var sh2 := BoxShape3D.new(); sh2.size = sm.size
	_solid(self, sm, sh2, Vector3(75.0, _ground(75, 12) + 4.0, 12.0), _mat(Color(1.0, 0.85, 0.1)))
	# trees via multimesh crowns + trunk colliders
	var trunk := CylinderMesh.new(); trunk.top_radius = 0.3; trunk.bottom_radius = 0.45; trunk.height = 3.0
	var crown := SphereMesh.new(); crown.radius = 2.6; crown.height = 5.0
	var mmc := MultiMesh.new(); mmc.transform_format = MultiMesh.TRANSFORM_3D; mmc.mesh = crown
	var mmt := MultiMesh.new(); mmt.transform_format = MultiMesh.TRANSFORM_3D; mmt.mesh = trunk
	var tb := StaticBody3D.new(); tb.collision_layer = ENV_LAYER_BIT | DUST_LAYER_BIT; tb.collision_mask = 0
	var pts: Array = []
	var tries := 0
	while pts.size() < 700 and tries < 4000:
		tries += 1
		var x := rng.randf_range(-HALF + 20, HALF - 20)
		var z := rng.randf_range(-HALF + 20, HALF - 20)
		if Vector2(x, z).length() < 90.0 or (x > 60.0 and x < 340.0 and absf(z) < 20.0):
			continue
		var h := _ground(x, z)
		if h > AMP * 0.7:
			continue
		if absf(ridge.get_noise_2d(x + 900.0, z - 400.0)) < 0.05:
			continue
		pts.append(Vector3(x, h, z))
	mmc.instance_count = pts.size(); mmt.instance_count = pts.size()
	var tshape := CylinderShape3D.new(); tshape.radius = 0.5; tshape.height = 3.0
	for i in pts.size():
		var p: Vector3 = pts[i]
		var sc := 0.8 + rng.randf() * 0.9
		mmt.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(sc, sc, sc)), p + Vector3(0, 1.5 * sc, 0)))
		mmc.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(sc, sc, sc)), p + Vector3(0, 4.4 * sc, 0)))
		var cs := CollisionShape3D.new(); cs.shape = tshape
		cs.position = p + Vector3(0, 1.5 * sc, 0)
		tb.add_child(cs)
	add_child(tb)
	var mt := MultiMeshInstance3D.new(); mt.multimesh = mmt; mt.material_override = _mat(Color(0.4, 0.28, 0.18)); add_child(mt)
	var mc := MultiMeshInstance3D.new(); mc.multimesh = mmc; mc.material_override = _mat(Color(0.18, 0.42, 0.2)); add_child(mc)
	# rocks
	var rock_mat := _mat(Color(0.5, 0.48, 0.46))
	for i in 150:
		var x := rng.randf_range(-HALF + 20, HALF - 20)
		var z := rng.randf_range(-HALF + 20, HALF - 20)
		if Vector2(x, z).length() < 100.0:
			continue
		var r := 0.8 + rng.randf() * 2.2
		var sm2 := SphereMesh.new(); sm2.radius = r; sm2.height = r * 1.4
		var ss := SphereShape3D.new(); ss.radius = r * 0.8
		_solid(self, sm2, ss, Vector3(x, _ground(x, z) + r * 0.2, z), rock_mat)

func _ramp(p: Vector3, yaw: float, width: float, length: float, _lip: float, mat: Material) -> void:
	var ang := deg_to_rad(18.0)
	var y := _ground(p.x, p.z)
	var bm := BoxMesh.new(); bm.size = Vector3(width, 0.8, length)
	var sh := BoxShape3D.new(); sh.size = bm.size
	var b := _solid(self, bm, sh, Vector3(p.x, y + sin(ang) * length * 0.5, p.z), mat)
	b.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -ang)

# ---------------------------------------------------------------- hud / loop
func _process(delta: float) -> void:
	_clock += delta
	if not is_instance_valid(bike):
		return
	var kmh := 0.0
	if bike.has_method("current_speed"): kmh = bike.current_speed()
	hud.text = "%d km/h   $%d   LEVEL %d\nFREEPLAY OPEN WORLD   ESC: back to menu   TAB: respawn" % [int(kmh), MXGarage.money, MXGarage.level()]
	if bike.global_position.y < -30.0:
		_respawn()

func _spawn_bike() -> void:
	super._spawn_bike()
	var y := height_at(0, 0) + 1.5
	bike.global_position = Vector3(0, y, 0)
	PhysicsServer3D.body_set_state(bike.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0, y, 0)))

func _build_trackpath() -> void:
	var path := Path3D.new(); path.name = "TrackPath"
	var cv := Curve3D.new()
	for p in [Vector3(-100, 5, -100), Vector3(100, 5, -100), Vector3(100, 5, 100), Vector3(-100, 5, 100), Vector3(-100, 5, -100)]:
		cv.add_point(p)
	path.curve = cv
	path.add_to_group("TrackPath")
	add_child(path)

func _respawn() -> void:
	bike.linear_velocity = Vector3.ZERO
	bike.angular_velocity = Vector3.ZERO
	var p: Vector3 = bike.global_position
	PhysicsServer3D.body_set_state(bike.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis(Vector3.UP, PI), Vector3(p.x, height_at(p.x, p.z) + 2.0, p.z)))
