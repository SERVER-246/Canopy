shader_type spatial;
render_mode cull_back, depth_draw_opaque;

// Tier 1 Crysis 2 & 3 Brutalist Concrete Ruin, Viaduct & Bunker Weathering Shader
// - 3-Band Vertical Weathering:
//   (1) 0 - 0.45m above water: Dark glossy capillary-soaked waterline (#161C1E, roughness 0.16)
//   (2) 0.40 - 1.75m + upward normals: Velvety matte directional moss (#2F4B28, roughness 0.90)
//   (3) Upper concrete: Chalky weathered grey-slate (#525A5D) + vertical rain grime & rust streaks (#7D4A32)

uniform vec3 concrete_color : source_color = vec3(0.325, 0.355, 0.368);
uniform vec3 moss_color : source_color = vec3(0.184, 0.294, 0.157);
uniform vec3 rust_color : source_color = vec3(0.490, 0.290, 0.196);
uniform float water_level_y = -0.35;
uniform float weather_wetness : hint_range(0.0, 1.0) = 0.28;
uniform float dapple_strength : hint_range(0.0, 1.0) = 0.36;
uniform float thermal_mode : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(234.51, 567.89));
	p += dot(p, p + 29.17);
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

float fbm2(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise2(p);
		p = p * 2.07 + vec2(11.3, 23.9);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (thermal_mode > 0.5) {
		float g = fbm2(v_world_pos.xy * 0.6 + v_world_pos.zy * 0.4);
		ALBEDO = mix(vec3(0.04, 0.07, 0.16), vec3(0.08, 0.14, 0.27), g);
		ROUGHNESS = 0.90;
	} else {
		// Triplanar coordinates for zero UV-stretch concrete & moss
		vec3 blend = abs(v_world_normal);
		blend = normalize(max(blend, vec3(0.0001)));
		blend /= (blend.x + blend.y + blend.z);

		float n_form = fbm2(v_world_pos.xy * 0.9) * blend.z + fbm2(v_world_pos.zy * 0.9) * blend.x + fbm2(v_world_pos.xz * 0.9) * blend.y;
		float n_streak = fbm2(vec2(v_world_pos.x * 2.4 + v_world_pos.z * 2.4, v_world_pos.y * 0.42));
		// Brutalist formwork tie-hole / board-line subtle ribs
		float board_seam = smoothstep(0.92, 0.99, abs(sin(v_world_pos.y * 5.2)));

		vec3 col = concrete_color * (0.80 + 0.36 * n_form) * (1.0 - board_seam * 0.18);

		// Oxidized rust streaks dripping vertically
		float rust_mask = smoothstep(0.63, 0.84, n_streak) * (1.0 - abs(v_world_normal.y) * 0.6);
		col = mix(col, rust_color, rust_mask * 0.68);

		// Band 2: Directional top-surface moss + mid-height creep above waterline
		float h_above_water = v_world_pos.y - water_level_y;
		float low_moss_band = smoothstep(0.28, 0.55, h_above_water) * (1.0 - smoothstep(1.15, 2.35, h_above_water));
		float top_moss = smoothstep(0.32, 0.78, v_world_normal.y);
		float moss_mask = clamp((top_moss * 0.85 + low_moss_band * 0.72) * smoothstep(0.30, 0.70, n_form), 0.0, 1.0);
		col = mix(col, moss_color * (0.78 + 0.42 * n_form), moss_mask);

		// Band 1: Dark glossy capillary-soaked waterline (0 - 0.45m)
		float soak_mask = (1.0 - smoothstep(0.02, 0.46 + (n_form - 0.5) * 0.14, h_above_water)) * (1.0 - moss_mask * 0.35);
		col = mix(col, vec3(0.072, 0.092, 0.098), clamp(soak_mask * 0.85, 0.0, 1.0));

		// Rain darkening + swaying canopy dapple
		col *= mix(1.0, 0.74, weather_wetness * (1.0 - moss_mask * 0.4));
		float dapple = mix(1.0, 0.70 + 0.50 * smoothstep(-0.3, 0.5, sin(v_world_pos.x * 0.38 + TIME * 0.8) * cos(v_world_pos.z * 0.36 - TIME * 0.65)), dapple_strength);

		ALBEDO = max(col * dapple, vec3(0.063, 0.078, 0.090));
		float base_rough = mix(0.84, 0.30, weather_wetness);
		base_rough = mix(base_rough, 0.92, moss_mask);
		base_rough = mix(base_rough, 0.14, clamp(soak_mask, 0.0, 1.0));
		ROUGHNESS = clamp(base_rough, 0.12, 0.95);
		SPECULAR = mix(0.45, 0.75, max(soak_mask, weather_wetness));
	}
}
