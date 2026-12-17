// Floor with a faint glowing 1 m grid: helps judge distances and jumps.
shader_type spatial;

uniform vec3 base_color : source_color = vec3(0.07, 0.1, 0.2);
uniform vec3 line_color : source_color = vec3(0.1, 0.85, 0.95);
uniform float line_strength = 0.35;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 g = abs(fract(world_pos.xz) - 0.5);
	float line = smoothstep(0.47, 0.5, max(g.x, g.y));
	line *= smoothstep(0.7, 0.9, world_normal.y);  // grid on walkable tops only
	ALBEDO = base_color;
	EMISSION = line_color * line * line_strength;
	ROUGHNESS = 0.85;
}
