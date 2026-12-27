// Facility floor: dark metal tiles (2 m) with a faint glowing 1 m grid to judge distances.
shader_type spatial;

uniform vec3 base_color : source_color = vec3(0.07, 0.1, 0.2);
uniform vec3 line_color : source_color = vec3(0.1, 0.85, 0.95);
uniform float line_strength = 0.35;

#ifdef RICH
uniform sampler2D detail : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D detail_normal : repeat_enable, filter_linear_mipmap_anisotropic;
#endif

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float up = smoothstep(0.7, 0.9, world_normal.y);  // grid on walkable tops only
	vec2 g = abs(fract(world_pos.xz) - 0.5);
	float line = smoothstep(0.47, 0.5, max(g.x, g.y)) * up;
	vec2 tile = floor(world_pos.xz * 0.5);
	float h = fract(sin(dot(tile, vec2(12.9898, 78.233))) * 43758.5453);
	vec2 t = abs(fract(world_pos.xz * 0.5) - 0.5);
	float bevel = smoothstep(0.44, 0.49, max(t.x, t.y)) * up;  // darker tile edges
	vec3 sides = base_color * 1.3;  // ledge sides read as walls
	ALBEDO = mix(sides, base_color * (0.8 + 0.4 * h) * (1.0 - 0.5 * bevel), up);
	METALLIC = 0.45;
	ROUGHNESS = mix(0.55, 0.3 + 0.25 * h, up);
#ifdef RICH
	// Polished tiles with worn, duller patches: they mirror the room's lights.
	float wear = texture(detail, world_pos.xz * 0.5).r;
	vec2 bump = (texture(detail_normal, world_pos.xz * 0.6).xy - 0.5) * 0.08 * up;
	NORMAL = normalize((VIEW_MATRIX * vec4(world_normal + vec3(bump.x, 0.0, bump.y), 0.0)).xyz);
	ALBEDO *= 1.2 + 0.15 * wear;
	METALLIC = mix(0.45, 0.5, up);
	ROUGHNESS = mix(ROUGHNESS, clamp(0.08 + 0.12 * h + smoothstep(0.35, 0.75, wear) * 0.25 + 0.3 * bevel, 0.05, 1.0), up);
#endif
	EMISSION = line_color * line * line_strength;
}
