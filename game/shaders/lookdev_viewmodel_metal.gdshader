shader_type spatial;
render_mode cull_back, depth_draw_opaque;

// Tier 1 World-Coupled Hero Viewmodel Gunmetal / Stock / Carbon Glove Shader (Crysis 3 50:27)
// - Sharp micro-specular carbon/brushed-metal roughness breakup
// - Receives live moving canopy dapple leaf-shadows across barrel & hands
// - Ramps wetness gloss & specular beading during rainstorms / marsh wading

uniform vec3 base_albedo : source_color = vec3(0.15, 0.16, 0.18);
uniform float base_metallic : hint_range(0.0, 1.0) = 0.78;
uniform float base_roughness : hint_range(0.05, 0.95) = 0.34;
uniform float micro_pattern_scale = 48.0;
uniform float weather_wetness : hint_range(0.0, 1.0) = 0.28;
uniform float dapple_strength : hint_range(0.0, 1.0) = 0.40;

varying vec3 v_world_pos;
varying vec3 v_local_pos;

void vertex() {
	v_local_pos = VERTEX;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Hexagonal carbon / brushed receiver micro-breakup
	float weave = sin(v_local_pos.x * micro_pattern_scale) * cos(v_local_pos.z * micro_pattern_scale * 1.4) * 0.5 + 0.5;
	float dapple = mix(1.0, 0.64 + 0.56 * smoothstep(-0.25, 0.55, sin(v_world_pos.x * 0.45 + TIME * 0.85) * cos(v_world_pos.z * 0.42 - TIME * 0.7)), dapple_strength);

	ALBEDO = base_albedo * (0.90 + 0.18 * weave) * dapple;
	METALLIC = base_metallic;
	ROUGHNESS = clamp(mix(base_roughness + (weave - 0.5) * 0.14, 0.11, weather_wetness * 0.75), 0.08, 0.92);
	SPECULAR = mix(0.55, 0.90, weather_wetness);
}
