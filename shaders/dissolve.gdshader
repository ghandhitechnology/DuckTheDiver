shader_type canvas_item;
// Hides something pixel by pixel. show is 1 when it is all there and 0 when it is gone.
uniform float show = 1.0;
const float BAYER[16] = {0.0, 0.5, 0.125, 0.625, 0.75, 0.25, 0.875, 0.375, 0.1875, 0.6875, 0.0625, 0.5625, 0.9375, 0.4375, 0.8125, 0.3125};

void fragment() {
	ivec2 cell = ivec2(mod(FRAGCOORD.xy, 4.0));
	if (BAYER[cell.y * 4 + cell.x] >= show) {
		discard;
	}
}
