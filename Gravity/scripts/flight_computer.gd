extends RefCounted
class_name FlightComputer

const PlanetarySystem = preload("res://scripts/planetary_system.gd")

static var G := 6.67430e-11
static var EARTH_MU := 3.986004418e14
static var EARTH_RADIUS := 6.371e6
static var MOON_ORBIT_RADIUS := 3.844e8
static var MOON_MASS := 7.342e22
static var MOON_RADIUS := 1.7374e6
static var MOON_MU := G * MOON_MASS
static var SUN_MU := 1.32712440018e20
static var EARTH_ORBIT_RADIUS := 1.495978707e11
static var EARTH_ORBIT_PERIOD := 365.256363004 * 86400.0
const INFINITE_FUEL_PLANNING_DELTA_V := 100000.0
const BURN_COMPLETION_TOLERANCE := 0.05
const SATELLITE_TARGET_INDEX_BASE := 1000
static var PLANET_TARGETS: Array[Dictionary] = []
static var SATELLITE_TARGETS: Array[Dictionary] = []

static func _static_init() -> void:
	G = PlanetarySystem.G
	EARTH_MU = G * PlanetarySystem.EARTH_MASS
	EARTH_RADIUS = PlanetarySystem.EARTH_RADIUS
	MOON_ORBIT_RADIUS = PlanetarySystem.MOON_TRANSFER_ORBIT_RADIUS
	MOON_MASS = PlanetarySystem.MOON_MASS
	MOON_RADIUS = PlanetarySystem.MOON_RADIUS
	MOON_MU = G * MOON_MASS
	SUN_MU = G * PlanetarySystem.SUN_MASS
	for planet in PlanetarySystem.PLANETS:
		if str(planet.get("name", "")) == "Earth":
			EARTH_ORBIT_RADIUS = float(planet.get("a", EARTH_ORBIT_RADIUS / PlanetarySystem.ASTRONOMICAL_UNIT)) * PlanetarySystem.ASTRONOMICAL_UNIT
			EARTH_ORBIT_PERIOD = float(planet.get("orbital_period", 365.256)) * 86400.0
			continue
		PLANET_TARGETS.append({
			"name": str(planet.get("name", "")),
			"radius": float(planet.get("a", 0.0)) * PlanetarySystem.ASTRONOMICAL_UNIT,
			"planet_radius": float(planet.get("radius", 0.0)),
			"mass": float(planet.get("mass", 0.0)),
			"period_days": float(planet.get("orbital_period", 0.0))
		})
	SATELLITE_TARGETS = _build_satellite_targets(PlanetarySystem.PLANETS)

static func set_world_scale(scale_name: String) -> void:
	PlanetarySystem.set_world_scale(scale_name)
	EARTH_MU = G * PlanetarySystem.EARTH_MASS
	EARTH_RADIUS = PlanetarySystem.EARTH_RADIUS
	MOON_ORBIT_RADIUS = PlanetarySystem.MOON_TRANSFER_ORBIT_RADIUS
	MOON_MASS = PlanetarySystem.MOON_MASS
	MOON_RADIUS = PlanetarySystem.MOON_RADIUS
	MOON_MU = G * MOON_MASS
	SUN_MU = G * PlanetarySystem.SUN_MASS
	PLANET_TARGETS = []
	for planet in PlanetarySystem.PLANETS:
		if str(planet.get("name", "")) == "Earth":
			EARTH_ORBIT_RADIUS = float(planet.get("a", EARTH_ORBIT_RADIUS / PlanetarySystem.ORIGINAL_ASTRONOMICAL_UNIT)) * PlanetarySystem.ASTRONOMICAL_UNIT
			EARTH_ORBIT_PERIOD = float(planet.get("orbital_period", 365.256)) * 86400.0 * pow(PlanetarySystem.WORLD_DISTANCE_SCALE, 1.5)
			continue
		PLANET_TARGETS.append({
			"name": str(planet.get("name", "")),
			"radius": float(planet.get("a", 0.0)) * PlanetarySystem.ASTRONOMICAL_UNIT,
			"planet_radius": float(planet.get("radius", 0.0)),
			"mass": float(planet.get("mass", 0.0)),
			"period_days": float(planet.get("orbital_period", 0.0)) * pow(PlanetarySystem.WORLD_DISTANCE_SCALE, 1.5)
		})
	SATELLITE_TARGETS = _build_satellite_targets(PlanetarySystem.PLANETS)

static func _build_satellite_targets(planets: Array) -> Array[Dictionary]:
	var targets: Array[Dictionary] = []
	for planet in planets:
		var host_name := str(planet.get("name", ""))
		var host_target_index := -2 if host_name == "Earth" else -1
		if host_target_index != -2:
			for planet_index in range(PLANET_TARGETS.size()):
				if str(PLANET_TARGETS[planet_index].get("name", "")) == host_name:
					host_target_index = planet_index
					break
		for satellite_variant in planet.get("satellites", []):
			var satellite: Dictionary = satellite_variant
			var satellite_name := str(satellite.get("name", ""))
			targets.append({
				"id": SATELLITE_TARGET_INDEX_BASE + targets.size(),
				"name": "%s %s" % [host_name, satellite_name],
				"display_name": "%s (%s)" % [satellite_name, host_name],
				"host_name": host_name,
				"host_target_index": host_target_index
			})
	return targets

static func _satellite_target_data(target_index: int) -> Dictionary:
	var satellite_index := target_index - SATELLITE_TARGET_INDEX_BASE
	if satellite_index < 0 or satellite_index >= SATELLITE_TARGETS.size():
		return {}
	return SATELLITE_TARGETS[satellite_index]

static func satellite_targets_for_host(host_name: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for satellite in SATELLITE_TARGETS:
		if str(satellite.get("host_name", "")) == host_name:
			result.append(satellite.duplicate(true))
	return result


static func _is_satellite_target(target_index: int) -> bool:
	return not _satellite_target_data(target_index).is_empty()

static func _is_valid_target_index(target_index: int) -> bool:
	return target_index == -2 or target_index == -1 or (target_index >= 0 and target_index < PLANET_TARGETS.size()) or _is_satellite_target(target_index)

static func target_body_name(target_index: int) -> String:
	if target_index == -2:
		return "Earth"
	if target_index == -1:
		return "Moon"
	if target_index >= 0 and target_index < PLANET_TARGETS.size():
		return str(PLANET_TARGETS[target_index].get("name", ""))
	var satellite: Dictionary = _satellite_target_data(target_index)
	if not satellite.is_empty():
		return str(satellite.get("name", ""))
	return ""

static func target_host_name(target_index: int) -> String:
	if target_index == -1 or target_index == -2:
		return "Earth"
	var satellite := _satellite_target_data(target_index)
	return str(satellite.get("host_name", "")) if not satellite.is_empty() else ""

static func target_id_for_body_name(body_name: String) -> int:
	if body_name == "Earth":
		return -2
	if body_name == "Moon":
		return -1
	for index in range(PLANET_TARGETS.size()):
		if str(PLANET_TARGETS[index].get("name", "")) == body_name:
			return index
	for satellite in SATELLITE_TARGETS:
		if str(satellite.get("name", "")) == body_name:
			return int(satellite.get("id", -999))
	return -999


static func local_transfer_search_precise(start_position_components: PackedFloat64Array, start_velocity: Vector2, start_time: float, target_index: int, maximum_delta_v: float, speed_priority: float = 0.0, target_orbit_altitude: float = 100000.0) -> Dictionary:
	var coarse := simulated_transfer_search_precise(start_position_components, start_velocity, start_time, target_index, maximum_delta_v, speed_priority, true, target_orbit_altitude)
	if not bool(coarse.get("valid", false)):
		return coarse
	var refined := simulated_transfer_search_precise(start_position_components, start_velocity, start_time, target_index, maximum_delta_v, speed_priority, false, target_orbit_altitude, coarse)
	if not bool(refined.get("valid", false)):
		return coarse
	refined["search_mode"] = "LOCAL_DIRECT"
	refined["route_type"] = "DIRECT"
	refined["gravity_assists"] = []
	refined["coarse_candidates"] = int(coarse.get("search_candidates", 0))
	refined["refined_candidates"] = int(refined.get("search_candidates", 0))
	refined["search_candidates"] = int(coarse.get("search_candidates", 0)) + int(refined.get("search_candidates", 0))
	return refined

static func minimum_safe_orbit_altitude(body_name: String, body_radius: float) -> float:
	var atmosphere_height := maxf(0.0, PlanetarySystem.planetary_atmosphere_height(body_name))
	var atmosphere_margin := maxf(1000.0, atmosphere_height * 0.1) if atmosphere_height > 0.0 else 0.0
	return maxf(maxf(1000.0, body_radius * 0.001), atmosphere_height + atmosphere_margin)


static func maximum_stable_orbit_altitude(body_radius: float, sphere_of_influence: float) -> float:
	if body_radius <= 0.0 or sphere_of_influence <= body_radius:
		return 0.0
	return maxf(0.0, sphere_of_influence * 0.45 - body_radius)


static func orbit_radius_tolerance(target_radius: float) -> float:
	return maxf(500.0, minf(4000.0, target_radius * 0.0008))


static func orbital_state(position: Vector2, velocity: Vector2, mu: float = -1.0) -> Dictionary:
	if mu < 0.0:
		mu = EARTH_MU
	var radius := position.length()
	if radius <= 0.0 or mu <= 0.0:
		return {"valid": false}
	var speed_squared := velocity.length_squared()
	var specific_energy := speed_squared * 0.5 - mu / radius
	var angular_momentum := position.cross(velocity)
	var eccentricity_vector := Vector2(velocity.y * angular_momentum, -velocity.x * angular_momentum) / mu - position / radius
	var eccentricity := eccentricity_vector.length()
	var semi_major_axis := -mu / (2.0 * specific_energy) if absf(specific_energy) > 0.000001 else INF
	var periapsis := semi_major_axis * (1.0 - eccentricity) if semi_major_axis > 0.0 else -semi_major_axis * (eccentricity - 1.0)
	var apoapsis := semi_major_axis * (1.0 + eccentricity) if eccentricity < 1.0 and semi_major_axis > 0.0 else INF
	var radial_speed := velocity.dot(position / radius)
	var tangential_speed := absf(angular_momentum) / radius
	return {
		"valid": true,
		"specific_energy": specific_energy,
		"angular_momentum": angular_momentum,
		"eccentricity": eccentricity,
		"semi_major_axis": semi_major_axis,
		"periapsis": periapsis,
		"apoapsis": apoapsis,
		"radial_speed": radial_speed,
		"tangential_speed": tangential_speed,
		"bound": specific_energy < 0.0
	}

static func circular_orbit_speed(radius: float, mu: float = -1.0) -> float:
	if mu < 0.0:
		mu = EARTH_MU
	if radius <= 0.0 or mu <= 0.0:
		return 0.0
	return sqrt(mu / radius)

static func circularisation_burn(position: Vector2, velocity: Vector2, prograde: bool = true, mu: float = -1.0) -> Dictionary:
	if mu < 0.0:
		mu = EARTH_MU
	var radius := position.length()
	if radius <= 0.0:
		return {"valid": false}
	var tangent := Vector2(-position.y, position.x).normalized()
	var direction := 1.0 if velocity.dot(tangent) >= 0.0 else -1.0
	if not prograde:
		direction *= -1.0
	var desired_velocity := tangent * direction * circular_orbit_speed(radius, mu)
	var burn_vector := desired_velocity - velocity
	return {
		"valid": true,
		"delta_v": burn_vector.length(),
		"burn_vector": burn_vector,
		"desired_velocity": desired_velocity,
		"direction": burn_vector.normalized() if burn_vector.length() > 0.001 else Vector2.ZERO
	}

static func target_radius_burn(position: Vector2, velocity: Vector2, target_radius: float, mu: float = -1.0) -> Dictionary:
	if mu < 0.0:
		mu = EARTH_MU
	var radius := position.length()
	if radius <= 0.0 or target_radius <= 0.0 or mu <= 0.0:
		return {"valid": false}
	var tangent := Vector2(-position.y, position.x).normalized()
	var direction := 1.0 if velocity.dot(tangent) >= 0.0 else -1.0
	var transfer_semi_major_axis := (radius + target_radius) * 0.5
	var desired_speed := sqrt(mu * (2.0 / radius - 1.0 / transfer_semi_major_axis))
	var desired_velocity := tangent * direction * desired_speed
	var burn_vector := desired_velocity - velocity
	var resulting_orbit := orbital_state(position, desired_velocity, mu)
	var safe_periapsis := target_radius
	return {
		"valid": bool(resulting_orbit.get("bound", false)) and target_radius > 0.0,
		"delta_v": burn_vector.length(),
		"burn_vector": burn_vector,
		"desired_velocity": desired_velocity,
		"direction": burn_vector.normalized() if burn_vector.length() > 0.001 else Vector2.ZERO,
		"target_radius": target_radius,
		"periapsis": float(resulting_orbit.get("periapsis", 0.0)),
		"apoapsis": float(resulting_orbit.get("apoapsis", INF)),
		"safe_periapsis": safe_periapsis
	}

static func manoeuvre_burn_guidance(position: Vector2, velocity: Vector2, prograde_delta_v: float, radial_delta_v: float) -> Dictionary:
	var radius := position.length()
	if radius <= 0.0:
		return {"valid": false}
	var radial := position / radius
	var tangent := Vector2(-radial.y, radial.x)
	if position.cross(velocity) < 0.0:
		tangent = -tangent
	var burn_vector := tangent * prograde_delta_v + radial * radial_delta_v
	return {
		"valid": true,
		"burn_vector": burn_vector,
		"delta_v": burn_vector.length(),
		"direction": burn_vector.normalized() if burn_vector.length() > 0.001 else Vector2.ZERO,
		"prograde": prograde_delta_v,
		"radial": radial_delta_v,
		"angle_from_prograde": atan2(radial_delta_v, prograde_delta_v)
	}

static func hohmann_transfer(origin_radius: float, target_radius: float, mu: float = -1.0) -> Dictionary:
	if mu < 0.0:
		mu = EARTH_MU
	if origin_radius <= 0.0 or target_radius <= 0.0 or is_equal_approx(origin_radius, target_radius):
		return {"valid": false}
	var transfer_axis := (origin_radius + target_radius) * 0.5
	var origin_speed := sqrt(mu / origin_radius)
	var target_speed := sqrt(mu / target_radius)
	var transfer_origin_speed := sqrt(mu * (2.0 / origin_radius - 1.0 / transfer_axis))
	var transfer_target_speed := sqrt(mu * (2.0 / target_radius - 1.0 / transfer_axis))
	var first_burn := absf(transfer_origin_speed - origin_speed)
	var second_burn := absf(target_speed - transfer_target_speed)
	var transfer_time := PI * sqrt(pow(transfer_axis, 3.0) / mu)
	return {
		"valid": true,
		"departure_delta_v": first_burn,
		"arrival_delta_v": second_burn,
		"total_delta_v": first_burn + second_burn,
		"transfer_time": transfer_time,
		"transfer_semi_major_axis": transfer_axis
	}

static func interplanetary_transfer(target_index: int, parking_altitude: float = 200000.0) -> Dictionary:
	if target_index == -1:
		var lunar := hohmann_transfer(EARTH_RADIUS + parking_altitude, EARTH_RADIUS + MOON_ORBIT_RADIUS)
		if not bool(lunar.get("valid", false)):
			return {"valid": false}
		var lunar_transfer_axis := (EARTH_RADIUS + parking_altitude + EARTH_RADIUS + MOON_ORBIT_RADIUS) * 0.5
		var lunar_arrival_speed := sqrt(EARTH_MU * (2.0 / (EARTH_RADIUS + MOON_ORBIT_RADIUS) - 1.0 / lunar_transfer_axis))
		var moon_orbital_speed := sqrt(EARTH_MU / (EARTH_RADIUS + MOON_ORBIT_RADIUS))
		var lunar_arrival_excess := absf(lunar_arrival_speed - moon_orbital_speed)
		var lunar_parking_radius := MOON_RADIUS + 100000.0
		var lunar_circular_speed := sqrt(MOON_MU / lunar_parking_radius)
		var lunar_capture_speed := sqrt(lunar_arrival_excess * lunar_arrival_excess + 2.0 * MOON_MU / lunar_parking_radius)
		var lunar_capture_delta_v := lunar_capture_speed - lunar_circular_speed
		return {
			"valid": true,
			"name": "Moon",
			"departure_delta_v": float(lunar.departure_delta_v),
			"arrival_delta_v": lunar_capture_delta_v,
			"total_delta_v": float(lunar.departure_delta_v) + lunar_capture_delta_v,
			"transfer_time": float(lunar.transfer_time),
			"direction": 1.0,
			"phase_angle": 0.0,
			"arrival_excess_speed": lunar_arrival_excess
		}
	if target_index < 0 or target_index >= PLANET_TARGETS.size():
		return {"valid": false}
	var target: Dictionary = PLANET_TARGETS[target_index]
	var target_radius := float(target.radius)
	var planet_transfer_axis := (EARTH_ORBIT_RADIUS + target_radius) * 0.5
	var earth_speed := sqrt(SUN_MU / EARTH_ORBIT_RADIUS)
	var target_speed := sqrt(SUN_MU / target_radius)
	var transfer_departure_speed := sqrt(SUN_MU * (2.0 / EARTH_ORBIT_RADIUS - 1.0 / planet_transfer_axis))
	var transfer_arrival_speed := sqrt(SUN_MU * (2.0 / target_radius - 1.0 / planet_transfer_axis))
	var departure_excess := absf(transfer_departure_speed - earth_speed)
	var arrival_excess := absf(target_speed - transfer_arrival_speed)
	var target_parking_radius := maxf(float(target.planet_radius) + 200000.0, float(target.planet_radius) * 1.1)
	var target_mu := G * float(target.mass)
	var target_circular_speed := sqrt(target_mu / target_parking_radius)
	var target_capture_speed := sqrt(arrival_excess * arrival_excess + 2.0 * target_mu / target_parking_radius)
	var arrival_capture_delta_v := target_capture_speed - target_circular_speed
	var parking_radius := EARTH_RADIUS + maxf(70000.0, parking_altitude)
	var parking_speed := circular_orbit_speed(parking_radius)
	var escape_speed := sqrt(departure_excess * departure_excess + 2.0 * EARTH_MU / parking_radius)
	var injection_delta_v := escape_speed - parking_speed
	var transfer_time := PI * sqrt(pow(planet_transfer_axis, 3.0) / SUN_MU)
	var target_mean_motion := TAU / (float(target.period_days) * 86400.0)
	var phase_angle := wrapf(PI - target_mean_motion * transfer_time, -PI, PI)
	return {
		"valid": true,
		"name": str(target.name),
		"departure_delta_v": injection_delta_v,
		"arrival_delta_v": arrival_capture_delta_v,
		"total_delta_v": injection_delta_v + arrival_capture_delta_v,
		"transfer_time": transfer_time,
		"departure_excess_speed": departure_excess,
		"arrival_excess_speed": arrival_excess,
		"direction": 1.0 if transfer_departure_speed >= earth_speed else -1.0,
		"phase_angle": phase_angle,
		"transfer_semi_major_axis": planet_transfer_axis
	}

static func departure_wait_time(target_index: int, current_time: float, parking_position: Vector2 = Vector2.ZERO) -> float:
	if _is_satellite_target(target_index):
		target_index = int(_satellite_target_data(target_index).get("host_target_index", -1))
	if target_index == -1:
		if parking_position.length() <= EARTH_RADIUS:
			return 0.0
		var lunar_window_transfer := hohmann_transfer(parking_position.length(), EARTH_RADIUS + MOON_ORBIT_RADIUS)
		var lunar_rate := TAU / (27.321661 * 86400.0)
		var parking_rate := sqrt(EARTH_MU / pow(parking_position.length(), 3.0))
		var lunar_current_phase := wrapf(lunar_rate * current_time - parking_position.angle(), -PI, PI)
		var lunar_desired_phase := wrapf(PI - lunar_rate * float(lunar_window_transfer.get("transfer_time", 0.0)), -PI, PI)
		var lunar_relative_rate := lunar_rate - parking_rate
		var lunar_phase_difference := wrapf(lunar_desired_phase - lunar_current_phase, -PI, PI)
		var lunar_wait := lunar_phase_difference / lunar_relative_rate
		return fposmod(lunar_wait, TAU / absf(lunar_relative_rate))
	if target_index < 0 or target_index >= PLANET_TARGETS.size():
		return 0.0
	var target: Dictionary = PLANET_TARGETS[target_index]
	var earth_rate := TAU / EARTH_ORBIT_PERIOD
	var target_rate := TAU / (float(target.period_days) * 86400.0)
	var relative_rate := target_rate - earth_rate
	if absf(relative_rate) < 0.000000000001:
		return 0.0
	var earth_angle := earth_rate * current_time
	var target_angle := target_rate * current_time
	var current_phase := wrapf(target_angle - earth_angle, -PI, PI)
	var planetary_window_transfer := interplanetary_transfer(target_index)
	var desired_phase := float(planetary_window_transfer.get("phase_angle", 0.0))
	var phase_difference := wrapf(desired_phase - current_phase, -PI, PI)
	var wait := phase_difference / relative_rate
	var synodic_period := TAU / absf(relative_rate)
	return fposmod(wait, synodic_period)

static func departure_periapsis_direction(target_index: int, current_time: float, parking_radius: float) -> Vector2:
	if _is_satellite_target(target_index):
		target_index = int(_satellite_target_data(target_index).get("host_target_index", -1))
	if target_index == -1:
		var transfer := hohmann_transfer(parking_radius, EARTH_RADIUS + MOON_ORBIT_RADIUS)
		var moon_rate := TAU / (27.321661 * 86400.0)
		var arrival_angle := moon_rate * (current_time + float(transfer.get("transfer_time", 0.0)))
		return -Vector2(cos(arrival_angle), sin(arrival_angle))
	if target_index < 0 or target_index >= PLANET_TARGETS.size():
		return Vector2.ZERO
	var transfer_data := interplanetary_transfer(target_index, parking_radius - EARTH_RADIUS)
	var direction_sign := float(transfer_data.get("direction", 1.0))
	var excess_speed := float(transfer_data.get("departure_excess_speed", 0.0))
	var eccentricity := 1.0 + parking_radius * excess_speed * excess_speed / EARTH_MU
	var bend_angle := atan(1.0 / sqrt(maxf(0.000001, eccentricity * eccentricity - 1.0)))
	var earth_rate := TAU / EARTH_ORBIT_PERIOD
	var earth_angle := earth_rate * current_time
	var earth_tangent := Vector2(-sin(earth_angle), cos(earth_angle))
	var asymptote_direction := earth_tangent * direction_sign
	var periapsis_tangent := asymptote_direction.rotated(direction_sign * bend_angle)
	return periapsis_tangent.rotated(-direction_sign * PI * 0.5).normalized()


static func parking_orbit_recovery_plan(position: Vector2, velocity: Vector2, body_mu: float, body_radius: float, body_soi: float, body_name: String, requested_altitude: float = 200000.0) -> Dictionary:
	if body_mu <= 0.0 or body_radius <= 0.0 or position.length() <= 0.0 or body_name.is_empty():
		return {"valid": false, "reason": "Invalid current-body state."}
	var minimum_altitude := minimum_safe_orbit_altitude(body_name, body_radius)
	var maximum_altitude := maximum_stable_orbit_altitude(body_radius, body_soi)
	var current_radius := position.length()
	if maximum_altitude <= minimum_altitude:
		return {"valid": false, "reason": "The current body has no safe parking-orbit band."}
	if current_radius <= body_radius or current_radius >= body_soi:
		return {"valid": false, "reason": "The spacecraft is outside the body's physical sphere of influence."}
	var orbit_margin := orbit_radius_tolerance(body_radius + maximum_altitude)
	var minimum_target_altitude := minimum_altitude + orbit_radius_tolerance(body_radius + minimum_altitude)
	var maximum_target_altitude := maximum_altitude - orbit_margin
	if maximum_target_altitude <= minimum_target_altitude:
		return {"valid": false, "reason": "The current body has no parking-orbit band with adequate safety margins."}
	var target_altitude := clampf(requested_altitude, minimum_target_altitude, maximum_target_altitude)
	var target_radius := body_radius + target_altitude
	var burn := target_radius_burn(position, velocity, target_radius, body_mu)
	if not bool(burn.get("valid", false)):
		return {"valid": false, "reason": "No bound recovery orbit can be created from the current state."}
	var recovered_orbit := orbital_state(position, Vector2(burn.get("desired_velocity", velocity)), body_mu)
	var periapsis := float(recovered_orbit.get("periapsis", 0.0))
	var apoapsis := float(recovered_orbit.get("apoapsis", INF))
	var lower_safe_radius := body_radius + minimum_altitude
	var upper_safe_radius := body_radius + maximum_altitude
	var atmospheric_floor := body_radius + maxf(1000.0, PlanetarySystem.planetary_atmosphere_height(body_name))
	var staged_from_high_orbit := current_radius > upper_safe_radius and periapsis > lower_safe_radius and absf(apoapsis - current_radius) <= orbit_radius_tolerance(current_radius)
	var staged_from_low_orbit := current_radius < lower_safe_radius and current_radius > atmospheric_floor and apoapsis < upper_safe_radius and absf(apoapsis - target_radius) <= orbit_radius_tolerance(target_radius)
	var already_safe := periapsis > lower_safe_radius and apoapsis < upper_safe_radius
	if not bool(recovered_orbit.get("bound", false)) or not (already_safe or staged_from_high_orbit or staged_from_low_orbit):
		return {"valid": false, "reason": "No safe direct or staged recovery orbit can be created from the current state."}
	return {
		"valid": true,
		"staged": not already_safe,
		"burn_vector": Vector2(burn.get("burn_vector", Vector2.ZERO)),
		"desired_velocity": Vector2(burn.get("desired_velocity", velocity)),
		"delta_v": float(burn.get("delta_v", INF)),
		"target_altitude": target_altitude,
		"target_radius": target_radius,
		"periapsis": periapsis,
		"apoapsis": apoapsis
	}


static func arrival_capture_burn(position: Vector2, velocity: Vector2, body_mu: float, body_radius: float, target_altitude: float = 100000.0, minimum_safe_altitude: float = 1000.0) -> Dictionary:
	var radius := position.length()
	var target_radius := body_radius + maxf(minimum_safe_altitude, target_altitude)
	if body_mu <= 0.0 or radius <= body_radius + minimum_safe_altitude:
		return {"valid": false, "reason": "Encounter is below the minimum safe altitude."}
	if radius < target_radius:
		if target_radius - radius > orbit_radius_tolerance(target_radius):
			return {"valid": false, "reason": "Encounter is below the requested target-orbit radius."}
		target_radius = radius
	var capture := target_radius_burn(position, velocity, target_radius, body_mu)
	if not bool(capture.get("valid", false)):
		return {"valid": false, "reason": "Capture burn does not produce a bound orbit."}
	if float(capture.get("periapsis", 0.0)) < target_radius * 0.999:
		return {"valid": false, "reason": "Capture periapsis is below the requested orbit radius."}
	var transfer_axis := (radius + target_radius) * 0.5
	var transfer_speed_at_periapsis := sqrt(body_mu * (2.0 / target_radius - 1.0 / transfer_axis))
	var circular_speed := sqrt(body_mu / target_radius)
	var circularisation_delta_v := absf(circular_speed - transfer_speed_at_periapsis)
	var burn_vector: Vector2 = capture.burn_vector
	var desired_velocity: Vector2 = capture.desired_velocity
	return {
		"valid": true,
		"burn_vector": burn_vector,
		"delta_v": burn_vector.length(),
		"desired_velocity": desired_velocity,
		"periapsis": float(capture.periapsis),
		"apoapsis": float(capture.apoapsis),
		"safe_periapsis": target_radius,
		"target_radius": target_radius,
		"circularisation_delta_v": circularisation_delta_v,
		"total_delta_v": burn_vector.length() + circularisation_delta_v
	}

static func available_delta_v(design: Dictionary, active_stage_index: int = 0, active_fuel: float = -1.0) -> float:
	var stages: Array = design.get("stages", [])
	if stages.is_empty():
		return 0.0
	var stage_start := clampi(active_stage_index, 0, stages.size() - 1)
	var mass := float(design.get("payload_mass", 0.0))
	for i in range(stage_start, stages.size()):
		var stage: Dictionary = stages[i]
		var stage_fuel := float(stage.get("fuel_capacity", 0.0))
		if i == stage_start and active_fuel >= 0.0:
			stage_fuel = minf(stage_fuel, active_fuel)
		mass += float(stage.get("dry_mass", 0.0)) + stage_fuel
	var delta_v := 0.0
	for i in range(stage_start, stages.size()):
		var stage: Dictionary = stages[i]
		var stage_fuel := float(stage.get("fuel_capacity", 0.0))
		if i == stage_start and active_fuel >= 0.0:
			stage_fuel = minf(stage_fuel, active_fuel)
		var dry_mass := float(stage.get("dry_mass", 0.0))
		var flow := float(stage.get("flow", 0.0))
		var thrust := float(stage.get("vacuum_thrust", 0.0))
		var final_mass := mass - stage_fuel
		if stage_fuel > 0.0 and flow > 0.0 and thrust > 0.0 and final_mass > 0.0:
			delta_v += thrust / flow * log(mass / final_mass)
		mass = final_mass - dry_mass
	return delta_v


static func _simulated_target_state(target_index: int, time_seconds: float, body_states: Dictionary = {}) -> Dictionary:
	if not _is_valid_target_index(target_index):
		return {}
	var states := body_states if not body_states.is_empty() else PlanetarySystem.gravity_body_states(time_seconds)
	var target_name := target_body_name(target_index)
	for body_variant in states.get("surface_bodies", []):
		var body: Dictionary = body_variant
		if str(body.get("name", "")) == target_name:
			return body.duplicate()
	return {}


static func _segment_intersects_circle(start: Vector2, finish: Vector2, center: Vector2, radius: float) -> bool:
	var segment := finish - start
	var length_squared := segment.length_squared()
	var fraction := 0.0
	if length_squared > 0.0:
		fraction = clampf((center - start).dot(segment) / length_squared, 0.0, 1.0)
	var closest := start + segment * fraction
	return closest.distance_squared_to(center) <= radius * radius


static func _segment_intersects_circle_precise(start: PackedFloat64Array, finish: PackedFloat64Array, center: PackedFloat64Array, radius: float) -> bool:
	if start.size() < 2 or finish.size() < 2 or center.size() < 2:
		return false
	var segment_x: float = finish[0] - start[0]
	var segment_y: float = finish[1] - start[1]
	var length_squared := segment_x * segment_x + segment_y * segment_y
	var fraction := 0.0
	if length_squared > 0.0:
		fraction = clampf(((center[0] - start[0]) * segment_x + (center[1] - start[1]) * segment_y) / length_squared, 0.0, 1.0)
	var closest_x := start[0] + segment_x * fraction
	var closest_y := start[1] + segment_y * fraction
	var offset_x := closest_x - center[0]
	var offset_y := closest_y - center[1]
	return offset_x * offset_x + offset_y * offset_y <= radius * radius


static func simulated_transfer_search(start_position: Vector2, start_velocity: Vector2, start_time: float, target_index: int, maximum_delta_v: float, speed_priority: float = 0.0, coarse_search: bool = false, target_orbit_altitude: float = 100000.0) -> Dictionary:
	return simulated_transfer_search_precise(PackedFloat64Array([start_position.x, start_position.y]), start_velocity, start_time, target_index, maximum_delta_v, speed_priority, coarse_search, target_orbit_altitude)


static func simulated_transfer_search_precise(start_position_components: PackedFloat64Array, start_velocity: Vector2, start_time: float, target_index: int, maximum_delta_v: float, speed_priority: float = 0.0, coarse_search: bool = false, target_orbit_altitude: float = 100000.0, refinement_center: Dictionary = {}, allow_flyby: bool = false) -> Dictionary:
	if start_position_components.size() < 2 or not _is_valid_target_index(target_index) or maximum_delta_v <= 0.0:
		return {"valid": false, "reason": "Invalid target, position or manoeuvre capability."}
	var initial_target := _simulated_target_state(target_index, start_time)
	if initial_target.is_empty():
		return {"valid": false, "reason": "Destination state unavailable."}
	var initial_target_components: PackedFloat64Array = initial_target.position_components
	if target_index == -1:
		var start_radius_squared := start_position_components[0] * start_position_components[0] + start_position_components[1] * start_position_components[1]
		var target_radius_squared := initial_target_components[0] * initial_target_components[0] + initial_target_components[1] * initial_target_components[1]
		var start_radius := sqrt(start_radius_squared)
		var target_radius := sqrt(target_radius_squared)
		if start_radius > PlanetarySystem.EARTH_RADIUS and start_radius < PlanetarySystem.EARTH_SOI_RADIUS * 0.1 and target_radius > start_radius * 10.0:
			var current_speed := start_velocity.length()
			var earth_mu := G * PlanetarySystem.EARTH_MASS
			var current_specific_energy := 0.5 * current_speed * current_speed - earth_mu / start_radius
			var required_specific_energy := -earth_mu / target_radius
			var required_speed_squared := maxf(0.0, current_speed * current_speed + 2.0 * (required_specific_energy - current_specific_energy))
			var minimum_departure_delta_v := maxf(0.0, sqrt(required_speed_squared) - current_speed)
			if maximum_delta_v < minimum_departure_delta_v - 500.0:
				return {
					"valid": false,
					"reason": "Transfer budget is below the minimum Earth-departure energy requirement.",
					"minimum_departure_delta_v": minimum_departure_delta_v,
					"search_candidates": 0
				}
	if target_index == -2:
		var local_relative_position := Vector2(start_position_components[0] - initial_target_components[0], start_position_components[1] - initial_target_components[1])
		var local_relative_velocity: Vector2 = start_velocity - Vector2(initial_target.velocity)
		var local_orbit := orbital_state(local_relative_position, local_relative_velocity, G * float(initial_target.mass))
		var local_target_radius := float(initial_target.radius) + maxf(minimum_safe_orbit_altitude("Earth", float(initial_target.radius)), target_orbit_altitude)
		var local_tolerance := orbit_radius_tolerance(local_target_radius)
		if bool(local_orbit.get("bound", false)) and float(local_orbit.get("periapsis", 0.0)) > float(initial_target.radius) + minimum_safe_orbit_altitude("Earth", float(initial_target.radius)) and absf(float(local_orbit.get("periapsis", 0.0)) - local_target_radius) <= local_tolerance and absf(float(local_orbit.get("apoapsis", INF)) - local_target_radius) <= local_tolerance:
			return {
				"valid": true,
				"departure_delta_v": 0.0,
				"departure_direction": Vector2.ZERO,
				"capture_delta_v": 0.0,
				"capture_direction": Vector2.ZERO,
				"total_delta_v": 0.0,
				"transfer_time": 0.0,
				"closest_approach": local_relative_position.length(),
				"arrival_speed": local_relative_velocity.length(),
				"target_position": initial_target_components.duplicate(),
				"trajectory": PackedVector2Array([Vector2(start_position_components[0], start_position_components[1])]),
				"target_soi": float(initial_target.get("soi", 0.0)),
				"simulated_steps": 0,
				"search_candidates": 1
			}
	var initial_dx: float = start_position_components[0] - initial_target_components[0]
	var initial_dy: float = start_position_components[1] - initial_target_components[1]
	var initial_distance := sqrt(initial_dx * initial_dx + initial_dy * initial_dy)
	var rough_speed := maxf(1500.0, minf(18000.0, start_velocity.length() + 5000.0))
	var nominal_time := clampf(maxf(initial_distance / rough_speed, 3.0 * 86400.0 if target_index == -1 else 0.0), 3600.0, 30.0 * 365.25 * 86400.0)
	var durations := [nominal_time * 0.75, nominal_time * 1.25, nominal_time * 2.5]
	if target_index >= 0 and target_index < PLANET_TARGETS.size():
		var heliocentric_states: Dictionary = PlanetarySystem.gravity_body_states(start_time)
		var earth_heliocentric: PackedFloat64Array = heliocentric_states.get("earth_heliocentric_position_components", PackedFloat64Array([0.0, 0.0]))
		var start_heliocentric_x := start_position_components[0] + earth_heliocentric[0]
		var start_heliocentric_y := start_position_components[1] + earth_heliocentric[1]
		var target_heliocentric_x := initial_target_components[0] + earth_heliocentric[0]
		var target_heliocentric_y := initial_target_components[1] + earth_heliocentric[1]
		var start_radius := sqrt(start_heliocentric_x * start_heliocentric_x + start_heliocentric_y * start_heliocentric_y)
		var target_radius := sqrt(target_heliocentric_x * target_heliocentric_x + target_heliocentric_y * target_heliocentric_y)
		var transfer_semimajor_axis := (start_radius + target_radius) * 0.5
		if transfer_semimajor_axis > 0.0 and SUN_MU > 0.0:
			var hohmann_time := PI * sqrt(pow(transfer_semimajor_axis, 3.0) / SUN_MU)
			if coarse_search:
				durations = [hohmann_time * 0.75, hohmann_time, hohmann_time * 1.3]
			else:
				durations = [hohmann_time * 0.65, hohmann_time * 0.85, hohmann_time, hohmann_time * 1.25, hohmann_time * 1.6]
	elif target_index == -1 and not coarse_search:
		durations = [nominal_time * 0.75, nominal_time * 1.25, nominal_time * 1.65, nominal_time * 2.5]
	var magnitudes := [0.0, maximum_delta_v * 0.25, maximum_delta_v * 0.5, maximum_delta_v * 0.75, maximum_delta_v] if coarse_search else [0.0, maximum_delta_v * 0.1, maximum_delta_v * 0.2, maximum_delta_v * 0.2133, maximum_delta_v * 0.25, maximum_delta_v * 0.3, maximum_delta_v * 0.35, maximum_delta_v * 0.4, maximum_delta_v * 0.5, maximum_delta_v * 0.65, maximum_delta_v * 0.8, maximum_delta_v]
	var direction_count := 12 if coarse_search else 24
	if not refinement_center.is_empty():
		var center_time := maxf(3600.0, float(refinement_center.get("transfer_time", nominal_time)))
		var center_delta_v := clampf(float(refinement_center.get("departure_delta_v", 0.0)), 0.0, maximum_delta_v)
		var delta_v_step := maxf(25.0, minf(maximum_delta_v * 0.1, maxf(250.0, center_delta_v * 0.1)))
		durations = [maxf(3600.0, center_time * 0.9), center_time, center_time * 1.1]
		magnitudes = [maxf(0.0, center_delta_v - delta_v_step), center_delta_v, minf(maximum_delta_v, center_delta_v + delta_v_step)]
		direction_count = 9
	var best_score := INF
	var best_plan: Dictionary = {}
	var rejected_collisions := 0
	var rejected_soi := 0
	var rejected_capture := 0
	var rejected_delta_v := 0
	var first_capture_failure := ""
	var fuel_weight := 1.0 - clampf(speed_priority, 0.0, 1.0)
	var time_weight := 1.0 - fuel_weight
	var maximum_flight_duration := 0.0
	for duration_candidate in durations:
		maximum_flight_duration = maxf(maximum_flight_duration, float(duration_candidate))
	for duration_value in durations:
		var flight_duration: float = float(duration_value)
		var minimum_steps := 360 if coarse_search else 720
		var maximum_steps := 1200 if coarse_search else 2400
		var integration_steps := clampi(int(ceil(flight_duration / 21600.0)), minimum_steps, maximum_steps)
		var step_size := flight_duration / float(integration_steps)
		var trajectory_stride := maxi(1, int(ceil(float(integration_steps) / 160.0)))
		var gravity_states: Array[Dictionary] = []
		var target_states: Array[Dictionary] = []
		for step_index in range(integration_steps + 1):
			var sample_time := start_time + float(step_index) * step_size
			var sample_states: Dictionary = PlanetarySystem.gravity_body_states(sample_time)
			gravity_states.append(sample_states)
			target_states.append(_simulated_target_state(target_index, sample_time, sample_states))
		for direction_index in range(direction_count):
			var angle := TAU * float(direction_index) / float(direction_count)
			if not refinement_center.is_empty():
				var center_direction: Vector2 = refinement_center.get("departure_direction", Vector2.RIGHT)
				angle = center_direction.angle() + deg_to_rad(float(direction_index - 4) * 5.0)
			var burn_direction := Vector2(cos(angle), sin(angle))
			for magnitude_value in magnitudes:
				var departure_delta_v: float = float(magnitude_value)
				var position := start_position_components.duplicate()
				var velocity := start_velocity + burn_direction * departure_delta_v
				var closest_distance := INF
				var closest_relative_position := Vector2.ZERO
				var closest_relative_velocity := Vector2.ZERO
				var closest_target_position := PackedFloat64Array()
				var closest_time := flight_duration
				var closest_trajectory_index := 0
				var candidate_trajectory := PackedVector2Array([Vector2(position[0], position[1])])
				var collided := false
				for step_index in range(integration_steps):
					var initial_acceleration := PlanetarySystem.gravity_acceleration_from_precise_states(position, gravity_states[step_index])
					var previous_velocity := velocity
					var half_velocity := velocity + initial_acceleration * (step_size * 0.5)
					var next_position := PackedFloat64Array([
						position[0] + half_velocity.x * step_size,
						position[1] + half_velocity.y * step_size
					])
					var final_acceleration := PlanetarySystem.gravity_acceleration_from_precise_states(next_position, gravity_states[step_index + 1])
					velocity = half_velocity + final_acceleration * (step_size * 0.5)
					var previous_position := position
					position = next_position
					if (step_index + 1) % trajectory_stride == 0 or step_index == integration_steps - 1:
						candidate_trajectory.append(Vector2(position[0], position[1]))
					if _segment_intersects_circle_precise(previous_position, position, PackedFloat64Array([0.0, 0.0]), EARTH_RADIUS):
						collided = true
						break
					var bodies: Array = gravity_states[step_index + 1].get("bodies", [])
					for body in bodies:
						var body_position: Vector2 = body.get("position", Vector2.ZERO)
						var body_components: PackedFloat64Array = body.get("position_components", PackedFloat64Array([body_position.x, body_position.y]))
						if _segment_intersects_circle_precise(previous_position, position, body_components, float(body.get("radius", 0.0))):
							collided = true
							break
					if collided:
						break
					var previous_target_state: Dictionary = target_states[step_index]
					var target_state: Dictionary = target_states[step_index + 1]
					var previous_target_position: PackedFloat64Array = previous_target_state.position_components
					var target_position: PackedFloat64Array = target_state.position_components
					var relative_start_x: float = previous_position[0] - previous_target_position[0]
					var relative_start_y: float = previous_position[1] - previous_target_position[1]
					var relative_end_x: float = position[0] - target_position[0]
					var relative_end_y: float = position[1] - target_position[1]
					var relative_start_velocity: Vector2 = previous_velocity - Vector2(previous_target_state.velocity)
					var relative_end_velocity: Vector2 = velocity - Vector2(target_state.velocity)
					var segment_closest_distance := INF
					var closest_fraction := 0.0
					var closest_relative_x := relative_start_x
					var closest_relative_y := relative_start_y
					var interpolated_relative_velocity := relative_start_velocity
					for refinement_sample in range(9):
						var fraction := float(refinement_sample) / 8.0
						var fraction_squared := fraction * fraction
						var fraction_cubed := fraction_squared * fraction
						var h00 := 2.0 * fraction_cubed - 3.0 * fraction_squared + 1.0
						var h10 := fraction_cubed - 2.0 * fraction_squared + fraction
						var h01 := -2.0 * fraction_cubed + 3.0 * fraction_squared
						var h11 := fraction_cubed - fraction_squared
						var sample_x := h00 * relative_start_x + h10 * step_size * relative_start_velocity.x + h01 * relative_end_x + h11 * step_size * relative_end_velocity.x
						var sample_y := h00 * relative_start_y + h10 * step_size * relative_start_velocity.y + h01 * relative_end_y + h11 * step_size * relative_end_velocity.y
						var sample_distance := sqrt(sample_x * sample_x + sample_y * sample_y)
						if sample_distance >= segment_closest_distance:
							continue
						segment_closest_distance = sample_distance
						closest_fraction = fraction
						closest_relative_x = sample_x
						closest_relative_y = sample_y
						var dh00 := 6.0 * fraction_squared - 6.0 * fraction
						var dh10 := 3.0 * fraction_squared - 4.0 * fraction + 1.0
						var dh01 := -6.0 * fraction_squared + 6.0 * fraction
						var dh11 := 3.0 * fraction_squared - 2.0 * fraction
						interpolated_relative_velocity = Vector2(
							(dh00 * relative_start_x + dh01 * relative_end_x) / step_size + dh10 * relative_start_velocity.x + dh11 * relative_end_velocity.x,
							(dh00 * relative_start_y + dh01 * relative_end_y) / step_size + dh10 * relative_start_velocity.y + dh11 * relative_end_velocity.y
						)
					var distance_squared := segment_closest_distance * segment_closest_distance
					if distance_squared < closest_distance * closest_distance:
						closest_distance = segment_closest_distance
						closest_relative_position = Vector2(closest_relative_x, closest_relative_y)
						closest_relative_velocity = interpolated_relative_velocity
						closest_target_position = PackedFloat64Array([
							lerpf(previous_target_position[0], target_position[0], closest_fraction),
							lerpf(previous_target_position[1], target_position[1], closest_fraction)
						])
						closest_time = (float(step_index) + closest_fraction) * step_size
						closest_trajectory_index = candidate_trajectory.size() - 1
				if collided:
					rejected_collisions += 1
					continue
				var target_soi := float(initial_target.soi)
				if closest_distance > target_soi:
					rejected_soi += 1
					continue
				var target_mu := G * float(initial_target.mass)
				var target_safe_altitude := minimum_safe_orbit_altitude(str(initial_target.get("name", "")), float(initial_target.radius))
				var capture: Dictionary = {"valid": true, "total_delta_v": 0.0, "burn_vector": Vector2.ZERO}
				if not allow_flyby:
					capture = arrival_capture_burn(closest_relative_position, closest_relative_velocity, target_mu, float(initial_target.radius), target_orbit_altitude, target_safe_altitude)
					if not bool(capture.get("valid", false)):
						rejected_capture += 1
						if first_capture_failure.is_empty():
							first_capture_failure = str(capture.get("reason", "Unspecified capture rejection"))
						continue
				var capture_delta_v := float(capture.get("delta_v", capture.get("total_delta_v", 0.0)))
				var capture_total_delta_v := float(capture.get("total_delta_v", capture_delta_v))
				var total_delta_v := departure_delta_v + capture_total_delta_v
				if total_delta_v > maximum_delta_v:
					rejected_delta_v += 1
					continue
				var fuel_cost := total_delta_v / maxf(1.0, maximum_delta_v)
				var time_cost := closest_time / maxf(1.0, maximum_flight_duration)
				var candidate_score := fuel_cost * fuel_weight + time_cost * time_weight
				if candidate_score >= best_score:
					continue
				best_score = candidate_score
				var arrival_trajectory := PackedVector2Array()
				for trajectory_index in range(closest_trajectory_index + 1):
					arrival_trajectory.append(candidate_trajectory[trajectory_index])
				var closest_world_position := closest_target_position
				if closest_world_position.size() >= 2:
					arrival_trajectory.append(Vector2(closest_world_position[0] + closest_relative_position.x, closest_world_position[1] + closest_relative_position.y))
				best_plan = {
					"valid": true,
					"departure_delta_v": departure_delta_v,
					"departure_direction": burn_direction,
					"capture_delta_v": capture_delta_v,
					"capture_direction": Vector2(capture.get("burn_vector", Vector2.ZERO)).normalized(),
					"capture_periapsis": float(capture.get("periapsis", 0.0)),
					"capture_apoapsis": float(capture.get("apoapsis", 0.0)),
					"flyby": allow_flyby,
					"arrival_relative_position": closest_relative_position,
					"arrival_relative_velocity": closest_relative_velocity,
					"total_delta_v": total_delta_v,
					"transfer_time": closest_time,
					"closest_approach": closest_distance,
					"arrival_speed": closest_relative_velocity.length(),
					"target_position": closest_target_position,
					"trajectory": arrival_trajectory,
					"target_soi": target_soi,
					"simulated_steps": integration_steps,
					"search_candidates": direction_count * magnitudes.size() * durations.size(),
					"search_score": candidate_score
				}
	if best_plan.is_empty():
		return {
			"valid": false,
			"reason": "No feasible candidate. Rejected: collision=%d, outside_soi=%d, unsafe_capture=%d, delta_v=%d. First capture rejection: %s" % [rejected_collisions, rejected_soi, rejected_capture, rejected_delta_v, first_capture_failure],
			"search_candidates": direction_count * magnitudes.size() * durations.size()
		}
	if not coarse_search and refinement_center.is_empty():
		var refined_plan := simulated_transfer_search_precise(start_position_components, start_velocity, start_time, target_index, maximum_delta_v, speed_priority, false, target_orbit_altitude, best_plan, allow_flyby)
		if bool(refined_plan.get("valid", false)) and float(refined_plan.get("search_score", INF)) < float(best_plan.get("search_score", INF)):
			refined_plan["search_candidates"] = int(best_plan.get("search_candidates", 0)) + int(refined_plan.get("search_candidates", 0))
			return refined_plan
	return best_plan




static func _gravity_assist_encounters(trajectory: PackedVector2Array, departure_time: float, transfer_time: float, target_index: int) -> Array[Dictionary]:
	var encounters: Array[Dictionary] = []
	if trajectory.size() < 4 or transfer_time <= 0.0:
		return encounters
	var step_time := transfer_time / float(trajectory.size() - 1)
	var target_name := target_body_name(target_index)
	var initial_states: Dictionary = PlanetarySystem.gravity_body_states(departure_time)
	var departure_body_name := ""
	for body_variant in initial_states.get("surface_bodies", []):
		var body: Dictionary = body_variant
		var body_position: Vector2 = body.get("position", Vector2.ZERO)
		var body_components: PackedFloat64Array = body.get("position_components", PackedFloat64Array([body_position.x, body_position.y]))
		var dx := trajectory[0].x - body_components[0]
		var dy := trajectory[0].y - body_components[1]
		if sqrt(dx * dx + dy * dy) <= float(body.get("soi", 0.0)):
			departure_body_name = str(body.get("name", ""))
			break
	var closest_by_body: Dictionary = {}
	for sample_index in range(1, trajectory.size() - 1):
		var sample_states: Dictionary = PlanetarySystem.gravity_body_states(departure_time + float(sample_index) * step_time)
		for body_variant in sample_states.get("surface_bodies", []):
			var body: Dictionary = body_variant
			var body_name := str(body.get("name", ""))
			if body_name.is_empty() or body_name == target_name or body_name == departure_body_name:
				continue
			var body_position: Vector2 = body.get("position", Vector2.ZERO)
			var body_components: PackedFloat64Array = body.get("position_components", PackedFloat64Array([body_position.x, body_position.y]))
			var dx := trajectory[sample_index].x - body_components[0]
			var dy := trajectory[sample_index].y - body_components[1]
			var distance := sqrt(dx * dx + dy * dy)
			var previous: Dictionary = closest_by_body.get(body_name, {})
			if previous.is_empty() or distance < float(previous.get("distance", INF)):
				closest_by_body[body_name] = {"distance": distance, "index": sample_index, "body": body.duplicate(true)}
	for body_name in closest_by_body:
		var encounter: Dictionary = closest_by_body[body_name]
		var closest_index := int(encounter.get("index", 0))
		var body: Dictionary = encounter.get("body", {})
		var body_radius := float(body.get("radius", 0.0))
		var altitude := float(encounter.get("distance", INF)) - body_radius
		var safe_altitude := minimum_safe_orbit_altitude(str(body_name), body_radius)
		var soi := float(body.get("soi", 0.0))
		if altitude <= safe_altitude or float(encounter.get("distance", INF)) >= soi * 0.95:
			continue
		var before_states: Dictionary = PlanetarySystem.gravity_body_states(departure_time + float(closest_index - 1) * step_time)
		var after_states: Dictionary = PlanetarySystem.gravity_body_states(departure_time + float(closest_index + 1) * step_time)
		var before_body: Dictionary = {}
		var after_body: Dictionary = {}
		for body_variant in before_states.get("surface_bodies", []):
			var candidate: Dictionary = body_variant
			if str(candidate.get("name", "")) == str(body_name):
				before_body = candidate
				break
		for body_variant in after_states.get("surface_bodies", []):
			var candidate: Dictionary = body_variant
			if str(candidate.get("name", "")) == str(body_name):
				after_body = candidate
				break
		if before_body.is_empty() or after_body.is_empty():
			continue
		var incoming_velocity := (trajectory[closest_index] - trajectory[closest_index - 1]) / step_time - Vector2(before_body.get("velocity", Vector2.ZERO))
		var outgoing_velocity := (trajectory[closest_index + 1] - trajectory[closest_index]) / step_time - Vector2(after_body.get("velocity", Vector2.ZERO))
		if incoming_velocity.length_squared() <= 0.0 or outgoing_velocity.length_squared() <= 0.0:
			continue
		var turn_angle := absf(rad_to_deg(incoming_velocity.angle_to(outgoing_velocity)))
		if turn_angle < 0.5:
			continue
		encounters.append({
			"body_name": str(body_name),
			"closest_altitude": altitude,
			"turn_angle_deg": turn_angle,
			"incoming_speed": incoming_velocity.length(),
			"outgoing_speed": outgoing_velocity.length(),
			"relative_speed_change": outgoing_velocity.length() - incoming_velocity.length(),
			"trajectory_index": closest_index
		})
	encounters.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.get("closest_altitude", INF)) < float(b.get("closest_altitude", INF))
	)
	return encounters


static func _recommended_departure_scan_days(start_position_components: PackedFloat64Array, start_time: float, target_index: int, requested_days: int) -> int:
	if target_index < 0 or target_index >= PLANET_TARGETS.size() or start_position_components.size() < 2:
		return requested_days
	var states: Dictionary = PlanetarySystem.gravity_body_states(start_time)
	var source_name := ""
	var nearest_distance := INF
	for body_variant in states.get("surface_bodies", []):
		var body: Dictionary = body_variant
		var body_position: Vector2 = body.get("position", Vector2.ZERO)
		var body_components: PackedFloat64Array = body.get("position_components", PackedFloat64Array([body_position.x, body_position.y]))
		var dx := start_position_components[0] - body_components[0]
		var dy := start_position_components[1] - body_components[1]
		var distance := sqrt(dx * dx + dy * dy)
		if distance <= float(body.get("soi", 0.0)) and distance < nearest_distance:
			nearest_distance = distance
			source_name = str(body.get("name", ""))
	var target_name := target_body_name(target_index)
	var source_period := 0.0
	var target_period := 0.0
	for planet_variant in PlanetarySystem.PLANETS:
		var planet: Dictionary = planet_variant
		var planet_name := str(planet.get("name", ""))
		var period := maxf(0.0, float(planet.get("orbital_period", 0.0)))
		if planet_name == source_name:
			source_period = period
		if planet_name == target_name:
			target_period = period
	if source_period <= 0.0 or target_period <= 0.0:
		return requested_days
	var frequency_difference := absf(1.0 / source_period - 1.0 / target_period)
	if frequency_difference <= 0.000001:
		return requested_days
	var synodic_days := 1.0 / frequency_difference
	return maxi(requested_days, mini(1200, int(ceil(synodic_days * 1.25))))

static func advanced_transfer_search_precise(start_position_components: PackedFloat64Array, start_velocity: Vector2, start_time: float, target_index: int, maximum_delta_v: float, speed_priority: float = 0.0, target_orbit_altitude: float = 100000.0, scan_days: int = 540, interval_days: int = 30, refinement_limit: int = 4) -> Dictionary:
	if start_position_components.size() < 2 or not _is_valid_target_index(target_index) or maximum_delta_v <= 0.0:
		return {"valid": false, "reason": "Invalid target, position or manoeuvre capability."}
	var candidates: Array[Dictionary] = []
	var effective_scan_days := _recommended_departure_scan_days(start_position_components, start_time, target_index, scan_days)
	var direct := simulated_transfer_search_precise(start_position_components, start_velocity, start_time, target_index, maximum_delta_v, speed_priority, true, target_orbit_altitude)
	if bool(direct.get("valid", false)):
		direct["departure_wait_days"] = 0.0
		direct["departure_time_seconds"] = start_time
		direct["planned_at_time"] = start_time
		direct["planned_position"] = Vector2(start_position_components[0], start_position_components[1])
		direct["planned_position_precise"] = start_position_components.duplicate()
		direct["planned_velocity"] = start_velocity
		direct["route_source"] = "DIRECT"
		candidates.append(direct)
	var window_search := scan_launch_windows(Vector2(start_position_components[0], start_position_components[1]), start_velocity, start_time, target_index, maximum_delta_v, speed_priority, effective_scan_days, interval_days, target_orbit_altitude, start_position_components)
	if bool(window_search.get("valid", false)):
		var window_candidates: Array = window_search.get("windows", [])
		for candidate_variant in window_candidates:
			if candidate_variant is Dictionary and bool(candidate_variant.get("valid", false)):
				var candidate: Dictionary = candidate_variant.duplicate(true)
				candidate["route_source"] = "DEPARTURE_WINDOW"
				candidates.append(candidate)
		var best_window: Dictionary = window_search.get("best", {})
		if not best_window.is_empty():
			var already_present := false
			for candidate in candidates:
				if absf(float(candidate.get("departure_wait_days", -1.0)) - float(best_window.get("departure_wait_days", -2.0))) < 0.01:
					already_present = true
					break
			if not already_present:
				var candidate := best_window.duplicate(true)
				candidate["route_source"] = "DEPARTURE_WINDOW_REFINED"
				candidates.append(candidate)
	if candidates.is_empty():
		var fallback_multi_flyby := multi_flyby_transfer_search_precise(start_position_components, start_velocity, start_time, target_index, maximum_delta_v, speed_priority, target_orbit_altitude, 3, 2, 0.0)
		if bool(fallback_multi_flyby.get("valid", false)):
			return fallback_multi_flyby
		return {"valid": false, "reason": "No feasible direct, departure-window or bounded gravity-assist route was found.", "dates_checked": int(window_search.get("dates_checked", 0)), "multi_flyby": fallback_multi_flyby}
	var fuel_weight := 1.0 - clampf(speed_priority, 0.0, 1.0)
	var time_weight := 1.0 - fuel_weight
	for candidate in candidates:
		var wait_seconds := maxf(0.0, float(candidate.get("departure_wait_days", 0.0))) * 86400.0
		candidate["hierarchical_score"] = float(candidate.get("total_delta_v", INF)) / maxf(1.0, maximum_delta_v) * fuel_weight + (wait_seconds + float(candidate.get("transfer_time", 0.0))) / (30.0 * 365.25 * 86400.0) * time_weight
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.get("hierarchical_score", INF)) < float(b.get("hierarchical_score", INF))
	)
	var best_plan: Dictionary = {}
	var best_score := INF
	var refined_count := 0
	for candidate_index in range(mini(maxi(1, refinement_limit), candidates.size())):
		var seed: Dictionary = candidates[candidate_index]
		var departure_position: PackedFloat64Array = seed.get("planned_position_precise", start_position_components)
		var departure_velocity: Vector2 = seed.get("planned_velocity", start_velocity)
		var departure_time := float(seed.get("departure_time_seconds", start_time))
		if departure_position.size() < 2:
			continue
		var refined := simulated_transfer_search_precise(departure_position, departure_velocity, departure_time, target_index, maximum_delta_v, speed_priority, false, target_orbit_altitude, seed)
		refined_count += 1
		if not bool(refined.get("valid", false)):
			continue
		refined["departure_wait_days"] = maxf(0.0, (departure_time - start_time) / 86400.0)
		refined["departure_time_seconds"] = departure_time
		refined["planned_at_time"] = departure_time
		refined["planned_position"] = Vector2(departure_position[0], departure_position[1])
		refined["planned_position_precise"] = departure_position.duplicate()
		refined["planned_velocity"] = departure_velocity
		refined["route_source"] = str(seed.get("route_source", "DIRECT"))
		var wait_seconds := float(refined["departure_wait_days"]) * 86400.0
		var score := float(refined.get("total_delta_v", INF)) / maxf(1.0, maximum_delta_v) * fuel_weight + (wait_seconds + float(refined.get("transfer_time", 0.0))) / (30.0 * 365.25 * 86400.0) * time_weight
		refined["hierarchical_score"] = score
		if score < best_score:
			best_score = score
			best_plan = refined
	if best_plan.is_empty():
		return {"valid": false, "reason": "Coarse route candidates were found, but none survived trajectory refinement.", "coarse_candidates": candidates.size(), "refined_candidates": refined_count, "dates_checked": int(window_search.get("dates_checked", 0))}
	best_plan["search_mode"] = "HIERARCHICAL_N_BODY"
	best_plan["coarse_candidates"] = candidates.size()
	best_plan["refined_candidates"] = refined_count
	best_plan["dates_checked"] = int(window_search.get("dates_checked", 0))
	best_plan["departure_scan_days"] = effective_scan_days
	best_plan["gravity_model"] = "FULL_N_BODY"
	best_plan["gravity_assists"] = _gravity_assist_encounters(best_plan.get("trajectory", PackedVector2Array()), float(best_plan.get("departure_time_seconds", start_time)), float(best_plan.get("transfer_time", 0.0)), target_index)
	best_plan["route_type"] = "GRAVITY_ASSIST" if not best_plan.gravity_assists.is_empty() else "DIRECT"
	if target_index >= 0 and (float(best_plan.get("total_delta_v", 0.0)) >= maximum_delta_v * 0.7 or float(best_plan.get("transfer_time", 0.0)) >= 540.0 * 86400.0 or float(best_plan.get("departure_wait_days", 0.0)) >= 180.0):
		var multi_flyby_position: PackedFloat64Array = best_plan.get("planned_position_precise", start_position_components)
		var multi_flyby_velocity: Vector2 = best_plan.get("planned_velocity", start_velocity)
		var multi_flyby_departure_time := float(best_plan.get("departure_time_seconds", start_time))
		var multi_flyby_wait_days := maxf(0.0, float(best_plan.get("departure_wait_days", 0.0)))
		var multi_flyby := multi_flyby_transfer_search_precise(multi_flyby_position, multi_flyby_velocity, multi_flyby_departure_time, target_index, maximum_delta_v, speed_priority, target_orbit_altitude, 3, 2, multi_flyby_wait_days)
		if bool(multi_flyby.get("valid", false)) and float(multi_flyby.get("hierarchical_score", INF)) < best_score:
			return multi_flyby
	return best_plan

static func multi_flyby_transfer_search_precise(start_position_components: PackedFloat64Array, start_velocity: Vector2, start_time: float, target_index: int, maximum_delta_v: float, speed_priority: float = 0.0, target_orbit_altitude: float = 100000.0, maximum_assists: int = 3, beam_width: int = 2, departure_wait_days: float = 0.0) -> Dictionary:
	if target_index < 0 or target_index >= PLANET_TARGETS.size() or start_position_components.size() < 2 or maximum_delta_v <= 0.0:
		return {"valid": false, "reason": "Multi-flyby search requires a planetary destination and a valid departure state."}
	var initial_states := PlanetarySystem.gravity_body_states(start_time)
	var source_body_name := ""
	var source_distance := INF
	for body_variant in initial_states.get("surface_bodies", []):
		var body: Dictionary = body_variant
		var body_components: PackedFloat64Array = body.get("position_components", PackedFloat64Array())
		if body_components.size() < 2:
			continue
		var dx := start_position_components[0] - body_components[0]
		var dy := start_position_components[1] - body_components[1]
		var distance := sqrt(dx * dx + dy * dy)
		if distance <= float(body.get("soi", 0.0)) and distance < source_distance:
			source_distance = distance
			source_body_name = str(body.get("name", ""))
	var candidate_assists: Array[int] = []
	for assist_index in range(PLANET_TARGETS.size()):
		var assist_name := target_body_name(assist_index)
		if assist_index == target_index or assist_name == source_body_name:
			continue
		candidate_assists.append(assist_index)
	candidate_assists.sort_custom(func(a: int, b: int) -> bool:
		var target_radius := maxf(1.0, float(PLANET_TARGETS[target_index].get("radius", 1.0)))
		var a_distance := absf(log(maxf(1.0, float(PLANET_TARGETS[a].get("radius", 1.0))) / target_radius))
		var b_distance := absf(log(maxf(1.0, float(PLANET_TARGETS[b].get("radius", 1.0))) / target_radius))
		return a_distance < b_distance
	)
	if candidate_assists.size() > 4:
		candidate_assists.resize(4)
	var beam: Array[Dictionary] = [{
		"position": start_position_components.duplicate(),
		"velocity": start_velocity,
		"time": start_time,
		"departure_time": start_time,
		"departure_wait_days": departure_wait_days,
		"departure_position": Vector2(start_position_components[0], start_position_components[1]),
		"departure_position_precise": start_position_components.duplicate(),
		"departure_velocity": start_velocity,
		"departure_delta_v": 0.0,
		"assist_indices": [],
		"legs": [],
		"assists": [],
		"trajectory": PackedVector2Array()
	}]
	var best_plan: Dictionary = {}
	var best_score := INF
	var evaluated_candidates := 0
	var fuel_weight := 1.0 - clampf(speed_priority, 0.0, 1.0)
	var time_weight := 1.0 - fuel_weight
	for depth in range(clampi(maximum_assists, 1, 3)):
		var expanded: Array[Dictionary] = []
		for node in beam:
			var node_position: PackedFloat64Array = node.get("position", PackedFloat64Array())
			var node_velocity: Vector2 = node.get("velocity", Vector2.ZERO)
			var node_time := float(node.get("time", start_time))
			var node_delta_v := float(node.get("departure_delta_v", 0.0))
			var visited: Array = node.get("assist_indices", [])
			for assist_index in candidate_assists:
				if visited.has(assist_index):
					continue
				var available_delta_v := maximum_delta_v - node_delta_v
				if available_delta_v <= 1.0:
					continue
				var flyby := simulated_transfer_search_precise(node_position, node_velocity, node_time, assist_index, available_delta_v, speed_priority, true, 100000.0, {}, true)
				evaluated_candidates += 1
				if not bool(flyby.get("valid", false)):
					continue
				var encounter_time := node_time + float(flyby.get("transfer_time", 0.0))
				var assist_state := _simulated_target_state(assist_index, encounter_time)
				var assist_components: PackedFloat64Array = assist_state.get("position_components", PackedFloat64Array())
				var relative_position: Vector2 = flyby.get("arrival_relative_position", Vector2.ZERO)
				var relative_velocity: Vector2 = flyby.get("arrival_relative_velocity", Vector2.ZERO)
				if assist_components.size() < 2 or relative_position.length() <= 0.0:
					continue
				var closest_altitude := relative_position.length() - float(assist_state.get("radius", 0.0))
				var safe_altitude := minimum_safe_orbit_altitude(str(assist_state.get("name", "")), float(assist_state.get("radius", 0.0)))
				if closest_altitude < safe_altitude:
					continue
				var encounter_position := PackedFloat64Array([assist_components[0] + relative_position.x, assist_components[1] + relative_position.y])
				var encounter_velocity: Vector2 = Vector2(assist_state.get("velocity", Vector2.ZERO)) + relative_velocity
				var leg: Dictionary = {
					"kind": "ASSIST",
					"target_index": assist_index,
					"target_name": str(assist_state.get("name", "")),
					"departure_delta_v": float(flyby.get("departure_delta_v", 0.0)),
					"departure_direction": Vector2(flyby.get("departure_direction", Vector2.ZERO)),
					"transfer_time": float(flyby.get("transfer_time", 0.0)),
					"encounter_time_seconds": encounter_time,
					"arrival_relative_position": relative_position,
					"arrival_relative_velocity": relative_velocity,
					"closest_approach": relative_position.length(),
					"trajectory": flyby.get("trajectory", PackedVector2Array())
				}
				var next_legs: Array = node.get("legs", []).duplicate(true)
				next_legs.append(leg)
				var next_assists: Array = node.get("assists", []).duplicate(true)
				next_assists.append({
					"body_name": str(assist_state.get("name", "")),
					"closest_altitude": closest_altitude,
					"relative_speed_at_encounter": relative_velocity.length(),
					"encounter_time_seconds": encounter_time
				})
				var next_trajectory: PackedVector2Array = node.get("trajectory", PackedVector2Array()).duplicate()
				for point in flyby.get("trajectory", PackedVector2Array()):
					next_trajectory.append(point)
				var next_delta_v := node_delta_v + float(flyby.get("departure_delta_v", 0.0))
				var next_node: Dictionary = {
					"position": encounter_position,
					"velocity": encounter_velocity,
					"time": encounter_time,
					"departure_time": float(node.get("departure_time", start_time)),
					"departure_wait_days": float(node.get("departure_wait_days", 0.0)),
					"departure_position": Vector2(node.get("departure_position", Vector2(start_position_components[0], start_position_components[1]))),
					"departure_position_precise": node.get("departure_position_precise", start_position_components).duplicate(),
					"departure_velocity": Vector2(node.get("departure_velocity", start_velocity)),
					"departure_delta_v": next_delta_v,
					"assist_indices": visited.duplicate() + [assist_index],
					"legs": next_legs,
					"assists": next_assists,
					"trajectory": next_trajectory
				}
				expanded.append(next_node)
				var final_budget := maximum_delta_v - next_delta_v
				if final_budget <= 1.0:
					continue
				var final_leg := simulated_transfer_search_precise(encounter_position, encounter_velocity, encounter_time, target_index, final_budget, speed_priority, true, target_orbit_altitude)
				evaluated_candidates += 1
				if not bool(final_leg.get("valid", false)):
					continue
				var total_delta_v := next_delta_v + float(final_leg.get("total_delta_v", INF))
				if total_delta_v > maximum_delta_v:
					continue
				var final_encounter_time := encounter_time + float(final_leg.get("transfer_time", 0.0))
				var final_route_leg: Dictionary = {
					"kind": "FINAL",
					"target_index": target_index,
					"target_name": target_body_name(target_index),
					"departure_delta_v": float(final_leg.get("departure_delta_v", 0.0)),
					"departure_direction": Vector2(final_leg.get("departure_direction", Vector2.ZERO)),
					"transfer_time": float(final_leg.get("transfer_time", 0.0)),
					"encounter_time_seconds": final_encounter_time,
					"capture_delta_v": float(final_leg.get("capture_delta_v", 0.0)),
					"capture_direction": Vector2(final_leg.get("capture_direction", Vector2.ZERO)),
					"arrival_relative_position": Vector2(final_leg.get("arrival_relative_position", Vector2.ZERO)),
					"arrival_relative_velocity": Vector2(final_leg.get("arrival_relative_velocity", Vector2.ZERO))
				}
				var route_legs: Array = next_legs.duplicate(true)
				route_legs.append(final_route_leg)
				var total_time := final_encounter_time - float(node.get("departure_time", start_time))
				var wait_seconds := maxf(0.0, float(node.get("departure_wait_days", 0.0))) * 86400.0
				var score := total_delta_v / maxf(1.0, maximum_delta_v) * fuel_weight + (wait_seconds + total_time) / (30.0 * 365.25 * 86400.0) * time_weight
				if score < best_score:
					best_score = score
					var combined_trajectory: PackedVector2Array = next_trajectory.duplicate()
					for point in final_leg.get("trajectory", PackedVector2Array()):
						combined_trajectory.append(point)
					best_plan = {
						"valid": true,
						"departure_delta_v": float(route_legs[0].get("departure_delta_v", 0.0)),
						"departure_direction": Vector2(route_legs[0].get("departure_direction", Vector2.ZERO)),
						"capture_delta_v": float(final_leg.get("capture_delta_v", 0.0)),
						"capture_direction": Vector2(final_leg.get("capture_direction", Vector2.ZERO)),
						"capture_periapsis": float(final_leg.get("capture_periapsis", 0.0)),
						"capture_apoapsis": float(final_leg.get("capture_apoapsis", 0.0)),
						"arrival_relative_position": Vector2(final_leg.get("arrival_relative_position", Vector2.ZERO)),
						"arrival_relative_velocity": Vector2(final_leg.get("arrival_relative_velocity", Vector2.ZERO)),
						"total_delta_v": total_delta_v,
						"transfer_time": total_time,
						"trajectory": combined_trajectory,
						"route_legs": route_legs,
					"gravity_assists": next_assists,
					"route_type": "MULTI_FLYBY",
					"search_mode": "BOUNDED_GRAVITY_ASSIST",
					"hierarchical_score": score,
					"planned_position": Vector2(node.get("departure_position", Vector2(start_position_components[0], start_position_components[1]))),
					"planned_position_precise": node.get("departure_position_precise", start_position_components).duplicate(),
					"planned_velocity": Vector2(node.get("departure_velocity", start_velocity)),
					"departure_time_seconds": float(node.get("departure_time", start_time)),
					"departure_wait_days": float(node.get("departure_wait_days", 0.0)),
					"search_candidates": evaluated_candidates
					}
		if depth + 1 < clampi(maximum_assists, 1, 3):
			expanded.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				return float(a.get("departure_delta_v", INF)) < float(b.get("departure_delta_v", INF))
			)
			if expanded.size() > maxi(1, beam_width):
				expanded.resize(maxi(1, beam_width))
			beam = expanded
			if beam.is_empty():
				break
	if best_plan.is_empty():
		return {"valid": false, "reason": "No bounded one-, two- or three-assist route survived encounter and final-capture checks.", "search_candidates": evaluated_candidates}
	best_plan["coarse_candidates"] = evaluated_candidates
	best_plan["refined_candidates"] = 0
	best_plan["gravity_model"] = "FULL_N_BODY"
	return best_plan


static func _propagate_wait_state(start_position_components: PackedFloat64Array, start_velocity: Vector2, start_time: float, wait_seconds: float) -> Dictionary:
	if start_position_components.size() < 2 or wait_seconds < 0.0:
		return {"valid": false, "reason": "Invalid departure state or wait duration."}
	var position := start_position_components.duplicate()
	var velocity := start_velocity
	var elapsed := 0.0
	var initial_states: Dictionary = PlanetarySystem.gravity_body_states(start_time)
	var maximum_step := 1800.0
	var nearest_distance := INF
	for body_variant in initial_states.get("surface_bodies", []):
		var body: Dictionary = body_variant
		var body_position: Vector2 = body.get("position", Vector2.ZERO)
		var body_components: PackedFloat64Array = body.get("position_components", PackedFloat64Array([body_position.x, body_position.y]))
		var dx: float = position[0] - body_components[0]
		var dy: float = position[1] - body_components[1]
		var distance := sqrt(dx * dx + dy * dy)
		if distance > float(body.get("soi", 0.0)) or distance >= nearest_distance:
			continue
		nearest_distance = distance
		var relative_position := Vector2(dx, dy)
		var relative_velocity := velocity - Vector2(body.get("velocity", Vector2.ZERO))
		var orbit := orbital_state(relative_position, relative_velocity, G * float(body.get("mass", 0.0)))
		if bool(orbit.get("bound", false)) and float(orbit.get("semi_major_axis", 0.0)) > 0.0:
			var period := TAU * sqrt(pow(float(orbit.semi_major_axis), 3.0) / (G * float(body.get("mass", 0.0))))
			maximum_step = clampf(period / 48.0, 5.0, 1800.0)
	while elapsed < wait_seconds:
		var step_size := minf(maximum_step, wait_seconds - elapsed)
		var step_initial_states: Dictionary = PlanetarySystem.gravity_body_states(start_time + elapsed)
		var final_states: Dictionary = PlanetarySystem.gravity_body_states(start_time + elapsed + step_size)
		var initial_acceleration: Vector2 = PlanetarySystem.gravity_acceleration_from_precise_states(position, step_initial_states)
		var half_velocity := velocity + initial_acceleration * (step_size * 0.5)
		var next_position := PackedFloat64Array([
			position[0] + half_velocity.x * step_size,
			position[1] + half_velocity.y * step_size
		])
		var final_acceleration: Vector2 = PlanetarySystem.gravity_acceleration_from_precise_states(next_position, final_states)
		velocity = half_velocity + final_acceleration * (step_size * 0.5)
		for body_variant in final_states.get("surface_bodies", []):
			var body: Dictionary = body_variant
			var body_position: Vector2 = body.get("position", Vector2.ZERO)
			var body_components: PackedFloat64Array = body.get("position_components", PackedFloat64Array([body_position.x, body_position.y]))
			if _segment_intersects_circle_precise(position, next_position, body_components, float(body.get("radius", 0.0))):
				return {"valid": false, "reason": "The waiting orbit intersects %s." % str(body.get("name", "a celestial body"))}
		position = next_position
		elapsed += step_size
	return {"valid": true, "position_components": position, "velocity": velocity}


static func _has_safe_parking_orbit_at(position_components: PackedFloat64Array, velocity: Vector2, time_seconds: float, body_name: String) -> bool:
	if position_components.size() < 2 or body_name.is_empty():
		return false
	var states: Dictionary = PlanetarySystem.gravity_body_states(time_seconds)
	for body_variant in states.get("surface_bodies", []):
		var body: Dictionary = body_variant
		if str(body.get("name", "")) != body_name:
			continue
		var body_position: Vector2 = body.get("position", Vector2.ZERO)
		var body_components: PackedFloat64Array = body.get("position_components", PackedFloat64Array([body_position.x, body_position.y]))
		var relative_position := Vector2(position_components[0] - body_components[0], position_components[1] - body_components[1])
		if relative_position.length() > float(body.get("soi", 0.0)):
			return false
		var relative_velocity := velocity - Vector2(body.get("velocity", Vector2.ZERO))
		var radius := float(body.get("radius", 0.0))
		var orbit := orbital_state(relative_position, relative_velocity, G * float(body.get("mass", 0.0)))
		var minimum_altitude := minimum_safe_orbit_altitude(body_name, radius)
		var maximum_altitude := maximum_stable_orbit_altitude(radius, float(body.get("soi", 0.0)))
		return bool(orbit.get("bound", false)) and float(orbit.get("periapsis", 0.0)) > radius + minimum_altitude and float(orbit.get("apoapsis", INF)) < radius + maximum_altitude
	return false


static func scan_launch_windows(start_position: Vector2, start_velocity: Vector2, start_time: float, target_index: int, maximum_delta_v: float, speed_priority: float = 0.0, scan_days: int = 540, interval_days: int = 30, target_orbit_altitude: float = 100000.0, start_position_components: PackedFloat64Array = PackedFloat64Array()) -> Dictionary:
	if not _is_valid_target_index(target_index) or maximum_delta_v <= 0.0 or scan_days <= 0 or interval_days <= 0:
		return {"valid": false, "reason": "Select a valid destination and provide a positive manoeuvre budget and scan interval."}
	var initial_position := start_position_components if start_position_components.size() >= 2 else PackedFloat64Array([start_position.x, start_position.y])
	var initial_states: Dictionary = PlanetarySystem.gravity_body_states(start_time)
	var nearest_body: Dictionary = {}
	var nearest_distance := INF
	for body_variant in initial_states.get("surface_bodies", []):
		var body: Dictionary = body_variant
		var body_position: Vector2 = body.get("position", Vector2.ZERO)
		var body_components: PackedFloat64Array = body.get("position_components", PackedFloat64Array([body_position.x, body_position.y]))
		var dx: float = initial_position[0] - body_components[0]
		var dy: float = initial_position[1] - body_components[1]
		var distance := sqrt(dx * dx + dy * dy)
		if distance <= float(body.get("soi", 0.0)) and distance < nearest_distance:
			nearest_body = body
			nearest_distance = distance
	if not nearest_body.is_empty():
		if str(nearest_body.get("name", "")) == target_body_name(target_index):
			return {"valid": false, "reason": "The selected destination is the current local body; use local orbit planning instead of a departure window."}
		var body_position: Vector2 = nearest_body.get("position", Vector2.ZERO)
		var body_velocity: Vector2 = nearest_body.get("velocity", Vector2.ZERO)
		var body_components: PackedFloat64Array = nearest_body.get("position_components", PackedFloat64Array([body_position.x, body_position.y]))
		var relative_position := Vector2(initial_position[0] - body_components[0], initial_position[1] - body_components[1])
		var relative_velocity := start_velocity - body_velocity
		var body_radius := float(nearest_body.get("radius", 0.0))
		var safe_altitude := minimum_safe_orbit_altitude(str(nearest_body.get("name", "")), body_radius)
		var orbit := orbital_state(relative_position, relative_velocity, G * float(nearest_body.get("mass", 0.0)))
		var maximum_altitude := maximum_stable_orbit_altitude(body_radius, float(nearest_body.get("soi", 0.0)))
		if not bool(orbit.get("bound", false)) or float(orbit.get("periapsis", 0.0)) <= body_radius + safe_altitude or float(orbit.get("apoapsis", INF)) >= body_radius + maximum_altitude:
			return {"valid": false, "reason": "A safe, stable parking orbit around the current body is required before scanning departure windows."}
	var parking_body_name := str(nearest_body.get("name", ""))
	var best_window: Dictionary = {}
	var best_score := INF
	var dates_checked := 0
	var coarse_windows: Array[Dictionary] = []
	var samples := maxi(2, int(ceil(float(scan_days) / float(interval_days))) + 1)
	var propagated_position := initial_position.duplicate()
	var propagated_velocity := start_velocity
	var propagated_days := 0.0
	for sample_index in range(samples):
		var wait_days := float(mini(scan_days, sample_index * interval_days))
		var wait_seconds := wait_days * 86400.0
		var future_state := _propagate_wait_state(propagated_position, propagated_velocity, start_time + propagated_days * 86400.0, (wait_days - propagated_days) * 86400.0)
		dates_checked += 1
		if not bool(future_state.get("valid", false)):
			continue
		if not parking_body_name.is_empty() and not _has_safe_parking_orbit_at(future_state.position_components, future_state.velocity, start_time + wait_seconds, parking_body_name):
			continue
		propagated_position = future_state.position_components
		propagated_velocity = future_state.velocity
		propagated_days = wait_days
		var future_components: PackedFloat64Array = future_state.position_components
		var future_position := Vector2(future_components[0], future_components[1])
		var plan := simulated_transfer_search_precise(future_components, future_state.velocity, start_time + wait_seconds, target_index, maximum_delta_v, speed_priority, true, target_orbit_altitude)
		if not bool(plan.get("valid", false)):
			continue
		plan["departure_wait_days"] = wait_days
		plan["departure_time_seconds"] = start_time + wait_days * 86400.0
		plan["planned_at_time"] = start_time + wait_days * 86400.0
		plan["planned_position"] = future_position
		plan["planned_position_precise"] = future_components
		plan["planned_velocity"] = future_state.velocity
		coarse_windows.append(plan)
		var score := float(plan.get("total_delta_v", INF)) / maxf(1.0, maximum_delta_v) * (1.0 - clampf(speed_priority, 0.0, 1.0)) + float(plan.get("transfer_time", 0.0)) / (30.0 * 365.25 * 86400.0) * clampf(speed_priority, 0.0, 1.0)
		if score < best_score:
			best_score = score
			best_window = plan
	if best_window.is_empty():
		return {"valid": false, "reason": "No propagated departure date produced a feasible transfer within the available delta-v.", "dates_checked": dates_checked}
	var coarse_best_day := float(best_window.departure_wait_days)
	var refinement_seed: Dictionary = best_window.duplicate(true)
	var refinement_spacing := maxf(1.0, float(interval_days) / 4.0)
	for refinement_index in range(-2, 3):
		var wait_days := clampf(coarse_best_day + float(refinement_index) * refinement_spacing, 0.0, float(scan_days))
		if absf(wait_days - coarse_best_day) < 0.01:
			continue
		if wait_days < coarse_best_day:
			continue
		var wait_seconds := (wait_days - coarse_best_day) * 86400.0
		var best_position: PackedFloat64Array = refinement_seed.planned_position_precise
		var best_velocity: Vector2 = refinement_seed.planned_velocity
		var future_state := _propagate_wait_state(best_position, best_velocity, float(refinement_seed.departure_time_seconds), wait_seconds)
		dates_checked += 1
		if not bool(future_state.get("valid", false)):
			continue
		if not parking_body_name.is_empty() and not _has_safe_parking_orbit_at(future_state.position_components, future_state.velocity, float(refinement_seed.departure_time_seconds) + wait_seconds, parking_body_name):
			continue
		var future_components: PackedFloat64Array = future_state.position_components
		var future_position := Vector2(future_components[0], future_components[1])
		var plan := simulated_transfer_search_precise(future_components, future_state.velocity, float(refinement_seed.departure_time_seconds) + wait_seconds, target_index, maximum_delta_v, speed_priority, true, target_orbit_altitude)
		if not bool(plan.get("valid", false)):
			continue
		plan["departure_wait_days"] = wait_days
		plan["departure_time_seconds"] = start_time + wait_days * 86400.0
		plan["planned_at_time"] = start_time + wait_days * 86400.0
		plan["planned_position"] = future_position
		plan["planned_position_precise"] = future_components
		plan["planned_velocity"] = future_state.velocity
		var score := float(plan.get("total_delta_v", INF)) / maxf(1.0, maximum_delta_v) * (1.0 - clampf(speed_priority, 0.0, 1.0)) + float(plan.get("transfer_time", 0.0)) / (30.0 * 365.25 * 86400.0) * clampf(speed_priority, 0.0, 1.0)
		if score < best_score:
			best_score = score
			best_window = plan
	var final_wait_days := float(best_window.departure_wait_days)
	var final_wait_seconds := final_wait_days * 86400.0
	var final_components: PackedFloat64Array = best_window.planned_position_precise
	var final_velocity: Vector2 = best_window.planned_velocity
	var final_position := Vector2(final_components[0], final_components[1])
	var final_plan := simulated_transfer_search_precise(final_components, final_velocity, start_time + final_wait_seconds, target_index, maximum_delta_v, speed_priority, false, target_orbit_altitude)
	if bool(final_plan.get("valid", false)):
			final_plan["departure_wait_days"] = final_wait_days
			final_plan["departure_time_seconds"] = start_time + final_wait_seconds
			final_plan["planned_at_time"] = start_time + final_wait_seconds
			final_plan["planned_position"] = final_position
			final_plan["planned_position_precise"] = final_components
			final_plan["planned_velocity"] = final_velocity
			best_window = final_plan
	return {"valid": true, "best": best_window, "windows": coarse_windows, "dates_checked": dates_checked, "refined": true}


static func target_orbit_report(position: Vector2, velocity: Vector2, altitude: float) -> Dictionary:
	var target_radius := EARTH_RADIUS + maxf(0.0, altitude)
	var state := orbital_state(position, velocity)
	var circular_burn := circularisation_burn(position, velocity)
	var transfer := hohmann_transfer(maxf(EARTH_RADIUS + 100000.0, position.length()), target_radius)
	return {
		"state": state,
		"target_radius": target_radius,
		"target_speed": circular_orbit_speed(target_radius),
		"circularisation": circular_burn,
		"transfer": transfer
	}
