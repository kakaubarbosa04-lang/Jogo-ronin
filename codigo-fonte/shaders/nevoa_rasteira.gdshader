shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

// Nevoa rasteira que abre ao redor do jogador (equivalente gratuito ao
// addon "reactive surfaces" do video: sem addon pago, shader proprio).
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 player_pos = vec3(0.0);
uniform float density : hint_range(0.0, 1.0) = 0.42;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv1 = world_pos.xz * 0.018 + vec2(TIME * 0.008, TIME * 0.005);
	vec2 uv2 = world_pos.xz * 0.045 - vec2(TIME * 0.012, 0.0);
	float n = texture(noise_tex, uv1).r * 0.65 + texture(noise_tex, uv2).r * 0.35;
	float dist_player = distance(world_pos.xz, player_pos.xz);
	// A nevoa "abre" perto do personagem e fecha de novo atras dele.
	float hole = smoothstep(1.6, 6.5, dist_player);
	float edge = smoothstep(58.0, 34.0, abs(world_pos.x)) * smoothstep(70.0, 40.0, abs(world_pos.z + 24.0));
	ALBEDO = vec3(0.78, 0.80, 0.86);
	ALPHA = n * density * hole * edge;
}
