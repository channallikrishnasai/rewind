// Glowing see-through hologram: used for echoes and the exit beam.
// Unshaded + additive, so it is cheap on phones and needs no lights.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;

uniform vec4 tint : source_color = vec4(0.25, 0.55, 1.0, 1.0);
uniform float strength = 1.0;

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float scan = 0.75 + 0.25 * sin(FRAGCOORD.y * 0.7 + TIME * 6.0);
	ALBEDO = tint.rgb * (0.2 + 1.3 * rim) * scan * strength;
}
