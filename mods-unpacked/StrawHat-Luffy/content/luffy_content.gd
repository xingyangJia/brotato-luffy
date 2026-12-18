extends Reference

const WEAPON_ID = "weapon_strawhat_rubber_pistol"
const RUBBER_PISTOL_SCENE = preload("res://mods-unpacked/StrawHat-Luffy/content/rubber_pistol.tscn")
const RUBBER_PISTOL_ICON = preload("res://mods-unpacked/StrawHat-Luffy/art/strawhat_fist_icon.png")

const FIST_TIERS = [
	"res://weapons/melee/fist/1/fist_data.tres",
	"res://weapons/melee/fist/2/fist_2_data.tres",
	"res://weapons/melee/fist/3/fist_3_data.tres",
	"res://weapons/melee/fist/4/fist_4_data.tres"
]
const DAMAGE = [8, 15, 28, 52]
const REACH = [175, 185, 195, 205]


static func create_weapons() -> Array:
	return create_family(WEAPON_ID, "STRAWHAT_WEAPON_RUBBER_PISTOL", RUBBER_PISTOL_SCENE,
		RUBBER_PISTOL_ICON, DAMAGE, REACH, 1.0, 1.0)


static func create_family(id: String, label: String, scene: PackedScene, icon: Texture,
		damage: Array, reach: Array, cooldown: float, knockback: float, templates: Array = FIST_TIERS) -> Array:
	var weapons := []
	var next_tier: WeaponData = null
	for tier in range(templates.size() - 1, -1, -1):
		var template: WeaponData = load(templates[tier])
		var weapon: WeaponData = template.duplicate()
		var stats: WeaponStats = template.stats.duplicate()
		stats.damage = damage[tier]
		stats.max_range = reach[tier]
		stats.cooldown = int(round(stats.cooldown * cooldown))
		stats.knockback = int(round(stats.knockback * knockback))
		weapon.tier = tier
		weapon.my_id = id + "_" + str(tier + 1)
		weapon.weapon_id = id
		weapon.name = label
		weapon.icon = icon
		weapon.scene = scene
		weapon.stats = stats
		weapon.upgrades_into = next_tier
		weapon._generate_hashes()
		weapons.push_front(weapon)
		next_tier = weapon
	return weapons
