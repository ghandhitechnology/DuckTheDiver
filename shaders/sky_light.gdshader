shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// The last sun, low between the houses. On the front of a house it makes long bars of light, with cold
// shadow between them, that slide along as you walk. In the open air you only just see the same bars,
// where the dust catches them. Adds light and takes light away in one go.
uniform sampler2D air : repeat_enable, filter_linear;
uniform vec2 corner;
uniform vec2 spot;               // Where this picture begins, in the room.
uniform vec3 warm : source_color = vec3(1.0, 0.66, 0.42);
uniform float sun = 1.0;
uniform float shade = 0.0;       // How dark it is between the bars. 0 is the open air.
uniform float glow = 0.07;
uniform float ground = 300.0;    // The street is the last place the sun reaches.
uniform float indoors = 0.0;
uniform vec3 shaft = vec3(320.0, 0.0, 90.0);  // One beam from the open clouds: where, how strong, how wide.
const float BAYER[16] = {0.0, 0.5, 0.125, 0.625, 0.75, 0.25, 0.875, 0.375, 0.1875, 0.6875, 0.0625, 0.5625, 0.9375, 0.4375, 0.8125, 0.3125};
varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec2 q = floor(at + spot);
	vec2 p = q - corner;
	ivec2 cell = ivec2(mod(q, 4.0));
	float grain = BAYER[cell.y * 4 + cell.x];
	vec2 w = q - corner * 0.2;
	float across = w.x * 0.36 + w.y * 0.93;
	float along = w.x * 0.93 - w.y * 0.36;
	float bars = texture(air, vec2(across * 0.0031, 0.13)).g * 0.62 + texture(air, vec2(across * 0.0112, 0.61)).g * 0.38;
	float gaps = texture(air, vec2(along * 0.0013 + TIME * 0.002, across * 0.0004)).r;
	float deep = smoothstep(ground - 460.0, ground, q.y);
	float light = smoothstep(0.51, 0.56, bars) * (0.4 + 0.8 * smoothstep(0.3, 0.6, gaps)) * sun * (1.0 - 0.6 * deep) * (1.0 - 0.75 * indoors);
	float dark = shade * (0.5 + 0.5 * deep) * (1.0 - clamp(light * 1.4, 0.0, 1.0)) + indoors * 0.07;
	light *= glow;
	vec3 tone = warm;
	if (shaft.y > 0.0) {  // The clouds have opened.
		float from = shaft.x + (ground - q.y) * 0.3;
		float off = (p.x - from) / (shaft.z * (0.75 + 0.25 * p.y / 360.0));
		float strands = texture(air, vec2(off * 0.21 + 0.3, TIME * 0.006)).g * 0.6 + texture(air, vec2(off * 0.63, 0.5 - TIME * 0.011)).g * 0.4;
		float beam = smoothstep(1.0, 0.35, abs(off)) * (0.35 + 1.3 * smoothstep(0.35, 0.68, strands)) * shaft.y;
		beam *= smoothstep(-40.0, 60.0, p.y) * smoothstep(ground + 26.0, ground, q.y);
		beam *= mix(0.55, 1.3, clamp(p.y / 300.0, 0.0, 1.0));
		tone = mix(warm, vec3(1.0, 0.84, 0.6), clamp(beam, 0.0, 1.0));
		light += beam * 0.26;
		// It lies on the street like a carpet.
		light += shaft.y * 0.2 * smoothstep(1.3, 0.3, abs(off)) * smoothstep(3.0, 0.0, abs(q.y - ground - 1.0));
		dark *= 1.0 - 0.8 * min(beam, 1.0);
	}
	light = floor(light * 34.0 + grain) / 34.0;
	dark = floor(dark * 22.0 + grain) / 22.0;
	// What is bright already gets no brighter, or the sky would burn out.
	COLOR = vec4(tone * light, 1.0 - (1.0 - dark) * (1.0 - light));
}
