shader_type spatial;
// The sea: colour comes from the mesh (deep blue, reef turquoise, white foam at the shore).
// The surface rolls with a few slow waves running in different directions,
// so the moonlight glints look natural instead of a grid.
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx, shadows_disabled;

uniform float wave_height = 1.0;

varying float foam;

// each wave: direction (xy), frequency (z), speed (w)
const vec4 WAVES[4] = vec4[4](
	vec4(0.94, 0.34, 0.9, 1.4),
	vec4(-0.28, 0.96, 1.3, 1.1),
	vec4(0.62, -0.78, 2.1, 1.9),
	vec4(-0.85, -0.52, 3.3, 2.6)
);
const float AMPS[4] = float[4](0.055, 0.045, 0.02, 0.012);

void vertex() {
	vec2 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	float h = 0.0;
	vec2 slope = vec2(0.0);
	for (int i = 0; i < 4; i++) {
		vec2 d = WAVES[i].xy;
		float f = WAVES[i].z;
		float phase = dot(d, p) * f + TIME * WAVES[i].w;
		h += sin(phase) * AMPS[i];
		slope += d * cos(phase) * AMPS[i] * f;
	}
	VERTEX.y += h * wave_height;
	NORMAL = normalize(vec3(-slope.x * wave_height, 1.0, -slope.y * wave_height));
	foam = step(0.99, COLOR.a);   // 1.0 marks foam at the shoreline
}

void fragment() {
	// foam at the shore flickers a little
	float flick = 0.85 + 0.15 * sin(TIME * 3.0 + FRAGCOORD.x * 0.3);
	vec3 base = pow(COLOR.rgb, vec3(2.2));   // mesh colours are normal (sRGB) colours
	ALBEDO = mix(base, vec3(0.8, 0.93, 0.9), foam * flick);
	ALPHA = COLOR.a >= 0.97 ? 1.0 : COLOR.a;   // deep water is solid
	ROUGHNESS = 0.24;
	SPECULAR = 0.35;
}
