shader_type canvas_item;
render_mode unshaded;
// Turns any painted background layer into a silhouette for a boss fight. Four colours from dark to haze,
// a burning edge towards the sun, and a white edge towards lightning while the rest goes black.
uniform vec3 shade[4] : source_color;
uniform vec3 rim : source_color = vec3(1.0, 0.7, 0.4);
uniform vec3 rim_cold : source_color = vec3(0.85, 0.94, 1.0);
uniform float dark_at = 0.15;    // Paint this dark gets the first colour ...
uniform float light_at = 0.75;   // ... and paint this light the last one.
uniform vec2 sun = vec2(392.0, 214.0);
uniform float sun_power = 1.0;
uniform vec2 bolt = vec2(0.0);
uniform float flash = 0.0;
uniform float rims = 1.0;        // Less for thin things close by, or every reed would glitter.
// Reeds and branches lean with the wind. Fronts of wind: x on screen, direction, power.
uniform float sway = 0.0;        // How far the tops move in a full storm, in pixels. 0 for things that stand firm.
uniform float sway_foot = 306.0; // Nothing below this line of the picture moves.
uniform float wind = 0.0;
uniform vec3 front_a = vec3(0.0);
uniform vec3 front_b = vec3(0.0);
uniform float show = 1.0;
uniform float haze = 0.0;        // Lifts everything towards the haze, from the ground up.
uniform float haze_from = 190.0;  // It begins here on the picture ...
uniform float haze_to = 285.0;    // ... and is thickest here.
uniform vec3 wipe = vec3(0.0, 0.0, -1.0);
const float BAYER[16] = {0.0, 0.5, 0.125, 0.625, 0.75, 0.25, 0.875, 0.375, 0.1875, 0.6875, 0.0625, 0.5625, 0.9375, 0.4375, 0.8125, 0.3125};

float gust(float x, vec3 front) {
	float behind = (front.x - x) * front.y;
	return front.y * front.z * smoothstep(-10.0, 22.0, behind) * (1.0 - smoothstep(60.0, 190.0, behind));
}

void fragment() {
	vec2 p = floor(SCREEN_UV / SCREEN_PIXEL_SIZE);
	vec4 t = COLOR;
	vec2 uv = UV;
	if (sway > 0.0) {
		float high = clamp((sway_foot - UV.y / TEXTURE_PIXEL_SIZE.y) / 76.0, 0.0, 1.0);
		float lean = -wind * (0.72 + 0.28 * sin(TIME * 2.1 + p.x * 0.021)) + 0.1 * sin(TIME * 0.9 + p.x * 0.013) * (1.0 - wind);
		lean += (gust(p.x, front_a) + gust(p.x, front_b)) * 1.2 + sin(TIME * 19.0 + p.x * 0.17) * 0.09 * wind;
		uv.x -= round(lean * sway * high * high) * TEXTURE_PIXEL_SIZE.x;
		t = textureLod(TEXTURE, uv, 0.0);
	}
	ivec2 cell = ivec2(mod(p, 4.0));
	float b = BAYER[cell.y * 4 + cell.x];
	if (wipe.z > 0.0 && length(p - wipe.xy) + b * 34.0 < wipe.z) {  // The evening comes back from here.
		discard;
	}
	if (t.a < 0.5 || b >= show) {
		discard;
	}
	float l = dot(t.rgb, vec3(0.3, 0.55, 0.15));
	float v = clamp((l - dark_at) / (light_at - dark_at), 0.0, 1.0);
	float y = UV.y / TEXTURE_PIXEL_SIZE.y;
	float glow = haze * (0.36 + 0.64 * exp(-abs(p.x - sun.x) / 150.0));  // It only burns around the sun.
	v = mix(v * 0.55, glow, smoothstep(haze_from, haze_to, y));  // The painted haze has its own dithering. This hides it.
	v = mix(v, v * 0.35, min(1.0, flash * 1.3));
	vec3 c = shade[int(clamp(floor(v * 3.0 + 0.5 + (b - 0.47) * 0.5), 0.0, 3.0))];
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec2 d = sun - p;
	float side = sign(d.x);
	float open_side = 1.0 - step(0.5, textureLod(TEXTURE, uv + vec2(side * px.x, 0.0), 0.0).a);
	float open_top = 1.0 - step(0.5, textureLod(TEXTURE, uv - vec2(0.0, px.y), 0.0).a);
	float edge = max(open_side, open_top * step(0.0, -d.y + 60.0));
	if (edge * sun_power * exp(-length(d) / 130.0) > 0.18 + b * 0.35) {
		c = rim;
	}
	if (flash > 0.02) {
		vec2 e = bolt - p;
		float cut = 1.0 - step(0.5, textureLod(TEXTURE, uv + vec2(sign(e.x) * px.x, 0.0), 0.0).a);
		if (max(cut, open_top) * flash * rims * (0.25 + exp(-length(e) / 200.0)) > 0.16 + b * 0.3) {
			c = rim_cold;
		}
	}
	COLOR = vec4(c, 1.0);
}
