extends RefCounted
## Interfaz común de los validadores de reglas.
##
## Para crear una regla nueva:
## 1. Crea un script que extienda este archivo y sobrescriba validate().
## 2. Regístralo en res://data/rules.json con su id, tipos de solicitud y textos.
## 3. Añade el id de la regla a "new_rules" en el día donde empieza a regir.
##
## validate() recibe la solicitud y un contexto con: company, employees
## (por código), references, config y date. Debe devolver passed() o failed().

var rule: Dictionary = {}


## Recibe la definición de la regla tal como está en rules.json.
func setup(rule_definition: Dictionary) -> void:
	rule = rule_definition


## Indica si la regla se aplica a esta solicitud. Por defecto usa "applies_to".
func applies_to(request: Dictionary) -> bool:
	return rule.get("applies_to", []).has(request.get("type", ""))


## Devuelve passed() si la solicitud cumple la regla o failed(...) si no.
func validate(_request: Dictionary, _context: Dictionary) -> Dictionary:
	return passed()


func passed() -> Dictionary:
	return {"ok": true, "reason": "", "args": {}}


## reason_key es una clave de traducción; args llena sus marcadores {nombre}.
func failed(reason_key: String, args: Dictionary = {}) -> Dictionary:
	return {"ok": false, "reason": reason_key, "args": args}


## Lee un parámetro opcional definido en "params" dentro de rules.json.
func param(param_name: String, default_value: Variant = null) -> Variant:
	return rule.get("params", {}).get(param_name, default_value)


## Lee un campo de la solicitud como texto.
func field(request: Dictionary, key: String) -> String:
	return str(request.get("fields", {}).get(key, "")).strip_edges()


## Lee el valor de un campo dentro de un documento adjunto de la solicitud.
func document_field(request: Dictionary, document_id: String, key: String) -> String:
	for document in request.get("documents", []):
		if document.get("id", "") != document_id:
			continue
		for entry in document.get("fields", []):
			if entry.get("key", "") == key:
				return str(entry.get("value", "")).strip_edges()
	return ""
