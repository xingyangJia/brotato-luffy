extends "res://mods-unpacked/StrawHat-Luffy/ui/equipment_notes.gd"


func _init() -> void:
	title_key = "SANJI_BOARD"
	panel_name = "StrawHatKickNotes"
	weapon_keys = ["SANJI_RUSH", "SANJI_TURN"]
	icons = [
		preload("res://mods-unpacked/StrawHat-Luffy/art/sanji_rush_icon.png"),
		preload("res://mods-unpacked/StrawHat-Luffy/art/sanji_turn_icon.png"),
	]
	colors = [Color("ffc383"), Color("ceb6ff")]
