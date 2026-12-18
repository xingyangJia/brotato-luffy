extends Button

const GEARS = preload("res://mods-unpacked/StrawHat-Luffy/content/gears.gd")
const EQUIPMENT = preload("res://mods-unpacked/StrawHat-Luffy/content/items/battle_equipment.gd")
const IDS = preload("res://mods-unpacked/StrawHat-Luffy/content/catalog_ids.gd")
const TRAINING = preload("res://mods-unpacked/StrawHat-Luffy/content/training.gd")
const TRAINING_SELECTOR = preload("res://mods-unpacked/StrawHat-Luffy/ui/training_selector.gd")
const VOYAGE = preload("res://mods-unpacked/StrawHat-Luffy/content/voyage.gd")
const VOYAGE_BOARD = preload("res://mods-unpacked/StrawHat-Luffy/ui/voyage_board.gd")
const DESCRIPTION_FONT = preload("res://resources/fonts/actual/base/font_26.tres")
const DESCRIPTION_WIDTH = 650.0

var _popup: PopupPanel
var _options := {}
var _close: Button
var _chart_label: Label
var _training: PopupPanel
var _training_button: Button
var _voyage: PopupPanel
var _voyage_button: Button


func _ready() -> void:
	connect("pressed", self, "_open")
	rect_min_size = Vector2(190.0, 0.0)
	_refresh_text()


func _open() -> void:
	if _popup == null:
		_build_popup()
	_chart_label.visible = RunData.strawhat_has_item(IDS.CHART)
	_chart_label.text = tr("STRAWHAT_CHART_PROGRESS") % [RunData.strawhat_chart_regions, EQUIPMENT.CHART_SECTORS, RunData.strawhat_chart_reward]
	_popup.rect_min_size = _chart_label.get_parent().get_combined_minimum_size() + Vector2(48.0, 48.0)
	_popup.popup_centered()
	_options.get(RunData.strawhat_form, _close).grab_focus()


func _build_popup() -> void:
	_popup = PopupPanel.new()
	_popup.name = "StrawHatGearMenu"
	_popup.pause_mode = Node.PAUSE_MODE_PROCESS
	var style := StyleBoxFlat.new()
	style.bg_color = Color("24201e")
	style.border_color = Color("ab784b")
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	for side in [MARGIN_LEFT, MARGIN_TOP, MARGIN_RIGHT, MARGIN_BOTTOM]:
		style.set_default_margin(side, 24)
	_popup.add_stylebox_override("panel", style)
	add_child(_popup)
	_popup.connect("popup_hide", self, "grab_focus")

	var list := VBoxContainer.new()
	list.add_constant_override("separation", 14)
	_popup.add_child(list)
	var title := Label.new()
	title.text = tr("STRAWHAT_GEAR_MENU_TITLE")
	title.modulate = Color("ffd58e")
	var heading := HBoxContainer.new()
	list.add_child(heading)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	if RunData.current_wave >= TRAINING.HAKI_AFTER:
		_training_button = Button.new()
		_training_button.name = "TrainingButton"
		_training_button.text = tr("STRAWHAT_TRAINING_TITLE")
		_training_button.connect("pressed", self, "_open_training")
		heading.add_child(_training_button)
	if RunData.current_wave >= VOYAGE.START_AFTER:
		_voyage_button = Button.new()
		_voyage_button.name = "VoyageButton"
		_voyage_button.text = tr("VOYAGE_TITLE")
		_voyage_button.connect("pressed", self, "_open_voyage")
		heading.add_child(_voyage_button)

	for form in GEARS.SHOP_FORMS:
		if GEARS.is_fourth_form(form) and RunData.strawhat_fourth_form != GEARS.Form.BASE and RunData.strawhat_fourth_form != form:
			continue
		_add_option(list, form)
	var first: Button = _options[GEARS.Form.BASE]
	var heading_action: Button = _training_button if is_instance_valid(_training_button) else _voyage_button
	if is_instance_valid(heading_action):
		first.focus_neighbour_top = first.get_path_to(heading_action)
		heading_action.focus_neighbour_bottom = heading_action.get_path_to(first)
	if is_instance_valid(_training_button) and is_instance_valid(_voyage_button):
		_training_button.focus_neighbour_right = _training_button.get_path_to(_voyage_button)
		_voyage_button.focus_neighbour_left = _voyage_button.get_path_to(_training_button)
		_voyage_button.focus_neighbour_bottom = _voyage_button.get_path_to(first)

	var awakening := Label.new()
	awakening.add_font_override("font", DESCRIPTION_FONT)
	awakening.autowrap = true
	awakening.rect_size.x = DESCRIPTION_WIDTH + 270.0
	awakening.text = (tr("STRAWHAT_GEAR_FIFTH_DESC") if RunData.get_next_wave() > GEARS.UNLOCK_AFTER[GEARS.Form.FIFTH]
		else tr("STRAWHAT_GEAR_FIFTH_LOCKED") % GEARS.UNLOCK_AFTER[GEARS.Form.FIFTH])
	awakening.modulate = Color("e9c69e")
	list.add_child(awakening)

	_chart_label = Label.new()
	_chart_label.add_font_override("font", DESCRIPTION_FONT)
	_chart_label.modulate = Color("bfe5cf")
	_chart_label.hide()
	list.add_child(_chart_label)

	var footer := HBoxContainer.new()
	list.add_child(footer)
	var effects := CheckButton.new()
	effects.name = "ReducedEffects"
	effects.text = tr("STRAWHAT_REDUCED_FX")
	effects.pressed = RunData.strawhat_reduced_fx
	effects.connect("toggled", RunData, "strawhat_set_reduced_fx")
	footer.add_child(effects)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)
	_close = Button.new()
	_close.text = tr("STRAWHAT_GEAR_CLOSE")
	_close.size_flags_horizontal = Control.SIZE_SHRINK_END
	_close.connect("pressed", _popup, "hide")
	footer.add_child(_close)
	effects.focus_neighbour_right = effects.get_path_to(_close)
	_close.focus_neighbour_left = _close.get_path_to(effects)

	var last := first
	for form in GEARS.SHOP_FORMS:
		var option: Button = _options.get(form)
		if option != null and option != first and not option.disabled:
			last.focus_neighbour_bottom = last.get_path_to(option)
			option.focus_neighbour_top = option.get_path_to(last)
			last = option
	last.focus_neighbour_bottom = last.get_path_to(effects)
	effects.focus_neighbour_top = effects.get_path_to(last)
	_close.focus_neighbour_top = _close.get_path_to(last)
	_popup.rect_min_size = list.get_combined_minimum_size() + Vector2(48.0, 48.0)


func _open_training() -> void:
	if _training == null:
		_training = TRAINING_SELECTOR.new()
		_training.name = "StrawHatTraining"
		add_child(_training)
		_training.connect("back_to_gears", self, "_back_from_training")
		_training.connect("choices_confirmed", self, "_refresh_text")
	_popup.hide()
	_training.open_choices()


func _back_from_training() -> void:
	if not is_inside_tree() or not is_visible_in_tree():
		return
	_refresh_text()
	_popup.popup_centered()
	_training_button.grab_focus()


func _open_voyage() -> void:
	if _voyage == null:
		_voyage = VOYAGE_BOARD.new()
		_voyage.name = "StrawHatVoyageBoard"
		_voyage.shop = get_tree().current_scene
		add_child(_voyage)
		_voyage.connect("back_to_gears", self, "_back_from_voyage", [], CONNECT_DEFERRED)
	_popup.hide()
	_voyage.open_board()


func _back_from_voyage() -> void:
	if not is_inside_tree() or not is_visible_in_tree() or get_tree().current_scene != _voyage.shop:
		return
	_popup.popup_centered()
	_voyage_button.grab_focus()


func _add_option(list: VBoxContainer, form: int) -> void:
	var row := HBoxContainer.new()
	row.add_constant_override("separation", 18)
	list.add_child(row)
	var button := Button.new()
	button.name = "Form%d" % form
	button.text = tr(GEARS.LABELS[form])
	button.rect_min_size = Vector2(255.0, 45.0)
	button.disabled = not GEARS.can_select(form, RunData.current_wave, RunData.strawhat_fourth_form)
	button.connect("pressed", self, "_choose_form", [form])
	_options[form] = button
	row.add_child(button)
	var description := Label.new()
	description.add_font_override("font", DESCRIPTION_FONT)
	description.autowrap = true
	description.rect_min_size.x = DESCRIPTION_WIDTH
	description.rect_size.x = DESCRIPTION_WIDTH
	description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	description.text = (tr("STRAWHAT_GEAR_LOCKED") % GEARS.UNLOCK_AFTER[form] if button.disabled
		else tr(GEARS.LABELS[form] + "_DESC"))
	row.add_child(description)


func _choose_form(form: int) -> void:
	RunData.strawhat_select_form(form)
	_refresh_text()
	_popup.hide()


func _refresh_text() -> void:
	text = tr("STRAWHAT_GEAR_NEXT") % tr(GEARS.LABELS[RunData.strawhat_form])
	if RunData.strawhat_can_choose_training(true) or RunData.strawhat_can_choose_training(false):
		text += "  •"
