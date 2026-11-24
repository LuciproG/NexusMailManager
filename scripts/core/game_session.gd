extends RefCounted
## Lógica de un turno: cola de solicitudes, evaluación con los validadores,
## puntaje, penalizaciones y resumen. No depende de la interfaz.

signal request_changed(request: Dictionary)
signal decision_resolved(result: Dictionary)
signal finished(summary: Dictionary)
signal mail_arrived(count: int, notice: String)

const KIND_CORRECT := "correct"
const KIND_INCIDENT := "incident"
const KIND_FALSE_BLOCK := "false_block"
const END_COMPLETED := "completed"
const QUEUE_ATTEMPTS := 20
## Correos por día, contando eventos y el peor caso de seguimientos. Un día con
## avalancha ("avalanche": true en el evento) admite más. Se puede cambiar en
## game_config.json ("mail_limit", "avalanche_mail_limit").
const DEFAULT_MAIL_LIMIT := 10
const DEFAULT_AVALANCHE_MAIL_LIMIT := 15
## Mínimo de correos fraudulentos que incumplen la regla nueva del día (o
## cualquier regla, en los días sin regla nueva). No se le dice al jugador.
const MIN_KEY_FRAUDS := 2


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
var decided := 0
var postpones_used := 0
var active_events: Array = []
## Eventos y seguimientos que de verdad llegaron a la bandeja, en orden de
## llegada: {"id", "letter": {"ok", "missed"}, "requests": [ids]}. La carta de
## cierre solo menciona lo que figura aquí.
var letter_context: Array = []
var history: Array = []
var summary: Dictionary = {}

var _validators: Dictionary = {}
var _arrivals: Array = []
var _arrival_cursor := 0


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
	var events := _choose_events()
	var event_mails := 0
	var event_requests: Array = []
	for event in events:
		for request in event.get("requests", []):
			event_mails += 1 + worst_follow_ups(request)
			event_requests.append(request)
	queue = _build_day_queue(mail_limit() - event_mails, event_requests)
	if day.get("shuffle", false):
		queue.shuffle()
	_schedule_events(events)


## Eventos especiales del turno, elegidos al azar ("event_count" de "events").
func _choose_events() -> Array:
	var events: Array = day.get("events", []).duplicate()
	events.shuffle()
	events = events.slice(0, mini(int(day.get("event_count", events.size())), events.size()))
	for event in events:
		active_events.append(str(event.get("id", "")))
	return events


## Tope de correos del día: más alto si entre los eventos hay una avalancha.
func mail_limit() -> int:
	for event in day.get("events", []):
		if event.get("avalanche", false) and active_events.has(str(event.get("id", ""))):
			return int(config.get("avalanche_mail_limit", DEFAULT_AVALANCHE_MAIL_LIMIT))
	return int(day.get("mail_limit", config.get("mail_limit", DEFAULT_MAIL_LIMIT)))


## Correos que un correo puede traer detrás en el peor caso: sus seguimientos
## (reclamos, reintentos) y los de estos, según se permita o se bloquee.
static func worst_follow_ups(request: Dictionary) -> int:
	var by_choice := {"allowed": 0, "blocked": 0}
	for follow_up in request.get("follow_ups", []):
		var when := str(follow_up.get("when", "any"))
		var cost := 1 + worst_follow_ups(follow_up.get("request", {}))
		for choice in by_choice:
			if when == "any" or when == choice:
				by_choice[choice] += cost
	return maxi(by_choice["allowed"], by_choice["blocked"])


## Fraude que cuenta para el mínimo del día: incumple una regla nueva del día,
## o cualquier regla si el día no trae reglas nuevas.
func is_key_fraud(request: Dictionary) -> bool:
	var verdict := evaluate(request)
	if verdict["should_allow"]:
		return false
	var new_rules: Array = day.get("new_rules", [])
	if new_rules.is_empty():
		return true
	for failure in verdict["failures"]:
		if new_rules.has(failure["rule_id"]):
			return true
	return false


## Elige las solicitudes del día dentro de "budget" (cada una cuesta 1 más el
## peor caso de sus seguimientos): primero los fraudes de la regla del día que
## falten hasta MIN_KEY_FRAUDS (los eventos ya elegidos cuentan) y luego el
## resto al azar, una opción por plantilla (la base o una variante), sin
## repetir asunto.
func _build_day_queue(budget: int, event_requests: Array) -> Array:
	var templates: Array = day.get("requests", [])
	var options_by_template: Array = []
	for template in templates:
		var options: Array = []
		for option in [template] + template.get("variants", []):
			var request: Dictionary = option.duplicate(true)
			request.erase("variants")
			options.append({"request": request, "cost": 1 + worst_follow_ups(request), "key": is_key_fraud(request)})
		options.shuffle()
		options_by_template.append(options)
	var key_needed := MIN_KEY_FRAUDS
	for request in event_requests:
		if is_key_fraud(request):
			key_needed -= 1
	var order: Array = range(templates.size())
	order.shuffle()
	var chosen: Array = []
	var used_templates := {}
	var used_subjects := {}
	var spent := 0
	for pass_keys in [true, false]:
		for index in order:
			if used_templates.has(index) or (pass_keys and key_needed <= 0):
				continue
			for option in options_by_template[index]:
				var subject := _subject_of(option["request"])
				if (pass_keys and not option["key"]) or used_subjects.has(subject) or spent + int(option["cost"]) > budget:
					continue
				chosen.append(option["request"])
				used_templates[index] = true
				if not subject.is_empty():
					used_subjects[subject] = true
				spent += int(option["cost"])
				if option["key"]:
					key_needed -= 1
				break
	return chosen


## Programa la llegada de los correos de los eventos elegidos. Cada evento es
## {"id", "placement", "notice", "requests": [...]}:
## - "burst": todos sus correos llegan juntos (avalancha).
## - "spread": llegan en orden, separados por otros correos (gemelos, hilos).
func _schedule_events(events: Array) -> void:
	var horizon := queue.size()
	for event in events:
		var requests: Array = event.get("requests", [])
		var notice := str(event.get("notice", ""))
		var tag := {"group": str(event.get("id", "")), "letter": event.get("letter", {})}
		if event.get("placement", "burst") == "burst":
			var moment := randi_range(mini(2, horizon), maxi(horizon - 2, mini(2, horizon)))
			for request in requests:
				_add_arrival(moment, request, notice, tag)
		else:
			var moment := randi_range(1, maxi(1, horizon - 3 * requests.size()))
			for request in requests:
				_add_arrival(moment, request, notice, tag)
				moment += randi_range(2, 3)


## "tag" agrupa el correo para la carta de cierre: {"group", "letter", "origin"}.
func _add_arrival(moment: int, request: Dictionary, notice: String, tag: Dictionary = {}) -> void:
	_arrivals.append({"at": moment, "request": request.duplicate(true), "notice": notice, "tag": tag})


## Anota un correo recién entregado en el contexto de la carta. Los
## seguimientos con la misma carta (varios reclamos, una cadena de reintentos)
## comparten grupo e incluyen el correo que los originó.
func _note_arrival(arrival: Dictionary) -> void:
	var tag: Dictionary = arrival.get("tag", {})
	var letter: Dictionary = tag.get("letter", {})
	if letter.is_empty():
		return
	var group_id := str(tag.get("group", ""))
	var group: Dictionary = {}
	for entry in letter_context:
		if entry["id"] == group_id:
			group = entry
	if group.is_empty():
		group = {"id": group_id, "letter": letter, "requests": []}
		letter_context.append(group)
	for request_id in [str(tag.get("origin", "")), str(arrival["request"].get("id", ""))]:
		if not request_id.is_empty() and not group["requests"].has(request_id):
			group["requests"].append(request_id)


## Entrega a la bandeja los correos cuya hora de llegada ya pasó. Los recién
## llegados pasan al frente de la cola, detrás de los que llegaron antes y
## siguen pendientes, para respetar el orden de llegada. Si la cola se vació
## y aún hay correos programados, adelanta el siguiente grupo.
func _deliver_arrivals() -> void:
	if _arrivals.is_empty():
		return
	var threshold := decided
	if position >= queue.size():
		threshold = int(_arrivals[0]["at"])
		for arrival in _arrivals:
			threshold = mini(threshold, int(arrival["at"]))
		threshold = maxi(threshold, decided)
	var pending: Array = []
	var delivered := 0
	var notice := ""
	var insert_at := maxi(position, _arrival_cursor)
	for arrival in _arrivals:
		if int(arrival["at"]) <= threshold:
			queue.insert(insert_at + delivered, arrival["request"])
			_note_arrival(arrival)
			delivered += 1
			if notice.is_empty():
				notice = str(arrival["notice"])
		else:
			pending.append(arrival)
	_arrivals = pending
	_arrival_cursor = insert_at + delivered
	if delivered > 0:
		mail_arrived.emit(delivered, notice)


## Correos de seguimiento: {"when": "blocked"|"allowed"|"any", "delay": n,
## "request": {...}, "letter": {"ok", "missed"}}. Llegan n decisiones después,
## según lo que hizo el jugador, sin importar si acertó (reclamos, reintentos).
func _schedule_follow_ups(request: Dictionary, allowed: bool) -> void:
	for follow_up in request.get("follow_ups", []):
		var when := str(follow_up.get("when", "any"))
		if when == "any" or (when == "allowed") == allowed:
			var letter: Dictionary = follow_up.get("letter", {})
			var tag := {"group": str(letter.get("ok", "")), "letter": letter, "origin": str(request.get("id", ""))}
			_add_arrival(decided + maxi(int(follow_up.get("delay", 2)), 1), follow_up.get("request", {}), str(follow_up.get("notice", "")), tag)


func postpone_limit() -> int:
	return int(day.get("postpone_limit", 0))


func postpones_left() -> int:
	return maxi(postpone_limit() - postpones_used, 0)


func can_postpone() -> bool:
	return running and postpones_left() > 0 and remaining() > 1


## Envía la solicitud actual al final de la cola para resolverla más tarde.
func postpone() -> bool:
	if not can_postpone():
		return false
	var request: Dictionary = queue[position]
	queue.remove_at(position)
	queue.append(request)
	if _arrival_cursor > position:
		_arrival_cursor -= 1
	postpones_used += 1
	request_changed.emit(queue[position])
	return true


func error_limit() -> int:
	return int(day.get("dismissal_error_limit", config.get("dismissal_error_limit", 3)))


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


## Listas de references.json que necesitan las reglas activas acumuladas.
## Cada regla declara las suyas en "references" (rules.json); una regla sin
## ese campo, como la de extensiones de adjuntos, no activa ninguna.
static func needed_reference_sources(rules: Array) -> Array:
	var sources: Array = []
	for rule in rules:
		for source in rule.get("references", []):
			if not sources.has(str(source)):
				sources.append(str(source))
	return sources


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
	decided += 1
	if incidents + false_blocks >= error_limit():
		dismissed = true
	decision_resolved.emit(result)
	_schedule_follow_ups(request, allow)
	_deliver_arrivals()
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
		"letter": build_letter(assessment),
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


## Compone la carta de José Bell con claves de traducción. Se elige una sola
## vez, al cerrar el turno, y se guarda en el resumen para que releerla no la
## cambie. Contenido:
## - "subject" y "opening": una variante base de config.bell_letters.
## - "context": eventos y seguimientos que llegaron de verdad, con la frase
##   "ok" si todos sus correos se resolvieron bien o "missed" si no; y los
##   aplazamientos, solo si el jugador pospuso algo. Como máximo
##   "bell_context_limit" frases, para que la carta quepa en pantalla; los
##   eventos tienen prioridad sobre los aplazamientos.
## - "closing": el cierre propio del día ("letter_closing" en su JSON).
## Cada fragmento es {"key", "args"}.
func build_letter(assessment: String) -> Dictionary:
	var variants: Array = config.get("bell_letters", {}).get(assessment, [])
	var base: Array = variants.pick_random() if not variants.is_empty() else ["", ""]
	var outcomes := {}
	for result in history:
		outcomes[str(result["request"].get("id", ""))] = result["kind"] == KIND_CORRECT
	var context_lines: Array = []
	var used_context_keys := {}
	var limit := int(config.get("bell_context_limit", 3))
	for group in letter_context:
		if context_lines.size() >= limit:
			break
		var clean := true
		for request_id in group["requests"]:
			if outcomes.has(request_id) and not outcomes[request_id]:
				clean = false
		var key := str(group["letter"].get("ok" if clean else "missed", ""))
		if not key.is_empty() and not used_context_keys.has(key):
			used_context_keys[key] = true
			context_lines.append({"key": key, "args": {}})
	var postponed: Dictionary = config.get("bell_postponed", {})
	if postpones_used > 0 and not postponed.is_empty() and context_lines.size() < limit:
		var postponed_key := str(postponed.get("one" if postpones_used == 1 else "many", ""))
		context_lines.append({"key": postponed_key, "args": {"count": postpones_used}})
	return {
		"assessment": assessment,
		"subject": str(base[0]),
		"opening": str(base[1]),
		"context": context_lines,
		"closing": str(day.get("letter_closing", {}).get(assessment, "")),
	}
