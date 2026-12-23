shader_type canvas_item;
// A house further away: the evening air lies between you and it, thickest over the water.
uniform vec4 air : source_color = vec4(0.79, 0.62, 0.42, 1.0);
uniform float amount = 0.4;
uniform float low = 0.4;     // How much thicker it gets at the bottom of the picture.
const float BAYER[16] = {0.0, 0.5, 0.125, 0.625, 0.75, 0.25, 0.875, 0.375, 0.1875, 0.6875, 0.0625, 0.5625, 0.9375, 0.4375, 0.8125, 0.3125};

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	ivec2 cell = ivec2(mod(FRAGCOORD.xy, 4.0));
	float a = amount + low * smoothstep(0.2, 0.75, UV.y);
	a = floor(clamp(a, 0.0, 1.0) * 10.0 + BAYER[cell.y * 4 + cell.x]) / 10.0;
	COLOR = vec4(mix(c.rgb, air.rgb, a), c.a);
}
