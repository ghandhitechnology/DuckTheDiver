shader_type canvas_item;
render_mode unshaded;
// Final look: glow around bright things, warm light, cool shadows, soft dark corners.
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float glow = 0.55;
uniform float hurt = 0.0;

vec3 bright(vec2 uv, float lod) {
	vec3 c = textureLod(screen_texture, uv, lod).rgb;
	return max(c - vec3(0.62), vec3(0.0)) * 1.5;
}

void fragment() {
	vec3 c = textureLod(screen_texture, SCREEN_UV, 0.0).rgb;
	vec2 px = SCREEN_PIXEL_SIZE;
	vec3 g = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.7854;
		vec2 d = vec2(cos(a), sin(a)) * px;
		g += bright(SCREEN_UV + d * 3.0, 1.0) * 0.6 + bright(SCREEN_UV + d * 8.0, 2.0) * 0.4;
	}
	c += g / 8.0 * glow;
	float l = dot(c, vec3(0.3, 0.55, 0.15));
	c = mix(c * vec3(0.92, 1.0, 1.06), c * vec3(1.05, 1.0, 0.94), smoothstep(0.15, 0.75, l));
	c = mix(vec3(l), c, 1.1);
	c = (c - 0.5) * 1.05 + 0.505;
	vec2 v = SCREEN_UV - 0.5;
	float corner = smoothstep(0.34, 0.86, length(v * vec2(1.0, 0.92)));
	c *= 1.0 - corner * 0.5;
	c = mix(c, vec3(0.75, 0.12, 0.1), hurt * smoothstep(0.2, 0.75, length(v)));
	COLOR = vec4(c, 1.0);
}
