shader_type canvas_item;
render_mode unshaded;
// Smog that rises out of the low ground. You can always see its surface: above the bright line you can breathe,
// below it you can't. A bloom tears a hole into it, and it never gets in under a roof.
uniform sampler2D noise : repeat_enable, filter_linear;
uniform sampler2D map : filter_nearest, repeat_disable;
uniform vec2 plan = vec2(0.0, 1.0);
uniform vec3 tones[5] : source_color;
uniform vec3 line : source_color = vec3(0.93, 0.96, 0.55);
uniform float surface = 262.0;  // In the world.
uniform float show = 0.0;
uniform float front = 1.0;      // 1 lies in front of the duck, 0 behind the ground.
uniform vec2 corner = vec2(0.0);
uniform vec4 holes[4];          // x, y, radius in the world. w is how open it still is.
uniform vec4 roofs[6];          // Dry places: left, top, width, height.
uniform int roof_count = 0;
uniform vec2 duck = vec2(-9999.0);  // It thins out a little around the duck, so that you never lose it.
const float BAYER[16] = {0.0, 0.5, 0.125, 0.625, 0.75, 0.25, 0.875, 0.375, 0.1875, 0.6875, 0.0625, 0.5625, 0.9375, 0.4375, 0.8125, 0.3125};

void fragment() {
	vec2 s = floor(SCREEN_UV / SCREEN_PIXEL_SIZE);
	vec2 w = s + corner;
	ivec2 cell = ivec2(mod(s, 4.0));
	float b = BAYER[cell.y * 4 + cell.x];
	float slow = texture(noise, vec2(w.x * 0.0031 + TIME * 0.008, 0.21)).r - 0.5;
	float wave = sin(w.x * 0.031 + TIME * 0.8) * 1.4 + sin(w.x * 0.087 - TIME * 1.2) * 0.8 + slow * 7.0;
	float d = w.y - floor(surface + wave);
	if (d < -26.0 || show <= 0.0) {
		discard;
	}
	float low = texelFetch(map, ivec2(int(clamp((w.x - plan.x) / 4.0, 0.0, plan.y - 1.0)), 0), 0).g;
	if (low < surface - 1.0 + 6.0 * slow && front > 0.5) {  // This ground stands out of it.
		discard;
	}
	if (front > 0.5 && w.y > low + 1.0 + 5.0 * b) {
		discard;
	}
	float edge = 0.0;
	for (int i = 0; i < roof_count; i++) {
		vec2 c = roofs[i].xy + roofs[i].zw * 0.5;
		vec2 e = abs(w - c) - roofs[i].zw * 0.5;
		float out_by = max(e.x, e.y) + (texture(noise, w * vec2(0.013, 0.017) + vec2(0.0, TIME * 0.03)).r - 0.5) * 9.0;
		if (out_by < 1.0 + b * 4.0) {
			discard;
		}
	}
	for (int i = 0; i < 4; i++) {
		if (holes[i].w > 0.0) {
			float r = length(w - holes[i].xy) + (texture(noise, w * 0.017 + vec2(TIME * 0.05, 0.0)).r - 0.5) * 22.0;
			float open = holes[i].z * holes[i].w;
			if (r < open) {
				discard;
			}
			edge = max(edge, (1.0 - smoothstep(0.0, 7.0, r - open)) * holes[i].w);
		}
	}
	float curl = texture(noise, vec2(w.x * 0.0052 - TIME * 0.012, w.y * 0.012 + TIME * 0.009)).r * 0.6
			+ texture(noise, vec2(w.x * 0.013 + TIME * 0.017, w.y * 0.029 - TIME * 0.02)).r * 0.4;
	if (d < 0.0) {  // Breath that licks up above the surface, and the glow on the air.
		float lick = smoothstep(0.5, 0.78, curl) * (1.0 + d / 26.0) * show;
		float halo = (1.0 + d / 13.0) * 0.34 * show;
		if (max(lick, halo) <= b * 0.96 + 0.03) {
			discard;
		}
		COLOR = vec4(tones[4], lick > halo ? 0.34 : 0.2);
	} else if (d < 2.0 && show > 0.35) {
		COLOR = vec4(line, d < 1.0 ? 0.96 : 0.62);
	} else {
		float v = 3.1 - d * 0.034 + (curl - 0.5) * 5.2 + edge * 2.6 + smoothstep(9.0, 0.0, d) * 0.9;
		int i = int(clamp(floor(v + 0.5 + (b - 0.47) * 0.9), 0.0, 4.0));
		float a = front > 0.5 ? mix(0.5, 0.74, smoothstep(0.0, 34.0, d)) * mix(0.42, 1.0, smoothstep(9.0, 26.0, length(w - duck) + b * 5.0)) : 0.97;
		COLOR = vec4(tones[i], a * smoothstep(b * 0.5, b * 0.5 + 0.5, show));
	}
}
