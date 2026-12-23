shader_type canvas_item;
render_mode unshaded;
// Rain that falls far away, in thin curtains that wander over the city.
uniform sampler2D air : repeat_enable, filter_linear;
uniform vec3 color;
uniform float amount = 0.0;
uniform float slide = 0.0;
uniform float under = 100.0;      // On a dry evening it only rains under the great cloud,
uniform float everywhere = 0.0;   // and in a storm everywhere.
const float BAYER[16] = {0.0, 0.5, 0.125, 0.625, 0.75, 0.25, 0.875, 0.375, 0.1875, 0.6875, 0.0625, 0.5625, 0.9375, 0.4375, 0.8125, 0.3125};

void fragment() {
	vec2 p = floor(UV * vec2(640.0, 360.0));
	ivec2 cell = ivec2(mod(p, 4.0));
	float x = p.x + slide + p.y * 0.34;
	float veil = texture(air, vec2(x * 0.0016 + TIME * 0.006, 0.4)).g * 0.7 + texture(air, vec2(x * 0.0051 + TIME * 0.011, 0.8)).g * 0.3;
	float thread = texture(air, vec2(x * 0.045 + 0.3, p.y * 0.0035 - TIME * 0.42)).g;
	float a = smoothstep(0.42, 0.66, veil) * (0.35 + 0.9 * smoothstep(0.42, 0.62, thread)) * amount;
	float here = (p.x + (p.y - 150.0) * 0.34 - under) / 78.0;
	a *= smoothstep(40.0, 130.0, p.y) * mix(exp(-here * here) * 1.3, 1.0, everywhere);
	COLOR = vec4(color, floor(a * 5.0 + BAYER[cell.y * 4 + cell.x] * 0.95) / 5.0 * 0.42);
}
