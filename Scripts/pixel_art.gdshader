shader_type canvas_item;
render_mode skip_vertex_transform, unshaded;

const vec2 target_res = vec2(960.0, 540.0);
const float color_per_chan = 8.0;


uniform sampler2D screen_texture: hint_screen_texture, filter_nearest;

void fragment() {
	vec2 uv = floor(SCREEN_UV*target_res)/target_res;
	vec3 color = texture(screen_texture, uv).rgb;
	vec3 quant_color = floor(color*color_per_chan)/color_per_chan;
	COLOR = texture(screen_texture,uv);
}
