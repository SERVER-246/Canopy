shader_type spatial;
render_mode cull_back, depth_draw_opaque;

// Pelagus 2.0 — 3.0 km x 3.0 km Asymmetric Volcanic Archipelago Tactile Stylized-PBR Terrain Shader
// - Driven by `pelagus_geology_data.png` (RG=16-bit height, B=lava_hazard_mask, A=inland_water_mask)
//   and `pelagus_biome_splat.png` (R=coral_sand, G=rainforest_humus, B=cliff_rock, A=wet_mud_trail)
// - Rich dark Crysis rainforest humus (#161B12-#212E1A — zero chalky bleached grey soil!)
// - Warm golden-ivory coral sand beaches + glossy dark wet tide-swash band near y=0m
// - Triplanar basalt/karst cliff rock on steep ravines, sea-cliffs, waterfall walls & volcano slopes
// - Glowing incandescent magma fissures along `lava_hazard_mask` in Sector 5!

uniform sampler2D geology_data_tex : filter_linear, repeat_disable;
uniform sampler2D biome_splat_tex : filter_linear, repeat_disable;
uniform float island_half_extent = 1500.0;

uniform sampler2D mud_albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_orm_tex : filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D litter_albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D litter_normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D litter_orm_tex : filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D rock_albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_orm_tex : filter_linear_mipmap_anisotropic, repeat_enable;

uniform float weather_wetness : hint_range(0.0, 1.0) = 0.22;
uniform vec3 sun_dir_world = vec3(0.35, -0.74, 0.57);
uniform float dapple_strength : hint_range(0.0, 1.0) = 0.44;
uniform float thermal_mode : hint_range(0.0, 1.0) = 0.0;
uniform float marsh_water_y = 2.75;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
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

float fbm2(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += a * noise2(p);
		p = p * 2.03 + vec2(17.1, 31.7);
		a *= 0.5;
	}
	return v;
}

vec2 puddle_voronoi_drip(vec2 world_xz, float time_val) {
	vec2 p = world_xz * 2.35;
	vec2 base_cell = floor(p);
	vec2 f = fract(p);
	vec2 nrm = vec2(0.0);
	for (int iy = -1; iy <= 1; iy++) {
		for (int ix = -1; ix <= 1; ix++) {
			vec2 nb = vec2(float(ix), float(iy));
			vec2 cid = base_cell + nb;
			if (hash21(cid + vec2(7.3, 29.1)) > 0.30) {
				continue;
			}
			vec2 drop_d = nb + vec2(0.20) + hash22(cid) * 0.60 - f;
			float dist = length(drop_d);
			if (dist < 0.72 && dist > 0.001) {
				float age = fract(time_val * (0.85 + 0.30 * hash21(cid + vec2(3.1, 9.7))) + hash21(cid));
				float pulse = exp(-26.0 * abs(dist - age * 0.64)) * (1.0 - age) * smoothstep(0.70, 0.12, dist);
				nrm += (drop_d / dist) * pulse;
			}
		}
	}
	return nrm;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 island_uv = clamp((v_world_pos.xz + vec2(island_half_extent)) / (2.0 * island_half_extent), vec2(0.001), vec2(0.999));
	vec4 geol = texture(geology_data_tex, island_uv);
	vec4 splat = texture(biome_splat_tex, island_uv);
	float lava_hazard = geol.b;
	float inland_water = geol.a;

	if (thermal_mode > 0.5) {
		float contour = fbm2(v_world_pos.xz * 0.16);
		vec3 cold_terrain = mix(vec3(0.028, 0.054, 0.128), vec3(0.066, 0.118, 0.224), contour);
		ALBEDO = mix(cold_terrain, vec3(1.0, 0.85, 0.42), smoothstep(0.22, 0.75, lava_hazard));
		EMISSION = vec3(1.0, 0.68, 0.22) * smoothstep(0.32, 0.85, lava_hazard) * 1.4;
		ROUGHNESS = 0.92;
		METALLIC = 0.0;
	} else {
		float n_macro = fbm2(v_world_pos.xz * 0.045);
		float n_detail = fbm2(v_world_pos.xz * 0.28);

		// Dual-scale anti-tiling UVs across 3.0 km
		vec2 uv_a = v_world_pos.xz * 0.40;
		vec2 uv_b = vec2(v_world_pos.x * 0.14 - v_world_pos.z * 0.11, v_world_pos.x * 0.11 + v_world_pos.z * 0.14);

		vec3 mud_raw = mix(texture(mud_albedo_tex, uv_a).rgb, texture(mud_albedo_tex, uv_b).rgb, 0.40);
		vec3 mud_nrm = normalize(mix(texture(mud_normal_tex, uv_a).rgb, texture(mud_normal_tex, uv_b).rgb, 0.40) * 2.0 - 1.0);
		vec3 mud_orm = texture(mud_orm_tex, uv_a).rgb;

		vec3 lit_raw = mix(texture(litter_albedo_tex, uv_a * 0.86).rgb, texture(litter_albedo_tex, uv_b * 1.02).rgb, 0.44);
		vec3 lit_nrm = normalize(texture(litter_normal_tex, uv_a * 0.86).rgb * 2.0 - 1.0);
		vec3 lit_orm = texture(litter_orm_tex, uv_a * 0.86).rgb;

		// Triplanar cliff rock sampling so steep 45m sea-cliffs, canyons & volcano cone never stretch UVs!
		vec3 tri_w = pow(abs(v_world_normal), vec3(4.0));
		tri_w /= max(tri_w.x + tri_w.y + tri_w.z, 0.0001);
		vec3 rck_raw = texture(rock_albedo_tex, v_world_pos.zy * 0.20).rgb * tri_w.x
			+ mix(texture(rock_albedo_tex, uv_a * 0.48).rgb, texture(rock_albedo_tex, uv_b * 0.40).rgb, 0.42) * tri_w.y
			+ texture(rock_albedo_tex, v_world_pos.xy * 0.20).rgb * tri_w.z;
		vec3 rck_nrm = normalize(texture(rock_normal_tex, uv_a * 0.48).rgb * 2.0 - 1.0);
		vec3 rck_orm = texture(rock_orm_tex, uv_a * 0.48).rgb;

		// Biome region modulation across 3.0 km
		float border_warp = (n_macro - 0.5) * 44.0;
		float z_w = v_world_pos.z + border_warp;
		float x_w = v_world_pos.x + border_warp * 0.85;
		float w_volc = 1.0 - smoothstep(-355.0, -295.0, z_w);
		float w_high = (1.0 - smoothstep(-165.0, -105.0, z_w)) * (1.0 - w_volc);
		float w_marsh = (1.0 - smoothstep(-85.0, -35.0, x_w)) * (1.0 - smoothstep(195.0, 255.0, z_w)) * (1.0 - w_volc - w_high);

		// Lush Crysis Humid Tropical Rainforest Floor & Emerald Moss Carpet (ZERO cold grey asphalt!)
		vec3 dark_humus = lit_raw * vec3(0.38, 0.52, 0.26);
		vec3 emerald_moss = mix(lit_raw * vec3(0.30, 0.64, 0.24), vec3(0.14, 0.34, 0.11), 0.38);
		vec3 forest_floor = mix(dark_humus, emerald_moss, smoothstep(0.24, 0.68, n_detail + splat.g * 0.25 + w_marsh * 0.18));
		forest_floor = mix(forest_floor, mix(rck_raw * vec3(0.36, 0.42, 0.36), emerald_moss, smoothstep(0.32, 0.70, n_detail)), w_high * 0.55);

		// Volcanic obsidian ash, pyroclastic basalt ribs & warm sulfur crust strictly on high cone & inner caldera!
		float high_volc = clamp(max(1.0 - smoothstep(130.0, 215.0, length(v_world_pos.xz - vec2(0.0, -430.0))), smoothstep(88.0, 132.0, v_world_pos.y) * w_volc), 0.0, 1.0);
		float volc_grain = fbm2(v_world_pos.xz * 0.52 + vec2(v_world_pos.y * 0.18));
		float volc_strata = 0.78 + 0.42 * noise2(vec2(v_world_pos.y * 0.58 + n_macro * 5.0, volc_grain * 3.0));
		vec3 volc_ash = mix(rck_raw * vec3(0.145, 0.138, 0.152), mud_raw * vec3(0.095, 0.090, 0.102), n_detail) * volc_strata;
		float sulfur = high_volc * smoothstep(0.68, 0.90, n_detail) * (1.0 - smoothstep(30.0, 95.0, length(v_world_pos.xz - vec2(0.0, -430.0))));
		volc_ash = mix(volc_ash, vec3(0.30, 0.24, 0.11), sulfur * 0.36);

		vec3 col = mix(forest_floor, volc_ash, high_volc);
		vec3 nrm = mix(lit_nrm, rck_nrm, high_volc);
		vec3 orm = mix(lit_orm, rck_orm, high_volc);

		// Warm Tropical Coral Beach Sand
		float low_beach = (1.0 - smoothstep(1.2, 4.4, v_world_pos.y)) * smoothstep(-0.8, 0.6, v_world_pos.y) * smoothstep(0.75, 0.94, v_world_normal.y);
		float sand_mask = clamp(max(splat.r, low_beach * 0.85) * (1.0 - inland_water * 0.85) * (1.0 - high_volc * 0.75), 0.0, 1.0);
		vec3 coral_sand = mix(mud_raw * vec3(0.86, 0.77, 0.55), vec3(0.74, 0.67, 0.48), 0.40);
		col = mix(col, coral_sand, sand_mask);
		nrm = normalize(mix(nrm, mud_nrm, sand_mask));
		orm = mix(orm, mud_orm, sand_mask);

		// Steep Geological Cliff Rock Exposure strictly on genuine vertical escarpments (>50 deg slope, NOT rolling hills!)
		float slope_rock = 1.0 - smoothstep(0.44, 0.68, clamp(v_world_normal.y, 0.0, 1.0));
		float strata = 0.85 + 0.24 * noise2(vec2((v_world_pos.y + n_macro * 4.0) * 0.55, n_macro * 2.0));
		vec3 cliff_col = rck_raw * mix(vec3(0.38, 0.42, 0.39), vec3(0.11, 0.11, 0.13), high_volc) * strata;
		col = mix(col, cliff_col, slope_rock);
		nrm = normalize(mix(nrm, rck_nrm, slope_rock));
		orm = mix(orm, rck_orm, slope_rock);

		// Carved Wet-Mud Footpath Network & River/Marsh Banks (`splat.a`)
		float trail_mask = clamp((splat.a + (n_detail - 0.5) * 0.22 * step(0.12, splat.a)) * (1.0 - slope_rock * 0.85) * (1.0 - sand_mask * 0.75), 0.0, 1.0);
		vec3 mud_col = mud_raw * mix(vec3(0.36, 0.30, 0.23), vec3(0.22, 0.20, 0.21), w_volc);
		col = mix(col, mud_col, trail_mask);
		nrm = normalize(mix(nrm, mud_nrm, trail_mask));
		orm = mix(orm, mud_orm, trail_mask);

		// Tidal shoreline swash wetness, river/marsh bank soak, and soft organic boot-rut puddles (zero blocky bright patches!)
		float tide_soak = (1.0 - smoothstep(-0.3, 0.95, v_world_pos.y)) * smoothstep(-3.0, -0.1, v_world_pos.y);
		float river_soak = inland_water * 0.90;
		float rut = smoothstep(0.42, 0.84, fbm2(v_world_pos.xz * 1.15 + n_macro * 2.0)) * trail_mask;
		float rain_pools = weather_wetness * 0.36 * smoothstep(0.44, 0.86, n_detail * 0.6 + n_macro * 0.4) * (1.0 - slope_rock);
		float puddle_mask = clamp(max(max(tide_soak * 0.92, river_soak), rut * (0.38 + 0.55 * weather_wetness)) + rain_pools, 0.0, 1.0);

		col *= mix(1.0, 0.56, puddle_mask * 0.74 + weather_wetness * 0.22);
		vec3 t_nrm = mix(nrm, vec3(0.0, 0.0, 1.0), puddle_mask * 0.82);
		if (weather_wetness > 0.22 && puddle_mask > 0.32) {
			vec2 p_drip = puddle_voronoi_drip(v_world_pos.xz, TIME * 1.25) * smoothstep(0.22, 0.95, weather_wetness) * puddle_mask * 0.28;
			t_nrm = normalize(t_nrm + vec3(p_drip.x, p_drip.y, 0.0));
		}

		// Sector 5 Sharp Multi-Octave Ridged Incandescent Magma Fissures (strictly on flat caldera floor, zero blocky squares or wall smears!)
		float flat_floor = smoothstep(0.80, 0.94, v_world_normal.y);
		float r1 = 1.0 - abs(noise2(v_world_pos.xz * 0.52 + vec2(n_detail * 1.4)) * 2.0 - 1.0);
		float r2 = 1.0 - abs(noise2(v_world_pos.xz * 1.65 - vec2(n_macro * 2.1)) * 2.0 - 1.0);
		float vein = pow(r1 * 0.65 + r2 * 0.35, 3.2);
		float magma_crack = flat_floor * smoothstep(0.22, 0.62, lava_hazard) * smoothstep(0.42, 0.82, vein + lava_hazard * 0.25);
		col = mix(col, vec3(0.068, 0.065, 0.072), smoothstep(0.10, 0.50, lava_hazard) * flat_floor * 0.85);
		vec3 crack_glow = mix(vec3(0.95, 0.20, 0.02), vec3(1.0, 0.72, 0.16), magma_crack) * magma_crack * 1.85;

		// Swaying dappled canopy leaf-shadow projection across forested ground
		float canopy_cover = clamp((1.0 - w_volc * 0.90) * (1.0 - sand_mask * 0.92) * (1.0 - inland_water * 0.65), 0.0, 1.0);
		vec2 sun_offset = sun_dir_world.xz / max(abs(sun_dir_world.y), 0.25);
		vec2 canopy_uv = (v_world_pos.xz - sun_offset * 11.0) * 0.28;
		vec2 sway = vec2(sin(TIME * 0.82 + v_world_pos.z * 0.13), cos(TIME * 0.68 + v_world_pos.x * 0.12)) * 0.28;
		float leaf_gaps = smoothstep(0.36, 0.68, fbm2(canopy_uv + sway));
		float dapple = mix(1.0, mix(0.54, 1.24, leaf_gaps), dapple_strength * canopy_cover);

		// Strict #101512 shadow floor in LINEAR shader color space + smooth macro brightness break-up
		ALBEDO = max(col * dapple, vec3(0.011, 0.015, 0.012));
		EMISSION = crack_glow;
		AO = mix(1.0, orm.r, 0.82);
		AO_LIGHT_AFFECT = 0.58;
		ROUGHNESS = clamp(mix(orm.g * 0.94, 0.14, puddle_mask) - weather_wetness * 0.18, 0.12, 0.95);
		SPECULAR = mix(0.40, 0.88, puddle_mask);
		METALLIC = 0.0;

		vec3 world_perturbed = normalize(v_world_normal + vec3(t_nrm.x, 0.0, t_nrm.y) * 0.75);
		NORMAL = normalize((VIEW_MATRIX * vec4(world_perturbed, 0.0)).xyz);
	}
}
