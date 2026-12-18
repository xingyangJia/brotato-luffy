extends "res://weapons/melee/melee_weapon.gd"

const GEARS = preload("res://mods-unpacked/StrawHat-Luffy/content/gears.gd")
const IMPACT = preload("res://mods-unpacked/StrawHat-Luffy/content/gear_impact.gd")
const COMBAT = preload("res://mods-unpacked/StrawHat-Luffy/content/combat_effects.gd")
const CATALOG = preload("res://mods-unpacked/StrawHat-Luffy/content/catalog_ids.gd")
const ARM = preload("res://mods-unpacked/StrawHat-Luffy/content/rubber_arm.gd")
const ARMAMENT = preload("res://mods-unpacked/StrawHat-Luffy/content/armament.tres")
const ARMAMENT_CHARGE = preload("res://mods-unpacked/StrawHat-Luffy/content/armament_charge.tres")
const TRAINING = preload("res://mods-unpacked/StrawHat-Luffy/content/training.gd")
const FIFTH_FIST = preload("res://mods-unpacked/StrawHat-Luffy/content/fifth_fist.tres")
const LIGHT = preload("res://mods-unpacked/StrawHat-Luffy/audio/light.wav")
const HEAVY = preload("res://mods-unpacked/StrawHat-Luffy/audio/heavy.wav")
const RETRACT = preload("res://mods-unpacked/StrawHat-Luffy/audio/retract.wav")
const THIRD_RADIUS = 70.0
const FIFTH_RADIUS = 82.0
const BOUNDMAN_REACH = 105.0
const SNAKEMAN_REACH = 140.0
const AXE_RADIUS = 64.0
const AXE_GEAR_THREE_RADIUS = 87.0
const BAZOOKA_FALLOFF = [0.80, 0.55, 0.35]
const SANDAL_RADIUS_SCALE = 1.25
const SANDAL_COOLDOWN_SCALE = 1.15
const RETRACT_BOOST = 1.35

export(int, "Pistol", "Gatling", "Axe", "Bazooka") var attack_kind: int = GEARS.Attack.PISTOL

onready var _punch_sprite: Sprite = $Sprite

var _strawhat_form: int = GEARS.Form.BASE
var _last_gear_attack := -1
var _arm
var _fist_art: Sprite
var _previous_x := 16.0
var _outward := false
var _compression := 0.0
var _paired_palm: Sprite
var _hardening_material: ShaderMaterial
var _hardening_level := -1
var _hardening_form := -1
var _native_targets := {}
var _jabs := []
var _sandal_bonus := false
var _retract_tween: Tween
var _retract_original_speed := 1.0


func _ready() -> void:
	if not GEARS.can_use_gears(player_index):
		set_process(false)
		return
	_hitbox.connect("hit_something", self, "_on_rubber_hit")
	call_deferred("_attach_arm")
	# The native Sprite carries the hitbox. Give squash and stretch its own visual layer.
	_fist_art = Sprite.new()
	_fist_art.texture = _punch_sprite.texture
	_punch_sprite.add_child(_fist_art)
	_punch_sprite.self_modulate.a = 0.0
	if attack_kind == GEARS.Attack.BAZOOKA:
		_fist_art.position.y = -11.0
		_paired_palm = Sprite.new()
		_paired_palm.texture = _fist_art.texture
		_paired_palm.position.y = 11.0
		_punch_sprite.add_child(_paired_palm)
		var collision: CollisionShape2D = _hitbox.get_node("Collision")
		var lane: RectangleShape2D = collision.shape.duplicate()
		lane.extents.y = 13.0
		collision.shape = lane


func _attach_arm() -> void:
	if not is_inside_tree():
		return
	var body = get_node_or_null("../../Animation/Sprite")
	if body != null:
		_arm = ARM.new()
		_arm.show_behind_parent = true
		_arm.hide()
		body.add_child(_arm)


func _exit_tree() -> void:
	if is_instance_valid(_arm):
		_arm.queue_free()


func init_stats(reset_cooldown: bool = true) -> void:
	if GEARS.can_use_gears(player_index):
		_strawhat_form = RunData.strawhat_form
		_sandal_bonus = (attack_kind == GEARS.Attack.AXE or _strawhat_form == GEARS.Form.THIRD) and RunData.strawhat_has_item(CATALOG.SANDALS, player_index)
	if _strawhat_form == GEARS.Form.BASE and not _sandal_bonus:
		.init_stats(reset_cooldown)
		return
	var original_stats: WeaponStats = stats
	var gear_stats: MeleeWeaponStats = original_stats.duplicate()
	match _strawhat_form:
		GEARS.Form.SECOND:
			gear_stats.cooldown *= 0.74
			gear_stats.animation_speed *= 1.35
			gear_stats.max_range = int(round(gear_stats.max_range * 0.80))
		GEARS.Form.THIRD:
			gear_stats.cooldown *= 1.48
			gear_stats.animation_speed *= 0.86
		GEARS.Form.BOUNDMAN:
			gear_stats.cooldown *= 1.16
			gear_stats.knockback *= 1.7
		GEARS.Form.SNAKEMAN:
			gear_stats.knockback *= 0.7
	if _sandal_bonus:
		gear_stats.cooldown = int(round(gear_stats.cooldown * SANDAL_COOLDOWN_SCALE))
	stats = gear_stats
	.init_stats(reset_cooldown)
	stats = original_stats


func _process(delta: float) -> void:
	if not is_instance_valid(_fist_art):
		return
	if not _jabs.empty():
		_advance_jabs(delta)
	var x := _punch_sprite.position.x
	_update_retraction(x)
	var extension: float = clamp((x - 16.0) / 85.0, 0.0, 1.0)
	var form := _strawhat_form
	if RunData.strawhat_awakening_time_left() > 0.0:
		form = GEARS.Form.FIFTH
	if _strawhat_form == GEARS.Form.THIRD:
		# Preserve the native third-gear hitbox trajectory used by 1.1 saves.
		_punch_sprite.scale = Vector2.ONE * lerp(1.0, 1.42, clamp(x / 85.0, 0.0, 1.0))
	var stretch := Vector2(1.0 + 0.24 * extension, 1.0 - 0.12 * extension)
	match form:
		GEARS.Form.THIRD:
			stretch = Vector2.ONE * (1.0 + smoothstep(0.20, 0.85, extension) * 0.44)
		GEARS.Form.BOUNDMAN:
			stretch *= 1.18
		GEARS.Form.FIFTH:
			stretch *= 1.0 + extension * 0.38
	_compression = move_toward(_compression, 0.0, delta * 9.0)
	stretch *= Vector2(1.0 - _compression * 0.16, 1.0 + _compression * 0.12)
	_fist_art.scale = stretch
	if attack_kind == GEARS.Attack.AXE:
		var lift: float = sin(PI * clamp(extension / 0.8, 0.0, 1.0))
		_fist_art.position.y = -22.0 * lift
		_fist_art.rotation = -0.92 * lift
	_fist_art.flip_v = _punch_sprite.flip_v
	_fist_art.flip_h = _punch_sprite.flip_h
	var material := _fist_material(form)
	if _fist_art.material != material:
		_fist_art.material = material
	if is_instance_valid(_paired_palm):
		_paired_palm.scale = _fist_art.scale
		_paired_palm.flip_v = _fist_art.flip_v
		_paired_palm.flip_h = _fist_art.flip_h
		if _paired_palm.material != material:
			_paired_palm.material = material
	if is_instance_valid(_arm):
		if RunData.strawhat_combat_active():
			var tip := _fist_art.global_position if attack_kind == GEARS.Attack.AXE else _punch_sprite.global_position
			_arm.pose(global_position, tip, form, RunData.strawhat_reduced_fx)
		else:
			_arm.hide()
	if x > _previous_x + 1.0 and extension > 0.20:
		_outward = true
	elif _outward and x < _previous_x - 1.0:
		_outward = false
		RunData.strawhat_play_strike(RETRACT, -23.0, true)
	_previous_x = x


func _fist_material(form: int) -> ShaderMaterial:
	var level: int = RunData.strawhat_hardening
	if level > 0:
		if _hardening_material == null:
			_hardening_material = ARMAMENT_CHARGE.duplicate()
			# The axe blade leans toward the left of its texture. Fists face right.
			_hardening_material.set_shader_param("reversed", 1.0 if attack_kind == GEARS.Attack.AXE else 0.0)
		if level != _hardening_level or form != _hardening_form:
			_hardening_level = level
			_hardening_form = form
			_hardening_material.set_shader_param("charge", float(level) / TRAINING.ARMAMENT_HITS)
			_hardening_material.set_shader_param("base_coated", 1.0 if GEARS.is_fourth_form(form) else 0.0)
			_hardening_material.set_shader_param("fifth", 1.0 if form == GEARS.Form.FIFTH else 0.0)
		return _hardening_material
	if GEARS.is_fourth_form(form):
		return ARMAMENT
	if form == GEARS.Form.FIFTH:
		return FIFTH_FIST
	return null


func strawhat_is_heavy(form: int) -> bool:
	return (_uses_single_contact() or form == GEARS.Form.THIRD
		or form == GEARS.Form.BOUNDMAN or form == GEARS.Form.FIFTH)


func _update_retraction(x: float) -> void:
	var active: bool = RunData.strawhat_fast_retract and x > 18.0 and x < _previous_x - 0.1
	var tween = tween_animation if active else null
	if tween == _retract_tween:
		return
	if is_instance_valid(_retract_tween):
		_retract_tween.set_speed_scale(_retract_original_speed)
	_retract_tween = tween
	if is_instance_valid(_retract_tween):
		_retract_original_speed = _retract_tween.get_speed_scale()
		_retract_tween.set_speed_scale(_retract_original_speed * RETRACT_BOOST)


func _uses_single_contact() -> bool:
	return attack_kind == GEARS.Attack.AXE or attack_kind == GEARS.Attack.BAZOOKA


func enable_hitbox() -> void:
	if _uses_single_contact():
		_hitbox.active = true
	.enable_hitbox()


func _on_rubber_hit(target: Node, damage_dealt: int) -> void:
	if not is_instance_valid(target) or not target is Enemy or damage_dealt <= 0 or not RunData.strawhat_combat_active():
		return
	var attack_id: int = _hitbox.player_attack_id
	var target_id := target.get_instance_id()
	if _last_gear_attack == attack_id:
		_native_targets[target_id] = true
		return
	_last_gear_attack = attack_id
	_native_targets = {target_id: true}
	if _uses_single_contact():
		# The first contact anchors the kick's area or the palms' lane.
		_hitbox.active = false
	_compression = 1.0
	var form := _strawhat_form
	var first_awake_hit: bool = RunData.strawhat_charge_awakening()
	if RunData.strawhat_awakening_time_left() > 0.0:
		form = GEARS.Form.FIFTH
	var heavy := strawhat_is_heavy(form)
	RunData.strawhat_play_strike(HEAVY if heavy else LIGHT, -13.0 if heavy else -17.0)
	RunData.strawhat_dispatch_primary(self, attack_id, target, _hitbox.damage, form)
	call_deferred("_apply_gear_impact", form, target_id, target.global_position, _hitbox.damage, first_awake_hit, _native_targets)


func _apply_gear_impact(form: int, target_id: int, origin: Vector2, damage: int, first_awake_hit: bool = false, native_targets: Dictionary = {}) -> void:
	var scene = get_tree().current_scene
	if not is_inside_tree() or not RunData.strawhat_combat_active() or not is_instance_valid(scene):
		return
	var spawner = scene.get_node_or_null("EntitySpawner")
	if attack_kind != GEARS.Attack.PISTOL and is_instance_valid(spawner):
		var enemies: Array = spawner.get_all_enemies(false)
		match attack_kind:
			GEARS.Attack.GATLING:
				_queue_jabs(form, target_id, origin, damage)
			GEARS.Attack.AXE:
				_axe_impact(enemies, form, target_id, origin, damage, first_awake_hit, native_targets)
				return
			GEARS.Attack.BAZOOKA:
				native_targets = _bazooka_impact(enemies, form, target_id, origin, damage, native_targets)
				if GEARS.is_fourth_form(form):
					return
	if form == GEARS.Form.BASE or form == GEARS.Form.SECOND:
		_show_gear_impact(form, origin, origin, 0.0)
		return
	if not is_instance_valid(spawner):
		return
	var excluded := {} if attack_kind == GEARS.Attack.PISTOL else native_targets
	match form:
		GEARS.Form.THIRD:
			var radius: float = _heavy_radius(THIRD_RADIUS)
			_damage_nearby(spawner.get_all_enemies(false), target_id, origin, radius, damage * 0.60, false, excluded)
			_show_gear_impact(form, origin, origin, radius)
		GEARS.Form.FIFTH:
			_damage_nearby(spawner.get_all_enemies(false), target_id, origin, FIFTH_RADIUS, damage * 0.55, true, excluded)
			_show_gear_impact(form, origin, origin, FIFTH_RADIUS, first_awake_hit)
		GEARS.Form.BOUNDMAN, GEARS.Form.SNAKEMAN:
			_follow_up(spawner.get_all_enemies(false), form, target_id, origin, damage, excluded)


func _damage_nearby(enemies: Array, target_id: int, origin: Vector2, radius: float, damage: float, bounce: bool, excluded: Dictionary = {}) -> void:
	var reach_squared := radius * radius
	for enemy in enemies.duplicate():
		if not is_instance_valid(enemy) or enemy.global_position.distance_squared_to(origin) > reach_squared:
			continue
		if not _can_follow_up(enemy, target_id, excluded):
			continue
		_damage_extra(enemy, damage)
		if bounce and is_instance_valid(enemy) and enemy.current_stats.health > 0:
			var away: Vector2 = origin.direction_to(enemy.global_position)
			var resistance: float = clamp(enemy.current_stats.knockback_resistance, 0.0, 1.0)
			enemy.knockback_vector += away * 180.0 * (1.0 - resistance)


func _follow_up(enemies: Array, form: int, target_id: int, origin: Vector2, damage: int, excluded: Dictionary = {}) -> void:
	var behind_target: bool = form == GEARS.Form.BOUNDMAN
	var direction: Vector2 = global_position.direction_to(origin)
	var reach: float = BOUNDMAN_REACH if behind_target else SNAKEMAN_REACH
	var nearest = null
	var nearest_distance: float = reach * reach
	for enemy in enemies:
		if not is_instance_valid(enemy):
			continue
		var offset: Vector2 = enemy.global_position - origin
		var distance := offset.length_squared()
		if distance >= nearest_distance:
			continue
		if behind_target and (offset.dot(direction) <= 0.0 or abs(offset.cross(direction)) > 30.0):
			continue
		if not _can_follow_up(enemy, target_id, excluded):
			continue
		nearest = enemy
		nearest_distance = distance
	var endpoint := origin
	if is_instance_valid(nearest):
		endpoint = nearest.global_position
		_damage_extra(nearest, damage * (0.70 if behind_target else 0.50))
	_show_gear_impact(form, origin, endpoint, 0.0)


func _heavy_radius(radius: float) -> float:
	return radius * SANDAL_RADIUS_SCALE if _sandal_bonus else radius


func _axe_impact(enemies: Array, form: int, target_id: int, origin: Vector2, damage: int,
		first_awake_hit: bool, excluded: Dictionary) -> void:
	var radius: float = AXE_RADIUS
	var effect: int = GEARS.Form.THIRD
	var scale := 0.66
	if form == GEARS.Form.THIRD:
		radius = AXE_GEAR_THREE_RADIUS
	elif form == GEARS.Form.FIFTH:
		radius = FIFTH_RADIUS
		effect = GEARS.Form.FIFTH
		scale = 0.70
	radius = _heavy_radius(radius)
	_damage_nearby(enemies, target_id, origin, radius, damage * scale, form == GEARS.Form.FIFTH, excluded)
	_show_gear_impact(effect, origin, origin, radius, first_awake_hit)


func _bazooka_impact(enemies: Array, form: int, target_id: int, origin: Vector2, damage: int, native_targets: Dictionary) -> Dictionary:
	var boundman: bool = form == GEARS.Form.BOUNDMAN
	var reach := 165.0 if boundman else 130.0
	var count := 3 if boundman else 2
	var direction := global_position.direction_to(origin)
	if direction == Vector2.ZERO:
		direction = global_transform.x.normalized()
	var choices := []
	for enemy in enemies:
		if not _can_follow_up(enemy, target_id, native_targets):
			continue
		var offset: Vector2 = enemy.global_position - origin
		var along := offset.dot(direction)
		if along > 0.0 and along <= reach and abs(offset.cross(direction)) <= 24.0:
			choices.append({"enemy": enemy, "distance": along})
	choices.sort_custom(self, "_ahead_first")

	var excluded := native_targets.duplicate()
	var end := origin
	for i in range(min(count, choices.size())):
		var enemy = choices[i].enemy
		if COMBAT.is_target(enemy):
			end = enemy.global_position
			excluded[enemy.get_instance_id()] = true
			COMBAT.damage_secondary(self, enemy, damage * BAZOOKA_FALLOFF[i], true)
	var color := Color("e6a9b8") if boundman else Color("ffd088")
	COMBAT.trail(get_tree().current_scene, IMPACT.Trail.PALMS, origin, end, color)
	return excluded


func _ahead_first(left: Dictionary, right: Dictionary) -> bool:
	return left.distance < right.distance


func _queue_jabs(form: int, target_id: int, origin: Vector2, damage: int) -> void:
	var gap := 0.055 if form == GEARS.Form.SECOND else 0.087
	var target = instance_from_id(target_id)
	var direction := global_position.direction_to(origin)
	_jabs.append({"delay": gap, "target": target, "origin": origin, "direction": direction, "damage": damage * 0.45, "form": form})
	_jabs.append({"delay": gap * 2, "target": target, "origin": origin, "direction": direction, "damage": damage * 0.35, "form": form})


func _advance_jabs(delta: float) -> void:
	if not RunData.strawhat_combat_active():
		_jabs.clear()
		return
	var pending := []
	for jab in _jabs:
		jab.delay -= delta
		if jab.delay > 0.0:
			pending.append(jab)
		else:
			_strike_jab(jab)
	_jabs = pending


func _strike_jab(jab: Dictionary) -> void:
	var scene = get_tree().current_scene
	var target = jab.target
	if not _jab_in_reach(target, jab.direction):
		var nearest := INF
		target = null
		for enemy in scene.get_node("EntitySpawner").get_all_enemies(false):
			if not _jab_in_reach(enemy, jab.direction):
				continue
			var distance: float = enemy.global_position.distance_squared_to(jab.origin)
			if distance < nearest:
				target = enemy
				nearest = distance
	if not COMBAT.is_target(target):
		return
	var accent := Color("ffdfc0") if jab.form == GEARS.Form.SECOND else Color("f4a863")
	COMBAT.trail(scene, IMPACT.Trail.JAB, global_position, target.global_position, accent)
	RunData.strawhat_play_strike(LIGHT, -20.0)
	COMBAT.damage_secondary(self, target, jab.damage, true)


func _jab_in_reach(target, direction: Vector2) -> bool:
	if not COMBAT.is_target(target):
		return false
	var offset: Vector2 = target.global_position - global_position
	var reach: float = current_stats.max_range + 12.0
	return offset.length_squared() <= reach * reach and offset.normalized().dot(direction) >= 0.0


func _can_follow_up(enemy, target_id: int, excluded: Dictionary) -> bool:
	if not COMBAT.is_target(enemy):
		return false
	var id: int = enemy.get_instance_id()
	return id != target_id and not excluded.has(id)


func _damage_extra(enemy: Node, damage: float) -> void:
	COMBAT.damage_secondary(self, enemy, damage)


func _show_gear_impact(form: int, origin: Vector2, end: Vector2, radius: float, first_awake_hit: bool = false) -> void:
	COMBAT.impact(get_tree().current_scene, form, origin, end, radius, first_awake_hit)
