extends RigidBody2D

signal merge_requested(planet_a, planet_b)

var tier: int = 1
var planet_data: Dictionary = {}
var can_merge: bool = false
var _flash_tween: Tween
var _anim_sprite: AnimatedSprite2D
var _current_anim: String = ""
var _hit_timer: float = 0.0
var _merging: bool = false
var _merge_cooldown: float = 0.0

const BLOB_PARAMS = [
	[],
	[2, 0.09, 3, 0.07, 5, 0.04, 0.0 ],
	[3, 0.08, 2, 0.06, 5, 0.03, 0.8 ],
	[2, 0.03, 4, 0.02, 3, 0.01, 1.6 ],
	[3, 0.03, 2, 0.02, 4, 0.01, 2.4 ],
	[2, 0.03, 5, 0.02, 3, 0.01, 3.2 ],
	[3, 0.03, 2, 0.02, 5, 0.01, 0.5 ],
	[2, 0.03, 3, 0.02, 4, 0.01, 1.3 ],
	[3, 0.03, 2, 0.02, 5, 0.01, 2.1 ],
	[2, 0.03, 4, 0.02, 3, 0.01, 2.9 ],
	[3, 0.03, 2, 0.02, 4, 0.01, 3.7 ],
	[2, 0.03, 3, 0.02, 5, 0.01, 4.5 ],
]

const PLANET_DATA = [
	{},
	{ "name": "Asteroid",  "color": Color(0.35, 0.35, 0.35), "radius": 13  },
	{ "name": "Meteorite", "color": Color(0.45, 0.30, 0.15), "radius": 16  },
	{ "name": "Moon",      "color": Color(0.80, 0.80, 0.85), "radius": 20  },
	{ "name": "Mercury",   "color": Color(0.80, 0.75, 0.60), "radius": 24  },
	{ "name": "Mars",      "color": Color(0.85, 0.35, 0.15), "radius": 29  },
	{ "name": "Earth",     "color": Color(0.20, 0.55, 0.80), "radius": 46  },
	{ "name": "Neptune",   "color": Color(0.10, 0.20, 0.75), "radius": 50  },
	{ "name": "Saturn",    "color": Color(0.90, 0.80, 0.30), "radius": 55  },
	{ "name": "Uranus",    "color": Color(0.30, 0.75, 0.70), "radius": 65  },
	{ "name": "Jupiter",   "color": Color(0.85, 0.55, 0.25), "radius": 95  },
	{ "name": "Sun",       "color": Color(1.00, 0.95, 0.20), "radius": 109 },
]

const ANIM_IDLE    = "idle"
const ANIM_FALL    = "falling"
const ANIM_HIT     = "hit"
const ANIM_MERGE   = "merge"
const FRAME_SIZE   = 256
const SHEET_COLS   = 4
const BLOB_STEPS   = 64

var _poly_points: PackedVector2Array

func _ready() -> void:
	contact_monitor = true
	max_contacts_reported = 8
	continuous_cd  = RigidBody2D.CCD_MODE_CAST_SHAPE
	angular_damp   = 4.0   # higher than before — kills spin that causes rolling
	linear_damp    = 1.2   # high enough to stop rolling quickly after bounce
	connect("body_entered", _on_body_entered)

func _build_blob_polygon(r: float, params: Array) -> PackedVector2Array:
	var f1 = params[0]; var a1 = params[1]
	var f2 = params[2]; var a2 = params[3]
	var f3 = params[4]; var a3 = params[5]
	var ph = params[6]
	var pts = PackedVector2Array()
	for i in range(BLOB_STEPS):
		var angle = (float(i) / float(BLOB_STEPS)) * TAU
		var deform = (
			sin(angle * f1 + ph)       * r * a1 +
			sin(angle * f2 + ph * 1.3) * r * a2 +
			sin(angle * f3 + ph * 0.7) * r * a3
		)
		pts.append(Vector2(cos(angle) * (r + deform), sin(angle) * (r + deform)))
	return pts

func setup(p_tier: int) -> void:
	tier = p_tier
	planet_data = PLANET_DATA[tier]
	var r = float(planet_data.radius)

	_poly_points = _build_blob_polygon(r, BLOB_PARAMS[tier])

	var col = CollisionShape2D.new()
	var circle = CircleShape2D.new()
	circle.radius = r
	col.shape = circle
	add_child(col)

	var phys_mat = PhysicsMaterial.new()
	phys_mat.bounce   = 0.08  # restored — the bounce itself felt good
	phys_mat.friction = 0.9
	physics_material_override = phys_mat
	collision_layer = 1
	collision_mask  = 3

	var texture = load("res://assets/planets/face_sheet.png")
	var frames  = SpriteFrames.new()
	var anim_defs = [
		{ "name": ANIM_IDLE,  "row": 0, "fps": 4  },
		{ "name": ANIM_FALL,  "row": 1, "fps": 8  },
		{ "name": ANIM_HIT,   "row": 2, "fps": 10 },
		{ "name": ANIM_MERGE, "row": 3, "fps": 8  },
	]
	frames.remove_animation("default")
	for adef in anim_defs:
		frames.add_animation(adef.name)
		frames.set_animation_loop(adef.name, true)
		frames.set_animation_speed(adef.name, adef.fps)
		for col_idx in range(SHEET_COLS):
			var atlas = AtlasTexture.new()
			atlas.atlas  = texture
			atlas.region = Rect2(col_idx * FRAME_SIZE, adef.row * FRAME_SIZE, FRAME_SIZE, FRAME_SIZE)
			frames.add_frame(adef.name, atlas)

	_anim_sprite = AnimatedSprite2D.new()
	_anim_sprite.sprite_frames = frames
	var face_scale = (r * 1.8) / float(FRAME_SIZE)
	_anim_sprite.scale    = Vector2(face_scale, face_scale)
	_anim_sprite.modulate = planet_data.color.lightened(0.3)
	_anim_sprite.play(ANIM_IDLE)
	_current_anim = ANIM_IDLE
	add_child(_anim_sprite)

	queue_redraw()
	can_merge = false
	get_tree().create_timer(0.8).timeout.connect(func(): can_merge = true)

func _physics_process(delta: float) -> void:
	if _merging or not _anim_sprite:
		return
	if _hit_timer > 0.0:
		_hit_timer -= delta
		_play_anim(ANIM_HIT)
	elif linear_velocity.y > 40.0:
		_play_anim(ANIM_FALL)
	else:
		_play_anim(ANIM_IDLE)
	if _merge_cooldown > 0.0:
		_merge_cooldown -= delta
		return
	if not can_merge:
		return
	for body in get_colliding_bodies():
		if not body.has_method("setup"):
			continue
		if body.tier != tier or not body.can_merge:
			continue
		if get_instance_id() < body.get_instance_id():
			_merge_cooldown = 0.5
			emit_signal("merge_requested", self, body)
			return

func _try_merge_with(body: Node) -> void:
	if not can_merge or _merging or _merge_cooldown > 0.0:
		return
	if not body.has_method("setup"):
		return
	if body.tier != tier or not body.can_merge:
		return
	if get_instance_id() < body.get_instance_id():
		_merge_cooldown = 0.5
		emit_signal("merge_requested", self, body)

func _play_anim(anim: String) -> void:
	if _current_anim == anim:
		return
	_current_anim = anim
	_anim_sprite.play(anim)

func freeze_for_merge() -> void:
	_merging  = true
	can_merge = false
	set_deferred("freeze", true)
	linear_velocity  = Vector2.ZERO
	angular_velocity = 0.0
	if _anim_sprite:
		_anim_sprite.play(ANIM_MERGE)

func _draw() -> void:
	if planet_data.is_empty() or _poly_points.is_empty():
		return
	var r   = float(planet_data.radius)
	var col: Color = planet_data.color
	draw_colored_polygon(_poly_points, col)
	var outline_col = col.darkened(0.3)
	for i in range(_poly_points.size()):
		var a = _poly_points[i]
		var b = _poly_points[(i + 1) % _poly_points.size()]
		draw_line(a, b, outline_col, 1.5)
	if tier == 8:
		draw_arc(Vector2.ZERO, r * 1.5, deg_to_rad(160.0), deg_to_rad(380.0), 48, Color(0.9, 0.8, 0.4, 0.6), 3.0)
	if tier == 10:
		for i in range(-2, 3):
			var sy     = float(i) * r * 0.28
			var half_w = sqrt(max(0.0, r * r - sy * sy)) * 0.88
			draw_line(Vector2(-half_w, sy), Vector2(half_w, sy), Color(0.6, 0.35, 0.1, 0.35), 5.0)
	if tier == 11:
		draw_arc(Vector2.ZERO, r + 8.0,  0.0, TAU, 64, Color(1.0, 0.9, 0.1, 0.25), 12.0)
		draw_arc(Vector2.ZERO, r + 18.0, 0.0, TAU, 64, Color(1.0, 0.8, 0.0, 0.10),  9.0)

func flash_white() -> void:
	if _flash_tween:
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_property(self, "modulate", Color(2.0, 2.0, 2.0, 1.0), 0.08)
	_flash_tween.tween_property(self, "modulate", Color.WHITE, 0.25)

func _on_body_entered(body: Node) -> void:
	_hit_timer = 0.4
	_try_merge_with(body)
