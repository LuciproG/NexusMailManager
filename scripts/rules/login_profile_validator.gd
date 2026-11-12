extends "res://scripts/rules/rule_validator.gd"
## Regla 3: la ubicación y la hora del inicio de sesión deben coincidir
## con el perfil del empleado en el directorio.

const TimeTools := preload("res://scripts/core/time_tools.gd")


func validate(request: Dictionary, context: Dictionary) -> Dictionary:
	var employee_id := field(request, "employee_id")
	var employees: Dictionary = context.get("employees", {})
	if not employees.has(employee_id):
		return failed("REASON_UNKNOWN_EMPLOYEE", {"employee_id": employee_id})
	var employee: Dictionary = employees[employee_id]

	var location := field(request, "location")
	var allowed_locations: Array = employee.get("locations", [])
	if not allowed_locations.has(location):
		return failed("REASON_LOGIN_LOCATION", {"found": location, "expected": ", ".join(PackedStringArray(allowed_locations))})

	var time_text := field(request, "time")
	var time_minutes := TimeTools.parse_minutes(time_text)
	var start_text := String(employee.get("shift_start", "00:00"))
	var end_text := String(employee.get("shift_end", "23:59"))
	if time_minutes < 0:
		return failed("REASON_LOGIN_TIME_INVALID")
	if not TimeTools.in_shift(time_minutes, TimeTools.parse_minutes(start_text), TimeTools.parse_minutes(end_text)):
		return failed("REASON_LOGIN_TIME", {"found": time_text, "start": start_text, "end": end_text})
	return passed()
