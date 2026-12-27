shader_type canvas_item;
render_mode blend_add, unshaded;

uniform float flash = 0.0;
uniform float reduced = 0.0;
uniform vec4 flash_tint : source_color = vec4(1.0, 0.95, 0.78, 1.0);

void fragment() {
	float peak = mix(0.78, 0.28, reduced);
	float amount = clamp(flash, 0.0, 1.0) * peak;
	float vignette = 1.0 - length(UV - vec2(0.5, 0.28)) * 0.55;
	COLOR = vec4(flash_tint.rgb, amount * clamp(vignette, 0.35, 1.0));
}
