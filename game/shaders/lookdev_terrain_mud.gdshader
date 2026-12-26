shader_type spatial;
render_mode cull_back, depth_draw_opaque;

// Stage 1A-v2 Tactile Stylized-PBR Terrain & Wet-Mud Trail Shader
// Uses real CC0 scanned Poly Haven 1K PBR maps (mud, forest leaf-litter, basalt rock)
// with dual-scale anti-tiling, puddle roughness drop, moving canopy dapple, and #101417 floor.

uniform sampler2D mud_albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_orm_tex : filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D litter_albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D litter_normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D litter_orm_tex : filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D rock_albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_orm_tex : filter_linear_mipmap_anisotropic, repeat_enable;

uniform float weather_wetness : hint_range(0.0, 1.0) = 0.28;
uniform vec3 sun_dir_world = vec3(0.35, -0.74, 0.57);
uniform float dapple_strength : hint_range(0.0, 1.0) = 0.45;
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
		ALBEDO = mix(vec3(0.032, 0.060, 0.138), vec3(0.072, 0.125, 0.235), contour);
		ROUGHNESS = 0.92;
		METALLIC = 0.0;
	} else {
		float n_macro = fbm2(v_world_pos.xz * 0.24);
		vec2 uv_a = v_world_pos.xz * 0.48;
		vec2 uv_b = vec2(v_world_pos.x * 0.19 - v_world_pos.z * 0.14, v_world_pos.x * 0.14 + v_world_pos.z * 0.19);

		// Sample scanned mud, forest leaf-litter & slope basalt rock
		vec3 mud_col = mix(texture(mud_albedo_tex, uv_a).rgb, texture(mud_albedo_tex, uv_b).rgb, 0.35) * vec3(0.62, 0.58, 0.52);
		vec3 mud_nrm = normalize(mix(texture(mud_normal_tex, uv_a).rgb, texture(mud_normal_tex, uv_b).rgb, 0.35) * 2.0 - 1.0);
		vec3 mud_orm = texture(mud_orm_tex, uv_a).rgb;

		vec3 lit_col = mix(texture(litter_albedo_tex, uv_a * 0.9).rgb, texture(litter_albedo_tex, uv_b * 1.1).rgb, 0.4) * vec3(0.58, 0.68, 0.50);
		vec3 lit_nrm = normalize(texture(litter_normal_tex, uv_a * 0.9).rgb * 2.0 - 1.0);
		vec3 lit_orm = texture(litter_orm_tex, uv_a * 0.9).rgb;

		vec3 rck_col = texture(rock_albedo_tex, uv_a * 0.55).rgb * vec3(0.55, 0.58, 0.56);
		vec3 rck_nrm = normalize(texture(rock_normal_tex, uv_a * 0.55).rgb * 2.0 - 1.0);
		vec3 rck_orm = texture(rock_orm_tex, uv_a * 0.55).rgb;

		// Blend masks: S-curve wet-mud footpath, lush moss tint, and steep basalt slope
		float dist_trail = abs(v_world_pos.x - trail_center_x(v_world_pos.z));
		float trail_mask = 1.0 - smoothstep(1.15, 2.75, dist_trail + (n_macro - 0.5) * 0.85);
		float slope_rock = 1.0 - smoothstep(0.68, 0.90, clamp(v_world_normal.y, 0.0, 1.0));
		float moss_patch = smoothstep(0.45, 0.78, n_macro) * (1.0 - trail_mask) * (1.0 - slope_rock);

		// Boot-rut & marsh-bank puddles
		float rut = smoothstep(0.48, 0.76, noise2(vec2(v_world_pos.x * 3.0, v_world_pos.z * 1.3))) * trail_mask;
		float bank_soak = 1.0 - smoothstep(water_level_y - 0.05, water_level_y + 0.52, v_world_pos.y);
		float puddle_mask = clamp(max(rut * (0.48 + 0.52 * weather_wetness), bank_soak * 0.88) + weather_wetness * 0.35 * smoothstep(0.52, 0.78, n_macro), 0.0, 1.0);

		vec3 off_trail_col = mix(lit_col, lit_col * vec3(0.55, 0.95, 0.52), moss_patch * 0.75);
		off_trail_col = mix(off_trail_col, rck_col, slope_rock);

		vec3 col = mix(off_trail_col, mud_col, trail_mask);
		col *= mix(1.0, 0.56, puddle_mask * 0.75 + weather_wetness * 0.25);

		vec3 t_nrm = mix(mix(lit_nrm, rck_nrm, slope_rock), mud_nrm, trail_mask);
		t_nrm = mix(t_nrm, vec3(0.0, 0.0, 1.0), puddle_mask * 0.82); // Standing water flattens soil pores into glossy mirror!

		vec3 orm = mix(mix(lit_orm, rck_orm, slope_rock), mud_orm, trail_mask);

		// Swaying dappled leaf-filtered sunlight projection
		vec2 sun_offset = sun_dir_world.xz / max(abs(sun_dir_world.y), 0.25);
		vec2 canopy_uv = (v_world_pos.xz - sun_offset * 11.0) * 0.32;
		vec2 sway = vec2(sin(TIME * 0.85 + v_world_pos.z * 0.14), cos(TIME * 0.71 + v_world_pos.x * 0.13)) * 0.28;
		float leaf_gaps = smoothstep(0.38, 0.66, fbm2(canopy_uv + sway));
		float dapple = mix(1.0, mix(0.54, 1.28, leaf_gaps), dapple_strength);

		ALBEDO = max(col * dapple, vec3(0.055, 0.070, 0.080));
		AO = mix(1.0, orm.r, 0.88);
		AO_LIGHT_AFFECT = 0.65;
		ROUGHNESS = clamp(mix(orm.g * 0.98, 0.11, puddle_mask) - weather_wetness * 0.20, 0.09, 0.95);
		SPECULAR = mix(0.42, 0.86, puddle_mask);
		METALLIC = 0.0;

		// Apply scanned surface normal relief in view space
		vec3 world_perturbed = normalize(v_world_normal + vec3(t_nrm.x, 0.0, t_nrm.y) * 0.78);
		NORMAL = normalize((VIEW_MATRIX * vec4(world_perturbed, 0.0)).xyz);
	}
}
