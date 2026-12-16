shader_type canvas_item;

uniform float swirl_speed : hint_range(1.0, 25.0) = 11.0;
uniform float swirl_strength : hint_range(0.0, 0.08) = 0.024;
uniform float pulse_intensity : hint_range(0.0, 0.4) = 0.14;

void fragment() {
	vec2 uv = UV;
	float height_factor = clamp(1.15 - uv.y * 0.45, 0.4, 1.15);
	float wave_x = sin(uv.y * 16.0 - TIME * swirl_speed) * swirl_strength * height_factor;
	float wave_y = cos(uv.x * 12.0 - TIME * (swirl_speed * 0.7)) * (swirl_strength * 0.35);
	vec2 warped_uv = uv + vec2(wave_x, wave_y);

	vec4 tex_col = vec4(0.0);
	if (warped_uv.x >= 0.0 && warped_uv.x <= 1.0 && warped_uv.y >= 0.0 && warped_uv.y <= 1.0) {
		tex_col = texture(TEXTURE, warped_uv);
	}

	float band = 0.5 + 0.5 * sin(uv.y * 20.0 + uv.x * 8.0 - TIME * (swirl_speed * 1.25));
	vec3 frost_boost = vec3(0.75, 0.95, 1.0) * (band * pulse_intensity);
	COLOR = vec4(tex_col.rgb + frost_boost * tex_col.a, tex_col.a) * COLOR;
}
