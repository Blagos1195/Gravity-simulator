extends SceneTree

func _initialize() -> void:
	var planner_script := GDScript.new()
	planner_script.source_code = FileAccess.get_file_as_string("res://scripts/autopilot_planner.gd")
	var planner_error: Error = planner_script.reload()
	print("AUTOPILOT PLANNER RELOAD RESULT: ", planner_error)
	if planner_error != OK:
		quit(1)
		return
	var script := GDScript.new()
	script.source_code = FileAccess.get_file_as_string("res://scripts/simulation_view.gd")
	var error: Error = script.reload()
	print("SIMULATION VIEW RELOAD RESULT: ", error)
	quit(0 if error == OK else 1)
