extends "res://scripts/rules/rule_validator.gd"
## Regla opcional: el programa debe estar en la lista de software aprobado
## (references.json) y el hash del archivo debe coincidir con el de la lista.


func validate(request: Dictionary, context: Dictionary) -> Dictionary:
	var software := field(request, "software_name")
	var file_hash := field(request, "file_hash").to_lower()
	for entry in context.get("references", {}).get("approved_software", []):
		if String(entry.get("name", "")) != software:
			continue
		if String(entry.get("sha256", "")).to_lower() == file_hash:
			return passed()
		return failed("REASON_HASH_MISMATCH")
	return failed("REASON_SOFTWARE_NOT_APPROVED", {"software": software})
