shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

// Stage 1A-v2 Unified ALPHA_SCISSOR Botanical Leaf, Fern & Hanging Liana Shader
// Casts REAL razor-sharp leaf-shaped dappled shadows via hardware ALPHA_SCISSOR_THRESHOLD!

uniform sampler2D foliage_albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D foliage_normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 color_tint : source_color = vec3(1.0, 1.0, 1.0);
uniform float wind_sway_amp : hint_range(0.0, 1.0) = 0.16;
uniform float weather_wetness : hint_range(0.0, 1.0) = 0.28;
uniform vec3 sun_dir_world = vec3(0.35, -0.74, 0.57);
uniform vec3 shudder_origin = vec3(0.0, 16.0, -8.0);
uniform float shudder_amp : hint_range(0.0, 1.0) = 0.0;
uniform float thermal_mode : hint_range(0.0, 1.0) = 0.0;
uniform vec4 entity_wakes[8];

varying vec3 v_world_pos;

void vertex() {
	vec3 wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float tip_flex = clamp(1.0 - UV.y, 0.15, 1.0);

	// Wind sway + branch-landing shudder
	wpos.x += sin(TIME * 1.85 + wpos.x * 0.45 + wpos.z * 0.38) * wind_sway_amp * tip_flex;
	wpos.z += cos(TIME * 1.52 + wpos.x * 0.33 + wpos.y * 0.40) * wind_sway_amp * 0.8 * tip_flex;

	float dist_shudder = distance(wpos, shudder_origin);
	if (shudder_amp > 0.01 && dist_shudder < 6.0) {
		float falloff = 1.0 - smoothstep(0.5, 6.0, dist_shudder);
		wpos += vec3(sin(TIME * 34.0 + wpos.y * 4.0), -abs(cos(TIME * 28.0)) * 0.6, cos(TIME * 31.0)) * shudder_amp * falloff * 0.26;
	}

	// Physical parting when player or primates walk through ferns / hanging vines
	for (int i = 0; i < 8; i++) {
		float rad = entity_wakes[i].w;
		if (rad > 0.05) {
			vec2 d = wpos.xz - entity_wakes[i].xz;
			float dist = length(d);
			if (dist < rad && abs(wpos.y - entity_wakes[i].y) < 3.2) {
				float f = 1.0 - smoothstep(0.1, rad, dist);
				vec2 dir = dist > 0.001 ? d / dist : vec2(1.0, 0.0);
				wpos.xz += dir * f * 0.68 * tip_flex;
			}
		}
	}

	v_world_pos = wpos;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wpos, 1.0)).xyz;
}

void fragment() {
	vec4 tex = texture(foliage_albedo_tex, UV);
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = 0.42;

	if (thermal_mode > 0.5) {
		ALBEDO = vec3(0.025, 0.048, 0.115);
		ROUGHNESS = 0.90;
		BACKLIGHT = vec3(0.0);
	} else {
		if (!FRONT_FACING) {
			NORMAL = -NORMAL;
		}
		vec3 col = tex.rgb * color_tint * mix(1.0, 0.84, weather_wetness);
		vec3 world_view = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		float into_sun = pow(clamp(dot(world_view, normalize(sun_dir_world)), 0.0, 1.0), 2.2);

		ALBEDO = max(col, vec3(0.052, 0.078, 0.052));
		ROUGHNESS = clamp(mix(0.56, 0.22, weather_wetness), 0.18, 0.78);
		SPECULAR = mix(0.45, 0.80, weather_wetness);
		NORMAL_MAP = texture(foliage_normal_tex, UV).rgb;
		NORMAL_MAP_DEPTH = 1.05;
		BACKLIGHT = col * vec3(1.45, 1.65, 0.75) * mix(0.36, 1.25, into_sun);
	}
}
