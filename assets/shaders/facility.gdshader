// Walls of the research facility: brushed-metal panels with dark seams, slight per-panel
// tint variation and a thin glowing trim line near the floor. World-space, so any box
// size tiles cleanly with no UVs or textures.
shader_type spatial;

uniform vec3 base_color : source_color = vec3(0.15, 0.2, 0.36);
uniform vec3 trim_color : source_color = vec3(0.25, 0.55, 1.0);
uniform float trim_strength = 1.6;
uniform float trim_height = 0.35;
uniform float panel_size = 1.5;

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
	vec3 n = abs(world_normal);
	bool top = n.y > 0.7;
	vec2 uv = top ? world_pos.xz : (n.x > n.z ? world_pos.zy : world_pos.xy);
	vec2 size = top ? vec2(panel_size) : vec2(panel_size, panel_size * 0.5);
	vec2 cell = fract(uv / size);
	vec2 to_seam = min(cell, 1.0 - cell) * size;  // metres to the nearest seam
	float seam = 1.0 - smoothstep(0.012, 0.03, min(to_seam.x, to_seam.y));
	vec2 id = floor(uv / size);
	float h = fract(sin(dot(id, vec2(12.9898, 78.233))) * 43758.5453);
	// Fine horizontal brushing.
	float brush = 0.96 + 0.04 * sin(uv.y * 160.0 + h * 20.0);
	ALBEDO = base_color * (0.85 + 0.3 * h) * brush * (1.0 - 0.65 * seam) * (top ? 0.7 : 1.0);
	METALLIC = 0.6;
	ROUGHNESS = 0.32 + 0.2 * h + 0.3 * seam;
#ifdef RICH
	float wear = texture(detail, uv * 0.7).r;
	vec2 bump = (texture(detail_normal, uv * 0.9).xy - 0.5) * 0.35;
	vec3 offset = top ? vec3(bump.x, 0.0, bump.y) : (n.x > n.z ? vec3(0.0, bump.y, bump.x) : vec3(bump.x, bump.y, 0.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(world_normal + offset, 0.0)).xyz);
	ALBEDO *= 1.1 + 0.2 * wear;
	METALLIC = 0.6;
	ROUGHNESS = clamp(ROUGHNESS + (wear - 0.5) * 0.5, 0.15, 1.0);
#endif
	float strip = top ? 0.0 : 1.0 - smoothstep(0.015, 0.03, abs(world_pos.y - trim_height));
	EMISSION = trim_color * strip * trim_strength;
}
