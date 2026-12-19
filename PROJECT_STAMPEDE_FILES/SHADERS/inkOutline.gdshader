shader_type spatial;
render_mode cull_front, unshaded, depth_draw_opaque, shadows_disabled;

uniform float outline_width : hint_range(0.0, 100.0) = 0.05;
uniform vec4 outline_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);

void vertex() {
    VERTEX += NORMAL * outline_width/1000.0;
   
    //ALPHA = outline_color.a;
}

void fragment()
{
	ALBEDO = outline_color.rgb;
}
