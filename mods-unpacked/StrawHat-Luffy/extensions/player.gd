extends "res://entities/units/player/player.gd"

const EQUIPMENT = preload("res://mods-unpacked/StrawHat-Luffy/content/items/battle_equipment.gd")
const TRAINING = preload("res://mods-unpacked/StrawHat-Luffy/content/training.gd")
const VOYAGE = preload("res://mods-unpacked/StrawHat-Luffy/content/voyage.gd")
const SWORD_STYLE = preload("res://mods-unpacked/StrawHat-Luffy/content/zoro/sword_style.gd")
const STRAWHAT_FRUIT = preload("res://items/consumables/fruit/fruit_data.tres")


func get_move_speed() -> float:
	var speed: float = .get_move_speed()
	if RunData.strawhat_cape_active:
		speed *= EQUIPMENT.CAPE_SPEED_MULTIPLIER
	if RunData.strawhat_observation_boost:
		speed *= TRAINING.OBSERVATION_SPEED
	if RunData.strawhat_voyage_quick:
		speed *= VOYAGE.MEAL_SPEED
	if RunData.strawhat_sword_step:
		speed *= SWORD_STYLE.SWIFT_SPEED
	return speed


func _on_hurt(hitbox: Area2D) -> void:
	if RunData.strawhat_haki == TRAINING.Haki.OBSERVATION:
		var scene := get_tree().current_scene
		var training := scene.get_node_or_null("StrawHatBattleTraining") if is_instance_valid(scene) else null
		if training != null:
			training.note_projectile_contact(hitbox)
	._on_hurt(hitbox)


func can_attract_consumable_data(data: ConsumableData) -> bool:
	var equipment := _strawhat_bento(data)
	return (equipment != null and equipment.can_store_fruit()) or .can_attract_consumable_data(data)


func on_consumable_picked_up(data: ConsumableData) -> void:
	var equipment := _strawhat_bento(data)
	if equipment != null:
		equipment.store_fruit()
	.on_consumable_picked_up(data)


func _strawhat_bento(data: ConsumableData) -> Node:
	if data == null or data.my_id != STRAWHAT_FRUIT.my_id:
		return null
	var scene = get_tree().current_scene
	return scene.get_node_or_null("StrawHatEquipment") if is_instance_valid(scene) else null
