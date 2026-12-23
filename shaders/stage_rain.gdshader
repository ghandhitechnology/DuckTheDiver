shader_type canvas_item;
render_mode unshaded;
// Rain in several depths, one pixel wide, and curtains of it that walk across the view.
// Under an open umbrella it stays dry, and close to the duck it thins out so nothing is ever hidden.
uniform sampler2D noise : repeat_enable, filter_nearest;
uniform vec4 color : source_color = vec4(0.7, 0.8, 0.88, 0.5);
uniform vec4 bright : source_color = vec4(0.9, 0.96, 1.0, 0.8);
uniform float amount = 1.0;
uniform float slant = 0.45;      // Pixels sideways for each pixel down.
uniform float fall = 0.0;        // How far it has fallen, in pixels.
uniform vec2 corner = vec2(0.0); // Of the view, in the world.
uniform float near = 1.0;        // 0 is far away, 1 right in front of you.
uniform float flash = 0.0;
uniform float curtain = 0.5;     // How much it comes in gusts.
uniform float foot = 300.0;      // It ends on the ground.
uniform vec3 dry = vec3(-999.0, 0.0, 0.0);  // The umbrella: x, y and half its width.
uniform vec2 clear_at = vec2(-999.0);
uniform vec3 wipe = vec3(0.0, 0.0, -1.0);
const float BAYER[16] = {0.0, 0.5, 0.125, 0.625, 0.75, 0.25, 0.875, 0.375, 0.1875, 0.6875, 0.0625, 0.5625, 0.9375, 0.4375, 0.8125, 0.3125};

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float streaks(vec2 p, float wide, float every, float long, float speed, float dense, float seed) {
	float x = p.x + floor(p.y * slant + 0.5);
	float col = floor(x / wide);
	float h = hash(vec2(col, seed));
	float y = p.y - fall * speed * (0.85 + 0.3 * h) + h * 977.0;
	float row = floor(y / every);
	float r = hash(vec2(col + 17.0, row + seed * 3.0));
	float on = step(r, dense) * step(abs(x - col * wide - floor(r / max(dense, 0.001) * wide)), 0.5);
	return on * step(y - row * every, long * (0.55 + 0.45 * h));
}

void fragment() {
	vec2 s = floor(SCREEN_UV / SCREEN_PIXEL_SIZE);
	if (s.y > foot) {
		discard;
	}
	vec2 p = s + floor(corner * (0.5 + 0.5 * near));
	float sheet = texture(noise, vec2((p.x + p.y * slant - fall * 0.16) * 0.0011, 0.3 + near * 0.3)).r;
	float dense = amount * mix(1.0, smoothstep(0.3, 0.72, sheet) * 1.7, curtain);
	float a = 0.0;
	if (near > 0.5) {
		a = max(streaks(p, 19.0, 96.0, 22.0, 1.0, dense * 0.5, 1.0), streaks(p, 13.0, 74.0, 14.0, 0.82, dense * 0.55, 5.0) * 0.7);
	} else {
		a = max(streaks(p, 9.0, 52.0, 10.0, 0.62, dense * 0.75, 2.0), streaks(p, 6.0, 38.0, 6.0, 0.46, dense * 0.8, 3.0) * 0.6);
	}
	vec4 c = mix(color, bright, flash);
	c.a *= a;
	// Seen from far away a curtain is only a veil.
	ivec2 cell = ivec2(mod(s, 4.0));
	float b = BAYER[cell.y * 4 + cell.x];
	if (wipe.z > 0.0 && length(s - wipe.xy) + b * 34.0 < wipe.z) {  // The evening comes back from here.
		discard;
	}
	if (near < 0.5 && a <= 0.0 && smoothstep(0.5, 0.95, sheet) * amount * curtain * 0.55 > b * 1.1 + 0.05) {
		c = vec4(mix(color.rgb, bright.rgb, flash * 0.6), 0.16);
	}
	if (dry.z > 0.0) {
		float under = s.y - dry.y;
		float x = s.x - dry.x + max(0.0, under) * slant;
		if (under > -2.0 && abs(x) < dry.z) {
			c.a = 0.0;
		}
	}
	c.a *= 1.0 - 0.75 * near * (1.0 - smoothstep(20.0, 62.0, length(s - clear_at)));
	if (c.a <= 0.0) {
		discard;
	}
	COLOR = c;
}
