shader_type canvas_item;
render_mode unshaded;
// Black rain: big slow drops in several depths. It ends on every roof and ledge (scripts/siren_map.gd says where
// those are), and under an open umbrella nothing falls.
uniform sampler2D noise : repeat_enable, filter_nearest;
uniform sampler2D map : filter_nearest, repeat_disable;
uniform vec2 plan = vec2(0.0, 1.0);  // Where the map begins, and how many places it has.
uniform vec3 ink : source_color = vec3(0.02, 0.035, 0.04);
uniform vec3 shine : source_color = vec3(0.3, 0.34, 0.29);
uniform vec3 veil : source_color = vec3(0.66, 0.66, 0.44);
uniform float amount = 1.0;
uniform float slant = 0.07;
uniform float fall = 0.0;        // How far it has fallen, in pixels.
uniform vec2 corner = vec2(0.0); // Of the view, in the world.
uniform float near = 1.0;        // 0 is far away, behind the ground. 1 is where the duck is.
uniform vec3 dry = vec3(-999.0, 0.0, 0.0);  // The umbrella on the screen: x, y and half its width.
const float BAYER[16] = {0.0, 0.5, 0.125, 0.625, 0.75, 0.25, 0.875, 0.375, 0.1875, 0.6875, 0.0625, 0.5625, 0.9375, 0.4375, 0.8125, 0.3125};

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// 0 where there is no drop, 1 in its body, 2 on the glint in its head.
float drops(vec2 p, float wide, float every, float long, float fat, float speed, float dense, float seed) {
	float x = p.x + floor(p.y * slant + 0.5);
	float col = floor(x / wide);
	float h = hash(vec2(col, seed));
	float y = p.y - fall * speed * (0.86 + 0.28 * h) + h * 977.0;
	float row = floor(y / every);
	float r = hash(vec2(col + 17.0, row + seed * 3.0));
	if (r > dense) {
		return 0.0;
	}
	float lx = x - col * wide - 2.0 - floor(r / max(dense, 0.001) * (wide - 4.0));
	float size = long * (0.6 + 0.4 * h);
	float f = (y - row * every) / size;
	if (f > 1.0) {
		return 0.0;
	}
	float half_wide = f > 0.72 ? fat : 0.5;
	if (lx < -half_wide + 0.01 || lx > half_wide) {
		return 0.0;
	}
	return fat > 0.9 && f > 0.78 && f < 0.92 && lx > 0.3 && lx < 1.1 ? 2.0 : 1.0;
}

void fragment() {
	vec2 s = floor(SCREEN_UV / SCREEN_PIXEL_SIZE);
	vec2 w = s + corner;
	ivec2 cell = ivec2(mod(s, 4.0));
	float b = BAYER[cell.y * 4 + cell.x];
	vec2 p = s + floor(corner * (0.45 + 0.55 * near));
	float sheet = texture(noise, vec2((p.x - fall * 0.11) * 0.0012, 0.3 + near * 0.3)).r;
	float gusts = smoothstep(0.28, 0.7, sheet);
	if (near > 0.5) {
		vec4 at = texelFetch(map, ivec2(int(clamp((w.x - plan.x) / 4.0, 0.0, plan.y - 1.0)), 0), 0);
		if (w.y > at.r + 1.0) {
			discard;
		}
		if (dry.z > 0.0 && s.y > dry.y - 3.0 && abs(s.x - dry.x + (s.y - dry.y) * slant) < dry.z) {
			discard;
		}
		float dense = amount * (0.6 + 0.75 * gusts);
		float a = drops(p, 26.0, 132.0, 34.0, 1.5, 1.08, dense * 0.36, 1.0);
		if (a <= 0.0) {
			a = drops(p, 11.0, 84.0, 20.0, 1.0, 0.9, dense * 0.46, 5.0);
		}
		if (a <= 0.0) {
			a = min(1.0, drops(p, 6.0, 58.0, 14.0, 0.5, 0.78, dense * 0.5, 9.0)) * 0.78;
		}
		if (a <= 0.0) {
			discard;
		}
		COLOR = a > 1.5 ? vec4(shine, 1.0) : vec4(ink, a);
	} else {
		float dense = amount * (0.35 + gusts);
		float a = drops(p, 6.0, 52.0, 13.0, 0.5, 0.6, dense * 0.7, 2.0) * 0.55;
		if (a <= 0.0) {
			a = drops(p, 5.0, 36.0, 8.0, 0.5, 0.44, dense * 0.75, 3.0) * 0.34;
		}
		if (a > 0.0) {
			COLOR = vec4(ink * 1.6, a);
		} else if (smoothstep(0.45, 0.95, sheet) * amount * 0.6 > b + 0.02) {
			COLOR = vec4(veil, 0.2);  // Far away a shower is only a veil.
		} else {
			discard;
		}
	}
}
