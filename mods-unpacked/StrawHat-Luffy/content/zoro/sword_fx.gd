extends Node2D

enum Kind { GLINT, READY, SWIFT, HEAVY }

const STYLE = preload("res://mods-unpacked/StrawHat-Luffy/content/zoro/sword_style.gd")
const JADE = Color("71f2c2")
const AMBER = Color("ffd283")
const LIGHT = Color("f6fff1")
const SWIFT_WINDUP = 0.10
const HEAVY_WINDUP = 0.16
const RELEASE_TIME = 0.30

var _kind: int
var _axis: Vector2
var _reach: float
var _edge: float
var _color: Color
var _reduced := false
var _elapsed := 0.0
var _duration := 0.0


func setup(kind: int, direction: Vector2, reach: float, edge: float, style: int) -> void:
	_kind = kind
	_axis = direction
	_reach = reach
	_edge = edge
	_color = JADE if style == STYLE.Style.SWIFT else AMBER
	_reduced = RunData.strawhat_reduced_fx
	match _kind:
		Kind.SWIFT:
			_duration = SWIFT_WINDUP + RELEASE_TIME
		Kind.HEAVY:
			_duration = HEAVY_WINDUP + RELEASE_TIME
		Kind.READY:
			_duration = 0.33
		_:
			_duration = 0.16


func _ready() -> void:
	pause_mode = Node.PAUSE_MODE_STOP


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _duration or not RunData.strawhat_combat_active():
		hide()
		queue_free()
		return
	update()


func _draw() -> void:
	var t: float = clamp(_elapsed / _duration, 0.0, 1.0)
	match _kind:
		Kind.GLINT:
			_glint(Vector2.ZERO, _axis.angle(), 1.0 - t, _reach * (0.38 + t * 0.53))
		Kind.READY:
			var radius: float = lerp(_reach * 0.52, _reach, ease(t, 0.65))
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 30, _alpha(_color, (1.0 - t) * 0.75), 2.5, true)
			if not _reduced:
				for i in range(4):
					var angle := i * TAU / 4.0 + t
					_glint(Vector2.RIGHT.rotated(angle) * radius, angle, (1.0 - t) * 0.65, 10.0)
		Kind.SWIFT:
			_swift()
		Kind.HEAVY:
			_heavy()


func _swift() -> void:
	var side := _axis.tangent() * _edge
	var end := _axis * _reach
	var before: bool = _elapsed < SWIFT_WINDUP
	var progress: float = clamp((_elapsed - SWIFT_WINDUP) / RELEASE_TIME, 0.0, 1.0)
	var fade := 1.0 - progress
	draw_colored_polygon(PoolVector2Array([-side, side, end + side, end - side]), _alpha(JADE, (0.13 if before else 0.10) * fade))
	draw_line(-side, end - side, _alpha(JADE, 0.62 * fade), 2.1, true)
	draw_line(side, end + side, _alpha(JADE, 0.62 * fade), 2.1, true)
	if before:
		return
	var lead := end * ease(progress, 0.40)
	var trail := _axis * max(0.0, lead.length() - 127.0)
	draw_line(trail, lead, _alpha(JADE, fade * 0.65), _edge * 1.14, true)
	draw_line(trail, lead, _alpha(LIGHT, fade), 4.0, true)
	if not _reduced:
		for i in [-1, 1]:
			var offset: Vector2 = side * (i * 0.49)
			draw_line(trail + offset, lead + offset * 0.18, _alpha(JADE, fade * 0.82), 2.4, true)
		_glint(lead, _axis.angle(), fade, 16.0)


func _heavy() -> void:
	var before: bool = _elapsed < HEAVY_WINDUP
	var progress: float = clamp((_elapsed - HEAVY_WINDUP) / RELEASE_TIME, 0.0, 1.0)
	var fade := 1.0 - progress
	var start := _axis.angle() - _edge
	var end := _axis.angle() + _edge
	var outline := PoolVector2Array([Vector2.ZERO])
	for i in range(19):
		outline.append(Vector2.RIGHT.rotated(lerp(start, end, i / 18.0)) * _reach)
	draw_colored_polygon(outline, _alpha(AMBER, (0.14 if before else 0.19) * fade))
	draw_line(Vector2.ZERO, outline[1], _alpha(AMBER, 0.64 * fade), 2.1, true)
	draw_line(Vector2.ZERO, outline[outline.size() - 1], _alpha(AMBER, 0.64 * fade), 2.1, true)
	draw_arc(Vector2.ZERO, _reach, start, end, 30, _alpha(AMBER, 0.75 * fade), 3.0, true)
	if before:
		return
	var lead: float = lerp(start, end, ease(progress, 0.45))
	var trail: float = max(start, lead - 0.77)
	draw_arc(Vector2.ZERO, _reach * 0.89, trail, lead, 23, _alpha(AMBER, fade * 0.66), 22.0, true)
	draw_arc(Vector2.ZERO, _reach * 0.90, trail, lead, 24, _alpha(LIGHT, fade), 4.0, true)
	if not _reduced:
		draw_arc(Vector2.ZERO, _reach * 0.71, trail - 0.08, lead - 0.12, 17, _alpha(AMBER, fade * 0.78), 3.8, true)
		_glint(Vector2.RIGHT.rotated(lead) * _reach * 0.9, lead, fade, 23.0)


func _glint(center: Vector2, angle: float, alpha: float, radius: float) -> void:
	var across := Vector2.RIGHT.rotated(angle + PI * 0.25) * radius
	var vertical := across.tangent() * 0.49
	draw_line(center - across, center + across, _alpha(_color, alpha), 3.0, true)
	draw_line(center - vertical, center + vertical, _alpha(LIGHT, alpha), 2.0, true)


func _alpha(tint: Color, opacity: float) -> Color:
	return Color(tint.r, tint.g, tint.b, opacity)
