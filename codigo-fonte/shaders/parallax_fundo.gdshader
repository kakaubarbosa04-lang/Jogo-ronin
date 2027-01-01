shader_type spatial;
render_mode unshaded, cull_front, blend_mix, depth_draw_never;

uniform sampler2D layer_tex : repeat_enable, filter_linear;
uniform vec2 uv_scale = vec2(1.0, 1.0);
uniform float scissor = 0.0;

void fragment() {
	vec4 c = texture(layer_tex, UV * uv_scale);
	ALBEDO = c.rgb;
	ALPHA = c.a;
	if (scissor > 0.0 && c.a < scissor) {
		discard;
	}
}
