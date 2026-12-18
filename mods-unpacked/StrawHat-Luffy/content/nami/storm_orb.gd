extends "res://projectiles/player_projectile.gd"

const WEATHER = preload("res://mods-unpacked/StrawHat-Luffy/content/nami/weather.gd")


func _on_Hitbox_hit_something(target: Node, amount: int) -> void:
	var source = _hitbox.from
	if (target is Enemy and amount > 0 and is_instance_valid(source) and source is Weapon
			and source.weapon_id == WEATHER.STORM_ID and RunData.strawhat_combat_active()):
		var scene := get_tree().current_scene
		var battle := scene.get_node_or_null(WEATHER.NODE) if is_instance_valid(scene) else null
		if battle != null:
			battle.on_storm_hit(source, target.global_position, _hitbox.damage)
	._on_Hitbox_hit_something(target, amount)


func _draw() -> void:
	var opacity: float = ProgressData.settings.projectile_opacity
	if not RunData.strawhat_reduced_fx:
		draw_colored_polygon(PoolVector2Array([
			Vector2(-28, 0), Vector2(4, -13), Vector2(17, 0), Vector2(4, 13)
		]), Color(0.67, 0.44, 1.0, opacity * 0.43))
	draw_colored_polygon(PoolVector2Array([
		Vector2(-16, 0), Vector2(3, -8), Vector2(14, 0), Vector2(3, 8)
	]), Color(0.76, 0.65, 1.0, opacity))
	draw_line(Vector2(-8, 0), Vector2(8, 0), Color(0.96, 0.9, 1.0, opacity), 3.0, true)
