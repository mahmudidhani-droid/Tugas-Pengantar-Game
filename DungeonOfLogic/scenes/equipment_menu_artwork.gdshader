shader_type canvas_item;

uniform vec4 clear_regions[7];
uniform vec4 tab_regions[3];
uniform int active_tab = 0;
uniform float candidate_fill_row = 0.0;

bool inside_region(vec2 pixel, vec4 region) {
	return all(greaterThanEqual(pixel, region.xy)) && all(lessThan(pixel, region.zw));
}

void fragment() {
	vec2 pixel = UV / TEXTURE_PIXEL_SIZE;
	for (int i = 0; i < 7; i++) {
		vec4 region = clear_regions[i];
		if (inside_region(pixel, region)) {
			vec3 fill;
			if (i == 3 && candidate_fill_row > 0.0) {
				fill = texture(TEXTURE, vec2(UV.x, candidate_fill_row * TEXTURE_PIXEL_SIZE.y)).rgb;
			} else {
				vec3 left = texture(TEXTURE, vec2((region.x - 3.0) * TEXTURE_PIXEL_SIZE.x, UV.y)).rgb;
				vec3 right = texture(TEXTURE, vec2((region.z + 3.0) * TEXTURE_PIXEL_SIZE.x, UV.y)).rgb;
				fill = mix(left, right, (pixel.x - region.x) / (region.z - region.x));
			}
			vec2 distance_to_edge = min(pixel - region.xy, region.zw - pixel);
			float feather = smoothstep(0.0, 4.0, min(distance_to_edge.x, distance_to_edge.y));
			COLOR.rgb = mix(COLOR.rgb, fill, feather);
		}
	}

	if (active_tab > 0 && active_tab < 3) {
		float blue_surface = smoothstep(0.055, 0.18, COLOR.b - COLOR.r);
		if (inside_region(pixel, tab_regions[0])) {
			COLOR.rgb = mix(COLOR.rgb, COLOR.rgb * vec3(0.44, 0.36, 0.51), blue_surface);
		}
		if (inside_region(pixel, tab_regions[active_tab])) {
			vec4 region = tab_regions[active_tab];
			vec2 distance_to_edge = min(pixel - region.xy, region.zw - pixel);
			float rim = 1.0 - smoothstep(2.0, 12.0, min(distance_to_edge.x, distance_to_edge.y));
			vec3 blue = COLOR.rgb + mix(vec3(0.0, 0.17, 0.32), vec3(0.0, 0.51, 0.66), rim);
			COLOR.rgb = mix(COLOR.rgb, min(blue, vec3(1.0)), blue_surface);
		}
	}
}
