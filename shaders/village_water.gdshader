shader_type canvas_item;
render_mode unshaded;
// The water over the drowned village: still, golden, and a mirror for everything above it. Right under the
// surface you can see the rest of the houses. UV.x holds how deep the water is here, in pixels.
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D noise : repeat_enable, filter_nearest;
uniform float world_x = 0.0;
uniform float depth = 100.0;
uniform float wind = 0.0;    // Pixels a second, with a sign. Blurs the mirror into bands that run along.
uniform float rough = 0.0;
uniform float blown = 0.0;   // How far the wind has carried the ripples so far.
uniform float sun_x = 452.0; // Where the sun stands on the screen. Its light lies on the water below it.
uniform float sun = 1.0;
uniform vec4 deep : source_color = vec4(0.05, 0.14, 0.17, 1.0);
uniform vec4 shine : source_color = vec4(0.99, 0.88, 0.62, 1.0);
const float BAYER[16] = {0.0, 0.5, 0.125, 0.625, 0.75, 0.25, 0.875, 0.375, 0.1875, 0.6875, 0.0625, 0.5625, 0.9375, 0.4375, 0.8125, 0.3125};

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	float below = UV.x * UV.y;
	float sx = SCREEN_UV.x / px.x;
	float x = floor(sx + world_x - blown);
	float n = texture(noise, vec2(x * 0.0045 + TIME * 0.010, below * 0.034 - TIME * 0.022)).r;
	float n2 = texture(noise, vec2(x * 0.011 - TIME * 0.016, below * 0.06)).r;
	float gust = clamp(abs(wind) / 120.0, 0.0, 1.0) + rough;
	float d = clamp(below / depth, 0.0, 1.0);
	// The mirror. Every few rows it slides sideways, more the closer it is to you.
	float ripple = (n - 0.5) * (1.5 + below * 0.26) * (1.0 + gust * 1.3);
	vec2 uv = vec2(SCREEN_UV.x + floor(ripple + 0.5) * px.x, SCREEN_UV.y - (below * 2.0 + (n2 - 0.5) * (2.0 + 4.0 * gust)) * px.y);
	vec3 mirror = textureLod(screen_texture, clamp(uv, vec2(0.0), vec2(1.0)), 0.0).rgb;
	// What stands in it, bent a little.
	float bend = (n2 - 0.5) * (1.0 + below * 0.12);
	vec3 through = textureLod(screen_texture, SCREEN_UV + vec2(floor(bend + 0.5) * px.x, 0.0), 0.0).rgb;
	through = mix(through * vec3(0.62, 0.86, 0.84), deep.rgb, smoothstep(0.0, 0.75, d));
	vec3 col = mix(through, mirror * vec3(0.97, 0.93, 0.85), 0.52 + 0.2 * smoothstep(0.0, 18.0, below));
	ivec2 cell = ivec2(mod(FRAGCOORD.xy, 4.0));
	float grain = BAYER[cell.y * 4 + cell.x];
	float murk = floor(smoothstep(0.12, 1.1, d) * 9.0 + grain) / 9.0;
	col = mix(col, deep.rgb, murk * 0.62);
	// The evening lies on it, warmest where it is furthest away.
	col += vec3(0.16, 0.09, 0.025) * (1.0 - smoothstep(0.0, 46.0, below + grain * 9.0));
	// The road of light under the sun, broken into dashes.
	float road = exp(-abs(sx - sun_x) / (16.0 + below * 0.85)) * sun;
	float dash = texture(noise, vec2(x * 0.016 + n * 0.12, below * 0.105 - TIME * 0.06)).r;
	float lit = step(1.0 - road * 0.56, dash * 0.72 + grain * 0.12 + 0.14 * n2);
	col = mix(col, shine.rgb, lit * (0.82 - 0.4 * d) * step(2.0, below));
	// Glints everywhere else.
	float glint = step(0.66 - 0.03 * gust, n2 * 0.6 + n * 0.4) * step(3.0, below) * (1.0 - d);
	col = mix(col, shine.rgb, glint * 0.34);
	if (below < 1.2) {
		col = mix(col, shine.rgb, 0.7);
	} else if (below < 2.2) {
		col *= 0.82;
	}
	COLOR = vec4(col, 1.0);
}
