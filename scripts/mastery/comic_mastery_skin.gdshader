shader_type canvas_item;

// Comic mastery palettes: tint, pulp wash, silver halftone, and cursed chrome.
// Outline is sampled from neighboring alpha so the original ink silhouette stays bold.

uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float tint_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 outline_color : source_color = vec4(0.10, 0.07, 0.05, 1.0);
uniform float outline_width : hint_range(0.0, 8.0) = 0.0;
uniform float halftone : hint_range(0.0, 1.0) = 0.0;
uniform float pulp : hint_range(0.0, 1.0) = 0.0;
uniform float chrome : hint_range(0.0, 1.0) = 0.0;
uniform float ink_boost : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE * max(outline_width, 0.0);
	float neighbor = tex.a;
	neighbor = max(neighbor, texture(TEXTURE, UV + vec2(px.x, 0.0)).a);
	neighbor = max(neighbor, texture(TEXTURE, UV - vec2(px.x, 0.0)).a);
	neighbor = max(neighbor, texture(TEXTURE, UV + vec2(0.0, px.y)).a);
	neighbor = max(neighbor, texture(TEXTURE, UV - vec2(0.0, px.y)).a);
	neighbor = max(neighbor, texture(TEXTURE, UV + px).a);
	neighbor = max(neighbor, texture(TEXTURE, UV - px).a);
	neighbor = max(neighbor, texture(TEXTURE, UV + vec2(px.x, -px.y)).a);
	neighbor = max(neighbor, texture(TEXTURE, UV + vec2(-px.x, px.y)).a);

	vec3 rgb = tex.rgb;
	float luma = dot(rgb, vec3(0.30, 0.55, 0.15));
	rgb = mix(rgb, rgb * tint.rgb, tint_amount);
	rgb = mix(rgb, rgb * vec3(1.08, 0.96, 0.72) + vec3(0.08, 0.04, 0.0), pulp);
	float dots = length(fract(UV * 42.0) - vec2(0.5));
	float screen = smoothstep(0.38, 0.16, dots);
	rgb = mix(rgb, mix(rgb, vec3(luma), 0.35) * vec3(0.86, 0.90, 0.96), halftone * screen);
	vec3 chrome_wash = vec3(0.72 + 0.28 * sin(UV.x * 28.0), 0.90, 1.05);
	rgb = mix(rgb, rgb * chrome_wash + vec3(0.10, 0.04, 0.16) * (1.0 - luma), chrome);
	rgb = mix(rgb, rgb * (0.82 + ink_boost * 0.08), ink_boost * (1.0 - luma));

	float outline = step(0.08, neighbor) * (1.0 - step(0.08, tex.a));
	vec4 inked = vec4(outline_color.rgb, outline * outline_color.a);
	vec4 painted = vec4(rgb, tex.a);
	COLOR = mix(painted, inked, outline);
}
