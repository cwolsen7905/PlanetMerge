extends Node2D

var stars: Array = []
var comets: Array = []
var _time: float = 0.0

var _next_comet_time: float = 0.0
const COMET_MIN_INTERVAL = 3.0
const COMET_MAX_INTERVAL = 8.0

func _ready() -> void:
	randomize()
	for i in range(180):
		stars.append({
			"pos":    Vector2(randf_range(-280, 280), randf_range(-470, 470)),
			"base_r": randf_range(0.8, 2.2),
			"phase":  randf_range(0.0, TAU),
			"speed":  randf_range(0.8, 2.5),
			"alpha":  randf_range(0.4, 1.0),
		})
	_schedule_next_comet()

func _schedule_next_comet() -> void:
	_next_comet_time = _time + randf_range(COMET_MIN_INTERVAL, COMET_MAX_INTERVAL)

func _spawn_comet() -> void:
	# Fully random direction — any angle 0 to 360
	var angle = randf_range(0.0, TAU)
	var direction = Vector2(cos(angle), sin(angle))

	# Start position: on the edge of the screen opposite to travel direction
	# Project from center outward in the opposite direction to find spawn edge
	var bounds_w = 280.0
	var bounds_h = 470.0
	var spawn: Vector2
	var back = -direction
	# Find which edge the back direction hits first
	var tx = bounds_w / max(abs(back.x), 0.001)
	var ty = bounds_h / max(abs(back.y), 0.001)
	if tx < ty:
		spawn = back * tx + Vector2(randf_range(-30, 30), randf_range(-60, 60))
	else:
		spawn = back * ty + Vector2(randf_range(-60, 60), randf_range(-30, 30))
	spawn = spawn.clamp(Vector2(-bounds_w, -bounds_h), Vector2(bounds_w, bounds_h))

	var is_meteor = randf() > 0.6

	comets.append({
		"pos":       spawn,
		"dir":       direction,
		"speed":     randf_range(80.0, 200.0),   # was 300-600, now much slower
		"tail":      randf_range(40.0, 100.0) if not is_meteor else randf_range(20.0, 45.0),
		"width":     randf_range(1.5, 2.5)    if not is_meteor else randf_range(3.0, 5.0),
		"alpha":     randf_range(0.6, 1.0),
		"is_meteor": is_meteor,
		"color":     Color(1.0, 0.95, 0.85) if not is_meteor else Color(1.0, 0.7, 0.3),
		"lifetime":  0.0,
		"max_life":  randf_range(2.5, 5.0),      # longer lifetime to cross screen slowly
	})

func _process(delta: float) -> void:
	_time += delta

	if _time >= _next_comet_time:
		_spawn_comet()
		_schedule_next_comet()

	for comet in comets:
		comet.pos += comet.dir * comet.speed * delta
		comet.lifetime += delta

	comets = comets.filter(func(c): return c.lifetime < c.max_life)

	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-280, -470, 560, 940), Color(0.04, 0.04, 0.10))

	for star in stars:
		var pulse = sin(_time * star.speed + star.phase)
		var r     = star.base_r * (0.7 + 0.3 * pulse)
		var a     = star.alpha  * (0.5 + 0.5 * ((pulse + 1.0) * 0.5))
		draw_circle(star.pos, r, Color(1, 1, 1, a))

	for comet in comets:
		var life_frac = comet.lifetime / comet.max_life
		var fade = 1.0
		if life_frac < 0.1:
			fade = life_frac / 0.1
		elif life_frac > 0.7:
			fade = 1.0 - (life_frac - 0.7) / 0.3
		var alpha = comet.alpha * fade

		var head = comet.pos
		var tail_end = head - comet.dir * comet.tail

		if comet.is_meteor:
			for i in range(5):
				var t = float(i) / 4.0
				var seg_start = head.lerp(tail_end, t)
				var seg_end   = head.lerp(tail_end, min(t + 0.25, 1.0))
				var seg_alpha = alpha * (1.0 - t) * 0.9
				var seg_w     = comet.width * (1.0 - t * 0.6)
				var seg_col   = comet.color.lerp(Color(0.8, 0.2, 0.0, 0.0), t)
				seg_col.a     = seg_alpha
				draw_line(seg_start, seg_end, seg_col, seg_w)
			draw_circle(head, comet.width * 1.2, Color(1.0, 0.9, 0.6, alpha * 0.9))
			draw_circle(head, comet.width * 0.6, Color(1.0, 1.0, 1.0, alpha))
		else:
			for i in range(6):
				var t = float(i) / 5.0
				var seg_start = head.lerp(tail_end, t)
				var seg_end   = head.lerp(tail_end, min(t + 0.2, 1.0))
				var seg_alpha = alpha * (1.0 - t)
				var seg_w     = comet.width * (1.0 - t * 0.7)
				draw_line(seg_start, seg_end, Color(1.0, 0.98, 0.95, seg_alpha), seg_w)
			draw_circle(head, comet.width * 0.8, Color(1, 1, 1, alpha))
