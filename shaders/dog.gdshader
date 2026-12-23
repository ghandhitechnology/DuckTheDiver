shader_type canvas_item;
render_mode unshaded;
// Turns The Good Boy's parts into pixels. Red is how light he is, green is what it is made of and
// blue is how grey it has gone. See tools/make_dog_art.py. The dots stay with him when he moves.
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D coats : repeat_disable, filter_nearest;
uniform vec4 outline : source_color = vec4(0.05, 0.06, 0.11, 1.0);
uniform vec4 rim : source_color = vec4(1.0, 0.86, 0.66, 1.0);
uniform float rim_amount = 0.36;
uniform vec4 flash : source_color = vec4(1.0, 0.98, 0.9, 1.0);
uniform float flash_amount = 0.0;
uniform float fade = 1.0;
uniform vec2 anchor = vec2(0.0);
uniform float wet = 0.0;       // Rain makes his coat darker and flat, with bright points in it.
uniform float lamp = 0.0;      // Light from a bus: how much, and from which side. Below 0 is the left.
uniform vec4 lamp_color : source_color = vec4(1.0, 0.83, 0.42, 1.0);
const float BAYER[16] = {0.0, 0.5, 0.125, 0.625, 0.75, 0.25, 0.875, 0.375, 0.1875, 0.6875, 0.0625, 0.5625, 0.9375, 0.4375, 0.8125, 0.3125};
const float ROWS = 7.0;

float solid(vec2 uv) {
	return step(0.4, textureLod(screen_texture, uv, 0.0).a);
}

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec4 c = textureLod(screen_texture, SCREEN_UV, 0.0);
	if (c.a > 0.4) {
		c.rgb /= max(c.a, 0.001);
		ivec2 cell = ivec2(mod(floor(SCREEN_UV / px) - anchor, 4.0));
		float dots = BAYER[cell.y * 4 + cell.x];
		float kind = floor(c.g * 255.0 / 16.0 + 0.5);
		float fur = step(kind, 0.5);
		float tone = c.r * 1.275 - wet * 0.01 * fur;
		float right = solid(SCREEN_UV + vec2(px.x, 0.0));
		float above = solid(SCREEN_UV - vec2(0.0, px.y));
		if (abs(lamp) > 0.01) {  // It reaches a few pixels in from the edge that faces it.
			float side = sign(lamp);
			float open = 0.0;
			for (int i = 1; i <= 5; i++) {
				open += 1.0 - solid(SCREEN_UV + vec2(side * float(i) * 1.6, -float(i) * 0.5) * px);
			}
			tone += abs(lamp) * (0.05 + 0.34 * open / 5.0);
		}
		float step_no = clamp(floor(tone * 7.0 + (dots - 0.5) * 0.55 + 0.5), 0.0, 7.0);
		float row = fur * step(dots * 0.9 + 0.05, c.b) > 0.5 ? ROWS - 1.0 : kind;
		vec3 col = textureLod(coats, vec2((step_no + 0.5) / 8.0, (row + 0.5) / ROWS), 0.0).rgb;
		col = mix(col, col * vec3(0.78, 0.86, 1.0), wet * 0.18 * fur);
		float lit = max(1.0 - above, (1.0 - right) * 0.8);
		col = mix(col, max(col, rim.rgb), lit * rim_amount);
		if (abs(lamp) > 0.01) {
			float edge = 1.0 - solid(SCREEN_UV + vec2(sign(lamp) * px.x, 0.0));
			col = mix(col, max(col, lamp_color.rgb), edge * min(1.0, abs(lamp)) * 0.8);
			col = mix(col, col * lamp_color.rgb * 1.25, abs(lamp) * 0.35);
		}
		COLOR = vec4(mix(col, flash.rgb, flash_amount), fade);
	} else {
		float near = max(max(solid(SCREEN_UV + vec2(px.x, 0.0)), solid(SCREEN_UV - vec2(px.x, 0.0))),
				max(solid(SCREEN_UV + vec2(0.0, px.y)), solid(SCREEN_UV - vec2(0.0, px.y))));
		COLOR = vec4(outline.rgb, near * outline.a * fade);
	}
}
