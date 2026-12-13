shader_type canvas_item;
// The "pixel" part of pixel 3D. The game already renders at 480x270;
// this pass cuts the colours down to a few steps and dithers between them,
// like old pixel art, then darkens the corners a little.

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float levels = 9.0;         // colour steps per channel (fewer = more retro)
uniform float dither = 0.55;        // 0 = hard bands, 1 = lots of checker pattern
uniform float saturation = 1.15;
uniform float vignette = 0.35;

float bayer4(ivec2 p) {
	int i = (p.y % 4) * 4 + (p.x % 4);
	float m[16] = float[16](0., 8., 2., 10., 12., 4., 14., 6., 3., 11., 1., 9., 15., 7., 13., 5.);
	return m[i] / 16.0 - 0.5;
}

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, saturation);
	c += bayer4(ivec2(FRAGCOORD.xy)) * dither / levels;
	c = floor(c * levels + 0.5) / levels;
	vec2 uv = SCREEN_UV - 0.5;
	c *= 1.0 - dot(uv, uv) * vignette;
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
