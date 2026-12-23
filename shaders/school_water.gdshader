shader_type canvas_item;
render_mode unshaded;
// Clean, still rainwater in the school. You can look down into it: the rooms go on below, and what
// light there is comes up from there. UV.x holds how deep the water is here, in pixels.
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D noise : repeat_enable, filter_nearest;
uniform float world_x = 0.0;
uniform float depth = 168.0;
const float BAYER[16] = {0.0, 0.5, 0.125, 0.625, 0.75, 0.25, 0.875, 0.375, 0.1875, 0.6875, 0.0625, 0.5625, 0.9375, 0.4375, 0.8125, 0.3125};

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	float below = UV.x * UV.y;
	float x = floor(SCREEN_UV.x / px.x + world_x);
	float n = texture(noise, vec2(x * 0.0042 + TIME * 0.007, below * 0.021 - TIME * 0.014)).r;
	float n2 = texture(noise, vec2(x * 0.0095 - TIME * 0.011, below * 0.05 + TIME * 0.006)).r;
	float d = clamp(below / depth, 0.0, 1.0);
	// What lies under it, bent a little.
	float bend = (n - 0.5) * (3.0 + 5.0 * d);
	vec3 through = textureLod(screen_texture, SCREEN_UV + vec2(floor(bend + 0.5) * px.x, 0.0), 0.0).rgb;
	vec3 col = through * mix(vec3(0.66, 0.88, 0.9), vec3(0.42, 0.68, 0.76), d);
	// The room above, upside down, strongest right under the surface.
	vec2 uv = vec2(SCREEN_UV.x + floor((n - 0.5) * (2.0 + below * 0.2) + 0.5) * px.x, SCREEN_UV.y - (below * 2.06 + (n2 - 0.5) * 3.0) * px.y);
	vec3 mirror = textureLod(screen_texture, clamp(uv, vec2(0.0), vec2(1.0)), 0.0).rgb;
	col = mix(col, mirror * vec3(0.7, 0.86, 0.9), 0.62 * exp(-below / 26.0));
	// Slow bars of light that lean, brighter the further down you look.
	ivec2 cell = ivec2(mod(FRAGCOORD.xy, 4.0));
	float grain = BAYER[cell.y * 4 + cell.x];
	float lean = x + below * 0.55;
	float bars = texture(noise, vec2(lean * 0.0062 + TIME * 0.006, 0.31 + TIME * 0.004)).r * 0.6 + texture(noise, vec2(lean * 0.017 - TIME * 0.009, 0.77)).r * 0.4;
	float ray = smoothstep(0.5, 0.74, bars) * (0.25 + 0.75 * d) * smoothstep(0.0, 14.0, below);
	ray = floor(ray * 5.0 + grain) / 5.0;
	col += vec3(0.36, 0.62, 0.56) * ray * 0.24;
	float glint = step(0.665, n2 * 0.6 + n * 0.4) * step(3.0, below) * exp(-below / 22.0);
	col = mix(col, vec3(0.93, 0.9, 0.76), glint * 0.4);
	if (below < 1.2) {
		col = mix(col, vec3(0.86, 0.93, 0.86), 0.62);
	}
	COLOR = vec4(col, 1.0);
}
