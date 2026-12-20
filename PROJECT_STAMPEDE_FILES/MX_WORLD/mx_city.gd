extends Node3D
## MX WORLD CITY: a generated city grid (Uber fares), little shacks on the outskirts
## and a pump track beside the city. Built at runtime from a fixed seed.

const BIKE_FALLBACK := "res://PROJECT_STAMPEDE_FILES/MODELS/VEHICLES/DB_KMX500/PREFABS/DB_KMX500.tscn"
const DUST_LAYER_BIT := 1 << 5
const ENV_LAYER_BIT := 1
const SEED := 8675309
const BLOCKS := 8
const PITCH := 104.0          # road centre to road centre
const ROAD_W := 14.0
const BLOCK := 90.0
const GROUND_SIZE := 3200.0
# pump track
const PUMP_C := Vector3(600.0, 0.0, 0.0)
const PUMP_S := 80.0          # straight length
const PUMP_R := 30.0          # corner radius
const PUMP_W := 6.0

var rng := RandomNumberGenerator.new()
var bike: Node = null
var hud: Label
var road_points: Array = []
var shack_spots: Array = []
var pump_path: Array = []       # [pos, tangent, s]
var pump_len := 0.0
var _lap_start := -1.0
var _lap_mid := false
var _best_lap := 0.0
var _last_lap := 0.0
var _at_gate := false
var _clock := 0.0
var _mat_cache := {}

func _ready() -> void:
	rng.seed = SEED
	_build_environment()
	_build_ground()
	_build_city()
	_build_pump_track()
	_build_trackpath()
	_build_hud()
	_spawn_bike()
	MXGarage.in_city = true
	MXUber.begin_city(bike, MXGarage.uber_seed if MXGarage.uber_seed != 0 else randi() % 1000000 + 1, road_points, self, shack_spots)
	MXGarage.uber_seed = 0

func _exit_tree() -> void:
	MXGarage.in_city = false
	MXUber.end()

# ------------------------------------------------------------------ helpers
func _mat(c: Color, rough := 0.9) -> StandardMaterial3D:
	var key := str(c) + str(rough)
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	_mat_cache[key] = m
	return m

func _solid(parent: Node, mesh: Mesh, shape: Shape3D, pos: Vector3, mat: Material, rot_y := 0.0) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = ENV_LAYER_BIT | DUST_LAYER_BIT
	b.collision_mask = 0
	if mesh != null:
		var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = mat
		b.add_child(mi)
	var cs := CollisionShape3D.new(); cs.shape = shape
	b.add_child(cs)
	b.position = pos
	b.rotation.y = rot_y
	parent.add_child(b)
	return b

func _visual(parent: Node, mesh: Mesh, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)

# ------------------------------------------------------------------ environment / ground
func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var m := ProceduralSkyMaterial.new()
	m.sky_top_color = Color(0.2, 0.42, 0.8)
	m.sky_horizon_color = Color(0.75, 0.8, 0.86)
	m.ground_horizon_color = Color(0.75, 0.75, 0.7)
	m.ground_bottom_color = Color(0.4, 0.38, 0.33)
	sky.sky_material = m
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.7
	env.fog_enabled = true
	env.fog_light_color = Color(0.8, 0.82, 0.86)
	env.fog_density = 0.0003
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -30, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 260.0
	sun.light_energy = 0.6
	add_child(sun)

func _build_ground() -> void:
	var bm := BoxMesh.new(); bm.size = Vector3(GROUND_SIZE, 2.0, GROUND_SIZE)
	var sh := BoxShape3D.new(); sh.size = bm.size
	_solid(self, bm, sh, Vector3(0, -1.0, 0), _mat(Color(0.42, 0.36, 0.24), 1.0))
	# invisible walls so nobody rides off the edge of the world
	var half := GROUND_SIZE * 0.5
	for d in [Vector3(half, 0, 0), Vector3(-half, 0, 0), Vector3(0, 0, half), Vector3(0, 0, -half)]:
		var ws := BoxShape3D.new()
		ws.size = Vector3(4, 40, GROUND_SIZE) if absf(d.x) > 0.0 else Vector3(GROUND_SIZE, 40, 4)
		_solid(self, null, ws, d + Vector3(0, 20, 0), null)

# ------------------------------------------------------------------ city
func _window_material(base: Color) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
uniform vec3 base : source_color = vec3(0.6);
uniform vec3 lit : source_color = vec3(1.0, 0.85, 0.5);
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	float side = abs(wn.y) > 0.5 ? 0.0 : 1.0;
	float u = abs(wn.x) > abs(wn.z) ? wp.z : wp.x;
	vec2 g = vec2(u / 3.4, wp.y / 3.8);
	vec2 f = fract(g);
	float win = step(0.2, f.x) * step(f.x, 0.78) * step(0.25, f.y) * step(f.y, 0.8) * side;
	float on = step(0.6, fract(sin(dot(floor(g), vec2(12.9898, 78.233))) * 43758.5453));
	ALBEDO = mix(base, vec3(0.08, 0.12, 0.16), win);
	EMISSION = win * on * lit * 0.35;
	ROUGHNESS = mix(0.85, 0.2, win);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("base", Vector3(base.r, base.g, base.b))
	return m

func _build_city() -> void:
	var city := Node3D.new(); city.name = "City"; add_child(city)
	var road_mat := _mat(Color(0.16, 0.16, 0.18), 0.95)
	var line_mat := _mat(Color(0.95, 0.8, 0.15), 0.9)
	var span := BLOCKS * PITCH + ROAD_W
	# roads (visual only: the ground collider is shared)
	for i in BLOCKS + 1:
		var c := (i - BLOCKS / 2.0) * PITCH
		var rx := BoxMesh.new(); rx.size = Vector3(ROAD_W, 0.08, span)
		_visual(city, rx, Vector3(c, 0.04, 0), road_mat)
		var rz := BoxMesh.new(); rz.size = Vector3(span, 0.08, ROAD_W)
		_visual(city, rz, Vector3(0, 0.05, c), road_mat)
		var lx := BoxMesh.new(); lx.size = Vector3(0.3, 0.02, span)
		_visual(city, lx, Vector3(c, 0.10, 0), line_mat)
		var lz := BoxMesh.new(); lz.size = Vector3(span, 0.02, 0.3)
		_visual(city, lz, Vector3(0, 0.11, c), line_mat)
	# intersection + mid-block points for fares
	for i in BLOCKS + 1:
		for j in BLOCKS + 1:
			road_points.append(Vector3((i - BLOCKS / 2.0) * PITCH, 0.3, (j - BLOCKS / 2.0) * PITCH))
	for i in BLOCKS:
		for j in BLOCKS + 1:
			road_points.append(Vector3((i - BLOCKS / 2.0 + 0.5) * PITCH, 0.3, (j - BLOCKS / 2.0) * PITCH))
			road_points.append(Vector3((j - BLOCKS / 2.0) * PITCH, 0.3, (i - BLOCKS / 2.0 + 0.5) * PITCH))
	# blocks
	var palette := [Color(0.62, 0.6, 0.58), Color(0.5, 0.55, 0.62), Color(0.7, 0.64, 0.55), Color(0.45, 0.48, 0.5), Color(0.66, 0.5, 0.44), Color(0.55, 0.62, 0.58)]
	var walk_mat := _mat(Color(0.55, 0.55, 0.53), 1.0)
	var grass_mat := _mat(Color(0.3, 0.5, 0.25), 1.0)
	for i in BLOCKS:
		for j in BLOCKS:
			var cx := (i - BLOCKS / 2.0 + 0.5) * PITCH
			var cz := (j - BLOCKS / 2.0 + 0.5) * PITCH
			var pad_m := BoxMesh.new(); pad_m.size = Vector3(BLOCK, 0.3, BLOCK)
			var pad_s := BoxShape3D.new(); pad_s.size = pad_m.size
			var park := rng.randf() < 0.1
			_solid(city, pad_m, pad_s, Vector3(cx, 0.15, cz), grass_mat if park else walk_mat)
			var dc := Vector2(cx, cz).length() / (BLOCKS * PITCH * 0.5)
			if park:
				for t in 7:
					_tree(city, Vector3(cx + rng.randf_range(-36, 36), 0.3, cz + rng.randf_range(-36, 36)))
				continue
			var tall := lerpf(75.0, 14.0, clampf(dc, 0.0, 1.0))
			if rng.randf() < 0.45:
				_building(city, Vector3(cx, 0.3, cz), Vector3(78, tall * rng.randf_range(0.6, 1.2), 78), palette[rng.randi() % palette.size()])
			else:
				for qx in [-1, 1]:
					for qz in [-1, 1]:
						_building(city, Vector3(cx + qx * 21.0, 0.3, cz + qz * 21.0), Vector3(36, tall * rng.randf_range(0.35, 1.1), 36), palette[rng.randi() % palette.size()])
	# a ring of little shacks on the outskirts
	var count := 46
	for k in count:
		var a := TAU * k / count + rng.randf_range(-0.05, 0.05)
		var r := rng.randf_range(500.0, 640.0)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		if p.distance_to(PUMP_C) < 150.0:
			continue
		shack_spots.append(p)

func _building(parent: Node, base: Vector3, size: Vector3, col: Color) -> void:
	var bm := BoxMesh.new(); bm.size = size
	var sh := BoxShape3D.new(); sh.size = size
	_solid(parent, bm, sh, base + Vector3(0, size.y * 0.5, 0), _window_material(col))

func _tree(parent: Node, p: Vector3) -> void:
	var tm := CylinderMesh.new(); tm.top_radius = 0.3; tm.bottom_radius = 0.4; tm.height = 3.0
	var ts := CylinderShape3D.new(); ts.radius = 0.4; ts.height = 3.0
	_solid(parent, tm, ts, p + Vector3(0, 1.5, 0), _mat(Color(0.4, 0.28, 0.18)))
	var cm := SphereMesh.new(); cm.radius = 2.4; cm.height = 4.4
	_visual(parent, cm, p + Vector3(0, 4.6, 0), _mat(Color(0.2, 0.45, 0.2)))

# ------------------------------------------------------------------ pump track
func _pump_sample() -> void:
	pump_path.clear()
	var ds := 0.75
	var half := PUMP_S * 0.5
	var arc := PI * PUMP_R
	pump_len = 2.0 * PUMP_S + 2.0 * arc
	var s := 0.0
	while s < pump_len:
		var pos: Vector3
		var tan_v: Vector3
		if s < PUMP_S:                                   # right straight, heading +z
			pos = PUMP_C + Vector3(PUMP_R, 0, -half + s)
			tan_v = Vector3(0, 0, 1)
		elif s < PUMP_S + arc:                           # far end semicircle
			var a := (s - PUMP_S) / PUMP_R
			pos = PUMP_C + Vector3(0, 0, half) + Vector3(cos(a), 0, sin(a)) * PUMP_R
			tan_v = Vector3(-sin(a), 0, cos(a))
		elif s < 2.0 * PUMP_S + arc:                     # left straight, heading -z
			pos = PUMP_C + Vector3(-PUMP_R, 0, half - (s - PUMP_S - arc))
			tan_v = Vector3(0, 0, -1)
		else:                                            # near end semicircle
			var a := PI + (s - 2.0 * PUMP_S - arc) / PUMP_R
			pos = PUMP_C + Vector3(0, 0, -half) + Vector3(cos(a), 0, sin(a)) * PUMP_R
			tan_v = Vector3(-sin(a), 0, cos(a))
		pump_path.append([pos, tan_v, s])
		s += ds

func _corner_factor(s: float) -> float:
	var a0 := PUMP_S
	var a1 := PUMP_S + PI * PUMP_R
	var b0 := 2.0 * PUMP_S + PI * PUMP_R
	var ramp := 8.0
	var f := 0.0
	f = maxf(f, smoothstep(a0 - ramp, a0 + ramp, s) * (1.0 - smoothstep(a1 - ramp, a1 + ramp, s)))
	f = maxf(f, smoothstep(b0 - ramp, b0 + ramp, s) + 0.0)
	if s > pump_len - ramp:
		f = maxf(f, 1.0 - 0.0)
	if s < ramp:
		f = maxf(f, 1.0 - smoothstep(0.0, ramp, s))
	return clampf(f, 0.0, 1.0)

func _build_pump_track() -> void:
	_pump_sample()
	var holder := Node3D.new(); holder.name = "PumpTrack"; add_child(holder)
	var lat := [-(PUMP_W * 0.5 + 2.5), -PUMP_W * 0.5, -PUMP_W * 0.25, 0.0, PUMP_W * 0.25, PUMP_W * 0.5, PUMP_W * 0.5 + 2.5]
	var wavelength := 9.0
	var rows: Array = []
	for e in pump_path:
		var p: Vector3 = e[0]; var t: Vector3 = e[1]; var s: float = e[2]
		var left := Vector3(-t.z, 0, t.x)
		var cf := _corner_factor(s)
		var amp := lerpf(1.0, 0.45, cf)
		var h := amp * (0.5 - 0.5 * cos(TAU * s / wavelength))
		var bank := 0.42 * cf
		var row := []
		for k in lat.size():
			var l: float = lat[k]
			var y := 0.0
			if k == 0 or k == lat.size() - 1:
				y = 0.0
			else:
				y = h - l * bank + 0.06
				y = maxf(y, 0.06)
			row.append(p + left * l + Vector3(0, y, 0))
		rows.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := rows.size()
	for r in n:
		var r2 := (r + 1) % n
		for k in lat.size() - 1:
			var a: Vector3 = rows[r][k]; var b: Vector3 = rows[r][k + 1]
			var c: Vector3 = rows[r2][k]; var d: Vector3 = rows[r2][k + 1]
			for v in [a, c, b, b, c, d]:
				st.add_vertex(v)
	st.generate_normals()
	var mesh := st.commit()
	var dirt := StandardMaterial3D.new()
	dirt.albedo_color = Color(0.55, 0.36, 0.22)
	dirt.roughness = 1.0
	dirt.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, dirt)
	var body := StaticBody3D.new()
	body.collision_layer = ENV_LAYER_BIT | DUST_LAYER_BIT
	body.collision_mask = 0
	var mi := MeshInstance3D.new(); mi.mesh = mesh
	body.add_child(mi)
	var cs := CollisionShape3D.new(); cs.shape = mesh.create_trimesh_shape()
	body.add_child(cs)
	holder.add_child(body)
	# start / finish gate and sign
	var sp: Vector3 = pump_path[0][0]
	var pm := BoxMesh.new(); pm.size = Vector3(0.4, 5.0, 0.4)
	for sx in [-1, 1]:
		_visual(holder, pm, sp + Vector3(sx * 4.5, 2.5, 0), _mat(Color(0.9, 0.9, 0.9)))
	var bm := BoxMesh.new(); bm.size = Vector3(10.0, 1.0, 0.4)
	_visual(holder, bm, sp + Vector3(0, 5.0, 0), _mat(Color(0.1, 0.1, 0.1)))
	var lbl := Label3D.new(); lbl.text = "PUMP TRACK"; lbl.font_size = 120; lbl.pixel_size = 0.008
	lbl.modulate = Color(1, 0.85, 0.2); lbl.outline_size = 16
	lbl.position = sp + Vector3(0, 5.0, 0.3)
	holder.add_child(lbl)
	var lbl2 := lbl.duplicate() as Label3D
	lbl2.position = sp + Vector3(0, 5.0, -0.3); lbl2.rotation.y = PI
	holder.add_child(lbl2)

func _build_trackpath() -> void:
	# the bike controller looks for a Path3D in group "TrackPath" (respawn / race position)
	var path := Path3D.new(); path.name = "TrackPath"
	var cv := Curve3D.new()
	var r := BLOCKS * PITCH * 0.5
	for p in [Vector3(-r, 1, -r), Vector3(r, 1, -r), Vector3(r, 1, r), Vector3(-r, 1, r), Vector3(-r, 1, -r)]:
		cv.add_point(p)
	path.curve = cv
	path.add_to_group("TrackPath")
	add_child(path)

# ------------------------------------------------------------------ hud / bike
func _build_hud() -> void:
	var cl := CanvasLayer.new(); add_child(cl)
	hud = Label.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	hud.offset_left = 22; hud.offset_top = -150; hud.offset_right = 800; hud.offset_bottom = -20
	hud.add_theme_font_size_override("font_size", 24)
	hud.add_theme_color_override("font_outline_color", Color.BLACK)
	hud.add_theme_constant_override("outline_size", 7)
	hud.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	cl.add_child(hud)

func _spawn_bike() -> void:
	var path: String = VehicleRegistry.selected_vehicle if VehicleRegistry.selected_vehicle != "" else BIKE_FALLBACK
	var packed = load(path) if ResourceLoader.exists(path) else load(BIKE_FALLBACK)
	bike = packed.instantiate()
	add_child(bike)
	bike.global_position = Vector3(0, 1.2, 0)
	bike.rotation.y = PI
	if "disabledForCountdown" in bike: bike.disabledForCountdown = false
	var cam := bike.get_node_or_null("Camera3D")
	if cam: cam.current = true
	if bike.has_method("set_active_scene_camera3D"): bike.call_deferred("set_active_scene_camera3D")
	GlobalVariables.player_vehicle_in_scene = bike

func _process(delta: float) -> void:
	_clock += delta
	if not is_instance_valid(bike):
		return
	var kmh := 0.0
	if bike.has_method("current_speed"): kmh = bike.current_speed()
	var lap := ""
	if _lap_start >= 0.0:
		lap = "   LAP %.1fs" % (_clock - _lap_start)
	if _best_lap > 0.0:
		lap += "   BEST %.1fs" % _best_lap
	hud.text = "%d km/h   $%d   LEVEL %d%s\nESC: back to menu   TAB: respawn   PUMP TRACK is east of the city" % [int(kmh), MXGarage.money, MXGarage.level(), lap]
	_pump_laps()
	if bike.global_position.y < -30.0:
		_respawn()

func _pump_laps() -> void:
	var gate: Vector3 = pump_path[0][0]
	var mid: Vector3 = pump_path[pump_path.size() / 2][0]
	var p: Vector3 = bike.global_position
	var near_gate := Vector2(p.x - gate.x, p.z - gate.z).length() < 6.0
	if near_gate and not _at_gate:
		if _lap_start >= 0.0 and _lap_mid:
			_last_lap = _clock - _lap_start
			if _best_lap == 0.0 or _last_lap < _best_lap:
				_best_lap = _last_lap
			var pay := 40 + int(maxf(0.0, 40.0 - _last_lap) * 3.0)
			MXGarage.add_money(pay)
			MXGarage.add_xp(pay)
			MXGarage.toast("LAP %.1fs   +$%d" % [_last_lap, pay], 3.0)
		_lap_start = _clock
		_lap_mid = false
	_at_gate = near_gate
	if Vector2(p.x - mid.x, p.z - mid.z).length() < 10.0:
		_lap_mid = true

func _respawn() -> void:
	bike.linear_velocity = Vector3.ZERO
	bike.angular_velocity = Vector3.ZERO
	var p: Vector3 = bike.global_position
	bike.global_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(p.x, 1.5, p.z))

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
		MXGarage.save()
		get_tree().change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
