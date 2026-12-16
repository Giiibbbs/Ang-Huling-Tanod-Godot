shader_type spatial;
// Glowing lava: bright orange cracks between dark crust that slowly drifts along (UV.y is "downstream").
render_mode cull_disabled, shadows_disabled;

uniform float flow_speed = 0.25;
uniform float crust_amount = 0.5;   // higher = more dark crust
uniform float brightness = 1.3;
// for the eruption's streams: UV2.x is metres down the stream; nothing shows past the front yet.
// cool: 0 = molten, 1 = cooled black rock.
uniform float front = 1000000.0;
uniform float cool = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int k = 0; k < 4; k++) {
		v += noise(p) * a;
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	if (UV2.x > front) {
		discard;
	}
	vec2 uv = UV;
	uv.y -= TIME * flow_speed;
	float n = fbm(uv * vec2(3.0, 1.6) + vec2(0.0, fbm(uv * 2.0 + TIME * 0.05)));
	float crust = smoothstep(crust_amount, crust_amount + 0.15, n);
	float heat = fbm(uv * 5.0 - TIME * 0.12);
	vec3 hot = mix(vec3(0.9, 0.1, 0.0), vec3(1.0, 0.42, 0.03), heat);
	// the edges of the stream are cooler
	float edge = smoothstep(0.0, 0.25, UV.x) * smoothstep(1.0, 0.75, UV.x);
	crust = max(crust, 1.0 - edge);
	// the newest lava at the front of a stream glows brightest
	float fresh = 1.0 + smoothstep(front - 2.5, front, UV2.x) * 0.5;
	crust = mix(crust, 1.0, smoothstep(0.0, 1.0, cool) * 0.9);
	ALBEDO = mix(hot * 0.06, vec3(0.06, 0.045, 0.04), crust);   // dark, so sunlight does not wash it pale
	EMISSION = hot * (1.0 - crust) * brightness * fresh * (1.0 - cool * 0.85);
	ROUGHNESS = mix(0.4, 0.9, crust);
	// cooled into rough black basalt
	ALBEDO = mix(ALBEDO, vec3(0.03, 0.028, 0.028) + n * 0.03, smoothstep(0.3, 0.8, cool));
	ROUGHNESS = mix(ROUGHNESS, 1.0, cool);
	SPECULAR = mix(0.5, 0.1, cool);
}
