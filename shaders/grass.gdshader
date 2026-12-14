shader_type spatial;
// Grass tufts: dark at the root, light at the tip, bending in the wind.
render_mode cull_disabled;

uniform vec3 root_color : source_color = vec3(0.18, 0.36, 0.12);
uniform vec3 tip_color : source_color = vec3(0.55, 0.78, 0.32);
uniform float sway = 0.12;
// where the tanod is (set every frame by the game), so grass can bend out of his way
global uniform vec3 player_pos;

varying float tip;
varying vec3 tint;

void vertex() {
	tip = clamp(VERTEX.y / 0.4, 0.0, 1.0);
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * 1.6 + wp.x * 0.3 + wp.z * 0.22;
	float bend = (sin(t) * 0.7 + sin(t * 2.3 + wp.x) * 0.3) * sway * tip * tip;
	VERTEX.x += bend;
	VERTEX.z += bend * 0.4;
	vec2 away = wp.xz - player_pos.xz;
	float near = (1.0 - smoothstep(0.3, 1.3, length(away))) * tip;
	if (near > 0.0) {
		vec3 push = vec3(normalize(away + vec2(0.001)).x, -0.6, normalize(away + vec2(0.001)).y) * near * 0.3;
		VERTEX += (inverse(MODEL_MATRIX) * vec4(push, 0.0)).xyz;
	}
	NORMAL = (inverse(MODEL_MATRIX) * vec4(0.0, 1.0, 0.0, 0.0)).xyz;   // lit like the ground under it
	tint = INSTANCE_CUSTOM.rgb;
}

void fragment() {
	ALBEDO = mix(root_color, tip_color, tip) * tint;
	ROUGHNESS = 0.9;
	BACKLIGHT = tip_color * 0.25;
}
