shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled;

// Tier 1 Crysis 3 Murky Swamp Water, Beer's-Law Depth Absorption, Duckweed Scum & Dynamic Wakes
// - 0-20cm shallow edge: translucent amber-olive showing submerged mud/roots
// - >60cm deep basin: opaque murky teal-brown (#122320) hiding underwater hazards
// - Shoreline floating duckweed/algae mat + expanding concentric wading & raindrop ripples

uniform vec3 shallow_color : source_color = vec3(0.24, 0.27, 0.14);
uniform vec3 deep_color : source_color = vec3(0.062, 0.125, 0.118);
uniform vec3 duckweed_color : source_color = vec3(0.235, 0.355, 0.145);
uniform float weather_wetness : hint_range(0.0, 1.0) = 0.28;
uniform float thermal_mode : hint_range(0.0, 1.0) = 0.0;
uniform vec2 pool_center = vec2(-5.5, -9.0);
uniform vec2 pool_radii = vec2(11.5, 7.5);
uniform float max_pool_depth = 1.15;
uniform vec4 entity_wakes[8];

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(147.3, 269.1));
	p += dot(p, p + 19.19);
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

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Analytical basin water-column depth for artifact-free Beer's-Law absorption
	vec2 rel = (v_world_pos.xz - pool_center) / max(pool_radii, vec2(0.1));
	float radial = clamp(1.0 - dot(rel, rel), 0.0, 1.0);
	float n_edge = noise2(v_world_pos.xz * 1.4);
	float water_depth = clamp(radial * max_pool_depth + (n_edge - 0.5) * 0.14, 0.02, max_pool_depth);

	if (thermal_mode > 0.5) {
		ALBEDO = vec3(0.025, 0.048, 0.115);
		ROUGHNESS = 0.25;
		ALPHA = 0.94;
	} else {
		// Beer's-Law exponential depth absorption (0.20m clear -> >0.60m opaque murky)
		float absorb = 1.0 - exp(-water_depth * 3.8);
		vec3 water_col = mix(shallow_color, deep_color, clamp(absorb, 0.0, 1.0));

		// Shoreline floating duckweed / algae scum hugging shallow banks (<0.26m)
		float scum_noise = noise2(v_world_pos.xz * 3.8 + vec2(TIME * 0.04, -TIME * 0.03)) * 0.6 + noise2(v_world_pos.xz * 9.2) * 0.4;
		float scum_zone = 1.0 - smoothstep(0.06, 0.30, water_depth);
		float scum_mask = smoothstep(0.46, 0.70, scum_noise) * scum_zone;

		// Dynamic concentric wading ripples + raindrop rings
		vec2 rip_norm = vec2(0.0);
		float foam = 0.0;
		for (int i = 0; i < 8; i++) {
			float rad = entity_wakes[i].w;
			if (rad > 0.05) {
				vec2 d = v_world_pos.xz - entity_wakes[i].xz;
				float dist = length(d);
				if (dist < rad * 2.2) {
					float env = 1.0 - smoothstep(0.0, rad * 2.2, dist);
					float ring = sin(dist * 11.0 - TIME * 7.5) * env;
					vec2 dir = dist > 0.001 ? d / dist : vec2(1.0, 0.0);
					rip_norm += dir * ring * 0.16;
					foam = max(foam, smoothstep(0.72, 0.98, ring) * env * 0.35);
				}
			}
		}

		// Ambient wind wavelets + heavy raindrop concentric micro-rings
		float w1 = noise2(v_world_pos.xz * 2.6 + vec2(TIME * 0.45, TIME * 0.31));
		float w2 = noise2(v_world_pos.xz * 5.4 - vec2(TIME * 0.38, -TIME * 0.52));
		float rain_ring = sin(noise2(floor(v_world_pos.xz * 3.5)) * 32.0 + length(fract(v_world_pos.xz * 3.5) - 0.5) * 26.0 - TIME * 16.0) * weather_wetness * 0.12;
		rip_norm += vec2(w1 - 0.5, w2 - 0.5) * 0.10 + vec2(rain_ring);

		vec3 final_col = mix(water_col, duckweed_color, scum_mask);
		final_col = mix(final_col, vec3(0.46, 0.52, 0.48), foam * (1.0 - scum_mask));

		ALBEDO = max(final_col, vec3(0.055, 0.075, 0.082));
		ROUGHNESS = mix(0.07, 0.86, scum_mask);
		SPECULAR = mix(0.85, 0.25, scum_mask);
		METALLIC = 0.0;
		NORMAL = normalize(NORMAL + vec3(rip_norm.x, 0.0, rip_norm.y) * (1.0 - scum_mask * 0.8));
		ALPHA = clamp(mix(0.54, 0.96, absorb) + scum_mask * 0.45, 0.54, 0.98);
	}
}
