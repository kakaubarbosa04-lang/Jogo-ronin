shader_type spatial;
// Faixa de "chao molhado" sobre o caminho: manchas de brilho especular
// falso (quente das lanternas + frio da lua) que aparecem em angulo
// rasante. Barato: um plano so, ruido procedural, sem textura.
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, fog_disabled;

uniform float strength : hint_range(0.0, 2.0) = 0.5;

varying vec3 world_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Manchas alongadas no sentido do caminho (z), como agua escorrida.
	float n = noise(vec2(world_pos.x * 1.9, world_pos.z * 0.55));
	n = smoothstep(0.52, 0.92, n);
	float fine = noise(world_pos.xz * vec2(6.0, 2.2) + vec2(0.0, TIME * 0.35));
	float ndv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 2.0);
	// Borda da faixa some dos lados (UV.x) e nas pontas (UV.y).
	float edge = smoothstep(0.0, 0.22, UV.x) * smoothstep(1.0, 0.78, UV.x)
			* smoothstep(0.0, 0.05, UV.y) * smoothstep(1.0, 0.95, UV.y);
	vec3 warm = vec3(1.0, 0.60, 0.26);
	vec3 cool = vec3(0.55, 0.65, 0.95);
	vec3 col = mix(cool, warm, clamp(n * 1.3 - 0.15, 0.0, 1.0));
	ALBEDO = col;
	ALPHA = n * (0.35 + 0.65 * fine) * fresnel * edge * strength;
}
