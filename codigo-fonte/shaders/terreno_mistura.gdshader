shader_type spatial;
// Mistura de texturas do terreno (texture blending) sem textura pesada:
// a cor de vertice continua mandando no desenho (caminho, vale, topo) e
// este shader mistura grama/terra/pedra/cinza por altura e inclinacao,
// com ruido procedural fino pra quebrar a cor chapada. Custo: 2 oitavas
// de ruido 2D, leve pro Moto G60s.
render_mode diffuse_lambert, specular_schlick_ggx;

varying vec3 world_pos;
varying vec3 world_normal;
varying vec4 vcolor;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vcolor = COLOR;
}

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
	vec3 n = normalize(world_normal);
	float slope = 1.0 - clamp(n.y, 0.0, 1.0);
	float h = world_pos.y;

	// Detalhe fino em duas escalas (grama/terra granulada).
	float detail = vnoise(world_pos.xz * 1.6) * 0.6 + vnoise(world_pos.xz * 5.5) * 0.4;
	float patches = vnoise(world_pos.xz * 0.16 + 7.0);

	vec3 col = vcolor.rgb;
	// Manchas de terra/grama misturadas por ruido no chao plano.
	vec3 dirt = vec3(0.30, 0.22, 0.16);
	vec3 moss = vec3(0.10, 0.20, 0.15);
	float flat_mask = smoothstep(0.35, 0.05, slope) * smoothstep(10.0, 2.0, h);
	col = mix(col, mix(dirt, moss, patches), flat_mask * 0.35);
	// Pedra nas encostas (mistura por inclinacao).
	vec3 rock = mix(vec3(0.30, 0.30, 0.40), vec3(0.42, 0.42, 0.52), detail);
	col = mix(col, rock, smoothstep(0.22, 0.55, slope) * 0.85);
	// Cinza/neve suja nos topos (mistura por altura).
	vec3 ash = mix(vec3(0.48, 0.47, 0.55), vec3(0.62, 0.61, 0.68), detail);
	col = mix(col, ash, smoothstep(12.0, 24.0, h) * smoothstep(0.75, 0.25, slope));
	// Sulcos de erosao: faixas radiais escuras descendo as montanhas,
	// casando com os canais esculpidos na altura do terreno.
	vec2 rel = world_pos.xz - vec2(0.0, -19.0);
	float ang = atan(rel.y, rel.x);
	float gully = pow(1.0 - abs(sin(ang * 22.0 + 1.7 * sin(ang * 5.0))), 8.0);
	float gully_mask = smoothstep(48.0, 75.0, length(rel)) * smoothstep(0.08, 0.30, slope);
	col *= 1.0 - gully * gully_mask * 0.45;

	col *= 0.82 + detail * 0.36;
	ALBEDO = col;
	// v12 roughness pelo nome: mancha molhada no caminho/chao plano
	// (roughness baixa = brilha lanterna/lua), terra seca fosca, pedra
	// da encosta no meio. Mesmo ruido do detalhe, custo zero extra.
	float wet = smoothstep(0.55, 0.85, patches) * flat_mask;
	float rough = mix(0.92, 0.58, smoothstep(0.3, 0.7, slope));
	rough = mix(rough, 0.30, wet * 0.8);
	rough *= 0.85 + detail * 0.3;
	ROUGHNESS = clamp(rough, 0.22, 1.0);
	SPECULAR = mix(0.30, 0.62, wet);
}
