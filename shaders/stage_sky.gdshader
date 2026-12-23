shader_type canvas_item;
render_mode unshaded;
// The sky behind a boss: a dithered ramp, a low burning sun with beams, and light from lightning.
// Every colour comes from the lists that BossStage hands over.
uniform vec3 sky[8] : source_color;    // From the top of the sky down to the brightest light.
uniform vec3 cold[6] : source_color;   // What lightning turns things into.
uniform vec3 disc : source_color = vec3(1.0, 0.88, 0.62);
uniform vec3 disc_low : source_color = vec3(0.92, 0.55, 0.28);
uniform vec3 disc_foot : source_color = vec3(0.78, 0.35, 0.22);
uniform sampler2D noise : repeat_enable, filter_nearest;
uniform vec2 sun = vec2(392.0, 214.0);
uniform float sun_size = 58.0;
uniform float sun_glow = 0.45;
uniform float beams = 0.2;
uniform float low = 290.0;             // Where the sky meets the land.
uniform vec2 bolt = vec2(0.0);
uniform float flash = 0.0;
uniform float show = 1.0;
uniform vec3 wipe = vec3(0.0, 0.0, -1.0);
const float BAYER[16] = {0.0, 0.5, 0.125, 0.625, 0.75, 0.25, 0.875, 0.375, 0.1875, 0.6875, 0.0625, 0.5625, 0.9375, 0.4375, 0.8125, 0.3125};

void fragment() {
	vec2 p = floor(UV * vec2(640.0, 360.0));
	ivec2 cell = ivec2(mod(p, 4.0));
	float b = BAYER[cell.y * 4 + cell.x];
	if (wipe.z > 0.0 && length(p - wipe.xy) + b * 34.0 < wipe.z) {  // The evening comes back from here.
		discard;
	}
	if (show < 1.0 && b * 0.35 + 0.65 * (1.0 - p.y / 360.0) >= show * 1.02) {  // Darkness comes from above.
		discard;
	}
	vec2 d = p - sun;
	float far = length(d);
	float v = pow(clamp(p.y / low, 0.0, 1.0), 1.5) * 0.74 + exp(-far / 105.0) * sun_glow;
	float turn = atan(d.y, d.x);
	float ray = texture(noise, vec2(turn * 0.31, TIME * 0.004)).r * 0.6 + texture(noise, vec2(turn * 0.83 + 0.4, -TIME * 0.007)).r * 0.4;
	v += smoothstep(0.46, 0.72, ray) * exp(-far / 230.0) * beams;
	float streak = texture(noise, vec2(p.x * 0.0011 + TIME * 0.0006, p.y * 0.021)).r - 0.5;
	v += streak * 0.2 * smoothstep(30.0, 200.0, p.y);
	int i = int(clamp(floor(v * 7.0 + 0.5 + (b - 0.47) * 0.6), 0.0, 7.0));
	vec3 c = sky[i];
	// The disc hangs in the haze: darker towards its foot, and cut by thin bars of cloud.
	float edge = far + (texture(noise, vec2(turn * 0.6, TIME * 0.05)).r - 0.5) * 3.0;
	if (edge < sun_size) {
		float foot = (d.y / sun_size) * 0.5 + 0.5;
		float band = foot + (b - 0.47) * 0.34;
		c = band > 0.8 ? disc_foot : (band > 0.5 ? disc_low : disc);
		float bar = mod(p.y + floor(TIME * 1.5), 13.0);
		if (d.y > -sun_size * 0.1 && bar < 1.0 + foot * 4.0 && abs(d.x) < sun_size * (0.72 + 0.4 * sin(floor((p.y + floor(TIME * 1.5)) / 13.0) * 2.3))) {
			c = sky[5];
		}
	} else if (edge < sun_size + 2.0) {
		c = disc_low;
	}
	float f = flash * (0.16 + exp(-length((p - bolt) * vec2(1.0, 1.2)) / 170.0));
	float k = f * 5.0 + (b - 0.47) * 0.8;
	if (k > 0.9) {
		c = max(c, cold[int(clamp(floor(k + 0.5), 0.0, 5.0))]);
	}
	COLOR = vec4(c, 1.0);
}
