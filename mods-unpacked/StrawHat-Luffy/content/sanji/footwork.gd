extends Reference

enum Style { RUSH, TURN }

const CHARACTER_ID = "character_strawhat_sanji"
const RUSH_ID = "weapon_strawhat_flame_steps"
const TURN_ID = "weapon_strawhat_gale_kick"
const INSOLE_ID = "item_strawhat_sanji_insole"
const BUCKLE_ID = "item_strawhat_sanji_buckle"
const FAMILIES = [RUSH_ID, TURN_ID]
const NODE = "StrawHatKickBattle"

const RUSH_HITS = 3
const RUSH_TRAVEL = 34.0
const RUSH_WINDOW = 1.45
const RUSH_WINDOW_WITH_INSOLE = 1.90
const RUSH_RADIUS = 64.0
const RUSH_DELAY = [0.10, 0.25]
const RUSH_DAMAGE = 0.42

const TURN_TRAVEL = 48.0
const TURN_TRAVEL_WITH_BUCKLE = 32.0
const TURN_DOT_LIMIT = 0.34202014 # cos(70 degrees)
const TURN_WINDOW = 0.95
const TURN_WINDOW_WITH_BUCKLE = 1.25
const TURN_RADIUS = 120.0
const TURN_DELAY = 0.18
const TURN_TARGETS = 5
const TURN_DAMAGE = 0.62
const TURN_PUSH = 30.0
const TURN_ELITE_PUSH = 12.0


static func can_use(player_index: int) -> bool:
	if player_index != 0 or RunData.is_coop_run or RunData.get_player_count() == 0:
		return false
	var actor = RunData.get_player_character(player_index)
	return actor != null and actor.my_id == CHARACTER_ID
