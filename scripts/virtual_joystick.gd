extends Control

# Sleek, high-visibility multi-touch Virtual Analog Joystick for Android (Godot 4.8)

signal joystick_changed(value: Vector2)

@export var max_radius: float = 54.0
@export var knob_radius: float = 24.0
@export var deadzone: float = 0.05

var value: Vector2 = Vector2.ZERO
var _active_touch: int = -1
var _knob_offset: Vector2 = Vector2.ZERO
var _dragging_mouse: bool = false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(150, 150)
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_VISIBILITY_CHANGED:
		queue_redraw()

func _draw() -> void:
	var sz := size
	if sz.x < 10.0 or sz.y < 10.0:
		sz = Vector2(150.0, 150.0)
	var center := sz * 0.5
	var base_r := minf(sz.x, sz.y) * 0.44

	# High-contrast dark frosted outer ring
	draw_circle(center, base_r, Color(0.05, 0.08, 0.13, 0.68))
	draw_arc(center, base_r, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, 0.58), 2.5, true)

	# L/R steering ticks
	draw_line(center + Vector2(-base_r + 10, 0), center + Vector2(-base_r + 20, 0), Color(1.0, 1.0, 1.0, 0.72), 2.5)
	draw_line(center + Vector2(base_r - 20, 0), center + Vector2(base_r - 10, 0), Color(1.0, 1.0, 1.0, 0.72), 2.5)

	# Subtle inner ring
	draw_arc(center, base_r * 0.52, 0.0, TAU, 36, Color(1.0, 1.0, 1.0, 0.22), 1.2, true)

	# Crisp thumb knob
	var knob_pos := center + _knob_offset
	var active := (_active_touch != -1 or _dragging_mouse)
	var knob_col := Color(0.96, 0.98, 1.0, 0.95 if active else 0.78)
	draw_circle(knob_pos, knob_radius + 3.0, Color(0.02, 0.04, 0.08, 0.55))
	draw_circle(knob_pos, knob_radius, knob_col)
	draw_arc(knob_pos, knob_radius, 0.0, TAU, 32, Color(0.10, 0.14, 0.20, 0.65), 1.8, true)

func _update_from_local(pos: Vector2) -> void:
	var center := size * 0.5
	var delta := pos - center
	var dist := delta.length()
	var r := minf(max_radius, minf(size.x, size.y) * 0.40)
	if dist > r:
		delta = delta.normalized() * r
	_knob_offset = delta
	var raw := delta / maxf(1.0, r)
	if raw.length() < deadzone:
		value = Vector2.ZERO
	else:
		value = raw
	joystick_changed.emit(value)
	queue_redraw()

func _reset() -> void:
	_active_touch = -1
	_dragging_mouse = false
	_knob_offset = Vector2.ZERO
	value = Vector2.ZERO
	joystick_changed.emit(value)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed and _active_touch == -1:
			_active_touch = t.index
			_update_from_local(t.position)
			accept_event()
		elif not t.pressed and t.index == _active_touch:
			_reset()
			accept_event()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _active_touch:
			_update_from_local(d.position)
			accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_dragging_mouse = true
				_update_from_local(mb.position)
				accept_event()
			else:
				_reset()
				accept_event()
	elif event is InputEventMouseMotion and _dragging_mouse:
		var mm := event as InputEventMouseMotion
		_update_from_local(mm.position)
		accept_event()
