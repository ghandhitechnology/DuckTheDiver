shader_type canvas_item;
render_mode unshaded;
// The clouds that come with the siren. They are a ceiling seen from below, like in shaders/sky.gdshader, and
// roll out over you from the plant on the horizon. Under them only a thin band of sick light is left.
uniform sampler2D air : repeat_enable, filter_linear;  // red heaped, green torn
uniform vec3 cloud[8] : source_color;
uniform vec2 plant = vec2(380.0, 262.0);  // The foot of the chimneys, on the screen. y is the horizon.
uniform float front = 0.0;   // How far they have come: 0 is a clear sky, 1 is all of it.
uniform float back = 0.0;    // How far the sky has opened again, from the sun outwards.
uniform vec2 sun = vec2(452.0, 208.0);
uniform float drift = 0.0;
uniform float slide = 0.0;
const float BAYER[16] = {0.0, 0.5, 0.125, 0.625, 0.75, 0.25, 0.875, 0.375, 0.1875, 0.6875, 0.0625, 0.5625, 0.9375, 0.4375, 0.8125, 0.3125};

float heap(vec2 q) {
	return texture(air, q).r * 0.6 + texture(air, q * 2.3 + vec2(0.3, drift * 0.3)).r * 0.27 + texture(air, q * 5.3).g * 0.13;
}

void fragment() {
	vec2 p = floor(UV * vec2(640.0, 360.0));
	ivec2 cell = ivec2(mod(p, 4.0));
	float b = BAYER[cell.y * 4 + cell.x];
	float high = plant.y - p.y;
	float up = max(high / 360.0, 0.0);
	float far = 1.0 / (up + 0.11);
	vec2 q = vec2((p.x - plant.x + slide) / 330.0 * far, far * 1.1) * 0.15 + vec2(0.0, drift);
	float h = heap(q);
	float side = abs(p.x - plant.x) / 640.0;
	// The front edge. It bulges where the clouds are thick.
	float ahead = front * 1.75 - up - side * 0.55 + (h - 0.5) * 0.5;
	if (ahead < b * 0.05) {
		discard;
	}
	if (back > 0.0) {
		float hole = length((p - sun) * vec2(0.8, 1.0)) + (h - 0.5) * 260.0 + b * 16.0;
		if (hole < back) {
			discard;
		}
	}
	vec2 to_light = vec2(clamp((plant.x - p.x) / 260.0, -1.0, 1.0), 1.0) * 0.022;
	float lit = clamp((h - heap(q + to_light)) * 13.0, -1.0, 1.0);
	float near_ground = exp(-up * 7.5);
	float over_plant = exp(-side * side * 26.0);
	float v = 0.9 + lit * 1.35 + near_ground * 4.2 + over_plant * near_ground * 1.6 - smoothstep(0.42, 0.74, h) * 1.1;
	v += smoothstep(0.16, 0.0, ahead) * 1.5 * step(front, 0.99);  // The old evening still burns on the front edge.
	// Bands of light between the clouds and the land.
	float band = texture(air, vec2(p.x * 0.0012 + slide * 0.001, p.y * 0.017)).b;
	float under = smoothstep(0.17, 0.03, up);
	v = mix(v, 5.6 + over_plant * 1.4 + (band - 0.5) * 2.4, under);
	int i = int(clamp(floor(v + 0.5 + (b - 0.47) * 0.8), 0.0, 7.0));
	COLOR = vec4(cloud[i], 1.0);
}
