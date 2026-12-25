shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

// Soft radial-faded mist/steam wisp billboard shader (eliminates hard rectangular QuadMesh corners!)
uniform vec4 wisp_color : source_color = vec4(0.66, 0.78, 0.75, 0.075);

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0],
		INV_VIEW_MATRIX[1],
		INV_VIEW_MATRIX[2],
		MODEL_MATRIX[3]
	);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	vec2 d = (UV - vec2(0.5)) * 2.0;
	float r2 = dot(d, d);
	float soft_circle = pow(clamp(1.0 - r2, 0.0, 1.0), 2.2);
	ALBEDO = wisp_color.rgb;
	ALPHA = wisp_color.a * soft_circle;
}
