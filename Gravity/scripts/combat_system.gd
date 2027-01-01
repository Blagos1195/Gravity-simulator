extends RefCounted
const ContentCatalog = preload("res://scripts/content_catalog.gd")

const LASER := "laser"
const GUN := "gun"
const MISSILE := "missile"

static func weapon_definitions() -> Dictionary:
	var catalog := ContentCatalog.get_catalog()
	var combat: Dictionary = catalog.get("combat", {})
	var catalog_weapons: Dictionary = combat.get("weapons", {})
	if not catalog_weapons.is_empty():
		var result: Dictionary = {}
		for weapon_id in catalog_weapons:
			var weapon: Dictionary = catalog_weapons[weapon_id]
			result[str(weapon_id)] = weapon.duplicate(true)
		return result
	return {
		LASER: {
			"label": "Pulse laser",
			"damage": 35.0,
			"cooldown": 0.35,
			"range": 180000.0,
			"speed": 0.0,
			"gravity_scale": 0.0,
			"drag": 0.0,
			"lifetime": 0.18
		},
		GUN: {
			"label": "Ballistic gun",
			"damage": 18.0,
			"cooldown": 0.16,
			"range": 600000.0,
			"speed": 900.0,
			"gravity_scale": 1.0,
			"drag": 0.0008,
			"lifetime": 6.0
		},
		MISSILE: {
			"label": "Guided missile",
			"damage": 70.0,
			"cooldown": 2.5,
			"range": 1200000.0,
			"speed": 260.0,
			"gravity_scale": 0.35,
			"drag": 0.0001,
			"lifetime": 20.0,
			"homing": 0.8
		}
	}

static func weapon_definition(weapon: String) -> Dictionary:
	var definitions := weapon_definitions()
	return definitions.get(weapon, definitions[LASER])

static func new_match_state() -> Dictionary:
	return {
		"hull": 100.0,
		"shields": 50.0,
		"kills": 0,
		"deaths": 0,
		"respawn_seconds": 0.0,
		"crashed": false
	}

static func apply_damage(match_state: Dictionary, damage: float) -> Dictionary:
	var shield_damage := minf(maxf(0.0, float(match_state.get("shields", 0.0))), damage)
	match_state.shields = maxf(0.0, float(match_state.get("shields", 0.0)) - shield_damage)
	var remaining_damage := maxf(0.0, damage - shield_damage)
	match_state.hull = maxf(0.0, float(match_state.get("hull", 100.0)) - remaining_damage)
	if match_state.hull <= 0.0:
		match_state.crashed = true
		match_state.deaths = int(match_state.get("deaths", 0)) + 1
		match_state.respawn_seconds = 5.0
	return match_state

static func respawn(match_state: Dictionary, delta: float) -> Dictionary:
	var remaining := maxf(0.0, float(match_state.get("respawn_seconds", 0.0)) - delta)
	match_state.respawn_seconds = remaining
	if remaining <= 0.0 and bool(match_state.get("crashed", false)):
		match_state.hull = 100.0
		match_state.shields = 50.0
		match_state.crashed = false
	return match_state
