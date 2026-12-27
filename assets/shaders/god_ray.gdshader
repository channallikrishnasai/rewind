// A soft shaft of light: an open cone, brightest at the top and faded at its silhouette.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 tint : source_color = vec3(0.45, 0.7, 1.0);
uniform float strength = 0.4;

varying float phase;

void vertex() {
	phase = MODEL_MATRIX[3].x + MODEL_MATRIX[3].z;
}

void fragment() {
	float facing = abs(dot(NORMAL, VIEW));
	float down = 1.0 - clamp(UV.y * 2.0, 0.0, 1.0);  // the side of a CylinderMesh uses V 0 to 0.5
	float drift = 0.85 + 0.15 * sin(TIME * 0.5 + phase + UV.x * 25.0);
	ALBEDO = tint * facing * facing * (0.15 + 0.85 * down) * drift * strength;
}
