shader_type canvas_item;
render_mode unshaded;
// One layer of the city, and the mist that lies in front of it. red: tone, green: the plant's own
// light, blue: 0 walls, 100 water, 200 leaves.
uniform sampler2D painting : repeat_enable, filter_nearest;
uniform sampler2D air : repeat_enable, filter_linear;
uniform vec3 tones[8];
uniform vec3 haze;
uniform vec3 wrong_color;
uniform vec2 size;
uniform vec2 scroll;        // Which pixel of the painting is in the top left corner.
uniform bool repeats = true;
uniform float mist_top = 180.0;   // In pixels of the painting: where the mist begins,
uniform float mist_low = 300.0;   // where it is thickest,
uniform float mist_most = 0.9;    // and how much it hides there.
uniform float mist_all = 0.0;     // Air in front of everything, for layers far away.
uniform float mist_free = 0.35;   // How much mist drifts where nothing stands.
uniform float drift = 0.0;
uniform float wind = 1.0;
uniform float wrong = 1.0;
uniform float flash = 0.0;
uniform float flash_x = 300.0;
uniform float sun_x = 400.0;      // Under the sun the water glitters.
uniform float glitter = 1.0;
uniform float top = 0.0;          // The picture begins this far down the screen.
varying vec2 spot;
const float BAYER[16] = {0.0, 0.5, 0.125, 0.625, 0.75, 0.25, 0.875, 0.375, 0.1875, 0.6875, 0.0625, 0.5625, 0.9375, 0.4375, 0.8125, 0.3125};

void vertex() {
	spot = VERTEX + vec2(0.0, top);
}

void fragment() {
	vec2 p = floor(spot);
	vec2 q = p + scroll;
	float low = clamp((q.y - mist_top) / (mist_low - mist_top), 0.0, 1.0);
	bool inside = q.y >= 0.0 && (repeats || (q.x >= 0.0 && q.x < size.x));
	vec4 c = vec4(0.0);
	if (inside) {
		c = texture(painting, (vec2(q.x, min(q.y, size.y - 1.0)) + 0.5) / size);
	}
	if (c.a < 0.5 && low <= 0.0) {
		discard;  // Nothing here but the layers behind.
	}
	ivec2 cell = ivec2(mod(q, 4.0));
	float grain = BAYER[cell.y * 4 + cell.x];
	float fog = 0.0;
	if (low > 0.0) {
		float bank = texture(air, q * vec2(0.0011, 0.0042) + vec2(drift * 0.6, 0.0)).g * 0.65 + texture(air, q * vec2(0.0031, 0.0093) - vec2(drift * 0.35, 0.2)).b * 0.35;
		fog = low * low * (3.0 - 2.0 * low) * mist_most * (0.55 + 0.75 * bank);
	}
	if (q.y >= size.y) {
		COLOR = vec4(haze, 1.0);  // Below the painting there is only mist.
	} else if (c.a < 0.5) {
		COLOR = vec4(haze, floor(clamp(fog * mist_free, 0.0, 1.0) * 7.0 + grain * 0.95) / 7.0);
	} else {
		vec2 at = vec2(q.x, q.y);
		if (c.b > 0.7) {  // Leaves turn over in the wind.
			float gust = texture(air, q * 0.01 + vec2(TIME * 0.09 * wind, TIME * 0.02)).r;
			vec4 other = texture(painting, (at + vec2(floor(gust * 3.4 - 1.2), 0.0) + 0.5) / size);
			if (other.b > 0.7) {
				c = other;
			}
			c.r += (step(0.6, gust) - 0.4) * 0.14 * wind;
		} else if (c.b > 0.3) {  // Water shivers, and catches the light.
			float wave = texture(air, vec2(q.x * 0.012 + TIME * 0.012, q.y * 0.16 + TIME * 0.02)).g - 0.5;
			vec4 other = texture(painting, (at + vec2(floor(wave * 11.0), 0.0) + 0.5) / size);
			if (other.b > 0.3 && other.b < 0.5) {
				c = other;
			}
			float spark = texture(air, vec2(q.x * 0.02 - TIME * 0.02, q.y * 0.3)).b;
			float path = exp(-pow((p.x - sun_x) / (60.0 + 0.6 * p.y), 2.0)) * glitter;
			c.r += step(0.66, spark) * 0.16 + path * (0.12 + 0.36 * step(0.52, spark + (grain - 0.5) * 0.1));
		}
		float s = c.r * 7.0833;
		if (flash > 0.02) {
			s += flash * 2.0 * exp(-pow((p.x - flash_x) / 190.0, 2.0)) * step(4.5, s);
		}
		vec3 col = tones[int(clamp(floor(s + 0.5), 0.0, 7.0))];
		if (c.g > 0.01) {
			col = mix(col, wrong_color, floor(c.g * wrong * (0.86 + 0.14 * sin(TIME * 0.7)) * 6.0 + grain) / 7.0);
		}
		COLOR = vec4(mix(col, haze, floor(clamp(mist_all + fog, 0.0, 1.0) * 9.0 + grain) / 9.0), 1.0);
	}
}
