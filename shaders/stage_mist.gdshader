shader_type canvas_item;
render_mode unshaded;
// Low mist in whole pixels. It thins out in dithered steps and catches the sun and the lightning.
uniform sampler2D noise : repeat_enable, filter_nearest;
uniform vec3 tint : source_color = vec3(0.4, 0.45, 0.48);
uniform vec3 lit : source_color = vec3(0.85, 0.6, 0.4);
uniform vec3 cold : source_color = vec3(0.75, 0.86, 0.94);
uniform float strength = 0.6;
uniform float drift = 0.0;       // Pixels it has moved.
uniform float from = 200.0;      // Nothing above this line ...
uniform float to = 300.0;        // ... and thickest here.
uniform vec2 sun = vec2(392.0, 214.0);
uniform float sun_power = 1.0;
uniform float flash = 0.0;
uniform vec3 wipe = vec3(0.0, 0.0, -1.0);
const float BAYER[16] = {0.0, 0.5, 0.125, 0.625, 0.75, 0.25, 0.875, 0.375, 0.1875, 0.6875, 0.0625, 0.5625, 0.9375, 0.4375, 0.8125, 0.3125};

void fragment() {
	vec2 p = floor(SCREEN_UV / SCREEN_PIXEL_SIZE);
	ivec2 cell = ivec2(mod(p, 4.0));
	float b = BAYER[cell.y * 4 + cell.x];
	if (wipe.z > 0.0 && length(p - wipe.xy) + b * 34.0 < wipe.z) {  // The evening comes back from here.
		discard;
	}
	float q = p.x + drift;
	float n = texture(noise, vec2(q * 0.0017, p.y * 0.0062 + TIME * 0.004)).r * 0.62
			+ texture(noise, vec2(q * 0.0046 + 0.3, p.y * 0.015 - TIME * 0.007)).r * 0.38;
	float a = smoothstep(0.34, 0.74, n) * smoothstep(from, to, p.y) * strength;
	a = clamp((a - 0.22) * 2.6, 0.0, 1.0);  // Solid banks with narrow ragged edges.
	if (a <= b * 0.94 + 0.03) {
		discard;
	}
	vec2 d = p - sun;
	float w = exp(-length(d * vec2(0.7, 1.0)) / 90.0) * sun_power;
	vec3 c = mix(tint, lit, step(0.42 + (b - 0.47) * 0.5, w) * 0.6 + step(0.2 + (b - 0.47) * 0.3, w) * 0.4);
	c = mix(c, cold, floor(clamp(flash, 0.0, 1.0) * 3.0 + b) / 3.0 * 0.6);
	COLOR = vec4(c, 1.0);
}
