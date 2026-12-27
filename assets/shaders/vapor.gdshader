// Ray-marched vapour lying in the lower level: from the surface plane the view ray is followed
// down through a 4 m slab of drifting noise.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
const int STEPS = 8;
const float SLAB = 4.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 ray = normalize(world_pos - CAMERA_POSITION_WORLD);
	float stride = SLAB / float(STEPS) / max(abs(ray.y), 0.25);
	float density = 0.0;
	for (int i = 0; i < STEPS; i++) {
		vec3 p = world_pos + ray * stride * (float(i) + 0.5);
		float n = textureLod(noise, p.xz * 0.035 + vec2(TIME * 0.006, p.y * 0.05), 0.0).r
				* textureLod(noise, p.zx * 0.09 - vec2(TIME * 0.011, p.y * 0.08), 0.0).r;
		density += max(n - 0.2, 0.0) * stride;
	}
	ALBEDO = vec3(0.04, 0.1, 0.26);
	ALPHA = clamp(1.0 - exp(-density * 0.9), 0.0, 0.5);
}
