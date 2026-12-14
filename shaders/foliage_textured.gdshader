shader_type spatial;
// Leaves from the Quaternius models: the leaf picture with cut-out edges,
// swaying more toward the top of the tree.
render_mode cull_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float alpha_cut = 0.45;
uniform float sway = 0.06;
// some leaf pictures are autumn red: recolour them by brightness into this green
uniform bool recolor = false;
uniform vec3 recolor_to : source_color = vec3(0.32, 0.55, 0.18);

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * 1.3 + wp.x * 0.3 + wp.z * 0.2;
	float up = max(VERTEX.y, 0.0);
	VERTEX += vec3(sin(t), 0.0, cos(t * 0.8)) * sway * up * 0.12;
	VERTEX.x += sin(TIME * 3.3 + wp.y * 3.0 + wp.x) * sway * 0.15;   // small flutter
}

void fragment() {
	vec4 c = texture(albedo_tex, UV) * tint;
	if (recolor) {
		float l = max(c.r, max(c.g, c.b));
		c.rgb = recolor_to * (0.35 + l * 0.9);
	}
	ALBEDO = c.rgb;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	ROUGHNESS = 0.8;
	BACKLIGHT = c.rgb * 0.3;
}
