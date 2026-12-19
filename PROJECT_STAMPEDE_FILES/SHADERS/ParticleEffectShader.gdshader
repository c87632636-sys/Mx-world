shader_type spatial;
render_mode blend_add,depth_draw_opaque,
diffuse_toon, specular_toon, cull_disabled;
uniform bool enable_emission = false;
uniform bool billboard_enabled = false;
uniform bool use_alpha_cutoff = false;
uniform sampler2D texture_albedo : source_color,filter_linear_mipmap,repeat_enable;
uniform vec4 particle_tint : source_color = vec4(0.9,0.4,0.1,1.0);
uniform vec4 emission_tint : source_color = vec4(0.9,0.4,0.1,1.0);
uniform float emission_strength : hint_range(0.0, 50.0, 0.01);
uniform float specular_strength : hint_range(0.0, 1.0, 0.01);
uniform float alpha_cutoff : hint_range(0.0, 1.0, 0.001);
uniform float emission_cutoff_power : hint_range(1.0, 10.0, 0.001);
uniform int particles_anim_h_frames;
uniform int particles_anim_v_frames;
//uniform bool particles_anim_loop;

void vertex() {
	mat4 mat_world = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]) ,normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	mat_world = mat_world * mat4(vec4(cos(INSTANCE_CUSTOM.x), -sin(INSTANCE_CUSTOM.x), 0.0, 0.0), vec4(sin(INSTANCE_CUSTOM.x), cos(INSTANCE_CUSTOM.x), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	if (billboard_enabled)
	{
	MODELVIEW_MATRIX = VIEW_MATRIX * mat_world;
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);	
	}

	
	float h_frames = float(particles_anim_h_frames);
	float v_frames = float(particles_anim_v_frames);
	float particle_total_frames = float(particles_anim_h_frames * particles_anim_v_frames);
	float particle_frame = floor(INSTANCE_CUSTOM.z * float(particle_total_frames));
	
	particle_frame = clamp(particle_frame, 0.0, particle_total_frames - 1.0);
	// We don't want to cycle for particle animation frames, only offset, so the condition is removed.
	//if (!particles_anim_loop) {
		//particle_frame = clamp(particle_frame, 0.0, particle_total_frames - 1.0);
	//} else {
		//particle_frame = mod(particle_frame, particle_total_frames);
	//}
	
	UV /= vec2(h_frames, v_frames);
	UV += vec2(mod(particle_frame, h_frames) / h_frames, floor((particle_frame + 0.5) / h_frames) / v_frames);
}

void fragment() {
	vec4 albedo_tex = texture(texture_albedo,UV);
	ALBEDO = albedo_tex.rgb * particle_tint.rgb * albedo_tex.a;
	
	if (use_alpha_cutoff)
	{
		ALPHA = (albedo_tex.a * COLOR.a * particle_tint.a);
		ALPHA_SCISSOR_THRESHOLD = alpha_cutoff;
	}
	else
	{
		ALPHA *= albedo_tex.a * particle_tint.a;
	}

	if (enable_emission)
	{
		EMISSION = emission_tint.rgb * emission_strength * pow(albedo_tex.a,emission_cutoff_power);
	}
	if (specular_strength > 0.0)
	{
		SPECULAR = specular_strength;
	}	
	
}
