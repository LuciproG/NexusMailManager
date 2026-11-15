extends "res://scripts/rules/rule_validator.gd"
## Comprueba la clave ficticia del correo contra la ficha del remitente.

func validate(request: Dictionary, context: Dictionary) -> Dictionary:
	var employee_id := field(request, "employee_id")
	var employees: Dictionary = context.get("employees", {})
	if not employees.has(employee_id):
		return failed("REASON_UNKNOWN_EMPLOYEE", {"employee_id": employee_id})
	var employee: Dictionary = employees[employee_id]
	var address := field(request, "sender_address").strip_edges().to_lower()
	if address != String(employee.get("email", "")).to_lower():
		return failed("REASON_MAIL_IDENTITY")
	var expected := String(employee.get("mail_key", ""))
	if expected.is_empty() or field(request, "mail_key") != expected:
		return failed("REASON_MAIL_KEY")
	return passed()
