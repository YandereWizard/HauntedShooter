shader_type canvas_item;
render_mode unshaded;

// Cool moon rim on the left/top silhouette, plus a warm porch bounce on the
// mansion-facing side. Godot 4 canvas COLOR already holds texture * modulate,
// so this starts from COLOR and leaves hit-flash, status tints, and banshee
// fade intact. A short edge band plus a gentle facing wash keeps the light
// readable at gameplay size without flattening the sprite.

uniform vec4 moon_rim : source_color = vec4(0.55, 0.74, 1.0, 1.0);
uniform float moon_strength : hint_range(0.0, 1.0) = 0.58;
uniform vec4 bounce_tint : source_color = vec4(1.0, 0.54, 0.18, 1.0);
uniform float bounce_max : hint_range(0.0, 1.0) = 0.72;

instance uniform float bounce_amount : hint_range(0.0, 1.0) = 0.0;
instance uniform float mansion_side : hint_range(-1.0, 1.0) = 0.0;
instance uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
instance uniform float hit_amber : hint_range(0.0, 1.0) = 0.0;

float _band(float here, float near_a, float far_a) {
	float edge = smoothstep(0.04, 0.38, here - near_a);
	float inner = smoothstep(0.04, 0.34, here - far_a) * 0.62;
	return max(edge, inner);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec4 base = COLOR;
	if (base.a < 0.03 || tex.a < 0.10) {
		COLOR = base;
	} else {
		vec2 px = TEXTURE_PIXEL_SIZE;
		float moon_edge = max(
			_band(tex.a, texture(TEXTURE, UV + vec2(-px.x * 2.0, 0.0)).a, texture(TEXTURE, UV + vec2(-px.x * 4.5, 0.0)).a),
			_band(tex.a, texture(TEXTURE, UV + vec2(0.0, -px.y * 2.0)).a, texture(TEXTURE, UV + vec2(0.0, -px.y * 4.5)).a) * 0.88
		);
		float moon_face = pow(clamp(1.0 - UV.x, 0.0, 1.0), 2.4) * 0.20
			+ pow(clamp(1.0 - UV.y, 0.0, 1.0), 2.6) * 0.12;
		float moon = max(moon_edge, moon_face);
		float bounce_edge = 0.0;
		float bounce_face = 0.0;
		if (mansion_side > 0.15) {
			bounce_edge = _band(tex.a, texture(TEXTURE, UV + vec2(px.x * 2.0, 0.0)).a, texture(TEXTURE, UV + vec2(px.x * 4.5, 0.0)).a);
			bounce_face = pow(clamp(UV.x, 0.0, 1.0), 1.8) * 0.46;
		} else if (mansion_side < -0.15) {
			bounce_edge = _band(tex.a, texture(TEXTURE, UV + vec2(-px.x * 2.0, 0.0)).a, texture(TEXTURE, UV + vec2(-px.x * 4.5, 0.0)).a);
			bounce_face = pow(clamp(1.0 - UV.x, 0.0, 1.0), 1.8) * 0.46;
		} else {
			bounce_edge = max(
				_band(tex.a, texture(TEXTURE, UV + vec2(-px.x * 2.0, 0.0)).a, texture(TEXTURE, UV + vec2(-px.x * 4.5, 0.0)).a),
				_band(tex.a, texture(TEXTURE, UV + vec2(px.x * 2.0, 0.0)).a, texture(TEXTURE, UV + vec2(px.x * 4.5, 0.0)).a)
			) * 0.72;
			bounce_face = 0.16;
		}
		float bounce = max(bounce_edge, bounce_face);
		vec3 lit = base.rgb;
		lit += moon_rim.rgb * moon * moon_strength * base.a;
		lit += bounce_tint.rgb * bounce * bounce_amount * bounce_max * base.a;
		if (hit_flash > 0.001) {
			vec3 flash_tint = mix(vec3(1.0, 1.0, 1.0), vec3(1.0, 0.82, 0.38), hit_amber);
			lit = mix(lit, flash_tint, clamp(hit_flash, 0.0, 1.0) * 0.88);
			lit += flash_tint * hit_flash * 0.22;
		}
		COLOR = vec4(lit, base.a);
	}
}
