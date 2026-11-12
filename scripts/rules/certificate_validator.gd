extends "res://scripts/rules/rule_validator.gd"
## Regla 5: el certificado debe venir de un emisor de confianza, estar vigente
## en la fecha del día y estar emitido para el dominio del sitio.
## Las fechas usan el formato AAAA-MM-DD, que se puede comparar como texto.


func validate(request: Dictionary, context: Dictionary) -> Dictionary:
	var site := field(request, "site_domain").to_lower()
	var issued_to := field(request, "cert_issued_to").to_lower()
	var issuer := field(request, "cert_issuer")
	var valid_from := field(request, "cert_valid_from")
	var valid_to := field(request, "cert_valid_to")
	var today := String(context.get("date", ""))

	var trusted: Array = context.get("references", {}).get("trusted_issuers", [])
	if not trusted.has(issuer):
		return failed("REASON_CERT_ISSUER", {"issuer": issuer})
	if today < valid_from:
		return failed("REASON_CERT_NOT_YET", {"date": valid_from})
	if today > valid_to:
		return failed("REASON_CERT_EXPIRED", {"date": valid_to})
	if not _matches_domain(issued_to, site):
		return failed("REASON_CERT_DOMAIN", {"issued_to": issued_to, "site": site})
	return passed()


## Admite coincidencia exacta o comodín de un nivel ("*.dominio").
func _matches_domain(issued_to: String, site: String) -> bool:
	if issued_to == site:
		return true
	if issued_to.begins_with("*."):
		var suffix := issued_to.substr(1)
		if site.ends_with(suffix):
			var prefix := site.substr(0, site.length() - suffix.length())
			return not prefix.is_empty() and not prefix.contains(".")
	return false
