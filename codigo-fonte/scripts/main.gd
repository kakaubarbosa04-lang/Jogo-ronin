extends Node3D
## Cena principal: vila do Vale das Cinzas, jogadores, viloes, HUD,
## controles touch/teclado e multiplayer (ENet, host autoritativo).

const PlayerScript := preload("res://codigo-fonte/scripts/player.gd")
const EnemyScript := preload("res://codigo-fonte/scripts/enemy.gd")
const JoystickScript := preload("res://codigo-fonte/scripts/joystick.gd")
const HudButtonScript := preload("res://codigo-fonte/scripts/hud_button.gd")
const HudEmblemScript := preload("res://codigo-fonte/scripts/hud_emblem.gd")

var local_player: CharacterBody3D
var players: Dictionary = {} # peer_id -> player
var enemies: Dictionary = {} # enemy_id -> enemy
var boss: CharacterBody3D
var _joystick: Control
var _hp_bar: ProgressBar
var _stamina_bar: ProgressBar
var _boss_bar: ProgressBar
var _boss_label: Label
var _msg_label: Label
var _status_label: Label
var _sync_timer: float = 0.0
var _game_over: bool = false
var _cam_touch_id: int = -1
var _touch_blocking: bool = false
var _fog_mats: Array = []
var _fog_nodes: Array = []
var _water_mat: ShaderMaterial
var _pond_center := Vector3(-11.0, 0.0, -20.0)
var _pond_radius := 4.2
var _splash: GPUParticles3D
var _effects_on: bool = true
var _sun: DirectionalLight3D
var _env: Environment
var _quality_tier: int = 0 # v10: 0 cheio, 1 leve, 2 minimo (web/celular)
var _fps_accum: float = 0.0
var _fps_frames: int = 0
var _quality_cooldown: float = 6.0
var _f_was_pressed: bool = false
var _parallax_layers: Array = [] # [{node, follow, y}] fundo em camadas
var _parallax_near: MeshInstance3D
var _area_label: Label
var _area_name: String = ""
var _shrine_pos := Vector3(-30, 0, -8)
var _shrine_msg_done: bool = false
var _orbs_label: Label
var _orbs_collected: int = 0
var _orbs_total: int = 0
# v4 (pedido do Barbosa): orbe nao fica no chao esperando coleta.
# Ela sai do vilao DERROTADO voando pro jogador (coleta automatica);
# caixa quebrada tambem solta 1 voando. Chefe solta bem mais.
const ORB_DROPS := {"bandido": 2, "samurai_corrompido": 4, "yokai": 6, "general_kage": 12}
var _crates: Dictionary = {} # id -> StaticBody3D (caixas quebraveis, EP.17/21)
var _game_over_layer: CanvasLayer
var _lock_target: CharacterBody3D = null # lock-on souls-like
var _lock_marker: Label3D
var _lock_ring: MeshInstance3D
var _hitstop_count: int = 0
var _art_mats: Dictionary = {} # cache de materiais de cenario recoloridos
var _ember_nodes: Array = [] # brasas/petalas (somem com EFEITOS)
var _wet_nodes: Array = [] # reflexos falsos de chao molhado (EFEITOS desliga)
var _cine_nodes: Array = [] # raios da lua (EFEITOS desliga)
var _combo_label: Label # contador "4o CORTE!" (juice da referencia)
var _combo_count: int = 0
var _combo_timer: float = 0.0
var _target_bar: ProgressBar # vida do alvo travado no topo
var _target_label: Label
var _swing_counted: bool = false
var _bar_fx: Dictionary = {} # v11: barra -> {ghost, hold, prev, flash, base}
var _juice_shot_done: bool = false
var _v11_stage: int = 0
var _v11_enemy_start := Vector3.ZERO
var _v11_t: float = 0.0
# v3: cutscene de saque (~2s) ao entrar; pulavel tocando na tela.
var _cutscene_t: float = -1.0 # <0 = sem cutscene
var _cutscene_drawn: bool = false
var _cutscene_anim_started: bool = false # animacao "godot/saque" (v4)
var _cutscene_bars: Array = []
var _cutscene_label: Label
# v13: inicio-meio-fim por fases + tutorial + save + otimizacao.
# Referencias do Barbosa: level design (layout/ritmo/recompensa),
# save manual binario em user:// e otimizacao (o que nao ve, nao desenha).
var _phase: int = 1
var _phase_label: Label
var _objective_label: Label
var _objective_panel: Panel
var _banner_label: Label
var _tutorial_step: int = 0 # 0 mover 1 atacar 2 esquiva 3 defesa 4 mira 5 lutar 6 feito
var _tutorial_move_t: float = 0.0
var _tutorial_block_t: float = 0.0
var _elapsed: float = 0.0
var _victory: bool = false
var _victory_layer: CanvasLayer
var _objective_marker: MeshInstance3D
var _objective_marker_label: Label3D
var _final_gate: StaticBody3D
var _final_gate_mesh: MeshInstance3D
var _save_cooldown: float = 0.0
var _opt_ranged_nodes: int = 0
var _opt_occluders: int = 0
var _v13_test_t: float = 0.0
var _v13_stage: int = 0
const SAVE_PATH := "user://savegame.save"
const SAVE_TEST_PATH := "user://savegame_test_v13.save"
const PHASE_REWARD_ORBS := 3
const PHASES := [
	{"nome": "Fase 1 - Vila do Vale das Cinzas", "centro": Vector3(0, 0, -10),
	 "objetivo": "Aprenda os golpes e derrote os 2 bandidos fracos"},
	{"nome": "Fase 2 - Santuario das Cinzas", "centro": Vector3(-29, 0, -9),
	 "objetivo": "Va ao santuario (oeste) e derrote os guardioes"},
	{"nome": "Fase 3 - Lago Sereno", "centro": Vector3(-11, 0, -21),
	 "objetivo": "Limpe o Lago Sereno dos bandidos"},
	{"nome": "Fase 4 - Bosque Vermelho", "centro": Vector3(30, 0, -30),
	 "objetivo": "Entre no Bosque Vermelho (leste) e sobreviva"},
	{"nome": "Fase 5 - Fortaleza do General Kage", "centro": Vector3(0, 0, -50),
	 "objetivo": "Passe o torii final e derrote o GENERAL KAGE"},
]
const TUTORIAL_TEXTS := [
	"Tutorial 1/5: mova com o joystick (ou WASD)",
	"Tutorial 2/5: toque ATACAR (ou J) - aperte de novo pra combo",
	"Tutorial 3/5: toque ESQUIVA (ou L) pra rolar",
	"Tutorial 4/5: segure DEFESA (ou H) - no instante certo vira PARRY",
	"Tutorial 5/5: toque MIRA (ou Q) pra travar no bandido",
]

# [tipo, posicao, fase, mult_vida, mult_dano] - dificuldade sobe por fase.
# Layout: vila (tutorial) -> santuario (respiro/cura) -> lago -> bosque
# -> fortaleza. Ritmo: luta, respiro com recompensa, luta mais dura.
const ENEMY_SPAWNS := [
	["bandido", Vector3(-5, 0, -9), 1, 0.55, 0.45],
	["bandido", Vector3(5, 0, -13), 1, 0.55, 0.45],
	["samurai_corrompido", Vector3(-25, 0, -5), 2, 0.85, 0.8],
	["bandido", Vector3(-33, 0, -13), 2, 1.0, 0.9],
	["bandido", Vector3(-15, 0, -18), 3, 1.1, 1.0],
	["bandido", Vector3(-7, 0, -25), 3, 1.1, 1.0],
	["samurai_corrompido", Vector3(-12, 0, -28), 3, 1.0, 1.0],
	["samurai_corrompido", Vector3(25, 0, -26), 4, 1.15, 1.1],
	["yokai", Vector3(31, 0, -32), 4, 0.9, 1.0],
	["samurai_corrompido", Vector3(36, 0, -27), 4, 1.15, 1.1],
	["yokai", Vector3(0, 0, -43), 5, 1.05, 1.1],
	["samurai_corrompido", Vector3(-6, 0, -48), 5, 1.25, 1.2],
	["samurai_corrompido", Vector3(6, 0, -48), 5, 1.25, 1.2],
	["general_kage", Vector3(0, 0, -52), 5, 1.0, 1.0],
]

func _ready() -> void:
	if OS.get_cmdline_user_args().has("--host-test"):
		GameState.mode = "host" # v14: valida spawn de quem cria sala
	if OS.get_cmdline_user_args().has("--dragao"):
		GameState.character = "dragao" # teste/print do Ronin do Dragao Branco
	_build_environment()
	_build_parallax_background()
	_build_village()
	_build_points_of_interest()
	_build_collectibles_and_crates()
	_build_death_zone()
	_build_reactive_surfaces()
	_build_wet_reflections()
	_build_moon_rays()
	_build_hud()
	_setup_network()
	_spawn_local_player()
	_spawn_enemies()
	_build_objective_marker()
	_build_final_gate()
	_apply_optimization() # v13: culling/visibility ranges em tudo
	_apply_initial_quality()
	_load_save() # v13: continua de onde parou (solo)
	_activate_phase(_phase, false)
	_start_draw_cutscene() # ronin saca a espada antes de liberar o controle
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot") or arg == "--test-lerp":
			_end_cutscene() # encenacoes de print/teste antigos sem cutscene

# ---------- Mundo ----------

func _build_environment() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	# Luz vindo do lado da lua (frente-esquerda da vila, sobre o caminho
	# do chefe): mesma direcao do disco da lua no ceu, so um pouco mais
	# alta pra nao deixar a vila no escuro. Sombras longas = profundidade.
	sun.rotation_degrees = Vector3(-32, -160, 0)
	sun.light_energy = 0.92
	sun.shadow_opacity = 0.85
	sun.directional_shadow_max_distance = 140.0
	sun.light_color = Color(0.92, 0.82, 0.70) # luar quente, combina com as lanternas
	sun.shadow_enabled = true
	_sun = sun
	add_child(sun)

	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	var env := Environment.new()
	# Ceu de verdade (shader proprio): lua cheia, estrelas, Via Lactea
	# leve e estrela cadente. A lua fica baixa sobre o fundo da vila,
	# visivel ja no spawn, e nao some ao girar a camera.
	var sky := Sky.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://codigo-fonte/shaders/ceu_noite.gdshader")
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_64 # leve pro celular
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	# Luz baseada em imagem (IBL): ambiente e reflexos vem do proprio ceu
	# (lua/crepusculo/Rayleigh), nao de uma cor chapada. Radiance 64 = leve.
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.38 # calibrado: ceu laranja do horizonte nao pode lavar a vila
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled = true
	env.fog_light_color = Color(0.30, 0.22, 0.40)
	env.fog_density = 0.0095 # nevoa de distancia: fundo some no crepusculo, frente fica nitida
	env.fog_sky_affect = 0.06 # quase nao apaga lua/estrelas
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC # EP.02: filmic/ACES, nao linear
	env.adjustment_enabled = true
	# v12 color grading ("cor de cinema" do @euvitordallas): saturacao e
	# contraste um fio acima, exposicao filmica levemente aberta. Custo zero
	# (ajuste do WorldEnvironment, sem pos-processamento extra).
	env.adjustment_saturation = 1.30
	env.adjustment_contrast = 1.13
	env.adjustment_brightness = 1.0
	env.tonemap_exposure = 1.06
	# Glow/bloom: lanternas, janelas, lua e orbes vazam luz como na
	# referencia. Limiar alto pra so o emissivo brilhar (leve no celular).
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_strength = 0.85
	env.glow_bloom = 0.08
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.glow_hdr_threshold = 0.82
	env.glow_hdr_scale = 1.6
	_env = env
	we.environment = env
	add_child(we)

	# Terreno de verdade (heightmap): vila plana no meio, montanhas ao redor.
	# Equivalente ao que o plugin Terrain3D faz; ver README pra ativar o plugin
	# e esculpir (o heightmap em terreno/heightmap.png pode ser importado nele).
	_build_terrain()

func _terrain_height(x: float, z: float) -> float:
	# A VILA FICA NUMA MONTANHA: plato elevado e plano no topo
	# (|x|<=36, z de -60 a 22, onde ficam casas/torii/viloes),
	# encostas descendo pra um vale em neblina ao redor, e um anel
	# de montanhas 3D de verdade cercando o mapa em todas as direcoes.
	# Pelo sul (z>22) desce o caminho de subida que chega na vila.
	var dx := maxf(absf(x) - 36.0, 0.0)
	var dz := maxf(maxf(z - 22.0, -60.0 - z), 0.0)
	var d := Vector2(dx, dz).length() # distancia pra fora do plato
	# Encosta: cai 20m do plato ate o vale (borda/precipicio visivel)
	var h := -21.0 * smoothstep(0.0, 15.0, d)
	# Caminho de subida pelo sul: rampa suave no corredor |x|<5
	var ramp_mask := (1.0 - smoothstep(4.0, 10.0, absf(x))) * smoothstep(20.0, 27.0, z)
	var ramp_h := -18.0 * smoothstep(22.0, 60.0, z)
	if z > 20.0:
		h = lerpf(h, ramp_h, ramp_mask)
	# Anel de montanhas ao redor (picos variados pelo angulo)
	var rel := Vector2(x, z + 19.0)
	var r := rel.length()
	var ang := atan2(rel.y, rel.x)
	var peaks := 26.0 + 16.0 * pow(absf(sin(ang * 3.5 + 1.3)), 1.6) + 7.0 * sin(ang * 11.0)
	var ring := smoothstep(64.0, 102.0, r) * maxf(peaks, 12.0)
	# Brecha no anel onde o caminho de subida chega (sul)
	var south_gap := (1.0 - smoothstep(5.0, 16.0, absf(x))) * smoothstep(30.0, 55.0, z)
	h += ring * (1.0 - south_gap * 0.92)
	# Ondulacao nas encostas/vales (nunca no plato da vila)
	h += smoothstep(3.0, 22.0, d) * (1.6 * sin(x * 0.14 + z * 0.09) + 1.2 * cos(z * 0.16 - x * 0.06))
	# Erosao hidraulica (aproximacao): canais radiais escavados descendo
	# o anel de montanhas, como sulcos de chuva de verdade. So fora do
	# plato e longe do caminho de subida; a colisao usa a mesma funcao.
	var gully = pow(1.0 - absf(sin(ang * 22.0 + 1.7 * sin(ang * 5.0))), 8.0)
	var gully_mask = smoothstep(52.0, 80.0, r) * (1.0 - south_gap)
	h -= gully * gully_mask * 2.6
	return h

func _build_terrain() -> void:
	var size_x := 250.0
	var size_z := 270.0
	var center_z := -12.0
	var step := 2.5
	var nx := int(size_x / step)
	var nz := int(size_z / step)
	var verts := PackedVector3Array()
	var colors := PackedColorArray()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	# Paleta noturna quente da referencia: chao escuro azul-esverdeado,
	# caminho ocre quente onde a luz das lanternas pousa.
	var grass := Color(0.13, 0.24, 0.19)
	var dirt := Color(0.34, 0.25, 0.18)
	var rock := Color(0.38, 0.38, 0.50)
	var ash := Color(0.55, 0.53, 0.60)
	for j in range(nz + 1):
		for i in range(nx + 1):
			var x := -size_x * 0.5 + float(i) * step
			var z := center_z - size_z * 0.5 + float(j) * step
			var h := _terrain_height(x, z)
			verts.append(Vector3(x, h, z))
			var hx := _terrain_height(x + step, z) - _terrain_height(x - step, z)
			var hz := _terrain_height(x, z + step) - _terrain_height(x, z - step)
			var n := Vector3(-hx, 2.0 * step, -hz).normalized()
			normals.append(n)
			# Mistura de materiais: caminho de terra, grama, pedra na encosta, cinza no topo
			var c := grass.lerp(dirt, 0.35 + 0.3 * sin(x * 0.8 + z * 0.6))
			var path_mask := 1.0 - smoothstep(2.4, 4.4, absf(x))
			if z < 10.0 and z > -58.0:
				c = c.lerp(Color(0.43, 0.31, 0.21), path_mask) # centro claro: guia o olho ate o fundo
				var edge := smoothstep(2.4, 3.2, absf(x)) * (1.0 - smoothstep(3.2, 4.4, absf(x)))
				c = c.lerp(Color(0.24, 0.18, 0.15), edge * 0.7) # borda escura do caminho
			var branch_w := (1.0 - smoothstep(1.6, 3.4, absf(z + 8.0))) * smoothstep(-34.0, -28.0, x) * (1.0 - smoothstep(-4.0, 0.0, x))
			var branch_e := (1.0 - smoothstep(1.6, 3.4, absf(z + 30.0))) * smoothstep(0.0, 4.0, x) * (1.0 - smoothstep(26.0, 32.0, x))
			c = c.lerp(dirt, clampf(maxf(branch_w, branch_e), 0.0, 1.0))
			var subida := (1.0 - smoothstep(2.6, 5.0, absf(x))) * smoothstep(20.0, 27.0, z)
			c = c.lerp(Color(0.43, 0.31, 0.21), subida) # caminho de subida
			c = c.lerp(Color(0.10, 0.13, 0.20), smoothstep(-6.0, -16.0, h) * 0.8) # vale em neblina
			c = c.lerp(rock, smoothstep(0.25, 0.65, 1.0 - n.y))
			c = c.lerp(ash, smoothstep(13.0, 24.0, h)) # topo cinzento das montanhas
			colors.append(c)
	for j in range(nz):
		for i in range(nx):
			var a := j * (nx + 1) + i
			var b := a + 1
			var c2 := a + nx + 1
			var d := c2 + 1
			indices.append_array([a, b, c2, b, d, c2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.name = "Terreno"
	mi.mesh = mesh
	# Mistura de texturas por altura/inclinacao + sulcos de erosao
	# (shaders/terreno_mistura.gdshader), sobre a cor de vertice.
	var mat := ShaderMaterial.new()
	mat.shader = load("res://codigo-fonte/shaders/terreno_mistura.gdshader")
	mi.material_override = mat
	add_child(mi)
	mi.create_trimesh_collision()
	var terrain_body := mi.get_child(0) as StaticBody3D
	if terrain_body:
		terrain_body.collision_layer = 2 # camada 2: World
		terrain_body.collision_mask = 0

# ---------- Fundo parallax em camadas (referencia do video do @bitsouls.studios) ----------
# 3 cilindros ao redor do mapa com texturas de silhueta (pasta fundo/).
# Cada camada segue a camera numa fracao diferente: quanto menor a fracao,
# mais a camada "fica pra tras" quando o personagem anda = parallax.
# O ceu (lua/estrelas) NAO e mais camada daqui: e o Sky do
# WorldEnvironment (shaders/ceu_noite.gdshader), sem lua duplicada.

func _build_parallax_background() -> void:
	# [textura, raio, altura, y do centro, fracao que segue a camera, repeticoes, alpha suave]
	var layers := [
		["res://arte/fundo/montanhas_distantes.png", 262.0, 150.0, 35.0, 0.88, 2.0, false],
		["res://arte/fundo/colinas_medias.png", 218.0, 120.0, 28.0, 0.72, 2.0, false],
		["res://arte/fundo/silhuetas_proximas.png", 168.0, 84.0, 18.0, 0.50, 3.0, true],
	]
	for i in layers.size():
		var cfg: Array = layers[i]
		var mi := MeshInstance3D.new()
		mi.name = "Parallax%d" % i
		var cyl := CylinderMesh.new()
		cyl.top_radius = cfg[1]
		cyl.bottom_radius = cfg[1]
		cyl.height = cfg[2]
		cyl.radial_segments = 48
		cyl.cap_top = false
		cyl.cap_bottom = false
		mi.mesh = cyl
		mi.position = Vector3(0, cfg[3], -24)
		var mat := ShaderMaterial.new()
		mat.shader = load("res://codigo-fonte/shaders/parallax_fundo.gdshader")
		mat.set_shader_parameter("layer_tex", load(cfg[0]))
		mat.set_shader_parameter("uv_scale", Vector2(cfg[5], 1.0))
		# montanhas/colinas recorte duro; silhuetas alpha suave (nevoa)
		mat.set_shader_parameter("scissor", 0.0 if cfg[6] else 0.5)
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_parallax_layers.append({"node": mi, "follow": cfg[4], "y": cfg[3]})
		if i == layers.size() - 1:
			_parallax_near = mi

func _update_parallax() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var c := cam.global_position
	for layer in _parallax_layers:
		var f: float = layer["follow"]
		var node: MeshInstance3D = layer["node"]
		node.position = Vector3(c.x * f, layer["y"], -24.0 + (c.z + 24.0) * f)

func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.95
	return m

# v12 (@euvitordallas: pedir a tecnica pelo nome): ruido procedural
# compartilhado 256px sem emenda (FastNoiseLite) virando normal map e
# mapa de roughness. Uma textura so pra pedra/madeira/reboco/telha:
# detalhe de superficie sem geometria nova e sem arquivo pesado.
var _noise_normal_tex: NoiseTexture2D
var _noise_rough_tex: NoiseTexture2D
func _noise_textures() -> void:
	if _noise_normal_tex != null:
		return
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.055
	noise.fractal_octaves = 4
	noise.fractal_gain = 0.55
	var nt := NoiseTexture2D.new()
	nt.width = 256
	nt.height = 256
	nt.seamless = true
	nt.as_normal_map = true
	nt.bump_strength = 6.0
	nt.noise = noise
	_noise_normal_tex = nt
	var rt := NoiseTexture2D.new()
	rt.width = 256
	rt.height = 256
	rt.seamless = true
	rt.noise = noise
	_noise_rough_tex = rt

# Aplica normal map + roughness variada por ruido num material de
# cenario. uv_scale = repeticoes da textura (detalhe fino ou largo).
func _apply_pbr_detail(m: StandardMaterial3D, rough: float, normal_scale: float, uv_scale: float) -> void:
	_noise_textures()
	m.roughness = rough
	m.roughness_texture = _noise_rough_tex
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.normal_enabled = true
	m.normal_texture = _noise_normal_tex
	m.normal_scale = normal_scale
	m.uv1_scale = Vector3(uv_scale, uv_scale, 1.0)

func _add_collision_box(pos: Vector3, size: Vector3, rot_y: float = 0.0) -> void:
	# EP.03: mesh e colisao sempre juntos. Camada 2 = World.
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = pos
	shape.rotation.y = rot_y
	body.add_child(shape)
	add_child(body)

func _place_model(path: String, pos: Vector3, rot_y: float, scale_factor: float = 1.0, collide: bool = false, collide_size: Vector3 = Vector3.ZERO) -> void:
	var packed := load(path) as PackedScene
	if packed == null:
		return
	var inst := packed.instantiate() as Node3D
	_apply_art_materials(inst, path)
	inst.position = pos
	inst.rotation.y = rot_y
	inst.scale = Vector3.ONE * scale_factor
	add_child(inst)
	if collide:
		var size := collide_size if collide_size != Vector3.ZERO else Vector3(4.4, 3.4, 3.6)
		size *= scale_factor
		_add_collision_box(pos + Vector3(0, size.y * 0.5, 0), size, rot_y)
		# v14: occlusion culling REMOVIDO. Na v13 ele escondia a vila
		# inteira no navegador do celular (so ceu/lua/HUD no print do
		# Barbosa). Visibility ranges continuam (baratos e seguros).

func _apply_art_materials(node: Node, path: String) -> void:
	# Direcao de arte da referencia sem tocar na geometria: so tinge os
	# materiais do cenario (cache compartilhado, 1 copia por material).
	# Janelas/lanternas ganham emissivo forte pro glow; arvores vermelhas
	# ganham um fio de emissivo pra nao apagarem na noite.
	for child in node.get_children():
		_apply_art_materials(child, path)
	var mi := node as MeshInstance3D
	if mi == null or mi.mesh == null:
		return
	for surf in range(mi.mesh.get_surface_count()):
		var mat := mi.get_surface_override_material(surf)
		if mat == null:
			mat = mi.mesh.surface_get_material(surf)
		var std := mat as StandardMaterial3D
		if std == null:
			continue
		var key := path + "|" + std.resource_name
		if not _art_mats.has(key):
			var dup := std.duplicate() as StandardMaterial3D
			match std.resource_name:
				"window_glow", "lantern_glow":
					dup.emission_enabled = true
					dup.emission = Color(1.0, 0.66, 0.28)
					dup.emission_energy_multiplier = 2.6
					dup.albedo_color = Color(1.0, 0.80, 0.45)
				"maple_red":
					dup.albedo_color = Color(1.15, 0.55, 0.45)
					dup.emission_enabled = true
					dup.emission = Color(0.45, 0.05, 0.03)
					dup.emission_energy_multiplier = 0.35
				"maple_orange":
					dup.albedo_color = Color(1.15, 0.70, 0.45)
					dup.emission_enabled = true
					dup.emission = Color(0.48, 0.16, 0.03)
					dup.emission_energy_multiplier = 0.35
				"maple_dark":
					dup.albedo_color = Color(0.95, 0.45, 0.45)
					dup.emission_enabled = true
					dup.emission = Color(0.30, 0.03, 0.05)
					dup.emission_energy_multiplier = 0.30
				"torii_red":
					dup.albedo_color = Color(1.18, 0.62, 0.55)
					dup.emission_enabled = true
					dup.emission = Color(0.35, 0.03, 0.02)
					dup.emission_energy_multiplier = 0.28
				"plaster":
					dup.albedo_color = Color(0.92, 0.82, 0.74)
				"roof_tile":
					dup.albedo_color = Color(0.55, 0.58, 0.78)
				"wood_dark", "torii_black":
					dup.albedo_color = Color(0.62, 0.52, 0.55)
				"stone", "stone_dark":
					dup.albedo_color = Color(0.72, 0.72, 0.85)
			# v12 PBR por material: pedra molhada brilha mais que reboco
			# seco, telha e laca do torii refletem a lua/lanterna.
			match std.resource_name:
				"stone", "stone_dark":
					_apply_pbr_detail(dup, 0.55, 0.9, 3.0)
					dup.metallic_specular = 0.55
				"plaster":
					_apply_pbr_detail(dup, 0.92, 0.35, 2.0)
				"roof_tile":
					_apply_pbr_detail(dup, 0.42, 0.7, 4.0)
					dup.metallic_specular = 0.6
				"wood_dark", "torii_black":
					_apply_pbr_detail(dup, 0.78, 0.6, 2.5)
				"torii_red":
					_apply_pbr_detail(dup, 0.38, 0.4, 2.0)
					dup.metallic_specular = 0.65
			_art_mats[key] = dup
		mi.set_surface_override_material(surf, _art_mats[key])

var _glow_tex: Texture2D
func _add_glow_sprite(pos: Vector3, scale_factor: float, color: Color) -> void:
	# Halo aditivo barato em volta da lanterna (o "vazamento" de luz da
	# referencia) sem precisar de mais luzes pontuais no celular.
	if _glow_tex == null:
		var grad := Gradient.new()
		grad.set_color(0, Color(1, 1, 1, 1))
		grad.set_color(1, Color(1, 1, 1, 0))
		var gt := GradientTexture2D.new()
		gt.gradient = grad
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 128
		gt.height = 128
		_glow_tex = gt
	var spr := Sprite3D.new()
	spr.texture = _glow_tex
	spr.modulate = color
	spr.pixel_size = 0.012 * scale_factor
	spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	spr.shaded = false
	spr.no_depth_test = false
	spr.render_priority = 2
	spr.position = pos
	add_child(spr)

func _place_torii(path: String, pos: Vector3, rot_y: float, scale_factor: float) -> void:
	# Torii com colisao so nos pilares: o meio fica livre pra passar.
	_place_model(path, pos, rot_y, scale_factor)
	var off := Vector3(1.55, 0, 0).rotated(Vector3.UP, rot_y) * scale_factor
	var pillar := Vector3(0.55, 4.2, 0.55) * scale_factor
	_add_collision_box(pos + off + Vector3(0, pillar.y * 0.5, 0), pillar, rot_y)
	_add_collision_box(pos - off + Vector3(0, pillar.y * 0.5, 0), pillar, rot_y)

func _build_fence(x: float, z_from: float, z_to: float) -> void:
	# Cerca de madeira ao longo do caminho (camada da frente/meio), com colisao.
	var wood := _mat(Color(0.36, 0.24, 0.15))
	_apply_pbr_detail(wood, 0.82, 0.7, 2.0) # v12: veio da madeira no normal/roughness
	var length := absf(z_to - z_from)
	var mid_z := (z_from + z_to) * 0.5
	for rail_y in [0.45, 0.85]:
		var rail := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.09, 0.11, length)
		mesh.material = wood
		rail.mesh = mesh
		rail.position = Vector3(x, rail_y, mid_z)
		add_child(rail)
	var posts := int(length / 1.6) + 1
	for i in range(posts):
		var post := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.16, 1.1, 0.16)
		mesh.material = wood
		post.mesh = mesh
		post.position = Vector3(x, 0.55, z_from + (z_to - z_from) * float(i) / float(maxi(posts - 1, 1)))
		add_child(post)
	_add_collision_box(Vector3(x, 0.55, mid_z), Vector3(0.35, 1.1, length))

func _build_stone_path() -> void:
	# Lajes de pedra alternadas no centro do caminho: ritmo visual ate o fundo.
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var z := 4.5
	var i := 0
	while z > -51.0:
		var slab := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = rng.randf_range(1.05, 1.45)
		mesh.bottom_radius = mesh.top_radius * 1.10
		mesh.height = 0.16
		mesh.radial_segments = 8
		# Lajes azul-arroxeadas da referencia, borda marcada pela sombra.
		# Molhadas: roughness baixa + especular forte = brilho de pedra
		# depois da chuva refletindo lanterna/lua.
		var shade := rng.randf_range(0.34, 0.48)
		var slab_mat := _mat(Color(shade * 0.92, shade * 0.90, shade * 1.22))
		# v12: normal map de ruido + roughness manchada (parte molhada
		# espelha a lanterna, parte seca nao) = pedra de verdade.
		_apply_pbr_detail(slab_mat, 0.5, 1.0, 2.5)
		slab_mat.metallic = 0.05
		slab_mat.metallic_specular = 0.65
		mesh.material = slab_mat
		slab.mesh = mesh
		slab.position = Vector3((0.65 if i % 2 == 0 else -0.65) + rng.randf_range(-0.18, 0.18), 0.08, z)
		slab.rotation.y = rng.randf_range(0.0, TAU)
		add_child(slab)
		z -= 2.05
		i += 1

func _add_interior_windows(house_pos: Vector3, rot_y: float, sc: float) -> void:
	# Mapeamento de interiores: quad sobre cada janela da casa (modelo
	# casa.glb: janelas em x=+-1.35, y=1.65, frente z=1.53) fingindo um
	# quarto 3D aceso atras da grade shoji (shaders/janela_interior).
	for wx in [-1.35, 1.35]:
		var quad := MeshInstance3D.new()
		var mesh := QuadMesh.new()
		mesh.size = Vector2(0.68, 0.68) * sc
		quad.mesh = mesh
		var mat := ShaderMaterial.new()
		mat.shader = load("res://codigo-fonte/shaders/janela_interior.gdshader")
		mat.set_shader_parameter("seed", absf(house_pos.x * 3.1 + house_pos.z * 1.7 + wx))
		quad.material_override = mat
		var local := Vector3(wx, 1.65, 1.575) * sc
		quad.position = house_pos + local.rotated(Vector3.UP, rot_y)
		quad.rotation.y = rot_y
		add_child(quad)

func _build_moon_rays() -> void:
	# Raios crepusculares da lua (volumetrica falsa): feixes aditivos
	# inclinados descendo do lado da lua sobre a vila. EFEITOS desliga.
	var beam_dir := Vector3(0.20, -0.34, 0.92).normalized() # da lua pro chao/camera
	var x_axis := Vector3.UP.cross(beam_dir).normalized()
	var z_axis := x_axis.cross(beam_dir).normalized()
	var basis := Basis(x_axis, beam_dir, z_axis)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261229
	for i in range(7):
		var quad := MeshInstance3D.new()
		var mesh := QuadMesh.new()
		mesh.size = Vector2(rng.randf_range(2.2, 5.0), 58.0)
		quad.mesh = mesh
		var mat := ShaderMaterial.new()
		mat.shader = load("res://codigo-fonte/shaders/raios_lua.gdshader")
		mat.set_shader_parameter("seed", float(i) * 3.7)
		mat.set_shader_parameter("intensity", rng.randf_range(0.34, 0.50))
		quad.material_override = mat
		quad.transform = Transform3D(basis, Vector3(rng.randf_range(-13.0, 11.0), rng.randf_range(8.0, 13.0), rng.randf_range(-40.0, -16.0)))
		quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(quad)
		_cine_nodes.append(quad)

func _build_village() -> void:
	# CENARIO EM CAMADAS DE PROFUNDIDADE (EP.01-04 da serie do Clecio):
	# tudo em metros, eixo Z = profundidade. Spawn em z=6 olhando pra -Z.
	#  FRENTE  z=8..0    cercas, arvores e lanternas emoldurando a camera
	#  MEIO    z=0..-38  casas desencontradas em 2 fileiras de cada lado
	#  FUNDO   z=-38..-52 torii grande, arena do chefe, silhuetas e nevoa
	# O caminho de pedras + lanternas + torii crescentes guiam o olho
	# do spawn ate o General Kage (z=-52).
	var casa := "res://cenario/modelos/casa.glb"
	var torii := "res://cenario/modelos/torii.glb"
	var lanterna := "res://cenario/modelos/lanterna.glb"
	var arvore := "res://cenario/modelos/arvore.glb"
	var tronco := Vector3(0.7, 3.2, 0.7) # colisao do tronco (EP.03)

	_build_stone_path()

	# FRENTE: cercas dos dois lados com aberturas (cruzamentos e caixas)
	_build_fence(-4.7, 7.0, -5.0)
	_build_fence(4.7, 7.0, -13.0)
	_build_fence(-4.7, -11.0, -23.0)
	_build_fence(4.7, -19.0, -33.0)
	_build_fence(-4.7, -29.0, -41.0)
	_build_fence(4.7, -39.0, -47.0)
	# Arvores da frente emoldurando o spawn (perto da camera = profundidade)
	_place_model(arvore, Vector3(-6.6, 0, 7.5), 0.6, 1.65, true, tronco)
	_place_model(arvore, Vector3(7.8, 0, 3.0), 2.4, 1.35, true, tronco)
	for side in [-3.6, 3.6]:
		_place_model(lanterna, Vector3(side, 0, 6.5), 0.0, 1.15, true, Vector3(0.5, 1.6, 0.5))
		_add_glow_sprite(Vector3(side, 1.55, 6.5), 1.5, Color(1.0, 0.72, 0.38, 0.55))
		var fl := OmniLight3D.new()
		fl.position = Vector3(side, 1.7, 6.5)
		fl.light_color = Color(1.0, 0.70, 0.40)
		fl.light_energy = 1.25
		fl.omni_range = 8.5
		add_child(fl)

	# MEIO: casas desencontradas (x, z, escala, giro) - nada de fileira reta
	var houses := [
		[-9.5, -4.0, 1.15, 0.10], [10.5, -9.0, 1.30, -0.08],
		[-12.0, -14.0, 1.35, -0.06], [9.0, -19.0, 1.15, 0.12],
		[-9.0, -24.0, 1.20, 0.05], [12.5, -29.0, 1.40, -0.10],
		[-13.0, -35.0, 1.45, 0.08], [9.5, -40.0, 1.20, -0.05],
		[-10.0, -45.0, 1.25, -0.12], [13.0, -49.0, 1.35, 0.06],
	]
	for h in houses:
		var rot: float = (PI / 2.0 if h[0] < 0.0 else -PI / 2.0) + h[3]
		_place_model(casa, Vector3(h[0], 0, h[1]), rot, h[2], true)
		_add_interior_windows(Vector3(h[0], 0, h[1]), rot, h[2])
	# Segunda fileira, mais longe do caminho e mais alta no terreno:
	# silhuetas atras das casas da frente = mais uma camada de fundo.
	var back_houses := [[-18.0, -20.0], [18.0, -15.0], [-19.0, -42.0], [18.0, -44.0]]
	for h in back_houses:
		var y := _terrain_height(h[0], h[1])
		var rot: float = PI / 2.0 if h[0] < 0.0 else -PI / 2.0
		_place_model(casa, Vector3(h[0], y - 0.15, h[1]), rot, 1.55, true)
		_add_interior_windows(Vector3(h[0], y - 0.15, h[1]), rot, 1.55)

	# Torii crescentes no caminho: entrada, meio e porta do chefe.
	# Cada um maior que o anterior puxa o olho pro fundo (profundidade).
	_place_torii(torii, Vector3(0, 0, 1.0), 0.0, 1.5)
	_place_torii(torii, Vector3(0, 0, -16.0), 0.0, 1.7)
	_place_torii(torii, Vector3(0, 0, -32.0), 0.0, 1.9)
	_place_torii(torii, Vector3(0, 0, -47.0), 0.0, 2.2)

	# Lanternas acesas em pares, afastando conforme o caminho avanca
	var lantern_z := [-4.0, -12.0, -21.0, -29.0, -38.0, -45.0]
	for i in lantern_z.size():
		var z: float = lantern_z[i]
		var xoff := 3.3 + float(i) * 0.18
		for side in [-xoff, xoff]:
			_place_model(lanterna, Vector3(side, 0, z), 0.0, 1.05, true, Vector3(0.5, 1.6, 0.5))
			var light := OmniLight3D.new()
			light.position = Vector3(side, 1.6, z)
			light.light_color = Color(1.0, 0.72, 0.42)
			light.light_energy = 1.2
			light.omni_range = 8.5
			add_child(light)
			_add_glow_sprite(Vector3(side, 1.45, z), 1.35, Color(1.0, 0.72, 0.38, 0.50))

	# Arvores do meio/fundo em posicoes pensadas (entre as casas)
	var mid_trees := [
		[-7.0, -11.0, 1.45], [7.6, -16.0, 1.35], [-7.6, -27.0, 1.55],
		[7.2, -34.0, 1.4], [-8.0, -41.0, 1.6], [8.2, -45.0, 1.5],
		[-6.8, -49.0, 1.7], [6.8, -51.0, 1.7],
	]
	for t in mid_trees:
		_place_model(arvore, Vector3(t[0], 0, t[1]), t[1] * 0.37, t[2], true, tronco)

	# Arvores de fundo nas encostas (seguindo a altura do terreno), com
	# colisao de tronco: tudo que e solido barra o personagem (EP.03).
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261227
	for i in range(80):
		var x := rng.randf_range(-62.0, 62.0)
		var z := rng.randf_range(-78.0, 34.0)
		if absf(x) < 15.0 and z < 9.0 and z > -54.0:
			x = signf(x + 0.01) * rng.randf_range(15.5, 24.0) # fora da vila/caminho
		if absf(x) < 7.0 and z > 18.0:
			continue # nao planta no caminho de subida
		var y := _terrain_height(x, z)
		if y > 9.0 or y < -17.0:
			continue # pico pelado / fundo do vale, sem arvore
		_place_model(arvore, Vector3(x, y - 0.1, z), rng.randf_range(0.0, TAU), rng.randf_range(1.1, 1.9), true, tronco)

# ---------- Superficies reativas (shaders proprios, sem addon pago) ----------

func _build_reactive_surfaces() -> void:
	# Nevoa rasteira em duas camadas, abre ao redor do jogador.
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.9
	var noise_tex := NoiseTexture2D.new()
	noise_tex.width = 256
	noise_tex.height = 256
	noise_tex.seamless = true
	noise_tex.noise = noise
	for layer in range(2):
		var mi := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(116, 136)
		mi.mesh = plane
		mi.position = Vector3(0, 0.35 + float(layer) * 0.45, -24)
		var mat := ShaderMaterial.new()
		mat.shader = load("res://codigo-fonte/shaders/nevoa_rasteira.gdshader")
		mat.set_shader_parameter("noise_tex", noise_tex)
		mat.set_shader_parameter("density", 0.16 - float(layer) * 0.06)
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_fog_mats.append(mat)
		_fog_nodes.append(mi)

	# Laguinho ao lado do caminho, ondula quando o personagem entra.
	var pond := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = _pond_radius
	disc.bottom_radius = _pond_radius
	disc.height = 0.06
	disc.radial_segments = 40
	pond.mesh = disc
	pond.position = _pond_center + Vector3(0, 0.05, 0)
	_water_mat = ShaderMaterial.new()
	_water_mat.shader = load("res://codigo-fonte/shaders/agua_lago.gdshader")
	pond.material_override = _water_mat
	pond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pond)

	# Respingos ao andar na agua.
	_splash = GPUParticles3D.new()
	_splash.amount = 36
	_splash.lifetime = 0.55
	_splash.emitting = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 40.0
	pm.initial_velocity_min = 1.2
	pm.initial_velocity_max = 2.4
	pm.gravity = Vector3(0, -6.0, 0)
	pm.scale_min = 0.04
	pm.scale_max = 0.11
	pm.color = Color(0.65, 0.82, 0.95, 0.8)
	_splash.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.09)
	var qmat := StandardMaterial3D.new()
	qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qmat.albedo_color = Color(0.65, 0.82, 0.95, 0.8)
	qmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	quad.material = qmat
	_splash.draw_pass_1 = quad
	add_child(_splash)

func _update_reactive_surfaces() -> void:
	if local_player == null:
		return
	for mat in _fog_mats:
		mat.set_shader_parameter("player_pos", local_player.global_position)
	var flat := local_player.global_position
	flat.y = 0.0
	var in_pond := flat.distance_to(_pond_center) < _pond_radius
	if _water_mat:
		_water_mat.set_shader_parameter("player_pos", local_player.global_position)
		_water_mat.set_shader_parameter("player_in", 1.0 if in_pond else 0.0)
	if _splash:
		_splash.global_position = local_player.global_position + Vector3(0, 0.12, 0)
		_splash.emitting = _effects_on and in_pond and local_player.velocity.length() > 0.8

# ---------- Reflexo de chao molhado (falso, barato) ----------
# O renderer Compatibility nao tem SSR (reflexo de verdade na tela),
# entao o reflexo da referencia e pintado: manchas alongadas aditivas
# sob lanternas/janelas/torii, pocas com brilho da lua e uma faixa de
# brilho molhado sobre o caminho. Tudo plano no chao, sem custo de
# reflexo real; botao EFEITOS desliga o conjunto.

func _add_wet_streak(source: Vector3, dir: Vector3, length: float, width: float, color: Color, strength: float, y: float = 0.175) -> void:
	# Mancha alongada: comeca na fonte e estica na direcao `dir`
	# (pra onde o reflexo "corre" no chao molhado, rumo a camera).
	var mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(width, length)
	mi.mesh = plane
	var d := dir
	d.y = 0.0
	d = d.normalized()
	mi.position = source + d * (length * 0.5) + Vector3(0, y, 0)
	mi.rotation.y = atan2(d.x, d.z) # +Z local aponta pra onde o reflexo corre
	var mat := ShaderMaterial.new()
	mat.shader = load("res://codigo-fonte/shaders/reflexo_molhado.gdshader")
	mat.set_shader_parameter("tint", color)
	mat.set_shader_parameter("strength", strength)
	mat.set_shader_parameter("seed", absf(source.x * 3.1 + source.z * 1.7))
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mat.render_priority = 3
	add_child(mi)
	_wet_nodes.append(mi)

func _add_puddle(pos: Vector3, radius: float, stretch: float, seed: float) -> void:
	var mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(radius * 2.0, radius * 2.0 * stretch)
	mi.mesh = plane
	mi.position = pos + Vector3(0, 0.17, 0)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://codigo-fonte/shaders/poca_lua.gdshader")
	mat.set_shader_parameter("seed", seed)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mat.render_priority = 4
	add_child(mi)
	_wet_nodes.append(mi)

func _build_wet_reflections() -> void:
	var warm := Color(1.0, 0.60, 0.24, 1.0) # lanterna/janela
	var red := Color(0.95, 0.22, 0.12, 1.0) # torii
	# Faixa de brilho molhado sobre o caminho inteiro (spawn ate o chefe).
	var sheen := MeshInstance3D.new()
	var sheen_plane := PlaneMesh.new()
	sheen_plane.size = Vector2(7.6, 62.0)
	sheen.mesh = sheen_plane
	sheen.position = Vector3(0, 0.165, -21.0)
	var sheen_mat := ShaderMaterial.new()
	sheen_mat.shader = load("res://codigo-fonte/shaders/brilho_molhado.gdshader")
	sheen_mat.set_shader_parameter("strength", 0.20)
	sheen.material_override = sheen_mat
	sheen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheen_mat.render_priority = 2
	add_child(sheen)
	_wet_nodes.append(sheen)

	# Lanternas: reflexo corre pro meio do caminho e rumo a camera (+Z).
	# Mesmas posicoes de _build_village (frente z=6.5 + pares do caminho).
	var lantern_spots := [Vector3(-3.6, 0, 6.5), Vector3(3.6, 0, 6.5)]
	var lantern_z := [-4.0, -12.0, -21.0, -29.0, -38.0, -45.0]
	for i in lantern_z.size():
		var xoff := 3.3 + float(i) * 0.18
		lantern_spots.append(Vector3(-xoff, 0, lantern_z[i]))
		lantern_spots.append(Vector3(xoff, 0, lantern_z[i]))
	for spot in lantern_spots:
		var toward := Vector3(-signf(spot.x) * 0.55, 0, 1.0)
		_add_wet_streak(spot, toward, 5.2, 1.05, warm, 0.46)

	# Janelas das casas da frente: mancha quente escorrendo pro caminho.
	var houses := [
		[-9.5, -4.0], [10.5, -9.0], [-12.0, -14.0], [9.0, -19.0],
		[-9.0, -24.0], [12.5, -29.0], [-13.0, -35.0], [9.5, -40.0],
		[-10.0, -45.0], [13.0, -49.0],
	]
	for h in houses:
		var side := signf(h[0])
		var start := Vector3(h[0] - side * 2.6, 0, h[1])
		_add_wet_streak(start, Vector3(-side * 0.8, 0, 0.65), 6.5, 1.7, warm, 0.20, 0.045)

	# Torii: reflexo vermelho dos pilares no caminho molhado.
	for tz in [1.0, -16.0, -32.0, -47.0]:
		for side in [-1.9, 1.9]:
			_add_wet_streak(Vector3(side, 0, tz), Vector3(side * 0.12, 0, 1.0), 6.0, 0.8, red, 0.20)

	# Pocas no caminho com a lua refletida (posicoes entre as lajes).
	_add_puddle(Vector3(1.9, 0, 3.2), 1.25, 1.5, 1.0)
	_add_puddle(Vector3(-2.1, 0, -6.5), 1.45, 1.6, 2.0)
	_add_puddle(Vector3(0.6, 0, -14.5), 1.15, 1.45, 3.0)
	_add_puddle(Vector3(-1.6, 0, -24.5), 1.55, 1.7, 4.0)
	_add_puddle(Vector3(2.0, 0, -35.5), 1.3, 1.5, 5.0)
	_add_puddle(Vector3(-0.4, 0, -43.5), 1.6, 1.8, 6.0)

# ---------- v10: desempenho web/celular ----------
func _is_web_or_mobile() -> bool:
	return OS.has_feature("web") or OS.has_feature("mobile") or OS.get_cmdline_user_args().has("--force-web-quality")

func _apply_initial_quality() -> void:
	if not _is_web_or_mobile():
		return
	# Web no Moto G60s: render 3D a 70%, sombras curtas, sem glow.
	# HUD continua nitido (canvas_items). Visual principal fica.
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	get_viewport().scaling_3d_scale = 0.70
	if _sun:
		_sun.directional_shadow_max_distance = 55.0
		_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	if _env:
		_env.glow_enabled = false
		_env.ambient_light_energy = 0.58 # compensa omni/glow fora no web
	# 16 OmniLight + 3396 meshes = travamento no web. No celular:
	# luz pontual fora (emissivo + sprite de brilho fingem), objeto
	# pequeno some a 50m (neblina cobre), particula a 40%.
	var stack: Array = [self]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is OmniLight3D:
			(n as OmniLight3D).visible = false
		elif n is GPUParticles3D:
			(n as GPUParticles3D).amount_ratio = 0.4
		elif n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var aabb := mi.get_aabb()
			if aabb.size.length() < 4.0 and mi.visibility_range_end == 0.0:
				mi.visibility_range_end = 50.0
				mi.visibility_range_end_margin = 5.0
		for c in n.get_children():
			stack.append(c)
	_quality_tier = 1

func _set_quality_tier(tier: int) -> void:
	_quality_tier = tier
	if tier == 1:
		get_viewport().scaling_3d_scale = 0.70
	elif tier == 2:
		get_viewport().scaling_3d_scale = 0.55
		if _effects_on:
			_toggle_effects(false) # raios/reflexos/brasas fora
	elif tier >= 3:
		get_viewport().scaling_3d_scale = 0.45
		if _sun:
			_sun.shadow_enabled = false

func _update_adaptive_quality(delta: float) -> void:
	if not _is_web_or_mobile() or _quality_tier >= 3:
		return
	_quality_cooldown -= delta
	_fps_accum += delta
	_fps_frames += 1
	if _fps_accum < 2.0:
		return
	var fps := float(_fps_frames) / _fps_accum
	_fps_accum = 0.0
	_fps_frames = 0
	if _quality_cooldown > 0.0:
		return
	if fps < 24.0:
		_set_quality_tier(_quality_tier + 1)
		_quality_cooldown = 5.0

func _toggle_effects(show_msg: bool = true) -> void:
	_effects_on = not _effects_on
	for node in _wet_nodes:
		node.visible = _effects_on
	for node in _fog_nodes:
		node.visible = _effects_on
	for node in _ember_nodes:
		node.visible = _effects_on
	for node in _cine_nodes:
		node.visible = _effects_on
	if _parallax_near:
		_parallax_near.visible = _effects_on # camada mais pesada do fundo sai junto
	if local_player:
		local_player.effects_on = _effects_on
	if show_msg:
		_show_msg("Efeitos reativos: " + ("LIGADOS" if _effects_on else "DESLIGADOS"), 2.0)

# ---------- HUD / controles ----------

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	# HUD ornamentada dourada/vermelha (referencia): emblema de cerejeira
	# encostado nas barras, vida vermelha com ponta, estamina dourada.
	var emblem := HudEmblemScript.new()
	emblem.position = Vector2(14, 10)
	emblem.size = Vector2(76, 76)
	layer.add_child(emblem)
	_hp_bar = _make_bar(layer, Vector2(78, 22), Vector2(360, 26), Color(0.88, 0.16, 0.14), true)
	_stamina_bar = _make_bar(layer, Vector2(84, 56), Vector2(292, 17), Color(0.95, 0.72, 0.28))
	var hp_label := Label.new()
	hp_label.text = "VIDA"
	hp_label.position = Vector2(92, 24)
	hp_label.add_theme_font_size_override("font_size", 15)
	hp_label.add_theme_color_override("font_color", Color(1, 0.94, 0.85, 0.95))
	hp_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	hp_label.add_theme_constant_override("shadow_offset_x", 1)
	hp_label.add_theme_constant_override("shadow_offset_y", 1)
	layer.add_child(hp_label)

	_boss_label = Label.new()
	_boss_label.text = "GENERAL KAGE"
	_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_label.add_theme_font_size_override("font_size", 26)
	_boss_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.55))
	_boss_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_boss_label.add_theme_constant_override("shadow_offset_x", 2)
	_boss_label.add_theme_constant_override("shadow_offset_y", 2)
	_boss_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_label.position = Vector2(-200, 14)
	_boss_label.size = Vector2(400, 34)
	_boss_label.visible = false
	layer.add_child(_boss_label)
	_boss_bar = _make_bar(layer, Vector2(-260, 52), Vector2(520, 22), Color(0.55, 0.1, 0.65), true)
	_boss_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_bar.visible = false

	_msg_label = Label.new()
	_msg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg_label.add_theme_font_size_override("font_size", 32)
	_msg_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.86))
	_msg_label.add_theme_color_override("font_shadow_color", Color(0.25, 0.05, 0.02, 0.95))
	_msg_label.add_theme_constant_override("shadow_offset_x", 2)
	_msg_label.add_theme_constant_override("shadow_offset_y", 3)
	_msg_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_msg_label.position = Vector2(-400, 110)
	_msg_label.size = Vector2(800, 44)
	layer.add_child(_msg_label)

	var fx_btn := Button.new()
	fx_btn.text = "EFEITOS"
	fx_btn.add_theme_font_size_override("font_size", 16)
	fx_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	fx_btn.position = Vector2(-150, 16)
	fx_btn.size = Vector2(130, 44)
	fx_btn.add_theme_stylebox_override("normal", _pill_style(Color(0.14, 0.07, 0.09, 0.78)))
	fx_btn.add_theme_stylebox_override("hover", _pill_style(Color(0.24, 0.10, 0.10, 0.88)))
	fx_btn.add_theme_stylebox_override("pressed", _pill_style(Color(0.42, 0.13, 0.10, 0.92)))
	fx_btn.add_theme_color_override("font_color", Color(1.0, 0.90, 0.72))
	fx_btn.pressed.connect(_toggle_effects)
	layer.add_child(fx_btn)

	_area_label = Label.new()
	_area_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_area_label.add_theme_font_size_override("font_size", 27)
	_area_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.76, 0.97))
	_area_label.add_theme_color_override("font_shadow_color", Color(0.2, 0.04, 0.02, 0.95))
	_area_label.add_theme_constant_override("shadow_offset_x", 2)
	_area_label.add_theme_constant_override("shadow_offset_y", 2)
	_area_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_area_label.position = Vector2(-250, 84)
	_area_label.size = Vector2(500, 30)
	layer.add_child(_area_label)

	var orbs_panel := Panel.new()
	orbs_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	orbs_panel.position = Vector2(-336, 62)
	orbs_panel.size = Vector2(316, 44)
	orbs_panel.add_theme_stylebox_override("panel", _pill_style(Color(0.14, 0.07, 0.09, 0.72)))
	layer.add_child(orbs_panel)
	_orbs_label = Label.new()
	_orbs_label.add_theme_font_size_override("font_size", 26)
	_orbs_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	_orbs_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_orbs_label.position = Vector2(-328, 68)
	_orbs_label.size = Vector2(300, 36)
	_orbs_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_orbs_label.text = "Orbes de cinza: %d/%d" % [_orbs_collected, _orbs_total]
	layer.add_child(_orbs_label)

	# Barra do alvo travado (topo, estilo video): nome + vida do vilao
	# mirado. Some sem lock-on; a barra do chefe tem prioridade.
	_target_label = Label.new()
	_target_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_target_label.add_theme_font_size_override("font_size", 24)
	_target_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.60))
	_target_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_target_label.add_theme_constant_override("shadow_offset_x", 2)
	_target_label.add_theme_constant_override("shadow_offset_y", 2)
	_target_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_target_label.position = Vector2(-200, 8)
	_target_label.size = Vector2(400, 32)
	_target_label.visible = false
	layer.add_child(_target_label)
	_target_bar = _make_bar(layer, Vector2(-230, 42), Vector2(460, 20), Color(0.92, 0.20, 0.16), true)
	_target_bar.anchor_left = 0.5
	_target_bar.anchor_right = 0.5
	_target_bar.offset_left = -230
	_target_bar.offset_right = 230
	_target_bar.offset_top = 42
	_target_bar.offset_bottom = 62
	_target_bar.visible = false

	# Contador de combo grande no lado direito (referencia: "4o CORTE!").
	_combo_label = Label.new()
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_combo_label.add_theme_font_size_override("font_size", 54)
	_combo_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	_combo_label.add_theme_color_override("font_shadow_color", Color(0.45, 0.03, 0.02, 0.95))
	_combo_label.add_theme_constant_override("shadow_offset_x", 3)
	_combo_label.add_theme_constant_override("shadow_offset_y", 3)
	_combo_label.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_combo_label.position = Vector2(-580, -170)
	_combo_label.size = Vector2(540, 70)
	_combo_label.pivot_offset = Vector2(540, 35)
	_combo_label.visible = false
	layer.add_child(_combo_label)

	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", 17)
	_status_label.add_theme_color_override("font_color", Color(1, 0.92, 0.80, 0.85))
	_status_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_status_label.add_theme_constant_override("shadow_offset_x", 1)
	_status_label.add_theme_constant_override("shadow_offset_y", 1)
	_status_label.position = Vector2(96, 82)
	layer.add_child(_status_label)

	# v13: objetivo da fase sempre na tela (inicio-meio-fim guiado).
	_objective_panel = Panel.new()
	_objective_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_objective_panel.position = Vector2(-340, -104)
	_objective_panel.size = Vector2(680, 76)
	_objective_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_objective_panel.add_theme_stylebox_override("panel", _pill_style(Color(0.10, 0.06, 0.08, 0.78)))
	layer.add_child(_objective_panel)
	_phase_label = Label.new()
	_phase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_phase_label.add_theme_font_size_override("font_size", 21)
	_phase_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	_phase_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_phase_label.position = Vector2(-330, -100)
	_phase_label.size = Vector2(660, 30)
	_phase_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_phase_label)
	_objective_label = Label.new()
	_objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective_label.add_theme_font_size_override("font_size", 20)
	_objective_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.86))
	_objective_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_objective_label.position = Vector2(-330, -72)
	_objective_label.size = Vector2(660, 42)
	_objective_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_objective_label)
	# Banner grande de fase (some sozinho).
	_banner_label = Label.new()
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_label.add_theme_font_size_override("font_size", 46)
	_banner_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.55))
	_banner_label.add_theme_color_override("font_shadow_color", Color(0.25, 0.05, 0.02, 0.95))
	_banner_label.add_theme_constant_override("shadow_offset_x", 3)
	_banner_label.add_theme_constant_override("shadow_offset_y", 3)
	_banner_label.set_anchors_preset(Control.PRESET_CENTER)
	_banner_label.position = Vector2(-500, -190)
	_banner_label.size = Vector2(1000, 60)
	_banner_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_label.modulate.a = 0.0
	layer.add_child(_banner_label)
	# v13: save manual (alem do checkpoint do santuario).
	var save_btn := Button.new()
	save_btn.text = "SALVAR"
	save_btn.add_theme_font_size_override("font_size", 16)
	save_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	save_btn.position = Vector2(-150, 112)
	save_btn.size = Vector2(130, 44)
	save_btn.add_theme_stylebox_override("normal", _pill_style(Color(0.14, 0.07, 0.09, 0.78)))
	save_btn.add_theme_stylebox_override("hover", _pill_style(Color(0.24, 0.10, 0.10, 0.88)))
	save_btn.add_theme_stylebox_override("pressed", _pill_style(Color(0.42, 0.13, 0.10, 0.92)))
	save_btn.add_theme_color_override("font_color", Color(1.0, 0.90, 0.72))
	save_btn.pressed.connect(func() -> void: _save_game(true))
	layer.add_child(save_btn)

	# Joystick virtual (esquerda)
	_joystick = JoystickScript.new()
	_joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joystick.position = Vector2(30, -260)
	_joystick.size = Vector2(230, 230)
	layer.add_child(_joystick)

	# Botoes de acao (direita)
	_make_action_button(layer, "ATACAR", Vector2(-156, -180), func() -> void: local_player.try_attack(), "sword", 132.0)
	_make_action_button(layer, "GIRO", Vector2(-272, -168), func() -> void: local_player.try_spin(), "spin", 104.0)
	_make_action_button(layer, "ESQUIVA", Vector2(-150, -330), func() -> void: local_player.try_dash(), "dash", 104.0)
	var block_btn := _make_action_button(layer, "DEFESA", Vector2(-262, -300), Callable(), "shield", 104.0)
	block_btn.button_down.connect(func() -> void: _touch_blocking = true)
	block_btn.button_up.connect(func() -> void: _touch_blocking = false)
	# Lock-on: mira no vilao mais perto (tecla Q/Tab ou botao do meio).
	_make_action_button(layer, "MIRA", Vector2(-374, -252), func() -> void: toggle_lock_on(), "target", 96.0)
	_make_action_button(layer, "PULAR", Vector2(-384, -148), func() -> void: local_player.try_jump(), "jump", 92.0)

func _make_bar(parent: Node, pos: Vector2, size: Vector2, color: Color, with_ghost: bool = false) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.position = pos
	bar.size = size
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = 100.0
	bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.04, 0.06, 0.78)
	bg.border_color = Color(0.92, 0.70, 0.32, 0.95)
	bg.set_border_width_all(2)
	bg.shadow_color = Color(0, 0, 0, 0.55)
	bg.shadow_size = 4
	bg.shadow_offset = Vector2(0, 2)
	bg.corner_radius_top_left = 6
	bg.corner_radius_top_right = 6
	bg.corner_radius_bottom_left = 6
	bg.corner_radius_bottom_right = 6
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.border_color = Color(1.0, 0.85, 0.48, 0.55)
	fill.set_border_width_all(1)
	fill.corner_radius_top_left = 6
	fill.corner_radius_top_right = 6
	fill.corner_radius_bottom_left = 6
	fill.corner_radius_bottom_right = 6
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	parent.add_child(bar)
	if with_ghost:
		# v11 camada 2: "dano fantasma" — faixa clara atras que segura
		# um instante e desce suave atras da barra principal.
		var ghost := ProgressBar.new()
		ghost.min_value = 0.0
		ghost.max_value = 100.0
		ghost.value = 100.0
		ghost.show_percentage = false
		ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ghost.show_behind_parent = true # atras da barra, acompanha a geometria
		ghost.set_anchors_preset(Control.PRESET_FULL_RECT)
		var gfill := StyleBoxFlat.new()
		gfill.bg_color = Color(1.0, 0.93, 0.72, 0.95)
		gfill.set_corner_radius_all(6)
		ghost.add_theme_stylebox_override("background", StyleBoxEmpty.new())
		ghost.add_theme_stylebox_override("fill", gfill)
		bar.add_child(ghost)
		_bar_fx[bar] = {"ghost": ghost, "hold": 0.0, "prev": 100.0, "flash": 0.0, "base": color}
	return bar

func _animate_bar(bar: ProgressBar, target: float, delta: float) -> void:
	# Barra de vida animada: principal desce rapido piscando branco,
	# fantasma segura 0.35s e escorre atras (leitura clara do dano).
	if bar == null or not _bar_fx.has(bar):
		if bar:
			bar.value = target
		return
	var fx: Dictionary = _bar_fx[bar]
	var ghost: ProgressBar = fx["ghost"]
	if target < float(fx["prev"]) - 0.01:
		fx["hold"] = 0.35
		fx["flash"] = 1.0
	fx["prev"] = target
	bar.value = lerpf(bar.value, target, 1.0 - exp(-16.0 * delta))
	if absf(bar.value - target) < 0.05:
		bar.value = target
	if ghost.value < target:
		ghost.value = target # cura: fantasma acompanha na hora
	elif float(fx["hold"]) > 0.0:
		fx["hold"] = float(fx["hold"]) - delta
	else:
		ghost.value = lerpf(ghost.value, target, 1.0 - exp(-3.2 * delta))
		if absf(ghost.value - target) < 0.05:
			ghost.value = target
	if float(fx["flash"]) > 0.0:
		fx["flash"] = maxf(0.0, float(fx["flash"]) - delta * 5.0)
		var fill := bar.get_theme_stylebox("fill") as StyleBoxFlat
		if fill:
			fill.bg_color = (fx["base"] as Color).lerp(Color(1, 1, 1), float(fx["flash"]) * 0.85)

func _reset_bar(bar: ProgressBar, value: float) -> void:
	if bar == null:
		return
	bar.value = value
	if _bar_fx.has(bar):
		var fx: Dictionary = _bar_fx[bar]
		(fx["ghost"] as ProgressBar).value = value
		fx["prev"] = value
		fx["hold"] = 0.0
		fx["flash"] = 0.0

func _pill_style(bg_color: Color) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg_color
	st.border_color = Color(0.92, 0.70, 0.32, 0.9)
	st.set_border_width_all(2)
	st.set_corner_radius_all(20)
	st.shadow_color = Color(0, 0, 0, 0.5)
	st.shadow_size = 4
	st.shadow_offset = Vector2(0, 2)
	return st

func _make_action_button(parent: Node, text: String, offset: Vector2, on_press: Callable,
		icon_kind: String = "sword", diameter: float = 104.0) -> Button:
	var b: Button = HudButtonScript.new()
	b.icon_kind = icon_kind
	b.label_text = text # desenhado no _draw, sob o icone
	b.add_theme_font_size_override("font_size", 17 if diameter >= 120.0 else 15)
	b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	b.position = offset
	b.size = Vector2(diameter, diameter)
	if on_press.is_valid():
		b.pressed.connect(on_press)
	parent.add_child(b)
	return b

func _show_msg(text: String, seconds: float) -> void:
	_msg_label.text = text
	var tween := create_tween()
	tween.tween_interval(seconds)
	tween.tween_callback(func() -> void:
		if not _game_over:
			_msg_label.text = "")

# ---------- Rede (multiplayer) ----------

func _setup_network() -> void:
	# v14: ENet nao funciona no navegador. CRIAR/ENTRAR SALA na web
	# cai pra solo com aviso, em vez de sala fantasma (print v13).
	if OS.has_feature("web") and GameState.mode != "solo":
		GameState.mode = "solo"
		_status_label.text = "Multiplayer nao funciona no navegador - jogando solo. Na mesma Wi-Fi pelo app funciona."
		return
	if GameState.mode == "solo":
		_status_label.text = "Modo solo"
		return
	var peer := ENetMultiplayerPeer.new()
	if GameState.mode == "host":
		var err := peer.create_server(GameState.port, 4)
		if err != OK:
			_status_label.text = "Erro ao criar sala (%d). Jogando solo." % err
			return
		multiplayer.multiplayer_peer = peer
		multiplayer.peer_connected.connect(_on_peer_connected)
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)
		_status_label.text = "Sala criada na porta %d. Passe seu IP pro amigo." % GameState.port
	elif GameState.mode == "join":
		var err := peer.create_client(GameState.join_ip, GameState.port)
		if err != OK:
			_status_label.text = "Erro ao entrar (%d). Jogando solo." % err
			return
		multiplayer.multiplayer_peer = peer
		multiplayer.connected_to_server.connect(func() -> void:
			_status_label.text = "Conectado na sala!"
			rpc_id(1, "register_player", multiplayer.get_unique_id(), GameState.character))
		multiplayer.connection_failed.connect(func() -> void:
			_status_label.text = "Nao conectou. Confira o IP e a mesma rede Wi-Fi.")
		multiplayer.server_disconnected.connect(func() -> void:
			_status_label.text = "O host saiu da sala.")
		_status_label.text = "Entrando em %s..." % GameState.join_ip

func _is_host() -> bool:
	return GameState.mode != "join" or multiplayer.is_server()

func _on_peer_connected(id: int) -> void:
	_status_label.text = "Amigo entrou na sala!"
	# Manda pro novo jogador quem ja esta na sala.
	for pid in players:
		var p = players[pid]
		rpc_id(id, "spawn_remote_player", pid, p.character, p.global_position)

func _on_peer_disconnected(id: int) -> void:
	if players.has(id):
		players[id].queue_free()
		players.erase(id)
	_status_label.text = "Amigo saiu da sala."

@rpc("any_peer", "reliable")
func register_player(id: int, character: String) -> void:
	# So o host recebe: cria o jogador remoto e avisa todo mundo.
	if not multiplayer.is_server():
		return
	_spawn_remote(id, character, Vector3(2.5, 0, 6))
	rpc("spawn_remote_player", id, character, Vector3(2.5, 0, 6))

@rpc("authority", "reliable")
func spawn_remote_player(id: int, character: String, pos: Vector3) -> void:
	if id == multiplayer.get_unique_id() or players.has(id):
		return
	_spawn_remote(id, character, pos)

func _spawn_remote(id: int, character: String, pos: Vector3) -> void:
	var p = PlayerScript.new()
	p.main_ref = self
	add_child(p)
	p.setup(id, character, false, GameState.model_path_for(character))
	p.global_position = pos
	players[id] = p

@rpc("any_peer", "unreliable")
func sync_player(pos: Vector3, yaw: float, anim_name: String, hp: float) -> void:
	var id := multiplayer.get_remote_sender_id()
	if players.has(id):
		var p = players[id]
		p.global_position = p.global_position.lerp(pos, 0.55)
		p.rotation.y = yaw
		if not p.dead:
			p.play_anim(anim_name, 0.18)
		p.hp = hp

@rpc("authority", "unreliable")
func sync_enemies(states: Array) -> void:
	for st in states:
		var eid: int = st[0]
		if enemies.has(eid):
			enemies[eid].apply_net_state(st[1], st[2], st[3], st[4])

@rpc("any_peer", "reliable")
func request_enemy_damage(enemy_id: int, amount: float) -> void:
	if multiplayer.is_server() and enemies.has(enemy_id):
		enemies[enemy_id].take_damage(amount)

@rpc("authority", "reliable")
func apply_player_damage(amount: float) -> void:
	if local_player:
		local_player.take_damage(amount)

# ---------- Spawn ----------

func _spawn_local_player() -> void:
	var my_id := 1
	if multiplayer.multiplayer_peer:
		my_id = multiplayer.get_unique_id()
	local_player = PlayerScript.new()
	local_player.main_ref = self
	add_child(local_player)
	local_player.setup(my_id, GameState.character, true, GameState.model_path_for(GameState.character))
	local_player.global_position = Vector3(-1.5, 0, 6) if GameState.mode == "join" else Vector3(0, 0, 6)
	local_player.start_position = local_player.global_position
	local_player.cam_yaw = 0.0
	local_player.cam_pitch = -0.20 # v14: spawn olhando a vila, nunca o ceu
	local_player.snap_camera()
	local_player.hp_changed.connect(func(_p) -> void: _refresh_hud())
	local_player.died.connect(func(_p) -> void: _on_local_died())
	local_player.action_performed.connect(_on_player_action)
	players[my_id] = local_player
	_refresh_hud()

func _spawn_enemies() -> void:
	var authoritative := _is_host()
	for i in ENEMY_SPAWNS.size():
		var kind: String = ENEMY_SPAWNS[i][0]
		var pos: Vector3 = ENEMY_SPAWNS[i][1]
		var e = EnemyScript.new()
		e.main_ref = self
		e.authoritative = authoritative
		add_child(e)
		e.setup(i + 1, kind, pos, int(ENEMY_SPAWNS[i][2]),
			float(ENEMY_SPAWNS[i][3]), float(ENEMY_SPAWNS[i][4]))
		if e.phase == 1:
			e.aggro_range = 9.0 # tutorial: bandido fraco nao ataca de longe
		e.died.connect(_on_enemy_died)
		e.hp_changed.connect(func(_en) -> void: _refresh_hud())
		enemies[i + 1] = e
		if kind == "general_kage":
			boss = e

# ---------- Combate souls-like ----------

func show_combat_msg(text: String) -> void:
	_show_msg(text, 1.6)

func toggle_lock_on() -> void:
	if _lock_target and is_instance_valid(_lock_target) and not _lock_target.dead:
		_set_lock_target(null)
		return
	if local_player == null or local_player.dead:
		return
	var best: CharacterBody3D = null
	var best_dist := 24.0
	for eid in enemies:
		var e = enemies[eid]
		if e.dead or e.dormant:
			continue
		var d: float = e.global_position.distance_to(local_player.global_position)
		if d < best_dist:
			best_dist = d
			best = e
	_set_lock_target(best)
	if best:
		show_combat_msg("Mira: " + best.display_name)

func _set_lock_target(target: CharacterBody3D) -> void:
	_lock_target = target
	if target and _target_bar:
		_reset_bar(_target_bar, 100.0 * target.hp / maxf(target.max_hp, 1.0))
	if local_player:
		local_player.lock_target = target
	if target == null:
		if _lock_marker:
			_lock_marker.visible = false
		if _lock_ring:
			_lock_ring.visible = false
		return
	if _lock_marker == null:
		_lock_marker = Label3D.new()
		_lock_marker.text = "v"
		_lock_marker.font_size = 96
		_lock_marker.modulate = Color(1.0, 0.85, 0.3)
		_lock_marker.outline_size = 12
		_lock_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_lock_marker.no_depth_test = true
		add_child(_lock_marker)
		_lock_ring = MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.62
		torus.outer_radius = 0.72
		_lock_ring.mesh = torus
		var rmat := StandardMaterial3D.new()
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.albedo_color = Color(1.0, 0.8, 0.25, 0.8)
		_lock_ring.material_override = rmat
		_lock_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_lock_ring)
	_lock_marker.visible = true
	_lock_ring.visible = true

func _update_lock_on(delta: float) -> void:
	if _lock_target == null:
		return
	if not is_instance_valid(_lock_target) or _lock_target.dead or local_player == null or local_player.dead \
			or _lock_target.global_position.distance_to(local_player.global_position) > 28.0:
		_set_lock_target(null)
		return
	var t := Time.get_ticks_msec() / 1000.0
	_lock_marker.global_position = _lock_target.global_position + Vector3(0, 2.85 + sin(t * 5.0) * 0.12, 0)
	_lock_ring.global_position = _lock_target.global_position + Vector3(0, 0.07, 0)
	_lock_ring.rotation.y += delta * 2.4
	# Camera acompanha o alvo mirado.
	var to_t := _lock_target.global_position - local_player.global_position
	to_t.y = 0.0
	if to_t.length() > 0.5:
		var desired_yaw := atan2(-to_t.x, -to_t.z)
		local_player.cam_yaw = lerp_angle(local_player.cam_yaw, desired_yaw, 1.0 - exp(-7.0 * delta))

func _hitstop(duration: float = 0.05) -> void:
	# Congela o tempo por um instante no acerto (peso do golpe).
	_hitstop_count += 1
	Engine.time_scale = 0.06
	await get_tree().create_timer(duration, true, false, true).timeout
	_hitstop_count -= 1
	if _hitstop_count <= 0:
		Engine.time_scale = 1.0

func _spawn_fatal_slice(enemy: CharacterBody3D, from_pos: Vector3) -> void:
	# "Baked slicing" leve: linha de corte brilhante + explosao de cinzas.
	# NAO corta a malha do modelo (regra do Barbosa: modelo exatamente
	# como ele mandou); o corpo tomba inteiro na animacao de morte.
	var slash := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2.6, 0.16)
	slash.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.97, 0.9, 0.95)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.no_depth_test = true
	slash.material_override = mat
	slash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(slash)
	slash.global_position = enemy.global_position + Vector3(0, 1.15, 0)
	slash.rotation.z = 0.7
	slash.scale = Vector3(0.2, 1.0, 1.0)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(slash, "scale:x", 1.25, 0.14)
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.42)
	tween.chain().tween_callback(slash.queue_free)
	# Cinzas/brasas explodindo do golpe fatal.
	var parts := GPUParticles3D.new()
	parts.amount = 42
	parts.lifetime = 0.85
	parts.one_shot = true
	parts.explosiveness = 0.92
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 75.0
	pm.initial_velocity_min = 2.2
	pm.initial_velocity_max = 5.0
	pm.gravity = Vector3(0, -5.5, 0)
	pm.scale_min = 0.05
	pm.scale_max = 0.15
	pm.color = Color(0.95, 0.55, 0.30, 0.9)
	parts.process_material = pm
	var pq := QuadMesh.new()
	pq.size = Vector2(0.14, 0.14)
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.albedo_color = Color(0.95, 0.55, 0.30, 0.9)
	pmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	pq.material = pmat
	parts.draw_pass_1 = pq
	add_child(parts)
	parts.global_position = enemy.global_position + Vector3(0, 1.1, 0)
	parts.emitting = true
	get_tree().create_timer(1.4).timeout.connect(parts.queue_free)

func _spawn_sparks(pos: Vector3, color: Color, dir: Vector3 = Vector3.UP) -> void:
	# Camada 3: faiscas no PONTO do golpe, voando pra longe do atacante.
	if not _effects_on:
		return
	var parts := GPUParticles3D.new()
	parts.amount = 14 if _quality_tier >= 2 else (20 if _quality_tier >= 1 else 28)
	parts.lifetime = 0.5
	parts.one_shot = true
	parts.explosiveness = 0.95
	var pm := ParticleProcessMaterial.new()
	pm.direction = (dir + Vector3(0, 0.45, 0)).normalized()
	pm.spread = 65.0
	pm.initial_velocity_min = 3.5
	pm.initial_velocity_max = 8.0
	pm.gravity = Vector3(0, -9.0, 0)
	pm.scale_min = 0.04
	pm.scale_max = 0.11
	pm.color = color
	parts.process_material = pm
	var pq := QuadMesh.new()
	pq.size = Vector2(0.075, 0.075)
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.albedo_color = color * 1.45 # HDR: faisca estoura no glow
	pmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	pq.material = pmat
	parts.draw_pass_1 = pq
	add_child(parts)
	parts.global_position = pos
	parts.emitting = true
	get_tree().create_timer(0.8).timeout.connect(parts.queue_free)

func _spawn_damage_number(pos: Vector3, amount: float, big: bool) -> void:
	# Numero de dano subindo do vilao (referencia). Label3D billboard,
	# sobe, cresce um tico e some. Dourado e maior no golpe pesado.
	if not _effects_on:
		return
	var lbl := Label3D.new()
	lbl.text = str(int(round(amount)))
	lbl.font_size = 128 if big else 96
	lbl.pixel_size = 0.0052 if big else 0.0042
	lbl.modulate = Color(1.0, 0.78, 0.25) if big else Color(1.0, 0.95, 0.88)
	lbl.outline_size = 18
	lbl.outline_modulate = Color(0.35, 0.02, 0.02, 0.95)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.render_priority = 10
	add_child(lbl)
	lbl.global_position = pos + Vector3(randf_range(-0.45, 0.45), 2.15, randf_range(-0.2, 0.2))
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(lbl, "global_position:y", lbl.global_position.y + 1.25, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(lbl, "scale", Vector3.ONE * 1.35, 0.16)
	tween.tween_property(lbl, "modulate:a", 0.0, 0.45).set_delay(0.42)
	tween.chain().tween_callback(lbl.queue_free)

func _register_combo_hit() -> void:
	_combo_count += 1
	_combo_timer = 2.4 # janela pra manter o combo vivo
	if _combo_label == null:
		return
	_combo_label.text = "%dº CORTE!" % _combo_count if _combo_count >= 2 else "CORTE!"
	_combo_label.add_theme_color_override("font_color",
			Color(1.0, 0.45, 0.20) if _combo_count >= 4 else Color(1.0, 0.85, 0.35))
	_combo_label.visible = true
	_combo_label.scale = Vector2.ONE * 1.45 # pop
	var tween := create_tween()
	tween.tween_property(_combo_label, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _update_combo_and_target(delta: float) -> void:
	if _combo_timer > 0.0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			_combo_count = 0
			if _combo_label:
				_combo_label.visible = false
	# Barra do alvo travado no topo (chefe tem a dele, com prioridade).
	var show_target: bool = _lock_target != null and is_instance_valid(_lock_target) \
			and not _lock_target.dead and not (_boss_bar and _boss_bar.visible)
	if _target_bar:
		_target_bar.visible = show_target
		_target_label.visible = show_target
		if show_target:
			_target_label.text = _lock_target.display_name
			var target_value: float = 100.0 * _lock_target.hp / maxf(_lock_target.max_hp, 1.0)
			_animate_bar(_target_bar, target_value, delta)

func player_attack(player: CharacterBody3D, reach: float, dmg: float, aoe: bool) -> void:
	_swing_counted = false # combo conta 1x por golpe, nao por vilao
	# Caixas quebraveis no alcance (EP.17): so o host/solo quebra e avisa.
	if _is_host():
		for cid in _crates.keys():
			var crate = _crates[cid]
			if is_instance_valid(crate) and crate.global_position.distance_to(player.global_position) <= reach + 0.6:
				_break_crate(cid)
				if multiplayer.multiplayer_peer and GameState.mode != "solo":
					rpc("sync_break_crate", cid)
	for eid in enemies:
		var e = enemies[eid]
		if e.dead or e.dormant:
			continue
		var to_e: Vector3 = e.global_position - player.global_position
		to_e.y = 0.0
		if to_e.length() > reach:
			continue
		if not aoe:
			var fwd := -player.global_transform.basis.z
			fwd.y = 0.0
			if fwd.normalized().dot(to_e.normalized()) < 0.25:
				continue
		var fatal: bool = e.hp <= dmg * (1.5 if e.is_staggered() else 1.0)
		# v11 game feel calibrado por peso do golpe (5 camadas juntas):
		var step: int = clampi(player._combo_step, 1, 4)
		var knock: float = 5.2 if fatal else (4.6 if aoe else [2.6, 2.8, 3.4, 5.0][step - 1])
		if GameState.mode == "join" and not multiplayer.is_server():
			rpc_id(1, "request_enemy_damage", eid, dmg)
		else:
			e.take_damage(dmg, player.global_position, knock) # flash+knockback
		var hit_dir: Vector3 = to_e.normalized()
		var hit_point: Vector3 = e.global_position - hit_dir * 0.35 + Vector3(0, 1.25, 0)
		_spawn_sparks(hit_point, Color(1.0, 0.62, 0.28, 0.95), hit_dir)
		if player == local_player:
			var big_hit: bool = fatal or aoe or player._combo_step >= 4 or e.is_staggered()
			_spawn_damage_number(e.global_position, dmg * (1.5 if e.is_staggered() else 1.0), big_hit)
			if not _swing_counted:
				_swing_counted = true
				_register_combo_hit()
			# Shake leve em TODO acerto, crescendo com o peso do corte.
			var shake: float = 0.16 if fatal else (0.09 if aoe else [0.04, 0.05, 0.065, 0.11][step - 1])
			player.add_camera_shake(shake, 0.30 if fatal or step >= 4 else 0.16)
			# Hitstop: piscar congelado, maior no corte pesado/fatal.
			_hitstop(0.11 if fatal else (0.06 if aoe else [0.035, 0.04, 0.05, 0.07][step - 1]))
			if fatal:
				_spawn_fatal_slice(e, player.global_position)
				show_combat_msg("CORTE FATAL!")

func enemy_attack(enemy: CharacterBody3D, target: CharacterBody3D) -> void:
	# So roda no host/solo. Dano com pequeno atraso (o golpe "chega" no meio da animacao).
	await get_tree().create_timer(0.16).timeout # telegrafia ja avisou
	if enemy.dead or target.dead:
		return
	if enemy.global_position.distance_to(target.global_position) > 2.6:
		return
	if target == local_player:
		# PARRY: defesa no instante certo (janela de 0.22s) e de frente
		# pro vilao = golpe anulado, vilao desequilibrado e aberto.
		var to_enemy := enemy.global_position - local_player.global_position
		to_enemy.y = 0.0
		var facing := -local_player.global_transform.basis.z
		facing.y = 0.0
		if local_player.in_parry_window() and facing.normalized().dot(to_enemy.normalized()) > 0.2:
			enemy.stagger(1.8)
			local_player.stamina = local_player.max_stamina # parry devolve o folego (codigo dele)
			_spawn_sparks(local_player.global_position + Vector3(0, 1.3, 0), Color(1.0, 0.95, 0.6, 1.0))
			_hitstop(0.09)
			show_combat_msg("PARRY! " + enemy.display_name + " aberto!")
			return
		var p_dir: Vector3 = (local_player.global_position - enemy.global_position)
		p_dir.y = 0.0
		_spawn_sparks(local_player.global_position - p_dir.normalized() * 0.3 + Vector3(0, 1.25, 0),
				Color(1.0, 0.4, 0.3, 0.95), p_dir.normalized())
		local_player.add_camera_shake(0.10, 0.22) # sentir o golpe recebido
		local_player.take_damage(enemy.damage, enemy.global_position)
	elif multiplayer.multiplayer_peer:
		rpc_id(target.peer_id, "apply_player_damage", enemy.damage)

func _on_enemy_died(enemy: CharacterBody3D) -> void:
	if _lock_target == enemy:
		_set_lock_target(null)
	# Orbes saem do corpo do vilao e voam pro jogador (v4).
	var drop: int = ORB_DROPS.get(enemy.kind, 2)
	_spawn_flying_orbs(enemy.global_position + Vector3(0, 1.2, 0), drop, enemy.is_boss)
	if enemy.is_boss:
		_msg_label.text = "GENERAL KAGE DERROTADO! +%d orbes" % drop
		_on_boss_defeated() # v13: tela de vitoria (fim do jogo)
	else:
		_show_msg("%s derrotado! +%d orbes" % [enemy.display_name, drop], 2.0)
		_check_phase_clear() # v13: fechou a fase? recompensa + proxima
	_refresh_hud()

func _on_local_died() -> void:
	_game_over = true
	_msg_label.text = ""
	_show_game_over()

func _show_game_over() -> void:
	# EP.14: CanvasLayer por cima de tudo, processando sempre (botoes vivos na pausa).
	if _game_over_layer:
		_game_over_layer.visible = true
		return
	_game_over_layer = CanvasLayer.new()
	_game_over_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_game_over_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.04, 0.08, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_game_over_layer.add_child(dim)
	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_CENTER)
	vbox.position = Vector2(-220, -150)
	vbox.size = Vector2(440, 300)
	vbox.add_theme_constant_override("separation", 18)
	_game_over_layer.add_child(vbox)
	var title := Label.new()
	title.text = "VOCE CAIU"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", Color(0.9, 0.35, 0.3))
	vbox.add_child(title)
	var sub := Label.new()
	sub.text = "Fase %d de %d. Tentar de novo volta do ultimo save/checkpoint." % [_phase, PHASES.size()]
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 20)
	sub.add_theme_color_override("font_color", Color(1.0, 0.92, 0.80))
	vbox.add_child(sub)
	for cfg in [["TENTAR DE NOVO", "retry"], ["VOLTAR AO MENU", "menu"]]:
		var b := Button.new()
		b.text = cfg[0]
		b.custom_minimum_size = Vector2(440, 76)
		b.add_theme_font_size_override("font_size", 30)
		var action: String = cfg[1]
		b.pressed.connect(func() -> void:
			get_tree().paused = false
			if action == "retry":
				get_tree().reload_current_scene()
			else:
				get_tree().change_scene_to_file("res://codigo-fonte/cenas/menu.tscn"))
		vbox.add_child(b)
	get_tree().paused = true

func _refresh_hud() -> void:
	# Barras com lerp: dano/cura deslizam em vez de pular (jogo gostoso).
	# Estamina acompanha mais rapido pra nao esconder o custo do golpe.
	var delta := get_process_delta_time()
	if local_player:
		var hp_target: float = 100.0 * local_player.hp / local_player.max_hp
		var st_target: float = 100.0 * local_player.stamina / local_player.max_stamina
		_animate_bar(_hp_bar, hp_target, delta)
		_stamina_bar.value = lerpf(_stamina_bar.value, st_target, 1.0 - exp(-14.0 * delta))
	if boss and not boss.dead and not boss.dormant and local_player and local_player.global_position.z < -38.0:
		_boss_bar.visible = true
		_boss_label.visible = true
		_animate_bar(_boss_bar, 100.0 * boss.hp / boss.max_hp, delta)

# ---------- Entrada / loop ----------

# ---------- Cutscene de saque (v3, pedido do Barbosa) ----------
func _start_draw_cutscene() -> void:
	if local_player == null:
		return
	_cutscene_t = 0.0
	_cutscene_drawn = false
	_cutscene_anim_started = false
	local_player.controls_locked = true
	local_player.set_sword_drawn(false) # espada na cintura
	local_player.rotation.y = 0.0
	local_player.cam_yaw = 0.85 # camera cinematografica de lado/frente
	local_player.cam_pitch = -0.06
	local_player.cam_dist_override = 2.9 # bem perto do personagem
	local_player._cam_dist = 2.9
	if local_player._cam_spring:
		local_player._cam_spring.spring_length = 2.9
	if local_player._cam_pivot:
		local_player._cam_pivot.rotation = Vector3(-0.06, 0.85, 0)
		local_player._cam_pivot.global_position = local_player.global_position + Vector3(0, 1.45, 0)
	local_player.play_anim("idle", 0.1)
	# Barras de cinema + texto curto.
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	for top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color(0, 0, 0, 0.92)
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		bar.offset_bottom = 64 if top else 0
		bar.offset_top = 0 if top else -64
		layer.add_child(bar)
		_cutscene_bars.append(bar)
	_cutscene_label = Label.new()
	_cutscene_label.text = "Vale das Cinzas — toque para pular"
	_cutscene_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cutscene_label.add_theme_font_size_override("font_size", 26)
	_cutscene_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.72))
	_cutscene_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_cutscene_label.position = Vector2(-400, -118)
	_cutscene_label.size = Vector2(800, 36)
	layer.add_child(_cutscene_label)
	_cutscene_bars.append(layer)

func _update_cutscene(delta: float) -> void:
	if _cutscene_t < 0.0 or local_player == null:
		return
	_cutscene_t += delta
	# Camera gira devagar em volta enquanto ele saca a espada.
	local_player.cam_yaw = lerpf(0.85, 0.0, clampf(_cutscene_t / 2.0, 0.0, 1.0))
	local_player.cam_pitch = lerpf(-0.06, -0.20, clampf(_cutscene_t / 2.0, 0.0, 1.0))
	# v4: aos 0,25s comeca a animacao de saque keyframada nos ossos
	# (1,2s); a lamina troca da bainha pra mao no meio do puxao.
	if _cutscene_t >= 0.25 and not _cutscene_anim_started:
		_cutscene_anim_started = true
		local_player.play_draw_animation()
	if _cutscene_t >= 0.87 and not _cutscene_drawn:
		_cutscene_drawn = true
		local_player.set_sword_drawn(true) # lamina sai da bainha pra mao
		local_player._spawn_slash_trail(false, 3) # arco de luz do saque
		_spawn_sparks(local_player.global_position + Vector3(0, 1.25, 0), Color(1.0, 0.9, 0.6, 1.0))
	if _cutscene_t >= 2.1:
		_end_cutscene()

func _end_cutscene() -> void:
	if _cutscene_t < 0.0:
		return
	_cutscene_t = -1.0
	if local_player:
		local_player.set_sword_drawn(true)
		local_player.play_anim("idle", 0.2)
		local_player.controls_locked = false
		local_player.cam_dist_override = -1.0
		local_player.cam_yaw = 0.0
		local_player.cam_pitch = -0.20
	for node in _cutscene_bars:
		if is_instance_valid(node):
			node.queue_free()
	_cutscene_bars.clear()
	_show_msg(str(PHASES[_phase - 1]["nome"]), 3.5)
	_refresh_objective()

func _input(event: InputEvent) -> void:
	if _cutscene_t >= 0.0:
		if (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed):
			_end_cutscene()
			return
	if _game_over and local_player and local_player.dead:
		if event is InputEventScreenTouch and event.pressed:
			get_tree().change_scene_to_file("res://codigo-fonte/cenas/menu.tscn")
		if event is InputEventMouseButton and event.pressed:
			get_tree().change_scene_to_file("res://codigo-fonte/cenas/menu.tscn")
	# Arrastar no lado direito da tela gira a camera.
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		var vp := get_viewport().get_visible_rect().size
		if t.pressed and t.position.x > vp.x * 0.45 and t.position.y < vp.y * 0.62:
			_cam_touch_id = t.index
		elif not t.pressed and t.index == _cam_touch_id:
			_cam_touch_id = -1
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _cam_touch_id and local_player:
			local_player.rotate_camera(d.relative.x * 0.006, d.relative.y * 0.005)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		var m := event as InputEventMouseMotion
		if local_player:
			local_player.rotate_camera(m.relative.x * 0.006, m.relative.y * 0.005)

var _shot_frames := 0
var _combo_test_t := -1.0
var _combo_test_stage := 0
var _combo_test_start_y := 0.0
var _combo_test_max_y := 0.0
var _lerp_test_t := 0.0
var _lerp_stage := 0
var _v3_test_t := 0.0
var _v3_stage := 0
var _v4_test_t := 0.0
var _v4_stage := 0
var _v3_cam_yaw_before := 0.0
func _process(delta: float) -> void:
	_update_adaptive_quality(delta)
	_shot_frames += 1
	# --shot-v14 / --shot-v14-host: spawn solo e sala, vila+personagem.
	if _shot_frames == 35 and (OS.get_cmdline_user_args().has("--shot-v14") or OS.get_cmdline_user_args().has("--shot-v14-host")):
		var host_shot := OS.get_cmdline_user_args().has("--shot-v14-host")
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://preview_v14_host.png" if host_shot else "res://preview_v14.png")
		var cam := get_viewport().get_camera_3d()
		print("SHOT_V14_OK modo=", GameState.mode, " status=", _status_label.text,
			" player_pos=", local_player.global_position, " cam_pitch=", local_player.cam_pitch,
			" player_no_quadro=", cam.is_position_in_frustum(local_player.global_position + Vector3(0, 1, 0)) if cam else false,
			" vila_no_quadro=", cam.is_position_in_frustum(Vector3(0, 2, -14)) if cam else false,
			" occlusion=", ProjectSettings.get_setting("rendering/occlusion_culling/use_occlusion_culling"),
			" draw_calls=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			" prims=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		get_tree().quit()
	# --shot-v13: spawn com tutorial/objetivo da Fase 1 na tela.
	if _shot_frames == 35 and OS.get_cmdline_user_args().has("--shot-v13"):
		_tutorial_step = 1
		_refresh_objective()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://preview_v13.png")
		var dormant_n := 0
		for eid in enemies:
			if enemies[eid].dormant:
				dormant_n += 1
		print("SHOT_V13_OK fase=", _phase, " objetivo=", _objective_label.text,
			" dormentes=", dormant_n, "/", enemies.size(),
			" ranged=", _opt_ranged_nodes, " occluders=", _opt_occluders,
			" draw_calls=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			" prims=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			" glow=", _env.glow_enabled if _env else false)
		get_tree().quit()
	# --test-v13: tutorial -> fase 2 -> save/load -> vitoria (sem poluir save real).
	if OS.get_cmdline_user_args().has("--test-v13") and local_player:
		_v13_test_t += delta
		if _v13_stage == 0 and _v13_test_t > 0.3:
			_v13_stage = 1
			_end_cutscene() # no jogo real o tutorial comeca apos o saque
			local_player.input_vector = Vector2(0, -1)
			_update_tutorial(0.8)
			local_player.input_vector = Vector2.ZERO
			print("V13_TEST tutorial_mover passo=", _tutorial_step, " texto=", _objective_label.text)
			_on_player_action("attack")
			_on_player_action("dash")
			local_player.set_blocking(true)
			_update_tutorial(0.5)
			local_player.set_blocking(false)
			print("V13_TEST tutorial_golpes passo=", _tutorial_step)
			local_player.global_position = Vector3(0, 0.2, 2)
			toggle_lock_on()
			_update_tutorial(0.1)
			print("V13_TEST tutorial_mira passo=", _tutorial_step, " alvo=", _lock_target.display_name if _lock_target else "nenhum")
		elif _v13_stage == 1 and _v13_test_t > 0.8:
			_v13_stage = 2
			for eid in enemies:
				if enemies[eid].phase == 1:
					enemies[eid].take_damage(9999.0, local_player.global_position)
			print("V13_TEST fase1_limpa fase_atual=", _phase,
				" vivos_fase2=", _phase_alive_count(2),
				" dormente_fase3=", enemies[5].dormant,
				" selo_visivel=", _final_gate.visible)
		elif _v13_stage == 2 and _v13_test_t > 1.6:
			_v13_stage = 3
			_orbs_collected = 17
			local_player.hp = 77.0
			local_player.global_position = Vector3(-27, 0.2, -8)
			var saved := _save_game(true, SAVE_TEST_PATH)
			_phase = 1
			_orbs_collected = 0
			local_player.hp = 120.0
			var loaded := _load_save(SAVE_TEST_PATH)
			_activate_phase(_phase, false)
			print("V13_TEST save_binario salvou=", saved, " carregou=", loaded,
				" fase=", _phase, " orbes=", _orbs_collected,
				" vida=", local_player.hp, " pos=", local_player.global_position)
			DirAccess.remove_absolute(SAVE_TEST_PATH)
		elif _v13_stage == 3 and _v13_test_t > 2.2:
			_v13_stage = 4
			_activate_phase(5, false)
			print("V13_TEST fase5 selo_visivel=", _final_gate.visible,
				" chefe_dormente=", boss.dormant, " ranged=", _opt_ranged_nodes,
				" occluders=", _opt_occluders)
			boss.take_damage(99999.0, local_player.global_position)
			print("V13_TEST chefe_caiu vitoria=", _victory)
		elif _v13_stage == 4 and _v13_test_t > 4.2:
			print("V13_TEST fim tela_vitoria=", _victory_layer != null and _victory_layer.visible,
				" objetivo=", _objective_label.text)
			get_tree().quit()
		_refresh_hud()
		return
	# --shot-ceu: aponta a camera pra lua (print de conferencia do ceu)
	if _shot_frames == 5 and OS.get_cmdline_user_args().has("--shot-ceu") and local_player:
		local_player.cam_yaw = 0.42
		local_player.cam_pitch = 0.15
		if local_player._cam_pivot:
			local_player._cam_pivot.rotation = Vector3(0.15, 0.42, 0)
	if _shot_frames == 60 and OS.get_cmdline_user_args().has("--shot-v10"):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://preview_v10.png")
		var counts := {}
		var stack: Array = [self]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			counts[n.get_class()] = int(counts.get(n.get_class(), 0)) + 1
			for c in n.get_children():
				stack.append(c)
		print("NODE_COUNTS ", counts)
		print("SHOT_V10_OK draw_calls=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " objects=", Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), " prims=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " player_y=", local_player.global_position.y, " cam_pitch=", local_player.cam_pitch)
		get_tree().quit()
	if _shot_frames == 30 and OS.get_cmdline_user_args().has("--shot-v12"):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://preview_v12.png")
		print("SHOT_V12_OK draw_calls=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " prims=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " glow=", _env.glow_enabled if _env else false, " sat=", _env.adjustment_saturation if _env else 0.0)
		get_tree().quit()
	# --shot-v11: impacto com as 5 camadas (flash/faísca/barra fantasma)
	if OS.get_cmdline_user_args().has("--shot-v11") and local_player and enemies.has(1):
		var alvo11 = enemies[1]
		if _shot_frames == 5:
			for eid in enemies:
				enemies[eid]._action_timer = 999.0
			alvo11.hp = 500.0
			alvo11.max_hp = 500.0
			local_player.global_position = Vector3(0, 0.2, 6.0)
			local_player.velocity = Vector3.ZERO
			local_player.rotation.y = 0.0
			alvo11.global_position = local_player.global_position + Vector3(0.2, 0.2, -2.1)
			alvo11.rotation.y = PI
			_v11_enemy_start = alvo11.global_position
			local_player.cam_yaw = 0.35
			local_player.cam_pitch = -0.14
			if local_player._cam_pivot:
				local_player._cam_pivot.rotation = Vector3(-0.14, 0.35, 0)
				local_player._cam_pivot.global_position = local_player.global_position + Vector3(0, 1.55, 0)
			toggle_lock_on()
			_reset_bar(_target_bar, 100.0)
		elif _shot_frames == 20 and _v11_stage == 0:
			_v11_stage = 1
			local_player.stamina = local_player.max_stamina
			local_player.try_attack() # flash+faísca+knock+shake+hitstop
			print("V11_TEST impacto hp=", alvo11.hp, " knock=", alvo11._knockback_vel.length(),
				" shake=", local_player._shake_strength, " time_scale=", Engine.time_scale,
				" meshes_flash=", alvo11._mesh_instances.size(),
				" override=", alvo11._mesh_instances[0]["mi"].material_override != null if alvo11._mesh_instances.size() > 0 else false)
		elif _shot_frames == 21 and _v11_stage == 1:
			_v11_stage = 2
			alvo11.hit_flash(2.0) # segura o piscar pro print (render software e lento)
			for entry in alvo11._mesh_instances:
				var mi11 := entry["mi"] as MeshInstance3D
				print("V11_MESH nome=", mi11.name, " visivel=", mi11.visible, " surfaces=", mi11.mesh.get_surface_count() if mi11.mesh else -1, " aabb=", mi11.get_aabb(), " override=", mi11.material_override)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://preview_v11.png")
			var ghost_v := -1.0
			if _bar_fx.has(_target_bar):
				ghost_v = (_bar_fx[_target_bar]["ghost"] as ProgressBar).value
			print("SHOT_V11_OK barra=", snappedf(_target_bar.value, 0.1),
				" fantasma=", snappedf(ghost_v, 0.1), " alvo_visivel=", _target_bar.visible)
		elif _v11_stage == 2:
			_v11_t += delta
			_update_combo_and_target(delta)
			if _v11_t > 1.2:
				var ghost_v2 := -1.0
				if _bar_fx.has(_target_bar):
					ghost_v2 = (_bar_fx[_target_bar]["ghost"] as ProgressBar).value
				print("V11_TEST fim deslocado=", snappedf(alvo11.global_position.distance_to(_v11_enemy_start), 0.01),
					" barra=", snappedf(_target_bar.value, 0.1), " fantasma=", snappedf(ghost_v2, 0.1),
					" time_scale=", Engine.time_scale)
				get_tree().quit()
	if _shot_frames == 25 and OS.get_cmdline_user_args().has("--shot"):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://preview_godot.png")
		print("SHOT_OK")
		get_tree().quit()
	if _shot_frames == 40 and OS.get_cmdline_user_args().has("--shot-arte"):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://preview_arte_referencia.png")
		print("SHOT_ARTE_OK")
		get_tree().quit()
	if _shot_frames == 40 and OS.get_cmdline_user_args().has("--shot-v7"):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://preview_v7.png")
		print("SHOT_V7_OK cine_nodes=", _cine_nodes.size())
		get_tree().quit()
	if _shot_frames == 40 and OS.get_cmdline_user_args().has("--shot-v7-janela"):
		var cam := Camera3D.new()
		cam.position = Vector3(-3.4, 2.1, -4.0)
		add_child(cam)
		cam.look_at(Vector3(-9.5, 1.9, -4.0))
		cam.current = true
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://preview_v7_janela.png")
		print("SHOT_V7_JANELA_OK")
		get_tree().quit()
	if _shot_frames == 40 and OS.get_cmdline_user_args().has("--shot-reflexo"):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://preview_reflexo.png")
		print("SHOT_REFLEXO_OK wet_nodes=", _wet_nodes.size())
		get_tree().quit()
	if _shot_frames == 25 and OS.get_cmdline_user_args().has("--shot-ceu"):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://preview_ceu_lua.png")
		print("SHOT_CEU_OK")
		get_tree().quit()
	# --shot-mao: close da mao direita empunhando (katana no osso)
	if OS.get_cmdline_user_args().has("--shot-mao") and local_player:
		if _shot_frames == 5:
			for eid in enemies:
				enemies[eid]._action_timer = 999.0
				enemies[eid].global_position += Vector3(0, 0, -30)
			local_player.global_position = Vector3(-2.0, 0.2, 14.0)
			local_player.velocity = Vector3.ZERO
			local_player.rotation.y = 0.0
			local_player.controls_locked = true # segura a pose de guarda
			local_player.set_sword_drawn(true)
			local_player.play_draw_animation()
			if local_player._anim:
				local_player._anim.seek(1.15, true)
				local_player._anim.pause()
			local_player.cam_dist_override = 2.2
			local_player._cam_dist = 2.2
			local_player.cam_yaw = 2.0 # frente/lado: ve a mao e a lamina
			local_player.cam_pitch = -0.04
			if local_player._cam_pivot:
				local_player._cam_pivot.rotation = Vector3(-0.04, 2.0, 0)
				local_player._cam_pivot.global_position = local_player.global_position + Vector3(0, 1.25, 0)
			if local_player._cam_spring:
				local_player._cam_spring.spring_length = 2.2
		if _shot_frames == 35:
			var att = local_player._katana_hand.get_parent() if local_player._katana_hand else null
			var att2 = local_player._katana_waist.get_parent() if local_player._katana_waist else null
			print("MAO_TEST katana_osso=", att.bone_name if att else "sem",
				" bainha_osso=", att2.bone_name if att2 else "sem",
				" mao=", local_player.hand_global_position().snapped(Vector3.ONE * 0.01),
				" katana=", local_player._katana_hand.global_position.snapped(Vector3.ONE * 0.01) if local_player._katana_hand else "sem")
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://preview_mao_v4.png")
			print("SHOT_MAO_OK")
			get_tree().quit()
	# --shot-combate: encena lock-on + ataque pra conferir o combate souls-like
	if OS.get_cmdline_user_args().has("--shot-combate") and local_player and enemies.has(1):
		var bandido = enemies[1]
		if _shot_frames == 5:
			for eid in enemies:
				enemies[eid]._action_timer = 999.0 # congela viloes pra encenacao do print
			local_player.global_position = bandido.global_position + Vector3(1.6, 0, 2.6)
			local_player.cam_yaw = 0.55
			local_player.cam_pitch = -0.12
			if local_player._cam_pivot:
				local_player._cam_pivot.rotation = Vector3(-0.12, 0.55, 0)
			toggle_lock_on()
			print("COMBATE lock=", _lock_target.display_name if _lock_target else "nenhum")
		if _shot_frames == 23:
			local_player.hp = local_player.max_hp
			local_player.stamina = local_player.max_stamina
			local_player._action_timer = 0.0
			local_player.global_position = bandido.global_position + Vector3(1.1, 0, 1.5)
			var stamina_before: float = local_player.stamina
			local_player.try_attack()
			local_player.set_blocking(false)
			local_player._action_timer = 0.0
			local_player.set_blocking(true)
			print("COMBATE stamina ", stamina_before, "->", local_player.stamina,
					" parry_window=", local_player.in_parry_window(),
					" bandido_hp=", bandido.hp)
			local_player.set_blocking(false)
		if _shot_frames == 25:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://preview_combate.png")
			print("SHOT_COMBATE_OK")
			get_tree().quit()
	# --shot-combo: encena pulo + combo de 4 golpes com buffer + telegrafia
	if OS.get_cmdline_user_args().has("--shot-combo") and local_player and enemies.has(1):
		var alvo = enemies[1]
		if _combo_test_t < 0.0:
			_combo_test_t = 0.0
			for eid in enemies:
				enemies[eid]._action_timer = 999.0
			alvo.hp = 500.0
			alvo.max_hp = 500.0
			alvo.global_position = Vector3(0, 0.2, -8)
			alvo.rotation.y = PI
			local_player.global_position = Vector3(0, 0.2, 6)
			local_player.cam_yaw = 0.0
			local_player.cam_pitch = -0.18
			if local_player._cam_pivot:
				local_player._cam_pivot.rotation = Vector3(-0.18, 0, 0)
		_combo_test_t += delta
		_combo_test_max_y = maxf(_combo_test_max_y, local_player.global_position.y)
		if _combo_test_stage == 0 and _combo_test_t > 0.3:
			_combo_test_stage = 1
			_combo_test_start_y = local_player.global_position.y
			local_player.try_jump()
			print("COMBO_TEST pulo vy=", local_player.velocity.y)
		elif _combo_test_stage == 1 and _combo_test_t > 1.6:
			_combo_test_stage = 2
			print("COMBO_TEST pouso y=", local_player.global_position.y,
				" altura_max=", _combo_test_max_y - _combo_test_start_y,
				" no_chao=", local_player.is_on_floor(), " airborne=", local_player._airborne)
			local_player.global_position = alvo.global_position + Vector3(0.4, 0.2, 2.0)
			local_player.rotation.y = 0.0
			local_player.cam_yaw = 0.55
			local_player.cam_pitch = -0.1
			if local_player._cam_pivot:
				local_player._cam_pivot.rotation = Vector3(-0.1, 0.55, 0)
			toggle_lock_on()
			local_player.stamina = local_player.max_stamina
			local_player.try_attack()
			print("COMBO_TEST corte1 step=", local_player._combo_step, " alvo_hp=", alvo.hp)
		elif _combo_test_stage == 2 and _combo_test_t > 1.78:
			_combo_test_stage = 3
			local_player.try_attack() # buffer durante o corte 1
			print("COMBO_TEST buffer1=", local_player._combo_buffered)
		elif _combo_test_stage == 3 and _combo_test_t > 2.12:
			_combo_test_stage = 4
			print("COMBO_TEST corte2 step=", local_player._combo_step, " alvo_hp=", alvo.hp)
			local_player.try_attack()
		elif _combo_test_stage == 4 and _combo_test_t > 2.5:
			_combo_test_stage = 5
			print("COMBO_TEST corte3 step=", local_player._combo_step, " alvo_hp=", alvo.hp)
			local_player.try_attack()
		elif _combo_test_stage == 5 and _combo_test_t > 2.74 and not _juice_shot_done:
			_juice_shot_done = true
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://preview_juice.png")
			print("SHOT_JUICE_OK combo=", _combo_count, " step=", local_player._combo_step, " target_bar=", _target_bar.visible, " rect=", _target_bar.get_global_rect(), " val=", _target_bar.value)
		elif _combo_test_stage == 5 and _combo_test_t > 3.0:
			_combo_test_stage = 6
			print("COMBO_TEST corte4 step=", local_player._combo_step, " alvo_hp=", alvo.hp)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://preview_combo.png")
			print("SHOT_COMBO_OK")
		elif _combo_test_stage == 6 and _combo_test_t > 3.9:
			_combo_test_stage = 7
			# Solta o vilao: ele tem que telegrafar ("prepara") antes de cortar.
			alvo._action_timer = 0.0
			alvo._attack_cooldown = 0.0
			alvo._telegraph_timer = 0.0
			local_player.hp = local_player.max_hp
			print("COMBO_TEST telegrafia armada, jogador_hp=", local_player.hp)
		elif _combo_test_stage == 7 and _combo_test_t > 4.35:
			_combo_test_stage = 8
			print("COMBO_TEST telegrafando=", alvo._telegraph_timer > 0.0,
				" combo_vilao=", alvo._combo_left, " jogador_hp=", local_player.hp)
		elif _combo_test_stage == 8 and _combo_test_t > 5.6:
			print("COMBO_TEST fim step=", local_player._combo_step, " alvo_hp=", alvo.hp,
				" jogador_hp=", local_player.hp, " stamina=", local_player.stamina)
			get_tree().quit()
	if local_player == null:
		return
	# --test-v4: saque/cortes keyframados nos ossos + orbes do vilao
	if OS.get_cmdline_user_args().has("--test-v4"):
		_v4_test_t += delta
		_update_cutscene(delta)
		if _v4_stage == 0 and _v4_test_t > 0.95:
			_v4_stage = 1
			print("V4_TEST saque anim=", local_player.current_anim(),
				" drawn=", local_player.sword_drawn,
				" mao_rel=", (local_player.hand_global_position() - local_player.global_position).snapped(Vector3.ONE * 0.01))
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://preview_saque_v4.png")
			print("SHOT_SAQUE_V4_OK")
		elif _v4_stage == 1 and _v4_test_t > 2.3:
			_v4_stage = 2
			print("V4_TEST fim_cutscene locked=", local_player.controls_locked,
				" drawn=", local_player.sword_drawn,
				" orbes_total=", _orbs_total,
				" orbes_no_chao=", get_tree().get_nodes_in_group("collectibles").size())
			for eid in enemies:
				enemies[eid]._action_timer = 999.0
			var alvo = enemies[1]
			local_player.global_position = Vector3(0, 0.2, 2.0)
			local_player.velocity = Vector3.ZERO
			local_player.rotation.y = 0.0
			local_player.cam_yaw = 0.35
			local_player.cam_pitch = -0.14
			if local_player._cam_pivot:
				local_player._cam_pivot.rotation = Vector3(-0.14, 0.35, 0)
				local_player._cam_pivot.global_position = local_player.global_position + Vector3(0, 1.55, 0)
			alvo.global_position = local_player.global_position + Vector3(0.3, 0.2, -2.2)
			alvo.rotation.y = PI
			alvo.take_damage(999.0, local_player.global_position) # derrota: orbes voam
			print("V4_TEST bandido_derrotado orbes_voando=", get_tree().get_nodes_in_group("flying_orbs").size())
		elif _v4_stage == 2 and _v4_test_t > 2.85:
			_v4_stage = 3
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://preview_orbes_v4.png")
			print("SHOT_ORBES_V4_OK voando=", get_tree().get_nodes_in_group("flying_orbs").size(),
				" coletadas=", _orbs_collected)
		elif _v4_stage == 3 and _v4_test_t > 3.9:
			_v4_stage = 4
			print("V4_TEST orbes_coletadas=", _orbs_collected, "/", _orbs_total)
			var alvo2 = enemies[2]
			alvo2.hp = 500.0
			alvo2.max_hp = 500.0
			alvo2.global_position = local_player.global_position + Vector3(0.2, 0.2, -2.0)
			alvo2.rotation.y = PI
			local_player.stamina = local_player.max_stamina
			local_player.try_attack()
			print("V4_TEST corte1 anim=", local_player.current_anim(), " alvo_hp=", alvo2.hp)
		elif _v4_stage == 4 and _v4_test_t > 4.08:
			_v4_stage = 5
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://preview_ataque_v4.png")
			print("SHOT_ATAQUE_V4_OK anim=", local_player.current_anim())
			local_player.try_attack() # buffer pro corte 2
		elif _v4_stage == 5 and _v4_test_t > 4.45:
			_v4_stage = 6
			print("V4_TEST corte2 step=", local_player._combo_step, " anim=", local_player.current_anim())
			local_player.try_attack()
		elif _v4_stage == 6 and _v4_test_t > 4.80:
			_v4_stage = 7
			print("V4_TEST corte3 step=", local_player._combo_step, " anim=", local_player.current_anim())
			local_player.try_attack()
		elif _v4_stage == 7 and _v4_test_t > 5.30:
			_v4_stage = 8
			print("V4_TEST corte4 step=", local_player._combo_step, " anim=", local_player.current_anim(),
				" alvo_hp=", enemies[2].hp, " orbes=", _orbs_collected)
			get_tree().quit()
		_refresh_hud()
		return
	# --test-v3: cutscene de saque + camera desacoplada + ataque
	if OS.get_cmdline_user_args().has("--test-v3"):
		_v3_test_t += delta
		_update_cutscene(delta)
		if _v3_stage == 0 and _v3_test_t > 1.0:
			_v3_stage = 1
			print("V3_TEST cutscene t=", snappedf(_cutscene_t, 0.01), " drawn=", local_player.sword_drawn, " locked=", local_player.controls_locked)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://preview_saque.png")
			print("SHOT_SAQUE_OK")
		elif _v3_stage == 1 and _v3_test_t > 2.4:
			_v3_stage = 2
			print("V3_TEST fim_cutscene locked=", local_player.controls_locked, " drawn=", local_player.sword_drawn, " cam_dist=", snappedf(local_player._cam_dist, 0.01))
			# Anda pra esquerda: corpo vira, camera NAO pode girar junto.
			_v3_cam_yaw_before = local_player.cam_yaw
			local_player.input_vector = Vector2(-1, 0)
		elif _v3_stage == 2 and _v3_test_t > 3.4:
			_v3_stage = 3
			print("V3_TEST camera_yaw ", snappedf(_v3_cam_yaw_before, 0.001), "->", snappedf(local_player.cam_yaw, 0.001),
				" corpo_yaw=", snappedf(local_player.rotation.y, 0.01),
				" pos=", local_player.global_position, " spd=", snappedf(Vector2(local_player.velocity.x, local_player.velocity.z).length(), 0.01))
			local_player.input_vector = Vector2.ZERO
			# Ataque com corpo inteiro perto de um bandido.
			var alvo = enemies[1]
			for eid in enemies:
				enemies[eid]._action_timer = 999.0
			local_player.global_position = Vector3(0, 0.2, 2.0)
			local_player.velocity = Vector3.ZERO
			local_player.cam_yaw = 0.35
			local_player.cam_pitch = -0.14
			if local_player._cam_pivot:
				local_player._cam_pivot.rotation = Vector3(-0.14, 0.35, 0)
				local_player._cam_pivot.global_position = local_player.global_position + Vector3(0, 1.55, 0)
			alvo.global_position = local_player.global_position + Vector3(0.3, 0.2, -2.0)
			alvo.rotation.y = PI
			local_player.rotation.y = 0.0
			local_player.stamina = local_player.max_stamina
			local_player.try_attack()
			print("V3_TEST ataque step=", local_player._combo_step, " katana_mao=", local_player._katana_hand.visible if local_player._katana_hand else "sem")
		elif _v3_stage == 3 and _v3_test_t > 3.50:
			_v3_stage = 4
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://preview_ataque_v3.png")
			print("SHOT_ATAQUE_V3_OK model_rot=", local_player._model.rotation)
		elif _v3_stage == 4 and _v3_test_t > 4.2:
			print("V3_TEST fim model_rot=", local_player._model.rotation, " cam_dist=", snappedf(local_player._cam_dist, 0.01))
			get_tree().quit()
		_refresh_hud()
		return
	# --test-lerp: mede arranque/freio suaves e barra deslizando
	if OS.get_cmdline_user_args().has("--test-lerp"):
		_lerp_test_t += delta
		var spd := Vector2(local_player.velocity.x, local_player.velocity.z).length()
		if _lerp_stage == 0 and _lerp_test_t > 0.3:
			_lerp_stage = 1
			local_player.input_vector = Vector2(0, -1) # joystick cheio pra frente
			local_player.hp = 40.0 # barra de vida tem que deslizar ate 33%
			print("LERP_TEST arranque comecou spd=", snappedf(spd, 0.01))
		elif _lerp_stage == 1 and _lerp_test_t > 0.45:
			_lerp_stage = 2
			print("LERP_TEST apos 0.15s spd=", snappedf(spd, 0.01), " barra_hp=", snappedf(_hp_bar.value, 0.1))
		elif _lerp_stage == 2 and _lerp_test_t > 0.9:
			_lerp_stage = 3
			print("LERP_TEST apos 0.6s spd=", snappedf(spd, 0.01), " barra_hp=", snappedf(_hp_bar.value, 0.1))
			local_player.input_vector = Vector2.ZERO # solta: freio suave
		elif _lerp_stage == 3 and _lerp_test_t > 1.05:
			_lerp_stage = 4
			print("LERP_TEST freio 0.15s spd=", snappedf(spd, 0.01))
		elif _lerp_stage == 4 and _lerp_test_t > 1.6:
			print("LERP_TEST parado spd=", snappedf(spd, 0.01), " barra_hp=", snappedf(_hp_bar.value, 0.1))
			get_tree().quit()
		_refresh_hud()
		return
	_update_cutscene(delta)
	if not _victory and not _game_over:
		_elapsed += delta
	_update_tutorial(delta)
	# Teclado + joystick
	var kb := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var joy: Vector2 = _joystick.value
	local_player.input_vector = joy if joy.length() > kb.length() else kb
	if Input.is_action_just_pressed("attack"):
		local_player.try_attack()
	if Input.is_action_just_pressed("spin"):
		local_player.try_spin()
	if Input.is_action_just_pressed("dash"):
		local_player.try_dash()
	local_player.set_blocking(Input.is_action_pressed("block") or _touch_blocking)
	if Input.is_action_just_pressed("lock_on"):
		toggle_lock_on()
	if Input.is_action_just_pressed("jump"):
		local_player.try_jump()
	_update_lock_on(delta)
	_update_combo_and_target(delta)
	_refresh_hud()
	_update_reactive_surfaces()
	_update_parallax()
	_update_area_and_shrine(delta)
	if Input.is_key_pressed(KEY_F) and not _f_was_pressed:
		_toggle_effects()
	_f_was_pressed = Input.is_key_pressed(KEY_F)

	# Sincronizacao de rede (~12x por segundo)
	if multiplayer.multiplayer_peer and GameState.mode != "solo":
		_sync_timer -= delta
		if _sync_timer <= 0.0:
			_sync_timer = 0.08
			rpc("sync_player", local_player.global_position, local_player.rotation.y, local_player.current_anim(), local_player.hp)
			if multiplayer.is_server():
				var states: Array = []
				for eid in enemies:
					var e = enemies[eid]
					states.append([eid, e.global_position, e.rotation.y, e.current_anim(), e.hp])
				rpc("sync_enemies", states)

# ---------- v13: fases, tutorial, save, otimizacao ----------
# Inicio-meio-fim (pedido do Barbosa): Fase 1 tutorial na vila
# aprendendo os golpes, fases seguintes cada vez mais dificeis nas
# areas que ja existiam, chefe no fim, vitoria/derrota com retry.
# Level design do video: layout (caminho guiado + marcador), ritmo
# (luta -> respiro com cura/recompensa -> luta mais dura) e
# recompensa (orbes voando + cura ao fechar cada fase).

func _is_test_or_shot() -> bool:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot") or arg.begins_with("--test"):
			return true
	return false

func _phase_alive_count(phase_num: int) -> int:
	var n := 0
	for eid in enemies:
		var e = enemies[eid]
		if e.phase == phase_num and not e.dead:
			n += 1
	return n

func _activate_phase(phase_num: int, announce: bool = true) -> void:
	_phase = clampi(phase_num, 1, PHASES.size())
	for eid in enemies:
		var e = enemies[eid]
		if e.phase < _phase:
			if not e.dead:
				e.mark_defeated_silent()
		elif e.phase == _phase:
			if not e.dead:
				e.set_dormant(false)
		else:
			e.set_dormant(true)
	# Selo do torii final so abre na Fase 5.
	var sealed := _phase < PHASES.size() and not _victory
	if _final_gate:
		_final_gate.visible = sealed
		for c in _final_gate.get_children():
			if c is CollisionShape3D:
				(c as CollisionShape3D).disabled = not sealed
	if _objective_marker:
		var center: Vector3 = PHASES[_phase - 1]["centro"]
		_objective_marker.global_position = center + Vector3(0, 10, 0)
		_objective_marker.visible = not _victory
		if _objective_marker_label:
			_objective_marker_label.global_position = center + Vector3(0, 6.5, 0)
			_objective_marker_label.visible = not _victory
	_refresh_objective()
	if announce:
		_show_banner(str(PHASES[_phase - 1]["nome"]))

func _refresh_objective() -> void:
	if _phase_label == null:
		return
	if _victory:
		_phase_label.text = "VALE DAS CINZAS - CONCLUIDO"
		_objective_label.text = "General Kage derrotado. Salve, explore ou comece de novo no menu."
		return
	_phase_label.text = "FASE %d/%d - %s" % [_phase, PHASES.size(),
		str(PHASES[_phase - 1]["nome"]).split(" - ")[1]]
	if _phase == 1 and _tutorial_step < TUTORIAL_TEXTS.size():
		_objective_label.text = TUTORIAL_TEXTS[_tutorial_step]
	else:
		var left := _phase_alive_count(_phase)
		_objective_label.text = "%s  (%d vilao%s restante%s)" % [
			str(PHASES[_phase - 1]["objetivo"]), left,
			"" if left == 1 else "es", "" if left == 1 else "s"]

func _show_banner(text: String) -> void:
	if _banner_label == null:
		return
	_banner_label.text = text
	_banner_label.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(2.2)
	tw.tween_property(_banner_label, "modulate:a", 0.0, 0.8)

func _on_player_action(action_name: String) -> void:
	if _phase != 1 or _victory:
		return
	if _tutorial_step == 1 and action_name == "attack":
		_tutorial_step = 2
	elif _tutorial_step == 2 and action_name == "dash":
		_tutorial_step = 3
		_tutorial_block_t = 0.0
	else:
		return
	_refresh_objective()

func _update_tutorial(delta: float) -> void:
	if _phase != 1 or local_player == null or local_player.dead or _victory:
		return
	if _tutorial_step == 0:
		if local_player.input_vector.length() > 0.35:
			_tutorial_move_t += delta
			if _tutorial_move_t >= 0.7:
				_tutorial_step = 1
				_refresh_objective()
	elif _tutorial_step == 3:
		if local_player.is_blocking():
			_tutorial_block_t += delta
			if _tutorial_block_t >= 0.45:
				_tutorial_step = 4
				_refresh_objective()
		else:
			_tutorial_block_t = 0.0
	elif _tutorial_step == 4:
		if _lock_target != null and is_instance_valid(_lock_target) and not _lock_target.dead:
			_tutorial_step = 5
			_show_msg("Golpes aprendidos! Agora derrote os 2 bandidos.", 3.0)
			_refresh_objective()

func _check_phase_clear() -> void:
	if _victory or _phase >= PHASES.size():
		return
	if _phase_alive_count(_phase) > 0:
		_refresh_objective()
		return
	# Recompensa da fase: cura + orbes voando (ritmo: respiro merecido).
	var cleared := _phase
	if _phase == 1:
		_tutorial_step = 6
	if local_player and not local_player.dead:
		local_player.hp = minf(local_player.max_hp, local_player.hp + 45.0)
		_spawn_flying_orbs(local_player.global_position + Vector3(0, 2.2, 0), PHASE_REWARD_ORBS, true)
	_show_banner("FASE %d CONCLUIDA!" % cleared)
	_activate_phase(cleared + 1, false)
	_show_msg("%s - recompensa: +%d orbes e cura. Respire e siga o feixe dourado." % [
		str(PHASES[_phase - 1]["nome"]), PHASE_REWARD_ORBS], 4.0)
	_save_game(false) # checkpoint automatico ao fechar fase

func _on_boss_defeated() -> void:
	_victory = true
	_game_over = true
	_boss_bar.visible = false
	_boss_label.visible = false
	_refresh_objective()
	_save_game(false)
	# Espera as orbes voarem antes da tela de vitoria.
	await get_tree().create_timer(1.4).timeout
	_show_victory()

func _format_time(seconds: float) -> String:
	var total := int(seconds)
	return "%d:%02d" % [total / 60, total % 60]

func _show_victory() -> void:
	if _victory_layer:
		_victory_layer.visible = true
		return
	_victory_layer = CanvasLayer.new()
	_victory_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	_victory_layer.layer = 10
	add_child(_victory_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.04, 0.08, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_victory_layer.add_child(dim)
	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_CENTER)
	vbox.position = Vector2(-260, -190)
	vbox.size = Vector2(520, 380)
	vbox.add_theme_constant_override("separation", 16)
	_victory_layer.add_child(vbox)
	var title := Label.new()
	title.text = "VITORIA!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 58)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.40))
	vbox.add_child(title)
	var sub := Label.new()
	sub.text = "O General Kage caiu. O Vale das Cinzas esta livre.\nOrbes: %d/%d   Tempo: %s" % [
		_orbs_collected, _orbs_total, _format_time(_elapsed)]
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 24)
	sub.add_theme_color_override("font_color", Color(1.0, 0.95, 0.86))
	vbox.add_child(sub)
	for cfg in [["JOGAR DE NOVO (apaga o save)", "new"], ["VOLTAR AO MENU", "menu"]]:
		var b := Button.new()
		b.text = cfg[0]
		b.custom_minimum_size = Vector2(520, 72)
		b.add_theme_font_size_override("font_size", 27)
		var action: String = cfg[1]
		b.pressed.connect(func() -> void:
			get_tree().paused = false
			if action == "new":
				_clear_save()
				get_tree().reload_current_scene()
			else:
				get_tree().change_scene_to_file("res://codigo-fonte/cenas/menu.tscn"))
		vbox.add_child(b)
	if not _is_test_or_shot():
		get_tree().paused = true

# Save manual binario (video do @toodarkstudios0): dicionario gravado
# com store_var em user:// - nao e texto editavel, nao da pra trapacear
# abrindo o arquivo. Checkpoint no santuario + botao SALVAR + fase.
func _save_game(manual: bool = false, path_override: String = "",
		pos_override: Vector3 = Vector3.INF) -> bool:
	if GameState.mode != "solo" and path_override == "":
		if manual:
			_show_msg("Save e so no modo solo.", 2.5)
		return false
	if _is_test_or_shot() and path_override == "":
		return false # teste/print nao polui o save de verdade
	if local_player == null:
		return false
	var pos := local_player.global_position if pos_override == Vector3.INF else pos_override
	var data := {
		"versao": 1,
		"fase": _phase,
		"orbes": _orbs_collected,
		"vida": local_player.hp,
		"personagem": GameState.character,
		"posicao": [pos.x, pos.y, pos.z],
		"tutorial": _tutorial_step,
		"concluido": _victory,
		"tempo": _elapsed,
	}
	var path := path_override if path_override != "" else SAVE_PATH
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		if manual:
			_show_msg("Nao consegui salvar.", 2.5)
		return false
	f.store_var(data)
	f.close()
	if manual:
		_show_msg("Jogo salvo! Fase %d, %d orbes." % [_phase, _orbs_collected], 2.5)
	return true

func _load_save(path_override: String = "") -> bool:
	if path_override == "" and (GameState.mode != "solo" or _is_test_or_shot()):
		return false
	var path := path_override if path_override != "" else SAVE_PATH
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var data = f.get_var()
	f.close()
	if typeof(data) != TYPE_DICTIONARY:
		return false
	_phase = clampi(int(data.get("fase", 1)), 1, PHASES.size())
	_orbs_collected = clampi(int(data.get("orbes", 0)), 0, _orbs_total)
	_tutorial_step = clampi(int(data.get("tutorial", 0)), 0, 6)
	_victory = bool(data.get("concluido", false))
	_elapsed = float(data.get("tempo", 0.0))
	if _victory:
		_phase = PHASES.size()
		_tutorial_step = 6
	if local_player:
		local_player.hp = clampf(float(data.get("vida", local_player.max_hp)),
			10.0, local_player.max_hp)
		var arr: Array = data.get("posicao", [])
		if arr.size() == 3:
			local_player.global_position = Vector3(
				clampf(float(arr[0]), -50.0, 50.0),
				clampf(float(arr[1]), 0.0, 8.0),
				clampf(float(arr[2]), -62.0, 24.0))
			local_player.start_position = local_player.global_position
			local_player.velocity = Vector3.ZERO
	_refresh_orbs_label()
	_refresh_hud()
	if path_override == "":
		_show_msg("Save carregado: Fase %d, %d orbes." % [_phase, _orbs_collected], 3.5)
	return true

func _clear_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)

func _build_objective_marker() -> void:
	# Feixe dourado no objetivo da fase: layout legivel de longe.
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.34
	mesh.bottom_radius = 0.34
	mesh.height = 20.0
	mesh.radial_segments = 12
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.82, 0.35, 0.32)
	mat.disable_depth_test = true
	mesh.material = mat
	_objective_marker = MeshInstance3D.new()
	_objective_marker.name = "MarcadorObjetivo"
	_objective_marker.mesh = mesh
	_objective_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_objective_marker.visibility_range_end = 140.0
	add_child(_objective_marker)
	_objective_marker_label = Label3D.new()
	_objective_marker_label.text = "OBJETIVO"
	_objective_marker_label.font_size = 72
	_objective_marker_label.modulate = Color(1.0, 0.85, 0.40)
	_objective_marker_label.outline_size = 12
	_objective_marker_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_objective_marker_label.no_depth_test = true
	_objective_marker_label.visibility_range_end = 140.0
	add_child(_objective_marker_label)

func _build_final_gate() -> void:
	# Selo vermelho atravessando o plato antes da fortaleza: chefe so
	# na Fase 5 (inicio-meio-fim de verdade, sem pular pro fim).
	_final_gate = StaticBody3D.new()
	_final_gate.name = "SeloFinal"
	_final_gate.collision_layer = 2
	_final_gate.collision_mask = 0
	_final_gate.position = Vector3(0, 0, -45.5)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(74, 6, 0.8)
	shape.shape = box
	shape.position.y = 3.0
	_final_gate.add_child(shape)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(74, 6, 0.35)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.95, 0.22, 0.16, 0.26)
	mesh.material = mat
	_final_gate_mesh = MeshInstance3D.new()
	_final_gate_mesh.mesh = mesh
	_final_gate_mesh.position.y = 3.0
	_final_gate_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_final_gate.add_child(_final_gate_mesh)
	var label := Label3D.new()
	label.text = "SELADO - complete as fases"
	label.font_size = 64
	label.modulate = Color(1.0, 0.55, 0.45)
	label.outline_size = 12
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(0, 4.6, 0.8)
	_final_gate.add_child(label)
	add_child(_final_gate)

func _apply_optimization() -> void:
	# Video do @peviradojogos: "o que voce nao ve, o jogo nao desenha".
	# Frustum culling ja e do motor; aqui: visibility range por tamanho
	# (LOD barato), lod_bias menor, label longe some, luz pontual sem
	# sombra. v14: occlusion culling DESLIGADO (escondia tudo no web).
	_opt_ranged_nodes = 0
	var stack: Array = [self]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var anc: Node = mi
			var is_character := false
			while anc != null and anc != self:
				if anc.is_in_group("players") or anc.is_in_group("enemies"):
					is_character = true
					break
				anc = anc.get_parent()
			if is_character:
				mi.visibility_range_end = 0.0 # v14: personagem nunca some
			elif mi.name != "Terreno" and not mi.name.begins_with("Parallax") \
					and mi.name != "MarcadorObjetivo" and mi.visibility_range_end == 0.0:
				var size_len := mi.get_aabb().size.length()
				if size_len < 1.6:
					mi.visibility_range_end = 34.0
				elif size_len < 3.5:
					mi.visibility_range_end = 48.0
				elif size_len < 7.0:
					mi.visibility_range_end = 68.0
				else:
					mi.visibility_range_end = 95.0
				mi.visibility_range_end_margin = 5.0
				mi.lod_bias = 0.8
				_opt_ranged_nodes += 1
		elif n is MultiMeshInstance3D:
			var mmi := n as MultiMeshInstance3D
			if mmi.visibility_range_end == 0.0:
				var count := mmi.multimesh.instance_count if mmi.multimesh else 0
				mmi.visibility_range_end = 42.0 if count > 200 else 62.0
				mmi.visibility_range_end_margin = 6.0
				_opt_ranged_nodes += 1
		elif n is Label3D:
			var l3 := n as Label3D
			if l3.visibility_range_end == 0.0:
				l3.visibility_range_end = 56.0
		elif n is OmniLight3D:
			(n as OmniLight3D).shadow_enabled = false
		for c in n.get_children():
			stack.append(c)

# ---------- Mundo aberto: pontos de interesse (sensacao RPG) ----------

func _build_points_of_interest() -> void:
	var torii := "res://cenario/modelos/torii.glb"
	var lanterna := "res://cenario/modelos/lanterna.glb"
	var arvore := "res://cenario/modelos/arvore.glb"
	var casa := "res://cenario/modelos/casa.glb"
	var rng := RandomNumberGenerator.new()
	rng.seed = 777

	# Santuario a oeste (cura o jogador), fim do caminho secundario
	var sy := _terrain_height(_shrine_pos.x, _shrine_pos.z)
	_place_torii(torii, Vector3(_shrine_pos.x, sy, _shrine_pos.z), PI / 2.0, 1.5)
	for dz in [-3.0, 3.0]:
		_place_model(lanterna, Vector3(_shrine_pos.x + 2.0, sy, _shrine_pos.z + dz), 0.0, 1.1)
		var l := OmniLight3D.new()
		l.position = Vector3(_shrine_pos.x + 2.0, sy + 1.6, _shrine_pos.z + dz)
		l.light_color = Color(1.0, 0.75, 0.45)
		l.light_energy = 1.1
		l.omni_range = 9.0
		add_child(l)
	for i in range(10):
		var x := _shrine_pos.x + rng.randf_range(-9.0, 9.0)
		var z := _shrine_pos.z + rng.randf_range(-9.0, 9.0)
		if Vector2(x, z).distance_to(Vector2(_shrine_pos.x, _shrine_pos.z)) < 4.0:
			continue
		_place_model(arvore, Vector3(x, _terrain_height(x, z) - 0.1, z), rng.randf_range(0, TAU), rng.randf_range(1.2, 1.9), true, Vector3(0.7, 3.2, 0.7))

	# Bosque a leste, fim do outro caminho
	for i in range(16):
		var x := 30.0 + rng.randf_range(-8.0, 10.0)
		var z := -30.0 + rng.randf_range(-9.0, 9.0)
		_place_model(arvore, Vector3(x, _terrain_height(x, z) - 0.1, z), rng.randf_range(0, TAU), rng.randf_range(1.3, 2.1), true, Vector3(0.7, 3.2, 0.7))
	_place_model(lanterna, Vector3(27, _terrain_height(27, -30), -30), 0.0, 1.1, true, Vector3(0.5, 1.6, 0.5))

	# Mirante ao sul, atras do spawn, olhando pra vila
	_place_torii(torii, Vector3(0, _terrain_height(0, 19), 19), 0.0, 1.4)
	_place_model(casa, Vector3(-9, _terrain_height(-9, 16), 16), PI / 2.0, 1.2, true)
	_place_model(casa, Vector3(9, _terrain_height(9, 15), 15), -PI / 2.0, 1.2, true)

	# Pedras espalhadas (MultiMesh: 1 draw call)
	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 0.7
	rock_mesh.height = 1.0
	rock_mesh.radial_segments = 7
	rock_mesh.rings = 4
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color(0.4, 0.4, 0.46)
	_apply_pbr_detail(rock_mat, 0.72, 1.0, 2.0) # v12: relevo sem geometria
	rock_mesh.material = rock_mat
	var rocks := MultiMesh.new()
	rocks.transform_format = MultiMesh.TRANSFORM_3D
	rocks.mesh = rock_mesh
	rocks.instance_count = 90
	for i in range(90):
		var x := rng.randf_range(-50.0, 50.0)
		var z := rng.randf_range(-62.0, 22.0)
		if absf(x) < 4.0 and z < 10.0 and z > -58.0:
			x += 7.0
		var sc := rng.randf_range(0.5, 2.4)
		var basis := Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3(sc, sc * 0.9, sc * 0.85))
		rocks.set_instance_transform(i, Transform3D(basis, Vector3(x, _terrain_height(x, z) + 0.1 * sc, z)))
	var rock_inst := MultiMeshInstance3D.new()
	rock_inst.multimesh = rocks
	add_child(rock_inst)
	# Pedras grandes perto do caminho tambem barram (EP.03)
	for i in range(90):
		var t := rocks.get_instance_transform(i)
		var sc := t.basis.get_scale().x
		if sc > 1.5 and absf(t.origin.x) < 20.0:
			_add_collision_box(t.origin + Vector3(0, 0.4 * sc, 0), Vector3(1.3, 1.1, 1.2) * sc)

	# Tufos de grama estilizados (MultiMesh: 1 draw call)
	var tuft := BoxMesh.new()
	tuft.size = Vector3(0.34, 0.42, 0.05)
	var tuft_mat := StandardMaterial3D.new()
	tuft_mat.albedo_color = Color(0.36, 0.5, 0.3)
	tuft_mat.roughness = 1.0
	tuft.material = tuft_mat
	var grass := MultiMesh.new()
	grass.transform_format = MultiMesh.TRANSFORM_3D
	grass.mesh = tuft
	grass.instance_count = 520
	for i in range(520):
		var x := rng.randf_range(-48.0, 48.0)
		var z := rng.randf_range(-60.0, 22.0)
		var sc := rng.randf_range(0.55, 1.15)
		var basis := Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3.ONE * sc)
		grass.set_instance_transform(i, Transform3D(basis, Vector3(x, _terrain_height(x, z) + 0.22 * sc, z)))
	var grass_inst := MultiMeshInstance3D.new()
	grass_inst.multimesh = grass
	grass_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grass_inst)

	# Vagalumes/brasas flutuando na vila (atmosfera)
	var flies := GPUParticles3D.new()
	flies.amount = 130
	flies.lifetime = 6.0
	flies.position = Vector3(0, 2.2, -24)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(26, 2.0, 36)
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.15
	pm.initial_velocity_max = 0.45
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.03
	pm.scale_max = 0.07
	pm.color = Color(1.0, 0.8, 0.45, 0.85)
	flies.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.1, 0.1)
	var qmat := StandardMaterial3D.new()
	qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qmat.albedo_color = Color(1.0, 0.8, 0.45, 0.85)
	qmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	quad.material = qmat
	flies.draw_pass_1 = quad
	add_child(flies)
	_ember_nodes.append(flies)
	# Petalas vermelhas / brasas derivando no vento (referencia): caem
	# devagar girando sobre o caminho, somem com o botao EFEITOS.
	var petals := GPUParticles3D.new()
	petals.amount = 110
	petals.lifetime = 7.0
	petals.position = Vector3(0, 5.5, -24)
	var ppm := ParticleProcessMaterial.new()
	ppm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	ppm.emission_box_extents = Vector3(22, 2.5, 34)
	ppm.direction = Vector3(0.35, -1, 0.1)
	ppm.spread = 28.0
	ppm.initial_velocity_min = 0.35
	ppm.initial_velocity_max = 0.8
	ppm.gravity = Vector3(0.25, -0.55, 0)
	ppm.angular_velocity_min = -120.0
	ppm.angular_velocity_max = 120.0
	ppm.scale_min = 0.7
	ppm.scale_max = 1.3
	ppm.color = Color(0.95, 0.32, 0.20, 0.85)
	petals.process_material = ppm
	var pquad := QuadMesh.new()
	pquad.size = Vector2(0.13, 0.09)
	var pqmat := StandardMaterial3D.new()
	pqmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pqmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pqmat.albedo_color = Color(0.95, 0.32, 0.20, 0.85)
	pqmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	pquad.material = pqmat
	petals.draw_pass_1 = pquad
	add_child(petals)
	_ember_nodes.append(petals)

func _update_area_and_shrine(delta: float) -> void:
	if local_player == null or _area_label == null:
		return
	var p := local_player.global_position
	var area := "Vale das Cinzas"
	if p.z < -44.0:
		area = "Fortaleza do General Kage"
	elif Vector2(p.x, p.z).distance_to(Vector2(_shrine_pos.x, _shrine_pos.z)) < 9.0:
		area = "Santuario das Cinzas"
	elif Vector2(p.x, p.z).distance_to(Vector2(_pond_center.x, _pond_center.z)) < 9.0:
		area = "Lago Sereno"
	elif p.x > 20.0 and p.z < -18.0 and p.z > -42.0:
		area = "Bosque Vermelho"
	elif p.z > 10.0:
		area = "Mirante da Vila"
	elif absf(p.x) < 15.0 and p.z < 8.0:
		area = "Vila do Vale das Cinzas"
	if area != _area_name:
		_area_name = area
		_area_label.text = area
	# Santuario cura devagar quem fica perto + checkpoint de save (v13)
	_save_cooldown = maxf(0.0, _save_cooldown - delta)
	var flat := Vector2(p.x, p.z)
	if flat.distance_to(Vector2(_shrine_pos.x, _shrine_pos.z)) < 4.5 and not local_player.dead:
		if local_player.hp < local_player.max_hp:
			local_player.hp = minf(local_player.max_hp, local_player.hp + 9.0 * delta)
		if _save_cooldown <= 0.0 and GameState.mode == "solo":
			_save_cooldown = 25.0
			if _save_game(false, "", Vector3(_shrine_pos.x + 3.0, 0.2, _shrine_pos.z)):
				_show_msg("Checkpoint salvo no santuario. Vida restaurando...", 3.0)
		elif not _shrine_msg_done:
			_shrine_msg_done = true
			_show_msg("O santuario restaura suas forcas...", 2.5)


# ---------- Serie do Clecio: coletaveis, caixas, death zone ----------

func _build_collectibles_and_crates() -> void:
	# v4: nada de orbe espalhada no chao. O total do HUD e a soma do
	# que os viloes soltam ao cair + 1 por caixa quebrada.
	var crate_spots := [
		Vector3(-6.5, 0, -9), Vector3(6.5, 0, -19), Vector3(-6.5, 0, -29),
		Vector3(6.5, 0, -39), Vector3(-24, 0, -6), Vector3(24, 0, -28),
	]
	_orbs_total = crate_spots.size() + PHASE_REWARD_ORBS * (PHASES.size() - 1)
	for spawn in ENEMY_SPAWNS:
		_orbs_total += int(ORB_DROPS.get(spawn[0], 2))
	_refresh_orbs_label()
	# Caixas quebraveis perto das casas (EP.17): ataque quebra e a
	# orbe sai voando pro jogador (EP.21, agora automatica).
	for i in crate_spots.size():
		_spawn_crate(i + 1, crate_spots[i])

func _spawn_flying_orbs(from_pos: Vector3, count: int, big: bool = false) -> void:
	# Orbes de cinza saem do vilao/caixa, estouram pra fora e voam
	# em arco ate o peito do jogador, contando no HUD ao chegar.
	for i in range(count):
		var mi := MeshInstance3D.new()
		mi.name = "OrbeVoando"
		mi.add_to_group("flying_orbs")
		var ball := SphereMesh.new()
		var r := 0.20 if big else 0.15
		ball.radius = r
		ball.height = r * 2.0
		ball.radial_segments = 14
		ball.rings = 10
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.78, 0.35)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.62, 0.2)
		mat.emission_energy_multiplier = 2.2
		ball.material = mat
		mi.mesh = ball
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		mi.global_position = from_pos
		var burst := from_pos + Vector3(randf_range(-0.9, 0.9), randf_range(0.5, 1.3), randf_range(-0.9, 0.9))
		var tween := create_tween()
		tween.tween_interval(0.05 * float(i)) # saem em cascata
		tween.tween_property(mi, "global_position", burst, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_method(_fly_orb_step.bind(mi, burst), 0.0, 1.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_callback(_collect_flying_orb.bind(mi))

func _fly_orb_step(t: float, mi: MeshInstance3D, burst: Vector3) -> void:
	if not is_instance_valid(mi):
		return
	var target := burst
	if local_player and is_instance_valid(local_player):
		target = local_player.global_position + Vector3(0, 1.25, 0)
	var pos := burst.lerp(target, t)
	pos.y += sin(t * PI) * 0.55 # arco do voo
	mi.global_position = pos
	var s := lerpf(1.0, 0.55, t) # encolhe ao entrar no jogador
	mi.scale = Vector3.ONE * s

func _collect_flying_orb(mi: MeshInstance3D) -> void:
	if is_instance_valid(mi):
		mi.queue_free()
	_orbs_collected += 1
	_refresh_orbs_label()
	if _orbs_label:
		_orbs_label.modulate = Color(1.6, 1.3, 0.7) # pisca ao contar
		var tw := create_tween()
		tw.tween_property(_orbs_label, "modulate", Color.WHITE, 0.35)

func _refresh_orbs_label() -> void:
	if _orbs_label:
		_orbs_label.text = "Orbes de cinza: %d/%d" % [_orbs_collected, _orbs_total]

func _spawn_crate(id: int, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "Caixa_%d" % id
	body.collision_layer = 2 # camada 2: World
	body.collision_mask = 0
	body.position = pos + Vector3(0, 0.55, 0)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.1, 1.1, 1.1)
	shape.shape = box
	body.add_child(shape)
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.1, 1.1, 1.1)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.38, 0.22)
	mat.roughness = 0.95
	mesh.material = mat
	mi.mesh = mesh
	body.add_child(mi)
	# Ripas da caixa (detalhe visual simples, sem modelo novo)
	for off in [-0.36, 0.36]:
		var slat := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(1.16, 0.16, 1.16)
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color(0.42, 0.28, 0.16)
		sm.material = smat
		slat.mesh = sm
		slat.position.y = off
		body.add_child(slat)
	add_child(body)
	_crates[id] = body

func _break_crate(id: int) -> void:
	if not _crates.has(id):
		return
	var crate = _crates[id]
	_crates.erase(id)
	if not is_instance_valid(crate):
		return
	var pos: Vector3 = crate.global_position
	crate.queue_free()
	# Pedacos RigidBody voando (EP.17/21), somem depois de 2s
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in range(6):
		var piece := RigidBody3D.new()
		piece.collision_layer = 32 # camada 6: DroppedItem
		piece.collision_mask = 2 # so colide com o World
		piece.position = pos + Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0.0, 0.4), rng.randf_range(-0.3, 0.3))
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.42, 0.12, 0.42)
		shape.shape = box
		piece.add_child(shape)
		var mi := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = box.size
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.5, 0.34, 0.2)
		mesh.material = mat
		mi.mesh = mesh
		piece.add_child(mi)
		add_child(piece)
		piece.apply_central_impulse(Vector3(rng.randf_range(-2.2, 2.2), rng.randf_range(2.5, 4.2), rng.randf_range(-2.2, 2.2)))
		piece.apply_torque_impulse(Vector3(rng.randf_range(-1.5, 1.5), rng.randf_range(-1.5, 1.5), rng.randf_range(-1.5, 1.5)))
		get_tree().create_timer(2.0).timeout.connect(func() -> void:
			if is_instance_valid(piece):
				piece.queue_free())
	# Drop: 1 orbe sai da caixa voando pro jogador (v4).
	_spawn_flying_orbs(pos + Vector3(0, 0.7, 0), 1)

@rpc("authority", "reliable")
func sync_break_crate(id: int) -> void:
	_break_crate(id)

func _build_death_zone() -> void:
	# EP.19: zona invisivel sob o mapa; cair = respawn sem dano.
	var zone := Area3D.new()
	zone.name = "DeathZone"
	zone.collision_layer = 8 # camada 4: DeathZone
	zone.collision_mask = 1 # so o Player
	zone.position = Vector3(0, -7.0, -12)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(270, 2, 290)
	shape.shape = box
	zone.add_child(shape)
	add_child(zone)
	zone.body_entered.connect(func(body: Node3D) -> void:
		if body.is_in_group("players") and body.has_method("respawn_player"):
			body.respawn_player()
			if body == local_player:
				_show_msg("As cinzas te trouxeram de volta...", 2.0))
