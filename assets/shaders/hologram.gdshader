// Glowing see-through hologram: used for echoes and the exit beam.
// Unshaded + additive, so it is cheap on phones and needs no lights.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;

uniform vec4 tint : source_color = vec4(0.25, 0.55, 1.0, 1.0);
uniform float strength = 1.0;
// Materialise effect: 0 = nothing shown, 1 = fully built. Builds upward from base_y (world height of the feet).
uniform float reveal = 1.0;
uniform float base_y = 0.0;
// Temporal glitch: now and then a thin slice of the body slips sideways for a few frames.
uniform float glitch = 0.0;

varying float world_y;

float hash(float n) {
	return fract(sin(n) * 43758.5453);
}

void vertex() {
	world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	if (glitch > 0.0) {
		float slice = floor(world_y * 7.0);
		float moment = floor(TIME * 10.0);
		float hit = step(0.94, hash(slice * 13.1 + moment * 7.7));
		VERTEX.x += (hash(slice + moment) - 0.5) * 0.12 * hit * glitch;
	}
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float scan = 0.72 + 0.28 * sin(world_y * 60.0 - TIME * 8.0);  // world-space lines drifting up
	float flicker = 0.92 + 0.08 * sin(TIME * 23.0 + world_y * 3.0);
	vec3 color = tint.rgb * (0.18 + 1.4 * rim) * scan * flicker * strength;
	if (reveal < 1.0) {
		float edge = reveal * 2.2 - (world_y - base_y);  // metres below the build line
		if (edge < 0.0) {
			discard;
		}
		color += vec3(0.6, 0.85, 1.0) * (1.0 - smoothstep(0.0, 0.12, edge)) * 2.5;
	}
	ALBEDO = color;
}
