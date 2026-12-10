extends SceneTree

const Main = preload("res://scripts/main.gd")
const RocketDesign = preload("res://scripts/rocket_design.gd")
const RocketAssembly = preload("res://scripts/rocket_assembly.gd")

func _initialize() -> void:
	var main := Main.new()
	main.size = Vector2(1440.0, 900.0)
	root.add_child(main)
	await process_frame
	main.rocket_design = RocketAssembly.add_preset_hardware(RocketDesign.create_default())
	main._start_flight()
	await process_frame
	assert(main.mode == "flight")
	assert(is_instance_valid(main.flight_hud_top))
	assert(is_instance_valid(main.flight_hud_right_panel))
	assert(main.flight_hud_right_scroll.get_parent() == main.flight_hud_right_panel)
	assert(main.flight_hud_right_panel.size.x > 0.0 and main.flight_hud_right_panel.size.y > 0.0)
	assert(main.flight_hud_top.size.x > 0.0 and main.flight_hud_top.size.y > 0.0)
	var debrief_button := _find_button(main.hud_root, "FLIGHT RECORDER / DEBRIEF")
	assert(is_instance_valid(debrief_button))
	assert(is_instance_valid(_find_button(main.hud_root, "EXPORT FLIGHT DATA  [CSV]")))
	debrief_button.pressed.emit()
	await process_frame
	var debrief_window := _find_debrief_window(main)
	assert(is_instance_valid(debrief_window))
	assert(_find_button(debrief_window, "PLAYBACK") != null)
	debrief_window.queue_free()
	main.size = Vector2(720.0, 540.0)
	main._layout_flight_hud()
	assert(not main.flight_hud_bottom.visible)
	assert(main.flight_hud_right_panel.anchor_top == 1.0)
	main.size = Vector2(1440.0, 900.0)
	main._layout_flight_hud()
	assert(main.flight_hud_bottom.visible)
	main.queue_free()
	await process_frame
	print("Flight HUD layout tests passed.")
	quit()

func _find_button(node: Node, button_text: String) -> Button:
	if node is Button and (node as Button).text == button_text:
		return node
	for child in node.get_children():
		var found := _find_button(child, button_text)
		if found != null:
			return found
	return null

func _find_debrief_window(node: Node) -> Window:
	for child in node.get_children():
		if child is Window and child.title.begins_with("FLIGHT DEBRIEF"):
			return child
		var found := _find_debrief_window(child)
		if found != null:
			return found
	return null
