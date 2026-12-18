extends Node2D

const GEARS = preload("res://mods-unpacked/StrawHat-Luffy/content/gears.gd")
const BOUND = preload("res://mods-unpacked/StrawHat-Luffy/art/gear_boundman.png")
const SNAKE = preload("res://mods-unpacked/StrawHat-Luffy/art/gear_snakeman.png")
const FIFTH = preload("res://mods-unpacked/StrawHat-Luffy/art/gear_fifth.png")
const DRUMS = preload("res://mods-unpacked/StrawHat-Luffy/audio/drums.wav")

onready var _skin: Sprite = get_parent()
onready var _base: Texture = _skin.texture
onready var _rest_scale: Vector2 = _skin.scale
onready var _rest_rotation: float = _skin.rotation

var _awake := false
var _cloud := 0.0
var _age := 0.0


func _ready() -> void:
	pause_mode = Node.PAUSE_MODE_STOP
	z_index = 3
	_select_skin(false)
	set_process(RunData.strawhat_fifth_unlocked() or RunData.strawhat_form == GEARS.Form.SECOND
		or RunData.strawhat_form == GEARS.Form.BOUNDMAN)


func _select_skin(awake: bool) -> void:
	if awake:
		_skin.texture = FIFTH
	elif RunData.strawhat_form == GEARS.Form.BOUNDMAN:
		_skin.texture = BOUND
	elif RunData.strawhat_form == GEARS.Form.SNAKEMAN:
		_skin.texture = SNAKE
	else:
		_skin.texture = _base


func finish() -> void:
	_awake = false
	_cloud = 0.0
	_skin.texture = _base
	_skin.scale = _rest_scale
	_skin.rotation = _rest_rotation
	hide()
	set_process(false)


func _process(delta: float) -> void:
	if not RunData.wave_in_progress:
		return
	_age += delta
	var awake: bool = RunData.strawhat_awakening_time_left() > 0.0
	if awake != _awake:
		_awake = awake
		_select_skin(awake)
		if awake:
			SoundManager.play(DRUMS, -8.0)
	var was_cloud := _cloud > 0.0
	_cloud = move_toward(_cloud, 1.0 if awake else 0.0, delta * 4.5)
	var bounce := 0.0
	match RunData.strawhat_form:
		GEARS.Form.SECOND:
			_skin.rotation = _rest_rotation + 0.06 * (1.0 - _cloud)
		GEARS.Form.BOUNDMAN:
			bounce = sin(_age * 8.5) * 0.054
	bounce += sin(_age * 9.5) * 0.055 * _cloud
	_skin.scale = _rest_scale * Vector2(1.0 + bounce, 1.0 - bounce)
	if _cloud > 0.0 or RunData.strawhat_form == GEARS.Form.SECOND or was_cloud:
		update()


func _draw() -> void:
	if RunData.strawhat_reduced_fx:
		return
	if _cloud > 0.01:
		for side in [-1, 1]:
			var spin: float = _age * 3.8 * side
			var center := Vector2(side * (29.0 + _cloud * 9.0), -8.0 + sin(spin) * 6.0)
			draw_arc(center, 3.0 + 8.0 * _cloud, spin, spin + 4.7, 16, Color(1, 0.98, 0.92, _cloud * 0.86), 3.5, true)
	elif RunData.strawhat_form == GEARS.Form.SECOND:
		for side in [-1, 1]:
			var rise := fmod(_age * 1.8 + 0.25 * side + 1.0, 1.0)
			var center := Vector2(side * (30.0 + rise * 8.0), -7.0 - rise * 25.0)
			draw_arc(center, 3.0 + rise * 6.0, -2.5, 1.6, 12, Color(1, 0.89, 0.84, (1.0 - rise) * 0.7), 3.0, true)
