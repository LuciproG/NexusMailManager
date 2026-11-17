extends "res://scripts/rules/sender_domain_validator.gd"
## Regla única: dominio oficial y dirección completa registrada desde el Día 1.


func validate(request: Dictionary, context: Dictionary) -> Dictionary:
	var domain_result := super.validate(request, context)
	if not domain_result.ok:
		return domain_result
	var address := field(request, "sender_address").to_lower()
	for employee in context.get("employees", {}).values():
		if not address.is_empty() and address == String(employee.get("email", "")).to_lower():
			return passed()
	return failed("REASON_SENDER_IDENTITY")
