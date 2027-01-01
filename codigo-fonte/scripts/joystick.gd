extends Control
## Joystick virtual (canto inferior esquerdo). value vai de -1..1 em cada eixo;
## empurrar pouco = andar, ate o fim = correr (quem decide e o player).

var value: Vector2 = Vector2.ZERO
var _touch_id: int = -1
var _center: Vector2
var _knob: Vector2
const RADIUS := 90.0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_center = size * 0.5
	_knob = _center

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_center = size * 0.5
		if _touch_id == -1:
			_knob = _center
		queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed and _touch_id == -1 and get_global_rect().has_point(t.position):
			_touch_id = t.index
			_update_knob(t.position)
		elif not t.pressed and t.index == _touch_id:
			_touch_id = -1
			value = Vector2.ZERO
			_knob = _center
			queue_redraw()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _touch_id:
			_update_knob(d.position)

func _update_knob(global_pos: Vector2) -> void:
	var local := global_pos - global_position
	var offset := local - _center
	if offset.length() > RADIUS:
		offset = offset.normalized() * RADIUS
	_knob = _center + offset
	value = offset / RADIUS
	if value.length() < 0.12:
		value = Vector2.ZERO
	queue_redraw()

func _draw() -> void:
	# Mesmo idioma visual dos botoes: aro dourado, fundo escuro, miolo vermelho.
	var gold := Color(0.92, 0.70, 0.32, 0.85)
	draw_circle(_center + Vector2(0, 3), RADIUS, Color(0, 0, 0, 0.40))
	draw_circle(_center, RADIUS, Color(0.14, 0.07, 0.09, 0.42))
	draw_arc(_center, RADIUS, 0, TAU, 64, gold, 3.0, true)
	draw_arc(_center, RADIUS - 7.0, 0, TAU, 64, Color(gold, 0.40), 1.5, true)
	for i in range(4):
		var dir := Vector2.from_angle(TAU * float(i) / 4.0 - PI / 2.0)
		var p := _center + dir * RADIUS
		var d := 5.0
		draw_colored_polygon(PackedVector2Array([
			p + Vector2(0, -d), p + Vector2(d, 0), p + Vector2(0, d), p + Vector2(-d, 0)]),
			Color(1.0, 0.85, 0.48, 0.9))
	draw_circle(_knob + Vector2(0, 2), 38.0, Color(0, 0, 0, 0.45))
	draw_circle(_knob, 38.0, Color(0.55, 0.16, 0.12, 0.72))
	draw_arc(_knob, 38.0, 0, TAU, 48, Color(1.0, 0.85, 0.48, 0.9), 2.5, true)
	draw_circle(_knob, 13.0, Color(1.0, 0.80, 0.40, 0.85))
