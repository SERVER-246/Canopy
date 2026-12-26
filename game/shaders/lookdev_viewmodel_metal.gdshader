shader_type spatial;
render_mode cull_back, depth_draw_opaque;

// Stage 1A-v2 World-Coupled Hero Viewmodel PBR Shader (`metal_plate_02` / `rough_linen` scanned normal+ORM)

uniform sampler2D detail_albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_orm_tex : filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec3 base_albedo : source_color = vec3(0.16, 0.17, 0.19);
uniform float base_metallic : hint_range(0.0, 1.0) = 0.86;
uniform float base_roughness : hint_range(0.05, 0.95) = 0.28;
uniform float uv_scale = 3.5;
uniform float weather_wetness : hint_range(0.0, 1.0) = 0.28;
uniform float dapple_strength : hint_range(0.0, 1.0) = 0.42;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = UV * uv_scale;
	vec3 tex_c = texture(detail_albedo_tex, uv).rgb;
	vec3 orm = texture(detail_orm_tex, uv).rgb;
	float dapple = mix(1.0, 0.62 + 0.58 * smoothstep(-0.25, 0.55, sin(v_world_pos.x * 0.45 + TIME * 0.85) * cos(v_world_pos.z * 0.42 - TIME * 0.7)), dapple_strength);

	ALBEDO = base_albedo * (0.72 + 0.55 * tex_c) * dapple;
	AO = orm.r;
	METALLIC = base_metallic;
	ROUGHNESS = clamp(mix(base_roughness * (0.7 + 0.6 * orm.g), 0.09, weather_wetness * 0.78), 0.07, 0.90);
	SPECULAR = mix(0.60, 0.94, weather_wetness);
	NORMAL_MAP = texture(detail_normal_tex, uv).rgb;
	NORMAL_MAP_DEPTH = 0.85;
}
