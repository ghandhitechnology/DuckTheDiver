shader_type canvas_item;
render_mode unshaded;
// Hundreds of small things in the air, moved by the graphics card so that they cost the game nothing.
// Every one of them is a square that carries four random numbers in its colour and its first place in
// its corner points. scripts/sky_swarm.gd builds them.
uniform int kind = 0;        // 0 leaf, 1 dust, 2 seed, 3 firefly, 4 rain, 5 flock, 6 lone bird, 7 bat
uniform vec2 corner;         // The top left corner of the screen in the room.
uniform float gone = 0.0;    // How far the wind has blown so far, in pixels.
uniform float amount = 1.0;  // How many of them there are, from none to all.
uniform float near = 1.0;    // Rain: how close this layer is.
uniform vec2 start;          // Flock: where it takes off, on the screen.
uniform float age = 0.0;     // Flock: seconds since then.
uniform float ground = 300.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec3 tones[5];
varying flat vec4 ink;
varying vec2 cell;

vec2 path(float t) {
	return start + vec2(-24.0 * t + 96.0 * sin(t * 0.55), -104.0 * (1.0 - exp(-t * 0.5)) - 34.0 * sin(t * 0.71 + 0.6) - 1.2 * t);
}

void vertex() {
	vec2 r = VERTEX / vec2(640.0, 360.0);
	vec4 q = COLOR;
	vec2 at = vec2(-99.0);
	vec2 size = vec2(12.0);
	float look = 0.0;
	float row = 0.0;
	ink = tint;
	float wave = q.g * 6.2832;
	if (kind == 0) {
		float d = 0.65 + 0.9 * q.r;
		at = mod(r * vec2(720.0, 430.0) - corner * d + vec2(-gone * d * (0.8 + 0.5 * q.b) + sin(TIME * 1.1 + wave) * 16.0, TIME * 24.0 * d), vec2(720.0, 430.0)) - 40.0;
		look = mod(TIME * (2.0 + 4.0 * q.b) + q.a * 8.0, 8.0);
		ink.rgb = tones[int(q.a * 4.99)] * (0.75 + 0.3 * q.r);
	} else if (kind == 1) {
		float d = 0.5 + q.r;
		at = mod(r * vec2(640.0, 360.0) - corner * 0.75 * d + vec2(-gone * 0.4 * d, sin(TIME * 0.7 + wave) * 9.0 + TIME * 2.0), vec2(640.0, 360.0));
		row = 4.0;
		look = step(0.62, q.r);
		ink.a *= 0.12 + 0.3 * abs(sin(TIME * 0.9 + wave));
	} else if (kind == 2) {
		float d = 0.7 + 0.7 * q.r;
		at = mod(r * vec2(720.0, 420.0) - corner * d + vec2(-gone * d * 1.3, sin(TIME * 0.5 + wave) * 26.0 - TIME * 5.0), vec2(720.0, 420.0)) - 40.0;
		row = 4.0;
		look = 2.0;
		ink.a *= 0.5 + 0.4 * q.b;
	} else if (kind == 3) {
		at.x = mod(r.x * 900.0 + sin(TIME * 0.31 + wave) * 34.0 + sin(TIME * 0.83 + q.b * 9.0) * 12.0 - corner.x, 900.0) - 130.0;
		at.y = ground - 14.0 - r.y * 74.0 + sin(TIME * 0.47 + q.a * 7.0) * 13.0 - corner.y;
		row = 4.0;
		look = 3.0;
		ink.a *= smoothstep(0.1, 0.9, sin(TIME * (0.7 + 0.6 * q.r) + wave));
	} else if (kind == 4) {
		float d = near * (0.85 + 0.3 * q.r);
		at = mod(r * vec2(760.0, 420.0) - corner * d + vec2(-330.0, 690.0) * d * TIME, vec2(760.0, 420.0)) - 40.0;
		size = vec2(16.0, 24.0);
		row = 2.5;  // In steps of 24.
		look = near > 0.9 ? 0.0 : near > 0.6 ? 1.0 : 2.0;
		ink.a *= 0.6 + 0.4 * q.b;
	} else if (kind == 5) {
		float t = age - q.r * 2.2 - q.a * 0.4;
		float wide = 16.0 + 40.0 * smoothstep(0.0, 4.0, t) + 16.0 * sin(t * 0.8);
		float a = wave + TIME * (0.5 + 0.5 * q.b);
		at = path(t) + vec2(cos(a), sin(a) * 0.42) * wide * (0.25 + 0.75 * r.x) + vec2(sin(t * 0.9 + r.y * 5.0) * 18.0, 0.0);
		at = mix(start + vec2((r.x - 0.5) * 46.0, 0.0), at, smoothstep(0.0, 1.6, t));
		row = 1.0;
		look = mod(TIME * (8.0 + 3.0 * q.b) + q.a * 8.0, 8.0);
		if (sin(TIME * 0.9 + wave) > 0.72 && t > 3.0) {
			look = 1.0;  // Gliding for a moment.
		}
		ink.a *= step(0.0, t);
	} else if (kind == 6) {
		at.x = mod(r.x * 2400.0 - TIME * (15.0 + 9.0 * q.r) - corner.x * 0.12, 2400.0) - 60.0;
		at.y = 24.0 + r.y * 120.0 + sin(TIME * 0.4 + wave) * 10.0 - corner.y * 0.06;
		row = 2.0;
		look = sin(TIME * 0.7 + wave) > 0.0 ? mod(TIME * 6.0 + q.a * 8.0, 8.0) : 0.0;
	} else {
		float a = TIME * (0.8 + 0.7 * q.r) + wave;
		at.x = mod(r.x * 760.0 + sin(a) * 90.0 + sin(a * 2.7) * 28.0 - corner.x * 0.5, 760.0) - 60.0;
		at.y = 180.0 - (520.0 + 330.0 * r.y + corner.y) * 0.5 + cos(a * 1.9) * 34.0 + sin(a * 5.1) * 7.0;
		row = 3.0;
		look = mod(TIME * 13.0 + q.a * 8.0, 8.0);
	}
	if (fract(q.b * 7.13 + q.a * 3.7) > amount) {
		at = vec2(-999.0);
	}
	VERTEX = floor(at) + UV * size;
	cell = kind == 4 ? (vec2(floor(look), 0.0) + UV) * size + vec2(0.0, 60.0) : (vec2(floor(look), row) + UV) * size;
	COLOR = vec4(1.0);
}

void fragment() {
	COLOR = vec4(ink.rgb, ink.a * texelFetch(TEXTURE, ivec2(cell), 0).a);
}
