shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

// Pelagus 2.0 Stripe-Free Triplanar Geological Rock, Sea-Cliff, Karst Escarpment & Basalt Outcrop Shader
// - True 3-axis world-space triplanar PBR projection (zero UV stretching on 45m sheer cliffs!)
// - Horizontal sedimentary/volcanic micro-strata + dark crevice AO (ZERO sin(x+z) orange rebar stripes!)
// - Top-facing tropical emerald moss blanket (fades to charcoal ash & sulfur dust in Sector 5 volcano)
// - Glossy wet coastal wave-spray & waterfall splash darkening near water level

uniform sampler2D rock_albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_orm_tex : filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D moss_albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec3 rock_tint : source_color = vec3(0.46, 0.49, 0.48);
uniform float moss_amount : hint_range(0.0, 1.0) = 0.65;
uniform float weather_wetness : hint_range(0.0, 1.0) = 0.24;
uniform float dapple_strength : hint_range(0.0, 1.0) = 0.35;
uniform float thermal_mode : hint_range(0.0, 1.0) = 0.0;
uniform float sea_level_y = 0.0;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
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
		p = p * 2.07 + vec2(13.7, 29.3);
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
		float n_th = fbm2(v_world_pos.xz * 0.16 + v_world_pos.y * 0.08);
		ALBEDO = mix(vec3(0.026, 0.050, 0.122), vec3(0.062, 0.112, 0.215), n_th);
		ROUGHNESS = 0.92;
		METALLIC = 0.0;
	} else {
		vec3 face_n = FRONT_FACING ? v_world_normal : -v_world_normal;
		vec3 aw = pow(abs(face_n), vec3(4.0));
		aw /= max(aw.x + aw.y + aw.z, 0.0001);

		float scale = 0.19;
		vec2 uv_x = v_world_pos.zy * scale;
		vec2 uv_y = v_world_pos.xz * scale;
		vec2 uv_z = v_world_pos.xy * scale;

		vec3 r_col = texture(rock_albedo_tex, uv_x).rgb * aw.x
			+ texture(rock_albedo_tex, uv_y).rgb * aw.y
			+ texture(rock_albedo_tex, uv_z).rgb * aw.z;
		vec3 r_orm = texture(rock_orm_tex, uv_x).rgb * aw.x
			+ texture(rock_orm_tex, uv_y).rgb * aw.y
			+ texture(rock_orm_tex, uv_z).rgb * aw.z;
		vec3 n_x = texture(rock_normal_tex, uv_x).rgb * 2.0 - 1.0;
		vec3 n_y = texture(rock_normal_tex, uv_y).rgb * 2.0 - 1.0;
		vec3 n_z = texture(rock_normal_tex, uv_z).rgb * 2.0 - 1.0;
		vec3 tri_nrm = normalize(vec3(n_y.x * aw.y + n_z.x * aw.z, n_x.y * aw.x + n_z.y * aw.z, n_x.x * aw.x + n_y.y * aw.y) + vec3(0.0, 0.0, 0.001));

		// Natural horizontal geological sedimentary/basalt bedding strata (Y-axis only, warped organically!)
		float warp = fbm2(v_world_pos.xz * 0.045) * 4.2;
		float y_strata = v_world_pos.y + warp;
		float strata_band = 0.84 + 0.24 * noise2(vec2(y_strata * 0.62, fbm2(v_world_pos.xz * 0.09) * 2.0));
		float micro_ledge = smoothstep(0.35, 0.75, sin(y_strata * 2.3 + warp * 0.8) * 0.5 + 0.5);
		strata_band *= mix(0.86, 1.08, micro_ledge);

		// Sector 5 volcanic darkening north of z = -315m
		float volc_t = 1.0 - smoothstep(-395.0, -295.0, v_world_pos.z);
		vec3 local_tint = mix(rock_tint, vec3(0.24, 0.24, 0.27), volc_t * 0.82);
		vec3 base_rock = r_col * local_tint * strata_band;

		// Upward-facing tropical emerald moss cushions & lichen (suppressed in volcanic caldera & tidal surf zone)
		float n_moss = fbm2(v_world_pos.xz * 0.34 + vec2(v_world_pos.y * 0.11));
		float up_face = smoothstep(0.46, 0.82, v_world_normal.y);
		float above_surf = smoothstep(sea_level_y + 1.8, sea_level_y + 4.5, v_world_pos.y);
		float moss_mask = clamp(up_face * smoothstep(0.34, 0.72, n_moss) * moss_amount * (1.0 - volc_t * 0.92) * above_surf, 0.0, 1.0);
		vec3 moss_tex = texture(moss_albedo_tex, v_world_pos.xz * 0.45).rgb * vec3(0.34, 0.56, 0.26);
		vec3 moss_n = texture(moss_normal_tex, v_world_pos.xz * 0.45).rgb * 2.0 - 1.0;

		vec3 col = mix(base_rock, moss_tex, moss_mask);

		// Coastal wave-splash & tidal algae darkening near sea level (0m..3.4m)
		float wave_soak = 1.0 - smoothstep(sea_level_y + 0.2, sea_level_y + 3.4, v_world_pos.y);
		float tidal_algae = (1.0 - smoothstep(sea_level_y - 0.3, sea_level_y + 1.05, v_world_pos.y)) * smoothstep(0.35, 0.75, n_moss);
		col = mix(col, vec3(0.10, 0.16, 0.10), tidal_algae * 0.65);
		float total_wet = clamp(max(wave_soak * 0.88, weather_wetness * 0.65), 0.0, 1.0);
		col *= mix(1.0, 0.56, total_wet * (1.0 - moss_mask * 0.45));

		// Subtle canopy leaf-dapple on jungle outcrops
		float dapple = mix(1.0, mix(0.74, 1.16, fbm2(v_world_pos.xz * 0.25 + vec2(TIME * 0.12))), dapple_strength * (1.0 - volc_t));

		ALBEDO = max(col * dapple, vec3(0.024, 0.028, 0.030));
		AO = mix(1.0, r_orm.r, 0.72);
		AO_LIGHT_AFFECT = 0.48;
		ROUGHNESS = clamp(mix(r_orm.g * 0.94, 0.86, moss_mask) - total_wet * 0.52, 0.14, 0.95);
		SPECULAR = mix(0.40, 0.86, total_wet);
		METALLIC = 0.0;

		vec3 p_nrm = mix(tri_nrm, vec3(moss_n.x, 0.0, moss_n.y), moss_mask * 0.65);
		vec3 world_n = normalize(face_n + p_nrm * 0.48);
		NORMAL = normalize((VIEW_MATRIX * vec4(world_n, 0.0)).xyz);
	}
}
