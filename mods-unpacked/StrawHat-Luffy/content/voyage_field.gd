extends Node2D

const VOYAGE = preload("res://mods-unpacked/StrawHat-Luffy/content/voyage.gd")
const HUNT = preload("res://mods-unpacked/StrawHat-Luffy/art/voyage_hunt.png")
const CRATE = preload("res://mods-unpacked/StrawHat-Luffy/art/voyage_escort.png")
const FLAG = preload("res://mods-unpacked/StrawHat-Luffy/art/voyage_breakout.png")
const CREST = preload("res://mods-unpacked/StrawHat-Luffy/art/voyage_blockade.png")

const GOLD = Color("ffc16a")
const TEAL = Color("84f6de")
const BLUE = Color("89c7f9")
const RED = Color("ff6d74")
const INK = Color("221e2a")

var run: Node
var _reduced := false


func _ready() -> void:
	_reduced = RunData.strawhat_reduced_fx
	pause_mode = Node.PAUSE_MODE_STOP


func _draw() -> void:
	if not is_instance_valid(run) or not run._entered or not RunData.strawhat_combat_active():
		return
	if RunData.strawhat_voyage.active_on(run._wave):
		match run._job:
			VOYAGE.Job.HUNT:
				_quarry()
			VOYAGE.Job.ESCORT:
				_escort()
			VOYAGE.Job.BREAKOUT:
				_breakout()
			VOYAGE.Job.BLOCKADE:
				_blockade()
	if run._celebrate_until > run._clock:
		var progress: float = 1.0 - min(1.0, (run._celebrate_until - run._clock) / 0.60)
		_ring(to_local(run._celebrate_point), 16.0 + 60.0 * progress, TEAL, (1.0 - progress) * 0.8, 3.0)


func _quarry() -> void:
	if not is_instance_valid(run._target):
		_warning(to_local(run._request_point), GOLD)
		return
	var center := to_local(run._target.global_position)
	_ring(center, 40.0, GOLD, 0.82, 2.5)
	_emblem(HUNT, center + Vector2(0.0, -58.0 + _bob()), 37.0)
	_target_bar(center, GOLD)
	var player := to_local(run._player.global_position)
	if player.distance_to(center) > 240.0:
		var heading := player.direction_to(center)
		var tip := player + heading * 96.0
		var base := tip - heading * 16.0
		var side := heading.tangent() * 8.0
		draw_colored_polygon(PoolVector2Array([tip, base + side, base - side]), _opacity(GOLD, 0.88))


func _escort() -> void:
	var center := to_local(run._cart)
	var finish := to_local(run._destination)
	var active: bool = run._cart_moving
	_dashes(center, finish, BLUE, 0.40, 2.3)
	_ring(finish, 37.0, TEAL, 0.82, 2.8)
	_ring(finish, 27.0, TEAL, 0.34, 1.4)
	var color := TEAL if active else BLUE
	_ring(center, run.ESCORT_LEASH, color, 0.52 if active else 0.39, 2.2)
	draw_circle(center, 23.0, _opacity(INK, 0.50))
	_emblem(CRATE, center + Vector2(0.0, -19.0 + (_bob() if active else 0.0)), 59.0)
	if active and not _reduced:
		var backwards := finish.direction_to(center)
		for offset in [-1, 0, 1]:
			var drift := backwards * (23.0 + sin(run._clock * 10.0 + offset) * 5.0)
			var puff: Vector2 = center + drift + backwards.tangent() * offset * 13.0
			draw_circle(puff, 3.0, _opacity(BLUE, 0.55))


func _breakout() -> void:
	var points: PoolVector2Array = run._flags
	for index in range(run._flag_index, points.size()):
		var point := to_local(points[index])
		var current: bool = index == run._flag_index
		if index + 1 < points.size():
			_dashes(point, to_local(points[index + 1]), TEAL, 0.26, 1.6)
		draw_circle(point, run.FLAG_RADIUS, _opacity(TEAL, 0.12 if current else 0.05))
		_ring(point, run.FLAG_RADIUS, TEAL, 0.92 if current else 0.38, 3.0 if current else 1.5)
		var bob := _bob() if current else 0.0
		_emblem(FLAG, point + Vector2(0.0, -27.0 + bob), 52.0 if current else 39.0, 1.0 if current else 0.52)


func _blockade() -> void:
	if not is_instance_valid(run._target):
		_warning(to_local(run._request_point), RED)
		return
	var center := to_local(run._target.global_position)
	var counter: bool = run._clock < run._counter_until
	_ring(center, 60.0, GOLD if counter else BLUE, 0.90 if counter else 0.65, 3.5 if counter else 2.5)
	_emblem(CREST, center + Vector2(0.0, -84.0 + _bob()), 47.0)
	_target_bar(center + Vector2(0.0, -22.0), GOLD if counter else BLUE)
	if run._aim_until <= 0.0 and run._shot_until <= run._clock:
		return
	var start := to_local(run._aim_from)
	var direction: Vector2 = run._aim_vector
	var normal: Vector2 = direction.normalized().tangent() * run.BARRAGE_HALF_WIDTH
	if run._aim_until > 0.0:
		var charge: float = 1.0 - clamp((run._aim_until - run._clock) / run.BARRAGE_AIM, 0.0, 1.0)
		draw_colored_polygon(PoolVector2Array([start - normal, start + normal,
			start + direction + normal, start + direction - normal]), _opacity(RED, 0.10 + charge * 0.24))
		draw_line(start - normal, start + direction - normal, _opacity(RED, 0.92), 2.4, true)
		draw_line(start + normal, start + direction + normal, _opacity(RED, 0.92), 2.4, true)
		_dashes(start, start + direction, RED, 0.65, 1.5)
	else:
		var fade: float = (run._shot_until - run._clock) / 0.26
		draw_line(start, start + direction, _opacity(RED, fade * 0.42), run.BARRAGE_HALF_WIDTH * 2.0, true)
		draw_line(start, start + direction, _opacity(Color("ffe5bd"), fade), 5.0, true)


func _target_bar(center: Vector2, tint: Color) -> void:
	var ratio: float = clamp(float(run._target.current_stats.health) / run._target_max, 0.0, 1.0)
	var origin := center + Vector2(-28.0, -39.0)
	draw_rect(Rect2(origin, Vector2(56.0, 7.0)), INK)
	draw_rect(Rect2(origin + Vector2.ONE, Vector2(max(0.0, 54.0 * ratio), 5.0)), tint)


func _warning(point: Vector2, tint: Color) -> void:
	if run._clock < 0.8:
		return
	_ring(point, 45.0 + _bob() * 2.0, tint, 0.65, 2.5)


func _dashes(origin: Vector2, destination: Vector2, tint: Color, alpha: float, width: float) -> void:
	var distance := origin.distance_to(destination)
	var axis := origin.direction_to(destination)
	var count := int(ceil(distance / 32.0))
	for part in range(count):
		var start := axis * float(part * 32)
		var end := axis * min(distance, float(part * 32 + 15))
		draw_line(origin + start, origin + end, _opacity(tint, alpha), width, true)


func _ring(center: Vector2, radius: float, tint: Color, alpha: float, width: float) -> void:
	draw_arc(center, radius, 0.0, TAU, 44, _opacity(tint, alpha), width, true)


func _emblem(texture: Texture, center: Vector2, size: float, alpha: float = 1.0) -> void:
	var extent := Vector2.ONE * size
	draw_texture_rect(texture, Rect2(center - extent * 0.5, extent), false, _opacity(Color.white, alpha))


func _bob() -> float:
	return 0.0 if _reduced else sin(run._clock * 5.0) * 3.5


func _opacity(tint: Color, alpha: float) -> Color:
	return Color(tint.r, tint.g, tint.b, alpha)
