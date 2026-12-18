extends Node

const GEARS = preload("res://mods-unpacked/StrawHat-Luffy/content/gears.gd")
const IMPACT = preload("res://mods-unpacked/StrawHat-Luffy/content/gear_impact.gd")
const PURSUER = preload("res://entities/units/enemies/crash_zone/basic/pursuer/pursuer.tscn")

# The native runner advances at 60 Hz. Record every frame at the same rate.
const RATE := 60
const CLIPS := [
	["clip-01", "form", GEARS.Form.BOUNDMAN, 11, 0, 228],
	["clip-02", "point", GEARS.Form.THIRD, 11, 2, 200],
	["clip-03", "form", GEARS.Form.SECOND, 11, 0, 228],
	["clip-04", "time", GEARS.Form.SNAKEMAN, 16, 0, 244],
	["clip-05", "form", GEARS.Form.SNAKEMAN, 11, 0, 228],
	["clip-06", "point", GEARS.Form.SNAKEMAN, 11, 0, 200],
	["clip-07", "form", GEARS.Form.THIRD, 11, 0, 228]
]
const FORM_VALUES := ["base", "second", "third", "boundman", "snakeman"]
const FORM_TARGETS := [Vector2(75, -20), Vector2(168, -45), Vector2(100, 60), Vector2(244, 74)]
const AXE_TARGETS := [Vector2(-69, 35), Vector2(-146, 12), Vector2(-108, 108), Vector2(-232, 86)]
const SNAKE_TARGETS := [Vector2(-75, -24), Vector2(-164, -52), Vector2(-94, 56), Vector2(-244, 75)]

var _game
var _player
var _targets := []
var _hits := 0
var _probe: bool


func _ready() -> void:
	pause_mode = Node.PAUSE_MODE_PROCESS
	_probe = OS.has_environment("STRAWHAT_BLIND_PROBE")
	call_deferred("_run")


func _on_hit(_weapon: Node, _attack_id: int, _target: Node, _damage: int, _form: int) -> void:
	_hits += 1


func _enter(wave: int, form: int, weapon_index: int):
	if RunData.wave_in_progress:
		RunData.on_wave_end()
	RunData.reset()
	seed(221196)
	var luffy = null
	for character in ItemService.characters:
		if character.my_id == GEARS.CHARACTER_ID:
			luffy = character
			break
	if luffy == null:
		return false
	RunData.add_character(luffy, 0)
	RunData.add_weapon(luffy.starting_weapons[weapon_index], 0)
	# Durability keeps the fixture alive; weapon cadence and animations are unchanged.
	RunData.add_stat(Keys.stat_max_hp_hash, 1500, 0)
	RunData.add_stat(Keys.stat_armor_hash, 100, 0)
	RunData.current_wave = wave - 1
	RunData.strawhat_select_form(form)
	if get_tree().change_scene(RunData.get_shop_scene_path()) != OK:
		return false
	for _step in range(24):
		yield(get_tree(), "idle_frame")
	get_tree().current_scene._on_GoButton_pressed(0)
	for _step in range(200):
		yield(get_tree(), "idle_frame")
		var scene = get_tree().current_scene
		if is_instance_valid(scene) and scene.filename == MenuData.game_scene and RunData.wave_in_progress and not scene._players.empty():
			if not is_instance_valid(scene._strawhat_appearance):
				continue
			_game = scene
			_player = scene._players[0]
			_game.get_node("UI").hide()
			return RunData.strawhat_form == form and not RunData.strawhat_reduced_fx
	return false


func _stage_targets(offsets: Array):
	var spawner = _game.get_node("EntitySpawner")
	var center: Vector2 = _player.global_position
	var holding := [Vector2(314, -190), Vector2(314, -122), Vector2(314, -54), Vector2(314, 14)]
	_targets.clear()
	for slot in holding:
		spawner.on_enemy_wanted_to_spawn_an_enemy(PURSUER, center + slot, null, 0)
	for _step in range(240):
		yield(get_tree(), "idle_frame")
		var available: Array = spawner.get_all_enemies(false)
		_targets.clear()
		for slot in holding:
			for enemy in available:
				if is_instance_valid(enemy) and enemy.filename == PURSUER.resource_path and enemy.visible and enemy.current_stats.health > 0 and not enemy in _targets:
					if enemy.global_position.distance_to(center + slot) <= 34.0:
						_targets.append(enemy)
						break
		if _targets.size() == offsets.size():
			for i in range(offsets.size()):
				var target = _targets[i]
				target.mode = RigidBody2D.MODE_KINEMATIC
				target.set_physics_process(false)
				target.linear_velocity = Vector2.ZERO
				target.current_stats.health = 1000
				target.current_stats.armor = 0
				target.knockback_vector = Vector2.ZERO
				target.global_position = center + offsets[i]
			return true
	return false


func _pixel(world: Vector2) -> Vector2:
	var viewport := get_viewport()
	return viewport.get_final_transform().xform(viewport.get_canvas_transform().xform(world))


func _frame_targets() -> Array:
	var pixels := []
	for target in _targets:
		var p := _pixel(target.global_position)
		pixels.append([p.x, p.y])
	return pixels


func _target_at(world: Vector2) -> int:
	for i in range(_targets.size()):
		if _targets[i].global_position.distance_to(world) < 4.0:
			return i
	return -1


func _keep_clear() -> void:
	var center: Vector2 = _player.global_position
	for enemy in _game.get_node("EntitySpawner").get_all_enemies(false):
		if is_instance_valid(enemy) and not enemy in _targets and enemy.global_position.distance_to(center) < 330.0:
			var side := -1 if enemy.global_position.x < center.x else 1
			enemy.global_position = center + Vector2(side * 370, -360)


func _capture(spec: Array):
	var id: String = spec[0]
	var kind: String = spec[1]
	var form: int = spec[2]
	var frame_count: int = spec[5]
	if not yield(_enter(spec[3], form, spec[4]), "completed"):
		print("BLIND FAIL ", id, " could not enter the native wave")
		return {}
	var offsets := FORM_TARGETS
	if kind == "point":
		offsets = AXE_TARGETS if spec[4] == 2 else SNAKE_TARGETS
	if not yield(_stage_targets(offsets), "completed"):
		print("BLIND FAIL ", id, " could not arrange native targets")
		return {}
	var appearance = _game._strawhat_appearance
	var original_skin: Texture = appearance._skin.texture
	if kind == "time":
		for _step in range(2100):
			yield(get_tree(), "idle_frame")
			_keep_clear()
			if appearance._awake and RunData.strawhat_awakening_time_left() <= 2.36:
				break
		if not appearance._awake or appearance._skin.texture == original_skin:
			print("BLIND FAIL ", id, " did not naturally enter fifth gear")
			return {}
	if _probe:
		print("BLIND VIEW ", id, " viewport=", get_viewport().size, " final=", get_viewport().get_final_transform(),
			" player=", _pixel(_player.global_position))

	_hits = 0
	var wave_start: float = RunData.wave_timer.time_left
	var events := []
	var target_tracks := []
	var seen := {}
	var point_slot := -1
	var restore_frame := -1
	var expected_radius := 87.0 if spec[4] == 2 else 0.0
	for index in range(frame_count):
		yield(get_tree(), "idle_frame")
		_keep_clear()
		var id_path := "user://%s_%04d.png" % [id, index]
		VisualServer.force_draw()
		if kind == "point":
			target_tracks.append(_frame_targets())
		if kind == "time" and restore_frame < 0 and not appearance._awake and appearance._skin.texture == original_skin:
			restore_frame = index
		for effect in get_tree().get_nodes_in_group(IMPACT.GROUP):
			if effect.is_queued_for_deletion() or not effect.visible or effect._trail != IMPACT.Trail.NONE:
				continue
			var effect_id: int = effect.get_instance_id()
			if seen.has(effect_id) or effect._form != form:
				continue
			seen[effect_id] = true
			var start: Vector2 = effect.global_position
			var end: Vector2 = effect.to_global(effect._end)
			var start_pixel := _pixel(start)
			var end_pixel := _pixel(end)
			var followed: bool = effect._end.length_squared() > 1.0
			var slot := _target_at(end)
			events.append({"frame": index, "radius": effect._radius, "from": [start_pixel.x, start_pixel.y],
				"to": [end_pixel.x, end_pixel.y], "followed": followed, "target_slot": slot})
			if kind == "point" and effect._radius == expected_radius and (spec[4] == 2 or followed):
				if slot < 0 or (point_slot >= 0 and slot != point_slot):
					print("BLIND FAIL ", id, " has an unexpected target ", point_slot, " and ", slot, " events=", events)
					return {}
				point_slot = slot
		if not _probe:
			var frame: Image = get_viewport().get_texture().get_data()
			frame.flip_y()
			if frame.get_size() != Vector2(1280, 720) or frame.save_png(id_path) != OK:
				print("BLIND FAIL ", id, " could not save a native 1280x720 frame")
				return {}

	var elapsed: float = wave_start - RunData.wave_timer.time_left
	if abs(elapsed - frame_count / float(RATE)) > 0.08 or _game.get_node("UI").visible:
		print("BLIND FAIL ", id, " invalid speed or visible HUD ", elapsed)
		return {}
	if kind == "form":
		var good := false
		for event in events:
			if (not GEARS.is_fourth_form(form) or event.followed) and event.target_slot >= 0:
				good = true
		if not good or _hits == 0:
			print("BLIND FAIL ", id, " no matching native hit or follow-up ", events)
			return {}
	if kind == "point" and (point_slot < 0 or _hits == 0):
		print("BLIND FAIL ", id, " no unambiguous native target ", events)
		return {}
	if kind == "time" and (restore_frame < RATE or restore_frame > frame_count - RATE or RunData.strawhat_awakening_hits != GEARS.AWAKENING_HITS):
		print("BLIND FAIL ", id, " incomplete natural exit window ", restore_frame)
		return {}
	var answer := {"value": FORM_VALUES[form]}
	if kind == "point":
		var track := []
		for pixels in target_tracks:
			track.append(pixels[point_slot])
		answer = {"track": track}
	elif kind == "time":
		answer = {"frame": restore_frame}
	print("BLIND CLIP ", id, " form=", form, " frames=", frame_count, " elapsed=", elapsed,
		" hits=", _hits, " target=", point_slot, " exit=", restore_frame, " events=", events)
	return {"id": id, "kind": kind, "frames": frame_count, "elapsed": elapsed, "events": events, "answer": answer}


func _run() -> void:
	yield(get_tree(), "idle_frame")
	OS.vsync_enabled = false
	TranslationServer.set_locale("zh")
	RunData.connect("strawhat_primary_hit", self, "_on_hit")
	var clips := []
	for spec in CLIPS:
		var clip: Dictionary = yield(_capture(spec), "completed")
		if clip.empty():
			get_tree().quit(1)
			return
		clips.append(clip)
	var journal := File.new()
	if journal.open("user://capture.json", File.WRITE) != OK:
		get_tree().quit(1)
		return
	journal.store_line(JSON.print({"width": 1280, "height": 720, "fps": RATE, "clips": clips}))
	journal.close()
	print("BLIND PASS ", clips.size(), " native clips; probe=", _probe)
	get_tree().quit()
