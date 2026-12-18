extends Node

const WEATHER = preload("res://mods-unpacked/StrawHat-Luffy/content/nami/weather.gd")
const FX = preload("res://mods-unpacked/StrawHat-Luffy/content/nami/weather_fx.gd")
const COMBAT = preload("res://mods-unpacked/StrawHat-Luffy/content/combat_effects.gd")
const THUNDER = preload("res://mods-unpacked/StrawHat-Luffy/audio/heavy.wav")
const CHIME = preload("res://mods-unpacked/StrawHat-Luffy/audio/light.wav")

var has_storm := false
var has_wind := false
var pickups := 0
var wind_paid := 0
var wind_total := 0
var wind_wave_limit := WEATHER.WIND_WAVE_LIMIT

var _player: Node2D
var _spawner: Node
var _effects: Node2D
var _field: Node2D
var _finished := false
var _started := false
var _clock := 0.0

var _storm_radius := WEATHER.STORM_RADIUS
var _storm_cooldown := WEATHER.STORM_COOLDOWN
var _storm_ready_at := 0.0
var _storm := {}

var _wind_duration := WEATHER.WIND_DURATION
var _wind_until := 0.0
var _wind_center := Vector2.ZERO


func setup(actor: Node2D) -> bool:
	_player = actor
	for weapon in RunData.get_player_weapons_ref(0):
		if weapon.weapon_id == WEATHER.STORM_ID:
			has_storm = true
		elif weapon.weapon_id == WEATHER.WIND_ID:
			has_wind = true
	for item in RunData.get_player_items_ref(0):
		if item.my_id == WEATHER.CONDENSER_ID:
			_storm_radius = WEATHER.STORM_RADIUS_WITH_CONDENSER
			_storm_cooldown = WEATHER.STORM_COOLDOWN_WITH_CONDENSER
		elif item.my_id == WEATHER.LEDGER_ID:
			_wind_duration = WEATHER.WIND_DURATION_WITH_LEDGER
			wind_wave_limit = WEATHER.WIND_WAVE_LIMIT_WITH_LEDGER
	return has_storm or has_wind


func _ready() -> void:
	pause_mode = Node.PAUSE_MODE_STOP
	_spawner = get_parent().get_node("EntitySpawner")
	_effects = Node2D.new()
	_effects.name = "StrawHatWeatherEffects"
	_effects.z_index = 3
	get_parent().get_node("Effects").add_child(_effects)


func finish() -> void:
	if _finished:
		return
	_finished = true
	_storm.clear()
	_stop_wind()
	pickups = 0
	if is_instance_valid(_effects):
		_effects.hide()
		_effects.queue_free()
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	if not RunData.strawhat_combat_active() or not is_instance_valid(_player):
		if _started:
			finish()
		return
	_started = true
	_clock += delta
	if _wind_until > 0.0 and _clock >= _wind_until:
		_stop_wind()
	if not _storm.empty() and _clock >= _storm.at:
		var strike := _storm
		_storm = {}
		_release_storm(strike)


func on_storm_hit(weapon: Node, point: Vector2, raw_damage: int) -> void:
	if not has_storm or not _can_trigger() or weapon.player_index != 0 or _clock < _storm_ready_at:
		return
	if RunData.wave_timer.time_left <= WEATHER.STORM_DELAY:
		return
	_storm_ready_at = _clock + _storm_cooldown
	_storm = {"weapon": weapon, "point": point, "at": _clock + WEATHER.STORM_DELAY, "damage": raw_damage}
	_show(FX.Kind.FORECAST, point, _storm_radius, WEATHER.STORM_DELAY)


func on_wind_hit() -> void:
	if not has_wind or not _can_trigger() or pickups < WEATHER.WIND_PICKUPS or wind_total >= wind_wave_limit:
		return
	pickups = 0
	_wind_until = _clock + _wind_duration
	_wind_center = _player.global_position
	_field = _show(FX.Kind.WIND, _wind_center, WEATHER.WIND_RADIUS, _wind_duration)
	RunData.strawhat_play_strike(CHIME, -16.0)


func record_pickup(amount: int) -> void:
	if amount <= 0 or not has_wind or not _can_trigger() or wind_total >= wind_wave_limit:
		return
	if wind_remaining() <= 0.0:
		pickups = min(WEATHER.WIND_PICKUPS, pickups + 1)
		return
	if _wind_center.distance_squared_to(_player.global_position) > WEATHER.WIND_RADIUS * WEATHER.WIND_RADIUS:
		return

	wind_paid += 1
	wind_total += 1
	RunData.add_gold(1, 0)
	_show(FX.Kind.COIN, _player.global_position, 0.0, 0.46)
	if wind_paid == WEATHER.WIND_FIELD_LIMIT or wind_total >= wind_wave_limit:
		_stop_wind()


func _stop_wind() -> void:
	_wind_until = 0.0
	wind_paid = 0
	if is_instance_valid(_field):
		_field.hide()
		_field.queue_free()
	_field = null


func _can_trigger() -> bool:
	return not _finished and RunData.strawhat_combat_active() and not get_tree().paused and is_instance_valid(_player)


func storm_pending() -> bool:
	return not _storm.empty()


func storm_remaining() -> float:
	return max(0.0, _storm_ready_at - _clock)


func storm_charge() -> float:
	return 1.0 - storm_remaining() / _storm_cooldown


func wind_remaining() -> float:
	return max(0.0, _wind_until - _clock)


func wind_charge() -> float:
	if wind_remaining() > 0.0:
		return wind_remaining() / _wind_duration
	return float(pickups) / WEATHER.WIND_PICKUPS


func _release_storm(strike: Dictionary) -> void:
	if not is_instance_valid(strike.weapon):
		return
	var targets := []
	for enemy in _spawner.get_all_enemies(false):
		if COMBAT.is_target(enemy):
			var distance: float = strike.point.distance_squared_to(enemy.global_position)
			if distance <= _storm_radius * _storm_radius:
				targets.append({"enemy": enemy, "distance": distance})
	targets.sort_custom(self, "_closer")
	_show(FX.Kind.BOLT, strike.point, _storm_radius, 0.49)
	RunData.strawhat_play_strike(THUNDER, -13.0)
	for index in range(min(targets.size(), WEATHER.STORM_TARGETS)):
		var enemy = targets[index].enemy
		if not RunData.strawhat_combat_active():
			break
		if not COMBAT.is_target(enemy):
			continue
		COMBAT.damage_secondary(strike.weapon, enemy, strike.damage * WEATHER.STORM_DAMAGE, true)
		if COMBAT.is_target(enemy):
			_slow_enemy(enemy)


func _slow_enemy(enemy: Node) -> void:
	var resistant: bool = "/elites/" in enemy.filename or "/bosses/" in enemy.filename
	var fraction := WEATHER.ELITE_SLOW if resistant else WEATHER.STORM_SLOW
	var duration := WEATHER.ELITE_SLOW_SECONDS if resistant else WEATHER.STORM_SLOW_SECONDS
	COMBAT.slow_percent(enemy, fraction, duration)


func _closer(a: Dictionary, b: Dictionary) -> bool:
	return a.distance < b.distance


func _show(kind: int, point: Vector2, radius: float, duration: float) -> Node2D:
	var effect := FX.new()
	effect.setup(kind, radius, duration, RunData.strawhat_reduced_fx)
	_effects.add_child(effect)
	effect.global_position = point
	return effect
