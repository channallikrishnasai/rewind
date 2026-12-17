// Full-screen "tape rewind" distortion, shown for half a second after each rewind.
// Wavy horizontal tearing + colour split + blue wash. Hidden (costs nothing) the rest of the time.
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform float amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	float tear = sin(uv.y * 38.0 + TIME * 55.0) * sin(uv.y * 7.0 - TIME * 20.0);
	uv.x += tear * 0.018 * amount;
	float split = 0.012 * amount;
	vec3 c = vec3(texture(screen, uv + vec2(split, 0.0)).r, texture(screen, uv).g, texture(screen, uv - vec2(split, 0.0)).b);
	float luma = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(0.25, 0.55, 1.0) * (0.25 + luma * 1.5), 0.55 * amount);
	c += vec3(0.1, 0.35, 0.9) * amount * 0.25 * step(0.5, fract(uv.y * 180.0 - TIME * 40.0));
	COLOR = vec4(c, 1.0);
}
