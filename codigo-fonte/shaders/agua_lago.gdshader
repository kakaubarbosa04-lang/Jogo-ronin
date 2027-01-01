shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, cull_disabled;

// Lago com ondulacao que reage ao personagem entrar (aneis a partir dele).
uniform vec3 player_pos = vec3(0.0);
uniform float player_in : hint_range(0.0, 1.0) = 0.0;
uniform vec4 water_color : source_color = vec4(0.16, 0.34, 0.48, 0.78);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(world_pos.x * 1.4 + TIME * 1.6) * 0.02 + cos(world_pos.z * 1.7 + TIME * 1.3) * 0.02;
}

void fragment() {
	float dist_player = distance(world_pos.xz, player_pos.xz);
	float ripple = sin(dist_player * 9.0 - TIME * 7.0) * exp(-dist_player * 0.9) * player_in;
	float sparkle = sin(world_pos.x * 6.0 + TIME * 2.0) * cos(world_pos.z * 5.0 - TIME * 1.7);
	ALBEDO = water_color.rgb + vec3(0.10, 0.12, 0.12) * max(ripple, 0.0) + vec3(0.04) * sparkle;
	ALPHA = water_color.a;
	ROUGHNESS = 0.15;
	SPECULAR = 0.7;
}
