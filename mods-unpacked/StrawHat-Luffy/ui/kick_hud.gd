extends PanelContainer

const FOOTWORK = preload("res://mods-unpacked/StrawHat-Luffy/content/sanji/footwork.gd")
const FONT = preload("res://resources/fonts/actual/base/font_26.tres")
const BADGE = preload("res://mods-unpacked/StrawHat-Luffy/art/sanji_combo_icon.png")
const AMBER = Color("ffc383")
const VIOLET = Color("d6c0ff")

var battle: Node
var _rush_label: Label
var _rush_meter: ProgressBar
var _turn_label: Label
var _turn_meter: ProgressBar


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_margins_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	margin_left = -324.0
	margin_right = -26.0
	margin_top = 24.0

	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.13, 0.10, 0.17, 0.92)
	panel.set_corner_radius_all(8)
	for edge in [MARGIN_LEFT, MARGIN_TOP, MARGIN_RIGHT, MARGIN_BOTTOM]:
		panel.set_default_margin(edge, 10)
	add_stylebox_override("panel", panel)

	var layout := VBoxContainer.new()
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layout)
	var title := HBoxContainer.new()
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge := TextureRect.new()
	badge.texture = BADGE
	badge.rect_min_size = Vector2(27.0, 27.0)
	badge.expand = true
	badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_child(badge)
	var heading := _label(Color("f9e6c1"))
	heading.text = tr("SANJI_BOARD")
	title.add_child(heading)
	layout.add_child(title)

	if battle.equipped[FOOTWORK.Style.RUSH]:
		_rush_label = _label(AMBER)
		layout.add_child(_rush_label)
		_rush_meter = _meter(layout, AMBER)
	if battle.equipped[FOOTWORK.Style.TURN]:
		_turn_label = _label(VIOLET)
		layout.add_child(_turn_label)
		_turn_meter = _meter(layout, VIOLET)
	_refresh()


func _process(_delta: float) -> void:
	if is_instance_valid(battle):
		_refresh()


func _refresh() -> void:
	if _rush_label != null:
		var time_left: float = battle.rush_time_left()
		var caption := tr("SANJI_HUD_RUSH") % [battle.rush_hits, FOOTWORK.RUSH_HITS]
		if time_left > 0.0:
			caption = tr("SANJI_HUD_CHAIN") % [battle.rush_hits, FOOTWORK.RUSH_HITS, time_left]
		if _rush_label.text != caption:
			_rush_label.text = caption
		_rush_meter.value = 100.0 * battle.rush_progress()
	if _turn_label != null:
		var ready: float = battle.turn_time_left()
		var limit: float = battle.turn_distance
		var caption: String
		if ready > 0.0:
			caption = tr("SANJI_HUD_TURN_READY") % ready
			_turn_meter.value = 100.0 * ready / battle.turn_window
		elif battle.leg_travel < limit:
			caption = tr("SANJI_HUD_STRAIGHT") % [int(battle.leg_travel), int(limit)]
			_turn_meter.value = 50.0 * battle.leg_travel / limit
		else:
			caption = tr("SANJI_HUD_PIVOT") % [int(battle.corner_travel), int(limit)]
			_turn_meter.value = 50.0 + 50.0 * battle.corner_travel / limit
		if _turn_label.text != caption:
			_turn_label.text = caption


func _meter(layout: VBoxContainer, color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.rect_min_size = Vector2(274.0, 6.0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.percent_visible = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(2)
	var track := StyleBoxFlat.new()
	track.bg_color = Color("4b4254")
	track.set_corner_radius_all(2)
	bar.add_stylebox_override("fg", fill)
	bar.add_stylebox_override("bg", track)
	layout.add_child(bar)
	return bar


func _label(color: Color) -> Label:
	var label := Label.new()
	label.add_font_override("font", FONT)
	label.modulate = color
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
