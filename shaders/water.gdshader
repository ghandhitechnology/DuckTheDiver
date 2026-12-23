shader_type canvas_item;
render_mode unshaded;
// Mirrors whatever is above the surface, with ripples and a dark, dirty tint.
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D noise : repeat_enable, filter_nearest;
uniform float surface = 0.8;
uniform float world_x = 0.0;
uniform vec4 deep : source_color = vec4(0.03, 0.12, 0.15, 1.0);
uniform float rough = 0.0;  // A storm: the mirror breaks into bands.
uniform vec4 shine : source_color = vec4(0.99, 0.86, 0.6, 1.0);

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	float below = (SCREEN_UV.y - surface) / px.y;
	float x = SCREEN_UV.x / px.x + world_x;
	float n = texture(noise, vec2(x * 0.0045 + TIME * 0.018, below * 0.03 - TIME * 0.03)).r;
	float n2 = texture(noise, vec2(x * 0.011 - TIME * 0.03, below * 0.05)).r;
	float ripple = (n - 0.5) * (2.0 + below * 0.34) * (1.0 + rough * 1.6);
	vec2 uv = vec2(SCREEN_UV.x + floor(ripple + 0.5) * px.x, surface - (below * 1.18 + (n2 - 0.5) * 3.0) * px.y);
	vec3 mirror = textureLod(screen_texture, clamp(uv, vec2(0.0), vec2(1.0)), 0.0).rgb;
	vec3 through = textureLod(screen_texture, SCREEN_UV, 0.0).rgb;
	float d = clamp(below / 62.0, 0.0, 1.0);
	vec3 col = mix(mirror * vec3(0.72, 0.84, 0.86), deep.rgb, 0.2 + d * 0.62);
	if (below < 6.0) {
		col = mix(col, through, 0.42 * (1.0 - below / 6.0));
	}
	// Flat glints that slide along with the ripples.
	float glint = step(0.655 - 0.03 * rough, n2 * 0.6 + n * 0.4) * step(3.0, below) * (1.0 - d);
	col = mix(col, shine.rgb, glint * 0.42);
	if (UV.y * 70.0 < 1.3) {
		col = mix(col, shine.rgb, 0.62);
	}
	COLOR = vec4(col, 1.0);
}
