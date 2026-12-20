extends Node
## MX WORLD party: host a game or join one by address (LAN, Tailscale or a playit.gg tunnel),
## start the same Uber city together and race for the fares. Autoload "MXParty".

const PORT := 24565
const MAX_PLAYERS := 4
const SEND_HZ := 15.0
const MODEL := "res://PROJECT_STAMPEDE_FILES/MODELS/VEHICLES/DB_KMX500/DB_KMX500_MODEL.glb"

var peer: ENetMultiplayerPeer
var roster: Dictionary = {}          # peer id -> name
var remote: Dictionary = {}          # peer id -> {earn, jobs, bike}
var proxies: Dictionary = {}         # peer id -> Node3D
var targets: Dictionary = {}         # peer id -> [pos, quat]
var first_done: Dictionary = {}
var party_seed: int = 0
var in_game := false
var events: Array[String] = []
var event_idx := 0
var upnp_msg := "UPnP: not tried"
var public_ip := ""
var open := false
var typing := false
var status := ""
var _send_t := 0.0
var _layer: CanvasLayer
var _panel: Label
var _backdrop: ColorRect
var _edit: LineEdit
var _http: HTTPRequest
var _thread: Thread

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.layer = 130
	add_child(_layer)
	_backdrop = ColorRect.new()
	_backdrop.color = Color(0, 0, 0, 0.78)
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_backdrop.offset_left = -520; _backdrop.offset_right = 520; _backdrop.offset_top = -280; _backdrop.offset_bottom = 280
	_layer.add_child(_backdrop)
	_panel = Label.new()
	_panel.add_theme_font_size_override("font_size", 22)
	_panel.add_theme_color_override("font_color", Color(1, 1, 1))
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.offset_left = 20; _panel.offset_top = 16; _panel.offset_right = -20; _panel.offset_bottom = -60
	_panel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_backdrop.add_child(_panel)
	_edit = LineEdit.new()
	_edit.placeholder_text = "host address, e.g. 192.168.1.20 or name.joinmc.link:12345"
	_edit.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_edit.offset_left = 20; _edit.offset_right = -20; _edit.offset_top = -52; _edit.offset_bottom = -12
	_edit.text_submitted.connect(_on_address_entered)
	_backdrop.add_child(_edit)
	_http = HTTPRequest.new()
	add_child(_http)
	_http.request_completed.connect(_on_ip)
	_backdrop.visible = false
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(func(): status = "COULD NOT CONNECT. CHECK THE ADDRESS."; _drop())
	multiplayer.server_disconnected.connect(func(): status = "HOST LEFT THE PARTY."; _drop())

func in_party() -> bool:
	return peer != null and multiplayer.multiplayer_peer == peer

func is_host() -> bool:
	return in_party() and multiplayer.is_server()

func my_name() -> String:
	var n: String = str(GlobalVariables.playerName)
	return n if n != "" else "RIDER"

# ------------------------------------------------------------------ open / close
func toggle_panel() -> void:
	open = not open
	_backdrop.visible = open
	typing = false
	_edit.visible = false
	if open:
		_collect_events()

func _collect_events() -> void:
	events.clear()
	var found := _find_buttons(get_tree().root)
	for b in found:
		events.append(String(b.event_ID))
	if events.is_empty():
		events.append("MESA_RACE1")
	event_idx = clampi(event_idx, 0, events.size() - 1)

func _find_buttons(n: Node, out: Array = []) -> Array:
	var sp = n.get_script()
	if sp != null and String(sp.resource_path).ends_with("event_select_button_properties.gd"):
		out.append(n)
	for c in n.get_children():
		_find_buttons(c, out)
	return out

# ------------------------------------------------------------------ host / join
func host() -> void:
	_drop()
	peer = ENetMultiplayerPeer.new()
	var err := peer.create_server(PORT, MAX_PLAYERS - 1)
	if err != OK:
		status = "COULD NOT HOST (port %d busy?)" % PORT
		peer = null
		return
	multiplayer.multiplayer_peer = peer
	roster = {1: my_name()}
	status = "HOSTING"
	upnp_msg = "UPnP: trying..."
	_thread = Thread.new()
	_thread.start(_upnp_job)

func _upnp_job() -> void:
	var up := UPNP.new()
	var r := up.discover(2000)
	if r == OK and up.get_gateway() != null and up.get_gateway().is_valid_gateway():
		var m := up.add_port_mapping(PORT, PORT, "MX World", "UDP")
		upnp_msg = "UPnP: router opened port %d" % PORT if m == OK else "UPnP: router refused (use a tunnel or Tailscale)"
	else:
		upnp_msg = "UPnP: no router support (use a tunnel or Tailscale)"

func _on_address_entered(text: String) -> void:
	typing = false
	_edit.visible = false
	_edit.release_focus()
	var addr := text.strip_edges()
	if addr == "":
		return
	var port := PORT
	if addr.contains(":"):
		var parts := addr.rsplit(":", true, 1)
		addr = parts[0]
		if parts[1].is_valid_int():
			port = int(parts[1])
	_drop()
	peer = ENetMultiplayerPeer.new()
	var err := peer.create_client(addr, port)
	if err != OK:
		status = "BAD ADDRESS"
		peer = null
		return
	multiplayer.multiplayer_peer = peer
	status = "CONNECTING TO %s:%d ..." % [addr, port]

func _drop() -> void:
	if peer != null:
		peer.close()
	peer = null
	multiplayer.multiplayer_peer = null
	roster.clear(); remote.clear(); first_done.clear()
	_clear_proxies()

func leave() -> void:
	_drop()
	status = "LEFT THE PARTY"

func _on_connected() -> void:
	status = "CONNECTED - waiting for the host to start"
	rpc_id(1, "rpc_hello", my_name())

func _on_peer_connected(_id: int) -> void:
	pass

func _on_peer_disconnected(id: int) -> void:
	roster.erase(id); remote.erase(id)
	if proxies.has(id):
		proxies[id].queue_free()
		proxies.erase(id)
	if is_host():
		rpc("rpc_roster", roster)

# ------------------------------------------------------------------ rpcs
@rpc("any_peer", "call_remote", "reliable")
func rpc_hello(pname: String) -> void:
	if not multiplayer.is_server():
		return
	roster[multiplayer.get_remote_sender_id()] = pname.substr(0, 16)
	rpc("rpc_roster", roster)

@rpc("authority", "call_local", "reliable")
func rpc_roster(d: Dictionary) -> void:
	roster = d

@rpc("authority", "call_local", "reliable")
func rpc_start(event_id: String, seed_v: int) -> void:
	party_seed = seed_v
	first_done.clear()
	open = false
	_backdrop.visible = false
	call_deferred("_run_start", event_id, seed_v)

@rpc("any_peer", "call_remote", "unreliable")
func rpc_state(pos: Vector3, quat: Quaternion, bike: String, earn: int, jobs: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	remote[id] = {"earn": earn, "jobs": jobs, "bike": bike}
	targets[id] = [pos, quat]

@rpc("any_peer", "call_remote", "reliable")
func rpc_done(k: int, fare: int) -> void:
	if multiplayer.is_server():
		_handle_done(multiplayer.get_remote_sender_id(), k, fare)

@rpc("authority", "call_local", "reliable")
func rpc_first(k: int, who: int, fare: int) -> void:
	if who == multiplayer.get_unique_id():
		MXUber.on_first_to_finish(k, fare)

func _handle_done(sender: int, k: int, fare: int) -> void:
	if first_done.has(k):
		return
	first_done[k] = sender
	rpc("rpc_first", k, sender, fare)

func report_done(k: int, fare: int) -> void:
	if is_host():
		_handle_done(1, k, fare)
	else:
		rpc_id(1, "rpc_done", k, fare)

# ------------------------------------------------------------------ starting the game
func start_party() -> void:
	if not is_host():
		return
	rpc("rpc_start", events[event_idx], randi() % 1000000 + 1)

func _run_start(event_id: String, seed_v: int) -> void:
	MXGarage.uber = true
	MXGarage.freeplay = false
	MXGarage.uber_seed = seed_v
	var fm = MXGarage._find_script(get_tree().root, "frontEndScreenManager.gd")
	if fm == null:
		return
	fm.change_screen("zone explorer")
	await get_tree().create_timer(3.0).timeout
	var pick = null
	for b in _find_buttons(get_tree().root):
		if String(b.event_ID) == event_id:
			pick = b
	if pick == null:
		status = "TRACK %s NOT FOUND" % event_id
		return
	pick.grab_focus()
	await get_tree().create_timer(0.5).timeout
	pick.emit_signal("pressed")
	await get_tree().create_timer(2.0).timeout
	var zl = MXGarage._find_script(get_tree().root, "zone_explorer_logic.gd")
	if zl != null:
		zl._open_vehicle_select_screen()
	await get_tree().create_timer(6.0).timeout
	var vs = MXGarage._find_script(get_tree().root, "vehicle_select_screen_logic.gd")
	if vs != null:
		vs._open_loading_screen()

# ------------------------------------------------------------------ in game sync
func scoreboard_text() -> String:
	var t := ""
	for id in remote.keys():
		t += "\n%s  $%d  (%d fares)" % [roster.get(id, "RIDER"), remote[id].earn, remote[id].jobs]
	return t

func _clear_proxies() -> void:
	for id in proxies.keys():
		if is_instance_valid(proxies[id]):
			proxies[id].queue_free()
	proxies.clear(); targets.clear()

func _make_proxy(id: int) -> Node3D:
	var n := Node3D.new()
	if ResourceLoader.exists(MODEL):
		var m = (load(MODEL) as PackedScene).instantiate()
		m.scale = Vector3.ONE
		n.add_child(m)
	var tag := Label3D.new()
	tag.text = str(roster.get(id, "RIDER"))
	tag.font_size = 72; tag.pixel_size = 0.012
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.position.y = 2.6
	tag.modulate = Color(0.4, 0.8, 1)
	n.add_child(tag)
	get_tree().current_scene.add_child(n)
	return n

func _process(delta: float) -> void:
	if not in_party():
		if not proxies.is_empty():
			_clear_proxies()
		_refresh_panel()
		return
	var v = GlobalVariables.player_vehicle_in_scene
	var racing: bool = is_instance_valid(v) and v.is_inside_tree() and MXUber.active
	if racing:
		_send_t += delta
		if _send_t >= 1.0 / SEND_HZ:
			_send_t = 0.0
			var bn := ""
			if VehicleRegistry.currentVehicleElement:
				bn = VehicleRegistry.currentVehicleElement.vehicle_name
			rpc("rpc_state", v.global_position, Quaternion(v.global_transform.basis), bn, MXUber.earned, MXUber.jobs_done)
		for id in targets.keys():
			if not proxies.has(id) or not is_instance_valid(proxies[id]):
				proxies[id] = _make_proxy(id)
			var p: Node3D = proxies[id]
			p.global_position = p.global_position.lerp(targets[id][0], clampf(delta * 14.0, 0.0, 1.0))
			p.quaternion = p.quaternion.slerp(targets[id][1], clampf(delta * 14.0, 0.0, 1.0))
	elif not proxies.is_empty():
		_clear_proxies()
	_refresh_panel()

func _refresh_panel() -> void:
	_backdrop.visible = open
	if not open:
		return
	var t := "PARTY  (up to %d riders)\n\n" % MAX_PLAYERS
	if not in_party():
		t += "[H] HOST A PARTY\n[J] JOIN A PARTY BY ADDRESS\n[Esc] CLOSE\n\n"
		t += "HOW FRIENDS CONNECT WITHOUT ROUTER SETUP:\n- playit.gg: host runs the free playit app, makes a UDP tunnel to port %d, and friends join with the address it shows.\n- Tailscale or ZeroTier: everyone installs it, friends join with the host's Tailscale address.\n- Same Wi-Fi: join with the host's local address." % PORT
	elif is_host():
		t += "YOU ARE THE HOST\n"
		for id in roster.keys():
			t += "  %s%s\n" % [roster[id], "  (host)" if id == 1 else ""]
		t += "\nSHARE THIS ADDRESS (port %d)\n  Same Wi-Fi: %s\n" % [PORT, _local_ip()]
		t += "  Internet: %s   [I] = look up my public address\n" % (public_ip if public_ip != "" else "-")
		t += "  %s\n\n" % upnp_msg
		t += "TRACK: %s   (Left / Right to change)\n[S] START THE UBER RACE     [L] LEAVE" % events[event_idx]
	else:
		t += "YOU JOINED THE PARTY\n"
		for id in roster.keys():
			t += "  %s%s\n" % [roster[id], "  (host)" if id == 1 else ""]
		t += "\nWaiting for the host to start...   [L] LEAVE"
	if status != "":
		t += "\n\n" + status
	_panel.text = t

func _local_ip() -> String:
	for a in IP.get_local_addresses():
		if a.begins_with("192.168.") or a.begins_with("10.") or a.begins_with("172."):
			return "%s:%d" % [a, PORT]
	return "-"

func _on_ip(_r: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	if code == 200:
		public_ip = "%s:%d" % [body.get_string_from_utf8().strip_edges(), PORT]
	else:
		public_ip = "lookup failed"

func _input(e: InputEvent) -> void:
	if not open:
		return
	if not (e is InputEventKey and e.pressed and not e.echo):
		if e is InputEventKey or e is InputEventJoypadButton or e is InputEventJoypadMotion:
			if not typing:
				get_viewport().set_input_as_handled()
		return
	if typing:
		if e.keycode == KEY_ESCAPE:
			typing = false
			_edit.visible = false
			_edit.release_focus()
			get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	match e.keycode:
		KEY_ESCAPE:
			toggle_panel()
		KEY_H:
			if not in_party(): host()
		KEY_J:
			if not in_party():
				typing = true
				_edit.visible = true
				_edit.text = ""
				_edit.grab_focus()
		KEY_L:
			leave()
		KEY_I:
			if is_host():
				public_ip = "looking up..."
				_http.request("https://api.ipify.org")
		KEY_S:
			start_party()
		KEY_LEFT:
			if is_host() and not events.is_empty(): event_idx = (event_idx + events.size() - 1) % events.size()
		KEY_RIGHT:
			if is_host() and not events.is_empty(): event_idx = (event_idx + 1) % events.size()
