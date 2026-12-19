shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

uniform bool blur_enabled = true;
uniform float intensity : hint_range(0.0, 2.0) = 1.0;
uniform float falloff : hint_range(0.0, 1.0) = 0.5;
uniform int samples : hint_range(0, 64) = 16;
uniform vec2 center = vec2(0.5, 0.5);

uniform vec2 focus_center = vec2(0.5);
uniform float focus_radius = 0.2;
uniform float focus_falloff = 0.05;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 dir = uv - clamp(center, vec2(0.0), vec2(1.0));
	
	float vertical_mask = smoothstep(0.5, 0.6, uv.y);
	
	float focus_dist = distance(uv, focus_center);

	float focus_mask = smoothstep(
	    focus_radius,
	    focus_radius + focus_falloff,
	    focus_dist
	);

	mediump float dist = length(dir) * 2.0;
	mediump float fall = pow(min(dist, 1.0), 3.0 * falloff) * vertical_mask * focus_mask;
	mediump float step_scale = intensity / float(samples) * 0.05;

	vec4 color = texture(screen_texture, uv);

	for (int i = 1; i <= samples; i++) {
		mediump float fi = float(i);
		mediump float offset = fi * step_scale * fall;
		color += texture(screen_texture, uv - dir * offset);
	}

	color /= float(samples + 1);
	COLOR = color;
}