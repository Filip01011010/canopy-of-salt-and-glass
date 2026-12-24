class_name TouchJoystickPad
extends Control
## Lightweight Mobile Virtual Joystick Control for Android & Desktop Mouse Testing.
## Emits normalized `joystick_changed(vec: Vector2)` directly into `CanopyPlayerController`.

signal joystick_changed(vec: Vector2)

@export var max_radius: float = 54.0

var _touch_index: int = -1
var _knob_offset: Vector2 = Vector2.ZERO
var _is_dragging: bool = false


func _ready() -> void:
	custom_minimum_size = Vector2(140.0, 140.0)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _draw() -> void:
	var center := size * 0.5
	draw_circle(center, max_radius + 6.0, Color(0.08, 0.24, 0.30, 0.45))
	draw_arc(center, max_radius + 6.0, 0.0, TAU, 32, Color(0.55, 0.96, 0.88, 0.78), 2.5)
	draw_circle(center + _knob_offset, 24.0, Color(0.96, 0.82, 0.36, 0.88))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1:
			_touch_index = event.index
			_is_dragging = true
			_update_knob(event.position)
		elif not event.pressed and event.index == _touch_index:
			_reset_knob()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		_update_knob(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_is_dragging = true
			_update_knob(event.position)
		else:
			_reset_knob()
	elif event is InputEventMouseMotion and _is_dragging:
		_update_knob(event.position)


func _update_knob(local_pos: Vector2) -> void:
	var center := size * 0.5
	var delta := local_pos - center
	if delta.length() > max_radius:
		delta = delta.normalized() * max_radius
	_knob_offset = delta
	queue_redraw()
	joystick_changed.emit(delta / max_radius)


func _reset_knob() -> void:
	_touch_index = -1
	_is_dragging = false
	_knob_offset = Vector2.ZERO
	queue_redraw()
	joystick_changed.emit(Vector2.ZERO)
