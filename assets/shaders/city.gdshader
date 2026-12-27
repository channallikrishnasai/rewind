// Distant facility blocks (one instanced mesh): dark metal with rows of emissive windows.
shader_type spatial;

varying vec3 world_pos;
varying vec3 world_normal;
varying flat float seed;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	seed = hash(MODEL_MATRIX[3].xz);
}

void fragment() {
	vec3 n = abs(world_normal);
	vec2 uv = (n.x > n.z ? world_pos.zy : world_pos.xy) / vec2(0.9, 0.7);
	vec2 cell = abs(fract(uv) - 0.5);
	float window = step(cell.x, 0.3) * step(cell.y, 0.16) * step(n.y, 0.5);
	float lit = step(0.88, hash(floor(uv) + seed * 57.0));
	// Fade the windows out with distance, before they get smaller than a pixel and flicker.
	float keep = 1.0 - smoothstep(35.0, 75.0, length(VERTEX));
	vec3 color = mix(vec3(0.16, 0.42, 1.0), vec3(1.0, 0.6, 0.25), step(0.82, seed));
	ALBEDO = vec3(0.03, 0.045, 0.1);
	METALLIC = 0.5;
	ROUGHNESS = 0.5;
	EMISSION = color * window * lit * keep * 0.55;
}
