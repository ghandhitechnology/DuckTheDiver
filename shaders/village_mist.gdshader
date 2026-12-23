shader_type canvas_item;
render_mode unshaded;
// Evening mist over the water, in long flat veils that drift. World pixels, so it stays where it is when
// the camera moves.
uniform sampler2D noise : repeat_enable, filter_nearest;
uniform vec4 tint : source_color = vec4(0.98, 0.8, 0.55, 1.0);
uniform vec2 corner = vec2(0.0);
uniform float level = 312.0;   // The water, in the world.
uniform float high = 90.0;     // How far up it reaches.
uniform float strength = 0.4;
uniform float blown = 0.0;
uniform float near = 1.0;      // Nearer veils slide faster.
const float BAYER[16] = {0.0, 0.5, 0.125, 0.625, 0.75, 0.25, 0.875, 0.375, 0.1875, 0.6875, 0.0625, 0.5625, 0.9375, 0.4375, 0.8125, 0.3125};

void fragment() {
	vec2 at = floor(UV * vec2(640.0, 360.0));
	float up = level - (at.y + corner.y);
	float x = at.x + corner.x * near - blown;
	float n = texture(noise, vec2(x * 0.0012 + TIME * 0.004, up * 0.011 + TIME * 0.003)).r * 0.6
			+ texture(noise, vec2(x * 0.0041 - TIME * 0.006, up * 0.026)).r * 0.4;
	float a = smoothstep(0.4, 0.72, n) * smoothstep(high, 0.0, up) * smoothstep(-26.0, 6.0, up) * strength;
	ivec2 cell = ivec2(mod(FRAGCOORD.xy, 4.0));
	COLOR = vec4(tint.rgb, floor(a * 9.0 + BAYER[cell.y * 4 + cell.x] * 0.8) / 9.0);
}
