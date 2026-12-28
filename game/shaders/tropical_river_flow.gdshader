shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled, specular_schlick_ggx;

// Pelagus 2.0 Calm Inland Tropical River Shader (G3 — replaces waterfall whitewater on rivers!)
uniform vec3 river_deep_color : source_color = vec3(0.055, 0.24, 0.22);
uniform vec3 river_shallow_color : source_color = vec3(0.14, 0.44, 0.36);
uniform vec3 foam_color : source_color = vec3(0.86, 0.94, 0.93);
uniform float flow_speed = 0.65;
uniform float thermal_mode : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 41.23);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void fragment() {
	if (thermal_mode > 0.5) {
		ALBEDO = vec3(0.02, 0.045, 0.11);
		ROUGHNESS = 0.26;
		ALPHA = 0.88;
	} else {
		float edge_t = min(smoothstep(0.0, 0.22, UV.x), smoothstep(0.0, 0.22, 1.0 - UV.x));
		vec2 uv_a = vec2(UV.x * 3.8, UV.y * 2.1 - TIME * flow_speed);
		vec2 uv_b = vec2(UV.x * 7.2 + 2.3, UV.y * 4.0 - TIME * flow_speed * 1.42);
		float n1 = noise2(uv_a);
		float n2 = noise2(uv_b);
		float bank_foam = (1.0 - edge_t) * smoothstep(0.45, 0.82, n1 * 0.6 + n2 * 0.4) * 0.55;
		float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.6);
		vec3 base_c = mix(river_shallow_color, river_deep_color, edge_t);
		base_c = mix(base_c, vec3(0.18, 0.36, 0.38), fresnel * 0.42);
		ALBEDO = mix(base_c, foam_color, bank_foam);
		ROUGHNESS = mix(0.07, 0.48, bank_foam);
		SPECULAR = 0.88;
		NORMAL = normalize(NORMAL + vec3((n1 - 0.5) * 0.18, 0.0, (n2 - 0.5) * 0.18));
		ALPHA = clamp((0.68 + fresnel * 0.26 + bank_foam * 0.22) * smoothstep(0.0, 0.08, min(UV.x, 1.0 - UV.x)), 0.0, 0.96);
	}
}
