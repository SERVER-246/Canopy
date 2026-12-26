shader_type spatial;
render_mode cull_back, depth_draw_opaque;

// Full-Island 1.2 km x 1.2 km Tactile Stylized-PBR 5-Biome Terrain & Wet-Mud Trail Network Shader
// - Uses real scanned 1K CC0 Poly Haven PBR maps (mud, forest leaf-litter, basalt/limestone rock)
// - Organic ~35m FBM-warped biome transition bands across all 5 island sectors (Immersion #6)
// - Carved wet-mud footpath network linking Clearings [C1]-[C5] & major landmarks (roughness 0.14-0.28 wet vs 0.86 dry)
// - Sporadic jittered Voronoi raindrop puddle rings + swaying dappled canopy leaf-shadows
// - Strict #101417 shadow floor (60/30/10 rule) + Act III cold-indigo Thermal mode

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
uniform float dapple_strength : hint_range(0.0, 1.0) = 0.42;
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

float sd_segment(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 0.001), 0.0, 1.0);
	return length(pa - ba * h);
}

// Island-wide meandering wet-mud footpath network connecting [C1]-[C5] & key landmarks!
float island_footpath_distance(vec2 xz) {
	vec2 warp = vec2(
		sin(xz.y * 0.042 + cos(xz.x * 0.028)) * 6.5,
		cos(xz.x * 0.039 - sin(xz.y * 0.031)) * 6.5
	);
	vec2 p = xz + warp;

	vec2 c1 = vec2(0.0, 395.0);
	vec2 shack = vec2(42.0, 330.0);
	vec2 fork_s = vec2(-8.0, 195.0);
	vec2 c2 = vec2(-150.0, 135.0);
	vec2 tower = vec2(-236.0, 58.0);
	vec2 c3 = vec2(145.0, -5.0);
	vec2 cave_s3 = vec2(204.0, -52.0);
	vec2 c4 = vec2(-65.0, -210.0);
	vec2 bridge_s = vec2(-30.0, -242.0);
	vec2 bridge_n = vec2(-30.0, -286.0);
	vec2 c5 = vec2(0.0, -345.0);
	vec2 sanct = vec2(0.0, -468.0);
	vec2 east_lz = vec2(102.0, -405.0);

	float d = sd_segment(p, c1, shack);
	d = min(d, sd_segment(p, c1, fork_s));
	d = min(d, sd_segment(p, shack, fork_s));
	d = min(d, sd_segment(p, fork_s, c2));
	d = min(d, sd_segment(p, c2, tower));
	d = min(d, sd_segment(p, fork_s, c3));
	d = min(d, sd_segment(p, c3, cave_s3));
	d = min(d, sd_segment(p, c2, c4));
	d = min(d, sd_segment(p, c3, c4));
	d = min(d, sd_segment(p, c4, bridge_s));
	d = min(d, sd_segment(p, bridge_n, c5));
	d = min(d, sd_segment(p, c5, sanct));
	d = min(d, sd_segment(p, c5, east_lz));
	return d;
}

// Sparse jittered Voronoi puddle raindrop ring perturbation (zero square seams!)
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
	if (thermal_mode > 0.5) {
		float contour = fbm2(v_world_pos.xz * 0.18);
		ALBEDO = mix(vec3(0.030, 0.056, 0.132), vec3(0.068, 0.120, 0.228), contour);
		ROUGHNESS = 0.92;
		METALLIC = 0.0;
	} else {
		float n_macro = fbm2(v_world_pos.xz * 0.055);
		float n_detail = fbm2(v_world_pos.xz * 0.26);
		float border_warp = (n_macro - 0.5) * 38.0;

		// Dual-scale anti-tiling UVs across 1.2 km
		vec2 uv_a = v_world_pos.xz * 0.42;
		vec2 uv_b = vec2(v_world_pos.x * 0.16 - v_world_pos.z * 0.12, v_world_pos.x * 0.12 + v_world_pos.z * 0.16);

		vec3 mud_raw = mix(texture(mud_albedo_tex, uv_a).rgb, texture(mud_albedo_tex, uv_b).rgb, 0.38);
		vec3 mud_nrm = normalize(mix(texture(mud_normal_tex, uv_a).rgb, texture(mud_normal_tex, uv_b).rgb, 0.38) * 2.0 - 1.0);
		vec3 mud_orm = texture(mud_orm_tex, uv_a).rgb;

		vec3 lit_raw = mix(texture(litter_albedo_tex, uv_a * 0.88).rgb, texture(litter_albedo_tex, uv_b * 1.05).rgb, 0.42);
		vec3 lit_nrm = normalize(texture(litter_normal_tex, uv_a * 0.88).rgb * 2.0 - 1.0);
		vec3 lit_orm = texture(litter_orm_tex, uv_a * 0.88).rgb;

		vec3 rck_raw = mix(texture(rock_albedo_tex, uv_a * 0.50).rgb, texture(rock_albedo_tex, uv_b * 0.44).rgb, 0.40);
		vec3 rck_nrm = normalize(texture(rock_normal_tex, uv_a * 0.50).rgb * 2.0 - 1.0);
		vec3 rck_orm = texture(rock_orm_tex, uv_a * 0.50).rgb;

		// Organic ~35m FBM-warped 5-Biome Blend Weights (Immersion #6)
		float z_w = v_world_pos.z + border_warp;
		float x_w = v_world_pos.x + border_warp * 0.85;

		float w_s5 = 1.0 - smoothstep(-328.0, -292.0, z_w);
		float w_s4 = (1.0 - smoothstep(-153.0, -117.0, z_w)) * (1.0 - w_s5);
		float rem_low = max(0.0, 1.0 - w_s5 - w_s4);
		float marsh_zone = (1.0 - smoothstep(-73.0, -37.0, x_w)) * (1.0 - smoothstep(202.0, 238.0, z_w));
		float w_s2 = rem_low * marsh_zone;
		float rem_east = rem_low * (1.0 - marsh_zone);
		float w_s3 = rem_east * (1.0 - smoothstep(152.0, 188.0, z_w));
		float w_s1 = max(0.0, rem_east - w_s3);

		// Per-biome 60/30/10 grounded ground palettes
		vec3 s1_ground = lit_raw * vec3(0.56, 0.66, 0.46); // Sun-dappled bamboo olive humus
		vec3 s2_ground = mix(mud_raw * vec3(0.46, 0.48, 0.40), lit_raw * vec3(0.38, 0.56, 0.36), smoothstep(0.38, 0.72, n_detail)); // Peat mud & emerald moss
		vec3 s3_ground = lit_raw * vec3(0.40, 0.52, 0.36); // Deep jungle shadowed mossy humus
		vec3 s4_ground = mix(rck_raw * vec3(0.48, 0.52, 0.54), lit_raw * vec3(0.44, 0.54, 0.40), smoothstep(0.45, 0.76, n_detail)); // Damp highland slate & moss
		vec3 s5_ground = mix(rck_raw * vec3(0.28, 0.28, 0.31), mud_raw * vec3(0.24, 0.23, 0.25), n_detail); // Volcanic basalt & charcoal ash

		// Subtle warm sulfur mineral crust rings near Caldera inner basin (0, -430)
		float caldera_d = length(v_world_pos.xz - vec2(0.0, -430.0));
		float sulfur_seam = w_s5 * (1.0 - smoothstep(24.0, 68.0, caldera_d)) * smoothstep(0.66, 0.86, n_detail);
		s5_ground = mix(s5_ground, vec3(0.42, 0.35, 0.19), sulfur_seam * 0.45);

		vec3 biome_col = s1_ground * w_s1 + s2_ground * w_s2 + s3_ground * w_s3 + s4_ground * w_s4 + s5_ground * w_s5;
		vec3 biome_nrm = normalize(lit_nrm * (w_s1 + w_s3) + mud_nrm * w_s2 + rck_nrm * (w_s4 + w_s5 + 0.001));
		vec3 biome_orm = lit_orm * (w_s1 + w_s3) + mud_orm * w_s2 + rck_orm * (w_s4 + w_s5);

		// Coastal sand shoreline belt (outer island rim < 2.6m elevation)
		float radial_r = length(v_world_pos.xz);
		float beach_mask = smoothstep(412.0, 448.0, radial_r) * (1.0 - smoothstep(1.6, 3.1, v_world_pos.y));
		vec3 sand_col = mud_raw * vec3(0.84, 0.77, 0.58);
		biome_col = mix(biome_col, sand_col, beach_mask);

		// Triplanar / slope rock exposure on ravines, cave cliffs & caldera rims
		float slope_rock = 1.0 - smoothstep(0.66, 0.89, clamp(v_world_normal.y, 0.0, 1.0));
		vec3 cliff_tint = mix(vec3(0.50, 0.53, 0.52), vec3(0.26, 0.27, 0.30), w_s5);
		biome_col = mix(biome_col, rck_raw * cliff_tint, slope_rock);
		biome_nrm = normalize(mix(biome_nrm, rck_nrm, slope_rock));
		biome_orm = mix(biome_orm, rck_orm, slope_rock);

		// Carved wet-mud footpath network &clearing wear rings
		float d_path = island_footpath_distance(v_world_pos.xz);
		float trail_mask = (1.0 - smoothstep(1.25, 3.15, d_path + (n_detail - 0.5) * 1.15)) * (1.0 - slope_rock * 0.85) * (1.0 - beach_mask);
		vec3 trail_mud_col = mud_raw * mix(vec3(0.55, 0.48, 0.40), vec3(0.32, 0.30, 0.31), w_s5);

		// Boot-rut & marsh-shoreline standing puddles
		float in_marsh_box = (1.0 - smoothstep(95.0, 118.0, abs(v_world_pos.x + 225.0))) * (1.0 - smoothstep(95.0, 118.0, abs(v_world_pos.z - 75.0)));
		float marsh_soak = in_marsh_box * (1.0 - smoothstep(marsh_water_y - 0.10, marsh_water_y + 0.65, v_world_pos.y));
		float sea_soak = smoothstep(430.0, 455.0, radial_r) * (1.0 - smoothstep(-0.05, 0.65, v_world_pos.y));
		float rut = smoothstep(0.50, 0.78, noise2(v_world_pos.xz * 1.85)) * trail_mask;
		float rain_pools = weather_wetness * 0.44 * smoothstep(0.54, 0.80, n_detail) * (1.0 - slope_rock);
		float puddle_mask = clamp(max(max(marsh_soak * 0.90, sea_soak * 0.85), rut * (0.42 + 0.58 * weather_wetness)) + rain_pools, 0.0, 1.0);

		vec3 col = mix(biome_col, trail_mud_col, trail_mask);
		col *= mix(1.0, 0.58, puddle_mask * 0.72 + weather_wetness * 0.24);

		vec3 t_nrm = normalize(mix(biome_nrm, mud_nrm, trail_mask));
		t_nrm = mix(t_nrm, vec3(0.0, 0.0, 1.0), puddle_mask * 0.84);
		if (weather_wetness > 0.22 && puddle_mask > 0.32) {
			vec2 p_drip = puddle_voronoi_drip(v_world_pos.xz, TIME * 1.25) * smoothstep(0.22, 0.95, weather_wetness) * puddle_mask * 0.28;
			t_nrm = normalize(t_nrm + vec3(p_drip.x, p_drip.y, 0.0));
		}

		vec3 orm = mix(biome_orm, mud_orm, trail_mask);

		// Swaying dappled leaf-filtered sunlight projection (fades out on exposed beaches & barren S5 caldera)
		float canopy_cover = clamp(1.0 - w_s5 * 0.82 - beach_mask * 0.95, 0.0, 1.0);
		vec2 sun_offset = sun_dir_world.xz / max(abs(sun_dir_world.y), 0.25);
		vec2 canopy_uv = (v_world_pos.xz - sun_offset * 11.0) * 0.30;
		vec2 sway = vec2(sin(TIME * 0.82 + v_world_pos.z * 0.13), cos(TIME * 0.68 + v_world_pos.x * 0.12)) * 0.28;
		float leaf_gaps = smoothstep(0.38, 0.66, fbm2(canopy_uv + sway));
		float dapple = mix(1.0, mix(0.56, 1.26, leaf_gaps), dapple_strength * canopy_cover);

		// Enforce strict #101417 shadow albedo floor (never crushed pitch-black ground!)
		ALBEDO = max(col * dapple, vec3(0.063, 0.078, 0.090));
		AO = mix(1.0, orm.r, 0.86);
		AO_LIGHT_AFFECT = 0.62;
		ROUGHNESS = clamp(mix(orm.g * 0.96, 0.12, puddle_mask) - weather_wetness * 0.20, 0.10, 0.95);
		SPECULAR = mix(0.42, 0.86, puddle_mask);
		METALLIC = 0.0;

		vec3 world_perturbed = normalize(v_world_normal + vec3(t_nrm.x, 0.0, t_nrm.y) * 0.76);
		NORMAL = normalize((VIEW_MATRIX * vec4(world_perturbed, 0.0)).xyz);
	}
}
