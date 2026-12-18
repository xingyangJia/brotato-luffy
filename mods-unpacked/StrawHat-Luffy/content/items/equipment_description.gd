extends "res://items/global/effect.gd"


func get_text(_first = null, _second = null) -> String:
	return tr(text_key)


func apply(_player_index: int) -> void:
	pass


func unapply(_player_index: int) -> void:
	pass
