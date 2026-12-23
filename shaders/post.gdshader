shader_type canvas_item;
render_mode unshaded;
// Final look: shockwaves that bend the picture, glow around bright things, warm light, cool
// shadows, soft dark corners, storm light and impact frames.
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float glow = 0.55;
uniform float hurt = 0.0;
uniform float storm = 0.0;   // 0 is the calm evening, 1 is the second half of a boss fight.
uniform float impact = 0.0;  // 1 turns the whole picture into two flat colours.
// Shockwaves: x and y are the centre in screen pixels, z the radius, w the push in pixels.
uniform vec4 wave_a = vec4(0.0);
uniform vec4 wave_b = vec4(0.0);
uniform vec4 wave_c = vec4(0.0);
uniform vec4 wave_d = vec4(0.0);

vec3 bright(vec2 uv, float lod) {
	vec3 c = textureLod(screen_texture, uv, lod).rgb;
	return max(c - vec3(0.62), vec3(0.0)) * 1.5;
}

vec2 push(vec2 at, vec4 wave) {
	if (wave.w <= 0.0) {
		return vec2(0.0);
	}
	vec2 d = at - wave.xy;
	float l = length(d);
	float ring = 1.0 - smoothstep(0.0, 14.0 + wave.z * 0.16, abs(l - wave.z));
	return d / max(l, 1.0) * ring * wave.w * smoothstep(8.0, 60.0, wave.z);
}

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec2 at = SCREEN_UV / px;
	vec2 bend = push(at, wave_a) + push(at, wave_b) + push(at, wave_c) + push(at, wave_d);
	// Whole pixels only, so the art never blurs.
	vec2 uv = SCREEN_UV - round(bend) * px;
	vec3 c = textureLod(screen_texture, uv, 0.0).rgb;
	float fringe = min(2.0, floor(length(bend) * 0.34));
	if (fringe > 0.0) {
		c.r = textureLod(screen_texture, uv - vec2(px.x * fringe, 0.0), 0.0).r;
		c.b = textureLod(screen_texture, uv + vec2(px.x * fringe, 0.0), 0.0).b;
	}
	vec3 g = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.7854;
		vec2 d = vec2(cos(a), sin(a)) * px;
		g += bright(uv + d * 3.0, 1.0) * 0.6 + bright(uv + d * 8.0, 2.0) * 0.4;
	}
	c += g / 8.0 * glow;
	float l = dot(c, vec3(0.3, 0.55, 0.15));
	c = mix(c * vec3(0.92, 1.0, 1.06), c * vec3(1.05, 1.0, 0.94), smoothstep(0.15, 0.75, l));
	c = mix(vec3(l), c, 1.1);
	c = (c - 0.5) * 1.05 + 0.505;
	// A storm drains the warm middle tones and leaves only the brightest lights.
	vec3 dark = mix(vec3(0.02, 0.035, 0.075), vec3(0.95, 0.5, 0.42), smoothstep(0.1, 0.95, l));
	c = mix(c, mix(c * vec3(0.62, 0.66, 0.84), dark, 0.42) + c * smoothstep(0.78, 1.0, l) * 0.45, storm);
	vec2 v = SCREEN_UV - 0.5;
	float corner = smoothstep(0.34, 0.86, length(v * vec2(1.0, 0.92)));
	c *= 1.0 - corner * (0.5 + 0.25 * storm);
	c = mix(c, vec3(0.75, 0.12, 0.1), hurt * smoothstep(0.2, 0.75, length(v)));
	if (impact > 0.0) {
		c = mix(c, mix(vec3(0.05, 0.05, 0.1), vec3(1.0, 0.93, 0.8), step(0.52, l)), impact);
	}
	COLOR = vec4(c, 1.0);
}
