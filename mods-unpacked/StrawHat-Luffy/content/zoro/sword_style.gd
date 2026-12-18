extends Reference

enum Style { SWIFT, HEAVY }

const CHARACTER_ID = "character_strawhat_zoro"
const SWIFT_ID = "weapon_strawhat_wind_cutter"
const HEAVY_ID = "weapon_strawhat_breakwater"
const WRAPS_ID = "item_strawhat_zoro_surf_wraps"
const STONE_ID = "item_strawhat_zoro_honing_stone"
const NODE = "StrawHatSwordBattle"

const SWIFT_DISTANCE = 220.0
const SWIFT_DISTANCE_WITH_WRAPS = 176.0
const SWIFT_SPEED = 1.15
const SWIFT_SPEED_TIME = 0.72
const LANE_EXTENSION = 120.0
const LANE_HALF_WIDTH = 26.0
const HOLD_SECONDS = 1.2
const HOLD_WITH_STONE = 0.9
const HOLD_GRACE = 0.85
const FAN_HALF_ANGLE = PI / 3.0
const FAN_MIN_RANGE = 144.0


static func can_use(player_index: int) -> bool:
	if player_index != 0 or RunData.is_coop_run or RunData.get_player_count() == 0:
		return false
	var character = RunData.get_player_character(player_index)
	return character != null and character.my_id == CHARACTER_ID
