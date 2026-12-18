extends "res://weapons/melee/melee_weapon.gd"

const WEATHER = preload("res://mods-unpacked/StrawHat-Luffy/content/nami/weather.gd")

var _battle: Node
var _last_hit := -1


func _ready() -> void:
	if WEATHER.can_use(player_index):
		_hitbox.connect("hit_something", self, "_on_tide_hit")


func _on_tide_hit(target: Node, amount: int) -> void:
	if not target is Enemy or amount <= 0 or not RunData.strawhat_combat_active():
		return
	var swing: int = _hitbox.player_attack_id
	if swing == _last_hit:
		return
	_last_hit = swing
	if not is_instance_valid(_battle):
		var scene := get_tree().current_scene
		_battle = scene.get_node_or_null(WEATHER.NODE) if is_instance_valid(scene) else null
	if is_instance_valid(_battle):
		_battle.on_wind_hit()
