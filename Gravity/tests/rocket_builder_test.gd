extends SceneTree

const RocketBuilder = preload("res://scripts/rocket_builder.gd")
const RocketDesign = preload("res://scripts/rocket_design.gd")
const RocketAssembly = preload("res://scripts/rocket_assembly.gd")

func _find_label(node: Node, expected_text: String) -> bool:
	if node is Label and node.text == expected_text:
		return true
	for child in node.get_children():
		if _find_label(child, expected_text):
			return true
	return false

func _find_component_index(stage: Dictionary, part_uid: String) -> int:
	var components: Array = stage.get("components", [])
	for component_index in range(components.size()):
		if str(components[component_index].get("part_uid", "")) == part_uid:
			return component_index
	return -1


func _initialize() -> void:
	var blank_design := RocketDesign.create_blank()
	assert(blank_design.stages.size() == 1)
	assert(blank_design.stages[0].components.is_empty())
	var blank_builder := RocketBuilder.new()
	blank_builder.configure(blank_design, 0)
	blank_builder._build_interface()
	blank_builder._refresh()
	blank_builder._add_component("crew_capsule", "free", false, 1, -1, Vector2.ZERO)
	assert(blank_builder.design.stages[0].components.size() == 1)
	assert(str(blank_builder.design.stages[0].components[0].id) == "crew_capsule")
	blank_builder._add_component("medium_tank", "free", false, 1, -1, Vector2(2.0, 0.0))
	assert(blank_builder.design.stages[0].components.size() == 2)
	blank_builder._add_component("vacuum_engine", "free", false, 1, -1, Vector2(0.0, -2.0))
	assert(blank_builder.design.stages[0].components.size() == 3)
	blank_builder._add_component("battery_pack", "free", false, 1, -1, Vector2.ZERO, "", "", true)
	var spawned_position: Array = blank_builder.design.stages[0].components[3].position_m
	assert(float(spawned_position[0]) > 2.0)
	assert(is_zero_approx(float(spawned_position[1])))
	blank_builder.free()
	var design := RocketDesign.create_default()
	var builder := RocketBuilder.new()
	builder.configure(design, 0)
	builder._build_interface()
	builder._refresh()
	assert(_find_label(builder, "VEHICLE BUILDER"))
	assert(builder._snap_selector.item_count == 2)
	assert(builder._snap_selector.get_item_text(0) == "Free")
	assert(builder._snap_selector.get_item_text(1) == "Parts")
	assert(builder._snap_selector.get_item_text(builder._snap_selector.selected) == "Free")
	assert(builder._canvas.snap_mode == "Off")
	assert(is_equal_approx(builder._canvas.rotation_snap_degrees, 15.0))
	builder._on_component_selected(0)
	var has_propellant_slider := false
	for inspector_child in builder._inspector.get_children():
		if inspector_child is HSlider:
			has_propellant_slider = true
	assert(has_propellant_slider)
	var fixed_dry_mass := RocketDesign.stage_total_dry_mass(builder.design.stages[0])
	var fixed_fuel_capacity := RocketDesign.stage_total_fuel_capacity(builder.design.stages[0])
	builder._update_component_property("initial_propellant_fraction", 0.25, false)
	assert(is_equal_approx(RocketDesign.stage_total_dry_mass(builder.design.stages[0]), fixed_dry_mass))
	assert(is_equal_approx(RocketDesign.stage_total_fuel_capacity(builder.design.stages[0]), fixed_fuel_capacity))
	var tank_nodes := builder._canvas._component_attachment_nodes(Rect2(0.0, 0.0, 100.0, 200.0), RocketAssembly.component_definition("heavy_tank"))
	var engine_nodes := builder._canvas._component_attachment_nodes(Rect2(0.0, 0.0, 100.0, 200.0), RocketAssembly.component_definition("heavy_engine"))
	assert(tank_nodes.size() == 6)
	assert(engine_nodes.size() == 1)
	assert(builder._canvas._has_matching_attachment_node(RocketAssembly.component_definition("heavy_engine"), Vector2.DOWN, "structural"))
	assert(not builder._canvas._has_matching_attachment_node(RocketAssembly.component_definition("heavy_engine"), Vector2.UP, "structural"))

	assert(builder._canvas._snap_position(Vector2(0.62, 0.62)) == Vector2(0.62, 0.62))
	assert(builder._parts_list.get_child_count() >= 14)
	builder._canvas.stage = {"components": [{}]}
	builder._canvas._component_rects = [{"index": 0, "rect": Rect2(100.0, 100.0, 50.0, 100.0), "attachment": "stack"}]
	var top_node: Dictionary = builder._canvas._find_attachment_target(Vector2(125.0, 101.0))
	assert(str(top_node.get("attachment", "")) == "stack")
	assert(int(top_node.get("insert_index", -1)) == 0)
	var rotated_rect := Rect2(100.0, 100.0, 40.0, 100.0)
	var rotated_item := {"index": 0, "rect": rotated_rect, "attachment": "stack", "center": rotated_rect.get_center(), "rotation": PI * 0.5}
	assert(not builder._canvas._rect_hit(rotated_item, Vector2(100.0, 100.0)))
	assert(builder._canvas._rect_hit(rotated_item, Vector2(120.0, 160.0)))
	var custom_nodes := builder._canvas._component_attachment_nodes(rotated_rect, {"rotation_deg": 90.0, "attachment_nodes": [{"id": "left_mount", "position": [-0.5, 0.0], "direction": [-1.0, 0.0]}]})
	assert(custom_nodes.size() == 1)
	assert(Vector2(custom_nodes[0].direction).is_equal_approx(Vector2(0.0, -1.0)))
	var rcs_definition := RocketAssembly.component_definition("rcs_thruster_block")
	rcs_definition["attachment"] = "side"
	assert(builder._canvas._rcs_mount_direction(Rect2(50.0, 100.0, 40.0, 80.0), rcs_definition, 200.0) == Vector2.RIGHT)
	assert(builder._canvas._rcs_mount_direction(Rect2(250.0, 100.0, 40.0, 80.0), rcs_definition, 200.0) == Vector2.LEFT)
	assert(builder._canvas._rcs_mount_direction(Rect2(100.0, 100.0, 40.0, 80.0), {}, 200.0) == Vector2.DOWN)
	var side_node: Dictionary = builder._canvas._find_attachment_target(Vector2(101.0, 150.0))
	assert(str(side_node.get("attachment", "")) == "side")
	assert(int(side_node.get("side", 0)) == -1)
	builder._canvas._component_rects = [{"index": 0, "rect": Rect2(100.0, 100.0, 50.0, 100.0), "attachment": "free"}]
	var moved_part_target: Dictionary = builder._canvas._find_attachment_target(Vector2(151.0, 150.0))
	assert(str(moved_part_target.get("attachment", "")) == "free")
	assert(str(moved_part_target.get("edge", "")) == "right")
	var moved_preview := builder._canvas._preview_position_for_target(Vector2(151.0, 150.0), moved_part_target, {"component": {"length_m": 2.0, "collision_radius_m": 0.5}})
	assert(moved_preview.x > 150.0)
	assert(is_equal_approx(moved_preview.y, 150.0))
	assert(builder._stage_list.get_child_count() == design.stages.size())
	assert(builder._payload_mass_input is Label)
	assert(builder._payload_mass_input.text.begins_with("PAYLOAD MASS"))
	assert(is_equal_approx(float(builder.design.payload_mass), float(design.get("payload_mass", 500.0))))
	var default_component_count: int = builder.design.stages[0].components.size()
	builder._add_component("medium_tank", "stack", true, 1, -1)
	var stage: Dictionary = builder.design.stages[0]
	assert(stage.components.size() == default_component_count + 1)
	assert(str(stage.components[1].id) == "medium_tank")
	builder._add_component("solid_booster_pair", "radial", true, -1, 1)
	stage = builder.design.stages[0]
	var radial_booster_uid := str(stage.components.back().get("part_uid", ""))
	var radial_booster_index := _find_component_index(stage, radial_booster_uid)
	assert(radial_booster_index >= 0)
	assert(bool(stage.components[radial_booster_index].mirror))
	assert(str(stage.components[radial_booster_index].attachment) == "radial")
	assert(int(stage.components[radial_booster_index].mount_index) == 1)
	assert(is_equal_approx(float(RocketDesign.stage_booster_stats(stage).dry_mass), float(RocketAssembly.component_definition("solid_booster_pair").dry_mass) * 2.0))
	assert(is_equal_approx(float(RocketDesign.stage_booster_stats(stage).fuel_capacity), float(RocketAssembly.component_definition("solid_booster_pair").solid_propellant_capacity) * 2.0))
	builder._update_component_property("mirror", false)
	stage = builder.design.stages[0]
	assert(not bool(stage.components[_find_component_index(stage, radial_booster_uid)].mirror))
	assert(is_equal_approx(float(RocketDesign.stage_booster_stats(stage).dry_mass), float(RocketAssembly.component_definition("solid_booster_pair").dry_mass)))
	builder._undo_change()
	stage = builder.design.stages[0]
	assert(bool(stage.components[_find_component_index(stage, radial_booster_uid)].mirror))
	builder._redo_change()
	stage = builder.design.stages[0]
	assert(not bool(stage.components[_find_component_index(stage, radial_booster_uid)].mirror))
	builder._on_component_moved(1, 0)
	stage = builder.design.stages[0]
	assert(str(stage.components[0].id) == "medium_tank")
	assert(int(stage.components[_find_component_index(stage, radial_booster_uid)].mount_index) == 0)
	builder._remove_selected_component()
	stage = builder.design.stages[0]
	assert(int(stage.components[_find_component_index(stage, radial_booster_uid)].mount_index) == 0)
	assert(RocketDesign.validation_errors(builder.design).is_empty())
	var stage_count: int = builder.design.stages.size()
	builder._duplicate_selected_stage()
	assert(builder.design.stages.size() == stage_count + 1)
	var moved_stage: Dictionary = builder.design.stages[1].duplicate(true)
	builder._move_stage(-1)
	assert(builder.design.stages[0] == moved_stage)
	builder._on_component_selected(2)
	builder._update_component_property("side", -1)
	assert(int(builder.design.stages[0].components[2].side) == -1)
	var part_count: int = builder.design.stages[0].components.size()
	builder._duplicate_selected_component()
	assert(builder.design.stages[0].components.size() == part_count + 1)
	var connected_design := RocketDesign.create_default()
	var connected_stage: Dictionary = RocketAssembly.ensure_stage_components(connected_design.stages[0])
	connected_design.stages[0] = connected_stage
	var connected_components: Array = connected_stage.components
	var parent_uid := str(connected_components[0].get("part_uid", ""))
	var graph_builder := RocketBuilder.new()
	graph_builder.configure(connected_design, 0)
	graph_builder._build_interface()
	graph_builder._refresh()
	graph_builder._add_component("battery_pack", "free", false, 1, -1, Vector2(0.0, 0.0), parent_uid, "right")
	var linked_component: Dictionary = graph_builder.design.stages[0].components.back()
	assert(str(linked_component.get("structural_parent_uid", "")) == parent_uid)
	assert(not str(RocketDesign.validation_errors(graph_builder.design)).contains("disconnected part"))
	var loose_design := RocketDesign.create_default()
	var loose_builder := RocketBuilder.new()
	loose_builder.configure(loose_design, 0)
	loose_builder._build_interface()
	loose_builder._refresh()
	loose_builder._add_component("battery_pack", "free", false, 1, -1, Vector2(0.0, 0.0))
	var loose_errors := RocketDesign.validation_errors(loose_builder.design)
	assert(str(loose_errors).contains("disconnected part"))
	graph_builder.free()
	loose_builder.free()
	var emitted_designs: Array[Dictionary] = []
	builder.design_changed.connect(func(updated: Dictionary): emitted_designs.append(updated))
	builder._emit_design()
	assert(not emitted_designs.is_empty())
	var side_design := RocketDesign.create_default()
	var side_base: Dictionary = RocketAssembly.ensure_stage_components(side_design.stages[0])
	var side_builder := RocketBuilder.new()
	side_builder.configure(side_design, 0)
	side_builder._build_interface()
	side_builder._refresh()
	side_builder._add_component("medium_tank", "side", true, 1, 0)
	var side_stage: Dictionary = side_builder.design.stages[0]
	var side_part_uid := str(side_stage.components.back().get("part_uid", ""))
	var side_part_index := _find_component_index(side_stage, side_part_uid)
	var side_part: Dictionary = side_stage.components[side_part_index]
	assert(str(side_part.attachment) == "side")
	assert(bool(side_part.mirror))
	assert(int(side_part.mount_index) == 0)
	assert(is_equal_approx(RocketDesign.stage_total_dry_mass(side_stage), RocketDesign.stage_total_dry_mass(side_base) + float(RocketAssembly.component_definition("medium_tank").dry_mass) * 2.0))
	assert(is_equal_approx(RocketDesign.stage_total_fuel_capacity(side_stage), RocketDesign.stage_total_fuel_capacity(side_base) + float(RocketAssembly.component_definition("medium_tank").fuel_capacity) * 2.0))
	side_builder._on_component_repositioned(side_part_index, "stack", 1, 0)
	side_stage = side_builder.design.stages[0]
	assert(str(side_stage.components[0].id) == "medium_tank")
	assert(str(side_stage.components[0].attachment) == "stack")
	side_builder._on_component_repositioned(0, "side", -1, 0)
	side_stage = side_builder.design.stages[0]
	assert(str(side_stage.components.back().attachment) == "side")
	assert(int(side_stage.components.back().mount_index) >= 0)
	var group_builder := RocketBuilder.new()
	group_builder.configure(RocketDesign.create_default(), 0)
	group_builder._build_interface()
	group_builder._refresh()
	group_builder._canvas.size = Vector2(800.0, 600.0)
	group_builder._canvas.selected_indices = [0]
	group_builder._canvas.selected_index = 0
	group_builder._canvas._component_rects = [
		{"index": 0, "rect": Rect2(100.0, 100.0, 40.0, 80.0), "attachment": "stack"},
		{"index": 1, "rect": Rect2(160.0, 100.0, 40.0, 80.0), "attachment": "stack"}
	]
	var multi_select_event := InputEventMouseButton.new()
	multi_select_event.button_index = MOUSE_BUTTON_LEFT
	multi_select_event.pressed = true
	multi_select_event.ctrl_pressed = true
	multi_select_event.position = Vector2(180.0, 140.0)
	group_builder._canvas._gui_input(multi_select_event)
	assert(group_builder._canvas.selected_indices.size() == 2)
	var zoom_anchor := Vector2(180.0, 240.0)
	var before_zoom := (zoom_anchor - group_builder._canvas.size * 0.5 - group_builder._canvas.view_offset) / group_builder._canvas.zoom
	group_builder._canvas._zoom_at(2.0, zoom_anchor)
	var after_zoom := (zoom_anchor - group_builder._canvas.size * 0.5 - group_builder._canvas.view_offset) / group_builder._canvas.zoom
	assert(before_zoom.is_equal_approx(after_zoom))
	var pan_offset_before := group_builder._canvas.view_offset
	var pan_start := InputEventMouseButton.new()
	pan_start.button_index = MOUSE_BUTTON_MIDDLE
	pan_start.pressed = true
	pan_start.position = Vector2(100.0, 100.0)
	group_builder._canvas._gui_input(pan_start)
	var pan_motion := InputEventMouseMotion.new()
	pan_motion.position = Vector2(145.0, 130.0)
	group_builder._canvas._gui_input(pan_motion)
	assert(group_builder._canvas.view_offset.distance_to(pan_offset_before + Vector2(45.0, 30.0)) < 0.01)
	var group_stage_before: Dictionary = group_builder.design.stages[0]
	group_builder._canvas.stage = {"components": group_stage_before.components}
	group_builder._canvas.design = group_builder.design
	group_builder._canvas.selected_stage_index = 0
	group_builder._canvas.selected_indices = [0, 1]
	group_builder._canvas._component_rects = [
		{"index": 0, "rect": Rect2(20.0, 20.0, 30.0, 50.0), "center": Vector2(35.0, 45.0), "rotation": 0.0, "component": group_stage_before.components[0], "stage_index": 0},
		{"index": 1, "rect": Rect2(60.0, 20.0, 30.0, 50.0), "center": Vector2(75.0, 45.0), "rotation": 0.0, "component": group_stage_before.components[1], "stage_index": 0}
	]
	var group_click := InputEventMouseButton.new()
	group_click.button_index = MOUSE_BUTTON_LEFT
	group_click.pressed = true
	group_click.position = Vector2(35.0, 45.0)
	group_builder._canvas._gui_input(group_click)
	assert(group_builder._canvas.selected_indices == [0, 1])
	var group_drag: Dictionary = group_builder._canvas._get_drag_data(Vector2(35.0, 45.0))
	assert(group_drag.get("indices", []).size() == 2)
	assert(group_stage_before.components.size() >= 2)
	group_builder._on_components_position_changed([0, 1], [Vector2(-2.0, 0.0), Vector2(2.0, 0.0)])
	var group_stage_after: Dictionary = group_builder.design.stages[0]
	assert(str(group_stage_after.components[0].attachment) == "free")
	assert(str(group_stage_after.components[1].attachment) == "free")
	assert(group_stage_after.components[0].position_m == [-2.0, 0.0])
	assert(group_stage_after.components[1].position_m == [2.0, 0.0])
	group_builder._on_components_group_rotated([0, 1], [Vector2(-3.0, 1.0), Vector2(3.0, -1.0)], [90.0, 90.0])
	var rotated_group_stage: Dictionary = group_builder.design.stages[0]
	assert(rotated_group_stage.components[0].position_m == [-3.0, 1.0])
	assert(rotated_group_stage.components[1].position_m == [3.0, -1.0])
	assert(is_equal_approx(float(rotated_group_stage.components[0].rotation_deg), 90.0))
	assert(is_equal_approx(float(rotated_group_stage.components[1].rotation_deg), 90.0))
	group_builder._duplicate_selected_stage()
	group_builder._on_canvas_stage_selected(1, 0)
	assert(group_builder.selected_stage_index == 1)
	assert(group_builder.selected_component_index == 0)
	group_builder.free()
	side_builder.free()
	builder.free()
	print("KSP-style vehicle assembly builder tests passed.")
	quit()
