shader_type canvas_item;
render_mode unshaded;
// Final look: shockwaves that bend the picture, glow around bright things, warm light, cool
// shadows, soft dark corners, storm light and impact frames.
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float glow = 0.55;
uniform float hurt = 0.0;
uniform float storm = 0.0;   // 0 is the calm evening, 1 is the second half of a boss fight.
uniform float impact = 0.0;  // 1 turns the whole picture into two flat colours.
// Shockwaves: x and y are the centre in screen pixels, z the radius, w the push in pixels.
uniform vec4 wave_a = vec4(0.0);
uniform vec4 wave_b = vec4(0.0);
uniform vec4 wave_c = vec4(0.0);
uniform vec4 wave_d = vec4(0.0);
// Cuts through the whole picture: a point, an angle, and how far the halves have slid apart.
uniform int cut_count = 0;
uniform vec4 cuts[5];
uniform float cut_long[5];
// Air pushed away from a line, and a disc of negative colours (x, y and radius).
uniform vec4 bend_line = vec4(0.0);
uniform float bend_power = 0.0;
uniform vec3 negative = vec3(0.0);

// Darkness: the light map, and how much light there is where nothing shines.
uniform sampler2D light_map : repeat_disable, filter_linear;
uniform sampler2D noise : repeat_enable, filter_linear;
uniform float darkness = 0.0;
uniform vec3 ambient = vec3(0.05, 0.075, 0.09);
uniform float mist = 0.12;   // How much the air itself catches the light.
uniform vec2 view_corner = vec2(0.0);
uniform float sick = 0.0;    // Poison closes in from the edges.
// The plant's siren (scripts/swamp_room.gd). The light drains away as a front that spreads from the plant and
// comes back from the sun: x and y are where, z how far. Under the umbrella it never left.
uniform float drain = 0.0;
uniform vec3 drain_from = vec3(320.0, 200.0, 0.0);
uniform vec3 drain_back = vec3(320.0, 200.0, 0.0);
uniform vec3 under = vec3(-999.0, 0.0, 0.0);
uniform float specks = 0.0;  // Radiation on the film.
const float BAYER[16] = {0.0, 0.5, 0.125, 0.625, 0.75, 0.25, 0.875, 0.375, 0.1875, 0.6875, 0.0625, 0.5625, 0.9375, 0.4375, 0.8125, 0.3125};

vec3 bright(vec2 uv, float lod) {
	vec3 c = textureLod(screen_texture, uv, lod).rgb;
	return max(c - vec3(0.62), vec3(0.0)) * 1.5;
}

float dice(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// What is left of a colour under the black rain. Red stays red, and what glows with poison still does.
vec3 drained(vec3 c, float l) {
	vec3 d = mix(vec3(0.018, 0.042, 0.05), vec3(0.17, 0.24, 0.22), smoothstep(0.0, 0.34, l));
	d = mix(d, vec3(0.55, 0.57, 0.38), smoothstep(0.3, 0.62, l));
	d = mix(d, vec3(0.95, 0.94, 0.78), smoothstep(0.6, 0.94, l));
	float red = smoothstep(0.3, 0.46, c.r - max(c.g, c.b));
	float toxic = smoothstep(-0.02, 0.05, c.g - c.r) * smoothstep(0.16, 0.34, c.g - c.b);
	return mix(d, c, max(red, toxic * 0.8) * 0.9 + 0.08);
}

vec2 push(vec2 at, vec4 wave) {
	if (wave.w <= 0.0) {
		return vec2(0.0);
	}
	vec2 d = at - wave.xy;
	float l = length(d);
	float ring = 1.0 - smoothstep(0.0, 14.0 + wave.z * 0.16, abs(l - wave.z));
	return d / max(l, 1.0) * ring * wave.w * smoothstep(8.0, 60.0, wave.z);
}

vec2 part(vec2 at, vec4 line, float power) {
	vec2 along = line.zw - line.xy;
	float f = clamp(dot(at - line.xy, along) / max(dot(along, along), 1.0), 0.0, 1.0);
	vec2 d = at - (line.xy + along * f);
	float l = length(d);
	return d / max(l, 1.0) * power * (1.0 - smoothstep(0.0, 34.0, l)) * smoothstep(0.0, 5.0, l) * f;
}

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec2 at = SCREEN_UV / px;
	float seam = 0.0;  // 1 on the bright edge of a cut, below 0 in the gap.
	vec2 slid = vec2(0.0);
	for (int i = 0; i < cut_count; i++) {
		vec2 way = vec2(cos(cuts[i].z), sin(cuts[i].z));
		vec2 off = at - slid - cuts[i].xy;
		float side = dot(off, vec2(-way.y, way.x));
		if (abs(dot(off, way)) < cut_long[i] * 760.0) {
			float gap = abs(cuts[i].w) * 0.16;
			if (abs(side) < gap) {
				seam = min(seam, -1.0);
			} else if (abs(side) < gap + 1.1) {
				seam = seam < 0.0 ? seam : 1.0;
			}
		}
		slid += way * sign(side) * cuts[i].w;
	}
	at -= round(slid);
	vec2 bend = push(at, wave_a) + push(at, wave_b) + push(at, wave_c) + push(at, wave_d);
	if (bend_power > 0.0) {
		bend += part(at, bend_line, bend_power);
	}
	// Whole pixels only, so the art never blurs.
	vec2 uv = (at - round(bend)) * px;
	uv = 1.0 - abs(1.0 - abs(uv));  // Slices that slide in from outside show a mirror image, not a smear.
	vec3 c = textureLod(screen_texture, uv, 0.0).rgb;
	float fringe = min(1.0, floor(length(bend) * 0.24));
	if (fringe > 0.0) {
		c.r = textureLod(screen_texture, uv - vec2(px.x * fringe, 0.0), 0.0).r;
		c.b = textureLod(screen_texture, uv + vec2(px.x * fringe, 0.0), 0.0).b;
	}
	vec3 g = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.7854;
		vec2 d = vec2(cos(a), sin(a)) * px;
		g += bright(uv + d * 3.0, 1.0) * 0.6 + bright(uv + d * 8.0, 2.0) * 0.4;
	}
	if (darkness > 0.0) {
		vec3 li = texture(light_map, uv).rgb * 2.0;
		float most = max(li.r, max(li.g, li.b));
		// Light fades in dithered steps, like everything else that is painted.
		ivec2 cell = ivec2(mod(floor(uv / px) + floor(view_corner), 4.0));
		float steps = floor(most * 11.0 + BAYER[cell.y * 4 + cell.x]) / 11.0;
		li *= steps / max(most, 0.001);
		vec2 world = floor(uv / px) + view_corner;
		float dust = texture(noise, world * vec2(0.0021, 0.0032) + vec2(TIME * 0.011, -TIME * 0.007)).r * 0.6
				+ texture(noise, world * vec2(0.0057, 0.0071) - vec2(TIME * 0.017, TIME * 0.004)).r * 0.4;
		vec3 lit = c * (ambient + li) + li * mist * smoothstep(0.25, 0.8, dust);
		c = mix(c, lit, darkness);
		g *= mix(1.0, clamp(steps, 0.0, 1.0), darkness);
	}
	c += g / 8.0 * glow;
	float l = dot(c, vec3(0.3, 0.55, 0.15));
	c = mix(c * vec3(0.92, 1.0, 1.06), c * vec3(1.05, 1.0, 0.94), smoothstep(0.15, 0.75, l));
	c = mix(vec3(l), c, 1.1);
	c = (c - 0.5) * 1.05 + 0.505;
	if (drain > 0.0) {
		ivec2 cell = ivec2(mod(floor(at), 4.0));
		float rag = (texture(noise, at * 0.0055).r - 0.5) * 150.0 + BAYER[cell.y * 4 + cell.x] * 34.0;
		float on = step(length((at - drain_from.xy) * vec2(0.9, 1.15)) + rag, drain_from.z);
		on *= step(drain_back.z, length((at - drain_back.xy) * vec2(0.9, 1.15)) + rag + 60.0 * step(0.001, drain_back.z));
		if (under.z > 0.0) {  // Your own small dry circle.
			vec2 o = (at - under.xy - vec2(0.0, 13.0)) / vec2(under.z + 7.0, 29.0);
			float in_it = 1.0 - smoothstep(0.62, 1.12, length(o) + (BAYER[cell.y * 4 + cell.x] - 0.5) * 0.3);
			c = mix(c, c * vec3(1.16, 1.06, 0.88) + vec3(0.05, 0.03, 0.0), in_it * on);
			on *= 1.0 - in_it;
		}
		c = mix(c, drained(c, l), drain * on);
	}
	// A storm drains the warm middle tones and leaves only the brightest lights.
	vec3 dark = mix(vec3(0.02, 0.035, 0.075), vec3(0.95, 0.5, 0.42), smoothstep(0.1, 0.95, l));
	c = mix(c, mix(c * vec3(0.62, 0.66, 0.84), dark, 0.42) + c * smoothstep(0.78, 1.0, l) * 0.45, storm);
	vec2 v = SCREEN_UV - 0.5;
	float corner = smoothstep(0.34, 0.86, length(v * vec2(1.0, 0.92)));
	c *= 1.0 - corner * (0.5 + 0.25 * storm);
	c = mix(c, vec3(0.75, 0.12, 0.1), hurt * smoothstep(0.2, 0.75, length(v)));
	if (sick > 0.0) {
		float ooze = texture(noise, SCREEN_UV * vec2(1.4, 0.9) + vec2(TIME * 0.05, TIME * 0.09)).r;
		c = mix(c, vec3(0.32, 0.5, 0.1) * (0.35 + l), sick * smoothstep(0.32, 0.72, length(v) + (ooze - 0.5) * 0.3) * 0.75);
	}
	if (specks > 0.0) {  // A few at a time, never where they were before, like dust on an old film.
		float beat = floor(TIME * 11.0);
		vec2 grain = floor(at / 9.0);
		float k = dice(grain + beat * vec2(17.0, 31.0));
		if (k > 1.0 - 0.026 * specks) {
			vec2 in_cell = at - grain * 9.0;
			vec2 spot = floor(vec2(dice(grain + beat), dice(grain - beat)) * 7.0);
			float hair = step(0.997, k) * step(abs(in_cell.x - spot.x), 0.5) * step(in_cell.y, spot.y + 1.0);
			if ((abs(in_cell.x - spot.x) < 0.6 && abs(in_cell.y - spot.y) < 0.6) || hair > 0.0) {
				c = mix(c, vec3(0.93, 0.95, 0.88), 0.55);
			}
		}
	}
	if (seam != 0.0) {
		c = seam > 0.0 ? vec3(1.0, 0.97, 0.88) : vec3(0.03, 0.04, 0.08);
	}
	if (negative.z > 0.0) {
		float r = length(SCREEN_UV / px - negative.xy);
		if (r < negative.z) {
			c = r > negative.z - 2.0 ? vec3(1.0, 0.97, 0.88) : (vec3(1.0) - c) * vec3(0.92, 0.94, 1.0);
		}
	}
	if (impact > 0.0) {
		c = mix(c, mix(vec3(0.05, 0.05, 0.1), vec3(1.0, 0.93, 0.8), step(0.52, l)), impact);
	}
	COLOR = vec4(c, 1.0);
}
