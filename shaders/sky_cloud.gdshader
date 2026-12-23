shader_type canvas_item;
render_mode unshaded;
// A painted cloud. red: light from the sun, green: light from above, blue: how deep inside, alpha: how thick.
uniform sampler2D painting : repeat_enable, filter_nearest;
uniform sampler2D air : repeat_enable, filter_linear;
uniform vec3 cloud[8];
uniform vec2 size;
uniform vec2 scroll;       // Which pixel of the painting is in the top left corner.
uniform bool repeats = false;
uniform float base = 0.6;  // How bright it is where nothing shines.
uniform float lit = 5.0;   // How much the sun adds.
uniform float solid = 1.0; // 0 has blown away.
uniform float flash = 0.0;
uniform float flash_x = 300.0;
uniform float shimmer = 1.0;
uniform vec2 sun = vec2(430.0, 268.0);
const float BAYER[16] = {0.0, 0.5, 0.125, 0.625, 0.75, 0.25, 0.875, 0.375, 0.1875, 0.6875, 0.0625, 0.5625, 0.9375, 0.4375, 0.8125, 0.3125};

void fragment() {
	vec2 p = floor(UV * vec2(640.0, 360.0));
	vec2 q = p + scroll;
	if (q.y < 0.0 || q.y >= size.y || (!repeats && (q.x < 0.0 || q.x >= size.x))) {
		discard;
	}
	// Its edges boil, very slowly.
	vec2 boil = vec2(texture(air, q * 0.006 + vec2(TIME * 0.004, 0.0)).g, texture(air, q * 0.006 + vec2(0.4, -TIME * 0.005)).g) - 0.5;
	vec4 c = texture(painting, (q + floor(boil * 9.0 * shimmer + 0.5) + 0.5) / size);
	ivec2 cell = ivec2(mod(q, 4.0));
	float grain = BAYER[cell.y * 4 + cell.x];
	if (solid < 0.99) {  // A thin cloud has holes in it, not a see-through skin.
		float worn = texture(air, q * vec2(0.0034, 0.021) + vec2(0.0, TIME * 0.002)).g * 0.7 + texture(air, q * vec2(0.012, 0.06)).g * 0.3;
		c.a -= smoothstep(solid - 0.12, solid + 0.16, worn + 0.08) * 1.2;
	}
	if (c.a < 0.16 + grain * 0.6) {
		discard;
	}
	vec2 away = (p - sun) * vec2(0.0032, 0.0042);
	float s = base + c.r * lit * (0.42 + 0.7 * exp(-dot(away, away))) + c.g * 0.9;
	s += flash * exp(-pow((p.x - flash_x) / 120.0, 2.0)) * (1.5 + c.b * 5.0);
	COLOR = vec4(cloud[int(clamp(floor(s + 0.5 + (grain - 0.47) * 0.8), 0.0, 7.0))], 1.0);
}
