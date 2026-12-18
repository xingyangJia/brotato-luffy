extends Reference

const GEARS = preload("res://mods-unpacked/StrawHat-Luffy/content/gears.gd")
const WEAPONS = preload("res://mods-unpacked/StrawHat-Luffy/content/luffy_content.gd")
const LUFFY = preload("res://mods-unpacked/StrawHat-Luffy/content/luffy.tres")
const DESCRIPTION = preload("res://mods-unpacked/StrawHat-Luffy/content/items/equipment_description.gd")
const ART = "res://mods-unpacked/StrawHat-Luffy/art/"
const IDS = preload("res://mods-unpacked/StrawHat-Luffy/content/catalog_ids.gd")

const ZORO = preload("res://mods-unpacked/StrawHat-Luffy/content/zoro/sword_style.gd")
const ZORO_ACTOR = preload("res://mods-unpacked/StrawHat-Luffy/content/zoro/zoro.tres")
const BLADE_SET = preload("res://items/sets/blade/blade_set_data.tres")
const NATIVE_SWEEP = 1
const KNIVES = [
	"res://weapons/melee/knife/1/knife_data.tres",
	"res://weapons/melee/knife/2/knife_2_data.tres",
	"res://weapons/melee/knife/3/knife_3_data.tres",
	"res://weapons/melee/knife/4/knife_4_data.tres",
]
const SWORDS = [
	"res://weapons/melee/sword/2/sword_2_data.tres",
	"res://weapons/melee/sword/2/sword_2_data.tres",
	"res://weapons/melee/sword/3/sword_3_data.tres",
	"res://weapons/melee/sword/4/sword_4_data.tres",
]

const WEATHER = preload("res://mods-unpacked/StrawHat-Luffy/content/nami/weather.gd")
const NAMI_ACTOR = preload("res://mods-unpacked/StrawHat-Luffy/content/nami/nami.tres")
const SUPPORT_SET = preload("res://items/sets/support/support_set_data.tres")
const STORM_ORB = preload("res://mods-unpacked/StrawHat-Luffy/content/nami/storm_orb.tscn")
const TASERS = [
	"res://weapons/ranged/taser/1/taser_data.tres",
	"res://weapons/ranged/taser/2/taser_2_data.tres",
	"res://weapons/ranged/taser/3/taser_3_data.tres",
	"res://weapons/ranged/taser/4/taser_4_data.tres",
]
const STICKS = [
	"res://weapons/melee/stick/1/stick_data.tres",
	"res://weapons/melee/stick/2/stick_2_data.tres",
	"res://weapons/melee/stick/3/stick_3_data.tres",
	"res://weapons/melee/stick/4/stick_4_data.tres",
]

const FOOTWORK = preload("res://mods-unpacked/StrawHat-Luffy/content/sanji/footwork.gd")
const SANJI_ACTOR = preload("res://mods-unpacked/StrawHat-Luffy/content/sanji/sanji.tres")

const GATLING = "weapon_strawhat_rubber_gatling"
const AXE = "weapon_strawhat_rubber_axe"
const BAZOOKA = "weapon_strawhat_rubber_bazooka"

static func entries() -> Dictionary:
	return {
		"characters": [
			{"resource": LUFFY, "starter_families": [WEAPONS.WEAPON_ID, GATLING, AXE, BAZOOKA]},
			{"resource": ZORO_ACTOR, "starter_families": [ZORO.SWIFT_ID, ZORO.HEAVY_ID]},
			{"resource": NAMI_ACTOR, "starter_families": [WEATHER.STORM_ID, WEATHER.WIND_ID]},
			{"resource": SANJI_ACTOR, "starter_families": FOOTWORK.FAMILIES},
		],
		"weapons": [
			_exclusive(WEAPONS.create_weapons()),
			_move_family(WEAPONS.create_family(GATLING, "STRAWHAT_WEAPON_GATLING",
				preload("res://mods-unpacked/StrawHat-Luffy/content/weapons/rubber_gatling.tscn"),
				preload("res://mods-unpacked/StrawHat-Luffy/art/gear_gatling_icon.png"),
				[6, 11, 20, 37], [105, 113, 121, 129], 1.18, 0.4)),
			_move_family(WEAPONS.create_family(AXE, "STRAWHAT_WEAPON_AXE",
				preload("res://mods-unpacked/StrawHat-Luffy/content/weapons/rubber_axe.tscn"),
				preload("res://mods-unpacked/StrawHat-Luffy/art/gear_axe_icon.png"),
				[12, 22, 40, 73], [119, 130, 141, 152], 1.58, 1.22)),
			_move_family(WEAPONS.create_family(BAZOOKA, "STRAWHAT_WEAPON_BAZOOKA",
				preload("res://mods-unpacked/StrawHat-Luffy/content/weapons/rubber_bazooka.tscn"),
				preload("res://mods-unpacked/StrawHat-Luffy/art/gear_bazooka_icon.png"),
				[9, 17, 31, 57], [151, 159, 167, 175], 1.34, 1.10)),
			_sword_family(WEAPONS.create_family(ZORO.SWIFT_ID, "ZORO_SWIFT",
				preload("res://mods-unpacked/StrawHat-Luffy/content/zoro/wind_cutter.tscn"),
				preload("res://mods-unpacked/StrawHat-Luffy/art/zoro_swift_icon.png"),
				[6, 11, 20, 37], [123, 131, 139, 148], 1.08, 0.85, KNIVES), [24, 38, 66, 119]),
			_sword_family(WEAPONS.create_family(ZORO.HEAVY_ID, "ZORO_HEAVY",
				preload("res://mods-unpacked/StrawHat-Luffy/content/zoro/breakwater.tscn"),
				preload("res://mods-unpacked/StrawHat-Luffy/art/zoro_heavy_icon.png"),
				[15, 27, 48, 86], [140, 152, 165, 178], 1.12, 1.18, SWORDS), [27, 46, 78, 139], true),
			_weather_family(WEAPONS.create_family(WEATHER.STORM_ID, "NAMI_STORM",
				preload("res://mods-unpacked/StrawHat-Luffy/content/nami/storm_staff.tscn"),
				preload("res://mods-unpacked/StrawHat-Luffy/art/nami_storm_icon.png"),
				[6, 11, 20, 36], [304, 322, 340, 358], 1.0, 0.0, TASERS), [25, 42, 71, 125], true),
			_weather_family(WEAPONS.create_family(WEATHER.WIND_ID, "NAMI_WIND",
				preload("res://mods-unpacked/StrawHat-Luffy/content/nami/tide_staff.tscn"),
				preload("res://mods-unpacked/StrawHat-Luffy/art/nami_wind_icon.png"),
				[9, 15, 27, 47], [152, 165, 180, 194], 1.0, 0.85, STICKS), [24, 40, 68, 120]),
			_kick_family(WEAPONS.create_family(FOOTWORK.RUSH_ID, "SANJI_RUSH",
				preload("res://mods-unpacked/StrawHat-Luffy/content/sanji/flame_steps.tscn"),
				preload("res://mods-unpacked/StrawHat-Luffy/art/sanji_rush_icon.png"),
				[7, 13, 23, 42], [132, 143, 154, 166], 2.20, 0.45), [23, 39, 67, 118]),
			_kick_family(WEAPONS.create_family(FOOTWORK.TURN_ID, "SANJI_TURN",
				preload("res://mods-unpacked/StrawHat-Luffy/content/sanji/gale_kick.tscn"),
				preload("res://mods-unpacked/StrawHat-Luffy/art/sanji_turn_icon.png"),
				[12, 21, 36, 64], [149, 161, 174, 188], 3.05, 1.12), [27, 46, 79, 137], true)
		],
		"items": [
			_exclusive([preload("res://mods-unpacked/StrawHat-Luffy/content/straw_hat.tres")]),
			_exclusive([preload("res://mods-unpacked/StrawHat-Luffy/content/bone_meat.tres")]),
			_exclusive([_item(IDS.STEAM, 0, 27, ["stat_attack_speed", "stat_melee_damage"])]),
			_exclusive([_item(IDS.WRAPS, 1, 36, ["stat_melee_damage"])]),
			_exclusive([_item(IDS.SANDALS, 1, 35, ["stat_range", "stat_melee_damage"])]),
			_exclusive([_item(IDS.ANCHOR, 2, 49, ["stat_knockback"])]),
			_exclusive([_item(IDS.CHART, 0, 29, ["stat_harvesting", "stat_speed"])]),
			_exclusive([_item(IDS.BENTO, 0, 30, ["stat_max_hp", "consumable"])]),
			_exclusive([_item(IDS.CAPE, 1, 39, ["stat_speed", "stat_armor"])]),
			_exclusive([_item(IDS.SHELL, 2, 53, ["stat_melee_damage"])]),
			_exclusive([_sword_item("surf_wraps", 0, 28, ["stat_speed"], ZORO.WRAPS_ID)], ZORO.CHARACTER_ID),
			_exclusive([_sword_item("honing_stone", 1, 40, ["stat_melee_damage"], ZORO.STONE_ID)], ZORO.CHARACTER_ID),
			_exclusive([_make_item(WEATHER.CONDENSER_ID, "NAMI_ITEM_CONDENSER", ART + "nami_condenser_icon.png", 1, 40,
				["stat_elemental_damage", "stat_range"])], WEATHER.CHARACTER_ID),
			_exclusive([_make_item(WEATHER.LEDGER_ID, "NAMI_ITEM_LEDGER", ART + "nami_ledger_icon.png", 0, 30,
				["stat_harvesting"])], WEATHER.CHARACTER_ID),
			_exclusive([_make_item(FOOTWORK.INSOLE_ID, "SANJI_ITEM_INSOLE", ART + "sanji_insole_icon.png", 0, 29,
				["stat_attack_speed", "stat_speed"])], FOOTWORK.CHARACTER_ID),
			_exclusive([_make_item(FOOTWORK.BUCKLE_ID, "SANJI_ITEM_BUCKLE", ART + "sanji_buckle_icon.png", 1, 41,
				["stat_speed", "stat_knockback"])], FOOTWORK.CHARACTER_ID)
		]
	}


static func _sword_family(resources: Array, prices: Array, sweeping: bool = false) -> Dictionary:
	for i in range(resources.size()):
		var weapon: WeaponData = resources[i]
		weapon.value = prices[i]
		weapon.unlocked_by_default = true
		if sweeping:
			var stats: MeleeWeaponStats = weapon.stats
			stats.attack_type = NATIVE_SWEEP
		else:
			weapon.sets = weapon.sets + [BLADE_SET]
	return _move_family(resources, ZORO.CHARACTER_ID)


static func _weather_family(resources: Array, prices: Array, ranged: bool = false) -> Dictionary:
	for tier in range(resources.size()):
		var weapon: WeaponData = resources[tier]
		weapon.value = prices[tier]
		weapon.effects = []
		weapon.stats.scaling_stats = [["stat_elemental_damage", [0.85, 0.95, 1.05, 1.15][tier]]]
		if ranged:
			var stats: RangedWeaponStats = weapon.stats
			stats.projectile_scene = STORM_ORB
			stats.projectile_speed = 1230
			stats.nb_projectiles = 1
			stats.piercing = 0
			stats.cooldown = [53, 50, 47, 43][tier]
		else:
			var stats: MeleeWeaponStats = weapon.stats
			stats.attack_type = NATIVE_SWEEP
			stats.cooldown = [50, 47, 44, 40][tier]
			weapon.sets = [SUPPORT_SET]
	return _move_family(resources, WEATHER.CHARACTER_ID)


static func _kick_family(resources: Array, prices: Array, sweeping: bool = false) -> Dictionary:
	for tier in range(resources.size()):
		var weapon: WeaponData = resources[tier]
		weapon.value = prices[tier]
		if sweeping:
			var stats: MeleeWeaponStats = weapon.stats
			stats.attack_type = NATIVE_SWEEP
	return _move_family(resources, FOOTWORK.CHARACTER_ID)


static func _move_family(resources: Array, owner: String = GEARS.CHARACTER_ID) -> Dictionary:
	for weapon in resources:
		weapon.effects = weapon.effects + [_description(weapon.name)]
	return _exclusive(resources, owner)


static func _exclusive(resources: Array, owner: String = GEARS.CHARACTER_ID) -> Dictionary:
	return {"resources": resources, "owners": [owner]}


static func _item(suffix: String, tier: int, price: int, tags: Array) -> ItemData:
	return _make_item(IDS.ITEM_PREFIX + suffix, "STRAWHAT_ITEM_" + suffix.to_upper(), ART + "gear_" + suffix + "_icon.png", tier, price, tags)


static func _sword_item(suffix: String, tier: int, price: int, tags: Array, id: String) -> ItemData:
	return _make_item(id, "ZORO_ITEM_" + suffix.to_upper(), ART + "zoro_" + suffix + "_icon.png", tier, price, tags)


static func _make_item(id: String, name_key: String, texture: String, tier: int, price: int, tags: Array) -> ItemData:
	var item := ItemData.new()
	item.my_id = id
	item.name = name_key
	item.icon = load(texture)
	item.tier = tier
	item.value = price
	item.tags = tags
	item.max_nb = 1
	item.unlocked_by_default = true
	item.effects = [_description(item.name)]
	item._generate_hashes()
	return item


static func _description(label: String) -> Effect:
	var effect = DESCRIPTION.new()
	effect.text_key = label + "_DESC"
	effect.effect_sign = 3
	return effect
