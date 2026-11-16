extends "res://scripts/rules/rule_validator.gd"
## Día 4: cada archivo adjunto debe tener una extensión aprobada.
## Un correo sin archivos sigue sujeto a las demás reglas del día.


func validate(request: Dictionary, _context: Dictionary) -> Dictionary:
	var approved: Array = param("approved_extensions", [])
	for document in request.get("documents", []):
		var file_name := ""
		for entry in document.get("fields", []):
			if entry.get("key", "") == "file_name":
				file_name = str(entry.get("value", ""))
		var extension := "." + file_name.get_extension().to_lower()
		if file_name.get_basename().is_empty() or not approved.has(extension):
			return failed("REASON_FILE_EXTENSION", {"file": file_name})
	return passed()
