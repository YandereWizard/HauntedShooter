shader_type canvas_item;

// A disconnected defender. Greyscale, slightly cool, and half-transparent so the
// figure reads as gone instead of a darker version of the coat.
uniform float fade : hint_range(0.0, 1.0) = 0.55;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float luma = dot(tex.rgb, vec3(0.30, 0.59, 0.11));
	vec3 grey = vec3(luma * 0.78, luma * 0.80, luma * 0.84);
	COLOR = vec4(grey, tex.a * fade);
}
