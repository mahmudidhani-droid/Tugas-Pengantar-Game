shader_type canvas_item;

// Matches Shop's ActionArt enum.
const int DIMMED = 1;
const int BRIGHT = 2;
const int CAPTION = 3;
uniform int action_mode = 0;

// The coin and lettering share this area in all three Shop backgrounds.
const vec2 GLYPH_TOP_LEFT = vec2(1024.0, 632.0);
const vec2 GLYPH_BOTTOM_RIGHT = vec2(1150.0, 685.0);

void fragment() {
	vec2 artwork_pixel = UV / TEXTURE_PIXEL_SIZE;
	if (action_mode == 0 || any(lessThan(artwork_pixel, GLYPH_TOP_LEFT)) || any(greaterThanEqual(artwork_pixel, GLYPH_BOTTOM_RIGHT))) {
		discard;
	}
	if (action_mode == CAPTION) {
		// Borrow the blue fill from either side of the baked caption.
		vec3 left_fill = texture(TEXTURE, vec2(1015.5 * TEXTURE_PIXEL_SIZE.x, UV.y)).rgb;
		vec3 right_fill = texture(TEXTURE, vec2(1158.5 * TEXTURE_PIXEL_SIZE.x, UV.y)).rgb;
		float across = smoothstep(GLYPH_TOP_LEFT.x, GLYPH_BOTTOM_RIGHT.x, artwork_pixel.x);
		vec2 edge = min(artwork_pixel - GLYPH_TOP_LEFT, GLYPH_BOTTOM_RIGHT - artwork_pixel);
		float feather = smoothstep(0.0, 3.0, min(edge.x, edge.y));
		COLOR = vec4(mix(left_fill, right_fill, across), feather);
	} else {
		vec3 glyph = COLOR.rgb;
		float coverage = smoothstep(0.29, 0.59, glyph.r);
		float luminance = dot(glyph, vec3(0.299, 0.587, 0.114));
		vec3 gold = mix(vec3(0.87, 0.54, 0.12), vec3(1.0, 0.95, 0.66), smoothstep(0.25, 0.96, luminance));
		vec3 dimmed = vec3(luminance * 0.36);
		COLOR = vec4(action_mode == BRIGHT ? gold : dimmed, coverage);
	}
}
