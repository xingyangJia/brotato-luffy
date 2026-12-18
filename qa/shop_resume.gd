extends Node

# Load as a test Mod after StrawHat-Luffy, with an isolated profile.
# Run twice per form (STRAWHAT_TEST_FORM=3 or 4), keeping the first run's save.
const GEARS = preload("res://mods-unpacked/StrawHat-Luffy/content/gears.gd")
const VOYAGE = preload("res://mods-unpacked/StrawHat-Luffy/content/voyage.gd")
const KEY = "strawhat_luffy_gears"
var failures := 0


func _ready() -> void:
	pause_mode = Node.PAUSE_MODE_PROCESS
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	print("SHOP QA ", "PASS " if ok else "FAIL ", message)
	if not ok:
		failures += 1


func _frames(count: int):
	for _i in range(count):
		yield(get_tree(), "idle_frame")


func _shop(tiers: Array = [0]):
	RunData.reset()
	seed(218352)
	for character in ItemService.characters:
		if character.my_id == GEARS.CHARACTER_ID:
			RunData.add_character(character, 0)
			for index in range(tiers.size()):
				var weapon = character.starting_weapons[index % character.starting_weapons.size()]
				for _tier in range(tiers[index]):
					weapon = weapon.upgrades_into
				RunData.add_weapon(weapon, 0)
			break
	RunData.current_wave = 15
	RunData.add_gold(1000 - RunData.get_player_gold(0), 0)
	ProgressData.save_run_state()
	get_tree().change_scene(RunData.get_shop_scene_path())
	yield(_frames(24), "completed")
	return get_tree().current_scene


func _buy(card):
	card.focus_buy_button()
	yield(_frames(1), "completed")
	var buy: Button = card._button
	buy.emit_signal("button_down" if buy.get_signal_connection_list("pressed").empty() else "pressed")
	yield(_frames(5), "completed")


func _win_breakout():
	var route = RunData.strawhat_voyage
	route.book(VOYAGE.Job.BREAKOUT, 14, [])
	route.resolve(15, true)
	return route


func _test_locks(mask: int, buy_first: bool = false):
	var shop = yield(_shop(), "completed")
	var route = _win_breakout()
	var slots = shop._strawhat_voyage_slots()
	var expected := []
	for i in range(slots.size()):
		if mask & (1 << i):
			slots[i]._on_LockButton_toggled(true)
			expected.append(slots[i].item_data.my_id)
	if buy_first:
		yield(_buy(slots[0]), "completed")
		_check(RunData.get_player_gold(0) < 1000, "bought one offer before reroll")
	var wallet: int = RunData.get_player_gold(0)
	var count: int = shop._reroll_count[0]
	var free: int = shop._free_rerolls[0]
	var claimed: bool = shop.strawhat_voyage_claim()
	yield(_frames(5), "completed")
	if mask == 15:
		_check(not claimed and route.can_claim(15) and shop._reroll_count[0] == count, "all locked preserves reward")
		return
	var locked := []
	var guided := false
	var synced := true
	slots = shop._strawhat_voyage_slots()
	for i in range(slots.size()):
		var id: String = slots[i].item_data.my_id
		if slots[i].locked:
			locked.append(id)
		elif id == RunData.get_player_weapons_ref(0)[0].my_id:
			guided = true
		synced = synced and shop._shop_items[0][i][0].my_id == id
	expected.sort()
	locked.sort()
	_check(claimed and not shop.strawhat_voyage_claim() and guided and synced and locked == expected
		and RunData.get_player_gold(0) == wallet and shop._free_rerolls[0] == free and shop._reroll_count[0] == count + 1,
		"mask %d expected %s actual %s guided %s" % [mask, expected, locked, guided])


func _test_sold_out(resume: bool):
	var shop = yield(_shop(), "completed")
	var price: int = shop._reroll_price[0]
	_win_breakout()
	for card in shop._strawhat_voyage_slots():
		yield(_buy(card), "completed")
	var wallet: int = RunData.get_player_gold(0)
	_check(shop._shop_items[0].empty() and shop._has_bonus_free_reroll[0], "sold out earns a bonus refresh")
	_check(shop.strawhat_voyage_claim() and not shop.strawhat_voyage_claim(), "guided refresh claimed once")
	if resume:
		shop = yield(_continue_shop(), "completed")
	_check(shop._reroll_price[0] == 0 and shop._reroll_count[0] == 1 and not shop.strawhat_voyage_claim(),
		"bonus remains available, Continue=%s" % resume)
	shop._on_RerollButton_pressed(0)
	yield(_frames(5), "completed")
	_check(RunData.get_player_gold(0) == wallet and shop._reroll_count[0] == 2
		and shop._paid_reroll_count[0] == 0 and shop._reroll_price[0] == price,
		"both refreshes free, no price increase, Continue=%s" % resume)


func _test_full_inventory(tier: int):
	var shop = yield(_shop([tier, tier, tier, tier, tier, tier]), "completed")
	_win_breakout()
	_check(shop.strawhat_voyage_claim(), "claim with six tier %d weapons" % (tier + 1))
	var card = shop._strawhat_voyage_slots()[0]
	var offer = card.item_data
	if tier == 3:
		_check(offer is ItemData, "no possible merge gives an item")
		return
	var first = RunData.get_player_weapons_ref(0)[0]
	var valid: bool = offer is WeaponData and offer.my_id == first.my_id and RunData.can_take_weapon(offer, 0)
	_check(valid, "guided offer can merge at tier %d" % (tier + 1))
	if not valid:
		return
	var upgraded_id: String = offer.upgrades_into.my_id
	yield(_buy(card), "completed")
	var weapons: Array = RunData.get_player_weapons_ref(0)
	var merged := false
	for weapon in weapons:
		if weapon.my_id == upgraded_id:
			merged = true
	_check(weapons.size() == 6 and merged, "buying the offer merges to " + upgraded_id)


func _set_offer(shop, index: int, item: Resource) -> void:
	shop._shop_items[0][index] = [item, 15]
	shop._strawhat_voyage_slots()[index].set_shop_item(item, 15)


func _test_voyage_bans():
	var shop = yield(_shop([3, 3, 3, 3, 3, 3]), "completed")
	# Replay the same draw after banning it. The pool can differ between DLC sets.
	var draw_seed := 114
	seed(draw_seed)
	var id: String = ItemService.strawhat_voyage_prizes(15, 1)[0]
	_set_offer(shop, 0, shop.strawhat_voyage_item(id))
	shop._strawhat_voyage_slots()[0].ban_item()
	yield(_frames(5), "completed")
	var banned: Array = RunData.get_player_banned_items(0)
	_check(banned.size() == 1 and banned[0].my_id == id, "native shop banned " + id)
	var route = _win_breakout()
	seed(draw_seed)
	_check(shop.strawhat_voyage_peek_treasure() and route.treasure_item != id, "cargo excludes banned item")
	seed(draw_seed)
	_check(shop.strawhat_voyage_claim() and shop._strawhat_voyage_slots()[0].item_data.my_id != id,
		"guided fallback excludes banned item")
	seed(draw_seed)
	_check(shop.strawhat_book_voyage(VOYAGE.Job.ESCORT) and route.escort_prizes.size() == 2
		and not id in route.escort_prizes and route.escort_prizes[0] != route.escort_prizes[1],
		"escort offers two distinct non-banned prizes")
	var cargo: String = route.treasure_item
	var prizes: Array = route.escort_prizes.duplicate()
	shop = yield(_continue_shop(), "completed")
	route = RunData.strawhat_voyage
	seed(draw_seed)
	_check(route.treasure_item == cargo and route.escort_prizes == prizes
		and not id in ItemService.strawhat_voyage_prizes(15, 2), "Continue keeps offers and filters new draws")


func _test_goldfish():
	var shop = yield(_shop(), "completed")
	var route = _win_breakout()
	route.reveal_treasure(15, "item_goldfish")
	_check(shop.strawhat_voyage_buy_treasure(), "buy Goldfish from cargo")
	RunData.add_item(shop.strawhat_voyage_item("item_goldfish"), 0)
	var slots = shop._strawhat_voyage_slots()
	for card in slots:
		card._on_LockButton_toggled(true)
	_check(not shop.strawhat_voyage_claim() and route.can_claim(15)
		and RunData.get_player_effects(0)[Keys.increase_tier_on_reroll_hash].size() == 2,
		"all locked preserves both Goldfish and the refresh")
	slots[0]._on_LockButton_toggled(false)
	var wallet: int = RunData.get_player_gold(0)
	var upgraded: String = RunData.get_player_weapons_ref(0)[0].upgrades_into.my_id
	_check(shop.strawhat_voyage_claim() and slots[3].item_data.my_id == upgraded and not slots[3].locked
		and RunData.get_player_gold(0) == wallet and shop._paid_reroll_count[0] == 0
		and RunData.get_player_effects(0)[Keys.increase_tier_on_reroll_hash].size() == 1,
		"Goldfish boosts only the unlocked guided weapon to tier II and consumes one charge")
	shop = yield(_continue_shop(), "completed")
	_check(shop._strawhat_voyage_slots()[3].item_data.my_id == upgraded and not shop.strawhat_voyage_claim()
		and RunData.get_player_effects(0)[Keys.increase_tier_on_reroll_hash].size() == 1,
		"Continue preserves the tier II offer and one remaining Goldfish")


func _test_goldfish_full(tier: int):
	var shop = yield(_shop([tier, tier, tier, tier, tier, tier]), "completed")
	_win_breakout()
	RunData.add_item(shop.strawhat_voyage_item("item_goldfish"), 0)
	_check(shop.strawhat_voyage_claim(), "Goldfish refresh with six tier %d weapons" % (tier + 1))
	var offer = shop._strawhat_voyage_slots()[0].item_data
	if tier == 1:
		_check(offer is WeaponData and offer.tier == 1 and RunData.can_take_weapon(offer, 0),
			"boosted weapon is a legal tier II merge")
	else:
		_check(offer is ItemData and offer.tier == 3, "no eligible boosted weapon gives a tier IV item")


func _test_voyage_display(escort: bool):
	var shop = yield(_shop(), "completed")
	var slots = shop._strawhat_voyage_slots()
	# The sold item must not change damage before the reward is granted.
	_set_offer(shop, 0, shop.strawhat_voyage_item("item_leather_vest"))
	var card = slots[3]
	var pistol = RunData.get_player_character(0).starting_weapons[0].upgrades_into.upgrades_into
	_set_offer(shop, 3, pistol)
	card._on_LockButton_toggled(true)
	yield(_buy(slots[0]), "completed")
	var price: int = card.value
	var before: String = card._item_description.get_weapon_stats().bbcode_text
	var route = RunData.strawhat_voyage
	var id := "item_glass_cannon"
	if escort:
		route.book(VOYAGE.Job.ESCORT, 14, [id, "item_alien_magic"])
		route.resolve(15, true)
		_check(shop.strawhat_voyage_claim(), "claim escort item")
	else:
		route.reveal_treasure(15, id)
		_check(shop.strawhat_voyage_buy_treasure(), "buy revealed cargo")
	yield(_frames(5), "completed")
	var items = shop._get_gear_container(0).items_container
	var shown := false
	for index in range(items.get_element_count()):
		if items.get_element(index).item.my_id == id:
			shown = true
	_check(shown, "inventory shows reward immediately, escort=%s" % escort)
	var after: String = card._item_description.get_weapon_stats().bbcode_text
	_check("28[/color]" in before and "35[/color]" in after, "damage preview updates from 28 to 35, escort=%s" % escort)
	_check(not slots[0].active and card.active and card.locked and card.item_data == pistol
		and card.value == price and shop._shop_items[0].size() == 3, "sold and locked offers unchanged")


func _depart(form: int, other: int):
	var shop = yield(_shop(), "completed")
	shop._strawhat_voyage_slots()[3]._on_LockButton_toggled(true)
	shop.strawhat_book_voyage(VOYAGE.Job.HUNT)
	var gear = shop.find_node("StrawHatGearButton", true, false)
	for choice in [other, GEARS.Form.BASE, form]:
		gear._open()
		gear._options[choice].emit_signal("pressed")
		var saved = ProgressData.saved_run_state.get(KEY, [0, 0])
		_check(saved == [choice, 0] and RunData.strawhat_fourth_form == 0, "can revise choice %d before departure" % choice)
	shop._on_GoButton_pressed(0)
	yield(_frames(150), "completed")
	var state: Dictionary = ProgressData.saved_run_state
	_check(RunData.wave_in_progress and RunData.current_wave == 16 and RunData.strawhat_fourth_form == form
		and state.current_wave == 15 and state.get(KEY) == [form, form], "first departure locks the shop checkpoint")


func _find_continue(node: Node):
	if node.has_method("_on_ContinueButton_pressed"):
		return node
	for child in node.get_children():
		var result = _find_continue(child)
		if result != null:
			return result
	return null


func _continue_shop():
	get_tree().change_scene(MenuData.title_screen_scene)
	yield(_frames(60), "completed")
	_find_continue(get_tree().current_scene)._on_ContinueButton_pressed()
	yield(_frames(100), "completed")
	return get_tree().current_scene


func _resume(form: int, other: int):
	var shop = yield(_continue_shop(), "completed")
	var gear = shop.find_node("StrawHatGearButton", true, false)
	gear._open()
	RunData.strawhat_select_form(other)
	_check(RunData.strawhat_form == form and RunData.strawhat_fourth_form == form
		and not gear._options.has(other), "Continue blocks the alternate branch")
	_check(RunData.current_wave == 15 and RunData.get_player_gold(0) == 1000
		and RunData.strawhat_voyage.active_on(16) and RunData.locked_shop_items[0].size() == 1,
		"Continue preserves wave, materials, contract and lock")
	gear._options[GEARS.Form.BASE].emit_signal("pressed")
	_check(ProgressData.saved_run_state.get(KEY) == [0, form], "base form keeps branch locked")


func _run() -> void:
	yield(get_tree(), "idle_frame")
	var form := int(OS.get_environment("STRAWHAT_TEST_FORM"))
	if not GEARS.is_fourth_form(form):
		form = GEARS.Form.BOUNDMAN
	var other: int = GEARS.Form.SNAKEMAN if form == GEARS.Form.BOUNDMAN else GEARS.Form.BOUNDMAN
	if ProgressData.saved_run_state.get("has_run_state", false):
		yield(_resume(form, other), "completed")
	else:
		for mask in range(16):
			yield(_test_locks(mask), "completed")
		yield(_test_locks(8, true), "completed")
		for tier in [1, 2, 3]:
			yield(_test_full_inventory(tier), "completed")
		yield(_test_voyage_bans(), "completed")
		yield(_test_goldfish(), "completed")
		for tier in [0, 1, 3]:
			yield(_test_goldfish_full(tier), "completed")
		for flag in [false, true]:
			yield(_test_voyage_display(flag), "completed")
			yield(_test_sold_out(flag), "completed")
		yield(_depart(form, other), "completed")
	print("SHOP QA RESULT ", failures)
	get_tree().quit(0 if failures == 0 else 1)
