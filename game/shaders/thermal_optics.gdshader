shader_type spatial;
render_mode unshaded, cull_disabled;

// Act III Thermal Optics Material Shader for CANOPY.
// Warm primates & Sanitation mercs render bright heat-orange/white (`thermal_mask = 1.0`).
// Tapanuli Orangutans coated in wet mud & moss set `thermal_mask = 0.0`, blending into cold blue rock!

uniform float thermal_mask : hint_range(0.0, 1.0) = 1.0;
uniform vec3 cold_color : source_color = vec3(0.04, 0.09, 0.24);
uniform vec3 warm_color : source_color = vec3(1.0, 0.42, 0.06);
uniform vec3 hot_core_color : source_color = vec3(1.0, 0.96, 0.72);

void fragment() {
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	float heat = clamp(thermal_mask * (1.0 - fresnel * 0.45), 0.0, 1.0);
	vec3 col = mix(cold_color, warm_color, smoothstep(0.05, 0.65, heat));
	col = mix(col, hot_core_color, smoothstep(0.65, 1.0, heat));
	ALBEDO = col;
}
