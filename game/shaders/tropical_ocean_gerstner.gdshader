shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled, specular_schlick_ggx;

// Pelagus 2.0 Living Tropical Pacific Ocean, Coral Lagoon & Gerstner Breaking Surf Shader
// - 5-wave trochoidal Gerstner swell inside the 1,440m archipelago grid, smoothly damping before the outer
//   9.5 km Pacific horizon skirt so there is ZERO grid-border seam!
// - Samples `geology_data_tex` (`[-1500..+1500]`) for crystal aquamarine sandbars, turquoise coral lagoons,
//   emerald outer reefs, deep Pacific indigo, and lacy shoreward-marching breaking surf trains!

uniform sampler2D geology_data_tex : filter_linear, repeat_disable;
uniform float island_half_extent = 1500.0;
uniform float height_min = -40.0;
uniform float height_span = 300.0;

uniform vec3 swash_aqua_color : source_color = vec3(0.28, 0.82, 0.74);
uniform vec3 lagoon_turquoise_color : source_color = vec3(0.09, 0.58, 0.58);
uniform vec3 reef_emerald_color : source_color = vec3(0.045, 0.28, 0.37);
uniform vec3 deep_pacific_color : source_color = vec3(0.020, 0.082, 0.158);
uniform vec3 horizon_haze_color : source_color = vec3(0.26, 0.48, 0.58);
uniform vec3 foam_color : source_color = vec3(0.93, 0.97, 0.99);

uniform float wave_amplitude_scale : hint_range(0.0, 2.5) = 1.0;
uniform float weather_wetness : hint_range(0.0, 1.0) = 0.22;
uniform float thermal_mode : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_world_pos;
varying float v_crest_factor;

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

float fbm2(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += a * noise2(p);
		p = p * 2.05 + vec2(19.3, 11.7);
		a *= 0.5;
	}
	return v;
}

float sample_seabed_height(vec2 world_xz) {
	vec2 uv = (world_xz + vec2(island_half_extent)) / (2.0 * island_half_extent);
	if (uv.x < 0.004 || uv.x > 0.996 || uv.y < 0.004 || uv.y > 0.996) {
		return -28.0;
	}
	vec4 g = textureLod(geology_data_tex, uv, 0.0);
	float h_norm = (g.r * 255.0 * 256.0 + g.g * 255.0) / 65535.0;
	float raw_h = h_norm * height_span + height_min;
	// Smoothly blend edge of 1500m data box radially to -28m deep ocean (zero square border seam!)
	float edge_r = length(world_xz);
	return mix(raw_h, -28.0, smoothstep(1120.0, 1450.0, edge_r));
}

void gerstner_wave(vec2 pos, vec2 dir, float steepness, float wavelength, float t, inout vec3 disp, inout vec3 tangent, inout vec3 binormal) {
	float k = 6.2831853 / wavelength;
	float c = sqrt(9.81 / k);
	vec2 d = normalize(dir);
	float f = k * (dot(d, pos) - c * t);
	float a = steepness / k;

	disp.x += d.x * (a * cos(f));
	disp.y += a * sin(f);
	disp.z += d.y * (a * cos(f));

	tangent += vec3(-d.x * d.x * steepness * sin(f), d.x * steepness * cos(f), -d.x * d.y * steepness * sin(f));
	binormal += vec3(-d.x * d.y * steepness * sin(f), d.y * steepness * cos(f), -d.y * d.y * steepness * sin(f));
}

void vertex() {
	vec3 wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float seabed_y = sample_seabed_height(wpos.xz);
	float water_depth = max(0.0, -seabed_y);

	// Damp vertex displacement to 0 before +-1,430m inner grid edge so outer coarse horizon skirt has ZERO radial triangle streaks!
	float grid_box = max(abs(wpos.x), abs(wpos.z));
	float inner_grid_fade = 1.0 - smoothstep(1180.0, 1410.0, grid_box);
	float depth_damp = smoothstep(0.15, 5.5, water_depth);
	float storm_boost = mix(1.0, 1.45, weather_wetness);
	float amp = wave_amplitude_scale * depth_damp * inner_grid_fade * storm_boost;

	vec3 disp = vec3(0.0);
	vec3 tangent = vec3(1.0, 0.0, 0.0);
	vec3 binormal = vec3(0.0, 0.0, 1.0);

	if (amp > 0.002) {
		gerstner_wave(wpos.xz, vec2(-0.35, -0.94), 0.14 * amp, 58.0, TIME * 0.95, disp, tangent, binormal);
		gerstner_wave(wpos.xz, vec2(0.48, -0.88), 0.11 * amp, 34.0, TIME * 1.05, disp, tangent, binormal);
		gerstner_wave(wpos.xz, vec2(-0.78, -0.62), 0.09 * amp, 21.0, TIME * 1.12, disp, tangent, binormal);
		gerstner_wave(wpos.xz, vec2(0.84, 0.54), 0.06 * amp, 13.5, TIME * 1.18, disp, tangent, binormal);
		gerstner_wave(wpos.xz, vec2(-0.22, 0.97), 0.04 * amp, 8.2, TIME * 1.25, disp, tangent, binormal);
	}

	wpos += disp;
	vec3 wnrm = normalize(cross(binormal, tangent));
	v_world_pos = wpos;
	v_crest_factor = clamp((disp.y / max(0.30, 0.95 * storm_boost)) * 0.55 + (1.0 - wnrm.y) * 1.8, 0.0, 1.0);

	VERTEX = (inverse(MODEL_MATRIX) * vec4(wpos, 1.0)).xyz;
	NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(wnrm, 0.0)).xyz);
}

void fragment() {
	if (thermal_mode > 0.5) {
		ALBEDO = vec3(0.018, 0.036, 0.095);
		ROUGHNESS = 0.22;
		ALPHA = 0.96;
	} else {
		float seabed_y = sample_seabed_height(v_world_pos.xz);
		float water_depth = max(0.0, -seabed_y);
		float cam_dist = length(v_world_pos.xz - INV_VIEW_MATRIX[3].xz);

		// Multi-scale wind chop capillary wave normals rotated by irrational angles (zero XZ grid tiling & zero +-1440m border jump!)
		float chop_fade = 1.0 - smoothstep(2600.0, 8200.0, cam_dist) * 0.72;
		mat2 r0 = mat2(vec2(0.875, 0.485), vec2(-0.485, 0.875));
		mat2 r1 = mat2(vec2(0.391, 0.920), vec2(-0.920, 0.391));
		mat2 r2 = mat2(vec2(0.755, -0.656), vec2(0.656, 0.755));
		vec2 uv0 = (r0 * v_world_pos.xz) * 0.041 + vec2(TIME * 0.022, -TIME * 0.031);
		vec2 uv1 = (r1 * v_world_pos.xz) * 0.19 + vec2(TIME * 0.045, -TIME * 0.062);
		vec2 uv2 = (r2 * v_world_pos.xz) * 0.61 + vec2(-TIME * 0.058, TIME * 0.039);
		float c0 = noise2(uv0) - 0.5;
		float c1 = noise2(uv1) - 0.5;
		float c2 = noise2(uv2) - 0.5;
		vec2 chop = vec2(
			c0 * 0.24 + c1 * 0.20 + c2 * 0.12,
			(noise2(uv0 + 5.1) - 0.5) * 0.24 + (noise2(uv1 + 7.3) - 0.5) * 0.20 + (noise2(uv2 + 3.9) - 0.5) * 0.12
		) * chop_fade;

		// 4-band Crysis Tropical Coral Reef -> Deep Pacific Bathymetric Absorption!
		float t_lagoon = smoothstep(0.15, 1.55, water_depth);
		float t_reef = smoothstep(1.40, 6.2, water_depth);
		float t_deep = smoothstep(5.0, 17.5, water_depth);
		float coral_patch = fbm2(v_world_pos.xz * 0.042);

		vec3 col = mix(swash_aqua_color, lagoon_turquoise_color, t_lagoon);
		col = mix(col, col * vec3(0.44, 0.58, 0.52), (1.0 - t_deep) * t_lagoon * smoothstep(0.48, 0.78, coral_patch) * 0.58);
		col = mix(col, reef_emerald_color, t_reef);
		col = mix(col, deep_pacific_color, t_deep);

		// Shoreward-marching breaking surf wave trains wrapping every beach, sandbar, sea-stack & cliff!
		float foam_lace = fbm2(v_world_pos.xz * 0.42 + vec2(TIME * 0.12, -TIME * 0.16));
		float fine_lace = noise2(v_world_pos.xz * 1.65 - vec2(TIME * 0.22));
		float surf_zone = (1.0 - smoothstep(0.55, 3.8, water_depth)) * smoothstep(0.02, 0.16, water_depth);
		float surf_phase = sin(water_depth * 4.2 + TIME * 2.15 + foam_lace * 3.4);
		float surf_train = smoothstep(0.62, 0.96, surf_phase) * surf_zone * smoothstep(0.34, 0.76, foam_lace * 0.7 + fine_lace * 0.3 + 0.14);

		// Immediate beach/cliff swash foam ribbon (0.0m .. 0.40m depth)
		float swash_pulse = 0.22 + 0.14 * sin(TIME * 1.85 + foam_lace * 4.0);
		float swash_foam = (1.0 - smoothstep(0.02, swash_pulse, water_depth)) * smoothstep(0.28, 0.72, foam_lace + 0.20);

		// Storm-only irregular whitecaps (ZERO repeating polka-dots in calm clear tropical weather!)
		float storm_only = smoothstep(0.45, 0.95, weather_wetness);
		float whitecap = smoothstep(0.68, 0.95, v_crest_factor * foam_lace * 1.35) * storm_only * smoothstep(3.0, 10.0, water_depth);

		float total_foam = clamp(max(max(surf_train * 0.88, swash_foam * 0.92), whitecap * 0.75), 0.0, 1.0);

		float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.2);
		vec3 water_lit = mix(col, vec3(0.14, 0.30, 0.42), fresnel * 0.44);
		vec3 final_col = mix(water_lit, foam_color, total_foam);

		// Smooth distant horizon atmospheric blend out at 2.2-8.4 km so ocean melts seamlessly into the Rayleigh/Mie sky!
		float hor_t = smoothstep(2200.0, 8400.0, cam_dist);
		final_col = mix(final_col, horizon_haze_color, hor_t * 0.94);

		ALBEDO = final_col;
		ROUGHNESS = mix(mix(0.05, 0.12, weather_wetness), 0.74, total_foam);
		SPECULAR = mix(0.90, 0.28, total_foam);
		METALLIC = 0.0;
		NORMAL = normalize(NORMAL + vec3(chop.x, 0.0, chop.y) * (1.0 - total_foam * 0.65));
		ALPHA = clamp(mix(0.42, 0.99, smoothstep(0.02, 1.35, water_depth)) + total_foam * 0.58, 0.38, 1.0);
	}
}
