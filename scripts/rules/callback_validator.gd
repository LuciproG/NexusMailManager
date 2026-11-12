extends "res://scripts/rules/rule_validator.gd"
## Regla 7: una llamada solo se permite si, al devolverla al número del
## directorio, la persona confirma la solicitud. La solicitud trae una
## verificación en "verifications" con "confirms": true o false.


func validate(request: Dictionary, _context: Dictionary) -> Dictionary:
	var verification_id := String(param("verification_id", "callback"))
	for verification in request.get("verifications", []):
		if verification.get("id", "") == verification_id and verification.get("confirms", false) == true:
			return passed()
	return failed("REASON_CALLBACK_DENIED")
