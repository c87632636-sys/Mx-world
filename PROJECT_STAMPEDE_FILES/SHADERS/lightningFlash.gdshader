shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;

uniform float brightness : hint_range(0.0, 10.0) = 1.0;
uniform float saturation : hint_range(0.0, 2.0) = 1.0;

void fragment() {
	if ((brightness <= 0.9 || brightness >= 1.1) || (saturation <= 0.9 || saturation >= 1.1))
	{
	    vec4 color = texture(screen_texture, SCREEN_UV);

	    // Calculate luminance (perceived grayscale)
	    float luminance = dot(color.rgb, vec3(0.299, 0.587, 0.114));
	    vec3 gray = vec3(luminance);

	    // Adjust saturation
	    color.rgb = mix(gray, color.rgb, saturation);

	    // Adjust brightness
	    color.rgb *= brightness;

  	  COLOR = color;
	}
	else
	{
		COLOR = vec4(0.0);
	}
}