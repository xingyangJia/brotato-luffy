extends "res://weapons/melee/melee_weapon.gd"

const FOOTWORK = preload("res://mods-unpacked/StrawHat-Luffy/content/sanji/footwork.gd")

export(int, "Rush", "Turn") var kick_style: int = FOOTWORK.Style.RUSH

var _battle: Node
var _last_primary := -1


func _ready() -> void:
	if FOOTWORK.can_use(player_index):
		_hitbox.connect("hit_something", self, "_on_kick_hit")


func _on_kick_hit(target: Node, dealt: int) -> void:
	if not target is Enemy or dealt <= 0 or not RunData.strawhat_combat_active():
		return
	var attack_id: int = _hitbox.player_attack_id
	if attack_id == _last_primary:
		return
	if not is_instance_valid(_battle):
		var scene := get_tree().current_scene
		_battle = scene.get_node_or_null(FOOTWORK.NODE) if is_instance_valid(scene) else null
	if _battle != null:
		_last_primary = attack_id
		_battle.on_primary(self, target, _hitbox.damage)
