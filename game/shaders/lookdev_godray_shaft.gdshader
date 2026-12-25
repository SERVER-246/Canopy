shader_type spatial;
render_mode blend_add, depth_draw_never, cull_back, unshaded;

// Soft Fresnel-faded Volumetric God-Ray Shaft Shader (zero hard geometric cylinder edges!)
uniform vec4 ray_color : source_color = vec4(0.98, 0.82, 0.48, 0.085);

varying float v_vfade;
varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// UV.y goes 0 at top -> 1 at bottom of CylinderMesh
	v_vfade = sin(clamp(UV.y, 0.0, 1.0) * 3.14159265);
}

void fragment() {
	// Smooth squared view-normal falloff completely erases left/right cylinder silhouette edges!
	float edge_soft = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.2);
	float dust_wisp = 0.78 + 0.22 * sin(v_world_pos.y * 0.9 - TIME * 0.55 + v_world_pos.x * 0.7);
	ALBEDO = ray_color.rgb;
	ALPHA = ray_color.a * edge_soft * v_vfade * dust_wisp;
}
