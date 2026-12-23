shader_type canvas_item;
render_mode unshaded;
// What the black rain leaves on ground and roofs: a dark film that runs down in streaks and dries later. Where
// the umbrella keeps it off, the ground stays as it was. Afterwards every wet edge catches the light.
uniform sampler2D noise : repeat_enable, filter_nearest;
uniform sampler2D map : filter_nearest, repeat_disable;
uniform vec2 plan = vec2(0.0, 1.0);
uniform vec2 corner = vec2(0.0);
uniform float wet = 0.0;
uniform float gleam = 0.0;
uniform vec3 dry = vec3(-9999.0, 0.0, 0.0);  // x and y in the world, and how wide.
uniform vec3 ink : source_color = vec3(0.025, 0.04, 0.045);
uniform vec3 sky : source_color = vec3(0.7, 0.7, 0.5);

float hash(float x) {
	return fract(sin(x * 91.17) * 4375.85);
}

void fragment() {
	vec2 s = floor(SCREEN_UV / SCREEN_PIXEL_SIZE);
	vec2 w = s + corner;
	vec4 at = texelFetch(map, ivec2(int(clamp((w.x - plan.x) / 4.0, 0.0, plan.y - 1.0)), 0), 0);
	float down = w.y - at.r;
	if (at.b <= 0.0 || down < 0.0 || down > min(at.b, 38.0)) {
		discard;
	}
	float x = floor(w.x);
	float patches = texture(noise, vec2(x * 0.0043, 0.31)).r * 0.55 + texture(noise, vec2(x * 0.021, 0.77)).r * 0.45;
	float much = clamp(wet * 1.7 - (1.0 - patches) * 0.75, 0.0, 1.0);
	if (dry.z > 0.0 && abs(w.y - dry.y) < 90.0) {
		much *= smoothstep(dry.z, dry.z + 7.0, abs(w.x - dry.x));
	}
	float thread = hash(x) * hash(floor(x / 3.0) + 7.0);
	float reach = much * (3.0 + 7.0 * smoothstep(0.35, 0.7, patches) + 30.0 * smoothstep(0.42, 0.9, thread));
	if (down > reach || much <= 0.02) {
		discard;
	}
	float shine = step(down, 0.5) * step(0.52, texture(noise, vec2(x * 0.017 + TIME * 0.021, 0.13)).r);
	float spark = step(down, 0.5) * step(0.985 - 0.05 * gleam, hash(x + floor(TIME * 1.6 + hash(x) * 9.0) * 13.0)) * gleam;
	COLOR = vec4(mix(ink, sky, max(shine * 0.62, spark)), mix(0.86, 0.3, down / max(reach, 1.0)) * smoothstep(0.0, 0.25, much));
	if (spark > 0.0) {
		COLOR = vec4(1.0, 0.95, 0.8, 0.95);
	}
}
