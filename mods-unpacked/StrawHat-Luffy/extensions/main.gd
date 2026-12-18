extends "res://main.gd"

const STRAWHAT_GEARS = preload("res://mods-unpacked/StrawHat-Luffy/content/gears.gd")
const STRAWHAT_GEAR_HUD = preload("res://mods-unpacked/StrawHat-Luffy/ui/gear_hud.gd")
const STRAWHAT_APPEARANCE = preload("res://mods-unpacked/StrawHat-Luffy/content/gear_appearance.gd")
const STRAWHAT_IMPACT = preload("res://mods-unpacked/StrawHat-Luffy/content/gear_impact.gd")
const STRAWHAT_EQUIPMENT = preload("res://mods-unpacked/StrawHat-Luffy/content/items/battle_equipment.gd")
const STRAWHAT_TRAINING = preload("res://mods-unpacked/StrawHat-Luffy/content/training.gd")
const STRAWHAT_BATTLE_TRAINING = preload("res://mods-unpacked/StrawHat-Luffy/content/battle_training.gd")
const STRAWHAT_BATTLE_VOYAGE = preload("res://mods-unpacked/StrawHat-Luffy/content/battle_voyage.gd")
const STRAWHAT_SWORD = preload("res://mods-unpacked/StrawHat-Luffy/content/zoro/sword_style.gd")
const STRAWHAT_SWORD_BATTLE = preload("res://mods-unpacked/StrawHat-Luffy/content/zoro/sword_battle.gd")
const STRAWHAT_SWORD_HUD = preload("res://mods-unpacked/StrawHat-Luffy/ui/sword_hud.gd")
const STRAWHAT_WEATHER = preload("res://mods-unpacked/StrawHat-Luffy/content/nami/weather.gd")
const STRAWHAT_WEATHER_BATTLE = preload("res://mods-unpacked/StrawHat-Luffy/content/nami/weather_battle.gd")
const STRAWHAT_WEATHER_HUD = preload("res://mods-unpacked/StrawHat-Luffy/ui/weather_hud.gd")
const STRAWHAT_FOOTWORK = preload("res://mods-unpacked/StrawHat-Luffy/content/sanji/footwork.gd")
const STRAWHAT_KICK_BATTLE = preload("res://mods-unpacked/StrawHat-Luffy/content/sanji/kick_battle.gd")
const STRAWHAT_KICK_HUD = preload("res://mods-unpacked/StrawHat-Luffy/ui/kick_hud.gd")
const STRAWHAT_BODY = preload("res://mods-unpacked/StrawHat-Luffy/art/strawhat_body.png")

var _strawhat_hud: Control
var _strawhat_appearance: Node2D
var _strawhat_equipment: Node
var _strawhat_training: Node
var _strawhat_voyage: Node
var _strawhat_role: Node


func _ready() -> void:
	if STRAWHAT_GEARS.can_use_gears(0):
		connect("end_of_the_wave", self, "_finish_strawhat_visuals")
		call_deferred("_install_strawhat_visuals")
	elif STRAWHAT_SWORD.can_use(0):
		_queue_strawhat_role(STRAWHAT_SWORD_BATTLE, STRAWHAT_SWORD_HUD, STRAWHAT_SWORD.NODE, "StrawHatSwordHUD")
	elif STRAWHAT_WEATHER.can_use(0):
		_queue_strawhat_role(STRAWHAT_WEATHER_BATTLE, STRAWHAT_WEATHER_HUD, STRAWHAT_WEATHER.NODE, "StrawHatWeatherHUD")
	elif STRAWHAT_FOOTWORK.can_use(0):
		_queue_strawhat_role(STRAWHAT_KICK_BATTLE, STRAWHAT_KICK_HUD, STRAWHAT_FOOTWORK.NODE, "StrawHatKickHUD")


func _queue_strawhat_role(controller: Script, hud: Script, battle_name: String, hud_name: String) -> void:
	connect("end_of_the_wave", self, "_finish_strawhat_visuals")
	call_deferred("_install_strawhat_role", controller, hud, battle_name, hud_name)


func _install_strawhat_role(controller: Script, hud: Script, battle_name: String, hud_name: String) -> void:
	if _players.empty():
		return
	var player = _players[0]
	player.connect("died", self, "_on_strawhat_player_died")
	var battle = controller.new()
	if not battle.setup(player):
		battle.free()
		return
	_strawhat_role = battle
	battle.name = battle_name
	add_child(battle)
	_strawhat_hud = hud.new()
	_strawhat_hud.name = hud_name
	_strawhat_hud.battle = battle
	$UI.add_child(_strawhat_hud)


func _install_strawhat_visuals() -> void:
	if _players.empty():
		return
	var player = _players[0]
	player.connect("died", self, "_on_strawhat_player_died")
	var equipment = STRAWHAT_EQUIPMENT.new()
	if equipment.prepare(player):
		_strawhat_equipment = equipment
		equipment.name = "StrawHatEquipment"
		add_child(equipment)
	else:
		equipment.free()

	if RunData.strawhat_haki != STRAWHAT_TRAINING.Haki.NONE or RunData.strawhat_crew != STRAWHAT_TRAINING.Crew.NONE:
		_strawhat_training = STRAWHAT_BATTLE_TRAINING.new()
		_strawhat_training.name = "StrawHatBattleTraining"
		_strawhat_training.setup(player)
		add_child(_strawhat_training)


	var route = RunData.strawhat_voyage
	if route.active_on(RunData.current_wave) or route.active_meal(RunData.current_wave) > 0:
		_strawhat_voyage = STRAWHAT_BATTLE_VOYAGE.new()
		_strawhat_voyage.name = "StrawHatBattleVoyage"
		_strawhat_voyage.setup(player)
		add_child(_strawhat_voyage)

	var gears_unlocked: bool = RunData.current_wave > STRAWHAT_GEARS.UNLOCK_AFTER[STRAWHAT_GEARS.Form.SECOND]
	if gears_unlocked or (is_instance_valid(_strawhat_equipment) and _strawhat_equipment.has_status()):
		_strawhat_hud = STRAWHAT_GEAR_HUD.new()
		_strawhat_hud.name = "StrawHatGearHUD"
		_strawhat_hud.equipment = _strawhat_equipment
		_strawhat_hud.training = _strawhat_training
		_strawhat_hud.voyage = _strawhat_voyage
		$UI.add_child(_strawhat_hud)
	if not gears_unlocked:
		return
	var sprite = player.get_node_or_null("Animation/Sprite")
	if sprite == null:
		return
	for child in sprite.get_children():
		if child is Sprite and child.texture == STRAWHAT_BODY:
			_strawhat_appearance = STRAWHAT_APPEARANCE.new()
			_strawhat_appearance.name = "StrawHatGearAppearance"
			child.add_child(_strawhat_appearance)
			break


func on_gold_picked_up(gold: Node, player_index: int) -> void:
	var companion: bool = RunData.strawhat_crew == STRAWHAT_TRAINING.Crew.NAMI and is_instance_valid(_strawhat_training)
	var navigator: bool = is_instance_valid(_strawhat_role) and _strawhat_role.name == STRAWHAT_WEATHER.NODE
	if player_index != 0 or not (companion or navigator):
		.on_gold_picked_up(gold, player_index)
		return
	var before: int = RunData.get_player_gold(0)
	.on_gold_picked_up(gold, player_index)
	var gained: int = RunData.get_player_gold(0) - before
	if navigator:
		_strawhat_role.record_pickup(gained)
	elif companion:
		_strawhat_training.record_materials(gained)


func _on_strawhat_player_died(_player: Node, _args) -> void:
	_finish_strawhat_visuals()


func _finish_strawhat_visuals() -> void:
	RunData.strawhat_close_wave()
	if is_instance_valid(_strawhat_role):
		_strawhat_role.finish()
	if is_instance_valid(_strawhat_training):
		_strawhat_training.finish()
	if is_instance_valid(_strawhat_voyage):
		_strawhat_voyage.finish()
	if is_instance_valid(_strawhat_equipment):
		_strawhat_equipment.finish()
	if is_instance_valid(_strawhat_hud):
		_strawhat_hud.hide()
	if is_instance_valid(_strawhat_appearance):
		_strawhat_appearance.finish()
	get_tree().call_group(STRAWHAT_IMPACT.GROUP, "finish")
