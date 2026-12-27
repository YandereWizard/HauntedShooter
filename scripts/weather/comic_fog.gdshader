shader_type canvas_item;
render_mode blend_mix, unshaded;

uniform float clock = 0.0;
uniform float intensity = 0.7;
uniform vec4 mist_tint : source_color = vec4(0.79, 0.83, 0.94, 1.0);
uniform vec4 mist_purple : source_color = vec4(0.72, 0.65, 0.88, 1.0);
uniform float yard_start = 0.52;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float band(float y, float center, float width) {
	float d = abs(y - center) / max(width, 0.001);
	float edge = 1.0 - smoothstep(0.55, 1.0, d);
	return edge * edge;
}

void fragment() {
	vec2 uv = UV;
	float yard = smoothstep(yard_start, yard_start + 0.08, uv.y);
	float fade = yard * (1.0 - smoothstep(0.96, 1.0, uv.y));
	float drift_a = uv.x + clock * 0.035;
	float drift_b = uv.x - clock * 0.022;
	float scallop_a = 0.018 * sin(drift_a * 18.0 + clock * 0.7);
	float scallop_b = 0.014 * sin(drift_b * 14.0 - clock * 0.5);
	float layer_a = band(uv.y, 0.62 + scallop_a, 0.07);
	float layer_b = band(uv.y, 0.74 + scallop_b, 0.08);
	float layer_c = band(uv.y, 0.86 + scallop_a * 0.6, 0.09);
	float n = hash21(floor(vec2(drift_a * 22.0, uv.y * 18.0)));
	float comic = step(0.42, n) * 0.18;
	float mist = (layer_a * 0.55 + layer_b * 0.72 + layer_c * 0.88 + comic * layer_b) * fade * intensity;
	vec3 col = mix(mist_tint.rgb, mist_purple.rgb, uv.y);
	COLOR = vec4(col, clamp(mist * 0.55, 0.0, 0.62));
}
