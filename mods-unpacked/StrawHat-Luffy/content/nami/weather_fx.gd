extends Node2D

enum Kind { FORECAST, BOLT, WIND, COIN }

const STORM = Color("9f7cff")
const PLASMA = Color("dbbfff")
const WIND = Color("66e7c8")
const GOLD = Color("ffd482")
const FONT = preload("res://resources/fonts/actual/base/font_26.tres")

var _kind: int
var _radius: float
var _lifetime: float
var _elapsed := 0.0
var _reduced: bool


func setup(kind: int, radius: float, lifetime: float, reduced: bool) -> void:
	_kind = kind
	_radius = radius
	_lifetime = lifetime
	_reduced = reduced


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _lifetime:
		hide()
		queue_free()
	else:
		update()


func _draw() -> void:
	var progress: float = clamp(_elapsed / _lifetime, 0.0, 1.0)
	match _kind:
		Kind.FORECAST:
			_draw_forecast(progress)
		Kind.BOLT:
			_draw_bolt(progress)
		Kind.WIND:
			_draw_wind(progress)
		Kind.COIN:
			_draw_coin(progress)


func _draw_forecast(progress: float) -> void:
	draw_circle(Vector2.ZERO, _radius, Color(0.20, 0.12, 0.35, 0.35))
	draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 64, _alpha(STORM, 0.72), 2.5, true)
	draw_arc(Vector2.ZERO, _radius, -PI / 2.0, -PI / 2.0 + TAU * max(0.005, progress), 40,
		_alpha(PLASMA, 0.96), 4.0, true)
	var inset: float = lerp(21.0, 8.0, progress)
	_draw_tick(0.0, _radius - inset, STORM)
	_draw_tick(PI / 2.0, _radius - inset, STORM)
	_draw_tick(PI, _radius - inset, STORM)
	_draw_tick(PI * 1.5, _radius - inset, STORM)
	if not _reduced:
		var inner: float = lerp(_radius * 0.92, 24.0, progress)
		draw_arc(Vector2.ZERO, inner, 0.0, TAU, 38, _alpha(PLASMA, 0.40), 2.0, true)
		draw_line(Vector2(-9, 0), Vector2(9, 0), _alpha(PLASMA, 0.8), 2.0, true)
		draw_line(Vector2(0, -9), Vector2(0, 9), _alpha(PLASMA, 0.8), 2.0, true)


func _draw_bolt(progress: float) -> void:
	var decay := 1.0 - progress
	draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 64, _alpha(STORM, decay * 0.92), 4.0, true)
	var tip := PoolVector2Array([Vector2(-32, -210), Vector2(21, -153), Vector2(-9, -121),
		Vector2(28, -79), Vector2(13, -42), Vector2.ZERO])
	var brightness: float = clamp(1.0 - progress * 2.0, 0.0, 1.0)
	var core := Color("f4e7ff")
	if not _reduced:
		draw_polyline(tip, _alpha(STORM, 0.60 * brightness), 22.0, true)
		var branch := PoolVector2Array([Vector2(-9, -121), Vector2(-53, -96), Vector2(-68, -64)])
		draw_polyline(branch, _alpha(PLASMA, 0.78 * brightness), 4.0, true)
		for i in range(8):
			var direction := Vector2.RIGHT.rotated(TAU * i / 8.0 + 0.17)
			var outer: Vector2 = direction * _radius * (0.20 + 0.8 * progress)
			draw_line(outer * 0.72, outer, _alpha(PLASMA, decay * 0.9), 3.5, true)
	draw_polyline(tip, _alpha(core, brightness), 6.0 if not _reduced else 4.0, true)
	var wave: float = lerp(18.0, _radius, min(1.0, progress * 1.35))
	draw_arc(Vector2.ZERO, wave, 0.0, TAU, 40, _alpha(core, decay * 0.9), 3.5, true)


func _draw_wind(progress: float) -> void:
	draw_circle(Vector2.ZERO, _radius, Color(0.075, 0.36, 0.31, 0.20))
	draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 72, _alpha(WIND, 0.88), 3.0, true)
	var arc_length: float = TAU * max(0.005, 1.0 - progress)
	draw_arc(Vector2.ZERO, _radius - 7.0, -PI / 2.0, -PI / 2.0 + arc_length, 64, GOLD, 3.0, true)
	for i in range(4):
		_draw_tick(PI * i / 2.0, _radius - 16.0, GOLD)
	if _reduced:
		return
	var start := _elapsed * 2.0
	for i in range(3):
		var angle: float = start + TAU * i / 3.0
		draw_arc(Vector2.ZERO, _radius * 0.76, angle, angle + 0.95, 20, _alpha(WIND, 0.53), 2.5, true)
		draw_arc(Vector2.ZERO, _radius * 0.54, -angle, -angle + 0.64, 18, _alpha(GOLD, 0.36), 2.0, true)


func _draw_coin(progress: float) -> void:
	var point := Vector2(22.0, -44.0 - progress * 33.0)
	var opacity := 1.0 - progress
	draw_string(FONT, point + Vector2(1, 2), "+1", Color(0.07, 0.05, 0.03, opacity))
	draw_string(FONT, point, "+1", _alpha(GOLD, opacity))
	if not _reduced:
		draw_circle(point + Vector2(-10, -7), 5.0 * opacity, _alpha(GOLD, opacity))


func _draw_tick(angle: float, distance: float, tint: Color) -> void:
	var axis := Vector2.RIGHT.rotated(angle)
	var side := axis.tangent()
	var tip := axis * (distance - 8.0)
	draw_line(axis * distance - side * 7.0, tip, tint, 2.8, true)
	draw_line(tip, axis * distance + side * 7.0, tint, 2.8, true)


func _alpha(color: Color, opacity: float) -> Color:
	color.a = opacity
	return color
