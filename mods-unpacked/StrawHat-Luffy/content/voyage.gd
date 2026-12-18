extends Reference

enum Job { NONE, HUNT, ESCORT, BREAKOUT, BLOCKADE }
enum Result { NONE, BOOKED, WON, LOST, CLAIMED }
enum Meal { NONE, RECOVERY, SPEED, HEAVY }

const START_AFTER = 4
const EVENTS_AFTER = 6
const BLOCKADE_AFTER = 14
const HUNT_LIMIT = 22.0
const HUNT_REWARD = 22
const BLOCKADE_REWARD = 40
const MEAL_COST = [0, 12, 16, 18]
const MEAL_SPEED = 1.12
const TREASURE_PEEK = 6
const TREASURE_BUY = 14
const JOB_KEYS = ["", "VOYAGE_HUNT", "VOYAGE_ESCORT", "VOYAGE_BREAKOUT", "VOYAGE_BLOCKADE"]
const MEAL_KEYS = ["", "VOYAGE_RECOVERY", "VOYAGE_SPEED", "VOYAGE_HEAVY"]
const JOB_ART = ["", "hunt", "escort", "breakout", "blockade"]
const BADGE_CONFIG = "user://strawhat_voyage.cfg"

var job: int = Job.NONE
var job_wave := 0
var result: int = Result.NONE
var escort_prizes := []
var victories := [0, 0, 0, 0]
var losses := 0
var meal: int = Meal.NONE
var meal_last := 0
var treasure_wave := 0
var treasure_item := ""
var treasure_bought := false


func can_book(id: int, cleared_wave: int) -> bool:
	if not id in [Job.HUNT, Job.ESCORT, Job.BREAKOUT, Job.BLOCKADE]:
		return false
	var unlock_after := BLOCKADE_AFTER if id == Job.BLOCKADE else START_AFTER
	return cleared_wave >= unlock_after and not result in [Result.BOOKED, Result.WON]


func book(id: int, cleared_wave: int, prizes: Array) -> bool:
	if not can_book(id, cleared_wave) or (id == Job.ESCORT and prizes.size() != 2):
		return false
	job = id
	job_wave = cleared_wave + 1
	result = Result.BOOKED
	escort_prizes = prizes.duplicate()
	return true


func active_on(wave: int) -> bool:
	return result == Result.BOOKED and job_wave == wave


func resolve(wave: int, won: bool) -> bool:
	if not active_on(wave):
		return false
	if won:
		result = Result.WON
		victories[job - 1] += 1
	else:
		result = Result.LOST
		losses += 1
	return true


func can_claim(cleared_wave: int) -> bool:
	return result == Result.WON and cleared_wave >= job_wave


func active_meal(wave: int) -> int:
	if wave > meal_last or wave <= meal_last - 2:
		return Meal.NONE
	return meal


func can_buy_meal(cleared_wave: int) -> bool:
	return cleared_wave >= EVENTS_AFTER and cleared_wave >= meal_last


func begin_meal(choice: int, cleared_wave: int) -> void:
	meal = choice
	meal_last = cleared_wave + 2


func can_peek(cleared_wave: int) -> bool:
	return cleared_wave >= EVENTS_AFTER and treasure_wave != cleared_wave


func reveal_treasure(cleared_wave: int, id: String) -> void:
	treasure_wave = cleared_wave
	treasure_item = id
	treasure_bought = false


func to_data() -> Dictionary:
	var state := {}
	if job != Job.NONE:
		state["contract"] = [job, job_wave, result, escort_prizes.duplicate()]
		state["wins"] = victories.duplicate()
		state["losses"] = losses
	if meal != Meal.NONE:
		state["meal"] = [meal, meal_last]
	if not treasure_item.empty():
		state["treasure"] = [treasure_wave, treasure_item, treasure_bought]
	return state


func restore(state, wave: int) -> void:
	if not state is Dictionary:
		return
	var saved_job = state.get("contract")
	if saved_job is Array and saved_job.size() == 4:
		var id := _read_int(saved_job[0])
		var target_wave := _read_int(saved_job[1])
		var outcome := _read_int(saved_job[2])
		var prizes = saved_job[3]
		var earliest := BLOCKADE_AFTER + 1 if id == Job.BLOCKADE else START_AFTER + 1
		if (id in [Job.HUNT, Job.ESCORT, Job.BREAKOUT, Job.BLOCKADE] and
			target_wave >= earliest and target_wave <= wave + 1 and
			outcome in [Result.BOOKED, Result.WON, Result.LOST, Result.CLAIMED] and
			(outcome == Result.BOOKED or target_wave <= wave) and
			(id != Job.ESCORT or _valid_prizes(prizes))):
			job = id
			job_wave = target_wave
			result = outcome
			if job == Job.ESCORT:
				escort_prizes = prizes.duplicate()
	var wins = state.get("wins")
	if wins is Array and wins.size() == victories.size():
		for i in range(victories.size()):
			victories[i] = clamp(_read_int(wins[i]), 0, wave)
	losses = clamp(_read_int(state.get("losses")), 0, wave)
	if result == Result.BOOKED and job_wave < wave:
		resolve(job_wave, false)
	var saved_meal = state.get("meal")
	if saved_meal is Array and saved_meal.size() == 2:
		var choice := _read_int(saved_meal[0])
		var last := _read_int(saved_meal[1])
		if choice in [Meal.RECOVERY, Meal.SPEED, Meal.HEAVY] and last >= EVENTS_AFTER + 2 and last <= wave + 2:
			meal = choice
			meal_last = last
	var cargo = state.get("treasure")
	if cargo is Array and cargo.size() == 3 and _read_int(cargo[0]) == wave and wave >= EVENTS_AFTER and cargo[1] is String:
		treasure_wave = wave
		treasure_item = cargo[1]
		treasure_bought = cargo[2] == true


func _valid_prizes(prizes) -> bool:
	return (prizes is Array and prizes.size() == 2 and prizes[0] is String and prizes[1] is String
		and not prizes[0].empty() and not prizes[1].empty() and prizes[0] != prizes[1])


func _read_int(value) -> int:
	if typeof(value) in [TYPE_INT, TYPE_REAL] and int(value) == value:
		return int(value)
	return -1


static func icon(key: String) -> Texture:
	return load("res://mods-unpacked/StrawHat-Luffy/art/voyage_" + key + ".png") as Texture


static func badge_unlocked() -> bool:
	var cfg := ConfigFile.new()
	return cfg.load(BADGE_CONFIG) == OK and cfg.get_value("profiles", str(ProgressData.current_profile_id), false) == true


static func unlock_badge() -> void:
	var cfg := ConfigFile.new()
	cfg.load(BADGE_CONFIG)
	var profile := str(ProgressData.current_profile_id)
	if cfg.get_value("profiles", profile, false) != true:
		cfg.set_value("profiles", profile, true)
		if cfg.save(BADGE_CONFIG) != OK:
			push_warning("Could not save the StrawHat bounty badge")
