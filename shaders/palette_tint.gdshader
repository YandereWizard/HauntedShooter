shader_type canvas_item;

// Recolors a defender sheet toward a comic palette while keeping ink outlines
// and transparent pixels. IK rigs keep their own transforms; this only tints.

uniform vec3 tint : source_color = vec3(0.85, 0.25, 0.28);
uniform float hue_shift : hint_range(-0.5, 0.5) = 0.0;
uniform float sat_boost : hint_range(0.5, 1.6) = 1.1;
uniform float amount : hint_range(0.0, 1.0) = 0.72;

vec3 rgb_to_hsv(vec3 c) {
	vec4 k = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, k.wz), vec4(c.gb, k.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv_to_rgb(vec3 c) {
	vec4 k = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + k.xyz) * 6.0 - k.www);
	return c.z * mix(k.xxx, clamp(p - k.xxx, 0.0, 1.0), c.y);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float luma = dot(tex.rgb, vec3(0.30, 0.55, 0.15));
	float ink = 1.0 - smoothstep(0.05, 0.16, luma);
	vec3 hsv = rgb_to_hsv(tex.rgb);
	hsv.x = fract(hsv.x + hue_shift);
	hsv.y = clamp(hsv.y * sat_boost, 0.0, 1.0);
	vec3 shifted = hsv_to_rgb(hsv);
	vec3 dyed = mix(shifted, shifted * tint * 1.35, 0.45);
	vec3 rgb = mix(tex.rgb, dyed, amount * (1.0 - ink));
	COLOR = vec4(rgb, tex.a);
}
