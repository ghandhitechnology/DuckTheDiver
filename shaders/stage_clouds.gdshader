shader_type canvas_item;
render_mode unshaded;
// Lights a cloud from tools/make_stage_art.py. Red and green say which way its surface faces, blue how
// thick it is there. The sun burns on one side, lightning on the other, and thin edges glow.
uniform sampler2D cloud : repeat_enable, filter_nearest;
uniform sampler2D noise : repeat_enable, filter_nearest;
uniform vec3 warm[7] : source_color;
uniform vec3 cold[6] : source_color;
uniform vec2 size = vec2(640.0, 200.0);  // Of the strip on screen. The picture is 1280 wide.
uniform float top = 0.0;                 // Where the strip starts on screen.
uniform float scroll = 0.0;
uniform vec2 sun = vec2(392.0, 214.0);
uniform float sun_power = 1.0;
uniform float fill = 0.3;                // Light from the open sky, on everything that faces up.
uniform vec2 bolt = vec2(0.0);
uniform float flash = 0.0;
uniform vec2 moon = vec2(170.0, 40.0);   // Cold light from a hole in the clouds, always there in a storm.
uniform float moon_power = 0.0;
uniform float torn_foot = 0.0;           // Rags at the lower edge, this many pixels long.
uniform float show = 1.0;
uniform float tear = 0.0;                // The clouds are torn open this many pixels around tear_at.
uniform vec2 tear_at = vec2(320.0, 90.0);
const float BAYER[16] = {0.0, 0.5, 0.125, 0.625, 0.75, 0.25, 0.875, 0.375, 0.1875, 0.6875, 0.0625, 0.5625, 0.9375, 0.4375, 0.8125, 0.3125};

void fragment() {
	vec2 q = floor(UV * size);
	vec2 at = vec2(q.x + floor(scroll), q.y) / vec2(textureSize(cloud, 0));
	vec4 t = textureLod(cloud, at, 0.0);
	vec2 p = q + vec2(0.0, floor(top));
	ivec2 cell = ivec2(mod(p, 4.0));
	float b = BAYER[cell.y * 4 + cell.x];
	if (torn_foot > 0.0 && q.y > size.y - 3.0 - b * 5.0 - torn_foot * texture(noise, vec2(at.x * 5.0, 0.37)).r) {
		discard;
	}
	if (t.a < 0.5 || b >= show) {
		discard;
	}
	float hem = 0.0;
	if (tear > 0.0) {
		vec2 g = (p - tear_at) * vec2(0.62, 1.0);
		float off = length(g) + (texture(noise, p * 0.0052).r - 0.5) * 90.0 - (1.0 - t.b) * 24.0 + b * 7.0 - tear;
		if (off < 0.0) {
			discard;
		}
		hem = exp(-off / 16.0) * min(1.0, tear / 60.0);
	}
	vec2 n = t.rg * 2.0 - 1.0;
	float amb = clamp(0.5 - n.y * 0.55, 0.0, 1.0);
	vec2 d = sun - p;
	float l = length(d) + 0.01;
	float lit = clamp(dot(n, d) / l + 0.1, 0.0, 1.0) * exp(-l / 190.0) * 1.25;
	lit += (1.0 - t.b) * (1.0 - t.b) * exp(-l / 120.0) * 0.6;
	lit = lit * sun_power + hem * 0.95;
	float v = amb * fill + lit * 0.8;
	vec3 c = warm[int(clamp(floor(v * 6.0 + 0.5 + (b - 0.47) * 0.55), 0.0, 6.0))];
	if (moon_power > 0.0) {
		d = moon - p;
		l = length(d) + 0.01;
		float f = (clamp(dot(n, d) / l, 0.0, 1.0) * 0.8 + (1.0 - t.b) * (1.0 - t.b) * 0.5) * exp(-l / 210.0) * moon_power;
		if (f > lit * 0.7 + 0.05) {
			c = cold[int(clamp(floor((amb * 0.24 + f * 0.8) * 5.0 + 0.5 + (b - 0.47) * 0.55), 0.0, 5.0))];
		}
	}
	if (flash > 0.0) {
		d = bolt - p;
		l = length(d) + 0.01;
		float f = (clamp(dot(n, d) / l, 0.0, 1.0) * 0.85 + (1.0 - t.b) * (1.0 - t.b) * 0.6 + 0.26) * exp(-l / 240.0) * flash * 1.1;
		if (f > lit * 0.8 + 0.06 * b + 0.02) {
			c = cold[int(clamp(floor((amb * 0.2 + f * 0.85) * 5.0 + 0.5 + (b - 0.47) * 0.55), 0.0, 5.0))];
		}
	}
	COLOR = vec4(c, 1.0);
}
