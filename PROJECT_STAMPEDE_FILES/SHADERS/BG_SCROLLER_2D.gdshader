shader_type canvas_item;


uniform vec2 tiling = vec2(1.0,1.0);
uniform vec2 scroll_offset = vec2(0.0,0.0);
uniform bool scroll = false;
uniform bool horizontal_fade = false;
uniform float current_alpha = 0.0;
uniform vec4 color : source_color = vec4(0.0, 0.0, 0.0, 1.0);

varying float local_x;
uniform float fade_size = 0.15;
uniform float strength : hint_range(0.0, 1.0) = 1.0;   // overall fade intensity
uniform float softness : hint_range(0.1, 10.0) = 2.0;  // curve of the gradient

float rand(float seed) {
    return fract(sin(seed) * 43758.5453);
}

void vertex() {
	// Called for every vertex the material is visible on.
    local_x = UV.x;
	if (scroll)
	{
		UV = UV * tiling + scroll_offset * TIME;
		
	}
	else
	{
		UV = UV * tiling + scroll_offset;
	}
	
	if (!horizontal_fade)
	COLOR = vec4(color.rgb,current_alpha);
	
	
}

// You must pass this from script:
uniform vec2 rect_size_px = vec2(256.0, 256.0); 
uniform vec2 rect_screen_pos = vec2(0.0, 0.0);

void fragment() {
	if (horizontal_fade){
    vec4 tex = texture(TEXTURE, UV);

    float left = smoothstep(0.0, fade_size, local_x);
    float right = smoothstep(0.0, fade_size, 1.0 - local_x);

    float fade = left * right;
    fade = pow(fade, softness);
    fade = mix(1.0, fade, strength);

    COLOR = vec4(tex.rgb, tex.a * fade);
	}
}
//void light() {
//	// Called for every pixel for every light affecting the CanvasItem.
//	// Uncomment to replace the default light processing function with this one.
//}
