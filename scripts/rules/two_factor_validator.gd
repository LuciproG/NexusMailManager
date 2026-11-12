extends "res://scripts/rules/rule_validator.gd"
## Regla 6: el código 2FA de la solicitud debe coincidir con el que muestra
## el documento "device_panel" (panel del dispositivo del empleado).


func validate(request: Dictionary, _context: Dictionary) -> Dictionary:
	var code := field(request, "twofa_code")
	var device_code := document_field(request, "device_panel", "code")
	if code.is_empty() or code != device_code:
		return failed("REASON_TWOFA_MISMATCH")
	return passed()
