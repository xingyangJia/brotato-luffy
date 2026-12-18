extends PopupPanel

const TRAINING = preload("res://mods-unpacked/StrawHat-Luffy/content/training.gd")
const TEXT_FONT = preload("res://resources/fonts/actual/base/font_26.tres")

signal back_to_gears
signal choices_confirmed

var _pending := [0, 0]
var _buttons := [{}, {}]
var _group_titles := []
var _committed_styles := []
var _summary: Label
var _confirm: Button
var _back: Button


func _ready() -> void:
	pause_mode = Node.PAUSE_MODE_PROCESS
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("231e23")
	panel.border_color = Color("a77750")
	panel.set_border_width_all(2)
	panel.set_corner_radius_all(12)
	for side in [MARGIN_LEFT, MARGIN_RIGHT, MARGIN_TOP, MARGIN_BOTTOM]:
		panel.set_default_margin(side, 22)
	add_stylebox_override("panel", panel)

	var layout := VBoxContainer.new()
	layout.add_constant_override("separation", 12)
	add_child(layout)
	layout.add_child(_label("STRAWHAT_TRAINING_TITLE", Color("ffd293")))
	layout.add_child(_label("STRAWHAT_TRAINING_LOCK_NOTICE", Color("dfc5b2")))

	var columns := HBoxContainer.new()
	columns.add_constant_override("separation", 20)
	layout.add_child(columns)
	_make_group(columns, 0)
	_make_group(columns, 1)
	_committed_styles = [_committed_style(Color("51384c"), Color("ca93b3")),
		_committed_style(Color("344a43"), Color("90d9b8"))]

	_summary = _label("", Color("bdebd6"))
	layout.add_child(_summary)
	var footer := HBoxContainer.new()
	footer.add_constant_override("separation", 14)
	layout.add_child(footer)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)
	_confirm = Button.new()
	_confirm.name = "ConfirmTraining"
	_confirm.text = tr("STRAWHAT_TRAINING_CONFIRM")
	_confirm.connect("pressed", self, "_apply_choices")
	footer.add_child(_confirm)
	_back = Button.new()
	_back.name = "TrainingBack"
	_back.text = tr("STRAWHAT_TRAINING_BACK")
	_back.connect("pressed", self, "hide")
	footer.add_child(_back)
	connect("popup_hide", self, "_on_popup_hide")
	connect("gui_input", self, "_on_popup_input")
	rect_min_size = layout.get_combined_minimum_size() + Vector2(44.0, 44.0)


func open_choices() -> void:
	_pending = [0, 0]
	_refresh()
	popup_centered()
	for group in _buttons:
		for card in group.values():
			if not card.disabled:
				card.grab_focus()
				return
	_back.grab_focus()


func _make_group(columns: HBoxContainer, index: int) -> void:
	var column := VBoxContainer.new()
	column.rect_min_size.x = 490
	column.add_constant_override("separation", 10)
	columns.add_child(column)
	var title := _label("", Color("ffbd92") if index == 0 else Color("bdecdb"))
	column.add_child(title)
	_group_titles.append(title)
	for id in range(1, 4):
		var row := HBoxContainer.new()
		row.add_constant_override("separation", 10)
		column.add_child(row)
		var icon := TextureRect.new()
		icon.rect_min_size = Vector2(58, 58)
		icon.expand = true
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture = TRAINING.icon(index == 0, id)
		row.add_child(icon)

		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(words)
		var key := TRAINING.name_key(index == 0, id)
		var card := Button.new()
		card.name = ("Haki" if index == 0 else "Crew") + str(id)
		card.text = tr(key)
		card.toggle_mode = true
		card.connect("pressed", self, "_pick", [index, id])
		words.add_child(card)
		_buttons[index][id] = card
		var description := _label(key + "_DESC", Color("e1cfc5"))
		description.autowrap = true
		description.rect_min_size.x = 410
		words.add_child(description)


func _label(key: String, tint: Color) -> Label:
	var label := Label.new()
	label.add_font_override("font", TEXT_FONT)
	label.text = tr(key) if not key.empty() else ""
	label.modulate = tint
	return label


func _committed_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	return style


func _pick(group: int, id: int) -> void:
	if not RunData.strawhat_can_choose_training(group == 0):
		return
	_pending[group] = id if _pending[group] != id else 0
	_refresh()


func _apply_choices() -> void:
	var saved := false
	for group in range(2):
		if _pending[group] > 0 and RunData.strawhat_choose_training(group == 0, _pending[group]):
			saved = true
	if saved:
		RunData.strawhat_save_training_choice()
		emit_signal("choices_confirmed")
	_pending = [0, 0]
	_refresh()
	_back.grab_focus()


func _refresh() -> void:
	for group in range(2):
		var haki := group == 0
		var chosen: int = RunData.strawhat_haki if haki else RunData.strawhat_crew
		var can_pick: bool = RunData.strawhat_can_choose_training(haki)
		var after := TRAINING.HAKI_AFTER if haki else TRAINING.CREW_AFTER
		var name_text := tr("STRAWHAT_HAKI_GROUP" if haki else "STRAWHAT_CREW_GROUP")
		if chosen > 0:
			name_text += "  ·  " + tr(TRAINING.name_key(haki, chosen))
		elif not can_pick:
			name_text += "  ·  " + (tr("STRAWHAT_GEAR_LOCKED") % after)
		_group_titles[group].text = name_text
		for id in _buttons[group]:
			var card: Button = _buttons[group][id]
			card.disabled = not can_pick
			card.set_pressed_no_signal(id == _pending[group] or id == chosen)
			if id == chosen:
				card.add_stylebox_override("disabled", _committed_styles[group])
				card.add_color_override("font_color_disabled", Color("ffe4ee") if haki else Color("d9ffec"))
			card.focus_neighbour_left = NodePath("")
			card.focus_neighbour_right = NodePath("")
	_confirm.disabled = _pending[0] == 0 and _pending[1] == 0
	_update_focus_links()
	_summary.text = TRAINING.crew_summary(RunData.strawhat_crew, RunData.strawhat_crew_damage, RunData.strawhat_crew_healing)
	_summary.visible = not _summary.text.empty()


func _update_focus_links() -> void:
	var both_open: bool = not _buttons[0][1].disabled and not _buttons[1][1].disabled
	for group in range(2):
		for id in range(1, 4):
			var card: Button = _buttons[group][id]
			if card.disabled:
				continue
			if id < 3:
				card.focus_neighbour_bottom = card.get_path_to(_buttons[group][id + 1])
			else:
				card.focus_neighbour_bottom = card.get_path_to(_back if _confirm.disabled else _confirm)
			if id > 1:
				card.focus_neighbour_top = card.get_path_to(_buttons[group][id - 1])
			if both_open and group == 0:
				card.focus_neighbour_right = card.get_path_to(_buttons[1][id])
			elif both_open and group == 1:
				card.focus_neighbour_left = card.get_path_to(_buttons[0][id])
	if not _confirm.disabled:
		_confirm.focus_neighbour_right = _confirm.get_path_to(_back)
		_back.focus_neighbour_left = _back.get_path_to(_confirm)


func _on_popup_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().set_input_as_handled()
		hide()


func _on_popup_hide() -> void:
	emit_signal("back_to_gears")
