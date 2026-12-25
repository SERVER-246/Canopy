shader_type spatial;
render_mode cull_back, depth_draw_opaque;

// Tier 1 Crysis 3 x K-Pop Demon Hunters Primate Fur, Rim Separation, Tapetum & Thermal Shader
// - Chunky sculpted fur roughness breakup
// - Zone-tinted subtle Fresnel rim light (0.18-0.32: warm amber in sun/Sanctuary vs cool misty cyan-slate in marsh/night)
// - Light-gated tapetum eye-glint (ONLY reflects when caught inside active flashlight/flare/floodlight cone!)
// - Act III Thermal gradient (non-clipping warm core -> limb orange, vs cold mud-coated Tapanuli `thermal_mask <= 0.1`!)

uniform vec3 base_coat_color : source_color = vec3(0.16, 0.13, 0.11);
uniform vec3 rim_tint_color : source_color = vec3(0.91, 0.66, 0.34);
uniform float rim_strength : hint_range(0.0, 0.6) = 0.26;
uniform float weather_wetness : hint_range(0.0, 1.0) = 0.28;
uniform bool is_eye_surface = false;
uniform float active_cone_illumination : hint_range(0.0, 1.0) = 0.0;
uniform float thermal_mode : hint_range(0.0, 1.0) = 0.0;
uniform float thermal_mask : hint_range(0.0, 1.0) = 1.0;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.2);

	if (thermal_mode > 0.5) {
		vec3 cold_mud = vec3(0.045, 0.088, 0.195);
		vec3 mud_rim = vec3(0.10, 0.18, 0.32);
		vec3 limb_warm = vec3(0.88, 0.28, 0.05);
		vec3 core_hot = vec3(1.0, 0.84, 0.42);
		if (thermal_mask < 0.15) {
			// Tapanuli wet-mud thermal stealth: stays cold indigo-slate with faint ambient contour so shape is testable!
			vec3 stealth_col = mix(cold_mud, mud_rim, fresnel * 0.65);
			ALBEDO = stealth_col;
			EMISSION = stealth_col * 0.18;
			ROUGHNESS = 0.90;
		} else {
			float core_factor = clamp(1.0 - fresnel * 0.82, 0.0, 1.0) * thermal_mask;
			vec3 t_col = mix(limb_warm, core_hot, smoothstep(0.28, 0.92, core_factor));
			t_col = mix(cold_mud, t_col, smoothstep(0.02, 0.24, core_factor + 0.18));
			ALBEDO = t_col * 0.55;
			EMISSION = t_col * 0.46;
			ROUGHNESS = 0.82;
		}
	} else if (is_eye_surface) {
		ALBEDO = vec3(0.18, 0.11, 0.05);
		ROUGHNESS = 0.18;
		// Realistic tapetum eye-glint ONLY when illuminated by active flashlight/flare/floodlight cone!
		float facing = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
		float glint = active_cone_illumination * mix(0.45, 1.0, facing);
		EMISSION = vec3(0.95, 0.82, 0.26) * glint * 3.8;
	} else {
		float fur_clump = sin(v_world_pos.x * 18.0) * cos(v_world_pos.y * 22.0) * sin(v_world_pos.z * 18.0) * 0.5 + 0.5;
		vec3 col = base_coat_color * (0.86 + 0.28 * fur_clump) * mix(1.0, 0.76, weather_wetness);
		ALBEDO = max(col, vec3(0.05, 0.05, 0.055));
		ROUGHNESS = clamp(mix(0.82, 0.34, weather_wetness) + (fur_clump - 0.5) * 0.12, 0.24, 0.94);
		SPECULAR = mix(0.35, 0.72, weather_wetness);
		EMISSION = rim_tint_color * fresnel * rim_strength;
	}
}
