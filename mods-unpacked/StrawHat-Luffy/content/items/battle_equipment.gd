extends Node

const IDS = preload("res://mods-unpacked/StrawHat-Luffy/content/catalog_ids.gd")
const GEARS = preload("res://mods-unpacked/StrawHat-Luffy/content/gears.gd")
const COMBAT = preload("res://mods-unpacked/StrawHat-Luffy/content/combat_effects.gd")
const IMPACT = preload("res://mods-unpacked/StrawHat-Luffy/content/gear_impact.gd")
const CHART_SECTORS = 4
const CHART_REWARD = 8
const CHART_CELL_SIZE = 220.0
const CAPE_SPEED_MULTIPLIER = 1.20

var _player: Node2D
var _spawner: Node
var _owned := {}
var _finished := false
var _time := 0.0
var _steam_chain := 0
var _steam_deadline := 0.0
var _steam_until := 0.0
var _wrap_target := -1
var _wrap_hits := 0
var _chart_origin: Vector2
var _charted := {}
var _stored_bento := false
var _used_bento := false
var _last_health := 0
var _cape_until := 0.0
var _cape_ready_at := 0.0
var _used_shell := false
var _pending := []


func prepare(player: Node2D) -> bool:
	_player = player
	for item in [IDS.STEAM, IDS.WRAPS, IDS.ANCHOR, IDS.CHART, IDS.BENTO, IDS.CAPE, IDS.SHELL]:
		if RunData.strawhat_has_item(item):
			_owned[item] = true
	return not _owned.empty()


func _ready() -> void:
	pause_mode = Node.PAUSE_MODE_STOP
	_spawner = get_parent().get_node_or_null("EntitySpawner")
	_chart_origin = _player.global_position
	_last_health = _player.current_stats.health
	RunData.connect("strawhat_primary_hit", self, "_on_primary_hit")
	if _owned.has(IDS.CAPE):
		_player.connect("health_updated", self, "_on_health_updated")


func finish() -> void:
	_finished = true
	_pending.clear()
	RunData.strawhat_fast_retract = false
	RunData.strawhat_cape_active = false
	set_process(false)


func can_store_fruit() -> bool:
	return (not _finished and RunData.strawhat_combat_active() and _owned.has(IDS.BENTO)
		and not _stored_bento and not _used_bento
		and _player.current_stats.health >= RunData.get_player_max_health(0))


func store_fruit() -> void:
	if can_store_fruit():
		_stored_bento = true


func has_status() -> bool:
	return _owned.has(IDS.CHART) or _owned.has(IDS.BENTO) or _owned.has(IDS.CAPE)


func status_text() -> String:
	var parts := PoolStringArray()
	if _owned.has(IDS.CHART):
		parts.append(tr("STRAWHAT_CHART_PROGRESS") % [RunData.strawhat_chart_regions, CHART_SECTORS, RunData.strawhat_chart_reward])
	if _stored_bento:
		parts.append(tr("STRAWHAT_BENTO_READY"))
	if RunData.strawhat_cape_active:
		parts.append(tr("STRAWHAT_CAPE_ACTIVE"))
	elif _owned.has(IDS.CAPE) and _time >= _cape_ready_at:
		parts.append(tr("STRAWHAT_CAPE_READY"))
	return parts.join(" · ")


func _process(delta: float) -> void:
	if _finished or not RunData.strawhat_combat_active() or not is_instance_valid(_player):
		return
	_time += delta
	RunData.strawhat_fast_retract = _time < _steam_until
	RunData.strawhat_cape_active = _time < _cape_until
	if _owned.has(IDS.CHART) and _charted.size() < CHART_SECTORS:
		_chart_position()
	if _stored_bento and _player.current_stats.health > 0 and _player.current_stats.health * 2 <= RunData.get_player_max_health(0):
		_stored_bento = false
		_used_bento = true
		_player.heal(5)
	if not _pending.empty():
		_resolve_pending()


func _chart_position() -> void:
	var offset: Vector2 = (_player.global_position - _chart_origin) / CHART_CELL_SIZE + Vector2(0.5, 0.5)
	var sector := offset.floor()
	if _charted.has(sector):
		return
	_charted[sector] = true
	RunData.strawhat_chart_regions = _charted.size()
	if _charted.size() == CHART_SECTORS:
		RunData.strawhat_chart_reward = CHART_REWARD
		RunData.add_gold(CHART_REWARD, 0)


func _on_health_updated(_unit: Node, health: int, _max_health: int) -> void:
	if not _finished and RunData.strawhat_combat_active() and health > 0 and health < _last_health and _time >= _cape_ready_at:
		_cape_until = _time + 2.0
		_cape_ready_at = _time + 9.0
		RunData.strawhat_cape_active = true
	_last_health = health


func _on_primary_hit(weapon: Node, _attack_id: int, target: Node, damage: int, form: int) -> void:
	if _finished or weapon.player_index != 0 or not RunData.strawhat_combat_active():
		return
	var origin: Vector2 = target.global_position
	if _owned.has(IDS.STEAM):
		_count_steam_hit(origin)
	if _owned.has(IDS.WRAPS):
		_count_wrap_hit(weapon, target, damage)
	if _owned.has(IDS.ANCHOR) and COMBAT.is_target(target):
		var knockback: Vector2 = target.knockback_vector
		if knockback.length_squared() > 0.01:
			_pending.append({"kind": IDS.ANCHOR, "at": _time + 0.06, "until": _time + 0.31,
				"weapon": weapon, "target": target, "origin": origin,
				"direction": knockback.normalized(), "damage": damage * 0.35})
	if _owned.has(IDS.SHELL) and form == GEARS.Form.FIFTH and not _used_shell:
		_used_shell = true
		var radius := 76.0
		COMBAT.trail(get_parent(), IMPACT.Trail.SHELL, origin, origin, Color("e4c2ff"), radius)
		_pending.append({"kind": IDS.SHELL, "at": _time + 0.34, "weapon": weapon,
			"origin": origin, "radius": radius, "damage": damage * 0.45})


func _count_steam_hit(origin: Vector2) -> void:
	if _time < _steam_until:
		return
	if _player.global_position.distance_squared_to(origin) > 90.0 * 90.0:
		_steam_chain = 0
		return
	if _time > _steam_deadline:
		_steam_chain = 0
	_steam_chain += 1
	_steam_deadline = _time + 1.35
	if _steam_chain >= 3:
		_steam_chain = 0
		_steam_until = _time + 2.0
		RunData.strawhat_fast_retract = true


func _count_wrap_hit(weapon: Node, target: Node, damage: int) -> void:
	var id := target.get_instance_id()
	if id != _wrap_target:
		_wrap_target = id
		_wrap_hits = 0
	if _wrap_hits == 3:
		_wrap_hits = 0
		_pending.append({"kind": IDS.WRAPS, "at": _time, "weapon": weapon, "target": target, "damage": damage * 0.40})
	else:
		_wrap_hits += 1


func _resolve_pending() -> void:
	var remaining := []
	for event in _pending:
		if not is_instance_valid(event.weapon):
			continue
		if event.at > _time:
			remaining.append(event)
			continue
		match event.kind:
			IDS.WRAPS:
				if COMBAT.is_target(event.target):
					COMBAT.damage_secondary(event.weapon, event.target, event.damage, true)
			IDS.SHELL:
				_release_shell(event)
			IDS.ANCHOR:
				if _time < event.until and COMBAT.is_target(event.target) and not _try_anchor(event):
					remaining.append(event)
	_pending = remaining


func _release_shell(event: Dictionary) -> void:
	if not is_instance_valid(_spawner):
		return
	for enemy in _spawner.get_all_enemies(false).duplicate():
		if COMBAT.is_target(enemy) and enemy.global_position.distance_squared_to(event.origin) <= event.radius * event.radius:
			COMBAT.damage_secondary(event.weapon, enemy, event.damage)
	COMBAT.impact(get_parent(), GEARS.Form.FIFTH, event.origin, event.origin, event.radius)


func _try_anchor(event: Dictionary) -> bool:
	if not is_instance_valid(_spawner):
		return false
	var current: Vector2 = event.target.global_position
	var traveled: Vector2 = current - event.origin
	if traveled.dot(event.direction) < 8.0:
		return false
	var nearest = null
	var contact := 34.0 * 34.0
	for enemy in _spawner.get_all_enemies(false):
		if enemy == event.target or not COMBAT.is_target(enemy):
			continue
		var offset: Vector2 = enemy.global_position - current
		var distance := offset.length_squared()
		if distance <= contact and offset.dot(event.direction) >= 0.0:
			nearest = enemy
			contact = distance
	if nearest == null:
		return false
	COMBAT.trail(get_parent(), IMPACT.Trail.ANCHOR, current, nearest.global_position, Color("80dfcc"))
	COMBAT.damage_secondary(event.weapon, nearest, event.damage, true)
	return true
