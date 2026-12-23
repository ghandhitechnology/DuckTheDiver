shader_type canvas_item;
render_mode unshaded;
// The sky itself: the colours of the hour, stars, sunbeams, and a ceiling of clouds that runs away
// to the horizon, so you can see how big it is. Everything is mixed by dithering, never by blurring.
uniform sampler2D air : repeat_enable, filter_linear;      // red heaped, green torn, blue thin
uniform sampler2D stars : repeat_enable, filter_nearest;
uniform vec3 sky[12];
uniform vec3 cloud[8];
uniform vec3 sun_color;
uniform vec3 star_color;
uniform vec3 wrong_color;
uniform vec2 sun = vec2(430.0, 268.0);  // Where it went down, in screen pixels.
uniform vec2 plume = vec2(330.0, 90.0); // Where the light of the plant meets the clouds.
uniform float climb = 0.0;   // How high up you are, in pixels.
uniform float slide = 0.0;   // How far to the side, as the sky sees it.
uniform float low = 1.0;     // 1 on the street, where the air is warm, 0 high up.
uniform float drift = 0.0;   // How far the wind has carried the clouds.
uniform float cover = 0.42;  // 0 is a clear sky, 1 a closed one.
uniform float beams = 1.0;
uniform float starlight = 1.0;
uniform float wrong = 1.0;
uniform float flash = 0.0;   // Lightning behind the plant.
uniform float flash_x = 300.0;
uniform vec2 moon = vec2(540.0, -80.0);  // Its middle, on the screen.
uniform vec3 tear = vec3(320.0, 90.0, 0.0);  // Where the clouds open, and how far.
const float BAYER[16] = {0.0, 0.5, 0.125, 0.625, 0.75, 0.25, 0.875, 0.375, 0.1875, 0.6875, 0.0625, 0.5625, 0.9375, 0.4375, 0.8125, 0.3125};

void fragment() {
	vec2 p = floor(UV * vec2(640.0, 360.0));
	ivec2 cell = ivec2(mod(p, 4.0));
	float grain = BAYER[cell.y * 4 + cell.x] - 0.47;
	float high = sun.y - p.y;                       // Pixels above the horizon.
	vec2 off = vec2((p.x - sun.x) / 640.0, high / 360.0);

	// The colour of the air. The higher you climb, the sooner it turns to night.
	float t = clamp(high / (400.0 - climb * 0.12), 0.0, 1.0);
	float warm = exp(-off.x * off.x * 10.0 - off.y * off.y * 3.0);
	float streak = texture(air, vec2(p.x * 0.0009 + slide * 0.001 + drift * 0.1, p.y * 0.011)).b - 0.5;
	float v = 8.4 * pow(1.0 - t, 1.5) - 0.6 + low * 1.5 + warm * 5.2 + streak * 1.6 * (1.0 - t);

	// Sunbeams that fan out from behind the edge of the world.
	float turn = atan(off.y + 0.04, off.x) / 3.14159;
	float ray = texture(air, vec2(turn * 1.5 + TIME * 0.0012, 0.31)).g * 0.6 + texture(air, vec2(turn * 3.7 - TIME * 0.0016, 0.77)).g * 0.4;
	float reach = length(off * vec2(0.9, 1.0));
	v += (smoothstep(0.42, 0.66, ray) - 0.36) * beams * 2.6 * smoothstep(0.9, 0.25, reach) * smoothstep(0.02, 0.2, reach);
	v += flash * 2.6 * exp(-pow((p.x - flash_x) / 170.0, 2.0)) * (1.0 - t * 0.7);
	int i = int(clamp(floor(v + 0.5 + grain * 0.75), 0.0, 11.0));
	vec3 c = sky[i];

	// Stars come out where it is dark enough.
	vec4 st = texture(stars, (p + floor(vec2(slide * 0.2, -climb * 0.16))) / vec2(512.0, 256.0));
	float night = smoothstep(4.6, 1.6, v) * starlight;
	float blink = 0.75 + 0.25 * sin(TIME * (0.6 + st.g * 1.7) + st.g * 40.0);
	c = mix(c, star_color, floor(st.r * night * blink * 6.0 + 0.4) / 6.0);

	vec2 m = p - moon + 22.0;
	float shine = 0.0;
	if (m.x >= 0.0 && m.y >= 0.0 && m.x < 44.0 && m.y < 44.0) {
		shine = texelFetch(stars, ivec2(m) + ivec2(400, 0), 0).b;
	}
	if (shine > 0.0) {
		c = mix(c, star_color * 1.04, shine * (0.4 + 0.6 * starlight));
	} else {
		float ring = clamp(1.0 - (distance(p, moon) - 20.0) / 52.0, 0.0, 1.0);
		c = mix(c, star_color, floor(ring * ring * 0.3 * starlight * 8.0 + BAYER[cell.y * 4 + cell.x] * 0.97) / 8.0);
	}

	// The ceiling of clouds: a flat sheet far above, seen from below.
	float up = max(off.y + 0.02 + climb * 0.00006, 0.002);
	float far = 1.0 / (up + 0.1);
	vec2 q = vec2((p.x - 320.0 + slide * 0.5) / 360.0 * far, far * 1.15) * 0.16 + vec2(drift * 0.35, -drift);
	float heaps = texture(air, q).r * 0.62 + texture(air, q * 2.3 + vec2(0.3, drift * 0.4)).r * 0.26 + texture(air, q * 5.1).g * 0.12;
	vec2 to_sun = normalize(vec2(sun.x - p.x, 40.0 + high * 0.8)) * vec2(1.0, 1.0);
	vec2 e = q + to_sun * 0.02;
	float ahead = texture(air, e).r * 0.62 + texture(air, e * 2.3 + vec2(0.3, drift * 0.4)).r * 0.26 + texture(air, e * 5.1).g * 0.12;
	float hole = tear.z * smoothstep(210.0, 30.0, length((p - tear.xy) * vec2(1.0, 1.5)) + (heaps - 0.5) * 190.0);
	float thick = heaps - (0.86 - cover * 0.66) - hole * 0.9 - warm * 0.12 * (1.0 - cover);
	float edge = smoothstep(0.0, 0.045, thick) * smoothstep(0.03, 0.14, up);
	if (edge > BAYER[cell.y * 4 + cell.x] * 0.9 + 0.05) {
		float lit = clamp((heaps - ahead) * 11.0, -1.0, 1.0);
		float s = 1.5 + lit * 2.0 - smoothstep(0.04, 0.3, thick) * 1.4 + (1.0 - t) * 1.6 + warm * 1.7;
		s += (1.0 - smoothstep(0.0, 0.09, thick)) * 1.1;
		s += flash * 4.0 * exp(-pow((p.x - flash_x) / 200.0, 2.0)) * smoothstep(0.25, 0.7, heaps);
		s += tear.z * 3.0 * smoothstep(0.02, 0.3, hole) * (1.0 - smoothstep(0.0, 0.25, thick));
		int k = int(clamp(floor(s + 0.5 + grain * 0.75), 0.0, 7.0));
		c = cloud[k];
	}
	// Where the plume touches the clouds, they take on the wrong colour.
	float touch = wrong * exp(-dot((p - plume) * vec2(0.011, 0.02), (p - plume) * vec2(0.011, 0.02)));
	c = mix(c, wrong_color, floor(touch * 0.3 * 10.0 + BAYER[cell.y * 4 + cell.x]) / 10.0);
	c = mix(c, sun_color, floor(smoothstep(0.34, 0.0, reach) * beams * 5.0 + BAYER[cell.y * 4 + cell.x]) / 8.0);
	COLOR = vec4(c, 1.0);
}
