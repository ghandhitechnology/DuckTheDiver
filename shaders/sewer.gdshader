shader_type canvas_item;
render_mode unshaded;
// Water in the pipe. It mirrors what is above it, slides along with the current and, when it is
// toxic, carries a thick glowing scum. UV.x holds how deep the water is here, in pixels.
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D noise : repeat_enable, filter_nearest;
uniform float world_x = 0.0;
uniform float flow = 0.0;    // Pixels a second.
uniform float toxic = 0.0;
uniform float clear = 6.0;   // How far down you can still see into it.
uniform vec4 deep : source_color = vec4(0.05, 0.1, 0.1, 1.0);
uniform vec4 shine : source_color = vec4(0.75, 0.86, 0.74, 1.0);
const float BAYER[16] = {0.0, 0.5, 0.125, 0.625, 0.75, 0.25, 0.875, 0.375, 0.1875, 0.6875, 0.0625, 0.5625, 0.9375, 0.4375, 0.8125, 0.3125};
const vec3 GOO[6] = {vec3(0.04, 0.085, 0.05), vec3(0.09, 0.17, 0.07), vec3(0.17, 0.3, 0.09), vec3(0.32, 0.48, 0.12), vec3(0.56, 0.7, 0.2), vec3(0.85, 0.93, 0.46)};

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	float below = UV.x * UV.y;
	float x = floor(SCREEN_UV.x / px.x + world_x - flow * TIME);
	float n = texture(noise, vec2(x * 0.0045 + TIME * 0.012, below * 0.03 - TIME * 0.03)).r;
	float n2 = texture(noise, vec2(x * 0.011 - TIME * 0.02, below * 0.05)).r;
	float ripple = (n - 0.5) * (2.0 + below * 0.34);
	vec2 uv = vec2(SCREEN_UV.x + floor(ripple + 0.5) * px.x, SCREEN_UV.y - (below * 2.18 + (n2 - 0.5) * 3.0) * px.y);
	vec3 mirror = textureLod(screen_texture, clamp(uv, vec2(0.0), vec2(1.0)), 0.0).rgb;
	vec3 through = textureLod(screen_texture, SCREEN_UV, 0.0).rgb;
	float d = clamp(below / 62.0, 0.0, 1.0);
	vec3 col = mix(mirror * vec3(0.66, 0.78, 0.76), deep.rgb, 0.25 + d * 0.6);
	if (below < clear) {
		col = mix(col, through, 0.5 * (1.0 - below / clear));
	}
	float glint = step(0.655, n2 * 0.6 + n * 0.4) * step(3.0, below) * (1.0 - d);
	col = mix(col, shine.rgb, glint * 0.32);
	if (toxic > 0.0) {
		float slow = texture(noise, vec2(x * 0.0062 - TIME * 0.008, below * 0.012 + TIME * 0.016)).r;
		float curl = texture(noise, vec2(x * 0.013 + slow * 0.35, below * 0.034 - TIME * 0.02)).r;
		// Bright where the scum is thick, on top, and in slow curls further down.
		float v = 0.86 * exp(-below / 7.0) + 0.34 * exp(-below / 44.0) + (curl - 0.5) * 1.15 + (slow - 0.5) * 0.7;
		ivec2 cell = ivec2(mod(FRAGCOORD.xy, 4.0));
		int tone = int(clamp(floor(v * 5.0 + BAYER[cell.y * 4 + cell.x]), 0.0, 5.0));
		float thick = 0.62 + 0.3 * smoothstep(0.2, 0.7, v);
		col = mix(col, GOO[tone], thick * toxic);
	}
	if (below < 1.2) {
		col = mix(col, mix(shine.rgb, vec3(0.93, 1.0, 0.6), toxic), 0.66);
	}
	COLOR = vec4(col, 1.0);
}
