shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

// Stage 1A-v2 Draped Ripstop Olive Canvas Tent Shader (`rough_linen` CC0 PBR)
// - Thin taut fabric (NOT solid wooden boards!) with catenary wind ripple & player-brush cloth yield
// - Warm interior lantern BACKLIGHT glow transmitting softly through the olive weave!

uniform sampler2D canvas_albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D canvas_normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D canvas_orm_tex : filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec3 olive_tint : source_color = vec3(0.28, 0.34, 0.22);
uniform float weather_wetness : hint_range(0.0, 1.0) = 0.28;
uniform float thermal_mode : hint_range(0.0, 1.0) = 0.0;
uniform vec3 player_world_pos = vec3(0.0, -99.0, 0.0);

varying vec3 v_world_pos;

void vertex() {
	vec3 wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Pin ridge pole (local y > 2.2m) & ground stakes (local y < 0.12m); ripple loose mid-canvas!
	float slack = sin(clamp(VERTEX.y / 2.35, 0.0, 1.0) * 3.14159265);
	float wind_ripple = sin(TIME * 3.4 + wpos.x * 3.2 + wpos.z * 2.7) * 0.018 * (1.0 + weather_wetness);

	// Physical cloth yield when player brushes against tent fabric
	float d_player = distance(wpos, player_world_pos + vec3(0.0, 1.0, 0.0));
	float touch_push = (1.0 - smoothstep(0.2, 1.25, d_player)) * 0.12;
	vec3 push_dir = d_player > 0.001 ? normalize(wpos - (player_world_pos + vec3(0.0, 1.0, 0.0))) : vec3(0.0);

	wpos += NORMAL * wind_ripple * slack + push_dir * touch_push * slack;
	v_world_pos = wpos;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wpos, 1.0)).xyz;
}

void fragment() {
	if (thermal_mode > 0.5) {
		ALBEDO = vec3(0.055, 0.095, 0.205);
		ROUGHNESS = 0.88;
	} else {
		vec2 uv = UV * 3.5;
		vec3 weave = texture(canvas_albedo_tex, uv).rgb;
		vec3 orm = texture(canvas_orm_tex, uv).rgb;
		vec3 col = weave * olive_tint * 1.45 * mix(1.0, 0.68, weather_wetness);

		ALBEDO = max(col, vec3(0.055, 0.068, 0.055));
		AO = orm.r;
		ROUGHNESS = clamp(mix(orm.g, 0.34, weather_wetness), 0.28, 0.94);
		NORMAL_MAP = texture(canvas_normal_tex, uv).rgb;
		NORMAL_MAP_DEPTH = 1.15;
		// Thin canvas transmits warm interior work-lamp & sun glow!
		BACKLIGHT = olive_tint * vec3(1.35, 1.15, 0.78) * 0.55;
	}
}
