shader_type canvas_item;
render_mode unshaded;
// A dark room with one window. The light that falls through it can have any colour and any slant.
uniform vec2 corner = vec2(0.0);      // World position of the top left pixel.
uniform vec4 glass = vec4(0.0);       // The window: x, y, width and height in the world.
uniform sampler2D man : filter_nearest, repeat_disable;  // Whoever sits in front of the window stays dark.
uniform vec4 man_at = vec4(0.0);
uniform float floor_y = 300.0;
uniform float dark = 0.0;             // 0 is the room as it is, 1 is the middle of the night.
uniform float sun = 0.0;              // How bright it is outside.
uniform float lean = 0.8;             // How far the light moves sideways for every pixel down.
uniform vec3 tint : source_color = vec3(1.0);
const float BAYER[16] = {0.0, 0.5, 0.125, 0.625, 0.75, 0.25, 0.875, 0.375, 0.1875, 0.6875, 0.0625, 0.5625, 0.9375, 0.4375, 0.8125, 0.3125};

void fragment() {
	vec2 p = floor(UV * vec2(640.0, 360.0)) + corner;
	float down = p.y - glass.y;
	float x = p.x - glass.x - lean * down;
	float soft = 5.0 + down * 0.1;
	float shaft = smoothstep(-soft, soft, x) * (1.0 - smoothstep(-soft, soft, x - glass.z)) * step(0.0, down);
	// It is brightest where it meets the floor, and a little of it comes back up.
	float hit = glass.x + glass.z * 0.5 + lean * (floor_y - glass.y);
	float pool = 1.0 - smoothstep(10.0, 150.0, length((p - vec2(hit, floor_y - 8.0)) * vec2(1.0, 1.7)));
	float near = 1.0 - smoothstep(30.0, 170.0, length(p - glass.xy - glass.zw * 0.5));
	float light = clamp((shaft * 0.62 * step(p.y, floor_y) + pool * 0.5 + near * 0.3) * sun, 0.0, 1.0);
	ivec2 cell = ivec2(mod(p, 4.0));
	light = floor(light * 12.0 + BAYER[cell.y * 4 + cell.x]) / 12.0;
	vec2 q = p - glass.xy;
	float open = step(0.0, q.x) * step(q.x, glass.z) * step(0.0, q.y) * step(q.y, glass.w);
	vec2 m = (p - man_at.xy) / man_at.zw;
	if (m.x > 0.0 && m.x < 1.0 && m.y > 0.0 && m.y < 1.0) {
		open *= 1.0 - step(0.5, texture(man, m).a);
	}
	float a = dark * mix(0.93, 0.12, light);
	vec3 c = mix(vec3(0.02, 0.025, 0.07), tint, light);
	a = mix(a, dark * 0.05, open);
	COLOR = vec4(c, max(a, light * dark * 0.3 * (1.0 - open)));
}
