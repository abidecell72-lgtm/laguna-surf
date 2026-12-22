extends Control

# Lightweight mobile-safe HUD FX overlay:
# - Edge speed lines during boost / drafting / high speed
# - Fading water droplets on camera lens after big splash landing

var speed_intensity: float = 0.0
var draft_active: bool = false
var _droplets: Array[Dictionary] = []
var _sim_t: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()

func trigger_splash_droplets(count: int = 12) -> void:
	var s: Vector2 = size
	if s.x <= 1.0 or s.y <= 1.0:
		return
	for _i in range(count):
		var edge_bias: float = randf()
		var dx: float
		if edge_bias < 0.42:
			dx = randf_range(0.03, 0.30) * s.x
		elif edge_bias < 0.84:
			dx = randf_range(0.70, 0.97) * s.x
		else:
			dx = randf_range(0.28, 0.72) * s.x
		var dy: float = randf_range(0.08, 0.82) * s.y
		_droplets.append({
			"x": dx,
			"y": dy,
			"r": randf_range(4.0, 11.5),
			"life": randf_range(0.85, 1.55),
			"max_life": 1.55,
			"vy": randf_range(18.0, 46.0),
		})
	while _droplets.size() > 26:
		_droplets.remove_at(0)

func update_fx(spd_factor: float, is_drafting: bool, dt: float) -> void:
	_sim_t += dt
	speed_intensity = lerpf(speed_intensity, clampf(spd_factor, 0.0, 1.0), minf(1.0, dt * 8.0))
	draft_active = is_drafting

	for i in range(_droplets.size() - 1, -1, -1):
		var d: Dictionary = _droplets[i]
		var life: float = float(d["life"]) - dt
		if life <= 0.0:
			_droplets.remove_at(i)
			continue
		d["life"] = life
		d["y"] = float(d["y"]) + float(d["vy"]) * dt

	if speed_intensity > 0.03 or draft_active or _droplets.size() > 0:
		queue_redraw()

func _draw() -> void:
	var s: Vector2 = size
	var center: Vector2 = s * 0.5
	var max_r: float = center.length()

	# 1. Crisp white edge speed lines (boost & drafting)
	var line_alpha: float = speed_intensity * 0.28 + (0.14 if draft_active else 0.0)
	if line_alpha > 0.01:
		var line_count: int = 18
		for i in range(line_count):
			var phase: float = float(i) / float(line_count) * TAU + _sim_t * 1.4
			var jitter: float = sin(float(i) * 12.7 + _sim_t * 22.0) * 0.08
			var ang: float = phase + jitter
			var dir: Vector2 = Vector2(cos(ang), sin(ang))
			var inner_f: float = 0.68 + 0.14 * sin(_sim_t * 19.0 + float(i) * 3.1)
			var p1: Vector2 = center + dir * (max_r * inner_f)
			var p2: Vector2 = center + dir * (max_r * 1.04)
			var col: Color = Color(0.90, 0.96, 1.0, line_alpha * (0.55 + 0.45 * absf(sin(float(i) * 5.3 + _sim_t * 15.0))))
			if draft_active:
				col = Color(0.76, 0.93, 1.0, line_alpha * 0.95)
			draw_line(p1, p2, col, 1.6, true)

	# 2. Fading water droplets on camera lens
	for d in _droplets:
		var life: float = float(d["life"])
		var max_life: float = float(d["max_life"])
		var a: float = clampf(life / max_life, 0.0, 1.0)
		var pos: Vector2 = Vector2(float(d["x"]), float(d["y"]))
		var r: float = float(d["r"])
		draw_circle(pos, r, Color(0.86, 0.95, 1.0, a * 0.22))
		draw_arc(pos, r, 0.0, TAU, 12, Color(1.0, 1.0, 1.0, a * 0.34), 1.1, true)
		draw_circle(pos + Vector2(-r * 0.28, -r * 0.28), maxf(1.2, r * 0.24), Color(1.0, 1.0, 1.0, a * 0.52))
