class_name TouchStick
extends Control

## Analogico virtual multitouch para mobile landscape.

signal vector_changed(value: Vector2)

@export var radius: float = 68.0
@export var knob_radius: float = 28.0
@export var deadzone: float = 0.15

var stick_value: Vector2 = Vector2.ZERO
var _touch_index: int = -1
var _base_center: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(radius * 2.4, radius * 2.4)
	_base_center = size * 0.5


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_base_center = size * 0.5
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var te := event as InputEventScreenTouch
		if te.pressed and _touch_index == -1:
			_touch_index = te.index
			_update_from_pos(te.position)
		elif not te.pressed and te.index == _touch_index:
			_reset()
	elif event is InputEventScreenDrag:
		var de := event as InputEventScreenDrag
		if de.index == _touch_index:
			_update_from_pos(de.position)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_touch_index = 999
				_update_from_pos(mb.position)
			elif _touch_index == 999:
				_reset()
	elif event is InputEventMouseMotion and _touch_index == 999:
		_update_from_pos((event as InputEventMouseMotion).position)


func _update_from_pos(pos: Vector2) -> void:
	var offset := pos - _base_center
	var dist := offset.length()
	if dist > radius:
		offset = offset / dist * radius
	var raw := Vector2(offset.x / radius, -offset.y / radius)
	if raw.length() < deadzone:
		stick_value = Vector2.ZERO
	else:
		stick_value = raw
	vector_changed.emit(stick_value)
	queue_redraw()


func _reset() -> void:
	_touch_index = -1
	stick_value = Vector2.ZERO
	vector_changed.emit(stick_value)
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	# Base translúcida azul-petróleo
	draw_circle(c, radius, Color(0.06, 0.11, 0.16, 0.42))
	draw_arc(c, radius, 0.0, TAU, 48, Color(0.62, 0.80, 0.90, 0.45), 2.2)
	# Setas cardinais sutis
	for dir in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var d: Vector2 = dir
		var p: Vector2 = c + d * (radius - 12.0)
		draw_circle(p, 3.0, Color(0.75, 0.88, 0.96, 0.40))
	# Knob
	var knob_pos := c + Vector2(stick_value.x, -stick_value.y) * (radius - knob_radius * 0.65)
	draw_circle(knob_pos, knob_radius, Color(0.32, 0.48, 0.58, 0.65))
	draw_arc(knob_pos, knob_radius, 0.0, TAU, 32, Color(0.82, 0.94, 1.0, 0.72), 2.0)
