extends "res://singletons/run_data.gd"

const TRAINING = preload("res://mods-unpacked/StrawHat-Luffy/content/training.gd")
const TRAINING_KEY = "strawhat_training"
const STRAWHAT_VOYAGE = preload("res://mods-unpacked/StrawHat-Luffy/content/voyage.gd")
const VOYAGE_KEY = "strawhat_voyage"
const GEARS = preload("res://mods-unpacked/StrawHat-Luffy/content/gears.gd")
const STRAWHAT_GEARS_KEY = "strawhat_luffy_gears"
const STRAWHAT_CHART_KEY = "strawhat_chart_report"
const SWORD_STYLE = preload("res://mods-unpacked/StrawHat-Luffy/content/zoro/sword_style.gd")
const WEATHER = preload("res://mods-unpacked/StrawHat-Luffy/content/nami/weather.gd")
const FOOTWORK = preload("res://mods-unpacked/StrawHat-Luffy/content/sanji/footwork.gd")
const EQUIPMENT_IDS = preload("res://mods-unpacked/StrawHat-Luffy/content/catalog_ids.gd")

signal strawhat_primary_hit(weapon, attack_id, target, damage, form)

var strawhat_haki: int = TRAINING.Haki.NONE
var strawhat_crew: int = TRAINING.Crew.NONE
var strawhat_crew_damage := 0
var strawhat_crew_healing := 0
var strawhat_hardening := 0
var strawhat_observation_boost := false
var strawhat_final_crew_report := ""
var strawhat_voyage = STRAWHAT_VOYAGE.new()
var strawhat_voyage_quick := false
var strawhat_final_voyage_report := []

var strawhat_chart_regions := 0
var strawhat_chart_reward := 0
var strawhat_fast_retract := false
var strawhat_cape_active := false
var strawhat_sword_step := false

var strawhat_form: int = GEARS.Form.BASE
var strawhat_fourth_form: int = GEARS.Form.BASE
var strawhat_awakening_hits := 0

const STRAWHAT_FX_CONFIG = "user://strawhat_luffy_fx.cfg"
var strawhat_reduced_fx := false
var _strawhat_last_strike := -1.0
var _strawhat_last_retract := -1.0

var _strawhat_wave_closed := false
var _strawhat_awakening_end := -1.0
var _strawhat_last_charge := INF


func strawhat_load_fx_settings() -> void:
	var config := ConfigFile.new()
	if config.load(STRAWHAT_FX_CONFIG) == OK:
		strawhat_reduced_fx = config.get_value("effects", "reduced", false) == true


func strawhat_set_reduced_fx(enabled: bool) -> void:
	strawhat_reduced_fx = enabled
	var config := ConfigFile.new()
	config.set_value("effects", "reduced", enabled)
	if config.save(STRAWHAT_FX_CONFIG) != OK:
		push_warning("Could not save StrawHat-Luffy effects preference")


func strawhat_play_strike(sound: AudioStream, volume: float, retract: bool = false) -> void:
	if not strawhat_combat_active():
		return
	var now: float = wave_timer.time_left
	var previous := _strawhat_last_retract if retract else _strawhat_last_strike
	if previous >= 0.0 and previous - now < 0.09:
		return
	if retract:
		_strawhat_last_retract = now
	else:
		_strawhat_last_strike = now
	SoundManager.play(sound, volume)


func strawhat_has_item(suffix: String, player_index: int = 0) -> bool:
	var item_id: String = EQUIPMENT_IDS.ITEM_PREFIX + suffix
	for item in get_player_items_ref(player_index):
		if item.my_id == item_id:
			return true
	return false


func strawhat_dispatch_primary(weapon: Node, attack_id: int, target: Node, damage: int, form: int) -> void:
	emit_signal("strawhat_primary_hit", weapon, attack_id, target, damage, form)


func reset(keep_play_mode: bool = false) -> void:
	strawhat_voyage = STRAWHAT_VOYAGE.new()
	strawhat_voyage_quick = false
	strawhat_final_voyage_report = []
	strawhat_haki = TRAINING.Haki.NONE
	strawhat_crew = TRAINING.Crew.NONE
	strawhat_crew_damage = 0
	strawhat_crew_healing = 0
	strawhat_final_crew_report = ""
	strawhat_chart_regions = 0
	strawhat_chart_reward = 0
	strawhat_form = GEARS.Form.BASE
	strawhat_fourth_form = GEARS.Form.BASE
	_clear_strawhat_awakening()
	.reset(keep_play_mode)


func get_state() -> Dictionary:
	var state := .get_state()
	if strawhat_form != GEARS.Form.BASE or strawhat_fourth_form != GEARS.Form.BASE:
		state[STRAWHAT_GEARS_KEY] = [strawhat_form, strawhat_fourth_form]
	if strawhat_chart_regions > 0:
		state[STRAWHAT_CHART_KEY] = [strawhat_chart_regions, strawhat_chart_reward]
	if strawhat_haki > 0 or strawhat_crew > 0:
		state[TRAINING_KEY] = _strawhat_training_state()
	var voyage: Dictionary = strawhat_voyage.to_data()
	if not voyage.empty():
		state[VOYAGE_KEY] = voyage
	return state


func resume_from_state(state: Dictionary) -> void:
	.resume_from_state(state)
	strawhat_voyage = STRAWHAT_VOYAGE.new()
	strawhat_voyage.restore(state.get(VOYAGE_KEY), current_wave)
	strawhat_voyage_quick = false
	strawhat_final_voyage_report = []
	strawhat_final_crew_report = ""
	_restore_training(state.get(TRAINING_KEY, []))
	var report = state.get(STRAWHAT_CHART_KEY, [])
	strawhat_chart_regions = 0
	strawhat_chart_reward = 0
	if report is Array and report.size() == 2 and _strawhat_is_saved_form(report[0]) and _strawhat_is_saved_form(report[1]):
		strawhat_chart_regions = int(report[0])
		strawhat_chart_reward = int(report[1])
	_clear_strawhat_awakening()
	strawhat_form = GEARS.Form.BASE
	strawhat_fourth_form = GEARS.Form.BASE
	var forms = state.get(STRAWHAT_GEARS_KEY, [])
	if forms is Array and forms.size() == 2:
		if _strawhat_is_saved_form(forms[1]) and GEARS.is_fourth_form(int(forms[1])):
			strawhat_fourth_form = int(forms[1])
		if _strawhat_is_saved_form(forms[0]) and GEARS.can_select(int(forms[0]), current_wave, strawhat_fourth_form):
			strawhat_form = int(forms[0])


func _restore_training(values) -> void:
	strawhat_haki = TRAINING.Haki.NONE
	strawhat_crew = TRAINING.Crew.NONE
	strawhat_crew_damage = 0
	strawhat_crew_healing = 0
	if not values is Array or values.size() != 4:
		return
	for value in values:
		if not _strawhat_is_saved_form(value) or value != int(value):
			return
	if current_wave >= TRAINING.HAKI_AFTER and int(values[0]) in [1, 2, 3]:
		strawhat_haki = int(values[0])
	if current_wave >= TRAINING.CREW_AFTER and int(values[1]) in [1, 2, 3]:
		strawhat_crew = int(values[1])
		strawhat_crew_damage = max(0, int(values[2]))
		strawhat_crew_healing = max(0, int(values[3]))


func strawhat_can_choose_training(haki_group: bool) -> bool:
	if wave_in_progress or not GEARS.can_use_gears(0):
		return false
	if haki_group:
		return current_wave >= TRAINING.HAKI_AFTER and strawhat_haki == TRAINING.Haki.NONE
	return current_wave >= TRAINING.CREW_AFTER and strawhat_crew == TRAINING.Crew.NONE


func strawhat_choose_training(haki_group: bool, choice: int) -> bool:
	if not choice in [1, 2, 3] or not strawhat_can_choose_training(haki_group):
		return false
	if haki_group:
		strawhat_haki = choice
	else:
		strawhat_crew = choice
	return true


func strawhat_save_training_choice() -> void:
	var state: Dictionary = ProgressData.saved_run_state
	if state.get("has_run_state", false) and state.get("current_wave", -1) == current_wave:
		state = state.duplicate()
		state[TRAINING_KEY] = _strawhat_training_state()
		ProgressData.reset_and_save_run_state(state)


func _strawhat_training_state() -> Array:
	return [strawhat_haki, strawhat_crew, strawhat_crew_damage, strawhat_crew_healing]


func apply_end_run() -> void:
	var report := TRAINING.crew_summary(strawhat_crew, strawhat_crew_damage, strawhat_crew_healing)
	var route := strawhat_voyage_report()
	.apply_end_run()
	strawhat_final_crew_report = report
	strawhat_final_voyage_report = route


func strawhat_voyage_report() -> Array:
	if not GEARS.can_use_gears(0) or (strawhat_voyage.job == STRAWHAT_VOYAGE.Job.NONE and current_wave <= STRAWHAT_VOYAGE.START_AFTER):
		return []
	var form := tr(GEARS.LABELS[strawhat_form])
	if strawhat_awakening_hits == GEARS.AWAKENING_HITS:
		form += " · " + tr(GEARS.LABELS[GEARS.Form.FIFTH])
	var weapons := PoolStringArray()
	for weapon in get_player_weapons_ref(0):
		var display := tr(weapon.name)
		if not display in weapons:
			weapons.append(display)
	var crew := tr(TRAINING.name_key(false, strawhat_crew)) if strawhat_crew > 0 else tr("VOYAGE_NO_CREW")
	var wins: Array = strawhat_voyage.victories
	return [
		tr("VOYAGE_FINAL_JOBS") % [wins[0], wins[1], wins[2], wins[3], strawhat_voyage.losses],
		tr("VOYAGE_FINAL_BUILD") % [form, weapons.join(" / "), crew],
	]


func on_wave_start(timer: Timer) -> void:
	strawhat_chart_regions = 0
	strawhat_chart_reward = 0
	_clear_strawhat_awakening()
	if GEARS.is_fourth_form(strawhat_form) and strawhat_fourth_form == GEARS.Form.BASE:
		strawhat_fourth_form = strawhat_form
		# Continue returns to the shop saved just before this wave started.
		_strawhat_save_forms(current_wave - 1)
	.on_wave_start(timer)
	strawhat_voyage_quick = GEARS.can_use_gears(0) and strawhat_voyage.active_meal(current_wave) == STRAWHAT_VOYAGE.Meal.SPEED
	var uses_strawhat_combat := GEARS.can_use_gears(0) or SWORD_STYLE.can_use(0) or WEATHER.can_use(0) or FOOTWORK.can_use(0)
	if (uses_strawhat_combat and is_instance_valid(timer)
		and not timer.is_connected("timeout", self, "strawhat_close_wave")):
		timer.connect("timeout", self, "strawhat_close_wave", [], CONNECT_ONESHOT)


func on_wave_end() -> void:
	strawhat_sword_step = false
	strawhat_voyage.resolve(current_wave, false)
	strawhat_voyage_quick = false
	.on_wave_end()


func strawhat_combat_active() -> bool:
	return (not _strawhat_wave_closed and wave_in_progress
		and is_instance_valid(wave_timer) and wave_timer.time_left > 0.0)


func strawhat_close_wave() -> void:
	strawhat_sword_step = false
	strawhat_voyage.resolve(current_wave, false)
	strawhat_voyage_quick = false
	strawhat_hardening = 0
	strawhat_observation_boost = false
	_strawhat_wave_closed = true
	_strawhat_awakening_end = -1.0
	strawhat_fast_retract = false
	strawhat_cape_active = false


func strawhat_select_form(form: int) -> void:
	if not wave_in_progress and GEARS.can_use_gears(0) and GEARS.can_select(form, current_wave, strawhat_fourth_form):
		if strawhat_form == form:
			return
		strawhat_form = form
		_strawhat_save_forms(current_wave)


func _strawhat_save_forms(shop_wave: int) -> void:
	var state: Dictionary = ProgressData.saved_run_state
	if not state.get("has_run_state", false) or state.get("current_wave", -1) != shop_wave:
		return
	# Keep the shop's original inventory, wallet, rerolls and other Mod data.
	state = state.duplicate()
	if strawhat_form == GEARS.Form.BASE and strawhat_fourth_form == GEARS.Form.BASE:
		state.erase(STRAWHAT_GEARS_KEY)
	else:
		state[STRAWHAT_GEARS_KEY] = [strawhat_form, strawhat_fourth_form]
	ProgressData.reset_and_save_run_state(state)


func strawhat_fifth_unlocked() -> bool:
	return current_wave > GEARS.UNLOCK_AFTER[GEARS.Form.FIFTH]


func strawhat_awakening_time_left() -> float:
	if _strawhat_awakening_end < 0.0 or not strawhat_combat_active():
		return 0.0
	return max(0.0, wave_timer.time_left - _strawhat_awakening_end)


func strawhat_charge_awakening() -> bool:
	if (not strawhat_fifth_unlocked() or not strawhat_combat_active()
			or strawhat_awakening_hits >= GEARS.AWAKENING_HITS):
		return false
	var time_left: float = wave_timer.time_left
	if _strawhat_last_charge - time_left < GEARS.AWAKENING_HIT_INTERVAL:
		return false
	_strawhat_last_charge = time_left
	strawhat_awakening_hits += 1
	if strawhat_awakening_hits < GEARS.AWAKENING_HITS:
		return false
	_strawhat_awakening_end = max(0.0, time_left - GEARS.AWAKENING_SECONDS)
	return true


func _clear_strawhat_awakening() -> void:
	strawhat_sword_step = false
	strawhat_hardening = 0
	strawhat_observation_boost = false
	_strawhat_wave_closed = false
	strawhat_fast_retract = false
	strawhat_cape_active = false
	strawhat_awakening_hits = 0
	_strawhat_awakening_end = -1.0
	_strawhat_last_charge = INF
	_strawhat_last_strike = -1.0
	_strawhat_last_retract = -1.0


func _strawhat_is_saved_form(value) -> bool:
	return typeof(value) == TYPE_INT or typeof(value) == TYPE_REAL
