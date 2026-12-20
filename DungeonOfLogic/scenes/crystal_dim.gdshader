shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float dim_strength : hint_range(0.0, 1.0) = 0.96;
uniform float brightness : hint_range(0.0, 1.0) = 0.42;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float d = length(p);
	float mask = 1.0 - smoothstep(0.68, 1.0, d);
	vec4 bg = texture(screen_texture, SCREEN_UV);
	float gray = dot(bg.rgb, vec3(0.299, 0.587, 0.114));
	vec3 dimmed = mix(bg.rgb, vec3(gray) * brightness, dim_strength);
	COLOR = vec4(dimmed, mask);
}
