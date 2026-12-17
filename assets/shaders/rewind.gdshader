// Full-screen temporal distortion after each rewind: the picture swirls slightly around the
// centre, tears in horizontal bands, splits colour and washes violet -> electric blue as it
// settles. Short (0.6 s) and fading; hidden (costs nothing) the rest of the time.
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform float amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 centred = uv - 0.5;
	float r = length(centred);
	float swirl = amount * amount * 0.35 * (1.0 - smoothstep(0.0, 0.8, r));
	float s = sin(swirl);
	float c = cos(swirl);
	uv = 0.5 + vec2(c * centred.x - s * centred.y, s * centred.x + c * centred.y);
	float tear = sin(uv.y * 38.0 + TIME * 55.0) * sin(uv.y * 7.0 - TIME * 20.0);
	uv.x += tear * 0.014 * amount;
	float split = 0.01 * amount;
	vec3 col = vec3(texture(screen, uv + vec2(split, 0.0)).r, texture(screen, uv).g, texture(screen, uv - vec2(split, 0.0)).b);
	float luma = dot(col, vec3(0.3, 0.59, 0.11));
	vec3 wash = mix(vec3(0.25, 0.55, 1.0), vec3(0.62, 0.32, 1.0), amount);  // violet at the start
	col = mix(col, wash * (0.25 + luma * 1.5), 0.5 * amount);
	col += wash * amount * 0.18 * step(0.5, fract(uv.y * 180.0 - TIME * 40.0));
	col *= 1.0 - amount * 0.35 * smoothstep(0.3, 0.75, r);  // vignette pulls focus in
	COLOR = vec4(col, 1.0);
}
