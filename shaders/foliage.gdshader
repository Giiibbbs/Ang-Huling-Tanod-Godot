shader_type spatial;
// Leaves and tree crowns: gently sway in the wind, and glow a little when light comes from behind.
render_mode cull_disabled;

uniform vec4 albedo : source_color = vec4(0.25, 0.55, 0.2, 1.0);
uniform float sway = 0.06;
uniform float speed = 1.4;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * speed + wp.x * 0.35 + wp.z * 0.25;
	vec3 push = vec3(sin(t), 0.0, cos(t * 0.8)) * sway;
	push += vec3(sin(TIME * 3.1 + wp.y * 4.0 + wp.x), 0.0, 0.0) * sway * 0.25;   // small flutter
	VERTEX += (inverse(MODEL_MATRIX) * vec4(push, 0.0)).xyz;
}

void fragment() {
	// a little variation so crowns don't look like flat plastic
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float v = 0.9 + 0.2 * fract(sin(dot(floor(wp * 3.0), vec3(12.9, 78.2, 37.7))) * 4375.5);
	ALBEDO = albedo.rgb * v;
	ROUGHNESS = 0.85;
	BACKLIGHT = albedo.rgb * 0.35;
}
