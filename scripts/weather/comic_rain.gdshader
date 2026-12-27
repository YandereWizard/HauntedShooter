shader_type canvas_item;
render_mode blend_mix, unshaded;

uniform float clock = 0.0;
uniform float intensity = 0.7;
uniform vec4 rain_tint : source_color = vec4(0.84, 0.90, 1.0, 1.0);
uniform float slant = 0.18;

float hash11(float n) {
	return fract(sin(n) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float x = uv.x + uv.y * slant;
	float columns = 28.0 + intensity * 16.0;
	float col = floor(x * columns);
	float local = fract(x * columns);
	float seed = hash11(col * 17.13);
	float speed = 0.85 + seed * 0.55;
	float y = fract(uv.y * (1.6 + seed * 0.5) + clock * speed + seed);
	float streak = smoothstep(0.0, 0.08, y) * (1.0 - smoothstep(0.18, 0.42, y));
	float width = 1.0 - smoothstep(0.08, 0.22, abs(local - 0.5));
	float dash = streak * width;
	float head = smoothstep(0.02, 0.0, abs(y - 0.06)) * width;
	float alpha = (dash * 0.42 + head * 0.7) * intensity;
	COLOR = vec4(rain_tint.rgb, clamp(alpha, 0.0, 0.72));
}
