shader_type spatial;
// Poca d'agua no caminho com reflexo falso da lua: disco escuro
// azul-arroxeado, borda que some no chao, faixa de brilho da lua
// cintilando no meio e fresnel (mais espelho olhando de raspao).
// Sem SSR (Compatibility nao tem): e pintura aditiva barata.
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, fog_disabled;

uniform float strength : hint_range(0.0, 2.0) = 1.0;
uniform float seed = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0; // -1..1 no disco (plano quadrado)
	float r = length(p * vec2(1.0, 0.82)); // poca oval, nao circulo perfeito
	float body = smoothstep(1.0, 0.72, r);
	if (body <= 0.001) {
		discard;
	}
	float ndv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 1.7);
	// Ceu refletido: azul-noite com um quente das lanternas na borda.
	vec3 sky = mix(vec3(0.05, 0.07, 0.16), vec3(0.16, 0.18, 0.34), fresnel);
	sky += vec3(0.20, 0.10, 0.03) * smoothstep(0.55, 1.0, r);
	// Faixa da lua: coluna estreita de brilho tremendo na agua.
	float column = exp(-pow(p.x * 3.0, 2.0));
	float shimmer = 0.78 + 0.22 * sin(p.y * 16.0 - TIME * 2.4 + seed * 23.0
			+ sin(p.x * 12.0 + TIME * 1.7) * 1.6);
	float moon = column * shimmer * smoothstep(1.0, 0.15, abs(p.y));
	vec3 col = sky + vec3(0.85, 0.88, 1.0) * moon * (0.18 + 0.45 * fresnel);
	// Cintilacao fina da superficie.
	col += vec3(0.02, 0.025, 0.04) * sin(p.x * 34.0 + p.y * 27.0 - TIME * 3.0 + seed * 11.0);
	ALBEDO = col;
	ALPHA = body * (0.55 + 0.35 * fresnel) * strength;
}
