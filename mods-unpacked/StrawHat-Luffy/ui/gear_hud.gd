extends PanelContainer

const GEARS = preload("res://mods-unpacked/StrawHat-Luffy/content/gears.gd")
const STATUS_FONT = preload("res://resources/fonts/actual/base/font_26.tres")

var equipment: Node
var training: Node
var voyage: Node
var _voyage_label: Label
var _haki_label: Label
var _crew_label: Label
var _equipment_label: Label
var _form_label := Label.new()
var _charge_label: Label
var _charge_cells := []
var _shown_charge := -1
var _shown_awake := false
var _shown_form := -1
var _shown_seconds := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_margins_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	margin_left = -280.0
	margin_right = -26.0
	margin_top = 24.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.09, 0.08, 0.88)
	style.set_corner_radius_all(8)
	for side in [MARGIN_LEFT, MARGIN_TOP, MARGIN_RIGHT, MARGIN_BOTTOM]:
		style.set_default_margin(side, 10)
	add_stylebox_override("panel", style)
	var layout := VBoxContainer.new()
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layout)
	_form_label.align = Label.ALIGN_CENTER
	_form_label.add_font_override("font", STATUS_FONT)
	_form_label.modulate = Color("ffd58e")
	_form_label.text = tr(GEARS.LABELS[RunData.strawhat_form])
	layout.add_child(_form_label)
	if RunData.strawhat_fifth_unlocked():
		_charge_label = Label.new()
		_charge_label.align = Label.ALIGN_CENTER
		_charge_label.add_font_override("font", STATUS_FONT)
		layout.add_child(_charge_label)
		var meter := HBoxContainer.new()
		meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		meter.add_constant_override("separation", 4)
		layout.add_child(meter)
		for _i in range(GEARS.AWAKENING_HITS):
			var cell := ColorRect.new()
			cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cell.rect_min_size.y = 5.0
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			meter.add_child(cell)
			_charge_cells.append(cell)
		_charge_label.text = tr("STRAWHAT_GEAR_CHARGE") % [0, GEARS.AWAKENING_HITS]
		_update_meter(0, false)
	if is_instance_valid(equipment) and equipment.has_status():
		_equipment_label = Label.new()
		_equipment_label.align = Label.ALIGN_CENTER
		_equipment_label.autowrap = true
		_equipment_label.rect_min_size.x = 232.0
		_equipment_label.add_font_override("font", STATUS_FONT)
		_equipment_label.modulate = Color("f8deaa")
		layout.add_child(_equipment_label)
	if is_instance_valid(training):
		_haki_label = _add_training_label(layout, Color("e0adff"))
		_crew_label = _add_training_label(layout, Color("aaf5dc"))
	if is_instance_valid(voyage):
		_voyage_label = _add_training_label(layout, Color("92ddeb"))
	if _charge_label == null and _equipment_label == null and _haki_label == null and _voyage_label == null:
		set_process(false)


func _add_training_label(parent: Control, tint: Color) -> Label:
	var label := Label.new()
	label.align = Label.ALIGN_CENTER
	label.add_font_override("font", STATUS_FONT)
	label.modulate = tint
	label.hide()
	parent.add_child(label)
	return label


func _set_status(label: Label, text: String) -> void:
	label.visible = not text.empty()
	if label.text != text:
		label.text = text


func _process(_delta: float) -> void:
	if is_instance_valid(_equipment_label):
		var status: String = equipment.status_text()
		_equipment_label.visible = not status.empty()
		if _equipment_label.text != status:
			_equipment_label.text = status
	if is_instance_valid(training):
		_set_status(_haki_label, training.haki_status())
		_set_status(_crew_label, training.crew_status())
	if is_instance_valid(voyage):
		_set_status(_voyage_label, voyage.status_text())
	if _charge_label == null:
		return
	var time_left: float = RunData.strawhat_awakening_time_left()
	var awake := time_left > 0.0
	var form: int = GEARS.Form.FIFTH if awake else RunData.strawhat_form
	if form != _shown_form:
		_shown_form = form
		_form_label.text = tr(GEARS.LABELS[form])
	var hits: int = RunData.strawhat_awakening_hits
	var seconds := int(ceil(time_left)) if awake else -1
	if _shown_seconds == seconds and _shown_charge == hits and _shown_awake == awake:
		return
	_shown_seconds = seconds
	_update_meter(hits, awake)
	if awake:
		_charge_label.text = tr("STRAWHAT_GEAR_TIME_LEFT") % seconds
	elif hits < GEARS.AWAKENING_HITS:
		_charge_label.text = tr("STRAWHAT_GEAR_CHARGE") % [hits, GEARS.AWAKENING_HITS]
	else:
		_charge_label.text = tr("STRAWHAT_GEAR_SPENT")


func _update_meter(charge: int, awake: bool) -> void:
	if charge == _shown_charge and awake == _shown_awake:
		return
	_shown_charge = charge
	_shown_awake = awake
	var full := Color("ffe8fd") if awake else Color("ffc97d")
	if charge == GEARS.AWAKENING_HITS and not awake:
		full = Color("756452")
	for i in range(_charge_cells.size()):
		_charge_cells[i].color = full if i < charge else Color("584238")
