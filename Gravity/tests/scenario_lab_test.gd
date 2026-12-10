extends SceneTree

const FlightComputer = preload("res://scripts/flight_computer.gd")
const ScenarioLab = preload("res://scripts/scenario_lab.gd")

func _initialize() -> void:
	var names := ScenarioLab.body_names()
	assert(names.has("Earth"))
	assert(names.has("Moon"))
	assert(names.has("Mars"))
	for body_name in names:
		assert(not ScenarioLab.body_state(body_name).is_empty(), "%s was listed but has no scenario ephemeris" % body_name)

	var earth := ScenarioLab.body_state("Earth")
	assert(not earth.is_empty())
	var altitude := 200000.0
	var radius := float(earth.radius) + altitude
	var speed := FlightComputer.circular_orbit_speed(radius, FlightComputer.G * float(earth.mass))
	var circular := ScenarioLab.create_state(earth, altitude, 0.0, speed)
	assert(bool(circular.get("valid", false)))
	var orbit: Dictionary = circular.orbit
	assert(bool(orbit.get("bound", false)))
	assert(absf(float(orbit.get("periapsis", 0.0)) - radius) < 1.0)
	assert(absf(float(orbit.get("apoapsis", 0.0)) - radius) < 1.0)

	var escape := ScenarioLab.create_state(earth, altitude, 0.0, speed * 2.0)
	assert(bool(escape.get("valid", false)))
	assert(not bool(escape.orbit.get("bound", true)))

	var preset_circular := ScenarioLab.create_preset_state(earth, altitude, "Circular orbit")
	assert(bool(preset_circular.get("valid", false)))
	assert(absf(float(preset_circular.relative_velocity.y) - speed) < 0.001)
	var rendezvous_start := ScenarioLab.create_preset_state(earth, altitude, "Rendezvous orbit")
	assert(bool(rendezvous_start.get("valid", false)))
	assert(absf(float(rendezvous_start.relative_velocity.y) - speed) < 0.001)
	var preset_elliptical := ScenarioLab.create_preset_state(earth, altitude, "Elliptical orbit")
	assert(bool(preset_elliptical.get("valid", false)))
	assert(bool(preset_elliptical.orbit.get("bound", false)))
	assert(float(preset_elliptical.orbit.apoapsis) > float(preset_elliptical.orbit.periapsis))
	var preset_escape := ScenarioLab.create_preset_state(earth, altitude, "Escape velocity")
	assert(bool(preset_escape.get("valid", false)))
	assert(not bool(preset_escape.orbit.get("bound", true)))
	var preset_radial := ScenarioLab.create_preset_state(earth, altitude, "Radial escape")
	assert(bool(preset_radial.get("valid", false)))
	assert(not bool(preset_radial.orbit.get("bound", true)))
	assert(absf(float(preset_radial.relative_velocity.y)) < 0.001)
	var preset_retrograde := ScenarioLab.create_preset_state(earth, altitude, "Retrograde orbit")
	assert(bool(preset_retrograde.get("valid", false)))
	assert(float(preset_retrograde.relative_velocity.y) < 0.0)
	assert(not bool(ScenarioLab.create_preset_state(earth, altitude, "Custom").get("valid", true)))
	assert(not bool(ScenarioLab.create_preset_state(earth, altitude, "Unknown preset").get("valid", true)))
	assert(not bool(ScenarioLab.create_state(earth, -1.0, 0.0, speed).get("valid", true)))
	assert(not bool(ScenarioLab.create_state(earth, altitude, INF, speed).get("valid", true)))
	assert(not bool(ScenarioLab.create_state({}, altitude, 0.0, speed).get("valid", true)))
	print("Scenario lab state tests passed.")
	quit()
