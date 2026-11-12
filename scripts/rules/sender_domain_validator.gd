extends "res://scripts/rules/rule_validator.gd"
## Regla 1: el dominio del remitente debe ser exactamente el de la empresa.


func validate(request: Dictionary, context: Dictionary) -> Dictionary:
	var address := field(request, "sender_address").to_lower()
	var expected := String(context.get("company", {}).get("domain", "")).to_lower()
	var parts := address.split("@")
	if parts.size() != 2 or parts[0].is_empty() or parts[1].is_empty():
		return failed("REASON_SENDER_INVALID")
	if parts[1] != expected:
		return failed("REASON_SENDER_DOMAIN", {"found": parts[1], "expected": expected})
	return passed()
