shader_type canvas_item;
render_mode unshaded;
// Flattens whatever is drawn into one dark shape that fades pixel by pixel. For a boss's shadow on the mist.
uniform vec3 tint : source_color = vec3(0.03, 0.06, 0.1);
uniform vec3 hem : source_color = vec3(0.1, 0.16, 0.22);
uniform float show = 1.0;
uniform float low = 300.0;       // It dissolves into the mist towards this line.
const float BAYER[16] = {0.0, 0.5, 0.125, 0.625, 0.75, 0.25, 0.875, 0.375, 0.1875, 0.6875, 0.0625, 0.5625, 0.9375, 0.4375, 0.8125, 0.3125};

void fragment() {
	vec2 p = floor(SCREEN_UV / SCREEN_PIXEL_SIZE);
	ivec2 cell = ivec2(mod(p, 4.0));
	float b = BAYER[cell.y * 4 + cell.x];
	float a = show * COLOR.a * (1.0 - 0.75 * smoothstep(low - 90.0, low, p.y));
	if (COLOR.a < 0.05 || b >= a) {
		discard;
	}
	if (COLOR.r > 0.95 && COLOR.g < 0.05) {  // Pure red stands for an eye.
		COLOR = vec4(1.0, 0.72, 0.36, 1.0);
	} else {
		COLOR = vec4(b * 0.6 + 0.2 > a ? hem : tint, 1.0);
	}
}
