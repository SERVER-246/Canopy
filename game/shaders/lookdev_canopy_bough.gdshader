shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

// Tier 1 Overhead +40m Canopy Crown & Hanging Vine Shader (Polished Crysis 3 Rich Emerald Depth)
// - Deep emerald-charcoal interior occlusion + chunky procedural foliage cluster relief (no pastel spheres!)
// - Sun-angle BACKLIGHT translucency + wet silver-moon / rain specular glints
// - Branch-landing crown shudder impulse (`shudder_origin`, `shudder_amp`) when arboreal apes land!

uniform vec3 leaf_dark : source_color = vec3(0.038, 0.088, 0.045);
uniform vec3 leaf_lit : source_color = vec3(0.145, 0.285, 0.105);
uniform vec3 leaf_trans : source_color = vec3(0.46, 0.68, 0.22);
uniform float weather_wetness : hint_range(0.0, 1.0) = 0.28;
uniform vec3 sun_dir_world = vec3(0.35, -0.74, 0.57);
uniform vec3 shudder_origin = vec3(0.0, 16.0, -8.0);
uniform float shudder_amp : hint_range(0.0, 1.0) = 0.0;
uniform float thermal_mode : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash31(i);
	float n100 = hash31(i + vec3(1, 0, 0));
	float n010 = hash31(i + vec3(0, 1, 0));
	float n110 = hash31(i + vec3(1, 1, 0));
	float n001 = hash31(i + vec3(0, 0, 1));
	float n101 = hash31(i + vec3(1, 0, 1));
	float n011 = hash31(i + vec3(0, 1, 1));
	float n111 = hash31(i + vec3(1, 1, 1));
	return mix(
		mix(mix(n000, n100, f.x), mix(n010, n110, f.x), f.y),
		mix(mix(n001, n101, f.x), mix(n011, n111, f.x), f.y),
		f.z
	);
}

void vertex() {
	vec3 wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);

	// Chunky sculpted leaf-clump silhouette displacement (breaks up smooth sphere edges!)
	float clump_disp = (noise3(wpos * 1.45) - 0.48) * 0.55 + (noise3(wpos * 3.6) - 0.5) * 0.22;
	wpos += wnrm * clump_disp;

	// Gentle overhead canopy wind sway
	wpos.x += sin(TIME * 1.35 + wpos.x * 0.22 + wpos.z * 0.19) * 0.16;
	wpos.z += cos(TIME * 1.12 + wpos.x * 0.17) * 0.12;

	// Localized branch-landing crown shudder when Gibbon/Orangutan lands or launches
	float dist_shudder = distance(wpos, shudder_origin);
	if (shudder_amp > 0.01 && dist_shudder < 5.5) {
		float falloff = 1.0 - smoothstep(0.5, 5.5, dist_shudder);
		wpos += vec3(
			sin(TIME * 34.0 + wpos.y * 4.0),
			-abs(cos(TIME * 28.0)) * 0.7,
			cos(TIME * 31.0 + wpos.x * 4.0)
		) * shudder_amp * falloff * 0.28;
	}

	v_world_pos = wpos;
	v_world_normal = wnrm;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wpos, 1.0)).xyz;
}

void fragment() {
	if (thermal_mode > 0.5) {
		ALBEDO = vec3(0.022, 0.042, 0.105);
		ROUGHNESS = 0.92;
		BACKLIGHT = vec3(0.0);
	} else {
		float sun_face = clamp(dot(v_world_normal, -normalize(sun_dir_world)) * 0.5 + 0.5, 0.0, 1.0);
		float n_cluster = noise3(v_world_pos * 2.4) * 0.65 + noise3(v_world_pos * 6.5) * 0.35;
		// Deep interior shadow pockets under leaf clumps + rich sunlit outer clusters
		float lit_t = clamp(sun_face * 0.68 + (n_cluster - 0.35) * 0.72, 0.0, 1.0);
		vec3 col = mix(leaf_dark, leaf_lit, smoothstep(0.18, 0.88, lit_t));

		vec3 world_view = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		float into_sun = pow(clamp(dot(world_view, normalize(sun_dir_world)), 0.0, 1.0), 2.4);

		ALBEDO = max(col, vec3(0.032, 0.052, 0.040));
		ROUGHNESS = clamp(mix(0.72, 0.22, weather_wetness) + (0.5 - n_cluster) * 0.18, 0.18, 0.88);
		SPECULAR = mix(0.38, 0.80, weather_wetness);
		NORMAL = normalize(NORMAL + vec3(n_cluster - 0.5, 0.0, noise3(v_world_pos * 5.1) - 0.5) * 0.45);
		BACKLIGHT = leaf_trans * mix(0.16, 0.85, into_sun) * smoothstep(0.3, 0.9, n_cluster);
	}
}
