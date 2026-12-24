shader_type canvas_item;
render_mode unshaded, blend_add;

uniform float sweep : hint_range(-0.5, 1.8) = -0.5;

void fragment() {
	vec4 mark = texture(TEXTURE, UV);
	float axis = UV.x + UV.y * 0.30;
	float band = 1.0 - smoothstep(0.015, 0.10, abs(axis - sweep));
	float edge = 1.0 - smoothstep(0.0, 0.16, abs(axis - sweep));
	float alpha = mark.a * band * 0.72;
	COLOR = vec4(vec3(0.65, 0.90, 1.0) * (0.35 + edge), alpha);
}
