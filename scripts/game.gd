extends Node2D

@onready var drop_zone         = $DropZone
@onready var score_label       = $UI/ScoreLabel
@onready var high_label        = $UI/HighScoreLabel
@onready var game_over_screen  = $UI/GameOverScreen
@onready var final_score_label = $UI/GameOverScreen/FinalScoreLabel
@onready var final_high_label  = $UI/GameOverScreen/FinalHighLabel

const PLANET_SCRIPT  = "res://scripts/planet.gd"
const HIGHSCORE_PATH = "user://highscore.dat"

const WALL_LEFT      = -210.0
const WALL_RIGHT     =  210.0
const CONTAINER_TOP  = -183.0
const FLOOR_Y        =  303.0
const DANGER_Y       = -155.0
const DROP_LINE_Y    =  CONTAINER_TOP
const WALL_THICK     =   50.0
const WALL_HEIGHT    =  550.0

const BANNER_Y       = -355.0
const NEXT_BOX_X     =  130.0
const NEXT_BOX_Y     = -360.0
const NEXT_BOX_W     =  105.0
const NEXT_BOX_H     =   75.0
const PREVIEW_R      =   12.0
const EVO_BAR_Y      =  340.0
const EVO_DOT_R      =    8.0

const KB_SPEED         = 300.0
const DANGER_THRESHOLD = 1.5   # was 2.0 — less time to recover when pile is high
const EMIT_SPHERE      = 1

const SHOCKWAVE_RADIUS_MULTIPLIER = 2.0
const SHOCKWAVE_BASE_FORCE        = 250.0
const SHOCKWAVE_FORCE_PER_TIER    = 80.0
const SHOCKWAVE_RANDOM_ANGLE      = 45.0
const SHOCKWAVE_FALLOFF_POWER     = 2.0

const COL_WALL    = Color(0.25, 0.45, 0.80)
const COL_GOLD    = Color(1.00, 0.85, 0.20)
const COL_TEXT    = Color(1.00, 1.00, 1.00)
const COL_SUBTEXT = Color(0.75, 0.85, 1.00)

var score: int = 0
var high_score: int = 0
var current_tier: int = 1
var next_tier: int = 1
var cursor_x: float = 0.0
var can_drop: bool = true
var is_game_over: bool = false
var active_planets: Array = []
var danger_timer: float = 0.0
var _using_keyboard: bool = false
var _vp_center: Vector2 = Vector2.ZERO

var _next_name_label: Label = null
var _next_circle_node: Node2D = null
var _score_display: Label = null
var _best_display: Label = null

var _planet_names = ["","Asteroid","Meteorite","Moon","Mercury","Mars","Earth","Neptune","Saturn","Uranus","Jupiter","Sun"]
var _planet_colors = [
	Color.WHITE,
	Color(0.35,0.35,0.35), Color(0.45,0.30,0.15), Color(0.80,0.80,0.85),
	Color(0.80,0.75,0.60), Color(0.85,0.35,0.15), Color(0.20,0.55,0.80),
	Color(0.10,0.20,0.75), Color(0.90,0.80,0.30), Color(0.30,0.75,0.70),
	Color(0.85,0.55,0.25), Color(1.00,0.95,0.20)
]
var _planet_radii = [0, 13, 16, 20, 24, 29, 46, 50, 55, 65, 95, 109]

func _ready() -> void:
	randomize()
	_vp_center = get_viewport().get_visible_rect().size * 0.5
	position = _vp_center
	_build_walls()
	_build_score_banner()
	_build_next_box()
	_build_evo_bar()
	score_label.visible = false
	high_label.visible  = false
	game_over_screen.position = Vector2(-180.0, -140.0)
	for n in ["NextPlanetPanel", "NextLabel", "NextPreview"]:
		var old = get_node_or_null("UI/" + n)
		if old: old.queue_free()
	high_score   = _load_high_score()
	next_tier    = _weighted_random_tier()
	current_tier = _weighted_random_tier()
	_update_ui()
	_update_next_preview()
	_spawn_held_planet()
	$UI/GameOverScreen/RestartButton.pressed.connect(_on_restart)

func _build_score_banner() -> void:
	var banner = Node2D.new()
	banner.name = "ScoreBanner"
	banner.position = Vector2(-50, BANNER_Y)
	add_child(banner)
	var bg = Node2D.new()
	var scr = GDScript.new()
	scr.source_code = ("extends Node2D\nfunc _draw():\n"
		+ "\tdraw_rect(Rect2(-85,-28,170,56), Color(0.10,0.10,0.22,0.92))\n"
		+ "\tdraw_rect(Rect2(-85,-28,170,56), Color(0.30,0.55,1.00), false, 2.5)\n"
		+ "\tdraw_circle(Vector2(-55,2), 8, Color(1.0,0.85,0.2))\n")
	scr.reload()
	bg.set_script(scr)
	banner.add_child(bg)
	var best_lbl = Label.new()
	best_lbl.text = "Best: 0"
	best_lbl.add_theme_color_override("font_color", COL_SUBTEXT)
	best_lbl.add_theme_font_size_override("font_size", 11)
	best_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	best_lbl.size     = Vector2(150, 16)
	best_lbl.position = Vector2(-75, -26)
	banner.add_child(best_lbl)
	_best_display = best_lbl
	var score_lbl = Label.new()
	score_lbl.text = "0"
	score_lbl.add_theme_color_override("font_color", COL_GOLD)
	score_lbl.add_theme_font_size_override("font_size", 26)
	score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_lbl.size     = Vector2(150, 34)
	score_lbl.position = Vector2(-75, -8)
	banner.add_child(score_lbl)
	_score_display = score_lbl

func _build_next_box() -> void:
	var box = Node2D.new()
	box.name = "NextBox"
	box.position = Vector2(NEXT_BOX_X, NEXT_BOX_Y)
	add_child(box)
	var hw = NEXT_BOX_W * 0.5
	var hh = NEXT_BOX_H * 0.5
	var bg = Node2D.new()
	var scr = GDScript.new()
	scr.source_code = ("extends Node2D\nfunc _draw():\n"
		+ "\tdraw_rect(Rect2(%f,%f,%f,%f), Color(0.10,0.10,0.22,0.92))\n" % [-hw,-hh,NEXT_BOX_W,NEXT_BOX_H]
		+ "\tdraw_rect(Rect2(%f,%f,%f,%f), Color(0.30,0.55,1.00), false, 2.5)\n" % [-hw,-hh,NEXT_BOX_W,NEXT_BOX_H])
	scr.reload()
	bg.set_script(scr)
	box.add_child(bg)
	var title = Label.new()
	title.text = "Next"
	title.add_theme_color_override("font_color", COL_SUBTEXT)
	title.add_theme_font_size_override("font_size", 12)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size     = Vector2(NEXT_BOX_W, 16)
	title.position = Vector2(-hw, -hh + 4)
	box.add_child(title)
	_next_name_label = Label.new()
	_next_name_label.text = ""
	_next_name_label.add_theme_color_override("font_color", COL_TEXT)
	_next_name_label.add_theme_font_size_override("font_size", 10)
	_next_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_next_name_label.size     = Vector2(NEXT_BOX_W, 14)
	_next_name_label.position = Vector2(-hw, hh - 16)
	box.add_child(_next_name_label)
	_next_circle_node = Node2D.new()
	_next_circle_node.position = Vector2(0, 4)
	box.add_child(_next_circle_node)

func _build_evo_bar() -> void:
	var bar = Node2D.new()
	bar.name = "EvoBar"
	bar.position = Vector2(0, EVO_BAR_Y)
	add_child(bar)
	var bar_w = (WALL_RIGHT - WALL_LEFT) + 20.0
	var strip = Node2D.new()
	var scr = GDScript.new()
	scr.source_code = ("extends Node2D\nfunc _draw():\n"
		+ "\tdraw_rect(Rect2(%f,-13,%f,26), Color(0.08,0.08,0.20,0.85))\n" % [-bar_w*0.5, bar_w]
		+ "\tdraw_rect(Rect2(%f,-13,%f,26), Color(0.25,0.40,0.80), false, 2.0)\n" % [-bar_w*0.5, bar_w])
	scr.reload()
	strip.set_script(scr)
	bar.add_child(strip)
	var usable_w = bar_w - 20.0
	var step = usable_w / 12.0
	for i in range(1, 12):
		var dot = Node2D.new()
		dot.position = Vector2(-usable_w * 0.5 + step * i, 0)
		var col   = _planet_colors[i]
		var dot_r = clamp(float(_planet_radii[i]) * 0.08, 3.0, EVO_DOT_R)
		var dot_scr = GDScript.new()
		dot_scr.source_code = ("extends Node2D\nfunc _draw():\n"
			+ "\tdraw_circle(Vector2.ZERO, %f, Color(%f,%f,%f))\n" % [dot_r, col.r, col.g, col.b]
			+ "\tdraw_arc(Vector2.ZERO, %f, 0.0, TAU, 24, Color(%f,%f,%f), 1.5)\n" % [dot_r, col.r*0.6, col.g*0.6, col.b*0.6])
		dot_scr.reload()
		dot.set_script(dot_scr)
		bar.add_child(dot)

func _update_next_preview() -> void:
	if not _next_name_label or not _next_circle_node:
		return
	_next_name_label.text = _planet_names[next_tier]
	for child in _next_circle_node.get_children():
		child.queue_free()
	var col = _planet_colors[next_tier]
	var dot = Node2D.new()
	var dot_scr = GDScript.new()
	dot_scr.source_code = ("extends Node2D\nfunc _draw():\n"
		+ "\tvar c = Color(%f,%f,%f)\n" % [col.r, col.g, col.b]
		+ "\tdraw_circle(Vector2.ZERO, %f, c)\n" % PREVIEW_R
		+ "\tdraw_arc(Vector2.ZERO, %f, 0.0, TAU, 32, c.darkened(0.3), 2.0)\n" % PREVIEW_R)
	dot_scr.reload()
	dot.set_script(dot_scr)
	_next_circle_node.add_child(dot)

func _build_walls() -> void:
	var old = get_node_or_null("Container")
	if old: old.queue_free()
	var container = Node2D.new()
	container.name = "Container"
	add_child(container)
	var container_h = FLOOR_Y - CONTAINER_TOP
	var mid_y = CONTAINER_TOP + container_h * 0.5
	var wall_defs = [
		{ "name": "Floor",     "cx": 0.0,                         "cy": FLOOR_Y + WALL_THICK*0.5, "w": (WALL_RIGHT-WALL_LEFT)+WALL_THICK*2, "h": WALL_THICK },
		{ "name": "WallLeft",  "cx": WALL_LEFT  - WALL_THICK*0.5, "cy": mid_y, "w": WALL_THICK, "h": container_h + WALL_THICK },
		{ "name": "WallRight", "cx": WALL_RIGHT + WALL_THICK*0.5, "cy": mid_y, "w": WALL_THICK, "h": container_h + WALL_THICK },
	]
	for wd in wall_defs:
		var body = StaticBody2D.new()
		body.name = wd.name
		body.collision_layer = 2
		body.collision_mask  = 0
		var col  = CollisionShape2D.new()
		var rect = RectangleShape2D.new()
		rect.size    = Vector2(wd.w, wd.h)
		col.shape    = rect
		col.position = Vector2(wd.cx, wd.cy)
		body.add_child(col)
		container.add_child(body)
	var wl = WALL_LEFT
	var wr = WALL_RIGHT
	var ct = CONTAINER_TOP
	var ch = FLOOR_Y - CONTAINER_TOP
	var fill = Node2D.new()
	var fill_scr = GDScript.new()
	fill_scr.source_code = ("extends Node2D\nfunc _draw():\n"
		+ "\tdraw_rect(Rect2(%f,%f,%f,%f), Color(0.04,0.04,0.12,0.55))\n" % [wl, ct, wr-wl, ch])
	fill_scr.reload()
	fill.set_script(fill_scr)
	container.add_child(fill)
	var left_line = Line2D.new()
	left_line.default_color = COL_WALL
	left_line.width = 4.0
	left_line.add_point(Vector2(WALL_LEFT, CONTAINER_TOP))
	left_line.add_point(Vector2(WALL_LEFT, FLOOR_Y))
	container.add_child(left_line)
	var right_line = Line2D.new()
	right_line.default_color = COL_WALL
	right_line.width = 4.0
	right_line.add_point(Vector2(WALL_RIGHT, CONTAINER_TOP))
	right_line.add_point(Vector2(WALL_RIGHT, FLOOR_Y))
	container.add_child(right_line)
	var floor_line = Line2D.new()
	floor_line.default_color = COL_WALL
	floor_line.width = 4.0
	floor_line.add_point(Vector2(WALL_LEFT,  FLOOR_Y))
	floor_line.add_point(Vector2(WALL_RIGHT, FLOOR_Y))
	container.add_child(floor_line)

func _process(delta: float) -> void:
	if is_game_over:
		return
	if Input.is_action_pressed("ui_left"):
		_using_keyboard = true
		cursor_x = clamp(cursor_x - KB_SPEED * delta, WALL_LEFT + 25.0, WALL_RIGHT - 25.0)
	elif Input.is_action_pressed("ui_right"):
		_using_keyboard = true
		cursor_x = clamp(cursor_x + KB_SPEED * delta, WALL_LEFT + 25.0, WALL_RIGHT - 25.0)
	else:
		var mouse_local_x = get_viewport().get_mouse_position().x - _vp_center.x
		if abs(mouse_local_x - cursor_x) > 1.0:
			_using_keyboard = false
		if not _using_keyboard:
			cursor_x = clamp(mouse_local_x, WALL_LEFT + 25.0, WALL_RIGHT - 25.0)
	var held = _get_held_planet()
	if held:
		held.position = Vector2(cursor_x, 0.0)
	queue_redraw()
	_check_danger(delta)

func _draw() -> void:
	if is_game_over:
		return
	var y = DROP_LINE_Y
	while y < FLOOR_Y:
		var y2 = min(y + 12.0, FLOOR_Y)
		draw_line(Vector2(cursor_x, y), Vector2(cursor_x, y2), Color(1, 1, 1, 0.20), 2.0)
		y += 22.0

func _input(event: InputEvent) -> void:
	if is_game_over:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_try_drop()
	elif event is InputEventScreenTouch and event.pressed:
		_try_drop()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		_try_drop()

func _try_drop() -> void:
	if not can_drop:
		return
	var held = _get_held_planet()
	if not held:
		return
	can_drop = false
	var drop_x = cursor_x
	drop_zone.remove_child(held)
	add_child(held)
	held.position      = Vector2(drop_x, DROP_LINE_Y)
	held.z_index       = 0
	held.freeze        = false
	held.gravity_scale = 1.0
	held.connect("merge_requested", _on_merge_requested)
	active_planets.append(held)
	await get_tree().create_timer(0.5).timeout
	if is_game_over:
		return
	current_tier = next_tier
	next_tier    = _weighted_random_tier()
	_update_next_preview()
	_spawn_held_planet()
	can_drop = true

func _get_held_planet() -> Node:
	for child in drop_zone.get_children():
		if child.has_method("setup"):
			return child
	return null

func _spawn_held_planet() -> void:
	var planet = RigidBody2D.new()
	planet.set_script(load(PLANET_SCRIPT))
	planet.freeze        = true
	planet.gravity_scale = 0.0
	planet.z_index       = 10
	drop_zone.add_child(planet)
	planet.call("setup", current_tier)
	planet.position = Vector2(cursor_x, 0.0)

func _weighted_random_tier() -> int:
	# Tiers 1-5 only. Tier 5 reduced to 2% — harder to get lucky merges
	var weights = [0, 38, 30, 20, 10, 2]
	var total = 0
	for w in weights:
		total += w
	var roll = randi() % total
	var acc  = 0
	for i in range(1, weights.size()):
		acc += weights[i]
		if roll < acc:
			return i
	return 1

func _on_merge_requested(planet_a: Node, planet_b: Node) -> void:
	if not is_instance_valid(planet_a) or not is_instance_valid(planet_b):
		return
	if planet_a.is_queued_for_deletion() or planet_b.is_queued_for_deletion():
		return
	planet_a.call("freeze_for_merge")
	planet_b.call("freeze_for_merge")
	var mid_global  = (planet_a.global_position + planet_b.global_position) * 0.5
	var local_mid   = mid_global - global_position
	var merged_tier = planet_a.tier + 1
	score += planet_a.tier * planet_a.tier * 10
	_update_ui()
	_spawn_particles(local_mid, _planet_colors[planet_a.tier])
	active_planets.erase(planet_a)
	active_planets.erase(planet_b)
	await get_tree().create_timer(0.2).timeout
	if not is_instance_valid(planet_a) or not is_instance_valid(planet_b):
		return
	planet_a.queue_free()
	planet_b.queue_free()
	if merged_tier <= 11:
		await get_tree().process_frame
		var new_planet = RigidBody2D.new()
		new_planet.set_script(load(PLANET_SCRIPT))
		add_child(new_planet)
		new_planet.position = local_mid
		new_planet.call("setup", merged_tier)
		new_planet.connect("merge_requested", _on_merge_requested)
		active_planets.append(new_planet)
		new_planet.call("flash_white")
		_apply_shockwave(mid_global, merged_tier)
	else:
		score += 500
		_update_ui()
		_apply_shockwave(mid_global, 11)

func _apply_shockwave(origin_global: Vector2, merged_tier: int) -> void:
	var new_radius   = float(_planet_radii[merged_tier])
	var blast_radius = new_radius * SHOCKWAVE_RADIUS_MULTIPLIER
	var force        = SHOCKWAVE_BASE_FORCE + SHOCKWAVE_FORCE_PER_TIER * float(merged_tier)
	var max_rand_rad = deg_to_rad(SHOCKWAVE_RANDOM_ANGLE)
	for planet in active_planets:
		if not is_instance_valid(planet) or planet.is_queued_for_deletion():
			continue
		if planet.freeze:
			continue
		var offset = planet.global_position - origin_global
		var dist   = offset.length()
		if dist < blast_radius and dist > 0.01:
			var t            = dist / blast_radius
			var falloff      = pow(1.0 - t, SHOCKWAVE_FALLOFF_POWER)
			var outward      = offset.normalized()
			var random_angle = randf_range(-max_rand_rad, max_rand_rad)
			var scattered    = outward.rotated(random_angle)
			var upward       = Vector2(randf_range(-0.4, 0.4), randf_range(-0.8, -0.2))
			var final_dir    = (scattered + upward).normalized()
			planet.apply_central_impulse(final_dir * force * falloff)

func _spawn_particles(pos: Vector2, col: Color) -> void:
	var p = CPUParticles2D.new()
	p.position = pos
	p.amount   = 24
	p.lifetime = 0.8
	p.one_shot = true
	p.explosiveness    = 0.95
	var burst_angle    = randf_range(0.0, TAU)
	p.direction        = Vector2(cos(burst_angle), sin(burst_angle))
	p.spread           = 180.0
	p.gravity          = Vector2.ZERO
	p.emission_shape   = EMIT_SPHERE
	p.initial_velocity_min = 80.0
	p.initial_velocity_max = 180.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 5.0
	p.color = col
	add_child(p)
	p.restart()
	await get_tree().create_timer(1.2).timeout
	if is_instance_valid(p):
		p.queue_free()

func _check_danger(delta: float) -> void:
	var any_above = false
	for planet in active_planets:
		if is_instance_valid(planet) and not planet.is_queued_for_deletion():
			if planet.position.y < DANGER_Y:
				any_above = true
				break
	if any_above:
		danger_timer += delta
		if danger_timer >= DANGER_THRESHOLD:
			_trigger_game_over()
	else:
		danger_timer = 0.0

func _trigger_game_over() -> void:
	if is_game_over:
		return
	is_game_over = true
	can_drop     = false
	_save_high_score()
	final_score_label.text   = "Score: %d" % score
	final_high_label.text    = "Best: %d"  % high_score
	game_over_screen.visible = true

func _on_restart() -> void:
	get_tree().reload_current_scene()

func _update_ui() -> void:
	if score > high_score:
		high_score = score
	if _score_display:
		_score_display.text = str(score)
	if _best_display:
		_best_display.text  = "Best: %d" % high_score

func _save_high_score() -> void:
	if score > high_score:
		high_score = score
	var f = FileAccess.open(HIGHSCORE_PATH, FileAccess.WRITE)
	if f:
		f.store_32(high_score)
		f.close()

func _load_high_score() -> int:
	if not FileAccess.file_exists(HIGHSCORE_PATH):
		return 0
	var f = FileAccess.open(HIGHSCORE_PATH, FileAccess.READ)
	if f:
		var val = f.get_32()
		f.close()
		return val
	return 0
