extends RefCounted
## Lógica de un turno: cola de solicitudes, evaluación con los validadores,
## puntaje, penalizaciones y resumen. No depende de la interfaz.

signal request_changed(request: Dictionary)
signal decision_resolved(result: Dictionary)
signal finished(summary: Dictionary)

const KIND_CORRECT := "correct"
const KIND_INCIDENT := "incident"
const KIND_FALSE_BLOCK := "false_block"
const END_COMPLETED := "completed"
const QUEUE_ATTEMPTS := 20


var data: Dictionary = {}
var config: Dictionary = {}
var day: Dictionary = {}
var day_index := 0
var active_rules: Array = []
var queue: Array = []
var position := 0
var running := false
var ended := false
var money_start := 0
var money := 0
var correct := 0
var false_blocks := 0
var incidents := 0
var grave_breaches := 0
var dismissed := false
var history: Array = []
var summary: Dictionary = {}

var _validators: Dictionary = {}


func _init(game_data: Dictionary, index: int, starting_money: int = 0) -> void:
	data = game_data
	config = data.get("config", {})
	day_index = index
	day = data["days"][index]
	money_start = starting_money
	money = starting_money
	active_rules = collect_active_rules(data, index)
	for rule in active_rules:
		_validators[rule["id"]] = create_validator(rule)
	queue = build_queue(day.get("requests", []))
	if day.get("shuffle", false):
		queue.shuffle()


## Elige al azar una opción por plantilla (la solicitud base o una de sus
## variantes), procurando que no se repita el mismo asunto dentro del día.
static func build_queue(templates: Array) -> Array:
	var best: Array = []
	var best_repeats := -1
	for attempt in QUEUE_ATTEMPTS:
		var repeats := 0
		var used_subjects := {}
		var chosen: Array = []
		chosen.resize(templates.size())
		var order: Array = range(templates.size())
		order.shuffle()
		# Las plantillas con menos opciones eligen primero: tienen menos margen.
		order.sort_custom(func(a: int, b: int) -> bool:
			return templates[a].get("variants", []).size() < templates[b].get("variants", []).size())
		for index in order:
			var template: Dictionary = templates[index]
			var options: Array = [template] + template.get("variants", [])
			options.shuffle()
			var selected: Dictionary = options[0]
			for option in options:
				if not used_subjects.has(_subject_of(option)):
					selected = option
					break
			var subject := _subject_of(selected)
			if not subject.is_empty():
				if used_subjects.has(subject):
					repeats += 1
				used_subjects[subject] = true
			var request: Dictionary = selected.duplicate(true)
			request.erase("variants")
			chosen[index] = request
		if best_repeats < 0 or repeats < best_repeats:
			best = chosen
			best_repeats = repeats
		if repeats == 0:
			break
	return best

static func _subject_of(request: Dictionary) -> String:
	return str(request.get("fields", {}).get("subject", ""))


## Las reglas son acumulativas: cada día conserva las de los días anteriores.
static func collect_active_rules(game_data: Dictionary, index: int) -> Array:
	var rules: Array = []
	var known: Dictionary = game_data.get("rules", {})
	for i in range(index + 1):
		for rule_id in game_data["days"][i].get("new_rules", []):
			if known.has(rule_id) and not rules.has(known[rule_id]):
				rules.append(known[rule_id])
	return rules


## Crea el validador indicado en la definición de la regla.
static func create_validator(rule: Dictionary) -> RefCounted:
	var path := String(rule.get("validator", ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		push_error("La regla '%s' no tiene un validador válido: %s" % [rule.get("id", ""), path])
		return null
	var validator: RefCounted = load(path).new()
	validator.setup(rule)
	return validator


## Datos que reciben los validadores junto con la solicitud.
func context() -> Dictionary:
	return {
		"company": data.get("company", {}),
		"employees": data.get("employees", {}),
		"references": data.get("references", {}),
		"config": config,
		"date": String(day.get("date", config.get("current_date", ""))),
	}


## Aplica todas las reglas vigentes a una solicitud.
## Devuelve {"should_allow": bool, "failures": [{rule_id, reason, args, severity}]}.
func evaluate(request: Dictionary) -> Dictionary:
	var failures: Array = []
	var validation_context := context()
	for rule in active_rules:
		var validator: RefCounted = _validators.get(rule["id"])
		if validator == null or not validator.applies_to(request):
			continue
		var verdict: Dictionary = validator.validate(request, validation_context)
		if not verdict.get("ok", false):
			failures.append({
				"rule_id": rule["id"],
				"reason": verdict.get("reason", ""),
				"args": verdict.get("args", {}),
				"severity": String(request.get("severity", rule.get("severity", "grave"))),
			})
	return {"should_allow": failures.is_empty(), "failures": failures}


func start() -> void:
	if running or ended:
		return
	running = true
	if queue.is_empty():
		_finish(END_COMPLETED)
	else:
		request_changed.emit(queue[position])


func current_request() -> Dictionary:
	if position < queue.size():
		return queue[position]
	return {}


func remaining() -> int:
	return maxi(queue.size() - position, 0)


## Registra la decisión del jugador sobre la solicitud actual.
func decide(allow: bool) -> Dictionary:
	if not running or position >= queue.size():
		return {}
	var request: Dictionary = queue[position]
	var evaluation := evaluate(request)
	var should_allow: bool = evaluation["should_allow"]
	var failures: Array = evaluation["failures"]
	var result := {
		"request": request,
		"allowed": allow,
		"should_allow": should_allow,
		"failures": failures,
		"grave": false,
		"kind": KIND_CORRECT,
		"money_delta": 0,
	}
	if allow == should_allow:
		correct += 1
		result["money_delta"] = int(config.get("reward_correct", 20))
	elif allow:
		incidents += 1
		result["kind"] = KIND_INCIDENT
		for failure in failures:
			if failure["severity"] == "grave":
				result["grave"] = true
		if result["grave"]:
			grave_breaches += 1
		# Las penalizaciones crecen con cada incidente del día.
		result["money_delta"] = -int(config.get("incident_penalty_base", 25)) * incidents
	else:
		false_blocks += 1
		result["kind"] = KIND_FALSE_BLOCK
		result["money_delta"] = -int(config.get("penalty_false_block", 15))
	money += int(result["money_delta"])
	history.append(result)
	position += 1
	if incidents + false_blocks >= int(config.get("dismissal_error_limit", 3)):
		dismissed = true
	decision_resolved.emit(result)
	if position >= queue.size():
		_finish(END_COMPLETED)
	else:
		request_changed.emit(queue[position])
	return result


func _finish(reason: String) -> void:
	if ended:
		return
	running = false
	ended = true
	summary = _build_summary(reason)
	finished.emit(summary)


func _build_summary(reason: String) -> Dictionary:
	var assessment := "recognition"
	if dismissed:
		assessment = "dismissal"
	elif incidents + false_blocks > 0:
		assessment = "warning"
	var mistakes: Array = []
	for result in history:
		if result["kind"] != KIND_CORRECT:
			mistakes.append(result)
	return {
		"day_index": day_index,
		"day_id": int(day.get("id", day_index + 1)),
		"reason": reason,
		"game_over": dismissed,
		"total": queue.size(),
		"correct": correct,
		"false_blocks": false_blocks,
		"incidents": incidents,
		"grave_breaches": grave_breaches,
		"unattended": remaining(),
		"money_day": money - money_start,
		"money_total": money,
		"assessment": assessment,
		"mistakes": mistakes,
		"has_next_day": not dismissed and day_index + 1 < data["days"].size(),
	}
