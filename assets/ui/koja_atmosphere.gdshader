shader_type canvas_item;
render_mode unshaded;

uniform float strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV;
	vec2 a = (uv - vec2(0.50, 0.40)) * vec2(1.15, 0.80);
	vec2 b = (uv - vec2(0.50, 0.62)) * vec2(0.72, 1.65);
	float glow = 0.56 * exp(-dot(a, a) * 8.0) + 0.28 * exp(-dot(b, b) * 13.0);
	float haze = 1.0 - smoothstep(0.05, 0.90, abs(uv.y - (0.53 + 0.035 * sin(uv.x * 8.0))));
	float alpha = clamp((glow + haze * 0.10) * strength, 0.0, 0.40);
	COLOR = vec4(0.035, 0.20, 0.48, alpha);
}
