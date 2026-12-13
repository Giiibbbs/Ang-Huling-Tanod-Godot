shader_type spatial;
// The lighthouse beam you can see in the air: brightest at the lamp,
// fading out along its length and softly at its edges, so it has no hard faces.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 beam_color : source_color = vec3(1.0, 0.94, 0.75);
uniform float strength = 0.07;

void fragment() {
	float along = clamp(UV.y, 0.0, 1.0);                  // 0 at the lamp, 1 at the far end
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	float a = strength * edge * (1.0 - along) * (1.0 - along);
	ALBEDO = beam_color * a;
}
