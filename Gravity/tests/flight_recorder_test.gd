extends SceneTree

const FlightRecorder = preload("res://scripts/flight_recorder.gd")

func _initialize() -> void:
	var recorder = FlightRecorder.new()
	assert(recorder.sample_due(0.0))
	recorder.record_sample({
		"sim_time": 0.0,
		"body_name": "Earth",
		"flight_state": "READY",
		"stage_index": 0,
		"altitude_m": 0.0
	})
	assert(not recorder.sample_due(9.9))
	assert(recorder.sample_due(10.0))
	recorder.record_sample({
		"sim_time": 10.0,
		"elapsed_time": 10.0,
		"position_x_m": 1000.0,
		"position_y_m": 2000.0,
		"body_name": "Earth",
		"flight_state": "IN FLIGHT",
		"autopilot_phase": "ASCENT",
		"stage_index": 0,
		"altitude_m": 12000.0,
		"speed_m_s": 850.0,
		"dynamic_pressure_pa": 18000.0,
		"heat_flux_mw": 0.2
	})
	assert(recorder.sample_due(11.0, true))
	recorder.record_sample({
		"sim_time": 20.0,
		"elapsed_time": 20.0,
		"position_x_m": 1200.0,
		"position_y_m": 2400.0,
		"body_name": "Mars, surface",
		"flight_state": "CRASHED",
		"autopilot_phase": "COMPLETE",
		"terminal": true,
		"stage_index": 1,
		"altitude_m": 300.0,
		"speed_m_s": 4200.0,
		"dynamic_pressure_pa": 300.0,
		"heat_flux_mw": 3.4
	})
	assert(not recorder.sample_due(21.0, true))
	var summary: Dictionary = recorder.summary()
	assert(int(summary.sample_count) == 3)
	assert(int(summary.event_count) == 3)
	assert(str(summary.outcome) == "CRASHED")
	assert(is_equal_approx(float(summary.duration_seconds), 20.0))
	assert(is_equal_approx(float(summary.maximum_altitude_m), 12000.0))
	assert(is_equal_approx(float(summary.maximum_speed_m_s), 4200.0))
	var csv: String = recorder.to_csv()
	assert(csv.begins_with("row_type,sim_time,elapsed_time,position_x_m,position_y_m,body,flight_state,autopilot_phase"))
	assert(csv.contains("\"Mars, surface\""))
	assert(csv.contains("\"FLIGHT START\""))
	assert(csv.contains("\"STAGE SEPARATION\""))
	assert(csv.contains("\"CRASHED\""))
	var export_path := "user://flight_recorder_test.csv"
	assert(recorder.save_csv(export_path) == OK)
	var exported := FileAccess.open(export_path, FileAccess.READ)
	assert(exported != null)
	assert(exported.get_as_text() == csv)
	exported.close()
	assert(DirAccess.remove_absolute(ProjectSettings.globalize_path(export_path)) == OK)
	print("Flight recorder sampling, event and CSV tests passed.")
	quit()
