shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled;

// Tier 1 Crysis 3 Murky Swamp Water, Beer's-Law Depth Absorption, Duckweed Scum & Organic Voronoi Rain Ripples
// - 0-20cm shallow edge: translucent amber-olive showing submerged mud/roots
// - >60cm deep basin: opaque murky teal-brown (#122320) hiding underwater hazards
// - Shoreline floating duckweed/algae mat + expanding concentric wading wakes
// - 2 staggered jittered Voronoi droplet layers (zero square grid borders!)

uniform vec3 shallow_color : source_color = vec3(0.24, 0.27, 0.14);
uniform vec3 deep_color : source_color = vec3(0.062, 0.125, 0.118);
uniform vec3 duckweed_color : source_color = vec3(0.235, 0.355, 0.145);
uniform float weather_wetness : hint_range(0.0, 1.0) = 0.28;
uniform float thermal_mode : hint_range(0.0, 1.0) = 0.0;
uniform vec2 pool_center = vec2(-5.5, -9.0);
uniform vec2 pool_radii = vec2(11.5, 7.5);
uniform float max_pool_depth = 1.15;
uniform bool use_vertex_depth = false;
uniform vec4 entity_wakes[8];

varying vec3 v_world_pos;
varying float v_vert_depth;

float hash21(vec2 p) {
	p = fract(p * vec2(147.3, 269.1));
	p += dot(p, p + 19.19);
	return fract(p.x * p.y);
}

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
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

// Organic 3x3 jittered Voronoi droplet ring layer:
// Sparse cells (~30% active), single expanding ring pulse per impact, decays smoothly to 0.0 before radius limit.
vec2 voronoi_rain_ripples(vec2 world_xz, float cell_scale, float time_val, float active_prob) {
	vec2 p = world_xz * cell_scale;
	vec2 base_cell = floor(p);
	vec2 f = fract(p);
	vec2 accum_nrm = vec2(0.0);

	for (int iy = -1; iy <= 1; iy++) {
		for (int ix = -1; ix <= 1; ix++) {
			vec2 nb = vec2(float(ix), float(iy));
			vec2 cell_id = base_cell + nb;
			float h_act = hash21(cell_id + vec2(11.7, 43.1));
			if (h_act > active_prob) {
				continue;
			}
			vec2 jitter = vec2(0.18) + hash22(cell_id) * 0.64;
			vec2 drop_offset = nb + jitter - f;
			float dist = length(drop_offset);
			if (dist < 0.78 && dist > 0.001) {
				float speed = 0.72 + 0.36 * hash21(cell_id + vec2(91.3, 17.9));
				float phase = hash21(cell_id + vec2(53.4, 71.2));
				float age = fract(time_val * speed + phase);
				float ring_r = age * 0.68;
				float pulse = exp(-24.0 * abs(dist - ring_r));
				float life_env = (1.0 - age) * (1.0 - age) * smoothstep(0.0, 0.07, age);
				float radial_fade = smoothstep(0.76, 0.14, dist);
				float amp = pulse * life_env * radial_fade;
				accum_nrm += (drop_offset / dist) * amp;
			}
		}
	}
	return accum_nrm;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_vert_depth = COLOR.r * max_pool_depth;
}

void fragment() {
	float n_edge = noise2(v_world_pos.xz * 1.4);
	float water_depth = 0.45;
	if (use_vertex_depth) {
		water_depth = clamp(v_vert_depth + (n_edge - 0.5) * 0.08, 0.02, max_pool_depth);
	} else {
		vec2 rel = (v_world_pos.xz - pool_center) / max(pool_radii, vec2(0.1));
		float radial = clamp(1.0 - dot(rel, rel), 0.0, 1.0);
		water_depth = clamp(radial * max_pool_depth + (n_edge - 0.5) * 0.14, 0.02, max_pool_depth);
	}

	if (thermal_mode > 0.5) {
		ALBEDO = vec3(0.025, 0.048, 0.115);
		ROUGHNESS = 0.25;
		ALPHA = 0.94;
	} else {
		// Beer's-Law exponential depth absorption (0.20m clear -> >0.60m opaque murky)
		float absorb = 1.0 - exp(-water_depth * 3.8);
		vec3 water_col = mix(shallow_color, deep_color, clamp(absorb, 0.0, 1.0));

		// Shoreline floating duckweed / algae scum hugging shallow banks (<0.28m)
		float scum_noise = noise2(v_world_pos.xz * 3.8 + vec2(TIME * 0.04, -TIME * 0.03)) * 0.6 + noise2(v_world_pos.xz * 9.2) * 0.4;
		float scum_zone = 1.0 - smoothstep(0.06, 0.30, water_depth);
		float scum_mask = smoothstep(0.46, 0.70, scum_noise) * scum_zone;

		// Dynamic concentric wading ripples from player & stalking primates
		vec2 rip_norm = vec2(0.0);
		float foam = 0.0;
		for (int i = 0; i < 8; i++) {
			float rad = entity_wakes[i].w;
			if (rad > 0.05) {
				vec2 d = v_world_pos.xz - entity_wakes[i].xz;
				float dist = length(d);
				if (dist < rad * 2.4) {
					float env = 1.0 - smoothstep(0.0, rad * 2.4, dist);
					float ring = sin(dist * 10.5 - TIME * 7.2) * env;
					vec2 dir = dist > 0.001 ? d / dist : vec2(1.0, 0.0);
					rip_norm += dir * ring * 0.16;
					foam = max(foam, smoothstep(0.72, 0.98, ring) * env * 0.35);
				}
			}
		}

		// Ambient wind wavelets + 2 staggered organic Voronoi raindrop ring layers
		float w1 = noise2(v_world_pos.xz * 2.4 + vec2(TIME * 0.42, TIME * 0.29));
		float w2 = noise2(v_world_pos.xz * 5.1 - vec2(TIME * 0.35, -TIME * 0.48));
		rip_norm += vec2(w1 - 0.5, w2 - 0.5) * 0.09;

		if (weather_wetness > 0.16) {
			float rain_amt = smoothstep(0.16, 0.95, weather_wetness);
			float prob = mix(0.18, 0.38, rain_amt);
			vec2 drop_a = voronoi_rain_ripples(v_world_pos.xz, 1.85, TIME * 1.15, prob);
			vec2 drop_b = voronoi_rain_ripples(v_world_pos.xz + vec2(19.4, 7.8), 3.05, TIME * 1.42 + 0.37, prob * 0.85);
			rip_norm += (drop_a * 0.22 + drop_b * 0.16) * rain_amt;
			foam = max(foam, clamp(length(drop_a) * 0.24 * rain_amt, 0.0, 0.18));
		}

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
