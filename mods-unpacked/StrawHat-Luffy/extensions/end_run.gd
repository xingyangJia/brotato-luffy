extends "res://ui/menus/run/end_run.gd"

const STRAWHAT_TRAINING = preload("res://mods-unpacked/StrawHat-Luffy/content/training.gd")
const STRAWHAT_REPORT_FONT = preload("res://resources/fonts/actual/base/font_26.tres")


func _ready() -> void:
	var crew: String = RunData.strawhat_final_crew_report
	if crew.empty():
		crew = STRAWHAT_TRAINING.crew_summary(RunData.strawhat_crew, RunData.strawhat_crew_damage, RunData.strawhat_crew_healing)
	if not crew.empty():
		var layout := get_node("MarginContainer/VBoxContainer/HBoxContainer")
		layout.add_child(_report_label("StrawHatCrewReport", crew))

	var voyage: Array = RunData.strawhat_final_voyage_report
	if voyage.empty():
		voyage = RunData.strawhat_voyage_report()
	var progress := find_node("ProgressContainer", true, false)
	if not voyage.empty() and is_instance_valid(progress):
		_add_strawhat_voyage_report(progress.get_node("HBoxContainer"), voyage)


func _add_strawhat_voyage_report(row: Node, voyage: Array) -> void:
	var button := Button.new()
	button.name = "StrawHatVoyageReportButton"
	button.text = tr("VOYAGE_REPORT")
	button.hint_tooltip = PoolStringArray(voyage).join("\n")
	button.add_font_override("font", STRAWHAT_REPORT_FONT)
	row.add_child(button)

	var popup := PopupPanel.new()
	popup.name = "StrawHatVoyageReportPanel"
	popup.pause_mode = Node.PAUSE_MODE_PROCESS
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("1b282c")
	panel.border_color = Color("658f89")
	panel.set_border_width_all(2)
	panel.set_corner_radius_all(10)
	for side in [MARGIN_LEFT, MARGIN_TOP, MARGIN_RIGHT, MARGIN_BOTTOM]:
		panel.set_default_margin(side, 20.0)
	popup.add_stylebox_override("panel", panel)
	button.add_child(popup)

	var box := VBoxContainer.new()
	box.add_constant_override("separation", 10)
	popup.add_child(box)
	var title := _report_label("Title", tr("VOYAGE_REPORT"))
	title.modulate = Color("f4c489")
	box.add_child(title)
	var details := _report_label("StrawHatVoyageReport", button.hint_tooltip)
	details.align = Label.ALIGN_LEFT
	details.autowrap = true
	details.rect_min_size.x = 560.0
	box.add_child(details)
	var close := Button.new()
	close.text = tr("VOYAGE_BACK_RESULTS")
	close.add_font_override("font", STRAWHAT_REPORT_FONT)
	close.connect("pressed", popup, "hide")
	box.add_child(close)
	popup.rect_min_size = box.get_combined_minimum_size() + Vector2(40.0, 40.0)
	popup.connect("popup_hide", button, "grab_focus", [], CONNECT_DEFERRED)
	popup.connect("gui_input", self, "_on_strawhat_voyage_report_input", [popup])
	button.connect("pressed", self, "_open_strawhat_voyage_report", [popup, close])


func _open_strawhat_voyage_report(popup: PopupPanel, close: Button) -> void:
	popup.popup_centered()
	close.grab_focus()


func _on_strawhat_voyage_report_input(event: InputEvent, popup: PopupPanel) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().set_input_as_handled()
		popup.hide()


func _report_label(id: String, value: String) -> Label:
	var label := Label.new()
	label.name = id
	label.text = value
	label.align = Label.ALIGN_CENTER
	label.modulate = Color("bdebd6")
	label.add_font_override("font", STRAWHAT_REPORT_FONT)
	return label
