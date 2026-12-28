shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled;

// Pelagus 2.0 36m Two-Tiered Karst Waterfall & Whitewater River Rapids Shader

uniform vec3 water_core_color : source_color = vec3(0.16, 0.52, 0.48);
uniform vec3 foam_white_color : source_color = vec3(0.92, 0.97, 0.98);
uniform float scroll_speed = 2.15;
uniform float foam_intensity : hint_range(0.0, 1.0) = 0.78;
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
		ROUGHNESS = 0.3;
		ALPHA = 0.88;
	} else {
		vec2 uv_fast = vec2(UV.x * 5.5, UV.y * 3.2 - TIME * scroll_speed);
		vec2 uv_fine = vec2(UV.x * 11.0 + 3.1, UV.y * 6.4 - TIME * scroll_speed * 1.38);
		float s1 = noise2(uv_fast);
		float s2 = noise2(uv_fine);
		float streaks = s1 * 0.62 + s2 * 0.38;

		// Edge feathering + aerated whitewater crest & plunge-base churn
		float side_fade = smoothstep(0.0, 0.12, UV.x) * (1.0 - smoothstep(0.88, 1.0, UV.x));
		float plunge_boost = smoothstep(0.68, 0.98, UV.y) * 0.42 + (1.0 - smoothstep(0.0, 0.18, UV.y)) * 0.32;
		float foam = clamp(smoothstep(0.36, 0.78, streaks + plunge_boost) * foam_intensity + plunge_boost * 0.5, 0.0, 1.0);

		ALBEDO = mix(water_core_color, foam_white_color, foam);
		ROUGHNESS = mix(0.08, 0.55, foam);
		SPECULAR = 0.86;
		NORMAL = normalize(NORMAL + vec3((s1 - 0.5) * 0.42, 0.0, (s2 - 0.5) * 0.42));
		ALPHA = clamp((0.68 + foam * 0.32) * side_fade, 0.0, 0.98);
	}
}
