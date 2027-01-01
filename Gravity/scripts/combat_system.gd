extends RefCounted
const ContentCatalog = preload("res://scripts/content_catalog.gd")
const RocketAssembly = preload("res://scripts/rocket_assembly.gd")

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


static func segment_circle_fraction(start: Vector2, finish: Vector2, center: Vector2, radius: float) -> float:
	var segment := finish - start
	var radius_squared := maxf(0.0, radius) * maxf(0.0, radius)
	var length_squared := segment.length_squared()
	if length_squared <= 0.000001:
		return 0.0 if start.distance_squared_to(center) <= radius_squared else -1.0
	var fraction := clampf((center - start).dot(segment) / length_squared, 0.0, 1.0)
	var closest := start + segment * fraction
	return fraction if closest.distance_squared_to(center) <= radius_squared else -1.0

static func vehicle_collision_radius(stages: Array, stage_index: int) -> float:
	var total_length := 0.0
	var core_radius := 0.0
	for index in range(maxi(0, stage_index), stages.size()):
		var geometry := RocketAssembly.stage_geometry(stages[index])
		total_length += float(geometry.get("length", 1.0))
		for component in geometry.get("stage", {}).get("components", []):
			core_radius = maxf(core_radius, float(component.get("collision_radius_m", 0.5)))
	return maxf(core_radius, total_length * 0.18)


static func segment_component_hit(stages: Array, stage_index: int, vehicle_position: Vector2, vehicle_rotation: float, segment_start: Vector2, segment_finish: Vector2) -> Dictionary:
	var geometries: Array[Dictionary] = []
	var total_length := 0.0
	for index in range(maxi(0, stage_index), stages.size()):
		var geometry := RocketAssembly.stage_geometry(stages[index])
		geometries.append(geometry)
		total_length += float(geometry.get("length", 1.0))
	var cursor := -total_length * 0.5
	var best_fraction := INF
	var best_hit: Dictionary = {}
	for geometry_index in range(geometries.size()):
		var geometry: Dictionary = geometries[geometry_index]
		var stage_center_y := cursor + float(geometry.get("length", 1.0)) * 0.5
		var stage: Dictionary = geometry.get("stage", {})
		var components: Array = stage.get("components", [])
		var positions: Dictionary = geometry.get("component_positions", {})
		for component_index in range(components.size()):
			var component: Dictionary = components[component_index]
			if bool(component.get("destroyed", false)) or float(component.get("component_health", 100.0)) <= 0.0:
				continue
			var radius := maxf(0.25, float(component.get("collision_radius_m", 0.5)))
			var half_length := maxf(0.25, float(component.get("length_m", 1.0)) * 0.5)
			var hit_radius := sqrt(radius * radius + half_length * half_length)
			for local_position in positions.get(component_index, []):
				var world_position: Vector2 = vehicle_position + (Vector2(local_position) + Vector2(0.0, stage_center_y)).rotated(vehicle_rotation)
				var fraction := segment_circle_fraction(segment_start, segment_finish, world_position, hit_radius)
				if fraction >= 0.0 and fraction < best_fraction:
					best_fraction = fraction
					best_hit = {
						"fraction": fraction,
						"stage_index": maxi(0, stage_index) + geometry_index,
						"component_index": component_index,
						"component": component.duplicate(true),
						"world_position": world_position,
						"hit_position": segment_start.lerp(segment_finish, fraction)
					}
		cursor += float(geometry.get("length", 1.0))
	return best_hit

static func debris_impact_damage(speed: float, radius: float) -> float:
	return clampf(maxf(0.0, speed) * 0.15 + maxf(0.0, radius) * 2.0, 5.0, 60.0)

static func apply_component_damage(component: Dictionary, damage: float) -> Dictionary:
	var result := component.duplicate(true)
	var health := clampf(float(result.get("component_health", 100.0)) - maxf(0.0, damage), 0.0, 100.0)
	result["component_health"] = health
	result["destroyed"] = health <= 0.0
	return result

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
