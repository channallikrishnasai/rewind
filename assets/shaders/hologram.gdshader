// Glowing see-through hologram: used for echoes and the exit beam.
// Unshaded + additive, so it is cheap on phones and needs no lights.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;

uniform vec4 tint : source_color = vec4(0.25, 0.55, 1.0, 1.0);
uniform float strength = 1.0;
// Materialise effect: 0 = nothing shown, 1 = fully built. Builds upward from base_y (world height of the feet).
uniform float reveal = 1.0;
uniform float base_y = 0.0;

varying float world_y;

void vertex() {
	world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float scan = 0.75 + 0.25 * sin(FRAGCOORD.y * 0.7 + TIME * 6.0);
	vec3 color = tint.rgb * (0.2 + 1.3 * rim) * scan * strength;
	if (reveal < 1.0) {
		float edge = reveal * 2.2 - (world_y - base_y);  // metres below the build line
		if (edge < 0.0) {
			discard;
		}
		color += vec3(0.6, 0.85, 1.0) * (1.0 - smoothstep(0.0, 0.12, edge)) * 2.5;
	}
	ALBEDO = color;
}
