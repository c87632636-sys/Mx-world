extends Node
## MX WORLD garage: money, levels + rewards, bike shop (buy / test ride), tuning,
## freeplay mode and tricks. Added as autoload "MXGarage".

const SAVE_PATH := "user://mx_world_save.json"
const MAX_TUNE := 5

# id, display name, price, level needed to buy, reward_level (free at that level, 0 = none),
# visual scale, spec multipliers
const BIKES := [
	{"name": "", "price": 0, "lvl": 1, "reward": 0, "scale": 1.0, "torque": 1.0, "top": 1.0, "steer": 1.0, "brake": 1.0, "mass": 1.0, "boost": 1.0, "air": 1.0},
	{"name": "MX SCOUT 125", "price": 1500, "lvl": 1, "reward": 0, "scale": 0.90, "torque": 0.85, "top": 0.88, "steer": 1.18, "brake": 1.0, "mass": 0.85, "boost": 1.0, "air": 1.1},
	{"name": "MX TRAIL 250", "price": 4000, "lvl": 2, "reward": 0, "scale": 0.95, "torque": 1.10, "top": 1.05, "steer": 1.05, "brake": 1.05, "mass": 0.95, "boost": 1.05, "air": 1.0},
	{"name": "MX STUNT PRO", "price": 9000, "lvl": 4, "reward": 0, "scale": 0.97, "torque": 1.15, "top": 1.08, "steer": 1.25, "brake": 1.1, "mass": 0.92, "boost": 1.1, "air": 1.45},
	{"name": "MX ENDURO 450", "price": 0, "lvl": 5, "reward": 5, "scale": 1.05, "torque": 1.30, "top": 1.15, "steer": 0.95, "brake": 1.15, "mass": 1.05, "boost": 1.2, "air": 1.0},
	{"name": "MX RAPTOR 650", "price": 25000, "lvl": 8, "reward": 0, "scale": 1.12, "torque": 1.60, "top": 1.30, "steer": 0.90, "brake": 1.25, "mass": 1.15, "boost": 1.3, "air": 1.0},
	{"name": "MX WORLD LEGEND", "price": 0, "lvl": 15, "reward": 15, "scale": 1.08, "torque": 1.90, "top": 1.45, "steer": 1.10, "brake": 1.4, "mass": 1.10, "boost": 1.5, "air": 1.3},
]
const TUNE_STATS := [
	{"key": "engine", "label": "ENGINE POWER"},
	{"key": "speed", "label": "TOP SPEED"},
	{"key": "handling", "label": "HANDLING"},
	{"key": "brakes", "label": "BRAKES & GRIP"},
	{"key": "weight", "label": "LIGHTWEIGHT"},
]
# level -> cash reward (levels not listed give 500 + 250 * level)
const LEVEL_BONUS := {3: 2000, 5: 3000, 8: 5000, 10: 8000, 15: 20000}

var money: int = 1000
var xp: int = 0
var owned: Array = []
var tune: Dictionary = {}          # bike name -> {stat key: level}
var best_trick: int = 0
var freeplay: bool = false
var uber: bool = false
var city: bool = false
var in_city: bool = false
var uber_seed: int = 0
var _dirty := false
var _save_t := 0.0

var bikes: Array = []               # resolved bike dicts (with real names)
var _injected := false
var _select_screen: Node = null
var _main_menu: Node = null
var _manager: Node = null

# UI
var _layer: CanvasLayer
var _hud: Label
var _panel: Label
var _toast: Label
var _trick: Label
var _toast_t := 0.0
var _tuning := false
var _tune_idx := 0

# trick state
var _air_t := 0.0
var _flip := 0.0
var _spin := 0.0
var _stunts := 0
var _combo := 0
var _land_t := 0.0
var _pv: Node = null
var _event_was_finished := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load()
	_build_ui()
	get_tree().node_added.connect(_on_node_added)

# ---------------------------------------------------------------- save / levels
func _load() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		money = int(d.get("money", 1000)); xp = int(d.get("xp", 0))
		owned = d.get("owned", []); tune = d.get("tune", {})
		best_trick = int(d.get("best_trick", 0)); freeplay = bool(d.get("freeplay", false))

func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"money": money, "xp": xp, "owned": owned, "tune": tune, "best_trick": best_trick, "freeplay": freeplay}))
	_dirty = false

static func xp_for_level(l: int) -> int:
	return 400 * (l - 1) * l / 2

func level() -> int:
	var l := 1
	while xp >= xp_for_level(l + 1):
		l += 1
	return l

func add_xp(n: int) -> void:
	var before := level()
	xp += n
	var after := level()
	for l in range(before + 1, after + 1):
		var cash: int = LEVEL_BONUS.get(l, 500 + 250 * l)
		money += cash
		var extra := ""
		for b in bikes:
			if b.reward == l and not owned.has(b.name):
				_own(b.name)
				extra += "  FREE BIKE: %s!" % b.name
		toast("LEVEL UP!  LEVEL %d   +$%d%s" % [l, cash, extra], 5.0)
	_dirty = true

func add_money(n: int) -> void:
	money += n
	_dirty = true

func toast(t: String, secs: float = 3.0) -> void:
	_toast.text = t
	_toast.visible = true
	_toast_t = secs

func _own(bike_name: String) -> void:
	if not owned.has(bike_name):
		owned.append(bike_name)
	VehicleRegistry.unlocked_vehicles[bike_name] = true
	for b in bikes:
		if b.name == bike_name and b.element:
			b.element.vehicleLocked = false

# ---------------------------------------------------------------- injecting the bikes
func _try_inject() -> void:
	if _injected:
		return
	var lib = GlobalVariables.vehicle_class_library_instance
	if lib == null or lib.vehicleData.is_empty():
		return
	var cls: vehicle_class = lib.vehicleData[0]
	if cls.vehicle_list.is_empty():
		return
	var base: vehicle_element = cls.vehicle_list[0]
	_injected = true
	bikes.clear()
	for i in BIKES.size():
		var b: Dictionary = BIKES[i].duplicate()
		var el: vehicle_element
		if i == 0:
			el = base
			b["name"] = base.vehicle_name
		else:
			el = base.duplicate()
			el.vehicle_name = b.name
			cls.vehicle_list.append(el)
			if VehicleRegistry.has_method("add_vehicle_to_registry_cache"):
				VehicleRegistry.add_vehicle_to_registry_cache(cls._name, el.vehicle_name, el)
		b["element"] = el
		bikes.append(b)
	if not owned.has(bikes[0].name):
		owned.append(bikes[0].name)
	for b in bikes:
		if b.reward > 0 and level() >= b.reward and not owned.has(b.name):
			owned.append(b.name)
		var is_owned: bool = owned.has(b.name)
		b.element.vehicleLocked = not is_owned
		if is_owned:
			VehicleRegistry.unlocked_vehicles[b.name] = true
		else:
			VehicleRegistry.unlocked_vehicles.erase(b.name)
		b.element.unlock_text = _lock_text(b)

func _lock_text(b: Dictionary) -> String:
	if b.reward > 0:
		return "REWARD AT LEVEL %d - TEST RIDE ANYTIME" % b.reward
	return "$%d  -  LEVEL %d  -  USE BUY BIKE (TEST RIDE ANYTIME)" % [b.price, b.lvl]

func _bike(bike_name: String) -> Dictionary:
	for b in bikes:
		if b.name == bike_name:
			return b
	return {}

func _current_bike() -> Dictionary:
	var el = VehicleRegistry.currentVehicleElement
	if el == null:
		return {}
	return _bike(el.vehicle_name)

# ---------------------------------------------------------------- applying specs
func _tune_level(bike_name: String, key: String) -> int:
	return int(tune.get(bike_name, {}).get(key, 0))

func apply_specs(v: Node, bike_name: String) -> void:
	if v.has_meta("mx_specs"):
		return
	var b := _bike(bike_name)
	if b.is_empty():
		return
	v.set_meta("mx_specs", true)
	var te := _tune_level(bike_name, "engine")
	var ts := _tune_level(bike_name, "speed")
	var th := _tune_level(bike_name, "handling")
	var tb := _tune_level(bike_name, "brakes")
	var tw := _tune_level(bike_name, "weight")
	v.maxTorque *= b.torque * (1.0 + 0.06 * te)
	v.boostPowerMultiplier *= b.boost * (1.0 + 0.04 * te)
	v.topSpeed *= b.top * (1.0 + 0.05 * ts)
	v.maxSteerAngle *= b.steer * (1.0 + 0.04 * th)
	v.steerSpeed *= (1.0 + 0.04 * th)
	v.maxBrakeForce *= b.brake * (1.0 + 0.08 * tb)
	v.handbrakeSidewaysGripCoefficient *= (1.0 + 0.05 * tb)
	v.mass *= b.mass * (1.0 - 0.04 * tw)
	v.pitch_strength *= b.air
	v.GyroscopeStrength *= b.air
	var model := v.get_node_or_null("DB_KMX500_MODEL2") as Node3D
	if model:
		model.scale *= b.scale * TINT_SCALE.get(bike_name, Vector3.ONE)
	_tint_bike(v, bike_name)

const TINTS := {
	"MX SCOUT 125": Color(0.55, 1.0, 0.35),
	"MX TRAIL 250": Color(1.0, 0.45, 0.12),
	"MX STUNT PRO": Color(0.2, 0.9, 1.0),
	"MX ENDURO 450": Color(0.35, 0.45, 1.0),
	"MX RAPTOR 650": Color(1.0, 0.1, 0.1),
	"MX WORLD LEGEND": Color(0.55, 0.12, 0.85),
}
const TINT_SCALE := {
	"MX SCOUT 125": Vector3(0.95, 0.97, 0.95),
	"MX STUNT PRO": Vector3(1.0, 1.0, 0.94),
	"MX RAPTOR 650": Vector3(1.04, 1.05, 1.05),
	"MX WORLD LEGEND": Vector3(1.0, 1.03, 1.0),
}

func _tint_bike(v: Node, bike_name: String) -> void:
	if not TINTS.has(bike_name):
		return
	for n in v.find_children("*", "MeshInstance3D", true, false):
		if n.name != "kmx500_body":
			continue
		for i in n.get_surface_override_material_count():
			var m = n.get_active_material(i)
			if m is ShaderMaterial:
				var d := m.duplicate() as ShaderMaterial
				d.set_shader_parameter("albedo_texture_tint", TINTS[bike_name])
				n.set_surface_override_material(i, d)

## Rename/hide vanilla vehicle-select hints so ride changing is one control.
func _fix_select_ui() -> void:
	if not is_instance_valid(_select_screen):
		return
	var sc := _select_screen.find_child("SELECT CLASS", true, false)
	if sc:
		sc.visible = false
	for nm in ["NEXT_CLASS", "PREVIOUS_CLASS"]:
		var b := _select_screen.find_child(nm, true, false)
		if b:
			b.visible = false
	var sv := _select_screen.find_child("SELECT VEHICLE", true, false)
	if sv:
		for c in sv.get_children():
			if c is Label:
				c.text = "CHANGE VEHICLE"
		var cv := _select_screen.find_child("CUSTOMIZE VEHICLE", true, false)
		if cv and sv is Control:
			sv.position.x = 718.0
	var t := _select_screen.find_child("Label3", true, false)

func _find_script(n: Node, suffix: String) -> Node:
	var sp = n.get_script()
	if sp != null and String(sp.resource_path).ends_with(suffix):
		return n
	for c in n.get_children():
		var r := _find_script(c, suffix)
		if r != null:
			return r
	return null

var _scan_t := 0.0
var _loading: Node = null
func _scan(delta: float) -> void:
	_scan_t -= delta
	if _scan_t > 0.0:
		return
	_scan_t = 1.0
	var root := get_tree().root
	if not is_instance_valid(_select_screen):
		_select_screen = _find_script(root, "vehicle_select_screen_logic.gd")
	if not is_instance_valid(_main_menu):
		_main_menu = _find_script(root, "main_menu_screen_logic.gd")
	if not is_instance_valid(_loading):
		_loading = _find_script(root, "loading_screen_logic.gd")
	if _pending_select:
		var fm0 = _find_script(root, "frontEndScreenManager.gd")
		if fm0 != null and is_instance_valid(_main_menu) and _in_screen(_main_menu):
			_pending_select = false
			city = true; uber = false; freeplay = false
			world_path = "res://PROJECT_STAMPEDE_FILES/MX_WORLD/mx_downtown.tscn"
			fm0.change_screen("vehicle select")
	_fix_select_ui()
	_build_main_menu()
	_ensure_select_buttons()
	if (freeplay or uber) and not in_city and _in_screen(_loading):
		GlobalVariables.current_gamemode = 0
		GlobalVariables.num_laps_race = 9999
	var m = GlobalVariables.current_race_manager
	if m != null and is_instance_valid(m) and m != _manager and m.is_inside_tree():
		_manager = m
		if freeplay or uber:
			_freeplay_setup()

func _on_node_added(n: Node) -> void:
	if n is VehicleController:
		call_deferred("_vehicle_ready", n)

func _vehicle_ready(v: VehicleController) -> void:
	if not is_instance_valid(v) or v.AI_vehicle:
		return
	if VehicleRegistry.currentVehicleElement:
		apply_specs(v, VehicleRegistry.currentVehicleElement.vehicle_name)

func go_city_select() -> void:
	city = true
	uber = true
	freeplay = false
	var fm = _find_script(get_tree().root, "frontEndScreenManager.gd")
	if fm:
		fm.change_screen("vehicle select")
	toast("CITY: pick your bike, then press Confirm to enter", 4.0)

var world_path := "res://PROJECT_STAMPEDE_FILES/MX_WORLD/mx_downtown.tscn"
var _pending_select := false
func enter_world() -> void:
	city = false; uber = false; freeplay = false
	world_path = "res://PROJECT_STAMPEDE_FILES/MX_WORLD/mx_downtown.tscn"
	save()
	get_tree().change_scene_to_file(world_path)

## open the main menu straight on the vehicle (bike) screen; confirming returns to the world
func go_garage() -> void:
	save()
	_pending_select = true
	get_tree().change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))

func go_world_select() -> void:
	city = true
	uber = false
	freeplay = true
	world_path = "res://PROJECT_STAMPEDE_FILES/MX_WORLD/mx_downtown.tscn"
	var fm = _find_script(get_tree().root, "frontEndScreenManager.gd")
	if fm:
		fm.change_screen("vehicle select")
	toast("FREEPLAY CITY: pick your bike, then press Confirm", 4.0)

func enter_city() -> void:
	city = false
	save()
	get_tree().change_scene_to_file(world_path)

func _freeplay_setup() -> void:
	await get_tree().create_timer(0.5).timeout
	if not is_instance_valid(_manager):
		return
	for r in _manager.get("RacerList").duplicate():
		if is_instance_valid(r) and r != GlobalVariables.player_vehicle_in_scene:
			r.queue_free()
	var list: Array = _manager.get("RacerList")
	list.clear()
	if GlobalVariables.player_vehicle_in_scene:
		list.append(GlobalVariables.player_vehicle_in_scene)
	if uber and not in_city:
		var sd := uber_seed if uber_seed != 0 else randi() % 1000000 + 1
		MXUber.begin(GlobalVariables.player_vehicle_in_scene, sd)
		uber_seed = 0
	else:
		toast("FREEPLAY - ride alone! Jump and trick with the stunt button.", 5.0)

# ---------------------------------------------------------------- UI
func _mk_label(size: int, pos_anchor: Vector2, align: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(1, 1, 1))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = align
	_layer.add_child(l)
	return l

func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 120
	add_child(_layer)
	_hud = _mk_label(20, Vector2.ZERO, HORIZONTAL_ALIGNMENT_RIGHT)
	_hud.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hud.offset_left = -620; _hud.offset_top = 252; _hud.offset_right = -22; _hud.offset_bottom = 282
	_panel = _mk_label(20, Vector2.ZERO, HORIZONTAL_ALIGNMENT_LEFT)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_panel.offset_left = 14; _panel.offset_top = -420; _panel.offset_right = 640; _panel.offset_bottom = -110
	_panel.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_toast = _mk_label(30, Vector2.ZERO, HORIZONTAL_ALIGNMENT_CENTER)
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast.offset_left = -600; _toast.offset_right = 600; _toast.offset_top = 90
	_toast.add_theme_color_override("font_color", Color(1, 0.85, 0.1))
	_toast.visible = false
	_trick = _mk_label(40, Vector2.ZERO, HORIZONTAL_ALIGNMENT_CENTER)
	_trick.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_trick.offset_left = -500; _trick.offset_right = 500; _trick.offset_top = 150
	_trick.add_theme_color_override("font_color", Color(0.4, 1, 0.5))
	_trick.visible = false

func _bar(n: int) -> String:
	return "#".repeat(n) + "-".repeat(MAX_TUNE - n)

func _in_screen(n) -> bool:
	return n != null and is_instance_valid(n) and n.is_inside_tree() and n.is_visible_in_tree()

func _process(delta: float) -> void:
	_try_inject()
	_scan(delta)
	_block_t = maxf(0.0, _block_t - delta)
	if _dirty:
		_save_t += delta
		if _save_t > 4.0:
			_save_t = 0.0
			save()
	if _toast_t > 0.0:
		_toast_t -= delta
		if _toast_t <= 0.0:
			_toast.visible = false
	# event finished -> payout
	var fin: bool = GlobalVariables.current_event_finished
	if fin and not _event_was_finished and not freeplay:
		_payout()
	_event_was_finished = fin
	var in_race := in_city or (is_instance_valid(GlobalVariables.player_vehicle_in_scene) and GlobalVariables.player_vehicle_in_scene.is_inside_tree() and is_instance_valid(_manager) and _manager.is_inside_tree())
	_hud.visible = not in_race and not _in_screen(_select_screen)
	_hud.text = "LEVEL %d   XP %d / %d   $%d%s" % [level(), xp, xp_for_level(level() + 1), money, ("   [FREEPLAY]" if freeplay else ("   [UBER]" if uber else ""))]
	var panel_text := ""
	if _in_screen(_select_screen) and not bikes.is_empty():
		panel_text = _shop_text()
	elif _in_screen(_main_menu):
		panel_text = ""
	else:
		_tuning = false
	_panel.text = panel_text
	_panel.visible = panel_text != ""
	if in_race:
		_trick_update(delta)
	else:
		_trick.visible = false
		_pv = null

func _payout() -> void:
	var pos: int = GlobalVariables.player_race_pos
	var cash := 300
	if GlobalVariables.most_recent_event_passed: cash += 700
	if GlobalVariables.most_recent_event_dominated: cash += 1000
	if pos == 1: cash += 500
	elif pos == 2: cash += 300
	elif pos == 3: cash += 150
	add_money(cash)
	add_xp(cash / 2)
	toast("EVENT REWARD  +$%d   +%d XP" % [cash, cash / 2], 5.0)
	save()

func _shop_text() -> String:
	var b := _current_bike()
	if b.is_empty():
		return ""
	var is_owned: bool = owned.has(b.name)
	var t := "%s\n" % b.name
	t += "POWER %+d%%   TOP SPEED %+d%%   HANDLING %+d%%\nBRAKES %+d%%   WEIGHT %+d%%   AIR CONTROL %+d%%\n" % [int((b.torque - 1) * 100), int((b.top - 1) * 100), int((b.steer - 1) * 100), int((b.brake - 1) * 100), int((b.mass - 1) * 100), int((b.air - 1) * 100)]
	if is_owned:
		t += "OWNED\n"
	elif b.reward > 0:
		t += "TEST RIDE  -  FREE REWARD AT LEVEL %d\n" % b.reward
	else:
		t += "TEST RIDE  -  PRICE $%d  (LEVEL %d NEEDED)\n" % [b.price, b.lvl]
	if _tuning:
		t += "\n== TUNING (arrows: pick/change, Enter or Esc: close) ==\n"
		for i in TUNE_STATS.size():
			var k: String = TUNE_STATS[i].key
			var lv := _tune_level(b.name, k)
			t += "%s %-14s [%s]  %s\n" % [">" if i == _tune_idx else " ", TUNE_STATS[i].label, _bar(lv), ("+$%d" % _tune_cost(lv)) if lv < MAX_TUNE else "MAX"]
	else:
		t += "\n" + ("T / BACK: TUNE THIS BIKE" if is_owned else "B / Y: BUY      (TEST RIDE: JUST PRESS CONFIRM)")
	return t

var _block_t := 0.0
func menu_blocked() -> bool:
	return _tuning or _block_t > 0.0

func _tune_cost(lv: int) -> int:
	return 250 * (lv + 1)

func _input(e: InputEvent) -> void:
	if not _injected:
		return
	var press: bool = (e is InputEventKey and e.pressed and not e.echo)
	var pad: bool = (e is InputEventJoypadButton and e.pressed)
	if _in_screen(_main_menu):
		return
	if not _in_screen(_select_screen):
		return
	var b := _current_bike()
	if b.is_empty():
		return
	if _tuning:
		var act := ""
		if press:
			match e.keycode:
				KEY_UP: act = "up"
				KEY_DOWN: act = "down"
				KEY_LEFT: act = "left"
				KEY_RIGHT: act = "right"
				KEY_ENTER, KEY_ESCAPE, KEY_T: act = "close"
		elif pad:
			match e.button_index:
				JOY_BUTTON_DPAD_UP: act = "up"
				JOY_BUTTON_DPAD_DOWN: act = "down"
				JOY_BUTTON_DPAD_LEFT: act = "left"
				JOY_BUTTON_DPAD_RIGHT: act = "right"
				JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_BACK: act = "close"
		if act == "":
			if press or pad:
				get_viewport().set_input_as_handled()
			return
		get_viewport().set_input_as_handled()
		match act:
			"up": _tune_idx = (_tune_idx + TUNE_STATS.size() - 1) % TUNE_STATS.size()
			"down": _tune_idx = (_tune_idx + 1) % TUNE_STATS.size()
			"left": _change_tune(b, -1)
			"right": _change_tune(b, 1)
			"close":
				_tuning = false
				_block_t = 0.3
		return
	if (press and e.keycode == KEY_B) or (pad and e.button_index == JOY_BUTTON_Y):
		_buy(b)
		get_viewport().set_input_as_handled()
	elif (press and e.keycode == KEY_T) or (pad and e.button_index == JOY_BUTTON_BACK):
		if owned.has(b.name):
			_tuning = true
			_tune_idx = 0
		else:
			toast("BUY THIS BIKE TO TUNE IT", 2.5)
		get_viewport().set_input_as_handled()

func _try_tune() -> void:
	var b := _current_bike()
	if b.is_empty():
		return
	if owned.has(b.name):
		_tuning = true
		_tune_idx = 0
	else:
		toast("BUY THIS BIKE TO TUNE IT", 2.5)

func _clone_button(src: Control, text: String, pos: Vector2, scl: float) -> TextureButton:
	var c := src.duplicate(DUPLICATE_GROUPS | DUPLICATE_SCRIPTS) as TextureButton
	for n in c.get_children():
		if n is Node and n.get_script() != null and String(n.get_script().resource_path).ends_with("AnimationComponent.gd"):
			n.queue_free()
	c.name = "MX_" + text.replace(" ", "_")
	for lb in c.find_children("*", "Label", true, false):
		lb.text = text
	src.get_parent().add_child(c)
	c.position = pos
	c.scale = Vector2(scl, scl)
	c.focus_mode = Control.FOCUS_ALL
	return c

var _mm_done := false
func _build_main_menu() -> void:
	if _mm_done or not is_instance_valid(_main_menu):
		return
	var fest := _main_menu.find_child("FESTIVALBUTTON", true, false) as TextureButton
	var fp := _main_menu.find_child("FREEPLAYBUTTON", true, false) as TextureButton
	var opt := _main_menu.find_child("OPTIONSBUTTON", true, false) as TextureButton
	var quit := _main_menu.find_child("QUITBUTTON", true, false) as TextureButton
	if fest == null or fp == null or opt == null or quit == null:
		return
	_mm_done = true
	var x := fest.position.x
	var y0 := fest.position.y + 6.0
	var step := 80.0
	var sc := 0.8
	var mk := func(text: String, cb: Callable) -> TextureButton:
		var b := _clone_button(fest, text, Vector2(x, 0), sc)
		b.pressed.connect(cb)
		return b
	var b_play := mk.call("PLAY  -  OPEN WORLD", func(): enter_world()) as TextureButton
	var b_party := mk.call("PARTY", func(): MXParty.toggle_panel()) as TextureButton
	fp.visible = false
	fp.focus_mode = Control.FOCUS_NONE
	var order: Array = [fest, b_play, b_party, opt, quit]
	for i in order.size():
		var b: TextureButton = order[i]
		b.scale = Vector2(sc, sc)
		b.z_index = i
		b.position = Vector2(x, y0 + i * step)
		b.focus_neighbor_top = order[(i + order.size() - 1) % order.size()].get_path()
		b.focus_neighbor_bottom = order[(i + 1) % order.size()].get_path()
	for b in [fest]:
		b.pressed.connect(func():
			freeplay = false; uber = false; city = false)

func _ensure_select_buttons() -> void:
	if not is_instance_valid(_select_screen) or _select_screen.has_node("MX_BUY_BIKE") or _select_screen.find_child("MX_BUY_BIKE", true, false):
		return
	var src := _select_screen.find_child("vehicleCustomizeButton", true, false) as TextureButton
	if src == null:
		return
	var bb := _clone_button(src, "BUY BIKE", src.position + Vector2(0, 54), 0.7)
	bb.name = "MX_BUY_BIKE"
	bb.pressed.connect(func(): _buy(_current_bike()))
	var tb := _clone_button(src, "TUNE BIKE", src.position + Vector2(0, 104), 0.7)
	tb.name = "MX_TUNE_BIKE"
	tb.pressed.connect(_try_tune)

func _buy(b: Dictionary) -> void:
	if owned.has(b.name):
		toast("YOU ALREADY OWN THIS BIKE", 2.5); return
	if b.reward > 0:
		toast("THIS BIKE IS A LEVEL %d REWARD" % b.reward, 3.0); return
	if level() < b.lvl:
		toast("REACH LEVEL %d TO BUY THIS BIKE" % b.lvl, 3.0); return
	if money < b.price:
		toast("NOT ENOUGH MONEY  ($%d NEEDED)" % b.price, 3.0); return
	money -= b.price
	_own(b.name)
	save()
	toast("BOUGHT %s!" % b.name, 3.5)
	if is_instance_valid(_select_screen) and _select_screen.has_method("cycle_selected_vehicle"):
		_select_screen.cycle_selected_vehicle(0)

func _change_tune(b: Dictionary, d: int) -> void:
	var k: String = TUNE_STATS[_tune_idx].key
	var lv := _tune_level(b.name, k)
	var nl := clampi(lv + d, 0, MAX_TUNE)
	if nl == lv:
		return
	if d > 0:
		var cost := _tune_cost(lv)
		if money < cost:
			toast("NOT ENOUGH MONEY", 2.0); return
		money -= cost
	if not tune.has(b.name):
		tune[b.name] = {}
	tune[b.name][k] = nl
	save()
	if is_instance_valid(_select_screen) and _select_screen.has_method("cycle_selected_vehicle"):
		_select_screen.cycle_selected_vehicle(0)

# ---------------------------------------------------------------- freeplay tricks
var _wheelie_d := 0.0
var _wheelie_t := 0.0
var force_wheelie := false
func _wheelie_key() -> bool:
	if force_wheelie: return true
	return Input.is_physical_key_pressed(KEY_Q) or Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_SHOULDER)

func _physics_process(delta: float) -> void:
	var v = GlobalVariables.player_vehicle_in_scene
	if not is_instance_valid(v) or not v.is_inside_tree() or v.AI_vehicle or v.vehicleWrecked:
		return
	if not (freeplay or uber or in_city):
		return
	var fwd: Vector3 = v.global_transform.basis.z
	var pitch := asin(clampf(fwd.y, -1.0, 1.0))
	var rear_on: bool = v.RL.grounded or v.RR.grounded
	if _wheelie_key() and rear_on and v.current_speed() > 8.0:
		var target := deg_to_rad(38.0)
		var rate: float = v.angular_velocity.dot(v.global_transform.basis.x)  # + = nose down
		var t := 5.0 * (target - pitch) + 5.0 * rate
		if pitch > deg_to_rad(45.0): t -= 40.0
		v.apply_torque(-v.global_transform.basis.x * t * v.mass * 16.0)
		if pitch > deg_to_rad(15.0) and not v.RL.grounded == false:
			pass
	# scoring: front wheel up, rear down
	var front_up: bool = not (v.FL.grounded or v.FR.grounded)
	if rear_on and front_up and pitch > deg_to_rad(18.0):
		_wheelie_t += delta
		_wheelie_d += v.current_speed() / 3.6 * delta
		if _wheelie_t > 0.8:
			_trick.visible = true
			_trick.text = "WHEELIE  %dm" % int(_wheelie_d)
	else:
		if _wheelie_t > 0.8 and _wheelie_d > 8.0:
			var pts := int(_wheelie_d * 4.0)
			best_trick = maxi(best_trick, pts)
			add_money(pts / 10)
			add_xp(pts / 20)
			_trick.text = "WHEELIE!  %dm  +$%d" % [int(_wheelie_d), pts / 10]
			_trick.visible = true
			_land_t = 2.0
		_wheelie_t = 0.0
		_wheelie_d = 0.0

func _trick_update(delta: float) -> void:
	var v = GlobalVariables.player_vehicle_in_scene
	if not (freeplay or uber or in_city) or not is_instance_valid(v):
		_trick.visible = false
		return
	if v != _pv:
		_pv = v
		_air_t = 0.0; _flip = 0.0; _spin = 0.0; _stunts = 0; _combo = 0
		if v.has_signal("stunting_triggered"):
			v.stunting_triggered.connect(func(): if v.airborne: _stunts += 1)
	var air: bool = v.airborne and not v.vehicleWrecked
	if air:
		_air_t += delta
		var w: Vector3 = v.angular_velocity
		_flip += abs(w.dot(v.global_transform.basis.x)) * delta
		_spin += abs(w.dot(v.global_transform.basis.y)) * delta
		_land_t = 0.0
		var pts := _score()
		_trick.visible = _air_t > 0.4
		_trick.text = "%s\n%d pts  x%d" % [_describe(), pts, _combo + 1]
	else:
		if _air_t > 0.0:
			if _air_t > 0.6:
				var clean: bool = v.global_transform.basis.y.dot(Vector3.UP) > 0.5 and not v.vehicleWrecked
				var pts := _score()
				if clean:
					_combo += 1
					var total := pts * _combo
					best_trick = maxi(best_trick, total)
					add_money(total / 10)
					add_xp(total / 20)
					_trick.text = "LANDED!  +%d pts  (combo x%d)" % [total, _combo]
				else:
					_combo = 0
					_trick.text = "BAILED!"
				_trick.visible = true
				_land_t = 2.0
			_air_t = 0.0; _flip = 0.0; _spin = 0.0; _stunts = 0
		if _land_t > 0.0:
			_land_t -= delta
			if _land_t <= 0.0:
				_trick.visible = false
				_combo = 0

func _score() -> int:
	return int(_air_t * 120.0 + (_flip / TAU) * 1200.0 + (_spin / TAU) * 700.0 + _stunts * 600.0)

func _describe() -> String:
	var parts: PackedStringArray = []
	if _flip >= TAU * 0.8: parts.append("%dx FLIP" % int(_flip / TAU + 0.2))
	if _spin >= TAU * 0.8: parts.append("%dx 360 SPIN" % int(_spin / TAU + 0.2))
	if _stunts > 0: parts.append("STUNT x%d" % _stunts)
	if parts.is_empty(): parts.append("AIR  %.1fs" % _air_t)
	return " + ".join(parts)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save()
