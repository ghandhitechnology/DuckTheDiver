shader_type canvas_item;
render_mode unshaded;
// Turns a whole character into one flat, see-through shape. Used for afterimages.
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec4 tint : source_color = vec4(0.7, 0.9, 1.0, 0.4);

void fragment() {
	COLOR = vec4(tint.rgb, step(0.4, textureLod(screen_texture, SCREEN_UV, 0.0).a) * tint.a);
}
