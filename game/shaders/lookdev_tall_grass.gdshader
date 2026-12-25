shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

// Tier 1 Crysis 3 Living Eye-Level Tall Grass, Reed & Shoot Shader (1.45m - 1.95m)
// - Submerges crouched/sliding player camera at eye level
// - Root-AO (#101C12) to rich emerald (#32582B) to translucent chartreuse-emerald tips (#76A844)
// - Two-frequency traveling world-space gust waves + high-frequency blade flutter
// - Entity stalking wakes (`entity_wakes[8]`) so stalking apes visibly part & shudder stalks!
// - View-angle sun BACKLIGHT transmission vs waxy sky-specular top coat

uniform vec3 root_color : source_color = vec3(0.063, 0.110, 0.071);
uniform vec3 mid_color : source_color = vec3(0.196, 0.345, 0.169);
uniform vec3 tip_color : source_color = vec3(0.463, 0.659, 0.267);
uniform float weather_wetness : hint_range(0.0, 1.0) = 0.28;
uniform float wind_strength : hint_range(0.0, 1.5) = 0.34;
uniform vec2 wind_dir = vec2(0.82, 0.57);
uniform vec3 sun_dir_world = vec3(0.35, -0.74, 0.57);
uniform float dapple_strength : hint_range(0.0, 1.0) = 0.35;
uniform float thermal_mode : hint_range(0.0, 1.0) = 0.0;
// xyz = entity world pos (player, stalking primates, blast shockwave), w = wake radius (>0 active)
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
	// UV.y = 0 at ground root, 1 at blade tip
	float h = clamp(1.0 - UV.y, 0.0, 1.0);
	v_height_t = h;
	float bend_curve = h * h;

	// 1) Traveling world-space gust wave across valley + fine tip flutter
	vec2 wdir = normalize(wind_dir);
	float gust_band = sin(dot(inst_origin.xz, wdir) * 0.17 - TIME * 2.15 + sin(inst_origin.x * 0.08 + TIME * 0.6) * 1.4);
	float gust_env = smoothstep(-0.35, 0.95, gust_band);
	float flutter = sin(TIME * 5.8 + v_blade_seed * 19.0 + h * 3.1) * 0.14;
	float wind_disp = (0.28 + gust_env * 0.72) * wind_strength + flutter * wind_strength;

	vec2 world_offset = wdir * wind_disp * bend_curve * 0.85;
	world_offset += vec2(-wdir.y, wdir.x) * sin(TIME * 2.7 + v_blade_seed * 12.0) * 0.10 * bend_curve;

	// 2) Active Entity Stalking Wakes & Blast Flattening (Player + Stalking Chimps!)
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
				wake_push += push_dir * falloff * shudder * 0.92;
				wake_accum = max(wake_accum, falloff);
			}
		}
	}
	v_wake_amount = clamp(wake_accum, 0.0, 1.0);
	world_offset += wake_push * bend_curve;

	// Apply displacement in world space back into local vertex space (preserves blade length so stalks bow naturally)
	vec3 world_v = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float total_horiz = length(world_offset);
	world_v.xz += world_offset;
	world_v.y -= min(total_horiz * 0.36 * bend_curve, 0.65);
	v_world_pos = world_v;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world_v, 1.0)).xyz;
}

void fragment() {
	if (thermal_mode > 0.5) {
		ALBEDO = mix(vec3(0.030, 0.052, 0.120), vec3(0.062, 0.105, 0.215), v_height_t);
		ROUGHNESS = 0.90;
		BACKLIGHT = vec3(0.0);
	} else {
		// Vertical root-AO -> emerald -> chartreuse tip + subtle per-blade warmth shift
		vec3 c_mid = mix(mid_color, vec3(0.27, 0.39, 0.15), (v_blade_seed - 0.5) * 0.45);
		vec3 col = mix(root_color, c_mid, smoothstep(0.0, 0.52, v_height_t));
		col = mix(col, tip_color, smoothstep(0.45, 1.0, v_height_t));

		// Subtle canopy dapple modulation
		float dapple = mix(1.0, 0.72 + 0.48 * smoothstep(-0.4, 0.6, sin(v_world_pos.x * 0.45 + TIME * 0.7) * cos(v_world_pos.z * 0.42 - TIME * 0.6)), dapple_strength);
		col *= dapple;

		// Slight pale flash when disturbed by a stalking wake
		col = mix(col, tip_color * 1.12, v_wake_amount * 0.16 * v_height_t);

		// View-angle sun transmission vs waxy emerald top coat
		vec3 world_view = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		// VIEW points from fragment to camera; looking into sun means -world_view aligns with -sun_dir_world -> dot(world_view, sun_dir_world) > 0
		float into_sun = pow(clamp(dot(world_view, normalize(sun_dir_world)), 0.0, 1.0), 2.4);

		ALBEDO = max(col, vec3(0.063, 0.078, 0.090));
		ROUGHNESS = clamp(mix(0.58, 0.22, weather_wetness) - v_height_t * 0.08, 0.16, 0.78);
		SPECULAR = mix(0.45, 0.78, weather_wetness);
		BACKLIGHT = tip_color * mix(0.26, 1.15, into_sun) * (0.25 + 0.75 * v_height_t);
	}
}
