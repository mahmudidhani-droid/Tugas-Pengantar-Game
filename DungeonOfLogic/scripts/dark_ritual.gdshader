shader_type canvas_item;

uniform float flame_speed : hint_range(1.0, 20.0) = 9.0;
uniform float wave_strength : hint_range(0.0, 0.06) = 0.018;
uniform float glow_intensity : hint_range(0.0, 0.4) = 0.16;

void fragment() {
	vec2 uv = UV;
	float height_factor = clamp(1.1 - uv.y * 0.6, 0.25, 1.1);
	float wave_x = sin(uv.y * 15.0 - TIME * flame_speed) * wave_strength * height_factor;
	float wave_y = cos(uv.x * 10.0 - TIME * (flame_speed * 0.65)) * (wave_strength * 0.35);
	vec2 warped_uv = uv + vec2(wave_x, wave_y);

	vec4 tex_col = vec4(0.0);
	if (warped_uv.x >= 0.0 && warped_uv.x <= 1.0 && warped_uv.y >= 0.0 && warped_uv.y <= 1.0) {
		tex_col = texture(TEXTURE, warped_uv);
	}

	float band = 0.5 + 0.5 * sin(uv.y * 18.0 - TIME * (flame_speed * 1.2) + uv.x * 6.0);
	vec3 purple_boost = vec3(0.72, 0.22, 1.0) * (band * glow_intensity);
	COLOR = vec4(tex_col.rgb + purple_boost * tex_col.a, tex_col.a) * COLOR;
}
