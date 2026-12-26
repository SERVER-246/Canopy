shader_type spatial;
render_mode cull_back, depth_draw_opaque;

// Stage 1A-v2 Scanned Rainforest Buttress Bark + Windward Moss Shader (`bark_willow_02` CC0 PBR)

uniform sampler2D bark_albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark_normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark_orm_tex : filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec3 moss_tint : source_color = vec3(0.16, 0.29, 0.12);
uniform float weather_wetness : hint_range(0.0, 1.0) = 0.28;
uniform float thermal_mode : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (thermal_mode > 0.5) {
		ALBEDO = vec3(0.028, 0.052, 0.125);
		ROUGHNESS = 0.92;
	} else {
		vec2 uv = UV * vec2(2.2, 1.4);
		vec3 alb = texture(bark_albedo_tex, uv).rgb * vec3(0.68, 0.64, 0.58);
		vec3 orm = texture(bark_orm_tex, uv).rgb;

		// Lush moss hugging lower buttress roots & upward/north-facing bark crevices
		float root_moss = 1.0 - smoothstep(0.4, 3.6, v_world_pos.y);
		float side_moss = clamp(v_world_normal.y * 0.65 - v_world_normal.z * 0.35 + 0.25, 0.0, 1.0);
		float moss_mask = clamp((root_moss * 0.72 + side_moss * 0.48) * (1.15 - orm.r), 0.0, 0.85);

		vec3 col = mix(alb, moss_tint * (0.65 + 0.6 * alb.g), moss_mask);
		col *= mix(1.0, 0.68, weather_wetness);

		ALBEDO = max(col, vec3(0.048, 0.060, 0.055));
		AO = mix(1.0, orm.r, 0.92);
		AO_LIGHT_AFFECT = 0.75;
		ROUGHNESS = clamp(mix(orm.g, 0.32, weather_wetness), 0.24, 0.96);
		NORMAL_MAP = texture(bark_normal_tex, uv).rgb;
		NORMAL_MAP_DEPTH = 1.45;
	}
}
