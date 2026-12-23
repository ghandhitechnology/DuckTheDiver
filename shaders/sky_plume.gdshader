shader_type canvas_item;
render_mode unshaded;
// The light that has been rising from the broken tower for thirty years.
uniform sampler2D air : repeat_enable, filter_linear;
uniform vec3 color;
uniform vec2 mouth;
uniform float strength = 1.0;
const float BAYER[16] = {0.0, 0.5, 0.125, 0.625, 0.75, 0.25, 0.875, 0.375, 0.1875, 0.6875, 0.0625, 0.5625, 0.9375, 0.4375, 0.8125, 0.3125};

void fragment() {
	vec2 p = floor(UV * vec2(640.0, 360.0));
	float up = mouth.y - p.y;  // How far above the mouth.
	if (up < -70.0) {
		discard;
	}
	ivec2 cell = ivec2(mod(p, 4.0));
	float f = clamp(up / 150.0, 0.0, 1.6);
	float bend = -46.0 * f * f + (texture(air, vec2(0.2, p.y * 0.0022 + TIME * 0.007)).g - 0.5) * 44.0 * f;
	float wide = 15.0 + 34.0 * f + 10.0 * (texture(air, vec2(0.7, p.y * 0.004 + TIME * 0.012)).g - 0.5);
	float x = (p.x - mouth.x - bend) / wide;
	float curl = texture(air, vec2(x * 0.13 + 0.5, p.y * 0.0036 + TIME * 0.013)).r * 0.6 + texture(air, vec2(x * 0.3, p.y * 0.009 + TIME * 0.021)).g * 0.4;
	float a = exp(-x * x * 2.2) * (0.3 + 1.1 * smoothstep(0.3, 0.75, curl)) * strength;
	a *= 0.62 * smoothstep(1.5, 0.25, f) * (0.9 + 0.1 * sin(TIME * 0.7));
	COLOR = vec4(color, floor(a * 6.0 + BAYER[cell.y * 4 + cell.x] * 0.95) / 6.0 * 0.62);
}
