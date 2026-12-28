shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

// Stage 1A-v2 ALPHA_SCISSOR Serrated Sawgrass & Tall-Reed Hunting Shader (1.45m - 1.95m)
// Uses 1024x1024 multi-blade veined alpha cutout tuft + normal map + traveling wind gusts + ape stalking wakes!

uniform sampler2D grass_albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D grass_normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float weather_wetness : hint_range(0.0, 1.0) = 0.28;
uniform float wind_strength : hint_range(0.0, 1.5) = 0.34;
uniform vec2 wind_dir = vec2(0.82, 0.57);
uniform vec3 sun_dir_world = vec3(0.35, -0.74, 0.57);
uniform float dapple_strength : hint_range(0.0, 1.0) = 0.38;
uniform float thermal_mode : hint_range(0.0, 1.0) = 0.0;
uniform vec4 entity_wakes[8];

varying float v_height_t;
varying float v_blade_seed;
varying float v_wake_amount;
varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

void vertex() {
	vec3 inst_origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	v_blade_seed = hash21(inst_origin.xz);
	float h = clamp(1.0 - UV.y, 0.0, 1.0);
	v_height_t = h;
	float bend_curve = h * h;

	vec2 wdir = normalize(wind_dir);
	float gust_band = sin(dot(inst_origin.xz, wdir) * 0.17 - TIME * 2.15 + sin(inst_origin.x * 0.08 + TIME * 0.6) * 1.4);
	float gust_env = smoothstep(-0.35, 0.95, gust_band);
	float flutter = sin(TIME * 5.8 + v_blade_seed * 19.0 + h * 3.1) * 0.14;
	float wind_disp = (0.28 + gust_env * 0.72) * wind_strength + flutter * wind_strength;

	vec2 world_offset = wdir * wind_disp * bend_curve * 0.85;
	world_offset += vec2(-wdir.y, wdir.x) * sin(TIME * 2.7 + v_blade_seed * 12.0) * 0.10 * bend_curve;

	float wake_accum = 0.0;
	vec2 wake_push = vec2(0.0);
	for (int i = 0; i < 8; i++) {
		float rad = entity_wakes[i].w;
		if (rad > 0.05) {
			vec2 to_blade = inst_origin.xz - entity_wakes[i].xz;
			float dist = length(to_blade);
			if (dist < rad) {
				float falloff = 1.0 - smoothstep(0.08, rad, dist);
				vec2 push_dir = dist > 0.001 ? normalize(to_blade) : vec2(1.0, 0.0);
				float shudder = 1.0 + sin(TIME * 24.0 + v_blade_seed * 31.0) * 0.18;
				wake_push += push_dir * falloff * shudder * 0.95;
				wake_accum = max(wake_accum, falloff);
			}
		}
	}
	v_wake_amount = clamp(wake_accum, 0.0, 1.0);
	world_offset += wake_push * bend_curve;

	vec3 world_v = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float total_horiz = length(world_offset);
	world_v.xz += world_offset;
	world_v.y -= min(total_horiz * 0.36 * bend_curve, 0.65);
	v_world_pos = world_v;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world_v, 1.0)).xyz;
}

void fragment() {
	vec4 tex = texture(grass_albedo_tex, UV);
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = 0.38;

	if (thermal_mode > 0.5) {
		ALBEDO = mix(vec3(0.028, 0.050, 0.118), vec3(0.060, 0.102, 0.210), v_height_t);
		ROUGHNESS = 0.90;
		BACKLIGHT = vec3(0.0);
	} else {
		// Flip normal on back-facing crossed cards so grass never shows solid black silhouettes!
		if (!FRONT_FACING) {
			NORMAL = -NORMAL;
		}
		// Subtle hue & warmth variance + soft root-to-tip chlorophyll gradient (base >= ~52% of tip lum, ZERO black rectangles!)
		vec3 hue_var = mix(vec3(0.88, 0.98, 0.82), vec3(1.16, 1.06, 0.84), v_blade_seed);
		vec3 root_tint = vec3(0.11, 0.17, 0.065);
		vec3 lit_tex = mix(root_tint, tex.rgb * 1.18, smoothstep(0.0, 0.58, v_height_t));
		vec3 col = lit_tex * hue_var;
		float dapple = mix(1.0, 0.72 + 0.44 * smoothstep(-0.4, 0.6, sin(v_world_pos.x * 0.45 + TIME * 0.7) * cos(v_world_pos.z * 0.42 - TIME * 0.6)), dapple_strength);
		col *= dapple;
		col = mix(col, col * 1.20, v_wake_amount * 0.18 * v_height_t);

		vec3 world_view = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		float into_sun = pow(clamp(dot(world_view, normalize(sun_dir_world)), 0.0, 1.0), 2.2);

		ALBEDO = max(col, vec3(0.055, 0.088, 0.042));
		ROUGHNESS = clamp(mix(0.56, 0.22, weather_wetness) - v_height_t * 0.06, 0.18, 0.78);
		SPECULAR = mix(0.42, 0.76, weather_wetness);
		NORMAL_MAP = texture(grass_normal_tex, UV).rgb;
		NORMAL_MAP_DEPTH = 0.85;
		BACKLIGHT = col * vec3(1.38, 1.54, 0.68) * mix(0.32, 1.25, into_sun) * (0.35 + 0.65 * v_height_t);
	}
}
