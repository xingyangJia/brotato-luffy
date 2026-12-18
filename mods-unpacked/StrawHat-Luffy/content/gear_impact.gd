extends Node2D

const GEARS = preload("res://mods-unpacked/StrawHat-Luffy/content/gears.gd")
enum Trail { NONE, JAB, PALMS, ANCHOR, SHELL }
const FIST_ICON = preload("res://mods-unpacked/StrawHat-Luffy/art/strawhat_fist_icon.png")
const GROUP = "strawhat_luffy_impacts"
const STENCILS = preload("res://mods-unpacked/StrawHat-Luffy/art/gear_impact_stencils.png")
const TILE = 128.0
const SPARK_SIZE = 48.0
const RING_RADIUS = 62.0
const ACCENT_RADIUS = 61.0
const RING_ROW = 4
const SPARK_FRAMES = 16
const SPARK_ROWS = {2: 0, 3: 1, 4: 2, 6: 3}
const INK = Color("#462834")
const GOLD = Color("#ffc078")
const STEAM = Color("#ffe1ce")
const CREAM = Color("#fff2d9")
const LAVENDER = Color("#d2b1fb")
const ZIGZAG = Color("#f5a6b4")

var _form: int
var _end: Vector2
var _radius: float
var _reduced: bool
var _first_awake_hit: bool
var _duration: float
var _elapsed := 0.0
var _trail: int = Trail.NONE
var _accent: Color
var _follow_up_points := PoolVector2Array()


func setup(form: int, origin: Vector2, end: Vector2, radius: float, reduced: bool, first_awake_hit: bool) -> void:
	_form = form
	_end = end - origin
	if GEARS.is_fourth_form(form) and _end.length_squared() > 0.01:
		var bend := _end * 0.38
		if form == GEARS.Form.SNAKEMAN:
			bend += _end.tangent().normalized() * min(27.0, _end.length() * 0.43)
		_follow_up_points = PoolVector2Array([Vector2.ZERO, bend, _end])
	_radius = radius
	_reduced = reduced
	_first_awake_hit = first_awake_hit
	_duration = 0.14
	if radius > 0.0:
		_duration = 0.46 if first_awake_hit else 0.28
	elif _end.length_squared() > 0.01:
		_duration = 0.25
	position = origin
	z_index = 2


func setup_trail(style: int, origin: Vector2, end: Vector2, accent: Color, radius: float, reduced: bool) -> void:
	_trail = style
	_end = end - origin
	_accent = accent
	_radius = radius
	_reduced = reduced
	_duration = 0.34 if style == Trail.SHELL else (0.14 if style == Trail.JAB else 0.23)
	position = origin
	z_index = 2


func _ready() -> void:
	add_to_group(GROUP)


func finish() -> void:
	hide()
	queue_free()


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _duration or not RunData.strawhat_combat_active():
		finish()
	else:
		update()


func _draw() -> void:
	var progress := _elapsed / _duration
	if _trail != Trail.NONE:
		_draw_trail(progress)
		return
	match _form:
		GEARS.Form.THIRD:
			_draw_wave(progress, GOLD, STEAM)
		GEARS.Form.FIFTH:
			_draw_wave(progress, LAVENDER, CREAM)
		GEARS.Form.BOUNDMAN, GEARS.Form.SNAKEMAN:
			_draw_follow_up(progress)
		GEARS.Form.SECOND:
			_draw_spark(Vector2.ZERO, progress, STEAM, 11.0, 3)
		_:
			_draw_spark(Vector2.ZERO, progress, CREAM, 12.0, 4)


func _draw_wave(progress: float, edge: Color, fill: Color) -> void:
	var travel: float = 1.0 - pow(1.0 - min(progress / 0.82, 1.0), 3.0)
	var radius: float = lerp(_radius * 0.26, _radius, travel)
	var opacity: float = 1.0 - smoothstep(0.13, 1.0, progress)
	edge.a = opacity * 0.92
	fill.a = opacity * 0.9
	_draw_stencil(Vector2.ZERO, radius / RING_RADIUS, 0, RING_ROW, edge)
	_draw_spark(Vector2.ZERO, progress, fill, 24.0 if _first_awake_hit else 19.0, 3 if _reduced else 6)
	if _reduced:
		return
	if _first_awake_hit:
		var inner: float = lerp(_radius * 0.14, _radius, travel * 0.8)
		_draw_stencil(Vector2.ZERO, inner / RING_RADIUS, 0, RING_ROW, fill)
	var ring_column := 2 if _first_awake_hit else 1
	_draw_stencil(Vector2.ZERO, radius * 0.84 / ACCENT_RADIUS, ring_column, RING_ROW, fill)


func _draw_follow_up(progress: float) -> void:
	var snake: bool = _form == GEARS.Form.SNAKEMAN
	var bright := ZIGZAG if snake else GOLD
	_draw_spark(Vector2.ZERO, progress, bright, 10.0 if snake else 17.0, 3)
	if _follow_up_points.empty():
		return
	var border := INK
	border.a = (1.0 - progress) * 0.82
	bright.a = 1.0 - progress
	if not _reduced:
		draw_polyline(_follow_up_points, border, 9.0 - progress * 4.0, true)
	draw_polyline(_follow_up_points, bright, 4.6 - progress * 2.4, true)
	var glint := CREAM
	glint.a = 1.0 - progress
	_draw_spark(_end, progress, glint, 14.0, 2 if _reduced else 4)


func _draw_trail(progress: float) -> void:
	var tint := _accent
	if _trail == Trail.SHELL:
		tint.a = 0.32 + progress * 0.40
		draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 32, tint, 2.0, true)
		var pulse: float = _radius * lerp(0.45, 1.0, progress)
		draw_arc(Vector2.ZERO, pulse, PI * 0.25, PI * 1.75, 20, tint, 2.0, true)
		return

	tint.a = 1.0 - progress
	if _trail == Trail.JAB:
		var fist_size := Vector2(27, 27)
		var elbow := _end * 0.52
		if not _reduced:
			draw_line(Vector2.ZERO, elbow, Color(tint.r, tint.g, tint.b, tint.a * 0.42), 3.5, true)
		draw_line(elbow, _end, tint, 5.0, true)
		draw_texture_rect(FIST_ICON, Rect2(_end - fist_size * 0.5, fist_size), false, Color(1, 0.95, 0.87, tint.a))
	elif _trail == Trail.PALMS:
		var lateral := _end.normalized().tangent() * 8.0
		draw_line(lateral, _end + lateral, tint, 5.0, true)
		draw_line(-lateral, _end - lateral, tint, 5.0, true)
		if not _reduced:
			draw_line(Vector2.ZERO, _end, Color(0.98, 0.92, 0.81, tint.a * 0.6), 2.0, true)
	else:
		draw_line(Vector2.ZERO, _end, tint, 3.0, true)
	_draw_spark(_end, progress, tint, 13.0, 2 if _reduced else 4)


func _draw_spark(center: Vector2, progress: float, color: Color, size: float, rays: int) -> void:
	var frame := int(round(progress * (SPARK_FRAMES - 1)))
	color.a *= 1.0 - progress
	_draw_stencil(center, size / SPARK_SIZE, frame, SPARK_ROWS[rays], color)


func _draw_stencil(center: Vector2, factor: float, column: int, row: int, tint: Color) -> void:
	var size := Vector2.ONE * (TILE * factor)
	var destination := Rect2(center - size * 0.5, size)
	var source := Rect2(column * TILE, row * TILE, TILE, TILE)
	draw_texture_rect_region(STENCILS, destination, source, tint)
