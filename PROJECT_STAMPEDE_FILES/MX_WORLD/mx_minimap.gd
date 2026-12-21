extends Control
## Small heading-up minimap (bottom right) with event blips and a pointer to the nearest event.
var world: Node = null
const RANGE := 700.0

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	var r := size.x * 0.5
	var c := Vector2(r, r)
	draw_circle(c, r, Color(0, 0, 0, 0.55))
	draw_arc(c, r, 0, TAU, 48, Color(1, 1, 1, 0.8), 2.0)
	if world == null or not is_instance_valid(world.bike):
		return
	var bp: Vector3 = world.bike.global_position
	var fwd: Vector3 = world.bike.global_transform.basis.z
	var ang := atan2(fwd.x, fwd.z)   # heading
	var best := 1e9
	var best_pos := Vector3.ZERO
	for e in world.event_list():
		var d: Vector3 = e[0] - bp
		var dist := Vector2(d.x, d.z).length()
		if dist < best and e[2]:
			best = dist; best_pos = e[0]
		# rotate so the bike points up the map
		var v := Vector2(d.x, d.z).rotated(ang)
		var p := c + Vector2(v.x, v.y) * (r / RANGE)
		if Vector2(v.x, v.y).length() > RANGE:
			p = c + Vector2(v.x, v.y).normalized() * (r - 6.0)
		draw_circle(p, 5.0, e[1])
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -9), c + Vector2(6, 7), c + Vector2(-6, 7)]), Color(1, 0.85, 0.1))
