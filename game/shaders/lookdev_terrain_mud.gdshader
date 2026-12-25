shader_type spatial;
render_mode cull_back, depth_draw_opaque;

// Tier 1 Look-Dev Terrain & Carved Wet-Mud Trail Shader (Crysis 2/3 Remastered x KPDH)
// - World-space procedural humus, leaf litter, slope moss, and S-curve wet-mud tactical footpath
// - Dynamic rain/puddle roughness (0.86 dry -> 0.16 wet puddles) + micro-ripple normals
// - Moving dappled canopy leaf-shadow projection + #101417 anti-black-crush floor
// - Act III cold indigo Thermal mode support

uniform float weather_wetness : hint_range(0.0, 1.0) = 0.28;
uniform vec3 sun_dir_world = vec3(0.35, -0.74, 0.57);
uniform float dapple_strength : hint_range(0.0, 1.0) = 0.42;
uniform float thermal_mode : hint_range(0.0, 1.0) = 0.0;
uniform float water_level_y = -0.35;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm2(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		v += amp * noise2(p);
		p = p * 2.03 + vec2(17.1, 31.7);
		amp *= 0.5;
	}
	return v;
}

float trail_center_x(float z) {
	return sin(z * 0.095) * 4.2 + 2.2;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (thermal_mode > 0.5) {
		float contour = fbm2(v_world_pos.xz * 0.35);
		ALBEDO = mix(vec3(0.035, 0.065, 0.145), vec3(0.075, 0.130, 0.245), contour);
		ROUGHNESS = 0.92;
		METALLIC = 0.0;
	} else {
		float n_macro = fbm2(v_world_pos.xz * 0.22);
		float n_detail = fbm2(v_world_pos.xz * 1.85);
		float n_micro = noise2(v_world_pos.xz * 9.5);

		// Curved wet-mud footpath mask
		float dist_trail = abs(v_world_pos.x - trail_center_x(v_world_pos.z));
		float trail_mask = 1.0 - smoothstep(1.35, 3.15, dist_trail + (n_macro - 0.5) * 0.9);

		// Boot-track / rut puddles along trail + low marsh bank capillary soak
		float rut = smoothstep(0.52, 0.78, noise2(vec2(v_world_pos.x * 3.2, v_world_pos.z * 1.4))) * trail_mask;
		float bank_soak = 1.0 - smoothstep(water_level_y - 0.05, water_level_y + 0.48, v_world_pos.y);
		float puddle_mask = clamp(max(rut * (0.45 + 0.55 * weather_wetness), bank_soak * 0.85) + weather_wetness * 0.32 * smoothstep(0.56, 0.80, n_macro), 0.0, 1.0);

		// Off-trail humus, olive moss, and fallen bamboo/leaf litter flecks
		vec3 humus_col = vec3(0.085, 0.118, 0.092);
		vec3 moss_col = vec3(0.145, 0.235, 0.125);
		vec3 litter_col = vec3(0.215, 0.185, 0.110);
		vec3 mud_dry = vec3(0.165, 0.132, 0.098);
		vec3 mud_wet = vec3(0.072, 0.062, 0.052);

		float slope_up = clamp(v_world_normal.y, 0.0, 1.0);
		float moss_blend = smoothstep(0.38, 0.74, n_macro) * smoothstep(0.72, 0.98, slope_up) * (1.0 - trail_mask);
		float litter_blend = smoothstep(0.64, 0.86, n_detail) * (1.0 - trail_mask) * 0.65;

		vec3 ground_col = mix(humus_col, moss_col, moss_blend);
		ground_col = mix(ground_col, litter_col, litter_blend);
		vec3 trail_col = mix(mud_dry, mud_wet, clamp(0.45 + weather_wetness * 0.55 + puddle_mask * 0.4, 0.0, 1.0));
		vec3 base_col = mix(ground_col, trail_col, trail_mask);
		base_col = mix(base_col, mud_wet * 0.88, puddle_mask * 0.65);
		base_col *= (0.88 + 0.24 * n_micro);

		// Moving dappled canopy leaf-shadow mask projected from swaying upper foliage
		vec2 sun_offset = sun_dir_world.xz / max(abs(sun_dir_world.y), 0.25);
		vec2 canopy_uv = (v_world_pos.xz - sun_offset * 12.0) * 0.24;
		vec2 sway = vec2(sin(TIME * 0.85 + v_world_pos.z * 0.12), cos(TIME * 0.71 + v_world_pos.x * 0.11)) * 0.32;
		float leaf_gaps = smoothstep(0.36, 0.68, fbm2(canopy_uv + sway));
		float dapple = mix(1.0, mix(0.58, 1.24, leaf_gaps), dapple_strength);

		// Enforce #101417 anti-black-crush floor
		ALBEDO = max(base_col * dapple, vec3(0.063, 0.078, 0.090));
		ROUGHNESS = clamp(mix(0.88, 0.15, puddle_mask) - weather_wetness * 0.22, 0.12, 0.94);
		SPECULAR = mix(0.35, 0.72, puddle_mask);
		METALLIC = 0.0;

		// Subtle micro-normal perturbation (soil grit vs rain puddle ripples)
		float ripple = sin(length(v_world_pos.xz * 7.0) - TIME * 5.5) * weather_wetness * puddle_mask * 0.06;
		float bump_x = (noise2(v_world_pos.xz * 6.0 + vec2(0.08, 0.0)) - n_detail) * (1.0 - puddle_mask * 0.75) * 0.35 + ripple;
		float bump_z = (noise2(v_world_pos.xz * 6.0 + vec2(0.0, 0.08)) - n_detail) * (1.0 - puddle_mask * 0.75) * 0.35 + ripple;
		NORMAL = normalize(NORMAL + vec3(bump_x, 0.0, bump_z));
	}
}
