shader_type spatial;
// Grass tufts: dark at the root, light at the tip, bending in the wind.
render_mode cull_disabled;

uniform vec3 root_color : source_color = vec3(0.18, 0.36, 0.12);
uniform vec3 tip_color : source_color = vec3(0.55, 0.78, 0.32);
uniform float sway = 0.12;

varying float tip;
varying vec3 tint;

void vertex() {
	tip = clamp(VERTEX.y / 0.4, 0.0, 1.0);
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * 1.6 + wp.x * 0.3 + wp.z * 0.22;
	float bend = (sin(t) * 0.7 + sin(t * 2.3 + wp.x) * 0.3) * sway * tip * tip;
	VERTEX.x += bend;
	VERTEX.z += bend * 0.4;
	NORMAL = (inverse(MODEL_MATRIX) * vec4(0.0, 1.0, 0.0, 0.0)).xyz;   // lit like the ground under it
	tint = INSTANCE_CUSTOM.rgb;
}

void fragment() {
	ALBEDO = mix(root_color, tip_color, tip) * tint;
	ROUGHNESS = 0.9;
	BACKLIGHT = tip_color * 0.25;
}
