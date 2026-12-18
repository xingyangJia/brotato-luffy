extends "res://mods-unpacked/StrawHat-Luffy/ui/equipment_notes.gd"


func _init() -> void:
	title_key = "NAMI_BOARD"
	panel_name = "StrawHatWeatherNotes"
	weapon_keys = ["NAMI_STORM", "NAMI_WIND"]
	icons = [
		preload("res://mods-unpacked/StrawHat-Luffy/art/nami_storm_icon.png"),
		preload("res://mods-unpacked/StrawHat-Luffy/art/nami_wind_icon.png"),
	]
	colors = [Color("dac0ff"), Color("8eead0")]
