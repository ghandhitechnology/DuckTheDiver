shader_type canvas_item;
render_mode unshaded;
// Draws a whole character as one shape: dark outline, sunlit edge and hit flash.
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec4 outline : source_color = vec4(0.035, 0.09, 0.12, 1.0);
uniform vec4 rim : source_color = vec4(1.0, 0.86, 0.6, 1.0);
uniform float rim_amount = 0.5;
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float flash_amount = 0.0;
uniform float fade = 1.0;

float solid(vec2 uv) {
	return step(0.4, textureLod(screen_texture, uv, 0.0).a);
}

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec4 c = textureLod(screen_texture, SCREEN_UV, 0.0);
	float me = step(0.4, c.a);
	if (me > 0.5) {
		c.rgb /= max(c.a, 0.001);
		float right = solid(SCREEN_UV + vec2(px.x, 0.0));
		float above = solid(SCREEN_UV - vec2(0.0, px.y));
		float lit = max(1.0 - above, (1.0 - right) * 0.8);
		c.rgb = mix(c.rgb, max(c.rgb, rim.rgb), lit * rim_amount);
		c.rgb = mix(c.rgb, flash.rgb, flash_amount);
		COLOR = vec4(c.rgb, fade);
	} else {
		float near = max(max(solid(SCREEN_UV + vec2(px.x, 0.0)), solid(SCREEN_UV - vec2(px.x, 0.0))),
				max(solid(SCREEN_UV + vec2(0.0, px.y)), solid(SCREEN_UV - vec2(0.0, px.y))));
		COLOR = vec4(outline.rgb, near * outline.a * fade);
	}
}
