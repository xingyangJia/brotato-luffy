extends PanelContainer

const STYLE = preload("res://mods-unpacked/StrawHat-Luffy/content/zoro/sword_style.gd")
const FONT = preload("res://resources/fonts/actual/base/font_26.tres")
const MARK = preload("res://mods-unpacked/StrawHat-Luffy/art/zoro_focus_icon.png")
const KEYS = ["ZORO_SWIFT_FOCUS", "ZORO_HEAVY_FOCUS"]
const COLORS = [Color("75e7bc"), Color("f4c990")]

var battle: Node
var _meters := {}
var _labels := {}
var _boost: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_margins_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	margin_left = -284.0
	margin_right = -26.0
	margin_top = 24.0

	var border := StyleBoxFlat.new()
	border.bg_color = Color(0.085, 0.13, 0.13, 0.89)
	border.set_corner_radius_all(8)
	for edge in [MARGIN_LEFT, MARGIN_TOP, MARGIN_RIGHT, MARGIN_BOTTOM]:
		border.set_default_margin(edge, 10)
	add_stylebox_override("panel", border)

	var layout := VBoxContainer.new()
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layout)
	var heading := HBoxContainer.new()
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge := TextureRect.new()
	badge.rect_min_size = Vector2(29.0, 29.0)
	badge.expand = true
	badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.texture = MARK
	heading.add_child(badge)
	heading.add_child(_label(tr("ZORO_BOARD"), Color("f1e2bb")))
	layout.add_child(heading)
	for style in range(battle.styles.size()):
		if battle.styles[style]:
			_add_meter(layout, style)
	_boost = _label(tr("ZORO_MOVEMENT_BUFF"), COLORS[STYLE.Style.SWIFT])
	layout.add_child(_boost)
	_boost.hide()


func _add_meter(layout: VBoxContainer, style: int) -> void:
	var label := _label(tr(KEYS[style]), COLORS[style])
	layout.add_child(label)
	_labels[style] = label
	var meter := ProgressBar.new()
	meter.rect_min_size = Vector2(232.0, 7.0)
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.percent_visible = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = COLORS[style]
	fill.set_corner_radius_all(2)
	var bed := StyleBoxFlat.new()
	bed.bg_color = Color("394847")
	bed.set_corner_radius_all(2)
	meter.add_stylebox_override("fg", fill)
	meter.add_stylebox_override("bg", bed)
	layout.add_child(meter)
	_meters[style] = meter


func _process(_delta: float) -> void:
	if not is_instance_valid(battle):
		return
	for style in _meters:
		var meter: ProgressBar = _meters[style]
		meter.value = battle.charge_ratio(style) * 100.0
		var title := tr(KEYS[style])
		var caption: String = tr("ZORO_READY") % title if battle.is_charged(style) else title
		if _labels[style].text != caption:
			_labels[style].text = caption
	_boost.visible = RunData.strawhat_sword_step


func _label(text: String, tint: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.modulate = tint
	label.add_font_override("font", FONT)
	return label
