extends SceneTree

const RocketDesign = preload("res://scripts/rocket_design.gd")
const RocketAssembly = preload("res://scripts/rocket_assembly.gd")
const RocketBuilder = preload("res://scripts/rocket_builder.gd")
const SimulationView = preload("res://scripts/simulation_view.gd")
const StagingSystem = preload("res://scripts/staging_system.gd")
const ResourceNetwork = preload("res://scripts/resource_network.gd")

func _find_component_index(stage: Dictionary, part_uid: String) -> int:
	for component_index in range(stage.get("components", []).size()):
		if str(stage.components[component_index].get("part_uid", "")) == part_uid:
			return component_index
	return -1


func _initialize() -> void:
	var design := RocketDesign.create_default()
	var original: Dictionary = design["stages"][0]
	var assembled := RocketAssembly.ensure_stage_components(original)
	assert(bool(assembled.get("component_assembly", false)))
	assert(assembled.get("components", []).size() == 4)
	var assembled_part_ids: Array[String] = []
	for component in assembled.components:
		assembled_part_ids.append(str(component.get("id", "")))
	assert(assembled_part_ids.count("heavy_tank") == 2 and assembled_part_ids.count("heavy_engine") == 2, "Default preset should use two tanks and two mirrored pairs of existing catalogue engines")
	var original_dry_mass := RocketDesign.stage_total_dry_mass(assembled)
	var original_fuel := RocketDesign.stage_total_fuel_capacity(assembled)
	var original_thrust := RocketDesign.stage_total_thrust(assembled)
	var original_vacuum_thrust := RocketDesign.stage_total_thrust(assembled, true)
	var original_flow := RocketDesign.stage_total_flow(assembled)
	var fill_test_tank := RocketAssembly.component_definition("medium_tank")
	fill_test_tank["part_uid"] = "fill_test_tank"
	fill_test_tank["initial_propellant_fraction"] = 0.25
	var partial_tank_states := ResourceNetwork.create_tank_states([fill_test_tank])
	assert(partial_tank_states.size() == 1)
	assert(is_equal_approx(float(partial_tank_states[0].resources.liquid_propellant), float(fill_test_tank.fuel_capacity) * float(fill_test_tank.initial_propellant_fraction)))
	assert(is_equal_approx(float(partial_tank_states[0].resource_capacities.liquid_propellant), float(fill_test_tank.fuel_capacity)))
	fill_test_tank["attachment"] = "side"
	fill_test_tank["mirror"] = true
	fill_test_tank["initial_propellant_fraction"] = 0.5
	var mirrored_tank_states := ResourceNetwork.create_tank_states([fill_test_tank])
	assert(mirrored_tank_states.size() == 2)
	assert(is_equal_approx(float(mirrored_tank_states[0].resources.liquid_propellant) + float(mirrored_tank_states[1].resources.liquid_propellant), float(fill_test_tank.fuel_capacity) * float(fill_test_tank.initial_propellant_fraction) * 2.0))
	assert(ResourceNetwork.split_tank_states(mirrored_tank_states, ["fill_test_tank"]).size() == 2)
	assert(is_equal_approx(float(ResourceNetwork.manifest([fill_test_tank]).liquid_propellant), float(fill_test_tank.fuel_capacity) * 2.0))
	var preset_options := RocketDesign.preset_options()
	assert(preset_options.size() == 12, "All specialised mission presets should be available")
	for preset_option in preset_options:
		var preset_id := str(preset_option.get("id", ""))
		var preset_design := RocketAssembly.add_preset_hardware(RocketDesign.create_preset(preset_id))
		var preset_errors := RocketDesign.validation_errors(preset_design)
		assert(preset_errors.is_empty(), "%s assembled preset is not launch-capable: %s" % [preset_id, str(preset_errors)])
		var preset_stages: Array = preset_design.get("stages", [])
		assert(not preset_stages.is_empty(), "Preset %s should contain physical stages" % preset_id)
		var top_port_count := 0
		var docking_port_count := 0
		for preset_stage_index in range(preset_stages.size()):
			var preset_stage: Dictionary = preset_stages[preset_stage_index]
			var has_stage_rcs := false
			var has_separator := false
			var dedicated_rcs_tank_count := 0
			for preset_component in preset_stage.get("components", []):
				if str(preset_component.get("kind", "")) == "docking_port":
					docking_port_count += 1
				if str(preset_component.get("id", "")) == "rcs_propellant_tank":
					dedicated_rcs_tank_count += 1
				if str(preset_component.get("id", "")) == "rcs_thruster_block":
					assert(not preset_component.has("rcs_propellant_capacity"), "RCS thrusters must not contain their own propellant")
				match str(preset_component.get("preset_hardware_role", "")):
					"rcs":
						has_stage_rcs = str(preset_component.get("kind", "")) == "rcs"
					"separator":
						has_separator = str(preset_component.get("id", "")) == "stack_decoupler"
					"top_docking_port_upper", "top_docking_port_lower":
						top_port_count += 1
			assert(has_stage_rcs and RocketDesign.stage_rcs_propellant_capacity(preset_stage) > 0.0, "Every preset stage needs independent RCS and propellant")
			assert(dedicated_rcs_tank_count > 0, "Every preset stage needs dedicated RCS tanks")
			assert(has_separator == (preset_stage_index < preset_stages.size() - 1), "Each physical stage boundary needs one real decoupler")
		assert(top_port_count == 2 and docking_port_count == 2, "Each preset must have exactly two docking ports at the top of its payload")
		var top_ports := RocketAssembly.stage_docking_ports(preset_stages[-1])
		assert(top_ports.size() == 2, "Preset top ports should both expose docking faces")
		assert(Vector2(top_ports[0].normal).dot(Vector2(top_ports[1].normal)) < -0.99, "Preset top docking ports must face one another")
		assert(Vector2(top_ports[0].position).distance_to(Vector2(top_ports[1].position)) < 0.01, "Preset top docking faces must meet")
		assert(absf(Vector2(top_ports[0].component_position).x - Vector2(top_ports[1].component_position).x) < 0.01, "Preset docking ports must share the same vertical axis")
		assert(absf(Vector2(top_ports[0].component_position).y - Vector2(top_ports[1].component_position).y) > 0.1, "Preset docking ports must be stacked vertically")
		for port in top_ports:
			var port_component: Dictionary = preset_stages[-1].components[int(port.component_index)]
			assert(str(port_component.get("attachment", "")) == "stack", "Preset docking ports must extend the physical stack instead of creating empty stage bounds")
		var preset_plan := StagingSystem.create_plan([preset_design])
		assert(preset_plan.size() == preset_stages.size() * 2 - 1, "Preset ignition and separation need distinct action stages")
		for boundary_index in range(preset_stages.size() - 1):
			var found_boundary_action := false
			for action in preset_plan[boundary_index * 2 + 1].get("actions", []):
				if str(action.get("action", "")) == "separate" and int(action.get("physical_stage_index", -1)) == boundary_index:
					found_boundary_action = true
			assert(found_boundary_action, "Each physical stage boundary needs a separator action")
		var repeated_preset := RocketAssembly.add_preset_hardware(preset_design)
		var repeated_top_port_count := 0
		for repeated_component in repeated_preset.stages[-1].components:
			if str(repeated_component.get("preset_hardware_role", "")).begins_with("top_docking_port_"):
				repeated_top_port_count += 1
		assert(repeated_top_port_count == 2, "Preset hardware should not duplicate when applied twice")
	var independent_action_stages := StagingSystem.create_plan([{"staging_stage_count":1,"stages":[{}, {}, {}]}])
	assert(independent_action_stages.size() == 1, "Action stages should be independent of physical stage count")
	var with_tank := RocketAssembly.add_component(assembled, "medium_tank")
	var medium_tank_uid := str(with_tank.components.back().get("part_uid", ""))
	assert(not with_tank.is_empty())
	assert(is_equal_approx(RocketDesign.stage_total_dry_mass(with_tank), original_dry_mass + float(RocketAssembly.component_definition("medium_tank").dry_mass)))
	assert(is_equal_approx(RocketDesign.stage_total_fuel_capacity(with_tank), original_fuel + float(RocketAssembly.component_definition("medium_tank").fuel_capacity)))
	var side_tank := RocketAssembly.add_component(assembled, "medium_tank", "side", true, 1, 0)
	assert(not side_tank.is_empty())
	assert(is_equal_approx(RocketDesign.stage_total_dry_mass(side_tank), original_dry_mass + float(RocketAssembly.component_definition("medium_tank").dry_mass) * 2.0))
	assert(is_equal_approx(RocketDesign.stage_total_fuel_capacity(side_tank), original_fuel + float(RocketAssembly.component_definition("medium_tank").fuel_capacity) * 2.0))
	assert(is_equal_approx(float(side_tank.physical_length_m), float(assembled.physical_length_m)))
	assert(float(side_tank.collision_radius_m) > float(assembled.collision_radius_m))
	var second_side_tank := RocketAssembly.add_component(side_tank, "medium_tank", "side", true, -1, 0)
	assert(is_equal_approx(RocketDesign.stage_total_dry_mass(second_side_tank), original_dry_mass + float(RocketAssembly.component_definition("medium_tank").dry_mass) * 4.0))
	assert(is_equal_approx(RocketDesign.stage_total_fuel_capacity(second_side_tank), original_fuel + float(RocketAssembly.component_definition("medium_tank").fuel_capacity) * 4.0))
	assert(float(second_side_tank.collision_radius_m) > float(side_tank.collision_radius_m))
	var side_engine := RocketAssembly.add_component(assembled, "heavy_engine", "side", true, -1, 0)
	assert(is_equal_approx(RocketDesign.stage_total_dry_mass(side_engine), original_dry_mass + float(RocketAssembly.component_definition("heavy_engine").dry_mass) * 2.0))
	assert(is_equal_approx(RocketDesign.stage_total_thrust(side_engine), original_thrust + float(RocketAssembly.component_definition("heavy_engine").thrust) * 2.0))
	assert(is_equal_approx(RocketDesign.stage_total_thrust(side_engine, true), original_vacuum_thrust + float(RocketAssembly.component_definition("heavy_engine").vacuum_thrust) * 2.0))
	assert(is_equal_approx(RocketDesign.stage_total_flow(side_engine), original_flow + float(RocketAssembly.component_definition("heavy_engine").flow) * 2.0))
	var one_sided_engine := RocketAssembly.add_component(assembled, "heavy_engine", "side", false, 1, 0)
	var one_sided_engine_elements := RocketAssembly.stage_engine_elements(one_sided_engine, 1.0)
	var one_sided_torque := 0.0
	for engine in one_sided_engine_elements:
		one_sided_torque += Vector2(engine.position).cross(Vector2.UP * float(engine.thrust))
	assert(absf(one_sided_torque) > 1.0, "A one-sided engine should produce torque")
	var mirrored_engine := RocketAssembly.add_component(assembled, "heavy_engine", "side", true, 1, 0)
	var mirrored_engine_elements := RocketAssembly.stage_engine_elements(mirrored_engine, 1.0)
	var mirrored_torque := 0.0
	for engine in mirrored_engine_elements:
		mirrored_torque += Vector2(engine.position).cross(Vector2.UP * float(engine.thrust))
	assert(absf(mirrored_torque) < 0.001, "Mirrored engines should cancel their axial thrust torque")
	var one_sided_tank := RocketAssembly.add_component(assembled, "medium_tank", "side", false, 1, 0)
	var full_mass_elements := RocketAssembly.stage_mass_elements(one_sided_tank, RocketDesign.stage_total_fuel_capacity(one_sided_tank))
	var empty_mass_elements := RocketAssembly.stage_mass_elements(one_sided_tank, 0.0)
	var full_mass := 0.0
	var full_weighted_x := 0.0
	var empty_mass := 0.0
	var empty_weighted_x := 0.0
	for element in full_mass_elements:
		var element_mass := float(element.mass)
		full_mass += element_mass
		full_weighted_x += element_mass * Vector2(element.position).x
	for element in empty_mass_elements:
		var element_mass := float(element.mass)
		empty_mass += element_mass
		empty_weighted_x += element_mass * Vector2(element.position).x
	var full_com_x := full_weighted_x / full_mass
	var empty_com_x := empty_weighted_x / empty_mass
	assert(full_com_x > empty_com_x and empty_com_x > 0.0, "Fuel mass should shift the centre of mass towards a one-sided tank")
	var simulation := SimulationView.new()
	var asymmetric_design := RocketDesign.create_default()
	asymmetric_design["stages"][0] = one_sided_engine
	simulation.set_rocket_design(asymmetric_design)
	var asymmetric_mass := simulation._vehicle_mass_properties()
	var asymmetric_profile := simulation._engine_force_profile(asymmetric_mass.center_of_mass, 1.0, 1.0)
	assert(absf(float(asymmetric_profile.torque)) > 1.0, "The flight model should calculate torque from an asymmetric engine layout")
	var balanced_design := RocketDesign.create_default()
	balanced_design["stages"][0] = mirrored_engine
	simulation.set_rocket_design(balanced_design)
	var balanced_mass := simulation._vehicle_mass_properties()
	var balanced_profile := simulation._engine_force_profile(balanced_mass.center_of_mass, 1.0, 1.0)
	assert(absf(float(balanced_profile.torque)) < 0.001, "The flight model should preserve torque balance for mirrored engines")
	simulation.set_rocket_design(asymmetric_design)
	simulation.rotation_angle = 0.0
	simulation.angular_velocity = 0.0
	simulation.gimbal_angle = 0.0
	var attitude_atmosphere := simulation._atmosphere_at(simulation.rocket_position, simulation.velocity, simulation.sim_time, simulation.rocket_position_precise)
	var attitude_pressure_ratio := float(attitude_atmosphere.get("density", 0.0)) * float(attitude_atmosphere.get("gas_constant", 287.05)) * float(attitude_atmosphere.get("temperature", 250.0)) / 101325.0
	var untrimmed_torque := absf(float(simulation._engine_force_profile(simulation._vehicle_mass_properties().center_of_mass, attitude_pressure_ratio, 1.0).torque))
	simulation._autopilot_attitude_control(0.0, 10.0, true)
	var trimmed_profile := simulation._engine_force_profile(simulation._vehicle_mass_properties().center_of_mass, attitude_pressure_ratio, 1.0)
	assert(absf(simulation.gimbal_angle) > 0.001, "Autopilot should trim engine gimbal to compensate for an offset centre of mass")
	assert(absf(float(trimmed_profile.torque)) < untrimmed_torque, "Autopilot gimbal trim should reduce thrust-induced torque")
	simulation.rotation_angle = deg_to_rad(5.0)
	simulation.angular_velocity = 0.0
	simulation.gimbal_angle = 0.0
	var steering_error := angle_difference(simulation.rotation_angle, 0.0)
	var steering_rate := signf(steering_error) * minf(deg_to_rad(2.0), sqrt(2.0 * deg_to_rad(0.5) * absf(steering_error)))
	var steering_acceleration := clampf(steering_rate / 10.0, -deg_to_rad(0.5), deg_to_rad(0.5))
	var steering_inertia := float(simulation._vehicle_mass_properties().moment_of_inertia)
	var steering_torque := steering_inertia * steering_acceleration
	var unassisted_steering_torque := float(simulation._engine_force_profile(simulation._vehicle_mass_properties().center_of_mass, attitude_pressure_ratio, 1.0).torque)
	simulation._autopilot_attitude_control(0.0, 10.0, true)
	var assisted_steering_torque := float(simulation._engine_force_profile(simulation._vehicle_mass_properties().center_of_mass, attitude_pressure_ratio, 1.0).torque)
	assert(absf(assisted_steering_torque - steering_torque) < absf(unassisted_steering_torque - steering_torque), "Autopilot gimbal should provide attitude-control torque")
	var rcs_stage := RocketAssembly.add_component(assembled, "rcs_thruster_block")
	assert(is_equal_approx(RocketDesign.stage_rcs_propellant_capacity(rcs_stage), 0.0))
	rcs_stage = RocketAssembly.add_component(rcs_stage, "rcs_propellant_tank")
	var added_rcs_tank_definition := RocketAssembly.component_definition("rcs_propellant_tank")
	var added_rcs_thruster_definition := RocketAssembly.component_definition("rcs_thruster_block")
	assert(is_equal_approx(RocketDesign.stage_rcs_propellant_capacity(rcs_stage), float(added_rcs_tank_definition.get("rcs_propellant_capacity", 0.0))))
	assert(is_equal_approx(float(rcs_stage.rcs_thrust), float(added_rcs_thruster_definition.get("rcs_thrust", 0.0))))
	var rcs_attitude_design := RocketDesign.create_default()
	rcs_attitude_design["stages"][0] = rcs_stage
	simulation.set_rocket_design(rcs_attitude_design)
	simulation.rotation_angle = 0.0
	simulation.angular_velocity = 0.000001
	assert(simulation._autopilot_attitude_control(0.0, 0.5, false), "Autopilot should hold an aligned RCS-equipped spacecraft")
	assert(simulation.rcs_rotation_input != 0.0 and simulation.rcs_rotation_scale > 0.0 and simulation.rcs_rotation_scale < 1.0, "Small attitude corrections should use proportionally scaled RCS thrust")
	var port_stage := RocketAssembly.add_component(rcs_stage, "standard_docking_port")
	assert(RocketAssembly.stage_docking_ports(port_stage).size() == 1)
	var rcs_design := RocketDesign.create_default()
	rcs_design["stages"][0] = port_stage
	simulation.set_rocket_design(rcs_design)
	assert(simulation.has_rcs() and simulation.has_docking_port())
	var module_design := RocketDesign.create_default()
	module_design["stages"] = [port_stage.duplicate(true), port_stage.duplicate(true)]
	simulation.set_rocket_design(module_design)
	assert(simulation.stage_separation_is_dockable_module(), "Matching ports on adjacent stages should create a detachable module")
	var upper_stage_without_port := RocketAssembly.remove_component(module_design.stages[1], module_design.stages[1].components.size() - 1)
	module_design["stages"][1] = upper_stage_without_port
	simulation.set_rocket_design(module_design)
	assert(not simulation.stage_separation_is_dockable_module(), "A module should not detach as dockable without ports on both sides")
	var rcs_thruster_index := -1
	for component_index in range(port_stage.components.size()):
		if str(port_stage.components[component_index].get("id", "")) == "rcs_thruster_block":
			rcs_thruster_index = component_index
	assert(rcs_thruster_index >= 0)
	var upper_stage_without_rcs := RocketAssembly.remove_component(port_stage.duplicate(true), rcs_thruster_index)
	module_design["stages"][1] = upper_stage_without_rcs
	simulation.set_rocket_design(module_design)
	assert(not simulation.stage_separation_is_dockable_module(), "A detached module without RCS should not be dockable")
	rcs_design["stages"][0] = port_stage
	simulation.set_rocket_design(rcs_design)
	var port_state := simulation.docking_port_world_state()
	assert(not port_state.is_empty())
	assert(Vector2(port_state.normal).dot(Vector2.UP) > 0.99)
	var rcs_fuel_before := simulation.rcs_propellant_remaining
	assert(simulation.apply_rcs_velocity_correction(Vector2(0.1, 0.0), 1.0))
	assert(simulation.velocity.x > 0.0 and simulation.rcs_propellant_remaining < rcs_fuel_before)
	var save_test_stage := RocketAssembly.add_component(port_stage, "heavy_engine", "side", true, 1, 0)
	var save_test_design := RocketDesign.create_default()
	save_test_design["stages"][0] = save_test_stage
	simulation.set_rocket_design(save_test_design)
	var saved_rcs_state := simulation.get_save_data()
	assert(is_equal_approx(float(saved_rcs_state.get("rcs_propellant_remaining", -1.0)), simulation.rcs_propellant_remaining))
	assert(simulation.load_save_data(saved_rcs_state), "RCS propellant should survive a save/load cycle")
	var aft_port_stage := port_stage.duplicate(true)
	for component in aft_port_stage.components:
		if str(component.get("kind", "")) == "docking_port":
			component["port_facing"] = -1
	var aft_ports := RocketAssembly.stage_docking_ports(aft_port_stage)
	assert(Vector2(aft_ports[0].normal).dot(Vector2.DOWN) > 0.99)
	var lower_module_stage := port_stage.duplicate(true)
	var lower_port_index := -1
	for component_index in range(lower_module_stage.components.size()):
		if str(lower_module_stage.components[component_index].get("kind", "")) == "docking_port":
			lower_port_index = component_index
			break
	assert(lower_port_index >= 0)
	var lower_port_component: Dictionary = lower_module_stage.components.pop_at(lower_port_index)
	lower_module_stage.components.insert(0, lower_port_component)
	lower_module_stage = RocketAssembly.compile_stage(lower_module_stage, lower_module_stage.components)
	var upper_module_stage := aft_port_stage.duplicate(true)
	var paired_stages: Array = [lower_module_stage, upper_module_stage]
	var module_boundaries := RocketAssembly.docking_module_boundaries(paired_stages)
	assert(module_boundaries.has(1), "Opposing docking ports at adjacent stage ends should define a releasable module")
	var paired_plan := StagingSystem.create_plan([{"module_id":"test_vehicle", "stages":paired_stages}])
	var has_module_release_action := false
	for plan_stage in paired_plan:
		for action in plan_stage.get("actions", []):
			if str(action.get("action", "")) == "undock_module" and int(action.get("physical_stage_index", -1)) == 1:
				has_module_release_action = true
	assert(has_module_release_action, "The upper connector should create a module-release staging action")
	var grouped_stage := RocketAssembly.add_component(port_stage.duplicate(true), "standard_docking_port")
	var grouped_components: Array = grouped_stage.components.duplicate(true)
	for component_index in range(grouped_components.size()):
		var grouped_component: Dictionary = grouped_components[component_index]
		if str(grouped_component.get("kind", "")) == "docking_port":
			grouped_component["subassembly_id"] = "payload_group" if component_index == grouped_components.size() - 1 else "main"
		grouped_components[component_index] = grouped_component
	grouped_stage = RocketAssembly.compile_stage(grouped_stage, grouped_components)
	assert(RocketAssembly.split_stage_by_group(grouped_stage, "payload_group").size() == 2, "A physical stage should split into retained and released component groups")
	var inline_stage := RocketAssembly.ensure_stage_components({})
	var inline_parts: Array = []
	var upper_port := RocketAssembly.component_definition("standard_docking_port")
	upper_port["part_uid"] = "inline_upper_port"
	upper_port["attachment"] = "stack"
	upper_port["length_m"] = 1.0
	upper_port["subassembly_id"] = "payload_group"
	upper_port["port_facing"] = 1
	var lower_port := RocketAssembly.component_definition("standard_docking_port")
	lower_port["part_uid"] = "inline_lower_port"
	lower_port["attachment"] = "stack"
	lower_port["length_m"] = 1.0
	lower_port["subassembly_id"] = "main"
	lower_port["port_facing"] = -1
	inline_parts.append(upper_port)
	inline_parts.append(lower_port)
	var upper_rcs := RocketAssembly.component_definition("rcs_thruster_block")
	upper_rcs["part_uid"] = "inline_upper_rcs"
	upper_rcs["attachment"] = "side"
	upper_rcs["mirror"] = false
	upper_rcs["side"] = 1
	upper_rcs["subassembly_id"] = "payload_group"
	var lower_rcs := RocketAssembly.component_definition("rcs_thruster_block")
	lower_rcs["part_uid"] = "inline_lower_rcs"
	lower_rcs["attachment"] = "side"
	lower_rcs["mirror"] = false
	lower_rcs["side"] = -1
	lower_rcs["subassembly_id"] = "main"
	inline_parts.append(upper_rcs)
	inline_parts.append(lower_rcs)
	inline_stage = RocketAssembly.compile_stage(inline_stage, inline_parts)
	var inline_boundaries := RocketAssembly.docking_component_group_boundaries(inline_stage)
	assert(inline_boundaries.has("inline_upper_port"), "Opposing docking ports between component groups should create an in-stage release boundary")
	var inline_plan := StagingSystem.create_plan([{"module_id":"inline_vehicle","stages":[inline_stage]}])
	var has_inline_release := false
	for plan_stage in inline_plan:
		for action in plan_stage.get("actions", []):
			if str(action.get("action", "")) == "undock_component_group":
				has_inline_release = true
	assert(has_inline_release, "An in-stage docking boundary should create a staging action")
	var inline_simulation := SimulationView.new()
	var inline_design := RocketDesign.create_default()
	inline_design["payload_mass"] = 100.0
	inline_design["preserve_part_uids"] = true
	inline_design["stages"] = [inline_stage]
	inline_simulation.set_rocket_design(inline_design)
	var inline_released: Array[Dictionary] = []
	inline_simulation.stage_separated.connect(func(stage_data: Dictionary): inline_released.append(stage_data))
	assert(inline_simulation._release_component_group("inline_upper_port"), "An individual component group should release from its physical stage")
	var retained_group_components: Array = inline_simulation.rocket_stages[0].components
	assert(retained_group_components.size() == 2, "The parent should retain its docking port and RCS component")
	for component in retained_group_components:
		assert(RocketAssembly.component_group_id(component) == "main")
	assert(inline_released.size() == 1 and inline_released[0].stages[0].components.size() == 2, "The released spacecraft should retain its docking port and RCS component")
	for component in inline_released[0].stages[0].components:
		assert(RocketAssembly.component_group_id(component) == "payload_group")
	inline_simulation.free()
	var unpaired_port_stage := RocketAssembly.add_component(RocketAssembly.ensure_stage_components({}), "standard_docking_port")
	for component in unpaired_port_stage.components:
		if str(component.get("kind", "")) == "docking_port":
			component["staging_action"] = "separate"
	var unpaired_port_plan := StagingSystem.create_plan([{"module_id":"unpaired_vehicle","stages":[unpaired_port_stage]}])
	for plan_stage in unpaired_port_plan:
		for action in plan_stage.get("actions", []):
			assert(str(action.get("action", "")) != "separate" and str(action.get("action", "")) != "undock_module", "An unpaired docking port must not become a detachable part or module")
	var release_simulation := SimulationView.new()
	var release_design := RocketDesign.create_default()
	release_design["stages"] = paired_stages
	release_simulation.set_rocket_design(release_design)
	var released_modules: Array[Dictionary] = []
	release_simulation.stage_separated.connect(func(stage_data: Dictionary): released_modules.append(stage_data))
	assert(release_simulation._release_upper_module(1), "A paired docking connector should release the upper module")
	assert(release_simulation.rocket_stages.size() == 1, "The launch vehicle should retain its lower stage after module release")
	assert(released_modules.size() == 1, "The docking release should create exactly one independent module")
	var released_module: Dictionary = released_modules[0]
	assert((released_module.get("stages", []) as Array).size() == 1, "The released module should retain its complete upper stack")
	assert(is_equal_approx(float(released_module.get("payload_mass", 0.0)), float(release_design.get("payload_mass", 0.0))))
	release_simulation.free()
	var no_rcs_simulation := SimulationView.new()
	no_rcs_simulation.set_rocket_design(RocketDesign.create_default())
	assert(not no_rcs_simulation.has_rcs() and not no_rcs_simulation.apply_rcs_velocity_correction(Vector2.RIGHT, 1.0))
	no_rcs_simulation.free()
	simulation.docked_mass = 5000.0
	simulation.docked_visuals = [{
		"mass": 5000.0,
		"offset": Vector2(20.0, 0.0),
		"center_of_mass": Vector2.ZERO,
		"moment_of_inertia": 100000.0
	}]
	var docked_mass_properties := simulation._vehicle_mass_properties()
	assert(Vector2(docked_mass_properties.center_of_mass).x > 0.0, "An offset docked spacecraft should shift the vehicle centre of mass")
	var rotated_docked_stage := RocketAssembly.add_component(assembled, "vacuum_engine")
	rotated_docked_stage = RocketAssembly.add_component(rotated_docked_stage, "rcs_thruster_block")
	var docked_engine_uid := ""
	var docked_rcs_uid := ""
	for component in rotated_docked_stage.components:
		if str(component.get("id", "")) == "vacuum_engine":
			docked_engine_uid = str(component.get("part_uid", component.get("id", "")))
		elif str(component.get("id", "")) == "rcs_thruster_block":
			docked_rcs_uid = str(component.get("part_uid", component.get("id", "")))
	simulation.set_rocket_design(RocketDesign.create_default())
	simulation.rotation_angle = 0.0
	simulation.docked_visuals = [{
		"mass": 10000.0,
		"offset": Vector2(20.0, 0.0),
		"center_of_mass": Vector2.ZERO,
		"moment_of_inertia": 100000.0,
		"rotation": PI * 0.5,
		"design": {"stages": [rotated_docked_stage]},
		"stage_index": 0
	}]
	var rotated_docked_engines := simulation._remaining_engine_elements(1.0, 0.0)
	var rotated_docked_engine_found := false
	for engine in rotated_docked_engines:
		if str(engine.get("part_uid", "")) == docked_engine_uid:
			rotated_docked_engine_found = Vector2(engine.get("direction", Vector2.ZERO)).dot(Vector2.RIGHT) > 0.99
	assert(rotated_docked_engine_found, "Docked engine thrust direction should follow the attached module rotation")
	var rotated_docked_jets := simulation._remaining_rcs_elements()
	var rotated_docked_jet_found := false
	for jet in rotated_docked_jets:
		if str(jet.get("part_uid", "")) == docked_rcs_uid and int(jet.get("jet_index", -1)) == 0:
			rotated_docked_jet_found = Vector2(jet.get("direction", Vector2.ZERO)).dot(Vector2.DOWN) > 0.99
	assert(rotated_docked_jet_found, "Docked RCS directions should follow the attached module rotation")
	simulation.free()
	var with_engine := RocketAssembly.add_component(with_tank, "vacuum_engine")
	assert(is_equal_approx(RocketDesign.stage_total_dry_mass(with_engine), original_dry_mass + float(RocketAssembly.component_definition("medium_tank").dry_mass) + float(RocketAssembly.component_definition("vacuum_engine").dry_mass)))
	assert(is_equal_approx(RocketDesign.stage_total_thrust(with_engine, true), original_vacuum_thrust + float(RocketAssembly.component_definition("vacuum_engine").vacuum_thrust)))
	assert(is_equal_approx(RocketDesign.stage_total_flow(with_engine), original_flow + float(RocketAssembly.component_definition("vacuum_engine").flow)))
	var without_engine := RocketAssembly.remove_component(with_engine, with_engine.components.size() - 1)
	assert(is_equal_approx(RocketDesign.stage_total_thrust(without_engine, true), original_vacuum_thrust))
	var medium_tank_index := _find_component_index(with_engine, medium_tank_uid)
	assert(medium_tank_index >= 0)
	var reordered := RocketAssembly.move_component(with_engine, medium_tank_index, -1)
	assert(_find_component_index(reordered, medium_tank_uid) == medium_tank_index - 1, "Component stack order was not updated")
	assert(is_equal_approx(RocketDesign.stage_total_dry_mass(reordered), RocketDesign.stage_total_dry_mass(with_engine)))
	assert(RocketAssembly.move_component(with_engine, 0, -1).is_empty())
	assert(RocketAssembly.move_component(with_engine, with_engine.components.size() - 1, 1).is_empty())
	assert(RocketAssembly.component_options().size() >= 16)
	var preset_with_hardware := RocketAssembly.add_preset_hardware(RocketDesign.create_default())
	var preset_final_stage: Dictionary = preset_with_hardware.stages.back()
	var preset_rcs_tank_count := 0
	for component in preset_final_stage.get("components", []):
		if str(component.get("id", "")) == "rcs_propellant_tank":
			preset_rcs_tank_count += 2 if str(component.get("attachment", "")) == "side" and bool(component.get("mirror", false)) else 1
	assert(preset_rcs_tank_count == 2, "Preset hardware must retain balanced RCS tanks on the final stage")
	assert(is_equal_approx(RocketDesign.stage_rcs_propellant_capacity(preset_final_stage), float(RocketAssembly.component_definition("rcs_propellant_tank").rcs_propellant_capacity) * float(preset_rcs_tank_count)), "Final preset stage RCS capacity must come from its installed tanks")
	var rcs_tank_definition := RocketAssembly.component_definition("rcs_propellant_tank")
	assert(not rcs_tank_definition.is_empty() and str(rcs_tank_definition.get("kind", "")) == "tank", "Standalone RCS propellant tank is missing from the builder")
	var rcs_tank_stage := RocketAssembly.add_component(assembled, "rcs_propellant_tank")
	assert(is_equal_approx(RocketDesign.stage_rcs_propellant_capacity(rcs_tank_stage), RocketDesign.stage_rcs_propellant_capacity(assembled) + float(rcs_tank_definition.get("rcs_propellant_capacity", 0.0))), "Standalone RCS tank capacity was not included in the stage")

	var mirrored_booster_stage := RocketAssembly.add_component(assembled, "solid_booster_pair", "radial", true, -1)
	assert(not mirrored_booster_stage.is_empty())
	assert(is_equal_approx(float(RocketDesign.stage_booster_stats(mirrored_booster_stage).dry_mass), float(RocketDesign.booster_definition("solid_booster_pair").dry_mass) * 2.0))
	assert(is_equal_approx(float(RocketDesign.stage_booster_stats(mirrored_booster_stage).fuel_capacity), float(RocketDesign.booster_definition("solid_booster_pair").fuel_capacity) * 2.0))
	assert(is_equal_approx(float(RocketDesign.stage_booster_stats(mirrored_booster_stage).vacuum_thrust), float(RocketDesign.booster_definition("solid_booster_pair").vacuum_thrust) * 2.0))
	var single_booster_stage := RocketAssembly.add_component(assembled, "solid_booster_pair", "radial", false, 1)
	assert(is_equal_approx(float(RocketDesign.stage_booster_stats(single_booster_stage).dry_mass), float(RocketDesign.booster_definition("solid_booster_pair").dry_mass)))
	assert(is_equal_approx(float(RocketDesign.stage_booster_stats(single_booster_stage).fuel_capacity), float(RocketDesign.booster_definition("solid_booster_pair").fuel_capacity)))
	assert(RocketAssembly.remove_component(assembled, 99).is_empty())
	design["stages"][0] = RocketAssembly.add_component(with_engine, "heavy_engine")
	assert(RocketDesign.validation_errors(design).is_empty(), "Component-built stage validation failed: %s" % str(RocketDesign.validation_errors(design)))
	var builder := RocketBuilder.new()
	builder.configure(design, 0)
	root.add_child(builder)
	await process_frame
	assert(is_instance_valid(builder), "The component assembly editor did not enter the scene tree")
	builder.call("_refresh_stats")
	var stats_text := builder.performance_summary_text()
	assert(stats_text.contains("STAGE TWR") and stats_text.contains("IDEAL ΔV"), "The component editor does not show live TWR and vehicle delta-v")
	builder.queue_free()
	print("Rocket component assembly tests passed.")
	quit()
