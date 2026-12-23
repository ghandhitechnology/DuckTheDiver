shader_type canvas_item;
render_mode unshaded;
// The smog of the siren, seen from the top of the watchtower: it pours out of the plant and crawls over the
// whole land, faster where it is flat, with a bright edge where it rolls forward.
uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec4 tones[5] : source_color;
uniform float horizon = 196.0;
uniform float from = 200.0;    // Where the ground of this sheet begins on the screen.
uniform float plant = 130.0;   // Where it comes from.
uniform float smog = 0.0;
uniform float slide = 0.0;
uniform float open = 1.0;
const float BAYER[16] = {0.0, 0.5, 0.125, 0.625, 0.75, 0.25, 0.875, 0.375, 0.1875, 0.6875, 0.0625, 0.5625, 0.9375, 0.4375, 0.8125, 0.3125};

float cloud(vec2 p) {
	return texture(noise, p).r * 0.62 + texture(noise, p * 2.3 + 0.31).r * 0.3 + texture(noise, p * 5.3 + 0.7).r * 0.08;
}

void fragment() {
	vec2 at = floor(UV * vec2(640.0, 360.0));
	ivec2 cell = ivec2(mod(at, 4.0));
	float grain = BAYER[cell.y * 4 + cell.x];
	float d = max(at.y - horizon, 0.5);
	float z = 34.0 / (d + 7.0);
	vec2 q = vec2((at.x + slide - 452.0) * z * 0.0042, z * 0.2);
	float n = cloud(q + vec2(TIME * 0.004, -TIME * 0.0024));
	// Heaps, seen from above and from the side: round on top, dark below.
	vec2 h = vec2((at.x + slide - 452.0) * (0.0017 + 0.0026 * z), d * (0.006 + 0.0085 * z)) + vec2(-TIME * 0.012, TIME * 0.003);
	float lumps = cloud(h);
	float lit = clamp((lumps - cloud(h - vec2(-0.012, 0.03))) * 9.0, -1.0, 1.0);
	// How far it still has to go to get here: sideways, and towards you.
	float way = abs(at.x - plant) / 620.0 + d / 210.0;
	float ahead = smog * 1.8 - way + (n - 0.5) * 0.8;
	float rise = at.y - from + (lumps - 0.5) * 30.0;
	float a = smoothstep(0.0, 0.16, ahead) * smoothstep(-3.0, 3.0, rise);
	float v = 1.3 + lit * 1.7 + (lumps - 0.5) * 3.2 + exp(-d / 30.0) * 0.8;
	v += (1.0 - smoothstep(0.0, 0.12, ahead)) * 1.8 + (1.0 - smoothstep(0.0, 5.0, rise)) * 1.9;
	int i = int(clamp(floor(v + grain), 0.0, 4.0));
	COLOR = vec4(tones[i].rgb, floor(a * (0.88 + 0.08 * open) * 8.0 + grain) / 8.0);
}
