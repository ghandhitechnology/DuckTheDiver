shader_type canvas_item;
render_mode unshaded;
// The evening mist around the watchtower. You climb through one bank of it. From above it is a sea that
// reaches to the horizon, until it opens and the whole land lies there. The plant's smog uses the same trick.
uniform sampler2D noise : repeat_enable, filter_nearest;
uniform float top = -400.0;      // The bank you climb through: its upper and lower edge on the screen.
uniform float bottom = -300.0;
uniform float bank = 1.0;        // How thick it is.
uniform float horizon = 238.0;
uniform float sea = 0.0;         // The mist that covers the land.
uniform float open = 0.0;        // How far it has opened.
uniform float smog = 0.0;        // 0 to 1: how far the smog has crept from the plant.
uniform float slide = 0.0;       // How far the camera is to the side.
uniform vec3 light = vec3(0.98, 0.82, 0.58);
uniform vec3 shade = vec3(0.62, 0.6, 0.5);
const float BAYER[16] = {0.0, 0.5, 0.125, 0.625, 0.75, 0.25, 0.875, 0.375, 0.1875, 0.6875, 0.0625, 0.5625, 0.9375, 0.4375, 0.8125, 0.3125};

float cloud(vec2 p) {
	return texture(noise, p).r * 0.6 + texture(noise, p * 2.7 + 0.31).r * 0.28 + texture(noise, p * 6.1 + 0.7).r * 0.12;
}

void fragment() {
	vec2 at = floor(UV * vec2(640.0, 360.0));
	ivec2 cell = ivec2(mod(at, 4.0));
	float grain = BAYER[cell.y * 4 + cell.x];
	vec3 col = light;
	float a = 0.0;
	float d = at.y - horizon;
	float sun = exp(-abs(at.x - 452.0) / 130.0);
	if (d > 0.0) {
		// A plane that runs away from you.
		float z = 40.0 / (d + 6.0);
		vec2 q = vec2((at.x - 452.0) * z * 0.0021 + slide * 0.0002, z * 0.16);
		float n = cloud(q + vec2(TIME * 0.0016, TIME * 0.0009));
		if (sea > 0.0) {
			float rise = smoothstep(0.36, 0.66, n);
			float far = exp(-d / 34.0);
			// It opens first under the sun, and holds on longest in the west.
			float hold = (1.0 - open) * 1.9 - 0.5 - sun * 0.5 * (1.0 - open);
			float here = clamp(hold + rise * 0.7 + far * 0.25 * (1.0 - open), 0.0, 1.0) * sea * smoothstep(0.0, 5.0, d);
			a = max(here * (1.0 - open * 0.92), open * smoothstep(0.52, 0.76, n) * 0.4 * smoothstep(4.0, 18.0, d) * (1.0 - smoothstep(60.0, 120.0, d)));
			col = mix(shade, light, clamp(rise * 0.75 + far * 0.6 + sun * 0.35, 0.0, 1.0));
		}
		if (smog > 0.0) {
			// It crawls out of the plant and fills the low ground first.
			float way = length(vec2((at.x - 100.0) * z * 0.06, (z - 2.0) * 0.8));
			float s = smoothstep(0.0, 0.5, smog * 7.0 - way + (n - 0.5) * 2.4) * smoothstep(0.3, 0.52, n + smog * 0.24);
			s = floor(s * 0.86 * 6.0 + grain) / 6.0;
			vec3 sick = mix(vec3(0.24, 0.29, 0.13), vec3(0.66, 0.66, 0.24), smoothstep(0.34, 0.7, n));
			col = mix(col, sick, s);
			a = max(a, s);
		}
	}
	// The bank.
	float n = cloud(vec2(at.x * 0.0011 + slide * 0.001 + TIME * 0.004, (at.y - top) * 0.0032));
	float up = smoothstep(-34.0, 46.0, at.y - top + (n - 0.5) * 120.0);
	float low = smoothstep(-34.0, 60.0, bottom - at.y + (n - 0.5) * 140.0);
	float b = up * low * bank;
	if (b > 0.0) {
		vec3 c = mix(shade, light, clamp(0.3 + (n - 0.42) * 2.0 + sun * 0.3 - (at.y - top) * 0.0007, 0.0, 1.0));
		col = mix(col, c, b / max(max(a, b), 0.001));
		a = max(a, b);
	}
	COLOR = vec4(col, floor(clamp(a, 0.0, 1.0) * 12.0 + grain * 0.95) / 12.0);
}
