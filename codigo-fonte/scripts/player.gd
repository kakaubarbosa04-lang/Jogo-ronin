extends CharacterBody3D
## Jogador (local ou remoto). Modelo .glb rigado com animacoes:
## idle, walk, run, attack_fast, block, dash, attack_spin, hit, death.
## Crossfade entre animacoes via AnimationPlayer.play(nome, blend).

signal died(player)
signal hp_changed(player)
signal action_performed(action_name) # v13: tutorial escuta os golpes

const WALK_SPEED := 2.6
const RUN_SPEED := 5.6
const GRAVITY := 18.0
const FALL_GRAVITY := 27.0 # queda mais rapida que a subida (peso)
const JUMP_VELOCITY := 7.6 # impulso adaptado (video: +2.5 sincronizado)
const JUMP_SPRINT_VELOCITY := 8.3
# Sistema de "Moves" do video (Fair Fight): cada acao e um estado com
# prioridade; acao de prioridade maior interrompe a menor.
const PRIO_IDLE := 1
const PRIO_RUN := 2
const PRIO_SPRINT := 3
const PRIO_JUMP := 10
const PRIO_SLASH := 15
const PRIO_SPIN := 16
const PRIO_DASH := 18 # esquiva/parry continuam acima do ataque
const PRIO_HIT := 20
# Combo de 4 golpes (codigo do Barbosa com o Claude: duracao/dano/arco
# [0.30,8,-1.9][0.30,8,1.9][0.36,10,-2.4][0.55,18,2.8], ajustados
# pra escala de vida dos nossos viloes e pras animacoes existentes).
const COMBO_DAMAGE := [20.0, 20.0, 26.0, 44.0]
const COMBO_REACH := [2.3, 2.3, 2.4, 2.7]
const COMBO_DURATION := [0.38, 0.38, 0.45, 0.7]
const COMBO_STAMINA := [10.0, 10.0, 12.0, 16.0]
const COMBO_ARC := [-1.9, 1.9, -2.4, 2.8]
const COMBO_WINDOW := 0.6 # janela pra encadear (com buffer de input)
# Lerp = jogo gostoso (referencia @noneclass): arranque, freio e virada
# interpolados em vez de velocidade instantanea. Taxas exponenciais
# (1-exp(-taxa*delta)): independem do FPS e nunca passam do alvo.
const ACCEL_RATE := 8.5 # arranque: ~90% da velocidade em ~0.27s
const BRAKE_RATE := 11.0 # freio um pouco mais firme que o arranque
const TURN_RATE := 10.0 # mudanca de direcao correndo
const ROTATE_RATE := 11.0 # corpo virando pra direcao do movimento

var peer_id: int = 1
var character: String = "ronin"
var is_local: bool = true
var max_hp: float = 120.0
var hp: float = 120.0
var max_stamina: float = 100.0
var stamina: float = 100.0
var dead: bool = false

var input_vector: Vector2 = Vector2.ZERO # definido pela main (teclado/joystick)
var cam_yaw: float = 0.0
var cam_pitch: float = -0.20 # spawn perto: personagem grande, vila ao fundo

var _anim: AnimationPlayer
var _model: Node3D
var _cam_pivot: Node3D
var _cam_spring: SpringArm3D
var _current_anim: String = ""
var _action_timer: float = 0.0 # >0 enquanto ataque/giro/esquiva/dano roda
var _dash_dir: Vector3 = Vector3.ZERO
var _blocking: bool = false
var _block_started_msec: int = -100000 # inicio da defesa (janela de parry)
var _stamina_delay: float = 0.0 # pausa antes da estamina voltar
var _iframe_timer: float = 0.0 # invencibilidade curta da esquiva (souls-like)
var lock_target: Node3D = null # vilao mirado (lock-on, definido pela main)
var _name_label: Label3D
var main_ref: Node = null # preenchido pela main (combate/multiplayer)
var _ash_particles: GPUParticles3D
var effects_on: bool = true
# Moves/combo/pulo (video Fair Fight)
var _move_priority: int = PRIO_IDLE
var _combo_step: int = 0 # 0 = sem combo; 1..4 = corte atual
var _combo_buffered: bool = false # ATACAR apertado durante o corte
var _combo_window_timer: float = 0.0
var _lunge_vel: Vector3 = Vector3.ZERO
var _airborne: bool = false
var _landing_timer: float = 0.0
var _coyote_timer: float = 0.0
var _ground_ray: RayCast3D # detecta o pouso antes de tocar o chao
var _shake_time: float = 0.0 # shake de camera no golpe pesado (juice)
# v3 (feedback do Barbosa no celular): camera desacoplada do corpo,
# katana acessoria (cintura -> mao) e cutscene de saque.
var controls_locked: bool = false # true durante a cutscene de saque
var sword_drawn: bool = false
var _katana_hand: Node3D # lamina empunhada (BoneAttachment na mao.R)
var _katana_waist: Node3D # bainha na cintura (BoneAttachment no hips)
var _body_tween: Tween # peso do corpo inteiro no corte (overlay)
var _cam_side: float = 0.0 # deslocamento lateral suave (lock-on)
var _cam_height: float = 1.55
var _cam_dist: float = 4.2
var cam_dist_override: float = -1.0 # cutscene aproxima a camera
var _shake_dur: float = 0.01
var _shake_strength: float = 0.0

func setup(p_peer_id: int, p_character: String, p_is_local: bool, model_path: String) -> void:
	peer_id = p_peer_id
	character = p_character
	is_local = p_is_local
	name = "Player_%d" % peer_id
	add_to_group("players")
	collision_layer = 1 # camada 1: Player (serie do Clecio: camadas nomeadas)
	collision_mask = 7 # colide com Player(1) + World(2) + Enemy(4)

	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.7
	shape.shape = capsule
	shape.position.y = 0.85
	add_child(shape)

	var packed := load(model_path) as PackedScene
	_model = packed.instantiate() as Node3D
	# Modelos do Barbosa olham pra +Z; o Godot usa -Z como frente.
	_model.rotation.y = PI
	add_child(_model)
	_anim = _find_anim_player(_model)
	if _anim:
		for loop_name in ["idle", "walk", "run"]:
			if _anim.has_animation(loop_name):
				_anim.get_animation(loop_name).loop_mode = Animation.LOOP_LINEAR
		_build_godot_animations() # v4: saque + cortes keyframados nos ossos
	play_anim("idle", 0.0)

	# RayCast pra baixo: landing detectado antes do chao (video: altura
	# 1.163). So enxerga a camada World.
	_ground_ray = RayCast3D.new()
	_ground_ray.position.y = 0.1
	_ground_ray.target_position = Vector3(0, -1.263, 0)
	_ground_ray.collision_mask = 2
	_ground_ray.enabled = true
	add_child(_ground_ray)

	_name_label = Label3D.new()
	_name_label.text = {"ronin": "Ronin", "samurai": "Samurai", "dragao": "Dragao Branco"}.get(character, "Ronin")
	_name_label.position.y = 2.15
	_name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name_label.visible = not is_local # camera perto: nome gigante na tela nao
	_name_label.font_size = 64
	_name_label.modulate = Color(1, 1, 1, 0.9)
	add_child(_name_label)

	# Cinzas/poeira levantando nos pes ao andar/correr (Vale das Cinzas).
	_ash_particles = GPUParticles3D.new()
	_ash_particles.amount = 28
	_ash_particles.lifetime = 0.8
	_ash_particles.emitting = false
	_ash_particles.position.y = 0.08
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 55.0
	pm.initial_velocity_min = 0.5
	pm.initial_velocity_max = 1.3
	pm.gravity = Vector3(0, -0.6, 0)
	pm.scale_min = 0.05
	pm.scale_max = 0.14
	pm.color = Color(0.78, 0.76, 0.72, 0.55)
	_ash_particles.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.16, 0.16)
	var qmat := StandardMaterial3D.new()
	qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qmat.albedo_color = Color(0.78, 0.76, 0.72, 0.5)
	qmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	quad.material = qmat
	_ash_particles.draw_pass_1 = quad
	add_child(_ash_particles)

	_build_katana()
	if not is_local:
		set_sword_drawn(true) # parceiro remoto ja entra empunhando

	if is_local:
		# v3: o pivo da camera e TOP_LEVEL (desacoplado do corpo). Antes
		# ele era filho do personagem: girar o corpo com o analogico
		# girava a camera junto e dificultava andar (feedback dele).
		# Agora o analogico so move o personagem; a camera segue atras
		# suave e so gira arrastando o lado direito da tela / lock-on.
		_cam_pivot = Node3D.new()
		_cam_pivot.top_level = true
		add_child(_cam_pivot)
		_cam_pivot.global_position = global_position + Vector3(0, _cam_height, 0)
		var spring := SpringArm3D.new()
		spring.spring_length = 4.2 # perto: personagem grande na tela
		spring.margin = 0.25
		_cam_spring = spring
		_cam_pivot.add_child(spring)
		var cam := Camera3D.new()
		cam.fov = 50.0 # FOV menor = personagem maior, sem distorcer
		cam.far = 150.0 # v10: nao desenha alem da neblina (menos draw calls no celular)
		spring.add_child(cam)
		cam.current = true

func _find_anim_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found := _find_anim_player(child)
		if found:
			return found
	return null

func play_anim(anim_name: String, blend: float = 0.22) -> void:
	if _anim == null or not _anim.has_animation(anim_name):
		return
	if _current_anim == anim_name and _anim.is_playing():
		return
	_current_anim = anim_name
	_anim.speed_scale = 1.0
	_anim.play(anim_name, blend)

func current_anim() -> String:
	return _current_anim

func rotate_camera(delta_yaw: float, delta_pitch: float) -> void:
	cam_yaw -= delta_yaw
	cam_pitch = clampf(cam_pitch - delta_pitch, -0.95, 0.05) # v14: teto baixo, nunca so ceu (prints v10/v13)

func _physics_process(delta: float) -> void:
	if dead:
		return
	if not is_local:
		return # remoto: posicao vem da rede (main aplica lerp)
	cam_pitch = clampf(cam_pitch, -0.95, 0.05) # v14: trava dura do pitch
	if _cam_pivot:
		# Camera desacoplada: segue a POSICAO do personagem com lerp,
		# mas o ANGULO (cam_yaw/cam_pitch) so muda com arrasto no lado
		# direito da tela ou com o lock-on. Andar com o analogico NAO
		# gira mais a camera junto.
		var k := 1.0 - exp(-9.0 * delta)
		_cam_pivot.rotation.x = lerpf(_cam_pivot.rotation.x, cam_pitch, k)
		_cam_pivot.rotation.y = lerp_angle(_cam_pivot.rotation.y, cam_yaw, k)
		var locked: bool = lock_target != null and is_instance_valid(lock_target) and not lock_target.get("dead")
		# Enquadramento perto (feedback: camera longe demais): distancia
		# 4.2, altura 1.55, FOV 50. Lock-on: 3.9, lado 0.9, altura 2.0
		# pra caber jogador e vilao no quadro.
		_cam_side = lerpf(_cam_side, 0.9 if locked else 0.0, k)
		_cam_height = lerpf(_cam_height, 2.0 if locked else 1.55, k)
		_cam_dist = lerpf(_cam_dist, cam_dist_override if cam_dist_override > 0.0 else (3.9 if locked else 4.2), k)
		if _cam_spring:
			_cam_spring.spring_length = _cam_dist
		var side_vec := Basis(Vector3.UP, _cam_pivot.rotation.y) * Vector3(_cam_side, 0, 0)
		var anchor := global_position + side_vec + Vector3(0, _cam_height, 0)
		var follow_k := 1.0 - exp(-10.0 * delta)
		_cam_pivot.global_position = _cam_pivot.global_position.lerp(anchor, follow_k)
		if _shake_time > 0.0:
			_shake_time = maxf(0.0, _shake_time - delta)
			var amp := _shake_strength * (_shake_time / _shake_dur)
			_cam_pivot.global_position += Vector3(randf_range(-amp, amp), randf_range(-amp, amp), 0.0)

	_stamina_delay = maxf(0.0, _stamina_delay - delta)
	_iframe_timer = maxf(0.0, _iframe_timer - delta)
	if _stamina_delay <= 0.0:
		# Segurando a defesa a estamina volta bem devagar (souls-like).
		stamina = minf(max_stamina, stamina + (8.0 if _blocking else 26.0) * delta)
	_action_timer = maxf(0.0, _action_timer - delta)
	_landing_timer = maxf(0.0, _landing_timer - delta)
	_coyote_timer = maxf(0.0, _coyote_timer - delta)
	_combo_window_timer = maxf(0.0, _combo_window_timer - delta)
	if _combo_window_timer <= 0.0 and _action_timer <= 0.0:
		_combo_step = 0
		_combo_buffered = false
	# Buffer de input: ATACAR apertado no meio do corte encadeia o
	# proximo quando o corte esta terminando (janela de combo).
	# Encadeia apos 70% do golpe (fila do codigo dele).
	if _combo_buffered and _combo_step >= 1 and _combo_step < 4 and _action_timer <= COMBO_DURATION[_combo_step - 1] * 0.3:
		_combo_buffered = false
		_start_slash(_combo_step + 1)
	# Com lock-on, o personagem encara o vilao mirado (strafe de souls-like).
	if lock_target and is_instance_valid(lock_target) and not lock_target.get("dead") and _dash_dir == Vector3.ZERO:
		var to_t := lock_target.global_position - global_position
		to_t.y = 0.0
		if to_t.length() > 0.3:
			rotation.y = lerp_angle(rotation.y, atan2(-to_t.x, -to_t.z), 1.0 - exp(-14.0 * delta)) # lock-on: vira rapido, combate responsivo

	var speed := 0.0
	var move_dir := Vector3.ZERO
	if controls_locked:
		input_vector = Vector2.ZERO # cutscene: analogico nao manda
	if (_action_timer <= 0.0 or _airborne) and not _blocking and not controls_locked:
		var strength := clampf(input_vector.length(), 0.0, 1.0)
		if strength > 0.05:
			speed = lerpf(WALK_SPEED, RUN_SPEED, smoothstep(0.45, 1.0, strength))
			if _landing_timer > 0.0:
				speed *= 0.35 # pouso: controle volta aos poucos (~0.2s)
			var basis_yaw := Basis(Vector3.UP, cam_yaw)
			move_dir = (basis_yaw * Vector3(input_vector.x, 0.0, input_vector.y)).normalized()
			if lock_target == null:
				var target_yaw := atan2(-move_dir.x, -move_dir.z)
				rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-ROTATE_RATE * delta))

	if _knockback_vel != Vector3.ZERO and _action_timer > 0.0:
		velocity.x = _knockback_vel.x
		velocity.z = _knockback_vel.z
	elif _dash_dir != Vector3.ZERO and _action_timer > 0.0:
		velocity.x = _dash_dir.x * 11.0
		velocity.z = _dash_dir.z * 11.0
	elif _airborne:
		# Midair: mantem o embalo e aceita correcao no ar.
		var air_target := move_dir * speed
		var ak := 1.0 - exp(-3.2 * delta)
		velocity.x = lerpf(velocity.x, air_target.x, ak) if speed > 0.1 else velocity.x
		velocity.z = lerpf(velocity.z, air_target.z, ak) if speed > 0.1 else velocity.z
	elif _action_timer > 0.0 and _lunge_vel != Vector3.ZERO:
		velocity.x = _lunge_vel.x # passo pra frente de cada corte
		velocity.z = _lunge_vel.z
		_lunge_vel = _lunge_vel.move_toward(Vector3.ZERO, 14.0 * delta)
	else:
		# LERP no chao: a velocidade persegue o alvo (arranque/freio/
		# virada suaves). Ataque, esquiva, parry e knockback NAO passam
		# por aqui: continuam instantaneos, combate sem moleza.
		var target_vel := move_dir * speed
		var cur := Vector2(velocity.x, velocity.z)
		var tgt := Vector2(target_vel.x, target_vel.z)
		var rate := ACCEL_RATE
		if tgt.length() < 0.05:
			rate = BRAKE_RATE # soltou o joystick: freia deslizando um fio
		elif cur.length() > 0.5 and cur.normalized().dot(tgt.normalized()) < 0.5:
			rate = TURN_RATE # virou pra outro lado correndo
		elif tgt.length() < cur.length():
			rate = BRAKE_RATE # diminuiu o passo (correr -> andar)
		var lk := 1.0 - exp(-rate * delta)
		velocity.x = lerpf(velocity.x, target_vel.x, lk)
		velocity.z = lerpf(velocity.z, target_vel.z, lk)
		if tgt.length() < 0.05 and Vector2(velocity.x, velocity.z).length() < 0.08:
			velocity.x = 0.0 # para de verdade, sem deslizar pra sempre
			velocity.z = 0.0
		if _action_timer <= 0.0:
			_dash_dir = Vector3.ZERO
			_knockback_vel = Vector3.ZERO
			_lunge_vel = Vector3.ZERO
			_move_priority = PRIO_SPRINT if speed > 4.0 else (PRIO_RUN if speed > 0.2 else PRIO_IDLE)
	# Gravidade: sobe leve, cai pesado. Pouso detectado pelo RayCast
	# antes de tocar o chao (prepara a aterrissagem).
	var was_airborne := _airborne
	if _airborne and velocity.y < 0.0 and _ground_ray and _ground_ray.is_colliding():
		_landing_timer = maxf(_landing_timer, 0.2)
	velocity.y -= (GRAVITY if velocity.y > 0.0 else FALL_GRAVITY) * delta
	velocity.y = maxf(velocity.y, -18.0) # v10: teto de queda, sem atravessar chao/zona em FPS baixo
	if is_on_floor() and velocity.y < 0.0 and not _airborne:
		velocity.y = -0.5
	move_and_slide()
	if is_on_floor():
		_coyote_timer = 0.12
		if was_airborne and velocity.y <= 0.5:
			_airborne = false
			_landing_timer = 0.2 # aterrissagem fluida, devolve controle
			velocity.y = -0.5
			if _action_timer <= 0.0:
				play_anim("idle", 0.1)
	elif velocity.y < -1.0:
		_airborne = true # caiu de borda/precipicio
	if global_position.y < -3.0:
		respawn_player() # v10: rede de seguranca se cair do mundo (web lento)
	global_position.x = clampf(global_position.x, -52.0, 52.0)
	global_position.z = clampf(global_position.z, -64.0, 26.0)

	var real_speed := Vector2(velocity.x, velocity.z).length()
	if _ash_particles:
		_ash_particles.emitting = effects_on and real_speed > 0.6 and is_on_floor()
	if _action_timer <= 0.0:
		if controls_locked:
			pass # cutscene: a animacao de saque manda, idle nao atropela
		elif _airborne:
			# Sem animacao de pulo nos modelos: pose de corrida lenta no
			# ar (modelo intacto, so a animacao existente em camera lenta).
			play_anim("run", 0.18)
			if _anim:
				_anim.speed_scale = 0.35
		elif _blocking:
			play_anim("block", 0.12)
		elif real_speed > 4.0:
			if _anim:
				_anim.speed_scale = clampf(real_speed / RUN_SPEED, 0.75, 1.05)
			play_anim("run", 0.3) # blend 0.3 da serie (EP.06)
		elif real_speed > 0.35:
			if _anim:
				_anim.speed_scale = clampf(real_speed / WALK_SPEED, 0.6, 1.15)
			play_anim("walk", 0.3)
		else:
			if _anim:
				_anim.speed_scale = 1.0
			play_anim("idle", 0.3)

# --- Acoes (chamadas pela main: teclado/botoes touch) ---

func _spend_stamina(amount: float) -> void:
	stamina = maxf(0.0, stamina - amount)
	_stamina_delay = 0.55

func _face_lock_target() -> void:
	if lock_target and is_instance_valid(lock_target) and not lock_target.get("dead"):
		var to_t := lock_target.global_position - global_position
		to_t.y = 0.0
		if to_t.length() > 0.3 and to_t.length() < 5.0:
			rotation.y = atan2(-to_t.x, -to_t.z)

func try_attack() -> void:
	# Prioridade slash (15): interrompe idle/corrida/pulo; durante um
	# corte, o toque entra na fila (buffer) e encadeia o proximo.
	if dead or _blocking or controls_locked:
		return
	if _action_timer > 0.0:
		if _combo_step >= 1 and _combo_step < 4:
			_combo_buffered = true
		return
	var next_step := _combo_step + 1 if (_combo_step >= 1 and _combo_step < 4 and _combo_window_timer > 0.0) else 1
	_start_slash(next_step)

func _start_slash(step: int) -> void:
	if dead or stamina < COMBO_STAMINA[step - 1]:
		_combo_step = 0
		return
	_combo_step = step
	action_performed.emit("attack")
	_spend_stamina(COMBO_STAMINA[step - 1])
	_face_lock_target()
	_move_priority = PRIO_SLASH
	_action_timer = COMBO_DURATION[step - 1]
	_combo_window_timer = COMBO_DURATION[step - 1] + COMBO_WINDOW
	_current_anim = "" # forca reiniciar a animacao a cada corte do combo
	# v4: corte keyframado nos ossos dentro do Godot (biblioteca
	# "godot"), um por passo do combo, duracao casada com o golpe.
	# Se a biblioteca nao existir (modelo sem idle), cai no attack_fast.
	if _anim and _anim.has_animation("godot/corte%d" % step):
		play_anim("godot/corte%d" % step, 0.06)
	else:
		play_anim("attack_fast", 0.08)
		if _anim:
			_anim.speed_scale = [1.25, 1.25, 1.1, 0.8][step - 1]
	_spawn_slash_trail(false, step)
	var fwd := -global_transform.basis.z
	fwd.y = 0.0
	# Avanco pro alvo durante o ataque se estiver longe (codigo dele).
	var lunge: float = [3.4, 3.6, 4.4, 6.0][step - 1] # passo a frente com peso
	if lock_target and is_instance_valid(lock_target):
		var dist := global_position.distance_to(lock_target.global_position)
		if dist > 2.2:
			lunge += minf((dist - 2.2) * 2.2, 5.0)
	_lunge_vel = fwd.normalized() * lunge
	if main_ref:
		main_ref.player_attack(self, COMBO_REACH[step - 1], COMBO_DAMAGE[step - 1], false)
	if step == 4 and main_ref:
		main_ref.show_combat_msg("4o CORTE!")

func try_jump() -> void:
	# Prioridade pulo (10): acima de correr, abaixo de slash/esquiva.
	if dead or _blocking or _airborne or controls_locked:
		return
	if _action_timer > 0.0 and _move_priority >= PRIO_SLASH:
		return
	if not is_on_floor() and _coyote_timer <= 0.0:
		return
	if stamina < 6.0:
		return
	_spend_stamina(6.0)
	action_performed.emit("jump")
	_move_priority = PRIO_JUMP
	_combo_step = 0
	_combo_buffered = false
	var sprinting := Vector2(velocity.x, velocity.z).length() > 4.0
	velocity.y = JUMP_SPRINT_VELOCITY if sprinting else JUMP_VELOCITY
	_airborne = true
	_landing_timer = 0.0
	play_anim("run", 0.12)
	if _anim:
		_anim.speed_scale = 0.35

func try_spin() -> void:
	if dead or controls_locked or stamina < 35.0 or (_action_timer > 0.0 and _move_priority >= PRIO_SPIN):
		return
	_spend_stamina(35.0) # giro 360 duplo (codigo dele)
	action_performed.emit("spin")
	_combo_step = 0
	_combo_buffered = false
	_move_priority = PRIO_SPIN
	_action_timer = 1.1
	_current_anim = ""
	play_anim("attack_spin", 0.08)
	_body_weight(4)
	_spawn_slash_trail(true)
	if main_ref:
		main_ref.player_attack(self, 3.0, 24.0, true)
	# Segunda volta do giro: outro rastro + outro acerto.
	get_tree().create_timer(0.5).timeout.connect(func() -> void:
		if dead:
			return
		_current_anim = ""
		play_anim("attack_spin", 0.05)
		_spawn_slash_trail(true)
		if main_ref:
			main_ref.player_attack(self, 3.0, 24.0, true))

func try_dash() -> void:
	if dead or controls_locked or stamina < 20.0 or (_action_timer > 0.0 and _move_priority >= PRIO_DASH):
		return
	_spend_stamina(20.0)
	action_performed.emit("dash")
	_combo_step = 0
	_combo_buffered = false
	_move_priority = PRIO_DASH
	_action_timer = 0.3
	_iframe_timer = 0.28 # rolamento/esquiva com i-frames
	_blocking = false
	var fwd := -global_transform.basis.z
	fwd.y = 0.0
	_dash_dir = fwd.normalized()
	play_anim("dash", 0.08)

func set_blocking(on: bool) -> void:
	var new_blocking := on and not dead and not controls_locked and _action_timer <= 0.0
	if new_blocking and not _blocking:
		_block_started_msec = Time.get_ticks_msec() # abre a janela de parry
		action_performed.emit("block")
	_blocking = new_blocking

func is_blocking() -> bool:
	return _blocking

func in_parry_window() -> bool:
	# Parry: defender no instante certo (primeiros 0.22s da defesa).
	return _blocking and Time.get_ticks_msec() - _block_started_msec <= 250 # t_defesa<0.25 (codigo dele)

func add_camera_shake(strength: float = 0.14, duration: float = 0.28) -> void:
	if not is_local or not effects_on:
		return
	# Shake novo mais fraco nao apaga um tremor forte em andamento.
	if strength >= _shake_strength * (_shake_time / maxf(_shake_dur, 0.01)):
		_shake_strength = strength
		_shake_dur = duration
		_shake_time = duration

func _spawn_slash_trail(spin: bool, step: int = 1) -> void:
	# Rastro da lamina: setor de arco na frente do personagem que varre e
	# some. E so efeito visual por cima; o modelo nao muda nada.
	if not effects_on:
		return
	var mi := MeshInstance3D.new()
	mi.name = "SlashTrail"
	var verts := PackedVector3Array()
	var indices := PackedInt32Array()
	var r_in := 0.65
	var r_out := 3.5 if spin else (3.65 if step == 4 else 3.05)
	var a0 := -PI if spin else -1.45
	var a1 := PI if spin else 1.45
	var steps := 28 if spin else 18
	for i in range(steps + 1):
		var a := lerpf(a0, a1, float(i) / float(steps))
		# Frente do personagem e -Z; o arco abre em volta dela.
		var dir := Vector3(sin(a), 0.0, -cos(a))
		var slope := 0.55 if (step % 2 == 1) else -0.55 # corte diagonal alternado
		verts.append(dir * r_in + Vector3(0, 1.3 + sin(a) * slope * 0.4, 0))
		verts.append(dir * r_out + Vector3(0, 1.3 + sin(a) * slope, 0))
		if i < steps:
			var b := i * 2
			indices.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	# Vermelho emissivo (valor >1 estoura no glow): arco da referencia.
	mat.albedo_color = Color(2.6, 0.45, 0.18, 0.85) if step == 4 else Color(2.2, 0.22, 0.14, 0.75)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = false
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# Nucleo branco-quente dentro do arco vermelho (fio da lamina).
	var core := MeshInstance3D.new()
	core.mesh = mesh
	var cmat := StandardMaterial3D.new()
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	cmat.albedo_color = Color(2.4, 1.9, 1.6, 0.55)
	cmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	core.material_override = cmat
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	core.scale = Vector3(0.82, 1.0, 0.82)
	mi.add_child(core)
	mi.scale = Vector3(0.75, 1.0, 0.75)
	# Arco de cada golpe da tabela dele: sinal = direcao da varredura.
	var arc: float = COMBO_ARC[step - 1] if not spin else 0.0
	mi.rotation.y = arc * 0.55 if not spin else 0.0
	var tween := create_tween()
	tween.set_parallel(true)
	if spin:
		tween.tween_property(mi, "rotation:y", TAU, 0.42)
	else:
		tween.tween_property(mi, "rotation:y", -arc * 0.55, 0.34 if step == 4 else 0.24)
	tween.tween_property(mi, "scale", Vector3(1.12, 1.0, 1.12), 0.30 if spin else 0.24)
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.34 if spin else 0.28)
	tween.tween_property(cmat, "albedo_color:a", 0.0, 0.30 if spin else 0.24)
	tween.chain().tween_callback(mi.queue_free)

var _knockback_vel: Vector3 = Vector3.ZERO

func take_damage(amount: float, from_pos: Vector3 = Vector3.INF) -> void:
	if dead or _iframe_timer > 0.0:
		return # esquiva no tempo certo: o golpe passa reto
	_combo_step = 0
	_combo_buffered = false
	_move_priority = PRIO_HIT
	var final := amount
	if _blocking:
		# Defesa normal (codigo dele): custo fixo 15 de folego e o dano
		# cai pra ~3; sem folego, a guarda quebra.
		_spend_stamina(15.0)
		if stamina <= 0.0:
			_blocking = false
			final = amount * 0.7
			_action_timer = 0.7 # desequilibrado, sem controle
			play_anim("hit", 0.08)
			if main_ref:
				main_ref.show_combat_msg("GUARDA QUEBRADA!")
		else:
			final = 3.0
	hp = maxf(0.0, hp - final)
	hp_changed.emit(self)
	if hp <= 0.0:
		dead = true
		play_anim("death", 0.15)
		died.emit(self)
	elif not _blocking and _action_timer <= 0.0:
		_action_timer = 0.3 # trava de controle do knockback (EP.11)
		play_anim("hit", 0.08)
		if from_pos != Vector3.INF:
			var push := global_position - from_pos
			push.y = 0.0
			if push.length() > 0.01:
				_knockback_vel = push.normalized() * 6.5
				velocity.y = 2.2

var start_position: Vector3 = Vector3(0, 0, 6)

func snap_camera() -> void:
	if _cam_pivot:
		_cam_pivot.rotation = Vector3(cam_pitch, cam_yaw, 0)
		_cam_pivot.global_position = global_position + Vector3(0, _cam_height, 0)

func respawn_player() -> void:
	global_position = start_position
	velocity = Vector3.ZERO
	cam_yaw = 0.0
	cam_pitch = -0.20
	snap_camera()
	_knockback_vel = Vector3.ZERO
	_airborne = false
	_combo_step = 0
	_combo_buffered = false


# ---------- v3: katana acessoria + peso do corpo + saque ----------
# A lamina e um ACESSORIO separado preso no osso da mao/cintura.
# O modelo do Barbosa nao e deformado nem alterado em nada.

func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found:
			return found
	return null

func _katana_part(parent: Node3D, size: Vector3, pos: Vector3, color: Color, metallic: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic * 0.45 # metal puro fica preto a noite
	mat.roughness = 0.28 if metallic > 0.0 else 0.8
	if metallic > 0.5: # fio de aco legivel no escuro, sem virar neon
		mat.emission_enabled = true
		mat.emission = Color(0.55, 0.62, 0.78)
		mat.emission_energy_multiplier = 0.22
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _build_katana() -> void:
	var skel := _find_skeleton(_model)
	if skel == null:
		return
	# Empunhada: lamina longa e visivel na mao direita.
	if skel.find_bone("hand.R") >= 0:
		var att := BoneAttachment3D.new()
		att.bone_name = "hand.R"
		skel.add_child(att)
		_katana_hand = Node3D.new()
		att.add_child(_katana_hand)
		# v4: lamina (+Y do acessorio) alinhada ao -X local da mao, que
		# aponta pra frente/cima na guarda e pra frente no corte. Antes
		# ela seguia os dedos (+Y da mao) e ficava apontando pra baixo.
		_katana_hand.rotation_degrees = Vector3(0, 0, 90)
		# v5 calibrado com close da mao em varios angulos (cabo na palma,
		# dedos junto a tsuba). Offset por personagem: rigs diferentes.
		_katana_hand.position = Vector3(0, 0.14, 0) if character == "samurai" else Vector3(0, 0.08, 0)
		if character == "dragao":
			# v6: katana do proprio modelo Meshy, cabo na palma
			var kat := (load("res://personagens/jogadores/katana_dragao.glb") as PackedScene).instantiate()
			kat.rotation_degrees.x = 90 # eixo da arma no glb e -Z; acessorio usa +Y
			_katana_hand.add_child(kat)
		else:
			_katana_part(_katana_hand, Vector3(0.035, 0.95, 0.008), Vector3(0, 0.62, 0), Color(0.92, 0.95, 1.0), 0.9)
			_katana_part(_katana_hand, Vector3(0.09, 0.03, 0.09), Vector3(0, 0.13, 0), Color(0.85, 0.62, 0.25), 0.7) # tsuba
			_katana_part(_katana_hand, Vector3(0.04, 0.26, 0.04), Vector3(0, 0.0, 0), Color(0.12, 0.10, 0.14)) # cabo
		_katana_hand.visible = false # so aparece depois do saque
	# Na cintura (v4): bainha no lado ESQUERDO (+X do modelo), cabo
	# perto do centro da barriga e ponta pra tras — e dai que a mao
	# direita cruza o corpo e saca na animacao "godot/saque".
	if skel.find_bone("hips") >= 0:
		var att2 := BoneAttachment3D.new()
		att2.bone_name = "hips"
		skel.add_child(att2)
		_katana_waist = Node3D.new()
		att2.add_child(_katana_waist)
		# Origem na ponta da bainha; +Y do acessorio aponta pro cabo.
		var tip := Vector3(0.62, -0.02, -0.38) # relativo ao osso hips
		var handle := Vector3(0.02, 0.10, 0.20)
		var y_axis := (handle - tip).normalized()
		var x_axis := Vector3.UP.cross(y_axis).normalized()
		var z_axis := x_axis.cross(y_axis).normalized()
		_katana_waist.transform = Transform3D(Basis(x_axis, y_axis, z_axis), tip)
		if character == "dragao":
			var bai := (load("res://personagens/jogadores/bainha_dragao.glb") as PackedScene).instantiate()
			bai.rotation_degrees.x = 90
			_katana_waist.add_child(bai)
		else:
			_katana_part(_katana_waist, Vector3(0.05, 0.72, 0.05), Vector3(0, 0.28, 0), Color(0.10, 0.09, 0.13)) # bainha
			_katana_part(_katana_waist, Vector3(0.09, 0.03, 0.09), Vector3(0, 0.66, 0), Color(0.85, 0.62, 0.25), 0.7)
			_katana_part(_katana_waist, Vector3(0.04, 0.24, 0.04), Vector3(0, 0.78, 0), Color(0.12, 0.10, 0.14))

func set_sword_drawn(drawn: bool) -> void:
	sword_drawn = drawn
	if _katana_hand:
		_katana_hand.visible = drawn
	if _katana_waist:
		_katana_waist.visible = not drawn

func _body_weight(step: int) -> void:
	# Overlay de corpo inteiro: o modelo inteiro gira o tronco pro corte
	# e inclina pra frente, voltando suave. So rotacao do no do modelo
	# (base PI), sem deformar a malha dele.
	if _model == null:
		return
	if _body_tween and _body_tween.is_valid():
		_body_tween.kill()
	var dir_sign := 1.0 if step % 2 == 1 else -1.0
	var yaw_amp: float = [0.55, 0.55, 0.75, 1.0][step - 1] * dir_sign
	var pitch_amp: float = [0.16, 0.16, 0.22, 0.34][step - 1]
	_model.rotation = Vector3(0, PI - yaw_amp * 0.7, 0) # arma o corpo atras
	_body_tween = create_tween()
	_body_tween.set_parallel(true)
	_body_tween.tween_property(_model, "rotation:y", PI + yaw_amp, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_body_tween.tween_property(_model, "rotation:x", pitch_amp, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_body_tween.chain().set_parallel(true)
	_body_tween.tween_property(_model, "rotation:y", PI, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_body_tween.tween_property(_model, "rotation:x", 0.0, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func play_draw_animation() -> void:
	# v4: saque de verdade, keyframado nos ossos dentro do Godot
	# (biblioteca "godot", animacao "saque", 1,2s): mao direita cruza
	# ate a cintura, puxa e empunha. A main troca bainha->mao no meio
	# e solta o arco de luz nesse instante.
	if _model:
		_model.rotation = Vector3(0, PI, 0) # sem overlay da v3
	if _body_tween and _body_tween.is_valid():
		_body_tween.kill()
	_current_anim = ""
	play_anim("godot/saque", 0.12)

func play_draw_pose() -> void:
	play_draw_animation()

func hand_global_position() -> Vector3:
	# Pra teste encenado conferir onde a mao esta durante o saque.
	var skel := _find_skeleton(_model) if _model else null
	if skel and skel.find_bone("hand.R") >= 0:
		return skel.global_transform * skel.get_bone_global_pose(skel.find_bone("hand.R")).origin
	return global_position

# ---------- v4: animacoes feitas no Godot (keyframe nos ossos) ----------
# Descoberta do Barbosa (TikTok @landnsword): da pra animar dentro do
# Godot. Aqui as animacoes nascem em codigo, do mesmo jeito que ele
# faria no editor: Animation + trilhas de rotacao por osso
# (Rig/Skeleton3D:<osso>) com keyframes, numa AnimationLibrary nova
# ("godot") somada ao AnimationPlayer do modelo. As animacoes do
# Prisma dele (idle/walk/run/attack_fast/...) nao sao tocadas.
#
# Cada pose e um desvio em GRAUS sobre a pose base do idle dele,
# aplicado no espaco do osso pai (pre-multiplicado), eixos do modelo:
#   X+ = tronco inclina pra frente / braco vai pra tras / perna atras
#   Y+ = tronco vira pra esquerda dele (ombro direito vem pra frente)
#   Z+ = braco direito cruza o corpo / braco esquerdo abre pra fora
# A malha nao e deformada: so os ossos giram, como em qualquer
# animacao. Sem osso de dedos/clavicula no rig: a pegada e a mao
# inteira, sem fechar dedo no cabo (limite honesto).

func _build_godot_animations() -> void:
	if _anim == null or _anim.has_animation_library("godot"):
		return
	if not _anim.has_animation("idle"):
		return
	# Pose base: primeiro keyframe de cada osso no idle dele.
	var idle := _anim.get_animation("idle")
	var base_rot := {}
	var base_hips := Vector3(0, 0.92, 0)
	var skel_path := ""
	for t in range(idle.get_track_count()):
		var path := String(idle.track_get_path(t))
		var bone := path.split(":")[1]
		skel_path = path.split(":")[0]
		if idle.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			base_rot[bone] = idle.track_get_key_value(t, 0)
		elif idle.track_get_type(t) == Animation.TYPE_POSITION_3D and bone == "hips":
			base_hips = idle.track_get_key_value(t, 0)
	if base_rot.is_empty() or skel_path == "":
		return
	var lib := AnimationLibrary.new()
	lib.add_animation("saque", _make_bone_anim(1.2, _saque_keys(), base_rot, base_hips, skel_path))
	for step in range(1, 5):
		lib.add_animation("corte%d" % step, _make_bone_anim(
			COMBO_DURATION[step - 1], _corte_keys(step), base_rot, base_hips, skel_path))
	_anim.add_animation_library("godot", lib)

func _make_bone_anim(length: float, keys: Array, base_rot: Dictionary, base_hips: Vector3, skel_path: String) -> Animation:
	var anim := Animation.new()
	anim.length = length
	anim.loop_mode = Animation.LOOP_NONE
	# Trilha de posicao do quadril (agacha/avanca junto com o golpe).
	var hips_track := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(hips_track, NodePath(skel_path + ":hips"))
	anim.track_set_interpolation_type(hips_track, Animation.INTERPOLATION_LINEAR)
	for key in keys:
		anim.track_insert_key(hips_track, key[0], base_hips + key[2])
	# Uma trilha de rotacao por osso; osso fora da pose volta pra base.
	for bone in base_rot:
		var track := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(track, NodePath(skel_path + ":" + bone))
		anim.track_set_interpolation_type(track, Animation.INTERPOLATION_LINEAR)
		for key in keys:
			var pose: Dictionary = key[1]
			var deg: Vector3 = pose.get(bone, Vector3.ZERO)
			var q := Quaternion.from_euler(Vector3(
				deg_to_rad(deg.x), deg_to_rad(deg.y), deg_to_rad(deg.z))) * (base_rot[bone] as Quaternion)
			anim.track_insert_key(track, key[0], q)
	return anim

func _saque_keys() -> Array:
	# 1,2s: alcanca a cintura -> segura o cabo -> puxa -> empunha.
	return [
		[0.0, {}, Vector3.ZERO],
		[0.28, { # mao direita cruza ate o cabo, esquerda segura a bainha
			"spine": Vector3(6, 10, 0), "chest": Vector3(5, 20, -4),
			"head": Vector3(4, -16, 0),
			"upperarm.R": Vector3(-4, 8, 42), "forearm.R": Vector3(0, 0, 16),
			"upperarm.L": Vector3(6, -4, -20), "forearm.L": Vector3(-16, 0, -8),
			"thigh.L": Vector3(-9, 0, 0), "thigh.R": Vector3(7, 0, 0),
			"shin.L": Vector3(8, 0, 0), "shin.R": Vector3(6, 0, 0),
		}, Vector3(0, -0.04, 0.01)],
		[0.55, { # puxa: cotovelo dobra e a lamina comeca a sair
			"spine": Vector3(8, 14, 0), "chest": Vector3(7, 28, -6),
			"head": Vector3(2, -20, 0),
			"upperarm.R": Vector3(-16, 14, 34), "forearm.R": Vector3(0, 0, 46),
			"upperarm.L": Vector3(12, -6, -26), "forearm.L": Vector3(-10, 0, -12),
			"thigh.L": Vector3(-11, 0, 0), "thigh.R": Vector3(8, 0, 0),
			"shin.L": Vector3(10, 0, 0), "shin.R": Vector3(7, 0, 0),
		}, Vector3(0, -0.05, 0.02)],
		[0.88, { # lamina fora: tronco desenrola e o braco varre pra frente
			"spine": Vector3(10, -8, 0), "chest": Vector3(9, -26, 7),
			"head": Vector3(0, 12, 0),
			"upperarm.R": Vector3(-46, -16, -8), "forearm.R": Vector3(0, 0, 18),
			"upperarm.L": Vector3(20, 8, -4), "forearm.L": Vector3(-6, 0, 0),
			"thigh.L": Vector3(-13, 0, 0), "thigh.R": Vector3(10, 0, 0),
			"shin.L": Vector3(11, 0, 0), "shin.R": Vector3(8, 0, 0),
		}, Vector3(0, -0.03, 0.05)],
		[1.2, { # guarda pronta, espada empunhada na frente
			"spine": Vector3(7, -4, 0), "chest": Vector3(7, -12, 4),
			"head": Vector3(0, 6, 0),
			"upperarm.R": Vector3(-34, -8, 2), "forearm.R": Vector3(0, 0, 30),
			"upperarm.L": Vector3(12, 4, -12), "forearm.L": Vector3(-12, 0, 0),
			"thigh.L": Vector3(-12, 0, 0), "thigh.R": Vector3(9, 0, 0),
			"shin.L": Vector3(10, 0, 0), "shin.R": Vector3(7, 0, 0),
		}, Vector3(0, -0.04, 0.04)],
	]

func _corte_keys(step: int) -> Array:
	# Corpo inteiro em cada corte: quadril, tronco, ombros e bracos
	# giram juntos, perna da frente firma o passo. Direcao alterna
	# igual a tabela de arcos do combo dele.
	var dur: float = COMBO_DURATION[step - 1]
	match step:
		1: # horizontal direita -> esquerda
			return [
				[0.0, {
					"chest": Vector3(4, -26, 4), "spine": Vector3(3, -14, 0),
					"head": Vector3(0, 14, 0),
					"upperarm.R": Vector3(22, -10, -20), "forearm.R": Vector3(0, 0, 34),
					"upperarm.L": Vector3(-18, 6, -6), "forearm.L": Vector3(-14, 0, 0),
					"thigh.L": Vector3(-8, 0, 0), "thigh.R": Vector3(6, 0, 0),
				}, Vector3(0, -0.02, 0)],
				[dur * 0.45, {
					"chest": Vector3(12, 36, -8), "spine": Vector3(8, 20, 0),
					"head": Vector3(2, -18, 0),
					"upperarm.R": Vector3(-40, 14, 36), "forearm.R": Vector3(0, 0, 6),
					"upperarm.L": Vector3(26, -8, 12), "forearm.L": Vector3(-8, 0, 0),
					"thigh.L": Vector3(-16, 0, 0), "thigh.R": Vector3(12, 0, 0),
					"shin.L": Vector3(12, 0, 0), "shin.R": Vector3(8, 0, 0),
				}, Vector3(0, -0.06, 0.07)],
				[dur * 0.75, {
					"chest": Vector3(10, 24, -5), "spine": Vector3(6, 12, 0),
					"upperarm.R": Vector3(-34, 10, 28), "forearm.R": Vector3(0, 0, 14),
					"upperarm.L": Vector3(18, -4, 6),
					"thigh.L": Vector3(-13, 0, 0), "thigh.R": Vector3(9, 0, 0),
				}, Vector3(0, -0.04, 0.05)],
				[dur, {}, Vector3.ZERO],
			]
		2: # volta de costas da lamina, esquerda -> direita
			return [
				[0.0, {
					"chest": Vector3(8, 30, -6), "spine": Vector3(5, 16, 0),
					"head": Vector3(0, -16, 0),
					"upperarm.R": Vector3(-36, 12, 34), "forearm.R": Vector3(0, 0, 20),
					"upperarm.L": Vector3(20, -6, 8),
					"thigh.L": Vector3(-12, 0, 0), "thigh.R": Vector3(8, 0, 0),
				}, Vector3(0, -0.04, 0.03)],
				[dur * 0.45, {
					"chest": Vector3(12, -38, 9), "spine": Vector3(8, -22, 0),
					"head": Vector3(2, 20, 0),
					"upperarm.R": Vector3(-44, -18, -34), "forearm.R": Vector3(0, 0, 4),
					"upperarm.L": Vector3(-24, 10, -14), "forearm.L": Vector3(-16, 0, 0),
					"thigh.R": Vector3(-16, 0, 0), "thigh.L": Vector3(12, 0, 0),
					"shin.R": Vector3(12, 0, 0), "shin.L": Vector3(8, 0, 0),
				}, Vector3(0, -0.06, 0.07)],
				[dur * 0.75, {
					"chest": Vector3(9, -24, 5), "spine": Vector3(6, -12, 0),
					"upperarm.R": Vector3(-36, -12, -24), "forearm.R": Vector3(0, 0, 12),
					"upperarm.L": Vector3(-16, 6, -8),
					"thigh.R": Vector3(-13, 0, 0), "thigh.L": Vector3(9, 0, 0),
				}, Vector3(0, -0.04, 0.05)],
				[dur, {}, Vector3.ZERO],
			]
		3: # diagonal de cima pra baixo
			return [
				[0.0, {
					"chest": Vector3(-8, -20, 6), "spine": Vector3(-5, -10, 0),
					"head": Vector3(-4, 10, 0),
					"upperarm.R": Vector3(-78, -14, -16), "forearm.R": Vector3(0, 0, 52),
					"upperarm.L": Vector3(-30, 8, -10), "forearm.L": Vector3(-24, 0, 0),
					"thigh.L": Vector3(-8, 0, 0), "thigh.R": Vector3(6, 0, 0),
				}, Vector3(0, 0.02, 0)],
				[dur * 0.45, {
					"chest": Vector3(24, 22, -10), "spine": Vector3(14, 12, 0),
					"head": Vector3(6, -12, 0),
					"upperarm.R": Vector3(-14, 10, 30), "forearm.R": Vector3(0, 0, 2),
					"upperarm.L": Vector3(28, -8, 14), "forearm.L": Vector3(-6, 0, 0),
					"thigh.L": Vector3(-18, 0, 0), "thigh.R": Vector3(14, 0, 0),
					"shin.L": Vector3(14, 0, 0), "shin.R": Vector3(9, 0, 0),
				}, Vector3(0, -0.10, 0.08)],
				[dur * 0.78, {
					"chest": Vector3(16, 12, -6), "spine": Vector3(9, 6, 0),
					"upperarm.R": Vector3(-20, 6, 22), "forearm.R": Vector3(0, 0, 12),
					"upperarm.L": Vector3(18, -4, 8),
					"thigh.L": Vector3(-14, 0, 0), "thigh.R": Vector3(10, 0, 0),
				}, Vector3(0, -0.06, 0.05)],
				[dur, {}, Vector3.ZERO],
			]
		_: # 4o corte: pesado, arma alto com os dois bracos e desce junto
			return [
				[0.0, {
					"chest": Vector3(-10, -28, 8), "spine": Vector3(-6, -16, 0),
					"head": Vector3(-5, 16, 0),
					"upperarm.R": Vector3(-88, -18, -22), "forearm.R": Vector3(0, 0, 62),
					"upperarm.L": Vector3(-64, 14, -26), "forearm.L": Vector3(-44, 0, 0),
					"thigh.L": Vector3(-10, 0, 0), "thigh.R": Vector3(8, 0, 0),
					"shin.L": Vector3(8, 0, 0), "shin.R": Vector3(6, 0, 0),
				}, Vector3(0, 0.03, -0.02)],
				[dur * 0.34, { # segura no alto um instante (peso)
					"chest": Vector3(-12, -32, 9), "spine": Vector3(-7, -18, 0),
					"head": Vector3(-5, 18, 0),
					"upperarm.R": Vector3(-94, -20, -26), "forearm.R": Vector3(0, 0, 68),
					"upperarm.L": Vector3(-70, 16, -30), "forearm.L": Vector3(-50, 0, 0),
					"thigh.L": Vector3(-11, 0, 0), "thigh.R": Vector3(9, 0, 0),
				}, Vector3(0, 0.04, -0.02)],
				[dur * 0.58, {
					"chest": Vector3(28, 30, -13), "spine": Vector3(16, 18, 0),
					"head": Vector3(8, -16, 0),
					"upperarm.R": Vector3(-10, 14, 38), "forearm.R": Vector3(0, 0, 0),
					"upperarm.L": Vector3(34, -10, 18), "forearm.L": Vector3(-4, 0, 0),
					"thigh.L": Vector3(-20, 0, 0), "thigh.R": Vector3(16, 0, 0),
					"shin.L": Vector3(16, 0, 0), "shin.R": Vector3(10, 0, 0),
				}, Vector3(0, -0.13, 0.10)],
				[dur * 0.82, {
					"chest": Vector3(18, 16, -7), "spine": Vector3(10, 8, 0),
					"upperarm.R": Vector3(-18, 8, 26), "forearm.R": Vector3(0, 0, 14),
					"upperarm.L": Vector3(20, -5, 9),
					"thigh.L": Vector3(-15, 0, 0), "thigh.R": Vector3(11, 0, 0),
				}, Vector3(0, -0.07, 0.06)],
				[dur, {}, Vector3.ZERO],
			]
