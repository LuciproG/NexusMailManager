extends "res://tests/test_suite.gd"
## Comprueba que los datos JSON y el archivo de traducción son coherentes.

const Loc := preload("res://scripts/core/loc.gd")

var _keys: Dictionary = {}
var _key_pattern := RegEx.new()


func test_directory_address_variants_start_on_day_one() -> void:
	for index in data.days.size():
		var session := GameSession.new(data, index)
		var addresses := {}
		for template in data.days[index].requests:
			for variant in template.get("variants", []):
				if String(variant.id).contains("_identity_v"):
					check(template.get("follow_ups", []).is_empty(), "Las variantes no sustituyen cadenas de seguimiento")
		for request in _all_requests(data.days[index]):
			if not String(request.id).contains("_identity_v"):
				continue
			addresses[request.fields.sender_address] = true
			expect_pass("sender_domain", request, "La imitación conserva el dominio oficial")
			expect_fail("sender_identity", request, "REASON_SENDER_IDENTITY", "La dirección no figura en el directorio")
			check(not session.evaluate(request).should_allow, "La identidad falsa se bloquea desde el Día 1")
			check(not GameSession.new(data, 0).evaluate(request).should_allow, "El Día 1 rechaza la identidad falsa")
			var corrected: Dictionary = request.duplicate(true)
			for employee in data.employee_list:
				if employee.name == request.fields.sender_name:
					corrected.fields.sender_address = employee.email
			check(session.evaluate(corrected).should_allow, "Corregir solo la dirección permite el correo: las demás políticas se cumplen")
		check_equal(addresses.size(), 10, "Diez direcciones falsas diferentes en el Día %d" % (index + 1))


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
	check_equal(data["rule_list"].size(), 10, "Hay diez reglas registradas")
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


## Todas las solicitudes de un día: originales, variantes, correos de eventos
## y correos de seguimiento, por anidados que estén.
func _all_requests(day: Dictionary) -> Array:
	var requests: Array = []
	for request in day.requests:
		_collect(request, requests)
	for event in day.get("events", []):
		for request in event.get("requests", []):
			_collect(request, requests)
	return requests


func _collect(request: Dictionary, requests: Array) -> void:
	requests.append(request)
	for variant in request.get("variants", []):
		_collect(variant, requests)
	for follow_up in request.get("follow_ups", []):
		_collect(follow_up.get("request", {}), requests)


## Referencias: cada regla declara qué listas necesita y la pestaña solo
## aparece si alguna regla activa las pide.
func test_references_follow_active_rules() -> void:
	var sources := {}
	for section in data["references"].get("sections", []):
		check(not section.has("min_day"), "La sección '%s' no depende del número de día" % section.get("title", ""))
		sources[section.get("source", "")] = true
	for rule in data["rule_list"]:
		for source in rule.get("references", []):
			check(sources.has(source) and data["references"].has(source), "La lista '%s' de la regla '%s' existe" % [source, rule["id"]])
	for index in data["days"].size():
		var needed: Array = GameSession.needed_reference_sources(GameSession.collect_active_rules(data, index))
		check(needed.is_empty(), "Día %d: las reglas actuales no necesitan referencias" % (index + 1))
	check(GameSession.needed_reference_sources([data["rules"]["file_extension"]]).is_empty(), "Las extensiones de adjuntos no activan hashes ni certificados")
	var with_hash: Array = GameSession.needed_reference_sources([data["rules"]["file_extension"], data["rules"]["file_hash"]])
	check_equal(with_hash, ["approved_software"], "La regla opcional de hashes pide solo el software aprobado")
	var with_both: Array = GameSession.needed_reference_sources([data["rules"]["certificate"], data["rules"]["file_hash"], data["rules"]["certificate"]])
	check_equal(with_both.size(), 2, "Hashes y certificados piden sus dos listas sin repetir")


## Códigos de empleado NX-: el directorio y todas las solicitudes usan el
## nuevo prefijo; los códigos inexistentes a propósito siguen sin existir.
func test_employee_codes_use_nx_prefix() -> void:
	var intentional_unknown := ["NX-1042", "NX-1099"]
	var numbers := {}
	for employee in data["employee_list"]:
		var code: String = employee["id"]
		check(code.begins_with("NX-") and code.trim_prefix("NX-").is_valid_int(), "Código de empleado con prefijo NX-: '%s'" % code)
		check(code != employee.get("mail_key", ""), "El código de '%s' no coincide con su clave de correo" % code)
		numbers[code.trim_prefix("NX-")] = true
	check_equal(numbers.size(), data["employee_list"].size(), "Los números de empleado no se repiten")
	check(data["employees"].has(data["company"]["supervisor_id"]), "El supervisor existe en el directorio")
	var all_text := ""
	for index in data["days"].size():
		all_text += JSON.stringify(data["days"][index])
		for request in _all_requests(data["days"][index]):
			var code := str(request.get("fields", {}).get("employee_id", ""))
			if code.is_empty():
				continue
			check(code.begins_with("NX-"), "La solicitud '%s' usa un código NX-" % request["id"])
			check(data["employees"].has(code) or intentional_unknown.has(code), "La solicitud '%s' apunta a un empleado conocido o a un código falso intencional" % request["id"])
	all_text += JSON.stringify(data["employee_list"]) + JSON.stringify(data["company"])
	check(not all_text.contains("\"BL-"), "No quedan códigos BL- en los datos activos")
	for code in intentional_unknown:
		check(not data["employees"].has(code), "'%s' sigue siendo un empleado inexistente" % code)


func test_events_are_well_formed() -> void:
	for index in data["days"].size():
		var day: Dictionary = data["days"][index]
		var events: Array = day.get("events", [])
		if events.is_empty():
			continue
		check(int(day.get("event_count", 0)) > 0 and int(day.get("event_count", 0)) <= events.size(), "Día %d: 'event_count' válido" % (index + 1))
		var ids := {}
		for event in events:
			check(not ids.has(event.get("id", "")), "Día %d: id de evento único '%s'" % [index + 1, event.get("id", "")])
			ids[event.get("id", "")] = true
			check(event.get("placement", "burst") in ["burst", "spread"], "El evento '%s' usa una colocación conocida" % event.get("id", ""))
			check(not event.get("requests", []).is_empty(), "El evento '%s' tiene correos" % event.get("id", ""))
		for request in _all_requests(day):
			for follow_up in request.get("follow_ups", []):
				check(follow_up.get("when", "any") in ["blocked", "allowed", "any"], "Seguimiento de '%s': condición conocida" % request["id"])
				check(int(follow_up.get("delay", 2)) >= 1, "Seguimiento de '%s': retraso de al menos una decisión" % request["id"])
				check(not follow_up.get("request", {}).is_empty(), "Seguimiento de '%s': incluye un correo" % request["id"])


func test_business_accounts_and_variants() -> void:
	var accounts := {}
	for entry in data.employee_list:
		if entry.get("role", "") == "ROLE_BUSINESS_ACCOUNT":
			accounts[entry.name] = entry
	check_equal(accounts.size(), 5, "Cinco cuentas empresariales con ficha propia")
	check_equal(data.days[0].new_rules, ["sender_identity"], "El Día 1 presenta una sola regla")
	for index in data.days.size():
		var session := GameSession.new(data, index)
		var counts := {"allow": 0, "local": 0, "domain": 0}
		for template in data.days[index].requests:
			for request in template.get("variants", []):
				if not String(request.id).contains("_business_v"):
					continue
				check(template.get("follow_ups", []).is_empty(), "Las cuentas empresariales no sustituyen seguimientos")
				check_equal(request.expected, template.expected, "La variante conserva la decisión de su posición")
				var account: Dictionary = accounts[request.fields.sender_name]
				var corrected: Dictionary = request.duplicate(true)
				corrected.fields.sender_address = account.email
				check(session.evaluate(corrected).should_allow, "Corregir solo la dirección basta para admitir la cuenta empresarial")
				if request.expected == "allow":
					counts.allow += 1
					check(session.evaluate(request).should_allow, "Cuenta empresarial legítima admitida")
				else:
					check(not session.evaluate(request).should_allow, "Cuenta empresarial falsificada bloqueada")
					if request.fields.sender_address.ends_with("@" + data.company.domain):
						counts.local += 1
					else:
						counts.domain += 1
		check_equal(counts, {"allow": 5, "local": 5, "domain": 5}, "Cada día añade cinco cuentas legítimas y diez imitaciones")
