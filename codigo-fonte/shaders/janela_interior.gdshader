shader_type spatial;
// Mapeamento de interiores (interior mapping): um quad plano na janela
// finge um quarto 3D atras do vidro. O raio da camera entra numa caixa
// imaginaria e acerta parede do fundo, piso ou laterais conforme o
// angulo — ao andar, o interior se mexe com parallax de verdade.
// Sem geometria extra: 1 quad por janela.
render_mode diffuse_lambert, specular_disabled;

uniform float seed = 0.0;
uniform vec4 wall_color : source_color = vec4(0.55, 0.38, 0.24, 1.0);
uniform vec4 floor_color : source_color = vec4(0.42, 0.34, 0.20, 1.0);

float hash11(float p) {
	return fract(sin(p * 127.1) * 43758.5453);
}

void fragment() {
	vec2 uv = UV * 2.0 - 1.0; // -1..1
	// Direcao do olhar no espaco da janela (tangente/bitangente/normal).
	vec3 view_t = normalize(vec3(dot(VIEW, TANGENT), dot(VIEW, BINORMAL), dot(VIEW, NORMAL)));
	// VIEW aponta da superficie pra camera; o raio entra na caixa ao contrario.
	vec3 ray = -view_t;
	ray.z = min(ray.z, -0.25); // nunca rasante demais
	float depth = 1.6; // profundidade do quarto falso
	vec2 hit = uv + ray.xy / -ray.z * depth * 0.55;

	vec3 col;
	// Parede do fundo com papel quente e uma prateleira escura.
	col = wall_color.rgb * (0.85 + 0.15 * sin(hit.y * 9.0 + seed));
	float shelf = step(abs(hit.y - 0.15), 0.05) * step(abs(hit.x + 0.25), 0.55);
	col = mix(col, vec3(0.16, 0.10, 0.06), shelf);
	// Potes/livros na prateleira (silhuetas variadas por casa).
	float items = step(abs(hit.y - 0.32), 0.13)
			* step(0.45, fract(hit.x * 3.0 + seed * 7.0))
			* step(abs(hit.x + 0.25), 0.55);
	col = mix(col, vec3(0.24, 0.16, 0.12) * (0.7 + hash11(floor(hit.x * 3.0) + seed)), items);
	// Piso de tatami aparece na parte de baixo quando olha de cima.
	float floor_mask = smoothstep(0.25, 0.95, -hit.y);
	vec3 tatami = floor_color.rgb * (0.8 + 0.2 * step(0.5, fract(hit.x * 2.0)));
	col = mix(col, tatami, floor_mask);
	// Laterais do quarto escurecem nas bordas do deslocamento.
	float side = smoothstep(0.75, 1.35, abs(hit.x));
	col = mix(col, wall_color.rgb * 0.45, side * 0.7);
	// Lamparina acesa dentro do quarto: ponto quente com halo.
	vec2 lamp_pos = vec2(0.45 * sign(hash11(seed) - 0.5), -0.35);
	float lamp = smoothstep(0.55, 0.0, length(hit - lamp_pos));
	col += vec3(1.0, 0.62, 0.25) * lamp * 0.9;
	col += vec3(1.0, 0.85, 0.55) * smoothstep(0.14, 0.0, length(hit - lamp_pos)) * 1.6;
	// Grade shoji na frente (fica fixa, o quarto se mexe atras dela).
	vec2 grid = abs(fract(UV * vec2(3.0, 3.0)) - 0.5);
	float frame = smoothstep(0.46, 0.5, max(grid.x, grid.y));
	float border = smoothstep(0.92, 1.0, max(abs(uv.x), abs(uv.y)));
	col = mix(col, vec3(0.13, 0.09, 0.06), max(frame, border));

	ALBEDO = col * 0.35;
	EMISSION = col * 1.15; // janela acesa vazando luz pro glow
	ROUGHNESS = 0.9;
}
