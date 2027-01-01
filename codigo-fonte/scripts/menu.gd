extends Control
## Menu chamativo (v9): vila a noite desenhada no proprio Godot
## (lua cheia, torii, telhados com janelas acesas, brasas subindo),
## titulo grande vermelho/dourado e botoes com destaque no escolhido.
## Fundo e 2D desenhado por codigo: leve pro Moto G60s, sem textura nova.

var _char_label: Label
var _ip_edit: LineEdit
var _box: Control
var _char_buttons := {}
var _shot_frames := 0

const GOLD := Color(0.98, 0.76, 0.32)
const GOLD_DARK := Color(0.55, 0.36, 0.10)
const RED := Color(0.72, 0.13, 0.10)
const RED_DARK := Color(0.38, 0.07, 0.06)
const INK := Color(0.08, 0.06, 0.10, 0.66)
const PAPER := Color(0.96, 0.90, 0.78)

## Fundo da vila a noite, desenhado com primitivas 2D.
class NightVillage:
	extends Control
	var t := 0.0
	var _stars: Array = []
	var _embers: Array = []
	var _windows: Array = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rng := RandomNumberGenerator.new()
		rng.seed = 20261230
		for i in 140:
			_stars.append([rng.randf(), rng.randf() * 0.55, rng.randf_range(1.0, 2.6), rng.randf_range(0.0, 6.28)])
		for i in 42:
			_embers.append([rng.randf(), rng.randf(), rng.randf_range(0.012, 0.035), rng.randf_range(0.0, 6.28), rng.randf_range(1.6, 3.4)])
		for i in 46:
			_windows.append([rng.randf(), rng.randf_range(0.85, 0.96), rng.randf_range(0.0, 6.28)])

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var s := size
		if s.x < 10.0:
			return
		# Ceu: gradiente noite quente (azul profundo -> roxo -> brasa no horizonte)
		var bands := 48
		for i in bands:
			var f := float(i) / float(bands - 1)
			var c: Color
			if f < 0.55:
				c = Color(0.03, 0.04, 0.11).lerp(Color(0.13, 0.09, 0.22), f / 0.55)
			else:
				c = Color(0.13, 0.09, 0.22).lerp(Color(0.58, 0.24, 0.13), (f - 0.55) / 0.45)
			draw_rect(Rect2(0, f * s.y, s.x, s.y / bands + 1.0), c)
		# Estrelas piscando
		for st in _stars:
			var a := 0.35 + 0.65 * absf(sin(t * 0.9 + st[3]))
			draw_circle(Vector2(st[0] * s.x, st[1] * s.y), st[2], Color(1, 0.97, 0.88, a * 0.85))
		# Lua cheia grande com halo, atras do torii (direita do centro)
		var moon := Vector2(s.x * 0.88, s.y * 0.27)
		var mr := minf(s.x, s.y) * 0.21
		for i in 5:
			draw_circle(moon, mr * (1.9 - i * 0.22), Color(1.0, 0.82, 0.55, 0.045))
		draw_circle(moon, mr, Color(0.99, 0.92, 0.76))
		draw_circle(moon + Vector2(-mr * 0.32, -mr * 0.18), mr * 0.16, Color(0.90, 0.82, 0.66, 0.55))
		draw_circle(moon + Vector2(mr * 0.28, mr * 0.30), mr * 0.12, Color(0.90, 0.82, 0.66, 0.45))
		draw_circle(moon + Vector2(mr * 0.45, -mr * 0.35), mr * 0.09, Color(0.90, 0.82, 0.66, 0.4))
		# Montanhas em duas camadas
		_ridge(s, 0.58, 0.10, Color(0.10, 0.08, 0.18), 7)
		_ridge(s, 0.68, 0.09, Color(0.07, 0.05, 0.13), 13)
		# Chao da vila
		draw_rect(Rect2(0, s.y * 0.80, s.x, s.y * 0.20), Color(0.05, 0.04, 0.08))
		# Torii vermelho em silhueta na frente da lua
		_torii(Vector2(s.x * 0.88, s.y * 0.84), minf(s.x, s.y) * 0.50)
		# Telhados da vila + janelas acesas tremulando
		_roofs(s)
		for w in _windows:
			var flick := 0.75 + 0.25 * sin(t * 3.1 + w[2])
			var p := Vector2(w[0] * s.x, w[1] * s.y)
			draw_circle(p, 7.0, Color(1.0, 0.62, 0.22, 0.16 * flick))
			draw_rect(Rect2(p - Vector2(3.5, 4.5), Vector2(7, 9)), Color(1.0, 0.72, 0.34, 0.95 * flick))
		# Lanternas de pedra nas bordas
		_lantern(Vector2(s.x * 0.06, s.y * 0.90), s.y * 0.16)
		_lantern(Vector2(s.x * 0.94, s.y * 0.90), s.y * 0.16)
		# Brasas/petalas subindo
		for e in _embers:
			var y := fmod(e[1] - t * e[2], 1.0)
			var x: float = e[0] + sin(t * 0.7 + e[3]) * 0.012
			var a := clampf(sin(y * PI), 0.0, 1.0)
			draw_circle(Vector2(x * s.x, y * s.y), e[4], Color(1.0, 0.55, 0.20, 0.75 * a))
		# Vinheta suave nas bordas pra destacar o centro
		for i in 4:
			var inset := float(i) * s.y * 0.035
			draw_rect(Rect2(inset, inset, s.x - inset * 2.0, s.y - inset * 2.0),
				Color(0, 0, 0, 0.10), false, s.y * 0.035)

	func _ridge(s: Vector2, base: float, amp: float, c: Color, seed_off: int) -> void:
		var pts := PackedVector2Array()
		var n := 26
		for i in n + 1:
			var f := float(i) / float(n)
			var h := absf(sin(f * 9.0 + seed_off)) * 0.6 + absf(sin(f * 23.0 + seed_off * 2.0)) * 0.4
			pts.append(Vector2(f * s.x, s.y * (base - amp * h)))
		pts.append(Vector2(s.x, s.y))
		pts.append(Vector2(0, s.y))
		draw_colored_polygon(pts, c)

	func _torii(base: Vector2, h: float) -> void:
		var w := h * 0.92
		var dark := Color(0.30, 0.05, 0.05)
		var lit := Color(0.62, 0.12, 0.09)
		var pw := h * 0.075
		# Pilares
		for sx in [-1.0, 1.0]:
			var x: float = base.x + sx * w * 0.34
			draw_rect(Rect2(x - pw * 0.5, base.y - h * 0.86, pw, h * 0.86), dark)
			draw_rect(Rect2(x - pw * 0.5, base.y - h * 0.86, pw * 0.35, h * 0.86), lit)
		# Travessa de baixo (nuki)
		draw_rect(Rect2(base.x - w * 0.44, base.y - h * 0.66, w * 0.88, h * 0.055), dark)
		# Travessa de cima curvada (kasagi) em segmentos
		var seg := 18
		for i in seg:
			var f0 := float(i) / seg
			var f1 := float(i + 1) / seg
			var lift0 := pow(absf(f0 - 0.5) * 2.0, 2.0) * h * 0.07
			var lift1 := pow(absf(f1 - 0.5) * 2.0, 2.0) * h * 0.07
			var x0 := base.x - w * 0.5 + f0 * w
			var x1 := base.x - w * 0.5 + f1 * w
			draw_colored_polygon(PackedVector2Array([
				Vector2(x0, base.y - h - lift0), Vector2(x1, base.y - h - lift1),
				Vector2(x1, base.y - h * 0.92 - lift1), Vector2(x0, base.y - h * 0.92 - lift0)]), dark)
			draw_line(Vector2(x0, base.y - h - lift0), Vector2(x1, base.y - h - lift1), lit, 3.0)
		# Placa central
		draw_rect(Rect2(base.x - pw * 0.32, base.y - h * 0.92, pw * 0.64, h * 0.20), dark)

	func _roofs(s: Vector2) -> void:
		var c := Color(0.04, 0.03, 0.07)
		var houses := [
			[0.02, 0.80, 0.13], [0.14, 0.83, 0.10], [0.24, 0.79, 0.12],
			[0.36, 0.84, 0.09], [0.45, 0.81, 0.11], [0.84, 0.82, 0.11],
			[0.93, 0.80, 0.12], [0.56, 0.85, 0.08]]
		for hs in houses:
			var x: float = hs[0] * s.x
			var y: float = hs[1] * s.y
			var w: float = hs[2] * s.x
			draw_rect(Rect2(x, y, w, s.y - y), c)
			draw_colored_polygon(PackedVector2Array([
				Vector2(x - w * 0.08, y), Vector2(x + w * 0.5, y - s.y * 0.055),
				Vector2(x + w * 1.08, y)]), c)

	func _lantern(base: Vector2, h: float) -> void:
		var c := Color(0.06, 0.05, 0.09)
		var w := h * 0.30
		draw_rect(Rect2(base.x - w * 0.16, base.y - h * 0.55, w * 0.32, h * 0.55), c)
		var lamp := base + Vector2(0, -h * 0.68)
		var flick := 0.8 + 0.2 * sin(t * 4.3 + base.x)
		draw_circle(lamp, w * 0.85, Color(1.0, 0.62, 0.22, 0.20 * flick))
		draw_rect(Rect2(lamp - Vector2(w * 0.30, w * 0.30), Vector2(w * 0.6, w * 0.6)),
			Color(1.0, 0.74, 0.36, flick))
		draw_colored_polygon(PackedVector2Array([
			lamp + Vector2(-w * 0.55, -w * 0.32), lamp + Vector2(0, -w * 0.72),
			lamp + Vector2(w * 0.55, -w * 0.32)]), c)

## Encolhe o menu inteiro se a janela for menor que ele (navegador
## do celular com barra de endereco, janela pequena etc.), sem cortar.
func _fit_box() -> void:
	if _box == null or _box.size.x <= 0.0 or _box.size.y <= 0.0:
		return
	var vp := get_viewport_rect().size
	var s := minf(1.0, minf((vp.x - 24.0) / _box.size.x, (vp.y - 24.0) / _box.size.y))
	_box.pivot_offset = _box.size * 0.5
	_box.scale = Vector2(s, s)

func _ready() -> void:
	var bg := NightVillage.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# CenterContainer de tela cheia: o menu fica no meio em qualquer
	# resolucao/aspect (correcao da v8, mantida).
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	# Painel escuro translucido com borda dourada atras do menu.
	var panel := PanelContainer.new()
	var ps := StyleBoxFlat.new()
	ps.bg_color = INK
	ps.border_color = Color(GOLD.r, GOLD.g, GOLD.b, 0.75)
	ps.set_border_width_all(2)
	ps.set_corner_radius_all(18)
	ps.content_margin_left = 44
	ps.content_margin_right = 44
	ps.content_margin_top = 26
	ps.content_margin_bottom = 26
	ps.shadow_color = Color(0, 0, 0, 0.55)
	ps.shadow_size = 18
	panel.add_theme_stylebox_override("panel", ps)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	_box = panel
	panel.resized.connect(_fit_box)
	get_tree().root.size_changed.connect(_fit_box)

	# Titulo com presenca: RONIN gigante, subtitulo espacado dourado.
	var title := Label.new()
	title.text = "RONIN"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 92)
	title.add_theme_color_override("font_color", Color(0.99, 0.93, 0.80))
	title.add_theme_color_override("font_outline_color", RED_DARK)
	title.add_theme_constant_override("outline_size", 14)
	title.add_theme_color_override("font_shadow_color", Color(0.85, 0.25, 0.08, 0.85))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 5)
	box.add_child(title)

	var sub_title := Label.new()
	sub_title.text = "—  V A L E   D A S   C I N Z A S  —"
	sub_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_title.add_theme_font_size_override("font_size", 30)
	sub_title.add_theme_color_override("font_color", GOLD)
	sub_title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	sub_title.add_theme_constant_override("shadow_offset_y", 3)
	box.add_child(sub_title)

	var sub := Label.new()
	sub.text = "5 fases: aprenda os golpes na vila e avance ate o General Kage."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 18)
	sub.add_theme_color_override("font_color", Color(PAPER.r, PAPER.g, PAPER.b, 0.85))
	box.add_child(sub)

	_char_label = Label.new()
	_char_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_char_label.add_theme_font_size_override("font_size", 22)
	_char_label.add_theme_color_override("font_color", GOLD)
	box.add_child(_char_label)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	_add_char_button(row, "ronin", "Ronin de branco")
	_add_char_button(row, "samurai", "Samurai de vermelho")
	_add_char_button(row, "dragao", "Ronin do Dragao Branco")
	_refresh_char_label()

	var play := _make_button("⚔  JOGAR SOZINHO", func() -> void:
		GameState.mode = "solo"
		_start(), true)
	play.custom_minimum_size = Vector2(520, 64)
	play.add_theme_font_size_override("font_size", 30)
	box.add_child(play)

	# v13: save existente continua no JOGAR SOZINHO; apagar recomeca.
	if FileAccess.file_exists("user://savegame.save"):
		var save_info := Label.new()
		save_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		save_info.add_theme_font_size_override("font_size", 19)
		save_info.add_theme_color_override("font_color", GOLD)
		var f := FileAccess.open("user://savegame.save", FileAccess.READ)
		var data = f.get_var() if f else null
		if f:
			f.close()
		if typeof(data) == TYPE_DICTIONARY:
			save_info.text = "Save encontrado: Fase %d/5, %d orbes%s - JOGAR SOZINHO continua" % [
				int(data.get("fase", 1)), int(data.get("orbes", 0)),
				" (concluido)" if bool(data.get("concluido", false)) else ""]
		else:
			save_info.text = "Save encontrado - JOGAR SOZINHO continua"
		box.add_child(save_info)
		var wipe := _make_button("NOVO JOGO (apaga o save)", func() -> void:
			DirAccess.remove_absolute("user://savegame.save")
			save_info.text = "Save apagado. JOGAR SOZINHO comeca da Fase 1.")
		box.add_child(wipe)

	box.add_child(_make_button("CRIAR SALA (multiplayer)", func() -> void:
		GameState.mode = "host"
		_start()))

	var join_row := HBoxContainer.new()
	join_row.alignment = BoxContainer.ALIGNMENT_CENTER
	join_row.add_theme_constant_override("separation", 10)
	box.add_child(join_row)
	_ip_edit = LineEdit.new()
	_ip_edit.placeholder_text = "IP do amigo (ex: 192.168.0.10)"
	_ip_edit.custom_minimum_size = Vector2(320, 52)
	_ip_edit.add_theme_font_size_override("font_size", 19)
	var ip_style := StyleBoxFlat.new()
	ip_style.bg_color = Color(0.05, 0.04, 0.08, 0.9)
	ip_style.border_color = GOLD_DARK
	ip_style.set_border_width_all(2)
	ip_style.set_corner_radius_all(12)
	ip_style.content_margin_left = 14
	_ip_edit.add_theme_stylebox_override("normal", ip_style)
	_ip_edit.add_theme_stylebox_override("focus", ip_style)
	_ip_edit.add_theme_color_override("font_color", PAPER)
	_ip_edit.add_theme_color_override("font_placeholder_color", Color(PAPER.r, PAPER.g, PAPER.b, 0.45))
	join_row.add_child(_ip_edit)
	join_row.add_child(_make_button("ENTRAR NA SALA", func() -> void:
		GameState.mode = "join"
		var ip := _ip_edit.text.strip_edges()
		GameState.join_ip = ip if ip != "" else "127.0.0.1"
		_start()))

	var hint := Label.new()
	hint.text = "Multiplayer: os dois na mesma rede Wi-Fi. Quem cria a sala passa o IP dele pro outro.\nControles: WASD/setas + J atacar, K giro, L esquiva, H defesa (segurar). No celular: joystick + botoes."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", Color(PAPER.r, PAPER.g, PAPER.b, 0.6))
	box.add_child(hint)

func _process(_delta: float) -> void:
	# --shot-menu: print de conferencia do menu e sai.
	if OS.get_cmdline_user_args().has("--shot-menu"):
		_shot_frames += 1
		if _shot_frames == 45:
			var img := get_viewport().get_texture().get_image()
			img.save_png("res://preview_menu_v9.png")
			print("SHOT-MENU salvo ", img.get_size())
			get_tree().quit()

func _add_char_button(row: HBoxContainer, key: String, text: String) -> void:
	var b := _make_button(text, func() -> void:
		GameState.character = key
		_refresh_char_label())
	b.custom_minimum_size = Vector2(252, 56)
	b.add_theme_font_size_override("font_size", 20)
	row.add_child(b)
	_char_buttons[key] = b

func _refresh_char_label() -> void:
	var names := {"ronin": "Ronin de branco", "samurai": "Samurai de vermelho", "dragao": "Ronin do Dragao Branco"}
	_char_label.text = "Personagem: " + names.get(GameState.character, "Ronin de branco")
	# Destaque forte no escolhido: dourado cheio, texto escuro.
	for key in _char_buttons:
		var b: Button = _char_buttons[key]
		var chosen: bool = key == GameState.character
		b.add_theme_stylebox_override("normal", _btn_style(chosen, false))
		b.add_theme_stylebox_override("hover", _btn_style(chosen, true))
		b.add_theme_stylebox_override("pressed", _btn_style(true, true))
		b.add_theme_color_override("font_color", Color(0.16, 0.09, 0.02) if chosen else PAPER)
		b.add_theme_color_override("font_hover_color", Color(0.16, 0.09, 0.02) if chosen else Color(1, 0.95, 0.82))
		b.text = ("★ " if chosen else "") + names[key]

func _btn_style(chosen: bool, hover: bool, primary := false) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	if chosen:
		st.bg_color = GOLD.lightened(0.12) if hover else GOLD
		st.border_color = Color(1.0, 0.92, 0.62)
	elif primary:
		st.bg_color = RED.lightened(0.18) if hover else RED
		st.border_color = GOLD
	else:
		st.bg_color = Color(0.30, 0.09, 0.08, 0.92) if hover else Color(0.16, 0.07, 0.09, 0.92)
		st.border_color = GOLD if hover else GOLD_DARK
	st.set_border_width_all(3 if (chosen or primary) else 2)
	st.set_corner_radius_all(14)
	st.shadow_color = Color(0, 0, 0, 0.5)
	st.shadow_size = 6
	st.shadow_offset = Vector2(0, 3)
	return st

func _make_button(text: String, on_press: Callable, primary := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(300, 54)
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_stylebox_override("normal", _btn_style(false, false, primary))
	b.add_theme_stylebox_override("hover", _btn_style(false, true, primary))
	b.add_theme_stylebox_override("pressed", _btn_style(true, true))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", PAPER)
	b.add_theme_color_override("font_hover_color", Color(1, 0.95, 0.82))
	b.add_theme_color_override("font_pressed_color", Color(0.16, 0.09, 0.02))
	b.pressed.connect(on_press)
	return b

func _start() -> void:
	get_tree().change_scene_to_file("res://codigo-fonte/cenas/main.tscn")
