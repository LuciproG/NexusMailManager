extends "res://tests/test_suite.gd"
## Comprueba que los datos JSON y el archivo de traducción son coherentes.

const Loc := preload("res://scripts/core/loc.gd")

var _keys: Dictionary = {}
var _key_pattern := RegEx.new()


func _load_keys() -> void:
	if not _keys.is_empty():
		return
	_key_pattern.compile("^[A-Z][A-Z0-9]*(_[A-Z0-9]+)+$")
	for translation in Loc.build_translations(Loc.TRANSLATION_FILE):
		if translation.locale == Loc.DEFAULT_LOCALE:
			for key in translation.get_message_list():
				_keys[String(key)] = true


## Revisa cualquier texto con forma de clave (MAYUSCULAS_CON_GUIONES) dentro de un dato.
func _check_keys_in(value: Variant, origin: String) -> void:
	if value is Dictionary:
		for key in value:
			_check_keys_in(value[key], "%s.%s" % [origin, key])
	elif value is Array:
		for index in value.size():
			_check_keys_in(value[index], "%s[%d]" % [origin, index])
	elif value is String and _key_pattern.search(value) != null:
		check(_keys.has(value), "Falta la traducción de '%s' usada en %s" % [value, origin])


func test_translations_load() -> void:
	_load_keys()
	check(_keys.size() > 50, "El archivo de traducción tiene claves en español")
	check(_keys.has("GAME_TITLE"), "Existe el título del juego")


func test_data_text_keys_exist() -> void:
	_load_keys()
	_check_keys_in(data["config"], "game_config.json")
	_check_keys_in(data["rule_list"], "rules.json")
	_check_keys_in(data["request_types"], "request_types.json")
	_check_keys_in(data["employee_list"], "employees.json")
	_check_keys_in(data["references"].get("sections", []), "references.json")
	for day in data["days"]:
		_check_keys_in(day, "día %s" % str(day.get("id", "?")))


func test_code_text_keys_exist() -> void:
	_load_keys()
	var pattern := RegEx.new()
	pattern.compile("\"([A-Z][A-Z0-9]*(?:_[A-Z0-9]+)+)\"")
	for folder in ["res://scripts/core/", "res://scripts/rules/", "res://scripts/ui/"]:
		for file_name in DirAccess.get_files_at(folder):
			if not file_name.ends_with(".gd"):
				continue
			var source := FileAccess.get_file_as_string(folder + file_name)
			for found in pattern.search_all(source):
				var key := found.get_string(1)
				check(_keys.has(key), "Falta la traducción de '%s' usada en %s" % [key, file_name])


func test_rules_have_validators() -> void:
	check_equal(data["rule_list"].size(), 9, "Hay nueve reglas registradas")
	for rule in data["rule_list"]:
		var validator := GameSession.create_validator(rule)
		check(validator != null, "La regla '%s' carga su validador" % rule["id"])
		check(not rule.get("applies_to", []).is_empty(), "La regla '%s' indica a qué solicitudes se aplica" % rule["id"])
		for type_name in rule.get("applies_to", []):
			check(data["request_types"].has(type_name), "El tipo '%s' de la regla '%s' existe" % [type_name, rule["id"]])


func test_days_are_consistent() -> void:
	check(data["days"].size() >= 3, "Están los Días 1 a 3")
	var seen_ids := {}
	var seen_rules := {}
	for index in data["days"].size():
		var day: Dictionary = data["days"][index]
		check_equal(int(day.get("id", 0)), index + 1, "Los días están en orden")
		check(not day.get("requests", []).is_empty(), "El día %d tiene solicitudes" % (index + 1))
		for rule_id in day.get("new_rules", []):
			check(data["rules"].has(rule_id), "La regla '%s' del día %d existe" % [rule_id, index + 1])
			check(not seen_rules.has(rule_id), "La regla '%s' se presenta una sola vez" % rule_id)
			seen_rules[rule_id] = true
		for request in _all_requests(day):
			var request_id := String(request.get("id", ""))
			check(not request_id.is_empty() and not seen_ids.has(request_id), "Id de solicitud único: '%s'" % request_id)
			seen_ids[request_id] = true
			check(data["request_types"].has(request.get("type", "")), "La solicitud '%s' tiene un tipo conocido" % request_id)
			var type_info: Dictionary = data["request_types"].get(request.get("type", ""), {})
			for field_info in type_info.get("fields", []):
				check(field_info.get("optional", false) or request.get("fields", {}).has(field_info["key"]), "La solicitud '%s' tiene el campo '%s'" % [request_id, field_info["key"]])


## El campo opcional "expected" permite a quien escribe contenido confirmar
## que los validadores llegan a la decisión que tenía en mente.
func test_expected_decisions_match_validators() -> void:
	for index in data["days"].size():
		var session := GameSession.new(data, index)
		var allowed := 0
		var blocked := 0
		for request in _all_requests(data["days"][index]):
			var should_allow: bool = session.evaluate(request)["should_allow"]
			if should_allow:
				allowed += 1
			else:
				blocked += 1
			if request.has("expected"):
				check_equal("allow" if should_allow else "block", request["expected"], "Decisión de la solicitud '%s'" % request["id"])
		check(allowed > 0 and blocked > 0, "El día %d mezcla solicitudes legítimas y amenazas" % (index + 1))


func test_new_rule_is_used_each_day() -> void:
	for index in data["days"].size():
		var day: Dictionary = data["days"][index]
		for rule_id in day.get("new_rules", []):
			var used := false
			for request in _all_requests(day):
				if data["rules"][rule_id]["applies_to"].has(request["type"]):
					used = true
			check(used, "El día %d tiene solicitudes para su regla nueva '%s'" % [index + 1, rule_id])


func test_employees_are_complete() -> void:
	var domain: String = data["company"]["domain"]
	for employee in data["employee_list"]:
		for key in ["id", "name", "role", "department", "email", "phone", "locations", "shift_start", "shift_end"]:
			check(employee.has(key), "El empleado '%s' tiene '%s'" % [employee.get("id", "?"), key])
		check(String(employee.get("email", "")).ends_with("@" + domain), "El correo de '%s' usa el dominio oficial" % employee.get("id", "?"))


func _all_requests(day: Dictionary) -> Array:
	var requests: Array = []
	for request in day.requests:
		requests.append(request)
		requests.append_array(request.get("variants", []))
	return requests
