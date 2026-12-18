extends Node2D

enum Kind { ARMAMENT, OBSERVATION, CONQUEROR, ZORO_AIM, ZORO_CUT, NAMI_AIM, NAMI_BOLT, SUPPLY }
const ZORO_BADGE = preload("res://mods-unpacked/StrawHat-Luffy/art/training_zoro.png")
const NAMI_BADGE = preload("res://mods-unpacked/StrawHat-Luffy/art/training_nami.png")
const SUPPLY_BADGE = preload("res://mods-unpacked/StrawHat-Luffy/art/training_chopper.png")
const VIOLET = Color("cc90f8")
const MINT = Color("8fffe0")
const AMBER = Color("ffcf68")
const ROSE = Color("ffa8be")

var _kind: int
var _duration: float
var _vector: Vector2
var _radius: float
var _side: float
var _elapsed := 0.0
var _reduced: bool


func setup(kind: int, duration: float, vector: Vector2, radius: float, side: float) -> void:
	_kind = kind
	_duration = duration
	_vector = vector
	_radius = radius
	_side = side
	_reduced = RunData.strawhat_reduced_fx


func _ready() -> void:
	pause_mode = Node.PAUSE_MODE_STOP


func finish() -> void:
	hide()
	queue_free()


func _process(delta: float) -> void:
	if not RunData.strawhat_combat_active():
		finish()
		return
	_elapsed += delta
	if _elapsed >= _duration:
		finish()
		return
	update()


func _draw() -> void:
	var t: float = clamp(_elapsed / _duration, 0.0, 1.0)
	var fade := 1.0 - t
	match _kind:
		Kind.ARMAMENT, Kind.OBSERVATION, Kind.CONQUEROR:
			var tint := MINT if _kind == Kind.OBSERVATION else VIOLET
			var edge: float = lerp(_radius * 0.42, _radius, ease(t, 0.66))
			_ring(Vector2.ZERO, edge, tint, fade * 0.90, 3.0)
			if not _reduced:
				_ring(Vector2.ZERO, max(4.0, edge - 12.0), tint, fade * 0.43, 1.5)
				for spoke in range(9):
					var direction := Vector2.RIGHT.rotated(TAU * spoke / 9.0 + t * 0.15)
					draw_line(direction * (edge - 4.0), direction * (edge + 9.0), _alpha(tint, fade * 0.72), 1.5, true)
		Kind.ZORO_AIM:
			var normal := _vector.normalized().tangent() * _radius
			draw_colored_polygon(PoolVector2Array([-normal, normal, _vector + normal, _vector - normal]), _alpha(MINT, 0.12))
			draw_line(-normal, _vector - normal, _alpha(MINT, 0.56), 1.6, true)
			draw_line(normal, _vector + normal, _alpha(MINT, 0.56), 1.6, true)
			if not _reduced:
				_badge(ZORO_BADGE, normal * _side * (2.9 - t * 1.9), 36.0, _alpha(MINT, 0.5 + t * 0.45))
		Kind.ZORO_CUT:
			var direction := _vector.normalized()
			var lead := _vector * ease(t, 0.45)
			var tail := direction * max(0.0, lead.length() - 134.0)
			draw_line(tail, lead, _alpha(MINT, fade * 0.39), _radius * 1.7, true)
			draw_line(tail, lead, _alpha(Color("e5fff7"), fade), 4.0, true)
			if not _reduced:
				var normal := direction.tangent() * 12.0
				draw_line(tail - normal, lead - normal * 0.5, _alpha(MINT, fade * 0.85), 2.2, true)
				draw_line(tail + normal, lead + normal * 0.5, _alpha(MINT, fade * 0.75), 2.2, true)
				_badge(ZORO_BADGE, lead, 38.0, _alpha(MINT, fade * 0.94))
		Kind.NAMI_AIM:
			draw_circle(Vector2.ZERO, _radius, _alpha(AMBER, 0.11))
			_ring(Vector2.ZERO, _radius, AMBER, 0.60 + t * 0.26, 2.5)
			_ring(Vector2.ZERO, lerp(_radius, 10.0, t), AMBER, 0.76, 2.0)
			draw_line(Vector2(-9, 0), Vector2(9, 0), AMBER, 2.0, true)
			draw_line(Vector2(0, -9), Vector2(0, 9), AMBER, 2.0, true)
			if not _reduced:
				_badge(NAMI_BADGE, Vector2(-_radius * 0.62, -_radius + sin(t * PI) * 10.0), 35.0, _alpha(AMBER, 0.82))
		Kind.NAMI_BOLT:
			var bolt := PoolVector2Array([Vector2(-20, -150), Vector2(11, -107), Vector2(-16, -58), Vector2(11, -42), Vector2.ZERO])
			draw_polyline(bolt, _alpha(AMBER, fade * 0.68), 12.0 if not _reduced else 7.0, true)
			draw_polyline(bolt, _alpha(Color("fff4c6"), fade), 3.4, true)
			_ring(Vector2.ZERO, _radius * ease(t, 0.65), AMBER, fade, 3.0)
			if not _reduced:
				_ring(Vector2.ZERO, _radius * ease(t, 0.85) * 0.65, Color("fff2c4"), fade * 0.64, 2.0)
		Kind.SUPPLY:
			var lift: float = max(0.0, 1.0 - _elapsed / 0.30)
			_ring(Vector2.ZERO, _radius, ROSE, 0.50 + 0.25 * sin(_elapsed * 5.5), 2.0)
			draw_circle(Vector2.ZERO, 9.0, _alpha(ROSE, 0.27 + lift * 0.20))
			_badge(SUPPLY_BADGE, Vector2(0.0, -62.0 * lift * lift - 6.0), 44.0, Color.white)
			if not _reduced and lift > 0.0:
				draw_line(Vector2(0.0, -65.0 * lift), Vector2.ZERO, _alpha(ROSE, lift * 0.50), 1.6, true)


func _ring(center: Vector2, radius: float, tint: Color, opacity: float, width: float) -> void:
	draw_arc(center, max(0.25, radius), 0.0, TAU, 48, _alpha(tint, opacity), width, true)


func _badge(texture: Texture, center: Vector2, size: float, tint: Color) -> void:
	var extent := Vector2.ONE * size
	draw_texture_rect(texture, Rect2(center - extent * 0.5, extent), false, tint)


func _alpha(tint: Color, opacity: float) -> Color:
	return Color(tint.r, tint.g, tint.b, opacity)
