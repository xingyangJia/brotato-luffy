extends Node

const STYLE = preload("res://mods-unpacked/StrawHat-Luffy/content/zoro/sword_style.gd")
const FX = preload("res://mods-unpacked/StrawHat-Luffy/content/zoro/sword_fx.gd")
const COMBAT = preload("res://mods-unpacked/StrawHat-Luffy/content/combat_effects.gd")
const LIGHT = preload("res://mods-unpacked/StrawHat-Luffy/audio/light.wav")
const HEAVY = preload("res://mods-unpacked/StrawHat-Luffy/audio/heavy.wav")

const STEP_SPEED_CAP = 20.0
const TELEPORT_DISTANCE = 64.0

var player: Node2D
var styles := [false, false]

var _spawner: Node
var _effects: Node2D
var _finished := false
var _started := false
var _last_position := Vector2.ZERO
var _clock := 0.0
var _travelled := 0.0
var _steady := 0.0
var _grace := 0.0
var _speed_until := 0.0
var _last_glint := -1.0
var _distance_limit: float = STYLE.SWIFT_DISTANCE
var _hold_limit: float = STYLE.HOLD_SECONDS
var _pending := []


func setup(actor: Node2D) -> bool:
	player = actor
	for item in RunData.get_player_items_ref(0):
		if item.my_id == STYLE.WRAPS_ID:
			_distance_limit = STYLE.SWIFT_DISTANCE_WITH_WRAPS
		elif item.my_id == STYLE.STONE_ID:
			_hold_limit = STYLE.HOLD_WITH_STONE
	for weapon in RunData.get_player_weapons_ref(0):
		if weapon.weapon_id == STYLE.SWIFT_ID:
			styles[STYLE.Style.SWIFT] = true
		elif weapon.weapon_id == STYLE.HEAVY_ID:
			styles[STYLE.Style.HEAVY] = true
	return styles.has(true)


func _ready() -> void:
	pause_mode = Node.PAUSE_MODE_STOP
	_spawner = get_parent().get_node("EntitySpawner")
	_effects = Node2D.new()
	_effects.name = "StrawHatSwordEffects"
	_effects.z_index = 3
	get_parent().get_node("Effects").add_child(_effects)


func finish() -> void:
	if _finished:
		return
	_finished = true
	_pending.clear()
	_travelled = 0.0
	_steady = 0.0
	_grace = 0.0
	RunData.strawhat_sword_step = false
	if is_instance_valid(_effects):
		_effects.hide()
		_effects.queue_free()
	set_physics_process(false)


func _exit_tree() -> void:
	if not _finished:
		RunData.strawhat_sword_step = false


func _physics_process(delta: float) -> void:
	if not RunData.strawhat_combat_active() or not is_instance_valid(player):
		if _started:
			finish()
		return
	var position_now: Vector2 = player.global_position
	if not _started:
		_started = true
		_last_position = position_now
	_clock += delta
	var moved := position_now.distance_to(_last_position)
	_last_position = position_now
	_update_charge(moved, delta)
	RunData.strawhat_sword_step = _clock < _speed_until
	if not _pending.empty():
		_resolve_attacks()


func _update_charge(moved: float, delta: float) -> void:
	if styles[STYLE.Style.SWIFT] and moved <= TELEPORT_DISTANCE and _travelled < _distance_limit:
		_travelled = min(_distance_limit, _travelled + moved)
		if _travelled >= _distance_limit:
			_show(FX.Kind.READY, player.global_position, Vector2.RIGHT, 36.0, 0.0, STYLE.Style.SWIFT)
	if not styles[STYLE.Style.HEAVY]:
		return
	if moved <= STEP_SPEED_CAP * delta:
		if _steady < _hold_limit:
			_steady = min(_hold_limit, _steady + delta)
			if _steady >= _hold_limit:
				_show(FX.Kind.READY, player.global_position, Vector2.RIGHT, 43.0, 0.0, STYLE.Style.HEAVY)
		if _steady >= _hold_limit:
			_grace = STYLE.HOLD_GRACE
	elif is_charged(STYLE.Style.HEAVY) and moved <= TELEPORT_DISTANCE:
		_grace = max(0.0, _grace - delta)
		if _grace == 0.0:
			_steady = 0.0
	else:
		_steady = 0.0
		_grace = 0.0


func is_charged(style: int) -> bool:
	return _travelled >= _distance_limit if style == STYLE.Style.SWIFT else _steady >= _hold_limit


func charge_ratio(style: int) -> float:
	return _travelled / _distance_limit if style == STYLE.Style.SWIFT else _steady / _hold_limit


func on_primary(weapon: Node, target: Node2D, damage: int) -> void:
	if _finished or not RunData.strawhat_combat_active() or weapon.player_index != 0:
		return
	var style: int = weapon.sword_style
	var origin: Vector2 = player.global_position
	var direction := origin.direction_to(target.global_position)
	if direction == Vector2.ZERO:
		direction = Vector2.RIGHT.rotated(weapon.global_rotation)
	if not is_charged(style):
		if not RunData.strawhat_reduced_fx and _clock - _last_glint >= 0.07:
			_last_glint = _clock
			_show(FX.Kind.GLINT, target.global_position, direction, 25.0, 0.0, style)
		return

	var distance := origin.distance_to(target.global_position)
	var kind: int
	var extent: float
	var edge: float
	var delay: float
	if style == STYLE.Style.SWIFT:
		_travelled = 0.0
		_speed_until = _clock + STYLE.SWIFT_SPEED_TIME
		RunData.strawhat_sword_step = true
		kind = FX.Kind.SWIFT
		extent = max(160.0, distance + STYLE.LANE_EXTENSION)
		edge = STYLE.LANE_HALF_WIDTH
		delay = FX.SWIFT_WINDUP
	else:
		_steady = 0.0
		_grace = 0.0
		kind = FX.Kind.HEAVY
		extent = max(STYLE.FAN_MIN_RANGE, distance + 22.0)
		edge = STYLE.FAN_HALF_ANGLE
		delay = FX.HEAVY_WINDUP

	_show(kind, origin, direction, extent, edge, style)
	_pending.append({"at": _clock + delay, "style": style, "weapon": weapon, "target": target,
		"origin": origin, "direction": direction, "extent": extent, "edge": edge, "damage": damage})


func _resolve_attacks() -> void:
	var cases := _pending
	_pending = []
	for strike in cases:
		if _finished or not RunData.strawhat_combat_active():
			return
		if strike.at > _clock:
			_pending.append(strike)
		elif is_instance_valid(strike.weapon):
			_release(strike)


func _release(strike: Dictionary) -> void:
	var swift: bool = strike.style == STYLE.Style.SWIFT
	var targets := []
	for enemy in _spawner.get_all_enemies(false):
		if COMBAT.is_target(enemy) and _inside(strike, enemy.global_position):
			var priority: float = -1.0 if enemy == strike.target else strike.origin.distance_squared_to(enemy.global_position)
			targets.append({"enemy": enemy, "priority": priority})
	targets.sort_custom(self, "_nearest_first")
	var limit := 3 if swift else 5
	var multiplier := 0.62 if swift else 0.78
	RunData.strawhat_play_strike(LIGHT if swift else HEAVY, -14.0 if swift else -12.0)
	for i in range(min(limit, targets.size())):
		var victim = targets[i].enemy
		if COMBAT.is_target(victim) and RunData.strawhat_combat_active():
			COMBAT.damage_secondary(strike.weapon, victim, strike.damage * multiplier, true)


func _inside(strike: Dictionary, position: Vector2) -> bool:
	var offset: Vector2 = position - strike.origin
	if strike.style == STYLE.Style.SWIFT:
		var projection: float = offset.dot(strike.direction)
		return projection >= 0.0 and projection <= strike.extent and abs(offset.cross(strike.direction)) <= strike.edge
	return offset.length_squared() <= strike.extent * strike.extent and (
		offset == Vector2.ZERO or offset.normalized().dot(strike.direction) >= cos(strike.edge))


func _nearest_first(a: Dictionary, b: Dictionary) -> bool:
	return a.priority < b.priority


func _show(kind: int, point: Vector2, direction: Vector2, extent: float, edge: float, style: int) -> void:
	var effect := FX.new()
	effect.setup(kind, direction, extent, edge, style)
	_effects.add_child(effect)
	effect.global_position = point
