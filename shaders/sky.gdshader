shader_type sky;
// A soft painted sky. At night: deep blue, stars and a glowing moon. By day: bright blue fading to haze.

uniform float night : hint_range(0.0, 1.0) = 1.0;
// 1.0 halfway between day and night: the sunset / sunrise glow
uniform float dusk : hint_range(0.0, 1.0) = 0.0;
uniform vec3 moon_dir = vec3(-0.45, 0.55, -0.7);
uniform vec3 sun_dir = vec3(0.5, 0.65, -0.55);

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 45.164))) * 43758.5453);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float up = clamp(d.y, 0.0, 1.0);
	vec3 night_col = mix(vec3(0.07, 0.10, 0.22), vec3(0.015, 0.02, 0.07), pow(up, 0.45));
	vec3 day_col = mix(vec3(0.78, 0.88, 0.95), vec3(0.28, 0.56, 0.90), pow(up, 0.6));
	vec3 col = mix(day_col, night_col, night);
	// sunset: orange low in the sky, purple above
	vec3 dusk_col = mix(vec3(1.0, 0.55, 0.28), vec3(0.45, 0.3, 0.55), smoothstep(0.0, 0.45, up));
	col = mix(col, dusk_col, dusk * (1.0 - smoothstep(0.3, 0.9, up)) * 0.9);

	if (!AT_CUBEMAP_PASS) {
		// stars: tiny twinkling points, only high in the sky
		vec3 cell = floor(d * 220.0);
		float h = hash(cell);
		float star = step(0.9975, h) * smoothstep(0.05, 0.35, up);
		star *= 0.6 + 0.4 * sin(TIME * (1.0 + h * 3.0) + h * 40.0);
		col += vec3(0.9, 0.92, 1.0) * star * night * 1.5;
	}
	// moon disc and halo
	float m = dot(d, normalize(moon_dir));
	col += vec3(0.95, 0.95, 1.0) * smoothstep(0.9990, 0.9994, m) * night * 3.0;
	col += vec3(0.35, 0.42, 0.7) * pow(max(m, 0.0), 60.0) * night * 0.6;
	// sun glow by day
	float s = dot(d, normalize(sun_dir));
	col += vec3(1.0, 0.95, 0.8) * (smoothstep(0.9985, 0.999, s) * 4.0 + pow(max(s, 0.0), 30.0) * 0.4) * (1.0 - night);
	COLOR = col;
}
