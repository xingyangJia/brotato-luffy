extends Node2D

const GEARS = preload("res://mods-unpacked/StrawHat-Luffy/content/gears.gd")
const INK = Color("#342025")
const SKIN = Color("#edaa70")
const ARMOR = Color("#733044")
const CREAM = Color("#fff0dd")

var tip := Vector2.ZERO
var form: int
var reduced := false


func pose(shoulder: Vector2, wrist: Vector2, gear: int, simple: bool) -> void:
	if shoulder.distance_squared_to(wrist) <= 24.0 * 24.0:
		hide()
		return
	global_position = shoulder
	tip = to_local(wrist)
	show()
	form = gear
	reduced = simple
	update()


func _draw() -> void:
	var along := tip.normalized()
	var across := along.tangent()
	var start := along * 5.0
	var wrist := tip - along * 8.0
	var girth := 6.0
	var shade := SKIN
	if form == GEARS.Form.THIRD or form == GEARS.Form.BOUNDMAN:
		girth = 10.0
	if GEARS.is_fourth_form(form):
		shade = ARMOR
	elif form == GEARS.Form.FIFTH:
		shade = CREAM
	var strip := PoolVector2Array([start + across * 4.0, wrist + across * girth, wrist - across * girth, start - across * 4.0])
	draw_colored_polygon(strip, shade)
	draw_line(strip[0], strip[1], INK, 2.0, true)
	draw_line(strip[2], strip[3], INK, 2.0, true)
	if not reduced and (form == GEARS.Form.SECOND or RunData.strawhat_fast_retract):
		for side in [-1, 1]:
			var offset: Vector2 = across * 12.0 * side
			draw_line(wrist * 0.38 + offset, wrist * 0.85 + offset, Color(1.0, 0.89, 0.79, 0.64), 2.5, true)
