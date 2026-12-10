extends RefCounted
class_name ScenarioLab

const FlightComputer = preload("res://scripts/flight_computer.gd")
const PlanetarySystem = preload("res://scripts/planetary_system.gd")

static func body_names() -> Array[String]:
	var result: Array[String] = ["Earth", "Moon"]
	for planet in PlanetarySystem.PLANETS:
		var planet_name := str(planet.get("name", ""))
		if not planet_name.is_empty() and not result.has(planet_name):
			result.append(planet_name)
		for satellite_variant in planet.get("satellites", []):
			var satellite: Dictionary = satellite_variant
			var satellite_name := "%s %s" % [planet_name, str(satellite.get("name", ""))]
			if not satellite_name.is_empty() and not result.has(satellite_name):
				result.append(satellite_name)
	return result

static func body_state(body_name: String, time_seconds: float = 0.0) -> Dictionary:
	for body_variant in PlanetarySystem.gravity_body_states(time_seconds).get("surface_bodies", []):
		var body: Dictionary = body_variant
		if str(body.get("name", "")) == body_name:
			return body.duplicate(true)
	return {}

static func create_state(body: Dictionary, altitude_m: float, radial_speed_m_s: float, tangential_speed_m_s: float) -> Dictionary:
	if body.is_empty():
		return {"valid": false, "reason": "Select a modeled celestial body."}
	var body_radius := float(body.get("radius", 0.0))
	var body_mass := float(body.get("mass", 0.0))
	if not is_finite(body_radius) or not is_finite(body_mass) or body_radius <= 0.0 or body_mass <= 0.0 or altitude_m < 0.0:
		return {"valid": false, "reason": "Starting altitude and body properties must be valid."}
	if not is_finite(altitude_m) or not is_finite(radial_speed_m_s) or not is_finite(tangential_speed_m_s):
		return {"valid": false, "reason": "Starting altitude and velocities must be finite."}
	var relative_position := Vector2(body_radius + altitude_m, 0.0)
	var relative_velocity := Vector2(radial_speed_m_s, tangential_speed_m_s)
	var orbit := FlightComputer.orbital_state(relative_position, relative_velocity, FlightComputer.G * body_mass)
	return {
		"valid": true,
		"body_name": str(body.get("name", "")),
		"altitude_m": altitude_m,
		"relative_position": relative_position,
		"relative_velocity": relative_velocity,
		"orbit": orbit
	}

static func preset_names() -> Array[String]:
	return ["Custom", "Circular orbit", "Elliptical orbit", "Escape velocity", "Radial escape", "Retrograde orbit", "Rendezvous orbit"]

static func create_preset_state(body: Dictionary, altitude_m: float, preset: String) -> Dictionary:
	if body.is_empty():
		return {"valid": false, "reason": "Select a modeled celestial body."}
	if preset == "Custom":
		return {"valid": false, "reason": "Custom starting states retain the entered velocity components."}
	var body_radius := float(body.get("radius", 0.0))
	var body_mass := float(body.get("mass", 0.0))
	var radius := body_radius + altitude_m
	if not is_finite(radius) or radius <= 0.0 or not is_finite(body_mass) or body_mass <= 0.0:
		return {"valid": false, "reason": "Starting altitude and body properties must be valid."}
	var mu := FlightComputer.G * body_mass
	var circular_speed := FlightComputer.circular_orbit_speed(radius, mu)
	var radial_speed := 0.0
	var tangential_speed := circular_speed
	match preset:
		"Elliptical orbit":
			var apoapsis_radius := radius + maxf(1000000.0, altitude_m)
			var semi_major_axis := (radius + apoapsis_radius) * 0.5
			tangential_speed = sqrt(mu * (2.0 / radius - 1.0 / semi_major_axis))
		"Escape velocity":
			tangential_speed = sqrt(2.0 * mu / radius) * 1.0000001
		"Radial escape":
			radial_speed = sqrt(2.0 * mu / radius) * 1.0000001
			tangential_speed = 0.0
		"Retrograde orbit":
			tangential_speed = -circular_speed
		"Circular orbit", "Rendezvous orbit":
			pass
		_:
			return {"valid": false, "reason": "Unknown simulator starting-state preset."}
	var state := create_state(body, altitude_m, radial_speed, tangential_speed)
	if not bool(state.get("valid", false)):
		return state
	state["preset"] = preset
	state["circularisation_delta_v_m_s"] = float(FlightComputer.circularisation_burn(
		state["relative_position"], state["relative_velocity"], true, mu
	).get("delta_v", 0.0))
	return state
