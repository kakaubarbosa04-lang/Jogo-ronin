extends Control
## Emblema ornamentado da HUD (referencia Dola AI): medalhao dourado com
## flor de cerejeira vermelha, encostado nas barras de vida/estamina.

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE

func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.5 - 2.0
	var gold := Color(0.92, 0.70, 0.32)
	var gold_bright := Color(1.0, 0.85, 0.48)
	draw_circle(center + Vector2(0, 2), radius, Color(0, 0, 0, 0.5))
	draw_circle(center, radius, Color(0.15, 0.07, 0.09, 0.92))
	draw_arc(center, radius, 0, TAU, 64, gold, 3.0, true)
	draw_arc(center, radius - 5.0, 0, TAU, 64, Color(gold, 0.5), 1.5, true)
	# Losangos nos pontos cardeais.
	for i in range(4):
		var dir := Vector2.from_angle(TAU * float(i) / 4.0 - PI / 2.0)
		var p := center + dir * radius
		var d := 4.5
		draw_colored_polygon(PackedVector2Array([
			p + Vector2(0, -d), p + Vector2(d, 0), p + Vector2(0, d), p + Vector2(-d, 0)]),
			gold_bright)
	# Flor de cerejeira: 5 petalas vermelhas com miolo dourado.
	for i in range(5):
		var dir := Vector2.from_angle(-PI / 2.0 + TAU * float(i) / 5.0)
		var petal_center := center + dir * radius * 0.42
		draw_circle(petal_center, radius * 0.30, Color(0.88, 0.28, 0.22, 0.95))
		draw_arc(petal_center, radius * 0.30, 0, TAU, 24, Color(gold_bright, 0.65), 1.2, true)
	draw_circle(center, radius * 0.20, gold_bright)
	draw_circle(center, radius * 0.10, Color(0.55, 0.16, 0.10))
