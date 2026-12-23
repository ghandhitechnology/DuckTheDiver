shader_type canvas_item;
render_mode unshaded;
// Small lights painted on their own. How solid they are, from half to all, is the order they go out in.
uniform float left = 1.0;
uniform vec3 wipe = vec3(0.0, 0.0, -1.0);

void fragment() {
	float order = (COLOR.a - 0.5) * 2.0;
	if (order < 0.0 || order >= left) {
		discard;
	}
	float flicker = step(left - 0.05, order) * step(0.5, fract(TIME * 13.0 + order * 7.0));
	COLOR = vec4(mix(COLOR.rgb, vec3(0.5, 0.36, 0.26), flicker), 1.0);
}
