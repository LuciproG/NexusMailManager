extends RefCounted
## Lee los archivos JSON de res://data/ y los entrega en un solo diccionario.
## No depende de autoloads para poder usarse también desde las pruebas.

const DATA_DIR := "res://data/"


static func read_json(path: String) -> Variant:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("No se pudo abrir el archivo de datos: %s" % path)
		return null
	var json := JSON.new()
	var error := json.parse(file.get_as_text())
	if error != OK:
		push_error("JSON inválido en %s (línea %d): %s" % [path, json.get_error_line(), json.get_error_message()])
		return null
	return json.data


static func read_dictionary(path: String) -> Dictionary:
	var value: Variant = read_json(path)
	if value is Dictionary:
		return value
	return {}


## Carga todos los datos del juego.
## Claves: config, company, employee_list, employees (por código), rule_list,
## rules (por id), request_types, references y days (en el orden de days.json).
static func load_all(data_dir: String = DATA_DIR) -> Dictionary:
	var data := {}
	data["config"] = read_dictionary(data_dir + "game_config.json")
	data["company"] = read_dictionary(data_dir + "company.json")

	var employee_list: Array = read_dictionary(data_dir + "employees.json").get("employees", [])
	var employees := {}
	for employee in employee_list:
		employees[employee.get("id", "")] = employee
	data["employee_list"] = employee_list
	data["employees"] = employees

	var rule_list: Array = read_dictionary(data_dir + "rules.json").get("rules", [])
	var rules := {}
	for rule in rule_list:
		rules[rule.get("id", "")] = rule
	data["rule_list"] = rule_list
	data["rules"] = rules

	data["request_types"] = read_dictionary(data_dir + "request_types.json").get("types", {})
	data["references"] = read_dictionary(data_dir + "references.json")

	var days: Array = []
	for day_file in read_dictionary(data_dir + "days.json").get("days", []):
		var day := read_dictionary(data_dir + String(day_file))
		if not day.is_empty():
			days.append(day)
	data["days"] = days
	return data
