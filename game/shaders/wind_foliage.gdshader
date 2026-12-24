shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform vec4 albedo_color : source_color = vec4(0.15, 0.36, 0.14, 1.0);
uniform float roughness_val : hint_range(0.0, 1.0) = 0.82;
uniform float wind_strength : hint_range(0.0, 1.5) = 0.22;
uniform float wind_speed : hint_range(0.1, 6.0) = 1.85;

void vertex() {
	vec3 world_origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float height_factor = clamp(VERTEX.y + 0.5, 0.0, 2.5);
	float phase = TIME * wind_speed + world_origin.x * 0.27 + world_origin.z * 0.31;
	float gust = sin(phase) * 0.65 + cos(phase * 1.73 + world_origin.x * 0.11) * 0.35;
	VERTEX.x += gust * wind_strength * height_factor * height_factor * 0.35;
	VERTEX.z += cos(phase * 0.88) * wind_strength * height_factor * height_factor * 0.28;
}

void fragment() {
	float tip_light = clamp(UV.y, 0.0, 1.0);
	ALBEDO = mix(albedo_color.rgb * 0.72, albedo_color.rgb * 1.18, 1.0 - tip_light);
	ROUGHNESS = roughness_val;
}
