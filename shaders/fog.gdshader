shader_type canvas_item;
render_mode unshaded;
uniform sampler2D noise : repeat_enable, filter_nearest;
uniform vec4 tint : source_color;
uniform float strength = 0.4;
uniform float speed = 0.01;
uniform vec2 scroll;

void fragment() {
	vec2 p = floor(UV * vec2(640.0, 360.0)) + floor(scroll);
	float n = texture(noise, p * vec2(0.0016, 0.0045) + vec2(TIME * speed, 0.0)).r;
	n = n * 0.65 + texture(noise, p * vec2(0.0034, 0.009) - vec2(TIME * speed * 0.6, 0.1)).r * 0.35;
	float low = smoothstep(130.0, 320.0, p.y);
	float a = smoothstep(0.3, 0.85, n) * low * strength;
	COLOR = vec4(tint.rgb, floor(a * 14.0) / 14.0);
}
