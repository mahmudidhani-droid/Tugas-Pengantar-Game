shader_type canvas_item;
render_mode blend_add;

uniform vec4 effect_color : source_color = vec4(1.0);

void fragment() {
	float brightness = max(COLOR.r, max(COLOR.g, COLOR.b));
	float highlight = smoothstep(0.75, 1.0, brightness) * 0.35;
	COLOR.rgb = brightness * mix(effect_color.rgb, vec3(1.0), highlight);
	COLOR.a *= smoothstep(0.1, 0.45, brightness);
}
