extends Node

const MOD_DIR = "res://mods-unpacked/StrawHat-Luffy/"
const PLAYER_TEST_PATH = "res://tests/partial_doubles/pd_player.gd"

const NAMES = preload("res://mods-unpacked/StrawHat-Luffy/localization/text.gd").NAMES
const VOYAGE_NAMES = preload("res://mods-unpacked/StrawHat-Luffy/localization/voyage_text.gd").NAMES
const ZORO_NAMES = preload("res://mods-unpacked/StrawHat-Luffy/localization/zoro_text.gd").NAMES

const NAMI_NAMES = preload("res://mods-unpacked/StrawHat-Luffy/localization/nami_text.gd").NAMES

const SANJI_NAMES = preload("res://mods-unpacked/StrawHat-Luffy/localization/sanji_text.gd").NAMES

var _translations := []
var _player_test_class := {}
var _player_test_index := -1


func _init() -> void:
	_skip_missing_player_test()
	ModLoaderMod.install_script_extension(MOD_DIR + "extensions/item_service.gd")
	ModLoaderMod.install_script_extension(MOD_DIR + "extensions/run_data.gd")
	ModLoaderMod.install_script_extension(MOD_DIR + "extensions/shop.gd")
	ModLoaderMod.install_script_extension(MOD_DIR + "extensions/main.gd")
	ModLoaderMod.install_script_extension(MOD_DIR + "extensions/player.gd")
	ModLoaderMod.install_script_extension(MOD_DIR + "extensions/end_run.gd")


func _skip_missing_player_test() -> void:
	# Brotato 1.2.0.3 lists this unshipped test class. ModLoader 6.3 reloads
	# every Player subclass when installing extensions, before _ready().
	if ResourceLoader.exists(PLAYER_TEST_PATH):
		return
	var classes: Array = ProjectSettings.get_setting("_global_script_classes").duplicate()
	for i in range(classes.size()):
		if classes[i].path == PLAYER_TEST_PATH and classes[i].base == "Player":
			_player_test_index = i
			_player_test_class = classes[i]
			classes.remove(i)
			ProjectSettings.set_setting("_global_script_classes", classes)
			return


func _restore_player_test_class() -> void:
	if _player_test_index < 0:
		return
	var classes: Array = ProjectSettings.get_setting("_global_script_classes").duplicate()
	for entry in classes:
		if entry.path == PLAYER_TEST_PATH or entry.class == _player_test_class.class:
			return
	classes.insert(min(_player_test_index, classes.size()), _player_test_class)
	ProjectSettings.set_setting("_global_script_classes", classes)


func _ready() -> void:
	_restore_player_test_class()
	RunData.strawhat_load_fx_settings()
	for locale in NAMES:
		var translation := Translation.new()
		translation.locale = locale
		for table in [NAMES, VOYAGE_NAMES, ZORO_NAMES, NAMI_NAMES, SANJI_NAMES]:
			for key in table[locale]:
				translation.add_message(key, table[locale][key])
		TranslationServer.add_translation(translation)
		_translations.append(translation)


func _exit_tree() -> void:
	for translation in _translations:
		TranslationServer.remove_translation(translation)
