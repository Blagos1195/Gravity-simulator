extends SceneTree

const Main = preload("res://scripts/main.gd")
const RocketDesign = preload("res://scripts/rocket_design.gd")

func _initialize() -> void:
	var main := Main.new()
	main.size = Vector2(1280.0, 720.0)
	root.add_child(main)
	await process_frame
	main.rocket_design = RocketDesign.create_default()
	main._show_vehicle_editor()
	await process_frame
	assert(main.mode == "editor")
	assert(is_instance_valid(main.active_builder))
	assert(_find_label(main.active_builder, "VEHICLE BUILDER"))
	assert(main.active_builder._undo_button.disabled)
	assert(main.active_builder._redo_button.disabled)
	var payload_mass_label: Label = main.active_builder._payload_mass_input
	assert(is_instance_valid(payload_mass_label))
	assert(payload_mass_label.text.begins_with("PAYLOAD MASS"))
	assert(is_equal_approx(float(main.rocket_design.payload_mass), 500.0))
	for button_text in ["PRESETS", "EDIT PAYLOAD DETAILS", "SAVE", "LOAD", "LAUNCH", "BACK"]:
		assert(is_instance_valid(_find_button(main.active_builder, button_text)))
	main.active_builder._show_preset_dialog()
	await process_frame
	var preset_window: Window
	for child in main.active_builder.get_children():
		if child is Window and child.title == "LOAD VEHICLE PRESET":
			preset_window = child
			break
	assert(preset_window != null)
	var load_preset_button := _find_button(preset_window, "LOAD PRESET")
	assert(load_preset_button != null)
	load_preset_button.pressed.emit()
	await process_frame
	assert(main.active_builder.design.stages.size() > 0)
	assert(main.active_builder._payload_mass_input.text.begins_with("PAYLOAD MASS"))
	main.active_builder._search_input.text_changed.emit("no-part-has-this-name")
	await process_frame
	assert(_find_label(main.active_builder, "No parts match this search. Try another term or category."))
	print("Replacement vehicle builder integration tests passed.")
	main.active_builder.free()
	main.queue_free()
	await process_frame
	quit()


func _find_label(node: Node, expected_text: String) -> bool:
	if node is Label and node.text == expected_text:
		return true
	for child in node.get_children():
		if _find_label(child, expected_text):
			return true
	return false


func _find_button(node: Node, button_text: String) -> Button:
	if node is Button and node.text == button_text:
		return node
	for child in node.get_children():
		var found := _find_button(child, button_text)
		if found != null:
			return found
	return null
