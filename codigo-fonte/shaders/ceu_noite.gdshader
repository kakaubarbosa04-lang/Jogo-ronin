shader_type sky;
// Ceu noturno/crepuscular do Vale das Cinzas: gradiente de horizonte,
// lua cheia com halo e crateras, campo de estrelas cintilantes,
// Via Lactea leve e estrela cadente ocasional.
// Tudo procedural num shader so: sem textura, custo baixo pro celular.

uniform vec3 moon_direction = vec3(-0.19, 0.17, -0.966); // centrada atras do torii no spawn (referencia)
uniform float moon_size = 0.064; // raio angular aprox. (lua grande, baixa no horizonte)
uniform vec4 zenith_color : source_color = vec4(0.015, 0.03, 0.10, 1.0);
uniform vec4 mid_color : source_color = vec4(0.10, 0.09, 0.26, 1.0);
uniform vec4 horizon_color : source_color = vec4(0.85, 0.38, 0.16, 1.0);
uniform vec4 moon_color : source_color = vec4(1.0, 0.93, 0.78, 1.0);
uniform float star_density = 90.0;

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

vec3 hash33(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)),
			dot(p, vec3(269.5, 183.3, 246.1)),
			dot(p, vec3(113.5, 271.9, 124.6)));
	return fract(sin(p) * 43758.5453123);
}

// Uma camada de estrelas: celulas 3D na direcao do olhar, ponto com
// brilho variado e cintilacao suave. Retorna intensidade 0..1.
float star_layer(vec3 dir, float scale, float threshold, float twinkle_phase, float time) {
	vec3 p = dir * scale;
	vec3 cell = floor(p);
	float h = hash13(cell);
	if (h < threshold) {
		return 0.0;
	}
	vec3 center = cell + 0.25 + 0.5 * hash33(cell);
	float d = length(p - center);
	float brightness = smoothstep(0.28, 0.0, d);
	brightness *= brightness;
	float twinkle = 0.75 + 0.25 * sin(time * (1.5 + h * 3.0) + h * 40.0 + twinkle_phase);
	return brightness * twinkle * smoothstep(threshold, 1.0, h);
}

// Ruido de valor barato pra Via Lactea e crateras da lua.
float value_noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash13(i);
	float n100 = hash13(i + vec3(1, 0, 0));
	float n010 = hash13(i + vec3(0, 1, 0));
	float n110 = hash13(i + vec3(1, 1, 0));
	float n001 = hash13(i + vec3(0, 0, 1));
	float n101 = hash13(i + vec3(1, 0, 1));
	float n011 = hash13(i + vec3(0, 1, 1));
	float n111 = hash13(i + vec3(1, 1, 1));
	return mix(mix(mix(n000, n100, f.x), mix(n010, n110, f.x), f.y),
			mix(mix(n001, n101, f.x), mix(n011, n111, f.x), f.y), f.z);
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float h = clamp(dir.y, -1.0, 1.0);

	// Dispersao de Rayleigh (aproximacao fisica barata): a luz atravessa
	// mais atmosfera perto do horizonte (profundidade optica ~1/(h+k)) e
	// o azul espalha muito mais que o vermelho (beta ~ 1/lambda^4), entao
	// o horizonte avermelha e o zenite fica azul profundo, com a transicao
	// mais forte do lado da lua/crepusculo.
	vec3 moon_dir = normalize(moon_direction);
	float moon_dot = dot(dir, moon_dir);
	vec2 dir_xz = normalize(dir.xz + vec2(0.0001));
	vec2 moon_xz = normalize(moon_dir.xz);
	float toward_moon = clamp(dot(dir_xz, moon_xz) * 0.5 + 0.5, 0.0, 1.0);
	float optical = 1.0 / (max(h, 0.0) + 0.14); // caminho na atmosfera
	vec3 beta = vec3(0.32, 0.62, 1.45); // espalhamento por canal (azul >> vermelho)
	vec3 scatter = 1.0 - exp(-beta * optical * 0.16);
	vec3 dusk_tint = mix(vec3(0.20, 0.14, 0.34), horizon_color.rgb, pow(toward_moon, 2.0));
	vec3 col = mix(zenith_color.rgb, dusk_tint, scatter * vec3(0.85, 0.75, 0.55));
	col = mix(col, mid_color.rgb, smoothstep(0.30, 0.08, h) * 0.35);
	// Abaixo do horizonte: escurece pro vale em neblina.
	col = mix(col, vec3(0.05, 0.04, 0.09), smoothstep(0.0, -0.25, h));

	// Brilho quente extra perto da direcao da lua, no horizonte.
	col += horizon_color.rgb * pow(max(moon_dot, 0.0), 6.0) * 0.18 * smoothstep(0.45, 0.0, h);

	// Via Lactea: faixa diagonal suave com ruido, so no alto do ceu.
	float band = 1.0 - abs(dot(dir, normalize(vec3(0.55, 0.35, 0.75))));
	float milky = pow(smoothstep(0.72, 1.0, band), 2.0);
	milky *= 0.35 + 0.65 * value_noise(dir * 9.0);
	milky *= smoothstep(0.05, 0.45, h);
	col += vec3(0.55, 0.62, 0.85) * milky * 0.10;

	// Estrelas: duas camadas (fundo fino + poucas brilhantes).
	// Somem perto do horizonte, onde o crepusculo ainda clareia.
	float star_fade = smoothstep(-0.02, 0.16, h);
	float stars = star_layer(dir, star_density, 0.78, 0.0, TIME) * 1.0
			+ star_layer(dir, star_density * 0.45, 0.88, 17.0, TIME) * 1.6;
	col += vec3(0.9, 0.94, 1.0) * stars * star_fade;

	// Halo da lua (antes do disco, pra borda ficar limpa).
	float ang = acos(clamp(moon_dot, -1.0, 1.0));
	col += moon_color.rgb * (pow(max(1.0 - ang / 0.55, 0.0), 3.0) * 0.16
			+ pow(max(1.0 - ang / 0.20, 0.0), 2.0) * 0.30);

	// Disco da lua cheia com crateras suaves e borda levemente macia.
	float disc = smoothstep(moon_size, moon_size * 0.92, ang);
	if (disc > 0.0) {
		vec3 tangent = normalize(cross(vec3(0.0, 1.0, 0.0), moon_dir));
		vec3 bitangent = cross(moon_dir, tangent);
		vec2 uv = vec2(dot(dir, tangent), dot(dir, bitangent)) / moon_size;
		float craters = value_noise(vec3(uv * 2.6, 3.7)) * 0.55
				+ value_noise(vec3(uv * 6.0, 9.1)) * 0.45;
		vec3 moon_col = moon_color.rgb * (0.82 + 0.30 * craters);
		// Escurece um fio na borda pra dar volume de esfera.
		moon_col *= 0.88 + 0.12 * smoothstep(1.0, 0.55, length(uv));
		col = mix(col, moon_col * 1.35, disc);
	}

	// Estrela cadente: a cada ~14s, cruza o alto do ceu em ~1.1s.
	float cycle = mod(TIME, 14.0);
	if (cycle < 1.1 && h > 0.05) {
		float t = cycle / 1.1;
		vec3 start = normalize(vec3(0.55, 0.62, -0.55));
		vec3 end = normalize(vec3(-0.15, 0.38, -0.92));
		vec3 head = normalize(mix(start, end, t));
		vec3 tail = normalize(mix(start, end, max(t - 0.16, 0.0)));
		vec3 pa = dir - tail;
		vec3 ba = head - tail;
		float seg = clamp(dot(pa, ba) / max(dot(ba, ba), 0.0001), 0.0, 1.0);
		float dist = length(pa - ba * seg);
		float streak = smoothstep(0.006, 0.0, dist) * seg * sin(t * 3.14159);
		col += vec3(0.95, 0.97, 1.0) * streak * 0.9;
	}

	COLOR = col;
}
