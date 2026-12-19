extends Node
## Autoload (MX World branding):
##  1. renames "Project Stampede" -> "MX World" in all on-screen text,
##  2. swaps the Stampede logo images (title screen, menus, loading screen, banners) for MX World ones
##     in MX_WORLD/logos/ (put your own art there with the same file name to change them),
##  3. gives the rider a cartoony black cel-shade outline.
const PAIRS := [["Project Stampede", "MX World"], ["PROJECT STAMPEDE", "MX WORLD"], ["Stampede", "MX World"], ["STAMPEDE", "MX WORLD"], ["stampede", "mx world"]]
const LOGO_DIR := "res://PROJECT_STAMPEDE_FILES/MX_WORLD/logos/"
const LOGO_FILES := ["stampedelogo.png", "stampedecolorvomit2.png", "festivallogo.png", "stagetexturebase.png", "mesazoneprops_mesazonedecorationatlas.png", "stampedeserverlogo2.png"]
const OUTLINE_WIDTH := 0.045   # metres (scales a little with distance)
var _acc := 0.0
var _logo_tex := {}
var _outline_mat: ShaderMaterial

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DisplayServer.window_set_title("MX World")
	_load_logos()
	_make_outline_material()
	get_tree().node_added.connect(_fix)

func _load_logos() -> void:
	for f in ["stampedeLogo.png", "StampedeColorVomit2.png", "FestivalLogo.png", "menu_watermark.png", "stagetexturebase.png", "mesazoneprops_mesazonedecorationatlas.png", "StampedeServerLogo2.png"]:
		var img := Image.load_from_file(LOGO_DIR + f)
		if img == null or img.is_empty():
			var t = load(LOGO_DIR + f) if ResourceLoader.exists(LOGO_DIR + f) else null
			if t: _logo_tex[f.to_lower()] = t
			continue
		img.generate_mipmaps()
		_logo_tex[f.to_lower()] = ImageTexture.create_from_image(img)

func _make_outline_material() -> void:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_front, unshaded, depth_draw_opaque;
uniform float width = 0.014;
uniform vec4 outline_color : source_color = vec4(0.02, 0.02, 0.03, 1.0);
void vertex() {
	VERTEX += normalize(NORMAL) * width / max(length(MODEL_MATRIX[0].xyz), 0.0001);
}
void fragment() { ALBEDO = outline_color.rgb; }
"""
	_outline_mat = ShaderMaterial.new()
	_outline_mat.shader = sh
	_outline_mat.set_shader_parameter("width", OUTLINE_WIDTH)

func _rename(s: String) -> String:
	if not ("tampede" in s or "TAMPEDE" in s): return s
	for p in PAIRS:
		s = s.replace(p[0], p[1])
	return s

func _logo_for(t: Texture2D) -> Texture2D:
	if t == null: return null
	var f := t.resource_path.get_file().to_lower()
	if f == "stampede_watermark.tres": f = "menu_watermark.png"   # main-menu top-left banner (atlas region)
	return _logo_tex.get(f)

func _fix(n: Node) -> void:
	if n is Label or n is Button or n is LinkButton or n is RichTextLabel:
		if "text" in n:
			var t: String = n.text
			var r := _rename(t)
			if r != t: n.text = r
	if n is TextureRect or n is Sprite2D or n is Sprite3D or n is NinePatchRect:
		var logo := _logo_for(n.texture)
		if logo: n.texture = logo
	elif n is TextureButton:
		for prop in ["texture_normal", "texture_pressed", "texture_hover", "texture_disabled", "texture_focused"]:
			var lg := _logo_for(n.get(prop))
			if lg: n.set(prop, lg)
	elif n is MeshInstance3D:
		_fix_mesh(n)

func _fix_mesh(m: MeshInstance3D) -> void:
	if m.has_meta("mx_done"): return
	var changed := false
	if m.mesh:
		for i in m.mesh.get_surface_count():
			var mat := m.get_active_material(i)
			if mat is StandardMaterial3D:
				for prop in ["albedo_texture", "emission_texture"]:
					var logo := _logo_for(mat.get(prop))
					if logo:
						var c: StandardMaterial3D = mat.duplicate()
						c.set(prop, logo)
						m.set_surface_override_material(i, c)
						changed = true
						mat = c
	# rider outline: any mesh below a node whose name contains "driver" (case-insensitive)
	var p: Node = m.get_parent()
	var is_rider := false
	while p != null and p != get_tree().root:
		if "driver" in String(p.name).to_lower():
			is_rider = true
			break
		p = p.get_parent()
	if not is_rider and m.get_parent() is Skeleton3D:
		var nl := String(m.name).to_lower()
		if not ("banner" in nl or "flag" in nl or "cloth" in nl or "quad" in nl or "laser" in nl or "body" in nl and not "lucy" in nl or "steed" in nl or "kmx" in nl or "brake" in nl):
			is_rider = true
	if is_rider and m.material_overlay == null:
		m.material_overlay = _outline_mat
	if changed or is_rider: m.set_meta("mx_done", true)

func _process(dt: float) -> void:
	_acc += dt
	if _acc > 0.5:           # catch things the scenes set after the node was added
		_acc = 0.0
		_sweep(get_tree().root)

func _sweep(n: Node) -> void:
	_fix(n)
	for c in n.get_children(): _sweep(c)
