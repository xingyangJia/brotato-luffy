extends "res://singletons/item_service.gd"

const CATALOG = preload("res://mods-unpacked/StrawHat-Luffy/content/catalog.gd")
const CRATE_WEAPON_CHANCE = 0.15

var _registered := false
var _exclusive_owners := {}
var _exclusive_resources := []
var _unlocked_exclusives := []


func init_dlc_content() -> void:
	if not _registered:
		_register_content()
	.init_dlc_content()


func _register_content() -> void:
	_registered = true
	var entries := CATALOG.entries()
	var starters := {}
	for entry in entries.weapons:
		_register_equipment(entry, base_game_item_set.weapons)
		var first: WeaponData = entry.resources[0]
		starters[first.weapon_id] = first
	for entry in entries.items:
		_register_equipment(entry, base_game_item_set.items)
	for entry in entries.characters:
		var character: CharacterData = entry.resource
		character.starting_weapons = []
		for family in entry.starter_families:
			character.starting_weapons.append(starters[family])
		base_game_item_set.characters.append(character)
	invalidate_characters_cache()
	invalidate_weapons_cache()
	invalidate_items_cache()


func _register_equipment(entry: Dictionary, destination: Array) -> void:
	destination.append_array(entry.resources)
	if entry.owners.empty():
		return
	for resource in entry.resources:
		_exclusive_owners[resource.my_id] = entry.owners
		_exclusive_resources.append(resource)


func init_unlocked_pool() -> void:
	.init_unlocked_pool()
	_unlocked_exclusives.clear()
	for item in _exclusive_resources:
		var type: int = TierData.WEAPONS if item is WeaponData else TierData.ITEMS
		var tier: Array = _tiers_data[item.tier]
		if tier[type].has(item):
			_unlocked_exclusives.append(item)
		tier[type].erase(item)
		# The native last-resort draw reads this combined list.
		tier[TierData.ALL_ITEMS].erase(item)


func update_pools(pool: Array, backup_pool: Array, player_index: int, item_tier: int, type: int) -> void:
	.update_pools(pool, backup_pool, player_index, item_tier, type)
	var character = RunData.get_player_character(player_index)
	if character == null:
		return
	for item in _unlocked_exclusives:
		var item_type: int = TierData.WEAPONS if item is WeaponData else TierData.ITEMS
		if item.tier == item_tier and (type == item_type or type == TierData.ALL_ITEMS) and character.my_id in _exclusive_owners[item.my_id]:
			pool.append(item)
			backup_pool.append(item)


func strawhat_voyage_prizes(wave: int, count: int, tier_bonus: int = 0) -> Array:
	var base_tier := 2 if wave >= 12 else 1
	var tier: int = clamp(base_tier + tier_bonus, 0, 3)
	var available: Array = _tiers_data[tier][TierData.ITEMS]
	# Compare IDs because a saved ban may reference a different resource instance.
	var banned := {}
	for item in RunData.get_player_banned_items(0):
		if item is ItemData:
			banned[item.my_id] = true
	var pool := []
	for item in available:
		if item is ItemData and item.max_nb < 0 and not banned.has(item.my_id):
			pool.append(item.my_id)
	if pool.size() < count:
		return []
	var prizes := []
	for _i in range(count):
		var index := randi() % pool.size()
		prizes.append(pool[index])
		pool.remove(index)
	return prizes


func process_item_box(consumable_data: ConsumableData, wave: int, player_index: int) -> ItemParentData:
	var loot: ItemParentData = .process_item_box(consumable_data, wave, player_index)
	var character = RunData.get_player_character(player_index)
	if not loot is ItemData or character == null:
		return loot
	var candidates := []
	for item in _unlocked_exclusives:
		if item is WeaponData and item.tier == loot.tier and character.my_id in _exclusive_owners[item.my_id] and RunData.can_take_weapon(item, player_index):
			candidates.append(item)
	if candidates.empty() or not Utils.get_chance_success(CRATE_WEAPON_CHANCE):
		return loot
	return apply_item_effect_modifications(candidates[randi() % candidates.size()], player_index)
