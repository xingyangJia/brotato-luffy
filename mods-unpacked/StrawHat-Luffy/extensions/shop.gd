extends "res://ui/menus/shop/shop.gd"

const GEARS = preload("res://mods-unpacked/StrawHat-Luffy/content/gears.gd")
const VOYAGE = preload("res://mods-unpacked/StrawHat-Luffy/content/voyage.gd")
const GEAR_SELECTOR = preload("res://mods-unpacked/StrawHat-Luffy/ui/gear_selector.gd")
const SWORD_STYLE = preload("res://mods-unpacked/StrawHat-Luffy/content/zoro/sword_style.gd")
const SWORD_NOTES = preload("res://mods-unpacked/StrawHat-Luffy/ui/sword_notes.gd")

const WEATHER = preload("res://mods-unpacked/StrawHat-Luffy/content/nami/weather.gd")
const WEATHER_NOTES = preload("res://mods-unpacked/StrawHat-Luffy/ui/weather_notes.gd")

const FOOTWORK = preload("res://mods-unpacked/StrawHat-Luffy/content/sanji/footwork.gd")
const KICK_NOTES = preload("res://mods-unpacked/StrawHat-Luffy/ui/kick_notes.gd")


func _ready() -> void:
	if GEARS.can_use_gears(0):
		call_deferred("_add_strawhat_shop_control", GEAR_SELECTOR, "StrawHatGearButton")
	elif SWORD_STYLE.can_use(0):
		call_deferred("_add_strawhat_shop_control", SWORD_NOTES, "StrawHatSwordButton")
	elif WEATHER.can_use(0):
		call_deferred("_add_strawhat_shop_control", WEATHER_NOTES, "StrawHatWeatherButton")
	elif FOOTWORK.can_use(0):
		call_deferred("_add_strawhat_shop_control", KICK_NOTES, "StrawHatKickButton")


func _add_strawhat_shop_control(script: Script, button_name: String) -> void:
	var header = get_node("Content/MarginContainer/HBoxContainer/VBoxContainer/HBoxContainer")
	var reroll: Button = header.get_node("RerollButton")
	var selector = script.new()
	selector.name = button_name
	selector.theme = reroll.theme
	header.add_child(selector)
	header.move_child(selector, reroll.get_index())
	selector.focus_neighbour_right = selector.get_path_to(reroll)
	var previous_left = reroll.get_node_or_null(reroll.focus_neighbour_left)
	if previous_left != null and previous_left != selector:
		selector.focus_neighbour_left = selector.get_path_to(previous_left)
	reroll.focus_neighbour_left = reroll.get_path_to(selector)


func strawhat_book_voyage(id: int) -> bool:
	var wave: int = RunData.current_wave
	var route = RunData.strawhat_voyage
	if not _strawhat_voyage_shop_open() or not route.can_book(id, wave):
		return false
	var prizes: Array = ItemService.strawhat_voyage_prizes(wave, 2) if id == VOYAGE.Job.ESCORT else []
	if not route.book(id, wave, prizes):
		return false
	_strawhat_save_voyage_shop()
	return true


func strawhat_voyage_claim(choice: int = 0) -> bool:
	var route = RunData.strawhat_voyage
	if not _strawhat_voyage_shop_open() or not route.can_claim(RunData.current_wave):
		return false
	var item: ItemData
	if route.job == VOYAGE.Job.ESCORT:
		if choice < 0 or choice >= route.escort_prizes.size():
			return false
		item = strawhat_voyage_item(route.escort_prizes[choice])
		if item == null:
			return false
	route.result = VOYAGE.Result.CLAIMED
	if route.job == VOYAGE.Job.BREAKOUT and not _strawhat_voyage_directed_reroll():
		route.result = VOYAGE.Result.WON
		return false
	match route.job:
		VOYAGE.Job.HUNT:
			RunData.add_gold(VOYAGE.HUNT_REWARD, 0)
		VOYAGE.Job.ESCORT:
			_strawhat_voyage_grant(item)
		VOYAGE.Job.BLOCKADE:
			RunData.add_gold(VOYAGE.BLOCKADE_REWARD, 0)
	_strawhat_save_voyage_shop()
	return true


func strawhat_voyage_buy_meal(choice: int) -> bool:
	var route = RunData.strawhat_voyage
	if not _strawhat_voyage_shop_open() or not route.can_buy_meal(RunData.current_wave) or not choice in [1, 2, 3]:
		return false
	var cost: int = VOYAGE.MEAL_COST[choice]
	if RunData.get_player_gold(0) < cost:
		return false
	route.begin_meal(choice, RunData.current_wave)
	RunData.remove_gold(cost, 0)
	_strawhat_save_voyage_shop()
	return true


func strawhat_voyage_peek_treasure() -> bool:
	var route = RunData.strawhat_voyage
	if not _strawhat_voyage_shop_open() or not route.can_peek(RunData.current_wave) or RunData.get_player_gold(0) < VOYAGE.TREASURE_PEEK:
		return false
	var cargo: Array = ItemService.strawhat_voyage_prizes(RunData.current_wave, 1)
	if cargo.empty():
		return false
	route.reveal_treasure(RunData.current_wave, cargo[0])
	RunData.remove_gold(VOYAGE.TREASURE_PEEK, 0)
	_strawhat_save_voyage_shop()
	return true


func strawhat_voyage_buy_treasure() -> bool:
	var route = RunData.strawhat_voyage
	if (not _strawhat_voyage_shop_open() or route.treasure_wave != RunData.current_wave
		or route.treasure_bought or RunData.get_player_gold(0) < VOYAGE.TREASURE_BUY):
		return false
	var item := strawhat_voyage_item(route.treasure_item)
	if item == null:
		return false
	route.treasure_bought = true
	RunData.remove_gold(VOYAGE.TREASURE_BUY, 0)
	_strawhat_voyage_grant(item)
	_strawhat_save_voyage_shop()
	return true


func strawhat_voyage_item(id: String) -> ItemData:
	for item in ItemService.items:
		if item.my_id == id and item is ItemData:
			return item
	return null


func strawhat_voyage_can_reroll() -> bool:
	return _strawhat_voyage_open_slot() >= 0


func _strawhat_voyage_shop_open() -> bool:
	return (get_tree().current_scene == self and RunData.current_wave >= VOYAGE.START_AFTER
		and not RunData.wave_in_progress and GEARS.can_use_gears(0))


func _strawhat_save_voyage_shop() -> void:
	ProgressData.save_run_state(_shop_items, _reroll_count, _paid_reroll_count,
		_initial_free_rerolls, _free_rerolls, _item_steals)


func _strawhat_voyage_grant(item: ItemData) -> void:
	RunData.add_item(item, 0)
	_update_stats(0)
	_get_gear_container(0).set_items_data(RunData.get_player_items_ref(0).duplicate())
	# Refresh the previews in place, keeping sold slots, locks and prices intact.
	for card in _strawhat_voyage_slots():
		if card.active and card.item_data != null:
			card._item_description.set_item(card.item_data, 0)


func _strawhat_voyage_slots() -> Array:
	var cards := []
	for child in _get_shop_items_container(0).get_children():
		if child.has_method("set_shop_item"):
			cards.append(child)
	return cards


func _strawhat_voyage_open_slot() -> int:
	var cards := _strawhat_voyage_slots()
	for index in range(cards.size()):
		if not cards[index].locked:
			return index
	return -1


func _strawhat_voyage_weapon(min_tier: int) -> WeaponData:
	var character: CharacterData = RunData.get_player_character(0)
	for equipped in RunData.get_player_weapons_ref(0):
		for starter in character.starting_weapons:
			if starter.weapon_id != equipped.weapon_id:
				continue
			# Start at the boosted tier and still require a legal merge when full.
			var candidate: WeaponData = starter
			while candidate != null:
				if candidate.tier >= min_tier and RunData.can_take_weapon(candidate, 0):
					return candidate
				candidate = candidate.upgrades_into
	return null


func _strawhat_voyage_directed_reroll() -> bool:
	if not strawhat_voyage_can_reroll():
		return false
	# Each entry is [item ID hash, tier increase]. The native roll consumes one.
	var boosts: Array = RunData.get_player_effects(0)[Keys.increase_tier_on_reroll_hash]
	var tier_bonus := 0 if boosts.empty() else int(boosts[0][1])
	var guided: Resource = _strawhat_voyage_weapon(tier_bonus)
	if guided == null:
		var rewards: Array = ItemService.strawhat_voyage_prizes(RunData.current_wave, 1, tier_bonus)
		if not rewards.empty():
			guided = strawhat_voyage_item(rewards[0])
	if guided == null:
		return false

	var previous_count: int = _reroll_count[0]
	# The shop consumes its sold-out bonus first. In that case this credit
	# remains available and is saved with the other regular free rerolls.
	_free_rerolls[0] += 1
	_reroll_price[0] = 0
	_on_RerollButton_pressed(0)
	if _reroll_count[0] == previous_count:
		_free_rerolls[0] -= 1
		set_reroll_button_price(0)
		return false
	# The native reroll moves locked cards to the front of the new offers.
	var index := _strawhat_voyage_open_slot()
	if index < 0 or index >= _shop_items[0].size():
		return false
	_shop_items[0][index] = [guided, RunData.current_wave]
	var slot: Node = _strawhat_voyage_slots()[index]
	slot.set_shop_item(guided, RunData.current_wave)
	_refresh_currency_dependent_buttons(0)
	return true
