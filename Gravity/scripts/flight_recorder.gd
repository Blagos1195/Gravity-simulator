extends RefCounted
class_name FlightRecorder

const SAMPLE_INTERVAL_SECONDS := 10.0
const MAX_SAMPLES := 2400
const MAX_EVENTS := 200

var samples: Array[Dictionary] = []
var events: Array[Dictionary] = []
var next_sample_time := -INF
var last_stage_index := -1
var terminal_event_recorded := false
var has_launched := false

func reset() -> void:
	samples.clear()
	events.clear()
	next_sample_time = -INF
	last_stage_index = -1
	terminal_event_recorded = false
	has_launched = false

func sample_due(sim_time: float, terminal: bool = false) -> bool:
	return is_finite(sim_time) and (sim_time >= next_sample_time or (terminal and not terminal_event_recorded))

func record_sample(sample: Dictionary) -> void:
	var sim_time := float(sample.get("sim_time", NAN))
	if not is_finite(sim_time):
		push_error("Flight recorder rejected a sample with non-finite simulation time.")
		return
	samples.append(sample.duplicate(true))
	if samples.size() > MAX_SAMPLES:
		samples.pop_front()
	next_sample_time = sim_time + SAMPLE_INTERVAL_SECONDS
	if str(sample.get("flight_state", "")) == "IN FLIGHT" and not has_launched:
		has_launched = true
		record_event(sim_time, "FLIGHT START", str(sample.get("body_name", "")))
	var stage_index := int(sample.get("stage_index", -1))
	if last_stage_index >= 0 and stage_index != last_stage_index:
		record_event(sim_time, "STAGE SEPARATION", "Stage %d" % (last_stage_index + 1))
	last_stage_index = stage_index
	var flight_state := str(sample.get("flight_state", ""))
	var terminal := bool(sample.get("terminal", false))
	if not terminal_event_recorded and terminal:
		record_event(sim_time, flight_state, str(sample.get("body_name", "")))
		terminal_event_recorded = true

func record_event(sim_time: float, event_name: String, details: String = "") -> void:
	if not is_finite(sim_time) or event_name.is_empty():
		push_error("Flight recorder rejected an invalid event.")
		return
	events.append({"sim_time": sim_time, "event": event_name, "details": details})
	if events.size() > MAX_EVENTS:
		events.pop_front()

func summary() -> Dictionary:
	var result := {
		"sample_count": samples.size(),
		"event_count": events.size(),
		"duration_seconds": 0.0,
		"maximum_altitude_m": 0.0,
		"maximum_speed_m_s": 0.0,
		"maximum_dynamic_pressure_pa": 0.0,
		"maximum_heat_flux_mw": 0.0,
		"outcome": "NO FLIGHT DATA"
	}
	if samples.is_empty():
		return result
	var first_time := float(samples[0].get("sim_time", 0.0))
	var latest_time := first_time
	for sample in samples:
		latest_time = maxf(latest_time, float(sample.get("sim_time", latest_time)))
		result["maximum_altitude_m"] = maxf(float(result.maximum_altitude_m), float(sample.get("altitude_m", 0.0)))
		result["maximum_speed_m_s"] = maxf(float(result.maximum_speed_m_s), float(sample.get("speed_m_s", 0.0)))
		result["maximum_dynamic_pressure_pa"] = maxf(float(result.maximum_dynamic_pressure_pa), float(sample.get("dynamic_pressure_pa", 0.0)))
		result["maximum_heat_flux_mw"] = maxf(float(result.maximum_heat_flux_mw), float(sample.get("heat_flux_mw", 0.0)))
		var flight_state := str(sample.get("flight_state", ""))
		if bool(sample.get("terminal", false)):
			result["outcome"] = flight_state
	result["duration_seconds"] = maxf(0.0, latest_time - first_time)
	if str(result.outcome) == "NO FLIGHT DATA":
		result["outcome"] = "IN PROGRESS"
	return result

func to_csv() -> String:
	var rows: Array[Dictionary] = []
	for sample in samples:
		var row := sample.duplicate(true)
		row["row_type"] = "SAMPLE"
		rows.append(row)
	for event in events:
		rows.append({
			"row_type": "EVENT",
			"sim_time": event.get("sim_time", 0.0),
			"event": event.get("event", ""),
			"details": event.get("details", "")
		})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.get("sim_time", 0.0)) < float(b.get("sim_time", 0.0))
	)
	var lines := PackedStringArray([
		"row_type,sim_time,elapsed_time,position_x_m,position_y_m,body,flight_state,autopilot_phase,altitude_m,speed_m_s,radial_speed_m_s,periapsis_altitude_m,apoapsis_altitude_m,fuel_kg,throttle,stage_index,dynamic_pressure_pa,heat_flux_mw,event,details"
	])
	for row in rows:
		lines.append(",".join([
			_csv_value(str(row.get("row_type", ""))),
			str(float(row.get("sim_time", 0.0))),
			str(float(row.get("elapsed_time", 0.0))),
			str(float(row.get("position_x_m", 0.0))),
			str(float(row.get("position_y_m", 0.0))),
			_csv_value(str(row.get("body_name", ""))),
			_csv_value(str(row.get("flight_state", ""))),
			_csv_value(str(row.get("autopilot_phase", ""))),
			str(float(row.get("altitude_m", 0.0))),
			str(float(row.get("speed_m_s", 0.0))),
			str(float(row.get("radial_speed_m_s", 0.0))),
			str(float(row.get("periapsis_altitude_m", 0.0))),
			str(float(row.get("apoapsis_altitude_m", 0.0))),
			str(float(row.get("fuel_kg", 0.0))),
			str(float(row.get("throttle", 0.0))),
			str(int(row.get("stage_index", -1))),
			str(float(row.get("dynamic_pressure_pa", 0.0))),
			str(float(row.get("heat_flux_mw", 0.0))),
			_csv_value(str(row.get("event", ""))),
			_csv_value(str(row.get("details", "")))
		]))
	return "\n".join(lines) + "\n"

func save_csv(path: String) -> Error:
	if path.strip_edges().is_empty():
		push_error("Flight recorder CSV export needs a destination path.")
		return ERR_INVALID_PARAMETER
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Could not export flight recorder CSV to %s: %s" % [path, error_string(FileAccess.get_open_error())])
		return FileAccess.get_open_error()
	file.store_string(to_csv())
	var error := file.get_error()
	file.close()
	if error != OK:
		push_error("Could not finish writing flight recorder CSV to %s: %s" % [path, error_string(error)])
	return error

func _csv_value(value: String) -> String:
	return "\"" + value.replace("\"", "\"\"") + "\""
