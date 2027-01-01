extends SceneTree

const PlanetarySystem = preload("res://scripts/planetary_system.gd")
const FlightComputer = preload("res://scripts/flight_computer.gd")

func _initialize() -> void:
	PlanetarySystem.set_world_scale("Realistic distances")
	var realistic_moon := PlanetarySystem.MOON_ORBIT_RADIUS
	var realistic_mars := PlanetarySystem.planet_position_relative_to_earth("Mars", 0.0).length()
	assert(realistic_moon > 3.0e8)

	PlanetarySystem.set_world_scale("Compressed")
	assert(absf(PlanetarySystem.MOON_ORBIT_RADIUS - realistic_moon * 0.10) < 1000.0)
	var compressed_mars := PlanetarySystem.planet_position_relative_to_earth("Mars", 0.0).length()
	print("Mars scale test realistic=", realistic_mars, " compressed=", compressed_mars)
	assert(compressed_mars < realistic_mars)

	PlanetarySystem.set_world_scale("Balanced")
	print("Balanced moon=", PlanetarySystem.MOON_ORBIT_RADIUS, " expected=", realistic_moon * 0.35)
	assert(absf(PlanetarySystem.MOON_ORBIT_RADIUS - realistic_moon * 0.35) < 1000.0)

	FlightComputer.set_world_scale("Compressed")
	print("Compressed flight moon=", FlightComputer.MOON_ORBIT_RADIUS)
	assert(FlightComputer.MOON_ORBIT_RADIUS < 40000000.0)

	FlightComputer.set_world_scale("Realistic distances")
	assert(absf(PlanetarySystem.MOON_ORBIT_RADIUS - realistic_moon) < 1000.0)
	PlanetarySystem.set_world_scale("Realistic distances")
	print("World-scale physics tests passed.")
	quit(0)
