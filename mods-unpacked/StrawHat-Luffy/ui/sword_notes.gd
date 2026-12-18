extends "res://mods-unpacked/StrawHat-Luffy/ui/equipment_notes.gd"


func _init() -> void:
	title_key = "ZORO_BOARD"
	panel_name = "StrawHatSwordNotes"
	weapon_keys = ["ZORO_SWIFT", "ZORO_HEAVY"]
	icons = [
		preload("res://mods-unpacked/StrawHat-Luffy/art/zoro_swift_icon.png"),
		preload("res://mods-unpacked/StrawHat-Luffy/art/zoro_heavy_icon.png"),
	]
	colors = [Color("8ee9c1"), Color("ffd59c")]
