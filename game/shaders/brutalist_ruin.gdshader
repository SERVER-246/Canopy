shader_type spatial;
render_mode cull_back, depth_draw_opaque;

// Stage 1A-v2 Tactile Stylized-PBR Brutalist Concrete & Rusted Rebar Shader
// Samples real Poly Haven scanned chipped_concrete + rusty_metal_02 via world-space triplanar mapping
// (zero UV stretch on any modular ruin or boulder!) + 3-Band Vertical Soak / Velvety Moss / Spalled Concrete.

uniform sampler2D concrete_albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D concrete_normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D concrete_orm_tex : filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D rust_albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rust_normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rust_orm_tex : filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec3 tint_color : source_color = vec3(0.76, 0.80, 0.82);
uniform vec3 moss_color : source_color = vec3(0.165, 0.285, 0.135);
uniform float is_metal_rebar : hint_range(0.0, 1.0) = 0.0;
uniform float water_level_y = -0.35;
uniform float weather_wetness : hint_range(0.0, 1.0) = 0.28;
uniform float dapple_strength : hint_range(0.0, 1.0) = 0.38;
uniform float thermal_mode : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

vec3 triplanar_rgb(sampler2D tex, vec3 p, vec3 b) {
	return texture(tex, p.zy).rgb * b.x + texture(tex, p.xz).rgb * b.y + texture(tex, p.xy).rgb * b.z;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (thermal_mode > 0.5) {
		ALBEDO = vec3(0.042, 0.075, 0.168);
		ROUGHNESS = 0.90;
		METALLIC = 0.0;
	} else {
		vec3 blend = pow(abs(v_world_normal), vec3(4.0));
		blend /= max(blend.x + blend.y + blend.z, 0.0001);
		vec3 p = v_world_pos * 0.42;

		vec3 conc_alb = triplanar_rgb(concrete_albedo_tex, p, blend) * tint_color;
		vec3 conc_nrm = triplanar_rgb(concrete_normal_tex, p, blend) * 2.0 - 1.0;
		vec3 conc_orm = triplanar_rgb(concrete_orm_tex, p, blend);

		vec3 rust_alb = triplanar_rgb(rust_albedo_tex, p * 1.35, blend);
		vec3 rust_nrm = triplanar_rgb(rust_normal_tex, p * 1.35, blend) * 2.0 - 1.0;
		vec3 rust_orm = triplanar_rgb(rust_orm_tex, p * 1.35, blend);

		if (is_metal_rebar > 0.5) {
			ALBEDO = rust_alb * mix(1.0, 0.72, weather_wetness);
			AO = rust_orm.r;
			ROUGHNESS = clamp(mix(rust_orm.g, 0.24, weather_wetness), 0.18, 0.92);
			METALLIC = 0.72;
			vec3 wn = normalize(v_world_normal + rust_nrm * 0.55);
			NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
		} else {
			// Vertical rust stain streaks + 3-band waterline weathering
			float streak = smoothstep(0.56, 0.82, sin(v_world_pos.x * 2.7 + v_world_pos.z * 2.1) * 0.5 + 0.5) * (1.0 - abs(v_world_normal.y));
			vec3 col = mix(conc_alb, rust_alb * 0.85, streak * 0.48);

			float h_water = v_world_pos.y - water_level_y;
			float creep_moss = smoothstep(0.24, 0.55, h_water) * (1.0 - smoothstep(1.25, 2.55, h_water));
			float top_moss = smoothstep(0.35, 0.82, v_world_normal.y);
			float moss_mask = clamp((top_moss * 0.85 + creep_moss * 0.72) * smoothstep(0.32, 0.76, conc_orm.r), 0.0, 1.0);
			col = mix(col, moss_color * (0.65 + 0.65 * conc_alb.g), moss_mask);

			// Band 1: Dark glossy capillary-soaked waterline (0 - 0.46m)
			float soak_mask = (1.0 - smoothstep(0.02, 0.46, h_water)) * (1.0 - moss_mask * 0.3);
			col = mix(col, col * 0.36, clamp(soak_mask * 0.90, 0.0, 1.0));
			col *= mix(1.0, 0.72, weather_wetness * (1.0 - moss_mask * 0.4));

			float dapple = mix(1.0, 0.68 + 0.54 * smoothstep(-0.3, 0.5, sin(v_world_pos.x * 0.38 + TIME * 0.8) * cos(v_world_pos.z * 0.36 - TIME * 0.65)), dapple_strength);

			ALBEDO = max(col * dapple, vec3(0.055, 0.070, 0.080));
			AO = mix(1.0, conc_orm.r, 0.90);
			AO_LIGHT_AFFECT = 0.70;
			float rgh = mix(conc_orm.g, 0.28, weather_wetness);
			rgh = mix(rgh, 0.92, moss_mask);
			rgh = mix(rgh, 0.13, clamp(soak_mask, 0.0, 1.0));
			ROUGHNESS = clamp(rgh, 0.11, 0.95);
			SPECULAR = mix(0.45, 0.82, max(soak_mask, weather_wetness));
			METALLIC = 0.04;

			vec3 wn = normalize(v_world_normal + conc_nrm * (0.75 - moss_mask * 0.35));
			NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
		}
	}
}
