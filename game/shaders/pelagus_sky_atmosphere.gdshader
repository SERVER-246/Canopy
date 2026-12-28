shader_type sky;

// Pelagus 2.0 — Physical Rayleigh/Mie Atmospheric Scattering & Domain-Warped Silky Tropical Cloud Dome
// Zero integer-lattice hash discontinuities (pure smooth rotated multi-octave trigonometric FBM -> zero triangles/facets!).

uniform vec3 sky_top_color : source_color = vec3(0.09, 0.34, 0.68);
uniform vec3 sky_horizon_color : source_color = vec3(0.46, 0.68, 0.78);
uniform vec3 ground_horizon_color : source_color = vec3(0.32, 0.52, 0.62);
uniform vec3 ground_bottom_color : source_color = vec3(0.025, 0.095, 0.175);
uniform vec3 sun_scatter_color : source_color = vec3(1.0, 0.86, 0.62);
uniform vec3 sun_dir = vec3(0.36, 0.48, 0.80);
uniform float day_factor : hint_range(0.0, 1.0) = 1.0;
uniform float twilight_factor : hint_range(0.0, 1.0) = 0.0;
uniform float storm_factor : hint_range(0.0, 1.0) = 0.0;
uniform float cloud_coverage : hint_range(0.0, 1.0) = 0.46;
uniform float energy_multiplier : hint_range(0.05, 2.5) = 1.05;

float wave_octave(vec2 p) {
	return sin(p.x) * cos(p.y);
}

float smooth_clouds(vec2 p) {
	float v = 0.0;
	float a = 0.50;
	float norm = 0.0;
	mat2 r = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	for (int i = 0; i < 5; i++) {
		vec2 warp = vec2(sin(p.y * 0.73 + 1.4), cos(p.x * 0.69 - 0.9)) * 0.55;
		v += a * (0.5 + 0.5 * wave_octave(p + warp));
		norm += a;
		p = r * p * 1.94 + vec2(2.3, 1.7);
		a *= 0.52;
	}
	return v / max(norm, 0.001);
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	vec3 sdir = normalize(sun_dir);
	float elev = max(0.0, dir.y);

	// Rayleigh vertical sky gradient
	vec3 sky_col = mix(sky_horizon_color, sky_top_color, pow(elev, 0.48));

	// Mie forward solar aureole & crisp soft sun disc
	float sun_dot = max(0.0, dot(dir, sdir));
	float mie_glow = pow(sun_dot, 8.0) * 0.28 + pow(sun_dot, 56.0) * 0.48;
	float sun_disc = smoothstep(0.9982, 0.9995, sun_dot) * 2.8;
	float sun_vis = (1.0 - storm_factor * 0.72) * smoothstep(0.02, 0.25, day_factor + twilight_factor * 0.65);
	sky_col += sun_scatter_color * (mie_glow + sun_disc) * sun_vis * smoothstep(-0.06, 0.12, dir.y);

	// Smooth drifting tropical cumulus & storm clouds projected onto hemisphere dome
	if (dir.y > 0.01) {
		float proj_d = 1.0 / (dir.y + 0.24);
		vec2 c_uv = dir.xz * proj_d * 2.15 + vec2(TIME * 0.016, -TIME * 0.011);
		float n_main = smooth_clouds(c_uv);
		float n_hi = smooth_clouds(c_uv * 2.05 + vec2(3.7, -2.1));
		float thresh = mix(0.62, 0.34, clamp(cloud_coverage + storm_factor * 0.34, 0.0, 1.0));
		float density = smoothstep(thresh, thresh + 0.22, n_main * 0.72 + n_hi * 0.34);
		density *= smoothstep(0.01, 0.18, dir.y);

		// Fake vertical thickness sun-side lighting
		float lit_sample = smooth_clouds(c_uv + sdir.xz * 0.35);
		float self_lit = clamp(0.60 + (n_main - lit_sample) * 2.4 + pow(sun_dot, 3.0) * 0.40, 0.22, 1.15);

		vec3 c_lit = mix(vec3(0.95, 0.96, 0.98), sun_scatter_color * 1.08, twilight_factor * 0.72 + pow(sun_dot, 4.0) * 0.24);
		vec3 c_shd = mix(vec3(0.38, 0.48, 0.58), vec3(0.19, 0.22, 0.26), storm_factor);
		vec3 c_day = mix(c_shd, c_lit, clamp(self_lit, 0.0, 1.0));
		vec3 c_night = vec3(0.045, 0.055, 0.095);
		vec3 cloud_col = mix(c_night, c_day, smoothstep(0.0, 0.85, day_factor + twilight_factor * 0.55));
		sky_col = mix(sky_col, cloud_col, density * mix(0.78, 0.94, storm_factor));
	}

	// Ground hemisphere matches outer ocean horizon seamlessly
	if (dir.y < 0.0) {
		float g_t = pow(clamp(-dir.y, 0.0, 1.0), 0.55);
		sky_col = mix(sky_horizon_color * 0.94, ground_bottom_color, g_t);
	}

	COLOR = sky_col * energy_multiplier;
}
