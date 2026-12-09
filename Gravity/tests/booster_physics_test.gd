extends SceneTree

const SimulationView = preload("res://scripts/simulation_view.gd")
const RocketDesign = preload("res://scripts/rocket_design.gd")
const RocketAssembly = preload("res://scripts/rocket_assembly.gd")

func _initialize() -> void:
	var design := RocketDesign.create_default()
	var original_mass := RocketDesign.total_initial_mass(design)
	assert(RocketDesign.add_booster_pair(design, 0, "solid_booster_pair"))
	for stage_index in range(design.stages.size()):
		design.stages[stage_index] = RocketAssembly.ensure_stage_components(design.stages[stage_index])
	var first_stage: Dictionary = design.stages[0]
	var expected_dry_mass := RocketDesign.stage_total_dry_mass(first_stage)
	var expected_fuel := RocketDesign.stage_total_fuel_capacity(first_stage)
	var expected_booster_fuel := float(RocketDesign.stage_booster_stats(first_stage).fuel_capacity)
	var expected_liquid_fuel := expected_fuel - expected_booster_fuel
	var expected_thrust := RocketDesign.stage_total_thrust(first_stage)
	var expected_flow := RocketDesign.stage_total_flow(first_stage)
	assert(RocketDesign.total_initial_mass(design) > original_mass)
	var sim := SimulationView.new()
	sim.set_rocket_design(design)
	assert(is_equal_approx(sim.stage_fuel_remaining[0], expected_liquid_fuel))
	assert(is_equal_approx(sim.resource_amount("solid_propellant"), expected_booster_fuel))
	var booster_engines := RocketAssembly.stage_engine_elements(first_stage, 0.0).filter(func(engine: Dictionary) -> bool:
		return str(engine.get("fuel_type", "")) == "solid_propellant"
	)
	assert(not booster_engines.is_empty())
	assert(is_equal_approx(float(booster_engines[0].get("flow", 0.0)) * 2.0, expected_flow - float(first_stage.get("flow", 0.0)) * float(first_stage.get("engine_count", 1))))
	var active_stage := sim._active_stage_data()
	assert(is_equal_approx(float(active_stage.dry_mass), expected_dry_mass))
	assert(is_equal_approx(float(active_stage.fuel_capacity), expected_fuel))
	assert(is_equal_approx(float(active_stage.thrust), expected_thrust))
	assert(is_equal_approx(float(active_stage.flow), expected_flow))
	assert(int(active_stage.engine_count) == 1)
	assert(not active_stage.has("boosters"))
	assert(is_equal_approx(sim._current_vehicle_mass(), RocketDesign.total_initial_mass(design)), "Mass mismatch: simulation=%.1f design=%.1f" % [sim._current_vehicle_mass(), RocketDesign.total_initial_mass(design)])
	sim._separate_stage()
	assert(is_equal_approx(sim.discarded_stage_mass, expected_dry_mass))
	assert(is_equal_approx(sim.discarded_propellant_mass, expected_fuel))
	assert(sim.stage_index == 1)
	print("Booster physics tests passed.")
	sim.free()
	quit()
