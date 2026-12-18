extends Node

const FOOTWORK = preload("res://mods-unpacked/StrawHat-Luffy/content/sanji/footwork.gd")
const FX = preload("res://mods-unpacked/StrawHat-Luffy/content/sanji/kick_fx.gd")
const COMBAT = preload("res://mods-unpacked/StrawHat-Luffy/content/combat_effects.gd")
const LIGHT = preload("res://mods-unpacked/StrawHat-Luffy/audio/light.wav")
const HEAVY = preload("res://mods-unpacked/StrawHat-Luffy/audio/heavy.wav")

const STEP_MIN = 0.20
const STEP_MAX = 64.0
const MOVE_GRACE = 0.18
const ROUTE_GRACE = 0.34
const LEG_ALIGNMENT = 0.78

var equipped := [false, false]
var rush_hits := 0
var rush_window := FOOTWORK.RUSH_WINDOW
var turn_distance := FOOTWORK.TURN_TRAVEL
var turn_window := FOOTWORK.TURN_WINDOW
var leg_travel := 0.0
var corner_travel := 0.0

var _actor: Node2D
var _spawner: Node
var _effects: Node2D
var _clock := 0.0
var _finished := false
var _started := false
var _last_position := Vector2.ZERO
var _last_step := -INF

var _rush_travel := 0.0
var _rush_expires := 0.0
var _rush_busy_until := 0.0
var _leg_direction := Vector2.ZERO
var _corner_direction := Vector2.ZERO
var _turn_expires := 0.0
var _turn_busy_until := 0.0
var _pending := []


func setup(actor: Node2D) -> bool:
	_actor = actor
	for weapon in RunData.get_player_weapons_ref(0):
		var index: int = FOOTWORK.FAMILIES.find(weapon.weapon_id)
		if index >= 0:
			equipped[index] = true
	for item in RunData.get_player_items_ref(0):
		if item.my_id == FOOTWORK.INSOLE_ID:
			rush_window = FOOTWORK.RUSH_WINDOW_WITH_INSOLE
		elif item.my_id == FOOTWORK.BUCKLE_ID:
			turn_distance = FOOTWORK.TURN_TRAVEL_WITH_BUCKLE
			turn_window = FOOTWORK.TURN_WINDOW_WITH_BUCKLE
	return equipped.has(true)


func _ready() -> void:
	pause_mode = Node.PAUSE_MODE_STOP
	_spawner = get_parent().get_node("EntitySpawner")
	_effects = Node2D.new()
	_effects.name = "StrawHatKickEffects"
	_effects.z_index = 3
	get_parent().get_node("Effects").add_child(_effects)


func finish() -> void:
	if _finished:
		return
	_finished = true
	_pending.clear()
	rush_hits = 0
	_turn_expires = 0.0
	_clear_route()
	if is_instance_valid(_effects):
		_effects.hide()
		_effects.queue_free()
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	if not RunData.strawhat_combat_active() or not is_instance_valid(_actor):
		if _started:
			finish()
		return
	_clock += delta
	var position_now: Vector2 = _actor.global_position
	if _started:
		_track_movement(position_now - _last_position)
	_started = true
	_last_position = position_now
	if _clock >= _rush_expires:
		rush_hits = 0
	if not _pending.empty():
		_resolve_pending()


func _track_movement(offset: Vector2) -> void:
	var distance := offset.length()
	if distance > STEP_MAX:
		_rush_travel = 0.0
		_last_step = -INF
		_clear_route()
		return
	var intent: Vector2 = _actor.get_move_input()
	if distance < STEP_MIN or intent.length_squared() < 0.04 or intent.normalized().dot(offset) < distance * 0.55:
		if _clock - _last_step > ROUTE_GRACE:
			_clear_route()
		return
	_last_step = _clock
	if equipped[FOOTWORK.Style.RUSH]:
		_rush_travel = min(FOOTWORK.RUSH_TRAVEL, _rush_travel + distance)
	if equipped[FOOTWORK.Style.TURN]:
		_track_corner(offset / distance, distance)


func _track_corner(direction: Vector2, distance: float) -> void:
	var alignment := _leg_direction.dot(direction)
	if _leg_direction == Vector2.ZERO or (leg_travel < turn_distance and alignment < LEG_ALIGNMENT):
		_leg_direction = direction
		leg_travel = 0.0
		alignment = 1.0
	if alignment >= LEG_ALIGNMENT:
		leg_travel = min(turn_distance, leg_travel + distance)
		_clear_corner()
		return
	if alignment > FOOTWORK.TURN_DOT_LIMIT:
		_clear_corner()
		return
	if _corner_direction.dot(direction) < LEG_ALIGNMENT:
		_corner_direction = direction
		corner_travel = 0.0
	corner_travel += distance
	if corner_travel >= turn_distance:
		_leg_direction = direction
		leg_travel = turn_distance
		_clear_corner()
		if turn_time_left() <= 0.0:
			_turn_expires = _clock + turn_window
			_show(FX.Kind.PIVOT, _actor.global_position, direction, 35.0, 0.28)


func _clear_corner() -> void:
	corner_travel = 0.0
	_corner_direction = Vector2.ZERO


func _clear_route() -> void:
	leg_travel = 0.0
	_leg_direction = Vector2.ZERO
	_clear_corner()


func rush_time_left() -> float:
	return max(0.0, _rush_expires - _clock) if rush_hits > 0 else 0.0


func rush_progress() -> float:
	return (rush_hits + _rush_travel / FOOTWORK.RUSH_TRAVEL) / FOOTWORK.RUSH_HITS


func turn_time_left() -> float:
	return max(0.0, _turn_expires - _clock)


func on_primary(weapon: Node, target: Node2D, raw_damage: int) -> void:
	if _finished or get_tree().paused or not RunData.strawhat_combat_active() or not is_instance_valid(_actor):
		return
	var origin: Vector2 = _actor.global_position
	var direction := origin.direction_to(target.global_position)
	if direction == Vector2.ZERO:
		direction = Vector2.RIGHT.rotated(weapon.global_rotation)
	if weapon.kick_style == FOOTWORK.Style.RUSH and equipped[FOOTWORK.Style.RUSH]:
		_on_rush(weapon, target, raw_damage, direction)
	elif weapon.kick_style == FOOTWORK.Style.TURN and equipped[FOOTWORK.Style.TURN] and turn_time_left() > 0.0 and _clock >= _turn_busy_until:
		_turn_expires = 0.0
		_turn_busy_until = _clock + FOOTWORK.TURN_DELAY
		_clear_route()
		_show(FX.Kind.CIRCLE, origin, direction, FOOTWORK.TURN_RADIUS, FOOTWORK.TURN_DELAY)
		_pending.append({"at": _clock + FOOTWORK.TURN_DELAY, "style": FOOTWORK.Style.TURN,
			"weapon": weapon, "point": origin, "direction": direction, "damage": raw_damage})


func _on_rush(weapon: Node, target: Node2D, raw_damage: int, direction: Vector2) -> void:
	if _clock < _rush_busy_until or _clock - _last_step > MOVE_GRACE or _rush_travel < FOOTWORK.RUSH_TRAVEL:
		return
	_rush_travel = 0.0
	rush_hits = (rush_hits if _clock < _rush_expires else 0) + 1
	_rush_expires = _clock + rush_window
	if rush_hits < FOOTWORK.RUSH_HITS:
		if not RunData.strawhat_reduced_fx:
			_show(FX.Kind.STEP, target.global_position, direction, 14.0, 0.20)
		return

	rush_hits = 0
	_rush_busy_until = _clock + FOOTWORK.RUSH_DELAY.back()
	var impact: Vector2 = target.global_position
	_show(FX.Kind.LOCK, impact, direction, FOOTWORK.RUSH_RADIUS, FOOTWORK.RUSH_DELAY.back())
	for index in range(FOOTWORK.RUSH_DELAY.size()):
		_pending.append({"at": _clock + FOOTWORK.RUSH_DELAY[index], "style": FOOTWORK.Style.RUSH,
			"weapon": weapon, "target": target, "point": impact, "direction": direction,
			"damage": raw_damage, "side": 1.0 if index == 0 else -1.0})


func _resolve_pending() -> void:
	var queued := _pending
	_pending = []
	for strike in queued:
		if _finished or not RunData.strawhat_combat_active():
			return
		if strike.at > _clock:
			_pending.append(strike)
		elif is_instance_valid(strike.weapon):
			if strike.style == FOOTWORK.Style.RUSH:
				_release_rush(strike)
			else:
				_release_turn(strike)


func _release_rush(strike: Dictionary) -> void:
	var target = strike.target
	var center: Vector2 = strike.point
	var reach := FOOTWORK.RUSH_RADIUS * FOOTWORK.RUSH_RADIUS
	if not COMBAT.is_target(target) or center.distance_squared_to(target.global_position) > reach:
		target = null
		var best := reach + 1.0
		for enemy in _spawner.get_all_enemies(false):
			if not COMBAT.is_target(enemy):
				continue
			var d: float = center.distance_squared_to(enemy.global_position)
			if d <= reach and d < best:
				target = enemy
				best = d
	var contact: Vector2 = target.global_position if target != null else center
	_show(FX.Kind.DOUBLE_KICK, contact, strike.direction, 42.0, 0.28, strike.side)
	if target != null:
		RunData.strawhat_play_strike(LIGHT, -13.0)
		COMBAT.damage_secondary(strike.weapon, target, strike.damage * FOOTWORK.RUSH_DAMAGE, true)


func _release_turn(strike: Dictionary) -> void:
	var center: Vector2 = strike.point
	var targets := []
	for enemy in _spawner.get_all_enemies(false):
		if COMBAT.is_target(enemy):
			var distance := center.distance_squared_to(enemy.global_position)
			if distance <= FOOTWORK.TURN_RADIUS * FOOTWORK.TURN_RADIUS:
				targets.append({"enemy": enemy, "distance": distance})
	targets.sort_custom(self, "_closer")
	_show(FX.Kind.ROUNDHOUSE, center, strike.direction, FOOTWORK.TURN_RADIUS, 0.42)
	RunData.strawhat_play_strike(HEAVY, -12.0)
	for index in range(min(FOOTWORK.TURN_TARGETS, targets.size())):
		var enemy = targets[index].enemy
		if not RunData.strawhat_combat_active():
			return
		if not COMBAT.is_target(enemy):
			continue
		COMBAT.damage_secondary(strike.weapon, enemy, strike.damage * FOOTWORK.TURN_DAMAGE, true)
		if COMBAT.is_target(enemy):
			var away := center.direction_to(enemy.global_position)
			var resistant: bool = "/elites/" in enemy.filename or "/bosses/" in enemy.filename
			enemy.knockback_vector += away * (FOOTWORK.TURN_ELITE_PUSH if resistant else FOOTWORK.TURN_PUSH)


func _closer(first: Dictionary, second: Dictionary) -> bool:
	return first.distance < second.distance


func _show(kind: int, position: Vector2, direction: Vector2, radius: float, seconds: float, side: float = 1.0) -> void:
	var effect := FX.new()
	effect.setup(kind, direction, radius, seconds, side, RunData.strawhat_reduced_fx)
	_effects.add_child(effect)
	effect.global_position = position
