extends Node

const VOYAGE = preload("res://mods-unpacked/StrawHat-Luffy/content/voyage.gd")
const COMBAT = preload("res://mods-unpacked/StrawHat-Luffy/content/combat_effects.gd")
const FIELD = preload("res://mods-unpacked/StrawHat-Luffy/content/voyage_field.gd")
const PURSUER = preload("res://entities/units/enemies/crash_zone/basic/pursuer/pursuer.tscn")
const BUTCHER = preload("res://entities/units/enemies/crash_zone/elites/butcher/butcher.tscn")
const DAMAGE_ARGS = preload("res://entities/units/unit/take_damage_args.gd")

const ESCORT_LEASH = 98.0
const ESCORT_SPEED = 58.0
const FLAG_RADIUS = 42.0
const BARRAGE_HALF_WIDTH = 28.0
const BARRAGE_AIM = 0.90
const BARRAGE_COUNTER = 2.2

var _player: Node2D
var _spawner: Node
var _field: Node2D
var _route: Reference
var _wave: int
var _job: int
var _meal: int
var _clock := 0.0
var _entered := false
var _finished := false
var _arena: Rect2

var _request: PackedScene
var _request_point := Vector2.ZERO
var _spawn_until := 0.0
var _target: Node2D
var _target_max := 1
var _hunt_until := 0.0

var _cart_home := Vector2.ZERO
var _cart := Vector2.ZERO
var _destination := Vector2.ZERO
var _cart_moving := false
var _flags := PoolVector2Array()
var _flag_index := 0

var _reinforcements := 0
var _next_reinforcement := 0.0
var _reinforcement_gap_until := 0.0
var _next_barrage := 0.0
var _aim_from := Vector2.ZERO
var _aim_vector := Vector2.ZERO
var _aim_until := 0.0
var _shot_until := 0.0
var _counter_until := 0.0
var _healing_spent := false
var _celebrate_until := 0.0
var _celebrate_point := Vector2.ZERO


func setup(player: Node2D) -> void:
	_player = player
	_route = RunData.strawhat_voyage
	_wave = RunData.current_wave
	_job = _route.job if _route.active_on(_wave) else VOYAGE.Job.NONE
	_meal = _route.active_meal(_wave)


func _ready() -> void:
	pause_mode = Node.PAUSE_MODE_STOP
	var game := get_parent()
	_spawner = game.get_node("EntitySpawner")
	_field = FIELD.new()
	_field.name = "StrawHatVoyageEffects"
	_field.run = self
	_field.z_index = 3
	game.get_node("Effects").add_child(_field)
	if _job in [VOYAGE.Job.HUNT, VOYAGE.Job.BLOCKADE]:
		_spawner.connect("enemy_spawned", self, "_on_enemy_appeared")
		_spawner.connect("enemy_respawned", self, "_on_enemy_appeared")
	if _meal == VOYAGE.Meal.HEAVY or _job == VOYAGE.Job.BLOCKADE:
		RunData.connect("strawhat_primary_hit", self, "_on_primary")


func finish() -> void:
	if _finished:
		return
	_finished = true
	if RunData.is_connected("strawhat_primary_hit", self, "_on_primary"):
		RunData.disconnect("strawhat_primary_hit", self, "_on_primary")
	if is_instance_valid(_field):
		_field.hide()
		_field.queue_free()
	set_process(false)


func _process(delta: float) -> void:
	if not RunData.strawhat_combat_active() or not is_instance_valid(_player):
		if _entered:
			finish()
		return
	_clock += delta
	if not _entered:
		_entered = true
		_prepare_job()

	if _meal == VOYAGE.Meal.RECOVERY and not _healing_spent:
		_check_recovery()

	if _route.active_on(_wave):
		match _job:
			VOYAGE.Job.HUNT, VOYAGE.Job.BLOCKADE:
				_track_target()
			VOYAGE.Job.ESCORT:
				_advance_cart(delta)
			VOYAGE.Job.BREAKOUT:
				_check_flag()
	_field.update()


func _prepare_job() -> void:
	var first: Vector2 = _spawner._zone_min_pos + Vector2.ONE * 88.0
	var last: Vector2 = _spawner._zone_max_pos - Vector2.ONE * 88.0
	_arena = Rect2(first, last - first)
	var origin: Vector2 = _player.global_position
	var center := _arena.position + _arena.size * 0.5
	var half_turn := 1.0 if center.x >= origin.x else -1.0
	match _job:
		VOYAGE.Job.HUNT, VOYAGE.Job.BLOCKADE:
			_request_point = _in_arena(origin + Vector2(half_turn * 226.0, -112.0))
		VOYAGE.Job.ESCORT:
			_cart_home = _in_arena(origin + Vector2(half_turn * 95.0, 35.0))
			_cart = _cart_home
			_destination = _in_arena(_cart + Vector2(half_turn * 408.0, -130.0))
		VOYAGE.Job.BREAKOUT:
			var upper_deck := -1.0 if center.y <= origin.y else 1.0
			_flags = PoolVector2Array([
				_in_arena(origin + Vector2(half_turn * 184.0, upper_deck * 160.0)),
				_in_arena(origin + Vector2(-half_turn * 202.0, upper_deck * 260.0)),
				_in_arena(origin + Vector2(-half_turn * 275.0, -upper_deck * 155.0)),
			])


func _track_target() -> void:
	if _request == null and _target_max == 1 and _clock >= 0.8:
		_request = PURSUER if _job == VOYAGE.Job.HUNT else BUTCHER
		_spawn_until = _clock + 3.5
		_spawner.on_enemy_wanted_to_spawn_an_enemy(_request, _request_point, null, 0)
	if not is_instance_valid(_target):
		if _target_max > 1 or (_spawn_until > 0.0 and _clock >= _spawn_until):
			_route.resolve(_wave, false)
		return
	if _job == VOYAGE.Job.HUNT:
		if _clock >= _hunt_until:
			_route.resolve(_wave, false)
		return
	_advance_blockade()


func _on_enemy_appeared(enemy: Node2D) -> void:
	if (_request == null or not _route.active_on(_wave) or not RunData.strawhat_combat_active()
		or enemy.filename != _request.resource_path or enemy.global_position.distance_squared_to(_request_point) > 68.0 * 68.0):
		return
	_target = enemy
	_request = null
	_spawn_until = 0.0
	if _job == VOYAGE.Job.HUNT:
		enemy.current_stats.health = max(enemy.current_stats.health, 44 + 6 * _wave)
		_hunt_until = _clock + min(VOYAGE.HUNT_LIMIT, RunData.wave_timer.time_left)
	else:
		var health_cap: int = 400 + _wave * 65 + int(RunData.current_difficulty) * 130
		enemy.current_stats.health = min(enemy.current_stats.health, health_cap)
		_next_barrage = _clock + 1.65
		_next_reinforcement = _clock + 6.0
	_target_max = max(2, enemy.current_stats.health)
	enemy.connect("died", self, "_on_target_died", [], CONNECT_ONESHOT)


func _on_target_died(enemy: Node, _args) -> void:
	if _finished or enemy != _target or not RunData.strawhat_combat_active():
		return
	if _job == VOYAGE.Job.HUNT and _clock >= _hunt_until:
		_route.resolve(_wave, false)
		return
	_complete(enemy.global_position)


func _advance_cart(delta: float) -> void:
	_cart_moving = _player.global_position.distance_squared_to(_cart) <= ESCORT_LEASH * ESCORT_LEASH
	if _cart_moving:
		_cart = _cart.move_toward(_destination, ESCORT_SPEED * delta)
		if _cart.distance_squared_to(_destination) < 1.0:
			_complete(_cart)


func _check_flag() -> void:
	var point: Vector2 = _flags[_flag_index]
	if _player.global_position.distance_squared_to(point) <= FLAG_RADIUS * FLAG_RADIUS:
		_flag_index += 1
		if _flag_index == _flags.size():
			_complete(point)
		else:
			_celebrate(point, 0.25)


func _advance_blockade() -> void:
	if _reinforcements < 2 and _clock >= _reinforcement_gap_until:
		var threshold := 0.72 if _reinforcements == 0 else 0.38
		if _clock >= _next_reinforcement or float(_target.current_stats.health) / _target_max <= threshold:
			_send_reinforcements()
	if _aim_until > 0.0 and _clock >= _aim_until:
		_aim_until = 0.0
		_shot_until = _clock + 0.26
		_counter_until = _clock + BARRAGE_COUNTER
		_next_barrage = _counter_until + 0.65
		if _inside_barrage(_player.global_position):
			var args = DAMAGE_ARGS.new(-1)
			args.from = _target
			_player.take_damage(8 + int(_wave * 0.35), args)
	elif _aim_until == 0.0 and _clock >= _next_barrage:
		_aim_from = _target.global_position
		var direction := _aim_from.direction_to(_player.global_position)
		_aim_vector = (Vector2.RIGHT if direction == Vector2.ZERO else direction) * (_arena.size.length() + 176.0)
		_aim_until = _clock + BARRAGE_AIM


func _inside_barrage(point: Vector2) -> bool:
	var aim := _aim_vector.normalized()
	var offset := point - _aim_from
	var advance := offset.dot(aim)
	return advance >= 0.0 and advance <= _aim_vector.length() and abs(offset.cross(aim)) <= BARRAGE_HALF_WIDTH


func _send_reinforcements() -> void:
	var direction := _target.global_position.direction_to(_player.global_position).tangent()
	if direction == Vector2.ZERO:
		direction = Vector2.UP
	for side in [-1.0, 1.0]:
		var point := _in_arena(_target.global_position + direction * side * 172.0)
		_spawner.on_enemy_wanted_to_spawn_an_enemy(PURSUER, point, null, 0)
	_reinforcements += 1
	_reinforcement_gap_until = _clock + 2.0
	_next_reinforcement = _clock + 6.5


func _check_recovery() -> void:
	var hp: int = _player.current_stats.health
	var max_health: int = RunData.get_player_max_health(0)
	if hp > 0 and hp * 5 <= max_health * 3:
		_healing_spent = true
		_player.heal(max(5, int(ceil(max_health * 0.15))))
		_celebrate(_player.global_position, 0.38)


func _on_primary(weapon: Node, _attack_id: int, target: Node, damage: int, form: int) -> void:
	if _finished or not RunData.strawhat_combat_active() or weapon.player_index != 0:
		return
	var bonus := 0.0
	if _meal == VOYAGE.Meal.HEAVY and weapon.strawhat_is_heavy(form):
		bonus += 0.20
	if target == _target and _job == VOYAGE.Job.BLOCKADE and _clock < _counter_until:
		bonus += 0.25
	if bonus > 0.0:
		call_deferred("_apply_bonus", weapon, target, damage * bonus)


func _apply_bonus(weapon, target, damage: float) -> void:
	if not _finished and RunData.strawhat_combat_active() and is_instance_valid(weapon) and COMBAT.is_target(target):
		COMBAT.damage_secondary(weapon, target, damage, true)


func _complete(point: Vector2) -> void:
	if _route.resolve(_wave, true):
		_celebrate(point, 0.60)
		if _job == VOYAGE.Job.BLOCKADE:
			VOYAGE.unlock_badge()


func _celebrate(point: Vector2, seconds: float) -> void:
	_celebrate_point = point
	_celebrate_until = _clock + seconds


func _in_arena(point: Vector2) -> Vector2:
	return Vector2(clamp(point.x, _arena.position.x, _arena.end.x), clamp(point.y, _arena.position.y, _arena.end.y))


func status_text() -> String:
	var lines := PoolStringArray()
	if _job != VOYAGE.Job.NONE:
		var title := tr(VOYAGE.JOB_KEYS[_job])
		match _route.result:
			VOYAGE.Result.WON:
				lines.append(tr("VOYAGE_WON_HUD") % title)
			VOYAGE.Result.LOST:
				lines.append(tr("VOYAGE_LOST_HUD") % title)
			VOYAGE.Result.BOOKED:
				match _job:
					VOYAGE.Job.HUNT:
						if is_instance_valid(_target):
							lines.append(tr("VOYAGE_HUNT_CLOCK") % int(ceil(max(0.0, _hunt_until - _clock))))
						else:
							lines.append(title)
					VOYAGE.Job.ESCORT:
						var distance := max(1.0, _cart_home.distance_to(_destination))
						lines.append(tr("VOYAGE_ESCORT_CLOCK") % int(100.0 * _cart_home.distance_to(_cart) / distance))
					VOYAGE.Job.BREAKOUT:
						lines.append(tr("VOYAGE_BREAKOUT_CLOCK") % [_flag_index, _flags.size()])
					VOYAGE.Job.BLOCKADE:
						lines.append(tr("VOYAGE_COUNTER") if _clock < _counter_until else title)
	if _meal != VOYAGE.Meal.NONE and not _healing_spent:
		lines.append(tr(VOYAGE.MEAL_KEYS[_meal]))
	return lines.join("\n")
