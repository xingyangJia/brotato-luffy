extends Reference

enum Haki { NONE, ARMAMENT, OBSERVATION, CONQUEROR }
enum Crew { NONE, ZORO, NAMI, CHOPPER }

const HAKI_AFTER = 8
const CREW_AFTER = 12
const ARMAMENT_HITS = 3
const OBSERVATION_MISSES = 3
const OBSERVATION_SPEED = 1.25
const CONQUEROR_ENEMIES = 5
const ZORO_TARGETS = 3
const NAMI_MATERIALS = 16

const HAKI_NAMES = ["", "STRAWHAT_HAKI_ARMAMENT", "STRAWHAT_HAKI_OBSERVATION", "STRAWHAT_HAKI_CONQUEROR"]
const CREW_NAMES = ["", "STRAWHAT_CREW_ZORO", "STRAWHAT_CREW_NAMI", "STRAWHAT_CREW_CHOPPER"]
const HAKI_ICONS = ["", "training_armament", "training_observation", "training_conqueror"]
const CREW_ICONS = ["", "training_zoro", "training_nami", "training_chopper"]
const ART = "res://mods-unpacked/StrawHat-Luffy/art/"


static func name_key(haki_group: bool, choice: int) -> String:
	return HAKI_NAMES[choice] if haki_group else CREW_NAMES[choice]


static func icon(haki_group: bool, choice: int) -> Texture:
	var file: String = HAKI_ICONS[choice] if haki_group else CREW_ICONS[choice]
	return load(ART + file + ".png") as Texture


static func crew_summary(crew: int, damage: int, healing: int) -> String:
	if crew == Crew.NONE:
		return ""
	var name_text := TranslationServer.translate(name_key(false, crew))
	var key := "STRAWHAT_CREW_HEALING" if crew == Crew.CHOPPER else "STRAWHAT_CREW_DAMAGE"
	var amount := healing if crew == Crew.CHOPPER else damage
	return TranslationServer.translate(key) % [name_text, amount]
