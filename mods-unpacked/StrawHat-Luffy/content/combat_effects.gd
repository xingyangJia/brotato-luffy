extends Reference

const IMPACT = preload("res://mods-unpacked/StrawHat-Luffy/content/gear_impact.gd")
const DAMAGE_ARGS = preload("res://entities/units/unit/take_damage_args.gd")
const GEARS = preload("res://mods-unpacked/StrawHat-Luffy/content/gears.gd")
const RECENT_IMPACTS = "strawhat_recent_impacts"
const MERGE_FRAMES = 5
const MERGE_DISTANCE_SQUARED = 18.0 * 18.0


static func is_target(enemy) -> bool:
	return is_instance_valid(enemy) and enemy.is_inside_tree() and enemy.visible and enemy.current_stats.health > 0


static func damage_secondary(weapon: Node, enemy: Node, damage: float, show_feedback: bool = false) -> void:
	var args = DAMAGE_ARGS.new(weapon.player_index)
	args.from = weapon
	args.hide_feedback = not show_feedback
	enemy.take_damage(max(1, int(round(damage))), args)


static func slow_percent(enemy: Node, fraction: float, duration: float) -> void:
	var reduction := int(round(max(0.0, enemy.get_move_speed()) * fraction))
	if reduction == 0:
		return
	var limit: float = enemy.decaying_bonus_speed - reduction
	enemy.add_decaying_speed(-reduction, true, duration)
	# The native cap uses base speed, while the reduction uses current speed.
	enemy.decaying_bonus_speed = min(enemy.decaying_bonus_speed, limit)


static func impact(scene: Node, form: int, origin: Vector2, end: Vector2, radius: float, first_hit: bool = false) -> void:
	var layer := _layer(scene)
	if layer == null:
		return
	var local_origin := layer.to_local(origin)
	var local_end := layer.to_local(end)
	if form >= GEARS.Form.THIRD and not _track_impact(layer, form, local_origin, local_end, radius, first_hit):
		return
	var effect = IMPACT.new()
	effect.setup(form, local_origin, local_end, radius, RunData.strawhat_reduced_fx, first_hit)
	layer.add_child(effect)


static func _track_impact(layer: Node2D, form: int, origin: Vector2, end: Vector2, radius: float, first_hit: bool) -> bool:
	if not layer.has_meta(RECENT_IMPACTS):
		layer.set_meta(RECENT_IMPACTS, [])
	var recent: Array = layer.get_meta(RECENT_IMPACTS)
	var frame: int = Engine.get_physics_frames()
	while not recent.empty() and frame - recent[0].frame >= MERGE_FRAMES:
		recent.pop_front()
	# Keep separate landings and follow-up paths visible when several weapons hit on the same frame.
	if not first_hit:
		for spark in recent:
			if (spark.form == form and spark.radius == radius
				and origin.distance_squared_to(spark.origin) <= MERGE_DISTANCE_SQUARED
				and end.distance_squared_to(spark.end) <= MERGE_DISTANCE_SQUARED):
				return false
	recent.append({"frame": frame, "form": form, "origin": origin, "end": end, "radius": radius})
	return true


static func trail(scene: Node, style: int, origin: Vector2, end: Vector2, accent: Color, radius: float = 0.0) -> void:
	var layer := _layer(scene)
	if layer == null:
		return
	var effect = IMPACT.new()
	effect.setup_trail(style, layer.to_local(origin), layer.to_local(end), accent, radius, RunData.strawhat_reduced_fx)
	layer.add_child(effect)


static func _layer(scene: Node) -> Node2D:
	if not is_instance_valid(scene) or not RunData.strawhat_combat_active():
		return null
	return scene.get_node_or_null("Effects") as Node2D
