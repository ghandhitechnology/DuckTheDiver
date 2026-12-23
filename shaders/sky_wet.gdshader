shader_type canvas_item;
render_mode unshaded;
// A wet street. It mirrors what stands on it, but only where water lies: a few puddles on a dry
// evening, nearly everywhere in the rain.
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D air : repeat_enable, filter_linear;
uniform float surface = 290.0;  // Where the street is on the screen.
uniform float corner_x = 0.0;
uniform float wet = 0.0;        // 0 is a dry evening, 1 heavy rain.
uniform vec3 shine : source_color = vec3(0.8, 0.7, 0.68);
const float BAYER[16] = {0.0, 0.5, 0.125, 0.625, 0.75, 0.25, 0.875, 0.375, 0.1875, 0.6875, 0.0625, 0.5625, 0.9375, 0.4375, 0.8125, 0.3125};

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec2 p = floor(SCREEN_UV / px);
	float below = p.y - surface;
	float x = p.x + corner_x;
	float lies = texture(air, vec2(x * 0.0021, 0.37)).g * 0.75 + texture(air, vec2(x * 0.011, 0.71)).g * 0.25;
	float reach = mix(10.0, 46.0, wet) * smoothstep(0.5 - wet * 0.32, 0.6 - wet * 0.2, lies);
	if (below < 1.0 || below > reach) {
		discard;
	}
	ivec2 cell = ivec2(mod(vec2(x, p.y), 4.0));
	float grain = BAYER[cell.y * 4 + cell.x];
	float edge = below / reach;
	float run = texture(air, vec2(x * 0.02 + TIME * 0.02, below * 0.06 - TIME * (0.03 + 0.2 * wet))).g - 0.5;
	vec2 from = vec2(p.x + floor(run * (3.0 + 9.0 * wet) + 0.5), surface - below * mix(4.6, 1.7, wet) - 2.0);
	// Drops make rings.
	float drop = texture(air, vec2(x * 0.031, floor(TIME * 9.0) * 0.137 + below * 0.05)).g;
	vec3 mirror = textureLod(screen_texture, (from + 0.5) * px, 0.0).rgb;
	vec3 c = mirror * mix(vec3(0.72, 0.76, 0.88), vec3(0.95, 0.98, 1.08), wet) + vec3(0.015, 0.02, 0.05);
	c = mix(c, shine, step(0.7, drop) * wet * 0.4 + (below < 2.0 ? 0.22 : 0.0));
	float a = (0.86 - 0.62 * edge * edge) * mix(0.85, 1.0, wet);
	COLOR = vec4(c, floor(a * 6.0 + grain) / 6.0);
}
