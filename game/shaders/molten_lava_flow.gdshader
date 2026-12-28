shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

// Pelagus 2.0 Sector 5 Active Stratovolcano Molten Magma Channels & Breached Crater Pool Shader
// - Advected 1,150°C incandescent magma rivers (#FF4800 -> #FFAE22 -> #FFF280)
// - Dark rafting, cooling, cracked vesicular obsidian crust plates (#121012)
// - High-dynamic-range EMISSION feeding Forward+ SDFGI & glow without blowing out exposure!

uniform vec2 flow_dir = vec2(0.15, 0.85);
uniform float flow_speed = 0.22;
uniform float crust_coverage : hint_range(0.0, 0.95) = 0.56;
uniform float emission_power : hint_range(0.5, 4.0) = 1.65;
uniform float thermal_mode : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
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

float ridged_fbm(vec2 p) {
	float sum = 0.0;
	float amp = 0.55;
	for (int i = 0; i < 4; i++) {
		float n = 1.0 - abs(noise2(p) * 2.0 - 1.0);
		sum += (n * n) * amp;
		p = p * 2.12 + vec2(17.4, 9.2);
		amp *= 0.5;
	}
	return sum;
}

void vertex() {
	vec3 wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Slow viscous magma heave
	float swell = sin(TIME * 1.15 + wpos.x * 0.45 + wpos.z * 0.38) * 0.08;
	wpos.y += swell;
	v_world_pos = wpos;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wpos, 1.0)).xyz;
}

void fragment() {
	vec2 adv_a = v_world_pos.xz * 0.24 - normalize(flow_dir + vec2(0.001)) * (TIME * flow_speed);
	vec2 adv_b = v_world_pos.xz * 0.48 - normalize(flow_dir + vec2(0.18, -0.12)) * (TIME * flow_speed * 1.35);

	float magma_veins = ridged_fbm(adv_a + vec2(noise2(adv_b) * 0.65));
	float crust_plates = noise2(adv_a * 1.45) * 0.6 + noise2(adv_b * 2.1) * 0.4;
	float pulse = 0.90 + 0.10 * sin(TIME * 2.1 + v_world_pos.x * 0.5 - v_world_pos.z * 0.4);

	if (thermal_mode > 0.5) {
		// Extreme white-hot thermal signature in Act III Thermal Optics!
		ALBEDO = vec3(1.0, 0.95, 0.78);
		EMISSION = vec3(1.0, 0.85, 0.45) * 2.4;
		ROUGHNESS = 0.4;
	} else {
		float hot_mask = smoothstep(crust_coverage - 0.18, crust_coverage + 0.24, magma_veins * 0.72 + (1.0 - crust_plates) * 0.48);
		vec3 obsidian_crust = vec3(0.075, 0.068, 0.072) * (0.75 + 0.5 * crust_plates);
		vec3 magma_crimson = vec3(0.68, 0.08, 0.01);
		vec3 magma_orange = vec3(0.96, 0.32, 0.02);
		vec3 magma_yellow = vec3(1.0, 0.68, 0.14);

		vec3 molten_col = mix(magma_crimson, magma_orange, smoothstep(0.15, 0.62, hot_mask));
		molten_col = mix(molten_col, magma_yellow, smoothstep(0.72, 0.98, hot_mask));

		ALBEDO = mix(obsidian_crust, molten_col * 0.38, hot_mask);
		// Hard HDR cap keeps lava glowing rich molten amber-orange without ACES white blowout (S5-06!)
		EMISSION = clamp(molten_col * (hot_mask * hot_mask) * emission_power * pulse, vec3(0.0), vec3(1.75, 0.95, 0.32));
		ROUGHNESS = mix(0.84, 0.28, hot_mask);
		METALLIC = 0.05;
		NORMAL = normalize(NORMAL + vec3(crust_plates - 0.5, 0.0, magma_veins - 0.5) * (1.0 - hot_mask) * 0.75);
	}
}
