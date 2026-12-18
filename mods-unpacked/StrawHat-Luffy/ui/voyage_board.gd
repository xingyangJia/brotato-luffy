extends PopupPanel

const VOYAGE = preload("res://mods-unpacked/StrawHat-Luffy/content/voyage.gd")
const TEXT_FONT = preload("res://resources/fonts/actual/base/font_26.tres")
const PAPER = Color("e5e6de")
const GOLD = Color("f4c489")
const SEA = Color("a5e5dd")

signal back_to_gears

var shop: Node
var _layout: VBoxContainer
var _wallet: Label
var _job_status: Label
var _jobs := {}
var _job_hints := {}
var _reward_row: HBoxContainer
var _reward_a: Button
var _reward_b: Button
var _meals := {}
var _meal_status: Label
var _treasure_status: Label
var _treasure_button: Button
var _badge: Label
var _badge_icon: TextureRect
var _notice: Label
var _back: Button


func _ready() -> void:
	pause_mode = Node.PAUSE_MODE_PROCESS
	var parchment := StyleBoxFlat.new()
	parchment.bg_color = Color("1b282c")
	parchment.border_color = Color("658f89")
	parchment.set_border_width_all(2)
	parchment.set_corner_radius_all(12)
	for side in [MARGIN_LEFT, MARGIN_TOP, MARGIN_RIGHT, MARGIN_BOTTOM]:
		parchment.set_default_margin(side, 20)
	add_stylebox_override("panel", parchment)
	_layout = VBoxContainer.new()
	_layout.add_constant_override("separation", 10)
	add_child(_layout)

	var heading := HBoxContainer.new()
	_layout.add_child(heading)
	var title := _label(tr("VOYAGE_TITLE"), GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	_wallet = _label("", GOLD)
	heading.add_child(_wallet)

	var columns := HBoxContainer.new()
	columns.add_constant_override("separation", 26)
	_layout.add_child(columns)
	var left := _column(columns, 505, tr("VOYAGE_CONTRACTS"))
	var right := _column(columns, 478, tr("VOYAGE_EVENTS"))
	_build_jobs(left)
	_build_events(right)

	var footer := HBoxContainer.new()
	_layout.add_child(footer)
	_notice = _label("", GOLD)
	_notice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(_notice)
	_back = _button("BackFromVoyage", tr("STRAWHAT_TRAINING_BACK"), footer)
	_back.connect("pressed", self, "hide")
	connect("popup_hide", self, "_on_hidden")
	connect("gui_input", self, "_on_input")


func open_board() -> void:
	_notice.text = ""
	_refresh()
	popup_centered()
	_focus_available()


func _column(parent: Container, width: int, title: String) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.rect_min_size.x = width
	column.add_constant_override("separation", 6)
	parent.add_child(column)
	column.add_child(_label(title, SEA))
	return column


func _build_jobs(column: VBoxContainer) -> void:
	_job_status = _label("", GOLD, 480.0)
	column.add_child(_job_status)
	for id in range(VOYAGE.Job.HUNT, VOYAGE.Job.BLOCKADE + 1):
		var words := _icon_row(column, VOYAGE.JOB_ART[id])
		var line := HBoxContainer.new()
		words.add_child(line)
		var name_label := _label(tr(VOYAGE.JOB_KEYS[id]), PAPER)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(name_label)
		var action := _button("Book%d" % id, tr("VOYAGE_ACCEPT"), line)
		action.connect("pressed", self, "_book", [id])
		_jobs[id] = action
		var detail := _label(tr(VOYAGE.JOB_KEYS[id] + "_DESC"), PAPER, 435.0)
		words.add_child(detail)
		_job_hints[id] = detail

	_reward_row = HBoxContainer.new()
	column.add_child(_reward_row)
	_reward_a = _button("RewardA", "", _reward_row)
	_reward_b = _button("RewardB", "", _reward_row)
	_reward_a.connect("pressed", self, "_claim", [0])
	_reward_b.connect("pressed", self, "_claim", [1])


func _build_events(column: VBoxContainer) -> void:
	var food := _icon_row(column, "meal")
	food.add_child(_label(tr("VOYAGE_MEALS"), GOLD))
	_meal_status = _label("", PAPER, 398.0)
	food.add_child(_meal_status)
	for meal in range(VOYAGE.Meal.RECOVERY, VOYAGE.Meal.HEAVY + 1):
		var key: String = VOYAGE.MEAL_KEYS[meal]
		var action := _button("Meal%d" % meal, tr("VOYAGE_COST") % [tr(key), VOYAGE.MEAL_COST[meal]], food)
		action.connect("pressed", self, "_meal", [meal])
		_meals[meal] = action
		food.add_child(_label(tr(key + "_DESC"), PAPER, 398.0))

	column.add_child(HSeparator.new())
	var cargo := _icon_row(column, "treasure")
	cargo.add_child(_label(tr("VOYAGE_TREASURE"), GOLD))
	_treasure_status = _label("", PAPER, 398.0)
	cargo.add_child(_treasure_status)
	_treasure_button = _button("CargoAction", "", cargo)
	_treasure_button.connect("pressed", self, "_cargo")
	var distinction := HBoxContainer.new()
	column.add_child(distinction)
	_badge_icon = TextureRect.new()
	_badge_icon.texture = VOYAGE.icon("blockade")
	_badge_icon.rect_min_size = Vector2(32.0, 32.0)
	_badge_icon.expand = true
	_badge_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	distinction.add_child(_badge_icon)
	_badge = _label("", SEA, 425.0)
	distinction.add_child(_badge)


func _icon_row(parent: VBoxContainer, icon: String) -> VBoxContainer:
	var row := HBoxContainer.new()
	row.add_constant_override("separation", 9)
	parent.add_child(row)
	var sprite := TextureRect.new()
	sprite.rect_min_size = Vector2(53.0, 53.0)
	sprite.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	sprite.expand = true
	sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sprite.texture = VOYAGE.icon(icon)
	row.add_child(sprite)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_constant_override("separation", 3)
	row.add_child(words)
	return words


func _label(value: String, tint: Color, wrap: float = 0.0) -> Label:
	var label := Label.new()
	label.add_font_override("font", TEXT_FONT)
	label.text = value
	label.modulate = tint
	if wrap > 0.0:
		label.autowrap = true
		label.rect_min_size.x = wrap
	return label


func _button(id: String, title: String, parent: Container) -> Button:
	var action := Button.new()
	action.name = id
	action.text = title
	action.add_font_override("font", TEXT_FONT)
	action.rect_min_size.y = 36.0
	parent.add_child(action)
	return action


func _refresh() -> void:
	var route = RunData.strawhat_voyage
	var wave: int = RunData.current_wave
	var wallet: int = RunData.get_player_gold(0)
	_wallet.text = tr("VOYAGE_MATERIALS") % wallet
	_job_status.text = _contract_status(route)
	for id in _jobs:
		_jobs[id].disabled = not route.can_book(id, wave)
	_job_hints[VOYAGE.Job.BLOCKADE].text = (tr("STRAWHAT_GEAR_LOCKED") % VOYAGE.BLOCKADE_AFTER
		if wave < VOYAGE.BLOCKADE_AFTER else tr("VOYAGE_BLOCKADE_DESC"))
	_refresh_reward(route, wave)
	_refresh_events(route, wave, wallet)
	_badge_icon.visible = VOYAGE.badge_unlocked()
	_badge.text = tr("VOYAGE_BADGE_WON") if _badge_icon.visible else tr("VOYAGE_BADGE_LOCKED")
	rect_min_size = _layout.get_combined_minimum_size() + Vector2(40.0, 40.0)


func _contract_status(route: Reference) -> String:
	var title := tr(VOYAGE.JOB_KEYS[route.job])
	match route.result:
		VOYAGE.Result.BOOKED:
			return tr("VOYAGE_BOOKED") % [title, route.job_wave]
		VOYAGE.Result.WON:
			return tr("VOYAGE_WON") % title
		VOYAGE.Result.LOST:
			return tr("VOYAGE_LOST") % title
		VOYAGE.Result.CLAIMED:
			return tr("VOYAGE_CLAIMED") % title
	return tr("VOYAGE_JOBS_OPEN")


func _refresh_reward(route: Reference, wave: int) -> void:
	_reward_row.visible = route.can_claim(wave)
	_reward_b.hide()
	_reward_a.disabled = false
	if not _reward_row.visible:
		return
	match route.job:
		VOYAGE.Job.ESCORT:
			for index in range(2):
				var card := _reward_a if index == 0 else _reward_b
				var item: ItemData = shop.strawhat_voyage_item(route.escort_prizes[index])
				card.visible = item != null
				if item != null:
					card.text = tr("VOYAGE_CLAIM_ITEM") % tr(item.name)
		VOYAGE.Job.BREAKOUT:
			_reward_a.disabled = not shop.strawhat_voyage_can_reroll()
			_reward_a.text = tr("VOYAGE_DIRECT_REFRESH") if not _reward_a.disabled else tr("VOYAGE_UNLOCK_A_SLOT")
		_:
			var amount := VOYAGE.BLOCKADE_REWARD if route.job == VOYAGE.Job.BLOCKADE else VOYAGE.HUNT_REWARD
			_reward_a.text = tr("VOYAGE_CLAIM_MATERIALS") % amount


func _refresh_events(route: Reference, wave: int, wallet: int) -> void:
	_meal_status.text = tr("VOYAGE_MEALS_DESC")
	if wave < VOYAGE.EVENTS_AFTER:
		_meal_status.text = tr("STRAWHAT_GEAR_LOCKED") % VOYAGE.EVENTS_AFTER
	elif route.meal_last > wave:
		_meal_status.text = tr("VOYAGE_MEAL_ACTIVE") % [tr(VOYAGE.MEAL_KEYS[route.meal]), route.meal_last]
	for meal in _meals:
		_meals[meal].disabled = not route.can_buy_meal(wave) or wallet < VOYAGE.MEAL_COST[meal]

	var revealed: bool = route.treasure_wave == wave
	_treasure_status.text = tr("VOYAGE_TREASURE_LIMIT") % [VOYAGE.TREASURE_PEEK, VOYAGE.TREASURE_BUY, VOYAGE.TREASURE_PEEK + VOYAGE.TREASURE_BUY]
	_treasure_button.text = tr("VOYAGE_TREASURE_PEEK") % VOYAGE.TREASURE_PEEK
	_treasure_button.disabled = not route.can_peek(wave) or wallet < VOYAGE.TREASURE_PEEK
	if revealed:
		var item: ItemData = shop.strawhat_voyage_item(route.treasure_item)
		if item != null:
			_treasure_status.text = tr("VOYAGE_TREASURE_DETAILS") % tr(item.name)
		_treasure_button.text = tr("VOYAGE_TREASURE_BOUGHT") if route.treasure_bought else tr("VOYAGE_TREASURE_BUY") % VOYAGE.TREASURE_BUY
		_treasure_button.disabled = item == null or route.treasure_bought or wallet < VOYAGE.TREASURE_BUY


func _focus_available() -> void:
	var candidates := [_reward_a, _reward_b]
	candidates.append_array(_jobs.values())
	candidates.append_array(_meals.values())
	candidates.append(_treasure_button)
	candidates.append(_back)
	for action in candidates:
		if action.is_visible_in_tree() and not action.disabled:
			action.grab_focus()
			return


func _show_result(ok: bool) -> void:
	_notice.text = "" if ok else tr("VOYAGE_NO_TRANSACTION")
	_refresh()
	_focus_available()


func _book(id: int) -> void:
	_show_result(shop.strawhat_book_voyage(id))


func _claim(choice: int) -> void:
	_show_result(shop.strawhat_voyage_claim(choice))


func _meal(choice: int) -> void:
	_show_result(shop.strawhat_voyage_buy_meal(choice))


func _cargo() -> void:
	if RunData.strawhat_voyage.treasure_wave == RunData.current_wave:
		_show_result(shop.strawhat_voyage_buy_treasure())
	else:
		_show_result(shop.strawhat_voyage_peek_treasure())


func _on_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().set_input_as_handled()
		hide()


func _on_hidden() -> void:
	emit_signal("back_to_gears")
