shader_type spatial;
// Reflexo falso de chao molhado: mancha alongada aditiva sob uma fonte
// de luz (lanterna, janela, torii, lua). O renderer Compatibility nao
// tem SSR de verdade, entao o reflexo e "pintado": brilha mais forte
// perto da fonte (UV.y = 0), some nas bordas, cintila como agua parada
// e fica mais visivel em angulo rasante (fresnel), igual reflexo real.
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, fog_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.62, 0.26, 1.0);
uniform float strength : hint_range(0.0, 2.0) = 0.55;
uniform float seed = 0.0;

void fragment() {
	// UV.x: atravessando a mancha; UV.y: 0 na fonte, 1 na ponta.
	float across = 1.0 - abs(UV.x * 2.0 - 1.0);
	across = pow(max(across, 0.0), 1.8);
	float along = pow(max(1.0 - UV.y, 0.0), 1.35);
	// Ondulacao: faixas que descem pela mancha, quebrando a borda.
	float ripple = 0.72 + 0.28 * sin(UV.y * 46.0 - TIME * 2.6 + seed * 17.0
			+ sin(UV.x * 21.0 + seed * 9.0) * 1.6);
	float sparkle = 0.85 + 0.15 * sin(UV.x * 90.0 + UV.y * 60.0 - TIME * 5.0 + seed * 31.0);
	// Fresnel: reflexo de verdade aparece olhando de raspao no chao.
	float ndv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float fresnel = mix(0.35, 0.9, pow(1.0 - ndv, 1.6));
	float a = across * along * ripple * sparkle * fresnel * strength;
	ALBEDO = tint.rgb;
	ALPHA = clamp(a, 0.0, 1.0) * tint.a;
}
