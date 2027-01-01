extends CharacterBody3D
## Vilao com IA simples: patrulha, persegue o jogador mais perto e ataca.
## Tipos: bandido, samurai_corrompido, yokai, general_kage (chefe).
## No multiplayer so o host simula; clientes recebem posicao/animacao da rede.

signal died(enemy)
signal hp_changed(enemy)

const STATS := {
	"bandido": {"nome": "Bandido", "hp": 60.0, "dano": 10.0, "vel": 3.2, "escala": 1.0, "modelo": "res://personagens/viloes/bandido.glb"},
	"samurai_corrompido": {"nome": "Samurai Corrompido", "hp": 130.0, "dano": 18.0, "vel": 3.6, "escala": 1.05, "modelo": "res://personagens/viloes/samurai_corrompido.glb"},
	"yokai": {"nome": "Yokai", "hp": 260.0, "dano": 26.0, "vel": 2.9, "escala": 1.25, "modelo": "res://personagens/viloes/yokai.glb"},
	"general_kage": {"nome": "GENERAL KAGE", "hp": 520.0, "dano": 32.0, "vel": 3.8, "escala": 1.35, "modelo": "res://personagens/viloes/general_kage.glb"},
}

var enemy_id: int = 0
var kind: String = "bandido"
var display_name: String = "Bandido"
var max_hp: float = 60.0
var hp: float = 60.0
var damage: float = 10.0
var move_speed: float = 3.2
var dead: bool = false
var authoritative: bool = true # false no cliente multiplayer
var is_boss: bool = false
var main_ref: Node = null
# v13: fases (inicio-meio-fim) + otimizacao (IA so perto, culling).
var phase: int = 1
var dormant: bool = false # fase futura: invisivel, sem IA, sem colisao
var aggro_range: float = 17.0
var _collision_shape: CollisionShape3D
var _ai_timer: float = 0.0
var _cached_target: Node3D = null

var _anim: AnimationPlayer
var _current_anim: String = ""
var _attack_cooldown: float = 0.0
var _action_timer: float = 0.0
var _stagger_timer: float = 0.0 # >0: desequilibrado pelo parry, aberto a golpe
var _telegraph_timer: float = 0.0 # "prepara": espada erguida antes de cortar
var _telegraph_target: Node3D = null
var _combo_left: int = 0 # sequencia de 1-3 golpes (codigo do Barbosa)
var _model: Node3D
var _home: Vector3
var _label: Label3D
var net_target_pos: Vector3
var net_target_yaw: float = 0.0
# v11 game feel: flash branco + knockback (baratos, sem material novo por golpe)
var _mesh_instances: Array = [] # [{mi, override}] pra restaurar apos o flash
var _flash_token: int = 0
var _knockback_vel := Vector3.ZERO
static var _flash_mat: ShaderMaterial = null

func setup(p_id: int, p_kind: String, spawn_pos: Vector3, p_phase: int = 1, hp_mult: float = 1.0, dmg_mult: float = 1.0) -> void:
	enemy_id = p_id
	kind = p_kind
	phase = p_phase
	is_boss = kind == "general_kage"
	aggro_range = 26.0 if is_boss else 17.0
	_ai_timer = float(p_id % 7) * 0.02 # espalha o custo da IA entre frames
	var s: Dictionary = STATS[kind]
	display_name = s["nome"]
	max_hp = float(s["hp"]) * hp_mult
	hp = max_hp
	damage = float(s["dano"]) * dmg_mult
	move_speed = s["vel"]
	name = "Enemy_%d" % enemy_id
	add_to_group("enemies")
	collision_layer = 4 # camada 3: Enemy
	collision_mask = 7 # Player(1) + World(2) + Enemy(4)
	position = spawn_pos
	_home = spawn_pos
	net_target_pos = spawn_pos

	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	_collision_shape = shape
	add_child(shape)

	var packed := load(s["modelo"]) as PackedScene
	var model := packed.instantiate() as Node3D
	_model = model
	model.rotation.y = PI
	model.scale = Vector3.ONE * float(s["escala"])
	add_child(model)
	_collect_meshes(model)
	# v13 otimizacao: vilao longe nao desenha (visibility range = LOD
	# barato; o frustum culling do motor ja corta fora da tela).
	for entry in _mesh_instances:
		var mi := entry["mi"] as MeshInstance3D
		mi.visibility_range_end = 72.0 if is_boss else 56.0
		mi.visibility_range_end_margin = 6.0
		mi.lod_bias = 0.75
	_anim = _find_anim_player(model)
	if _anim:
		for loop_name in ["idle", "walk", "run"]:
			if _anim.has_animation(loop_name):
				_anim.get_animation(loop_name).loop_mode = Animation.LOOP_LINEAR
	play_anim("idle", 0.0)

	_label = Label3D.new()
	_label.position.y = 2.3 * float(s["escala"])
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 72 if is_boss else 56
	_label.visibility_range_end = 72.0 if is_boss else 56.0
	_label.modulate = Color(1.0, 0.45, 0.4) if is_boss else Color(1, 0.85, 0.8, 0.95)
	add_child(_label)
	_refresh_label()

func _collect_meshes(node: Node) -> void:
	if node is MeshInstance3D:
		_mesh_instances.append({"mi": node, "override": (node as MeshInstance3D).material_override})
	for child in node.get_children():
		_collect_meshes(child)

func set_dormant(on: bool) -> void:
	# Fase que ainda nao comecou: vilao nao aparece, nao apanha, nao pensa.
	dormant = on
	visible = not on
	if _anim:
		_anim.active = not on # dormente nao gasta animacao
		if not on and not dead:
			play_anim("idle", 0.0)
	if _collision_shape:
		_collision_shape.disabled = on
	if on:
		velocity = Vector3.ZERO
		_telegraph_timer = 0.0
		_combo_left = 0

func mark_defeated_silent() -> void:
	# Carregando save: fases anteriores ja vencidas somem sem soltar orbe.
	dead = true
	dormant = false
	hp = 0.0
	visible = false
	if _anim:
		_anim.active = false
	if _collision_shape:
		_collision_shape.disabled = true

func hit_flash(duration: float = 0.12) -> void:
	# Camada 1 do juice: vilao pisca branco por um instante no acerto.
	# Um unico material compartilhado; restaura o override original.
	if _flash_mat == null:
		# Shader branco puro: ignora cor de vertice escura dos modelos
		# (material comum era multiplicado por ela e o flash nao aparecia).
		var sh := Shader.new()
		sh.code = "shader_type spatial;\nrender_mode unshaded;\nvoid fragment() { ALBEDO = vec3(2.2); }"
		_flash_mat = ShaderMaterial.new()
		_flash_mat.shader = sh
	_flash_token += 1
	var token := _flash_token
	for entry in _mesh_instances:
		(entry["mi"] as MeshInstance3D).material_override = _flash_mat
	# ignore_time_scale: o flash aparece mesmo durante o hitstop
	await get_tree().create_timer(duration, true, false, true).timeout
	if token != _flash_token or not is_inside_tree():
		return
	for entry in _mesh_instances:
		(entry["mi"] as MeshInstance3D).material_override = entry["override"]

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

func _refresh_label() -> void:
	if _label:
		if _telegraph_timer > 0.0 and not dead:
			_label.text = "%s\n!" % display_name
		elif _stagger_timer > 0.0 and not dead:
			_label.text = "%s\nABERTO!" % display_name
		else:
			_label.text = "%s\n%d/%d" % [display_name, int(ceil(hp)), int(max_hp)]

func is_staggered() -> bool:
	return _stagger_timer > 0.0

func stagger(duration: float = 2.2) -> void:
	# Parry do jogador: vilao desequilibrado, sem atacar, tomando mais dano.
	if dead:
		return
	_stagger_timer = duration
	_telegraph_timer = 0.0
	_combo_left = 0
	_action_timer = duration
	_attack_cooldown = maxf(_attack_cooldown, duration + 0.5)
	play_anim("hit", 0.06)
	_refresh_label()

func _physics_process(delta: float) -> void:
	if dormant:
		return # fase futura: custo zero (sem IA, sem fisica)
	if dead:
		# Corpo ainda desliza um pouco com o knockback do golpe fatal.
		if authoritative and _knockback_vel.length() > 0.15:
			velocity.x = _knockback_vel.x
			velocity.z = _knockback_vel.z
			velocity.y -= 18.0 * delta
			move_and_slide()
			_knockback_vel *= exp(-7.0 * delta)
		return
	if not authoritative:
		# Cliente: interpola pra posicao que o host mandou.
		global_position = global_position.lerp(net_target_pos, 1.0 - exp(-10.0 * delta))
		rotation.y = lerp_angle(rotation.y, net_target_yaw, 1.0 - exp(-10.0 * delta))
		return

	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	_action_timer = maxf(0.0, _action_timer - delta)
	if _stagger_timer > 0.0:
		_stagger_timer = maxf(0.0, _stagger_timer - delta)
		if _stagger_timer <= 0.0:
			_refresh_label()

	# Telegrafia (codigo do Barbosa): 0.55s de "prepara" com a espada
	# erguida (animacao de ataque em camera lenta) antes de cortar;
	# sequencia de 1-3 golpes com preparo mais curto entre eles.
	if _telegraph_timer > 0.0:
		_telegraph_timer -= delta
		if _telegraph_target and is_instance_valid(_telegraph_target) and not _telegraph_target.get("dead"):
			var to_t := _telegraph_target.global_position - global_position
			to_t.y = 0.0
			if to_t.length() > 0.1:
				rotation.y = lerp_angle(rotation.y, atan2(-to_t.x, -to_t.z), 1.0 - exp(-10.0 * delta))
		if _telegraph_timer <= 0.0:
			_refresh_label()
			_action_timer = 0.45
			_current_anim = ""
			play_anim("attack_fast", 0.05)
			if _anim:
				_anim.speed_scale = 1.5
			if main_ref and _telegraph_target:
				main_ref.enemy_attack(self, _telegraph_target)
			_combo_left -= 1
			if _combo_left > 0 and _telegraph_target and not _telegraph_target.get("dead"):
				_telegraph_timer = 0.4
				_action_timer = 0.4
				_current_anim = ""
				play_anim("attack_fast", 0.08)
				if _anim:
					_anim.speed_scale = 0.35
				_refresh_label()
			else:
				_attack_cooldown = 1.4 if not is_boss else 1.1

	# v13 otimizacao: procurar jogador so a cada 0,15s (espalhado por id)
	# e IA completa so perto; longe, vilao fica em idle sem pensar.
	_ai_timer -= delta
	if _ai_timer <= 0.0:
		_ai_timer = 0.15
		_cached_target = _nearest_player()
	var target := _cached_target
	if target != null and (not is_instance_valid(target) or target.get("dead")):
		target = null
		_cached_target = null
	var move_dir := Vector3.ZERO
	var speed := 0.0
	if target and _action_timer <= 0.0 and _telegraph_timer <= 0.0:
		var to_target := target.global_position - global_position
		to_target.y = 0.0
		var dist := to_target.length()
		if dist < aggro_range:
			var target_yaw := atan2(-to_target.x, -to_target.z)
			rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-8.0 * delta))
			if dist > 1.9:
				move_dir = to_target.normalized()
				speed = move_speed
			elif _attack_cooldown <= 0.0:
				# Comeca a telegrafia em vez de cortar direto.
				_telegraph_target = target
				_telegraph_timer = 0.55
				_action_timer = 0.55
				_combo_left = randi_range(2, 3) if is_boss else randi_range(1, 2)
				if kind == "yokai":
					_combo_left = 1 # bruto: um golpe pesado por vez
				_current_anim = ""
				play_anim("attack_fast", 0.08)
				if _anim:
					_anim.speed_scale = 0.35 # espada erguida, preparando
				_refresh_label()

	velocity.x = move_dir.x * speed + _knockback_vel.x
	velocity.z = move_dir.z * speed + _knockback_vel.z
	_knockback_vel *= exp(-9.0 * delta) # empurrao curto, decai rapido
	velocity.y -= 18.0 * delta
	if is_on_floor() and velocity.y < 0.0:
		velocity.y = -0.5
	move_and_slide()
	global_position.x = clampf(global_position.x, -52.0, 52.0)
	global_position.z = clampf(global_position.z, -64.0, 26.0) # chefe em z=-52 alcancavel

	if _action_timer <= 0.0:
		if speed > 0.2:
			play_anim("run", 0.2) # crossfade 0.2 da serie (EP.10)
		else:
			play_anim("idle", 0.2)

func _nearest_player() -> Node3D:
	var best: Node3D = null
	var best_dist := INF
	for p in get_tree().get_nodes_in_group("players"):
		if p.get("dead"):
			continue
		var d := global_position.distance_squared_to((p as Node3D).global_position)
		if d < best_dist:
			best_dist = d
			best = p
	return best

func take_damage(amount: float, from_pos: Vector3 = Vector3.INF, knockback: float = 3.0) -> void:
	if dead or dormant:
		return
	hit_flash()
	if from_pos != Vector3.INF and knockback > 0.0:
		var away := global_position - from_pos
		away.y = 0.0
		if away.length() > 0.05:
			# Pesado resiste: yokai/chefe quase nao saem do lugar.
			var resist := 0.35 if is_boss else (0.55 if kind == "yokai" else 1.0)
			_knockback_vel = away.normalized() * knockback * resist
	if _stagger_timer > 0.0:
		amount *= 1.5 # golpe no vilao aberto pelo parry doi mais
	hp = maxf(0.0, hp - amount)
	_refresh_label()
	hp_changed.emit(self)
	if hp <= 0.0:
		dead = true
		_stagger_timer = 0.0
		play_anim("death", 0.15)
		_label.text = display_name
		# Queda dramatica do golpe fatal: o corpo inteiro tomba de lado.
		# O modelo NAO e cortado nem deformado (regra do Barbosa).
		if _model:
			var side := 1.0
			if from_pos != Vector3.INF:
				var local_from := to_local(from_pos)
				side = -1.0 if local_from.x > 0.0 else 1.0
			var tween := create_tween()
			tween.tween_interval(0.18)
			tween.tween_property(_model, "rotation:z", side * 0.55, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		died.emit(self)
		var shape := get_node_or_null("CollisionShape3D") as CollisionShape3D
		if shape:
			shape.disabled = true
	elif _action_timer <= 0.0:
		_action_timer = 0.3
		play_anim("hit", 0.08)
	# Acerto durante a telegrafia nao cancela o golpe (souls-like), mas
	# o parry cancela via stagger().

func apply_net_state(pos: Vector3, yaw: float, anim_name: String, p_hp: float) -> void:
	net_target_pos = pos
	net_target_yaw = yaw
	if not dead:
		play_anim(anim_name, 0.18)
	if p_hp != hp:
		if p_hp < hp:
			hit_flash() # cliente tambem ve o flash (host manda o hp novo)
		hp = p_hp
		_refresh_label()
		hp_changed.emit(self)
		if hp <= 0.0 and not dead:
			dead = true
			play_anim("death", 0.15)
			died.emit(self)
