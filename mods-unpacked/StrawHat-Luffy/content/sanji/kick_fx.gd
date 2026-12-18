extends Node2D

enum Kind { STEP, LOCK, DOUBLE_KICK, PIVOT, CIRCLE, ROUNDHOUSE }

const AMBER = Color("ff9a4d")
const CREAM = Color("ffe1a7")
const VIOLET = Color("a97dff")
const ICE = Color("e5d4ff")
const RUSH_BOOT = preload("res://mods-unpacked/StrawHat-Luffy/art/sanji_rush_sprite.png")
const TURN_BOOT = preload("res://mods-unpacked/StrawHat-Luffy/art/sanji_turn_sprite.png")

var _kind: int
var _direction: Vector2
var _radius: float
var _duration: float
var _side: float
var _reduced: bool
var _time := 0.0


func setup(kind: int, direction: Vector2, radius: float, seconds: float, side: float, reduced: bool) -> void:
	_kind = kind
	_direction = direction
	_radius = radius
	_duration = seconds
	_side = side
	_reduced = reduced


func _physics_process(delta: float) -> void:
	_time += delta
	if _time >= _duration:
		hide()
		queue_free()
	else:
		update()


func _draw() -> void:
	var progress: float = clamp(_time / _duration, 0.0, 1.0)
	match _kind:
		Kind.STEP:
			_steps(progress)
		Kind.LOCK:
			_lock(progress)
		Kind.DOUBLE_KICK:
			_double_kick(progress)
		Kind.PIVOT:
			_pivot(progress)
		Kind.CIRCLE:
			_circle(progress)
		Kind.ROUNDHOUSE:
			_roundhouse(progress)


func _steps(progress: float) -> void:
	var side := _direction.tangent()
	for i in [-1.0, 1.0]:
		var point: Vector2 = side * i * 7.0
		draw_line(point - _direction * (18.0 + progress * 15.0), point,
			_tint(AMBER, (1.0 - progress) * 0.82), 3.0, true)


func _lock(progress: float) -> void:
	draw_circle(Vector2.ZERO, _radius, Color(0.52, 0.18, 0.05, 0.22))
	draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 48, _tint(AMBER, 0.67), 2.8, true)
	for side in [-1.0, 1.0]:
		var angle: float = _direction.angle() + side * PI / 2.0
		draw_arc(Vector2.ZERO, _radius - 5.0, angle - 0.42, angle + 0.42, 12, CREAM, 3.0, true)
	if not _reduced:
		draw_arc(Vector2.ZERO, lerp(_radius * 0.88, 30.0, progress), 0.0, TAU, 40, _tint(AMBER, 0.55), 2.0, true)


func _double_kick(progress: float) -> void:
	var fade := 1.0 - progress
	var axis := _direction.rotated(0.49 * _side)
	var end := axis * (8.0 + 43.0 * progress)
	var start := end - axis * (73.0 - 16.0 * progress)
	draw_line(start, end, _tint(AMBER, fade * 0.85), 10.0 if not _reduced else 4.0, true)
	draw_line(start.linear_interpolate(end, 0.25), end, _tint(CREAM, fade), 4.0, true)
	draw_arc(Vector2.ZERO, 10.0 + 36.0 * progress, 0.0, TAU, 32, _tint(CREAM, fade * 0.9), 2.8, true)
	if not _reduced:
		_boot(RUSH_BOOT, end - axis * 22.0, axis.angle(), fade * 0.95)
		_boot(RUSH_BOOT, end - axis * 49.0, axis.angle(), fade * 0.25)
		_sparks(axis.angle(), 6, 10.0 + 42.0 * progress, AMBER, fade)


func _pivot(progress: float) -> void:
	var fade := 1.0 - progress
	var cross := _direction.tangent()
	var tip := _direction * (21.0 + progress * 14.0)
	draw_line(cross * 13.0 - _direction * 11.0, tip, _tint(VIOLET, fade), 4.0, true)
	draw_line(tip, -cross * 13.0 - _direction * 11.0, _tint(ICE, fade), 3.0, true)


func _circle(progress: float) -> void:
	draw_circle(Vector2.ZERO, _radius, Color(0.22, 0.11, 0.46, 0.32))
	draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 64, _tint(VIOLET, 0.86), 3.5, true)
	var start: float = _direction.angle()
	draw_arc(Vector2.ZERO, _radius - 7.0, start, start + max(0.01, progress * TAU), 48, ICE, 4.0, true)
	if not _reduced:
		draw_arc(Vector2.ZERO, lerp(_radius * 0.62, _radius - 14.0, progress), 0.0, TAU, 48, _tint(VIOLET, 0.58), 3.0, true)


func _roundhouse(progress: float) -> void:
	var fade := 1.0 - progress
	var head := _direction.angle() + progress * TAU * 1.3
	draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 64, _tint(ICE, fade * 0.9), 3.6, true)
	draw_arc(Vector2.ZERO, _radius * (0.72 + 0.28 * progress), head - PI * 1.45, head, 56,
		_tint(VIOLET, fade * 0.88), 12.0 if not _reduced else 5.0, true)
	if not _reduced:
		draw_arc(Vector2.ZERO, _radius * 0.62, head - PI, head, 36, _tint(ICE, fade * 0.67), 5.0, true)
		var heel := Vector2.RIGHT.rotated(head) * (_radius * 0.78)
		_boot(TURN_BOOT, heel, head + PI / 2.0, fade)
		_sparks(head, 8, _radius * (0.75 + 0.22 * progress), ICE, fade)


func _boot(texture: Texture, position: Vector2, angle: float, alpha: float) -> void:
	draw_set_transform(position, angle, Vector2.ONE)
	draw_texture(texture, -texture.get_size() / 2.0, Color(1.0, 1.0, 1.0, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _sparks(angle: float, count: int, distance: float, color: Color, fade: float) -> void:
	for i in range(count):
		var outgoing := Vector2.RIGHT.rotated(angle + TAU * i / count)
		draw_line(outgoing * distance * 0.78, outgoing * distance, _tint(color, fade), 2.8, true)


func _tint(color: Color, alpha: float) -> Color:
	color.a = alpha
	return color
