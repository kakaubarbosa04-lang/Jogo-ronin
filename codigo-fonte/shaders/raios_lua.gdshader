shader_type spatial;
// Raios crepusculares falsos (luz volumetrica barata): planos aditivos
// inclinados na direcao da lua, com ruido animado e bordas dissolvidas.
// Sem raymarching: custo de um quad transparente, leve pro celular.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

uniform vec4 ray_color : source_color = vec4(0.75, 0.80, 1.0, 1.0);
uniform float intensity = 0.16;
uniform float seed = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), f.x),
			mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	// UV.x atravessa o feixe, UV.y corre ao longo dele.
	float edge = smoothstep(0.0, 0.38, UV.x) * smoothstep(1.0, 0.62, UV.x);
	float ends = smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.55, UV.y);
	float streaks = vnoise(vec2(UV.x * 5.0 + seed, UV.y * 1.5 - TIME * 0.03));
	streaks = 0.45 + 0.55 * streaks;
	// Some quando a camera olha de lado (feixe de verdade e direcional).
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float a = edge * ends * streaks * intensity * pow(facing, 1.0);
	ALBEDO = ray_color.rgb;
	ALPHA = a;
}
