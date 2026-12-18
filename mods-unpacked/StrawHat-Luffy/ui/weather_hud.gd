extends PanelContainer

const WEATHER = preload("res://mods-unpacked/StrawHat-Luffy/content/nami/weather.gd")
const FONT = preload("res://resources/fonts/actual/base/font_26.tres")
const COMPASS = preload("res://mods-unpacked/StrawHat-Luffy/art/nami_compass_icon.png")
const STORM = Color("ddc4ff")
const WIND = Color("9af0d7")
const GOLD = Color("ffdb96")

var battle: Node
var _storm_label: Label
var _storm_meter: ProgressBar
var _wind_label: Label
var _wind_meter: ProgressBar
var _ledger: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_margins_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	margin_left = -302.0
	margin_right = -26.0
	margin_top = 24.0

	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.09, 0.12, 0.16, 0.92)
	panel.set_corner_radius_all(8)
	for edge in [MARGIN_LEFT, MARGIN_TOP, MARGIN_RIGHT, MARGIN_BOTTOM]:
		panel.set_default_margin(edge, 10)
	add_stylebox_override("panel", panel)

	var layout := VBoxContainer.new()
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layout)
	var heading := HBoxContainer.new()
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var compass := TextureRect.new()
	compass.texture = COMPASS
	compass.expand = true
	compass.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	compass.rect_min_size = Vector2(28.0, 28.0)
	compass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading.add_child(compass)
	heading.add_child(_label(tr("NAMI_BOARD"), GOLD))
	layout.add_child(heading)

	if battle.has_storm:
		_storm_label = _label("", STORM)
		layout.add_child(_storm_label)
		_storm_meter = _meter(layout, STORM)
	if battle.has_wind:
		_wind_label = _label("", WIND)
		layout.add_child(_wind_label)
		_wind_meter = _meter(layout, WIND)
		_ledger = _label("", GOLD)
		layout.add_child(_ledger)
	_refresh()


func _process(_delta: float) -> void:
	if is_instance_valid(battle):
		_refresh()


func _refresh() -> void:
	if _storm_label != null:
		var remaining: float = battle.storm_remaining()
		var status := tr("NAMI_STORM_READY")
		if battle.storm_pending():
			status = tr("NAMI_STORM_FORECAST")
		elif remaining > 0.0:
			status = tr("NAMI_STORM_COOLING") % remaining
		_update_label(_storm_label, status)
		_storm_meter.value = battle.storm_charge() * 100.0
	if _wind_label != null:
		var remaining: float = battle.wind_remaining()
		var status: String
		if battle.wind_total >= battle.wind_wave_limit:
			status = tr("NAMI_WIND_MAX")
		elif remaining > 0.0:
			var available: int = min(WEATHER.WIND_FIELD_LIMIT - battle.wind_paid, battle.wind_wave_limit - battle.wind_total)
			status = tr("NAMI_WIND_ACTIVE") % [remaining, available]
		elif battle.pickups == WEATHER.WIND_PICKUPS:
			status = tr("NAMI_WIND_READY")
		else:
			status = tr("NAMI_WIND_CHARGE") % [battle.pickups, WEATHER.WIND_PICKUPS]
		_update_label(_wind_label, status)
		_wind_meter.value = battle.wind_charge() * 100.0
		_update_label(_ledger, tr("NAMI_WIND_EARNED") % [battle.wind_total, battle.wind_wave_limit])


func _meter(layout: VBoxContainer, tint: Color) -> ProgressBar:
	var meter := ProgressBar.new()
	meter.rect_min_size = Vector2(252.0, 6.0)
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.percent_visible = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = tint
	fill.set_corner_radius_all(2)
	var bed := StyleBoxFlat.new()
	bed.bg_color = Color("374752")
	bed.set_corner_radius_all(2)
	meter.add_stylebox_override("fg", fill)
	meter.add_stylebox_override("bg", bed)
	layout.add_child(meter)
	return meter


func _label(text: String, tint: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.modulate = tint
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_font_override("font", FONT)
	return label


func _update_label(label: Label, text: String) -> void:
	if label.text != text:
		label.text = text
