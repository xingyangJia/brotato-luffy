extends Reference

const CHARACTER_ID = "character_strawhat_nami"
const STORM_ID = "weapon_strawhat_storm_staff"
const WIND_ID = "weapon_strawhat_tide_staff"
const CONDENSER_ID = "item_strawhat_nami_condenser"
const LEDGER_ID = "item_strawhat_nami_ledger"
const NODE = "StrawHatWeatherBattle"

const STORM_DELAY = 0.46
const STORM_COOLDOWN = 2.40
const STORM_COOLDOWN_WITH_CONDENSER = 2.00
const STORM_RADIUS = 90.0
const STORM_RADIUS_WITH_CONDENSER = 108.0
const STORM_DAMAGE = 0.80
const STORM_TARGETS = 5
const STORM_SLOW = 0.40
const STORM_SLOW_SECONDS = 1.1
const ELITE_SLOW = 0.20
const ELITE_SLOW_SECONDS = 0.7

const WIND_PICKUPS = 8
const WIND_RADIUS = 122.0
const WIND_DURATION = 3.20
const WIND_DURATION_WITH_LEDGER = 4.40
const WIND_FIELD_LIMIT = 5
const WIND_WAVE_LIMIT = 15
const WIND_WAVE_LIMIT_WITH_LEDGER = 18


static func can_use(player_index: int) -> bool:
	if player_index != 0 or RunData.is_coop_run or RunData.get_player_count() == 0:
		return false
	var character = RunData.get_player_character(player_index)
	return character != null and character.my_id == CHARACTER_ID
