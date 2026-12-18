extends Node

const TRAINING = preload("res://mods-unpacked/StrawHat-Luffy/content/training.gd")
const COMBAT = preload("res://mods-unpacked/StrawHat-Luffy/content/combat_effects.gd")
const FX = preload("res://mods-unpacked/StrawHat-Luffy/content/training_fx.gd")
const OBSERVATION = preload("res://mods-unpacked/StrawHat-Luffy/content/observation.gd")

enum Strike { ARMAMENT, CONQUEROR, ZORO, NAMI }

const OBSERVATION_DURATION = 2.5
const CONQUEROR_RADIUS = 132.0
const CONQUEROR_COOLDOWN = 6.0
const ZORO_LENGTH = 280.0
const ZORO_HALF_WIDTH = 34.0
const ZORO_DELAY = 0.23
const NAMI_RADIUS = 78.0
const NAMI_DELAY = 0.42
const SUPPLY_RADIUS = 29.0
const SUPPLY_COOLDOWN = 14.0
const SUPPLY_DURATION = 8.0

var _player: Node2D
var _spawner: Node
var _fx_layer: Node2D
var _observation: Node
var _haki: int
var _crew: int
var _time := 0.0
var _finished := false
var _wave_started := false
var _pending := []

var _hardening_target: Node
var _misses := 0
var _observation_until := 0.0
var _conqueror_ready := false
var _haki_ready_at := 0.0
var _next_density_check := 0.0
var _crew_ready_at := 0.0
var _zoro_direction := Vector2.ZERO
var _zoro_targets := {}
var _zoro_deadline := 0.0
var _materials := 0
var _supply: Node2D
var _supply_landed_at := 0.0


func setup(player: Node2D) -> void:
	_player = player
	_haki = RunData.strawhat_haki
	_crew = RunData.strawhat_crew


func _ready() -> void:
	pause_mode = Node.PAUSE_MODE_STOP
	var main := get_parent()
	_spawner = main.get_node("EntitySpawner")
	_fx_layer = Node2D.new()
	_fx_layer.name = "StrawHatTrainingEffects"
	_fx_layer.z_index = 2
	main.get_node("Effects").add_child(_fx_layer)
	if _haki == TRAINING.Haki.OBSERVATION:
		var hurt_shape := _player._hurtbox.get_child(0) as CollisionShape2D
		_observation = OBSERVATION.new()
		_observation.setup(main.get_node("EnemyProjectiles"), hurt_shape)
		_observation.connect("near_miss", self, "_on_near_miss")
		add_child(_observation)
	RunData.connect("strawhat_primary_hit", self, "_on_primary_hit")


func finish() -> void:
	if _finished:
		return
	_finished = true
	RunData.disconnect("strawhat_primary_hit", self, "_on_primary_hit")
	RunData.strawhat_hardening = 0
	RunData.strawhat_observation_boost = false
	_pending.clear()
	if is_instance_valid(_observation):
		_observation.finish()
	if is_instance_valid(_fx_layer):
		_fx_layer.hide()
		_fx_layer.queue_free()
	set_process(false)


func _exit_tree() -> void:
	if not _finished:
		RunData.strawhat_hardening = 0
		RunData.strawhat_observation_boost = false


func record_materials(amount: int) -> void:
	if not _finished and _crew == TRAINING.Crew.NAMI and RunData.strawhat_combat_active() and amount > 0:
		_materials = min(TRAINING.NAMI_MATERIALS, _materials + amount)


func note_projectile_contact(hitbox: Area2D) -> void:
	if not _finished and is_instance_valid(_observation):
		_observation.note_contact(hitbox)


func _process(delta: float) -> void:
	if not RunData.strawhat_combat_active() or not is_instance_valid(_player):
		if _wave_started:
			finish()
		return
	_wave_started = true
	_time += delta
	if _haki == TRAINING.Haki.ARMAMENT and RunData.strawhat_hardening > 0 and not COMBAT.is_target(_hardening_target):
		RunData.strawhat_hardening = 0
		_hardening_target = null
	if _haki == TRAINING.Haki.OBSERVATION and RunData.strawhat_observation_boost and _time >= _observation_until:
		RunData.strawhat_observation_boost = false
	if _haki == TRAINING.Haki.CONQUEROR and not _conqueror_ready and _time >= _haki_ready_at and _time >= _next_density_check:
		_check_density()
	if _crew == TRAINING.Crew.ZORO and _time > _zoro_deadline:
		_zoro_targets.clear()
	if _crew == TRAINING.Crew.CHOPPER:
		_update_supply()
	if not _pending.empty():
		_resolve_strikes()


func _on_primary_hit(weapon: Node, _attack_id: int, target: Node, damage: int, form: int) -> void:
	if _finished or weapon.player_index != 0 or not RunData.strawhat_combat_active():
		return
	var origin: Vector2 = target.global_position
	match _haki:
		TRAINING.Haki.ARMAMENT:
			_count_armament(weapon, target, damage)
		TRAINING.Haki.CONQUEROR:
			if _conqueror_ready and weapon.strawhat_is_heavy(form):
				_conqueror_ready = false
				_haki_ready_at = _time + CONQUEROR_COOLDOWN
				_pending.append({"kind": Strike.CONQUEROR, "at": _time, "origin": _player.global_position})
	if _time < _crew_ready_at:
		return
	match _crew:
		TRAINING.Crew.ZORO:
			_count_zoro(weapon, target, origin, damage)
		TRAINING.Crew.NAMI:
			if _materials == TRAINING.NAMI_MATERIALS:
				_materials = 0
				_crew_ready_at = _time + 8.0
				_show_fx(FX.Kind.NAMI_AIM, origin, NAMI_DELAY, Vector2.ZERO, NAMI_RADIUS)
				_pending.append({"kind": Strike.NAMI, "at": _time + NAMI_DELAY, "weapon": weapon,
					"origin": origin, "damage": damage * 1.05})


func _count_armament(weapon: Node, target: Node, damage: int) -> void:
	if _hardening_target != target:
		_hardening_target = target
		RunData.strawhat_hardening = 0
	if RunData.strawhat_hardening == TRAINING.ARMAMENT_HITS:
		RunData.strawhat_hardening = 0
		_show_fx(FX.Kind.ARMAMENT, target.global_position, 0.27, Vector2.ZERO, 46.0)
		_pending.append({"kind": Strike.ARMAMENT, "at": _time, "weapon": weapon, "target": target, "damage": damage * 0.50})
	elif COMBAT.is_target(target):
		RunData.strawhat_hardening += 1
		if RunData.strawhat_hardening == TRAINING.ARMAMENT_HITS:
			_show_fx(FX.Kind.ARMAMENT, _player.global_position, 0.34, Vector2.ZERO, 34.0)


func _on_near_miss() -> void:
	if _finished or RunData.strawhat_observation_boost or not RunData.strawhat_combat_active():
		return
	_misses += 1
	if _misses == TRAINING.OBSERVATION_MISSES:
		_misses = 0
		_observation_until = _time + OBSERVATION_DURATION
		RunData.strawhat_observation_boost = true
		_show_fx(FX.Kind.OBSERVATION, _player.global_position, 0.48, Vector2.ZERO, OBSERVATION.NEAR_RADIUS)


func _check_density() -> void:
	_next_density_check = _time + 0.12
	var count := 0
	for enemy in _spawner.get_all_enemies(false):
		if COMBAT.is_target(enemy) and _player.global_position.distance_squared_to(enemy.global_position) <= CONQUEROR_RADIUS * CONQUEROR_RADIUS:
			count += 1
			if count == TRAINING.CONQUEROR_ENEMIES:
				_conqueror_ready = true
				_show_fx(FX.Kind.CONQUEROR, _player.global_position, 0.39, Vector2.ZERO, 56.0)
				return


func _count_zoro(weapon: Node, target: Node, hit: Vector2, damage: int) -> void:
	var origin: Vector2 = _player.global_position
	var direction := origin.direction_to(hit)
	if direction == Vector2.ZERO:
		return
	if _zoro_targets.empty() or _time > _zoro_deadline or _zoro_direction.dot(direction) < 0.84:
		_zoro_targets.clear()
		_zoro_direction = direction
	var id := target.get_instance_id()
	if _zoro_targets.has(id):
		return
	_zoro_targets[id] = true
	_zoro_deadline = _time + 2.0
	if _zoro_targets.size() == TRAINING.ZORO_TARGETS:
		_zoro_targets.clear()
		_crew_ready_at = _time + 6.0
		var vector := _zoro_direction * ZORO_LENGTH
		var side := 1.0 if direction.cross(_zoro_direction) >= 0.0 else -1.0
		_show_fx(FX.Kind.ZORO_AIM, origin, ZORO_DELAY, vector, ZORO_HALF_WIDTH, side)
		_pending.append({"kind": Strike.ZORO, "at": _time + ZORO_DELAY, "weapon": weapon,
			"origin": origin, "vector": vector, "damage": damage * 0.85})


func _resolve_strikes() -> void:
	var events := _pending
	_pending = []
	for event in events:
		if not RunData.strawhat_combat_active():
			return
		if event.at > _time:
			_pending.append(event)
			continue
		if event.kind == Strike.CONQUEROR:
			_release_conqueror(event.origin)
		elif is_instance_valid(event.weapon):
			if event.kind == Strike.ARMAMENT and COMBAT.is_target(event.target):
				COMBAT.damage_secondary(event.weapon, event.target, event.damage, true)
			elif event.kind == Strike.ZORO or event.kind == Strike.NAMI:
				_release_support(event)


func _release_conqueror(origin: Vector2) -> void:
	for enemy in _spawner.get_all_enemies(false):
		if not COMBAT.is_target(enemy) or origin.distance_squared_to(enemy.global_position) > CONQUEROR_RADIUS * CONQUEROR_RADIUS:
			continue
		var path: String = enemy.filename
		var resistant := "/elites/" in path or "/bosses/" in path
		COMBAT.slow_percent(enemy, 0.24 if resistant else 0.84, 0.38 if resistant else 0.95)
	_show_fx(FX.Kind.CONQUEROR, origin, 0.49, Vector2.ZERO, CONQUEROR_RADIUS)


func _release_support(event: Dictionary) -> void:
	var lightning: bool = event.kind == Strike.NAMI
	var origin: Vector2 = event.origin
	var vector := Vector2.ZERO if lightning else event.vector as Vector2
	var direction := vector.normalized()
	for enemy in _spawner.get_all_enemies(false).duplicate():
		if not RunData.strawhat_combat_active():
			return
		if not COMBAT.is_target(enemy):
			continue
		var offset: Vector2 = enemy.global_position - origin
		if lightning:
			if offset.length_squared() > NAMI_RADIUS * NAMI_RADIUS:
				continue
		else:
			var forward := offset.dot(direction)
			if forward < 0.0 or forward > ZORO_LENGTH or abs(offset.cross(direction)) > ZORO_HALF_WIDTH:
				continue
		var before: int = enemy.current_stats.health
		COMBAT.damage_secondary(event.weapon, enemy, event.damage, true)
		var after: int = max(0, enemy.current_stats.health) if is_instance_valid(enemy) else 0
		RunData.strawhat_crew_damage += max(0, before - after)
	if RunData.strawhat_combat_active():
		var kind: int = FX.Kind.NAMI_BOLT if lightning else FX.Kind.ZORO_CUT
		_show_fx(kind, origin, 0.46 if lightning else 0.35, vector, NAMI_RADIUS if lightning else ZORO_HALF_WIDTH)


func _update_supply() -> void:
	if is_instance_valid(_supply) and not _supply.is_queued_for_deletion():
		if _time >= _supply_landed_at and _player.global_position.distance_squared_to(_supply.global_position) <= SUPPLY_RADIUS * SUPPLY_RADIUS:
			var before: int = _player.current_stats.health
			var max_health: int = RunData.get_player_max_health(0)
			if before > 0 and before < max_health:
				_player.heal(max(5, int(ceil(max_health * 0.15))))
				RunData.strawhat_crew_healing += max(0, _player.current_stats.health - before)
				_supply.finish()
				_supply = null
		return
	var health: int = _player.current_stats.health
	if _time < _crew_ready_at or health <= 0 or health * 100 > RunData.get_player_max_health(0) * 45:
		return
	var point := _supply_position()
	_supply = _show_fx(FX.Kind.SUPPLY, point, SUPPLY_DURATION, Vector2.ZERO, SUPPLY_RADIUS)
	_supply_landed_at = _time + 0.30
	_crew_ready_at = _time + SUPPLY_COOLDOWN


func _supply_position() -> Vector2:
	var origin: Vector2 = _player.global_position
	var min_point: Vector2 = _spawner._zone_min_pos + Vector2.ONE * 38.0
	var max_point: Vector2 = _spawner._zone_max_pos - Vector2.ONE * 38.0
	var best := origin
	var best_score := -INF
	var enemies: Array = _spawner.get_all_enemies(false)
	for index in range(8):
		var point := origin + Vector2.RIGHT.rotated(TAU * index / 8.0) * 110.0
		point.x = clamp(point.x, min_point.x, max_point.x)
		point.y = clamp(point.y, min_point.y, max_point.y)
		var distance := origin.distance_to(point)
		if distance < 68.0:
			continue
		var clearance := 150.0 * 150.0
		for enemy in enemies:
			if COMBAT.is_target(enemy):
				clearance = min(clearance, point.distance_squared_to(enemy.global_position))
		var score := sqrt(clearance) - abs(distance - 110.0) * 0.30
		if score > best_score:
			best = point
			best_score = score
	return best


func _show_fx(kind: int, origin: Vector2, duration: float, vector: Vector2, radius: float, side: float = 1.0) -> Node2D:
	var effect := FX.new()
	effect.setup(kind, duration, vector, radius, side)
	_fx_layer.add_child(effect)
	effect.global_position = origin
	return effect


func haki_status() -> String:
	if _haki == TRAINING.Haki.NONE:
		return ""
	var title := tr(TRAINING.name_key(true, _haki))
	match _haki:
		TRAINING.Haki.ARMAMENT:
			if RunData.strawhat_hardening == TRAINING.ARMAMENT_HITS:
				return tr("STRAWHAT_HAKI_ARMAMENT_READY")
			return _charge(title, RunData.strawhat_hardening, TRAINING.ARMAMENT_HITS)
		TRAINING.Haki.OBSERVATION:
			if RunData.strawhat_observation_boost:
				return tr("STRAWHAT_HAKI_OBSERVATION_ACTIVE")
			return _charge(title, _misses, TRAINING.OBSERVATION_MISSES)
		TRAINING.Haki.CONQUEROR:
			if _conqueror_ready:
				return tr("STRAWHAT_HAKI_CONQUEROR_READY")
			if _time < _haki_ready_at:
				return tr("STRAWHAT_TRAINING_COOLDOWN") % [title, int(ceil(_haki_ready_at - _time))]
	return title


func crew_status() -> String:
	if _crew == TRAINING.Crew.NONE:
		return ""
	if is_instance_valid(_supply) and not _supply.is_queued_for_deletion():
		return tr("STRAWHAT_CREW_SUPPLY")
	var title := tr(TRAINING.name_key(false, _crew))
	if _time < _crew_ready_at:
		return tr("STRAWHAT_TRAINING_COOLDOWN") % [title, int(ceil(_crew_ready_at - _time))]
	match _crew:
		TRAINING.Crew.ZORO:
			return _charge(title, _zoro_targets.size(), TRAINING.ZORO_TARGETS)
		TRAINING.Crew.NAMI:
			return _charge(title, _materials, TRAINING.NAMI_MATERIALS)
	return title


func _charge(title: String, count: int, goal: int) -> String:
	return tr("STRAWHAT_TRAINING_CHARGE") % [title, count, goal]
