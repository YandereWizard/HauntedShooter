shader_type canvas_item;

// Recolors the bright orange coat and leaves skin, hair, shirt, gun, and ink.
uniform vec3 target : source_color = vec3(0.15, 0.32, 0.75);
uniform float amount : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float r = tex.r;
	float g = tex.g;
	float b = tex.b;
	float sat = max(r, max(g, b)) - min(r, min(g, b));
	float luma = dot(tex.rgb, vec3(0.30, 0.55, 0.15));
	float orange = smoothstep(0.10, 0.26, sat);
	orange *= smoothstep(0.38, 0.58, r);
	orange *= smoothstep(0.06, 0.16, r - g);
	orange *= smoothstep(0.18, 0.36, r - b);
	orange *= 1.0 - smoothstep(0.58, 0.78, g);
	orange *= 1.0 - smoothstep(0.34, 0.52, b);
	orange *= smoothstep(0.18, 0.36, luma);
	float shade = dot(tex.rgb, vec3(0.22, 0.68, 0.10));
	vec3 dyed = target * (0.30 + shade * 1.55);
	vec3 rgb = mix(tex.rgb, dyed, clamp(orange, 0.0, 1.0) * amount);
	COLOR = vec4(rgb, tex.a);
}
