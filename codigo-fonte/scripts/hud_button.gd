extends Button
## Botao de acao circular ornamentado (referencia Dola AI): aro dourado,
## fundo escuro translucido, icone desenhado a mao e rotulo embaixo.
## Continua sendo um Button de verdade: toque, button_down/up e pressed
## funcionam igual (DEFESA segurada, etc.).

var icon_kind: String = "sword"
var label_text: String = ""
var accent: Color = Color(0.85, 0.25, 0.18)

func _ready() -> void:
	# Sem stylebox: quem desenha o circulo e o _draw().
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	add_theme_color_override("font_color", Color(1.0, 0.93, 0.80))
	add_theme_color_override("font_hover_color", Color(1.0, 0.97, 0.88))
	add_theme_color_override("font_pressed_color", Color(1.0, 0.85, 0.55))
	add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	add_theme_constant_override("shadow_offset_x", 1)
	add_theme_constant_override("shadow_offset_y", 2)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)

func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.5 - 3.0
	var pressed_now := is_pressed()
	var gold := Color(0.92, 0.70, 0.32, 0.95)
	var gold_bright := Color(1.0, 0.84, 0.45, 1.0)
	# Sombra suave + corpo escuro avermelhado translucido.
	draw_circle(center + Vector2(0, 3), radius, Color(0, 0, 0, 0.45))
	var body := Color(0.16, 0.07, 0.08, 0.78)
	if pressed_now:
		body = Color(0.42, 0.13, 0.10, 0.88)
	elif is_hovered():
		body = Color(0.24, 0.10, 0.10, 0.85)
	draw_circle(center, radius, body)
	# Aro dourado duplo + losanguinhos nos 4 pontos cardeais.
	draw_arc(center, radius, 0, TAU, 64, gold_bright if pressed_now else gold, 3.0, true)
	draw_arc(center, radius - 6.0, 0, TAU, 64, Color(gold, 0.45), 1.5, true)
	for i in range(4):
		var dir := Vector2.from_angle(TAU * float(i) / 4.0 - PI / 2.0)
		var p := center + dir * radius
		var d := 5.0
		draw_colored_polygon(PackedVector2Array([
			p + Vector2(0, -d), p + Vector2(d, 0), p + Vector2(0, d), p + Vector2(-d, 0)]),
			gold_bright)
	# Brilho interno do acento no topo.
	draw_arc(center, radius - 11.0, PI * 1.15, PI * 1.85, 32, Color(accent, 0.55), 4.0, true)
	_draw_icon(center + Vector2(0, -radius * 0.30), radius * 0.34)
	if label_text != "":
		var font := get_theme_default_font()
		var fs := 17 if size.x >= 120.0 else 15
		var tw := font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var pos := center + Vector2(-tw * 0.5, radius * 0.52)
		draw_string(font, pos + Vector2(1, 2), label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.9))
		draw_string(font, pos, label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.94, 0.82))

func _draw_icon(c: Vector2, s: float) -> void:
	var cream := Color(1.0, 0.94, 0.82, 0.98)
	var gold := Color(1.0, 0.80, 0.40, 0.98)
	var w := maxf(2.5, s * 0.14)
	match icon_kind:
		"sword": # katana diagonal com guarda
			draw_line(c + Vector2(-s * 0.75, s * 0.75), c + Vector2(s * 0.85, -s * 0.85), cream, w, true)
			draw_line(c + Vector2(-s * 0.95, s * 0.95), c + Vector2(-s * 0.55, s * 0.55), gold, w * 1.3, true)
			draw_line(c + Vector2(-s * 0.62, s * 0.28), c + Vector2(-s * 0.28, s * 0.62), gold, w, true)
		"spin": # espiral / redemoinho
			draw_arc(c, s * 0.85, 0.3, PI * 1.65, 40, cream, w, true)
			draw_arc(c, s * 0.48, PI * 1.1, PI * 2.75, 32, gold, w, true)
			var tip := c + Vector2.from_angle(0.3) * s * 0.85
			draw_colored_polygon(PackedVector2Array([
				tip + Vector2(s * 0.42, -s * 0.05), tip + Vector2(-s * 0.05, -s * 0.42),
				tip + Vector2(-s * 0.18, s * 0.30)]), cream)
		"dash": # linhas de velocidade + seta
			for i in range(3):
				var y := (float(i) - 1.0) * s * 0.52
				draw_line(c + Vector2(-s * 0.95, y), c + Vector2(s * 0.15, y), gold, w, true)
			draw_polyline(PackedVector2Array([
				c + Vector2(s * 0.05, -s * 0.75), c + Vector2(s * 0.9, 0),
				c + Vector2(s * 0.05, s * 0.75)]), cream, w, true)
		"shield": # escudo
			var pts := PackedVector2Array([
				c + Vector2(-s * 0.75, -s * 0.8), c + Vector2(s * 0.75, -s * 0.8),
				c + Vector2(s * 0.75, s * 0.15), c + Vector2(0, s * 0.95),
				c + Vector2(-s * 0.75, s * 0.15)])
			draw_colored_polygon(pts, Color(accent, 0.35))
			pts.append(pts[0])
			draw_polyline(pts, cream, w, true)
			draw_line(c + Vector2(0, -s * 0.8), c + Vector2(0, s * 0.8), gold, w * 0.8, true)
		"target": # mira
			draw_arc(c, s * 0.85, 0, TAU, 48, cream, w, true)
			draw_arc(c, s * 0.42, 0, TAU, 40, gold, w, true)
			draw_circle(c, s * 0.13, Color(0.95, 0.30, 0.22))
			for i in range(4):
				var dir := Vector2.from_angle(TAU * float(i) / 4.0)
				draw_line(c + dir * s * 0.62, c + dir * s * 1.05, cream, w, true)
		"jump": # chevron pra cima sobre o chao
			draw_polyline(PackedVector2Array([
				c + Vector2(-s * 0.8, s * 0.25), c + Vector2(0, -s * 0.8),
				c + Vector2(s * 0.8, s * 0.25)]), cream, w * 1.2, true)
			draw_line(c + Vector2(-s * 0.85, s * 0.85), c + Vector2(s * 0.85, s * 0.85), gold, w, true)
