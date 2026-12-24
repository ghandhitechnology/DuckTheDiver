shader_type canvas_item;
render_mode unshaded;
// Draws The Good Boy as one plain shape, like the duck: a dark outline, a sunlit edge and a hit flash.
// On top of that he can be wet, and lit from one side by a bus.
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec4 outline : source_color = vec4(0.05, 0.06, 0.11, 1.0);
uniform vec4 rim : source_color = vec4(1.0, 0.89, 0.68, 1.0);
uniform float rim_amount = 0.5;
uniform vec4 flash : source_color = vec4(1.0, 0.98, 0.9, 1.0);
uniform float flash_amount = 0.0;
uniform float fade = 1.0;
uniform float wet = 0.0;       // Rain makes his coat a little darker and colder.
uniform float lamp = 0.0;      // Light from a bus: how much, and from which side. Below 0 is the left.
uniform vec4 lamp_color : source_color = vec4(1.0, 0.83, 0.42, 1.0);

float solid(vec2 uv) {
	return step(0.4, textureLod(screen_texture, uv, 0.0).a);
}

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec4 c = textureLod(screen_texture, SCREEN_UV, 0.0);
	if (c.a > 0.4) {
		vec3 col = c.rgb / max(c.a, 0.001);
		col *= mix(vec3(1.0), vec3(0.84, 0.88, 0.99), wet);
		float right = solid(SCREEN_UV + vec2(px.x, 0.0));
		float above = solid(SCREEN_UV - vec2(0.0, px.y));
		float lit = max(1.0 - above, (1.0 - right) * 0.8);
		col = mix(col, max(col, rim.rgb), lit * rim_amount * (1.0 - 0.4 * wet) * step(0.3, col.r));  // Never on his nose.
		if (abs(lamp) > 0.01) {
			float edge = 1.0 - solid(SCREEN_UV + vec2(sign(lamp) * px.x * 2.0, 0.0));
			col = mix(col, col * lamp_color.rgb * 1.12, abs(lamp) * 0.3);
			col = mix(col, max(col, lamp_color.rgb), edge * min(1.0, abs(lamp)) * 0.7 * step(0.3, c.r));
		}
		COLOR = vec4(mix(col, flash.rgb, flash_amount), fade);
	} else {
		float near = max(max(solid(SCREEN_UV + vec2(px.x, 0.0)), solid(SCREEN_UV - vec2(px.x, 0.0))),
				max(solid(SCREEN_UV + vec2(0.0, px.y)), solid(SCREEN_UV - vec2(0.0, px.y))));
		COLOR = vec4(outline.rgb, near * outline.a * fade);
	}
}
