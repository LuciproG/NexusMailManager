extends RefCounted
## Base de las pruebas automáticas. Cada método que empiece por "test_" es un caso.

const DataLoader := preload("res://scripts/core/data_loader.gd")
const GameSession := preload("res://scripts/core/game_session.gd")

var checks := 0
var failures: Array = []
var current_test := ""
var data: Dictionary = {}


func run() -> void:
	data = DataLoader.load_all()
	for method in get_method_list():
		var method_name: String = method["name"]
		if method_name.begins_with("test_"):
			current_test = method_name
			call(method_name)


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append("%s: %s" % [current_test, message])


func check_equal(actual: Variant, expected: Variant, message: String) -> void:
	check(actual == expected, "%s (esperado: %s, obtenido: %s)" % [message, str(expected), str(actual)])


## Crea el validador de una regla tal como está registrada en rules.json.
func validator_for(rule_id: String) -> RefCounted:
	return GameSession.create_validator(data["rules"][rule_id])


## Contexto estándar con los datos reales del juego.
func context(date: String = "2026-11-26") -> Dictionary:
	return {
		"company": data["company"],
		"employees": data["employees"],
		"references": data["references"],
		"config": data["config"],
		"date": date,
	}


func verdict(rule_id: String, request: Dictionary, date: String = "2026-11-26") -> Dictionary:
	return validator_for(rule_id).validate(request, context(date))


func expect_pass(rule_id: String, request: Dictionary, message: String) -> void:
	var result := verdict(rule_id, request)
	check(result["ok"] == true, "%s debería cumplir la regla (motivo: %s)" % [message, result["reason"]])


func expect_fail(rule_id: String, request: Dictionary, reason: String, message: String) -> void:
	var result := verdict(rule_id, request)
	check(result["ok"] == false, "%s debería incumplir la regla" % message)
	check_equal(result["reason"], reason, "%s: motivo" % message)
