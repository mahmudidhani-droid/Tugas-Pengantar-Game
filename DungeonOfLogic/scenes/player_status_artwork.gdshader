shader_type canvas_item;

uniform float hp_ratio : hint_range(0.0, 1.0) = 1.0;

// Pixel coordinates refer to the original HUD sprite sheet.
const float BAR_LEFT = 185.0;
const float BAR_RIGHT = 1990.0;

bool in_stat_field(float x) {
	return (x >= 214.0 && x < 850.0)
		|| (x >= 1000.0 && x < 1420.0)
		|| (x >= 1572.0 && x < 1960.0);
}

void fragment() {
	vec2 pixel = UV / TEXTURE_PIXEL_SIZE;
	if (pixel.y >= 209.0 && pixel.y < 352.0 && pixel.x >= 166.0 && pixel.x < 2007.0) {
		vec3 art = COLOR.rgb;
		float green_ink = smoothstep(0.025, 0.16, art.g - max(art.r, art.b));
		float fill_edge = mix(BAR_LEFT, BAR_RIGHT, hp_ratio);
		if (hp_ratio <= 0.0 || (hp_ratio < 1.0 && pixel.x >= fill_edge)) {
			vec3 groove = mix(vec3(0.01, 0.018, 0.039), vec3(0.046, 0.077, 0.117), art.g);
			COLOR.rgb = mix(art, groove, green_ink);
		} else if (hp_ratio <= 0.25) {
			COLOR.rgb = mix(art, vec3(art.g, art.r * 0.55, art.b * 0.44), green_ink);
		} else if (hp_ratio <= 0.5) {
			COLOR.rgb = mix(art, vec3(art.g, art.g * 0.60 + art.r * 0.15, art.b * 0.4), green_ink);
		}
	} else if (pixel.y >= 392.0 && pixel.y < 486.0 && in_stat_field(pixel.x)) {
		// Clear the sample lettering while keeping the original separators and frame.
		vec3 top = texture(TEXTURE, vec2(UV.x, 390.5 * TEXTURE_PIXEL_SIZE.y)).rgb;
		vec3 bottom = texture(TEXTURE, vec2(UV.x, 489.5 * TEXTURE_PIXEL_SIZE.y)).rgb;
		float feather = smoothstep(0.0, 5.0, min(pixel.y - 392.0, 486.0 - pixel.y));
		vec3 background = mix(top, bottom, (pixel.y - 392.0) / 94.0);
		COLOR.rgb = mix(COLOR.rgb, background, feather);
	}
}
