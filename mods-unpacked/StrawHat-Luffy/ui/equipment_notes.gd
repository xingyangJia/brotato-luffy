extends Button

const FONT = preload("res://resources/fonts/actual/base/font_26.tres")
var title_key: String
var weapon_keys: Array
var icons: Array
var colors: Array
var panel_name: String

var _popup: PopupPanel
var _close: Button


func _ready() -> void:
	text = tr(title_key)
	rect_min_size.x = 150.0
	connect("pressed", self, "_open")


func _open() -> void:
	if _popup == null:
		_build()
	_popup.popup_centered()
	_close.grab_focus()


func _build() -> void:
	_popup = PopupPanel.new()
	_popup.name = panel_name
	_popup.pause_mode = Node.PAUSE_MODE_PROCESS
	var style := StyleBoxFlat.new()
	style.bg_color = Color("1b2b2a")
	style.border_color = Color("6f9487")
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	for edge in [MARGIN_LEFT, MARGIN_TOP, MARGIN_RIGHT, MARGIN_BOTTOM]:
		style.set_default_margin(edge, 20)
	_popup.add_stylebox_override("panel", style)
	add_child(_popup)
	_popup.connect("popup_hide", self, "grab_focus", [], CONNECT_DEFERRED)
	_popup.connect("gui_input", self, "_on_popup_input")

	var layout := VBoxContainer.new()
	layout.add_constant_override("separation", 14)
	_popup.add_child(layout)
	layout.add_child(_label(tr(title_key), Color("f3d49e")))
	for index in range(weapon_keys.size()):
		var line := HBoxContainer.new()
		line.add_constant_override("separation", 13)
		layout.add_child(line)
		var art := TextureRect.new()
		art.rect_min_size = Vector2(74.0, 74.0)
		art.texture = icons[index]
		art.expand = true
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		line.add_child(art)
		var column := VBoxContainer.new()
		line.add_child(column)
		column.add_child(_label(tr(weapon_keys[index]), colors[index]))
		var desc := _label(tr(weapon_keys[index] + "_DESC"), Color("e4e9dd"))
		desc.rect_min_size.x = 560.0
		desc.autowrap = true
		column.add_child(desc)

	var row := HBoxContainer.new()
	layout.add_child(row)
	var effects := CheckButton.new()
	effects.name = "ReducedEffects"
	effects.text = tr("STRAWHAT_REDUCED_FX")
	effects.pressed = RunData.strawhat_reduced_fx
	effects.connect("toggled", RunData, "strawhat_set_reduced_fx")
	row.add_child(effects)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	_close = Button.new()
	_close.text = tr("STRAWHAT_GEAR_CLOSE")
	_close.connect("pressed", _popup, "hide")
	row.add_child(_close)
	_popup.rect_min_size = layout.get_combined_minimum_size() + Vector2(40.0, 40.0)


func _on_popup_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().set_input_as_handled()
		_popup.hide()


func _label(value: String, tint: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_font_override("font", FONT)
	label.modulate = tint
	return label
